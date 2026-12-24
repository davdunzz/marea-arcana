"""Astralba, la scuola di magia: castello originale costruito per procedura. +z guarda il cancello."""
from kit import *
import random
O='/home/claude/marea-arcana/assets/models/castello/';PC='pietraCastello';r_=random.Random(9)
sin=lambda a:math.sin(math.radians(a));cos=lambda a:math.cos(math.radians(a))
def gotica(m,w,h,M,vetro='vetroGot',prof=.35):
    """finestra ogivale: vetro acceso, cornice in pietra. Origine in basso al centro, guarda +z"""
    n=7;H=h-w*.85;pr=[(-w/2,0),(w/2,0)]
    arc=[(w/2-w*(1-math.cos(math.radians(60*i/n))),H+w*math.sin(math.radians(60*i/n))) for i in range(n+1)];pts=[(w/2,0)]+arc+[(-x,y) for x,y in arc[::-1][1:]]+[(-w/2,0)]
    top=max(y for x,y in pts);P=[[0,h*.4,.03]]+[[x,y,.03] for x,y in pts];I=[]
    for i in range(len(pts)-1):I+=[0,i+1,i+2]
    m.raw(vetro,P,[[0,0,1]]*len(P),[[x/w+.5,1-y/top] for x,y,_ in P],I,M)
    for i in range(len(pts)-1):
        (x0,y0),(x1,y1)=pts[i],pts[i+1];cx,cy=0,h*.4
        def out(x,y):
            d=math.hypot(x-cx,(y-cy)*.6) or 1;return x+(x-cx)/d*.28,y+max((y-cy)*.6/d,0)*.32
        a,b=out(x0,y0),out(x1,y1);m.quad('pietraC',[x0,y0,prof],[a[0],a[1],prof],[b[0],b[1],prof],[x1,y1,prof],.5) if False else None
        q=[[x0,y0,prof],[a[0],a[1],prof],[b[0],b[1],prof],[x1,y1,prof]];m.add(_q('pietraC',q),M)
        m.add(_q('pietraC',[[x0,y0,0],[x0,y0,prof],[x1,y1,prof],[x1,y1,0]]),M);m.add(_q('pietraC',[[a[0],a[1],prof],[a[0],a[1],-.05],[b[0],b[1],-.05],[b[0],b[1],prof]]),M)
    m.box('pietraC',w+.9,.28,prof+.25,M@T(0,-.28,.1),.5);m.box('pietraC',.10,h*.93,.14,M@T(0,0,.1),.5)
def _q(mat,q):
    t=Mesh();t.quad(mat,*q,uv=.5,two=True);return t
def merli(m,L,M,p=2.0):
    n=max(1,int(L//p))
    for i in range(n):m.box(PC,p*.55,1.0,.6,M@T(-L/2+(i+.5)*L/n,0,0),.5)
def torre(m,x,z,r,h,cono,y0=-6,fin=3,col=True,balcone=True,seg=20,mat='TegoleBlu',svaso=.6,bandiera=False):
    M=T(x,0,z);m.lathe(PC,[(r+1.0,y0),(r+.9,1.2),(r+.25,2.4),(r,3.2),(r*.97,h-3)],seg,M,.5)
    m.lathe('pietraC',[(r*.97,h-3),(r+svaso,h-1.4),(r+svaso,h-1.0)],seg,M,.5);m.lathe(PC,[(r+svaso,h-1.0),(r+svaso,h+2.2)],seg,M,.5)
    for y in(h*.33,h*.66):m.lathe('pietraC',[(r*.98+.0,y-.25),(r*.98+.22,y-.12),(r*.98+.22,y+.12),(r*.98,y+.25)],seg,M,.5)
    R=r+svaso+.55;m.lathe(mat,[(R,h+1.9),(R*.86,h+2.6),(R*.55,h+2.2+cono*.36),(R*.27,h+2.2+cono*.68),(.12,h+2.2+cono)],seg,M,.45);m.lathe('pietraC',[(R,h+1.9),(r+svaso-.1,h+1.6)],seg,M,.5)
    m.lathe('oroP',[(0,h+cono+1.9),(.3,h+cono+2.3),(.12,h+cono+2.8),(.05,h+cono+4.4),(0,h+cono+4.5)],8,M)
    lv=max(1,int((h-6)//8))
    for i in range(lv):
        for k in range(fin):
            a=k*360/fin+i*47+x*3;y=5+i*(h-8)/lv;rr=r*.985
            gotica(m,min(1.25,r*.32),3.1,T(x+rr*sin(a)*.985,y,z+rr*cos(a)*.985,a),prof=.28)
    for k in range(max(5,int(r*1.3))):
        a=k*360/max(5,int(r*1.3));gotica(m,.7,1.5,T(x+(r+svaso)*sin(a)*.985,h-.6,z+(r+svaso)*cos(a)*.985,a),prof=.16)
    if bandiera:
        m.box('ferro',.06,4,.06,M@T(0,h+cono+4,0));m.quad('stendA',*[(M@np.array([*p,1]))[:3] for p in((.05,h+cono+6.3,0),(2.6,h+cono+6.0,.3),(2.6,h+cono+7.4,.3),(.05,h+cono+7.9,0))],uv=.4,two=True)
    if col:m.colcyl(r+.5,h+3-y0,T(x,y0,z),14)
def muro(m,x0,z0,x1,z1,h,sp=1.8,merl=True,y0=-7):
    L=math.hypot(x1-x0,z1-z0);a=math.degrees(math.atan2(x1-x0,z1-z0))-90;M=T((x0+x1)/2,0,(z0+z1)/2,a)
    m.box(PC,L,h-y0,sp,M@T(0,y0,0),.5);m.colbox(L,h-y0+1.2,sp,M@T(0,y0,0));m.box('pietraC',L,.35,sp+.7,M@T(0,h-.2,0),.5);n=max(1,int(L//7))
    if merl:merli(m,L,M@T(0,h+.1,sp/2),2.2);merli(m,L,M@T(0,h+.1,-sp/2),2.2)
    for i in range(n):
        for s in(1,-1):
            X=-L/2+(i+.5)*L/n;m.box(PC,1.1,h*.72,.9,M@T(X,0,s*(sp/2+.4)),.5);m.add(_q(PC,[[X-.55,h*.72,s*(sp/2+.85)],[X+.55,h*.72,s*(sp/2+.85)],[X+.55,h*.86,s*sp/2],[X-.55,h*.86,s*sp/2]]),M)
def tetto(m,w,l,y,h,M,mat='TegoleBlu',sp=.9):
    for s in(1,-1):
        a,b=[s*(w/2+sp),y-h*sp/(w/2),l/2+.4],[s*(w/2+sp),y-h*sp/(w/2),-l/2-.4];c,d=[0,y+h,-l/2-.4],[0,y+h,l/2+.4];q=[a,b,c,d] if s>0 else [b,a,d,c]
        t=Mesh();L=l+.8;W=math.hypot(w/2+sp,h*(1+sp/(w/2)));n=np.array([s*h,w/2,0.]);n/=np.linalg.norm(n);t.raw(mat,q,[n]*4,[[0,W*.45],[L*.45,W*.45],[L*.45,0],[0,0]],[0,1,2,0,2,3]);m.add(t,M);m.colmesh([a,b,c,d],[0,1,2,0,2,3,0,2,1,0,3,2],M)
    m.box('pietraC',.4,.45,l+1,M@T(0,y+h-.15,0),.5)
    for i in range(int(l//4)):m.cyl('oroP',.05,1.1,5,M@T(0,y+h+.2,-l/2+2+i*4),r2=0,cap=False)
def timpano(m,w,y,h,z,M,mat=PC):
    t=Mesh()
    for s in(1,-1):t.raw(mat,[[-w/2,y,z],[w/2,y,z],[0,y+h,z]],[[0,0,s]]*3,[[-w/4,-y/2],[w/4,-y/2],[0,-(y+h)/2]],[0,1,2] if s>0 else [0,2,1])
    m.add(t,M);m.colmesh([[-w/2,y,z],[w/2,y,z],[0,y+h,z]],[0,1,2,0,2,1],M)
def sala(m,w,l,h,ht,M,baie,fw=2.0,fh=8,porta=False,contraff=True,dietro=True,ingresso_h=6.5,vet='vetroGot'):
    """navata con muri spessi 1 m, finestre ogivali, contrafforti; ingresso su +z"""
    for s in(1,-1):
        m.box(PC,1,h+6,l,M@T(s*w/2,-6,0),.5);m.colbox(1,h+6,l,M@T(s*w/2,-6,0));m.box('pietraC',1.5,.4,l+.4,M@T(s*w/2,h-.2,0),.5)
        for i in range(baie):
            z=-l/2+(i+.5)*l/baie
            gotica(m,fw,fh,M@T(s*(w/2+.5),h-fh-1.4,z,90*s),vet);gotica(m,fw,fh,M@T(s*(w/2-.5),h-fh-1.4,z,-90*s),vet)
            if contraff:
                zz=-l/2+i*l/baie
                if i:
                    m.box(PC,1.7,h*.78,1.0,M@T(s*(w/2+1.2),0,zz),.5);m.colbox(1.7,h*.78,1,M@T(s*(w/2+1.2),0,zz));m.box('pietraC',1.9,.3,1.2,M@T(s*(w/2+1.2),h*.78,zz),.5);m.cyl(PC,.62,2.4,4,M@T(s*(w/2+1.5),h*.78+.3,zz,45),.5,r2=0,cap=False,smooth=False)
    for zz,op in((l/2,porta),(-l/2,not dietro)):
        if op:
            pw=4.2;sw=(w-pw)/2
            for s in(1,-1):m.box(PC,sw+.5,h+6,1,M@T(s*(pw/2+sw/2+.25),-6,zz),.5);m.colbox(sw+.5,h+6,1,M@T(s*(pw/2+sw/2+.25),-6,zz))
            m.box(PC,pw,h-ingresso_h,1,M@T(0,ingresso_h,zz),.5);m.colbox(pw,h-ingresso_h,1,M@T(0,ingresso_h,zz));m.box(PC,pw,6,1,M@T(0,-6,zz),.5)
            for q in(.55,-.55):
                N=10
                for i in range(N):
                    a0,a1=i*180/N,(i+1)*180/N;R0,R1=pw/2,pw/2+.7;c=ingresso_h-pw/2
                    m.add(_q('pietraC',[[R0*cos(a0),c+R0*sin(a0),zz+q],[R1*cos(a0),c+R1*sin(a0),zz+q],[R1*cos(a1),c+R1*sin(a1),zz+q],[R0*cos(a1),c+R0*sin(a1),zz+q]]),M)
                    m.add(_q(PC,[[R0*cos(a0),c+R0*sin(a0),zz+q*.9],[R0*cos(a0),ingresso_h+.02,zz+q*.9],[R0*cos(a1),ingresso_h+.02,zz+q*.9],[R0*cos(a1),c+R0*sin(a1),zz+q*.9]]),M)
                for s in(1,-1):m.box('pietraC',.7,ingresso_h-pw/2,.3,M@T(s*(pw/2+.35),0,zz+q),.5)
        else:m.box(PC,w+1,h+6,1,M@T(0,-6,zz),.5);m.colbox(w+1,h+6,1,M@T(0,-6,zz))
        timpano(m,w+1,h,ht,zz+(.49 if zz>0 else -.49),M);timpano(m,w+1,h,ht,zz-(.49 if zz>0 else -.49),M)
        gotica(m,min(4.2,w*.3),min(6.5,ht*.75),M@T(0,h-.6 if op else h-3.5,zz+(.5 if zz>0 else -.5),0 if zz>0 else 180),'vetroRosa' if vet=='vetroGot' else vet)
        gotica(m,min(4.2,w*.3),min(6.5,ht*.75),M@T(0,h-.6 if op else h-3.5,zz-(.5 if zz>0 else -.5),180 if zz>0 else 0),'vetroRosa' if vet=='vetroGot' else vet)
    tetto(m,w+1,l,h,ht,M)
E_=Mesh('esterno');E_.colors.update({'oroP':[.80,.55,.16,1],'stendA':[.10,.20,.48,1]});I_=Mesh('interno');I_.colors.update(E_.colors)
m=E_
# recinto e corpo d'ingresso
torre(m,-9.5,70,5.2,24,14,bandiera=True);torre(m,9.5,70,5.2,24,14,bandiera=True)
m.box(PC,10,9,5,T(0,8,70),.5);m.colbox(10,12,5,T(0,8,70));merli(m,10,T(0,17,72.2));m.box('pietraC',10.4,.5,5.4,T(0,16.6,70),.5)
for zz in(72.52,67.48):
    N=14;s=1 if zz>70 else -1
    for i in range(N):
        a0,a1=i*180/N,(i+1)*180/N;R0,R1=3.6,4.4;c=4.6;m.add(_q('pietraC',[[R0*cos(a0),c+R0*sin(a0),zz+s*.12],[R1*cos(a0),c+R1*sin(a0),zz+s*.12],[R1*cos(a1),c+R1*sin(a1),zz+s*.12],[R0*cos(a1),c+R0*sin(a1),zz+s*.12]]));m.add(_q(PC,[[R0*cos(a0),c+R0*sin(a0),zz],[5*cos(a0),8.2,zz],[5*cos(a1),8.2,zz],[R0*cos(a1),c+R0*sin(a1),zz]]))
for i in range(14):a0,a1=i*180/14,(i+1)*180/14;m.add(_q(PC,[[3.6*cos(a0),4.6+3.6*sin(a0),72.5],[3.6*cos(a1),4.6+3.6*sin(a1),72.5],[3.6*cos(a1),4.6+3.6*sin(a1),67.5],[3.6*cos(a0),4.6+3.6*sin(a0),67.5]]))
gotica(m,2.4,4.6,T(0,10.6,72.5),'vetroRosa')
P=[(-14,69),(-50,50),(-66,8),(-52,-42),(-20,-74)]
for s in(1,-1):
    for i in range(4):(a,b),(c,d)=P[i],P[i+1];muro(m,s*a,b,s*c,d,11 if i<3 else 14)
    for i,(x,z) in enumerate(P[1:4]):torre(m,s*x,z,4.6,20+i*3,12+i*2)
# mastio e torri maggiori
torre(m,0,-72,10.5,66,34,fin=5,bandiera=True,seg=28,svaso=1.2)
for a in(35,145,215,325):torre(m,11.2*sin(a),-72+11.2*cos(a),2.4,60,13,y0=38,fin=1,col=False,seg=12,svaso=.35)
for a in(90,270,0):m.lathe('pietraC',[(0,35),(1.2,37),(2.6,38.4)],12,T(11.2*sin(a),0,-72+11.2*cos(a)),.5) if False else None
for a in(35,145,215,325):m.lathe('pietraC',[(.1,33.5),(1.3,36),(3.1,38.4)],12,T(11.2*sin(a),0,-72+11.2*cos(a)),.5)
torre(m,-33,-46,7.2,50,24,fin=4,seg=24);torre(m,-33+7.6,-46+3.4,2.2,40,10,y0=24,fin=1,col=False,seg=12,svaso=.3);m.lathe('pietraC',[(.1,20.5),(1.2,22.6),(2.8,24.4)],12,T(-25.4,0,-42.6),.5)
torre(m,33,-52,6.2,42,22,fin=4,seg=22);torre(m,46,-20,5.4,30,17,fin=3);torre(m,-47,-14,5.4,34,18,fin=3);torre(m,-14.5,-7,3.2,27,13,fin=2,seg=16);torre(m,14.5,-7,3.2,27,13,fin=2,seg=16)
# ponti sospesi tra le torri
def passaggio(x0,z0,x1,z1,y):
    L=math.hypot(x1-x0,z1-z0);M=T((x0+x1)/2,y,(z0+z1)/2,math.degrees(math.atan2(x1-x0,z1-z0)));m.box(PC,3,3.6,L,M,.5);tetto(m,3.2,L,3.6,2.4,M,sp=.35);n=int(L//3.4)
    for i in range(n):
        for s in(1,-1):gotica(m,.8,2.2,M@T(s*1.5,.7,-L/2+(i+.5)*L/n,90*s),prof=.15)
    N=12
    for i in range(N):
        t0,t1=i/N*2-1,(i+1)/N*2-1;f=lambda t:-1.2-3.6*t*t
        for s in(1,-1):m.add(_q(PC,[[s*1.5,f(t0),t0*L/2],[s*1.5,f(t1),t1*L/2],[s*1.5,0,t1*L/2],[s*1.5,0,t0*L/2]]),M)
        m.add(_q(PC,[[-1.5,f(t0),t0*L/2],[1.5,f(t0),t0*L/2],[1.5,f(t1),t1*L/2],[-1.5,f(t1),t1*L/2]]),M)
passaggio(-28,-52,-9,-66,30);passaggio(28,-56,9,-67,26);passaggio(33,-46,45,-25,20);passaggio(-34,-39,-45,-19,24)
# Sala Grande: 18 x 46, ingresso verso il cortile
SM=T(0,0,-32);sala(m,18,46,17,13,SM,8,2.1,9.5,porta=True)
# ala della biblioteca (dietro a destra) e ala degli alloggi (a sinistra), chiuse
sala(m,11,30,12,8,T(27,0,-24,70),5,1.7,6.5);sala(m,11,30,12,8,T(-28,0,-22,-70),5,1.7,6.5);sala(m,9,24,10,6.5,T(40,0,22,8),4,1.5,5.5);sala(m,9,24,10,6.5,T(-42,0,24,-8),4,1.5,5.5)
# portico del cortile e gradinata
for s in(1,-1):
    for i in range(7):
        z=8+i*6.2;x=s*27;m.cyl('pietraC',.38,4.2,10,T(x,0,z),.5);m.box('pietraC',1,.35,1,T(x,4.2,z),.5);m.colcyl(.4,4.5,T(x,0,z),6)
        if i<6:
            for k in range(8):a0,a1=k*22.5,(k+1)*22.5;q=lambda a,R:[x,4.5+R*.8*sin(a),z+3.1-R*cos(a)];m.add(_q('pietraC',[q(a0,2.7),[x,7.2,z+3.1-2.75*cos(a0)*1.12],[x,7.2,z+3.1-2.75*cos(a1)*1.12],q(a1,2.7)]))
    m.box('pietraC',.8,.5,38.5,T(s*27,7.1,26.6),.5);m.add(_q('TegoleBlu',[[s*26.3,7.3,7.4],[s*26.3,7.3,45.8],[s*33,9.6,45.8],[s*33,9.6,7.4]]))
for i in range(5):m.box('pietraC',9-i*.0,.2,3.4-i*.6,T(0,-.02+i*.2-.98+.8,-6.9-i*.3+.0),.5) if False else None
m.box('lastrico',18,.18,46,T(0,-.02,-32),.4,faces='Y');m.box('lastrico',46,.21,60,T(0,-.06,34),.35,faces='Y')
# cortile
m.lathe(PC,[(4.4,-1),(4.4,.75),(3.9,.75),(3.9,.2),(0,.2)],16,T(0,0,34),.5);m.lathe('acquaFonte',[(3.9,.58),(0,.58)],24,T(0,0,34));m.lathe('pietraC',[(1.6,.1),(1.3,1.0),(1.1,1.2),(1.1,1.7),(1.35,1.9),(0,1.9)],16,T(0,0,34),.5);m.colcyl(4.4,.8,T(0,0,34),14);m.colcyl(1.4,5,T(0,0,34),8)
# interno della Sala Grande
m=I_
def loc(x,y,z,a=0):return SM@T(x,y,z,a)
m.quad('soffitto',*[loc(*p)[:3,3] for p in((-8.6,17.6,22.6),(-8.6,17.6,-22.6),(8.6,17.6,-22.6),(8.6,17.6,22.6))],uv=.05)
for s in(1,-1):
    for k in range(6):
        a0,a1=k*15,(k+1)*15;R=4.2;c=lambda a:[s*(8.5-R+R*cos(a)),13.4+R*sin(a)]
        for i in range(9):
            z=-22.6+i*5.65
            (x0,y0),(x1,y1)=c(a0),c(a1);M=SM;t=Mesh();t.tube('legnoS',[[x0,y0,z],[x1,y1,z]],.24,6);m.add(t,M)
    for i in range(9):
        z=-22.6+i*5.65;m.cyl('pietraC',.32,13.4,8,loc(s*8.35,0,z),.5)
        if 0<i<8:
            q=loc(s*7.95,6.2,z,-90*s);k=['stendA','stendV','stendO'][i%3];m.quad(k,*[(q@np.array([*p,1]))[:3] for p in((-.75,0,.05),(.75,0,.05),(.75,3.6,.05),(-.75,3.6,.05))],uv=.3,two=True);m.box('oroP',1.7,.08,.08,q@T(0,3.6,.05))
I_.colors.update({'stendA':[.08,.16,.42,1],'stendV':[.30,.10,.42,1],'stendO':[.68,.42,.08,1],'cera':[.94,.89,.76,1]})
kit_t=load('/home/claude/marea-arcana/assets/models/oggetti/tavolone.glb')
for x in(-5.4,-1.9,1.9,5.4) if False else (-5.2,0-.0,5.2):
    if x==0:continue
    for i in range(6):
        z=16-i*4.9;m.box('legnoC',1.35,.10,4.86,loc(x,.78,z),.6);m.box('legnoS',.9,.7,.14,loc(x,.08,z+1.9),.6);m.box('legnoS',.9,.7,.14,loc(x,.08,z-1.9),.6)
        for s in(1,-1):m.box('legnoS',.42,.09,4.8,loc(x+s*1.15,.46,z),.6);[m.box('legnoS',.34,.4,.1,loc(x+s*1.15,.06,z+q),.6) for q in(-1.8,1.8)]
        for q in range(5):
            zz=z-2+q*.95;m.lathe('oroP',[(0,0),(.12,.005),(.15,.02)],10,loc(x+r_.choice([-.42,.42]),.885,zz));
            if r_.random()<.6:m.lathe('oroP',[(.05,0),(.012,.03),(.012,.09),(.045,.13),(.05,.19)],8,loc(x+r_.uniform(-.2,.2),.88,zz+.3))
    m.colbox(2.8,.9,29.5,loc(x,0,16-2.5*4.9))
m.box('pietraC',16.6,.35,8,loc(0,0,-18.6),.5);m.colbox(16.6,.35,8,loc(0,0,-18.6));m.box('pietraC',9,.18,1,loc(0,0,-14.2),.5);m.colbox(9,.18,1,loc(0,0,-14.2))
m.box('legnoC',11,.10,1.3,loc(0,1.13,-19.2),.6);m.box('legnoS',10.6,.72,.9,loc(0,.38,-19.2),.6);m.colbox(11,.9,1.3,loc(0,.35,-19.2))
m.quad('stendA',*[loc(*p)[:3,3] for p in((-1.3,.09,22),(1.3,.09,22),(1.3,.09,-14),(-1.3,.09,-14))],uv=.4)
# Specchio delle Maree: cornice; il vetro e' un nodo a parte
S_=Mesh('specchio');S_.colors['oroP']=[.80,.55,.16,1];N=28;p=lambda a,R,k=1.35:[R*cos(a),2.6+R*k*sin(a),0]
for i in range(N):
    a0,a1=i*360/N,(i+1)*360/N;S_.raw('specchioMare',[[0,2.6,0],p(a0,1.45),p(a1,1.45)],[[0,0,1]]*3,[[.5,.5]]+[[.5+.5*cos(a),.5-.5*sin(a)] for a in(a0,a1)],[0,1,2])
S_.tube('oroP',[p(a,1.55) for a in range(0,361,10)],.12,8);S_.tube('oroP',[p(a,1.78) for a in range(0,361,10)],.05,6)
for a in range(0,360,30):S_.lathe('oroP',[(0,-.1),(.09,0),(0,.16)],6,T(*p(a,1.78)))
S_.box('pietraC',3.4,.5,1.1,T(0,0,0),.5);S_.box('oroP',.18,.7,.18,T(-.9,.4,0));S_.box('oroP',.18,.7,.18,T(.9,.4,0));S_.colbox(3.4,4.8,.7)
write(O+'castello.glb',[E_,I_]);write(O+'specchio.glb',[S_]);print('esterno',E_.tris(),'interno',I_.tris())
# segmento del ponte del cancello (11 m)
b=Mesh('ponte_seg');b.box(PC,5.4,.7,11,T(0,-.7,0),.5);b.colbox(5.4,.7,11.05,T(0,-.7,0))
for s in(1,-1):
    b.box(PC,.5,1.1,11,T(s*2.5,0,0),.5);b.colbox(.5,1.3,11.05,T(s*2.5,0,0));b.box('pietraC',.7,.2,11,T(s*2.5,1.1,0),.5);b.box(PC,.9,2.0,.9,T(s*2.5,0,5.5-.45),.5);b.cyl('pietraC',.5,.7,4,T(s*2.5,2.0,5.05,45),r2=0,cap=False,smooth=False)
    for i in range(10):
        t0,t1=i/10*2-1,(i+1)/10*2-1;f=lambda t:-1.6-5.2*(1-math.sqrt(max(0,1-t*t*.98)));b.add(_q(PC,[[s*2.7,f(t0),t0*5.5],[s*2.7,f(t1),t1*5.5],[s*2.7,-.6,t1*5.5],[s*2.7,-.6,t0*5.5]]))
for i in range(10):t0,t1=i/10*2-1,(i+1)/10*2-1;f=lambda t:-1.6-5.2*(1-math.sqrt(max(0,1-t*t*.98)));b.add(_q(PC,[[-2.7,f(t0),t0*5.5],[2.7,f(t0),t0*5.5],[2.7,f(t1),t1*5.5],[-2.7,f(t1),t1*5.5]]))
write(O+'ponte_seg.glb',[b])
# cancello con tre alloggiamenti per i sigilli
c=Mesh('cancello');c.colors['oroP']=[.80,.55,.16,1]
for s in(1,-1):torre(c,s*7,0,2.6,11,7,fin=0,seg=16,svaso=.35)
for i in range(16):
    a0,a1=i*180/16,(i+1)*180/16
    for R0,R1,zz in((3.6,4.6,.6),(3.6,4.6,-.6)):c.add(_q('pietraC',[[R0*cos(a0),5+R0*sin(a0),zz],[R1*cos(a0),5+R1*sin(a0),zz],[R1*cos(a1),5+R1*sin(a1),zz],[R0*cos(a1),5+R0*sin(a1),zz]]))
    c.add(_q(PC,[[4.6*cos(a0),5+4.6*sin(a0),.6],[4.6*cos(a0),5+4.6*sin(a0),-.6],[4.6*cos(a1),5+4.6*sin(a1),-.6],[4.6*cos(a1),5+4.6*sin(a1),.6]]));c.add(_q(PC,[[3.6*cos(a0),5+3.6*sin(a0),.6],[3.6*cos(a0),5+3.6*sin(a0),-.6],[3.6*cos(a1),5+3.6*sin(a1),-.6],[3.6*cos(a1),5+3.6*sin(a1),.6]]))
for s in(1,-1):c.box(PC,1.0,5,1.2,T(s*4.1,0,0),.5);c.colbox(1.4,9,1.4,T(s*4.1,0,0))
for i,a in enumerate((130,90,50)):c.lathe('oroP',[(.42,0),(.46,.1),(.34,.14),(.32,.05),(0,.05)],20,T(4.1*cos(a),5+4.1*sin(a),.6,rx=90))
write(O+'cancello.glb',[c]);print('cancello',c.tris())
g=Mesh('grata');[g.box('ferro',.12,8.6,.12,T(-3.5+i*.7,0,0)) for i in range(11)];[g.box('ferro',7.2,.12,.10,T(0,.6+i*1.1,0)) for i in range(8)];g.colbox(7.2,8.6,.3);write(O+'grata.glb',[g])
