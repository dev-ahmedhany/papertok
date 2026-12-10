#!/bin/bash
# Render the install video from one or more recorded parts.
#   ./render.sh part1 [part2]      → out/install-video.mp4 + out/chapters.txt + out/narration.txt
# Needs: part*.cast + part*.steps.json here (copied from cx53 /home/student), agg, ffmpeg, node (caps.mjs already run).
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out work
FPS=30
TERM_Y=118
concat_list=work/concat.txt; : > "$concat_list"

# 4 s intro card
ffmpeg -loglevel error -y -loop 1 -t 4 -i caps/intro.png -vf "fps=$FPS,format=yuv420p" -c:v libx264 -crf 20 work/intro.mp4
echo "file 'intro.mp4'" >> "$concat_list"
offset=4
chapters="0:00 Intro"
narr="[0:00] $(python3 -c "import json;print(json.load(open('narration-ar.json'))['intro'])")"

for part in "$@"; do
  python3 compress.py "install-$part.cast" "install-$part.steps.json" "work/$part.cast" "work/$part.steps.json"
  agg --theme github-dark --font-size 21 --line-height 1.35 --idle-time-limit 100 --fps-cap $FPS --last-frame-duration 1 "work/$part.cast" "work/$part.gif" >/dev/null
  # one overlay per step, enabled from its start to the next step's start
  inputs=(-f lavfi -i "color=c=0x04151a:s=1920x1080:r=$FPS" -i "work/$part.gif")
  filter="[1:v]fps=$FPS[t];[0:v][t]overlay=(W-w)/2:$TERM_Y:shortest=1[v0]"
  n=0; idx=2
  python3 -c "
import json
s=[x for x in json.load(open('work/$part.steps.json')) if 't' in x]
for a,b in zip(s, s[1:]):
    if a['key']!='end': print(a['key'], a['t'], b['t'])
" > work/rows.txt
  while read -r key a b; do
    inputs+=(-i "caps/$key.png")
    filter="$filter;[v$n][$idx:v]overlay=0:0:enable='between(t,$a,$b)'[v$((n+1))]"
    n=$((n+1)); idx=$((idx+1))
    ts=$(python3 -c "t=$offset+$a; print(f'{int(t//60)}:{int(t%60):02d}')")
    title=$(python3 -c "import json;print(json.load(open('captions.json'))['$key']['title'])")
    num=$(python3 -c "import json;print(json.load(open('captions.json'))['$key']['n'])")
    chapters="$chapters
$ts $num. $title"
    narr="$narr

[$ts] $(python3 -c "import json;print(json.load(open('narration-ar.json'))['$key'])")"
  done < work/rows.txt
  ffmpeg -loglevel error -y "${inputs[@]}" -filter_complex "$filter;[v$n]format=yuv420p[out]" -map "[out]" -c:v libx264 -crf 20 -preset medium "work/$part.mp4"
  echo "file '$part.mp4'" >> "$concat_list"
  dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "work/$part.mp4")
  offset=$(python3 -c "print($offset+$dur)")
done

ffmpeg -loglevel error -y -loop 1 -t 4 -i caps/outro.png -vf "fps=$FPS,format=yuv420p" -c:v libx264 -crf 20 work/outro.mp4
echo "file 'outro.mp4'" >> "$concat_list"
ffmpeg -loglevel error -y -f concat -safe 0 -i "$concat_list" -c copy -movflags +faststart out/install-video.mp4
ts=$(python3 -c "t=$offset; print(f'{int(t//60)}:{int(t%60):02d}')")
printf '%s\n%s Ready\n' "$chapters" "$ts" > out/chapters.txt
printf '%s\n\n[%s] %s\n' "$narr" "$ts" "$(python3 -c "import json;print(json.load(open('narration-ar.json'))['outro'])")" > out/narration-ar.txt
ls -la out; cat out/chapters.txt
