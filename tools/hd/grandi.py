"""Gli edifici dei paesi grandi: chiesa col campanile, palazzo con l'orologio, casa stretta di citta', cascina. Stessi pezzi di case.py e borgo.py."""
from borgo import *
def _arco(m,M,w,h,tipo=1.):
    """finestra alta di pietra con la punta"""
    m.finestra(M,w,h,'nero',None,.22,'pietra',tipo,(1,int(h/.55)),False,False)
    for s in(-1,1):
        for u in range(int(h/.36)):m.blocco(.18 if u%2 else .26,.345,.13,M@T(s*(w/2+(.09 if u%2 else .13)),.36*u,-.02),'blocchi','calda',.014,.005)
    for s in(-1,1):m.blocco(w*.74,.26,.16,M@T(s*w*.27,h+.10,-.02,0,1,0)@T(0,0,0),'blocchi','calda',.03,.005)
    m.blocco(.26,.44,.18,M@T(0,h+.12,-.02),'blocchi','calda',.02,.004)
def _porta_grande(m,M,w=1.7,h=2.9):
    for s in(-1,1):m.porta(M@T(s*w/4,0,-.10),w/2-.02,h-.25,'bruno','nero',None,'legno',False,False,'assiV')
    for s in(-1,1):
        for u in range(8):m.blocco(.26 if u%2 else .36,.385,.26,M@T(s*(w/2+(.13 if u%2 else .18)),.40*u-.02,.02),'blocchi','calda',.02,.005)
    m.blocco(w+1.1,.42,.34,M@T(0,h+.12,.04),'blocchi','calda',.03,.005);m.blocco(w+1.5,.16,.46,M@T(0,h+.54,.06),'blocchi','calda',.03,.004)
    for i in range(3):m.blocco(w+1.5+.5*(2-i),.16,.45,M@T(0,-.02-.16*(2-i)-.0,.30+.36*(2-i)),'blocchi','calda',.03,.004)
def chiesa(d=0):
    m=Muratore('chiesa_%d'%d,31,d);w,l,h=8,15,6.2;hh=math.tan(rad(54))*w/2
    for si,(ry,pos,L) in enumerate(LATI(w,l)):
        x,z=pos(0);M=T(x,0,z,ry);B=[];K=[]
        if si==0:B=[(-.85,.85,0.,2.9),(-.62,.62,3.9,5.3)];K=['P','R']
        elif si>1:
            n=4
            for i in range(n):t=-L/2+L*(i+.5)/n;B.append((t-.42,t+.42,1.7,4.7));K.append('F')
        m.parete(M,-L/2,L/2,-.05,h,B,'pietra','',0,0.,h-.02,.36,ca=.5)
        for b,k in zip(B,K):
            c=(b[0]+b[1])/2
            if k=='P':_porta_grande(m,M@T(c,0,0))
            elif k=='R':
                m.finestra(M@T(c,b[2],0),1.24,1.4,'nero',None,.22,'pietra',1.,(3,3),False,False)
                for q in range(12):a=q*30;m.blocco(.42,.24,.16,M@T(.86*cos(a),b[2]+.70+.86*sin(a)-.12,-.02),'blocchi','calda',.03,.004)
            else:_arco(m,M@T(c,b[2],0),.84,3.0)
        if si>1:       # contrafforti
            for i in range(5):t=-L/2+.35+(L-.7)*i/4;m.blocco(.62,3.9,.70,M@T(t,-.05,.33),'blocchi','calda',.04,.01);m.blocco(.62,.5,.52,M@T(t,3.8,.20,0,1,22),'blocchi','calda',.04,.008);m.colbox(.62,4,.7,M@T(t,0,.33))
    for sx in(1,-1):
        for sz in(1,-1):conci(m,sx*w/2,sz*l/2,-.05,h,sx,sz,'blocchi','calda',.6,.36)
    for ry,pos,L in LATI(w+.26,l+.26):x,z=pos(0);m.parete(T(x,0,z,ry),-L/2,L/2,-3,.3,(),'blocchi','',0,0.,None,0);m.faccia('blocchi',(-L/2,.3,0),(L/2,.3,0),(L/2-.13,.42,-.13),(-L/2+.13,.42,-.13),T(x,0,z,ry),'calda',[(1,.7,.4)]*4)
    for q in(1,-1):
        M=T(0,0,q*l/2,0 if q>0 else 180);timpano(m,M,w,h,hh,'pietra','',(.40,h+1.2,h+2.5),0.);m.finestra(M@T(0,h+1.2,0),.8,1.24,'nero',None,.2,'pietra',1.,(1,2),False,False);m.colmesh([[-w/2,h,0],[w/2,h,0],[0,h+hh,0]],[0,1,2,0,2,1],M)
        m.blocco(.34,.34,.34,M@T(0,h+hh+.35,.1),'blocchi','calda',.03);m.blocco(.16,1.1,.12,M@T(0,h+hh+.6,.1),'ferro','carbone',.02);m.blocco(.62,.14,.12,M@T(0,h+hh+1.15,.1),'ferro','carbone',.02)
    tetto(m,w,-l/2,l/2,h,hh,'ardesia','',.30,.45,'nero')
    # abside tonda dietro
    m.tornio('blocchi','calda',[(2.75,-3),(2.75,.3),(2.62,.42),(2.6,4.4),(2.85,4.55),(2.85,4.75)],20,T(0,0,-l/2),True,None,360,lambda y:(1,.9,.8));m.tornio('ardesia','',[(2.95,4.7),(0,7.4)],20,T(0,0,-l/2),False);m.colcyl(2.7,4.8,T(0,0,-l/2),10)
    # campanile
    t=torre('campanile',6,4,d);m.add(t,T(-w/2-2.05,0,l/2-2.4));m.colbox(4.3,18.5,4.3,T(-w/2-2.05,0,l/2-2.4))
    for a in(0,90,180,270):       # la cella campanaria: aperture scure in alto
        q=T(-w/2-2.05,0,l/2-2.4)@T(0,0,0,a);m.blocco(.9,1.7,.10,q@T(0,15.6,2.06),'liscia','nero',.02,.003,(.3,.3,.3));m.blocco(1.2,.2,.24,q@T(0,17.3,2.10),'blocchi','calda',.03,.004)
    edera(m,T(w/2,0,-l*.30,90),2.0,4.6,120,7);return m
def municipio(d=0):
    w,l=12,9;m=casa('municipio',w,l,3,77,(0,None),False,'ardesia','','blocchi','calda','crema','intonaco','nero','blu','bruno',True,'blocchi',.34,2,1,False,False,False,44,True,None,False,False,True,d=d);h=9.;hh=math.tan(rad(44))*w/2
    # portico d'archi sul davanti
    M=T(0,0,l/2);n=5
    for i in range(n+1):
        x=-w/2+.35+(w-.7)*i/n;m.blocco(.62,.30,.62,M@T(x,-.05,2.2),'blocchi','calda',.03);m.blocco(.46,2.35,.46,M@T(x,.2,2.2),'blocchi','calda',.03,.006);m.blocco(.70,.26,.70,M@T(x,2.52,2.2),'blocchi','calda',.03);m.colbox(.5,2.8,.5,M@T(x,0,2.2))
    m.trave((-w/2-.1,2.98,2.2),(w/2+.1,2.98,2.2),.40,.42,M,'nero',(0,1,0),5)
    for i in range(int(w/.62)+1):x=-w/2+.1+(w-.2)*i/int(w/.62);m.trave((x,3.05,2.35),(x,3.42,-.05),.10,.13,M,'nero',(0,1,0),1)
    an=math.atan2(.55,2.5);falda(m,A3((-w/2-.25,3.06,l/2+2.75)),(1,0,0),(0,math.sin(an),-math.cos(an)),w+.5,2.8,'ardesia','');m.faccia('assi',(w/2+.2,3.02,l/2+2.7),(-w/2-.2,3.02,l/2+2.7),(-w/2-.2,3.55,l/2),(w/2+.2,3.55,l/2),None,'miele',[(.5,1,1)]*4)
    m.faccia('lastre',(-w/2-.3,.03,2.7),(w/2+.3,.03,2.7),(w/2+.3,.03,0),(-w/2-.3,.03,0),M,'',[(1,.8,.8)]*4);m.parete(M@T(0,0,2.7),-w/2-.3,w/2+.3,-2.2,.03,(),'blocchi','',0,0.,None,0);m.colbox(w+.6,2.2,2.7,M@T(0,-2.17,1.35))
    # torretta dell'orologio sul colmo
    b=h+hh-2.3;q=T(0,b,l/2-2.2)
    for ry,pos,L in LATI(2.4,2.4):
        x,z=pos(0);F=q@T(x,0,z,ry);m.parete(F,-1.2,1.2,-.6,4.2,(),'blocchi','calda',0,None,4.2,0);m.tornio('liscia','crema',[(0,.05),(.80,.05),(.80,0)],28,F@T(0,2.75,.02,0,1,90),False);m.anello(F@T(0,2.75,.09),.82,.06,28,'ferro','ottone' if False else 'carbone')
        for k in range(12):a=k*30;m.blocco(.05,.16 if k%3 else .24,.03,F@T(.64*sin(a),2.75+.64*cos(a)-.08,.08),'ferro','carbone',.004,.0)
        m.blocco(.05,.52,.03,F@T(.0,2.75,.10),'ferro','carbone',.004,.0);m.blocco(.34,.05,.03,F@T(.17,2.73,.10),'ferro','carbone',.004,.0)
    guglia_q(m,2.4,b+4.2,3.4,'ardesia','',.30);return m
TUTTI2={'chiesa':chiesa,'municipio':municipio}
CASE2={'casa8':dict(w=4,l=8,piani=3,seed=52,pietra='mattoni',ti_int='ocra',tipo='tegole',ti_p='bordeaux' if False else 'rosso',ti_l='nero',jet=.34,abbaini=0,edere=0,pend=54),
 'casa9':dict(w=6,l=12,piani=1,seed=63,pietra='sasso',ti_int='calce',graticcio_terra=True,tipo='paglia',ti_p='verde',edere=2,abbaini=0,pend=50)}
if __name__=='__main__':
    q=sys.argv[1:]
    for n,f in TUTTI2.items():
        if not q or n in q:scrivi2(n,lambda d=0,f=f:f(d))
    for n,k in CASE2.items():
        if not q or n in q:scrivi(n,lambda nn,**z:casa(nn,**z),**k)
