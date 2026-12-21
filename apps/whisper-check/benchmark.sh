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
samples=https://raw.githubusercontent.com/rhasspy/piper-samples/2ddb52371416f7277a8e7249291af0de90765f5a/samples
fetch de.mp3 "$samples/de/de_DE/kerstin/medium/speaker_0.mp3" 5486e7c86c56bbbf796bab73772f3cccf9f5cd4f74c260c51377bd51240dc08d
fetch en.mp3 "$samples/en/en_US/lessac/medium/speaker_0.mp3" 50952249253e66f8d448ace6a8b1ca32eee1209aa41a81898d83e71979c86c52
for lang in de en; do
  ffmpeg -v error -i "$lang.mp3" -ar 16000 -ac 1 -c:a pcm_s16le "$lang.wav"
done

while read -r clip source digest; do
  fetch source.wav "$source" "$digest"
  ffmpeg -nostdin -v error -i source.wav -ar 16000 -ac 1 -c:a pcm_s16le "$clip.wav"
done </probe/samples.txt
ffmpeg -v error -f lavfi -i anullsrc=r=16000:cl=mono -t 8 silence.wav
ffmpeg -v error -i de.wav -i en.wav -filter_complex 'concat=n=2:v=0:a=1' mixed.wav
ffmpeg -v error -i de.wav -f lavfi -i anoisesrc=seed=42:amplitude=0.03:r=16000 -filter_complex 'amix=duration=first:normalize=0' noise.wav

printf "file '%s.wav'\n" de en de1 en1 de3 en4 de4 en6 noise de5 en3 >cycle.txt
ffmpeg -nostdin -v error -f concat -safe 1 -i cycle.txt -af apad -t 60 cycle.wav
make_recording() {
  local minutes=$1 output=$2
  {
    for ((i=1; i<minutes; i++)); do echo 'file cycle.wav'; done
    echo 'file de6.wav'
    echo 'file en5.wav'
    echo 'file cycle.wav'
  } >recording.txt
  ffmpeg -nostdin -v error -f concat -safe 1 -i recording.txt -t "$((minutes * 60))" "$output.wav"
}
make_recording 5 five

engine_ns() {
  awk '/^drm-engine-(render|compute|gfx):/ {total += $2} END {printf "%.0f", total}' /proc/"$pid"/fdinfo/*
}

request() {
  local pass=$1 clip=$2 lang=$3 duration elapsed
  duration=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$clip.wav")
  elapsed=$(curl -fsS --max-time 120 -F "language=$lang" -F response_format=text -F "file=@$clip.wav" \
    -o transcript -w '%{time_total}' "$url/v1/audio/transcriptions")
  printf 'result model=%s pass=%s clip=%s audio_s=%s elapsed_s=%s text=' "$model" "$pass" "$clip" "$duration" "$elapsed"
  tr '\r\n' '  ' < transcript
  echo
  if [[ $pass == warm2 ]]; then
    case $clip in
      de) grep -qi 'Regenbogen' transcript || missed=1 ;;
      en) grep -qi 'rainbow' transcript || missed=1 ;;
    esac
  fi
}

long_request() {
  local clip=$1 minutes=$2 elapsed
  elapsed=$(curl -fsS --max-time 2700 -F language=auto -F response_format=text -F chunk_seconds=30 \
    -F "file=@$clip.wav" -o transcript -w '%{time_total}' "$url/v1/audio/transcriptions")
  printf 'long model=%s minutes=%s elapsed_s=%s ' "$model" "$minutes" "$elapsed"
  awk '{for (i=1;i<=NF;i++) {w=tolower($i); de+=w~/regenbogen/; en+=w~/rainbow/; marker+=w~/tina/}} END {print "regenbogen="de+0,"rainbow="en+0,"tina="marker+0}' transcript
  tail -c 1024 transcript
  echo
  if ! grep -qi tina transcript || ! grep -qi rainbow transcript || ! grep -qi regenbogen transcript; then
    echo "incomplete language or end marker coverage: $clip"
    missed=1
  fi
}

endurance() {
  local api=$url/v1/audio/transcriptions
  curl --parallel --parallel-max 2 --fail-early \
    -fsS --max-time 120 -F language=de -F response_format=text -F file=@de.wav -o concurrent-de -w 'concurrent de %{time_total}\n' "$api" --next \
    -fsS --max-time 120 -F language=en -F response_format=text -F file=@en.wav -o concurrent-en -w 'concurrent en %{time_total}\n' "$api"
  grep -qi regenbogen concurrent-de
  grep -qi rainbow concurrent-en
  long_request five 5
  if [[ $driver == radeon && $model == nano ]]; then
    make_recording 240 fourhours
    long_request fourhours 240
    rm -f fourhours.wav
  fi
}

benchmark() {
  export HOME=$work XDG_CACHE_HOME=$work/cache TMPDIR=$work
  echo "start model=$model backend=$backend"
  file=$work/${path##*/}
  fetch "$file" "https://huggingface.co/$path" "$sha"
  launched=$SECONDS
  start=$EPOCHREALTIME
  crispasr --server --backend "$backend" --gpu-backend vulkan -m "$file" --host 127.0.0.1 --port 8080 -t 2 -nt -nf -bo 1 >server.log 2>&1 &
  pid=$!
  trap 'kill -KILL "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; tail -30 server.log' EXIT
  url=http://127.0.0.1:8080
  until curl -fs --max-time 2 "$url/health" >health; do
    kill -0 "$pid"
    (( SECONDS - launched < 240 )) || exit 1
    sleep 0.2
  done
  awk -v start="$start" -v end="$EPOCHREALTIME" 'BEGIN {print "startup_seconds", end-start}'
  cat health
  echo
  grep -Fq "\"$backend\"" health
  missed=0
  before=$(engine_ns)
  for pass in first warm1 warm2; do
    request "$pass" de de
    request "$pass" en en
  done
  after=$(engine_ns)
  echo "engine_ns_before=$before engine_ns_after=$after"
  for clip in de{1..6} en{1..6}; do
    request speech "$clip" "${clip:0:2}"
  done
  request stress noise de
  request stress mixed auto
  request stress silence auto
  case $model in
    nano|parakeet) endurance ;;
  esac
  du -sh "$work"
  grep -E '^(VmHWM|VmRSS):' "/proc/$pid/status"
  grep -hE '^drm-(driver|engine-|memory-|resident-)' /proc/"$pid"/fdinfo/* || true
  (( after > before && missed == 0 ))
}

shift
remaining=$#
(( remaining > 0 ))
failed=0
while read -r model backend path sha; do
  [[ " $* " == *" $model "* ]] || continue
  work=$(mktemp -d /tmp/model.XXXXXXXX)
  remaining=$((remaining - 1))
  set +e
  (set -e; benchmark) </dev/null
  status=$?
  set -e
  rm -rf -- "$work"
  echo "finish model=$model status=$status"
  if (( status != 0 )); then failed=1; fi
done </probe/models.txt
(( remaining == 0 ))
exit "$failed"
