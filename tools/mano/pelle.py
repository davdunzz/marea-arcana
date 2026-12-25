"""Le due immagini della pelle della mano: colore (moltiplica il tono scelto) e rilievo+ruvidezza. Tutto calcolato sulla mano a riposo."""
from fp import *;from maglia import *
from PIL import Image
import scipy.ndimage as ndi
LATO=1024
MANOF=np.where(UVq.reshape(len(Q),-1,2)[:,:,1].max(1)<.5)[0]      # solo l'isola della mano: l'avambraccio sta sotto la manica
Qm=Q[MANOF];Um=UVq[MANOF];u0,u1=Um.reshape(-1,2).min(0),Um.reshape(-1,2).max(0);sc=(1-2*.012)/(u1-u0).max();Um=(Um-u0)*sc+.012;Um[...,1]=1-Um[...,1]      # v verso il basso, come glTF
UNG={1:(.5,5.6,17.6,30.0),2:(1.0,5.2,13.6,26.2),3:(.8,5.2,12.6,25.8),4:(.5,4.8,14.6,26.6),5:(.6,3.7,12.3,20.0)}      # centro, mezza larghezza, cuticola, bordo (mm)
def liscio(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def rumore(p,seme=0):
    """rumore di valore 3D, p in unita' di cella"""
    r=np.random.default_rng(seme).random((64,64,64));i=np.floor(p).astype(int);f=p-i;f=f*f*(3-2*f);o=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1):o=o+r[(i[...,0]+a)&63,(i[...,1]+b)&63,(i[...,2]+c)&63]*np.where(a,f[...,0],1-f[...,0])*np.where(b,f[...,1],1-f[...,1])*np.where(c,f[...,2],1-f[...,2])
    return o
def celle(p,seme=0):
    """distanza dal bordo di celle di Voronoi: la trama fine della pelle"""
    r=np.random.default_rng(seme).random((32,32,32,3));i=np.floor(p).astype(int);d1=np.full(p.shape[:-1],9.);d2=d1.copy()
    for a in(-1,0,1):
        for b in(-1,0,1):
            for c in(-1,0,1):
                j=i+np.array([a,b,c]);q=j+r[j[...,0]&31,j[...,1]&31,j[...,2]&31];d=np.linalg.norm(p-q,axis=-1);n=d<d1;d2=np.where(n,d1,np.minimum(d2,d));d1=np.where(n,d,d1)
    return d2-d1
def cuoci():
    V,F_,A,U=P0,Qm,W,Um
    for _ in range(3):V,F_,A,U=dividi(V,F_,A,U)
    N=normali(V,F_);R,cop=rasterizza(U,F_,np.concatenate([V,N,A],1),LATO);ma=cop>0
    # riempi il fuori con il vicino piu' prossimo, cosi' i bordi non sporcano
    ix=ndi.distance_transform_edt(~ma,return_distances=False,return_indices=True);R=R[ix[0],ix[1]];p=R[...,:3]*1000;n=R[...,3:6];n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9);w=R[...,6:]
    h=np.zeros(p.shape[:2]);col=np.ones(p.shape[:2]+(3,));ru=np.full(p.shape[:2],.52);dorso=liscio(.05,.6,-n[...,2]);palmo=liscio(.05,.6,n[...,2])
    ung=np.zeros_like(h)
    # nocche e pieghe
    for k in range(1,6):
        wk=w[...,[OS.index('f%d-%d'%(k,i)) for i in(1,2,3)]].sum(-1);dito=liscio(.35,.8,wk)
        for i in(2,3):
            J_=TESTA['f%d-%d'%(k,i)]*1000;f1,b1,d1=assi('f%d-%d'%(k,i-1));f2,b2,d2=assi('f%d-%d'%(k,i));d_=d1+d2;d_/=np.linalg.norm(d_);b_=b1+b2;b_/=np.linalg.norm(b_);f_=np.cross(d_,b_);q=p-J_;t=q@d_;s=q@f_;de=liscio(.10,.65,-(n@b_));pa=liscio(.10,.65,n@b_)
            mez={1:9.5,2:8.0,3:8.2,4:7.6,5:6.6}[k];lat=np.exp(-(s/(mez*.80))**4);r=np.random.default_rng(k*10+i);on=(rumore(np.stack([s*.35+k*7,t*.05+i*3,np.zeros_like(s)],-1),k)-.5)*1.5
            forza=1.0 if i==2 else .62
            for j in range(-3,4):
                t0=j*1.45+r.normal(0,.22)+np.sign(j)*s*s*.012+on;h-=(.30*forza*(1-abs(j)/5.2)*(1+r.normal(0,.25)))*np.exp(-((t-t0)/.34)**2)*lat*de*np.exp(-(t/5.6)**2)*dito
            h+=.34*forza*np.exp(-(t/5.2)**2)*lat*de*dito       # il cuscinetto della nocca
            for j,a in((0,.55),(1,.25)):h-=a*np.exp(-((t-j*1.9-on*.7)/.42)**2)*np.exp(-(s/(mez*1.05))**6)*pa*dito
            ro=np.exp(-(t/6.5)**2)*de*dito*forza;col*=1-ro[...,None]*np.array([.02,.165,.17]);ru+=ro*.06
        # nocche grandi, polpastrelli
        J_=TESTA['f%d-1'%k]*1000 if k>1 else TESTA['f1-2']*1000;q=p-J_;ro=np.exp(-((np.linalg.norm(q*np.array([1,.8,.5]),axis=-1))/10.5)**2)*dorso*.8;col*=1-ro[...,None]*np.array([.02,.15,.15])
        f_,b_,d_=assi('f%d-3'%k);J_=TESTA['f%d-3'%k]*1000;q=p-J_;t=q@d_;s=q@f_;L=((CODA['f%d-3'%k]*1000)-J_)@d_;pu=liscio(L*.45,L*.95,t)*liscio(.3,.8,w[...,OS.index('f%d-3'%k)]);col*=1-pu[...,None]*np.array([.0,.13,.115])
        c0,hw,cu,bo=UNG[k];x=(s-c0)/hw;de=liscio(.0,.35,-(n@b_))*liscio(.4,.8,w[...,OS.index('f%d-3'%k)]);bc=cu+x*x*2.3;bt=bo-np.abs(x)**2.6*2.0
        m=liscio(0,.55,t-bc)*liscio(0,.45,bt-t)*liscio(0,.10,1-np.abs(x))*de;ung=np.maximum(ung,m)
        bordo=liscio(-.9,0,bt-t-1.0-0)*0;lun=liscio(1.0,0,((t-bc)-1.9+x*x*2.2)/.9)*m;libero=liscio(1.25,.75,bt-t)*m
        c=np.array([1.04,.90,.86])*np.ones(p.shape[:2]+(3,));c=c*(1-lun[...,None])+np.array([1.13,1.05,1.01])*lun[...,None];c=c*(1-libero[...,None])+np.array([1.22,1.20,1.13])*libero[...,None];col=col*(1-m[...,None])+c*m[...,None]
        sol=np.exp(-((t-bc+.10)/.42)**2)*liscio(1.12,.95,np.abs(x))*de+np.exp(-((np.abs(x)-1.03)*hw/.45)**2)*liscio(0,1.5,t-bc)*liscio(-1.0,0,bt-t)*de;h-=sol*.34;col*=1-(sol*.30)[...,None]*np.array([.55,1,1])
        h+=m*(.12+.018*np.sin(s*5.2+k)+.10*libero);cut=np.exp(-((t-bc+1.0)/.55)**2)*liscio(1.05,.8,np.abs(x))*de;h+=cut*.10
    # vene sul dorso
    def curva(P_,larga,alta):
        global _
        P_=np.array(P_,float);d=np.full(p.shape[:2],99.)
        for a,b in zip(P_,P_[1:]):
            v=b-a;u=np.clip(((p[...,:2]-a)@v)/(v@v),0,1);d=np.minimum(d,np.linalg.norm(p[...,:2]-(a+u[...,None]*v),axis=-1))
        return alta*np.exp(-(d/larga)**2)
    on=(rumore(p/9.,5)-.5)[...,None]*np.array([5.,4.]);pp=p.copy();p=p.copy();p[...,:2]+=on;ve=curva([(-6,-10),(-9,18),(-13,42),(-11,66),(-9,88)],1.5,.36)+curva([(-10,30),(2,50),(7,70),(12,92)],1.3,.30)+curva([(-13,42),(-22,58),(-27,80)],1.2,.26)+curva([(20,2),(16,26),(3,50)],1.4,.28);p=pp;ve*=dorso*liscio(.5,.2,w[...,[OS.index('f%d-1'%k) for k in range(1,6)]].sum(-1));h+=ve;col*=1-(ve/.36)[...,None]*np.array([.075,.02,-.01])
    # linee del palmo
    for P_ in([(34,42),(20,60),(4,78),(-10,86)],[(33,50),(14,56),(-8,52),(-26,40)],[(30,60),(14,50),(5,34),(3,14)]):
        l=curva(P_,.75,1.)*palmo*liscio(.6,.3,w[...,[OS.index('f%d-1'%k) for k in range(1,6)]].sum(-1));h-=l*.45;col*=1-l[...,None]*np.array([.10,.22,.22])
    nu=1-ung
    # grana: celle fini piu' solchi incrociati sul dorso
    ce=celle(p/np.array([.95,1.25,.95]),3);h-=.075*np.exp(-(ce/.16)**2)*nu*(.55+.45*dorso);ce=celle(p/2.6+4.,7);h-=.055*np.exp(-(ce/.10)**2)*nu*dorso;h+=(rumore(p/.45,11)-.5)*.03*nu
    ma1=rumore(p/7.,21)*.6+rumore(p/2.6,22)*.4;col*=(1+(ma1-.5)[...,None]*np.array([.10,.17,.16])*nu[...,None]);col*=1+palmo[...,None]*np.array([.05,.02,.02])*nu[...,None]
    ru+=(rumore(p/3.,31)-.5)*.10+palmo*.04-pu*.0;ru=ru*(1-ung)+(.24+.05*rumore(p/2.,3))*ung
    # rilievo: gradiente dell'altezza nel piano tangente (assi u e v dell'immagine)
    Pu=np.gradient(p,axis=1);Pv=np.gradient(p,axis=0);lu=np.maximum(np.linalg.norm(Pu,axis=-1),1e-3);lv=np.maximum(np.linalg.norm(Pv,axis=-1),1e-3);hs=ndi.gaussian_filter(h,.55);gx=np.gradient(hs,axis=1)/lu;gy=np.gradient(hs,axis=0)/lv;fuori=(lu>1.2)|(lv>1.2);gx[fuori]=0;gy[fuori]=0
    nm=np.stack([-gx,gy,np.ones_like(gx)],-1);nm/=np.linalg.norm(nm,axis=-1,keepdims=True)
    for a in(nm,col):
        for c in range(3):a[...,c]=np.where(ma,a[...,c],a[...,c][ix[0],ix[1]])
    ru=np.where(ma,ru,ru[ix[0],ix[1]]);C=np.clip(col*.74,0,1);im=np.concatenate([C,ung[...,None]],-1)
    return im,np.stack([nm[...,0]*.5+.5,nm[...,1]*.5+.5,np.clip(ru,0,1)],-1),h,ma
if __name__=='__main__':
    C,N_,h,ma=cuoci();T='/home/claude/marea-arcana/assets/tex/'
    Image.fromarray((C*255+.5).astype('u1')).save(T+'mano_d.png');Image.fromarray((N_*255+.5).astype('u1')).save(T+'mano_n.png')
    o=np.concatenate([C[...,:3],np.repeat(np.clip(h[...,None]*.8+.5,0,1),3,-1)],1);Image.fromarray((o*255).astype('u1')).resize((1800,900)).save('/tmp/f/pt.jpg',quality=88);print('altezza',h.min().round(2),h.max().round(2),'copertura',ma.mean().round(2))
