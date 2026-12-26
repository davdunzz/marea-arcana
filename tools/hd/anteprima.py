"""anteprima.py out.jpg larghezza altezza modello[:nodo[:giro]] … : fotografa i modelli finiti, con le texture del gioco"""
import sys,os,glob,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import load;from raster import *
R='/home/claude/marea-arcana/assets/';cache={}
MAPPA={}
def texmat(m):
    if m in cache:return cache[m]
    for n in (MAPPA.get(m,m),'fr_'+m[2:] if m.startswith('f_') else m):
        for d in ('hd/','tex/'):
            for e in ('.webp','.png'):
                f=R+d+n+'_d'+e
                if os.path.exists(f):
                    c=cv2.imread(f,cv2.IMREAD_UNCHANGED);c=c[...,[2,1,0]+([3] if c.shape[2]==4 else [])].copy();g=R+d+n+'_n'+e;nn=cv2.imread(g)[...,::-1].copy() if os.path.exists(g) else None;cache[m]=(c,nn);return cache[m]
    print('senza texture',m);cache[m]=(np.array([150,140,130,255],np.uint8),None);return cache[m]
def vista(giro,su):a,b=np.radians(giro),np.radians(su);z=np.array([np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b)]);x=np.cross([0,1,0],z);x/=np.linalg.norm(x);return np.stack([x,np.cross(z,x),z])
def scatto(f,nodo,giro,W,H,su=6,alto=None,sole=(.45,.62,.64)):
    D=[x for x in load(f if f.startswith('/') else R+'models/'+f+'.glb') if not nodo or x[0]==nodo];P=np.concatenate([x[2] for x in D]);V=vista(giro,su);q=P@V.T;lo,hi=q.min(0),q.max(0);c=((lo+hi)/2)@V;h=np.maximum((hi-lo)[:2]/2,1e-3)*1.04
    if alto:h=np.array([alto*W/H/2,alto/2]);c=np.array([0,alto*.48,0.])
    k=max(h[0]/W,h[1]/H);parti=[(x[2],x[3],x[4],x[5],*texmat(x[1])) for x in D];C,A,N,Z,ss=fotografa(parti,V,c,(k*W,k*H),W,H,2,.45);A2=A;ao=occlusione(Z,A,W*ss*.012,1.2/k/W*2)
    s=np.array(sole)/np.linalg.norm(sole);L=lin((C*255).astype(np.uint8))*(np.clip(N@s,0,1)[...,None]*np.array([2.6,2.4,2.1])+np.array([.42,.52,.68])*(.6+.4*N[...,1:2]))*(.4+.6*ao[...,None]);L=L*A[...,None]+np.array([.42,.55,.70])*(1-A[...,None]);L=L/(1+L*.35)
    im=cv2.resize(srgb(L*.9),(W,H),interpolation=cv2.INTER_AREA);return im,sum(len(x[5])//3 for x in D)
if __name__=='__main__':
    o,W,H=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]);al=float(os.environ['ALTO']) if 'ALTO' in os.environ else None;L=[]
    for a in sys.argv[4:]:
        q=a.split(':');im,t=scatto(q[0],q[1] if len(q)>1 else '',float(q[2]) if len(q)>2 else 25,W,H,float(os.environ.get('SU',6)),al);cv2.putText(im,f'{q[0].split("/")[-1]} {q[1] if len(q)>1 else ""} {t}',(6,H-8),0,.45,(255,255,90),1,cv2.LINE_AA);L.append(im)
    C=int(os.environ.get('COL',4));L+=[np.zeros_like(L[0])]*(-len(L)%C);cv2.imwrite(o,np.vstack([np.hstack(L[i:i+C]) for i in range(0,len(L),C)])[...,::-1],[cv2.IMWRITE_JPEG_QUALITY,88])
