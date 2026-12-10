#!/usr/bin/env bash
# Fails if any file in the web build is larger than 25 MiB (Cloudflare static-asset limit).
# Usage: tool/check_web_size.sh [build_dir]   (default: app/build/web)
set -euo pipefail

dir="${1:-app/build/web}"
limit=$((25 * 1024 * 1024))

if [ ! -d "$dir" ]; then
  echo "check_web_size: '$dir' does not exist - build the web app first" >&2
  exit 2
fi

too_big=0
while IFS= read -r -d '' f; do
  size=$(stat -c %s "$f")
  if [ "$size" -gt "$limit" ]; then
    echo "TOO BIG: $f ($((size / 1024 / 1024)) MiB > 25 MiB)" >&2
    too_big=1
  fi
done < <(find "$dir" -type f -print0)

if [ "$too_big" -ne 0 ]; then
  exit 1
fi
echo "check_web_size: OK - every file in $dir is <= 25 MiB"
