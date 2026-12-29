"""Chi ha che voce. mix: le voci di partenza mescolate; tono: semitoni; formanti: corporatura (sotto 1 piu' grande); gamma: quanto canta; vel: velocita'."""
import json, os, re, random
QUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAST = {
 'diario': dict(mix=dict(M1=.55, M4=.45), tono=1.5, formanti=1.04, gamma=1.15, vel=1.05, effetto='diario'),
 'tu_m': dict(mix=dict(M4=.65, M1=.35), tono=2.2, formanti=1.05), 'tu_f': dict(mix=dict(F4=.6, F5=.4), tono=.5, formanti=1.02),
 'narratore': dict(mix=dict(M5=.6, M3=.4), tono=-.5, formanti=.98, vel=.88, effetto='pensiero'),
 'tobia': dict(mix=dict(M2=.6, M5=.4), tono=-1.2, formanti=.93, gamma=1.1, vel=.92, trema=.10),
 'brezza': dict(mix=dict(F4=.75, F3=.25), tono=-1.0, formanti=.98, vel=1.04),
 'olmo': dict(mix=dict(M5=.7, M4=.3), tono=-.3, formanti=.95, gamma=1.15, vel=.88, trema=.18),
 'berta': dict(mix=dict(F1=.5, F2=.5), tono=-1.0, formanti=.97, vel=1.02),
 'spiga': dict(mix=dict(F1=.6, F5=.4), tono=-2.4, formanti=.95, gamma=1.25, vel=.87, trema=.28),
 'elio': dict(mix=dict(M4=.5, M3=.5), tono=.3, formanti=1.0, vel=.98),
 'ortica': dict(mix=dict(F3=.8, F1=.2), tono=-2.3, formanti=.96, gamma=1.2, vel=.94),
 'eudora': dict(mix=dict(F3=.5, F5=.5), tono=-.5, formanti=.98, vel=.93),
 'silvano': dict(mix=dict(M3=.6, M1=.4), tono=1.0, formanti=1.02, gamma=1.3, vel=.97),
 'monaco': dict(mix=dict(M2=.5, M5=.5), tono=-1.8, formanti=.95, gamma=.85, vel=.84),
 'nico': dict(mix=dict(F4=.5, F2=.3, M1=.2), tono=1.5, formanti=1.09, vel=1.02),
 'viola': dict(mix=dict(F2=.6, F5=.4), tono=1.4, formanti=1.06),
 'fiammetta': dict(mix=dict(F2=1), tono=1.0, formanti=1.06, gamma=1.15, vel=1.08),
 'bianca': dict(mix=dict(F5=.6, F1=.4), tono=2.0, formanti=1.06, vel=.98),
 'kofi': dict(mix=dict(M4=.6, M1=.4), tono=1.0, formanti=1.03, vel=.94),
 'orso': dict(mix=dict(M2=.5, M4=.5), tono=1.0, formanti=.97, vel=.95),
 'tommaso': dict(mix=dict(M3=.7, M4=.3), tono=2.0, formanti=1.05, vel=1.02),
 'livio': dict(mix=dict(M1=.8, M3=.2), tono=2.3, formanti=1.07, gamma=1.15, vel=1.05),
 'nives': dict(mix=dict(F4=.5, F3=.5), tono=-.4, formanti=1.0),
 'quinto': dict(mix=dict(M5=.6, M4=.4), tono=0, formanti=.97, gamma=.8, vel=.90, effetto='sussurro', db=-3),
 'aurelio': dict(mix=dict(M3=.5, M5=.5), tono=-1.0, formanti=.96, vel=.88), 'silente': dict(mix=dict(M2=.7, M3=.3), tono=-2.5, formanti=.90, vel=.84, effetto='spettro'),
 'marea': dict(mix=dict(F1=.5, F4=.5), tono=-1.3, formanti=.96, gamma=1.2, vel=1.05, db=1), 'marea_mare': dict(mix=dict(F1=.5, F4=.5), tono=-1.3, formanti=.96, gamma=1.2, vel=1.0, effetto='lontano'),
 'ostro': dict(mix=dict(M3=.5, M2=.5), tono=-1.8, formanti=.93, vel=.90, effetto='pietra'),
 'ampolla': dict(mix=dict(F5=.5, F3=.5), tono=-1.8, formanti=.97, gamma=1.1, vel=.92, trema=.15),
 'sirena': dict(mix=dict(F5=.7, F2=.3), tono=.8, formanti=1.02, vel=.88, effetto='sirena'), 'muta': dict(mix=dict(F3=1), tono=-3, formanti=.88, vel=.82, effetto='muta'),
 'tartaruga': dict(mix=dict(M2=1), tono=-3.5, formanti=.84, vel=.80, effetto='gigante'), 'cenerina': dict(mix=dict(F3=.6, M3=.4), tono=-3.5, formanti=.86, vel=.88, effetto='gigante'),
 'porta': dict(mix=dict(M3=1), tono=-3.2, formanti=.87, vel=.90, effetto='gigante'), 'specchio': dict(mix=dict(F4=.5, M4=.5), tono=0, formanti=1.0, vel=.92, effetto='vetro'),
 'nico_c': dict(mix=dict(F4=.5, F2=.3, M1=.2), tono=1.5, formanti=1.09, vel=1.0, effetto='conchiglia'), 'viola_c': dict(mix=dict(F2=.6, F5=.4), tono=1.4, formanti=1.06, vel=.98, effetto='conchiglia'),
 'ferruccio': dict(mix=dict(M3=1), tono=-.5, formanti=.96, gamma=.7, vel=.95, effetto='latta'), 'calderone': dict(mix=dict(M2=1), tono=-3, formanti=.85, effetto='bolle'),
 'bimba': dict(mix=dict(F2=.6, F4=.4), tono=3.2, formanti=1.17, gamma=1.1, vel=1.0), 'teo': dict(mix=dict(F4=.6, F2=.3, M1=.1), tono=2.8, formanti=1.17, gamma=1.1, vel=1.02),
 'isolano1': dict(mix=dict(M1=.4, M2=.6), tono=-.4, formanti=.95, vel=.97), 'isolano2': dict(mix=dict(M5=.5, M2=.5), tono=.4, formanti=.94, gamma=1.2, vel=.86, trema=.24),
 'rana': dict(mix=dict(M1=1), tono=-1, formanti=1.2, vel=.95, gamma=.7, effetto='quadro'), 'lontana': dict(mix=dict(F5=.5, M4=.5), tono=0, formanti=1.0, vel=.88, effetto='lontano'), 'statua': dict(mix=dict(M2=.6, M3=.4), tono=-1.5, formanti=.92, vel=.88, effetto='pietra'),
 'pippo': dict(mix=dict(F4=.5, M1=.25, F2=.25), tono=3.0, formanti=1.16, gamma=1.2, vel=1.07), 'mattina': dict(mix=dict(F5=.55, F2=.45), tono=3.4, formanti=1.17, gamma=1.0, vel=.94),
 'sarda': dict(mix=dict(F3=.5, F1=.5), tono=-2.0, formanti=.94, gamma=1.1, vel=.86, trema=.22), 'tonno': dict(mix=dict(M2=.6, M1=.4), tono=-.6, formanti=.92, gamma=1.1, vel=.92),
 'girandola': dict(mix=dict(F2=.5, F1=.5), tono=-.2, formanti=.98, gamma=1.3, vel=1.05), 'tizzo': dict(mix=dict(M2=.8, M3=.2), tono=-2.2, formanti=.90, gamma=.95, vel=.87),
 'ghianda': dict(mix=dict(F5=.6, F3=.4), tono=-1.4, formanti=1.0, gamma=1.1, vel=.86, trema=.30), 'gnomone': dict(mix=dict(M3=.7, M1=.3), tono=.8, formanti=1.0, gamma=.85, vel=.95, trema=.10),
 'bussola': dict(mix=dict(M5=.5, M2=.5), tono=-1.6, formanti=.93, gamma=1.2, vel=.90, trema=.16),
}
PERSONE = json.load(open(QUI + '/assets/persone.json'))
def _auto(k, sesso, eta):
    """una voce per chi non ha una scheda sua: sesso ed eta' decidono, il nome fa il resto"""
    r = random.Random('voce-' + k); n = ['F1', 'F2', 'F3', 'F4', 'F5'] if sesso == 'f' else ['M1', 'M2', 'M3', 'M4', 'M5']; a, b = r.sample(n, 2); w = r.uniform(.5, .85); c = dict(mix={a: round(w, 2), b: round(1 - w, 2)})
    if eta < .9: t, f, v = r.uniform(1.2, 2.6), r.uniform(1.04, 1.09), r.uniform(.98, 1.07)
    elif eta < 1.5: t, f, v = r.uniform(-1.4, 1.0), r.uniform(.96, 1.03), r.uniform(.94, 1.04)
    else: t, f, v = r.uniform(-1.8, .2), r.uniform(.93, .98), r.uniform(.87, .93); c['trema'] = round((eta - 1.4) * .4, 2)
    c.update(tono=round(t, 1), formanti=round(f, 3), vel=round(v, 2), gamma=round(r.uniform(.95, 1.2), 2)); return c
for k, d in PERSONE.items():
    if k not in CAST and d.get('testa'): CAST[k] = _auto(k, d['testa']['sesso'], d['testa']['eta'])
CAST['quadro'] = dict(mix=dict(M3=.5, F3=.5), tono=0, formanti=1.0, gamma=1.2, vel=.93, effetto='quadro')
