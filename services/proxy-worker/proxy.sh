#!/usr/bin/env bash
set -euo pipefail
mkdir -p /media/proxies
shopt -s nullglob
for f in /media/inbox/*; do
  [ -f "$f" ] || continue
  base="$(basename "$f")"
  out="/media/proxies/${base%.*}_proxy.mp4"
  echo "-> Making proxy: $out"
  ffmpeg -y -hide_banner -loglevel error -i "$f"         -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p         -c:a aac -b:a 128k "$out"
done
echo "✅ Proxy worker finished."
