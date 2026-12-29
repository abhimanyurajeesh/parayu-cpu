# parayu-cpu

Built with Indic-Translate from Bodhan AI / AI4Bharat.

[Parayu v0](https://huggingface.co/ohcnetwork/parayu), made small enough to run without a graphics card: 4-bit weights on [llama.cpp](https://github.com/ggml-org/llama.cpp), in 5 GB of memory and two processor cores. It takes Malayalam, English or mixed speech and gives English text.

This is for trying Parayu out. It is slow, and the smaller weights can cause more mistakes than the original, including in drug names and doses. It isn't a medical device, so review everything it writes.

## Run it

```bash
docker run --memory 5g --cpus 2 -p 8080:80 -e LLAMA_API_KEY=<a password> ghcr.io/abhimanyurajeesh/parayu-cpu:v0-q4
```

It won't start without `LLAMA_API_KEY`. Callers send it as `Authorization: Bearer <a password>`.

Send 16 kHz mono WAV, up to 30 seconds at a time, to `/v1/chat/completions`, as in Parayu's [`client_example.py`](https://huggingface.co/ohcnetwork/parayu/blob/main/client_example.py). That example doesn't send the password, so add the header to it.

## How it's built

The [workflow](.github/workflows/build.yml) downloads a fixed version of Parayu, converts it ([`convert.sh`](convert.sh)), and runs it under the limits above ([`smoke.sh`](smoke.sh)). It publishes the image only if that works.

## Licence

The model in the image is under the [Indic Open Model License v1.0](LICENSE.md), like Parayu. See [`NOTICE`](NOTICE). Section 3 has conditions for offering the model to others as a hosted API.
