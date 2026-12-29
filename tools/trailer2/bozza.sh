#!/bin/bash
# bozza.sh ripresa qualita larghezza altezza [punti] : la ripresa intera, in movimento, a bassa definizione
S=$1; cd /home/claude/film; export MESA_VK_WSI_PRESENT_MODE=immediate
T=$(cd /home/claude/lavoro/trailer2; python3 -c "
from scaletta import *
s=[x for x in S if x[0]=='$S'][0];print('%s=%.3f-%.3f'%('$S',max(s[1]-.09,0),s[1]+s[2]*BAR+.22))")
rm -rf /tmp/filmB; mkdir -p /tmp/filmB; printf "[display]\nwindow/size/viewport_width=$3\nwindow/size/viewport_height=$4\n" > override.cfg
timeout ${TMO:-560} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution $3x$4 --fixed-fps 24 --write-movie /tmp/filmB/f.png res://test/film.tscn -- scene=$S foto=0 q=$2 punti=${5:-1.0} dove=/tmp/filmB "tagli=$T" > /tmp/filmB/log 2>&1
rm -f override.cfg; DA=$(grep PIANO /tmp/filmB/log | head -1 | cut -d' ' -f2); A=$(grep FINO /tmp/filmB/log | head -1 | cut -d' ' -f2); grep "ERROR" /tmp/filmB/log | sort | uniq -c | head -4 | cut -c1-160; [ -z "$DA" ] && { echo niente; tail -4 /tmp/filmB/log | cut -c1-200; exit 1; }
ffmpeg -y -loglevel error -framerate 24 -start_number $DA -i /tmp/filmB/f%08d.png -frames:v $((A-DA)) -c:v libx264 -preset veryfast -crf 14 -pix_fmt yuv420p /tmp/w/bozza_$S.mp4; echo "$S $((A-DA)) fotogrammi"
