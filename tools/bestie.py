"""Creature nuove: granchio a pezzi (lo muove il codice), testa di sacco dello spaventapasseri; le altre arrivano da pacchetti CC0 (Quaternius, Mesh2Motion)."""
import sys,os,shutil,math,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import Mesh,write,T
O=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/assets/models/creature/'
def rum(P,s=1.,f=1.):
    x,y,z=(P*f).T;return s*(np.sin(x*3.1+y*1.7)*np.cos(z*2.7-x*1.3)+.5*np.sin(x*7.3+z*5.1+1.)*np.cos(y*6.1+z*3.3)+.25*np.sin(x*15.7-z*13.1)*np.cos(y*14.3+x*9.1))
def griglia(f,nu,nv,uv=(1,1),chiudi=True):
    """superficie da f(u,v) con u in giro e v dall'alto in basso; normali dalle differenze"""
    u,v=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1),indexing='ij');P=f(u.ravel(),v.ravel()).reshape(nu+1,nv+1,3)
    du=np.zeros_like(P);du[1:-1]=P[2:]-P[:-2]
    if chiudi:du[0]=du[-1]=P[1]-P[-2]
    else:du[0]=P[1]-P[0];du[-1]=P[-1]-P[-2]
    dv=np.gradient(P,axis=1);N=np.cross(dv,du);l=np.linalg.norm(N,axis=2,keepdims=True)
    N=np.where(l>1e-9,N/np.maximum(l,1e-9),0);c=P.mean((0,1));bad=(l[...,0]<=1e-9);d=P-c;d/=np.maximum(np.linalg.norm(d,axis=2,keepdims=True),1e-9);N[bad]=d[bad]
    if (N*d).sum()<0:N=-N;gira=True
    else:gira=False
    i,j=np.meshgrid(np.arange(nu),np.arange(nv),indexing='ij');a=(i*(nv+1)+j).ravel();b=a+nv+1;I=np.stack([a,b,a+1,b,b+1,a+1],1).reshape(-1,3)
    t=P.reshape(-1,3)[I];n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]);m=N.reshape(-1,3)[I[:,0]]
    if (n*m).sum()<0:I=I[:,::-1]
    return P.reshape(-1,3),N.reshape(-1,3),np.stack([u.ravel()*uv[0],v.ravel()*uv[1]],1),I
def tubo(pts,rag,seg=10,sch=1.,uv=2.):
    """tubo di raggio variabile, punte chiuse; sch schiaccia lungo y"""
    pts=np.asarray(pts,float);n=len(pts);tt=np.linspace(0,1,(n-1)*6+1);k=tt*(n-1)
    def sp(a):
        a=np.asarray(a,float);i=np.clip(k.astype(int),0,n-2);f=(k-i);f=f if a.ndim==1 else f[:,None];p0,p1,p2,p3=a[np.maximum(i-1,0)],a[i],a[i+1],a[np.minimum(i+2,n-1)];return .5*((2*p1)+(-p0+p2)*f+(2*p0-5*p1+4*p2-p3)*f**2+(-p0+3*p1-3*p2+p3)*f**3)
    C=sp(pts);R=np.maximum(sp(np.asarray(rag,float)),.001);t=np.gradient(C,axis=0);t/=np.linalg.norm(t,axis=1,keepdims=True);up=np.array([0,1,0.01]);a=np.cross(up,t);a/=np.linalg.norm(a,axis=1,keepdims=True);b=np.cross(t,a);m=len(C)
    def f(u,v):i=np.round(v*(m-1)).astype(int);w=u*2*math.pi;return C[i]+(a[i]*np.cos(w)[:,None]+b[i]*(np.sin(w)*sch)[:,None])*R[i][:,None]
    return griglia(f,seg,m-1,(1,uv))
def pezzo(n,*parti):
    m=Mesh(n)
    for mat,g in parti:m.raw(mat,*g)
    return m
# ---------- granchio: guscio, zampe (coscia e punta), braccio, chela e dito mobile, occhi
def guscio(u,v):
    a=u*2*math.pi;p=v*math.pi;x=np.cos(a)*np.sin(p);z=np.sin(a)*np.sin(p);y=np.cos(p)
    lx=.80+.10*z;lz=np.where(z>0,.56,.50);P=np.stack([np.sign(x)*np.abs(x)**.86*lx,np.where(y>0,y**.8 if True else y,-np.abs(y)**.7*.62)*.34 if False else np.where(y>0,np.abs(y)**.85,-(np.abs(y)**.75)*.60)*.34,z*lz],1)
    su=np.clip(P[:,1]/.34,0,1);P[:,1]+=su*(rum(P,.022,4.2)+.055*np.exp(-((np.abs(P[:,0])-.33)**2/.03+(P[:,2]-.05)**2/.05))+.05*np.exp(-(P[:,0]**2/.03+(P[:,2]+.14)**2/.04)))
    bordo=np.exp(-((v-.52)/.055)**2);dente=np.abs(np.sin(a*13))**6*np.where(np.sin(a)>.05,1,.25);P[:,0]*=1+bordo*dente*.10;P[:,2]*=1+bordo*dente*.12;return P
P,N,U,I=griglia(guscio,64,22,(3,1.5));cen=P[I].mean(1);sopra=cen[:,1]>-.03
g=Mesh('guscio');g.raw('chitina',P,N,U,I[sopra]);g.raw('chitina_c',P,N,U,I[~sopra])
for x,z,h in[(-.42,.18,.09),(.42,.18,.09),(-.24,-.22,.10),(.24,-.22,.10),(0,.10,.07),(-.55,-.05,.07),(.55,-.05,.07)]:g.raw('chitina',*tubo([[x,.24,z],[x*1.05,.31,z*1.05],[x*1.12,.33+h,z*1.12]],[.075,.045,.004],8))
g.raw('chitina_c',*tubo([[-.16,-.02,.50],[0,-.05,.60],[.16,-.02,.50]],[.05,.075,.05],10))
def occhio(s):return[('chitina',tubo([[.17*s,.14,.47],[.20*s,.26,.54],[.21*s,.34,.56]],[.036,.026,.030],8)),('perla',griglia(lambda u,v:np.stack([np.cos(u*6.2832)*np.sin(v*3.14159)*.052+.21*s,np.cos(v*3.14159)*.058+.385,np.sin(u*6.2832)*np.sin(v*3.14159)*.052+.565],1),14,10))]
for s in(-1,1):
    for m,q in occhio(s):g.raw(m,*q)
zc=pezzo('coscia',('chitina',tubo([[0,0,0],[.16,.11,0],[.36,.18,0],[.50,.15,0]],[.055,.078,.066,.050],10,1.25)));zp=pezzo('punta',('chitina',tubo([[0,0,0],[.12,.02,0],[.26,-.16,0],[.36,-.38,0]],[.048,.052,.036,.022],10,1.2)),('unghia',tubo([[.355,-.36,0],[.385,-.46,0],[.39,-.56,0]],[.025,.017,.002],8)))
br=pezzo('braccio',('chitina',tubo([[0,0,0],[.12,.05,.02],[.28,.09,.06],[.38,.07,.10]],[.07,.095,.090,.075],12)))
def palma(u,v):
    a=u*2*math.pi;p=v*math.pi;P=np.stack([np.cos(a)*np.sin(p)*.155,np.sin(a)*np.sin(p)*.185,-np.cos(p)*.27+.25],1);P+=rum(P,.008,9.)[:,None]*np.array([1,1,0]);return P
ch=pezzo('chela',('chitina',griglia(palma,26,18,(2,1))),('chitina',tubo([[0,-.06,.40],[.02,-.12,.56],[.03,-.09,.72],[.02,-.02,.80]],[.10,.082,.052,.006],12)),*[('chitina_c',tubo([[.01,-.055-.015*k*.3,.52+.06*k],[.01,-.02-.01*k*.3,.525+.06*k]],[.020,.004],6)) for k in range(4)])
di=pezzo('dito',('chitina',tubo([[0,0,0],[.0,.075,.15],[.0,.05,.31],[.0,-.045,.40]],[.075,.070,.046,.005],12)),*[('chitina_c',tubo([[0,.0-.004*k,.13+.06*k],[0,-.035-.004*k,.135+.06*k]],[.020,.004],6)) for k in range(4)])
write(O+'granchio.glb',[g,zc,zp,br,ch,di]);print('granchio',sum(m.tris() for m in[g,zc,zp,br,ch,di]))
# ---------- testa di sacco, collo legato, cappello di paglia, ciuffi
def sacco(u,v):
    a=u*2*math.pi;y=.30-.42*v;r=np.interp(v,[0,.04,.14,.34,.60,.80,.88,1.],[.004,.055,.098,.128,.122,.074,.050,.088]);pie=1+.05*np.sin(a*9+v*4)*np.clip((v-.55)*3,0,1)+.03*np.sin(a*5+1.)*np.clip(1-v*3,0,1)
    P=np.stack([np.cos(a)*r*pie*.94,y+.012*np.sin(a*2+.5)*(v<.4),np.sin(a)*r*pie*1.04+.012],1);P+=rum(P,.0045,11.)[:,None]*np.array([1,.4,1]);P[:,0]+=.028*np.clip(.30-v,0,1)*3.*(.3-v);return P
s=pezzo('testa',('iuta',griglia(sacco,40,30,(2,1.6))))
def sul(x,y,d=.004):
    P,_,_,_=griglia(sacco,80,60);k=np.argmin((P[:,0]-x)**2+(P[:,1]-y)**2+np.where(P[:,2]>0,0,9));q=P[k].copy();q[0]=x;q[1]=y;q[2]+=d;return q
def cucito(m,pts,mat='filo',r=.0032):s.raw(mat,*tubo([sul(*p) for p in pts],[r]*len(pts),6))
for k in(-1,1):
    c=[(.022*k,.128),(.066*k,.150),(.072*k,.118),(.044*k,.108)];q=[sul(*p,.006) for p in c];n=[[0,0,1]]*4;s.raw('brace',q,n,[[0,0]]*4,[0,1,2,0,2,3] if k<0 else [0,2,1,0,3,2]);s.raw('brace',q,n,[[0,0]]*4,[0,2,1,0,3,2] if k<0 else [0,1,2,0,2,3]);cucito(s,c+[c[0]])
bo=[(-.074,.066),(-.040,.046),(0,.040),(.040,.046),(.074,.066)];cucito(s,bo)
for x,y in[(-.062,.057),(-.036,.046),(-.012,.041),(.012,.041),(.036,.046),(.062,.057)]:cucito(s,[(x-.003,y+.015),(x+.003,y-.014)])
s.raw('filo',*tubo([[math.cos(a)*.057,-.075,math.sin(a)*.060+.012] for a in np.linspace(0,6.2832,13)],[.009]*13,8))
def tesa(u,v):a=u*2*math.pi;r=.05+.235*v;P=np.stack([np.cos(a)*r,.205-.05*v**2+.018*np.sin(a*3+.8)*v,np.sin(a)*r+.01],1);return P
c=Mesh('cappello');P,N,U,I=griglia(tesa,40,8,(6,1.5));c.raw('paglia_c',P,N,U,I);c.raw('paglia_c',P-[0,.006,0],-N,U,I[:,::-1])
c.raw('paglia_c',*griglia(lambda u,v:np.stack([np.cos(u*6.2832)*np.interp(v,[0,.25,.7,1],[.004,.075,.112,.128]),.375-.185*v+.012*np.sin(u*12.57),np.sin(u*6.2832)*np.interp(v,[0,.25,.7,1],[.004,.075,.112,.128])+.01],1),30,8,(4,1)));c.raw('nastro_c',*tubo([[math.cos(a)*.127,.215,math.sin(a)*.127+.01] for a in np.linspace(0,6.2832,17)],[.012]*17,6,1.6))
rg=np.random.default_rng(5);z=Mesh('ciuffo')
for k in range(46):a=rg.uniform(0,6.283);b=rg.uniform(.25,1.0);l=rg.uniform(.10,.21);d=np.array([math.cos(a)*b,-1.,math.sin(a)*b]);d/=np.linalg.norm(d);p=np.array([math.cos(a)*.03,.03,math.sin(a)*.03]);t=np.cross(d,[0,1,.2]);t/=np.linalg.norm(t);w=.0038;q=p+d*l*.5+rg.normal(0,.008,3);e=p+d*l+rg.normal(0,.014,3);z.raw('paglia_c',[p-t*w,p+t*w,q+t*w,q-t*w,e],[[0,1,0]]*5,[[0,0],[.1,0],[.1,.5],[0,.5],[.05,1]],[0,1,2,0,2,3,3,2,4])
write(O+'sacco.glb',[s,c,z]);print('sacco',sum(m.tris() for m in[s,c,z]))
Q='/home/claude/trebeljahr/quaternius-showcase/public/glb/'
if os.path.isdir(Q):shutil.copy(Q+'easy_enemies_pack/Wasp.glb',O+'vespa.glb')
for a in('serpente','squalo','uccello'):
    if os.path.exists('/tmp/mm/'+a+'.glb'):shutil.copy('/tmp/mm/'+a+'.glb',O+a+'.glb')
def ripara(f):
    """la vespa originale ha vertici senza ossa (restano a terra mentre il corpo vola): prendono i pesi del vicino"""
    import json,struct
    b=bytearray(open(f,'rb').read());l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);o=28+l;n=0
    def arr(k):
        a=j['accessors'][k];v=j['bufferViews'][a['bufferView']];t={5121:np.uint8,5123:np.uint16,5126:np.float32}[a['componentType']];c={'VEC3':3,'VEC4':4}[a['type']];return np.frombuffer(b,t,a['count']*c,o+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
    pr=[p for m in j['meshes'] for p in m['primitives']];P=np.concatenate([arr(p['attributes']['POSITION']) for p in pr]);J=np.concatenate([arr(p['attributes']['JOINTS_0']) for p in pr]);W=np.concatenate([arr(p['attributes']['WEIGHTS_0']).astype(float) for p in pr])
    dom=J[np.arange(len(J)),W.argmax(1)];num=np.bincount(dom,minlength=64);male=(W.sum(1)<.5)|(num[dom]<=6);print('vespa: vertici da riparare',male.sum(),'ossa',num.nonzero()[0].tolist(),num[num>0].tolist());k=0
    for p in pr:
        a=arr(p['attributes']['JOINTS_0']);w=arr(p['attributes']['WEIGHTS_0'])
        for i in range(len(a)):
            if male[k+i]:
                d=((P-P[k+i])**2).sum(1);d[male]=9e9;q=d.argmin();a[i]=J[q].astype(a.dtype);w[i]=(W[q]/W[q].sum() if w.dtype==np.float32 else W[q]).astype(w.dtype)
        k+=len(a)
    open(f,'wb').write(b)
ripara(O+'vespa.glb')
