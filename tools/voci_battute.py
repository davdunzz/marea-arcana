"""Mette insieme l'elenco delle battute: dalle note delle prove, e dai testi per quello che le prove non fanno dire."""
import json, glob, re, os, subprocess, sys, hashlib
from voci_cast import CAST, PERSONE, QUI
V = os.environ.get('VOCI', '/home/claude/voci'); L = V + '/lavoro'
CHI = json.loads(re.search(r'const CHI := (\{.*?\})', open(QUI + '/game/persone.gd').read(), re.S).group(1))
NOMI = {'Diario': 'diario', 'Narratore': 'narratore', 'Specchio': 'specchio', 'Cenerina': 'cenerina', 'Primo Silente': 'silente', '???': 'silente', 'Aurelio': 'aurelio', "L'Ultima Porta": 'porta', 'Marea': 'marea', 'Marea (dal faro)': 'marea_mare', 'Marea (lontana)': 'marea_mare',
 'Una sirena': 'sirena', 'La tartaruga': 'tartaruga', 'Dondola': 'tartaruga', 'Una voce, da sotto': 'tartaruga', 'La Muta': 'muta', 'Nico (conchiglia)': 'nico_c', 'Viola (conchiglia)': 'viola_c', 'Una voce lontana': 'lontana', 'Una voce': 'lontana', 'Ferruccio': 'ferruccio', 'Calderone': 'calderone',
 'Una rana': 'rana', 'Livio': 'livio', 'Livio Corvara': 'livio', 'Nico': 'nico', 'Viola': 'viola', 'Bianca': 'bianca', 'Kofi': 'kofi', 'Orso': 'orso', 'Tommaso': 'tommaso', 'Tommaso, prefetto': 'tommaso', 'Capitana Brezza': 'brezza', 'Mastro Olmo': 'olmo', 'Maestra Tramontana': 'nives', 'Ortica': 'ortica', 'Elio': 'elio', 'Fratello Anselmo': 'monaco',
 'Comandante Ostro': 'ostro', 'Mastra Ampolla': 'ampolla', 'Pulce': 'bimba', 'Alba': 'bimba', 'Il quadro': 'narratore', 'Bastone': 'affogato1', 'Fiammetta': 'fiammetta', 'Preside Eudora': 'eudora', 'Professor Silvano': 'silvano', 'Quinto Sottovoce': 'quinto', 'Tobia': 'tobia', 'Ritratto': 'quadro', 'Nonna Sarda': 'sarda', 'Tonno': 'tonno', 'Mastra Girandola': 'girandola', 'Pippo': 'pippo', 'Mastro Tizzo': 'tizzo', 'Nonna Ghianda': 'ghianda', 'Maestro Gnomone': 'gnomone', 'La piccola Mattina': 'mattina', 'Nonno Bussola': 'bussola', 'La quercia': 'porta'}
GENTE = re.compile(r'^(gen\d+|sala\d+|st\d)$')      # studenti senza nome: di ogni frase basta una voce di ragazzo e una di ragazza

def hash_(t): return hashlib.md5(t.encode()).hexdigest()
def persona(i, mod):
    for k in (CHI.get(i, i), CHI.get(mod, mod)):
        if k in PERSONE: return k
    return ''
def _godot(corpo):
    p = '/tmp/voci_dump.gd'; open(p, 'w').write('extends SceneTree\nfunc _init() -> void:\n' + corpo + '\n\tquit()\n'); o = subprocess.run(['godot', '--headless', '--path', QUI, '-s', p], capture_output=True, text=True).stdout; return json.loads(o[o.index('@@') + 2:o.rindex('@@')])
def righe(v):
    if isinstance(v, str): yield None, v
    elif isinstance(v, list):
        if len(v) == 2 and all(isinstance(x, str) for x in v) and len(v[0]) < 26 and v[0][:1].isupper() and not v[0].endswith(('.', '!', '?', '…')): yield v[0], v[1]
        else:
            for x in v: yield from righe(x)
    elif isinstance(v, dict):
        for x in v.values(): yield from righe(x)

def raccogli():
    """[voce, testo com'e' nel gioco], e chi -> voce"""
    note = {}
    for f in glob.glob(L + '/note*/*.json'): note.update(json.load(open(f)))
    chi = dict(NOMI); B = set(); gente = {}; uno = {}; ignoti = set()
    for c, i, nome, mod, sc, tipo, t, *_ in note.values():
        if c == 'Tu' or c.startswith('Giorno ') or c in ('Messaggio', 'Avviso'): B.add(('tu', t)); continue
        if i:
            p = persona(i, mod); v = p if p in CAST else ''
            if not v: ignoti.add((c, i, mod)); continue
            if GENTE.match(i) or v.startswith('st_'): gente.setdefault((t, PERSONE[v]['testa']['sesso']), set()).add(v); uno.setdefault((i, v), set()).add(t); continue
            if nome not in chi: chi[nome] = v
        else:
            v = chi.get(c)
            if not v: ignoti.add((c, i, mod)); continue
        B.add((v, t))
    for k in PERSONE:
        if k in CAST: chi["p:" + k] = k
    for (t, s), vv in sorted(gente.items()): vv = sorted(vv); B.add((vv[sum(map(ord, t)) % len(vv)], t))
    for (i, v), tt in sorted(uno.items()):      # ma nessuno resta quasi muto: almeno tre frasi per uno
        tt = sorted((t for t in tt if re.search('[a-z]', t)), key=lambda t: hash_(i + t)); ha = sum((v, t) in B for t in tt)
        for t in tt:
            if ha >= 3: break
            if (v, t) not in B: B.add((v, t)); ha += 1
    # quello che nelle prove non si sente
    C = json.load(open(L + '/costanti.json')); T, T2, T3 = C['testi'], C['testi2'], C['testi3']
    def piu(v, *x):
        for q in x:
            for c, t in righe(q):
                w = ('tu' if c == 'Tu' or c.startswith('Giorno ') else chi.get(c, '')) if c else v
                if not w: ignoti.add((c, '', t[:30])); continue
                B.add((w, t))
    piu('narratore', T['INTRO'], T['TRAVERSATA'], T['VISIONE'], T['FINALE'][:-1], T2['APERTURA'], T2['NOTTE'], T2['NOMI_SERA'], T2['FINALE'][:-1], T2['QUADRO_VUOTO'], T2['QUADRO_PIENO'], T3['PONTE'], T3['TRAVERSATA'], T3['RITORNO'], T3['ANDATA'], T3['FINALE'][:-1])
    piu('diario', T['DIARIO'], T['SPRONI'], T['LIBERO'], T2['DIARIO'], T2['SPRONI'], T2['LIBERO'], T2['SCALA_NO'], T2['BUSSA_NO'], T2['FINALE_DIARIO'], T3['DIARIO'], T3['SPRONI'], T3['LIBERO'], T3['MUTA_FASI'], T3['VOCI_NO'], T3['FINALE_DIARIO'], T3['ISOLA_FATTA'])
    piu('olmo', [x[1] for x in T['BACCHETTE']], [x[1] for x in T3['POLENE']]); piu('specchio', [x[0] for x in T['SPECCHIO']]); piu('sirena', T3['VOCI'], T3['SIRENE_1'], T3['SIRENE_2'], T3['SIRENE_MIO'], T3['SIRENE_NESSUNO']); piu('silente', T2['CHIAMALO_NO'], T2['AURELIO_FASI']); piu('ampolla', T3['VETRO_NO'], T3['VETRO_SI']); piu('tu', T3['BOTTIGLIE'])
    piu('marea', T3['BOTTIGLIE_FINE'], T3['NOME_TACCIO'], T3['NOME_DICO'], T3['NOME_BELLO'], T3['MAREA_DOPO'], T3['MAREA_5']); piu('', T3['AIUTI']); piu('monaco', T2['STELLE_FRASI'])
    for q, r in T3['FESTA'].items(): piu({'isolano1': 'isolano1', 'isolano2': 'isolano2', 'ostro': 'ostro'}.get(q, q) if q in CAST else chi.get(q, q), r)
    for d in T2['DUELLANTI']: chi.setdefault(d['nome'], persona(d['id'], d['mod']) or d['id']); piu(chi[d['nome']], d['frase'], d['fine'])
    for v, r in _godot('''	var T = load("res://game/testi.gd"); var T2 = load("res://game/testi2.gd"); var o := []
	for c in T.CASE: o.append(["eudora", T.eudora_2("@", c[0])]); o.append(["eudora", T2.festa_2(c[0], "@")])
	o.append(["porta", T2.porta_2("@")]); o.append(["tu", load("res://game/gioco.gd").BOTTIGLIE]); print("@@", JSON.stringify(o), "@@")'''): piu(v, r)
    # il mondo da toccare: chi sta dietro le porte, chi passa per strada, il diario di chi fruga
    for v, r in _godot('''	var T = load("res://game/testi_vivo.gd"); var o := []
	for k in T.PORTE: o.append([k, T.PORTE[k]])
	for k in T.STRADA: o.append([k, T.STRADA[k]])
	for k in T.ORTO: o.append([k, [T.ORTO[k], ""]])
	o.append(["diario", T.CAREZZE.values() + T.FONTANA + T.FRUGA + [T.PANCA, T.CAMPANA, T.ROTTO]]); print("@@", JSON.stringify(o), "@@")'''):
        for t in r:
            if t: B.add((v, t))
    # i lavori delle bacheche
    for v, r in _godot('''	var T = load("res://game/testi_lavori.gd"); var V = load("res://game/testi_vivo.gd").VOCI; var o := []
	for k in T.GRAZIE: o.append([k, [T.GRAZIE[k]]])
	for k in V: o.append([k, T.SALUTI + T.ASSALTO_GENTE])
	for i in 4: o.append([["teo", "bimba"][i % 2], [T.BIMBI_RIDE[i], T.BIMBI_PRESO[i]]])
	o.append(["diario", T.TARDI.values() + T.ASSALTO + T.FAMA.map(func(q): return q[2])]); var a := []; for k in T.AVVISI: a.append_array(T.AVVISI[k])
	o.append(["tu", a.filter(func(t): return not t.contains("%s")) + ["Hai già un lavoro in corso.", "Lavori del giorno.", "Per oggi è tutto fatto. Avvisi nuovi a mezzanotte, o dopo un buon riposo su una panca.", "Due file di fogli. A sinistra le cacce, a destra i lavori."]]); print("@@", JSON.stringify(o), "@@")'''):
        for t in r: B.add((v, t))
    # i quattro paesi nuovi: chi ci vive, le mappe del tesoro
    for v, r in _godot('''	var T = load("res://game/testi_paesi.gd"); var o := []
	for k in T.FRASI: o.append([k, T.FRASI[k]])
	o.append(["diario", T.MAPPA + T.SCAVO + [T.GUARDIE]]); print("@@", JSON.stringify(o), "@@")'''):
        for t in r: B.add((v, t))
    # le erbe e le pozioni: la prima volta il diario dice la sua
    for v, r in _godot('''	var T = load("res://game/testi_erbe.gd"); print("@@", JSON.stringify([["diario", T.ERBE.values().map(func(q): return q.primo) + T.POZIONI.values().map(func(q): return q.primo)]]), "@@")'''):
        for t in r: B.add((v, t))
    for s in ['Senti?', '…Appunto.', 'Una luce. Una sola.', 'Perché si muove il pavimento?']: B.add(('diario', s))
    for v, s in [('ostro', '…Presenti. Tutti.'), ('marea', 'EHI! TU! HO VISTO LA NEBBIA CHE SI—'), ('marea', '…Perché guardi dietro di me?'), ('marea', 'Tappati le orecchie.'), ('muta', '…Marea.'), ('marea', 'Guarda. Si comincia.'), ('marea', 'Marea!'), ('narratore', "In fondo al Silenzio c'è qualcuno."), ('narratore', 'A sud, oltre le carte, qualcuno sta spegnendo le luci.')]: B.add((v, s))
    # battute scritte in mezzo al codice: [file, voce, quante parole hanno in comune con la riga]
    for f, v, spia in [('gioco', 'diario', 'Hai perso i sensi'), ('gioco', 'diario', 'Questa calligrafia'), ('gioco', 'diario', 'Tutte e dieci. Diglielo'), ('incarichi', 'diario', 'Fuori tempo. Il fratello'), ('magia', 'diario', 'niente scopa'), ('pesca', 'diario', 'Quattro pesci che'), ('pesca', 'diario', 'Quattordici su quattordici'),
                       ('incarichi', 'tu', 'Cercasi gatto'), ('incarichi', 'tu', 'Cacce aperte'), ('lezioni', 'silvano', 'Zero. È quasi un talento'), ('storia2', 'livio', 'Ancora? Mi piaci'), ('storia2', 'brezza', 'Rifacciamolo. Il segreto'), ('storia2', 'ferruccio', 'Chi va là?'), ('storia2', 'diario', 'Ho contato i secondi'), ('storia2', 'brezza', 'È arrivato prima il ciuffo'), ('storia3', 'marea', 'Due volte ti ho ripescato')]:
        righe_ = [l for l in open('%s/game/%s.gd' % (QUI, f)) if spia in l]; assert righe_, spia
        for t in re.findall(r'"([^"]*[.?!»])"', righe_[0]):
            if len(t.split()) >= 3 and not t.startswith(('res:', ' ')): B.add((v, t))
    for d in T2['DUELLANTI']: B.add((chi[d['nome']], 'Capita. Bevi qualcosa e riprova.')); B.add(('nives', 'Circolo dei Duelli. Prossimo avversario: %s.' % d['nome']))
    for k, t in enumerate(T2['RITRATTI']): B.add(('quadro', t.strip('«»')))
    return B, chi, ignoti

# ---------- come si dice
DICI = {'it': {'{schiva}': 'il tasto della schivata', '{mappa}': 'il tasto della mappa', '{scendi}': 'il tasto per accucciarsi', '{salta}': 'quello del salto', '{infuso}': "quello dell'infuso"}, 'en': {}}
FRASI = {'it': {
 'Toc, toc, toc.': None, '…Toc. Toc. Toc.': None,
 'La Sala dei Duelli, a est. Ricorda: {schiva} per schivare. E per l\'amor del cielo, non di faccia.': "La Sala dei Duelli, a est. Ricorda di schivare. E per l'amor del cielo, non di faccia.",
 'Se ti perdi, premi {mappa}. La mappa l\'ho disegnata io.': "Se ti perdi, guarda la mappa. La mappa l'ho disegnata io.",
 "Sott'acqua si scende con {scendi} e si risale con {salta}. Io chiudo gli occhi. Non ho gli occhi. Li chiudo lo stesso.": "Sott'acqua si scende, e poi si risale. Io chiudo gli occhi. Non ho gli occhi. Li chiudo lo stesso.",
 'Primo: la schivata. Tasto {schiva}, e una direzione. Per un istante non ci sei, e il colpo passa. Il manichino tira. Tu, non esserci.': 'Primo: la schivata. Scegli una direzione, e buttati. Per un istante non ci sei, e il colpo passa. Il manichino tira. Tu, non esserci.',
 'Tre boccette. Tienile in tasca, e quando ti fai male bevine una: tasto {infuso}. Se finiscono, torna: il calderone è sempre lì.': 'Tre boccette. Tienile in tasca, e quando ti fai male bevine una. Se finiscono, torna: il calderone è sempre lì.',
 "@! Certo! C'era scritto in copertina, sotto la macchia di marmellata. Potevo dirtelo subito.": "Ma certo! C'era scritto in copertina, sotto la macchia di marmellata. Potevo dirtelo subito.",
 "@. …Lo dici come se ci fossi dentro anche tu. Nessuno lo diceva più così.": 'Lo dici come se ci fossi dentro anche tu. Nessuno lo diceva più così.',
 '@. Sì. È il mio nome.': 'Sì. È il mio nome.', 'Mi chiamo @.': None,
 "Rifacciamolo. Il segreto è {corri}. L'altro segreto è non guardare il ciuffo.": "Rifacciamolo. Il segreto è correre. L'altro segreto è non guardare il ciuffo.",
 'Ti metti sulla riva, premi {usa}, e aspetti. Quando il galleggiante va giù premi {lancia}. Poi è una questione tra te e lui.': 'Ti metti sulla riva, lanci, e aspetti. Quando il galleggiante va giù, tiri. Poi è una questione tra te e lui.',
 'Uno. Ne mancano due. A ovest, oltre il ponte, comincia la Selva Sussurrante. Sussurra davvero. Fischia a Nuvola: con {cavallo} fa prima.': 'Uno. Ne mancano due. A ovest, oltre il ponte, comincia la Selva Sussurrante. Sussurra davvero. Fischia a Nuvola: a cavallo si fa prima.', '#. Scritto. In inchiostro, stavolta.': 'Scritto. In inchiostro, stavolta.', '#.': None, 'N… I… C… O.': 'Enne. I. Ci. O.'}, 'en': {}}
def detto(t, voce, lingua):
    """la battuta come va letta: senza segni che confondono, i tasti e il nome detti in un altro modo. None: resta muta"""
    F = FRASI[lingua]
    if t in F: t = F[t]
    if t is None: return None
    if re.fullmatch(r'\(.*\)', t.strip()): return None
    t = re.sub(r'\([^)]*\)\s*', '', t)
    for k, x in DICI[lingua].items(): t = t.replace(k, x)
    t = re.sub(r',?\s*(per|a|for|to)?\s*@(?=[,.!?])', '', t) if '@' in t else t; t = t.replace('#', '').replace('@', '')
    if '{' in t: return None
    t = re.sub(r'…{2,}', '…', t); t = re.sub(r'(?<=\w)…\s*(?=[a-zà-ú])', '... ', t); t = re.sub(r'^\W*…\s*', '', t); t = t.replace('…', '... ')
    t = re.sub(r'\s*[—–]\s*$', '...', t); t = re.sub(r'\s*[—–]\s*', ', ', t); t = re.sub(r'[«»“”"]', '', t)
    from num2words import num2words
    t = re.sub(r'\d+', lambda m: num2words(int(m.group()), lang=lingua), t)
    def basso(m): w = m.group(); return w if len(w) < 2 else w.lower()
    if re.search(r'[A-ZÀ-Ú]{2,}', t): t = re.sub(r"\b[A-ZÀ-Ú]{2,}\b", basso, t); t = re.sub(r'(^|[.!?]\s+)([a-zà-ú])', lambda m: m.group(1) + m.group(2).upper(), t)
    t = re.sub(r"(?<=[a-zà-ú'])( ?)È\b", r'\1è', t)
    t = re.sub(r'\s+([,.;:!?])', r'\1', t); t = re.sub(r'\.{4,}', '...', t); t = re.sub(r'\.\.\.\s*([.!?,])', r'\1', t); t = re.sub(r'\s+', ' ', t).strip(' ,')
    return t if re.search(r'[A-Za-zÀ-ú]{2}', t) or re.search(r'[A-Za-z]', t) and len(t) > 3 else None
RAGAZZA = [('svegliato', 'svegliata'), ('pazzo', 'pazza'), ('andato', 'andata'), ('chiamato?', 'chiamata?')]
def forza(t):
    m = re.sub(r'[^A-Za-zÀ-ú]', '', t); return 2.5 if len(m) > 3 and sum(c.isupper() for c in m) > 0.6 * len(m) else 0.0

def fai():
    B, chi, ignoti = raccogli(); print('righe', len(B), 'senza voce:', sorted(ignoti)[:20]); en = json.load(open(QUI + '/testi/en.json'))
    json.dump(chi, open(L + '/chi.json', 'w'), ensure_ascii=False, indent=0, sort_keys=True)
    for lingua in ('it', 'en'):
        o = []; mute = []
        for v, t in sorted(B):
            for w in (['tu_m', 'tu_f'] if v == 'tu' else [v]):
                u = t
                if lingua == 'en':
                    if t not in en: mute.append(t); continue
                    u = en[t]
                d = detto(u, w, lingua)
                if d is None: mute.append(t); continue
                if w == 'tu_f' and lingua == 'it':
                    for a, b in RAGAZZA: d = d.replace(a, b)
                o.append({'voce': w, 'testo': t, 'detto': d, 'db': forza(u)})
        json.dump(o, open(L + '/battute_%s.json' % lingua, 'w'), ensure_ascii=False, indent=0); print(lingua, 'battute', len(o), 'parole', sum(len(x['detto'].split()) for x in o), 'mute', len(mute), sorted(set(mute))[:12])
