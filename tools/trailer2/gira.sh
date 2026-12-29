#!/bin/bash
# gira.sh scene foto q larghezza altezza : prove locali
cd /home/claude/film; echo 1000 > /proc/self/oom_score_adj 2>/dev/null; export MESA_VK_WSI_PRESENT_MODE=immediate
timeout ${TMO:-560} xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution ${4:-960}x${5:-408} --fixed-fps 24 res://test/film.tscn -- scene=$1 foto=$2 q=$3 dove=/tmp/film1 2>&1 | grep --line-buffered -v -E 'Godot Engine|^Vulkan|^\s*$|godot-cpu'
