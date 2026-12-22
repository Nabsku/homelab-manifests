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
  curl -fsSL --proto '=https' --retry 2 --connect-timeout 15 --max-time 600 -o "$1" "$2"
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
rms() {
  ffmpeg -nostdin -i "$1" -af astats -f null - 2>&1 | awk '/RMS level dB:/ {v=$NF} END {if (!v) exit 1; print v}'
}
for lang in de en; do
  duration=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$lang.wav")
  ffmpeg -v error -f lavfi -i anoisesrc=seed=42:r=16000 -t "$duration" "$lang-white.wav"
  signal=$(rms "$lang.wav")
  noise=$(rms "$lang-white.wav")
  for snr in 5 15; do
    gain=$(awk -v s="$signal" -v n="$noise" -v r="$snr" 'BEGIN {print s-n-r}')
    ffmpeg -v error -i "$lang.wav" -i "$lang-white.wav" \
      -filter_complex "[1:a]volume=${gain}dB[n];[0:a][n]amix=duration=first" "$lang-noise-$snr.wav"
  done
done

make_recording() {
  local lang=$1 minutes=$2 marker=$3
  shift 3
  printf "file '%s.wav'\n" "$@" >clips.txt
  ffmpeg -nostdin -v error -f concat -safe 1 -i clips.txt -af apad -t 30 "$lang-block.wav"
  {
    for ((i=1; i<minutes*2; i++)); do echo "file $lang-block.wav"; done
    echo "file $marker.wav"
    echo "file $lang-block.wav"
  } >recording.txt
  ffmpeg -nostdin -v error -f concat -safe 1 -i recording.txt -t "$((minutes * 60))" "$lang-$minutes.wav"
  rm -f "$lang-block.wav"
}

make_recording de 5 de6 de de1 de3 de4
make_recording en 5 en5 en en1 en2 en3 en4 en6

engine_ns() {
  awk '/^drm-engine-(render|compute|gfx):/ {total += $2} END {printf "%.0f", total}' /proc/"$pid"/fdinfo/*
}

request() {
  local pass=$1 clip=$2 lang=$3 duration elapsed
  duration=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$clip.wav")
  elapsed=$(curl -fsS --max-time 120 -F "language=$lang" -F response_format=text -F "file=@$clip.wav" \
    -o transcript -w '%{time_total}' "$url/v1/audio/transcriptions")
  printf 'result model=%s pass=%s clip=%s language=%s audio_s=%s elapsed_s=%s text=' "$model" "$pass" "$clip" "$lang" "$duration" "$elapsed"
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
  local lang=$1 minutes=$2 elapsed word marker hits end
  case $lang in
    de) word=regenbogen; marker=tina ;;
    en) word=rainbow; marker=coat ;;
  esac
  elapsed=$(curl -fsS --max-time 2700 -F "language=$lang" -F response_format=text -F chunk_seconds=30 \
    -F "file=@$lang-$minutes.wav" -o transcript -w '%{time_total}' "$url/v1/audio/transcriptions")
  read -r hits end < <(awk -v word="$word" -v marker="$marker" '
    {for (i=1;i<=NF;i++) {w=tolower($i); hits+=w~word; end+=w~marker}}
    END {print hits+0, end+0}' transcript)
  echo "long model=$model language=$lang minutes=$minutes elapsed_s=$elapsed hits=$hits expected=$((minutes * 2)) end=$end"
  if (( hits != minutes * 2 || end != 1 )); then
    missed=1
    echo "marker mismatch model=$model language=$lang minutes=$minutes"
    tail -c 1024 transcript
    echo
  fi
  test -s transcript
}

benchmark() {
  export HOME=$work XDG_CACHE_HOME=$work/cache TMPDIR=$work
  echo "start model=$model backend=$backend"
  file=$work/${path##*/}
  fetch "$file" "https://huggingface.co/$path" "$sha"
  if [[ -n $tokenizer ]]; then
    fetch "$work/tokenizer.bin" "https://huggingface.co/$tokenizer" "$token_sha"
  fi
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
  languages=(de en)
  if [[ $model == moonshine ]]; then languages=(de); fi
  for pass in first warm1 warm2; do
    for lang in "${languages[@]}"; do request "$pass" "$lang" "$lang"; done
  done
  after=$(engine_ns)
  echo "engine_ns_before=$before engine_ns_after=$after"
  for lang in "${languages[@]}"; do
    for clip in "$lang"{1..6}; do request speech "$clip" "$lang"; done
    for snr in 5 15; do request noise "$lang-noise-$snr" "$lang"; done
    request silence silence "$lang"
    if [[ $model != granite ]]; then long_request "$lang" 5; fi
    if [[ $driver == radeon && $model == nano ]]; then
      case $lang in
        de) make_recording de 240 de6 de de1 de3 de4 ;;
        en) make_recording en 240 en5 en en1 en2 en3 en4 en6 ;;
      esac
      long_request "$lang" 240
      rm -f "$lang-240.wav"
    fi
  done
  du -sh "$work"
  grep -E '^(VmHWM|VmRSS):' "/proc/$pid/status"
  grep -hE '^drm-(driver|engine-|memory-|resident-)' /proc/"$pid"/fdinfo/* || true
  (( after > before && missed == 0 ))
}

shift
remaining=$#
(( remaining > 0 ))
failed=0
while read -r model backend path sha tokenizer token_sha; do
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
