"""Un'orchestra vera per il filmato: i campioni liberi di VSCO 2 CE (CC0), suonati nota per nota da qui."""
import os,re,json,glob,numpy as np,soundfile as sf,soxr
from scipy.signal import fftconvolve,butter,sosfilt
SR=48000;R='/home/claude/sgossner/vsco-alberi/';QUI='/home/claude/lavoro/trailer2/';CA=QUI+'intonazione.json'
PC={'C':0,'C#':1,'D':2,'D#':3,'E':4,'F':5,'F#':6,'G':7,'G#':8,'A':9,'A#':10,'B':11}
# nome: (cartella, ottava da sommare all'etichetta, [forza dei livelli])
STR={'vl':('Strings/Violin Section/susVib',),'vl_s':('Strings/Violin Section/Spic',),'vl_t':('Strings/Violin Section/Trem',),
'va':('Strings/Viola Section/susvib',),'va_s':('Strings/Viola Section/spic',),'va_t':('Strings/Viola Section/trem',),
'vc':('Strings/Cello Section/susvib',),'vc_s':('Strings/Cello Section/spic',),'vc_t':('Strings/Cello Section/trem',),
'cb':('Strings/Solo Contrabass/SusVib',),'cb_s':('Strings/Solo Contrabass/Spic',),'arpa':('Strings/Harp',),
'corno':('Brass/F Horn/sus',),'corno_s':('Brass/F Horn/stac',),'tr':('Brass/Trumpet/susvib',),'tr_d':('Brass/Trumpet/sus',),'tr_s':('Brass/Trumpet/stac',),
'tbn':('Brass/Tenor Trombone/sus',),'tbn_s':('Brass/Tenor Trombone/stac',),'tuba':('Brass/Tuba/sus',),'tuba_s':('Brass/Tuba/stac',),
'fl':('Woodwinds/Flute/susvib',),'fl_e':('Woodwinds/Flute/expvib',),'ob':('Woodwinds/Oboe/Vib',)}
def nota(s):
    m=re.search(r'_([A-G]#?)(-?\d)(?:_|\.|$)',s);return None if not m else 12*(int(m.group(2))+2)+PC[m.group(1)]
def livello(s):
    m=re.search(r'_v(\d)',s);
    if m:return int(m.group(1))
    m=re.search(r'_(ppp|pp|p|mp|mf|f|ff|fff)(?:_|\.)',s);return {'ppp':0,'pp':1,'p':1,'mp':2,'mf':2,'f':3,'ff':4,'fff':5}[m.group(1)] if m else 1
def leggi(p):
    x,sr=sf.read(p,dtype='float32',always_2d=True)
    if sr!=SR:x=soxr.resample(x,sr,SR,quality='HQ')
    if x.shape[1]==1:x=np.repeat(x,2,1)
    return x
def attacco(x,soglia=.04):
    e=np.abs(x).max(1);m=e[:SR*2].max();i=int(np.argmax(e>m*soglia));return max(i-int(.004*SR),0)
def frequenza(x,midi):
    """l'altezza vera, cercata attorno all'etichetta (anche un'ottava sopra o sotto): somma delle armoniche"""
    m=x.mean(1);a=attacco(x);m=m[a+int(.12*SR):a+int(1.3*SR)]
    if len(m)<4096:m=x.mean(1)[a:a+int(.6*SR)]
    n=1<<18;S=np.abs(np.fft.rfft(m*np.hanning(len(m)),n));S=np.log1p(S/(np.median(S)+1e-9));best=(-1,0)
    for ot in(-24,-12,0,12,24):
        for c in np.arange(-.7,.71,.02):
            f=440*2**((midi+ot+c-69)/12)
            if f<24 or f>4500:continue
            k=np.arange(1,9)*f*n/SR;k=k[k<len(S)-1];s=S[np.round(k).astype(int)];h=(S[np.round((k-.5*f*n/SR)).astype(int)]).mean();v=(s*np.array([1,1,.9,.8,.7,.6,.5,.4])[:len(s)]).sum()/len(s)**.5-h*1.6
            if v>best[0]:best=(v,ot+c)
    return best[1]
def prepara(nomi=None):
    D=json.load(open(CA)) if os.path.exists(CA) else {}
    for n in nomi or STR:
        if n in D:continue
        L=[]
        for p in sorted(glob.glob(glob.escape(R+STR[n][0])+'/*.wav')):
            m=nota(os.path.basename(p))
            if m is None:continue
            x=leggi(p);d=frequenza(x,m);a=attacco(x);e=np.sqrt((x[a:a+SR]**2).mean());L.append([os.path.relpath(p,R),m,round(float(d),2),livello(os.path.basename(p)),int(a),round(len(x)/SR,2),round(float(20*np.log10(e+1e-9)),1)])
        if not L:continue
        ot=int(np.median([round(q[2]/12)*12 for q in L]));print(n,len(L),'ottava',ot,'scarti cent',sorted({round((q[2]-ot)*100) for q in L if abs(q[2]-ot)<1.2})[:3],'...',sorted({round((q[2]-ot)*100) for q in L if abs(q[2]-ot)<1.2})[-3:],'fuori',[(q[0].split('/')[-1],q[2]) for q in L if abs(q[2]-ot)>.75][:6],'note',min(q[1] for q in L)+ot,max(q[1] for q in L)+ot,'livelli',sorted({q[3] for q in L}),'durata',round(np.median([q[5] for q in L]),1),flush=True);D[n]={'ot':ot,'l':L}
        json.dump(D,open(CA,'w'))
    return D
if __name__=='__main__':prepara()
