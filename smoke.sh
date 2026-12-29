#!/usr/bin/env bash
# Runs the image with the limits it is meant for and sends it speech.
# Fails if it needs more memory, answers without the key, or mishears a number.
# Usage: smoke.sh <image>
set -euo pipefail

image=$1
key=smoke-test
url=http://localhost:8080
dir=$(mktemp -d)

if docker run --rm "$image" >"$dir/nokey.log" 2>&1; then
  echo "It started without a key"; exit 1
fi
grep -q "Set LLAMA_API_KEY" "$dir/nokey.log"

id=$(docker run -d --memory 5g --memory-swap 5g --cpus 2 -e LLAMA_API_KEY=$key -p 8080:80 "$image")
finish() {
  status=$?
  [ $status -eq 0 ] || docker logs --tail 60 "$id"
  docker inspect -f 'out of memory: {{.State.OOMKilled}}, exit code: {{.State.ExitCode}}' "$id"
  docker rm -f "$id" >/dev/null
}
trap finish EXIT

for _ in $(seq 120); do
  curl -fsS "$url/health" >/dev/null 2>&1 && break
  [ "$(docker inspect -f '{{.State.Running}}' "$id")" = true ] || { echo "It stopped while loading"; exit 1; }
  sleep 5
done
curl -fsS "$url/health"; echo

code=$(curl -s -o /dev/null -w '%{http_code}' "$url/v1/chat/completions" -H 'Content-Type: application/json' -d '{"messages":[]}')
[ "$code" = 401 ] || { echo "Without the key it answered $code, not 401"; exit 1; }

ask() {
  python3 - "$1" "$url" "$key" "$2" <<'P'
import base64, json, sys, time, urllib.request

path, url, key, expected = sys.argv[1:]
audio = base64.b64encode(open(path, "rb").read()).decode()
body = {"temperature": 0, "max_tokens": 256, "messages": [{"role": "user", "content": [
    {"type": "input_audio", "input_audio": {"data": audio, "format": "wav"}},
    {"type": "text", "text": "Translate the following audio into English:"}]}]}
request = urllib.request.Request(f"{url}/v1/chat/completions", json.dumps(body).encode(),
    {"Content-Type": "application/json", "Authorization": f"Bearer {key}"})
start = time.time()
answer = json.load(urllib.request.urlopen(request, timeout=600))
text = answer["choices"][0]["message"]["content"].strip()
print(f"{time.time() - start:.1f} s: {text}")
print(json.dumps(answer.get("timings", {})))
sys.exit(expected not in text and f"Expected {expected!r} in it")
P
}

say() {
  espeak-ng -v en-gb -s 140 -w "$dir/raw.wav" "$2"
  ffmpeg -v error -y -i "$dir/raw.wav" -ar 16000 -ac 1 "$dir/$1.wav"
  echo "== $1: $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dir/$1.wav") s of speech"
  ask "$dir/$1.wav" "$3"
}

say short "Paracetamol 500 milligrams, one tablet, three times a day, for five days." 500
say again "Blood pressure 130 by 80, pulse 84." 130
say long "The patient has had fever and cough for three days. There is no chest pain, but he is breathless when he climbs the stairs. He is allergic to amoxicillin. He takes metformin 500 milligrams in the morning and at night, after food. Give insulin, 12 units in the morning and 8 units at night. Ask him to come back for a review next week." 12

cgroup=$(find /sys/fs/cgroup -type d -name "*$id*" | head -1)
echo "memory it cannot give back: $(($(awk '$1 == "anon" {print $2}' "$cgroup/memory.stat") / 1048576)) MiB of 5120"
