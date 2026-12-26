"""Astralba: la pianta e' quella di tools/castello.py, ma torri, mura, navata, tetti, finestre e portico sono rifatti con forme vere e pietra scansionata.
Le funzioni dell'architettura vecchia vengono sostituite e il resto del disegno viene rieseguito, due volte: modello da vicino (_0) e da lontano (_1)."""
import sys,os,math,random,numpy as np
from muratore import *
from case import rampicante,sup_tonda,sup_piana
import kit
O='/home/claude/marea-arcana/assets/models/castello/';SRC='/home/claude/marea-arcana/tools/castello.py'
PC='pietraCastello';r_=random.Random(9);sin=lambda a:math.sin(math.radians(a));cos=lambda a:math.cos(math.radians(a))
PI,LI,AR=('blocchi','castello'),('liscia','cornice'),('ardesia','lavagna')
TAB={PC:PI,'pietraC':LI,'TegoleBlu':AR,'legnoS':('trave','bruno'),'legnoC':('trave','miele'),'lastrico':('lastre',''),'MI_Brick':PI,'oroP':('ferro','oro'),'ferro':('ferro','carbone'),'stone_tiles':('lastre','')}
VIVO=[0]
class Dentro:
    """i pezzi fatti qui dentro stanno al chiuso: niente muschio e poco sporco"""
    def __init__(s,m):s.m=m
    def __enter__(s):s.i=len(s.m.p.get('strati',[]))
    def __exit__(s,*a):
        for c in s.m.vc['strati'][s.i:]:c[:,2]=2
# ---------------------------------------------------------------- ogive e modanature
def og(w,h,d=0.,n=7,base=0.):
    """contorno di un arco a sesto acuto allargato di d, dal piede destro al sinistro"""
    H=h-w*.866;R=w+d;tm=math.acos(max(-1,min(1,(w/2)/R)));a=[(-w/2+R*math.cos(tm*i/n),H+R*math.sin(tm*i/n)) for i in range(n+1)];q=[(w/2+d,base)]+a;return q+[(-x,y) for x,y in a[::-1][1:]]+[(-w/2-d,base)]
def modana(m,M,w,h,prof,mat=LI,n=7,base=0.,forma=None):
    """trascina un profilo [(distanza dal vano, sporgenza)] lungo l'arco"""
    f=forma or (lambda d:og(w,h,d,n,base))
    if m.d:prof=[prof[0],max(prof,key=lambda q:q[1]),prof[-1]];n=3
    ca=m.r.random();v=0;uo=m.caso();z0=min(q[1] for q in prof);z1=max(q[1] for q in prof)
    for (d0,a0),(d1,a1) in zip(prof,prof[1:]):
        A,B=A3(f(d0)),A3(f(d1));D=A3(f(max(d0,d1)+.02))-A3(f(max(d0,d1)));D/=np.maximum(np.linalg.norm(D,axis=1,keepdims=True),1e-9);l=math.hypot(d1-d0,a1-a0)
        if l<1e-6:continue
        nd,nz=(a1-a0)/l,-(d1-d0)/l;L_=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(A,axis=0),axis=1))]);K=len(A);N=np.c_[D*nd,np.full(K,nz)]
        P=np.concatenate([np.c_[A,np.full(K,a0)],np.c_[B,np.full(K,a1)]]);i=np.arange(K-1);I=np.stack([i,i+1,i+1+K,i,i+1+K,i+K],1);c=np.cross(P[I[0,1]]-P[I[0,0]],P[I[0,2]]-P[I[0,0]])
        if c@N[0]<0:I=I.reshape(-1,3)[:,::-1]
        ao=lambda z:.45+.55*(z-z0)/max(z1-z0,.01);C=np.concatenate([np.tile([ao(a0),.9,.95,ca],(K,1)),np.tile([ao(a1),.9,.95,ca],(K,1))]);U=np.concatenate([np.c_[np.full(K,uo[0]+v),uo[1]-L_],np.c_[np.full(K,uo[0]+v+l),uo[1]-L_]]);v+=l
        m.v(mat[0],P,np.concatenate([N,N]),U[:,::-1],I.ravel(),M,C,mat[1])
def vetrata(m,M,w,h,z,tipo,mat='vetroGot',n=7):
    q=og(w,h,0,3 if m.d else n);P=[(0,h*.42,z)]+[(x,y,z) for x,y in q];I=[]
    for i in range(len(q)):I+=[0,i+1,(i+1)%len(q)+1]
    m.raw(mat,P,[(0,0,1)]*len(P),[(p[0],-p[1]) for p in P],I,M,A3([(1,1,1,m.r.random())]*len(P)),None,(tipo,w))
def pennacchi(m,M,w,h,z=0.,mat=PI,dentro=False):
    """riempie gli angoli fra l'arco e il foro rettangolare del muro"""
    q=og(w,h,0,3 if m.d else 7);k=len(q)//2;uo=m.caso()
    for s in(1,-1):
        a=[p for p in(q[1:k+1] if s>0 else q[k:-1])];c=(s*w/2,h);P=[(*c,z)]+[(x,y,z) for x,y in a];I=[]
        for i in range(len(a)-1):I+=[0,i+1,i+2]
        P=A3(P);nn=np.cross(P[1]-P[0],P[2]-P[0])[2];nz=-1 if dentro else 1
        if nn*nz<0:I=[x for t in range(0,len(I),3) for x in(I[t],I[t+2],I[t+1])]
        m.v(mat[0],P,[(0,0,nz)]*len(P),[(uo[0]+p[0],uo[1]-p[1]) for p in P],I,M,[(1,.9,1,.5)]*len(P),mat[1])
def traforo(m,M,w,h,z=0.,g=.06):
    """colonnina, due archetti e un occhio di pietra dentro la finestra grande"""
    if m.d:m.trave((0,0,z),(0,h*.8,z),.12,.12,M,'castello',(0,0,1),1,.01,0,'liscia');return
    H=h-w*.866;k=w/2;f=lambda x0:[(x0+x,y,z) for x,y in og(k-g*1.2,H+k*.80,0,5)]
    for x0 in(-k/2,k/2):m.tubo(*LI,f(x0),g,6,M)
    R=w*.20;cy=H+w*.40;m.tubo(*LI,[(R*cos(a),cy+R*sin(a),z) for a in range(0,361,24)],g*.9,6,M)
    for a in(0,90,180,270):m.tubo(*LI,[((R*.45+R*.45*cos(b))*cos(a)-(R*.45*sin(b))*sin(a),cy+(R*.45+R*.45*cos(b))*sin(a)+(R*.45*sin(b))*cos(a),z) for b in range(-110,111,44)],g*.45,5,M)
    m.tornio(*LI,[(.13,0),(.13,.10),(.08,.16),(.07,.18)],8,M@T(0,0,z));m.tornio(*LI,[(.07,H-.30),(.12,H-.16),(.13,H-.08)],8,M@T(0,0,z))
PROF_A=[(.34,-.16),(.34,.13),(.26,.19),(.17,.19),(.13,.10),(.05,.07),(0,.03)]
def gotica(m,w,h,M,vetro='vetroGot',prof=.35):
    """finestra ogivale appoggiata al muro: cornice modanata, davanzale, vetri a piombo. Origine in basso al centro, guarda +z"""
    k=max(.62,min(1.25,w/1.25));modana(m,M,w,h,[(d*k,z*k) for d,z in PROF_A],n=5 if w<1.6 else 7);m.blocco(w+.86*k,.17*k,.40*k,M@T(0,-.17*k,.12*k,0,1,-4),*LI,.02,.004,(1,.8,.8))
    if vetro=='vetroGot' and w<1.5:vetrata(m,M,w,h,.035,1.,'vetroC',5)
    elif vetro=='vetroRosa':vetrata(m,M,w,h,.035,0.);traforo(m,M,w,h,.08,.05)
    else:vetrata(m,M,w,h,.035,0.);traforo(m,M,w,h,.08,.05)
def rosone(m,M,R,dentro=False):
    """occhio della facciata: cerchi, dodici raggi e petali di pietra"""
    f=lambda d:[((R+d)*cos(a),(R+d)*sin(a)) for a in range(0,361,30 if m.d else 10)];modana(m,M,1,1,[(.55,-.04),(.55,.18),(.42,.30),(.28,.30),(.22,.14),(.10,.12),(0,.04)],forma=f)
    K=12 if m.d else 36;P=[(0,0,.035)]+[(R*cos(360*i/K),R*sin(360*i/K),.035) for i in range(K+1)];I=sum([[0,i+1,i+2] for i in range(K)],[]);m.raw('vetroGot',P,[(0,0,1)]*len(P),[(p[0],-p[1]) for p in P],I,M,A3([(1,1,1,.3)]*len(P)),None,(3. if dentro else 2.,R*2))
    if m.d:return
    m.tubo(*LI,[(R*.26*cos(a),R*.26*sin(a),.07) for a in range(0,361,24)],R*.034,6,M);m.tubo(*LI,[(R*.66*cos(a),R*.66*sin(a),.07) for a in range(0,361,15)],R*.026,6,M)
    for i in range(12):
        a=i*30;m.tubo(*LI,[(q*cos(a),q*sin(a),.07) for q in(R*.27,R*.80)],R*.024,6,M);c=R*.80;q=R*.2;m.tubo(*LI,[(c*cos(a+15)+q*cos(a+15+b),c*sin(a+15)+q*sin(a+15+b),.07) for b in range(-150,151,50)],R*.022,5,M)
def feritoia(m,M,h=1.3):
    m.faccia('ferro',(-.06,0,.03),(.06,0,.03),(.06,h,.03),(-.06,h,.03),M,'nero')
    if m.d:return
    for s in(1,-1):m.blocco(.17,h+.1,.12,M@T(s*.145,-.05,.03),*LI,.02,.004)
    m.blocco(.50,.18,.14,M@T(0,h+.02,.04),*LI,.02,.004);m.blocco(.50,.16,.14,M@T(0,-.18,.04),*LI,.02,.004)
def mensole(m,M,pts,sp=.26,h=.62,agg=.42):
    """file di mensole di pietra sotto un parapetto; pts: (x,z,giro)"""
    for x,z,a in pts:
        Q=M@T(x,0,z,a)
        if m.d:m.faccia('liscia',(-sp/2,-h,0),(sp/2,-h,0),(sp/2,0,agg),(-sp/2,0,agg),Q,'castello');continue
        for i,(y,e,q) in enumerate(((-h,h*.36,agg*.42),(-h*.66,h*.34,agg*.74),(-h*.33,h*.33,agg))):m.blocco(sp,e,q+.08,Q@T(0,y,q/2-.04),*LI,.03,.005,(.85,.8,.8))
def merli(m,L,M,p=2.0,sp=.6):
    n=max(1,int(L//p));m.blocco(L,.42,sp,M,*PI,.01,0,(1,.7,.7),False)
    for i in range(n):
        X=-L/2+(i+.5)*L/n;w=p*.56;m.blocco(w,.86,sp,M@T(X,.42,0),*PI,.02,.008,(1,.8,.85));m.faccia('liscia',(X-w/2-.07,1.26,sp/2+.07),(X+w/2+.07,1.26,sp/2+.07),(X+w/2+.07,1.56,0),(X-w/2-.07,1.56,0),M,'cornice');m.faccia('liscia',(X+w/2+.07,1.26,-sp/2-.07),(X-w/2-.07,1.26,-sp/2-.07),(X-w/2-.07,1.56,0),(X+w/2+.07,1.56,0),M,'cornice')
        for s in(1,-1):
            q=[(X+s*(w/2+.07),1.26,-s*(-sp/2-.07)),(X+s*(w/2+.07),1.26,s*(-sp/2-.07)),(X+s*(w/2+.07),1.56,0)];m.v('liscia',q,[(s,0,0)]*3,[(a[2],a[1]) for a in q],[0,1,2],M,None,'castello')
        m.faccia('liscia',(X-w/2-.07,1.26,-sp/2-.07),(X+w/2+.07,1.26,-sp/2-.07),(X+w/2+.07,1.26,sp/2+.07),(X-w/2-.07,1.26,sp/2+.07),M,'cornice')
# ---------------------------------------------------------------- torri e mura
def cono(m,M,pr,seg,mat=AR,passo=3):
    """tetto a cono: file di lastre, ognuna un gradino"""
    st,ti=mat;ml=S[st][1];dv=ml/29*passo;p=A3(pr);l=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]);n=len(pr)*2 if m.d else max(2,round(l[-1]/dv));q=np.linspace(0,l[-1],n+1);R=np.interp(q,l,p[:,0]);Y=np.interp(q,l,p[:,1]);k=seg+1;t=np.linspace(0,2*np.pi,k);s_,c_=np.sin(t),np.cos(t);P=[];N=[];U=[];I=[];C=[];r=np.random.default_rng(4)
    for j in range(n):
        dr,dy=R[j+1]-R[j],Y[j+1]-Y[j];h=math.hypot(dr,dy) or 1;nr,ny=dy/h,-dr/h;e=0 if m.d else .016;rm=(R[j]+R[j+1])/2;b=len(P);mu=1-.35*r.random(k);ca=.5+r.normal(0,.09);vv=-j*(ml/29*passo) if not m.d else -q[j]
        righe=[(R[j]+nr*e,Y[j]+ny*e,vv,1.,nr,ny),(R[j+1]+nr*.002,Y[j+1],vv-(ml/29*passo if not m.d else q[j+1]-q[j]),.75,nr,ny)]+([] if m.d else [(R[j]+nr*e,Y[j]+ny*e,vv,.8,.85,-.53),(R[j]-.01,Y[j]+.004,vv+.02,.5,.85,-.53)])
        for ra,y,v,ao,a_,b_ in righe:P+=list(np.c_[ra*s_,np.full(k,y),ra*c_]);N+=list(np.c_[a_*s_,np.full(k,b_),a_*c_]);U+=[(x*rm+j*.37,v) for x in t];C+=[(ao,.92,w,ca) for w in mu]
        i=np.arange(k-1);I.append(np.stack([i,i+1,i+1+k,i,i+1+k,i+k],1).ravel()+b)
        if not m.d:g=2*k;I.append(np.stack([i+g+k,i+g+k+1,i+g+1,i+g+k,i+g+1,i+g],1).ravel()+b)
    m.v(st,P,N,U,np.concatenate(I),M,C,ti)
def abbaino(m,M,w=1.15,h=1.7,prof=2.2):
    """finestrella nel tetto delle torri grandi"""
    m.faccia(*PI[:1],(-w/2,0,0),(w/2,0,0),(w/2,h,0),(-w/2,h,0),M,PI[1]);tri=[(-w/2,h,0),(w/2,h,0),(0,h+w*.95,0)];m.v(PI[0],tri,[(0,0,1)]*3,[(a[0],-a[1]) for a in tri],[0,1,2],M,None,PI[1]);gotica(m,w*.5,h*.86,M@T(0,.22,0))
    for s in(1,-1):
        a,b,c,d=(s*w/2,0,0),(s*w/2,0,-prof),(s*w/2,h,-prof),(s*w/2,h,0);m.faccia(AR[0],*((a,b,c,d) if s>0 else (b,a,d,c)),M,AR[1]);a,b,c,d=(s*(w/2+.16),h-.16*1.9,.18),(s*(w/2+.16),h-.16*1.9,-prof-1.2),(0,h+w*.95,-prof-1.2),(0,h+w*.95,.18);m.faccia(AR[0],*((a,b,c,d) if s>0 else (b,a,d,c)),M,AR[1],None,None,False,True)
    if not m.d:m.tornio('ferro','oro',[(.05,h+w*.95-.05),(.09,h+w*.95+.12),(.03,h+w*.95+.24),(0,h+w*.95+.62)],8,M)
def torre(m,x,z,r,h,con,y0=-6,fin=3,col=True,balcone=True,seg=20,mat=None,svaso=.6,bandiera=False):
    M=T(x,0,z);sg=max(14,int(seg*.7)) if m.d else int(seg*2.2);Rh=lambda y:r*(1-.03*min(1,max(0,(y-3.2)/max(h-6.2,1))))
    hh=[(r+1.0,y0),(r+.92,0.),(r+.86,1.15)]+[(r+.80,1.2),(r+.62,1.45)]+[(r+.25,2.6),(r+.05,3.4),(r,4.2)]
    m.tornio(*PI,hh if y0<0 else [(Rh(y0),y0)],sg,M) if y0<0 else None
    b=4.2 if y0<0 else y0;n=max(2,int((h-3-b)/3));m.tornio(*PI,[(Rh(b+(h-1.2-b)*i/n),b+(h-1.2-b)*i/n) for i in range(n+1)],sg,M)
    if y0<0:m.tornio(*LI,[(r+.86,1.10),(r+.98,1.16),(r+.98,1.28),(r+.80,1.40),(r+.62,1.46)],sg,M)
    for y in(h*.33,h*.66):
        if y>max(4,y0+3):q=Rh(y);m.tornio(*LI,[(q-.02,y-.30),(q+.10,y-.24),(q+.12,y-.12),(q+.24,y-.04),(q+.24,y+.07),(q-.02,y+.20)],sg,M)
    # corona: mensole, cornice, tamburo con le finestre
    R0=Rh(h-1.2);k=max(8,round(2*math.pi*R0/(.95 if r>4 else .72)));mensole(m,M@T(0,h-1.22,0),[(R0*.995*sin(360*i/k),R0*.995*cos(360*i/k),360*i/k) for i in range(k)],.30 if r>4 else .22,.95,svaso+.12);R1=r+svaso
    m.tornio(*LI,[(R0-.1,h-1.22),(R1+.04,h-1.22),(R1+.16,h-1.10),(R1+.16,h-.92),(R1,h-.80)],sg,M);m.tornio(*PI,[(R1,h-.82),(R1,h+2.0)],sg,M);m.tornio(*LI,[(R1,h+1.62),(R1+.14,h+1.72),(R1+.30,h+1.95),(R1+.30,h+2.05)],sg,M)
    R=r+svaso+.62;pr=[(R,h+1.95),(R*.90,h+2.45),(R*.76,h+2.2+con*.16),(R*.55,h+2.2+con*.36),(R*.27,h+2.2+con*.68),(.14,h+2.2+con)];cono(m,M,pr,sg);m.tornio('assi','bruno',[(r+svaso-.05,h+1.80),(R-.01,h+1.945)],sg,M)
    top=h+2.2+con;m.tornio('ferro','carbone',[(.42*R/6+.1,top-.75*R/5-.2),(.20,top-.05),(.13,top+.15)],10,M);m.tornio('ferro','oro',[(.10,top+.1),(.22,top+.25),(.30,top+.45),(.22,top+.65),(.08,top+.78),(.12,top+.92),(.05,top+1.02),(.03,top+2.3),(0,top+2.5)],10,M)
    lv=max(1,int((h-6)//8))
    for i in range(lv):
        for j in range(fin):
            a=j*360/fin+i*47+x*3;y=max(5,y0+1.5)+i*(h-8)/lv
            if y>h-4.6:continue
            q=Rh(y);gotica(m,min(1.25,r*.32),3.1,T(x+q*sin(a),y,z+q*cos(a),a),prof=.28)
            if r>4 and not m.d:feritoia(m,T(x+Rh(y-2)*.997*sin(a+34),y-1.6,z+Rh(y-2)*.997*cos(a+34),a+34),1.15)
    k=max(5,int(r*1.3));q=R1
    for j in range(k):a=j*360/k;gotica(m,.7,1.75,T(x+q*sin(a),h-.52,z+q*cos(a),a),prof=.16)
    if r>5:
        for j in range(4):a=j*90+45+x*2;yy=h+2.2+con*.20;rr=np.interp(yy,[a_[1] for a_ in pr],[a_[0] for a_ in pr]);abbaino(m,T(x+(rr+.10)*sin(a),yy-.4,z+(rr+.10)*cos(a),a),1.1+r*.03,1.5+r*.04,2.4)
    if bandiera:
        m.cylm('ferro','carbone',.045,4.2,6,M@T(0,top+1.6,0));N=2 if m.d else 9;P=[];Q=[]
        for i in range(N+1):
            t=i/N
            for s in(0,1):P.append((.05+2.9*t,top+5.4-s*(1.25-.35*t)-.18*t,.30*math.sin(t*5.5)*t));Q.append((t*1.6,s*.8))
        I=[];[I.extend((2*i,2*i+1,2*i+3,2*i,2*i+3,2*i+2)) for i in range(N)];m.v('lino',P,[(0,0,1)]*len(P),Q,I,M,None,'notturno');m.v('lino',P,[(0,0,-1)]*len(P),Q,[I[i+[0,2,1][j]] for i in range(0,len(I),3) for j in range(3)],M,None,'notturno')
    if col:m.colcyl(r+.5,h+3-y0,T(x,y0,z),14)
def contrafforte(m,M,h,w=1.05,d=1.7,guglia=True):
    """due riseghe con gli spioventi, pinnacolo in cima; z=0 filo del muro"""
    h0,h1=h*.46,h*.80;b=-6
    def scatola(w,d,y0,y1,A):
        for q in((( -w/2,y0,d),(w/2,y0,d),(w/2,y1,d),(-w/2,y1,d)),((w/2,y0,d),(w/2,y0,0),(w/2,y1,0),(w/2,y1,d)),((-w/2,y0,0),(-w/2,y0,d),(-w/2,y1,d),(-w/2,y1,0))):m.faccia(PI[0],*q,M,PI[1])
    def spiovente(w,d0,d1,y,al):
        w+=.12;P=[(-w/2,y,d0+.10),(w/2,y,d0+.10),(w/2,y+al,d1),(-w/2,y+al,d1)];m.faccia('liscia',*P,M,'cornice');m.faccia('liscia',(-w/2,y-.16,d0+.10),(w/2,y-.16,d0+.10),(w/2,y,d0+.10),(-w/2,y,d0+.10),M,'cornice')
        for s in(1,-1):
            q=[(s*w/2,y-.16,d0+.10),(s*w/2,y-.16,d1),(s*w/2,y+al,d1),(s*w/2,y,d0+.10)];m.faccia('liscia',*(q if s>0 else [q[1],q[0],q[3],q[2]]),M,'cornice')
    scatola(w+.12,d+.18,b,1.1,0);spiovente(w+.12,d+.18,d,1.1,.22);scatola(w,d,1.1,h0,0);spiovente(w,d,d*.66,h0,.75);scatola(w,d*.66,h0,h1,0);spiovente(w,d*.66,.05,h1,1.25)
    if guglia:
        q=.62;y=h1+.35;z=d*.33;Q=M@T(0,y,z);m.blocco(q,1.5,q,Q,*LI,.02,.004)
        for s in range(4):
            K=Q@T(0,0,0,90*s);a=q/2+.05;m.faccia('liscia',(-a,1.5,a),(a,1.5,a),(.05,3.5,.05),(-.05,3.5,.05),K,'castello')
            if not m.d:
                m.faccia('liscia',(-.13,.25,q/2+.012),(.13,.25,q/2+.012),(.13,1.25,q/2+.012),(-.13,1.25,q/2+.012),K,'nero')
                for i in range(2):t=.2+i*.27;c=a*(1-t)+.05*t;m.tornio(*LI,[(0,-.07),(.07,0),(.05,.07),(0,.10)],5,K@T(c,1.5+2.0*t,c))
        m.tornio(*LI,[(.06,3.4),(.13,3.52),(.05,3.62),(.10,3.74),(0,3.92)],6,Q)
def muro(m,x0,z0,x1,z1,h,sp=1.8,merl=True,y0=-7):
    L=math.hypot(x1-x0,z1-z0);a=math.degrees(math.atan2(x1-x0,z1-z0))-90;M=T((x0+x1)/2,0,(z0+z1)/2,a);m.colbox(L,h-y0+1.2,sp,M@T(0,y0,0));n=max(1,int(L//7))
    for s in(0,180):
        Q=M@T(0,0,0,s);m.parete(Q,-L/2,L/2,y0,h,(),*PI,sp/2,0,h,0,passo=3);k=int(L//.95);mensole(m,Q@T(0,h-.02,0),[(-L/2+(i+.5)*L/k,sp/2,0) for i in range(k)],.28,.60,.36)
        m.blocco(L,.24,.62,Q@T(0,h-.02,sp/2+.12),*LI,.03,0,(1,.7,.7));merli(m,L,Q@T(0,h+.22,sp/2+.16),2.2,.5)
        for i in range(n):
            X=-L/2+(i+.5)*L/n;contrafforte(m,Q@T(X,0,sp/2),h*.98,1.25,1.25,False)
            if i<n-1:
                for q in(.33,.67):feritoia(m,Q@T(X+q*L/n,h*.42,sp/2),1.4)
    m.faccia('lastre',(-L/2,h+.10,sp/2),(L/2,h+.10,sp/2),(L/2,h+.10,-sp/2),(-L/2,h+.10,-sp/2),M)
def tetto(m,w,l,y,h,M,mat=None,sp=.9):
    Rm=M[:3,:3]
    for s in(1,-1):
        a,b=[s*(w/2+sp),y-h*sp/(w/2),l/2+.4],[s*(w/2+sp),y-h*sp/(w/2),-l/2-.4];c,d=[0,y+h,-l/2-.4],[0,y+h,l/2+.4];p=A3(a if s>0 else b);u=A3((0,0,-s));q=A3(d if s>0 else c)-p;H=np.linalg.norm(q)
        m.corsi((M@np.r_[p,1])[:3],Rm@u,Rm@(q/H),l+.8,H,*AR,mult=3,spes=.022,passo=1.6);m.colmesh([a,b,c,d],[0,1,2,0,2,3,0,2,1,0,3,2],M)
        n=np.cross(u,q/H);e=p-n*.16;m.trave((M@np.r_[e,1])[:3],(M@np.r_[e+u*(l+.8),1])[:3],.12,.22,None,'bruno',Rm@n,1,.01,0)
        for z in(l/2+.36,-l/2-.36):o=A3((s*(w/2+sp),y-h*sp/(w/2),z))-n*.14;m.trave((M@np.r_[o,1])[:3],(M@np.r_[A3((0,y+h,z))-n*.14,1])[:3],.10,.24,None,'bruno',Rm@n,1,.01,0)
    m.cylm('ferro','carbone',.11,l+.9,8,M@T(0,y+h+.02,-l/2-.45,0,1,90),cap=False)
    if m.d:return
    k=int(l//.55)
    for i in range(k):
        z=-l/2+(i+.5)*l/k;Q=M@T(0,y+h+.08,z)
        if i%7==3:m.tornio('ferro','oro',[(.06,0),(.03,.5),(.10,.62),(.03,.76),(0,1.15)],6,Q)
        else:m.trave((0,0,0),(0,.34,0),.02,.05,Q,'carbone',(0,0,1),1,.003,0,'ferro');m.tubo('ferro','carbone',[(0,.20+.09*sin(b),.16*cos(b)) for b in(0,60,120,180)],.012,4,Q)
def timpano(m,w,y,h,z,M,mat=PC,cima=True):
    """frontone pieno (due facce a z +-.5) con la cimasa di pietra a gradoni"""
    for s in(1,-1):
        P=[(-w/2,y,z+s*.5),(w/2,y,z+s*.5),(0,y+h,z+s*.5)];uo=m.caso();m.v(PI[0],P,[(0,0,s)]*3,[(uo[0]+s*p[0],uo[1]-p[1]) for p in P],[0,1,2] if s>0 else [0,2,1],M,[(1,.8,.95,.5)]*3,PI[1])
    m.colmesh([[-w/2,y,z],[w/2,y,z],[0,y+h,z]],[0,1,2,0,2,1],M);L=math.hypot(w/2,h);a=math.degrees(math.atan2(h,w/2));n=max(1,int(L/(.95 if not m.d else 6)))
    for s in(1,-1):
        for i in range(n):t=(i+.5)/n;m.blocco(L/n-.015,.30,1.34,M@T(s*w/2*(1-t),y+h*t+.05,z,0,1,0,-s*a),*LI,.03,.006,(1,.7,.6))
        m.blocco(1.1,.9,1.4,M@T(s*(w/2+.1),y-.55,z),*LI,.03,.006,(1,.7,.6))
    if cima and not m.d:m.blocco(.7,.5,.9,M@T(0,y+h+.15,z),*LI,.03,.005);m.tornio(*LI,[(.22,.6),(.12,.8),(.24,1.05),(.10,1.3),(.06,2.0),(0,2.05)],8,M@T(0,y+h,z));m.blocco(.9,.14,.14,M@T(0,y+h+1.55,z),*LI,.02,.003)
def portale(m,M,w,h,sp=.5):
    """portale strombato: quattro archi uno dentro l'altro con le loro colonnine; z=0 filo del muro"""
    modana(m,M,w,h,[(1.30,-.02),(1.30,.32),(1.12,.50),(.98,.50),(.92,.30),(.70,.30),(.70,.12),(.48,.12),(.48,-.06),(.26,-.06),(.26,-.26),(0,-.26),(0,-sp)],n=9)
    H=h-w*.866
    for d,z in((.81,.40),(.59,.21),(.37,.03),(.13,-.16)):
        if m.d:break
        m.tubo(*LI,[(x,y,z) for x,y in og(w,h,d,9)][1:-1],.085,7,M)
        for s in(1,-1):Q=M@T(s*(w/2+d),0,z);m.cylm(*LI,.075,H-.35,8,Q@T(0,.2,0));m.tornio(*LI,[(.15,0),(.15,.12),(.10,.17),(.11,.22),(.075,.26)],8,Q);m.tornio(*LI,[(.075,H-.42),(.10,H-.34),(.16,H-.12),(.17,H),(.17,H+.05)],8,Q)
def sala(m,w,l,h,ht,M,baie,fw=2.0,fh=8,porta=False,contraff=True,dietro=True,ingresso_h=6.5,vet='vetroGot'):
    """navata: muri spessi un metro con le finestre bucate davvero, contrafforti con pinnacoli, frontoni col rosone; ingresso su +z"""
    yw=h-fh-1.4;xs=[-l/2+(i+.5)*l/baie for i in range(baie)]
    for s in(1,-1):
        Q=M@T(s*w/2,0,0,90*s);bu=[(x-fw/2,x+fw/2,yw,yw+fh) for x in xs];m.parete(Q,-l/2-.5,l/2+.5,-6,h,bu,*PI,.5,0,h,0,passo=2.6);m.colbox(1,h+6,l,M@T(s*w/2,-6,0))
        with Dentro(m):m.parete(Q,-l/2+.5,l/2-.5,-.3,h+.7,bu,*PI,-.5,None,None,0,dentro=True,passo=2.6)
        for x in xs:
            F=Q@T(x,yw,0);pennacchi(m,F,fw,fh,.5);modana(m,F@T(0,0,.5),fw,fh,[(.36,-.02),(.36,.12),(.26,.20),(.16,.20),(.12,.04),(.10,-.16),(.02,-.22),(0,-.48)]);m.blocco(fw+.8,.24,.72,F@T(0,-.22,.34,0,1,-10),*LI,.03,.005,(1,.7,.7));vetrata(m,F,fw,fh,.02,0.);traforo(m,F,fw,fh,.03,.065)
            with Dentro(m):G=F@T(0,0,0,180);pennacchi(m,F,fw,fh,-.5,PI,True);modana(m,G@T(0,0,.5),fw,fh,[(.30,-.02),(.30,.08),(.20,.13),(.12,.13),(.08,0),(.05,-.2),(0,-.26),(0,-.48)]);m.blocco(fw+.7,.18,.62,G@T(0,-.17,.32),*LI,.03,.005);vetrata(m,G,fw,fh,.02,1.)
        k=int(l//.9);mensole(m,Q@T(0,h-.28,0),[(-l/2+(i+.5)*l/k,.5,0) for i in range(k)],.24,.42,.30);m.blocco(l+.6,.30,.95,Q@T(0,h-.28,.30),*LI,.03,0,(1,.7,.7))
        if contraff:
            for i in range(1,baie):zz=-l/2+i*l/baie;contrafforte(m,M@T(s*(w/2+.5),0,zz,90*s),h);m.colbox(1.7,h*.78,1,M@T(s*(w/2+1.2),0,zz))
    pw=4.2
    for zz,op in((l/2,porta),(-l/2,not dietro)):
        g=1 if zz>0 else -1;Q=M@T(0,0,zz,0 if g>0 else 180)
        if op:
            bu=[(-pw/2,pw/2,0,ingresso_h)];sw=(w-pw)/2;m.parete(Q,-w/2-.5,w/2+.5,-6,h,bu,*PI,.5,0,None,0,passo=2.6);pennacchi(m,Q,pw,ingresso_h,.5);portale(m,Q@T(0,0,.5),pw,ingresso_h)
            with Dentro(m):m.parete(Q,-w/2+.5,w/2-.5,-.3,h,bu,*PI,-.5,None,None,0,dentro=True,passo=2.6);pennacchi(m,Q,pw,ingresso_h,-.5,PI,True);modana(m,Q@T(0,0,-.5,180),pw,ingresso_h,[(.7,-.02),(.7,.16),(.5,.26),(.36,.26),(.30,.08),(.12,.08),(0,-.1),(0,-.5)],n=9)
            for s in(1,-1):m.colbox(sw+.5,h+6,1,M@T(s*(pw/2+sw/2+.25),-6,zz))
            m.colbox(pw,h-ingresso_h,1,M@T(0,ingresso_h,zz))
        else:
            m.parete(Q,-w/2-.5,w/2+.5,-6,h,(),*PI,.5,0,None,0,passo=2.6);m.colbox(w+1,h+6,1,M@T(0,-6,zz))
            with Dentro(m):m.parete(Q,-w/2+.5,w/2-.5,-.3,h,(),*PI,-.5,None,None,0,dentro=True,passo=2.6)
        timpano(m,w+1,h,ht,zz,M);R=min(2.9,w*.16);yr=h+ht*.24 if op else h-R-1.2;rosone(m,Q@T(0,yr,.5),R)
        with Dentro(m):rosone(m,Q@T(0,yr,-.5,180),R,True)
        if w>15 and op:
            for s in(1,-1):gotica(m,1.5,6.2,Q@T(s*5.9,7.6,.5));feritoia(m,Q@T(s*4.6,3.2,.5),1.5)
            m.blocco(w+1.3,.34,.42,Q@T(0,h-.35,.60),*LI,.03,0,(1,.7,.7))
    tetto(m,w+1,l,h,ht,M)
def _q(mat,q):
    t=Mesh();t.quad(mat,*q,uv=.5,two=True);return t
# ---------------------------------------------------------------- cortile, portico, interno della sala
def striscia(m,x0,x1,z0,z1,y=.03,bordo='xXzZ'):
    """pezzo di lastricato coi suoi cordoli"""
    m.faccia('lastre',(x0,y,z1),(x1,y,z1),(x1,y,z0),(x0,y,z0),None,'castello',[(1,.75,.80)]*4,(x0,-z1))
    for k,a,b,L,g in(('x',x0,(z0+z1)/2,z1-z0,90),('X',x1,(z0+z1)/2,z1-z0,90),('z',(x0+x1)/2,z0,x1-x0,0),('Z',(x0+x1)/2,z1,x1-x0,0)):
        if k in bordo:
            n=max(1,round(L/(.95 if not m.d else 5)))
            for i in range(n):m.blocco(L/n-.012,.24,.20,T(a,0,b,g)@T(-L/2+(i+.5)*L/n,y-.17+m.r.uniform(-.012,.012),0),*LI,.022,.008,(1,.5,.35))
def pavimenti(m):
    with Dentro(m):
        uo=(0,0);m.faccia('scacchi',(-8.6,.07,-8.8),(8.6,.07,-8.8),(8.6,.07,-54.6),(-8.6,.07,-54.6),None,'marmo',[(1,.8,1)]*4,uo)
        for s in(1,-1):m.blocco(.5,.05,45.6,T(s*8.25,.065,-31.7),*LI,.01,0,None,False)
    m.faccia('lastre',(-2.1,.05,-8.4),(2.1,.05,-8.4),(2.1,.05,-9.6),(-2.1,.05,-9.6),None,'castello')
    striscia(m,-26,26,-8.4,6.4,.03,'');striscia(m,-2.8,2.8,6.4,25.6,.03,'xX');striscia(m,-2.8,2.8,42.4,66.5,.03,'xX')
    for s in(1,-1):a,b=sorted((s*26,s*35));striscia(m,a,b,-3,47,.03,'');a,b=sorted((s*8.4,s*26));striscia(m,a,b,32.4,35.6,.03,'zZ')
    # anello attorno alla fontana
    k=16 if m.d else 48;P=[];U=[]
    for i in range(k+1):
        a=360*i/k
        for R in(4.3,8.6):P.append((R*sin(a),.04,34+R*cos(a)));U.append((R*sin(a),-34-R*cos(a)))
    I=[];[I.extend((2*i,2*i+1,2*i+3,2*i,2*i+3,2*i+2)) for i in range(k)];m.v('lastre',P,[(0,1,0)]*len(P),U,I,None,[(1,.75,.80,.5)]*len(P),'castello')
    for i in range(52 if not m.d else 0):
        a=360*i/52;x,z=8.6*sin(a),8.6*cos(a)
        if abs(x)<2.9 or abs(z)<1.7:continue
        m.blocco(1.0,.24,.20,T(x,-.13,34+z,a),*LI,.022,.008,(1,.5,.35))
def portico(m):
    """chiostro: colonnine binate, archi acuti, tetto a uno spiovente"""
    n,p=12,3.1;z0=8
    for s in(1,-1):
        X=s*27;Q=T(X,0,z0+n*p/2,90*s);L=n*p;bu=[(-L/2+i*p+.30,-L/2+(i+1)*p-.30,3.0,6.35) for i in range(n)];w=p-.6;h=3.35
        for z,d in((.26,False),(-.26,True)):m.parete(Q,-L/2-.4,L/2+.4,3.0,7.35,bu,*PI,z,None,7.3,0,dentro=d,passo=3)
        for b in bu:
            c=(b[0]+b[1])/2;F=Q@T(c,3.0,0)
            for g in(0,180):pennacchi(m,F@T(0,0,0,g),w,h,.26);modana(m,F@T(0,0,.26,g) if g==0 else F@T(0,0,-.26,180),w,h,[(.20,-.02),(.20,.06),(.12,.10),(.05,.06),(0,-.06),(0,-.26)],n=6)
        for i in range(n+1):
            K=Q@T(-L/2+i*p,0,0);m.colcyl(.4,4.5,K,6)
            for q in(.17,-.17):
                m.tornio(*LI,[(.24,0),(.24,.14),(.17,.20),(.19,.26),(.13,.34),(.125,2.55),(.16,2.62),(.24,2.86),(.27,3.0)],6 if m.d else 12,K@T(0,0,q))
            m.blocco(.62,.16,.86,K@T(0,2.92,0),*LI,.02,.004);m.blocco(.66,.22,.90,K@T(0,-.05,0),*LI,.02,.004,(1,.5,.5))
        m.blocco(L+1.2,.22,.78,Q@T(0,7.3,0),*LI,.02,0);e=A3((s*26.2,7.35,z0+L+.6)) if s>0 else A3((s*26.2,7.35,z0-.6));u=A3((0,0,-s));w_=A3((s*9.2,2.95,0));H=np.linalg.norm(w_)
        if s>0:o,u=A3((26.2,7.35,z0-.6)),A3((0,0,1))
        else:o,u=A3((-26.2,7.35,z0+L+.6)),A3((0,0,-1))
        m.corsi(o,u,w_/H,L+1.2,H,*AR,mult=3,spes=.022,passo=1.6)
        for i in range(0 if m.d else n+1):z=z0+i*p;m.trave((s*26.5,7.32,z),(s*35.3,10.1,z),.14,.18,None,'bruno',(0,1,0),2,.012,.006)
        m.faccia('assi',(s*26.4,7.40,z0),(s*26.4,7.40,z0+L),(s*35.3,10.25,z0+L),(s*35.3,10.25,z0),None,'bruno',None,None,False,True)
def arco_legno(m,M,a,b,c,w,h,n=6):
    """trave curva (Bezier quadratica) a pezzi"""
    n=3 if m.d else n;q=[tuple((1-t)**2*A3(a)+2*t*(1-t)*A3(c)+t*t*A3(b)) for t in np.linspace(0,1,n+1)]
    for p0,p1 in zip(q,q[1:]):m.trave(p0,p1,w,h,M,'bruno',(0,0,1),1,.02,.002)
def navata(m,SM):
    """colonne a fascio, boiserie e capriate a mensola sotto il cielo incantato"""
    for s in(1,-1):
        for i in range(9):
            z=-22.6+i*5.65;K=SM@T(s*8.32,0,z)
            for x,q,r in((0,0,.27),(-s*.10,.32,.12),(-s*.10,-.32,.12)):m.cylm(*LI,r,10.7,14 if r>.2 else 9,K@T(x,.3,q),cap=False);m.tornio(*LI,[(r+.14,0),(r+.14,.16),(r+.05,.24),(r+.07,.30),(r,.38)],14,K@T(x,0,q));m.tornio(*LI,[(r,10.6),(r+.05,10.68),(r+.03,10.76),(r+.16,11.15),(r+.20,11.3)],14,K@T(x,0,q))
            m.blocco(.95,.26,1.25,K@T(-s*.05,11.28,0),*LI,.03,.004);H=SM@T(0,0,z);X=lambda x:s*x
            m.trave((X(8.35),11.5,0),(X(8.35),17.3,0),.34,.34,H,'bruno',(0,0,1),1,.03);m.trave((X(8.5),13.9,0),(X(5.2),13.9,0),.36,.44,H,'bruno',(0,1,0),1,.04);m.trave((X(5.6),13.9,0),(X(5.6),17.6,0),.30,.30,H,'bruno',(0,0,1),1,.03)
            arco_legno(m,H,(X(8.2),11.7,0),(X(5.7),13.72,0),(X(7.9),13.5,0),.24,.30);arco_legno(m,H,(X(5.5),14.2,0),(0,17.35,0),(X(4.6),17.3,0),.24,.34,8);m.tornio('trave','bruno',[(0,13.05),(.10,13.15),(.17,13.35),(.12,13.5),(.20,13.62),(.20,13.7)],10,H@T(X(5.45),0,0))
        for x,y in((5.6,17.4),(8.35,17.2)):m.trave((s*x,y,-22.9),(s*x,y,22.9),.26,.26,SM,'bruno',(0,1,0),1,.03)
        # boiserie lungo i muri
        q=[(s*8.44,.07,22.5),(s*8.44,.07,-22.5),(s*8.44,3.15,-22.5),(s*8.44,3.15,22.5)];m.faccia('boiserie',*(q if s<0 else [q[1],q[0],q[3],q[2]]),SM,'boiserie',None,(0,3.15));m.trave((s*8.38,3.2,-22.5),(s*8.38,3.2,22.5),.16,.12,SM,'bruno',(0,1,0),1,.02);m.trave((s*8.40,.17,-22.5),(s*8.40,.17,22.5),.10,.26,SM,'bruno',(0,1,0),1,.02)
def stendardo(m,k,Q,w=1.5,h=3.7):
    """drappo con le pieghe, bordo d'oro e coda di rondine"""
    nx,ny=(2,2) if m.d else (12,8);P=[];U=[];N=[];se=m.r.random()*9
    f=lambda x,y:.05+.055*math.sin(x*7+se)*(.35+.65*y/h)+.02*math.sin(x*17+y*1.3+se)
    for j in range(ny+1):
        for i in range(nx+1):
            x,y=-w/2+w*i/nx,h*j/ny;t=y-(.55*(1-abs(x)/(w/2)) if j==ny else 0);P.append((x,h-t,f(x,t)));U.append((x+w/2,t));dx=(f(x+.01,t)-f(x-.01,t))/.02;N.append(unit((-dx,0,1)))
    I=[]
    for j in range(ny):
        for i in range(nx):a=j*(nx+1)+i;I+=[a,a+nx+1,a+nx+2,a,a+nx+2,a+1]
    m.v('velluto',P,N,U,I,Q,None,k);m.v('velluto',P,-A3(N),U,[I[i+[0,2,1][j]] for i in range(0,len(I),3) for j in range(3)],Q,None,k)
    if not m.d:
        for s in(1,-1):m.tubo('jacquard','oro',[(s*(w/2-.03),h-y,f(s*(w/2-.03),y)+.008) for y in np.linspace(0,h,9)],.022,4,Q)
        m.tubo('ferro','oro',[(-w/2-.18,h+.02,.07),(w/2+.18,h+.02,.07)],.035,8,Q);[m.tornio('ferro','oro',[(0,-.07),(.07,0),(.05,.06),(0,.12)],8,Q@T(s*(w/2+.18),h+.02,.07,0,1,0,-90*s)) for s in(1,-1)]
# ---------------------------------------------------------------- si rifa' tutto il castello
def corpo(d):
    out={};G=dict(globals());G['Mesh']=lambda n='m':Muratore(n,7,d) if n!='m' else kit.Mesh(n);G['write']=lambda p,l,*a,**k:out.__setitem__(os.path.basename(p)[:-4],l);G['r_']=random.Random(9);G['load']=kit.load
    s=open(SRC).read();s=s[s.index("E_=Mesh('esterno')"):]
    def cambia(a,b,z):
        nonlocal s;i=s.index(a);j=s.index(b,i);s=s[:i]+z+s[j:]
    cambia("for s in(1,-1):\n    for i in range(7):\n        z=8+i*6.2","for i in range(5):m.box('pietraC',9","portico(m)\n")
    cambia("m.box('lastrico',18","# cortile","pavimenti(m)\n")
    cambia("for s in(1,-1):\n    for k in range(6):\n        a0,a1=k*15","I_.colors.update","navata(m,SM)\nfor s in(1,-1):\n    for i in range(1,8):\n        z=-22.6+i*5.65;stendardo(m,['notturno','viola','rosso'][i%3],loc(s*7.85,6.6,z,-90*s))\n")
    cambia("m.quad('stendA',*[loc(*p)[:3,3] for p in((-1.3,.09,22)","# Specchio","tappeto(m,loc)\n")
    exec(compile(s,SRC,'exec'),G);return out
def tappeto(m,loc):
    uo=(0,0);M=loc(0,0,0)
    m.faccia('velluto',(-1.3,.082,22),(1.3,.082,22),(1.3,.082,-14),(-1.3,.082,-14),M,'notturno',None,uo)
    for s in(1,-1):a,b=sorted((s*1.3,s*1.12));m.faccia('jacquard',(a,.086,22),(b,.086,22),(b,.086,-14),(a,.086,-14),M,'oro',None,uo)
def invecchia(m,terra=0.,chiuso=False,forza=1.):
    """sporco al piede, colature sotto i cornicioni, muschio dove resta l'umido; al chiuso quasi niente"""
    for i,(P,N,U,I) in enumerate(m.p.get('strati',[])):
        C=m.vc['strati'][i];y=P[:,1]-terra;l=int(m.w2['strati'][i][0])
        if chiuso or C[0,2]>1.5:C[:,2]=1;C[:,1]=np.minimum(C[:,1],1-.30*np.exp(-np.maximum(y,0)/1.2));continue
        k=forza;su=np.clip(N[:,1],0,1);pav=l==ST['lastre'];C[:,1]=np.minimum(C[:,1],np.clip(1-k*(.55*np.exp(-np.maximum(y,0)/2.2)+.16*(l==ST['liscia'])+.12),.15,1)) if not pav else C[:,1];C[:,2]=np.minimum(C[:,2],np.clip(1-k*(.62*np.exp(-np.maximum(y,0)/1.3)+.30*su*(l!=ST['ferro'])+.05),0,1)) if not pav else C[:,2]
        h=np.ptp(P[:,1])
        if h>5:t=(P[:,1]-P[:,1].min())/h;C[:,1]=np.minimum(C[:,1],1-.40*k*np.clip((t-.6)/.4,0,1))
    return m
def zona(c):
    x,z=c[0],c[2]
    return 'porta' if z>52 else 'mastio' if z<-57 else 'sala' if abs(x)<13.5 and z<-4 else 'est' if x>13.5 else 'ovest' if x<-13.5 else 'corte'
def spezza(m,suf):
    """un nodo per zona: la scheda video scarta quelle fuori vista"""
    o={}
    for k,l in m.p.items():
        for a,c,g,w in zip(l,m.vc[k],m.tg[k],m.w2[k]):
            n=zona((a[0].min(0)+a[0].max(0))/2)
            if n not in o:o[n]=Muratore(n+suf);o[n].colors=m.colors
            o[n].raw(k,*a,None,c,g,w)
    return o
def rampicanti(m):
    raggio=lambda r:(lambda y:r+(.92 if y<1.2 else .92-.67*(y-1.2)/1.4 if y<2.6 else .25-.25*(y-2.6)/1.6 if y<4.2 else 0))
    for i,(x,z,r,a,h,l) in enumerate(((-9.5,70,5.2,205,10,4.),(9.5,70,5.2,140,7,3.),(-14.5,-7,3.2,25,13,3.),(14.5,-7,3.2,-60,6,3.),(-47,-14,5.4,60,14,5.),(46,-20,5.4,-70,9,4.),(-50,50,4.6,140,8,4.),(50,50,4.6,-140,12,4.),(-9.5,70,5.2,5,14,5.),(9.5,70,5.2,-35,5,3.),(-66,8,4.6,-60,11,5.),(33,-52,6.2,10,16,5.))):rampicante(m,sup_tonda(x,z,raggio(r),a),h,l,int(34*h),i,.85,3+i%4)
    for i,(x,z,a,h,l) in enumerate(((-6.4,-8.35,0,9.,2.4),(7.4,-8.35,0,6.,1.8),(-32,60.6,-30,7,5),(33,60.4,30,9,6),(-59,29,-68,8,6),(59.5,29,68,6.5,5))):rampicante(m,sup_piana(x,z,a),h,l,int(36*h),40+i,.85,4)
if __name__=='__main__':
    A,B=corpo(0),corpo(1);E0,I0=A['castello'];E1,_=B['castello'];n=[];I=E0.col
    rampicanti(E0);rampicanti(E1)
    q0,q1=[spezza(invecchia(rinnova(e,TAB,2.,e.d)),f'_{e.d}') for e in(E0,E1)];l=[]
    for k in q0:l+=[q0[k],q1[k]];print(k,q0[k].tris(),q1[k].tris(),sorted(set(q0[k].p)-{'strati'}))
    l[0].col=I;i=invecchia(rinnova(I0,TAB,2.,0,'interno'),0,True);l.append(i);print('interno',i.tris(),sorted(set(i.p)-{'strati'}));write(O+'castello.glb',l)
    for k in A:
        if k=='castello':continue
        l=[]
        for a,b in zip(A[k],B[k]):
            x=invecchia(rinnova(a,TAB,2.,0,a.name+'_0' if k=='cancello' else a.name),0,k=='specchio');l.append(x)
            if k=='cancello':l.append(invecchia(rinnova(b,TAB,2.,1,b.name+'_1')));l[-1].col=[]
            print(k,x.tris(),b.tris(),sorted(set(x.p)-{'strati'}))
        write(O+k+'.glb',l)
