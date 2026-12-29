#!/bin/bash
# le riprese su un computer di GitHub: film_ci.sh scene foto qualita
SCENE=$1; FOTO=$2; Q=$3; RIS=${4:-1920x816}; PEZZO=${5:-0/1}; TAGLI=$6; mkdir -p fuori; export LP_NUM_THREADS=4 MESA_VK_WSI_PRESENT_MODE=immediate
printf "[display]\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\n" ${RIS%x*} ${RIS#*x} > override.cfg
vai() { xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution $RIS --fixed-fps 24 "$@" 2>&1 | grep --line-buffered -v -E '^\s*$' ; }
if [ "$FOTO" = banco ]; then vai res://test/film.tscn -- scene=$SCENE foto=0 q=$Q dove=/tmp/film banco=1 | tee fuori/banco.log | grep "BANCO\|SCRIPT"; exit 0; fi
if [ "$FOTO" != 0 ]; then
  rm -rf /tmp/film; mkdir -p /tmp/film; vai res://test/film.tscn -- scene=$SCENE foto=$FOTO q=$Q dove=/tmp/film > fuori/diario.log; cp /tmp/film/*.jpg fuori/; grep -E "SCENA|APERTA|FATTA|FINE|MEMORIA|SCIA|ERROR|kill" fuori/diario.log | head -60; exit 0
fi
for S in ${SCENE//,/ }; do
  rm -rf /tmp/film; mkdir -p /tmp/film; date +%H:%M:%S; vai --write-movie /tmp/film/f.png res://test/film.tscn -- scene=$S foto=0 q=$Q dove=/tmp/film pezzo=$PEZZO "tagli=$TAGLI" > fuori/$S.log
  P=""; [ "$PEZZO" != 0/1 ] && P="-${PEZZO%/*}"
  grep -E "APERTA|PIANO|FINO|FATTA|FINE|MEMORIA|SCIA|ERROR" fuori/$S.log | head -30; DA=$(grep PIANO fuori/$S.log | head -1 | cut -d' ' -f2); A=$(grep FINO fuori/$S.log | head -1 | cut -d' ' -f2); N=$((A-DA)); echo "$S: da $DA, $N fotogrammi"; [ -z "$DA" ] && continue
  ffmpeg -y -loglevel error -framerate 24 -start_number $DA -i /tmp/film/f%08d.png -frames:v $N -c:v libx264 -preset medium -crf 9 -pix_fmt yuv444p fuori/$S$P.tmp.mp4 && mv fuori/$S$P.tmp.mp4 fuori/$S$P.mp4
  ffmpeg -y -loglevel error -ss $(python3 -c "print($DA/24)") -t $(python3 -c "print($N/24)") -i /tmp/film/f.wav fuori/$S$P.wav
  grep PIANO fuori/$S.log | head -1 | awk '{print "{\"t0\": " $5 "}"}' > fuori/$S$P.json
  ls -la fuori/$S.*; date +%H:%M:%S
done
