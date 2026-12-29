#!/bin/bash
# scarica.sh run : prende i risultati finiti e non ancora presi
mkdir -p /tmp/w/a; for l in $(gh api "repos/davdunzz/marea-arcana/actions/runs/$1/artifacts?per_page=100" --jq '.artifacts[]|select(.name|startswith("film-"))|"\(.id)=\(.name)"'); do id=${l%%=*}; n=${l#*=}; d=/tmp/w/a/$1/$n; [ -d "$d" ] && continue; mkdir -p "$d"; gh api repos/davdunzz/marea-arcana/actions/artifacts/$id/zip > /tmp/w/x.zip && unzip -q -o /tmp/w/x.zip -d "$d" && echo "$n: $(ls $d | tr '\n' ' ')"; done
