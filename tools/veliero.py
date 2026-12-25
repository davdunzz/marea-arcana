#!/usr/bin/env python3
"""Il sartiame del veliero: sartie con le griselle, stralli, paterazzi, e due fiocchi veri al posto dei triangoli piatti del modello di partenza.
Si puo' rilanciare: toglie quello che aveva aggiunto e lo rifa'."""
import math,sys,os,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
O=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/assets/models/oggetti/';PP=load(O+'veliero.glb')
ms=[];TELA=None
for(nn,mn,P,N,U,I,c) in PP:
    if mn=='Fabric':TELA=c
    if nn in('Sartie','Jib_Sail') or (nn=='BigShip' and mn=='Fabric'):continue
    m=next((q for q in ms if q.name==nn),None)
    if m is None:m=Mesh(nn);ms.append(m)
    m.colors.setdefault(mn,c);m.raw(mn,P,N,U,I)
s=Mesh('Sartie');s.colors['cordame']=(.20,.145,.085,1)
def corda(a,b,r=.022,cade=0.,n=1):
    a,b=np.array(a,float),np.array(b,float);s.cima([list(a+(b-a)*t-np.array([0,cade*4*t*(1-t),0])) for t in np.linspace(0,1,n+1)],r)
# albero: z, coffe (altezza, mezza larghezza), cima; attacco delle sartie sulla murata (x, y, z da, z a)
ALB=[(-8.70,[(9.75,.50),(16.0,.38)],19.2,(2.98,5.10,-10.2,-8.0)),(-2.85,[(8.45,.52),(13.5,.42),(17.8,.32)],20.4,(3.08,4.66,-4.5,-2.3)),(2.93,[(8.15,.42),(13.45,.32)],16.2,(2.92,5.14,1.5,3.6))]
for z,cof,cima,(x,y,za,zb) in ALB:
    for l in(1,-1):
        piedi=[np.array([l*x,y,za+(zb-za)*k/3]) for k in range(4)];teste=[np.array([l*cof[0][1],cof[0][0],z-.30+.20*k]) for k in range(4)]
        for a,b in zip(piedi,teste):corda(a,b,.024)
        n=int((cof[0][0]-y)/.42)
        for i in range(1,n):
            t=i/n;q=[a+(b-a)*t for a,b in zip(piedi,teste)];s.cima([list(p) for p in q],.013,3)
        # da una coffa all'altra
        for (h0,w0),(h1,w1) in zip(cof,cof[1:]):
            a=[np.array([l*w0,h0,z-.32]),np.array([l*w0,h0,z+.32])];b=[np.array([l*w1*.55,h1,z-.10]),np.array([l*w1*.55,h1,z+.10])]
            for p,q in zip(a,b):corda(p,q,.017)
            m=int((h1-h0)/.46)
            for i in range(1,m):t=i/m;corda(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,.010)
        corda([l*cof[-1][1]*.8,cof[-1][0],z],[0,cima,z],.014)
    for l in(1,-1):corda([0,cima-.2,z],[l*(x-.05),y,za-1.5],.013)
# stralli fra un albero e l'altro, e verso il bompresso
corda([0,16.0,-8.35],[0,8.7,-3.3],.020);corda([0,17.8,-2.5],[0,13.6,2.6],.018);corda([0,13.5,-2.4],[0,8.4,2.5],.022)
S1=(np.array([0,5.06,16.5]),np.array([0,13.4,3.25]));S2=(np.array([0,5.16,13.0]),np.array([0,10.9,3.15]))
for a,b in(S1,S2):corda(a,b,.022)
corda([0,5.02,16.8],[0,16.0,2.98],.016);corda([0,5.0,16.4],[0,1.9,6.4],.026)
for l in(1,-1):corda([0,19.0,-8.72],[l*2.2,7.3,-15.6],.014);corda([0,5.0,15.8],[l*2.2,5.0,6.0],.018)
# fiocchi: triangoli gonfi di vento, inferiti sugli stralli
g=Mesh('Jib_Sail');g.colors['Fabric']=TELA;K=10
def fiocco(S,t0,t1,bugna,gonfia):
    a=S[0]+(S[1]-S[0])*t0;b=S[0]+(S[1]-S[0])*t1;c=np.array(bugna,float);V={};L=[]
    for i in range(K+1):
        for j in range(K+1-i):
            u,v=i/K,j/K;w=1-u-v;p=a*w+b*u+c*v;p=p+np.array([gonfia*13*u*v*w+.22*gonfia*math.sin(math.pi*v)*(1-u),-.20*math.sin(math.pi*min(v/(max(v+w,1e-6)),1))*(1-u)*(1 if u<.02 else 0),0]);V[i,j]=len(L);L.append(p)
    L=np.array(L);I=[]
    for i in range(K):
        for j in range(K-i):
            I+=[V[i,j],V[i+1,j],V[i,j+1]]
            if j<K-i-1:I+=[V[i+1,j],V[i+1,j+1],V[i,j+1]]
    I=np.array(I);N=np.zeros_like(L);F=np.cross(L[I[1::3]]-L[I[0::3]],L[I[2::3]]-L[I[0::3]])
    for k in range(3):np.add.at(N,I[k::3],F)
    N/=np.linalg.norm(N,axis=1,keepdims=True);g.raw('Fabric',L,N,np.stack([L[:,2]*.2,L[:,1]*.2],1),I)
    # la scotta, dalla bugna alla murata
    corda(c,[2.5*np.sign(gonfia),5.2,c[2]-3.2],.013)
fiocco(S1,.03,.84,(.62,6.35,9.3),.62);fiocco(S2,.04,.84,(.55,6.15,6.3),.52)
ms+=[s,g];write(O+'veliero.glb',ms);print('veliero',{m.name:m.tris() for m in ms})
