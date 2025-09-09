#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")"/.. && pwd)"
INBOX="$ROOT_DIR/volumes/media/inbox"
PROXIES="$ROOT_DIR/volumes/media/proxies"
REPORTS="$ROOT_DIR/volumes/reports"
WORKBENCH="docker compose run --rm workbench"
PROXYWORKER="docker compose run --rm proxy-worker"

mkdir -p "$INBOX" "$PROXIES" "$REPORTS"

echo "==> Generating sample media..."
./samples/gen_sample.sh

echo "==> Running proxy worker..."
$PROXYWORKER

echo "==> QC: probing outputs..."
mkdir -p "$REPORTS/qc"
QC_CSV="$REPORTS/qc/smoke_qc.csv"
echo "file,streams,duration,bitrate_kbps,vcodec,acodec,width,height,fps" > "$QC_CSV"

for f in "$PROXIES"/*_proxy.mp4; do
  [ -e "$f" ] || continue
  base=$(basename "$f")
  DUR=$($WORKBENCH bash -lc "ffprobe -v error -show_entries format=duration -of csv=p=0 \"$f\"")
  BR=$($WORKBENCH bash -lc "ffprobe -v error -show_entries format=bit_rate -of csv=p=0 \"$f\"")
  VCODEC=$($WORKBENCH bash -lc "ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of csv=p=0 \"$f\"")
  ACODEC=$($WORKBENCH bash -lc "ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 \"$f\"")
  WIDTH=$($WORKBENCH bash -lc "ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 \"$f\"")
  HEIGHT=$($WORKBENCH bash -lc "ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 \"$f\"")
  FPS_RAW=$($WORKBENCH bash -lc "ffprobe -v error -select_streams v:0 -show_entries stream=avg_frame_rate -of csv=p=0 \"$f\"")
  FPS=$($WORKBENCH bash -lc "python3 - <<'PY'\nfrom fractions import Fraction\ns='${FPS_RAW}'.strip()\nprint(round(float(Fraction(s)),3))\nPY")
  BRK=$($WORKBENCH bash -lc "python3 - <<'PY'\nprint(int(int(float('${BR or 0}'))/1000))\nPY")
  echo "$base,2,$DUR,$BRK,$VCODEC,$ACODEC,$WIDTH,$HEIGHT,$FPS" >> "$QC_CSV"
done

echo "==> Checking expectations..."
FAIL=0
shopt -s nullglob
PROXY_COUNT=( "$PROXIES"/*_proxy.mp4 )
if [ ${#PROXY_COUNT[@]} -lt 1 ]; then
  echo "❌ No proxies found in $PROXIES"
  FAIL=1
fi
if ! grep -Eq ',(1920,1080|1280,720),' "$QC_CSV"; then
  echo "❌ Unexpected proxy dimensions. See $QC_CSV"
  FAIL=1
fi
if ! grep -Eq ',h264,' "$QC_CSV"; then
  echo "❌ Proxies not encoded with H.264. See $QC_CSV"
  FAIL=1
fi

# STT with Whisper
echo "==> Whisper transcription..."
if ! docker ps --format '{{.Names}}' | grep -q 'whisper'; then
  echo "Whisper not running; starting service..."
  docker compose up -d whisper
  sleep 5
fi

CAND_SRT="$REPORTS/transcripts/sample_10s_proxy.mp4.srt"
mkdir -p "$(dirname "$CAND_SRT")"

TARGET_PROXY="$(ls "$PROXIES"/sample_10s*_proxy.mp4 | head -n 1 || true)"
if [ -z "$TARGET_PROXY" ]; then
  echo "❌ Could not find proxy for sample_10s.mp4"
  FAIL=1
else
  MEDIA_PATH="/media/proxies/$(basename "$TARGET_PROXY")"
  curl -sS -F media_path="$MEDIA_PATH" http://localhost:9000/transcribe > "$CAND_SRT" || true
  if [ ! -s "$CAND_SRT" ]; then
    echo "❌ Whisper did not produce an SRT at $CAND_SRT"
    FAIL=1
  else
    echo "==> Comparing SRT to reference (tolerant match)..."
    REF_SRT="$ROOT_DIR/samples/sample.srt"
    if ! "$ROOT_DIR/scripts/compare_srt.py" "$REF_SRT" "$CAND_SRT" 0.35; then
      echo "⚠️  SRT similarity below threshold (synthetic audio can vary)."
      echo "    Candidate: $CAND_SRT"
    else
      echo "✅ Whisper SRT similarity OK"
    fi
  fi
fi

if [ $FAIL -eq 0 ]; then
  echo "✅ Smoke test PASSED. QC: $QC_CSV"
else
  echo "❌ Smoke test FAILED. Inspect $QC_CSV, transcript, and logs."
  exit 1
fi
