"""Coralli della citta' sommersa: a rami, a ventaglio, a cervello, a canne."""
from kit import *
import math,numpy as np
O='/home/claude/marea-arcana/assets/models/arcipelago/'
def tubo(m,mat,a,b,r0,r1,sg=6):
    a,b=np.array(a,float),np.array(b,float);t=b-a;l=np.linalg.norm(t);t/=l;u=np.cross([0,0,1.] if abs(t[2])<.9 else [1.,0,0],t);u/=np.linalg.norm(u);v=np.cross(t,u);V=[];N=[];U=[];I=[]
    for i,(p,r) in enumerate(((a,r0),(b,r1))):
        for k in range(sg+1):w=6.2832*k/sg;d=u*math.cos(w)+v*math.sin(w);V.append(p+d*r);N.append(d);U.append([k/sg,i*l])
    for k in range(sg):c=k+sg+1;I+=[k,c,k+1,c,c+1,k+1]
    V.append(b+t*r1*.8);N.append(t);U.append([.5,1]);q=len(V)-1
    for k in range(sg):I+=[k+sg+1,q,k+sg+2]
    m.raw(mat,V,N,U,I)
def rami(m,mat,p,d,l,r,g,R):
    q=p+d*l;tubo(m,mat,p,q,r,r*.78)
    if g==0:return
    for k in range(R.integers(2,4)):
        e=d+R.normal(0,.52,3)+np.array([0,.25,0]);e/=np.linalg.norm(e);rami(m,mat,q,e,l*R.uniform(.68,.9),r*.74,g-1,R)
R=np.random.default_rng(4);m=Mesh('corallo0')
for k in range(4):a=k*1.57+R.normal(0,.3);d=np.array([math.cos(a)*.45,1,math.sin(a)*.45]);rami(m,'corallo_r',np.array([math.cos(a)*.08,-.1,math.sin(a)*.08]),d/np.linalg.norm(d),.30,.052,3,R)
write(O+'corallo0.glb',[m]);print(m.tris())
# ventaglio: rami su un piano
m=Mesh('corallo1');R=np.random.default_rng(9)
def vent(p,a,l,r,g):
    q=p+np.array([math.sin(a)*l,math.cos(a)*l,R.normal(0,.015)]);tubo(m,'corallo_v',p,q,r,r*.8,5)
    if g:
        for s in(-1,0,1) if g>2 else (-1,1):vent(q,a+s*R.uniform(.26,.46),l*R.uniform(.74,.90),r*.72,g-1)
vent(np.array([0,-.1,0.]),0,.26,.05,5);write(O+'corallo1.glb',[m]);print(m.tris())
# cervello: cupola a pieghe
m=Mesh('corallo2');nu,nv=44,20;V=[];N=[];U=[];I=[]
for j in range(nv+1):
    for i in range(nu+1):
        a=6.2832*i/nu;t=1.62*j/nv;f=.62+.045*math.sin(a*9+3*math.sin(t*5))*math.sin(t)+.03*math.sin(t*16+2*math.sin(a*3));n=np.array([math.cos(a)*math.sin(t),math.cos(t)*.82,math.sin(a)*math.sin(t)]);V.append(n*f);N.append(n/np.linalg.norm(n));U.append([i/nu*4,j/nv*2])
for j in range(nv):
    for i in range(nu):a=j*(nu+1)+i;b=a+nu+1;I+=[a,a+1,b,a+1,b+1,b]
m.raw('corallo_g',V,N,U,I);write(O+'corallo2.glb',[m]);print(m.tris())
# canne: tubi aperti di altezze diverse
m=Mesh('corallo3');R=np.random.default_rng(2)
for k in range(11):
    a=R.uniform(0,6.28);r=R.uniform(0,.34);h=R.uniform(.45,1.25);w=R.uniform(.055,.10);x,z=math.cos(a)*r,math.sin(a)*r;m.lathe('corallo_l',[(w*.75,-.1),(w,h*.5),(w*1.25,h),(w*.85,h+.02),(w*.6,h*.72)],9,T(x,0,z,0,1,R.normal(0,7),R.normal(0,7)))
write(O+'corallo3.glb',[m]);print(m.tris())
