#!/usr/bin/env python3
"""Le voci recitate del gioco: dalle battute ai file assets/voci/.
Modello: Supertonic 3 (Supertone, licenza OpenRAIL-M) con sherpa-onnx; un riconoscitore (Parakeet) riascolta ogni battuta e segna i tempi delle labbra.
  VOCI=<cartella con i modelli, le note e la cache>
  python3 tools/voci.py battute        dalle note delle prove (VOCI_NOTA) e dai testi -> elenco di chi dice che cosa
  python3 tools/voci.py recita [it|en] [voce…]      registra quello che manca
  python3 tools/voci.py monta [it|en]  impacchetta in assets/voci/
"""
import sys, os, json, re, hashlib, glob, struct, subprocess, unicodedata, random, io
import numpy as np
QUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); V = os.environ.get('VOCI', '/home/claude/voci'); L = V + '/lavoro'
M = V + '/scarico/sherpa-onnx-supertonic-3-tts-int8-2026-05-11/'; P = V + '/scarico/sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8/'
sys.path.insert(0, QUI + '/tools'); SR = 44100; RITMO = 20.0; BOCCHE = 'aeioumfn'
BASE = ['F1', 'F2', 'F3', 'F4', 'F5', 'M1', 'M2', 'M3', 'M4', 'M5']
from voci_cast import CAST

def chiave(voce, t): return hashlib.md5((voce + '|' + t).encode()).hexdigest()[:12]

# ---------- recitare
def _stili():
    b = open(M + 'voice.bin', 'rb').read(); a = np.frombuffer(b[48:], np.float32); return a[:128000].reshape(10, 50, 256), a[128000:].reshape(10, 8, 16)
def scrivi_stili(nomi, p):
    s, d = _stili(); A = []; B = []
    for n in nomi:
        m = CAST[n]['mix']; t = sum(m.values()); x = sum(s[BASE.index(k)] * (w / t) for k, w in m.items()); y = sum(d[BASE.index(k)] * (w / t) for k, w in m.items())
        A.append(x / np.linalg.norm(x, axis=1, keepdims=True)); B.append(y / np.linalg.norm(y, axis=1, keepdims=True))
    k = len(nomi); open(p, 'wb').write(struct.pack('<6q', k, 50, 256, k, 8, 16) + np.array(A, np.float32).tobytes() + np.array(B, np.float32).tobytes())
_tts = None
def tts(nomi):
    global _tts
    import sherpa_onnx as s
    p = L + '/stili_%d.bin' % os.getpid(); scrivi_stili(nomi, p)
    c = s.OfflineTtsConfig(model=s.OfflineTtsModelConfig(supertonic=s.OfflineTtsSupertonicModelConfig(duration_predictor=M + 'duration_predictor.int8.onnx', text_encoder=M + 'text_encoder.int8.onnx', vector_estimator=M + 'vector_estimator.int8.onnx', vocoder=M + 'vocoder.int8.onnx', tts_json=M + 'tts.json', unicode_indexer=M + 'unicode_indexer.bin', voice_style=p), num_threads=2, provider='cpu'))
    _tts = s.OfflineTts(c); os.remove(p); return _tts
def grezzo(t, sid, vel, passi, lingua):
    import sherpa_onnx as s
    g = s.GenerationConfig(); g.sid = sid; g.num_steps = passi; g.speed = vel; g.silence_scale = 1.0; g.extra['lang'] = lingua; r = _tts.generate(t, g); return np.array(r.samples, np.float64)

# ---------- riascoltare
_asr = None
def ascolta(w):
    global _asr
    import sherpa_onnx as s, librosa
    if _asr is None: _asr = s.OfflineRecognizer.from_transducer(encoder=P + 'encoder.int8.onnx', decoder=P + 'decoder.int8.onnx', joiner=P + 'joiner.int8.onnx', tokens=P + 'tokens.txt', num_threads=2, model_type='nemo_transducer')
    x = librosa.resample(w, orig_sr=SR, target_sr=16000); st = _asr.create_stream(); st.accept_waveform(16000, np.concatenate([np.zeros(4000), x, np.zeros(6000)]).astype(np.float32)); _asr.decode_stream(st); r = st.result
    return cifre(r.text), [(k, t - 0.25) for k, t in zip(r.tokens, r.timestamps)]
def cifre(t):
    """il riconoscitore scrive 40.000: si torna alle parole"""
    from num2words import num2words
    return re.sub(r'\d+(?:[.,]\d{3})*', lambda m: num2words(int(re.sub(r'\D', '', m.group())), lang=_lingua), t)
_lingua = 'it'
def norma(t): t = unicodedata.normalize('NFKD', t.lower()); return re.sub(r'[^a-z0-9]', '', ''.join(c for c in t if not unicodedata.combining(c)))
def allinea(a, b):
    """distanza fra due scritte, e a quale lettera di b corrisponde ogni lettera di a"""
    n, m = len(a), len(b); D = np.zeros((n + 1, m + 1), np.int32); D[:, 0] = range(n + 1); D[0] = range(m + 1)
    for i in range(1, n + 1):
        for j in range(1, m + 1): D[i, j] = min(D[i - 1, j] + 1, D[i, j - 1] + 1, D[i - 1, j - 1] + (a[i - 1] != b[j - 1]))
    i, j, c = n, m, [None] * n
    while i > 0 and j > 0:
        if D[i, j] == D[i - 1, j - 1] + (a[i - 1] != b[j - 1]): i -= 1; j -= 1; c[i] = j
        elif D[i, j] == D[i - 1, j] + 1: i -= 1
        else: j -= 1
    return int(D[n, m]), c

# ---------- rifinire
def taglia(w, prima=0.04, dopo=0.12):
    f = 441; e = np.sqrt(np.convolve(w * w, np.ones(f) / f, 'same')); s = np.where(e > max(e.max() * 0.012, 2e-4))[0]
    if len(s) == 0: return w
    w = w[max(s[0] - int(prima * SR), 0):s[-1] + int(dopo * SR)].copy(); k = min(int(0.008 * SR), len(w) // 4); w[:k] *= np.linspace(0, 1, k); k = min(int(0.05 * SR), len(w) // 4); w[-k:] *= np.linspace(1, 0, k) ** 2; return w
def cambia(w, semi, formanti, ampiezza):
    """tono e corporatura della voce (Praat, «Change gender»)"""
    if abs(semi) < 0.05 and abs(formanti - 1) < 0.005 and abs(ampiezza - 1) < 0.02: return w
    import parselmouth
    from parselmouth.praat import call
    s = parselmouth.Sound(np.concatenate([np.zeros(2205), w, np.zeros(2205)]), SR); f = s.to_pitch(pitch_floor=65, pitch_ceiling=520).selected_array['frequency']; f = f[f > 0]
    if len(f) < 4: return w
    r = call(s, 'Change gender', 65, 520, formanti, float(np.median(f)) * 2 ** (semi / 12), ampiezza, 1.0); return r.values[0]
def _riv(sec, chiaro, seme=3):
    n = int(sec * SR); r = np.random.RandomState(seme); x = r.randn(n) * np.exp(-6.9 * np.arange(n) / n); from scipy.signal import butter, sosfilt; return sosfilt(butter(2, [180, chiaro], 'band', fs=SR, output='sos'), x)
def riverbero(w, sec, quanto, chiaro=5200, ritardo=0.018):
    from scipy.signal import fftconvolve
    h = _riv(sec, chiaro); h /= np.sqrt((h * h).sum()); c = fftconvolve(w, h); d = int(ritardo * SR); o = np.zeros(max(len(c) + d, len(w))); o[:len(w)] = w; o[d:d + len(c)] += c * quanto; return o
def filtro(w, basso, alto, o=2):
    from scipy.signal import butter, sosfilt
    if basso: w = sosfilt(butter(o, basso, 'high', fs=SR, output='sos'), w)
    if alto: w = sosfilt(butter(o, alto, 'low', fs=SR, output='sos'), w)
    return w
def coro(w, voci, vol):
    t = np.arange(len(w)); o = w.copy()
    for i, (ms, prof, hz) in enumerate(voci): r = t - (ms + prof * np.sin(2 * np.pi * hz * t / SR + i * 2.1)) * SR / 1000; o += vol * np.interp(r, t, w, left=0)
    return o
def sussurra(w, k):
    """meno corde vocali, piu' fiato: lo stesso suono con dentro un soffio"""
    from scipy.signal import stft, istft
    f, t, Z = stft(w, SR, nperseg=1024, noverlap=768); m = np.abs(Z); from scipy.ndimage import uniform_filter1d; g = np.sqrt(np.maximum(uniform_filter1d(m * m, 9, axis=0), 0)); g[f < 420] *= np.linspace(0, 1, (f < 420).sum())[:, None]; g[f > 3000] *= 1.35
    r = np.random.RandomState(5); _, x = istft(g * np.exp(2j * np.pi * r.rand(*Z.shape)), SR, nperseg=1024, noverlap=768); x = np.pad(x, (0, max(0, len(w) - len(x))))[:len(w)]; return (1 - k) * w + k * 1.5 * x
def tremolo(w, hz, prof): t = np.arange(len(w)) / SR; return w * (1 - prof * (0.5 + 0.5 * np.sin(2 * np.pi * hz * t + 0.7 * np.sin(2 * np.pi * 0.9 * t))))
def effetto(w, n):
    if n == 'diario': w = filtro(w, 130, None); return riverbero(coro(w, [(13, 1.2, 0.6), (21, 1.6, 0.43)], 0.16), 0.45, 0.13, 6500)
    if n == 'pensiero': return riverbero(w, 0.6, 0.12, 4200)
    if n == 'conchiglia': return riverbero(coro(filtro(w, 330, 3600), [(6, 0.8, 0.8)], 0.35), 0.9, 0.28, 3000)
    if n == 'lontano': return riverbero(filtro(w, 180, 3000), 1.6, 0.42, 2600, 0.03)
    if n == 'spettro': g = cambia(w, -9, 0.86, 0.8); g = np.pad(g, (0, max(0, len(w) - len(g))))[:len(w)]; return riverbero(coro(w * 0.85 + 0.55 * g, [(27, 2.5, 0.31)], 0.3), 2.2, 0.42, 3600, 0.03)
    if n == 'muta': g = cambia(w, 5, 1.16, 1.0); g = np.pad(g, (0, max(0, len(w) - len(g))))[:len(w)]; return riverbero(coro(w + 0.4 * g, [(33, 4, 0.23), (47, 5, 0.17)], 0.4), 3.0, 0.62, 3200, 0.04)
    if n == 'sirena': return riverbero(coro(w, [(17, 2.4, 0.5), (29, 3.0, 0.37), (41, 2.0, 0.61)], 0.42), 2.4, 0.45, 6000, 0.03)
    if n == 'gigante': return riverbero(w + 0.35 * filtro(w, None, 260), 1.2, 0.20, 2400)
    if n == 'pietra': return riverbero(filtro(w, 90, 5200), 0.8, 0.25, 3000)
    if n == 'vetro': return riverbero(coro(filtro(w, 220, None), [(4, 0.5, 1.7), (9, 0.7, 1.1)], 0.4), 1.1, 0.25, 9000)
    if n == 'quadro': return riverbero(filtro(w, 170, 6000), 0.3, 0.2, 3500, 0.006)
    if n == 'latta': return riverbero(coro(filtro(w, 240, 5000), [(3.1, 0, 0), (5.3, 0, 0), (8.7, 0, 0)], 0.5), 0.35, 0.2, 5000, 0.004)
    if n == 'sussurro': return sussurra(w, 0.62)
    if n == 'bolle': return tremolo(filtro(w, None, 1500, 4), 9, 0.7)
    return w
def volume(w, db=0.0):
    import pyloudnorm
    m = pyloudnorm.Meter(SR, block_size=0.2 if len(w) > 0.25 * SR else len(w) / SR * 0.8); l = m.integrated_loudness(w)
    if not np.isfinite(l): l = 20 * np.log10(np.sqrt((w * w).mean()) + 1e-9)
    w = w * 10 ** ((-19.0 + db - l) / 20); s = 0.82; x = np.abs(w); return np.where(x > s, np.sign(w) * (s + (0.97 - s) * np.tanh((x - s) / (0.97 - s))), w)

def labbra(w, testo, tk):
    """una lettera ogni ventesimo di secondo: che forma ha la bocca, e quanto e' aperta"""
    n = int(np.ceil(len(w) / SR * RITMO)); h = int(SR / RITMO); e = np.array([np.sqrt((w[i * h:(i + 1) * h] ** 2).mean() + 1e-12) for i in range(n)]); m = np.percentile(e, 92); a = norma(testo)
    b = ''; tb = []
    for i, (k, t) in enumerate(tk):
        z = norma(k); f = tk[i + 1][1] if i + 1 < len(tk) else t + 0.09 * max(len(z), 1); f = min(f, t + 0.10 * max(len(z), 1) + 0.05)
        for j, c in enumerate(z): b += c; tb.append(t + (f - t) * j / max(len(z), 1))
    _, c = allinea(a, b) if b else (0, [None] * len(a)); T = [tb[x] if x is not None else None for x in c]; no = [i for i, x in enumerate(T) if x is not None]
    if len(no) < 2: T = list(np.linspace(0.04, len(w) / SR - 0.12, max(len(a), 1)))
    else: T = list(np.interp(range(len(a)), no, [T[i] for i in no]))
    F = {'a': 'a', 'e': 'e', 'i': 'i', 'o': 'o', 'u': 'u', 'y': 'i', 'w': 'u', 'm': 'm', 'b': 'm', 'p': 'm', 'f': 'f', 'v': 'f'}; o = ''
    for i in range(n):
        if e[i] < m * 0.10: o += '@'; continue
        t = (i + 0.5) / RITMO; q = [k for k in range(len(a)) if abs(T[k] - t) < 0.5 / RITMO + 0.012]; q = q or ([int(np.argmin(np.abs(np.array(T) - t)))] if len(a) else [])
        v = [k for k in q if a[k] in 'aeiou']; l = F.get(a[(v or q)[0]], 'n') if q else 'n'; g = 2 if e[i] > m * 0.62 else (1 if e[i] > m * 0.28 else 0); o += chr(65 + BOCCHE.index(l) * 3 + g)
    return o

def firma(b): return hashlib.md5(json.dumps([b['detto'], CAST[b['voce']], 4], sort_keys=True).encode()).hexdigest()[:16]
def recita(lingua='it', solo=(), elenco=None, rifai=False):
    import soundfile as sf, warnings; warnings.filterwarnings('ignore')
    B = [b for b in elenco or json.load(open(L + '/battute_%s.json' % lingua)) if not solo or b['voce'] in solo]; C = V + '/cache/' + lingua; os.makedirs(C, exist_ok=True)
    if rifai:      # le battute uscite male: piu' tentativi, e si tiene il migliore
        def dubbia(b):
            p = '%s/%s.json' % (C, firma(b))
            if not os.path.exists(p): return True
            j = json.load(open(p)); return re.search(r'\d', j['sentito']) or j['er'] > (0.10 if len(norma(b['detto'])) > 25 else 0.19 if len(norma(b['detto'])) > 9 else 0.45)
        fare = [b for b in B if dubbia(b)]
    else: fare = [b for b in B if not os.path.exists('%s/%s.json' % (C, firma(b)))]
    print('battute', len(B), 'da registrare', len(fare), flush=True)
    if not fare: return
    global _lingua; _lingua = lingua
    nomi = sorted({b['voce'] for b in fare}); tts(nomi); male = 0; tot = 0.0
    for i, b in enumerate(fare):
        c = CAST[b['voce']]; best = None
        for giro in range(9 if rifai else 4):
            vel = c.get('vel', 1.0) * (1.0, 0.95, 1.04, 0.90, 0.97, 0.86, 1.08, 0.92, 1.0)[giro]
            try: w = grezzo(b['detto'], nomi.index(b['voce']), vel, 11 + (5 * giro if not rifai else 3 * (giro % 5)), lingua)
            except Exception as e: print('ERRORE', b['detto'], e); continue
            if len(w) < SR * 0.1: continue
            w = taglia(w); s, tk = ascolta(w); a = norma(b['detto']); er = allinea(a, norma(s))[0] / max(len(a), 1); r = len(w) / SR / max(len(a), 4)
            pen = er + max(0, r - 0.16) * 3      # troppo lenta per quante lettere ha: di solito ha farfugliato
            if best is None or pen < best[0]: best = (pen, er, w, s, tk)
            if pen < (0.07 if len(a) > 25 else 0.16 if len(a) > 9 else 0.34): break
        if best is None: print('NIENTE', b); continue
        pen, er, w, s, tk = best; lab = labbra(w, b['detto'], tk); w = cambia(w, c.get('tono', 0), c.get('formanti', 1), c.get('gamma', 1))
        if c.get('trema'): w = tremolo(w, 5.6, c['trema'])
        if rifai:
            p = '%s/%s.json' % (C, firma(b))
            if os.path.exists(p):
                j = json.load(open(p))
                if not re.search(r'\d', j['sentito']) and j['er'] <= er: continue
            if os.path.exists(p[:-5] + '.ogg'): os.remove(p[:-5] + '.ogg')
        n0 = len(w); w = effetto(w, c.get('effetto')); w = volume(w, c.get('db', 0) + b.get('db', 0)); sf.write('%s/%s.wav' % (C, firma(b)), w, SR, subtype='PCM_16')
        json.dump({'lab': lab, 'dur': n0 / SR, 'tot': len(w) / SR, 'er': er, 'sentito': s, 'detto': b['detto'], 'voce': b['voce']}, open('%s/%s.json' % (C, firma(b)), 'w'), ensure_ascii=False); tot += len(w) / SR
        if pen > 0.2: male += 1; print('  ? %.2f %s | %s | %s' % (pen, b['voce'], b['detto'], s), flush=True)
        if i % 50 == 49: print(i + 1, 'di', len(fare), '%.0f s di voce' % tot, 'dubbie', male, flush=True)
    print('fatto: %.0f s di voce, dubbie %d' % (tot, male))

def monta(lingua='it'):
    B = json.load(open(L + '/battute_%s.json' % lingua)); C = V + '/cache/' + lingua; D = QUI + '/assets/voci'; os.makedirs(D + '/' + lingua, exist_ok=True); A = {}; I = {}; manca = 0
    for b in sorted(B, key=lambda b: (b['voce'], b['testo'])):
        f = '%s/%s' % (C, firma(b))
        if not os.path.exists(f + '.json'): manca += 1; continue
        if not os.path.exists(f + '.ogg'): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f + '.wav', '-ar', '24000', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '1', '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', f + '.ogg'], check=True)
        j = json.load(open(f + '.json')); o = open(f + '.ogg', 'rb').read(); a = A.setdefault(b['voce'], bytearray()); I[chiave(b['voce'], b['testo'])] = [len(a), len(o), round(j['dur'], 2), j['lab']]; a += o
    for v in glob.glob(D + '/' + lingua + '/*.bin'):
        if os.path.basename(v)[:-4] not in A: os.remove(v)
    for v, a in A.items():
        p = '%s/%s/%s.bin' % (D, lingua, v)
        if not os.path.exists(p) or open(p, 'rb').read() != bytes(a): open(p, 'wb').write(a)
    chi = json.load(open(L + '/chi.json')); json.dump({'chi': chi, 'b': I}, open('%s/%s.json' % (D, lingua), 'w'), ensure_ascii=False, separators=(',', ':'), sort_keys=True)
    json.dump([[b['voce'], b['testo']] for b in B], open('%s/test/voci_%s.json' % (QUI, lingua), 'w'), ensure_ascii=False, indent=0)
    print(lingua, 'battute', len(I), 'mancano', manca, 'MB %.1f' % (sum(map(len, A.values())) / 1e6), 'voci', len(A), 'minuti %.0f' % (sum(x[2] for x in I.values()) / 60))

if __name__ == '__main__':
    q = sys.argv[1] if len(sys.argv) > 1 else ''; r = sys.argv[2:]
    if q == 'battute': import voci_battute; voci_battute.fai()
    elif q == 'recita': recita(r[0] if r else 'it', set(r[1:]))
    elif q == 'rifai': recita(r[0] if r else 'it', set(r[1:]), None, True)
    elif q == 'monta': monta(r[0] if r else 'it')
    else: print(__doc__)
