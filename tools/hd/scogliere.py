"""Pareti di roccia vera sui pendii ripidi, e gli scogli che c'erano girati col fronte scansionato verso valle. Riparte sempre dalla mappa originale.
Va lanciato dopo porto.py (usa l'altezza nuova di Brumaria)."""
import subprocess,json,math,os,sys,numpy as np,cv2,zstandard
sys.path.insert(0,os.path.dirname(os.path.dirname(os.path.abspath(__file__))));import kit
from scipy import ndimage as ndi
R='/home/claude/marea-arcana/';ORIG='9ae3209';W='assets/world/'
git=lambda f:subprocess.run(['git','-C',R,'show',f'{ORIG}:{f}'],capture_output=True).stdout
ss=lambda t:(lambda t:t*t*(3-2*t))(np.clip(t,0,1))
def _forma(k):
    P=kit.load(R+'assets/models/natura/'+k+'.glb')[1][2];a,b=P.min(0),P.max(0);w=b-a;su=P[:,1]>b[1]-.13*w[1];lb=~su&((P[:,0]<a[0]+.07*w[0])|(P[:,0]>b[0]-.07*w[0])|(P[:,1]<a[1]+.10*w[1]));return P,su,lb,~su&~lb
TIPI=(('scogliaA',4.3,-.2,90.,11.),('scogliaB',2.5,1.,73.,4.2),('scogliaC',3.6,.9,64.,10.))
def mondo(n,passo,soglia,quota,cap,fitti=(),colore=.8):
    D=R+W+n+'/';m=json.loads(git(W+n+'/mappa.json'));N,c=m['n'],m['cella'];half=(N-1)*c/2;f=D+'altezza_z.bin'
    h=np.frombuffer(zstandard.ZstdDecompressor().decompress(open(f,'rb').read(),max_output_size=N*N*4+64) if os.path.exists(f) else open(D+'altezza.bin','rb').read(),np.float32).reshape(N,N);B=np.frombuffer(git(W+n+'/flora.bin'),np.float32).reshape(-1,16).copy();tab=m['flora']
    lis=ndi.gaussian_filter(h,max(1.2,5/c));gz,gx=np.gradient(lis,c);sl=np.hypot(gx,gz);at=lambda a,x,z:ndi.map_coordinates(a,[(z+half)/c,(x+half)/c],order=1,mode='nearest');r=np.random.default_rng(5)
    ct=cv2.imread(D+'controllo.png',-1);k=int(18/(2*half/ct.shape[0]))*2+1;vie=cv2.dilate(np.maximum(ct[...,2],ct[...,1]),np.ones((k,k),np.uint8));vie=cv2.resize(vie,(N,N)).astype(np.float32)/255
    def giro(x,z,rn=.35):
        a,b=at(gx,x,z),at(gz,x,z);return np.arctan2(-a,-b)+r.uniform(-rn,rn,len(x)),np.hypot(a,b)      # +z del modello guarda a valle
    def righe(x,y,z,an,s):
        ca,sa=np.cos(an)*s,np.sin(an)*s;o=np.zeros_like(x);return np.stack([ca,o,sa,x,o,s,o,y,-sa,o,ca,z,r.random(len(x)),o,o,r.random(len(x))],1).astype(np.float32)
    def incastra(x,z,tipi,s0,s1,prove,lat=1e9,rn=r):
        """prova diversi pezzi inclinati come il pendio, li affonda finche' i bordi tagliati (e il rovescio) spariscono nel terreno, tiene quello che sporge meglio"""
        xx,zz=np.array([x]),np.array([z]);dx,dz=float(at(gx,xx,zz)[0]),float(at(gz,xx,zz)[0]);nv=np.array([-dx,1,-dz]);nv/=np.linalg.norm(nv);th=math.atan(math.hypot(dx,dz));P=np.array([x,float(at(h,xx,zz)[0]),z]);best=None
        for _ in range(prove):
            k=int(rn.choice(3,p=tipi));nome,ym,zm,fa,la=TIPI[k];V,su,lb,ce=FORME[nome];s=rn.uniform(s0,s1)
            if lat<5.5+la*s:continue
            an=math.atan2(-dx,-dz)+rn.uniform(-.5,.5);t_=-(math.radians(fa)-th)+rn.uniform(-.25,.25);ca,sa,co,st=math.cos(an),math.sin(an),math.cos(t_),math.sin(t_);Q=np.array([[ca,sa*st,sa*co],[0,co,-st],[-sa,ca*st,ca*co]])*s
            T=P-Q@np.array([0,ym,zm]);Y=V@Q.T+T;d=(Y[:,1]-at(h,Y[:,0],Y[:,2]))*nv[1];o=max(np.quantile(d[su],.90),np.quantile(d[lb],.72));e=np.clip(d[ce]-o,0,2.6*s);v=e.mean()*s**1.2*((d[ce]-o)>.1).mean()
            if best is None or v>best[0]:best=(v,k,Q,T-nv*o)
        return best
    def posa(l):
        for j,k in enumerate(nuovi):
            q=[b for b in l if b[1]==j]
            if q:nuovi[k].append(np.array([np.concatenate([np.c_[b[2],b[3]].ravel(),[r.random(),colore,0,r.random()]]) for b in q],np.float32))
        return len(l),np.bincount([b[1] for b in l],minlength=3),l and np.round(np.quantile([b[0] for b in l],[.1,.5,.9]),2)
    nuovi={k:[] for k in('scogliaA','scogliaB','scogliaC')};tot=0
    for k in nuovi:
        if k not in tab:continue
        a=B[tab[k]['o']:tab[k]['o']+tab[k]['n']];x,y,z=a[:,3],a[:,7],a[:,11];s=np.hypot(a[:,0],a[:,2]);an,g=giro(x,z);v=np.arctan2(a[:,2],a[:,0]);fermo=g<.16;an=np.where(fermo,v,an);ripidi=(g>.55)&(y>-4);nuovi[k].append(righe(x,y,z,an,s)[~ripidi])
        if ripidi.any():j=list(nuovi).index(k);tutti=[incastra(X,Z,np.eye(3)[j],S*.8,S*1.15,10) or 0 for X,Z,S in zip(x[ripidi],z[ripidi],s[ripidi])];print(n,k,'quelli che c erano',posa([b for b in tutti if b and b[0]>.10]),'su',int(ripidi.sum()))
        if fermo.any():nuovi[k].append(righe(x[fermo],y[fermo],z[fermo],an[fermo]+math.pi,s[fermo]))     # scogli isolati: due facce, spalla a spalla
    g=np.arange(-half+30,half-30,passo);X,Z=np.meshgrid(g,g);X=(X+r.uniform(-.42,.42,X.shape)*passo).ravel();Z=(Z+r.uniform(-.42,.42,Z.shape)*passo).ravel();H=at(h,X,Z);S=at(sl,X,Z);ok=(S>soglia)&(H>quota)&(at(vie,X,Z)<.12)
    for v in m.get('luoghi',{}).values():ok&=np.hypot(X-v[0],Z-v[1])>30
    for q in m.get('guglie',[]):ok&=np.hypot(X-q[0],Z-q[1])>14
    p=np.clip((S-soglia)/.5,.25,1);ok&=r.random(len(X))<p;i=np.flatnonzero(ok);i=i if len(i)<=cap else r.choice(i,cap,replace=False);x,z=X[i],Z[i]
    al=at(ndi.maximum_filter(h,int(44/c)|1)-ndi.minimum_filter(h,int(44/c)|1),x,z);s=np.clip(.70+al/60*(.7+.6*r.random(len(i))),.8,1.9);an,_=giro(x,z,.25);sp=r.choice(3,len(i),p=[.16,.26,.58])
    print(n,'pareti incastrate',posa([b for b in (incastra(X,Z,(.34,.20,.46),S*.8,S*1.25,14) for X,Z,S in zip(x,z,s)) if b and b[0]>.12]),'su',len(x))
    # i posti che si guardano da vicino hanno la parete rivestita per intero: (centro, raggio, passo, corridoio libero da-a)
    for cx,cz,rag,pa,(ax,az,bx,bz) in fitti:
        r2=np.random.default_rng(77);g=np.arange(-rag,rag,pa);X,Z=np.meshgrid(g,g);X=(cx+X+r2.uniform(-.35,.35,X.shape)*pa).ravel();Z=(cz+Z+r2.uniform(-.35,.35,Z.shape)*pa).ravel();ok=(np.hypot(X-cx,Z-cz)<rag)&(at(sl,X,Z)>soglia*.80)&(at(h,X,Z)>quota-5);l=math.hypot(bx-ax,bz-az)
        def lat(x,z):u=min(1,max(0,((x-ax)*(bx-ax)+(z-az)*(bz-az))/l**2));return math.hypot(x-ax-u*(bx-ax),z-az-u*(bz-az))
        print(n,'parete fitta',posa([b for b in (incastra(x,z,(.42,.18,.40),1.,2.1,18,lat(x,z),r2) for x,z in zip(X[ok],Z[ok])) if b and b[0]>.12]),'su',int(ok.sum()))
    off=len(B);blob=[B]
    for k,l in nuovi.items():
        if not l:continue
        b=np.concatenate(l);cx=np.floor((b[:,3]+half)/64).astype(int);cz=np.floor((b[:,11]+half)/64).astype(int);o=np.lexsort((cx,cz,cx//4,cz//4));b,cx,cz=b[o],cx[o],cz[o]
        def parti(key):e=np.flatnonzero(np.diff(key))+1;return np.concatenate([[0],e]),np.concatenate([e,[len(b)]])
        s1,e1=parti(cz*1000+cx);s2,e2=parti((cz//4)*1000+cx//4);tab[k]=dict(o=off,n=len(b),v=[[int(cx[a]),int(cz[a]),int(a),int(q-a)] for a,q in zip(s1,e1)],l=[[int(cx[a]//4),int(cz[a]//4),int(a),int(q-a)] for a,q in zip(s2,e2)]);off+=len(b);blob.append(b)
    np.concatenate(blob).astype('<f4').tofile(D+'flora.bin');json.dump(m,open(D+'mappa.json','w'),ensure_ascii=False,separators=(',',':'));print(n,'scogliere nuove',len(i),{k:tab[k]['n'] for k in nuovi if k in tab},'pendio max',round(float(sl.max()),1),'scala',s.min().round(2) if len(s) else '',s.max().round(2) if len(s) else '')
if __name__=='__main__':FORME={k:_forma(k) for k in('scogliaA','scogliaB','scogliaC')};mondo('brumaria',13,1.02,3.,900,[(-800,-1330,205,10.5,(-800,-1330,-640,-1130))]);mondo('isola',10,1.0,2.,160,(),.5);mondo('arcipelago',12,1.0,2.,500,(),.5)
