"""Il balcone in cima alla torre grande di Astralba (quello della visione): mensolone a gradoni, balaustra, portafinestra ogivale.
Origine al centro del pavimento, +z verso il vuoto."""
from astralba import *
def balcone(d):
    m=Muratore(f'balcone_{d}',11,d);M=T(0,0,0);R=4.;sg=22 if d else 56
    # sotto: goccia, cinque tori sempre piu' larghi, fila di mensole
    m.tornio(*LI,[(0,-5.35),(.16,-5.28),(.30,-5.08),(.33,-4.90),(.24,-4.70),(.36,-4.62),(.46,-4.54)],max(10,sg//2),M);r,y=.46,-4.54
    for i in range(5):
        a,b=.63+.02*i,.76;m.tornio(*(PI if i%2 else LI),[(r,y),(r+a*.45,y+b*.10),(r+a*.80,y+b*.30),(r+a*.97,y+b*.56),(r+a,y+b*.72),(r+a*.93,y+b*.90),(r+a*.93,y+b)],sg,M);r+=a*.93;y+=b
    m.tornio(*PI,[(r,y),(R-.32,y+.10),(R-.32,-.34)],sg,M);k=26;mensole(m,M@T(0,-.34,0),[((R-.34)*sin(360*i/k),(R-.34)*cos(360*i/k),360*i/k) for i in range(k)],.22,.40,.36)
    m.tornio(*LI,[(R-.34,-.34),(R+.04,-.34),(R+.14,-.24),(R+.14,-.12),(R+.05,-.05),(R+.02,0),(R-.45,0)],sg,M)
    K=sg;P=[(0,0,0)]+[((R-.4)*sin(360*i/K),0,(R-.4)*cos(360*i/K)) for i in range(K+1)];I=sum([[0,i+1,i+2] for i in range(K)],[]);m.v('lastre',P,[(0,1,0)]*len(P),[(p[0],p[2]) for p in P],I,M,None,'')
    # balaustra
    q=R-.19;m.tornio(*LI,[(q+.17,0),(q+.17,.13),(q+.12,.18),(q-.12,.18),(q-.17,.13),(q-.17,0)],sg,M)
    m.tornio(*LI,[(q-.14,.86),(q+.14,.86),(q+.21,.92),(q+.21,.98),(q+.14,1.04),(q-.14,1.04),(q-.21,.98),(q-.21,.92),(q-.14,.86)],sg,M)
    po=(-112,-71,-30,30,71,112)
    for i in range(45):
        a=-110+i*5.
        if min(abs(a-p) for p in po)<3.4:continue
        m.tornio(*LI,[(.075,.17),(.04,.86)] if d else [(.075,.17),(.075,.23),(.042,.27),(.086,.41),(.080,.49),(.040,.70),(.062,.77),(.070,.87)],4 if d else 8,M@T(q*sin(a),0,q*cos(a)))
    for a in po:
        Q=M@T(q*sin(a),0,q*cos(a),a);m.blocco(.42,1.12,.42,Q,*LI,.02,.004);m.blocco(.52,.10,.52,Q@T(0,1.12,0),*LI,.02,.004);m.tornio(*LI,[(.10,1.22),(.07,1.27),(.15,1.33),(.19,1.45),(.15,1.58),(.05,1.65),(0,1.66)],8 if d else 14,Q)
    gotica(m,1.5,3.1,M@T(0,.03,-.955),prof=.30)
    if not d:m.colcyl(R,.5,T(0,-.5,0),16)
    return invecchia(rinnova(m,TAB,2.,d),-7.)
if __name__=='__main__':
    l=[balcone(0),balcone(1)];print([x.tris() for x in l],sorted(l[0].p));write(O+'balcone.glb',l)
