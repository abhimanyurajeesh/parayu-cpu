#!/usr/bin/env bash
# Downloads Parayu and writes models/parayu.gguf (4-bit) and models/mmproj.gguf.
# Needs about 35 GB of free disk. Usage: convert.sh <work-dir>
set -euo pipefail

REPO=ohcnetwork/parayu
REVISION=62b24be995d96a305a41963b0c99ecd5c4f9956d
WEIGHTS_SHA256=65816797334cbe0496c822d9d07fd3b90759618f494fae517d8d006de14909f8
# llama.cpp b13741, with the conversion tools
TOOLS=ghcr.io/ggml-org/llama.cpp@sha256:888be5ac1145570e7d4a68248a6a9f80a501c3e04108d8bc09993ca64014a104

work=$(realpath "$1")
mkdir -p "$work/hf" "$work/gguf" models

tools() {
  docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e USER=build -v "$work:/work" "$TOOLS" "$@"
}

for file in config.json generation_config.json processor_config.json tokenizer.json \
  tokenizer_config.json chat_template.jinja model.safetensors; do
  curl -fL --no-progress-meter --retry 5 --retry-all-errors -C - \
    -o "$work/hf/$file" "https://huggingface.co/$REPO/resolve/$REVISION/$file"
done
echo "$WEIGHTS_SHA256  $work/hf/model.safetensors" | sha256sum -c

# The image's transformers can't read this list. tokenizer.json has the same token.
jq 'del(.extra_special_tokens)' "$work/hf/tokenizer_config.json" >"$work/tokenizer_config.json"
mv "$work/tokenizer_config.json" "$work/hf/tokenizer_config.json"

tools --convert /work/hf --mmproj --outtype f16 --outfile /work/gguf/mmproj.gguf
tools --convert /work/hf --outtype bf16 --outfile /work/gguf/parayu-bf16.gguf
rm "$work/hf/model.safetensors"
tools --quantize /work/gguf/parayu-bf16.gguf /work/gguf/parayu-q4.gguf Q4_K_M
rm "$work/gguf/parayu-bf16.gguf"

mv "$work/gguf/parayu-q4.gguf" models/parayu.gguf
mv "$work/gguf/mmproj.gguf" models/mmproj.gguf
ls -l models
