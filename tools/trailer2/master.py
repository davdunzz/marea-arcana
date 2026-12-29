"""Dalla sala al disco: andamento, colore, colla e tetto."""
import numpy as np,soundfile as sf,pyloudnorm as pl,sys
from scipy.signal import butter,sosfilt,sosfiltfilt
from scipy.ndimage import minimum_filter1d,uniform_filter1d
SR=48000;BAR=2.5;Q='/home/claude/lavoro/trailer2/';x=np.load('/tmp/w/mix.npy').astype(np.float64);n=len(x);t=np.arange(n)/SR
# quanto forte, battuta per battuta (dB)
AND=[(0,-9),(1.4,-8),(1.5,-5),(3.4,-5),(3.6,-6),(5.9,-8),(6,-7),(7,-5),(7.9,-3.5),(8,-1.5),(12,-1),(16,-1.5),(17,-4),(19,-4.5),(19.9,-3),(20,-1.8),(25.9,-1),(26,-.5),(27,-1),(28,0),(32,0),(33,-2),(36,-4),(38,-4)]
x*=10**(np.interp(t/BAR,[a for a,_ in AND],[b for _,b in AND])/20)[:,None]
def scaffale(x,f,db,alto=True):y=sosfilt(butter(1,f,'high' if alto else 'low',fs=SR,output='sos'),x,axis=0);return x+y*(10**(db/20)-1)
def campana(x,f,db,q=1.):
    a=10**(db/40);w=2*np.pi*f/SR;al=np.sin(w)/2/q;b=np.array([1+al*a,-2*np.cos(w),1-al*a]);c=np.array([1+al/a,-2*np.cos(w),1-al/a]);return sosfilt(np.concatenate([b/c[0],c/c[0]])[None],x,axis=0)
x=campana(x,260,-3.2,.8);x=campana(x,520,-1.2,1.);x=campana(x,3200,3.2,.7);x=scaffale(x,6500,5.5);x=campana(x,52,2.2,.9)
# sott'acqua: dal tuffo alla spiaggia si sente tutto da lontano
sotto=np.interp(t,[8.70,8.80,12.1,12.55],[0,1,1,0])[:,None];y=sosfilt(butter(3,480,'low',fs=SR,output='sos'),x,axis=0)*1.25;x=x*(1-sotto)+y*sotto
def colla(x,soglia,rap,at,ri):
    e=np.sqrt(uniform_filter1d((x**2).mean(1),int(.02*SR))+1e-12);db=20*np.log10(e);gr=np.minimum(0,(soglia-db)*(1-1/rap));k=2400;gr=gr[::48];o=np.zeros_like(gr);g=0.;ca=np.exp(-1/(at*1000));cr=np.exp(-1/(ri*1000))
    for i,v in enumerate(gr):g=(ca if v<g else cr)*g+(1-(ca if v<g else cr))*v;o[i]=g
    return x*10**(np.interp(np.arange(len(x)),np.arange(len(o))*48,o)/20)[:,None]
def tetto(x,mx=.84):
    p=np.abs(x).max(1);g=np.minimum(1,mx/np.maximum(p,1e-9));g=minimum_filter1d(g,int(.006*SR));g=uniform_filter1d(g,int(.006*SR));return np.clip(x*g[:,None],-mx,mx)
m=pl.Meter(SR);x*=10**((-15-m.integrated_loudness(x))/20);x=colla(x,-17,2.0,.018,.22);
for _ in range(3):x*=10**((-14.2-m.integrated_loudness(x))/20);y=tetto(np.tanh(x*.9)/.9);x=x
x=y;f=int(.02*SR);x[:f]*=np.linspace(0,1,f)[:,None];sf.write(Q+'musica.wav',x.astype(np.float32),SR,subtype='FLOAT');print('volume %.1f LUFS'%m.integrated_loudness(x))
