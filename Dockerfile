# llama.cpp b13741, server
FROM ghcr.io/ggml-org/llama.cpp@sha256:f4f011fbe563d864a1cac994d9f12962c58ce6b2cc62eaf75da758a85e2fb6b2

LABEL org.opencontainers.image.source="https://github.com/abhimanyurajeesh/parayu-cpu" \
      org.opencontainers.image.title="parayu-cpu" \
      org.opencontainers.image.description="Parayu v0, 4-bit, for a CPU with 5 GB of memory. Built with Indic-Translate from Bodhan AI / AI4Bharat." \
      org.opencontainers.image.licenses="LicenseRef-Indic-Open-Model-License-1.0"

COPY models/mmproj.gguf models/parayu.gguf /models/
COPY LICENSE.md NOTICE README.md /licenses/
COPY --chmod=755 start.sh /start.sh

# CACHE_RAM and CTX_CHECKPOINTS keep old requests in memory (8 GB by default),
# which does not fit in 5 GB.
ENV LLAMA_ARG_MODEL=/models/parayu.gguf \
    LLAMA_ARG_MMPROJ=/models/mmproj.gguf \
    LLAMA_ARG_HOST=0.0.0.0 \
    LLAMA_ARG_PORT=80 \
    LLAMA_ARG_THREADS=2 \
    LLAMA_ARG_CTX_SIZE=2048 \
    LLAMA_ARG_N_PARALLEL=1 \
    LLAMA_ARG_CACHE_RAM=0 \
    LLAMA_ARG_CTX_CHECKPOINTS=0 \
    LLAMA_ARG_FIT=off \
    LLAMA_ARG_REASONING=off \
    LLAMA_ARG_UI=0

EXPOSE 80
HEALTHCHECK CMD ["curl", "-fsS", "http://localhost/health"]
ENTRYPOINT ["/start.sh"]
