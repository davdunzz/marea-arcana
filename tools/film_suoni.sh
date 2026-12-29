#!/bin/bash
# i campioni d'orchestra liberi (VSCO 2 Community Edition, CC0): solo quelli che servono, accorciati
Q=$PWD; mkdir -p suoni; git clone -q --depth 1 --filter=blob:none --no-checkout https://github.com/sgossner/VSCO-2-CE /tmp/vsco && cd /tmp/vsco || exit 1
git ls-tree -r --name-only -z HEAD | tr '\0' '\n' | grep -E -f "$Q/tools/film_suoni.txt" | grep -i '\.wav$' > /tmp/scelti.txt; wc -l /tmp/scelti.txt
tr '\n' '\0' < /tmp/scelti.txt > /tmp/scelti0; git --literal-pathspecs checkout HEAD --pathspec-from-file=/tmp/scelti0 --pathspec-file-nul; git --literal-pathspecs checkout HEAD -- LICENSE README.md; du -sh --exclude=.git /tmp/vsco; cp LICENSE README.md "$Q/suoni/"
cat > /tmp/uno.sh <<'F'
o="$2/suoni/$(echo "$1" | sed 's#[ /]#_#g; s#\.[wW][aA][vV]$##').ogg"; ffmpeg -nostdin -y -loglevel error -i "/tmp/vsco/$1" -t 8 -ar 44100 -c:a libvorbis -q:a 8 "$o"
F
tr '\n' '\0' < /tmp/scelti.txt | xargs -0 -P 4 -I{} bash /tmp/uno.sh {} "$Q"; ls "$Q/suoni" | wc -l; du -sh "$Q/suoni"
