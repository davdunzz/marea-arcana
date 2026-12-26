"""Rami di foglie vere: foglie scansionate (ambientCG, CC0) montate su rametti in 3D e fotografate. Quattro varianti per specie, 2048x2048.
La base del rametto sta in basso al centro di ogni riquadro."""
import sys,os,math,glob,numpy as np,cv2
sys.path.insert(0,os.path.dirname(__file__));from scarica import cartella,prendi;from raster import *
A='/home/claude/marea-arcana/assets/hd/';os.makedirs(A,exist_ok=True)
def carica(n):
    c=cv2.imread(glob.glob(cartella(n)+'*_Color.jpg')[0])[...,::-1];o=cv2.imread(glob.glob(cartella(n)+'*_Opacity.jpg')[0],0);nn=cv2.imread(glob.glob(cartella(n)+'*_NormalGL.jpg')[0])[...,::-1];return c,o,nn
def foglie(n,verso='su',minimo=.004,piu=None):
    """-> texture rgba, normale, lista di riquadri (u0,v0,u1,v1 in ordine base->punta gia' orientato)"""
    c,o,nn=carica(n);h,w=o.shape;k,lab,st,ce=cv2.connectedComponentsWithStats((o>110).astype(np.uint8));L=[]
    for i in range(1,k):
        x,y,ww,hh,ar=st[i]
        if ar<minimo*h*w:continue
        if ww>w*.9 and hh>h*.9:continue
        L.append((x,y,ww,hh))
    return np.dstack([c,o]),nn,L,verso,(w,h)
def calibra(rgba,mira,forza=.85):
    a=rgba[...,3]>128;m=rgba[...,:3][a].mean(0).astype(np.float32);t=np.array(mira,np.float32);f=rgba[...,:3].astype(np.float32);l=f.mean(2,keepdims=True)
    g=f*(t/m);g=g*forza+(l/m.mean()*t)*(1-forza);r=rgba.copy();r[...,:3]=np.clip(g,0,255);return r
def rot(ax,a):
    ax=np.asarray(ax,float);ax=ax/np.linalg.norm(ax);c,s=math.cos(a),math.sin(a);x,y,z=ax;return np.array([[c+x*x*(1-c),x*y*(1-c)-z*s,x*z*(1-c)+y*s],[y*x*(1-c)+z*s,c+y*y*(1-c),y*z*(1-c)-x*s],[z*x*(1-c)-y*s,z*y*(1-c)+x*s,c+z*z*(1-c)]])
def foglia_maglia(F,base,dir_,norm,L,r,piega=.35,curva=.6):
    """una foglia: griglia 5x8 piegata lungo la nervatura e incurvata verso la punta"""
    rgba,nn,B,verso,(W,H)=F;x,y,w,h=B[r.integers(len(B))];nu,nv=5,8;d=dir_/np.linalg.norm(dir_);n=norm-d*(norm@d);n/=np.linalg.norm(n);s=np.cross(d,n);asp=(w/h if verso in('su','giu') else h/w);P=[];U=[]
    p=np.array(base,float);dd=d.copy();nr=n.copy();mir=r.random()<.5
    for j in range(nv):
        t=j/(nv-1)
        if j:R=rot(s,-curva/(nv-1));dd=R@dd;nr=R@nr;p=p+dd*L/(nv-1)
        for i in range(nu):
            q=i/(nu-1)*2-1;off=q*L*asp/2;P.append(p+s*off-nr*abs(off)*piega);k=(q+1)/2
            if mir:k=1-k
            if verso=='su':u,v=x+k*w,y+h*(1-t)
            elif verso=='giu':u,v=x+k*w,y+h*t
            elif verso=='dx':u,v=x+w*t,y+h*k
            else:u,v=x+w*(1-t),y+h*k
            U.append((u/W,v/H))
    I=[]
    for j in range(nv-1):
        for i in range(nu-1):a=j*nu+i;I+=[(a,a+1,a+nu),(a+1,a+nu+1,a+nu)]
    P=np.array(P);I=np.array(I);N=np.zeros_like(P);f=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]])
    for k in range(3):np.add.at(N,I[:,k],f)
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);return P,N*np.sign((N@n).mean() or 1),np.array(U),I
def rametto(pts,r0,r1,seg=6):
    pts=np.asarray(pts,float);n=len(pts);P=[];N=[];U=[];I=[]
    for i in range(n):
        t=pts[min(i+1,n-1)]-pts[max(i-1,0)];t/=np.linalg.norm(t)+1e-9;a=np.cross(t,[0,0,1.]);a/=np.linalg.norm(a)+1e-9;b=np.cross(t,a);rr=r0+(r1-r0)*i/(n-1)
        for k in range(seg+1):w=2*math.pi*k/seg;d=a*math.cos(w)+b*math.sin(w);P.append(pts[i]+d*rr);N.append(d);U.append((k/seg*.25,i*.12))
    for i in range(n-1):
        for k in range(seg):a=i*(seg+1)+k;I+=[(a,a+1,a+seg+1),(a+1,a+seg+2,a+seg+1)]
    return np.array(P),np.array(N),np.array(U),np.array(I)
def linea(p0,d,L,r,n=9,curva=.25,cade=0.):
    p=np.array(p0,float);d=d/np.linalg.norm(d);o=[p.copy()];ax=np.array([0,0,1.]);k=r.uniform(-curva,curva)
    for i in range(n):d=rot(ax,k/n+r.normal(0,.05))@d;d=d+np.array([0,-cade/n,r.normal(0,.03)]);d/=np.linalg.norm(d);p=p+d*L/n;o.append(p.copy())
    return np.array(o)
def lungo(pts,t):
    s=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]);q=t*s[-1];i=min(np.searchsorted(s,q,'right')-1,len(pts)-2);f=(q-s[i])/(s[i+1]-s[i]);d=pts[i+1]-pts[i];return pts[i]+d*f,d/np.linalg.norm(d)
class Spec:
    def __init__(s,**k):s.__dict__.update(k)
BRAC=np.full((4,4,4),255,np.uint8);BRAC[...,:3]=(92,74,54)
def ramo(sp,seme):
    """monta un rametto: -> parti per il fotografo. L'unita' e' il lato del riquadro"""
    r=np.random.default_rng(seme);F=sp.F;asse=linea([0,.0,0],np.array([r.uniform(-.10,.10),1,0]),sp.alto,r,12,sp.curva,sp.cade);R=[(asse,sp.grosso,sp.grosso*.35)];rami=[(asse,.10,1.)]
    for i in range(sp.lati):
        t=sp.da+(1-sp.da)*(i+.5+r.uniform(-.25,.25))/sp.lati*.92;p,d=lungo(asse,t);s=1 if i%2 else -1;a=math.radians(sp.angolo+r.uniform(-9,9))*s;q=rot([0,0,1],a)@d;q=q+np.array([0,0,r.uniform(-.28,.28)]);L=sp.largo*(1-abs(t-.42)*sp.punta)*r.uniform(.80,1.12)
        l=linea(p,q,L,r,8,sp.curva*1.2,sp.cade);R.append((l,sp.grosso*.55,sp.grosso*.2));rami.append((l,.16,1.))
        if sp.sotto:
            for j in range(sp.sotto):
                t2=.30+.60*(j+r.random()*.6)/sp.sotto;p2,d2=lungo(l,t2);s2=1 if (j+i)%2 else -1;q2=rot([0,0,1],math.radians(sp.angolo+r.uniform(-9,9))*s2)@d2+np.array([0,0,r.uniform(-.3,.3)]);l2=linea(p2,q2,L*.42*r.uniform(.7,1.1),r,5,sp.curva,sp.cade);R.append((l2,sp.grosso*.3,sp.grosso*.15));rami.append((l2,.15,1.))
    PF=[[],[],[],[]];o=0
    def metti(m):
        nonlocal o
        for k in range(3):PF[k].append(m[k])
        PF[3].append(m[3]+o);o+=len(m[0])
    for l,t0,t1 in rami:
        le=np.linalg.norm(np.diff(l,axis=0),axis=1).sum();n=max(2,int(le/sp.passo))
        for i in range(n+1):
            t=min(t0+(t1-t0)*(i+r.uniform(-.2,.2))/n,1.) if i<n else 1.;t=max(t,0.);p,d=lungo(l,t);s=1 if i%2 else -1
            for g in range(sp.gruppo if i<n else sp.cima):
                a=math.radians(r.uniform(*sp.apre))*(s if g==0 else (-s if g==1 else r.choice([-1,1])*r.uniform(.1,.7)));a=a if i<n else math.radians(r.uniform(-sp.apre[1],sp.apre[1])*.8);q=rot([0,0,1],a)@d+np.array([0,-sp.pende*r.uniform(.4,1.4),r.uniform(-.40,.40)]);nn=np.array([r.normal(0,sp.disordine),r.normal(0,sp.disordine)+.12,1.]);L=sp.foglia*r.uniform(.72,1.18)*(1-.25*t);pic=q/np.linalg.norm(q)*L*sp.picciolo;b=p+pic+np.array([0,0,r.uniform(-.02,.05)])
                if sp.picciolo>.05:R.append((np.array([p,b]),sp.grosso*.16,sp.grosso*.12))
                metti(foglia_maglia(F,b,q,nn,L,r,sp.piega,r.uniform(.2,1.)*sp.arco))
    parti=[(np.concatenate(PF[0]),np.concatenate(PF[1]),np.concatenate(PF[2]),np.concatenate(PF[3]),F[0],F[1])];ro=[rametto(*x) for x in R];o=0;Q=[[],[],[],[]]
    for m in ro:
        for k in range(3):Q[k].append(m[k])
        Q[3].append(m[3]+o);o+=len(m[0])
    c=BRAC.copy();c[...,:3]=sp.legno;parti.append((np.concatenate(Q[0]),np.concatenate(Q[1]),np.concatenate(Q[2]),np.concatenate(Q[3]),c,None));return parti
def specie(nome):
    B=dict(alto=.80,largo=.42,lati=8,da=.12,angolo=48,punta=.9,sotto=0,curva=.25,cade=0.,grosso=.0065,passo=.045,gruppo=1,cima=3,apre=(38,72),pende=.10,disordine=.38,foglia=.13,picciolo=.10,piega=.30,arco=.7,legno=(92,74,54))
    S={'quercia':dict(set='LeafSet016',mira=(78,96,44),foglia=.128,passo=.052,cima=5,apre=(28,75),picciolo=.03,lati=9,largo=.43,arco=.9,sotto=2,alto=.78,angolo=52),
     'faggio':dict(set='LeafSet024',mira=(68,92,42),foglia=.100,passo=.044,apre=(45,62),disordine=.28,lati=10,largo=.46,angolo=50,sotto=2,alto=.80,cima=1,piega=.18,arco=.5),
     'betulla':dict(set='LeafSet004',mira=(84,104,44),foglia=.082,passo=.038,picciolo=.30,lati=10,largo=.45,cade=.30,pende=.55,disordine=.45,grosso=.0045,legno=(74,50,40),sotto=2,angolo=52),
     'salice':dict(set='LeafSet013',mira=(92,108,58),foglia=.165,passo=.034,apre=(16,34),lati=9,largo=.52,angolo=20,punta=.5,alto=.62,cade=0.,pende=0.,disordine=.45,grosso=.0040,picciolo=.02,cima=1,legno=(112,100,60),curva=.18),
     'nocciolo':dict(set='LeafSet014',mira=(74,98,42),foglia=.170,passo=.075,picciolo=.08,lati=7,largo=.40,disordine=.36,cima=2),
     'siepe':dict(set='LeafSet001',mira=(70,88,42),foglia=.092,passo=.034,lati=11,largo=.38,sotto=2,cima=2,disordine=.45),
     'edera':dict(set='LeafSet017',mira=(52,74,36),foglia=.150,passo=.062,picciolo=.18,lati=8,largo=.42,disordine=.30,pende=.35,piega=.12,arco=.35,legno=(70,58,42)),
     'tiglio':dict(set='LeafSet023',mira=(76,104,40),foglia=.150,passo=.066,picciolo=.22,lati=8,largo=.42,verso='sx',pende=.40)}[nome]
    B.update(S);sp=Spec(**B);F=foglie(sp.set,B.get('verso','su'));sp.F=(calibra(F[0],sp.mira),)+F[1:];return sp
def salva(nome,c,a,n,ao=None,q=90):
    """colore con trasparenza e normale, pronti per il gioco"""
    im=np.dstack([np.clip(c,0,1)[...,::-1]*255,np.clip(a,0,1)*255]).astype(np.uint8);cv2.imwrite(A+nome+'_d.webp',im,[cv2.IMWRITE_WEBP_QUALITY,q]);nn=np.clip(n*127.5+127.5,0,255).astype(np.uint8)[...,::-1];cv2.imwrite(A+nome+'_n.webp',nn,[cv2.IMWRITE_WEBP_QUALITY,q]);print(nome,im.shape,'%.1f MB'%((os.path.getsize(A+nome+'_d.webp')+os.path.getsize(A+nome+'_n.webp'))/1e6),flush=True)
def atlante(nome,lato=1024):
    sp=specie(nome);C=np.zeros((2*lato,2*lato,3),np.float32);AA=np.zeros((2*lato,2*lato),np.float32);NN=np.zeros((2*lato,2*lato,3),np.float32)
    for v in range(4):
        pa=ramo(sp,100+v*7);c,a,n,z,ss=fotografa(pa,np.eye(3),np.array([0,.5,0]),(.5,.5),lato,lato,2,.5);ao=occlusione(z,a,lato*ss*.016,14.);c=c*(.42+.58*ao[...,None]);c,a,n,_=riduci(c,a,n,ss);y,x=(v//2)*lato,(v%2)*lato;C[y:y+lato,x:x+lato]=c;AA[y:y+lato,x:x+lato]=a;NN[y:y+lato,x:x+lato]=n
    # niente deve toccare il bordo del riquadro
    for k in range(0,2*lato+1,lato):
        for s in range(-3,3):
            if 0<=k+s<2*lato:AA[k+s]=0;AA[:,k+s]=0
    salva('fr_'+nome,C,AA,NN);return C,AA
if __name__=='__main__':
    L=sys.argv[1:] or ['quercia','faggio','betulla','salice','nocciolo','siepe','edera','tiglio'];prendi(sorted({'LeafSet016','LeafSet024','LeafSet004','LeafSet013','LeafSet014','LeafSet001','LeafSet017','LeafSet023'}))
    for n in L:atlante(n)
