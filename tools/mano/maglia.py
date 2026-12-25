"""Suddivisione liscia (Catmull-Clark) con attributi, normali, rasterizzazione in UV"""
import numpy as np,numba as nb
def spigoli(F):
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]);S=np.sort(E,1);u,inv,cnt=np.unique(S,axis=0,return_inverse=True,return_counts=True);return u,inv.reshape(4,-1).T,cnt
def dividi(V,F,A=None,UVf=None):
    """V (n,3), F quad, A attributi per vertice (interpolati, non lisciati), UVf (f,4,2) per angolo"""
    n=len(V);E,fe,cnt=spigoli(F);fc=V[F].mean(1);m=len(E);es=np.zeros((m,3));ec=np.zeros(m)
    for k in range(4):np.add.at(es,fe[:,k],fc);np.add.at(ec,fe[:,k],1)
    mid=V[E].mean(1);b=ec<2;ep=np.where(b[:,None],mid,(mid*2+es)/4)
    val=np.zeros(n);Fs=np.zeros((n,3));Rs=np.zeros((n,3));vf=np.zeros(n)
    for k in range(4):np.add.at(Fs,F[:,k],fc);np.add.at(vf,F[:,k],1)
    for k in range(2):np.add.at(Rs,E[:,k],mid);np.add.at(val,E[:,k],1)
    vb=np.zeros(n,bool);vb[E[b].ravel()]=True;Bs=np.zeros((n,3));Bc=np.zeros(n)
    for k in range(2):np.add.at(Bs,E[b][:,k],mid[b]);np.add.at(Bc,E[b][:,k],1)
    v=np.maximum(val,1)[:,None];vp=(Fs/np.maximum(vf,1)[:,None]+2*Rs/v+(v-3)*V)/v;vp[vb]=(V[vb]*2+2*Bs[vb]/np.maximum(Bc[vb],1)[:,None])/4 if vb.any() else vp[vb]
    nV=np.concatenate([vp,ep,fc]);nA=None
    if A is not None:nA=np.concatenate([A,A[E].mean(1),A[F].mean(1)])
    o=np.arange(len(F));q=[];uv=[]
    for k in range(4):
        q.append(np.stack([F[:,k],n+fe[:,k],n+m+o,n+fe[:,(k+3)%4]],1))
        if UVf is not None:c=UVf.mean(1);uv.append(np.stack([UVf[:,k],(UVf[:,k]+UVf[:,(k+1)%4])/2,c,(UVf[:,k]+UVf[:,(k+3)%4])/2],1))
    nF=np.stack(q,1).reshape(-1,4);nU=None if UVf is None else np.stack(uv,1).reshape(-1,4,2)
    return nV,nF,nA,nU
def normali(V,F):
    n=np.cross(V[F[:,2]]-V[F[:,0]],V[F[:,3]]-V[F[:,1]]);N=np.zeros_like(V)
    for k in range(4):np.add.at(N,F[:,k],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
@nb.njit(cache=True)
def _ras(uv,tri,at,out,cop):
    H,W,K=out.shape
    for t in range(len(tri)):
        a,b,c=uv[t,0],uv[t,1],uv[t,2];d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-12:continue
        x0=max(int(np.floor(min(a[0],b[0],c[0])-1)),0);x1=min(int(np.ceil(max(a[0],b[0],c[0])+1)),W-1);y0=max(int(np.floor(min(a[1],b[1],c[1])-1)),0);y1=min(int(np.ceil(max(a[1],b[1],c[1])+1)),H-1)
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                px,py=x+.5,y+.5;w1=((px-a[0])*(c[1]-a[1])-(c[0]-a[0])*(py-a[1]))/d;w2=((b[0]-a[0])*(py-a[1])-(px-a[0])*(b[1]-a[1]))/d;w0=1-w1-w2;m=min(w0,w1,w2)
                if m<-.02 and cop[y,x]>=1:continue
                if m<-.35:continue
                q=1.0 if m>=0 else .5+m
                if q<=cop[y,x]:continue
                cop[y,x]=q
                for k in range(K):out[y,x,k]=w0*at[tri[t,0],k]+w1*at[tri[t,1],k]+w2*at[tri[t,2],k]
def rasterizza(UVf,F,A,lato):
    """stende gli attributi per vertice A nello spazio UV (origine in alto a sinistra, come glTF)"""
    T=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]).astype(np.int64);U=np.concatenate([UVf[:,[0,1,2]],UVf[:,[0,2,3]]]).astype(float)*lato
    out=np.zeros((lato,lato,A.shape[1]));cop=np.zeros((lato,lato));_ras(U,T,A.astype(float),out,cop);return out,cop
