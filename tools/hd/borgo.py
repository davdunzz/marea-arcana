"""Torri, granaio, faro, mulino, ponti, moli, capanna, porta e mura, fontana, banchina: forme vere sulle stesse misure e collisioni di prima."""
import sys,math,random,importlib.util,numpy as np
from muratore import *
from case import *
import muratore as MU
_v=importlib.util.spec_from_file_location('vecchi_edifici','/home/claude/marea-arcana/tools/edifici.py');VE=importlib.util.module_from_spec(_v);_v.loader.exec_module(VE)
rad=math.radians;cos=lambda a:math.cos(rad(a));sin=lambda a:math.sin(rad(a))
piede=lambda y0=0.,k=1.:(lambda y:(1-.3*math.exp(-max(y-y0,0)/.3),1-.75*k*math.exp(-max(y-y0,0)/.6),1-.8*k*math.exp(-max(y-y0,0)/.5)))
def guglia_q(m,w,y,h,tipo='ardesia',ti='',sp=.45,M=None):
    """tetto a padiglione quadrato"""
    W=w+2*sp;Hf=math.hypot(W/2,h);t=type(m)('t',0,m.d);t.r=m.r
    for a in range(0,360,90):
        c,s=cos(a),sin(a);n=A3((s,0,c));u=A3((c,0,-s));o=n*(W/2)-u*(W/2)+A3((0,y,0));w_=unit(A3((0,h,0))-n*(W/2));t.corsi(o,u,w_,W,Hf,tipo,ti,None,None,.3,.9,lambda q:(W/2*q/Hf,W-W/2*q/Hf));t.faccia('assi',o+u*W-A3((0,.03,0)),o-A3((0,.03,0)),A3((0,y,0)),A3((0,y,0)),None,'miele',[(.45,1,1)]*4)
        p=o+n*0;t.trave(p-A3((0,.02,0)),A3((0,y+h-.05,0)),.16,.07,None,'nero',(0,1,0),3,.02,.006)
    t.tornio('ferro','verde',[(.16,y+h-.10),(.20,y+h+.05),(.09,y+h+.25),(.13,y+h+.42),(.05,y+h+.55),(.02,y+h+1.3),(0,y+h+1.32)],12);m.add(t,M)
def cornice(m,w,y,st='blocchi',ti='calda',a=.16,b=.20):
    for ry,pos,L in LATI(w,w):
        x,z=pos(0);M=T(x,y,z,ry);n=max(2,round((L+2*b)/.62));q=(L+2*b)/n
        for i in range(n):m.blocco(q-.012,a,b+.12,M@T(-L/2-b+q*(i+.5),0,b/2-.06),st,ti,.018,.005,(1,.8,.75))
def torre(name,piani=4,w=4,d=0):
    m=Muratore(name+'_%d'%d,3,d);r=random.Random(9);h=piani*3
    for f in range(piani):
        for si,(ry,pos,L) in enumerate(LATI(w,w)):
            x,z=pos(0);M=T(x,0,z,ry);n=w//2;B=[];K=[]
            for i in range(n):
                t=-L/2+1+2*i
                if f==0 and si==0 and i==0:B.append((t-.58,t+.58,0.,2.3));K.append('P')
                elif f and (i+si+f)%2:B.append((t-.26,t+.26,f*3+1.0,f*3+2.2));K.append('F')
            m.parete(M,-L/2,L/2,f*3-(.05 if f==0 else 0),f*3+3,B,'blocchi' if f<piani-1 else 'pietra','' if f%2 else 'calda',0,0. if f==0 else None,h if f==piani-1 else None,.32)
            for b,k in zip(B,K):
                c=(b[0]+b[1])/2
                if k=='P':m.porta(M@T(c,0,-.02),1.12,2.26,'miele','nero',None,'pietra',True);continue
                m.finestra(M@T(c,b[2],0),.52,1.2,'nero',None,.20,'pietra',1.,(0,2),False,False)
                for s in(-1,1):
                    for u in range(4):m.blocco(.16 if u%2 else .24,.29,.12,M@T(c+s*(.26+(.08 if u%2 else .12)),b[2]+.30*u,-.02),'blocchi','calda',.014,.005)
                m.blocco(.92,.24,.14,M@T(c,b[3],-.02),'blocchi','calda',.02,.005)
            for i in range(n):m.colbox(2,3.1,.38,M@T(-L/2+1+2*i,f*3,-.11))
    for sx in(1,-1):
        for sz in(1,-1):conci(m,sx*w/2,sz*w/2,-.05,h,sx,sz,'blocchi','calda',.62,.38)
    for f in range(1,piani):cornice(m,w,f*3-.09)
    for ry,pos,L in LATI(w+.3,w+.3):x,z=pos(0);m.parete(T(x,0,z,ry),-L/2,L/2,-3,.35,(),'blocchi','',0,0.,None,0);m.faccia('blocchi',(-L/2,.35,0),(L/2,.35,0),(L/2-.15,.47,-.15),(-L/2+.15,.47,-.15),T(x,0,z,ry),'calda',[(1,.7,.4)]*4)
    m.colbox(w+.6,3,w+.6,T(0,-2.95,0))
    # beccatelli e coronamento
    for ry,pos,L in LATI(w,w):
        x,z=pos(0);M=T(x,h,z,ry);n=int(w/.8)
        for i in range(n+1):t=-L/2+.16+(L-.32)*i/n;m.blocco(.24,.22,.34,M@T(t,-.62,.10),'blocchi','calda',.03,.004);m.blocco(.24,.22,.52,M@T(t,-.40,.18),'blocchi','calda',.03,.004)
        L2=L+.86;m.parete(M@T(0,0,.43),-L2/2,L2/2,-.18,.75,(),'pietra','',0,None,.75,0);m.faccia('blocchi',(-L2/2,-.18,-.45),(L2/2,-.18,-.45),(L2/2,-.18,.43),(-L2/2,-.18,.43),M,'calda',[(.4,1,1)]*4)
    guglia_q(m,w+.86,h+.75,w*1.15,'ardesia','',.34);m.colcyl(2.8,5,T(0,h,0));edera(m,T(w/2,0,-w*.12,90),1.9,5.2,120,5);return m
def fienile(name,d=0):
    m=Muratore(name+'_%d'%d,5,d);w,l=8,12;r=random.Random(3);top=3.0;hh=math.tan(rad(46))*4
    for ry,pos,L in LATI(w+.2,l+.2):x,z=pos(0);m.parete(T(x,0,z,ry),-L/2,L/2,-2.5,.42 if ry else .04,(),'sasso','',0,0.,None,0);m.faccia('blocchi',(-L/2,.42 if ry else .04,0),(L/2,.42 if ry else .04,0),(L/2,.44 if ry else .06,-.3),(-L/2,.44 if ry else .06,-.3),T(x,0,z,ry),'calda',[(1,.6,.5)]*4)
    m.colbox(w+.4,2.5,l+.4,T(0,-2.5,0))
    for si,(ry,pos,L) in enumerate(LATI(w,l)):
        x,z=pos(0);M=T(x,0,z,ry);k=int(L/.25) if not d else 1
        if d:
            for a,b in ([(-4,-2),(2,4)] if si==0 else [(-L/2,L/2)]):m.parete(M,a,b,.4,3.0,(),'assiV','miele',-.02,.4,3.0,.0)
        for i in range(k if not d else 0):
            t=-L/2+L*(i+.5)/k
            if si==0 and abs(t)<2:continue
            m.asse(L/k-.012,2.62+r.uniform(-.03,.02),.035,M@T(t,.40+r.uniform(-.02,.03),-.03+r.uniform(-.008,.008),0,1,0,r.uniform(-.5,.5)),'trave','miele' if r.random()<.75 else '','y',(1,.75,.8))
        for i in range(int(L//2)+1):
            t=-L/2+2*i
            if si==0 and abs(t)<1.9:continue
            m.trave((t if abs(t)<L/2 else t-math.copysign(.1,t),.36,.02),(t if abs(t)<L/2 else t-math.copysign(.1,t),3.0,.02),.20,.18,M,'bruno',(0,0,1),3)
        for y in(.52,1.75,2.95):
            for a,b in ([(-4,-2),(2,4)] if si==0 and y<2.5 else [(-L/2,L/2)]):m.trave((a,y,.03),(b,y,.03),.13,.16,M,'bruno',(0,1,0),3)
        for i in range(int(L//2)):
            if si==0 and i in(1,2):continue
            m.colbox(2,3.1,.2,M@T(-L/2+1+2*i))
        if si<2:
            Mz=M;n=int(w/.25) if not d else 0
            if d:timpano(m,Mz,w,3,hh,'assiV','miele',(.7,3.5,5.0),-.02)
            for i in range(n):
                t=-w/2+w*(i+.5)/n;q=hh*(1-abs(t)/(w/2))
                if abs(t)<.7 and q>.5:
                    m.asse(w/n-.012,.5,.035,Mz@T(t,3.0,-.03),'trave','miele','y')
                    if q>2.05:m.asse(w/n-.012,q-2.05,.035,Mz@T(t,5.0,-.03),'trave','miele','y')
                elif q>.08:m.asse(w/n-.012,q,.035,Mz@T(t,3.0,-.03+r.uniform(-.006,.006)),'trave','miele' if r.random()<.75 else '','y')
            m.trave((0,3+hh-.3,-.1),(0,3+hh-.3,1.3),.18,.2,Mz,'bruno',(0,1,0),1);m.tubo('lino','corda',[(0,3+hh-.45,1.1),(.02,4.6,1.1),(0,3.4,1.12)],.018,6,Mz);m.trave((-.8,3.45,.03),(.8,3.45,.03),.12,.14,Mz,'bruno');m.trave((-.8,5.05,.03),(.8,5.05,.03),.12,.14,Mz,'bruno')
    for s in(-1,1):       # ante del portone, spalancate
        H_=T(s*2.02,0,l/2+.05,s*-148 if s>0 else 148);n=6
        for i in range(n):m.asse(1.95/n-.008,2.7,.04,H_@T(-s*(1.95*(i+.5)/n),.06,0),'assiV','miele','y',(1,.7,.8))
        for y in(.4,1.4,2.4):m.asse(1.85,.15,.04,H_@T(-s*.97,y,.04),'trave','bruno','x')
    for z in(-4,0,4):
        m.trave((-3.9,2.95,z),(3.9,2.95,z),.2,.24,None,'bruno',(0,1,0),3);m.trave((0,3.0,z),(0,3+hh-.2,z),.17,.17,None,'bruno',(0,0,1),2)
        for s in(-1,1):m.trave((s*3.8,2.0,z),(s*3.0,2.9,z),.13,.13,None,'bruno',(0,0,1),1)
    m.faccia('lastre',(-3.9,.05,5.95),(3.9,.05,5.95),(3.9,.05,-5.95),(-3.9,.05,-5.95),None,'calda',[(.8,.4,.8)]*4);tetto(m,w,-6,6,3.0,hh,'paglia','',.6,.7,'bruno');return m
def ghiera(m,r,y0,z,n,a,b,sp,M=None,st='blocchi',ti='calda',da=0,fino=180,sch=1.):
    for i in range(n):
        an=da+(fino-da)*(i+.5)/n;q=math.pi*(r+a/2)*(fino-da)/180/n;m.blocco(q*.975,a,b,(np.eye(4) if M is None else M)@T(cos(an)*r,y0+sin(an)*r*sch,z,0,1,0,an-90),st,ti,.02,.006)
def faro(name,h=22,d=0):
    """stesso faro di prima (rampa e collisioni comprese), con muratura, legno e ferro veri"""
    v=VE.faro.__wrapped__(name,h) if hasattr(VE.faro,'__wrapped__') else VE.faro(name,h);tab={'MI_Brick':('blocchi','calda'),'legnoC':('trave','miele'),'legnoS':('trave','bruno')}
    for k in('MI_WoodTrim','MI_MetalOrnaments','MI_WoodTrim_Wear','MI_RedBrick','MI_UnevenBrick'):v.p.pop(k,None)
    o=rinnova(v,tab,2.,d,name+'_%d'%d);r0=3.6
    # la torre prende sporco e ruggine: chiazze sotto la balconata e al piede
    for i,w in enumerate(o.w2['strati']):
        if w[0]==ST['intonaco']:
            P=o.p['strati'][i][0];C=o.vc['strati'][i];y=P[:,1];C[:,1]=np.clip(1-.7*np.exp(-np.maximum(y-.9,0)/1.6)-.65*np.exp(-np.maximum(h-y,0)/2.2),0,1);C[:,2]=np.clip(1-.7*np.exp(-np.maximum(y-.9,0)/1.2),0,1)
    o.r=random.Random(4);o.porta(T(0,.6,r0+.16),1.1,2.2,'rosso','bruno',None,'pietra',True,False);ghiera(o,2.9,h-.62,0,28,.24,.5,.2,T(0,h-.62,0,0,1,90)@T(0,-(h-.62),0),'blocchi','calda',0,360)if False else None
    for y,a in((5,200),(9.5,20),(13.5,150),(17.5,300)):
        rr=r0+(2.5-r0)*y/h;M=T((rr-.02)*sin(a),y,(rr-.02)*cos(a),a);o.finestra(M,.5,1.0,'nero',None,.10,'pietra',1.,(1,1),False)
        for s in(-1,1):
            for u in range(3):o.blocco(.2 if u%2 else .28,.33,.16,M@T(s*(.25+(.1 if u%2 else .14)),.34*u,.0),'blocchi','calda',.02,.005)
        o.blocco(.95,.26,.18,M@T(0,1.0,0),'blocchi','calda',.03,.005)
    return o
def mulino(d=0):
    m=Muratore('mulino_%d'%d,8,d);h=11;rr=lambda y:3.6-1.1*y/h
    m.tornio('pietra','',[(4.1,-3),(4.05,.3),(3.95,.55),(3.72,3.2)],40,None,True,None,360,piede());m.tornio('blocchi','calda',[(3.72,3.12),(3.92,3.16),(3.92,3.34),(3.45,3.42)],40);m.tornio('intonacoV','calce',[(3.42,3.3),(2.5,h)],40,None,True,None,360,lambda y:(1-.5*math.exp(-(h-y)/.4),1-.5*math.exp(-(y-3.3)/.8),1))
    for k in range(10):
        a=k*36+18;m.trave((3.52*cos(a),3.36,3.52*sin(a)),(2.55*cos(a),h,2.55*sin(a)),.19,.17,None,'bruno',(cos(a),0,sin(a)),4)
        b=a+36
        for y in(5.9,8.4):q=lambda y:3.52-(3.52-2.55)*(y-3.36)/(h-3.36);m.trave((q(y)*cos(a),y,q(y)*sin(a)),(q(y)*cos(b),y,q(y)*sin(b)),.15,.15,None,'bruno',(0,1,0),2)
        if k%2:m.trave((3.52*cos(a),3.5,3.52*sin(a)),(q(5.9)*cos(b),5.8,q(5.9)*sin(b)),.13,.12,None,'bruno',(cos(a+18),0,sin(a+18)),2)
    m.tornio('trave','bruno',[(2.5,h-.35),(2.9,h-.1),(2.9,h+.12),(2.5,h+.2)],36)
    # cuffia: scandole a corsi veri attorno al cono
    n=20;R0,R1,H0=3.25,0.0,h+.02
    for k in range(n if not d else 0):
        a,b=360*k/n,360*(k+1)/n;p0,p1=A3((R0*cos(a),H0,R0*sin(a))),A3((R0*cos(b),H0,R0*sin(b)));ap=A3((0,h+4.1,0));u=unit(p0-p1);L=np.linalg.norm(p1-p0);md=(p0+p1)/2;w=unit(ap-md);Hf=np.linalg.norm(ap-md);m.corsi(p1,u,w,L,Hf,'scandole','',None,.03,.35,.5,lambda y,L=L,Hf=Hf:(L/2*y/Hf,L-L/2*y/Hf))
    if d:m.tornio('scandole','',[(R0,H0),(0,h+4.1)],20)
    m.tornio('trave','bruno',[(R0,H0),(0,H0+.05)],20);m.tornio('ferro','carbone',[(.25,h+3.9),(.14,h+4.3),(.05,h+4.5),(.03,h+5.4),(0,h+5.4)],10)
    m.porta(T(0,0,4.08),1.12,2.25,'miele','bruno',None,'pietra',True)
    for y,a in((5.0,60),(5.0,180),(5.0,300),(8.0,0),(8.0,120),(8.0,240)):m.finestra(T((rr(y+.5)+.02)*sin(a),y,(rr(y+.5)+.02)*cos(a),a,1,-5),.62,.95,'bruno','verde',.10,'legno',0,(1,1),True,y<6)
    m.colcyl(4.1,4,T(0,-1,0),14);m.colcyl(3.1,h,T(0,3,0),14);m.tubo('trave','bruno',[(0,h-1,1.2),(0,h-1,4.35)],.24,14)
    p=Muratore('pale',2,0);p.cylm('ferro','carbone',.42,.5,18,T(0,0,-.12,0,1,90));p.cylm('ferro','carbone',.16,.7,12,T(0,0,-.15,0,1,90))
    for k in range(4):
        R=T(rz=k*90+45);p.trave((0,0,.05),(0,6.7,.05),.20,.15,R,'bruno',(0,0,1),5)
        for i in range(14):p.trave((-.05,1.5+i*.37,.05),(1.42,1.5+i*.37,.05),.05,.045,R,'miele',(0,0,1),1)
        for x in(.45,.95,1.4):p.trave((x,1.4,.08),(x,6.4,.08),.05,.04,R,'miele',(0,0,1),3)
        # la tela: gonfia e un po' sporca
        P=[];N=[];U=[];C=[];I=[];nx,ny=4,8
        for j in range(ny+1):
            for i in range(nx+1):x=.12+1.26*i/nx;y=1.5+4.8*j/ny;P.append((x,y,.11+.12*math.sin(math.pi*i/nx)*(.6+.4*math.sin(j*1.9))));N.append((0,0,1));U.append((x,-y));C.append((1,.55+.45*math.sin(math.pi*i/nx)*math.sin(math.pi*j/ny),1,.6))
        for j in range(ny):
            for i in range(nx):a=j*(nx+1)+i;I+=[a,a+1,a+nx+2,a,a+nx+2,a+nx+1]
        p.raw('strati2',P,N,U,I,R,A3(C),None,(ST['lino'],TI['vela']))
    return [m,(p,T(0,h-1,4.3))] if not d else [m]
def ponte(name,L,w=3.6,arc=4.5,d=0):
    v=VE.ponte(name,L,w,arc);m=rinnova(v,{'MI_UnevenBrick':('lastre',''),'MI_Brick':('blocchi','')},2.,d,name+'_%d'%d);m.r=random.Random(5);f=lambda z:arc*.5*math.sin(math.pi*(z+L/2)/L);na=max(1,round(L/16));sp=L/na
    for i,wz in enumerate(m.w2['strati']):        # alghe e umido verso l'acqua
        P=m.p['strati'][i][0];C=m.vc['strati'][i];C[:,1]=np.clip((P[:,1]+5.5)/4.5,.15,1);C[:,2]=np.clip((P[:,1]+5.0)/4.2,.05,1)
    n=int(L/.9)
    for s in(-1,1):
        for i in range(n):
            z=-L/2+L*(i+.5)/n;M=T(s*(w/2+.22),f(z)+.93,z,0,1,-math.degrees(math.atan2(f(z+.4)-f(z-.4),.8)));m.blocco(.58,.15,L/n-.015,M,'blocchi','calda',.025,.007,(1,.75,.55))
        for q in range(na):
            zc=-L/2+sp*(q+.5);R=sp/2/1.18;k=15
            for i in range(k):
                a=180*(i+.5)/k;y=-7+min(6.2,sin(a)*6.6)+f(zc+cos(a)*R)*.6;m.blocco(.30,.62,sp*.86*math.pi/2/k*1.05,T(s*(w/2+.10),y-.05,zc+cos(a)*R,0,1,-(a-90)),'blocchi','calda',.025,.006,(1,.8,.7))
    return m
def molo(name,L=24,w=3,d=0,bitte=True):
    """pontile: assi una per una, pali rotondi con le alghe, corde, bitte e una scaletta"""
    m=Muratore(name+'_%d'%d,4,d);r=random.Random(4);p=.235;n=int(L/p)
    if d:m.faccia('assi',(-w/2,0,L/2),(w/2,0,L/2),(w/2,0,-L/2),(-w/2,0,-L/2),None,'miele',[(1,.8,.9)]*4);[m.faccia('trave',(s*w/2,-.12,s*L/2),(s*w/2,-.12,-s*L/2),(s*w/2,0,-s*L/2),(s*w/2,0,s*L/2),None,'bruno',None,None,True) for s in(-1,1)]
    else:
        for i in range(n):m.asse(w+r.uniform(-.10,.10),.05,p-.014,T(r.uniform(-.03,.03),-.05+r.uniform(-.006,.006),-L/2+p*(i+.5),r.uniform(-.7,.7)),'trave' if r.random()<.7 else 'trave',r.choice(['miele','','','miele','bruno']),'x',(1,.75+.25*r.random(),.85),.006,.007)
    for s in(-1,1):
        m.trave((s*(w/2-.3),-.18,-L/2+.1),(s*(w/2-.3),-.18,L/2-.1),.22,.24,None,'bruno',(0,1,0),6);nk=int(L//4)
        for k in range(nk+1):
            z=-L/2+.3+k*(L-.6)/nk;h=7+r.uniform(.1,.75);x=s*(w/2+.02);yv=lambda y:(1,min(1,max(.1,(y-5.0)/1.6)),min(1,max(0.,(y-5.2)/1.5)));m.tornio('trave','bruno',[(.16,0),(.185,2.),(.18,4.6),(.175,5.6),(.17,6.2),(.165,h-.05),(.14,h),(0,h+.01)],12,T(x,-6.2,z,r.uniform(0,90)),True,None,360,yv);m.colcyl(.18,7.3,T(x,-6.2,z),6)
            if not d:
                for q in range(3):m.anello(T(x,-.28+.045*q,z,0,1,90),.19,.021,12,'lino','corda')
        for k in range(nk):
            if d or k%2:continue
            z0,z1=[-L/2+.3+q*(L-.6)/nk for q in(k,k+1)];m.trave((s*(w/2-.05),-2.0,z0),(s*(w/2-.05),-.3,z1),.12,.12,None,'bruno',(1,0,0),2,.01,.006,'trave',(1,.5,.4))
    for k in range(int(L//4)+1):z=-L/2+.3+k*(L-.6)/(L//4);m.trave((-w/2-.1,-.34,z),(w/2+.1,-.34,z),.18,.2,None,'bruno',(0,1,0),2)
    if bitte:
        for s,z in((-1,L*.12),(1,L*.36),(-1,L*.44),(1,-L*.1)):m.tornio('ferro','carbone',[(.13,0),(.11,.04),(.075,.10),(.075,.24),(.13,.30),(.13,.36),(.07,.40),(0,.405)],14,T(s*(w/2-.22),0,z))
        M=T(w/2+.10,-3.0,L*.25)
        for s in(-.22,.22):m.trave((0,0,s),(0,3.55,s),.07,.09,M,'bruno',(0,0,1),2)
        for i in range(10):m.trave((0,.2+i*.33,-.22),(0,.2+i*.33,.22),.05,.05,M,'miele',(0,1,0),1,.008,.003,'trave',(1,.4+.06*i,.2+.08*i))
    m.colbox(w,.3,L,T(0,-.3,0));return m
def capanna(d=0):
    """la capanna del naufrago: assi di recupero, tetto di paglia, veranda coi gradini. Misure e porta come prima"""
    m=Muratore('capanna_%d'%d,6,d);r=random.Random(11);w,l=4,6;y0=.3
    for si,(ry,pos,L) in enumerate(LATI(w,l)):
        x,z=pos(0);M=T(x,y0,z,ry);B=[]
        for i in range(int(L//2)):
            t=-L/2+1+2*i
            if si==0 and i==0:B.append((t-.6,t+.6,-.1,2.1))
            elif si in(2,3) and i==1:B.append((t-.45,t+.45,1.0,2.15))
        h=.215;nr=12
        for k in range(nr):       # tavole orizzontali accavallate, tagliate alle aperture
            y=k*h;g=[(b[0],b[1]) for b in B if b[2]<y+h*.6 and b[3]>y+h*.4]
            for a,b in intervalli(-L/2,L/2,g):
                if d:m.faccia('trave',(a,y,.0),(b,y,.0),(b,y+h,-.02),(a,y+h,-.02),M,'miele',[(1,.6+.4*min(1,k/4),.6+.4*min(1,k/4))]*4,None,True);continue
                c=a
                while c<b-.02:
                    e=min(b,c+r.uniform(1.2,2.6));e=b if b-e<.5 else e;m.asse(e-c-.006,h+.035,.028,M@T((c+e)/2,y,.012,0,1,-5,r.uniform(-.35,.35)),'trave',r.choice(['miele','miele','','bruno']),'x',(1,.55+.45*min(1,k/4),.55+.45*min(1,k/4)),.004,.006);c=e
            for a,b in intervalli(-L/2+.05,L/2-.05,g):m.faccia('assi',(b,y,-.12),(a,y,-.12),(a,y+h,-.12),(b,y+h,-.12),M,'bruno',[(.85,.8,1)]*4,(3.+a,7.-y))
        for i in range(int(L//2)+1):t=-L/2+2*i;t-=.06*(1 if t>0 else -1 if t<0 else 0);m.trave((t,-.1,.0),(t,2.62,.0),.15,.17,M,'bruno',(0,0,1),3) if not any(b[0]-.05<t<b[1]+.05 for b in B) else None
        for b in B:
            if b[2]>.5:
                m.finestra(M@T((b[0]+b[1])/2,b[2],.02),.9,1.15,'bruno','azzurro',.08,'legno',0,(1,1),True,False)
            else:
                for s in(-1,1):m.trave((s*.66+(b[0]+b[1])/2,-.1,.01),(s*.66+(b[0]+b[1])/2,2.2,.01),.13,.2,M,'bruno',(0,0,1),2)
                m.trave(((b[0]+b[1])/2-.85,2.2,.01),((b[0]+b[1])/2+.85,2.2,.01),.2,.18,M,'bruno',(0,1,0),2);m._anta(M@T(b[0]+.02,-.02,-.05,70 if False else -70),1.12,2.08,5,'assiV','miele',r) if not d else m.faccia('assiV',(b[0],0,-.05),(b[1],0,-.05),(b[1],2.1,-.05),(b[0],2.1,-.05),M@T(b[0]+.02,0,-.05,-70)@T(-b[0],0,.05),'miele',None,None,False,True)
        m.trave((-L/2,2.62,.0),(L/2,2.62,.0),.17,.17,M,'bruno',(0,1,0),3)
        for i in range(int(L//2)):
            t=-L/2+1+2*i;MM=M@T(t,0,0)
            if si==0 and i==0:m.colbox(.4,2.6,.2,MM@T(-.8));m.colbox(.4,2.6,.2,MM@T(.8))
            else:m.colbox(2,2.6,.2,MM)
    n=int((l+1.5)/.2)
    for i in range(n if not d else 0):z=-l/2-.2+(l+1.5)*(i+.5)/n;m.asse(w+.4+r.uniform(-.06,.06),.05,(l+1.5)/n-.01,T(0,y0-.05,z,r.uniform(-.4,.4)),'trave',r.choice(['miele','','bruno']),'x',(1 if z>l/2 else .8,.8,.9))
    if d:m.faccia('assi',(-2.2,y0,4.3),(2.2,y0,4.3),(2.2,y0,-3.2),(-2.2,y0,-3.2),None,'miele')
    for x in(-1.9,1.9):m.trave((x,y0-.17,-3.2),(x,y0-.17,4.25),.2,.22,None,'bruno',(0,1,0),4)
    m.colbox(w+.4,.3,l+.4,T(0,0,0))
    for x in(-1.85,1.85):
        for z in(-2.8,0,2.8,4.1):m.tornio('trave','bruno',[(.15,0),(.17,1.4),(.155,2.35)],9,T(x,-2.2,z),True,None,360,lambda y:(1,min(1,.2+y/2.2),min(1,.1+y/2.2)))
    for x in(-1.95,1.95):m.trave((x,y0,4.15),(x,2.55,4.15),.13,.13,None,'bruno',(0,0,1),3)
    m.trave((-2.2,2.62,4.15),(2.2,2.62,4.15),.15,.16,None,'bruno',(0,1,0),3)
    # gradini e ringhiera della veranda
    for i in range(6):q=i/5;m.asse(1.35,.05,.27,T(-1,-.02+.30*(1-q)-(.0)-q*1.45,4.45+q*1.55),'trave','miele','x',(1,.6,.7))
    for s in(-.62,.62):m.trave((-1+s,.18,4.3),(-1+s,-1.55,6.15),.07,.24,None,'bruno',(0,1,0),2)
    for a,b in(((-.25,4.2),(1.95,4.2)),((-1.95,3.1),(-1.95,4.2)),((1.95,3.1),(1.95,4.2))):
        for y in(.62,1.12):m.trave((a[0],y+.05,a[1]),(b[0],y+.05,b[1]),.07,.08,None,'miele',(0,1,0),2)
    m.trave((-.25,y0,4.2),(-.25,1.25,4.2),.09,.09,None,'miele',(0,0,1),1)
    hh=2.15
    for q in(1,-1):
        M=T(0,2.72,q*(3.0 if q<0 else 3.0),0 if q>0 else 180)
        for i in range(16 if not d else 0):
            t=-2+4*(i+.5)/16;a=hh*(1-abs(t)/2)
            if a>.1:m.asse(.245,a,.03,M@T(t,-.05,-.03),'trave',r.choice(['miele','','bruno']),'y')
        if d:timpano(m,M,4,-.05,hh,'assiV','miele')
    tetto(m,4,-3,4.2,2.72,hh,'paglia','',.35,.45,'bruno',None,'',None,False)
    for z in(-1.6,1.4):m.trave((-1.95,2.6,z),(1.95,2.6,z),.14,.16,None,'bruno',(0,1,0),2);m.trave((0,2.6,z),(0,2.7+hh-.1,z),.12,.12,None,'bruno',(0,0,1),1)
    for s in(1,-1):m.colmesh([[0,5,-3.6],[0,5,3.6],[s*2.8,2.6,3.6],[s*2.8,2.6,-3.6]],[0,1,2,0,2,1,0,2,3,0,3,2])
    return m
def merli(m,M,L,y,st='blocchi',ti='',p=1.45,z=.0,sp=.46):
    n=max(1,round(L/p))
    for i in range(n):
        x=-L/2+L*(i+.5)/n;m.blocco(p*.56,.38,sp,M@T(x,y,z),st,ti,.03,.01,(1,.9,.8));m.blocco(p*.56,.38,sp,M@T(x,y+.385,z),st,ti,.03,.01);m.blocco(p*.60,.11,sp+.08,M@T(x,y+.77,z),st,'calda',.03,.008,(1,.6,.35))
def porta_citta(d=0):
    m=Muratore('porta_%d'%d,9,d)
    for s in(-1,1):
        M=T(s*4.2,0,0);m.tornio('blocchi','',[(2.35,-4),(2.3,.3),(2.05,.75),(1.95,6.9),(1.95,7.6)],36,M,True,None,360,piede(.0));m.tornio('blocchi','calda',[(1.95,6.7),(2.05,6.8),(2.05,6.95),(1.95,7.0)],36,M)
        for k in range(16):a=k*22.5;m.blocco(.26,.5,.55,M@T(2.05*sin(a),6.95,2.05*cos(a),a),'blocchi','calda',.03,.006)
        m.tornio('pietra','',[(2.36,7.42),(2.36,8.6),(1.9,8.6)],36,M);m.tornio('blocchi','calda',[(2.36,7.42),(1.9,7.42)],36,M)
        n=16;ap=A3((0,12.6,0))
        for k in range(n if not d else 0):
            a,b=360*k/n,360*(k+1)/n;p0,p1=A3((2.75*cos(a),8.45,2.75*sin(a))),A3((2.75*cos(b),8.45,2.75*sin(b)));u=unit(p0-p1);L=np.linalg.norm(p1-p0);md=(p0+p1)/2;Hf=np.linalg.norm(ap-md);t=type(m)('t',k,d);t.corsi(p1,u,unit(ap-md),L,Hf,'ardesia','',None,None,.3,.6,lambda y,L=L,Hf=Hf:(L/2*y/Hf,L-L/2*y/Hf));m.add(t,M)
        m.tornio('assi','bruno',[(2.75,8.44),(0,8.5)],24,M)
        if d:m.tornio('ardesia','',[(2.75,8.45),(0,12.6)],24,M)
        m.tornio('ferro','verde',[(.2,12.4),(.1,12.8),(.12,12.95),(.03,13.1),(.02,14.0),(0,14.0)],10,M)
        for y,a in((3.2,0),(5.4,0),(3.2,180),(5.4,180),(4.3,90 if s>0 else -90)):MF=M@T(1.98*sin(a),y,1.98*cos(a),a);m.finestra(MF,.34,.95,'nero',None,.08,None,1.,(0,1),False);m.blocco(.72,.2,.16,MF@T(0,.95,0),'blocchi','calda',.02);[m.blocco(.18,.46,.16,MF@T(q*.27,.47*u,0),'blocchi','calda',.02) for q in(-1,1) for u in(0,1)]
        m.colcyl(2.1,9,T(s*4.2,-1,0),10)
    for q in(1,-1):
        M=T(0,0,0,0 if q>0 else 180);n=14;uo=m.caso()
        for i in range(n):
            a0,a1=180*i/n,180*(i+1)/n;P=[(2.3*cos(a1),3+2.3*sin(a1),.8),(2.3*cos(a0),3+2.3*sin(a0),.8),(2.3*cos(a0),7.0,.8),(2.3*cos(a1),7.0,.8)];m.v('blocchi',P,[(0,0,1)]*4,[(uo[0]+p[0],uo[1]-p[1]) for p in P],[0,1,2,0,2,3],M,[(1,1,1,.5)]*4)
        ghiera(m,2.45,3,.78,15,.5,.34,.3,M);merli(m,M,4.4,7.0,'blocchi','',1.45,.55,.42)
        for sx in(-1,1):m.parete(M@T(sx*2.35,0,.78),-.12,.12,-1,3,(),'blocchi','calda',0,0.)
    n=14
    for i in range(n):
        a0,a1=180*i/n,180*(i+1)/n;m.v('blocchi',[(2.3*cos(a0),3+2.3*sin(a0),.8),(2.3*cos(a1),3+2.3*sin(a1),.8),(2.3*cos(a1),3+2.3*sin(a1),-.8),(2.3*cos(a0),3+2.3*sin(a0),-.8)],[(-cos(a0),-sin(a0),0),(-cos(a1),-sin(a1),0)]*1+[(-cos(a1),-sin(a1),0),(-cos(a0),-sin(a0),0)],[(0,i*.5),(0,i*.5+.5),(1.6,i*.5+.5),(1.6,i*.5)],[0,1,2,0,2,3],None,[(.6,1,.8,.5)]*4)
    m.faccia('lastre',(-2.4,7.0,.8),(2.4,7.0,.8),(2.4,7.0,-.8),(-2.4,7.0,-.8),None,'')
    for i in range(9):x=-1.9+3.8*i/8;y=3+math.sqrt(max(2.3**2-x*x,0));m.trave((x,y+.1,.3),(x,y-.95,.3),.07,.07,None,'carbone',(0,0,1),1,.01,.001,'ferro')
    m.trave((-2.2,4.35,.3),(2.2,4.35,.3),.07,.07,None,'carbone',(0,1,0),1,.01,.001,'ferro');m.colbox(4.8,2.6,1.6,T(0,5,0));edera(m,T(-4.2,.2,2.0),1.6,5.0,110,3);return m
def mura(L=8,h=4.6,d=0):
    m=Muratore('mura_%d'%d,10,d)
    for q in(1,-1):
        M=T(0,0,q*.55,0 if q>0 else 180);m.parete(M,-L/2,L/2,-4,h,(),'pietra','',0,0.,None,0);n=int(L/.8)
        for i in range(n):m.blocco(L/n-.012,.24,.34,M@T(-L/2+L*(i+.5)/n,h-.12,.0),'blocchi','calda',.025,.006,(1,.7,.6))
        for i in range(3):m.parete(M@T(-L/2+L*(i+.5)/3,0,.22,0,1,-4),-.45,.45,-2,2.6,(),'blocchi','',0,0.,None,0);m.blocco(1.0,.2,.5,M@T(-L/2+L*(i+.5)/3,2.55,.12,0,1,18),'blocchi','calda',.03) if q>0 else None
    m.faccia('lastre',(-L/2,h+.1,.5),(L/2,h+.1,.5),(L/2,h+.1,-.5),(-L/2,h+.1,-.5),None,'',[(1,.6,.5)]*4);merli(m,T(),L,h+.1,'blocchi','',1.6,.42,.42);m.colbox(L,h+4.6,1.1,T(0,-4,0));return m
def fontana(d=0):
    m=Muratore('fontana_%d'%d,12,d);R=3.1;ap=lambda k:(R*cos(k*45),R*sin(k*45))
    for k in range(8):
        a,b=ap(k),ap(k+1);md=((a[0]+b[0])/2,(a[1]+b[1])/2);an=math.degrees(math.atan2(md[0],md[1]));L=math.dist(a,b);r_=math.hypot(*md);M=T(md[0],0,md[1],an)
        for i in range(3):m.blocco(L/3-.01,.40,.36,M@T(-L/3+L/3*i,0,-.18),'blocchi','calda',.02,.005,(1,.35,.3))
        for i in range(2):m.blocco(L/2-.01,.18,.52,M@T(-L/4+L/2*i,.40,-.20),'blocchi','calda',.045,.004,(1,.7,.6))
        m.parete(M,-L/2-.1,L/2+.1,-1,0,(),'blocchi','',.02);m.blocco(.42,.66,.42,T(a[0]*.955,0,a[1]*.955,-k*45),'blocchi','calda',.03,.004,(1,.6,.5))
        m.faccia('liscia',(L/2,.05,-.36),(-L/2,.05,-.36),(-L/2,.45,-.36),(L/2,.45,-.36),M,'muschio',[(.6,.3,.3)]*4)
    m.tornio('lastre','muschio',[(3.0,.12),(0,.12)],16)
    m.tornio('liscia','calda',[(.85,.1),(.85,.32),(.62,.42),(.50,.60),(.34,.80),(.30,1.35),(.40,1.62),(.55,1.72),(.52,1.84),(.9,2.02),(1.42,2.22),(1.56,2.30),(1.58,2.38),(1.48,2.40),(1.25,2.30),(.4,2.20),(.30,2.24),(.20,2.5),(.24,2.85),(.36,2.98),(.72,3.22),(.80,3.34),(.70,3.34),(.12,3.20),(.10,3.45),(.17,3.60),(.10,3.78),(0,3.84)],32,None,True,None,360,lambda y:(1,.55+.45*min(1,y/3),.35+.5*min(1,y/3)))
    for k in range(8):a=k*45+22;m.blocco(.18,.24,.12,T(1.44*cos(a),2.12,1.44*sin(a),-a+90),'liscia','calda',.04,.004)
    m.raw('acquaFonte',*[q for q in _disco(2.75,.52)]);m.raw('acquaFonte',*[q for q in _disco(1.45,2.35)]);m.raw('acquaFonte',*[q for q in _disco(.72,3.30)]);m.colcyl(3.1,.75,seg=8);m.colcyl(.8,3.3);return m
def _disco(r,y,n=28):
    P=[(0,y,0)]+[(r*cos(360*k/n),y,r*sin(360*k/n)) for k in range(n)];return P,[(0,1,0)]*len(P),[(p[0]*.5,p[2]*.5) for p in P],[q for k in range(n) for q in(0,1+(k+1)%n,1+k)]
def banchina(L=12,d=0):
    """un tratto di molo in pietra: parapetto basso di conci, muro a scarpa con le alghe, anelli e bitte, lastricato"""
    m=Muratore('banchina_%d'%d,13,d);r=random.Random(2);M=T(0,0,0)
    m.parete(T(0,0,0,0,1,0),-L/2,L/2,-6.5,-.28,(),'blocchi','',0,-2.4,None,0,sporco=1.);n=int(L/1.0)
    for i in range(n):m.blocco(L/n-.014,.30,.80,T(-L/2+L*(i+.5)/n,-.29,-.34),'blocchi','calda',.045,.010,(1,.8,.8))
    m.faccia('lastre',(-L/2,.0,-.72),(L/2,.0,-.72),(L/2,-.02,-7.5),(-L/2,-.02,-7.5),None,'',[(1,.75,.95)]*4,(.7,.4));m.faccia('lastre',(-L/2,-.02,-7.5),(L/2,-.02,-7.5),(L/2,-1.2,-9.),(-L/2,-1.2,-9.),None,'')
    for x in(-L*.25,L*.25):m.tornio('ferro','carbone',[(.26,-.02),(.24,.05),(.16,.12),(.15,.40),(.25,.50),(.25,.60),(.14,.68),(0,.69)],18,T(x,0,-.42));m.colcyl(.22,.65,T(x,0,-.42))
    for x in(0,L*.42):m.anello(T(x,-1.0,.08,0,1,18),.17,.024,18);m.blocco(.16,.16,.1,T(x,-.88,.03),'ferro','carbone',.02)
    for i in range(4):          # pali parabordo
        x=-L/2+L*(i+.5)/4;m.tornio('trave','bruno',[(.13,0),(.15,2),(.14,5.6),(.12,5.65),(0,5.66)],10,T(x,-5.3,.17,r.uniform(0,90)),True,None,360,lambda y:(1,min(1,max(.1,(y-3.2)/1.6)),min(1,max(0,(y-3.4)/1.5))))
    m.colbox(L,7,9,T(0,-7,-4.5));return m
def scrivi2(name,f,dove=O,**k):
    a,b=f(d=0,**k),f(d=1,**k);a=a if isinstance(a,list) else [a];b=b if isinstance(b,list) else [b];b[0].col=[];c=Mesh(name);c.col=a[0].col;a[0].col=[];a[0].name,b[0].name=name+'_0',name+'_1';write(dove+name+'.glb',a[:1]+b[:1]+a[1:]+[c]);print(name,a[0].tris(),b[0].tris(),flush=True)
TUTTI={'torre':lambda d:torre('torre',4,4,d),'torrione':lambda d:torre('torrione',6,4,d),'fienile':lambda d:fienile('fienile',d),'faro':lambda d:faro('faro',22,d),'mulino':lambda d:mulino(d),'ponte':lambda d:ponte('ponte',52,3.6,4.5,d),'molo':lambda d:molo('molo',24,3,d),'passerella':lambda d:molo('passerella',90,3,d,False),'capanna':lambda d:capanna(d),'porta':lambda d:porta_citta(d),'mura':lambda d:mura(8,4.6,d),'fontana':lambda d:fontana(d),'banchina':lambda d:banchina(12,d)}
if __name__=='__main__':
    q=sys.argv[1:]
    for n,f in TUTTI.items():
        if not q or n in q:scrivi2(n,f)
