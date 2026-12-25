#!/usr/bin/env python3
"""Controlli automatici: prova.py script | storia | caso"""
import os, pathlib, re, subprocess, sys, concurrent.futures as cf
R = pathlib.Path(__file__).resolve().parent.parent; G = os.environ.get('GODOT', 'godot')
def gioca(da, a, seme=1, t=1500):
    r = subprocess.run([G, '--headless', '--path', str(R), '--fixed-fps', '60', '--audio-driver', 'Dummy', 'res://test/partita.tscn', '--', f'da={da}', f'a={a}', f'seme={seme}'], capture_output=True, text=True, timeout=t); o = r.stdout + r.stderr
    err = sorted(set(re.findall(r'SCRIPT ERROR:.*', o))); ok = r.returncode == 0 and 'problemi=0' in o and not err
    return ok, f'--- {da} -> {a}\n' + '\n'.join(l for l in o.split('\n') if l.startswith('[')) + '\n' + '\n'.join(err)
if sys.argv[1] == 'script':
    o = subprocess.run([G, '--headless', '--path', str(R), '--script', 'res://test/controlla.gd'], capture_output=True, text=True); t = o.stdout + o.stderr; print(t[-3000:]); sys.exit(0 if 'script ok' in t else 1)
if sys.argv[1] == 'caso':
    # menu, tasti e salvataggi come un giocatore vero, poi migliaia di prove con azioni a caso
    seme = os.environ.get('GITHUB_RUN_NUMBER', '1'); ok = True
    def una(q):
        r = subprocess.run([G, '--headless', '--path', str(R), '--fixed-fps', '60', '--audio-driver', 'Dummy', q[0], '--', *q[1:]], capture_output=True, text=True, timeout=1500); o = r.stdout + r.stderr; return r.returncode == 0 and 'SCRIPT ERROR' not in o, '\n'.join(l for l in o.split('\n') if re.match('ok |PROB|FUZZ|CICLO|FINE|tratti|uscita|SCRIPT ERROR', l))
    b, t = una(['res://test/ciclo.tscn']); print(t, flush=True); ok = b
    with cf.ThreadPoolExecutor(3) as ex:
        for b, t in ex.map(una, [['res://test/camminate.tscn', 'caso=25']] + [['res://test/fuzz.tscn', f'mappa={m}', f'prove={n}', f'seme={seme}{k}'] for m, n, k in (('isola', 400, 1), ('brumaria', 400, 2), ('brumaria', 400, 3), ('scuola', 150, 0), ('scuola', 150, 7), ('scuola', 150, 10))]): print(t, flush=True); ok = ok and b
    sys.exit(0 if ok else 1)
giri = [('risveglio', 'approdo'), ('varco', 'elio'), ('elio', 'ortica'), ('ortica', 'cancello'), ('cancello', 'risveglio2'),
        ('risveglio2', 'volo'), ('volo', 'tracce'), ('tracce', 'eudora2'), ('eudora2', 'libero')]      # Libro Secondo: scuola, mistero, cripta
ok = True
with cf.ThreadPoolExecutor(int(os.environ.get('INSIEME', '3'))) as ex:
    for b, t in ex.map(lambda q: gioca(*q), giri): print(t, flush=True); ok = ok and b
sys.exit(0 if ok else 1)
