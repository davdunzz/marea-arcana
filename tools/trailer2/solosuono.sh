#!/bin/bash
# solosuono.sh dB ripresa… : riascolta una ripresa a bassa definizione, col volume abbassato perche' non gratti
DB=$1; shift; cd /home/claude/film; export MESA_VK_WSI_PRESENT_MODE=immediate; O=/home/claude/lavoro/trailer2/suoni9
for S in "$@"; do
  T=$(cd /home/claude/lavoro/trailer2; python3 -c "
from scaletta import *
s=[x for x in S if x[0]=='$S'][0];print('%s=%.3f-%.3f'%('$S',max(s[1]-.09,0),s[1]+s[2]*BAR+.22))")
  rm -rf /tmp/filmS; mkdir -p /tmp/filmS
  timeout 900 xvfb-run -a -s "-screen 0 640x480x24" godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution 320x136 --fixed-fps 24 --write-movie /tmp/filmS/f.png res://test/film.tscn -- scene=$S foto=0 q=0 punti=0.5 dove=/tmp/filmS "tagli=$T" solosuono=$DB > /tmp/filmS/log 2>&1
  DA=$(grep PIANO /tmp/filmS/log | head -1 | cut -d' ' -f2); A=$(grep FINO /tmp/filmS/log | head -1 | cut -d' ' -f2); [ -z "$DA" ] && { echo "$S: niente"; tail -5 /tmp/filmS/log | cut -c1-200; continue; }
  ffmpeg -y -loglevel error -ss $(python3 -c "print($DA/24)") -t $(python3 -c "print(($A-$DA)/24)") -i /tmp/filmS/f.wav $O/$S.wav
  grep PIANO /tmp/filmS/log | head -1 | awk '{print "{\"t0\": " $5 "}"}' > $O/$S.json
  echo "$S: $((A-DA)) fotogrammi, picco $(python3 -c "
import soundfile as sf,numpy as np;x,r=sf.read('$O/$S.wav');print('%.2f'%np.abs(x).max(),'%.2f s'%(len(x)/r))") $(cat $O/$S.json)"
done
