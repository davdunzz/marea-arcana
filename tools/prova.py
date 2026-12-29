#!/usr/bin/env python3
"""Controlli automatici: prova.py script | storia | caso"""
import os, pathlib, re, subprocess, sys, tempfile, concurrent.futures as cf
R = pathlib.Path(__file__).resolve().parent.parent; G = os.environ.get('GODOT', 'godot')
# Nelle prove il gioco corre a centinaia di fotogrammi al secondo: Godot 4.7.2 butta i vecchi volumi dopo due fotogrammi, e se il filo
# dell'audio finto e' rimasto fermo proprio in quell'attimo legge memoria gia' liberata (AudioServer::_driver_process, a questo indirizzo).
# A velocita' normale due fotogrammi durano 30 millesimi e non succede. Solo questa caduta si riprova; tutte le altre restano errori.
FILO_AUDIO = '3b05157 (godot+3705157)'
def lancia(cmd, t):
    """lancia e raccoglie l'uscita; se resta fermo troppo a lungo lo dice, con le ultime righe, invece di sparire"""
    try:
        for giro in range(3):
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=t, env=casa()); o = r.stdout + r.stderr
            if r.returncode not in (-6, -11, 134) or FILO_AUDIO not in o: break
            print('nota: caduto il filo audio finto del motore, si riprova', cmd[-3:], flush=True)
        return r.returncode, o
    except subprocess.TimeoutExpired as e: return 99, ''.join(x.decode(errors='replace') if isinstance(x, bytes) else (x or '') for x in (e.stdout, e.stderr)) + f'\nPROBLEMA: fermo dopo {t} secondi'
def casa(): return {**os.environ, 'XDG_DATA_HOME': tempfile.mkdtemp()}      # ogni prova ha i suoi salvataggi
def gioca(da, a, *altro, seme=1, t=1500):
    codice, o = lancia([G, '--headless', '--path', str(R), '--fixed-fps', '60', '--audio-driver', 'Dummy', 'res://test/partita.tscn', '--', f'da={da}', f'a={a}', f'seme={seme}', *altro], t)
    err = sorted(set(re.findall(r'SCRIPT ERROR:.*', o))); ok = codice == 0 and 'problemi=0' in o and not err
    return ok, f'--- {da} -> {a}\n' + '\n'.join(l for l in o.split('\n') if l.startswith('[')) + '\n' + '\n'.join(err)
if sys.argv[1] == 'script':
    o = subprocess.run([G, '--headless', '--path', str(R), '--script', 'res://test/controlla.gd'], capture_output=True, text=True); t = o.stdout + o.stderr; print(t[-3000:]); bene = 'script ok' in t
    # l'inglese: ogni frase del gioco ha la sua traduzione, e quelle composte si riconoscono
    m = subprocess.run([sys.executable, str(R / 'tools/lingua.py'), 'manca'], capture_output=True, text=True); print(m.stdout[-1500:])
    o = subprocess.run([G, '--headless', '--path', str(R), '--script', 'res://test/lingua.gd'], capture_output=True, text=True); print('\n'.join(l for l in o.stdout.split('\n') if 'LINGUA' in l or 'DIVERSO' in l))
    import trappole; tr = trappole.main()      # gli else attaccati all'if sbagliato
    sys.exit(0 if bene and m.returncode == 0 and o.returncode == 0 and tr == 0 else 1)
if sys.argv[1] == 'caso':
    # menu, tasti e salvataggi come un giocatore vero, poi migliaia di prove con azioni a caso
    seme = os.environ.get('GITHUB_RUN_NUMBER', '1'); ok = True
    def una(q, passo=('--fixed-fps', '60')):
        codice, o = lancia([G, '--headless', '--path', str(R), *passo, '--audio-driver', 'Dummy', q[0], '--', *q[1:]], 1500); bene = codice == 0 and 'SCRIPT ERROR' not in o; t = '\n'.join(l for l in o.split('\n') if re.match(' *ok |PROB|FUZZ|VOCI|battute|dialogo|CICLO|RIPRESE3?|LOTTA|INCARICHI|FINE|tratti|uscita|SCRIPT ERROR|ERBA problemi|PASSO|VIVO|GUAIO|PASSANTI|cose da|LAVORI|allarme|VIE', l))
        return bene, t if bene else f'{t}\n--- {q} uscita {codice}\n' + '\n'.join(l for l in o.split('\n') if l.strip() and 'leaked' not in l)[-3500:]
    b, t = una(['res://test/ciclo.tscn']); print(t, flush=True); ok = b
    b, t = una(['res://test/voci.tscn'], ('--max-fps', '60')); print(t, flush=True); ok = ok and b      # le voci, a velocita' vera
    import insieme; print('insieme (due giochi veri collegati)', flush=True); ok = insieme.main() == 0 and ok; print('insieme (in quattro)', flush=True); ok = insieme.main(4) == 0 and ok
    with cf.ThreadPoolExecutor(int(os.environ.get('INSIEME', '3'))) as ex:
        for b, t in ex.map(una, [['res://test/camminate.tscn', 'caso=25'], ['res://test/riprese.tscn'], ['res://test/riprese3.tscn'], ['res://test/lotta.tscn'], ['res://test/incarichi.tscn'], ['res://test/erba.tscn'], ['res://test/vivo.tscn'], ['res://test/erbe.tscn'], ['res://test/lavori.tscn'], ['res://test/vie.tscn'], ['res://test/partita.tscn', 'da=libero', 'a=libero', 'extra=1', 'ricordi=1']] + [['res://test/fuzz.tscn', f'mappa={m}', f'prove={n}', f'seme={seme}{k}'] for m, n, k in (('isola', 400, 1), ('brumaria', 400, 2), ('brumaria', 400, 3), ('scuola', 150, 0), ('scuola', 150, 7), ('scuola', 150, 10), ('arcipelago', 260, 4), ('arcipelago', 260, 8), ('arcipelago', 260, 11))]): print(t, flush=True); ok = ok and b
    sys.exit(0 if ok else 1)
giri = [('risveglio', 'approdo'), ('varco', 'elio'), ('elio', 'ortica'), ('ortica', 'cancello'), ('cancello', 'risveglio2'),
        ('risveglio2', 'volo'), ('volo', 'tracce'), ('tracce', 'eudora2'), ('eudora2', 'scafo3'),      # Libro Secondo: scuola, mistero, cripta
        ('brezza3', 'tre_isole'), ('tre_isole', 'sirene3'), ('sirene3', 'muta3'), ('muta3', 'libero3'),      # Libro Terzo: le isole, il mare, la Muta, e ritorno
        ('risveglio', 'elio', 'giro=1'),      # il nuovo giro: si riparte con gli incantesimi e nemici piu' forti
        ('libero', 'libero', 'extra=1')]      # figurine, rane, lettere, circolo dei duelli, lezioni rifatte
ok = True
with cf.ThreadPoolExecutor(int(os.environ.get('INSIEME', '3'))) as ex:
    for b, t in ex.map(lambda q: gioca(*q), giri): print(t, flush=True); ok = ok and b
sys.exit(0 if ok else 1)
