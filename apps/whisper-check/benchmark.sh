#!/usr/bin/env bash
set -euo pipefail
cd /tmp
export XDG_RUNTIME_DIR=/tmp/runtime
mkdir -m 700 "$XDG_RUNTIME_DIR"
case "$1" in
  intel) export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/intel_icd.json ;;
  amd) export VK_DRIVER_FILES=/usr/share/vulkan/icd.d/radeon_icd.json ;;
  *) exit 2 ;;
esac
test -r "$VK_DRIVER_FILES"
test -c /dev/dri/renderD*

fetch() {
  curl -fsSL --proto '=https' --retry 2 --connect-timeout 15 --max-time 180 -o "$1" "$2"
  echo "$3  $1" | sha256sum -c -
}
fetch small.bin https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-small.bin \
  1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b
samples=https://raw.githubusercontent.com/rhasspy/piper-samples/2ddb52371416f7277a8e7249291af0de90765f5a/samples
fetch de.mp3 "$samples/de/de_DE/kerstin/medium/speaker_0.mp3" 5486e7c86c56bbbf796bab73772f3cccf9f5cd4f74c260c51377bd51240dc08d
fetch en.mp3 "$samples/en/en_US/lessac/medium/speaker_0.mp3" 50952249253e66f8d448ace6a8b1ca32eee1209aa41a81898d83e71979c86c52
for lang in de en; do
  ffmpeg -v error -i "$lang.mp3" -ar 16000 -ac 1 -c:a pcm_s16le "$lang.wav"
done

start=$EPOCHREALTIME
whisper-server -m small.bin --host 127.0.0.1 --port 8080 -t 2 -nt -nf -bo 1 >server.log 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; tail -60 server.log' EXIT
url=http://127.0.0.1:8080
until curl -fs --max-time 2 "$url/health" >/dev/null; do
  kill -0 "$pid"
  (( SECONDS < 900 )) || exit 1
  sleep 0.2
done
awk -v start="$start" -v end="$EPOCHREALTIME" 'BEGIN {print "startup_seconds", end-start}'
if grep -E 'failed to initialize Vulkan|no GPU found' server.log; then exit 1; fi
grep -E 'using Vulkan[0-9]+ backend' server.log
grep -E 'Vulkan[0-9]+ total size' server.log

for pass in first warm1 warm2; do
  for lang in de en; do
    duration=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$lang.wav")
    elapsed=$(curl -fsS --max-time 120 -F "language=$lang" -F response_format=text -F "file=@$lang.wav" \
      -o transcript -w '%{time_total}' "$url/inference")
    cat transcript
    echo
    case $lang in
      de) grep -qi 'Regenbogen' transcript ;;
      en) grep -qi 'rainbow' transcript ;;
    esac
    printf '%s %s %s audio_s=%s elapsed_s=%s ' "$1" "$pass" "$lang" "$duration" "$elapsed"
    awk -v t="$elapsed" -v d="$duration" 'BEGIN {printf "rtf=%.4f\n", t/d}'
    grep -E '^(VmHWM|VmRSS):' "/proc/$pid/status"
    grep -hE '^drm-(driver|engine-|memory-|resident-)' /proc/"$pid"/fdinfo/* || true
  done
done
