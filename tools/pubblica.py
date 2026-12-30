#!/usr/bin/env python3
"""Costruisce e pubblica Marea Arcana. Lo usa GitHub Actions a ogni push su main.

  pubblica.py prepara      scarica dall'ultima pubblicazione il manifesto e i file di base
  pubblica.py costruisci   crea dist/: eseguibile, patch e manifesto
  pubblica.py rilascia     carica dist/ nelle Release

Chi ha gia' il gioco scarica solo la patch (i file cambiati rispetto alla "base"). Se cambia il motore,
la cartella boot/ o project.godot, oppure la patch diventa troppo grossa, nasce una base nuova:
in quel caso il gioco sostituisce da solo il proprio eseguibile.
"""
import hashlib, json, os, pathlib, shutil, subprocess, sys, tarfile
R = pathlib.Path(__file__).resolve().parent.parent
PREV, DIST = R / 'build/prev', R / 'build/dist'
GODOT = os.environ.get('GODOT', 'godot')
BUILD = int(os.environ.get('GITHUB_RUN_NUMBER', os.environ.get('BUILD', '1')))
LIMITE = 400 << 20      # oltre, chi gioca riscarica il gioco intero (un giga e mezzo): conviene solo quando la patch e' davvero grossa

def esegui(*a, **k):
    print('+', ' '.join(map(str, a)), flush=True); return subprocess.run(list(map(str, a)), check=k.pop('check', True), **k)
def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
    return h.hexdigest()
def impronta():
    h = hashlib.sha256(os.environ.get('GODOT_VERSION', '4.7.2').encode())
    for p in ['project.godot', 'export_presets.cfg', 'boot/boot.gd', 'boot/boot.tscn', 'icons/icona.ico']:
        h.update((R / p).read_bytes().replace(b'\r\n', b'\n'))
    return h.hexdigest()[:10]
def godot(*a):
    r = esegui(GODOT, '--headless', '--path', R, *a, check=False, capture_output=True, text=True); t = r.stdout + r.stderr
    gravi = [l for l in t.split('\n') if 'SCRIPT ERROR' in l or 'Parse Error' in l or 'Failed to export' in l or 'export template' in l.lower() and 'error' in l.lower()]
    if r.returncode or gravi: print(t[-6000:]); sys.exit('Godot ha fallito: ' + ' '.join(map(str, a)))
def fogli(): godot('--script', 'res://tools/arr.gd')      # i fogli grandi dei materiali, gia' pronti per la scheda video (salta quelli che ci sono)
def voce(p): return {'file': p.name, 'sha256': sha(p), 'byte': p.stat().st_size}

def prepara():
    PREV.mkdir(parents=True, exist_ok=True)
    if esegui('gh', 'release', 'download', '-p', 'manifest.json', '-D', PREV, '--clobber', check=False).returncode: print('Prima pubblicazione'); return
    m = json.loads((PREV / 'manifest.json').read_text())
    if not m['base'].startswith(impronta()): print('Serve una base nuova'); return
    if esegui('gh', 'release', 'download', 'base-' + m['base'], '-D', PREV, '--clobber', check=False).returncode: return
    # stesse risorse importate della base: la patch contiene solo cio' che e' cambiato davvero
    if (PREV / 'importati.tar').exists():
        with tarfile.open(PREV / 'importati.tar') as t: t.extractall(R, filter='data')

def costruisci():
    shutil.rmtree(DIST, ignore_errors=True); DIST.mkdir(parents=True); v = (R / 'VERSIONE').read_text().strip(); versione = f'{v}.{BUILD}'
    m = json.loads((PREV / 'manifest.json').read_text()) if (PREV / 'manifest.json').exists() else {}
    fogli()
    base = m.get('base', ''); stessa = base.startswith(impronta()) and (PREV / 'base.pck').exists() and (PREV / 'MareaArcana.exe').exists()
    (R / 'versione.json').write_text(json.dumps({'versione': versione, 'build': BUILD}))
    if stessa:
        (R / 'boot/base.json').write_text(json.dumps({'base': base})); godot('--import'); godot('--export-patch', 'Windows', DIST / 'patch.pck', '--patches', PREV / 'base.pck')
        peso = (DIST / 'patch.pck').stat().st_size; print(f'Patch: {peso / 1048576:.2f} MB')
        if peso > LIMITE: stessa = False; (DIST / 'patch.pck').unlink()
        else: shutil.copy(PREV / 'MareaArcana.exe', DIST / 'MareaArcana.exe')
    if not stessa:
        base = f'{impronta()}-{BUILD}'; (R / 'boot/base.json').write_text(json.dumps({'base': base})); godot('--import'); godot('--export-release', 'Windows', DIST / 'MareaArcana.exe'); godot('--export-pack', 'Windows', DIST / 'base.pck')
        with tarfile.open(DIST / 'importati.tar', 'w') as t: t.add(R / '.godot/imported', '.godot/imported'); t.add(R / 'assets/arr', 'assets/arr')
    altri = [p.name for p in DIST.iterdir() if p.suffix.lower() == '.dll']
    if altri: sys.exit(f'Il gioco deve essere un solo file, ma ci sono {altri}')
    out = {'versione': versione, 'build': BUILD, 'base': base, 'patch': voce(DIST / 'patch.pck') if stessa else {'byte': 0}, 'exe': voce(DIST / 'MareaArcana.exe')}
    (DIST / 'manifest.json').write_text(json.dumps(out, indent=1)); print(json.dumps(out, indent=1))

def rilascia():
    m = json.loads((DIST / 'manifest.json').read_text()); nota = os.environ.get('NOTA', '').strip()[:9000]
    if (DIST / 'base.pck').exists():
        esegui('gh', 'release', 'create', 'base-' + m['base'], DIST / 'base.pck', DIST / 'importati.tar', DIST / 'MareaArcana.exe', '--prerelease', '--title', 'File di base ' + m['base'], '--notes', 'File tecnici per creare gli aggiornamenti. Per giocare scarica l\'ultima versione, non questa.')
    f = [DIST / 'MareaArcana.exe', DIST / 'manifest.json'] + ([DIST / 'patch.pck'] if (DIST / 'patch.pck').exists() else [])
    # prima in bozza, poi pubblica: nessuno vede mai una versione a meta'
    esegui('gh', 'release', 'create', 'v' + m['versione'], *f, '--draft', '--title', 'Marea Arcana ' + m['versione'], '--notes', f'Scarica **MareaArcana.exe** e aprilo. Chi ha già il gioco riceve l\'aggiornamento da solo al prossimo avvio.\n\n{nota}')
    esegui('gh', 'release', 'edit', 'v' + m['versione'], '--draft=false', '--latest')
    # tiene le ultime 5 versioni e le basi ancora in uso
    l = json.loads(esegui('gh', 'release', 'list', '-L', '100', '--json', 'tagName,createdAt', capture_output=True, text=True).stdout)
    for k in [x['tagName'] for x in sorted(l, key=lambda x: x['createdAt'], reverse=True) if x['tagName'].startswith('v')][5:] + [x['tagName'] for x in l if x['tagName'].startswith('base-') and x['tagName'] != 'base-' + m['base']]:
        esegui('gh', 'release', 'delete', k, '--yes', '--cleanup-tag', check=False)

if __name__ == '__main__': {'prepara': prepara, 'costruisci': costruisci, 'rilascia': rilascia}[sys.argv[1]]()
