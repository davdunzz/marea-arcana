"""Le palme da cocco delle Isole Senza Nome: la fronda e' un modello vero (duecento foglioline piegate, una per una) fotografato dall'alto; l'albero la porta su strisce curve. Una verde e una secca.
   python3 tools/hd/palme.py  poi  python3 tools/hd/sagome.py sagome2"""
import sys,os,math,json,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import Mesh,write,T;from raster import fotografa,occlusione,riduci,lin
R='/home/claude/marea-arcana/assets/'
def un(a):return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
LU,LA=4.2,1.72      # lunghezza e larghezza (metri) inquadrate dalla fotografia
def fronda_vera(r,secca=False):
    """-> parti (P,N,U,I,colore,normale) con x di traverso, y lungo la nervatura, z in su"""
    filo=cv2.imread(R+'hd/filo_d.webp')[...,::-1].astype(np.float32);fn=cv2.imread(R+'hd/filo_n.webp')[...,::-1].copy();parti=[];n=92
    tex={}
    def tinta(g,k):      # steli scansionati, tinti: verde pieno al centro, piu' giallo in punta
        q=(int(g*7),k)
        if q not in tex:
            y=np.linspace(0,1,filo.shape[0])[:,None,None];a=np.array([[.215,.300,.070],[.150,.245,.060],[.240,.285,.085],[.180,.275,.055],[.27,.30,.10],[.13,.215,.055],[.20,.27,.075]] if not secca else [[.42,.29,.15],[.34,.225,.12],[.47,.35,.20],[.38,.26,.13],[.30,.19,.10],[.44,.31,.17],[.36,.25,.14]])[q[0]%7]
            c=filo/128.*a;gi=np.array([.40,.34,.13] if not secca else [.50,.40,.26]);m=np.clip(1-y/.16,0,1)*.75;c=c*(1-m)+filo/128.*gi*m;tex[q]=(np.clip(c,0,1)*255).astype(np.uint8)
        return tex[q]
    G={}
    for i in range(n):
        s=(i+.5)/n;t=.135+.765*s
        for d in(-1,1):
            if r.random()<(.015 if not secca else .10):continue
            l=(.30+.70*math.sin(math.pi*min(1,.16+s*.80))**.8)*.86*(1-.45*s**3)*r.uniform(.90,1.06)*(1 if not secca else r.uniform(.55,1.));an=math.radians(72-46*s+r.normal(0,3.2 if not secca else 9));w=.046*(.62+.6*math.sin(math.pi*min(1,.12+s*.8)))*r.uniform(.85,1.1)*(1 if not secca else .62)
            b=np.array([d*.012,(t-.5)*LU+r.normal(0,.006),.02]);k=8;tw=r.normal(0,.25)*(1 if not secca else 2.5);lift=r.uniform(.10,.28)*(1-.5*s);giu=r.uniform(.30,.60);j0=r.integers(16);cu=r.normal(.10,.07);P=[];U=[];N=[];I=[];p=b.copy()
            for j in range(k+1):
                q=j/k;a=an-cu*q*2.2;di=np.array([d*math.sin(a),math.cos(a),lift-giu*q*1.5]);di/=np.linalg.norm(di);sd=un(np.cross([0,0,1.],di));nn=np.cross(di,sd);ro=tw*q;sd,nn=sd*math.cos(ro)+nn*math.sin(ro),nn*math.cos(ro)-sd*math.sin(ro);ww=w*(min(1,q*5+.35))*(1-q**2.6)*.5+.0012
                for z in(-1,0,1):P.append(p+sd*z*ww-nn*abs(z)*ww*.55);N.append(un(nn+sd*z*.45));U.append(((j0+(z+1)/2)/16,1-q*.98))
                p=p+di*l/k
            for j in range(k):
                for z in(0,1):o=j*3+z;I+=[o,o+1,o+4,o,o+4,o+3]
            q=int(r.integers(7));G.setdefault(q,[]).append((np.array(P),np.array(N),np.array(U),np.array(I)))
    def unisci(L):
        o=0;I=[]
        for x in L:I.append(x[3]+o);o+=len(x[0])
        return [np.concatenate([x[i] for x in L]) for i in range(3)]+[np.concatenate(I)]
    for q,L in G.items():P,N,U,I=unisci(L);parti.append((P,N,U,I,tinta(q/7+.01,0),fn))
    # la nervatura
    P=[];N=[];U=[];I=[];m=40
    for i in range(m+1):
        t=i/m;ra=.030*(1-t)**.75+.004
        for j in range(5):a=math.pi*j/4;P.append((math.cos(a)*ra*(1.5 if t<.1 else 1),(t*.905-.5)*LU,.012+math.sin(a)*ra*.8));N.append((math.cos(a),0,math.sin(a)));U.append((.1+.02*j,t))
    for i in range(m):
        for j in range(4):o=i*5+j;I+=[o,o+1,o+6,o,o+6,o+5]
    c=np.array([[[118,122,52]]] if not secca else [[[122,92,58]]],np.uint8);parti.append((np.array(P),np.array(N),np.array(U),np.array(I),np.dstack([c,np.full((1,1),255,np.uint8)]),None));return parti
def fotografia():
    W,H=1024,2048;C=np.zeros((H,W*2,4),np.uint8);N=np.zeros((H,W*2,3),np.uint8);V=np.eye(3)
    for k,(seme,se) in enumerate(((3,False),(8,True))):
        c,A,n,Z,ss=fotografa(fronda_vera(np.random.default_rng(seme),se),V,np.zeros(3),(LA/2,LU/2),W,H,2,.5);ao=occlusione(Z,A,26,9.);c=c*(.42+.58*ao[...,None]);c,A,n,_=riduci(c,A,n,ss);A[:3]=0;A[:,:3]=0;A[:,-3:]=0
        C[:,k*W:(k+1)*W]=np.dstack([np.clip(c,0,1)[...,::-1]*255,np.clip(A*1.2,0,1)*255]);N[:,k*W:(k+1)*W]=np.clip(n*127.5+127.5,0,255)[...,::-1]
    cv2.imwrite(R+'hd/fr_palm_d.webp',C,[cv2.IMWRITE_WEBP_QUALITY,90]);cv2.imwrite(R+'hd/fr_palm_n.webp',N,[cv2.IMWRITE_WEBP_QUALITY,86]);v=C.astype(np.float32);a=v[...,3:]/255;cv2.imwrite('/tmp/f/fronda.jpg',cv2.resize((v[...,:3]*a+np.array([200,170,140.])*(1-a)).astype(np.uint8),(1024,1024),interpolation=cv2.INTER_AREA))
def scorza():
    """il tronco: cicatrici ad anello delle foglie cadute, crepe lunghe, grigio di sole"""
    n=1024;r=np.random.default_rng(4);y,x=np.mgrid[0:n,0:n]/n
    def ru(sx,sy):g=cv2.GaussianBlur(np.tile(r.random((n,n)).astype(np.float32),(3,3)),(0,0),sigmaX=sx,sigmaY=sy)[n:2*n,n:2*n];g=(g-g.mean())/g.std();return g
    a,b,c,d=ru(3,26),ru(1.2,9),ru(40,60),ru(1.6,1.6);A=11;ph=(y*A+.10*np.sin(x*6.2832*2+1)+.05*np.sin(x*6.2832*5+y*6.2832*3)+.022*a)%1
    an=np.exp(-((ph-.5)/.075)**2);so=np.exp(-((ph-.62)/.05)**2);cr=np.clip((-a-1.15)*1.2,0,1)*(1-an);h=.50+.20*an-.28*so+.050*a+.035*b-.42*cr+.03*d
    v=np.clip(.50+.10*an-.20*so+.055*a+.05*b+.05*c-.34*cr+.035*d,.05,1);co=np.stack([v*(.50+.02*c),v*(.445+.012*c),v*(.375)],-1);co=co*(1+np.clip(c,-1,1)[...,None]*np.array([.03,.05,.02]))
    dx=cv2.Sobel(np.tile(h.astype(np.float32),(3,3)),cv2.CV_32F,1,0,ksize=3)[n:2*n,n:2*n];dy=cv2.Sobel(np.tile(h.astype(np.float32),(3,3)),cv2.CV_32F,0,1,ksize=3)[n:2*n,n:2*n];N=np.dstack([-dx*1.7,dy*1.7,np.ones_like(dx)]);N=un(N)
    cv2.imwrite(R+'hd/cort_palm_d.webp',(np.clip(co*1.85,0,1)*255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,90]);cv2.imwrite(R+'hd/cort_palm_n.webp',(N*127.5+127.5).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,88])
def striscia(m,base,an,su,lu,la,seg,giu,secca=0,piega=.0,ombra=1.,rollio=0.,colonne=4):
    """una fronda: esce verso l'alto, si apre ad arco e ricade; le foglioline pendono ai lati"""
    d=np.array([math.cos(an),0,math.sin(an)]);t0=np.array([-d[2],0,d[0]]);P=[];U=[];N=[];I=[];C=[];p=np.array(base,float);b=su;k1=colonne+1
    for i in range(seg+1):
        k=i/seg;q=d*math.cos(b)+np.array([0,math.sin(b),0]);t=t0*math.cos(rollio*k)+np.cross(q,t0)*math.sin(rollio*k);up=np.cross(q,t);up=un(up)*(1 if up[1]>=0 or abs(b)>1.4 else -1)
        if b<=1.5708 and np.dot(up,[0,1,0])<0:up=-up
        for j in range(k1):
            s=j/colonne*2-1;x=abs(s);pe=piega*(.35+.9*k);P.append(p+t*s*la*.5*math.cos(pe*x)-up*la*.5*x*math.sin(pe*(.45+.55*x)));w=un(up*math.cos(pe*x*.8)+t*s*math.sin(pe*x*.8)+np.array([0,.25,0]));N.append(w);U.append(((.5*secca)+(.5+s*.5)*.5,1-k));C.append((ombra*(.62+.38*min(1,k*2.6)),1,1,1))
        p=p+q*lu/seg;b-=giu/seg*(.55+k*1.1)
    for i in range(seg):
        for j in range(colonne):a=i*k1+j;I+=[a,a+1,a+k1,a+1,a+k1+1,a+k1]
    m.raw('f_palm',P,N,U,I,None,C)
def palma(nome,alt,curva,seme):
    out=[];az=np.random.default_rng(seme).uniform(0,6.283)
    for lod in(0,1):
        rr=np.random.default_rng(seme+1);m=Mesh(f'{nome}_{lod}');n_=22 if lod==0 else 6;u=np.linspace(0,1,n_);cx=curva*alt*(u**1.7+.05*np.sin(u*5.));P=np.stack([np.cos(az)*cx+.05*np.sin(u*7+seme),alt*u-.35*(u==0),np.sin(az)*cx+.05*np.cos(u*6)],1);ra=np.interp(u,[0,.03,.08,.22,.6,1],[.34,.27,.20,.155,.13,.118]);sg=14 if lod==0 else 6;V=[];N=[];U=[];I=[];C=[]
        for i in range(n_):
            tt=un(P[min(i+1,n_-1)]-P[max(i-1,0)]);a=un(np.cross([0,0,1.],tt));b=np.cross(tt,a)
            for k in range(sg+1):
                w=2*math.pi*k/sg;d=a*math.cos(w)+b*math.sin(w);V.append(P[i]+d*ra[i]*(1+.05*math.sin(w*3+i*.6)*(1 if u[i]<.12 else .3)));N.append(d);U.append((k/sg,-P[i][1]*.92));C.append((.75+.25*min(1,u[i]*9) if u[i]<.9 else .8,1,1,1))
        for i in range(n_-1):
            for k in range(sg):a=i*(sg+1)+k;b=a+sg+1;I+=[a,b,a+1,b,b+1,a+1]
        m.raw('cort_palm',V,N,U,I,None,C);cima=P[-1];g=2.39996
        # verdi: dalle nuove, dritte al centro, alle vecchie che ricadono; poi qualcuna secca lungo il tronco
        q=24 if lod==0 else 15
        for k in range(q):
            e=k/(q-1);an=k*g+rr.normal(0,.12);su=1.42-1.36*e**.80+rr.normal(0,.07);striscia(m,cima+np.array([math.cos(an)*.05,.10-.16*e,math.sin(an)*.05]),an,su,rr.uniform(3.3,3.9)*(.70+.42*math.sin(math.pi*min(1,.22+e*.62)))*(alt/8.6*.12+.88),(1.62 if lod==0 else 2.0)*rr.uniform(.92,1.06),12 if lod==0 else 4,rr.uniform(1.25,1.65)*(.50+.62*e),0,.35+.75*e,1.-.22*e,rr.normal(0,.35),4 if lod==0 else 2)
        for k in range(6 if lod==0 else 3):
            an=k*g*1.7+.9+rr.normal(0,.3);striscia(m,cima+np.array([math.cos(an)*.09,-.16,math.sin(an)*.09]),an,-.55+rr.normal(0,.15),rr.uniform(2.0,2.9),1.25,8 if lod==0 else 3,.95,1,1.15,.72,rr.normal(0,.6),4 if lod==0 else 2)
        if lod==0:
            for k in range(9):w=k*g;dd=.17+.05*(k%3);m.lathe('cocco',[(.001,-.155),(.075,-.12),(.118,-.02),(.10,.07),(.05,.125),(.001,.14)],10,T(cima[0]+math.cos(w)*dd,cima[1]-.24-.10*(k%3),cima[2]+math.sin(w)*dd,k*40,1.,18,0))
        out.append(m)
    write(R+f'models/alberi/{nome}.glb',out);A=np.concatenate([a[0] for l in out[0].p.values() for a in l]);print(nome,'raggio',round(float(np.hypot(A[:,0],A[:,2]).max()),2),'alta',round(float(A[:,1].max()),2),out[0].tris(),out[1].tris())
if __name__=='__main__':
    fotografia();scorza();palma('palma1',6.6,.16,4);palma('palma2',8.8,.30,9)
