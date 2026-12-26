"""Tutti gli oggetti del gioco rifatti: scansioni Poly Haven dove ci sono, il resto costruito pezzo per pezzo col muratore. Nomi, misure e collisioni come prima."""
import sys,math,random,runpy,numpy as np
from muratore import *
from veri import vero,A as _A
from case import LATI,tetto,timpano,edera,falda,intervalli
from borgo import ghiera,rad,cos,sin,_disco
O='/home/claude/marea-arcana/assets/models/oggetti/';OG={}
def og(n):
    def d(f):OG[n]=f;return f
    return d
def nuovo(n,seed=0):m=Muratore(n,seed or sum(map(ord,n)));return m
def telo(m,G,ti='vela',st='lino',M=None,C=None,mat='strati2',spess=1.):
    """tessuto: griglia di punti (righe dall'alto), normali morbide, UV in metri"""
    G=A3(G);ny,nx=G.shape[0]-1,G.shape[1]-1;dx=np.gradient(G,axis=1);dy=np.gradient(G,axis=0);N=np.cross(dy,dx);N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9);u=np.concatenate([np.zeros((ny+1,1)),np.cumsum(np.linalg.norm(np.diff(G,axis=1),axis=2),1)],1);v=np.concatenate([np.zeros((1,nx+1)),np.cumsum(np.linalg.norm(np.diff(G,axis=0),axis=2),0)],0);I=[]
    for j in range(ny):
        for i in range(nx):a=j*(nx+1)+i;I+=[a,a+nx+1,a+nx+2,a,a+nx+2,a+1]
    C=np.tile([1,1,1,.5],((ny+1)*(nx+1),1)) if C is None else A3(C).reshape(-1,4);tt=ti if isinstance(ti,list) else [ti]
    if len(tt)==1:m.raw(mat,G.reshape(-1,3),N.reshape(-1,3),np.stack([u,v],-1).reshape(-1,2),I,M,C,None,(ST[st],TI[tt[0]]))
    else:       # strisce: ogni colonna di quadretti ha la sua tinta
        for i in range(nx):
            g=G[:,i:i+2].reshape(-1,3);n_=N[:,i:i+2].reshape(-1,3);uu=np.stack([u,v],-1)[:,i:i+2].reshape(-1,2);J=[]
            for j in range(ny):a=j*2;J+=[a,a+2,a+3,a,a+3,a+1]
            m.raw(mat,g,n_,uu,J,M,C.reshape(ny+1,nx+1,4)[:,i:i+2].reshape(-1,4),None,(ST[st],TI[tt[i%len(tt)]]))
    return m
def forma(m,st,ti,f,na=20,nh=14,M=None,C=None,verso=None,kv=1.,mat='strati'):
    """solido tondo libero: f(a in gradi, t 0..1) -> (raggio x, y, raggio z) o punto; UV in metri"""
    G=np.array([[f(360*i/na,j/nh) for i in range(na+1)] for j in range(nh+1)],float);G[:,-1]=G[:,0];da=np.gradient(G,axis=1);da[:,0]=da[:,-1]=(G[:,1]-G[:,-2])/2;dt=np.gradient(G,axis=0);N=np.cross(dt,da);N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9);c=G.mean((0,1))
    if (((G-c)*N).sum() if verso is None else (A3(verso)*N).sum())<0:N=-N;inv=True
    else:inv=False
    R_=np.linalg.norm(G-G.mean(1,keepdims=True),axis=2).mean(1).max();u=np.linspace(0,2*math.pi*R_,na+1);v=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(G,axis=0),axis=2).mean(1))]);UV=np.stack(np.meshgrid(u,-v*kv),-1);I=[]
    for j in range(nh):
        for i in range(na):a=j*(na+1)+i;q=[a,a+1,a+na+2,a,a+na+2,a+na+1];I+=q if inv else [a,a+na+2,a+1,a,a+na+1,a+na+2]
    P=G.reshape(-1,3);NN=N.reshape(-1,3);U=UV.reshape(-1,2)+A3(m.caso());IA=np.array(I).reshape(-1,3);k=np.einsum('ij,ij->i',np.cross(P[IA[:,1]]-P[IA[:,0]],P[IA[:,2]]-P[IA[:,0]]),NN[IA[:,0]])<0;IA[k]=IA[k][:,::-1]
    ca=m.r.random();CC=np.tile([1,1,1,ca],(len(P),1)) if C is None else np.array([list(C(p))+[ca] for p in P]);m.raw(mat,P,NN,U,IA,M,CC,None,(ST[st],TI[ti]));return m
def rumore_(seed,n=5):
    r=np.random.default_rng(seed);K=[(r.uniform(-1,1,3)*2**(i*.8),r.uniform(0,6.28),.5**i) for i in range(n)];return lambda p,s=1.:sum(a*math.sin(k@np.asarray(p)*s+f) for k,f,a in K)/1.6
def sacco_(m,M,w,h,d,seed,ti='corda',aperto=False):
    r=random.Random(seed);ph=[r.uniform(0,6.28) for _ in range(5)];no=rumore_(seed)
    def f(a,t):
        q=np.interp(t,[0,.06,.25,.5,.72,.84,.90,1.],[.55,.86,1.,.97,.70,.26,.22,.40] if not aperto else [.55,.86,1.,.98,.95,.93,.92,.98]);y=h*(np.interp(t,[0,.06,.25,.5,.72,.84,.90,1.],[0,.015,.22,.52,.78,.87,.91,1.]));k=max(0,(t-.45)/.5);rp=1+.16*k*math.sin(rad(a)*7+ph[0])+.07*k*math.sin(rad(a)*13+ph[1])
        x,z=cos(a)*w/2*q*rp,sin(a)*d/2*q*rp;n=no((x*4,y*4,z*4));return (x*(1+.06*n)+.03*w*k*math.sin(ph[2]),y+.012*n*h if t>.05 else y,z*(1+.06*n))
    forma(m,'lino',ti,f,26,16,M,lambda p:(1-.35*math.exp(-p[1]/.05),.55+.45*min(1,p[1]/.12),1),mat='strati2')
    if not aperto:m.tubo('lino','bruno',[(cos(a)*w*.135,h*.895+.006*math.sin(a),sin(a)*d*.135) for a in range(0,361,30)],.011,6,M)
def ruota(m,M,R=.62,raggi=10,sp=.075,ti='miele'):
    """ruota da carro, asse lungo x locale"""
    Q=M@T(0,0,0,0,1,0,90);t=Muratore('r',3)
    t.tornio('trave',ti,[(R-.10,-sp/2),(R-.012,-sp/2),(R-.012,sp/2),(R-.10,sp/2),(R-.10,-sp/2)],raggi*4,None,False);t.tornio('ferro','carbone',[(R-.012,-sp/2-.004),(R,-sp/2-.004),(R,sp/2+.004),(R-.012,sp/2+.004)],raggi*4,None,False)
    t.tornio('trave','bruno',[(0,-.13),(.055,-.13),(.075,-.09),(.095,-.03),(.095,.03),(.075,.09),(.055,.13),(0,.13)],16);t.tornio('ferro','carbone',[(.078,-.095),(.085,-.095),(.085,-.065),(.078,-.065)],16);t.tornio('ferro','carbone',[(.078,.065),(.085,.065),(.085,.095),(.078,.095)],16)
    for i in range(raggi):a=360*i/raggi;t.trave((cos(a)*.08,0,sin(a)*.08),(cos(a)*(R-.09),0,sin(a)*(R-.09)),.042,.034,None,ti,(0,1,0),2,.01,.003)
    m.add(t,Q)
def fiamma(m,M=None,s=1.):m.lathe('fiamma',[(0,0),(.012*s,.018*s),(.017*s,.040*s),(.012*s,.075*s),(.005*s,.11*s),(0,.135*s)],8,M)
def cera(m,M,r,h,seed=0,ti='crema'):
    q=random.Random(seed);g=[(q.uniform(0,360),q.uniform(.25,.8),q.uniform(.10,.18)) for _ in range(6)]
    def f(a,t):
        e=0
        for ga,gl,gs in g:
            dd=abs((a-ga+180)%360-180)/ (gs*120)
            if t>gl:e=max(e,math.exp(-dd*dd)*min(1,(t-gl)*6))
        rr=r*(1+.28*e+(.04 if t>.95 else 0));return (cos(a)*rr,h*t+(.006*math.sin(rad(a)*2) if t>.95 else 0),sin(a)*rr)
    t=Mesh();u=Muratore('c',seed);forma(u,'liscia',ti,f,14,10);P,N,U,I=u.p['strati'][0];m.raw('candela',P,N,U,I,M);m.lathe('candela',[(r*1.02,h),(r*.7,h-.008),(0,h-.012)],12,M);m.cyl('nero',.0025,.02,5,M@T(0,h-.012,0));m.colors.setdefault('candela',[1,1,1,1]);m.colors['nero']=[.02,.02,.02,1]
def candela_(m,M,r=.022,h=.2,seed=0,acc=True):
    cera(m,M,r,h,seed)
    if acc:fiamma(m,M@T(0,h+.004,0))
def tappo(m,M,r,h=.03):m.cylm('trave','miele',r,h,8,M)
VETRI={'v':'pozV','r':'pozR','a':'pozA','g':'pozG','p':'pozP','c':'pozC'}
def bottiglia(m,M,tipo=0,s=1.,liq='v',pieno=.6,tappo_=True,seg=18):
    PR=[[(0,.002),(.045,.0),(.062,.018),(.070,.05),(.060,.09),(.030,.125),(.018,.145),(.017,.205),(.023,.21),(.023,.222)],[(0,.002),(.034,0),(.040,.01),(.040,.14),(.030,.17),(.014,.20),(.0135,.27),(.018,.272),(.018,.285)],[(0,.002),(.062,0),(.066,.01),(.055,.05),(.028,.13),(.018,.16),(.018,.20),(.024,.204),(.024,.214)],[(0,.002),(.048,0),(.052,.012),(.052,.10),(.046,.115),(.040,.12),(.040,.14),(.044,.142),(.044,.152)]][tipo];PR=[(a*s,b*s) for a,b in PR];m.lathe('vetroF',PR,seg,M)
    H_=PR[-1][1]*pieno;q=[(max(a-.004*s,0),b+.003*s) for a,b in PR if b<H_];r_=np.interp(H_,[b for a,b in PR],[a for a,b in PR])-.004*s;m.lathe(VETRI[liq],q+[(r_,H_),(0,H_)],max(8,seg-6),M)
    if tappo_:tappo(m,M@T(0,PR[-1][1]-.014*s,0),PR[-1][0]*.86,.032*s)
LIB=[f'book{i:02d}' for i in range(1,14)];TL=['rosso','blu','verde','bruno','viola','bordo','notte','giallo','','']
def libro_(m,M,r,ti=None,h=None,tri=110):
    k=r.choice(LIB);b=vero('book_encyclopedia_set_01',tri,[k],ti=ti or r.choice(TL),ca=r.random(),err=.2);m.add(b,M);return .022
CL=['rosso','blu','verde','bruno','viola','bordo','notte','tabacco','nero','pelle','cotto']
def libro_s(m,M,w,h,d,ti,ca,oro):
    """un libro sullo scaffale: dorso tondo in avanti (+z), piatti, taglio, filetti d'oro. ~40 triangoli"""
    K=4;C=lambda n:[(1,1,1,ca)]*n;G=[(w/2*math.sin(math.radians(-90+180*i/K)),d/2+.010*math.cos(math.radians(-90+180*i/K))) for i in range(K+1)];P=[];N=[];U=[]
    for x,z in G:
        for y in(0,h):P.append((x,y,z));N.append((x/w*1.6,0,1));U.append((x+w,-y))
    I=[q for i in range(K) for q in(2*i,2*i+2,2*i+3,2*i,2*i+3,2*i+1)];m.v('cuoio',P,N,U,I,M,C(len(P)),ti)
    for s in(-1,1):m.faccia('cuoio',*([(s*w/2,0,d/2),(s*w/2,0,-d/2),(s*w/2,h,-d/2),(s*w/2,h,d/2)] if s>0 else [(-w/2,0,-d/2),(-w/2,0,d/2),(-w/2,h,d/2),(-w/2,h,-d/2)]),M,ti,None,None,False,False,ca)
    m.faccia('lino',(-w/2,h-.006,d/2),(w/2,h-.006,d/2),(w/2,h-.006,-d/2),(-w/2,h-.006,-d/2),M,'crema',[(.75,1,1)]*4)
    if oro:
        for y in((.14,.86) if oro==1 else (.10,.28,.80)):m.faccia('ferro',(-w*.40,h*y,d/2+.0088),(w*.40,h*y,d/2+.0088),(w*.40,h*y+.006,d/2+.0088),(-w*.40,h*y+.006,d/2+.0088),M,'oro')
        if oro==2:m.faccia('cuoio',(-w*.36,h*.60,d/2+.0092),(w*.36,h*.60,d/2+.0092),(w*.36,h*.73,d/2+.0092),(-w*.36,h*.73,d/2+.0092),M,'tabacco')
def fila_libri(m,x0,x1,y,z,r,M=None,hm=.30):
    M=np.eye(4) if M is None else M;x=x0;ti=None
    while x<x1-.03:
        if ti is None or r.random()<.55:ti=r.choice(CL);h=r.uniform(.70,1.)*hm;d=r.uniform(.17,.22);w=r.uniform(.026,.062);oro=r.choice([0,1,1,2,2])     # a gruppi: le opere in piu' volumi
        if x+w>x1:break
        a=r.choice([0]*9+[-8]) if x>x0+.1 else 0;libro_s(m,M@T(x+w/2+(.022 if a else 0),y,z+.03-(.22-d)/2+r.uniform(-.010,.010),0,1,0,a),w,h*r.uniform(.985,1.),d,ti,r.random(),oro);x+=w+.0015+(.035 if a else 0)+(r.uniform(.03,.10) if r.random()<.035 else 0)
def lanterna_ferro(m,M,s=1.,luce='lampada'):
    b=.13*s;h=.34*s
    m.blocco(2*b+.05*s,.025*s,2*b+.05*s,M,'ferro','carbone',.006,0,libera=False);m.blocco(2*b+.03*s,.02*s,2*b+.03*s,M@T(0,h,0),'ferro','carbone',.005,0,libera=False)
    for x in(-1,1):
        for z in(-1,1):m.trave((x*b,.02*s,z*b),(x*b*.92,h,z*b*.92),.018*s,.018*s,M,'carbone',(0,0,1),1,.004,0,'ferro')
    for ry in(0,90,180,270):
        Q=M@T(0,0,0,ry);m.raw('vetroL',[(-b,.03*s,b),(b,.03*s,b),(b*.92,h,b*.92),(-b*.92,h,b*.92)],[(0,0,1)]*4,[(0,1),(1,1),(1,0),(0,0)],[0,1,2,0,2,3],Q);m.trave((-b,h*.5,b*.97),(b,h*.5,b*.97),.008*s,.010*s,Q,'carbone',(0,1,0),1,.002,0,'ferro')
        P=[(-b*1.25,h+.02*s,b*1.25),(b*1.25,h+.02*s,b*1.25),(.03*s,h+.14*s,.03*s),(-.03*s,h+.14*s,.03*s)];m.faccia('ferro',*P,Q,'carbone',None,None,False,True)
    m.tornio('ferro','carbone',[(.03*s,h+.13*s),(.045*s,h+.16*s),(.02*s,h+.19*s),(0,h+.195*s)],10,M);m.anello(M@T(0,h+.225*s,0),.035*s,.006*s,12);cera(m,M@T(0,.02*s,0),.026*s,.10*s,3);m.lathe(luce,[(0,.125*s),(.016*s,.145*s),(.020*s,.17*s),(.010*s,.21*s),(0,.235*s)],8,M)
def colbox_(m,w,h,d,k=1,M=None):m.colbox(w*.94 if k==1 else w*.9,h*.98 if k==1 else min(h,1.0),d*.94 if k==1 else d*.9,M)
# ---------------------------------------------------------------- legno, botti, casse, mobili
@og('barile')
def f():m=nuovo('barile');m.add(vero('wine_barrel_01',3600,scala=1.18));colbox_(m,.80,1.03,.79);return m
@og('barile2')
def f():m=nuovo('barile2');m.add(vero('wooden_barrels_01',3000,['barrel01'],scala=1.1));colbox_(m,.80,1.0,.79);return m
@og('barile3')
def f():
    m=nuovo('barile3');m.add(vero('wooden_barrels_01',3000,['barrel02'],scala=1.05),T(0,.40,0,0,1,90));colbox_(m,.76,.8,.95)
    for s in(-1,1):m.trave((-.36,.05,s*.25),(.36,.05,s*.25),.09,.10,None,'bruno')
    return m
def cassa_(m,M,w,h,d,ti='miele',nd=4,croce=True):
    r=m.r
    for ry,W,D in((0,w,d),(180,w,d),(90,d,w),(-90,d,w)):
        Q=M@T(0,0,0,ry)@T(0,0,D/2-.030);n=nd
        for i in range(n):m.asse(W-.05-r.uniform(0,.01),h/n-.008,.022,Q@T(r.uniform(-.004,.004),h/n*i+.004,r.uniform(-.002,.002)),'trave',ti if r.random()<.8 else '','x',(1,.75+.25*min(1,i/2),1))
        for x in(-1,1):m.trave((x*(W/2-.055),.0,.018),(x*(W/2-.055),h,.018),.085,.026,Q,ti,(0,0,1),1,.006,.003)
        if croce:m.trave((-W/2+.10,.09,.016),(W/2-.10,h-.09,.016),.08,.022,Q,ti,(0,0,1),1,.006,.003)
        for y in(.045,h-.045):m.trave((-W/2+.10,y,.018),(W/2-.10,y,.018),.024,.08,Q,ti,(0,1,0),1,.006,.003)
        for x in(-1,1):
            for y in(.05,h*.5,h-.05):m.v_chiodo(Q@T(x*(W/2-.055),y,.032),.009)
    n=max(3,int(d/.19))
    for i in range(n):m.asse(w-.01,.024,d/n-.008,M@T(0,h-.012,-d/2+d*(i+.5)/n),'trave',ti if r.random()<.7 else '','x')
@og('cassa')
def f():m=nuovo('cassa');cassa_(m,T(),.88,.88,.88);colbox_(m,.9,.9,.9);return m
@og('cassa2')
def f():m=nuovo('cassa2');m.add(vero('wooden_crate_01',2600,scala=1.25));colbox_(m,1.04,.46,.52);return m
@og('cassa3')
def f():m=nuovo('cassa3');m.add(vero('wooden_crate_02',2600,scala=1.05));colbox_(m,.58,.50,1.25);return m
@og('pacco')
def f():
    m=nuovo('pacco');m.add(vero('wooden_crate_01',2000,scala=.95));colbox_(m,.8,.37,.45);return m
@og('pacco2')
def f():
    m=nuovo('pacco2');m.add(vero('wooden_crate_01',1800,scala=.92),T(0,0,.02));m.add(vero('wicker_basket_01',2200,scala=1.15),T(.12,.33,0,30));m.add(vero('wooden_crate_01',1200,scala=.62),T(-.22,.33,.02,80));colbox_(m,.8,.67,.6);return m
@og('forziere')
def f():m=nuovo('forziere');m.add(vero('treasure_chest',9000,scala=1.08));colbox_(m,1.0,.68,.60);return m
@og('forziere_ap')
def f():
    m=nuovo('forziere_ap');s=1.08;m.add(vero('treasure_chest',5000,['bottom','handle','lock'],scala=s));q=vero('treasure_chest',4000,['lid'],base=False,scala=s);y,z=.425*s,-.255*s;m.add(q,T(0,y,z)@T(0,0,0,0,1,-102)@T(0,-y,-z));r=random.Random(4);m.faccia('assi',(-.44,.30,.23),(.44,.30,.23),(.44,.30,-.23),(-.44,.30,-.23),None,'nero')
    for i in range(150):
        a,b=r.gauss(0,.17),r.gauss(0,.09)
        if abs(a)<.42 and abs(b)<.21:m.tornio('ferro','oro',[(.020,0),(.021,.002),(.020,.004),(0,.004)],9,T(a,.31+.10*math.exp(-(a/.24)**2-(b/.14)**2)*r.random()**.4,b,r.uniform(0,360),1,r.uniform(-38,38),r.uniform(-38,38)))
    m.tornio('ferro','oro',[(.035,0),(.04,.01),(.012,.03),(.012,.09),(.05,.13),(.055,.19),(.045,.19),(.04,.14),(0,.12)],16,T(.2,.36,.03,20,1,35));colbox_(m,1.0,.5,.55);return m
@og('secchio')
def f():m=nuovo('secchio');m.add(vero('wooden_bucket_01',2200,scala=1.12));return m
@og('cesta')
def f():m=nuovo('cesta');m.add(vero('wicker_basket_01',3200,scala=1.5));return m
@og('cesta2')
def f():m=nuovo('cesta2');m.add(vero('wicker_basket_02',3000,scala=1.7));return m
@og('sacco')
def f():m=nuovo('sacco');sacco_(m,T(0,.13,0,0,1,0,80)@T(0,-.33,0),.46,.72,.38,3);colbox_(m,.7,.3,.5);return m
@og('sacchi')
def f():
    m=nuovo('sacchi');sacco_(m,T(-.30,0,-.12,10),.52,.62,.46,1);sacco_(m,T(.28,0,-.18,70),.50,.58,.48,2);sacco_(m,T(.05,.17,.32,20,1,78)@T(0,-.25,0),.50,.66,.36,5);colbox_(m,1.2,.5,1.0);return m
@og('sacco_grano')
def f():
    m=nuovo('sacco_grano');sacco_(m,T(),.55,.46,.50,9,aperto=True);no=rumore_(4);forma(m,'paglia','giallo',lambda a,t:(cos(a)*.245*(1-t)**.7,.40+.10*(1-(1-t)**1.6)+.008*no((cos(a)*9,t*8,sin(a)*9)),sin(a)*.225*(1-t)**.7),20,6);colbox_(m,.5,.5,.5);return m
@og('fieno')
def f():
    m=nuovo('fieno');no=rumore_(7,6)
    def g(a,t):
        q=math.sin(math.pi*min(1,.18+t*.82))**.55 if t<.999 else 0;n=no((cos(a)*3,t*4,sin(a)*3));return (cos(a)*.62*q*(1+.10*n),1.15*t+.03*n,sin(a)*.60*q*(1+.10*n))
    forma(m,'paglia','',g,28,14,None,lambda p:(1-.4*math.exp(-p[1]/.15),.7+.3*min(1,p[1]/.3),1));r=random.Random(2)
    for i in range(150):       # fili che sporgono
        a=r.uniform(0,360);t=r.random();p=A3(g(a,t));d=unit(A3((cos(a),r.uniform(-.8,.4),sin(a)))+A3([r.uniform(-.7,.7) for _ in range(3)]));l=r.uniform(.10,.26);s=np.cross(d,(0,1,.2));s=unit(s)*.006;m.raw('strati2',[p-s,p+s,p+d*l+A3((0,-.03,0))],[(cos(a),.4,sin(a))]*3,[(0,0),(.012,0),(.006,l)],[0,1,2],None,A3([(1,1,1,r.random())]*3),None,(ST['paglia'],TI['']))
    colbox_(m,1.1,1.1,1.1);return m
@og('balla')
def f():
    m=nuovo('balla');no=rumore_(5,6);t=Muratore('b',4);t.tornio('paglia','',[(0,-.42),(.30,-.425),(.52,-.40),(.58,-.34),(.59,0),(.58,.34),(.52,.40),(.30,.425),(0,.42)],30)
    for i,(P,N,U,I) in enumerate(t.p['strati']):P+=N*np.array([.025*no(p*6) for p in P])[:,None]
    m.add(t,T(0,.56,0,0,1,0,90))
    for x in(-.2,.2):m.tubo('lino','corda',[(x,.56+.605*cos(a),.605*sin(a)) for a in range(0,361,15)],.008,5)
    colbox_(m,.85,1.1,1.1);return m
def gambe(m,w,l,h,ti='bruno',s=.085,trav=True):
    for x in(-1,1):
        for z in(-1,1):m.trave((x*(w/2-.10),0,z*(l/2-.14)),(x*(w/2-.13),h,z*(l/2-.17)),s,s,None,ti,(0,0,1),2,.012,.004)
    if trav:
        for z in(-1,1):m.trave((-w/2+.10,h*.30,z*(l/2-.15)),(w/2-.10,h*.30,z*(l/2-.15)),.05,.08,None,ti)
        m.trave((0,h*.30,-l/2+.15),(0,h*.30,l/2-.15),.09,.05,None,ti,(0,1,0),3)
def tavolo_(m,w,l,h=.80,n=5,ti='miele'):
    r=m.r
    for i in range(n):m.asse(w/n-.004,.05,l+r.uniform(-.03,.03),T(-w/2+w*(i+.5)/n,h-.05,0),'trave',ti if r.random()<.75 else '','z',None,.004,.008)
    for z in(-1,1):m.trave((-w/2+.05,h-.085,z*(l/2-.22)),(w/2-.05,h-.085,z*(l/2-.22)),.09,.07,None,'bruno')
    gambe(m,w,l,h-.05);colbox_(m,w,h,l)
@og('tavolo')
def f():m=nuovo('tavolo');tavolo_(m,1.12,1.86);return m
@og('tavolone')
def f():m=nuovo('tavolone');tavolo_(m,1.40,3.05,n=6);return m
@og('tavolo_t')
def f():
    m=nuovo('tavolo_t');t=nuovo('t');tavolo_(t,1.34,2.52,n=5);t.col=[];m.add(t,T(0,0,0,90));m.colbox(2.6*.94,.8*.98,1.4*.94);return m
@og('panca')
def f():
    m=nuovo('panca');r=m.r
    for i in range(3):m.asse(1.86,.045,.155,T(0,.42,-.06+i*.16),'trave','miele','x',None,.003,.008)
    for i in range(2):m.asse(1.86,.14,.035,T(0,.60+i*.17,-.215-i*.035,0,1,-12),'trave','miele','x',None,.003,.008)
    for x in(-.80,.80):m.trave((x,0,.26),(x,.42,.26),.075,.075,None,'bruno',(0,0,1),1);m.trave((x,0,-.18),(x*.995,.90,-.29),.075,.07,None,'bruno',(0,0,1),2);m.trave((x,.385,-.22),(x,.385,.30),.07,.07,None,'bruno')
    m.trave((-.8,.14,.03),(.8,.14,.03),.06,.07,None,'bruno');colbox_(m,1.9,.47,.62);return m
@og('panca2')
def f():
    m=nuovo('panca2');m.asse(1.88,.07,.36,T(0,.43,0),'trave','miele','x',None,.005,.014)
    for x in(-.68,.68):m.trave((x*1.04,0,.15),(x,.44,.06),.07,.07,None,'bruno',(0,0,1),1);m.trave((x*1.04,0,-.15),(x,.44,-.06),.07,.07,None,'bruno',(0,0,1),1);m.trave((x,.40,-.16),(x,.40,.16),.08,.06,None,'bruno')
    colbox_(m,1.9,.5,.4);return m
@og('sedia')
def f():m=nuovo('sedia');m.add(vero('gallinera_chair',3600,scala=1.04));colbox_(m,.6,.5,.6);return m
@og('sgabello')
def f():m=nuovo('sgabello');m.add(vero('wooden_stool_01',3000,scala=1.18));colbox_(m,.45,.5,.45);return m
@og('letto')
def f():
    m=nuovo('letto');w,l=1.06,2.16
    for x in(-1,1):
        m.trave((x*(w/2-.04),0,-l/2+.05),(x*(w/2-.04),1.02,-l/2+.05),.085,.085,None,'bruno',(0,0,1),2);m.trave((x*(w/2-.04),0,l/2-.05),(x*(w/2-.04),.66,l/2-.05),.085,.085,None,'bruno',(0,0,1),2);m.trave((x*(w/2-.03),.31,-l/2+.05),(x*(w/2-.03),.31,l/2-.05),.045,.17,None,'miele')
        for z,h in((-l/2+.05,1.02),(l/2-.05,.66)):m.tornio('trave','bruno',[(.03,0),(.045,.03),(.035,.07),(0,.085)],10,T(x*(w/2-.04),h,z))
    for i in range(3):m.asse(w-.12,.19,.03,T(0,.36+i*.20,-l/2+.05),'trave','miele','x')
    m.asse(w-.12,.20,.03,T(0,.38,l/2-.05),'trave','miele','x');no=rumore_(3,5)
    G=[[(x*(w/2-.07)*(1 if abs(x)<.99 else 1.),.30+.20*(1-abs(x)**6)*(1-abs(z)**14)+.012*no((x*3,0,z*5)),z*(l/2-.10)) for x in np.linspace(-1,1,13)] for z in np.linspace(1,-1,20)];telo(m,G,'crema')
    G=[]
    for z in np.linspace(.98,-.30,26):
        q=[]
        for x in np.linspace(-1.12,1.12,27):
            e=max(0,abs(x)-.93);y=.535-e*1.35+(.020*no((x*4,0,z*6))+.012*math.sin(z*17+x*3+2*no((x,0,z))))*(1-e*2);q.append((max(-1.02,min(1.02,x))*(w/2-.03)+(.03+.02*math.sin(z*19))*np.sign(x)*min(1,e*9),y,z*(l/2-.06)))
        G.append(q)
    telo(m,G,'blu','velluto');G=[[(x*(w/2-.02),.560+.008*no((x*5,1,j)),-.30*(l/2-.06)-.0+j*.045+.0) for x in np.linspace(-1.01,1.01,20)] for j in range(5)];telo(m,G,'crema')
    m.forma=None;forma(m,'lino','crema',lambda a,t:((t-.5)*.80,.60+.085*math.sin(math.pi*min(max(t,.03),.97))**.35*sin(a)+.006*no((t*6,a*.02,0)),-l/2+.32+.20*math.sin(math.pi*min(max(t,.03),.97))**.35*cos(a)),18,14,mat='strati2');colbox_(m,1.1,.55,2.15);return m
@og('cassettone')
def f():m=nuovo('cassettone');m.add(vero('vintage_wooden_drawer_01',5000),T(s=(1.14,.88,.90)));colbox_(m,1.95,.95,.79);return m
def scaffale(m,w,h,rip,tipo,ti='bruno',st='trave'):
    r=m.r;p=.38
    for s in(-1,1):m.asse(.05,h-.02,p,T(s*(w/2-.025),0,0),'trave',ti,'y')
    n=int(w/.24)
    for i in range(n):m.asse(w/n-.004,h-.04,.018,T(-w/2+w*(i+.5)/n,.02,-p/2+.012),'trave',ti,'y',(.7,1,1))
    m.blocco(w+.12,.055,p+.09,T(0,h-.02,.02),'trave',ti,.02,0,None,False);m.blocco(w+.06,.05,p+.05,T(0,h-.07,.01),'trave',ti,.016,0,None,False);m.blocco(w+.05,.10,p+.04,T(0,0,.01),'trave',ti,.016,0,None,False)
    for i in range(rip):
        y=.11+i*(h-.22)/rip;m.asse(w-.10,.030,p-.03,T(0,y,.005),'trave',ti,'x',(.85,1,1));H_=(h-.22)/rip-.05
        if tipo=='libri':
            if r.random()<.22 and i:
                x=-w/2+.1+r.random()*.3;fila_libri(m,-w/2+.07,x+w*.30,y+.03,.03,r,None,min(.31,H_-.03));
                for q in range(r.randint(2,5)):libro_s(m,T(x+w*.45,y+.03+q*.046+.022,.02,r.uniform(-12,12),1,0,90)@T(0,-.12,0),.042,.24,.18,r.choice(CL),r.random(),1)
                if r.random()<.6:m.add(vero(r.choice(['brass_vase_03','brass_vase_04']),700,scala=1.1),T(w/2-.25,y+.03,.02))
            else:fila_libri(m,-w/2+.06,w/2-.06,y+.03,.03,r,None,min(.31,H_-.03))
        else:
            x=-w/2+.13
            while x<w/2-.10:
                c=r.random();s=min(1.15,H_/.27)*r.uniform(.8,1.05)
                if c<.62:bottiglia(m,T(x,y+.031,r.uniform(-.06,.06),r.uniform(0,360)),r.randrange(4),s,r.choice('vragpc'),r.uniform(.35,.8),True,11);x+=r.uniform(.13,.17)
                elif c<.74:m.add(vero(r.choice(['ceramic_vase_02','ceramic_vase_04','ceramic_vase_01']),700,scala=min(.75,H_/.42)),T(x+.03,y+.03,0,r.uniform(0,360)));x+=.21
                elif c<.82:m.add(vero('jug_01',800,scala=.8),T(x+.05,y+.03,0,r.uniform(-60,60)));x+=.25
                elif c<.90 and H_>.26:fila_libri(m,x,x+.22,y+.03,.02,r,None,min(.28,H_-.03));x+=.27
                else:m.add(vero(r.choice(['brass_pot_01','wooden_bowl_01']),700,scala=.62),T(x+.06,y+.03,0));x+=.24
    m.colbox(w,h,.4)
@og('libreria')
def f():m=nuovo('libreria');scaffale(m,2.0,3.02,7,'libri');return m
@og('libreria_alta')
def f():m=nuovo('libreria_alta');scaffale(m,2.4,5.2,12,'libri');return m
@og('scaffale_poz')
def f():m=nuovo('scaffale_poz');scaffale(m,2.0,2.45,6,'poz');return m
@og('bancone')
def f():
    m=nuovo('bancone')
    for i in range(3):m.asse(3.2,.055,.28,T(0,.975,-.28+i*.283),'trave','miele','x',None,.004,.010)
    n=13
    for i in range(n):m.asse(3.0/n-.006,.90,.03,T(-1.5+3.0*(i+.5)/n,.07,.30),'trave','bruno','y');m.asse(3.0/n-.006,.90,.03,T(-1.5+3.0*(i+.5)/n,.07,-.30),'trave','bruno','y')
    for x in(-1.5,-.5,.5,1.5):m.trave((x,0,.33),(x,.98,.33),.10,.06,None,'bruno',(0,0,1),1)
    for y in(.06,.90):m.trave((-1.55,y,.335),(1.55,y,.335),.05,.11,None,'bruno')
    for s in(-1,1):m.faccia('trave',*[(s*1.5,.05,.3*s),(s*1.5,.05,-.3*s),(s*1.5,.96,-.3*s),(s*1.5,.96,.3*s)],None,'bruno')
    m.colbox(3.1,1.03,.8);return m
# ---------------------------------------------------------------- luci
@og('candela')
def f():m=nuovo('candela');m.add(vero('wooden_candlestick',1500,scala=.62,err=.2));candela_(m,T(0,.13,0),.019,.13,2);return m
@og('candela_vol')
def f():m=nuovo('candela_vol');candela_(m,T(),.030,.24,5);return m
@og('candelabro')
def f():
    m=nuovo('candelabro');m.tornio('ferro','carbone',[(.05,.10),(.03,.14),(.022,.3),(.022,.62),(.04,.65),(.04,.69),(.022,.72),(.020,1.18),(.045,1.22),(.03,1.27),(.018,1.30),(.018,1.46)],14)
    for k in range(3):a=k*120+30;m.tubo('ferro','carbone',[(0,.17,0),(.13*cos(a),.16,.13*sin(a)),(.27*cos(a),.07,.27*sin(a)),(.36*cos(a),.015,.36*sin(a)),(.40*cos(a),.035,.40*sin(a)),(.385*cos(a),.06,.385*sin(a))],.016,8)
    def coppa(M,s):m.tornio('ferro','oro',[(.01,0),(.02,.015),(.055,.03),(.058,.038),(.02,.035),(.024,.075),(.02,.075)],14,M);candela_(m,M@T(0,.05,0),.018,.14,s)
    coppa(T(0,1.45,0),1)
    for k in range(5):a=k*72;m.tubo('ferro','carbone',[(.0,1.12,0),(.12*cos(a),1.06,.12*sin(a)),(.26*cos(a),1.08,.26*sin(a)),(.37*cos(a),1.18,.37*sin(a)),(.385*cos(a),1.29,.385*sin(a))],.011,8);m.tubo('ferro','carbone',[(.20*cos(a)+.04*cos(a)*cos(b),1.13+.045*sin(b),.20*sin(a)+.04*sin(a)*cos(b)) for b in range(-90,240,30)],.007,6);coppa(T(.385*cos(a),1.28,.385*sin(a)),k+2)
    return m
@og('lampadario')
def f():
    m=nuovo('lampadario');m.tornio('ferro','carbone',[(1.16,0),(1.20,0),(1.20,.085),(1.16,.085),(1.16,0)],48,None,False);m.tornio('trave','bruno',[(1.06,.01),(1.155,.01),(1.155,.075),(1.06,.075),(1.06,.01)],48,None,False)
    for a in(0,45,90,135):m.trave((-1.07*cos(a),.042,-1.07*sin(a)),(1.07*cos(a),.042,1.07*sin(a)),.075,.055,None,'bruno',(0,1,0),2)
    m.tornio('ferro','carbone',[(0,-.10),(.03,-.09),(.05,-.05),(.16,-.01),(.17,.09),(.05,.12),(.03,.2),(0,.2)],20)
    for k in range(12):
        a=k*30+15;M=T(1.18*cos(a),.085,1.18*sin(a));m.tornio('ferro','carbone',[(.012,-.02),(.02,.0),(.055,.012),(.058,.022),(.02,.02),(.023,.05),(.019,.05)],12,M);candela_(m,M@T(0,.03,0),.020,.15,k)
        m.blocco(.05,.06,.02,T(1.205*cos(a+15),.012,1.205*sin(a+15),90-(a+15)),'ferro','oro',.008,0,libera=False)
    for k in range(4):
        a=k*90;p0,p1=A3((1.12*cos(a),.09,1.12*sin(a))),A3((.03*cos(a),1.42,.03*sin(a)));n=22
        for i in range(n):q=p0+(p1-p0)*(i+.5)/n;d=unit(p1-p0);el=math.degrees(math.asin(d[1]));m.add(_maglia(),T(*q,-a+90,1,0,0)@T(0,0,0,0,1,el-90)@T(0,0,0,(i%2)*90))
    for i in range(44):m.add(_maglia(),T(0,1.47+i*.08,0,(i%2)*90,(1.25,1.25,1.25)))
    m.anello(T(0,1.42,0),.05,.012);return m
_mg=None
def _maglia():
    global _mg
    if _mg is None:_mg=Muratore('mg',1);_mg.tubo('ferro','carbone',[(.014*cos(a),.020*(1 if sin(a)>0 else -1)*(abs(sin(a))>.01)+.014*sin(a),0) for a in range(0,361,45)],.0045,5)
    return _mg
@og('lampione')
def f():
    m=nuovo('lampione');m.blocco(.36,.20,.36,T(0,-.04,0),'blocchi','calda',.03,.006,(1,.6,.5));m.tornio('ferro','carbone',[(.13,.15),(.13,.20),(.085,.26),(.07,.42),(.085,.46),(.06,.52),(.050,1.6),(.066,1.63),(.066,1.68),(.045,1.72),(.040,2.95),(.06,2.98),(.05,3.04),(.02,3.09),(.045,3.14),(0,3.20)],16)
    m.tubo('ferro','carbone',[(0,2.45,0),(.18,2.62,0),(.38,2.93,0),(.55,3.02,0),(.66,2.98,0)],.020,8);m.tubo('ferro','carbone',[(.0,2.88,0),(.25,3.0,0),(.55,3.02,0)],.016,8);m.tubo('ferro','carbone',[(.18+.085*cos(a)*(1-a/900),2.82+.085*sin(a)*(1-a/900),0) for a in range(-60,420,30)],.010,6);m.anello(T(.55,2.985,0),.03,.007,12);lanterna_ferro(m,T(.55,2.46,0),1.25);m.colcyl(.12,3.1);return m
@og('lanterna')
def f():m=nuovo('lanterna');m.add(vero('wooden_lantern_01',3400,altri={'wooden_lantern_01_glass':'vetroL'},scala=.98));cera(m,T(0,.045,0),.028,.08,4);m.lathe('lampada',[(0,.128),(.016,.145),(.021,.17),(.011,.21),(0,.235)],8);return m
@og('braciere')
def f():
    m=nuovo('braciere')
    for k in range(3):a=k*120+20;m.tubo('ferro','carbone',[(.40*cos(a),0,.40*sin(a)),(.33*cos(a),.10,.33*sin(a)),(.15*cos(a),.48,.15*sin(a)),(.26*cos(a),.80,.26*sin(a)),(.44*cos(a),.98,.44*sin(a)),(.48*cos(a),1.08,.48*sin(a))],.026,8);m.tornio('ferro','carbone',[(.05,0),(.05,.02),(0,.03)],8,T(.40*cos(a),0,.40*sin(a)))
    m.anello(T(0,.45,0,0,1,90),.17,.018,20);m.tornio('ferro','carbone',[(0,.72),(.20,.74),(.38,.84),(.47,.98),(.50,1.02),(.50,1.05),(.46,1.03),(.36,.88),(.18,.80),(0,.78)],26);r=random.Random(3)
    for i in range(34):a=r.uniform(0,360);q=.38*r.random()**.5;s=r.uniform(.05,.10);m.blocco(s,s*.8,s,T(q*cos(a),.88+.07*(1-q/.4)+r.uniform(0,.03),q*sin(a),r.uniform(0,90),1,r.uniform(-30,30),r.uniform(-30,30)),'liscia','carbone',.018,.012,None,False)
    m.lathe('brace',[(.36,.90),(.2,.95),(0,.965)],16);m.colcyl(.42,1.1);return m
@og('falo')
def f():
    m=nuovo('falo');m.add(vero('stone_fire_pit',3600,scala=1.05));r=random.Random(5)
    for i in range(6):a=i*60+r.uniform(-12,12);m.tornio('trave','nero',[(0,0),(.05,.0),(.055,.03),(.050,.62),(.045,.66),(0,.66)],9,T(.33*cos(a),.05,.33*sin(a),-a-90,1,-62,0)@T(0,0,0,r.uniform(0,90)))
    m.lathe('brace',[(.34,.06),(.2,.10),(0,.12)],14);return m
@og('fiaccola')
def f():
    m=nuovo('fiaccola');m.tornio('trave','bruno',[(.034,0),(.036,.6),(.030,1.45),(.034,1.55),(0,1.55)],9);m.tornio('ferro','carbone',[(.036,1.40),(.05,1.44),(.10,1.56),(.115,1.70),(.105,1.70),(.09,1.57),(.036,1.47)],14)
    for k in range(4):m.trave((.10*cos(k*90),1.56,.10*sin(k*90)),(.12*cos(k*90),1.80,.12*sin(k*90)),.016,.012,None,'carbone',(cos(k*90+90),0,sin(k*90+90)),1,.003,0,'ferro')
    m.lathe('brace',[(.09,1.60),(.05,1.66),(0,1.68)],10);m.lathe('fiamma',[(0,1.62),(.06,1.68),(.07,1.75),(.045,1.86),(.015,1.98),(0,2.05)],10);return m
@og('torcia')
def f():
    m=nuovo('torcia');m.blocco(.16,.34,.03,T(0,.05,-.095),'ferro','carbone',.012,0,libera=False)
    for y in(.12,.32):m.tubo('ferro','carbone',[(0,y,-.08),(.0,y+.02,0)],.012,6);m.tubo('ferro','carbone',[(.055*cos(a),y+.02,.05+.055*sin(a)) for a in range(0,361,30)],.011,6)
    M=T(0,-.02,.05,0,1,8);m.tornio('trave','bruno',[(.022,0),(.026,.3),(.030,.52),(0,.52)],9,M);sacco=rumore_(3);u=Muratore('x',2);forma(u,'lino','nero',lambda a,t:(cos(a)*(.05+.012*math.sin(t*22+a*.05))*math.sin(math.pi*(.14+.8*t))**.5,.44+.20*t,sin(a)*(.05+.012*math.sin(t*22+a*.05))*math.sin(math.pi*(.14+.8*t))**.5),14,12);m.add(u,M);m.lathe('fiamma',[(0,.60),(.05,.64),(.058,.70),(.036,.80),(.012,.90),(0,.95)],10,M);return m
# ---------------------------------------------------------------- mercato e strada
def cassetta_(m,M,w=.72,h=.17,d=.40,ti='miele'):
    """cassetta aperta di listelli"""
    for s in(-1,1):
        for i in range(2):m.asse(w,.065,.012,M@T(0,.02+i*.080,s*(d/2-.006)),'trave',ti,'x',None,.002,.003);m.asse(.012,.065,d-.03,M@T(s*(w/2-.02),.02+i*.080,0),'trave',ti,'z',None,.002,.003)
        for x in(-1,1):m.trave((x*(w/2-.035),0,s*(d/2-.022)),(x*(w/2-.035),h+.015,s*(d/2-.022)),.028,.022,M,ti,(0,0,1),1,.003,.001)
    for i in range(4):m.asse(w-.02,.010,d/4-.012,M@T(0,.012,-d/2+d*(i+.5)/4),'trave',ti,'x',(.6,1,1),.001,.002)
def frutta(m,M,w,d,r,che,n=22,s=1.):
    for i in range(n):x,z=r.uniform(-w/2,w/2)*.9,r.uniform(-d/2,d/2)*.85;m.add(vero(che,220 if che!='food_pears_asian_01' else 260,['a','1','0'][2:3] if che=='food_pears_asian_01' else None,ca=r.random(),scala=s,err=.2) if che!='food_pears_asian_01' else vero('lemon',200,ca=r.random(),ti='verde' if False else '',scala=1.1*s,err=.2),M@T(x,(.035+.03*(i%3==0))*s,z,r.uniform(0,360),1,r.uniform(-50,50),r.uniform(-50,50)))
def banco_(m,w,l,strisce,merci):
    """bancarella: tavolo a cavalletti, pali, tenda a strisce che pende, ceste e casse piene. lato lungo su z, apertura verso +x"""
    r=m.r;h=.88
    for i in range(5):m.asse(w*.72/5-.004,.04,l-.25,T(-w*.36+w*.72*(i+.5)/5,h-.04,0),'trave','miele','z',None,.004,.006)
    for z in(-l/2+.45,l/2-.45):
        for x in(-w*.28,w*.28):m.trave((x*1.25,0,z),(x*.9,h-.04,z),.07,.06,None,'bruno',(0,0,1),1)
        m.trave((-w*.33,.32,z),(w*.33,.32,z),.045,.07,None,'bruno')
    P={}
    for x in(-w/2+.06,w/2-.06):
        for z in(-l/2+.07,l/2-.07):y=2.12 if x>0 else 2.55;m.trave((x,-.02,z),(x,y,z),.085,.085,None,'bruno',(0,0,1),3);P[x>0,z>0]=(x,y,z)
    for a in(False,True):m.trave(P[a,False],P[a,True],.07,.08,None,'bruno');m.trave(P[False,a],P[True,a],.06,.07,None,'bruno')
    nx,ny=18,12;G=[]
    for j in range(ny+1):
        t=j/ny;q=[]
        for i in range(nx+1):
            z=-l/2-.12+(l+.24)*i/nx;x=-w/2-.05+(w+.34)*min(1,t/.82);y=2.62-(.44)*min(1,t/.82)*(w+.34)/w-.10*math.sin(math.pi*min(1,t/.82))*(1-.5*abs(math.cos(math.pi*i/nx*2)))
            if t>.82:y-=(t-.82)*1.5+.018*math.sin(i*1.9);x+=.02*math.sin(i*2.3)
            q.append((x,y,z))
        G.append(q)
    telo(m,G,strisce,'lino',None,None,'strati2')
    k=len(merci);
    for i,c in enumerate(merci):
        z=-l/2+.42+(l-.84)*(i+.5)/k
        if c in('food_apple_01','lemon','food_pomegranate_01','yellow_onion','sweet_potato'):[(cassetta_(m,T(x_,h,z,90),.62,.16,.36),frutta(m,T(x_,h+.045,z,90),.56,.30,r,c,17,1.15),frutta(m,T(x_,h+.105,z,90),.44,.22,r,c,9,1.15)) for x_ in(-.18,.19)]
        elif c=='cesta':m.add(vero('wicker_basket_01',1500,scala=1.45),T(.0,h,z,90));frutta(m,T(0,h+.09,z),.36,.30,r,r.choice(['food_apple_01','lemon','yellow_onion']),14,1.1)
        elif c=='vasi':
            for q in range(5):m.add(vero(r.choice(['ceramic_vase_01','ceramic_vase_02','ceramic_vase_04','jug_01','antique_ceramic_vase_01']),900,scala=r.uniform(.7,1.)),T(r.uniform(-.25,.25),h,z+(q-2)*.17,r.uniform(0,360)))
        elif c=='pani':
            m.add(vero('wooden_cutting_board',500,scala=1.4),T(0,h,z,90))
            for q in range(7):m.add(vero('croissant',500,ca=r.random(),scala=1.7,err=.1),T(r.uniform(-.2,.2),h+.05+.05*(q>4),z+r.uniform(-.2,.2),r.uniform(0,360)))
        elif c=='pesci':
            cassetta_(m,T(.05,h,z,90),.78,.12,.62)
            for q in range(9):pesce_(m,T(.05+r.uniform(-.20,.20),h+.075+.020*(q//3),z+(q%3-1)*.20+r.uniform(-.03,.03),90+r.uniform(-16,16)+(180 if q%2 else 0),.85,0,r.uniform(80,100)))
        elif c=='stoffe':
            for q in range(5):m.tornio('velluto',r.choice(['rosso','blu','verde','viola','giallo']),[(.02,-.34),(.075,-.34),(.075,.34),(.02,.34)],14,T(-.22+.11*q,h+.075+(.10 if q%2 else 0),z,0,1,90))
        elif c=='pozioni':
            for q in range(9):bottiglia(m,T(-.25+.17*(q%4)+r.uniform(-.02,.02),h,z-.22+.2*(q//4)),r.randrange(4),1.,r.choice('vragpc'))
    m.colbox(w*.9,1.0,l*.9)
@og('banco1')
def f():m=nuovo('banco1');banco_(m,2.2,3.0,['rosso','vela'],['food_apple_01','cesta','lemon','yellow_onion']);m.add(vero('wicker_basket_02',1400,scala=1.5),T(.95,0,-1.1));m.add(vero('wooden_crate_02',1400,scala=.9),T(.9,0,.9,10));return m
@og('banco2')
def f():m=nuovo('banco2');banco_(m,1.5,2.9,['blu','vela'],['pani','vasi','cesta']);m.add(vero('wooden_barrels_01',1500,['barrel01'],scala=.75),T(.55,0,1.1));return m
@og('banco3')
def f():m=nuovo('banco3');banco_(m,1.8,3.0,['porto','vela'],['pesci','pesci','lemon']);m.add(vero('wooden_bucket_02',1400,scala=.8),T(.8,0,-1.0));return m
@og('banco4')
def f():m=nuovo('banco4');banco_(m,1.6,2.8,['viola','giallo'],['stoffe','pozioni','stoffe']);return m
@og('carretto')
def f():
    m=nuovo('carretto');w,l=1.10,1.75;y=.72
    for i in range(6):m.asse(w/6-.006,.035,l,T(-w/2+w*(i+.5)/6,y,-.35),'trave','miele','z')
    for s in(-1,1):
        for i in range(2):m.asse(.03,.17,l,T(s*(w/2+.012),y+.05+i*.185,-.35),'trave','miele','z')
        for z in(-1.15,-.35,.45):m.trave((s*(w/2+.035),y-.10,z),(s*(w/2+.05),y+.46,z),.05,.06,None,'bruno',(0,0,1),1)
        m.trave((s*.36,y-.07,-1.2),(s*.42,y-.10,1.65),.075,.09,None,'bruno',(0,1,0),4)
    for z in(-1.22,.52):
        for i in range(2 if z<0 else 1):m.asse(w,.17,.03,T(0,y+.05+i*.185,z),'trave','miele','x')
    m.trave((-.80,.60,-.42),(.80,.60,-.42),.09,.10,None,'bruno');[ruota(m,T(s*.74,.60,-.42),.60,12) for s in(-1,1)];m.trave((-.5,.62,1.60),(.5,.62,1.60),.05,.05,None,'bruno');m.trave((0,.02,.62),(0,.64,.52),.06,.06,None,'bruno',(0,0,1),1)
    sacco_(m,T(-.2,y+.03,-.9,20),.48,.62,.42,21);sacco_(m,T(.26,y+.03,-.75,60),.46,.58,.42,22);m.add(vero('wicker_basket_01',1600,scala=1.35),T(.1,y+.03,-.05,70));frutta(m,T(.1,y+.12,-.05),.3,.3,m.r,'sweet_potato',10,1.5);m.add(vero('wooden_barrels_01',1700,['barrel02'],scala=.62),T(-.28,y+.03,.12));m.colbox(1.5,1.0,1.9,T(0,0,-.35));return m
@og('gazebo')
def f():
    m=nuovo('gazebo');w,l=2.9,3.5
    for x in(-1,1):
        for z in(-1,1):m.blocco(.34,.22,.34,T(x*(w/2-.1),-.08,z*(l/2-.1)),'blocchi','calda',.03,.006,(1,.6,.5));m.trave((x*(w/2-.1),.12,z*(l/2-.1)),(x*(w/2-.1),2.35,z*(l/2-.1)),.15,.15,None,'bruno',(0,0,1),3);m.trave((x*(w/2-.1),1.75,z*(l/2-.1)),(x*(w/2-.62),2.30,z*(l/2-.1)),.09,.09,None,'bruno',(0,0,1),1);m.trave((x*(w/2-.1),1.75,z*(l/2-.1)),(x*(w/2-.1),2.30,z*(l/2-.62)),.09,.09,None,'bruno',(0,0,1),1);m.colbox(.2,2.3,.2,T(x*(w/2-.1),0,z*(l/2-.1)))
        m.trave((x*(w/2-.1),2.42,-l/2-.05),(x*(w/2-.1),2.42,l/2+.05),.16,.17,None,'bruno')
    for z in(-1,0,1):m.trave((-w/2-.05,2.46,z*(l/2-.1)),(w/2+.05,2.46,z*(l/2-.1)),.14,.16,None,'bruno');m.trave((0,2.5,z*(l/2-.1)),(0,3.85,z*(l/2-.1)),.12,.12,None,'bruno',(0,0,1),1)
    tetto(m,w-.1,-l/2+.1,l/2-.1,2.52,1.5,'scandole','',.35,.35,'bruno',None,'',None,False);return m
@og('pozzo')
def f():
    m=nuovo('pozzo');n=14
    for k in range(4):
        for i in range(n):a=(i+(k%2)*.5)*360/n;m.blocco(2*math.pi*.80/n-.012,.235,.26,T(.76*sin(a),k*.24-.05,.76*cos(a),a),'blocchi','calda' if m.r.random()<.7 else 'fredda',.028,.012,(1,.45+.15*k,.25+.2*k))
    for i in range(11):a=(i+.3)*360/11;m.blocco(2*math.pi*.80/11-.01,.10,.36,T(.76*sin(a),.91,.76*cos(a),a),'blocchi','calda',.03,.008,(1,.75,.6))
    m.tornio('blocchi','nero',[(.62,.95),(.62,-.8),(0,-.8)][::-1],20);m.raw('acquaFonte',*_disco(.62,.02))
    for s in(-1,1):m.trave((0,-.1,s*1.06),(0,2.35,s*1.02),.13,.13,None,'bruno',(1,0,0),3);m.trave((-.35,.0,s*1.06),(0,.75,s*1.05),.08,.08,None,'bruno',(0,0,1),1);m.trave((.35,.0,s*1.06),(0,.75,s*1.05),.08,.08,None,'bruno',(0,0,1),1)
    m.tornio('trave','miele',[(0,-1.2),(.085,-1.2),(.085,1.2),(0,1.2)],12,T(0,1.62,0,0,1,90));m.tubo('ferro','carbone',[(0,1.62,1.2),(0,1.62,1.32),(.26,1.62,1.32),(.26,1.62,1.5)],.018,7)
    for i in range(9):m.anello(T(0,1.62,-.16+i*.035),.10,.013,14,'lino','corda')
    m.tubo('lino','corda',[(.10,1.6,0),(.105,1.42,0),(.10,1.32,0)],.012,6);m.add(vero('wooden_bucket_01',1500,scala=.95),T(.10,.96,0));t=nuovo('t');tetto(t,1.5,-1.05,1.05,0,.72,'scandole','',.22,.25,'bruno',None,'',None,False);m.add(t,T(0,2.36,0));m.trave((-.72,2.34,1.03),(.72,2.34,1.03),.10,.10,None,'bruno');m.trave((-.72,2.34,-1.03),(.72,2.34,-1.03),.10,.10,None,'bruno');m.colcyl(.92,1.0,seg=10);return m
@og('tenda')
def f():
    m=nuovo('tenda');w,l,h=2.9,4.2,2.15;no=rumore_(9,5)
    for s in(-1,1):
        G=[]
        for j in range(13):
            t=j/12;q=[]
            for i in range(23):z=-l/2+l*i/22;c=math.sin(math.pi*t)*(.13+.05*math.sin(i*math.pi/5.5));q.append((s*(w/2*t**1.05-c*.55),h-(h-.02)*t-c*.55-.03*abs(math.sin(i*math.pi/11))*(1-t),z+.02*no((t*4,i*.3,s))))
            G.append(q)
        telo(m,G,'corda','lino',None,[[(1-.3*(j/12)**4,1-.6*(j/12)**5,1-.5*(j/12)**6,.5) for i in range(23)] for j in range(13)])
        for i in(0,4,8,11,14,18,22):z=-l/2+l*i/22;m.tubo('lino','corda',[(s*(w/2-.05),.10,z),(s*(w/2+.45),-.02,z*1.05)],.009,5);m.trave((s*(w/2+.42),-.12,z*1.05),(s*(w/2+.50),.14,z*1.05),.035,.03,None,'bruno',(0,0,1),1)
    G=[[(x*w/2*t*.97,h-(h-.03)*t,-l/2+.05+.04*no((x*2,t*3,1))) for x in np.linspace(-1,1,13)] for t in np.linspace(.02,1,11)];telo(m,G,'corda')
    for s in(-1,1):       # i lembi davanti, uno aperto
        G=[[(s*(w/2*t*.97*(1-u)+(.03+.30*(s>0)*t)*u),h-(h-.03)*t,l/2-.05+(.0 if s<0 else .55*t*u)+.03*math.sin(u*9+t*3)) for u in np.linspace(0,1 if s<0 else .8,8)] for t in np.linspace(.03,1,11)];telo(m,G,'corda')
    for z in(-l/2+.02,l/2-.02):m.trave((0,-.05,z),(0,h+.12,z),.07,.07,None,'bruno',(0,0,1),3)
    m.trave((0,h-.02,-l/2-.1),(0,h-.02,l/2+.1),.06,.06,None,'bruno',(0,1,0),4);G=[[(x*.42,.06+.02*no((x*4,z*3,2)),z*.95-.5) for x in np.linspace(-1,1,8)] for z in np.linspace(1,-1,14)];telo(m,G,'rosso','velluto',T(-.6,0,0));sacco_(m,T(.8,0,-1.5,30),.4,.5,.36,31);m.colbox(2.4,1.4,3.9);return m
@og('recinto')
def f():
    m=nuovo('recinto');r=m.r
    for x in(-1.08,0,1.08):m.tornio('trave','bruno' if x else 'miele',[(.055,-.35),(.062,.3),(.055,.95+r.uniform(-.05,.05)),(.03,1.02),(0,1.03)],9,T(x,0,0,r.uniform(0,90),1,r.uniform(-3,3),r.uniform(-3,3)),True,None,360,lambda y:(1,min(1,.4+max(0,y)),min(1,.25+max(0,y)*1.1)))
    for y in(.36,.74):m.trave((-1.14,y+r.uniform(-.03,.03),.06),(1.14,y+r.uniform(-.03,.03),.06),.045,.10,None,'miele',(0,1,0),5,.018,.012);[m.tubo('lino','corda',[(x+.065*cos(a),y+.05*sin(a),.03+.075*sin(a+60)) for a in range(0,361,40)],.010,5) for x in(-1.06,.02,1.06)]
    m.colbox(2.2*.94,.91*.98,.10);return m
@og('trespolo')
def f():
    m=nuovo('trespolo')
    for s in(-1,1):
        for q in(-1,1):m.trave((s*.92,-1,.52*q),(s*.08,3.2,.02*q),.15,.15,None,'bruno',(0,0,1),4,.02,.012)
        m.trave((s*.62,.55,-.36),(s*.62,.55,.36),.10,.10,None,'bruno')
    m.trave((-.62,.75,0),(.62,.75,0),.10,.10,None,'bruno');m.trave((-.45,3.12,0),(.45,3.12,0),.20,.20,None,'bruno');[m.anello(T(x,3.02,0,90),.13,.018,14,'lino','corda') for x in(-.12,-.06,.0,.06,.12)];m.tubo('ferro','carbone',[(0,3.05,0),(0,2.72,0)],.022,8);m.colcyl(.7,3);return m
# ---------------------------------------------------------------- pietra
def pietra_libera(m,f,st='liscia',ti='fredda',na=26,nh=26,amp=.05,seed=1,M=None,um=lambda y:1.,verso=None):
    no=rumore_(seed,7);n2=rumore_(seed+50,6)
    def g(a,t):x,y,z=f(a,t);k=no((x*2.2,y*1.6,z*2.2))*amp+abs(n2((x*7,y*5,z*7)))*amp*.35;q=math.hypot(x,z) or 1e-6;return (x*(1+k/q*min(1,q*4)),y+k*.3*(0<t<1),z*(1+k/q*min(1,q*4)))
    return forma(m,st,ti,g,na,nh,M,lambda p:(1,1,um(p[1])),verso)
def menhir_(m,h,seed,w=.60,d=.34):
    r=random.Random(seed);le=r.uniform(-.10,.10);pr=lambda t:np.interp(t,[0,.2,.5,.8,.93,1.],[1.05,1.,.93,.80,.55,.0]);sq=lambda a,p=.62:(math.copysign(abs(cos(a))**p,cos(a)),math.copysign(abs(sin(a))**p,sin(a)))
    pietra_libera(m,lambda a,t:(sq(a)[0]*w*pr(t)+le*t*h*.4,-.85+(h+.85)*t+(.16*math.sin(rad(a)*1.+seed) if .8<t<1 else 0),sq(a)[1]*d*pr(t)),'arenaria','fredda',30,30,.055,seed,None,lambda y:min(1,max(.05,.15+y*.55)) if y<1.6 else max(.35,1-(y-h*.72)*.9) if y>h*.72 else 1)
    R_=T(0,h*.52,0);
    for k,(x,y) in enumerate(((0,.42),(0,0),(0,-.42))):       # rune scolpite: tacche scure
        q=random.Random(seed*7+k)
        for i in range(4):a=(q.uniform(-.13,.13),y+q.uniform(-.16,.16));b=(a[0]+q.uniform(-.14,.14),a[1]+q.uniform(-.17,.17));m.trave((a[0]+le*h*.2,a[1],d*.97),(b[0]+le*h*.2,b[1],d*.97),.022,.05,R_,'carbone',(0,0,1),1,.004,0,'liscia')
    m.colcyl(.55,h,T(s=(1,1,.7)),8)
@og('menhir')
def f():m=nuovo('menhir');menhir_(m,2.6,3);return m
@og('menhir2')
def f():m=nuovo('menhir2');menhir_(m,3.8,8,.64,.36);return m
@og('altare')
def f():
    m=nuovo('altare');n=8
    for k,(R,y,h) in enumerate(((1.5,0,.25),(1.25,.25,.25))):
        for i in range(n*2):a=(i+.5)*180/n;m.blocco(2*R*math.tan(rad(90/n))*.985,h-.01 if k else h+.7,.42,T((R-.21)*sin(a),y if k else -.7,(R-.21)*cos(a),a),'blocchi','calda',.028,.007,(1,.55+.2*k,.45+.2*k))
        m.tornio('lastre','',[(R-.36,y+h-.006),(0,y+h-.006)],16)
    m.tornio('liscia','calda',[(.60,.48),(.60,.56),(.50,.62),(.42,.72),(.38,.90),(.42,1.05),(.55,1.14),(.64,1.18)],8,None,False);m.tornio('blocchi','calda',[(0,1.17),(.70,1.17),(.74,1.20),(.74,1.33),(.70,1.36),(0,1.36)],8,None,False)
    for i in range(8):a=i*45+22.5;m.blocco(.14,.34,.05,T(.40*sin(a),.68,.40*cos(a),a),'liscia','calda',.02,.004,None,False)
    m.colcyl(1.5,.25);m.colcyl(1.25,.5);m.colcyl(.6,1.38);return m
def fusto(m,h,r0=.60,r1=.52,rotta=0.,seed=1,ti='calda'):
    """colonna scanalata con base e capitello; rotta>0: spezzata, col bordo irregolare"""
    q=random.Random(seed);m.blocco(1.72,.30,1.72,T(0,-.06,0),'blocchi',ti,.04,.010,(1,.5,.35));m.tornio('liscia',ti,[(.82,.23),(.86,.30),(.82,.38),(.70,.41),(.68,.45),(.74,.50),(.70,.57),(r0+.03,.60),(r0,.68)],36,None,True,None,360,lambda y:(1,.7,.55+.5*y));N=20;no=rumore_(seed,5);top=h-.78 if not rotta else h
    def g(a,t):
        rr=(r0+(r1-r0)*t)*(1-.055*abs(math.sin(rad(a)*N/2))**.6);y=.66+(top-.66)*t
        if rotta and t>.90:y+=(t-.90)*10*(rotta*no((cos(a)*2.,1,sin(a)*2.))-.05)
        return (rr*cos(a),y,rr*sin(a))
    forma(m,'liscia',ti,g,80,10,None,lambda p:(1,1,min(1,.55+p[1]*.3)))
    if rotta:pietra_libera(m,lambda a,t:(cos(a)*r1*.97*(1-t),h+rotta*no((cos(a)*2,1,sin(a)*2))*(1-t)*1.0-.05-.06*t,sin(a)*r1*.97*(1-t)),'arenaria',ti,40,6,.03,seed+3,None,lambda y:.5,(0,1,0))
    else:m.tornio('liscia',ti,[(r1,top-.04),(r1+.06,top),(r1+.02,top+.05),(r1+.05,top+.12),(.72,top+.38),(.78,top+.46)],36);[m.blocco(.20,.30,.12,T((r1+.12)*sin(a),top+.12,(r1+.12)*cos(a),a,1,20),'liscia',ti,.05,.004,None,False) for a in range(0,360,45)];m.blocco(1.70,.30,1.70,T(0,top+.46,0),'blocchi',ti,.045,.008,(1,.8,.7))
@og('colonna')
def f():m=nuovo('colonna');fusto(m,5.0);m.colbox(1.5,4.9,1.5);return m
@og('colonna_r')
def f():m=nuovo('colonna_r');fusto(m,2.55,rotta=.28,seed=5);m.colbox(1.5,2.6,1.5);return m
@og('colonna_t')
def f():
    m=nuovo('colonna_t');no=rumore_(8,5);N=20;t=nuovo('t')
    forma(t,'liscia','calda',lambda a,q:((.56-.04*q)*(1-.055*abs(math.sin(rad(a)*N/2))**.6)*cos(a),-1.15+2.3*q+(.12*no((cos(a)*2,q,sin(a)*2)) if q in(0,1) else 0),(.56-.04*q)*(1-.055*abs(math.sin(rad(a)*N/2))**.6)*sin(a)),80,8)
    for s in(-1,1):pietra_libera(t,lambda a,q,s=s:(cos(a)*(.55 if s<0 else .51)*(1-q),s*1.15+.12*no((cos(a)*2,0 if s<0 else 1,sin(a)*2))*(1-q)-s*.04*q,sin(a)*(.55 if s<0 else .51)*(1-q)),'arenaria','calda',40,5,.03,12,None,lambda y:1.,(0,s,0))
    m.add(t,T(0,.50,0,0,1,90,0));[m.blocco(q.uniform(.2,.45),q.uniform(.15,.3),q.uniform(.2,.4),T(q.uniform(-.8,.8),-.04,q.uniform(-1.3,1.3),q.uniform(0,90),1,q.uniform(-14,14)),'blocchi','calda',.05,.03,(1,.5,.3)) for q in [random.Random(i) for i in range(5)]];m.colbox(1.1,1.0,2.4);return m
@og('arco')
def f():
    m=nuovo('arco')
    for s in(-1,1):
        y=0;k=0
        while y<2.45:h=m.r.uniform(.34,.46);h=min(h,2.5-y);m.blocco(.92+(.10 if k%2 else 0),h-.012,1.0,T(s*1.72,y,0),'blocchi','calda',.035,.012,(1,min(1,.4+y*.5),min(1,.2+y*.45)));y+=h;k+=1
        m.blocco(1.18,.18,1.16,T(s*1.72,2.5,0),'blocchi','calda',.04,.008,(1,.8,.6));m.colbox(1.0,2.7,1.0,T(s*1.72,0,0))
    ghiera(m,1.28,2.68,0,13,.50,.96,.3,None,'blocchi','calda',4,176);m.blocco(.50,.74,1.10,T(0,3.86,0),'blocchi','calda',.05,.008)
    for s in(-1,1):m.blocco(.62,.42,.94,T(s*1.86,2.68,0,s*3),'blocchi','calda',.05,.016,(1,.7,.35));m.blocco(.42,.34,.90,T(s*1.72,3.10,0,-s*4),'blocchi','calda',.05,.016,(1,.7,.3))
    return m
@og('piedistallo')
def f():m=nuovo('piedistallo');m.blocco(.86,.14,.86,None,'blocchi','calda',.03,.004,(1,.7,.6));m.blocco(.72,.08,.72,T(0,.14,0),'blocchi','calda',.03,.003);m.blocco(.60,.68,.60,T(0,.22,0),'blocchi','calda',.02,.003);m.blocco(.70,.07,.70,T(0,.90,0),'blocchi','calda',.025,.003);m.blocco(.82,.16,.82,T(0,.97,0),'blocchi','calda',.035,.003,(1,.9,.8));colbox_(m,.87,1.13,.87);return m
@og('piedistallo2')
def f():m=nuovo('piedistallo2');m.tornio('liscia','calda',[(0,0),(.44,0),(.44,.10),(.40,.13),(.42,.17),(.36,.21),(.27,.26),(.24,.36),(.24,.68),(.27,.76),(.36,.80),(.42,.84),(.40,.87),(.44,.90),(.44,.99),(0,1.0)],32);colbox_(m,.8,1.0,.8);return m
@og('statua')
def f():m=nuovo('statua');m.blocco(1.7,.30,1.7,T(0,-.05,0),'blocchi','calda',.04,.006,(1,.6,.4));m.blocco(1.45,.55,1.45,T(0,.25,0),'blocchi','calda',.04,.005,(1,.8,.6));m.blocco(1.62,.14,1.62,T(0,.80,0),'blocchi','calda',.05,.004,(1,.8,.5));m.add(vero('gothic_statue',14000,scala=1.45),T(0,.93,.0));m.colbox(1.6,2.6,1.6);return m
@og('cavallo_st')
def f():m=nuovo('cavallo_st');m.blocco(2.1,.32,3.3,T(0,-.04,0),'blocchi','calda',.05,.006,(1,.6,.4));m.blocco(1.8,1.0,3.0,T(0,.28,0),'blocchi','calda',.04,.005,(1,.85,.7));m.blocco(2.0,.18,3.2,T(0,1.28,0),'blocchi','calda',.06,.004,(1,.8,.5));m.add(vero('horse_statue_01',9000,scala=17.,ti='grigio',pulito=.45,secco=.55),T(0,1.44,0,90));m.colbox(2.0,4.6,3.0);return m
@og('portale')
def f():
    m=nuovo('portale')
    for i in range(3):m.blocco(4.4-.35*i,.17,1.9-.35*i,T(0,.16*i-.08,0),'blocchi','calda',.03,.008,(1,.6,.4))
    for s in(-1,1):
        x=s*1.55;m.blocco(.92,.32,1.0,T(x,.38,0),'blocchi','calda',.05,.006,(1,.7,.5))
        for dx,dz,rr in((0,.24,.15),(0,-.24,.15),(.24,0,.15),(-.24,0,.15),(0,0,.27)):m.tornio('liscia','calda',[(rr+.05,.70),(rr+.05,.76),(rr,.82),(rr,2.55),(rr+.03,2.60),(rr+.09,2.78)],18,T(x+dx,0,dz))
        m.blocco(1.0,.24,1.04,T(x,2.76,0),'blocchi','calda',.05,.005);m.colbox(1.0,3.0,1.0,T(x,0,0))
        # arco acuto: due archi di cerchio che si incontrano
        cx=-s*.62;R0=2.17-.0;n=8
        for i in range(n):
            a0=0;a1=math.degrees(math.acos(.62/R0));an=a0+(a1-a0)*(i+.5)/n;q=rad(a1)*(R0+.22)/n;px,py=cx+s*cos(an)*R0,3.0+sin(an)*R0;m.blocco(q*.98,.44,.80,T(px,py,0,0,1,0,(an-90) if s>0 else (90-an)),'blocchi','calda',.035,.006);m.blocco(q*.98,.15,.96,T(cx+s*cos(an)*(R0+.44),3.0+sin(an)*(R0+.44),0,0,1,0,(an-90) if s>0 else (90-an)),'blocchi','calda',.04,.004,(1,.8,.6))
    m.blocco(.42,.66,1.0,T(0,4.92,0),'blocchi','calda',.05,.006)
    for i in range(9):a=i*20+10;m.trave((1.32*cos(a),3.05+1.5*sin(a),.42),(1.42*cos(a),3.05+1.62*sin(a),.42),.03,.03,None,'azzurro',(0,0,1),1,.004,0,'liscia') if False else None
    return m
@og('blocco')
def f():
    m=nuovo('blocco')
    for i in(0,1):
        for j in(0,1):m.blocco(.496,.455,.992 if False else .496,T(-.25+.5*i,.0+.0,-.25+.5*j),'blocchi','calda',.03,.004,(1,.8,.7));m.blocco(.496,.455,.496,T(-.25+.5*i,.53,-.25+.5*j),'blocchi','calda',.03,.004,(1,.9,.8))
    m.blocco(1.03,.085,1.03,T(0,.452,0),'ferro','oro',.012,0,libera=False);return m
# ---------------------------------------------------------------- stoffe
def drappo(m,w,h,ti,bordo='oro',punta=True,emblema=True,M=None,st='velluto'):
    M=np.eye(4) if M is None else M;nx,ny=16,24;no=rumore_(int(w*100),4);G=[]
    fz=lambda x,t:.030*math.sin(x*5.2+.6)*(.25+t)+.018*math.sin(x*11+2)*t+.012*no((x*2,t*3,0));yb=lambda x:h*(1-(.16*(1-abs(x)) if False else .0))
    for j in range(ny+1):
        t=j/ny;G.append([(x*w/2,-(h-(.22*h*abs(x) if punta else 0))*t,fz(x,t)) for x in np.linspace(-1,1,nx+1)])
    telo(m,G,ti,st,M)
    for x0,x1 in((-1,-.93),(.93,1)):telo(m,[[(x*w/2,-(h-(.22*h*abs(x) if punta else 0))*t,fz(x,t)+.006) for x in(x0,(x0+x1)/2,x1)] for t in np.linspace(0,1,ny+1)],bordo,'jacquard',M)
    B=[[(x*w/2,-(h-(.22*h*abs(x) if punta else 0))*t,fz(x,t)+.007) for x in np.linspace(-1,1,nx+1)] for t in(.955,.98,1.)];telo(m,B,bordo,'jacquard',M)
    if emblema:       # una marea stilizzata: onda e stella ricamate
        for k in range(3):
            P=[(x*w*.30,-h*(.50+.055*k)+.045*h*math.sin(x*7+k*.9),fz(x*.6,.5+.05*k)+.010) for x in np.linspace(-1,1,26)];telo(m,[[(p[0],p[1]+.016*h,p[2]) for p in P],[(p[0],p[1]-.012*h,p[2]) for p in P]],bordo,'jacquard',M)
        for k in range(8):
            a=k*45;l=.10*h if k%2==0 else .055*h;c=(0,-h*.32);p=[(c[0]+l*sin(a),c[1]+l*cos(a)),(c[0]+.018*h*sin(a+60),c[1]+.018*h*cos(a+60)),c,(c[0]+.018*h*sin(a-60),c[1]+.018*h*cos(a-60))];m.raw('strati2',[(x,y,fz(x/(w/2),.32)+.012) for x,y in p],[(0,0,1)]*4,[(x,-y) for x,y in p],[0,2,1,0,3,2],M,A3([(1,1,1,.6)]*4),None,(ST['jacquard'],TI[bordo]))
@og('stendardo')
def f():
    m=nuovo('stendardo');m.tornio('trave','bruno',[(0,-.98),(.032,-.98),(.032,.98),(0,.98)],10,T(0,3.18,0,0,1,0,90));[m.tornio('ferro','oro',[(0,0),(.05,.02),(.06,.06),(.03,.10),(0,.14)],12,T(s*.98,3.18,0,0,1,0,-s*90)) for s in(-1,1)]
    m.tornio('trave','bruno',[(.05,0),(.045,.2),(.040,3.3),(0,3.3)],10,T(0,0,-.08));m.tornio('ferro','oro',[(.04,3.28),(.07,3.33),(.03,3.38),(.05,3.42),(0,3.55)],12,T(0,0,-.08));m.blocco(.62,.10,.62,T(0,0,-.08),'blocchi','calda',.03);m.tornio('ferro','carbone',[(.10,.1),(.06,.2),(.05,.3)],12,T(0,0,-.08));drappo(m,1.62,2.55,'bordo',M=T(0,3.15,.035));return m
@og('stendardo_m')
def f():
    m=nuovo('stendardo_m');m.tornio('trave','bruno',[(0,-.80),(.028,-.80),(.028,.80),(0,.80)],10,T(0,2.86,.18,0,1,0,90))
    for s in(-1,1):m.tubo('ferro','carbone',[(s*.55,2.72,-.10),(s*.55,2.80,.05),(s*.55,2.83,.18)],.014,6);m.tornio('ferro','oro',[(0,0),(.045,.02),(.05,.05),(0,.11)],12,T(s*.80,2.86,.18,0,1,0,-s*90))
    drappo(m,1.42,2.45,'blu',M=T(0,2.84,.21));return m
@og('tappeto')
def f():
    m=nuovo('tappeto');w,l=1.55,3.7;no=rumore_(6,5);z_=lambda x,z:.016+.006*no((x*2,0,z*1.4))+.010*max(0,math.sin(z*2.1+x))**8
    g=lambda x0,x1,z0,z1,nx,nz,e:[[(x,z_(x,z)+e,z) for x in np.linspace(x0,x1,nx)] for z in np.linspace(z0,z1,nz)]
    telo(m,g(-w/2,w/2,-l/2,l/2,8,26,0),'bordo','velluto');telo(m,g(-w/2+.10,w/2-.10,-l/2+.12,l/2-.12,8,26,.0025),'giallo','jacquard');telo(m,g(-w/2+.20,w/2-.20,-l/2+.24,l/2-.24,8,26,.005),'rosso','jacquard')
    for k in range(5):
        z=-l/2+.62+k*(l-1.24)/4;p=[(0,z-.26),(.34,z),(0,z+.26),(-.34,z)];q=[(0,z-.16),(.20,z),(0,z+.16),(-.20,z)]
        for pp,ti,e in((p,'giallo',.0085),(q,'notte',.0105)):m.raw('strati2',[(x,z_(x,zz)+e,zz) for x,zz in pp],[(0,1,0)]*4,pp,[0,2,1,0,3,2],None,A3([(1,1,1,.5)]*4),None,(ST['jacquard'],TI[ti]))
    for s in(-1,1):
        for i in range(46):x=-w/2+w*(i+.5)/46;m.raw('strati2',[(x-.008,.014,s*l/2),(x+.008,.014,s*l/2),(x+m.r.uniform(-.01,.01),.003,s*(l/2+m.r.uniform(.07,.11)))],[(0,1,0)]*3,[(0,0),(.016,0),(.008,.1)],[0,1,2] if s>0 else [0,2,1],None,A3([(1,1,1,m.r.random())]*3),None,(ST['lino'],TI['crema']))
    return m
# ---------------------------------------------------------------- cose piccole
def pesce_(m,M,s=1.,ti='pesce'):
    L_=.52*s;f=lambda t:np.interp(t,[0,.06,.2,.42,.65,.85,1.],[.02,.35,.80,1.,.72,.30,.16])
    def g(a,t):r=f(t);return (cos(a)*.040*s*r,sin(a)*(.075 if sin(a)>0 else .085)*s*r,L_*(.5-t))
    forma(m,'ferro',ti,g,18,16,M,lambda p:(1 if p[1]<.0 else max(.35,1-p[1]*14/s),1,1))
    for G in([[(0,.0+.005*s*k,-L_*.47-.0),(0,(.10-.07*k)*s,-L_*(.60+.06*k))] for k in(0,1)],[[(0,0,-L_*.47),(0,(-.10+.07*k)*s,-L_*(.60+.06*k))] for k in(0,1)],[[(0,.065*s,L_*.12),(0,.065*s,-L_*.18)],[(0,.115*s,L_*.02),(0,.085*s,-L_*.20)]],[[(.03*s,-.02*s,L_*.20),(.03*s,-.03*s,L_*.12)],[(.075*s,-.07*s,L_*.06),(.07*s,-.07*s,L_*.02)]],[[(-.03*s,-.02*s,L_*.20),(-.03*s,-.03*s,L_*.12)],[(-.075*s,-.07*s,L_*.06),(-.07*s,-.07*s,L_*.02)]]):telo(m,G,ti,'ferro',M)
    for x in(-1,1):m.tornio('ferro','bianco',[(0,.004*s),(.008*s,.003*s),(.011*s,0)],10,M@T(x*.026*s,.018*s,L_*.40,0,1,0,-x*82));m.tornio('ferro','carbone',[(0,.006*s),(.005*s,.005*s),(.006*s,.002*s)],8,M@T(x*.027*s,.018*s,L_*.40,0,1,0,-x*82))
@og('pesce')
def f():
    m=nuovo('pesce');cassetta_(m,T(),.46,.14,.66);r=random.Random(3)
    for i in range(5):pesce_(m,T(r.uniform(-.10,.10),.06+.030*i,r.uniform(-.04,.04),r.uniform(-14,14)+(180 if i%2 else 0),1.0,0,82+r.uniform(-8,8)))
    return m
@og('mela')
def f():m=nuovo('mela');m.add(vero('food_apple_01',900,scala=1.2));return m
@og('zucca')
def f():
    m=nuovo('zucca');N=9;no=rumore_(4,5)
    def g(a,t):
        b=math.pi*t;r=.265*math.sin(b)**.80*(1-.17*(1-abs(math.sin(rad(a)*N/2))**.7));y=.225-.215*math.cos(b)*(1 if t>.5 else .95);y-=.055*math.exp(-((t-1)/.09)**2)-.03*math.exp(-(t/.09)**2);return (cos(a)*r*(1+.05*no((cos(a),t,sin(a)))),y,sin(a)*r*(1+.05*no((cos(a),t,sin(a)))))
    forma(m,'cuoio','zucca',g,72,22,None,lambda p:(.55+.45*min(1,math.hypot(p[0],p[2])/.16) if p[1]>.3 else .6+.4*min(1,p[1]/.12),1,1));m.tubo('trave','muschio',[(0,.36,0),(.005,.42,.0),(.03,.47,.01),(.075,.50,.02)],.030,8,None,.020);return m
@og('cavolo')
def f():
    m=nuovo('cavolo');no=rumore_(2,5);r=random.Random(2);forma(m,'lino','foglia',lambda a,t:(cos(a)*.105*math.sin(math.pi*t)**.8,.14+.11-.11*math.cos(math.pi*t)-.11,sin(a)*.105*math.sin(math.pi*t)**.8),16,10,mat='strati2')
    for k in range(13):
        a0=k*137.5;ap=18+k*3.6;R=.115+.0045*k;G=[]
        for j in range(8):
            t=j/7;el=-62+(105-ap*.9)*t;q=[]
            for i in range(9):
                b=(i-4)/4*(34+34*math.sin(math.pi*min(1,t*.8+.12)));o=.016*t*math.sin(i*2.2+k)+(.045*max(0,t-.6)*(1+k/13)*2.2);rr=R+o+.004*math.cos(i*math.pi/2);q.append((rr*cos(el)*cos(a0+b),.13+rr*sin(el)*1.0,rr*cos(el)*sin(a0+b)))
            G.append(q)
        telo(m,G,'foglia','lino',None,[[(.55+.45*j/7,1,1,.35+.05*k) for i in range(9)] for j in range(8)])
    return m
@og('vaso')
def f():m=nuovo('vaso');m.add(vero('antique_ceramic_vase_01',3000,scala=1.25));m.colbox(.3,.5,.3);return m
@og('vaso2')
def f():m=nuovo('vaso2');m.add(vero('ceramic_pot',2600,scala=1.05));m.colbox(.6,.38,.5);return m
@og('calderone')
def f():
    m=nuovo('calderone');no=rumore_(3,5);t=Muratore('c',3);t.tornio('ferro','carbone',[(0,.18),(.16,.185),(.34,.24),(.48,.38),(.535,.56),(.52,.72),(.465,.83),(.45,.87),(.50,.90),(.515,.93),(.50,.955),(.46,.95),(.43,.88),(.47,.72),(.48,.56),(.42,.36),(0,.26)],36)
    m.add(t);
    for k in range(3):a=k*120+30;m.tubo('ferro','carbone',[(.30*cos(a),.26,.30*sin(a)),(.40*cos(a),.12,.40*sin(a)),(.44*cos(a),0,.44*sin(a))],.034,8,None,.024)
    for s in(-1,1):m.anello(T(s*.535,.74,0,90,1,0,0),.075,.013,16);m.blocco(.06,.08,.05,T(s*.52,.78,0,90),'ferro','carbone',.012,0,None,False)
    m.lathe('Soup',[(.455,.80),(.30,.812),(0,.80)],24);m.colors['Soup']=[.16,.42,.10,1];r=random.Random(5)
    for i in range(9):a=r.uniform(0,360);q=r.uniform(.05,.38);s=r.uniform(.02,.05);m.lathe('Soup',[(s,0),(s*.8,s*.45),(s*.4,s*.7),(0,s*.78)],10,T(q*cos(a),.80,q*sin(a)))
    m.tubo('trave','miele',[(.10,.60,.05),(.32,1.02,.16),(.52,1.40,.26)],.018,8);m.colcyl(.52,.95);return m
@og('campana')
def f():
    m=nuovo('campana');m.tornio('ferro','bronzo',[(.435,0),(.465,.0),(.47,.03),(.445,.09),(.415,.12),(.425,.14),(.40,.17),(.345,.32),(.315,.50),(.305,.62),(.315,.64),(.30,.67),(.285,.74),(.24,.82),(.15,.865),(.07,.88),(.05,.90),(0,.90)],48);m.tornio('ferro','bronzo',[(0,.80),(.22,.76),(.27,.62),(.31,.32),(.38,.13),(.435,0)],40)
    for a in range(0,360,45):m.blocco(.05,.06,.012,T(.352*sin(a),.40,.352*cos(a),a,1,-7),'ferro','bronzo',.01,0,None,False)
    m.anello(T(0,.965,0),.075,.026,16,'ferro','bronzo');m.anello(T(0,.965,0,90),.075,.022,16,'ferro','bronzo');m.tubo('ferro','carbone',[(0,.80,0),(0,.10,0)],.018,8);forma(m,'ferro','carbone',lambda a,t:(cos(a)*.065*math.sin(math.pi*t),.0+.13*t,sin(a)*.065*math.sin(math.pi*t)),14,8);return m
@og('leggio')
def f():
    m=nuovo('leggio');m.blocco(.50,.07,.50,None,'trave','bruno',.02,0,None,False);m.blocco(.36,.06,.36,T(0,.07,0),'trave','bruno',.02,0,None,False);m.tornio('trave','bruno',[(.10,.13),(.085,.17),(.055,.20),(.045,.30),(.06,.42),(.075,.50),(.06,.58),(.045,.66),(.05,.86),(.075,.92),(.09,.97)],18);Q=T(0,1.02,0,0,1,24)
    m.asse(.62,.035,.46,Q,'trave','miele','x',None,.001,.008);m.asse(.62,.05,.035,Q@T(0,.03,.215),'trave','bruno','x');m.trave((-.18,.94,.02),(.18,.94,.02),.10,.08,None,'bruno');m.colcyl(.3,1.1);return m
def libro_chiuso(m,M,w=.20,h=.28,s=.045,ti='bruno',oro=True):
    """steso, copertina in su, dorso a -x"""
    m.blocco(w,.006,h,M,'cuoio',ti,.002,0,None,False);m.blocco(w,.006,h,M@T(0,s-.006,0),'cuoio',ti,.002,0,None,False);m.blocco(w-.012,s-.012,h-.014,M@T(.0,.006,0),'lino','crema',.002,0,None,False);G=[[(-w/2-.008*sin(180*j/8)+.001,s*j/8,z) for z in np.linspace(h/2,-h/2,8)] for j in range(9)];telo(m,G,ti,'cuoio',M)
    for z in np.linspace(-h*.36,h*.36,4):m.tubo('cuoio',ti,[(-w/2-.010*sin(180*j/6),s*j/6,z) for j in range(7)],.0035,5,M)
    if oro:
        for x in(-1,1):
            for z in(-1,1):m.v('ferro',[(x*w/2,s+.001,z*h/2),(x*(w/2-.035),s+.001,z*h/2),(x*w/2,s+.001,z*(h/2-.035))],[(0,1,0)]*3,[(0,0),(.03,0),(0,.03)],[0,1,2] if x*z<0 else [0,2,1],M,None,'oro')
@og('libro')
def f():m=nuovo('libro');m.add(vero('book_encyclopedia_set_01',700,['book01'],scala=1.3,ti='rosso'),T(0,0,0,90)@T(0,0,0,-90));return m
@og('libro_ap')
def f():
    m=nuovo('libro_ap');w,h=.20,.28
    for s in(-1,1):
        m.blocco(w,.006,h,T(s*w/2,0,0,0,1,0,s*2),'cuoio','bruno',.002,0,None,False);y=lambda x:.010+.030*math.sin(math.pi*min(1,(x+.015)/w)**.55)*(1-(x/w)**3)+.004*(1-x/w)
        G=[[(s*x*(w-.008),y(x*w),z) for x in np.linspace(0,1,12)][::s] for z in np.linspace(-h/2+.006,h/2-.006,6)];telo(m,G,'crema');P=[(s*(w-.008),.004,-h/2+.006),(s*(w-.008),.004,h/2-.006),(s*(w-.008),y(w),h/2-.006),(s*(w-.008),y(w),-h/2+.006)];m.faccia('lino',*(P if s<0 else P[::-1]),None,'crema',None,None,False,True)
        r=random.Random(s+3)
        for k in range(13):
            z=-h/2+.03+k*.0175;x0=.02;l=r.uniform(.09,.15) if k%5 else .07
            if k==0:l=.10
            for i in range(5):a,b=x0+l*i/5,x0+l*(i+1)/5-(.006 if r.random()<.6 else 0);m.raw('nero',[(s*a,y(a)+.0008,z),(s*b,y(b)+.0008,z),(s*b,y(b)+.0008,z+(.0032 if k else .007)),(s*a,y(a)+.0008,z+(.0032 if k else .007))],[(0,1,0)]*4,[(0,0)]*4,[0,2,1,0,3,2] if s>0 else [0,1,2,0,2,3])
    m.colors['nero']=[.05,.035,.03,1];telo(m,[[(.004,.046,-h/2+.02),(.016,.046,-h/2+.02)],[(.004,.046,0),(.016,.046,0)],[(.010,.030,h/2+.02),(.022,.030,h/2+.02)],[(.012,.006,h/2+.05),(.026,.006,h/2+.05)]],'rosso','velluto');return m
@og('diario')
def f():
    m=nuovo('diario');libro_chiuso(m,T(),.20,.28,.052,'tabacco');m.trave((-.10,.054,.085),(.10,.054,.085),.022,.006,None,'bruno',(0,1,0),1,.002,0,'cuoio');m.trave((-.10,.054,-.085),(.10,.054,-.085),.022,.006,None,'bruno',(0,1,0),1,.002,0,'cuoio');m.blocco(.012,.050,.03,T(.106,.0,.085),'ferro','oro',.003,0,None,False);m.blocco(.012,.050,.03,T(.106,.0,-.085),'ferro','oro',.003,0,None,False)
    m.tornio('ferro','oro',[(.044,.0525),(.044,.057),(.036,.059),(.032,.0565)],28);m.lathe('gemma',[(.030,.0555),(.022,.064),(.010,.068),(0,.0685)],9);[m.tornio('ferro','oro',[(.005,.0525),(.004,.0565),(0,.0575)],8,T(.060*sin(a),0,.060*cos(a))) for a in range(0,360,45)];return m
@og('pergamena')
def f():m=nuovo('pergamena');G=[[(x,.026+(.024-.0022*k/6)*sin(k*30),(.024-.0022*k/6)*cos(k*30)) for x in np.linspace(-.165,.165,8)] for k in range(30)];telo(m,G,'crema');m.tornio('velluto','rosso',[(.0255,-.018),(.0268,-.018),(.0268,.018),(.0255,.018)],16,T(0,.026,0,0,1,0,90));m.lathe('stendA',[(0,.006),(.012,.005),(.014,0)],12,T(0,.052,0));m.colors['stendA']=[.45,.03,.03,1];return m
@og('chiave')
def f():
    m=nuovo('chiave');m.anello(T(0,.018,-.125,90,1,0,0)@T(0,0,0,0,1,0,0),.040,.0085,20,'ferro','bronzo') if False else m.tubo('ferro','bronzo',[(.042*sin(a),.018,-.125+.042*cos(a)) for a in range(0,361,20)],.0085,8)
    m.tornio('ferro','bronzo',[(.010,-.085),(.015,-.075),(.010,-.062),(.0085,-.05),(.0085,.15),(.011,.155),(0,.165)],12,T(0,.018,0,0,1,90));m.blocco(.050,.011,.018,T(.030,.0125,.135),'ferro','bronzo',.002,0,None,False);m.blocco(.038,.011,.014,T(.024,.0125,.108),'ferro','bronzo',.002,0,None,False);return m
@og('corona')
def f():
    m=nuovo('corona');R=.195;m.tornio('ferro','oro',[(R-.012,.0),(R+.006,.0),(R+.010,.012),(R+.004,.022),(R+.004,.066),(R+.010,.076),(R+.004,.088),(R-.012,.088),(R-.012,.0)],48)
    for k in range(8):
        a=k*45;M=T(R*sin(a),.085,R*cos(a),a);h=.14 if k%2==0 else .09;P=[(-.052,0,0),(.052,0,0),(.020,h*.55,.010),(.032,h*.74,.012),(0,h,.016),(-.032,h*.74,.012),(-.020,h*.55,.010)];[m.v('ferro',P,[(0,0,s)]*7,[(p[0],-p[1]) for p in P],[q for i in range(1,6) for q in((0,i,i+1) if s>0 else (0,i+1,i))],M@T(0,0,s*.003),None,'oro') for s in(-1,1)]
        m.tornio('ferro','oro',[(0,0),(.011,.004),(.013,.013),(.008,.022),(0,.025)],10,M@T(0,h-.004,.014));m.lathe('vetroR' if k%2 else 'vetroA',[(.015,.004),(.011,.012),(0,.015)],8,T((R+.004)*sin(a),.044,(R+.004)*cos(a),a,1,90))
    m.colors['vetroR']=[.55,.02,.04,1];m.colors['vetroA']=[.05,.12,.6,1];return m
@og('sigillo')
def f():m=nuovo('sigillo');m.tornio('ferro','oro',[(0,-.02),(.16,-.02),(.18,0),(.172,.014),(.150,.020),(.142,.012),(.118,.012),(.112,.018),(.085,.018),(.08,.010),(0,.010)],48);[m.blocco(.016,.010,.034,T(.130*sin(a),.010,.130*cos(a),a),'ferro','bronzo',.003,0,None,False) for a in range(0,360,30)];m.lathe('gemma',[(.075,.012),(.062,.030),(.030,.042),(0,.044)],10);return m
@og('moneta')
def f():m=nuovo('moneta');m.tornio('ferro','oro',[(0,-.022),(.12,-.022),(.128,-.032),(.145,-.032),(.150,-.02),(.150,.02),(.145,.032),(.128,.032),(.12,.022),(0,.022)],40,T(0,.15,0,0,1,90));[m.blocco(.022,.012,.07 if k%2 else .045,T(0,.15,0,0,1,90)@T(.055*sin(k*45),.020 if s>0 else -.032,.055*cos(k*45),k*45),'ferro','oro',.004,0,None,False) for k in range(8) for s in(-1,1)];return m
@og('stella')
def f():
    m=nuovo('stella')
    for s in(-1,1):
        P=[(0,.25,s*.09)]
        for k in range(10):r=.265 if k%2==0 else .115;P.append((r*sin(k*36),.25+r*cos(k*36),0))
        for i in range(10):a,b,c=P[0],P[1+i],P[1+(i+1)%10];n=unit(np.cross(A3(b)-A3(a),A3(c)-A3(a)));n=n if n[2]*s>0 else -n;m.v('ferro',[a,b,c],[n]*3,[(p[0],-p[1]) for p in(a,b,c)],[0,1,2] if s<0 else [0,2,1],None,None,'oro')
    return m
@og('spada')
def f():m=nuovo('spada');b=vero('antique_estoc',5000,scala=.80);m.add(b);return m
@og('ascia')
def f():m=nuovo('ascia');m.add(vero('wooden_axe',2600,scala=1.1),T(0,0,0,90));return m
@og('scudo')
def f():m=nuovo('scudo');m.add(vero('kite_shield',4500,scala=.85));return m
@og('cannone')
def f():
    m=nuovo('cannone');m.add(vero('cannon_01',9000,['barrel','frame','wheel','pusher'],scala=1.15));m.colbox(1.0,.9,1.8);return m
@og('rastrelliera')
def f():
    m=nuovo('rastrelliera')
    for x in(-.75,.75):m.trave((x,0,-.18),(x,1.45,-.02),.09,.09,None,'bruno',(0,0,1),2);m.trave((x,0,.22),(x,.55,.06),.08,.08,None,'bruno',(0,0,1),1)
    for y in(.35,1.25):m.trave((-.85,y,.02),(.85,y,.02),.07,.09,None,'miele')
    m.add(vero('ornate_war_hammer',2200,scala=1.3),T(-.45,.30,.09,0,1,-6));m.add(vero('ornate_medieval_mace',2600,scala=1.5),T(-.1,.30,.09,0,1,-6));m.add(vero('wooden_axe_02' if False else 'wooden_axe',2000,scala=1.45),T(.22,.30,.09,90,1,0,-6));m.add(vero('kite_shield',3600,scala=.62),T(.60,.42,.13,0,1,-8));m.colbox(1.7,1.4,.4);return m
for n,(k,s,l,p) in {'pozione1':(0,1.24,'a',.62),'pozione2':(1,.90,'r',.70),'pozione3':(2,1.20,'v',.60),'pozione4':(3,1.45,'g',.66)}.items():
    def _p(n=n,k=k,s=s,l=l,p=p):m=nuovo(n);bottiglia(m,T(),k,s,l,p);m.tubo('lino','corda',[((.024 if k!=3 else .058)*s*cos(a),(.20 if k==0 else .262 if k==1 else .19 if k==2 else .132)*s,(.024 if k!=3 else .058)*s*sin(a)) for a in range(0,361,40)],.0035*s,5);return m
    OG[n]=_p
def cristallo_(m,seme,n,h,mat='cristalloP'):
    r=random.Random(seme)
    for i in range(n):
        a=i*137.5;q=.13*math.sqrt(i/n);l=h*(1-.62*i/n)*r.uniform(.85,1.1);w=(.085-.045*i/n);M=T(q*cos(a),-.04,q*sin(a),0,1,24*(q/.13)*sin(a)+r.uniform(-5,5),-24*(q/.13)*cos(a)+r.uniform(-5,5))@T(0,0,0,r.uniform(0,60));m.lathe(mat,[(w*.82,0),(w,l*.12),(w*.92,l*.78),(0,l)],6,M,1.,False)
    m.colors[mat]=[.62,.30,.95,1] if seme%2 else [.25,.62,1.,1];pietra_libera(m,lambda a,t:(cos(a)*.21*(1-t)**.6,.10*t-.03,sin(a)*.19*(1-t)**.6),'arenaria','fredda',16,6,.03,seme+3)
@og('cristallo1')
def f():m=nuovo('cristallo1');cristallo_(m,1,8,1.0);return m
@og('cristallo2')
def f():m=nuovo('cristallo2');cristallo_(m,2,9,1.0,'cristalloA');return m
@og('scopa')
def f():
    m=nuovo('scopa');r=random.Random(5);p=[(0,0,-1.10),(.006,.022,-.75),(-.004,.030,-.4),(.002,.004,0),(0,-.010,.3),(0,.018,.75)];m.tubo('trave','bruno',p,.021,10,None,.025);m.tornio('trave','bruno',[(0,0),(.014,.004),(.021,.02)],10,T(0,0,-1.12,0,1,90))
    for z,rr in((.66,.044),(.70,.050),(.74,.054),(1.02,.150)):m.tubo('lino' if z<1 else 'ferro','corda' if z<1 else 'oro',[(rr*cos(a),.02+rr*sin(a),z) for a in range(0,361,24)],.008 if z<1 else .007,6)
    for i in range(170):
        a=r.uniform(0,360);d=.028*r.random()**.5;e=.155*r.random()**.45;l=r.uniform(.50,.74);b=a+r.uniform(-25,25);m.tubo('paglia' if r.random()<.6 else 'trave','' if r.random()<.5 else 'miele',[(d*cos(a),.02+d*sin(a),.66),(d*1.6*cos(a),.02+d*1.6*sin(a),.78),(e*cos(a),.02+e*sin(a),.68+l*.52),(e*.70*cos(b),.02+e*.70*sin(b),.68+l)],.0050,4,None,.0022)
    return m
@og('canna')
def f():
    m=nuovo('canna');m.tubo('trave','miele',[(0,0,0),(.0,.8,.01),(.0,1.6,.04),(0,2.4,.13)],.017,8,None,.005);m.tornio('cuoio','bruno',[(.019,.10),(.022,.12),(.022,.38),(.019,.40)],10);[m.anello(T(0,y,.02+.02*(y-.8),0,1,90),.012,.0025,8) for y in(.8,1.3,1.8,2.2)];m.tubo('lino','crema',[(0,2.4,.13),(0,1.5,.20),(0,.7,.16),(0,.42,.03)],.0016,3);return m
# ---------------------------------------------------------------- il porto
def rete_(m,G,M=None):
    G=A3(G);ny,nx=G.shape[0]-1,G.shape[1]-1;dx=np.gradient(G,axis=1);dy=np.gradient(G,axis=0);N=np.cross(dy,dx);N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9);u=np.concatenate([np.zeros((ny+1,1)),np.cumsum(np.linalg.norm(np.diff(G,axis=1),axis=2),1)],1);v=np.concatenate([np.zeros((1,nx+1)),np.cumsum(np.linalg.norm(np.diff(G,axis=0),axis=2),0)],0);I=[]
    for j in range(ny):
        for i in range(nx):a=j*(nx+1)+i;I+=[a,a+nx+1,a+nx+2,a,a+nx+2,a+1]
    m.raw('rete',G.reshape(-1,3),N.reshape(-1,3),np.stack([u,v],-1).reshape(-1,2)*2.2,I,M)
@og('rete')
def f():
    m=nuovo('rete');no=rumore_(4,5)
    for x in(-1.9,0,1.9):m.trave((x,-.3,0),(x+.03,2.05,0),.09,.09,None,'bruno',(0,0,1),3);m.trave((x,0,.55),(x,1.2,.02),.06,.06,None,'bruno',(0,0,1),1)
    for y in(1.98,1.05):m.trave((-2.1,y,.03),(2.1,y,.03),.06,.07,None,'miele',(0,1,0),4,.014,.012)
    rete_(m,[[(x+.05*no((x,t,0)),1.98-1.75*t-.16*math.sin(math.pi*(x+2)/2*1.0)**2*(1-t)+.04*no((x*3,t*2,1)),.08+.16*t+.07*no((x*2,t*3,2))) for x in np.linspace(-2,2,22)] for t in np.linspace(0,1,12)]);rete_(m,[[(x*.9,2.0-1.2*t-.10*math.sin(x*3)**2,-.06-.12*t+.06*no((x*2,t*3,5))) for x in np.linspace(-1.9,.6,16)] for t in np.linspace(0,1,9)])
    for i in range(13):x=-1.9+i*.316;m.tornio('trave','miele',[(0,-.05),(.035,-.04),(.042,0),(.035,.04),(0,.05)],9,T(x,1.93-.10*math.sin(math.pi*(x+2)/2)**2,.12,0,1,0,90))
    m.colbox(4.0,1.8,.2);return m
@og('rete_mucchio')
def f():
    m=nuovo('rete_mucchio');no=rumore_(6,6)
    for k in range(3):rete_(m,[[(x*(.75-.12*k),.05+.07*k+(.32-.07*k)*math.exp(-(x*x+z*z)*2.2)*(1+.25*no((x*3,k,z*3))),z*(.60-.08*k)) for x in np.linspace(-1,1,14)] for z in np.linspace(1,-1,12)],T(.05*k,0,.03*k,k*40))
    forma(m,'lino','bruno',lambda a,t:(cos(a)*.70*(1-t)**.6,.03+.30*t*(1+.12*no((cos(a)*2,t,sin(a)*2))),sin(a)*.55*(1-t)**.6),18,7);r=random.Random(3);[m.tornio('trave','miele',[(0,-.05),(.04,-.035),(.045,0),(.04,.035),(0,.05)],9,T(r.uniform(-.6,.6),.10+r.uniform(0,.12),r.uniform(-.45,.45),r.uniform(0,360),1,r.uniform(0,90))) for _ in range(9)];return m
@og('stenditoio')
def f():
    m=nuovo('stenditoio');r=random.Random(4)
    for x in(-1.5,1.5):
        for s in(-1,1):m.trave((x,-.2,s*.62),(x*.97,2.0,s*.05),.08,.08,None,'bruno',(1,0,0),2)
        m.trave((x*.985,.95,-.36),(x*.985,.95,.36),.06,.06,None,'bruno')
    for y,z in((1.95,0),(1.35,.22),(1.35,-.22)):m.trave((-1.75,y,z),(1.75,y,z),.05,.05,None,'miele',(0,1,0),4)
    for y,z in((1.93,0),(1.33,.24),(1.33,-.24)):
        for i in range(11):x=-1.35+i*.27+r.uniform(-.03,.03);pesce_(m,T(x,y-.30,z,r.uniform(-30,30)+90,1,0,0)@T(0,0,0,0,1,-90),r.uniform(.72,.95));m.tubo('lino','corda',[(x,y,z),(x,y-.04,z)],.005,4)
    m.colbox(3.2,1.8,.9);return m
@og('cima')
def f():
    m=nuovo('cima');G=[]      # sei giri uno sull'altro, poi il capo che scappa
    for a in range(0,2161,15):k=a/360;G.append(((.36-.010*(k%2)-.006*k+.008*math.sin(k*9))*cos(a),.026+.046*k*.86+.006*math.sin(k*5.1),(.36-.010*(k%2)-.006*k+.008*math.cos(k*7))*sin(a)))
    m.fune(G+[(.36,.21,.10),(.47,.10,.20),(.62,.03,.22),(.85,.026,.10),(1.05,.026,-.10),(1.35,.026,.02)],.026);return m
@og('ancora')
def f():
    m=nuovo('ancora');Q=T(0,.28,0,0,1,0,62);m.tornio('ferro','carbone',[(.05,-.95),(.062,-.6),(.045,.75),(.05,.82),(0,.82)],12,Q);m.anello(Q@T(0,.93,0),.12,.022,20);m.tubo('ferro','carbone',[(.62*sin(a),-.42-.55*cos(a),0) for a in range(-72,73,12)],.055,9,Q)
    for s in(-1,1):m.v('ferro',[(s*.44,-.52,0),(s*.72,-.42,.10),(s*.72,-.42,-.10),(s*.60,-.20,0)],[(0,1,0)]*4,[(0,0),(.2,0),(.2,.2),(.1,.4)],[0,1,2,0,2,1,0,1,3,0,3,1,0,2,3,0,3,2,1,2,3,1,3,2],Q,None,'carbone')
    m.trave((0,.68,-.62),(0,.68,.62),.13,.13,Q,'bruno',(0,1,0),2,.02);[m.blocco(.15,.03,.15,Q@T(0,.68-.0,z,0,1,90),'ferro','carbone',.004,0,None,False) for z in(-.4,.4)];m.colbox(1.2,.7,1.0);return m
@og('nassa')
def f():
    m=nuovo('nassa');n=16
    for k in range(9):t=k/8;R=.30*(.72+.28*math.sin(math.pi*(.15+.7*t)));m.anello(T(0,.03+.44*t,0,0,1,90),R,.007,20,'trave','miele')
    for i in range(n):a=i*360/n;m.tubo('trave','miele',[(.30*(.72+.28*math.sin(math.pi*(.15+.7*t)))*cos(a),.03+.44*t,.30*(.72+.28*math.sin(math.pi*(.15+.7*t)))*sin(a)) for t in np.linspace(0,1,6)],.006,5)
    m.anello(T(0,.47,0,0,1,90),.11,.012,16,'trave','bruno');m.tubo('lino','corda',[(.1,.47,0),(.25,.53,.1),(.36,.35,.2),(.45,.03,.32),(.6,.02,.3)],.010,5);return m
@og('gru')
def f():
    """la gru del porto: fusto, braccio, ruota da far girare, cima e una cassa appesa. il braccio guarda +z"""
    m=nuovo('gru')
    for a in(0,90):m.trave((-1.7*cos(a),.12,-1.7*sin(a)),(1.7*cos(a),.12,1.7*sin(a)),.28,.26,None,'bruno',(0,1,0),3,.02)
    m.trave((0,0,0),(0,5.1,0),.36,.36,None,'bruno',(0,0,1),5,.03,.01)
    for a in range(0,360,90):m.trave((1.45*sin(a),.22,1.45*cos(a)),(.12*sin(a),2.3,.12*cos(a)),.17,.17,None,'bruno',(0,1,0),2,.02)
    m.trave((0,4.7,-1.1),(0,6.6,4.2),.26,.28,None,'bruno',(0,1,0),5,.02,.01);m.trave((0,3.0,.1),(0,5.72,1.9),.18,.18,None,'bruno',(0,1,0),3,.02);m.trave((-.0,3.6,-.1),(0,4.75,-1.0),.16,.16,None,'bruno',(0,1,0),2,.02)
    for x in(-.16,.16):m.tornio('trave','miele',[(0,-.03),(.24,-.03),(.27,0),(.24,.03),(0,.03)],16,T(x*0,6.55,4.12,0,1,0,90)) if x<0 else None
    ruota(m,T(.78,1.55,-.35),1.05,12,.12);m.tornio('trave','bruno',[(0,-.75),(.15,-.75),(.15,.70),(0,.70)],14,T(.05,1.55,-.35,0,1,0,90));[m.anello(T(-.35+.05*i,1.55,-.35,90),.17,.022,14,'lino','corda') for i in range(8)]
    m.tubo('lino','corda',[(-.1,1.72,-.35),(-.05,4.0,-.55),(0,4.95,-.6),(0,6.78,4.1),(0,6.55,4.38),(0,3.3,4.38)],.022,7);cassa_(m,T(0,1.75,4.38,20),.95,.72,.95,'miele',3)
    for sx in(-1,1):
        for sz in(-1,1):q=T(0,1.75,4.38,20)@T(sx*.42,.70,sz*.42);m.tubo('lino','corda',[tuple(q[:3,3]),(0,3.3,4.38)],.016,5)
    m.tornio('ferro','carbone',[(0,3.22),(.05,3.26),(.05,3.38),(0,3.42)],10,T(0,0,4.38));m.colbox(.5,5,.5);m.colbox(2.6,.5,2.6);return m
@og('loggia')
def f():
    """la loggia del pesce: tetto di tegole su dodici pilastri, aperta ai lati"""
    m=nuovo('loggia');w,l=6.0,11.6
    for z in np.linspace(-l/2+.25,l/2-.25,5):
        for x in(-1,1):X=x*(w/2-.22);m.blocco(.56,.55,.56,T(X,-.12,z),'blocchi','calda',.04,.006,(1,.5,.4));m.trave((X,.42,z),(X,2.85,z),.24,.24,None,'bruno',(0,0,1),3,.03);m.colbox(.5,2.8,.5,T(X,0,z));[m.trave((X,2.0,z),(X,2.80,z+s*.75),.13,.13,None,'bruno',(0,0,1),1) for s in(-1,1) if abs(z+s*.8)<l/2];m.trave((X,2.0,z),(X-x*.75,2.80,z),.13,.13,None,'bruno',(0,0,1),1)
        m.trave((-w/2-.1,2.96,z),(w/2+.1,2.96,z),.20,.24,None,'bruno',(0,1,0),4);m.trave((0,3.0,z),(0,5.35,z),.17,.17,None,'bruno',(0,0,1),2);[m.trave((0,3.4,z),(s*1.45,4.35,z),.13,.13,None,'bruno',(0,1,0),1) for s in(-1,1)]
    for x in(-1,1):m.trave((x*(w/2-.22),2.90,-l/2-.1),(x*(w/2-.22),2.90,l/2+.1),.20,.22,None,'bruno',(0,1,0),6)
    tetto(m,w,-l/2,l/2,3.05,2.6,'tegole','',.45,.60,'bruno');m.faccia('lastre',(-w/2,.05,l/2),(w/2,.05,l/2),(w/2,.05,-l/2),(-w/2,.05,-l/2),None,'',[(1,.6,.9)]*4)
    for ry,D,L_ in((0,l,w),(180,l,w),(90,w,l),(-90,w,l)):m.parete(T(0,0,0,ry)@T(0,0,D/2),-L_/2,L_/2,-1.2,.05,(),'blocchi','calda',0,0.,None,0)
    m.colbox(w,1.2,l,T(0,-1.15,0));[lanterna_ferro(m,T(0,2.25,z),1.0) for z in(-2.8,2.8)];[m.tubo('ferro','carbone',[(0,2.62,z),(0,2.9,z)],.012,5) for z in(-2.8,2.8)];return m
@og('bastione')
def f():
    m=nuovo('bastione');m.tornio('blocchi','',[(1.02,-6.5),(.98,-.05),(.98,.62)],28,None,True,None,360,lambda y:(1,min(1,max(.12,(y+3.2)/2.2)),min(1,max(0,(y+3.0)/2.4))));m.tornio('blocchi','calda',[(.98,.60),(1.12,.64),(1.14,.72),(1.10,.80),(.6,.92),(0,.95)],28,None,True,None,360,lambda y:(1,.8,.6));m.colcyl(1.05,7.3,T(0,-6.5,0),12);return m
def veliero2(d=0):
    k=1 if not d else .10;m=nave('Nave_%d'%d,'dutch_ship_large_01',{'hull':int(34000*k),'rigging':int(22000*k),'sails':int(6000*k)},T(0,2.1,0,-90),None,d>0,.3 if d else .05);return m
# ---------------------------------------------------------------- quello che resta dei vecchi modelli: stessa forma, materiali veri
PIATTI={'Wood':('trave','miele'),'Wood_Side':('trave','bruno'),'WoodSide':('trave','bruno'),'DarkWood':('trave','bruno'),'LightWood':('trave','miele'),'Steel':('ferro','acciaio'),'LightSteel':('ferro','bianco'),'DarkSteel':('ferro','carbone'),'Metal':('ferro','acciaio'),'DarkMetal':('ferro','carbone'),'Gold':('ferro','oro'),'Red':('dipinto','rosso'),'Grey':('ferro',''),'LightGrey':('lino','vela'),'Bones':('liscia','osso'),'Bone':('liscia','osso'),'skull':('liscia','osso'),'Beige':('lino','vela'),'Stone':('liscia',''),'Rock':('liscia','calda')}
def proietta(m,P,N,I,st,ti,M=None,ca=.5):
    """UV in metri dalla normale di ogni faccia: per i modelli nati a tinta piatta"""
    P=A3(P);N=A3(N);I=np.asarray(I).reshape(-1,3);f=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);ax=np.abs(f).argmax(1);Q=P[I].reshape(-1,3);K=N[I].reshape(-1,3);A_=np.repeat(ax,3);U=np.where((A_==0)[:,None],Q[:,[2,1]],np.where((A_==1)[:,None],Q[:,[0,2]],Q[:,[0,1]]));m.v(st,Q,K,U*[1,-1]+A3(m.caso()),np.arange(len(Q)),M,[(1,1,1,ca)]*len(Q),ti)
def vecchio(n,scala=1.):
    import subprocess,io
    from kit import load
    f=f'/tmp/vecchi/{n}.glb';os.makedirs('/tmp/vecchi',exist_ok=True)
    if not os.path.exists(f):open(f,'wb').write(subprocess.run(['git','-C','/home/claude/marea-arcana','show',f'HEAD:assets/models/oggetti/{n}.glb'],capture_output=True).stdout)
    L=load(f);ms={}
    for nn,mn,P,N,U,I,c in L:
        k=nn.replace('-colonly','')
        m=ms.setdefault(k,Muratore(k,5))
        if 'colonly' in nn:m.colmesh(P,I);continue
        b=mn.split('.')[0]
        if b in PIATTI:proietta(m,P,N,I,*PIATTI[b],None,m.r.random())
        else:m.colors.setdefault(mn,c);m.raw(mn,P,N,U,I)
    return list(ms.values())
for n in('canna_pesca','falce','martello','pala','ossa','teschio','cranio'):OG[n]=lambda n=n:vecchio(n)
# ---------------------------------------------------------------- barche: gli stessi scafi di prima, presi dai loro script, col legno vero
def cattura(script):
    import kit;o={};vero_w=kit.write
    def w(p,l,*a,**k):o[os.path.basename(p)[:-4]]=l
    kit.write=w
    try:runpy.run_path('/home/claude/marea-arcana/tools/'+script)
    finally:kit.write=vero_w
    return o
_b=None
def barche():
    global _b
    if _b is None:_b={**cattura('barca.py'),**cattura('barchetta.py')}
    return _b
TB={'legnoC':('trave','teck'),'legnoS':('trave','bruno'),'stendA':('dipinto','porto'),'paglia':('lino','corda'),'oroP':('ferro','oro')}
def scafo(v,nome):
    """il fasciame: ogni corso e' una tavola lunga, la venatura non si interrompe fra un pezzo e l'altro"""
    m=rinnova(v,TB,2.,0,nome);i=-1
    for k,l in v.p.items():
        if k not in {**VECCHI,**TB}:continue
        for a in l:
            i+=1;P=m.p['strati'][i][0];C=m.vc['strati'][i];y=P[:,1];w=m.w2['strati'][i]
            if k in('legnoC','stendA') and len(P)==4 and np.ptp(a[2][:,0])>np.ptp(a[2][:,1])*1.2 and np.ptp(P[:,2])>.05:      # un pezzo di fasciame
                n=int(round(float(np.asarray(a[2])[:,1].min())/.31));s=1 if P[:,0].mean()>0 else -1;pz=int((P[:,2].mean()+4+n*.7)/2.4);q2=random.Random(int(n*31+s*5+pz));C[:,3]=.25+.5*q2.random();vv=(np.asarray(a[2])[:,1]-n*.31)*2.
                U=np.stack([q2.random()*20*0+n*.37+vv,P[:,2]+n*1.7+pz*.0],1);U=U[:,::-1] if NOMI_ORIZ(w[0]) else U;x=m.p['strati'][i];m.p['strati'][i]=(x[0],x[1],U,x[3])
            if w[0]==ST['trave']:C[:,1]=np.clip(.40+(y+.10)*1.2,.35,1);C[:,2]=np.clip(.45+(y+.12)*2.0,.3,1)
    return m
def NOMI_ORIZ(i):return any(ST[k]==i for k in ORIZ)
@og('barca')
def f():
    m=scafo(barche()['barca'][0],'barca');r=random.Random(3)
    for k in range(5):m.tubo('lino','corda',[((.24-k*.030)*cos(a)-.40,-.09+.014*(k%2),-1.55+(.24-k*.030)*sin(a)) for a in range(0,361,24)],.014,6)
    m.add(vero('wooden_bucket_01',1400,scala=.8),T(.50,-.10,-1.1,40));m.add(vero('wicker_basket_02',1500,scala=1.0),T(-.45,-.10,.45,20));m.tubo('lino','corda',[(.0,.42,1.06),(.10,.50,1.12),(.02,.58,1.17),(-.10,.52,1.10),(.0,.44,1.02)],.013,6);m.col=barche()['barca'][0].col;return m
@og('barca_vela')
def f():
    v=barche()['barca_vela'][0];m=rinnova(v,{'legnoS':('trave','bruno'),'paglia':('lino','corda')},2.,0,'vela');m.colors.update(v.colors);return m
@og('barchetta')
def f():
    m=scafo(barche()['barchetta'][0],'barchetta');m.add(vero('wooden_bucket_01',1300,scala=.7),T(.25,.30,-.7,30));r=random.Random(8);G=[[(x*.42+.05*math.sin(z*7),.34+.05*math.sin(x*6+z*5)+.10*(1-x*x)*(1-z*z),-1.75+z*.30) for x in np.linspace(-1,1,12)] for z in np.linspace(-1,1,10)];telo(m,G,'corda');return m
# ---------------------------------------------------------------- il veliero: la pinaccia scansionata
def nave(nome,mod,tri,M,nodi=None,pota=False,err=.05):
    m=Muratore(nome,2)
    for w,t in tri.items():
        al=pota and 'rigging' in w      # da lontano restano gli alberi e i pennoni, non le cime
        q=vero(mod,int(t*1.5) if al else t,[w],base=False,altri={mod+'_sails':'veleP','*':None},err=.05 if al else err,pota=pota)
        if 'rigging' in w:
            for k in list(q.p):
                if k=='arrediA':
                    for d in(q.p,q.vc,q.tg,q.w2):d['arrediA2']=d.pop('arrediA')
        m.add(q,M)
    return m
def veliero(d=0):
    k=1 if not d else .12;m=nave('BigShip_%d'%d,'ship_pinnace',{'hull':int(15000*k),'aft':int(20000*k),'details':int(15000*k),'deck':int(6000*k),'interior':int(3500*k),'rigging':int(30000*k),'sails':int(9000*k)},T(0,2.1,0),None,d>0,.3 if d else .05);return m
OG['poltrona_v']=lambda:vero('ArmChair_01',2600,scala=1.12);OG['divano_v']=lambda:vero('Sofa_01',3000,scala=1.22);OG['letto_v']=lambda:vero('GothicBed_01',5200,scala=1.06)
def scrivi_og(q=None):
    fuori={}
    for n,f in OG.items():
        if q and n not in q:continue
        r=f();r=r if isinstance(r,list) else [r]
        if len(r)==1 and n not in('barca_vela',):r[0].name=n
        write(O+n+'.glb',r);fuori[n]=sum(x.tris() for x in r)
    return fuori
if __name__=='__main__':
    q=sys.argv[1:];o=scrivi_og(q);print(' '.join(f'{k}:{v}' for k,v in o.items()))
    if not q or 'veliero2' in q:a,b=veliero2(0),veliero2(1);write(O+'veliero2.glb',[a,b]);print('veliero2',a.tris(),b.tris())
    if not q or 'veliero' in q:a,b=veliero(0),veliero(1);write(O+'veliero.glb',[a,b]);print('veliero',a.tris(),b.tris())
