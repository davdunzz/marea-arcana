#!/usr/bin/env python3
"""Controlli automatici: prova.py script | storia"""
import os, pathlib, re, subprocess, sys, concurrent.futures as cf
R = pathlib.Path(__file__).resolve().parent.parent; G = os.environ.get('GODOT', 'godot')
def gioca(da, a, seme=1, t=1500):
    r = subprocess.run([G, '--headless', '--path', str(R), '--fixed-fps', '60', '--audio-driver', 'Dummy', 'res://test/partita.tscn', '--', f'da={da}', f'a={a}', f'seme={seme}'], capture_output=True, text=True, timeout=t); o = r.stdout + r.stderr
    err = sorted(set(re.findall(r'SCRIPT ERROR:.*', o))); ok = r.returncode == 0 and 'problemi=0' in o and not err
    return ok, f'--- {da} -> {a}\n' + '\n'.join(l for l in o.split('\n') if l.startswith('[')) + '\n' + '\n'.join(err)
if sys.argv[1] == 'script':
    o = subprocess.run([G, '--headless', '--path', str(R), '--script', 'res://test/controlla.gd'], capture_output=True, text=True); t = o.stdout + o.stderr; print(t[-3000:]); sys.exit(0 if 'script ok' in t else 1)
giri = [('risveglio', 'approdo'), ('varco', 'elio'), ('elio', 'ortica'), ('ortica', 'cancello'), ('cancello', 'libero')]; ok = True
with cf.ThreadPoolExecutor(int(os.environ.get('INSIEME', '3'))) as ex:
    for b, t in ex.map(lambda q: gioca(*q), giri): print(t, flush=True); ok = ok and b
sys.exit(0 if ok else 1)
