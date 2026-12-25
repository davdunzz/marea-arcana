"""La mano: vertici in metri nel riferimento del polso (x verso il pollice, y verso le dita, z fuori dal palmo), ossa, pesi e pose."""
from estrai import *
import math
ws={'macrodetails/caucasian-male-young':.55,'macrodetails/caucasian-female-young':.45,'macrodetails/universal-male-young-averagemuscle-averageweight':.55,'macrodetails/universal-female-young-averagemuscle-averageweight':.45,'armslegs/r-hand-fingers-length-incr':.15}
Vb=corpo(ws);jp=lambda n:Vb[J[n]].mean(0)
POLSO=jp('wrist.R____head');GOM=jp('lowerarm01.R____head')
_y=jp('finger3-1.R____head')-POLSO;_y/=np.linalg.norm(_y);_x=jp('finger2-1.R____head')-jp('finger5-1.R____head');_x-=_y*(_x@_y);_x/=np.linalg.norm(_x);_z=np.cross(_x,_y);RH=np.stack([_x,_y,_z])          # righe: assi della mano
loc=lambda P:(np.asarray(P)-POLSO)@RH.T/10
body=F[F[:,5]==MN.index('body')];_c=Vb[body[:,1:5]].mean(1);_ax=(POLSO-GOM)/np.linalg.norm(POLSO-GOM);_s=((_c-GOM)@_ax>-.0)&(_c[:,0]<GOM[0]+.4);Fq=body[_s]
vi=np.unique(Fq[:,1:5]);_r=np.full(len(Vb),-1);_r[vi]=np.arange(len(vi));Q=_r[Fq[:,1:5]];P0=loc(Vb[vi]);UVq=UV[Fq[:,6:10]]
OS=['avambraccio','polso']+['mc%d'%k for k in(2,3,4,5)]+['f%d-%d'%(k,i) for k in(1,2,3,4,5) for i in(1,2,3)]
PADRE={'avambraccio':None,'polso':'avambraccio',**{'mc%d'%k:'polso' for k in(2,3,4,5)},'f1-1':'polso','f1-2':'f1-1','f1-3':'f1-2'}
for k in(2,3,4,5):PADRE['f%d-1'%k]='mc%d'%k;PADRE['f%d-2'%k]='f%d-1'%k;PADRE['f%d-3'%k]='f%d-2'%k
def _mh(n):
    if n=='avambraccio':return ['lowerarm01.R','lowerarm02.R']
    if n=='polso':return ['wrist.R']
    if n[:2]=='mc':return ['metacarpal%d.R'%(int(n[2])-1)]
    return ['finger%s-%s.R'%(n[1],n[3])]
TESTA={n:loc(jp(_mh(n)[0]+'____head')) for n in OS};CODA={n:loc(jp(_mh(n)[-1]+'____tail')) for n in OS}
W=np.zeros((len(vi),len(OS)))
for k,n in enumerate(OS):
    for q in _mh(n):
        i=[a for a,x in enumerate(BO) if x==q];W[:,k]+=(SW[vi]*np.isin(SI[vi],i)).sum(1)
W/=np.maximum(W.sum(1,keepdims=True),1e-9)
def rot(a,t):
    a=np.asarray(a,float);a=a/np.linalg.norm(a);t=math.radians(t);K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]);return np.eye(3)+math.sin(t)*K+(1-math.cos(t))*K@K
Zp=np.array([0,0,1.]);PT=np.array([-.80,.10,.60]);PT/=np.linalg.norm(PT)     # dove guarda il polpastrello del pollice a riposo
def assi(n):
    d=CODA[n]-TESTA[n];d/=np.linalg.norm(d);z=PT if n[:2]=='f1' else Zp;b=z-d*(z@d);b/=np.linalg.norm(b);return np.cross(d,b),b,d      # flessione, apertura, torsione
def pose(A):
    """A: {osso:(flette, apre, torce)} in gradi -> matrici 4x4 nel riferimento della mano"""
    G={}
    for n in OS:
        fl,ap,to=(tuple(A.get(n,(0,)))+(0,0,0))[:3];f,b,d=assi(n)
        if n in('polso','avambraccio'):f,b,d=np.array([1.,0,0]),np.array([0,0,1.]),np.array([0,1.,0])
        R=rot(b,ap)@rot(f,fl)@rot(d,to);M=np.eye(4);M[:3,:3]=R;M[:3,3]=TESTA[n]-R@TESTA[n];G[n]=(G[PADRE[n]]@M) if PADRE[n] else M
    return G
def pelle(P,Wt,G):
    M=np.stack([G[n] for n in OS]);H=np.concatenate([P,np.ones((len(P),1))],1);return np.einsum('vj,jab,vb->va',Wt,M,H)[:,:3]
def cilindro(a,b,r0,r1,n=20):
    a,b=np.array(a,float),np.array(b,float);d=(b-a)/np.linalg.norm(b-a);u=np.cross(d,[0,0,1.] if abs(d[2])<.9 else [1.,0,0]);u/=np.linalg.norm(u);v=np.cross(d,u);t=np.linspace(0,2*np.pi,n,endpoint=False);V=np.concatenate([a+r0*(np.outer(np.cos(t),u)+np.outer(np.sin(t),v)),b+r1*(np.outer(np.cos(t),u)+np.outer(np.sin(t),v))]);return V,[[i,(i+1)%n,n+(i+1)%n,n+i] for i in range(n)]
