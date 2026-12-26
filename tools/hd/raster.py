"""Un piccolo fotografo di modelli: proietta triangoli in ortografica e ne ricava colore, normale, profondita' e trasparenza.
Serve per le carte delle fronde, le sagome lontane e le piante semplificate."""
import numpy as np,cv2
from numba import njit,prange
def mip(im):
    """catena di riduzioni, dal pieno a 1 pixel (float32 0..1, colore moltiplicato per la trasparenza)"""
    a=im.astype(np.float32)/255. if im.dtype==np.uint8 else im.astype(np.float32)
    if a.shape[2]==4:a=a.copy();a[...,:3]*=a[...,3:]
    l=[a]
    while min(a.shape[:2])>1:a=cv2.resize(a,(max(1,a.shape[1]//2),max(1,a.shape[0]//2)),interpolation=cv2.INTER_AREA);l.append(a if a.ndim==3 else a[...,None])
    return l
def impacca(M):
    """tutte le riduzioni di tutte le texture in un solo vettore"""
    off=[];d=[];o=0
    for m in M:
        r=[]
        for a in m:r.append((o,a.shape[0],a.shape[1]));d.append(a.reshape(-1,a.shape[2]));o+=a.shape[0]*a.shape[1]
        off.append(r)
    n=max(len(r) for r in off);T=np.zeros((len(M),n,3),np.int64);L=np.zeros(len(M),np.int64)
    for i,r in enumerate(off):
        L[i]=len(r)
        for k in range(n):T[i,k]=r[min(k,len(r)-1)]
    return np.concatenate(d).astype(np.float32),T,L
@njit(cache=True)
def _camp(D,o,h,w,u,v):
    x=(u%1.)*w-.5;y=(v%1.)*h-.5;x0=int(np.floor(x));y0=int(np.floor(y));fx=x-x0;fy=y-y0;a=x0%w;b=(x0+1)%w;c=y0%h;d=(y0+1)%h
    return (D[o+c*w+a]*(1-fx)+D[o+c*w+b]*fx)*(1-fy)+(D[o+d*w+a]*(1-fx)+D[o+d*w+b]*fx)*fy
@njit(cache=True)
def _disegna(P,N,U,I,mat,CD,CT,CL,ND,NT,NL,haN,W,H,soglia,Z,C,NN,ID,due):
    """P in pixel (x destra, y giu', z verso chi guarda)"""
    for t in range(I.shape[0]):
        a,b,c=I[t,0],I[t,1],I[t,2];x0,y0,z0=P[a];x1,y1,z1=P[b];x2,y2,z2=P[c]
        ar=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(ar)<1e-9:continue
        mx=max(0,int(np.floor(min(x0,x1,x2)-.5)));Mx=min(W-1,int(np.ceil(max(x0,x1,x2)-.5)));my=max(0,int(np.floor(min(y0,y1,y2)-.5)));My=min(H-1,int(np.ceil(max(y0,y1,y2)-.5)))
        if mx>Mx or my>My:continue
        m=mat[t];u0,v0=U[a];u1,v1=U[b];u2,v2=U[c]
        # quanto e' fitta la texture qui: sceglie la riduzione giusta
        _,h_,w_=CT[m,0];au=abs((u1-u0)*(v2-v0)-(u2-u0)*(v1-v0))*w_*h_;lv=0
        if au>0:lv=int(max(0.,.5*np.log2(max(au/abs(ar),1e-9))+.15))
        lv=min(lv,CL[m]-1);o,h,w=CT[m,lv]
        # tangente dal verso delle uv
        du1,dv1,du2,dv2=u1-u0,v1-v0,u2-u0,v2-v0;det=du1*dv2-du2*dv1
        ex1,ey1,ez1,ex2,ey2,ez2=x1-x0,y1-y0,z1-z0,x2-x0,y2-y0,z2-z0
        if abs(det)>1e-12:tx,ty,tz=(ex1*dv2-ex2*dv1)/det,(ey1*dv2-ey2*dv1)/det,(ez1*dv2-ez2*dv1)/det;bx,by,bz=(ex2*du1-ex1*du2)/det,(ey2*du1-ey1*du2)/det,(ez2*du1-ez1*du2)/det
        else:tx,ty,tz,bx,by,bz=1.,0.,0.,0.,1.,0.
        for y in range(my,My+1):
            for x in range(mx,Mx+1):
                px,py=x+.5,y+.5;w0=((x1-px)*(y2-py)-(x2-px)*(y1-py))/ar;w1=((x2-px)*(y0-py)-(x0-px)*(y2-py))/ar;w2=1-w0-w1
                if w0<-1e-6 or w1<-1e-6 or w2<-1e-6:continue
                z=w0*z0+w1*z1+w2*z2
                if z<=Z[y,x]:continue
                u=w0*u0+w1*u1+w2*u2;v=w0*v0+w1*v1+w2*v2;q=_camp(CD,o,h,w,u,v)
                if q[3]<soglia:continue
                nx=w0*N[a,0]+w1*N[b,0]+w2*N[c,0];ny=w0*N[a,1]+w1*N[b,1]+w2*N[c,1];nz=w0*N[a,2]+w1*N[b,2]+w2*N[c,2];l=(nx*nx+ny*ny+nz*nz)**.5+1e-9;nx/=l;ny/=l;nz/=l
                if haN[m]:
                    k=min(lv,NL[m]-1);o2,h2,w2_=NT[m,k];g=_camp(ND,o2,h2,w2_,u,v);gx,gy,gz=g[0]*2-1,g[1]*2-1,g[2]*2-1
                    d=tx*nx+ty*ny+tz*nz;ax,ay,az=tx-nx*d,ty-ny*d,tz-nz*d;l=(ax*ax+ay*ay+az*az)**.5+1e-9;ax/=l;ay/=l;az/=l
                    d=bx*nx+by*ny+bz*nz;cx,cy,cz=bx-nx*d,by-ny*d,bz-nz*d;l=(cx*cx+cy*cy+cz*cz)**.5+1e-9;cx/=l;cy/=l;cz/=l
                    # la normale gl ha il verde verso l'alto della texture, cioe' v che cala
                    qx=ax*gx-cx*gy+nx*gz;qy=ay*gx-cy*gy+ny*gz;qz=az*gx-cz*gy+nz*gz;l=(qx*qx+qy*qy+qz*qz)**.5+1e-9;nx,ny,nz=qx/l,qy/l,qz/l
                if nz<0:
                    if due:nx,ny,nz=-nx,-ny,-nz
                    else:nz=-nz*.2
                Z[y,x]=z;C[y,x,0]=q[0]/q[3];C[y,x,1]=q[1]/q[3];C[y,x,2]=q[2]/q[3];NN[y,x,0]=nx;NN[y,x,1]=-ny;NN[y,x,2]=nz;ID[y,x]=t
def fotografa(parti,V,ctr,mezzo,W,H,ss=2,soglia=.5,due=True):
    """parti: lista di (P,N,U,I,colore rgba uint8,normale rgb uint8|None). V: righe destra, alto, verso chi guarda. mezzo: mezza larghezza e mezza altezza inquadrate.
    -> colore rgb lineare 0..1, alfa, normale (x destra, y alto, z a noi), profondita'"""
    PP=[];NN_=[];UU=[];II=[];mm=[];CM=[];NM=[];ha=[];o=0
    for i,(P,N,U,I,c,n) in enumerate(parti):
        PP.append(P);NN_.append(N);UU.append(U);II.append(np.asarray(I,np.int64).reshape(-1,3)+o);mm.append(np.full(len(II[-1]),i,np.int64));o+=len(P)
        if c.ndim==1:c=np.full((1,1,4),c,np.uint8)
        if c.shape[2]==3:c=np.dstack([c,np.full(c.shape[:2],255,np.uint8)])
        CM.append(mip(c));NM.append(mip(n) if n is not None else mip(np.full((1,1,3),(128,128,255),np.uint8)));ha.append(n is not None)
    P=np.concatenate(PP).astype(np.float64);N=np.concatenate(NN_).astype(np.float64);U=np.concatenate(UU).astype(np.float64);I=np.concatenate(II);m=np.concatenate(mm)
    CD,CT,CL=impacca(CM);ND,NT,NL=impacca(NM);w,h=W*ss,H*ss;q=(P-ctr)@V.T;s=min(w/2/mezzo[0],h/2/mezzo[1]);p=np.stack([w/2+q[:,0]*w/2/mezzo[0],h/2-q[:,1]*h/2/mezzo[1],q[:,2]*s],1);n=N@V.T;n[:,1]*=-1
    Z=np.full((h,w),-1e18);C=np.zeros((h,w,3),np.float32);NN=np.zeros((h,w,3),np.float32);ID=np.full((h,w),-1,np.int64)
    _disegna(p,n,U,I,m,CD,CT,CL,ND,NT,NL,np.array(ha),w,h,soglia,Z,C,NN,ID,due);return C,(ID>=0).astype(np.float32),NN,np.where(ID>=0,Z/s,np.nan),ss
def occlusione(Z,A,r,forza):
    """ombra fra foglia e foglia: chi sta sotto la media dei vicini si scurisce"""
    z=np.where(A>0,Z,np.nan);b=np.nan_to_num(z,nan=0.);o=np.zeros_like(A)
    for k in(r,r*2.6):
        w=cv2.GaussianBlur(A,(0,0),k);m=cv2.GaussianBlur((b*A).astype(np.float32),(0,0),k)/np.maximum(w,1e-4);o+=np.clip((m-b)*forza,0,1)*.5*np.clip(w*1.3,0,1)
    return np.clip(1-o,0,1)*A
def riduci(C,A,N,ss,extra=()):
    """media sui pixel coperti, poi riempie il vuoto coi colori vicini (niente aloni)"""
    h,w=A.shape;H,W=h//ss,w//ss;f=lambda x:cv2.resize(x.astype(np.float32),(W,H),interpolation=cv2.INTER_AREA);a=f(A);k=np.maximum(a,1e-4)
    c=f(C*A[...,None])/k[...,None];n=f(N*A[...,None])/k[...,None];e=[f(np.nan_to_num(x)*A)/k for x in extra];c=riempi(c,a);n=riempi(n,a);l=np.linalg.norm(n,axis=2,keepdims=True);n=np.where(l>1e-3,n/np.maximum(l,1e-3),np.array([0,0,1.],np.float32));return c,a,n,e
def riempi(c,a):
    """spinge il colore dei bordi nelle zone vuote"""
    L=[(c*(a>.02)[...,None],(a>.02).astype(np.float32))]
    while min(L[-1][0].shape[:2])>2:
        x,k=L[-1];h,w=k.shape;x2=cv2.resize(x,(w//2,h//2),interpolation=cv2.INTER_AREA);k2=cv2.resize(k,(w//2,h//2),interpolation=cv2.INTER_AREA);L.append((x2,k2))
    x,k=L[-1];q=x/np.maximum(k,1e-4)[...,None]
    for x,k in L[-2::-1]:
        q=cv2.resize(q,(k.shape[1],k.shape[0]),interpolation=cv2.INTER_LINEAR);kk=np.clip(k,0,1)[...,None];q=np.where(kk>.999,x,x+q*(1-kk))
    return q
def con_alfa(c,alfa=None):
    """le copie in jpg hanno perso la trasparenza: dove lo sfondo e' nero la si ricava dal nero"""
    if alfa is not None:return np.dstack([c[...,:3],cv2.resize(alfa,(c.shape[1],c.shape[0]),interpolation=cv2.INTER_CUBIC)])
    m=c[...,:3].max(2)
    if (m<8).mean()<.06:return c
    return np.dstack([c[...,:3],(np.clip((m.astype(np.float32)-7)/16,0,1)*255).astype(np.uint8)])
def srgb(c):c=np.clip(c,0,1);return (np.where(c<.0031308,c*12.92,1.055*c**(1/2.4)-.055)*255+.5).astype(np.uint8)
def lin(c):c=c.astype(np.float32)/255.;return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)

# ---------- dal modello pesante a quello leggero: il dettaglio perso finisce nella normale
def tangenti(P,N,U,I):
    """tangente per vertice (x lungo u) e verso: la binormale va verso l'alto della texture"""
    I=np.asarray(I,np.int64).reshape(-1,3);a,b,c=P[I[:,0]],P[I[:,1]],P[I[:,2]];ua,ub,uc=U[I[:,0]],U[I[:,1]],U[I[:,2]];e1,e2=b-a,c-a;d1,d2=ub-ua,uc-ua;det=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1];det=np.where(np.abs(det)<1e-14,1e-14,det)
    T=(e1*d2[:,1:2]-e2*d1[:,1:2])/det[:,None];B=(e2*d1[:,0:1]-e1*d2[:,0:1])/det[:,None];ar=np.linalg.norm(np.cross(e1,e2),axis=1,keepdims=True)
    T=T/np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-12)*ar;B=B/np.maximum(np.linalg.norm(B,axis=1,keepdims=True),1e-12)*ar;t=np.zeros_like(P);bb=np.zeros_like(P)
    for k in range(3):np.add.at(t,I[:,k],T);np.add.at(bb,I[:,k],B)
    t=t-N*(t*N).sum(1,keepdims=True);l=np.linalg.norm(t,axis=1,keepdims=True);t=np.where(l>1e-9,t/np.maximum(l,1e-9),np.array([1.,0,0]));w=np.where((np.cross(N,t)*-bb).sum(1)<0,-1.,1.);return np.concatenate([t,w[:,None]],1)
@njit(cache=True)
def _uv(U,I,X,Y,Z_,G,NM,L,O,F,lo,W):
    """disegna in uv. lo=False: normale nel mondo del modello pesante (con la sua normale fine). lo=True: la riporta nello spazio del leggero"""
    for t in range(I.shape[0]):
        a,b,c=I[t,0],I[t,1],I[t,2];x0,y0=U[a,0]*L,U[a,1]*L;x1,y1=U[b,0]*L,U[b,1]*L;x2,y2=U[c,0]*L,U[c,1]*L;ar=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(ar)<1e-12:continue
        mx=int(np.floor(min(x0,x1,x2)-1));Mx=int(np.ceil(max(x0,x1,x2)+1));my=int(np.floor(min(y0,y1,y2)-1));My=int(np.ceil(max(y0,y1,y2)+1))
        if Mx-mx>L or My-my>L:continue
        for y in range(my,My+1):
            for x in range(mx,Mx+1):
                px,py=x+.5,y+.5;w0=((x1-px)*(y2-py)-(x2-px)*(y1-py))/ar;w1=((x2-px)*(y0-py)-(x0-px)*(y2-py))/ar;w2=1-w0-w1
                if w0<-.02 or w1<-.02 or w2<-.02:continue
                j=y%L;i=x%L;nx=w0*X[a]+w1*X[b]+w2*X[c];ny=w0*Y[a]+w1*Y[b]+w2*Y[c];nz=w0*Z_[a]+w1*Z_[b]+w2*Z_[c];l=(nx*nx+ny*ny+nz*nz)**.5+1e-12;nx/=l;ny/=l;nz/=l
                tx=w0*G[a,0]+w1*G[b,0]+w2*G[c,0];ty=w0*G[a,1]+w1*G[b,1]+w2*G[c,1];tz=w0*G[a,2]+w1*G[b,2]+w2*G[c,2];d=tx*nx+ty*ny+tz*nz;tx-=nx*d;ty-=ny*d;tz-=nz*d;l=(tx*tx+ty*ty+tz*tz)**.5+1e-12;tx/=l;ty/=l;tz/=l;s=G[a,3]
                bx,by,bz=(ny*tz-nz*ty)*s,(nz*tx-nx*tz)*s,(nx*ty-ny*tx)*s
                if lo:
                    if F[j,i]>0 and W[j,i,3]>0:
                        q0,q1,q2=W[j,i,0],W[j,i,1],W[j,i,2];O[j,i,0]=q0*tx+q1*ty+q2*tz;O[j,i,1]=q0*bx+q1*by+q2*bz;O[j,i,2]=q0*nx+q1*ny+q2*nz;O[j,i,3]=1.
                else:
                    g0,g1,g2=NM[j,i,0],NM[j,i,1],NM[j,i,2];W[j,i,0]=tx*g0+bx*g1+nx*g2;W[j,i,1]=ty*g0+by*g1+ny*g2;W[j,i,2]=tz*g0+bz*g1+nz*g2;W[j,i,3]=1.;F[j,i]=1.
def cuoci(alto,basso,nmap,L):
    """alto, basso: (P,N,U,I). nmap: normale fine del pesante (rgb uint8) o None -> normale per il leggero, e le sue tangenti"""
    if nmap is None:nm=np.zeros((L,L,3),np.float32);nm[...,2]=1
    else:nm=cv2.resize(nmap,(L,L),interpolation=cv2.INTER_AREA).astype(np.float32)/127.5-1
    W=np.zeros((L,L,4),np.float32);F=np.zeros((L,L),np.float32);O=np.zeros((L,L,4),np.float32)
    P,N,U,I=[np.asarray(x) for x in alto];Ga=tangenti(P,N,U,I);_uv(U.astype(np.float64),I.reshape(-1,3).astype(np.int64),N[:,0],N[:,1],N[:,2],Ga,nm,L,O,F,False,W)
    P,N,U,I=[np.asarray(x) for x in basso];Gb=tangenti(P,N,U,I);_uv(U.astype(np.float64),I.reshape(-1,3).astype(np.int64),N[:,0],N[:,1],N[:,2],Gb,nm,L,O,F,True,W)
    n=O[...,:3];l=np.linalg.norm(n,axis=2,keepdims=True);n=np.where(l>1e-6,n/np.maximum(l,1e-6),0);n[...,2]=np.maximum(n[...,2],.05*(O[...,3]>0));n=riempi(n,O[...,3]);l=np.linalg.norm(n,axis=2,keepdims=True);n=np.where(l>1e-3,n/np.maximum(l,1e-3),np.array([0,0,1.],np.float32));return np.clip(n*127.5+127.5,0,255).astype(np.uint8),Gb
