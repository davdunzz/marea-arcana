"""Case, botteghe, granaio, torri: pietra, graticcio e tetti veri, costruiti con muratore.py sulle stesse misure di prima (moduli di 2 m, piani di 3 m)."""
import sys,math,random,numpy as np
from muratore import *
O='/home/claude/marea-arcana/assets/models/edifici/'
LATI=lambda w,l:[(0,lambda t:(t,l/2),w),(180,lambda t:(-t,-l/2),w),(90,lambda t:(w/2,-t),l),(-90,lambda t:(-w/2,t),l)]
H=3.0;SP=.34
def tri(m,st,a,b,c,M,ti,uo,ca,AO=(1,1,1)):
    n=unit(np.cross(A3(b)-A3(a),A3(c)-A3(a)));m.v(st,[a,b,c],[n]*3,[(uo[0]+p[0],uo[1]-p[1]) for p in(a,b,c)],[0,1,2],M,[(q,1,1,ca) for q in AO],ti)
def timpano(m,M,w,y0,hh,st,ti,buco=None,z=0.,ca=.5):
    """triangolo di muro sotto il tetto, con una finestrella (mezza larghezza, y basso, y alto)"""
    f=lambda x:y0+hh*(1-abs(x)/(w/2));X=sorted({-w/2,0,w/2}|({-buco[0],buco[0]} if buco else set()));uo=m.caso()
    for a,b in zip(X[:-1],X[1:]):
        g=[(y0,None)] if not buco or b<=-buco[0]+1e-6 or a>=buco[0]-1e-6 else [(y0,buco[1]),(buco[2],None)]
        for lo,hi in g:
            ya,yb=(f(a),f(b)) if hi is None else (hi,hi);q=[(a,lo,z),(b,lo,z)]
            if yb-lo>.01:q.append((b,yb,z))
            if ya-lo>.01:q.append((a,ya,z))
            o=lambda p:.55 if hi is None and p[1]>f(p[0])-.02 else 1.
            for i in range(1,len(q)-1):tri(m,st,q[0],q[i],q[i+1],M,ti,uo,ca,[o(q[0]),o(q[i]),o(q[i+1])])
def telaio(m,M,L,y0,h,buchi,ti,saette=True,fondo=0.,montanti=None,sp=.17,corrente=True,z=.0,seme=0):
    """graticcio: dormiente, banchina, montanti e saette davanti all'intonaco; buchi = finestre (x0,x1,y0,y1)"""
    r=random.Random(seme);n=int(round(L/2));X=montanti or [-L/2+L*i/n for i in range(1,n)];d=.075
    m.trave((-L/2,y0+.11,z),(L/2,y0+.11,z),.20,.22,M,ti,(0,1,0),4);m.trave((-L/2,y0+h-.10,z),(L/2,y0+h-.10,z),.18,.20,M,ti,(0,1,0),4)
    for x in(-L/2+.10,L/2-.10):m.trave((x,y0+.2,z),(x,y0+h-.18,z),.20,.19,M,ti,(0,0,1),3)
    X=[x for x in X if not any(b[0]-.05<x<b[1]+.05 for b in buchi)]
    for x in X:m.trave((x,y0+.2,z),(x,y0+h-.18,z),sp,.17,M,ti,(0,0,1),3)
    for b in buchi:
        for x in(b[0]-.07,b[1]+.07):m.trave((x,y0+.2,z),(x,y0+h-.18,z),.14,.16,M,ti,(0,0,1),3)
        m.trave((b[0]-.02,b[2]-.06,z),(b[1]+.02,b[2]-.06,z),.16,.12,M,ti);m.trave((b[0]-.02,b[3]+.06,z),(b[1]+.02,b[3]+.06,z),.16,.12,M,ti)
    G=sorted([-L/2+.2]+X+[q for b in buchi for q in(b[0]-.07,b[1]+.07)]+[L/2-.2]);k=0
    for a,b in zip(G[:-1],G[1:]):
        if b-a<.5 or any(q[0]-.1<(a+b)/2<q[1]+.1 for q in buchi):continue
        a+=.09;b-=.09;t,u=y0+.22,y0+h-.20;c=r.random() if saette else 9
        if c<.42:
            s=1 if ((a+b)/2<0)^(k%2==1) else -1;p,q=(a,b) if s>0 else (b,a);m.trave((p,t,z-.01),(q,u,z-.01),.14,.14,M,ti,(0,0,1),3)
        elif c<.62:m.trave((a,t,z-.012),(b,u,z-.012),.13,.13,M,ti,(0,0,1),3);m.trave((b,t,z-.022),(a,u,z-.022),.13,.12,M,ti,(0,0,1),3)
        elif corrente:
            y=y0+h*.48;m.trave((a-.02,y,z-.008),(b+.02,y,z-.008),.15,.13,M,ti,(0,1,0),2)
            if c<.8:m.trave((a,t,z-.012),(a+(b-a)*.62,y-.05,z-.012),.12,.12,M,ti,(0,0,1),2)
        k+=1
def finestrella(m,M,w,h,ti,ti_p=None,**k):m.finestra(M,w,h,ti,ti_p,**k)
def falda(m,o,u,w,L,HH,tipo,ti,buco=None):
    if tipo=='tegole':m.tegole(o,u,w,L,HH,ti,buco)
    elif tipo=='coppi':m.coppi(o,u,w,L,HH,ti)
    elif tipo=='paglia':m.paglia(o,u,w,L,HH,ti)
    else:m.corsi(o,u,w,L,HH,tipo,ti)
def tetto(m,w,z0,z1,top,hh,tipo='tegole',ti='',sg=.50,sl=.55,ti_l='bruno',st_col=None,ti_col='',M=None,col=True):
    """due falde sul filo dei muri (larghezza w, da z0 a z1), colmo lungo z; sg sporto sui frontoni, sl sporto in gronda. hh altezza del colmo sopra top"""
    an=math.atan2(hh,w/2);c,s_=math.cos(an),math.sin(an);Z0,Z1=z0-sg,z1+sg;L=Z1-Z0;Lf=(w/2)/c+sl;sp=.10;t=type(m)('t',0,m.d);t.r=m.r
    for q in(1,-1):
        ww=A3((-q*c,s_,0));uu=A3((0,0,-q));n=A3((q*s_,c,0));e=A3((q*(w/2+sl*c),top-sl*s_,Z1 if q>0 else Z0));falda(t,e+n*(sp+.02),uu,ww,L,Lf+(.02 if tipo!='paglia' else .1),tipo,ti)
        # tavolato sotto, visto dagli sporti; travicelli in gronda; tavola di gronda
        a,b=e,e+uu*L;t.faccia('assi',b+n*.0,a+n*.0,a+ww*Lf+n*.0,b+ww*Lf+n*.0,None,'miele',[(.55,1,1)]*4)
        k=int(L/.62)
        for i in range(k+1):z=Z0+.10+(L-.2)*i/k;t.trave((e[0]-q*.02*c,e[1]+.0,z)-n*.055,A3((q*(w/2-.15),top+.15*s_/c,z))-n*.055,.09,.11,None,ti_l,(0,1,0),1,.01,.003,C=(.8,1,1))
        t.trave(a+n*.03-ww*.012,b+n*.03-ww*.012,.035,.17,None,ti_l,n,3,.006,.004)
        for z,f in((Z0,-1),(Z1,1)):
            if tipo!='paglia':t.trave(A3((e[0],e[1],z-f*.03))+n*.01-ww*.05,A3((0,top+hh,z-f*.03))+n*.01,.05,.27,None,ti_l,n,4,.008,.006)
        for v in(.0,.52):p=A3((q*(w/2)*(1-v),top+hh*v,0))-n*.12;t.trave(p+A3((0,0,Z0+.07)),p+A3((0,0,z0+.1)),.15,.17,None,ti_l,(0,1,0),1);t.trave(p+A3((0,0,z1-.1)),p+A3((0,0,Z1-.07)),.15,.17,None,ti_l,(0,1,0),1)
        if col:m.colmesh([[0,top+hh+.15,Z0],[0,top+hh+.15,Z1],[q*(w/2+sl*c),top-sl*s_+.1,Z1],[q*(w/2+sl*c),top-sl*s_+.1,Z0]],[0,1,2,0,2,3,0,2,1,0,3,2],M)
    for a,b in((Z0+.07,z0+.1),(z1-.1,Z1-.07)):t.trave((0,top+hh-.17,a),(0,top+hh-.17,b),.15,.2,None,ti_l,(0,1,0),1)
    k=st_col or ('tegole' if tipo in('tegole','coppi') else None);y=top+hh+sp/c+(.05 if tipo!='paglia' else .30)
    if k:t.colmo((0,y,Z0-.03),(0,y,Z1+.03),k,ti_col or ti,.36,.135)
    elif tipo=='paglia':
        t.tubo('paglia',ti,[(0,y-.08+.02*math.sin(i*2.1),Z0-.12+(L+.24)*i/10) for i in range(11)],.27,12)
        for z_,f_ in((Z0-.12,-1),(Z1+.12,1)):
            k_=12;P_=[(0,y-.08,z_+f_*.07)]+[(.27*math.cos(6.2832*i/k_),y-.08+.27*math.sin(6.2832*i/k_),z_) for i in range(k_)];t.v('paglia',P_,[(p[0],p[1]-y+.08,f_*.3) for p in P_],[(p[0],p[1]) for p in P_],[q for i in range(k_) for q in((0,1+i,1+(i+1)%k_) if f_>0 else (0,1+(i+1)%k_,1+i))],None,[(.7,.8,.8,.4)]*len(P_),ti)
        for i in range(int(L/.9)):
            z=Z0+.4+i*.9
            for q in(1,-1):t.trave((0,y+.18,z),(q*.62,y-.33,z+.12),.035,.035,None,'miele',(0,1,0),1,.006,.004)
    else:
        for q in(1,-1):t.trave((q*.07,y-.05,Z0-.02),(q*.07,y-.05,Z1+.02),.19,.025,None,ti_l,A3((q*s_,c,0)),4,.005,.004)
    m.add(t,M);return an
def abbaino(m,M,w,h,prof,ti_l,st,ti,tipo,ti_t,ti_p):
    """abbaino: M porta al filo della facciata, a terra al centro; il tetto entra nella falda per 'prof'"""
    m.parete(M,-w/2,w/2,0,h,[(-.36,.36,.22,h-.14)],st,ti,0,None,h,.12)
    for x in(-1,1):m.trave((x*(w/2-.05),0,.01),(x*(w/2-.05),h,.01),.11,.12,M,ti_l,(0,0,1),2)
    m.trave((-w/2,h-.05,.01),(w/2,h-.05,.01),.12,.12,M,ti_l);m.finestra(M@T(0,.22,0),.72,h-.36,ti_l,ti_p,.10,'legno',0,(1,1),False,False,None,.055)
    for x in(-1,1):a,b,c=(x*w/2,0,0),(x*w/2,h,0),(x*w/2,h,-prof);q=[a,b,c] if x<0 else [a,c,b];n=(x,0,0);uo=m.caso();m.v('assi',q,[n]*3,[(uo[0]+p[1],uo[1]+p[2]) for p in q],[0,1,2],M,[(.8,1,.9,.5)]*3,'miele')
    timpano(m,M,w,h,w*.42,st,ti);tetto(m,w,-prof-.6,0,h,w*.42,tipo,ti_t,.22,.18,ti_l,None,'',M,False)
def edera(m,M,w,h,n=70,seme=0,mat='f_edera',basso=True,k=.62):
    if m.d:n,k=n//5,k*1.9
    """rampicante: fronde piatte sul muro, fitte in basso, che pendono in fuori"""
    r=random.Random(seme);
    for i in range(n):
        t=r.random()**1.25;y=h*t if basso else h*(1-t);x=(r.gauss(0,.24)*(1-.35*t if basso else 1)+.10*math.sin(y*2.3+seme))*w;q=k*r.uniform(.7,1.25);a=r.uniform(-60,60);inc=r.uniform(8,34);N_=M@T(x,y,.05+r.random()*.10,r.uniform(-28,28),1,-inc,a);c=(r.randrange(2),r.randrange(2));o=.55+.45*r.random()
        P=[(-q/2,-q*.55,0),(q/2,-q*.55,0),(q/2,q*.45,0),(-q/2,q*.45,0)];m.raw(mat,P,[(0,.25,.97)]*4,[(c[0]/2,(c[1]+1)/2),((c[0]+1)/2,(c[1]+1)/2),((c[0]+1)/2,c[1]/2),(c[0]/2,c[1]/2)],[0,1,2,0,2,3],N_,A3([(o,1,1,1)]*4))
    for i in range(max(2,n//28) if not m.d else 0):
        x=r.uniform(-.25,.25)*w;p=[(x+.12*math.sin(k_*1.3+i)*w*.2,h*.92*k_/7,.03+.01*math.sin(k_*2.)) for k_ in range(8)];m.tubo('trave','bruno',p,.022,5,M,.008)
def rampicante(m,sup,h,larg,n=260,seme=0,k=.8,rami=5):
    """edera cresciuta davvero: rami che salgono a zig zag, si dividono e portano le fronde; sup(u,y,z) -> punto e angolo sul muro (piano o tondo)"""
    r=random.Random(seme);L=[];coda=[(r.uniform(-.5,.5)*larg,-.1,r.uniform(80,100),h*r.uniform(.55,1.),0) for _ in range(rami)]
    while coda and len(L)<4000:
        u,y,a,al,g=coda.pop();p=[(u,y)];y0=y
        while y<y0+al-(0 if g==0 else 0) and len(p)<60:
            a+=r.gauss(0,16);a+=(90-a)*.16;u+=.28*math.cos(math.radians(a));y+=.28*max(.12,math.sin(math.radians(a)));p.append((u,y))
            if g<3 and r.random()<.17 and y0+al-y>.8:coda.append((u,y,a+r.choice([-1,1])*r.uniform(35,70),(y0+al-y)*r.uniform(.35,.8),g+1))
        L.append((p,g))
    tot=sum(len(p) for p,_ in L);q0=n/max(tot,1)
    for p,g in L:
        for j,(u,y) in enumerate(p):
            t=j/len(p);c=q0*(1.5-.9*t)*(1.35 if y<h*.3 else 1.);c=int(c)+(r.random()<c-int(c))
            if m.d:c=1 if r.random()<c*.30 else 0
            for _ in range(c):
                P0,ang=sup(u+r.gauss(0,.20),max(.05,y+r.gauss(0,.18)),.05+r.random()*.12);q=k*(1.15-.45*t)*r.uniform(.75,1.2)*(1.6 if m.d else 1);N_=T(*P0,ang+r.uniform(-28,28),1,-r.uniform(8,36),r.uniform(-60,60));c2=(r.randrange(2),r.randrange(2));o=.55+.45*r.random()
                m.raw('f_edera',[(-q/2,-q*.55,0),(q/2,-q*.55,0),(q/2,q*.45,0),(-q/2,q*.45,0)],[(0,.25,.97)]*4,[(c2[0]/2,(c2[1]+1)/2),((c2[0]+1)/2,(c2[1]+1)/2),((c2[0]+1)/2,c2[1]/2),(c2[0]/2,c2[1]/2)],[0,1,2,0,2,3],N_,A3([(o,1,1,1)]*4))
        if g==0 and not m.d:m.tubo('trave','bruno',[sup(u,y,.02)[0] for u,y in p],.030,5,None,.008)
def sup_tonda(x,z,R,a0):
    def f(u,y,e):q=R(y) if callable(R) else R;a=math.radians(a0)+u/(R(99) if callable(R) else R);return (x+(q+e)*math.sin(a),y,z+(q+e)*math.cos(a)),math.degrees(a)
    return f
def sup_piana(x,z,a0):
    s,c=math.sin(math.radians(a0)),math.cos(math.radians(a0));return lambda u,y,e:((x+u*c+e*s,y,z-u*s+e*c),a0)
def conci(m,x,z,y0,y1,sx,sz,st='blocchi',ti='calda',a=.50,b=.30):
    """pietre d'angolo alternate; sx, sz: versi in fuori"""
    y=y0;k=0
    while y<y1-.05:
        e=min(m.r.uniform(.26,.36),y1-y);e=y1-y if y1-y-e<.14 else e;w,d=(a,b) if k%2 else (b,a);f=max(0.,y);m.blocco(w,e-.014,d,T(x-sx*(w/2-.035),y,z-sz*(d/2-.035)),st,ti,.022,.007,(1,min(1,.35+f*.8),min(1,.3+f)));y+=e;k+=1
def colpareti(m,w,l,piani,porta,aperta,retro,jet):
    for f in range(piani):
        for si,(ry,pos,L) in enumerate(LATI(w,l)):
            n=int(L//2)
            for i in range(n):
                x,z=pos(-L/2+1+2*i);M=T(x,f*H,z,ry);d=(f==0 and si==porta[0] and i==(n//2 if porta[1] is None else porta[1])) or (retro and f==0 and si==1 and i==n//2)
                if d and aperta:m.colbox(.42,3.1,.38,M@T(-.79,0,-.11));m.colbox(.42,3.1,.38,M@T(.79,0,-.11));m.colbox(1.2,.65,.38,M@T(0,2.45,-.11))
                else:m.colbox(2,3.1,.38,M@T(0,0,-.11))
    if jet and piani>1:
        for q in(1,-1):m.colbox(w,H*(piani-1),.38,T(0,H,q*(l/2+jet-.15)));
def casa(name,w,l,piani=1,seed=0,porta=(0,None),aperta=False,tipo='tegole',ti_tetto='',pietra='pietra',ti_pietra='',ti_int='calce',st_int='intonaco',ti_l='bruno',ti_p='verde',ti_porta='miele',camino=True,camino_st='mattoni',jet=.38,abbaini=0,edere=1,ballatoio=False,graticcio_terra=False,retro=False,pend=50,fiori=True,cornice=None,vetrina=False,portico=False,arco=False,d=0):
    m=Muratore(name+'_%d'%d,seed,d);r=random.Random(seed*97+1);top=piani*H;jet=jet if piani>1 else 0.;hh=math.tan(math.radians(pend))*w/2;cornice=cornice or ('legno' if graticcio_terra else 'pietra')
    colpareti(m,w,l,piani,porta,aperta,retro,jet);pt=[]
    for f in range(piani):
        y=f*H;j=jet if f else 0.;terra=f==0 and not graticcio_terra
        for si,(ry,pos,L0) in enumerate(LATI(w,l+2*j)):
            L=L0;n=int(round(L0/2)) if si<2 or not j else int(round(l/2));x,z=pos(0);M=T(x,y,z,ry);passo=L/n;B=[];kind=[]
            for i in range(n):
                t=-L/2+passo*(i+.5)
                if f==0 and ((si==porta[0] and i==(n//2 if porta[1] is None else porta[1])) or (retro and si==1 and i==n//2)):B.append((t-.58,t+.58,0.,2.32));kind.append('P');pt.append((M@T(t,0,0),si));continue
                q=r.random()
                if f==0 and si==0 and vetrina:B.append((t-.70,t+.70,.80,2.15));kind.append('V');continue
                if q<(.62 if si<2 else .48):
                    g=(.48,1.02,2.12) if r.random()<.6 else (.31,1.05,2.10);B.append((t-g[0],t+g[0],g[1],g[2]));kind.append('F')
            sp=SP if terra or aperta else .24
            if f==0:m.__dict__.setdefault('finestre_dentro',{})[si]=B
            if terra:
                m.parete(M,-L/2,L/2,-.05,H,B,pietra,ti_pietra,0,0.,H-.02,sp,ca=.5)
            else:
                pf=.045;m.parete(M,-L/2,L/2,0 if f else .5,H,B,st_int,ti_int,-pf,None if f else .5,H-.12,sp-pf,ca=.5,sporco=.6)
                if not f:m.parete(M,-L/2-.0,L/2+.0,-.05,.5,[(b[0]-.18,b[1]+.18,-.05,.5) for b,k in zip(B,kind) if k=='P'],pietra,ti_pietra,.07,0.,None,.1);m.faccia('blocchi',(-L/2-.07,.5,.09),(L/2+.07,.5,.09),(L/2+.07,.54,-.05),(-L/2-.07,.54,-.05),M,'calda',[(1,.7,.55)]*4)
                telaio(m,M,L,0 if f else .52,H if f else H-.52,[b for b,k in zip(B,kind) if k!='P'],ti_l,True,montanti=[-L/2+passo*i for i in range(1,n)] if f else [q for q in [-L/2+passo*i for i in range(1,n)] if not any(b[0]-.3<q<b[1]+.3 for b,k in zip(B,kind) if k=='P')],seme=seed*31+si+f*7)
            for b,k in zip(B,kind):
                if k=='P':continue
                W,h_=b[1]-b[0],b[3]-b[2];MF=M@T((b[0]+b[1])/2,b[2],0);gr=k=='V'
                m.finestra(MF,W,h_,ti_l,None if gr else (ti_p if W<.99 and r.random()<.8 else None),.13,'pietra' if terra else 'legno',1. if r.random()<.35 else 0.,(3,1) if gr else ((1,1) if W>.7 else (0,2)),terra,fiori and not gr and r.random()<(.45 if si==0 else .15),None)
                if terra:       # stipiti e architrave di pietra
                    for s_ in(-1,1):
                        for u in range(3):m.blocco(.20 if u%2 else .27,h_/3-.012,.10,MF@T(s_*(W/2+(.10 if u%2 else .135)),h_/3*u,-.02),'blocchi',"calda",.014,.005,(1,.9,1))
    # piano terra: angoli di pietra; zoccolo che affonda nel terreno
    if not graticcio_terra:
        for sx in(1,-1):
            for sz in(1,-1):conci(m,sx*w/2,sz*l/2,-.05,H,sx,sz)
    for ry,pos,L in LATI(w+.22,l+.22):x,z=pos(0);m.parete(T(x,0,z,ry),-L/2,L/2,-2.7,.02,(),pietra,ti_pietra,0,0.,None,0,sporco=1.);m.faccia('blocchi',(-L/2,.02,0),(L/2,.02,0),(L/2-.1,.10,-.13),(-L/2+.1,.10,-.13),T(x,0,z,ry),'calda',[(1,.55,.4)]*4)
    m.colbox(w+.35,2.6,l+.35,T(0,-2.62,0));m.colbox(w,.25,l,T(0,-.2,0))
    # piano sporgente: teste dei travi, mensole, tavolato visto da sotto
    if jet:
        for q in(1,-1):
            ry=0 if q>0 else 180;M=T(0,H,q*l/2,ry);k=int(w/.55)
            for i in range(k+1):x=-w/2+.12+(w-.24)*i/k;m.trave((x,-.02,-.5),(x,-.02,jet+.07),.13,.17,M,ti_l,(0,1,0),1,.012,.004)
            m.faccia('assi',(-w/2,.05,-.4),(w/2,.05,-.4),(w/2,.05,jet),(-w/2,.05,jet),M,'miele',[(.45,1,1)]*4)
            for x in(-w/2+.12,w/2-.12)+((0,) if w>5 else ()):
                if q==porta[0]*-2+1 and abs(x-(0 if porta[1] is None and int(w//2)%2 else 9))<.7:continue
                m.trave((x,-.85,.02),(x,-.10,jet-.02),.13,.14,M,ti_l,(0,0,1),2)
    for M,si in pt:m.porta(M@T(0,0,-.02),1.12,2.28,ti_porta,ti_l,(100 if aperta and si==porta[0] else None),cornice,arco)
    # frontoni
    for q in(1,-1):
        z=q*(l/2+jet);M=T(0,0,z,0 if q>0 else 180);bw=.36 if w>5 else .28;b0,b1=top+hh*.20,top+hh*.20+min(1.0,hh*.30);timpano(m,M,w,top,hh,st_int,ti_int,(bw,b0,b1),-.045)
        m.trave((-w/2,top+.0,0),(w/2,top+.0,0),.2,.2,M,ti_l,(0,1,0),4);yc=b1+.10;xc=w/2*(1-(yc-top)/hh);m.trave((-xc,yc,.0),(xc,yc,.0),.16,.16,M,ti_l,(0,1,0),3);m.trave((0,yc,0),(0,top+hh-.1,0),.15,.15,M,ti_l,(0,0,1),2)
        for s_ in(-1,1):
            m.trave((s_*(bw+.07),top+.1,0),(s_*(bw+.07),yc,0),.13,.15,M,ti_l,(0,0,1),2);x1=w/2*.80;m.trave((s_*(bw+.62 if w>5 else bw+.4),top+.1,-.01),(s_*(bw+.62 if w>5 else bw+.4),top+hh*(1-(bw+(.62 if w>5 else .4))/(w/2))-.05,-.01),.13,.14,M,ti_l,(0,0,1),2)
            m.trave((s_*w/2*.98,top+.06,-.012),(s_*.05,top+hh-.10,-.012),.16,.15,M,ti_l,(0,0,1),3)
        for y in(b0-.06,b1+.0):m.trave((-bw,y,.0),(bw,y,.0),.13,.12,M,ti_l)
        m.finestra(M@T(0,b0,0),2*bw,b1-b0-.06,ti_l,ti_p if w>5 else None,.12,'legno',1.,(1,1) if bw>.3 else (0,1),False,False,172,.055);m.colmesh([[-w/2,top,0],[w/2,top,0],[0,top+hh,0]],[0,1,2,0,2,1],M)
    an=tetto(m,w,-l/2-jet,l/2+jet,top,hh,tipo,ti_tetto,.48,.55,ti_l)
    if camino:
        s_=r.choice([1,-1]);x=s_*w*.17;m.camino(x,-l*.22*r.choice([1,-1]),top+hh*.35,top+hh+.75,.86,.62,camino_st,'',r.choice([1,2,2]))
    for i in range(abbaini):
        s_=1 if (i+seed)%2 else -1;zz=[-l*.20,l*.20,0][i%3] if abbaini>1 else r.choice([-1,1])*l*.12;f=.42;x=s_*w/2*(1-f)+s_*.30;yb=top+hh*f-.30*math.tan(an)+.1;abbaino(m,T(x,yb-.1,zz,90*s_),1.35,1.15,1.15/math.tan(an)+.25,ti_l,st_int,ti_int,tipo,ti_tetto,None)
    if ballatoio and piani>1:ballatoio_(m,w,l,jet,ti_l)
    if portico:
        M=T(0,0,l/2);n=3
        for x in(-w/2+.12,w/2-.12):m.trave((x,0,1.5),(x,2.35,1.5),.16,.16,M,ti_l,(0,0,1),3);m.colbox(.2,2.3,.2,M@T(x,0,1.5))
        m.trave((-w/2,2.42,1.5),(w/2,2.42,1.5),.16,.18,M,ti_l,(0,1,0),3)
        an2=math.atan2(.55,1.75);ww=(0,math.sin(an2),-math.cos(an2));falda(m,A3((-w/2-.15,2.40,l/2+1.75)),(1,0,0),ww,w+.3,1.9,tipo,ti_tetto);m.faccia('assi',(w/2+.1,2.36,l/2+1.72),(-w/2-.1,2.36,l/2+1.72),(-w/2-.1,2.9,l/2),(w/2+.1,2.9,l/2),None,'miele',[(.5,1,1)]*4)
        for i in range(int(w/.6)+1):x=-w/2+.1+(w-.2)*i/int(w/.6);m.trave((x,2.36,1.7),(x,2.86,.0),.08,.10,M,ti_l,(0,1,0),1)
    if aperta:interno(m,w,l,piani,porta,retro,st_int,ti_l)
    for i in range(edere):
        si=r.choice([0,1,2,3]) if i else r.choice([1,2,3]);ry,pos,L=LATI(w,l)[si];x,z=pos(r.choice([-1,1])*(L/2-.75));edera(m,T(x,0,z,ry),1.7,r.uniform(2.4,min(top,4.6) if si>1 or not jet else 2.6),95,seed*7+i)
    return m
def ballatoio_(m,w,l,jet,ti_l):
    M=T(0,H,l/2+jet);d=1.0
    for i in range(int(d/.2)):m.asse(w-.1,.04,.19,M@T(0,.02,.1+i*.2),'trave','miele','x')
    for x in(-w/2+.15,-w/6,w/6,w/2-.15):m.trave((x,-.08,-.3),(x,-.08,d+.05),.11,.14,M,ti_l,(0,1,0),1);m.trave((x,-.95,-jet+.02),(x,-.16,d-.15),.10,.11,M,ti_l,(0,0,1),2)
    def rin(a,b,n):
        a,b=A3(a),A3(b);m.trave(a+(0,.98,0),b+(0,.98,0),.09,.07,M,ti_l);m.trave(a+(0,.14,0),b+(0,.14,0),.06,.06,M,ti_l)
        for i in range(n+1):
            p=a+(b-a)*i/n
            if i in(0,n):m.trave(p,p+(0,1.02,0),.09,.09,M,ti_l)
            else:m.trave(p+(0,.15,0),p+(0,.96,0),.045,.045,M,ti_l,(0,1,0),1,.008,.002)
    rin((-w/2+.08,.04,d-.05),(w/2-.08,.04,d-.05),int(w/.17));rin((-w/2+.08,.04,.05),(-w/2+.08,.04,d-.05),6);rin((w/2-.08,.04,.05),(w/2-.08,.04,d-.05),6);m.colbox(w,.15,d,T(0,H-.1,l/2+jet+d/2));m.colbox(w,1.1,.1,T(0,H,l/2+jet+d-.05))
def interno(m,w,l,piani,porta,retro,st,ti_l):
    """dentro: intonaco, zoccolo, pavimento di tavole, travi del soffitto"""
    r=random.Random(5);e=SP
    m.faccia('pavimento',(-w/2+.1,.05,l/2-.1),(w/2-.1,.05,l/2-.1),(w/2-.1,.05,-l/2+.1),(-w/2+.1,.05,-l/2+.1),None,'miele',[(.8,.8,1)]*4)
    for si,(ry,pos,L) in enumerate(LATI(w,l)):
        x,z=pos(0);M=T(x,0,z,ry);B=m.finestre_dentro[si]
        m.parete(M,-L/2+e,L/2-e,0,H-.02,B,st,'crema',-e,0.,H-.1,0,True,ca=.5,sporco=.35)
        for x_ in [-L/2+e+.06,L/2-e-.06]+[-L/2+2*i for i in range(1,int(L/2)) if not any(b[0]-.12<-L/2+2*i<b[1]+.12 for b in B)]:m.trave((x_,.05,-e-.03),(x_,H-.05,-e-.03),.14,.10,M,ti_l,(0,0,1),2)
        for a,b in intervalli(-L/2+e,L/2-e,[(b[0],b[1]) for b in B if b[2]<.1]):m.asse(b-a,.14,.03,M@T((a+b)/2,.05,-e-.02),'trave',ti_l,'x')
    k=int(l/1.0)
    for i in range(k):z=-l/2+l*(i+.5)/k;m.trave((-w/2+.1,H-.12,z),(w/2-.1,H-.12,z),.17,.20,None,ti_l,(0,1,0),4,.018,.008,C=(.85,1,1))
    m.faccia('assi',(-w/2+.1,H-.02,-l/2+.1),(w/2-.1,H-.02,-l/2+.1),(w/2-.1,H-.02,l/2-.1),(-w/2+.1,H-.02,l/2-.1),None,'miele',[(.7,1,1)]*4)
def intervalli(a,b,l):
    o=[];
    for x0,x1 in sorted(l):
        if x0>a:o.append((a,x0))
        a=max(a,x1)
    if b>a:o.append((a,b))
    return o
def scrivi(name,f,dove=O,**k):
    a,b=f(name,d=0,**k),f(name,d=1,**k);b.col=[];a.name,b.name=name+'_0',name+'_1';c=Mesh(name);c.col=a.col;a.col=[];write(dove+name+'.glb',[a,b,c]);print(name,a.tris(),b.tris(),flush=True)
CASE={
 'casa1':dict(w=6,l=8,piani=1,seed=1,pietra='sasso',ti_int='ocra',tipo='coppi',ti_p='verde',edere=1),
 'casa2':dict(w=6,l=8,piani=2,seed=2,pietra='pietra',ti_int='calce',ti_p='verde',ballatoio=True,abbaini=1),
 'casa3':dict(w=4,l=6,piani=2,seed=3,pietra='mattoni',ti_int='rosa',tipo='scandole',ti_p='blu',portico=True,edere=0),
 'casa4':dict(w=6,l=6,piani=2,seed=14,pietra='sasso',ti_int='crema',ti_tetto='cotto',ti_p='rosso',abbaini=2,ti_l='nero'),
 'casa5':dict(w=6,l=10,piani=2,seed=5,pietra='pietra',st_int='intonacoV',ti_int='',tipo='coppi',ti_p='blu',abbaini=2,ballatoio=True),
 'casa6':dict(w=4,l=8,piani=1,seed=6,graticcio_terra=True,ti_int='calce',tipo='paglia',ti_p='azzurro',edere=2,pend=52),
 'casa7':dict(w=6,l=8,piani=3,seed=21,pietra='blocchi',ti_int='salvia',ti_p='giallo',tipo='tegole',ti_l='nero',jet=.32,abbaini=1,edere=0),
 'magazzino':dict(w=8,l=12,piani=2,seed=41,pietra='mattoni',ti_int='',st_int='intonacoR',ti_p='bruno',ti_l='nero',tipo='coppi',jet=0.,abbaini=0,edere=0,ti_porta='',fiori=False,pend=46),
 'taverna':dict(w=8,l=12,piani=1,seed=7,aperta=True,pietra='pietra',ti_int='calce',ti_p='rosso',abbaini=2,edere=2,arco=False),
 'bottega':dict(w=6,l=8,piani=1,seed=8,aperta=True,porta=(0,0),pietra='mattoni',ti_int='salvia',tipo='scandole',ti_p='viola',abbaini=1,vetrina=True,ti_l='nero'),
 'casa1a':dict(w=6,l=8,piani=1,seed=11,aperta=True,pietra='sasso',ti_int='calce',tipo='coppi',ti_p='azzurro',edere=1),
 'casa1b':dict(w=6,l=8,piani=1,seed=33,aperta=True,pietra='pietra',ti_int='rosa',tipo='tegole',ti_p='verde',abbaini=1),
 'casa6a':dict(w=4,l=8,piani=1,seed=6,aperta=True,graticcio_terra=True,ti_int='crema',tipo='paglia',ti_p='blu',edere=2,pend=52)}
if __name__=='__main__':
    q=sys.argv[1:]
    for n,k in CASE.items():
        if not q or n in q:scrivi(n,lambda nn,**z:casa(nn,**z),**k)
