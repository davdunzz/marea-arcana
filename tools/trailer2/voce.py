import sys,json,numpy as np,soundfile as sf
sys.path.insert(0,'/home/claude/film/tools')
import voci as v
from voci_cast import CAST
CAST['epico']={'mix':{'M3':.55,'M5':.45},'tono':-2.6,'formanti':.915,'gamma':1.18,'vel':.70}
CAST['epico2']={'mix':{'M2':.5,'M3':.5},'tono':-2.4,'formanti':.92,'gamma':1.2,'vel':.70}
CAST['voragine']=dict(CAST['muta'],vel=.70,tono=-4)
R=[('1','epico',"C'è un mare che ricorda ogni cosa."),('2','epico',"Tranne i nomi. Quelli, se li tiene."),('3','epico',"Una notte si è preso il tuo."),('4','epico',"Ma le tue mani ricordano la magia."),('5','epico',"Davanti a te, un mondo intero."),('6','epico',"E una scuola che ti aspettava."),('7','epico',"E nessuno ha detto che devi farlo da solo."),('8','epico',"Perché laggiù, qualcosa si è svegliato."),('9','voragine',"Come ti chiami?"),('9b','voragine',"Dimmi. Come ti chiami?"),('10','epico',"Marèa Arcana."),('11','epico',"Riprenditi il tuo nome.")]
nomi=['epico','epico2','voragine'];v.tts(nomi);es=[]
import librosa
for n,chi,t in R:
    for var in (['epico','epico2'] if chi=='epico' else [chi]):
        c=CAST[var];best=[]
        for giro in range(8):
            w=v.taglia(v.grezzo(t,nomi.index(var),c['vel']*(1-.035*(giro%3)),14+giro*3,'it'));s,_=v.ascolta(w);d,_a=v.allinea(v.norma(t),v.norma(s));er=d/max(len(v.norma(t)),1)
            x=v.cambia(w,c.get('tono',0),c.get('formanti',1),c.get('gamma',1));f=librosa.pyin(x.astype(np.float32),fmin=50,fmax=300,sr=v.SR,frame_length=4096)[0];f=f[~np.isnan(f)];best.append((round(er,2),giro,round(len(x)/v.SR,2),round(float(np.median(f)),0) if len(f) else 0,round(float(np.std(12*np.log2(f/np.median(f)))),1) if len(f) else 0,x,s))
        best.sort(key=lambda b:(b[0],abs(b[4]-3.8)));b=best[0];sf.write(f'voce/{n}_{var}.wav',b[5],v.SR);es.append((n,var,b[:5],b[6]));print(n,var,b[:5],b[6],'| altri',[q[:5] for q in best[1:3]],flush=True)
