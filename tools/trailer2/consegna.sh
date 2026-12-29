#!/bin/bash
# consegna.sh A|C|B|unisci : le due copie (1080p piena, 720p leggera), a pezzi: A prima della luce, B la luce, C dopo; poi si uniscono senza ricomprimere
cd /home/claude/lavoro/trailer2; mkdir -p consegna pezzi; C0="-color_primaries bt709 -color_trc bt709 -colorspace bt709 -pix_fmt yuv420p -r 24"; F="hqdn3d=2.2:1.8:7:6,scale=1280:720:flags=lanczos"
lista() { python3 - $1 <<'P'
import sys;sys.path.insert(0,'/home/claude/lavoro/trailer2')
from scaletta import *
n=[s[0] for s in S];i=n.index('lux');v={'A':n[:i],'B':['lux'],'C':n[i+1:]}[sys.argv[1]];open(Q+'pezzi/'+sys.argv[1]+'.txt','w').write(''.join("file '%sscene/%s.mp4'\n"%(Q,x) for x in v))
P
}
if [ "$1" != unisci ]; then p=$1; lista $p; IN="-f concat -safe 0 -i pezzi/$p.txt"
  ffmpeg -y -loglevel error $IN -an -c:v libx264 -preset slow -b:v 9400k -maxrate 16M -bufsize 24M -g 48 $C0 -pass 1 -passlogfile /tmp/w/a$p -f null /dev/null
  ffmpeg -y -loglevel error $IN -an -c:v libx264 -preset slow -b:v 9400k -maxrate 16M -bufsize 24M -g 48 $C0 -pass 2 -passlogfile /tmp/w/a$p pezzi/pieno_$p.mp4
  ffmpeg -y -loglevel error $IN -vf "$F" -an -c:v libx264 -preset slow -b:v 1200k -maxrate 2600k -bufsize 5M -g 72 $C0 -pass 1 -passlogfile /tmp/w/b$p -f null /dev/null
  ffmpeg -y -loglevel error $IN -vf "$F" -an -c:v libx264 -preset slow -b:v 1200k -maxrate 2600k -bufsize 5M -g 72 $C0 -pass 2 -passlogfile /tmp/w/b$p pezzi/leggero_$p.mp4
  ls -la pezzi/*_$p.mp4 | awk '{print $5,$9}'; exit 0; fi
for v in pieno:Marea-Arcana-Trailer.mp4:256k leggero:Marea-Arcana-Trailer-leggero.mp4:128k; do IFS=: read n o ab <<< "$v"
  printf "file '%s'\n" $PWD/pezzi/${n}_A.mp4 $PWD/pezzi/${n}_B.mp4 $PWD/pezzi/${n}_C.mp4 > pezzi/$n.txt
  ffmpeg -y -loglevel error -f concat -safe 0 -i pezzi/$n.txt -i suono.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a $ab -t 90 -movflags +faststart consegna/$o
  echo "$o $(stat -c %s consegna/$o | awk '{printf "%.1f MB",$1/1000000}') $(ffprobe -v error -select_streams v -show_entries stream=width,height,nb_frames -show_entries format=duration -of csv=p=0 consegna/$o | tr '\n' ' ')"; done
