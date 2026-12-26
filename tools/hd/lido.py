"""Quello che il mare lascia sulla spiaggia: ciottoli, conchiglie, alghe, legnetti. Li semina la scheda video lungo la riva (shaders/lido.gdshader, flora.gd).
Il colore del vertice: r = pezzo (0 / 1, per le maglie che ne contengono due), g = disegno (coste, spire), b = altezza da 0 a 1."""
import sys,os,math,numpy as np
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import Mesh,write
MO=os.path.join(H_,'../../assets/models/natura/');r=np.random.default_rng(5)
def norm(P,I):
    N=np.zeros_like(P);T=np.asarray(I).reshape(-1,3);f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]])
    for i in range(3):np.add.at(N,T[:,i],f)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
def griglia(F,nu,nv,chiuso=False):
    """superficie F(u,v) in [0,1]^2"""
    P=[F(i/nu,j/nv) for j in range(nv+1) for i in range(nu+1)];I=[]
    for j in range(nv):
        for i in range(nu):a=j*(nu+1)+i;I+=[a,a+1,a+nu+2,a,a+nu+2,a+nu+1]
    return np.array(P,float),I
def sasso():
    t=(1+5**.5)/2;V=np.array([(-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1)],float);F=[(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)]
    V=list(V/np.linalg.norm(V[0]));m={};G=[]
    def me(a,b):
        k=(min(a,b),max(a,b))
        if k not in m:x=V[a]+V[b];V.append(x/np.linalg.norm(x));m[k]=len(V)-1
        return m[k]
    for a,b,c in F:x,y,z=me(a,b),me(b,c),me(c,a);G+=[(a,x,z),(b,y,x),(c,z,y),(x,y,z)]
    V=np.array(V);V=V*(1+.10*np.sin(V[:,[1]]*3+V[:,[0]]*2.3+1)+.08*np.sin(V[:,[2]]*4.1-V[:,[0]]*2.7))*[.5,.34,.42];V[:,1]+=.16;I=np.array(G).ravel();return V,norm(V,I),I,np.zeros(len(V)),np.zeros(len(V)),V[:,1]
def ventaglio():      # valva di capasanta, con le coste, appoggiata col dorso in su
    nu,nv=16,5
    def F(u,v):a=(u-.5)*2.35;R=.04+.96*v;c=.5+.5*math.cos(u*math.pi*2*8);R*=1+.035*c*v;return (math.sin(a)*R*.56,(math.sin(min(v*1.12,1)*math.pi)*.24+.02)*(1-.55*abs(a/1.2)**2)+.022*c*math.sin(v*math.pi),(math.cos(a)*R-.45)*.92)
    P,I=griglia(F,nu,nv);co=np.array([.5+.5*math.cos(i/nu*math.pi*2*8) for j in range(nv+1) for i in range(nu+1)]);I=np.array(I).reshape(-1,3)[:,::-1].ravel();return P,norm(P,I),I,np.zeros(len(P)),co,np.repeat(np.linspace(0,1,nv+1),nu+1)
def spirale():        # chiocciola di mare: un cono con le spire
    nu,nv=9,11
    def F(u,v):a=u*2*math.pi;s=v*3.6;w=.5+.5*math.cos(v*3.6*2*math.pi+a);R=.27*(1-v)**.85*(1+.20*w)+.004;return (R*math.cos(a),.24+R*math.sin(a)*.95-v*.12,(v-.42)*1.05)
    P,I=griglia(F,nu,nv);co=np.array([.5+.5*math.cos(j/nv*3.6*2*math.pi+i/nu*2*math.pi) for j in range(nv+1) for i in range(nu+1)]);N=norm(P,I);c=P*[0,0,1]+[0,.2,0]
    if ((P-c)*N).sum()<0:I=np.array(I).reshape(-1,3)[:,::-1].ravel();N=-N
    return P,N,I,np.ones(len(P)),co,np.repeat(np.linspace(0,1,nv+1),nu+1)
def alga():           # un mucchietto di nastri bagnati, buttati di traverso dalla stessa onda
    P=[];I=[];G=[];B=[]
    for k in range(13):
        a=(math.pi if k%2 else 0)+r.normal(0,.42);w=r.uniform(.016,.034);cu=r.normal(0,1.1);n=6;L=r.uniform(.045,.085);o=len(P);p=np.array([r.normal(0,.13)-math.cos(a)*L*n*.45,0,r.normal(0,.055)])
        for j in range(n+1):
            t=j/n;d=np.array([math.cos(a),0,math.sin(a)]);s=np.array([-d[2],0,d[0]]);ww=w*(.45+1.0*math.sin(min(t*1.15+.12,1)*math.pi)**.6)*(1+.30*math.sin(j*2.6+k*1.7));y=.010+.034*math.exp(-(p[0]**2+p[2]**2*3)/.03)*(1+.5*math.sin(k*2.2))+.010*math.sin(j*2.2+k)
            for z in(-1,1):P.append([p[0]+s[0]*ww*z,y+.007*z*math.sin(j*1.3+k),p[2]+s[2]*ww*z]);G.append(.5+.5*z);B.append(t)
            p=p+d*L;a+=cu/n+r.normal(0,.16)
        for j in range(n):b=o+j*2;I+=[b,b+2,b+3,b,b+3,b+1]
    P=np.array(P);N=norm(P,I);N[N[:,1]<0]*=-1;return P,N,I,np.zeros(len(P)),np.array(G),np.array(B)
def legnetto():
    P=[];I=[];G=[];B=[]
    for k,(L,R,a0,c) in enumerate([(1.,.040,0.,(-.5,0)),(.42,.026,.75,(.02,.02))]):
        n=5;m=6;o=len(P);p=np.array([c[0],.045,c[1]]);a=a0
        for j in range(n+1):
            t=j/n;rr=R*(1-.45*t)*(1+.14*math.sin(j*2.7+k));d=np.array([math.cos(a),.03*math.sin(j*1.7),math.sin(a)]);s=np.array([-d[2],0,d[0]])
            for i in range(m):q=i/m*2*math.pi;P.append(p+s*rr*math.cos(q)+np.array([0,1,0])*rr*math.sin(q));G.append(i/m);B.append(t)
            p=p+d*L/n;a+=r.normal(0,.17)
        for j in range(n):
            for i in range(m):x=o+j*m+i;y=o+j*m+(i+1)%m;I+=[x,x+m,y+m,x,y+m,y]
    P=np.array(P);N=norm(P,I);ce=np.array([0,.045,0])
    if (N[:,1]*(P[:,1]-.045)).sum()<0:I=np.array(I).reshape(-1,3)[:,::-1].ravel();N=-N
    return P,N,I,np.zeros(len(P)),np.array(G),np.array(B)
L=[]
for nome,l in(('lido_sasso',[sasso()]),('lido_conchiglia',[ventaglio(),spirale()]),('lido_alga',[alga()]),('lido_legno',[legnetto()])):
    m=Mesh(nome)
    for P,N,I,a,b,c in l:m.raw('lido',P,N,np.c_[P[:,0],P[:,2]],I,None,np.c_[a,np.clip(b,0,1),np.clip(c,0,1),np.ones(len(P))])
    L.append(m)
write(MO+'lido.glb',L);print([(m.name,m.tris()) for m in L])
