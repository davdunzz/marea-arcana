"""Astralba, i pezzi mobili: ante delle porte, scala che gira, clessidre delle Case, torre dell'astronomia, Ultima Porta, manichini..."""
import sys;_a=sys.argv;sys.argv=['x']
from scuola import *
sys.argv=_a
def nuovo(n):s=St(n,(0,0,0));return s
def via(s):write(OUT+s.n+'.glb',[s.m]);print(s.n,s.m.tris(),end='  ')
def ogiva(s,mat,w,h,k,z,n,y0=0,uv=.5,M=14):
    """lastra a forma di arco pieno, nel piano z"""
    for i in range(M):
        u0,u1=-w/2+w*i/M,-w/2+w*(i+1)/M;faccia(s,mat,[[u0,y0,z],[u1,y0,z],[u1,y0+arc(w,h,u1,k),z],[u0,y0+arc(w,h,u0,k),z]],(0,0,n),uv)
def anta(nome,w,h,k,sp=.11,ferro='ferro',mat='legnoC'):
    s=nuovo(nome);N=5;f=lambda x:arc(2*w,h,w-x,k)-.03
    for i in range(N):
        a,b=w*i/N+.006,w*(i+1)/N-.006
        for z,n in((sp/2,1),(-sp/2,-1)):
            q=[[a,.02,z],[b,.02,z],[b,f(b),z],[a,f(a),z]];o=rg.random();s.m.raw(mat,q if n>0 else q[::-1],[[0,0,n]]*4,(lambda U:U if n>0 else U[::-1])([[0*.9+o,a],[0+o,b],[f(b)*.5+o,b],[f(a)*.5+o,a]]),[0,1,2,0,2,3])
        faccia(s,mat,[[a,f(a),sp/2],[b,f(b),sp/2],[b,f(b),-sp/2],[a,f(a),-sp/2]],(0,1,0),.6)
        for x,n in((a,-1),(b,1)):faccia(s,'legnoS',[[x,0,-sp/2],[x,0,sp/2],[x,f(x),sp/2],[x,f(x),-sp/2]],(n,0,0),.6)
    for y in(.42,h*.36,h*.62):
        L=min(w*.92,w-max(0,(y-(h-alz(2*w,k)))*.30))
        for z in(1,-1):cassa(s,ferro,.0,L,y,y+.10,*sorted((z*sp/2,z*(sp/2+.018))),uv=1);[s.m.lathe('oroP',[(0,.03),(.022,.015),(.028,0)],7,T(.12+i*(L-.2)/3,y+.05,z*(sp/2+.018),rx=90*z)) for i in range(4)]
    for z in(1,-1):s.m.tube('oroP',[[w-.20+.09*math.cos(a),1.25+.09*math.sin(a)-.09,z*(sp/2+.05)] for a in np.linspace(0,2*math.pi,15)],.014,5);s.m.lathe('oroP',[(0,.06),(.04,.03),(.05,0)],8,T(w-.20,1.25,z*sp/2,rx=90*z))
    return s
def torre_astro():
    s=nuovo('torre');m=s.m;r=6.4;H=60.;seg=26
    m.lathe(PC,[(r+1.2,-46),(r+.8,-20),(r+.3,-2),(r,4),(r*.97,H-5)],seg,uv=.5);m.lathe('pietraC',[(r*.97,H-5),(r+1.5,H-2.2),(r+1.5,H-1.7)],seg,uv=.5);m.lathe(PC,[(r+1.5,H-1.7),(r+1.5,H+1.0)],seg,uv=.5);m.lathe(PC,[(r+1.05,H+1.0),(r+1.05,H)],seg,uv=.5);m.lathe('pietraC',[(r+1.62,H+.92),(r+1.62,H+1.1),(r+.95,H+1.1),(r+.95,H+.92)],seg,uv=.5);m.colcyl(r+1.1,H+46-.4,T(0,-46,0),16)
    for y in(12,28,44):m.lathe('pietraC',[(r*.98,y-.25),(r*.98+.24,y-.12),(r*.98+.24,y+.12),(r*.98,y+.25)],seg,uv=.5)
    from_=lambda a,q:(q*math.sin(math.radians(a)),q*math.cos(math.radians(a)))
    for i in range(16):
        a=i*360/16;x,z=from_(a,r+1.28);m.box(PC,1.25,1.0,.62,T(x,H+1.1,z,a),.5)
        a0,a1=[from_(a+q,r+1.28) for q in(-11.4,11.4)];m.colmesh([[a0[0],y,a0[1]] for y in(H-1,H+2.4)]+[[a1[0],y,a1[1]] for y in(H-1,H+2.4)],[0,2,1,1,2,3,0,1,2,1,3,2])
    # finestre
    for lv,y in enumerate((6,16,25,35,46)):
        for k in range(3):
            a=k*120+lv*47;x,z=from_(a,r*.985);M=T(x,y,z,a);P=[(-.55,0),(.55,0)];n=6;ar=[(.55-1.1*(1-math.cos(math.radians(60*i/n))),1.9+1.1*math.sin(math.radians(60*i/n))) for i in range(n+1)];pts=[(.55,0)]+ar+[(-x_,y_) for x_,y_ in ar[::-1][1:]]+[(-.55,0)];Q=[[0,1.2,.05]]+[[p[0],p[1],.05] for p in pts];m.raw('vetroGot',Q,[[0,0,1]]*len(Q),[[q[0]/1.1+.5,1-q[1]/2.9] for q in Q],sum([[0,i+1,i+2] for i in range(len(pts)-1)],[]),M);t=Mesh();t.tube('pietraC',[[p[0],p[1],.08] for p in pts],.12,6,uv=.5);m.add(t,M)
    # terrazza: pavimento con la rosa delle stelle
    P=[[0,H,0]]+[[(r+1.05)*math.cos(2*math.pi*k/seg),H,(r+1.05)*math.sin(2*math.pi*k/seg)] for k in range(seg)];m.raw('maiolica',P,[[0,1,0]]*len(P),[[p[0]*.25,p[2]*.25] for p in P],sum([[0,1+(k+1)%seg,1+k] for k in range(seg)],[]));[m.lathe('oroP',[(q,.012),(q+.09,.012)],40,T(0,H,0),flip=False) for q in(2.2,4.9,6.6)]
    # edicola della porta (verso -z)
    M=T(0,H,-4.9);cassa(s,PC,-1.9,1.9,H,H+4.3,-7.4,-5.3,'xXzY',.45);[cassa(s,PC,*sorted((q*1.05,q*1.9)),H,H+4.3,-5.3,-4.9,'xXZzY',.45) for q in(-1,1)];m.colbox(3.8,4.3,2.1,T(0,H,-6.35));[m.colbox(.85,4.3,.4,T(q*1.475,H,-5.1)) for q in(-1,1)]
    for i in range(12):u0,u1=-1.05+2.1*i/12,-1.05+2.1*(i+1)/12;faccia(s,PC,[[u0,H+arc(2.1,3.4,u0),-4.9],[u1,H+arc(2.1,3.4,u1),-4.9],[u1,H+4.3,-4.9],[u0,H+4.3,-4.9]],(0,0,1),.45);faccia(s,'pietraC',[[u0,H+arc(2.1,3.4,u0),-4.9],[u1,H+arc(2.1,3.4,u1),-4.9],[u1,H+arc(2.1,3.4,u1),-5.3],[u0,H+arc(2.1,3.4,u0),-5.3]],(0,-1,0),.45)
    m.tube('pietraC',[[-1.05,H,-4.86]]+[[-1.05+2.1*i/12,H+arc(2.1,3.4,-1.05+2.1*i/12),-4.86] for i in range(13)]+[[1.05,H,-4.86]],.13,6,uv=.5);s2=nuovo('t');s2.m=m;ogiva(s2,'buio',2.1,3.4,1.,-5.28,1,H);cassa(s,'pietraC',-2.1,2.1,H+4.3,H+4.55,-7.6,-4.7,'xXzZYy',.45);m.lathe('TegoleBlu',[(2.5,0),(1.7,1.1),(.9,2.4),(.1,4.2)],4,T(0,H+4.5,-6.1,45),.45,smooth=False);m.lathe('oroP',[(0,4.1),(.2,4.4),(.08,4.8),(0,5.8)],8,T(0,H+4.5,-6.1))
    # sfera armillare grande, al centro
    m.lathe('pietraC',[(1.5,0),(1.5,.22),(1.2,.24),(1.2,.44),(.5,.46),(.38,1.2),(.6,1.4),(0,1.42)],16,T(0,H,0),uv=.5);m.colcyl(1.35,.46,T(0,H,0),12);m.colcyl(.6,3.,T(0,H,0),8)
    for q,a,b in((1.35,0,0),(1.22,62,18),(1.08,-48,62),(.94,90,0),(1.42,90,90)):m.tube('oroP',[(T(0,H+2.85,0,b,1,a)@A([q*math.cos(t),0,q*math.sin(t),1]))[:3] for t in np.linspace(0,2*math.pi,37)],.035,6)
    m.lathe('gemma',[(.26*math.cos(a),.26*math.sin(a)) for a in np.linspace(-1.57,1.57,9)],16,T(0,H+2.85,0));m.tube('oroP',[[0,H+1.4,0],[0,H+4.3,0]],.03,6)
    # telescopi, panche, lanterne
    for a in(60,180,300):
        x,z=from_(a,5.2);M=T(x,H,z,a);t=Mesh();[t.tube('legnoS',[[0,1.25,0],[.5*math.sin(q),0,.5*math.cos(q)]],.04,6) for q in(0,2.09,4.19)];D=T(0,1.35,0,0,1,-28);t.add((lambda k:(k.lathe('oroP',[(.10,-.8),(.10,-.1),(.13,-.08),(.13,.5),(.17,.52),(.17,1.0),(.19,1.02),(.19,1.12),(.15,1.12),(.02,1.08)],12),k)[1])(Mesh()),D@T(0,0,0,0,1,90));m.add(t,M);m.colcyl(.4,1.6,T(x,H,z),6)
    for a in(120,240):x,z=from_(a,6.2);t=Mesh();t.gltf(OGG+'panca2.glb');[m.colors.setdefault(q[1],q[6]) for q in load(OGG+'panca2.glb')];m.add(t,T(x,H,z,a));m.colbox(1.9,.5,.6,T(x,H,z,a))
    for a in(20,100,160,200,260,340):x,z=from_(a,6.75);m.lathe('ferro',[(.05,0),(.04,1.5),(.10,1.52)],6,T(x,H,z));m.lathe('lampada',[(.07,1.56),(.11,1.68),(.08,1.84)],8,T(x,H,z));m.lathe('ferro',[(.13,1.84),(.02,2.02)],8,T(x,H,z))
    via(s)
def cancelletto():
    s=nuovo('cancelletto');balaustra(s,[0,0,0],[1.27,0,0],1.0,.32,mat='oroP',mano='oroP',col=False);via(s)
def griglia():
    s=nuovo('griglia')
    for i in range(8):x=i*.17;s.m.cyl('ferro',.017,4.5,5,T(x,.05,0));s.m.lathe('ferro',[(.03,0),(0,.16)],5,T(x,4.55,0))
    for y in(.25,2.3,4.3):barra(s,'ferro',[0,y,0],[1.22,y,0],.05,.06)
    s.m.tube('oroP',[[.61+.34*math.cos(a),1.5+.34*math.sin(a),0] for a in np.linspace(0,2*math.pi,25)],.03,6);s.m.tube('oroP',[[.61+.12*math.cos(a),1.5+.12*math.sin(a),0] for a in np.linspace(0,2*math.pi,17)],.02,6);via(s)
def lastra():
    s=nuovo('lastra');cassa(s,PC,-1.45,1.45,0,3.8,-.22,.22,'XxZzY',.5);s.m.colbox(2.9,3.8,.44)
    for z,n in((.225,1),(-.225,-1)):
        s.m.tube('pietraC',[[1.0*math.cos(a),1.9+1.0*math.sin(a),z] for a in np.linspace(0,2*math.pi,33)],.05,6,uv=.5);s.m.tube('gemma',[[.72*math.cos(a),1.9+.72*math.sin(a),z] for a in np.linspace(0,2*math.pi,33)],.022,5)
        for i in range(8):a=i*math.pi/4;s.m.tube('gemma',[[.72*math.cos(a),1.9+.72*math.sin(a),z],[.40*math.cos(a+.39),1.9+.40*math.sin(a+.39),z]],.016,5)
        s.m.lathe('gemma',[(0,.06),(.16,.03),(.2,0)],8,T(0,1.9,z,rx=90*n))
    via(s)
def muro142():
    s=nuovo('muro142');ogiva(s,'MI_UnevenBrick',1.9,3.2,1.,.0,1,uv=.5);s.m.colbox(2.0,3.3,.3,T(0,0,-.2));via(s)
def clessidra():
    s=nuovo('clessidra');m=s.m;m.colors['vetroC']=[.75,.9,.95,1]
    for y in(0,4.2):m.lathe('legnoS',[(0,0),(.95,0),(.95,.10),(.84,.14),(.84,.24),(.95,.28),(.95,.36),(0,.36)],18,T(0,y,0),.8);m.lathe('oroP',[(.97,.14),(1.0,.18),(.97,.22)],20,T(0,y,0))
    for i in range(4):a=math.pi/4+i*math.pi/2;m.lathe('oroP',[(.05,.36),(.09,.5),(.05,.7),(.05,2.0),(.11,2.28),(.05,2.56),(.05,3.9),(.09,4.1),(.05,4.2)],8,T(.80*math.cos(a),0,.80*math.sin(a)))
    m.lathe('vetroC',[(.05,.38),(.52,.5),(.64,.9),(.60,1.5),(.30,2.05),(.07,2.28),(.30,2.51),(.60,3.06),(.64,3.66),(.52,4.06),(.05,4.18)],20);m.colcyl(.95,4.5,None,8);via(s)
    # la sabbia: base a y=0, alta 1, il gioco la scala
    q=nuovo('sabbia');q.m.colors['sabbiaC']=[1,1,1,1];q.m.lathe('sabbiaC',[(.0,0),(.50,.02),(.60,.35),(.58,.80),(.40,.92),(0,1.0)],18);via(q)
def porta_fuori():
    """cornice da appoggiare a un muro esistente, con le ante a parte"""
    s=nuovo('porta_fuori');w,h=2.6,4.2;ogiva(s,'buio',w,h,1.,.03,1);p=[[-w/2,0,0]]+[[-w/2+w*i/14,arc(w,h,-w/2+w*i/14),0] for i in range(15)]+[[w/2,0,0]]
    for r,z,e in((.20,.16,.12),(.12,.34,.02)):s.m.tube('pietraC',[[q[0]*(1+e/w*2),q[1]*(1+e/h),z] for q in p],r,8,uv=.5)
    for x in(-1,1):s.m.lathe('pietraC',[(.30,0),(.30,.3),(.22,.38),(.2,.5)],8,T(x*(w/2+.13),0,.2),uv=.5);s.m.lathe('ferro',[(.02,0),(.07,.05),(.07,.10)],7,T(x*(w/2+.75),2.55,.24));s.m.tube('ferro',[[x*(w/2+.75),2.45,.02],[x*(w/2+.75),2.40,.18],[x*(w/2+.75),2.56,.24]],.02,5);s.m.lathe('lampada',[(.075,2.66),(.11,2.78),(.08,2.94)],8,T(x*(w/2+.75),0,.24));s.m.lathe('ferro',[(.13,2.94),(.02,3.1)],8,T(x*(w/2+.75),0,.24))
    cassa(s,'pietraC',-1.9,1.9,-.02,.10,0,.95,'xXYZ',.5);s.m.colmesh([[-1.9,0,1.05],[1.9,0,1.05],[-1.9,.10,.75],[1.9,.10,.75],[-1.9,.10,0],[1.9,.10,0]],[0,1,2,1,3,2,2,3,4,3,5,4]);t=Mesh();t.lathe('oroP',[(0,.10),(.20,.06),(.26,0)],16,T(0,h+.42,.30,rx=90));s.m.add(t);via(s)
def manichino():
    s=nuovo('manichino');m=s.m;m.lathe('legnoS',[(.42,0),(.40,.07),(.10,.12),(.055,.2),(.055,.95)],10);m.lathe('paglia',[(.10,.80),(.24,.92),(.27,1.15),(.25,1.35),(.16,1.52),(.07,1.58)],12);m.colors['paglia']=[.62,.48,.24,1]
    for y in(.98,1.18,1.38):m.lathe('cuoio',[(.265 if y<1.3 else .235,y-.03),(.285 if y<1.3 else .25,y),(.265 if y<1.3 else .235,y+.03)],12)
    m.tube('legnoC',[[-.62,1.38,0],[.62,1.38,0]],.045,7);[m.lathe('paglia',[(.03,0),(.085,.05),(.09,.32),(.03,.42)],8,T(x,1.38,0,rz=-90 if x>0 else 90)) for x in(.30,-.30)];m.lathe('paglia',[(.06,1.56),(.15,1.66),(.16,1.80),(.09,1.92),(0,1.95)],12);m.lathe('stendO',[(.34,1.86),(.16,1.90),(.13,2.02),(.05,2.24),(0,2.30)],12);m.colors['stendO']=[.30,.10,.42,1]
    t=Mesh();[t.lathe(c,[(0,.012),(r,.010),(r,0)],20,T(0,1.16,.275+q*.006,rx=90)) for q,(r,c) in enumerate(((.17,'cera'),(.115,'casaS'),(.055,'cera')))];m.add(t);m.colcyl(.33,1.95,None,8);via(s)
def ultima_porta():
    """le due ante: 3 x 9.2, con meta' cerchio di rune ciascuna"""
    s=nuovo('ultima_anta');w,h=3.0,9.2;f=lambda x:arc(2*w,h,w-x)-.04
    for i in range(12):
        a,b=w*i/12,w*(i+1)/12
        for z,n in((.2,1),(-.2,-1)):faccia(s,'pietraC',[[a,0,z],[b,0,z],[b,f(b),z],[a,f(a),z]],(0,0,n),.35)
        faccia(s,'pietraC',[[a,f(a),.2],[b,f(b),.2],[b,f(b),-.2],[a,f(a),-.2]],(0,1,0),.35)
    faccia(s,'pietraC',[[w,0,-.2],[w,0,.2],[w,h,.2],[w,h,-.2]],(1,0,0),.35)
    for g in(1,-1):      # gli ornamenti stanno su tutte e due le facce: l'anta destra e' la stessa, girata
        z=.22*g;s.m.tube('oroP',[[.12,.1,z]]+[[x,f(x)-.16,z] for x in np.linspace(.12,w-.10,12)]+[[w-.10,.1,z],[.12,.1,z]],.05,6)
        for r,c,q in((2.35,'oroP',.045),(1.95,'gemma',.03),(1.25,'oroP',.035),(.62,'gemma',.03)):s.m.tube(c,[[w-r*math.sin(a),4.3+r*math.cos(a),z] for a in np.linspace(.03,math.pi-.03,25)],q,6)
        for i in range(7):a=.28+i*(math.pi-.56)/6;s.m.tube('gemma',[[w-1.95*math.sin(a),4.3+1.95*math.cos(a),z],[w-1.25*math.sin(a+.2),4.3+1.25*math.cos(a+.2),z]],.02,5);t=Mesh();t.lathe('oroP',[(0,.10),(.12,.06),(.17,0)],10);s.m.add(t,T(w-1.6*math.sin(a),4.3+1.6*math.cos(a),.2*g,rx=90*g))
        for y in(1.0,2.0):[s.m.lathe('oroP',[(0,.08),(.08,.05),(.11,0)],8,T(.4+q*.55,y,.2*g,rx=90*g)) for q in range(5)]
    s.m.colbox(w,h*.9,.4,T(w/2,0,0));via(s)
def calderone_g():
    s=nuovo('calderone_g');m=s.m;m.cyl('pietraC',1.15,.30,14,T(0,0,0),.5);m.lathe('pietraC',[(1.05,.30),(.98,.46),(.82,.46),(.82,.32)],14,uv=.5);m.lathe('brace',[(.80,.36),(0,.38)],12);[m.box('legnoS',.14,.12,.9,T(0,.36,0,a)) for a in(20,80,140)]
    m.lathe('ferro',[(0,.62),(.50,.66),(.86,.95),(.95,1.30),(.84,1.62),(.92,1.70),(.86,1.72),(.78,1.60),(.84,1.30)],22);[m.lathe('oroP',[(0,.06),(.05,.03),(.06,0)],8,T(.955*math.cos(a),1.28,.955*math.sin(a),-math.degrees(a)+90,1,90)) for a in np.linspace(0,2*math.pi,12,endpoint=False)];[m.tube('ferro',[[.70*math.cos(a),.30,.70*math.sin(a)],[.80*math.cos(a),.95,.80*math.sin(a)]],.06,6) for a in(.5,2.6,4.7)];m.colcyl(1.2,1.6,None,12);via(s)
    q=nuovo('mestolo');q.m.tube('legnoC',[[0,0,0],[.05,1.1,.02],[.10,1.6,.04]],.035,7);q.m.lathe('legnoC',[(0,-.12),(.13,-.06),(.15,.04)],10);via(q)
def ingredienti():
    """barattoli della dispensa"""
    for k,(n,c,al) in enumerate((('petali',[1.,.55,.75,1],.34),('sale',[.92,.95,1.,1],.30),('radice',[.55,.36,.18,1],.36),('squame',[.25,.8,.85,1],.32),('cenere',[.35,.33,.36,1],.28),('miele',[1.,.62,.12,1],.34))):
        s=nuovo('ing_'+n);m=s.m;m.colors['vetroC']=[.75,.9,.95,1];m.lathe('vetroC',[(0,0),(.12,.0),(.14,.03),(.14,al-.06),(.09,al),(.09,al+.03)],14);m.colors['cont']=c
        if n=='petali':[m.lathe('cont',[(0,0),(.05,.02),(0,.05)],6,T(rg.uniform(-.07,.07),.02+i*.02,rg.uniform(-.07,.07),0,1,rg.uniform(0,90))) for i in range(12)]
        elif n=='radice':[m.tube('cont',[[rg.uniform(-.06,.06),.03,rg.uniform(-.06,.06)],[rg.uniform(-.09,.09),.13,rg.uniform(-.09,.09)],[rg.uniform(-.05,.05),al*.85,rg.uniform(-.05,.05)]],.02,5,r2=.006) for i in range(5)]
        elif n=='squame':[m.lathe('cont',[(0,0),(.045,.008),(0,.016)],6,T(rg.uniform(-.08,.08),.02+i*.013,rg.uniform(-.08,.08),0,1,rg.uniform(-40,40))) for i in range(16)]
        else:m.lathe('cont',[(0,.012),(.12,.012),(.125,al*.55),(.06,al*.68),(0,al*.72)],12)
        m.cyl('legnoS',.095,.06,10,T(0,al+.02,0));m.lathe('oroP',[(.143,al*.42),(.147,al*.44),(.147,al*.60),(.143,al*.62)],14);via(s)
if __name__=='__main__':
    rg.seed(3);via(anta('anta',1.3,4.2,1.));torre_astro();cancelletto();griglia();lastra();muro142();clessidra();porta_fuori();manichino();ultima_porta();calderone_g();ingredienti();print('ok')
