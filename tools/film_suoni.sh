#!/bin/bash
# i campioni d'orchestra liberi (VSCO 2 Community Edition, CC0): elenco, poi solo quelli che servono, in flac
mkdir -p suoni; GIT_LFS_SKIP_SMUDGE=1 git clone -q --depth 1 --filter=blob:none --no-checkout https://github.com/sgossner/VSCO-2-CE /tmp/vsco; cd /tmp/vsco; git ls-tree -r -l HEAD > $OLDPWD/suoni/elenco.txt; cd $OLDPWD; wc -l suoni/elenco.txt
[ "$1" = elenco ] && exit 0
cd /tmp/vsco; git sparse-checkout set --no-cone $(cat $OLDPWD/tools/film_suoni.txt); git checkout -q; cd $OLDPWD; du -sh /tmp/vsco
find /tmp/vsco -iname '*.wav' -print0 | xargs -0 -P 4 -I{} sh -c 'o="suoni/$(echo "{}" | sed "s#/tmp/vsco/##; s#[ /]#_#g; s#\.wav\$##I").flac"; ffmpeg -y -loglevel error -i "{}" -ar 44100 -sample_fmt s16 "$o"'
cp /tmp/vsco/*.txt /tmp/vsco/*.md /tmp/vsco/LICENSE* suoni/ 2>/dev/null; ls suoni | wc -l; du -sh suoni
