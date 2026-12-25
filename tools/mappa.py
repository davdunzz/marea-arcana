"""Funzioni comuni ai generatori di mappe."""
import ctypes,numpy as np,cv2,json,os,heapq,math
from scipy import ndimage as ndi
_l=ctypes.CDLL('/home/claude/build/fastnoise.so');F=ctypes.POINTER(ctypes.c_float)
_p=lambda a:a.ctypes.data_as(F) if a is not None else None
class Mappa:
    def __init__(s,n,cell,out):
        s.n=n;s.c=cell;s.out=out;r=(np.arange(n)-(n-1)/2)*cell;s.X,s.Z=np.meshgrid(r.astype(np.float32),r.astype(np.float32));s.h=np.zeros((n,n),np.float32);s.half=(n-1)/2*cell;s.sc={}
    def noise(s,freq,oct=5,gain=.5,seed=1,t=0,w=None):
        o=np.empty((s.n,s.n),np.float32);_l.noise(_p(o),s.n,ctypes.c_float(s.c),ctypes.c_float(freq),oct,ctypes.c_float(gain),seed,t,_p(w[0]) if w else None,_p(w[1]) if w else None);return o
    def erode(s,m,drops,seed=1,minh=.5):
        s.h=np.ascontiguousarray(s.h,np.float32);m=np.ascontiguousarray(m,np.float32);_l.erode(_p(s.h),_p(m),s.n,int(drops),seed,ctypes.c_float(s.c),ctypes.c_float(minh))
    def thermal(s,t,it=20):
        s.h=np.ascontiguousarray(s.h,np.float32);t=np.ascontiguousarray(np.broadcast_to(np.float32(t),s.h.shape),np.float32).copy();_l.thermal(_p(s.h),_p(t),s.n,it,ctypes.c_float(s.c))
    def R(s,x,z,r,f):
        """1 dentro il raggio r, sfuma a 0 in f metri"""
        d=np.hypot(s.X-x,s.Z-z);return ss(1-(d-r)/f)
    def ix(s,x,z):return (np.asarray(x)+s.half)/s.c,(np.asarray(z)+s.half)/s.c
    def at(s,a,x,z):
        i,j=s.ix(x,z);return ndi.map_coordinates(a,[np.atleast_1d(j),np.atleast_1d(i)],order=1,mode='nearest')
    def hh(s,x,z):return float(s.at(s.h,x,z)[0])
    def flat(s,x,z,r,f,y=None,k=1.0):
        y=s.hh(x,z) if y is None else y;m=s.R(x,z,r,f)*k;s.h=s.h*(1-m)+y*m;return y
    def dist(s,mask):return cv2.distanceTransform((~mask).astype(np.uint8),cv2.DIST_L2,5)*s.c
    def line(s,pts,w=1):
        im=np.zeros((s.n,s.n),np.uint8);i,j=s.ix(np.array(pts)[:,0],np.array(pts)[:,1]);cv2.polylines(im,[np.stack([i,j],1).round().astype(np.int32)],False,255,w);return im>0
    def route(s,a,b,step=8,slope=9.0,avoid=None,water=0.8):
        """A* sulla griglia grossa: strade che seguono il terreno"""
        k=int(step/s.c);H=s.h[::k,::k];m=len(H);A=None if avoid is None else avoid[::k,::k]
        g=lambda p:(int(round((p[0]+s.half)/step)),int(round((p[1]+s.half)/step)));S,E=g(a),g(b);O=[(0,S)];G={S:0};P={}
        while O:
            _,c=heapq.heappop(O)
            if c==E:break
            for dx in(-2,-1,0,1,2):
                for dy in(-2,-1,0,1,2):
                    if (dx==0 and dy==0) or (abs(dx)==2 and abs(dy)!=1 and dy!=0) or (abs(dx)==2 and dy==0) or (abs(dy)==2 and dx==0):continue
                    q=(c[0]+dx,c[1]+dy)
                    if not(0<=q[0]<m and 0<=q[1]<m):continue
                    d=math.hypot(dx,dy)*step;dh=abs(H[q[1],q[0]]-H[c[1],c[0]]);co=d*(1+slope*min((dh/d),2)**1.3*4)
                    if H[q[1],q[0]]<water:co+=d*30
                    if A is not None:co+=d*float(A[q[1],q[0]])
                    ng=G[c]+co
                    if ng<G.get(q,1e18):G[q]=ng;P[q]=c;heapq.heappush(O,(ng+math.hypot(q[0]-E[0],q[1]-E[1])*step,q))
        r=[E]
        while r[-1]!=S:r.append(P[r[-1]])
        r=[(x*step-s.half,y*step-s.half) for x,y in r[::-1]];r[0]=tuple(a);r[-1]=tuple(b);return smooth(r)
    def carve(s,pts,w=3.0,f=9.0,minh=1.4,sig=14):
        """spiana la strada lungo il percorso"""
        p=resample(pts,s.c);y=s.at(s.h,p[:,0],p[:,1]);y=np.maximum(ndi.gaussian_filter1d(y,sig/s.c,mode='nearest'),minh)
        lab=np.zeros((s.n,s.n),np.int32);i,j=s.ix(p[:,0],p[:,1]);i=np.clip(i.round().astype(int),0,s.n-1);j=np.clip(j.round().astype(int),0,s.n-1);lab[j,i]=1
        d,idx=ndi.distance_transform_edt(lab==0,return_indices=True);Y=np.zeros((s.n,s.n),np.float32);Y[j,i]=y;t=ndi.gaussian_filter(Y[idx[0],idx[1]],1.2);d*=s.c
        m=ss(1-(d-w)/f);s.h=(s.h*(1-m)+t*m).astype(np.float32);return p,d
    def scatter(s,name,dens,step,seed,smin,smax,tilt=0,sink=0.0,extra=None):
        """griglia con disturbo + probabilita' = densita'"""
        r=np.random.default_rng(seed);k=int(2*s.half/step);g=(np.arange(k)+.5)*step-s.half;x,z=np.meshgrid(g,g);x=(x+r.uniform(-.48,.48,x.shape)*step).ravel();z=(z+r.uniform(-.48,.48,z.shape)*step).ravel()
        ok=r.random(len(x))<s.at(dens,x,z);x,z=x[ok],z[ok];y=s.at(s.h,x,z)-sink;a=r.uniform(0,2*np.pi,len(x));sc=r.uniform(0,1,len(x))**1.4*(smax-smin)+smin
        s.sc.setdefault(name,[]).append(np.stack([x,y,z,a,sc,r.random(len(x))],1).astype(np.float32));return len(x)
    def slope(s,sig=0):
        h=ndi.gaussian_filter(s.h,sig) if sig else s.h;gy,gx=np.gradient(h,s.c);return np.hypot(gx,gy)
    def save(s,ctrl,bio,meta):
        os.makedirs(s.out,exist_ok=True)
        if getattr(s,'compatta',False):      # arrotondata al centimetro e compressa: due mega invece di diciassette
            import zstandard;s.h=np.where(s.h<-14,np.round(s.h*32)/32,np.round(s.h*128)/128).astype('<f4');open(s.out+'/altezza_z.bin','wb').write(zstandard.ZstdCompressor(level=19).compress(s.h.tobytes()))
        else:s.h.astype('<f4').tofile(s.out+'/altezza.bin')
        cv2.imwrite(s.out+'/controllo.png',np.dstack([(np.clip(ctrl[k],0,1)*255).astype(np.uint8) for k in(2,1,0,3)]))
        b=[cv2.resize(np.clip(bio[k],0,1).astype(np.float32),(512,512),interpolation=cv2.INTER_AREA) for k in(2,1,0,3)];cv2.imwrite(s.out+'/bioma.png',(np.dstack(b)*255).astype(np.uint8))
        campi=meta.pop('_campi',np.zeros_like(s.h));ap=meta.pop('_aperto');cv2.imwrite(s.out+'/campi.png',np.dstack([np.zeros((1024,1024),np.uint8),(cv2.resize(np.clip(ap,0,1).astype(np.float32),(1024,1024),interpolation=cv2.INTER_AREA)*255).astype(np.uint8),(cv2.resize(np.clip(campi,0,1).astype(np.float32),(1024,1024),interpolation=cv2.INTER_AREA)*255).astype(np.uint8)]))
        fo=meta['foglia'];q=int(fo/s.c);k=(s.n-1)//q;lim=np.zeros((k,k,2),np.float32)
        for j in range(k):
            for i in range(k):b=s.h[j*q:(j+1)*q+1,i*q:(i+1)*q+1];lim[j,i]=b.min(),b.max()
        lim.astype('<f4').tofile(s.out+'/limiti.bin')
        # flora ordinata per blocchi: vicina (64 m) e sagome lontane (256 m); 12 numeri di matrice + 4 personalizzati
        sp={};blob=[];off=0
        for nome,l in s.sc.items():
            r=np.concatenate(l);base,_,v=nome.partition('#');x,y,z,an,sc,rn=r.T;ca,sa=np.cos(an)*sc,np.sin(an)*sc;ze=np.zeros_like(x)
            B=np.stack([ca,ze,sa,x,ze,sc,ze,y,-sa,ze,ca,z,rn,np.full_like(x,v=='a'),np.full_like(x,v=='n'),np.random.default_rng(1).random(len(x)).astype(np.float32)],1)
            sp.setdefault(base,[]).append(B)
        tab={}
        for base,l in sp.items():
            B=np.concatenate(l);cx=np.floor((B[:,3]+s.half)/64).astype(int);cz=np.floor((B[:,11]+s.half)/64).astype(int);o=np.lexsort((cx,cz,cx//4,cz//4));B,cx,cz=B[o],cx[o],cz[o];key=cz*1000+cx;br=np.flatnonzero(np.diff(key))+1;st=np.concatenate([[0],br]);en=np.concatenate([br,[len(B)]])
            K=(cz//4)*1000+cx//4;br2=np.flatnonzero(np.diff(K))+1;s2=np.concatenate([[0],br2]);e2=np.concatenate([br2,[len(B)]])
            tab[base]=dict(o=off,n=len(B),v=[[int(cx[a]),int(cz[a]),int(a),int(b-a)] for a,b in zip(st,en)],l=[[int(cx[a]//4),int(cz[a]//4),int(a),int(b-a)] for a,b in zip(s2,e2)]);off+=len(B);blob.append(B)
        np.concatenate(blob).astype('<f4').tofile(s.out+'/flora.bin')
        meta.update(n=s.n,cella=s.c,flora=tab);json.dump(meta,open(s.out+'/mappa.json','w'),ensure_ascii=False,separators=(',',':'));print({k:v['n'] for k,v in tab.items()})
def ss(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def resample(p,st):
    p=np.array(p,float);d=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(p,axis=0).T))]);t=np.arange(0,d[-1],st);return np.stack([np.interp(t,d,p[:,0]),np.interp(t,d,p[:,1])],1)
def smooth(p,it=3):
    p=np.array(p,float)
    q=resample(p,6)
    if len(q)>8:
        a=q[0].copy(),q[-1].copy();q=np.stack([ndi.gaussian_filter1d(q[:,k],3.2,mode='nearest') for k in(0,1)],1);q[0],q[-1]=a
    return q
def hill(m,az=315,alt=45):
    gy,gx=np.gradient(m.h,m.c);l=np.array([-.5,.7,-.5]);l/=np.linalg.norm(l);n=np.sqrt(gx**2+gy**2+1);return np.clip((-gx*l[0]+l[1]-gy*l[2])/n,0,1)
def preview(m,f,col=None,pts=None,size=1100):
    s=hill(m)*.75+.35;h=m.h;c=np.zeros((*h.shape,3),np.float32);c[:]=(70,140,95);c[h<2.2]=(150,205,225);c[h>150]=(150,160,165);c[h>230]=(245,245,245)
    if col is not None:
        for a,k in col:c=c*(1-a[...,None])+np.array(k,np.float32)*a[...,None]
    sl=m.slope();r=ss((sl-.75)/.4)[...,None];c=c*(1-r)+np.array((120,125,130),np.float32)*r;c*=s[...,None];w=h<0;dd=np.clip(-h/40,0,1)[...,None];c=np.where(w[...,None],(1-dd)*np.array((190,170,70))+dd*np.array((110,60,20)),c)
    c=cv2.resize(np.clip(c,0,255).astype(np.uint8),(size,size),interpolation=cv2.INTER_AREA)
    for n,(x,z) in (pts or {}).items():
        i,j=m.ix(x,z);p=(int(i/m.n*size),int(j/m.n*size));cv2.circle(c,p,4,(40,40,255),-1);cv2.putText(c,n,(p[0]+6,p[1]+4),0,.42,(0,0,0),2);cv2.putText(c,n,(p[0]+6,p[1]+4),0,.42,(255,255,255),1)
    cv2.imwrite(f,c)
