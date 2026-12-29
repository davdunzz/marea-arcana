"""Il suono del filmato: musica, voce, rumori delle riprese, qualche colpo in piu'."""
import os,sys,numpy as np,soundfile as sf,soxr,pyloudnorm as pl
sys.path.insert(0,'/home/claude/lavoro/trailer2')
from scaletta import *
from scipy.signal import butter,sosfilt,fftconvolve
from scipy.ndimage import uniform_filter1d,minimum_filter1d
SR=48000;A='/home/claude/marea-arcana/assets/audio/';R,F=tempi();DUR=F/FPS;N=int(DUR*SR);m=pl.Meter(SR)
def apri(p):
    x,sr=sf.read(p,dtype='float64',always_2d=True)
    if sr!=SR:x=soxr.resample(x,sr,SR)
    return np.repeat(x,2,1) if x.shape[1]==1 else x[:,:2]
def filtra(x,a=None,b=None,o=2):
    if a:x=sosfilt(butter(o,a,'high',fs=SR,output='sos'),x,axis=0)
    if b:x=sosfilt(butter(o,b,'low',fs=SR,output='sos'),x,axis=0)
    return x
def campana(x,f,db,q=1.):
    a=10**(db/40);w=2*np.pi*f/SR;al=np.sin(w)/2/q;b=np.array([1+al*a,-2*np.cos(w),1-al*a]);c=np.array([1+al/a,-2*np.cos(w),1-al/a]);return sosfilt(np.concatenate([b/c[0],c/c[0]])[None],x,axis=0)
def sala(sec,chiaro,seme):
    r=np.random.default_rng(seme);n=int(sec*1.2*SR);k=np.arange(n)/SR;x=r.normal(0,1,(n,2))*np.exp(-6.9*k/sec)[:,None];x=filtra(x,180,chiaro);return x/np.sqrt((x**2).sum()/2)
def riverbera(x,h,q,rit):
    y=np.zeros((len(x)+len(h)+int(rit*SR),2));y[:len(x)]+=x;c=np.stack([fftconvolve(x[:,i],h[:,i]) for i in(0,1)],1);d=int(rit*SR);y[d:d+len(c)]+=c*q;return y
def metti(b,x,t,g=1.):
    i=int(t*SR);x=x[:max(0,N-i)];b[i:i+len(x)]+=x*g
def stringi(x,soglia,rap,at=.005,ri=.09):
    e=np.sqrt(uniform_filter1d((x**2).mean(1),int(.01*SR))+1e-12);d=20*np.log10(e);g=np.minimum(0,(soglia-d)*(1-1/rap))[::48];o=np.zeros_like(g);v=0;ca=np.exp(-1/(at*1000));cr=np.exp(-1/(ri*1000))
    for i,z in enumerate(g):v=(ca if z<v else cr)*v+(1-(ca if z<v else cr))*z;o[i]=v
    return x*10**(np.interp(np.arange(len(x)),np.arange(len(o))*48,o)/20)[:,None]
def voce():
    b=np.zeros((N,2));sec=np.zeros(N);corta=sala(.5,6000,1);lunga=sala(2.6,3800,2)
    for n,chi,t,db in VOCI:
        x=apri(Q+f'voce/{n}_{chi}.wav');x=filtra(x,62)
        if chi=='voragine':
            x=campana(x,300,-2,1);g=np.concatenate([x*.0,x])[:len(x)];y=riverbera(x,sala(3.8,3000,5),1.25,.05);y=y*10**((-17.5+db-m.integrated_loudness(x))/20)
        else:
            x=campana(x,115,3.0,.8);x=campana(x,320,-2.2,1.1);x=campana(x,3300,3.0,.8);x=stringi(x,-26,3.0);x*=10**((-15.6+db-m.integrated_loudness(x))/20);y=riverbera(riverbera(x,corta,.16,.012),lunga,.17,.055)
        metti(b,y,t);i=int(t*SR);sec[i:i+len(x)]=1
    return b,sec
def rumori():
    b=np.zeros((N,2))
    for (n,da,_,_,db,_x),f,q in R:
        p=Q+f'girati/{n}.wav'
        if not os.path.exists(p):continue
        da=max(da-inizio(n),0);x=apri(p)[int(da*SR):int((da+q/FPS)*SR+.06*SR)];k=int(.03*SR)
        if len(x)<k*3:continue
        x[:k]*=np.linspace(0,1,k)[:,None];x[-int(.07*SR):]*=np.linspace(1,0,int(.07*SR))[:,None];l=m.integrated_loudness(x) if len(x)>SR*.5 else -30;g=0 if not np.isfinite(l) else np.clip(-20+db-l,-30,14);metti(b,filtra(x,38),f/FPS,10**(g/20))
    return b
def ambiente():
    """il mare all'inizio e alla fine, il vento della tempesta, i colpi sui tagli"""
    b=np.zeros((N,2));on=apri(A+'a_onde.ogg');ga=apri(A+'a_gabbiani.ogg');ve=apri(A+'a_vento.ogg');pi=apri(A+'a_pioggia.ogg');tu=apri(A+'s_tuono.ogg')
    def tratto(x,a,z,db,su=.8,giu=.6):
        n=int((z-a)*SR);x=np.tile(x,(n//len(x)+1,1))[:n].copy();k=np.arange(n)/SR;x*=np.interp(k,[0,su,(z-a)-giu,z-a],[0,1,1,0])[:,None];metti(b,x,a,10**((db-m.integrated_loudness(x))/20) if len(x)>SR else 0)
    tratto(on,0,4.2,-26,1.0,.5);tratto(ga,.6,4.0,-33,1.2,.8);tratto(ve,3.6,8.8,-25,.3,.1);tratto(pi,3.6,8.8,-28,.3,.1);tratto(on,12.5,15.4,-28,.5,.5);tratto(on,79.8,DUR,-31,1.5,2.5)
    for t,db in((4.05,-19),(5.75,-22),(6.6,-20),(8.2,-21)):metti(b,tu,t,10**((db-m.integrated_loudness(tu))/20))
    return b
def tutto():
    mu=apri(Q+'musica.wav')[:N];mu=np.concatenate([mu,np.zeros((N-len(mu),2))]) if len(mu)<N else mu;vo,s=voce();ru=rumori();am=ambiente()
    k=uniform_filter1d(uniform_filter1d(np.minimum(uniform_filter1d(s,int(.12*SR))*3,1.),int(.16*SR)),int(.10*SR));giu=10**(-k*5.2/20)[:,None];muta=np.interp(np.arange(N)/SR,[64.9,65.05,69.6,69.95],[1,.92,.92,1])[:,None]
    x=mu*giu*muta+vo+(ru+am)*10**(-k*3.0/20)[:,None]
    for _ in range(2):x*=10**((-14.0-m.integrated_loudness(x))/20);p=np.abs(x).max(1);g=np.minimum(1,.86/np.maximum(p,1e-9));g=uniform_filter1d(minimum_filter1d(g,int(.007*SR)),int(.007*SR));y=np.clip(x*g[:,None],-.86,.86)
    y[:int(.05*SR)]*=np.linspace(0,1,int(.05*SR))[:,None];j=int(2.2*SR);y[-j:]*=(np.linspace(1,0,j)**1.4)[:,None];sf.write(Q+'suono.wav',y,SR,subtype='PCM_24');print('suono: %.1f s, %.1f LUFS, voce %.1f, rumori %.1f, picco %.2f'%(DUR,m.integrated_loudness(y),m.integrated_loudness(vo),m.integrated_loudness(ru+am),np.abs(y).max()))
if __name__=='__main__':tutto()
