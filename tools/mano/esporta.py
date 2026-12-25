"""Mano in prima persona: due pose (con la bacchetta, a mani nude), scheletro delle dita per i piccoli gesti, GLB."""
from pelle import *;import struct,json as js
@nb.njit(parallel=True,cache=True)
def _ao(P,N,A,B,C,D,dmax):
    o=np.ones(len(P));E1=B-A;E2=C-A
    for i in nb.prange(len(P)):
        n=N[i];u=np.array([1.,0,0]) if abs(n[0])<.8 else np.array([0,1.,0]);t=np.cross(n,u);t/=np.sqrt((t*t).sum());b=np.cross(n,t);som=0.;og=P[i]+n*6e-4
        for r in range(len(D)):
            d=t*D[r,0]+b*D[r,1]+n*D[r,2];best=dmax
            for k in range(len(A)):
                px=d[1]*E2[k,2]-d[2]*E2[k,1];py=d[2]*E2[k,0]-d[0]*E2[k,2];pz=d[0]*E2[k,1]-d[1]*E2[k,0];de=E1[k,0]*px+E1[k,1]*py+E1[k,2]*pz
                if abs(de)<1e-14:continue
                f=1/de;sx=og[0]-A[k,0];sy=og[1]-A[k,1];sz=og[2]-A[k,2];uu=f*(sx*px+sy*py+sz*pz)
                if uu<0 or uu>1:continue
                qx=sy*E1[k,2]-sz*E1[k,1];qy=sz*E1[k,0]-sx*E1[k,2];qz=sx*E1[k,1]-sy*E1[k,0];vv=f*(d[0]*qx+d[1]*qy+d[2]*qz)
                if vv<0 or uu+vv>1:continue
                tt=f*(E2[k,0]*qx+E2[k,1]*qy+E2[k,2]*qz)
                if tt>1e-5 and tt<best:best=tt
            som+=(best/dmax)**.6
        o[i]=som/len(D)
    return o
def ao(P,N,Vo,To,dmax=.045,nr=64):
    g=np.random.default_rng(1);u=(np.arange(nr)+.5)/nr;f=np.arange(nr)*2.399963;D=np.stack([np.sqrt(u)*np.cos(f),np.sqrt(u)*np.sin(f),np.sqrt(1-u)],1);return _ao(P,N,Vo[To[:,0]],Vo[To[:,1]],Vo[To[:,2]],D,dmax)
tri=lambda F:np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]])
def q_da_m(M):
    from scipy.spatial.transform import Rotation as Ro
    return Ro.from_matrix(M).as_quat()
DITA=['f%d-%d'%(k,i) for k in range(1,6) for i in(1,2,3)]
def costruisci(A,R,T,asta=None,extra=.045):
    """A posa, R,T: dalla mano allo spazio della camera. Restituisce vertici, normali, uv, colori, indici, pesi, ossa"""
    G=pose(A);X0=pelle_(P0,W,G);V,F_,At,U=dividi(X0,Qm,W,Um);n1=len(V);V3,F3,_,_=dividi(V,F_);V3,F3,_,_=dividi(V3,F3);N3=normali(V3,F3);V=V3[:n1];N=N3[:n1]
    uso0=np.unique(F_);Vo,To=V.copy(),tri(F_)
    if asta is not None:a,f=asta;f=np.array(f);To=np.concatenate([To,tri(f)+len(Vo)]);Vo=np.concatenate([Vo,a])
    a_=np.ones(n1);uso=uso0;a_[uso]=ao(V[uso],N[uso],Vo,To,extra)
    # il bordo del polso prosegue dentro il polsino
    from collections import defaultdict
    E_=defaultdict(list)
    for q,(f_,uq) in enumerate(zip(F_,U)):
        for k in range(4):E_[tuple(sorted((f_[k],f_[(k+1)%4])))].append((q,k))
    fb=R.T@FA;nu_=[];nuv=[];mappa={}
    def giu(v,g):
        if (v,g) in mappa:return mappa[(v,g)]
        t=g/3;p=V[v]-(np.array([0,1.,0])*(1-t)+fb*t)*.012*g;mappa[(v,g)]=n1+len(nu_);nu_.append((p,N[v],a_[v]*(1-t)*.5,At[v]));return mappa[(v,g)]
    Fz=[];Uz=[]
    for (a,b),l in E_.items():
        if len(l)==1:
            q,k=l[0];i0,i1=F_[q][k],F_[q][(k+1)%4];u0_,u1_=U[q][k],U[q][(k+1)%4]
            for g in range(3):
                A0,A1=(i0,i1) if g==0 else (giu(i0,g),giu(i1,g));Fz.append([A1,A0,giu(i0,g+1),giu(i1,g+1)]);Uz.append([u1_,u0_,u0_,u1_])
    V=np.concatenate([V,[x[0] for x in nu_]]);N=np.concatenate([N,[x[1] for x in nu_]]);a_=np.concatenate([a_,[x[2] for x in nu_]]);At=np.concatenate([At,[x[3] for x in nu_]]);F_=np.concatenate([F_,Fz]);U=np.concatenate([U,Uz]);n1=len(V)
    # vertici separati per angolo dove la mappa ha un taglio
    chiave=np.concatenate([F_.reshape(-1,1),np.round(U.reshape(-1,2)*8192)],1);ku,inv=np.unique(chiave,axis=0,return_inverse=True);vi_=ku[:,0].astype(int);I=inv.reshape(-1,4);Uv=np.zeros((len(ku),2));Uv[inv.ravel()]=U.reshape(-1,2)
    # ossa: polso piu' quindici falangi, assi x flessione, y lungo il dito
    Jm=[];
    for n in DITA:f,b,d=assi(n);M=np.eye(4);M[:3,:3]=G[n][:3,:3]@np.stack([f,d,np.cross(f,d)],1);M[:3,3]=(G[n]@np.append(TESTA[n],1))[:3];Jm.append(M)
    w=np.zeros((n1,16));w[:,1:]=At[:,[OS.index(n) for n in DITA]];w[:,0]=np.maximum(1-w[:,1:].sum(1),0);w=w[vi_]
    o4=np.argsort(-w,1)[:,:4];w4=np.take_along_axis(w,o4,1);w4/=w4.sum(1,keepdims=True)
    P=V[vi_]@R.T+T;Nn=N[vi_]@R.T;sot=(At[:,[OS.index(n) for n in DITA]]*np.array([.35,.8,1.]*5)).sum(1)[vi_];C=np.stack([np.clip(a_[vi_],0,1),np.clip(sot+.12,0,1),0*sot,1+0*sot],1)
    return P,Nn,Uv,C,tri(I),o4,w4,[np.block([[R@M[:3,:3],(R@M[:3,3]+T)[:,None]],[np.zeros((1,3)),1]]) for M in Jm]
def scrivi(percorso,parti,ossa,polso):
    """parti: [(nome,materiale,P,N,UV,C,I,J,W)]; ossa in spazio camera; il polso e' la radice"""
    B=bytearray();acc=[];bv=[]
    def put(a,t,mm=False,tg_=None,norm=False):
        while len(B)%4:B.append(0)
        b=a.tobytes();v={'buffer':0,'byteOffset':len(B),'byteLength':len(b)}
        if tg_:v['target']=tg_
        bv.append(v);B.extend(b);A_={'bufferView':len(bv)-1,'componentType':{'float32':5126,'uint32':5125,'uint8':5121}[a.dtype.name],'count':a.size if t=='SCALAR' else len(a),'type':t}
        if norm:A_['normalized']=True
        if mm:q=a.reshape(len(a),-1);A_['min']=[float(x) for x in q.min(0)];A_['max']=[float(x) for x in q.max(0)]
        acc.append(A_);return len(acc)-1
    Rp=np.eye(4);Rp[:3,3]=polso;M=[Rp]+ossa;nomi=['polso']+DITA;pad=[None]+[0 if n[-1]=='1' else 1+i-1 for i,n in enumerate(DITA)];nodi=[]
    for i,n in enumerate(nomi):
        L=M[i] if pad[i] is None else np.linalg.inv(M[pad[i]])@M[i];d={'name':n,'translation':[float(x) for x in L[:3,3]],'rotation':[float(x) for x in q_da_m(L[:3,:3])]};c=[k for k in range(len(nomi)) if pad[k]==i]
        if c:d['children']=c
        nodi.append(d)
    ib=put(np.linalg.inv(np.stack(M)).transpose(0,2,1).astype('f4').reshape(-1,16),'MAT4');mats=[];meshes=[];rad=[0]
    for(nome,mt,P,N,U,C,I,J_,W_) in parti:
        if mt not in mats:mats.append(mt)
        C4=np.stack([C,C,C,np.ones_like(C)],1) if C.ndim==1 else C
        at={'POSITION':put(P.astype('f4'),'VEC3',True,34962),'NORMAL':put(N.astype('f4'),'VEC3',tg_=34962),'TEXCOORD_0':put(U.astype('f4'),'VEC2',tg_=34962),'COLOR_0':put((np.clip(C4,0,1)*255+.5).astype('u1'),'VEC4',tg_=34962,norm=True)}
        if J_ is not None:at['JOINTS_0']=put(J_.astype('u1'),'VEC4',tg_=34962);at['WEIGHTS_0']=put(W_.astype('f4'),'VEC4',tg_=34962)
        meshes.append({'name':nome,'primitives':[{'attributes':at,'indices':put(I.astype('u4').ravel(),'SCALAR',tg_=34963),'material':mats.index(mt)}]});d={'name':nome,'mesh':len(meshes)-1}
        if J_ is not None:d['skin']=0
        nodi.append(d);rad.append(len(nodi)-1)
    J_={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':rad}],'nodes':nodi,'meshes':meshes,'skins':[{'joints':list(range(len(nomi))),'inverseBindMatrices':ib,'skeleton':0}],'materials':[{'name':x,'pbrMetallicRoughness':{'metallicFactor':0}} for x in mats],'accessors':acc,'bufferViews':bv}
    while len(B)%4:B.append(0)
    J_['buffers']=[{'byteLength':len(B)}];s=js.dumps(J_,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(percorso,'wb').write(struct.pack('<III',0x46546C67,2,28+len(s)+len(B))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(B),0x004E4942)+bytes(B))
import posa;pelle_=posa.pelle
# ---------- inquadratura con la bacchetta
TETA,VERSO,BRACCIO,CENTRO=42,(-.34,.42,-.84),(-.38,.44,-.81),np.array([.150,-.105,-.40]);C0=np.array([.012,.085,.03])
FA=np.array([-.38,.44,-.81]);FA/=np.linalg.norm(FA)
def presa():
    R=orienta(TETA,VERSO);T=CENTRO-R@C0;Va,Fa=cilindro(S.B-S.d*.045,S.B+S.d*.29,.0068,.003);return A,R,T,(Va,Fa)
APERTA={'f1-1':(4,14,-6),'f1-2':(8,),'f1-3':(6,),'f2-1':(2,5),'f2-2':(17,),'f2-3':(9,),'f3-1':(9,0),'f3-2':(21,),'f3-3':(12,),'f4-1':(14,-4),'f4-2':(25,),'f4-3':(14,),'f5-1':(12,-11),'f5-2':(26,),'f5-3':(14,)}
def aperta(T):
    y=np.array([-.20,.74,-.64]);y/=np.linalg.norm(y);z=np.array([-.34,-.52,-.78]);z-=y*(y@z);z/=np.linalg.norm(z);return np.stack([np.cross(y,z),y,z],1)
def sagoma_polsino(T):
    from manica import tubo;import manica;manica.T=T;return tubo([(-.004,.0365,.0305,0,0),(.03,.039,.033,0,0),(.07,.041,.035,0,0)],28)
if __name__=='__main__':
    O='/home/claude/marea-arcana/assets/models/personaggi/';A_,R,T,asta=presa();Vp,Fp=sagoma_polsino(T);loc_=lambda X:(X-T)@R;asta=(np.concatenate([asta[0],loc_(Vp)]),asta[1]+[[i+len(asta[0]) for i in f] for f in Fp]);P,N,U,C,I,J4,W4,os_=costruisci(A_,R,T,asta);scrivi(O+'mano_presa.glb',[('mano','mano',P,N,U,C,I,J4,W4)],os_,T);print('presa',len(P),'vertici',len(I),'triangoli','AO',C[:,0].mean().round(2))
    sb=R@S.B+T;sd=R@S.d;print('bacchetta: punto',sb.round(4),'direzione',sd.round(4),'polso',T.round(4))
    np.savez('fp.npz',R=R,T=T,B=sb,d=sd,P=P,os=np.stack(os_))
    Ra=aperta(T);P,N,U,C,I,J4,W4,o2=costruisci(APERTA,Ra,T,((Vp-T)@Ra,Fp));scrivi(O+'mano_aperta.glb',[('mano','mano',P,N,U,C,I,J4,W4)],o2,T);k=DITA.index('f3-1');pal=T+Ra@np.array([.004,.062,.034]);print('aperta',len(P),len(I),'palmo',pal.round(4),'normale',Ra[:,2].round(3));np.savez('aperta.npz',R=Ra,palmo=pal)
