#!/bin/sh
set -eu
# Without a key, llama-server answers anyone. It reads commas as several keys.
: "${LLAMA_API_KEY:?Set LLAMA_API_KEY to the password callers must send}"
case $LLAMA_API_KEY in *,*) echo "LLAMA_API_KEY can't have a comma" >&2; exit 1 ;; esac
exec /app/llama-server "$@"
