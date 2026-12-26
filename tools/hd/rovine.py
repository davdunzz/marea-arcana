"""Rovine costruite pietra per pietra: una facciata d'abbazia, una torre spezzata e una navata. Il muro e' liscio dove e' intero e fatto di conci veri lungo le rotture,
i vani e gli spigoli; sotto ci sono le macerie, sopra l'edera. Prendono il posto dei pezzi di scansione, che da dietro erano gusci neri e non toccavano terra."""
from astralba import *
import numpy as np
R_='/home/claude/marea-arcana/assets/models/oggetti/';HC,LC=.48,.96
def spezzata(*p):xs,ys=zip(*p);return lambda x:float(np.interp(x,xs,ys))
def dentro_og(x,y,w,h):
    """dentro un arco a sesto acuto largo w e alto h (origine in basso al centro)"""
    H=h-w*.866
    if y<0 or abs(x)>w/2:return False
    return y<=H or math.hypot(abs(x)+w/2,y-H)<=w
def mezza(v,y):
    """mezza larghezza del vano a quella quota (0 se li' non c'e' vano)"""
    w,h=v[1],v[3];H=h-w*.866;y-=v[2]
    return 0. if y<0 or y>h else w/2 if y<=H else max(0.,math.sqrt(max(w*w-(y-H)**2,0))-w/2)
def cella(m,M,xa,xb,ya,yb,z,verso,ux,C):
    """un tratto di muro intero: una faccia sola, con le uv che continuano da una cella all'altra"""
    q=[(xa,ya),(xb,ya),(xb,yb),(xa,yb)];q=q if verso>0 else [q[1],q[0],q[3],q[2]];m.v(PI[0],[(x,y,z) for x,y in q],[(0,0,verso)]*4,[(verso*x+ux,48*HC-y) for x,y in q],[0,1,2,0,2,3],M,C,PI[1])
def muro(m,M,x0,x1,top,vani=(),sp=1.1,base=-5,chiusi=(False,False),urti=True):
    """vani: (centro, larghezza, quota, altezza); chiusi: il muro continua oltre quel capo (niente conci di testa)"""
    m.__dict__.setdefault('muri',[]).append((np.linalg.inv(M),x0,x1,top,vani));r=m.r;hc,lc=(HC*3,LC*2) if m.d else (HC,LC);ux=m.caso()[0];nr=int(math.ceil((max(top(x0+(x1-x0)*k/60) for k in range(61))+HC)/hc));b0=int(base*HC/hc) if m.d else base;righe=[]
    for j in range(b0,nr):
        o=-(j%2)*.5*lc;b=[x0];x=x0+o+lc
        while x<x1-.28*lc:
            v=x+(0 if m.d else r.uniform(-.13,.13))
            if v-b[-1]>.3*lc:b.append(v)
            x+=lc
        b.append(x1);y=j*hc;R=[]
        for a,c in zip(b,b[1:]):
            ym=y+hc*.5
            for v in vani:
                hw=mezza(v,ym);lo,hi=v[0]-hw,v[0]+hw
                if hw>.05 and a<hi and c>lo:a,c=(a,min(c,lo)) if lo-a>=c-hi else (max(a,hi),c)
            R.append([a,c,(c-a>.17 and ym<top((a+c)/2)+r.uniform(-.22,.22)) or (y<-hc*1.01 and c>a)])
        righe.append((y,R))
    def pieno(j,a,c):
        """tutto coperto dalla riga j fra a e c?"""
        if j<0:return True
        if j>=len(righe):return False
        return all(ok for p,q,ok in righe[j][1] if q>a+.02 and p<c-.02)
    for j,(y,R) in enumerate(righe):
        i=0
        while i<len(R):
            a,c,ok=R[i]
            if not ok:i+=1;continue
            def intero(k):
                p,q,s=R[k];return s and (R[k-1][2] if k else chiusi[0]) and (R[k+1][2] if k+1<len(R) else chiusi[1]) and pieno(j+1,p,q) and pieno(j-1,p,q)
            if intero(i):
                k=i
                while k+1<len(R) and intero(k+1):k+=1
                for v in(1,-1):cella(m,M,a,R[k][1],y,y+hc,v*sp/2,v,ux,None)
                i=k+1;continue
            su=not pieno(j+1,a,c);s=1. if su and not m.d else .35
            m.blocco(c-a-.012,hc-(.008 if not m.d else 0),sp*(r.uniform(.93,1.05) if not m.d else 1.),M@T((a+c)/2,y,r.uniform(-.03,.03)*(not m.d),r.uniform(-1.6,1.6)*s*(not m.d),1,r.uniform(-.7,.7)*s*(not m.d),r.uniform(-1.1,1.1)*s*(not m.d)),*PI,.035,.018);i+=1
    # le ghiere degli archi, dove il muro sopra c'e' ancora
    for xc,w,q,h in vani:
        p=og(w,h,.0,3 if m.d else 6)
        for (xa,ya),(xb,yb) in zip(p,p[1:]):
            mx,my=(xa+xb)/2,(ya+yb)/2;L=math.hypot(xb-xa,yb-ya)
            if L<.05 or q+my+.35>top(xc+mx):continue
            n=max(1,round(L/.62)) if not m.d else 1
            for k in range(n):
                t=(k+.5)/n;x,y=xa+(xb-xa)*t,ya+(yb-ya)*t
                if q+y<-.2:continue
                m.blocco(L/n-.012,.40,sp+.14,M@T(xc+x,q+y,0,0,1,0,math.degrees(math.atan2(yb-ya,xb-xa))+180),*PI,.03,.010)
    if urti and not m.d:      # corpi: colonne di muro larghe un metro e mezzo, lasciando aperte le porte
        n=max(1,round((x1-x0)/1.4));l=(x1-x0)/n
        for k in range(n):
            xm=x0+(k+.5)*l
            if any(v[2]<.6 and abs(xm-v[0])<v[1]/2+l*.30 for v in vani):continue
            m.colbox(l,max(.6,top(xm)+2.),sp,M@T(xm,-2.,0))
def contrafforte_r(m,M,h,w=1.0,d=1.5):
    y=-5*HC
    while y<h:
        q=d*(1-.55*max(0,y)/h) if y<h-HC else d*.35;m.blocco(w*m.r.uniform(.97,1.03),(HC if not m.d else HC*3)-.006,q,M@T(m.r.uniform(-.02,.02),y,q/2-.05,m.r.uniform(-1,1)),*PI,.035,.016);y+=HC if not m.d else HC*3
    if not m.d:m.colbox(w,h,d,M@T(0,0,d/2))
def macerie(m,M,posti,n,lato=1.):
    """conci caduti, mezzi affondati: posti = [(x, z, raggio)]"""
    if m.d:n=n//5
    for i in range(n):
        x,z,R=posti[m.r.randrange(len(posti))];a=m.r.uniform(0,360);q=R*math.sqrt(m.r.random());k=lato*(1.25-.5*q/max(R,.1))
        m.blocco(m.r.uniform(.42,.98)*k,m.r.uniform(.26,.48)*k,m.r.uniform(.34,.72)*k,M@T(x+q*cos(a),-.16-.10*m.r.random()+(.30*(1-q/R) if m.r.random()<.5 else 0),z+q*sin(a),m.r.uniform(0,360),1,m.r.uniform(-24,24),m.r.uniform(-24,24)),*PI,.05,.03)
def su_muro(m,P):
    for V,x0,x1,top,vani in m.muri:
        x,y,z=(V@np.array([*P,1.]))[:3]
        if abs(z)<1.3 and x0-.1<x<x1+.1:return y<top(x)+.1 and not any(abs(x-v[0])<mezza(v,y)-.12 for v in vani)
    return False
def lana(m,M,L):
    for x,z,a,h,l,s in L:
        v=Muratore('e',s,m.d);rampicante(v,sup_piana(0,0,0),h,l,int(30*h),s,.8,4);Q=M@T(x,0,z,a)
        for (P,N,U,I),C in zip(v.p.get('f_edera',[]),v.vc['f_edera']):
            if su_muro(m,(Q@np.array([*np.asarray(P).mean(0),1.]))[:3]):m.raw('f_edera',P,N,U,I,Q,C)
def facciata(d):
    m=Muratore(f'rovinaA_{d}',31,d);M=T(0,0,0);sp=1.15
    top=spezzata((-8.2,5.4),(-6.6,8.4),(-5.4,7.6),(-3.6,12.2),(-1.4,13.6),(.6,13.0),(2.3,13.3),(3.3,10.2),(4.6,8.6),(6.2,5.0),(7.4,3.2),(8.2,1.8));fin=(0,4.2,4.8,7.2)
    muro(m,M,-8.2,8.2,top,(fin,(0,2.2,-.4,3.9),(-5.3,1.15,3.4,3.6),(5.3,1.15,3.4,2.6)),sp)
    for v in(1,-1):Q=M@T(0,4.8,v*sp/2,0 if v>0 else 180);modana(m,Q,4.2,7.2,[(.52,-.10),(.52,.10),(.40,.20),(.26,.20),(.18,.10),(.06,.06),(0,-.05)]);P=M@T(0,-.4,v*sp/2,0 if v>0 else 180);modana(m,P,2.2,3.9,[(.42,-.10),(.42,.12),(.30,.20),(.18,.20),(.10,.08),(0,-.05)])
    traforo(m,M@T(0,4.8,0),4.2,7.2,0.,.085);m.blocco(5.2,.30,sp+.36,M@T(0,4.52,0),*LI,.03,.008)
    for x,h in((-7.5,6.),(-2.95,8.6),(2.95,7.4),(7.2,2.4)):contrafforte_r(m,M@T(x,0,sp/2),h)
    muro(m,M@T(-7.65,0,-4.4,90),-3.8,3.9,spezzata((-3.8,1.2),(-2.2,3.6),(.2,4.4),(1.4,7.0),(3.9,7.8)),((.2,1.2,2.4,3.2),),1.0);muro(m,M@T(7.65,0,-3.0,90),-2.4,2.5,spezzata((-2.4,.6),(-.6,1.6),(1.,1.4),(2.5,2.6)),(),1.0)
    macerie(m,M,((5.6,2.2,2.6),(6.4,-2.4,3.),(-1.2,-2.6,2.4),(1.2,2.8,1.8),(-6.,-7.6,2.),(-3.6,2.6,1.6)),74);lana(m,M,((-6.2,sp/2+.03,0,6.6,2.2,5),(-3.9,sp/2+.03,0,8.4,1.4,9),(4.2,-sp/2-.03,180,6.,2.,12),(-8.18,-4.4,-90,4.2,3.,17)));return m
def torre_r(d):
    m=Muratore(f'rovinaB_{d}',47,d);M=T(0,0,0);r=m.r;Rm,sp=3.3,.95;hc=HC*(3 if d else 1);n=14 if d else 22;pr=lambda a:3.2+7.8*max(0,math.cos(math.radians(a-150)*.5))**2.2+.7*math.sin(math.radians(a*5));C=2*math.pi*(Rm+sp/2)/n
    def c_e(j,k):
        y=(j+.5)*hc;a=((k+.5*(j%2))*360/n+180)%360-180
        if y<0:return True
        if y>pr(a)+random.Random(j*97+k%n).uniform(-.25,.25):return False
        if abs(a)*math.pi/180*Rm<1.0 and y<2.7:return False                       # la porta
        return not(abs(((a-150+180)%360)-180)<8 and 5.4<y<7.4) and not(abs(((a+95+180)%360)-180)<8 and 3.0<y<4.6)
    for j in range(-5 if not d else -2,int(12/hc)):
        for k in range(n):
            if not c_e(j,k):continue
            a=(k+.5*(j%2))*360/n;y=j*hc;q=[c_e(j,k-1),c_e(j,k+1),c_e(j+1,k),c_e(j+1,k+(1 if j%2 else -1)),c_e(j-1,k),c_e(j-1,k+(1 if j%2 else -1))]
            if all(q):
                for R,v in((Rm+sp/2,1),(Rm-sp/2,-1)):
                    b0,b1=a-180/n,a+180/n;p=[(R*sin(b0),R*cos(b0)),(R*sin(b1),R*cos(b1))];p=p if v>0 else p[::-1];s=[(x/R*v,0,z/R*v) for x,z in p];U=[b0*math.pi/180*(Rm+.5),b1*math.pi/180*(Rm+.5)];U=U if v>0 else U[::-1];m.v(PI[0],[(p[0][0],y,p[0][1]),(p[1][0],y,p[1][1]),(p[1][0],y+hc,p[1][1]),(p[0][0],y+hc,p[0][1])],[s[0],s[1],s[1],s[0]],[(v*U[0],48*HC-y),(v*U[1],48*HC-y),(v*U[1],48*HC-y-hc),(v*U[0],48*HC-y-hc)],[0,1,2,0,2,3],M,None,PI[1])
            else:g=0 if d else 1;m.blocco(C-.01,hc-.008*g,sp*(r.uniform(.94,1.05) if g else 1),M@T(Rm*sin(a)+r.uniform(-.03,.03)*g,y,Rm*cos(a),a+r.uniform(-1.6,1.6)*g,1,r.uniform(-1,1)*g,r.uniform(-1.4,1.4)*g),*PI,.035,.018)
    for v in(1,-1):
        for i in range(0 if d else 9):a=-90+i*22.5;m.blocco(.44,.42,sp+.16,M@T(1.06*sin(a),1.75+1.06*cos(a),Rm*math.cos(1.0/Rm),0,1,0,-a),*PI,.03,.01) if v>0 else None
    for i in range(3 if d else 13):                                              # la scala che non porta piu' da nessuna parte
        a=60+i*(17 if not d else 70);m.blocco(1.25,.24,.62,M@T((Rm-sp/2-.55)*sin(a),.2+i*(.27 if not d else 1.1),(Rm-sp/2-.55)*cos(a),a+90,1),*LI,.03,.012)
    muro(m,M@T(3.4,0,-1.2,-18),0,6.2,spezzata((0,6.4),(1.2,6.0),(2.6,6.5),(4.2,4.4),(5.2,2.6),(6.2,1.0)),((2.6,2.3,-.4,4.2),),.95)
    if not d:
        for k in range(12):
            a=k*30
            if abs(((a+180)%360)-180)<22:continue
            m.colbox(1.95,max(1.,pr(((a+180)%360)-180)+2.),sp,M@T(Rm*sin(a),-2.,Rm*cos(a),a))
    macerie(m,M,((0,0,2.2),(-3.6,3.6,2.2),(-4.6,-.6,2.),(6.6,-1.6,2.2),(1.2,5.2,1.8)),64);A=Rm+sp/2
    for a,h,l,s in((-40,4.,2.2,3),(120,7.,2.4,8),(200,8.5,1.8,14)):
        v=Muratore('e',s,d);rampicante(v,sup_tonda(0,0,A,a),h,l,int(30*h),s,.8,4)
        for (P,N,U,I),C_ in zip(v.p.get('f_edera',[]),v.vc['f_edera']):
            q=np.asarray(P).mean(0);an=(math.degrees(math.atan2(q[0],q[2]))+180)%360-180
            if q[1]<pr(an)+.15 and not(abs(an)<17 and q[1]<2.8):m.raw('f_edera',P,N,U,I,M,C_)
    return m
def navata_r(d):
    m=Muratore(f'rovinaC_{d}',63,d);M=T(0,0,0);sp=1.15;W=3.5
    top=spezzata((-8.6,11.),(-7.2,10.6),(-5.6,11.4),(-3.4,10.8),(-1.6,9.),(.4,9.6),(2.2,9.2),(3.8,7.4),(5.4,7.9),(6.9,7.0),(7.8,4.2),(8.6,2.4));v=[(-5.3,W,-.4,6.9),(0,W,-.4,6.9),(5.3,W,-.4,6.9),(-5.3,1.1,7.7,2.3)]
    muro(m,M,-8.6,8.6,top,v,sp)
    for x in(-2.65,2.65,-7.8,7.8):                                               # semicolonne con base e capitello, davanti e dietro
        for z in(1,-1):
            h=4.4 if x<7 else 2.9;Q=M@T(x,0,z*(sp/2+.02));m.tornio(*LI,[(.52,-1.2),(.52,.24),(.44,.32),(.48,.42),(.36,.52),(.32,.60),(.315,h)]+([(.36,h+.06),(.34,h+.14),(.46,h+.44),(.56,h+.60),(.56,h+.74),(0,h+.74)] if x<7 else [(.20,h+.10),(0,h+.05)]),8 if d else 16,Q)
    for x in(-5.3,0,5.3):
        for s in(1,-1):modana(m,M@T(x,-.4,s*sp/2,0 if s>0 else 180),W,6.9,[(.46,-.10),(.46,.08),(.34,.17),(.20,.17),(.12,.06),(0,-.05)])
    muro(m,M@T(-8.6,0,-.2,90),-4.4,4.4,spezzata((-4.4,7.2),(-3.2,11.4),(-1.6,14.6),(-.2,15.2),(1.2,13.6),(2.4,14.),(3.4,9.4),(4.4,6.)),((-1.7,1.35,2.8,8.2),(1.7,1.35,2.8,7.6)),1.25)
    for z in(-1.7,1.7):
        for s in(1,-1):modana(m,M@T(-8.6,0,-.2,90)@T(z,2.8,s*.625,0 if s>0 else 180),1.35,8.2 if z<0 else 7.6,[(.36,-.08),(.36,.10),(.24,.16),(.14,.14),(0,-.05)])
    for z,h in((-3.9,6.4),(3.7,5.6)):contrafforte_r(m,M@T(-9.2,0,z-.2,-90),h)
    macerie(m,M,((7.6,1.8,2.4),(5.2,-2.2,2.4),(-.4,2.6,1.8),(-6.6,-4.6,2.),(-11.2,1.,1.8),(1.6,-2.8,1.6)),78);lana(m,M,((-7.8,sp/2+.03,0,8.6,1.2,4),(-2.7,-sp/2-.03,180,8.6,1.8,7),(2.6,sp/2+.03,0,8.,1.8,11),(-4.,sp/2+.03,0,9.6,1.4,23),(-9.25,-.2,-90,9.,2.2,19)));return m
if __name__=='__main__':
    for n,f in(('rovinaA',facciata),('rovinaB',torre_r),('rovinaC',navata_r)):
        l=[invecchia(f(k),0.,False,1.25) for k in(0,1)];print(n,[x.tris() for x in l],sorted(l[0].p),len(l[0].col));write(R_+n+'.glb',l)
