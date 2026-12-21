#!/usr/bin/env bash
set -euo pipefail
cd /tmp
export XDG_RUNTIME_DIR=/tmp/runtime
mkdir -m 700 "$XDG_RUNTIME_DIR"
case "$1" in
  intel) driver=intel ;;
  amd) driver=radeon ;;
  *) exit 2 ;;
esac
icds=(/usr/share/vulkan/icd.d/"${driver}_icd"*.json)
test -r "${icds[0]}"
export VK_DRIVER_FILES="${icds[0]}"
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

if [[ $1 == amd ]]; then
  for model in \
    ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo.bin \
    cstr/parakeet-tdt-0.6b-v3-GGUF/resolve/main/parakeet-tdt-0.6b-v3-q8_0.gguf \
    cstr/cohere-transcribe-2.0-nano-GGUF/resolve/main/cohere-transcribe-2-nano-q8_0.gguf \
    cstr/qwen3-asr-1.7b-GGUF/resolve/main/qwen3-asr-1.7b-q4_k.gguf; do
    echo "candidate $model"
    curl -sSI --retry 1 --max-time 15 "https://huggingface.co/$model" |
      grep -iE '^(HTTP/|x-repo-commit:|x-linked-(etag|size):)' || echo 'metadata unavailable'
  done
fi

engine_ns() {
  awk '/^drm-engine-(render|compute|gfx):/ {total += $2} END {printf "%.0f", total}' /proc/"$pid"/fdinfo/*
}

start=$EPOCHREALTIME
crispasr --server --backend whisper --gpu-backend vulkan -m small.bin --host 127.0.0.1 --port 8080 -t 2 -nt -nf -bo 1 >server.log 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; tail -60 server.log' EXIT
url=http://127.0.0.1:8080
until curl -fs --max-time 2 "$url/health" >/dev/null; do
  kill -0 "$pid"
  (( SECONDS < 900 )) || exit 1
  sleep 0.2
done
awk -v start="$start" -v end="$EPOCHREALTIME" 'BEGIN {print "startup_seconds", end-start}'
curl -fsS --max-time 2 "$url/health"
echo
before=$(engine_ns)

for pass in first warm1 warm2; do
  for lang in de en; do
    duration=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$lang.wav")
    elapsed=$(curl -fsS --max-time 120 -F "language=$lang" -F response_format=text -F "file=@$lang.wav" \
      -o transcript -w '%{time_total}' "$url/v1/audio/transcriptions")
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
after=$(engine_ns)
echo "engine_ns_before=$before engine_ns_after=$after"
(( after > before ))
