#!/usr/bin/env bash
# studio-sound.sh — Studio Sound-tier voice enhancement
# Usage: ./studio-sound.sh input.wav output.wav
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <input> <output.wav>"
  exit 1
fi

INPUT="$1"
OUTPUT="$2"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEEPFILTER="$SCRIPT_DIR/bin/deep-filter"

if [[ ! -x "$DEEPFILTER" ]]; then
  echo "deep-filter binary not found at $DEEPFILTER"
  echo "Run ./install.sh first."
  exit 1
fi

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "ffmpeg is required and not found on PATH."
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# 1. Normalize to 48kHz stereo PCM WAV for DeepFilterNet
ffmpeg -y -loglevel error -i "$INPUT" \
  -c:a pcm_s16le -ar 48000 -ac 2 \
  "$WORK_DIR/input.wav"

INPUT_DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK_DIR/input.wav")
echo "Input duration: ${INPUT_DUR}s"

# 2. Neural noise + room suppression (DeepFilterNet 3, post-filter on)
echo "Running DeepFilterNet..."
"$DEEPFILTER" --pf --output-dir "$WORK_DIR/df" "$WORK_DIR/input.wav" >/dev/null
DFN_OUT="$WORK_DIR/df/input.wav"

# 3. Podcast-style chain: highpass + EQ + comp + EBU R128 loudnorm
FILTER="
  highpass=f=80,
  equalizer=f=200:t=q:w=1:g=-2,
  equalizer=f=3000:t=q:w=1:g=1.5,
  acompressor=threshold=-20dB:ratio=2.5:attack=8:release=100:makeup=1,
  loudnorm=I=-16:TP=-1.5:LRA=11
"

echo "Applying studio chain..."
ffmpeg -y -loglevel error -i "$DFN_OUT" -af "$FILTER" \
  -c:a pcm_s16le -ar 48000 -ac 2 \
  "$OUTPUT"

OUTPUT_DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUTPUT")
echo "Output: $OUTPUT (${OUTPUT_DUR}s)"
