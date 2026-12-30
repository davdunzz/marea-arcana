"""Tappeti annodati: si disegna un quarto del tappeto nodo per nodo, come al telaio, con pochi colori di lana; poi ogni nodo prende il suo filo, la sua ombra e un tono appena diverso.
Scrive assets/hd/tap_<nome>_d.webp (colore, alfa = parte che prende il colore della Casa) e _n.webp (normale, ruvidita', ombra).   python3 tools/hd/tappeti.py [nome…]"""
import sys,os,math,numpy as np,cv2
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))+'/assets/hd/'
K=8                                    # pixel di disegno per nodo
# lana: 0 campo (colore della Casa), 1 scuro, 2 avorio, 3 cammello, 4 robbia, 5 indaco, 6 oliva, 7 Casa chiara, 8 rosa antico, 9 celeste
LANA=np.array([[120,120,120],[34,24,24],[214,196,158],[176,128,66],[122,34,26],[34,48,78],[84,86,48],[176,176,176],[172,92,72],[96,122,132]],float);CASA={0:1.,7:.85}
class Telaio:
    def __init__(s,w,h,fondo=0):s.w,s.h=w,h;s.im=np.full((h*K,w*K),fondo,np.uint8)
    def p(s,P):return np.round(np.asarray(P,float)*K*8).astype(np.int32)
    def poli(s,P,c):cv2.fillPoly(s.im,[s.p(P)],int(c),8,3)
    def linea(s,P,c,sp):cv2.polylines(s.im,[s.p(P)],False,int(c),max(1,round(sp*K)),8,3)
    def cerchio(s,x,y,r,c):t=np.linspace(0,2*math.pi,40,False);s.poli(np.stack([x+r*np.cos(t),y+r*np.sin(t)],1),c)
    def fiore(s,x,y,r,cc,n=8,g=0.):
        """rosetta a petali tondi: contorno scuro, petali, cuore"""
        t=np.linspace(0,2*math.pi,n*14,False);f=.80+.20*np.abs(np.cos(n/2*(t+g)))**.6
        for k,c in((1.13,1),(1.,cc[0]),(.66,cc[1]),(.40,1),(.30,cc[2])):s.poli(np.stack([x+r*k*f*np.cos(t),y+r*k*f*np.sin(t)],1),c)
        for i in range(n):a=2*math.pi*(i+.5)/n-g;s.linea([(x+r*.42*math.cos(a),y+r*.42*math.sin(a)),(x+r*.86*math.cos(a),y+r*.86*math.sin(a))],1,.8)
    def foglia(s,x,y,a,l,c,c2=None,w=.30):
        t=np.linspace(0,1,14);q=np.sin(np.pi*t**.75)*l*w;u=np.array([math.cos(a),math.sin(a)]);v=np.array([-u[1],u[0]]);b=.18*l*np.sin(np.pi*t);L=[np.array([x,y])+u*l*k+v*(d+e) for k,d,e in zip(t,q,b)]+[np.array([x,y])+u*l*k+v*(-d*.8+e) for k,d,e in zip(t[::-1],q[::-1],b[::-1])];L=np.array(L);m=L.mean(0);s.poli(m+(L-m)*1.22,1);s.poli(L,c)
        if c2 is not None:s.linea([np.array([x,y])+u*l*k+v*e for k,e in zip(t[2:-2],b[2:-2])],c2,.8)
    def palmetta(s,x,y,r,a,cc):
        """palmetta a ventaglio, girata verso a"""
        u=np.array([math.cos(a),math.sin(a)]);v=np.array([-u[1],u[0]]);o=np.array([x,y],float)
        for k,c,n in((1.12,1,9),(1.,cc[0],9),(.74,1,7),(.66,cc[1],7),(.42,1,5),(.35,cc[2],5)):
            t=np.linspace(-2.25,2.25,90);f=(.86+.14*np.abs(np.cos(n*t/2.25*math.pi/2)))*(1.-.30*(np.abs(t)/2.25)**2);P=[o+(u*math.cos(q)+v*math.sin(q))*r*k*g for q,g in zip(t,f)]+[o-u*r*k*.72];s.poli(P,c)
        for d in(-1,1):s.foglia(*(o-u*r*.55),a+math.pi+d*1.15,r*.85,cc[3],1)
    def viticcio(s,P,c,sp=1.3,ogni=9.,foglie=(6,3),l=5.5):
        P=np.asarray(P,float);s.linea(P,1,sp+1.5);s.linea(P,c,sp);d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];n=int(d[-1]/ogni)
        for i in range(n):
            q=(i+.5)*ogni;x,y=np.interp(q,d,P[:,0]),np.interp(q,d,P[:,1]);x2,y2=np.interp(q+1,d,P[:,0]),np.interp(q+1,d,P[:,1]);a=math.atan2(y2-y,x2-x);s.foglia(x,y,a+(.85 if i%2 else -.85),l*(1-.25*i/max(n,1)),foglie[i%len(foglie)],1)
def spira(x,y,r,a0,giri,verso=1,n=70):t=np.linspace(0,1,n);a=a0+verso*t*giri*2*math.pi;q=r*(1-.86*t**.8);return np.stack([x+q*np.cos(a),y+q*np.sin(a)],1)
def festone(cx,cy,rx,ry,n,am=.10,g=0.,fino=math.pi/2,ex=1.):
    t=np.linspace(0,fino,160);f=1-am+am*np.abs(np.cos(n*(t+g)))**.55;c,q=np.cos(t),np.sin(t);return np.stack([cx+rx*f*np.sign(c)*np.abs(c)**ex,cy+ry*f*np.sign(q)*np.abs(q)**ex],1)
def bordi(T,l,g,c0,fiori,vite):
    """i bordi: l = nodi del bordo grande, g = dei piccoli. (0,0) e' il centro del tappeto, il bordo sta in fondo"""
    W,H=T.w,T.h;tot=l+2*g+8;im=T.im
    def quadro(d,c):a,b=int(max(0,H-d)*K),int(max(0,W-d)*K);im[:a,b:]=c;im[a:,:]=c
    def corri(d0,d1,passo,f):
        """ripete un motivo lungo i due lati: f(x,y,direzione,indice). L'angolo e' un motivo suo"""
        m=(d0+d1)/2;n=max(1,round((W-m)/passo));px=(W-m)/n
        for i in range(n):f((i+.5)*px,H-m,0,i,px)
        n2=max(1,round((H-m)/passo));py=(H-m)/n2
        for i in range(n2):f(W-m,(i+.5)*py,1,i,py)
        f(W-m,H-m,2,0,min(px,py))
    quadro(tot,1);quadro(tot-1.5,2);quadro(tot-3,1);quadro(tot-4,3);
    def picc(x,y,d,i,p):
        c=[4,5,7][i%3];T.fiore(x,y,g*.36,(c,2,3),6)
        if d<2:
            for q in(-1,1):e=p*.5*q;T.linea([(x+(e*.35 if d==0 else 0),y+(e*.35 if d else 0)),(x+(e if d==0 else g*.18),y+(e if d else g*.18))],1,1.);
    corri(tot-4-g,tot-4,g*1.15,picc);quadro(tot-4-g,1);quadro(tot-5-g,2);quadro(tot-6-g,1);quadro(tot-7-g,c0)
    # il viticcio grande va su e giu', le palmette stanno nelle anse
    m0=g+3;m=m0+l/2;n=max(2,round((W-m)/(l*.92)));px=(W-m)/n;n2=max(2,round((H-m)/(l*.92)));py=(H-m)/n2;am=l*.26
    t=np.linspace(0,n,n*30);T.viticcio(np.stack([t*px,H-m+am*np.sin(t*math.pi)],1),vite,1.4,7.5,(6,3),l*.17);t=np.linspace(0,n2,n2*30);T.viticcio(np.stack([W-m+am*np.sin(t*math.pi),t*py],1),vite,1.4,7.5,(6,3),l*.17)
    for i in range(n):x=(i+.5)*px;s_=1 if i%2==0 else -1;T.palmetta(x,H-m-am*.42*s_,l*.27,-s_*math.pi/2,fiori[i%2]) if i%2==0 else T.fiore(x,H-m-am*.45*s_,l*.23,fiori[1][:3],10)
    for i in range(n2):y=(i+.5)*py;s_=1 if i%2==0 else -1;T.palmetta(W-m-am*.42*s_,y,l*.27,math.pi if s_>0 else 0.,fiori[i%2]) if i%2==0 else T.fiore(W-m-am*.45*s_,y,l*.23,fiori[1][:3],10)
    T.im[(H-m0-l-1)*K:,(W-m0-l-1)*K:]=np.where(True,1,1);T.im[(H-m0-l+1)*K:(H-m0-1)*K,(W-m0-l+1)*K:(W-m0-1)*K]=c0;T.fiore(W-m,H-m,l*.40,fiori[0][:3],12);[T.foglia(W-m+l*.36*math.cos(a),H-m+l*.36*math.sin(a),a,l*.18,3,1) for a in np.arange(4)*math.pi/2+math.pi/4]
    # guardia esterna: greca a triangoli e cimosa
    im[(H-m0)*K:,:]=1;im[:,(W-m0)*K:]=1
    for lato,L_ in((0,W),(1,H)):
        p=6.;k=int(L_/p)+1
        for i in range(k):
            for c,q in((2,0.),(4,.5)):
                a=(i+q)*p;b=L_
                tri=[(a,m0-1.5),(a+p,m0-1.5),(a+p/2,3.)] if c==2 else [(a,3.),(a+p,3.),(a+p/2,m0-1.5)]
                P=[(x,H-y) for x,y in tri] if lato==0 else [(W-y,x) for x,y in tri];T.poli(P,c)
    im[(H-2)*K:,:]=1;im[:,(W-2)*K:]=1
    return tot
def isfahan(w=276,h=352):
    """medaglione, cantonali e viticci: il campo prende il colore della Casa"""
    T=Telaio(w,h,0);tot=54+2*13+8;X,Y=w-tot,h-tot
    # campo: spirali con rosette e palmette
    r=np.random.default_rng(4)
    C=[(.32,.62,.23,1),(.74,.47,.22,-1),(.62,.80,.20,1),(.16,.86,.17,-1),(.90,.70,.15,1),(.86,.20,.16,-1),(.50,.36,.13,1),(.38,.93,.13,-1),(.94,.94,.14,1)]
    for i,(a,b,q,v) in enumerate(C):T.viticcio(spira(a*X,b*Y,q*Y*.92,r.uniform(0,6.28),1.28,v),3,1.3,8.5,(6,8,3),7.)
    for i,(a,b,q,v) in enumerate(C):
        if i%2==0:T.palmetta(a*X,b*Y,q*Y*.36,-math.pi/2+(i%3-1)*.5,((8,2,4,6),(9,2,5,6),(4,3,2,6))[i%3])
        else:T.fiore(a*X,b*Y,q*Y*.34,((2,4,3),(9,2,4),(3,5,2))[i%3],9)
    for a,b in((.53,.56),(.20,.70),(.70,.64),(.48,.84),(.80,.86),(.08,.60),(.62,.24),(.95,.44)):T.fiore(a*X,b*Y,5.2,(2,8,1),6)
    # cantonali
    A_=festone(X,Y,-X*.66,-Y*.50,6,.10);cor=[(X,Y)]
    for k,c in((1.0,1),(.985,2),(.955,1),(.94,5)):T.poli(np.concatenate([np.array([[X,Y]])+(A_-[X,Y])*k,cor]),c)
    T.viticcio(spira(X*.80,Y*.86,Y*.105,2.,1.1,1),3,1.2,7.,(8,6),5.5);T.viticcio(spira(X*.93,Y*.70,Y*.085,.5,1.1,-1),3,1.2,7.,(8,6),5.5);T.viticcio(spira(X*.62,Y*.95,Y*.06,3.,1.1,-1),3,1.2,7.,(8,6),5.);T.palmetta(X*.84,Y*.86,17,math.pi*1.22,(4,2,3,6));T.fiore(X*.95,Y*.71,9,(2,8,4),8);T.fiore(X*.62,Y*.955,7,(3,2,4),7)
    # medaglione: anelli a festoni
    for k,c in((1.0,1),(.985,2),(.95,1),(.935,4)):T.poli(np.concatenate([festone(0,0,X*.60*k,Y*.50*k,6,.11),[(0,0)]]),c)
    for a,d in((.20,.0),(.62,.0),(1.02,.0),(1.38,.0)):x,y=X*.60*.70*math.cos(a),Y*.50*.70*math.sin(a);T.viticcio(spira(x,y,14.,a,1.1,1),3,1.1,6.5,(6,7),5.);T.fiore(x,y,7.2,((2,5,3),(7,2,5))[int(a*3)%2],8)
    for k,c in((.52,1),(.505,3),(.47,1),(.455,7)):T.poli(np.concatenate([festone(0,0,X*.60*k,Y*.50*k,4,.14),[(0,0)]]),c)
    T.viticcio(spira(X*.17,Y*.10,12,0.,1.,1),5,1.1,6.,(4,6),4.5);T.fiore(0,0,24,(5,2,4),12);T.fiore(0,0,11,(3,4,2),8)
    # pendente
    T.linea([(0,Y*.50),(0,Y*.60)],1,3.5);T.linea([(0,Y*.50),(0,Y*.60)],3,2.);T.palmetta(0,Y*.605,19,math.pi/2,(5,2,4,6))
    bordi(T,54,13,4,((5,2,3,6),(2,9,4,6)),3);return T
def bucara(w=276,h=352):
    """file di gul ottagonali sul rosso robbia"""
    T=Telaio(w,h,4);tot=40+2*12+8;X,Y=w-tot,h-tot;gx,gy=X/2.5,Y/4.5
    def gul(x,y,a,b):
        o=lambda k,q=.42:[(x+sx*a*k*u,y+sy*b*k*v) for sx,sy,u,v in((1,1,1,q),(1,1,q,1),(-1,1,q,1),(-1,1,1,q),(-1,-1,1,q),(-1,-1,q,1),(1,-1,q,1),(1,-1,1,q))]
        for k,c in((1.,1),(.94,2),(.86,1),(.80,5)):T.poli(o(k),c)
        for sx,sy,c in((1,1,2),(-1,-1,2)):T.poli([(x,y)]+[(x+sx*a*.80*u,y+sy*b*.80*v) for u,v in((1,0),(1,.42),(.42,1),(0,1))],8)
        for k,c in((.44,1),(.38,2),(.28,1),(.22,4)):T.poli(o(k),c)
        for sx in(-1,1):
            for sy in(-1,1):T.poli([(x+sx*a*(.52+d),y+sy*b*(.40+e)) for d,e in((0,.10),(.07,0),(0,-.10),(-.07,0))],1);T.poli([(x+sx*a*(.52+d*.55),y+sy*b*(.40+e*.55)) for d,e in((0,.10),(.07,0),(0,-.10),(-.07,0))],3)
    for i in range(-1,4):
        for j in range(-1,6):gul(i*gx,j*gy,gx*.40,gy*.40)
    for i in range(0,3):
        for j in range(0,5):
            x,y=(i+.5)*gx,(j+.5)*gy
            for a in np.arange(4)*math.pi/2:T.foglia(x+3*math.cos(a),y+3*math.sin(a),a,13,5 if int(a)%2 else 2,1,.24)
            T.fiore(x,y,6,(2,1,8),4)
    bordi(T,40,12,4,((5,2,3,6),(2,5,4,6)),2);return T
def corsia(w=120,h=420):
    """la passatoia: due fasce d'oro e rombi, si ripete nel lungo"""
    T=Telaio(w,h,0);n=6;p=h/n
    for i in range(-1,n+1):
        y=(i+.5)*p
        for k,c in((1.,1),(.93,3),(.84,1),(.78,0)):T.poli([(w*.70*k,y),(0,y+p*.47*k),(-w*.70*k,y),(0,y-p*.47*k)],c)
        T.palmetta(0,y+4,17,math.pi/2,(7,2,3,3));T.fiore(w*.60,y+p/2,12,(3,2,7),8);T.viticcio(spira(w*.36,y,13,0,1.,1),3,1.1,7,(3,7),4.5)
    a=lambda d,c:T.im.__setitem__((slice(None),slice(int((w-d)*K),None)),c)
    a(34,1);a(32,3);a(29,1);a(27,0)
    for i in range(int(h/14)+1):T.fiore(w-15,i*14+7,5.2,(3,2,1),6)
    a(5,1);a(4,3);a(2,1);return T
def annoda(T,n,px=6,seme=1,cas=True):
    """dal disegno alla lana"""
    I=T.im[K//2::K,K//2::K];h,w=I.shape;r=np.random.default_rng(seme);C=LANA[I].copy()
    # la lana tinta a mano cambia tono a fasce orizzontali, e ogni nodo e' un poco diverso
    f=cv2.GaussianBlur(np.repeat(r.normal(0,1,(h,1)),3,1).astype(np.float32),(0,0),9)[:,:1]*1.7+cv2.GaussianBlur(np.repeat((r.random((h,1))<.018).cumsum(0).astype(np.float32)%2,3,1),(0,0),.6)[:,:1]*.10-.05;tono=1+np.clip(f,-.16,.16)[...,None]*np.array([1.,.9,.7])+r.normal(0,.045,(h,w,1));C=C*tono
    us=cv2.resize(r.random((9,7)).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)*.6+cv2.resize(r.random((31,25)).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)*.4;us=np.clip((us-.58)*3.2,0,1)[...,None]*.34;C=C*(1-us)+np.array([150,132,108])*us        # dove si passa di piu' la lana e' lisa
    M=np.zeros((h,w));[M.__setitem__(I==k,v) for k,v in CASA.items()] if cas else None
    # ogni nodo: due ciuffi a V
    y,x=np.mgrid[0:px,0:px]/px;v=np.abs(x-.5)*2;alt=np.clip(1.15-1.1*np.abs(v-.52)-1.25*np.abs(y-.42-.22*(1-v)),0,1)**.7
    A=np.tile(alt,(h,w)).astype(np.float32);H,W=A.shape;ny=(cv2.resize(r.normal(0,1,(h*2,w*2)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC));A=np.clip(A*(.80+.20*np.repeat(np.repeat(r.random((h,w)),px,0),px,1))+ny*.09,0,1.3)
    col=cv2.resize(C.astype(np.float32),(W,H),interpolation=cv2.INTER_NEAREST);sf=cv2.GaussianBlur(col,(0,0),px*.28);col=col*.72+sf*.28;filo=1+r.normal(0,1,(H,W//2+1)).astype(np.float32).repeat(2,1)[:,:W]*.05;col=col*(.60+.46*A)[...,None]*filo[...,None]
    m=cv2.resize(M.astype(np.float32),(W,H),interpolation=cv2.INTER_NEAREST);m=cv2.GaussianBlur(m,(0,0),px*.2);on=cv2.GaussianBlur(ny,(0,0),px*3)*5
    B=(cv2.GaussianBlur(A,(0,0),.8)+on*.5).astype(np.float32);gx=cv2.Sobel(B,cv2.CV_32F,1,0,ksize=3)*.34;gy=cv2.Sobel(B,cv2.CV_32F,0,1,ksize=3)*.34;N=np.stack([-gx,gy],-1);z=1/np.sqrt(1+(N**2).sum(-1));N=N*z[...,None]
    D=np.dstack([np.clip(col,0,255)[...,::-1],np.clip(m*250+2,1,255)]).astype(np.uint8);NN=np.dstack([np.clip((.45+.55*np.clip(A,0,1))*255,1,255)[...],np.full((H,W),246.),(N[...,1]*.5+.5)*255,(N[...,0]*.5+.5)*255])[...,[1,2,3,0]].clip(0,255).astype(np.uint8)
    cv2.imwrite(R+f'tap_{n}_d.webp',D,[cv2.IMWRITE_WEBP_QUALITY,88]);cv2.imwrite(R+f'tap_{n}_n.webp',NN,[cv2.IMWRITE_WEBP_QUALITY,84]);print(n,D.shape,round(os.path.getsize(R+f'tap_{n}_d.webp')/1e6,2),round(os.path.getsize(R+f'tap_{n}_n.webp')/1e6,2),flush=True);return D
if __name__=='__main__':
    for n in sys.argv[1:] or ['isfahan','bucara','corsia']:
        D=annoda(globals()[n](),n,cas=n!='bucara');Q=D[...,:3].astype(float);m=D[...,3:]/255;q=(Q*(1-m)+Q*m*np.array([1.05,.95,.30])[None,None]*1.15).clip(0,255).astype(np.uint8);q=np.vstack([q[::-1],q]);q=np.hstack([q[:,::-1],q]);cv2.imwrite(f'/tmp/porto/s/tap_{n}.jpg',cv2.resize(q,None,fx=.36,fy=.36,interpolation=cv2.INTER_AREA))
