"""Dorsi di libri antichi (otto file) e tappeto annodato: disegno a procedura su pelle e lana scansionate. -> assets/tex/libri_{d,n}.webp, tappeto_{d,n}.webp"""
import sys,os,math,random,numpy as np,cv2
sys.path.insert(0,os.path.dirname(__file__));from terreno import leggi
from strati import S
O='/home/claude/marea-arcana/assets/tex/'
def alt2nor(h,k):
    gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)*k;gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)*k;n=np.dstack([np.ones_like(h),gy,-gx]);n/=np.linalg.norm(n,axis=2,keepdims=True);return n      # b,g(gl),r
def libri(L=4096):
    r=random.Random(12);c,nn,ro,ao,d=leggi('brown_leather');pel=cv2.cvtColor(c,cv2.COLOR_BGR2GRAY).astype(np.float32);pel/=pel.mean();pel=cv2.resize(pel,(1024,1024),interpolation=cv2.INTER_AREA);H=L//8;D=np.full((L,L,3),(4,5,7),np.float32);Z=np.zeros((L,L),np.float32);px=L/2.9
    # (rgb, peso): cuoi bruni per lo piu', pergamena, qualche rosso, verde, blu spento
    tin=[((92,58,34),9),((66,42,28),9),((112,74,44),6),((48,33,26),6),((128,96,62),4),((168,144,104),4),((84,30,24),5),((60,22,20),3),((44,54,36),4),((30,42,34),2),((36,44,60),4),((26,28,38),3),((70,54,58),2),((22,20,20),3)];bag=[t for t,w in tin for _ in range(w)]
    for f in range(8):
        base=int((f+.985)*H);x=0
        while x<L:
            if r.random()<.035:x+=int(r.uniform(.01,.05)*px)
            # le opere in piu' tomi vanno a gruppi uguali
            n=r.choice([1]*7+[2,3,4,6]);w=int(r.uniform(.020,.058)*px);h=int(r.uniform(.215,.335)/.36*H*.985);t=np.array(r.choice(bag),np.float32)[::-1]*r.uniform(.72,1.12);ban=r.choice([0,3,4,5,5]);oro=r.random()<.62;et=r.random()<.45;ect=np.array(r.choice([(40,22,18),(24,30,26),(150,126,88)]),np.float32)[::-1]
            for q in range(n):
                if x+w>=L:break
                hh=h+(r.randint(-3,3) if n>1 else 0);y0=base-hh;u=np.linspace(-1,1,w)[None];v=np.linspace(0,1,hh)[:,None];sx,sy=r.randrange(1024-w),r.randrange(1024-hh) if hh<1024 else 0;g=pel[sy:sy+hh,sx:sx+w];pro=np.sqrt(np.clip(1-(u*.93)**2,0,1))
                col=t[None,None]*(g[...,None]**1.3)*(.35+.75*pro[...,None]);z=np.repeat(pro*w*.42,hh,0)+(g-1)*1.6
                usu=np.clip(1-np.minimum(v,1-v)/.05,0,1)*np.random.default_rng(r.randrange(1<<30)).uniform(.2,1,(hh,1));col=col*(1+usu[...,None]*.55)+usu[...,None]*10
                pos=[.10+.80*(i+.5)/ban for i in range(ban)] if ban else []
                for p in pos:b=np.exp(-((v-p)/.011)**2);z+=b*3.2*pro;col*=(1+.30*b*pro-.45*np.exp(-((v-p-.017)/.007)**2))[...,None]
                gil=np.array((70,140,186),np.float32)*r.uniform(.55,.95)
                if oro:
                    ri=[.045,.955]+[p+s for p in pos for s in(-.024,.026)]+([] if pos else [.2,.22,.78,.80])
                    for p in ri:m=(np.exp(-((v-p)/.0028)**2)*(.45+.55*pel[:hh,sx:sx+w])*(np.abs(u)<.93))[...,None]*.75;col=col*(1-m)+gil*m*(.55+.6*pro[...,None])
                    if pos and r.random()<.6:      # fregio in ogni riquadro
                        for a,b_ in zip([.045]+pos,pos+[.955]):
                            cy=(a+b_)/2;R=w*.17;yy=(v-cy)*hh;xx=u*w/2;th=np.arctan2(yy,xx);rr=np.hypot(xx,yy);m=(np.abs(rr-R*(.7+.3*np.cos(th*4)))<max(1.,w*.018)).astype(np.float32)*.6;m=cv2.GaussianBlur(m,(0,0),.7)[...,None];col=col*(1-m)+gil*m*.8
                if et and w>44:
                    a=.18 if not pos else (pos[0]+.03);b_=a+.12 if not pos else (pos[1]-.03 if len(pos)>1 else a+.12);m=((v>a)&(v<b_)&(np.abs(u)<.86)).astype(np.float32)[...,None];col=col*(1-m)+(ect[None,None]*(.35+.75*pro[...,None])*g[...,None])*m
                    for i in range(3):       # titolo consumato: trattini, non lettere
                        cy=a+(b_-a)*(.26+.24*i);xx=0;row=np.zeros((hh,w),np.float32);k=int(w*.16);e=int(w*(.84 if i!=1 else .74));k=w-e
                        while k<e:s=r.randint(2,6);cv2.rectangle(row,(k,int(cy*hh-w*.05)),(min(k+s,e),int(cy*hh+w*.035)),r.uniform(.3,.9),-1);k+=s+r.randint(1,3)
                        row=cv2.GaussianBlur(row,(0,0),.8)[...,None]*.7;col=col*(1-row)+gil*row
                D[y0:base,x:x+w]=col;Z[y0:base,x:x+w]=z+w*.05;x+=w+r.choice([0,1,1,2])
                if n==1 and r.random()<.10:pass
    # la polvere sopra ai libri e il buio in fondo allo scaffale
    D=np.clip(D,0,255);n=alt2nor(cv2.GaussianBlur(Z,(0,0),.8),.30);cv2.imwrite(O+'libri_d.webp',D.astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,84]);n2=cv2.resize(((n*.5+.5)*255).astype(np.uint8),(2048,2048),interpolation=cv2.INTER_AREA);cv2.imwrite(O+'libri_n.webp',n2,[cv2.IMWRITE_WEBP_QUALITY,88])
def tappeto(W=2048,H=1024):
    """tappeto annodato in grigio (il colore lo da' la tinta): medaglione, arabeschi, tre bordure, lana consumata"""
    y,x=np.mgrid[0:H,0:W].astype(np.float32);u=(x-W/2)/(H/2);v=(y-H/2)/(H/2);au,av=np.abs(u),np.abs(v);A=W/H;bx=A-au;by=1-av;bo=np.minimum(bx,by);g=np.full((H,W),.34,np.float32)
    def metti(m,c):
        nonlocal g;m=cv2.GaussianBlur(m.astype(np.float32),(0,0),1.1);g=g*(1-m)+c*m
    # campo: tralci come curve di livello, con fiori sugli incroci
    f=np.sin(au*9+2.2*np.sin(av*5))+np.sin(av*11+1.8*np.cos(au*6));metti(np.abs(f)<.085,.62)
    for i in range(-9,10):
        for j in range(-4,5):
            cx=i*.21+(j%2)*.105;cy=j*.21;rr=np.hypot(u-cx,v-cy);
            if abs(cx)>A or abs(cy)>1:continue
            s=slice(max(0,int((cy-.08)*H/2+H/2)),int((cy+.08)*H/2+H/2)),slice(max(0,int((cx-.08)*H/2+W/2)),int((cx+.08)*H/2+W/2));th=np.arctan2(v[s]-cy,u[s]-cx);q=rr[s];l=.050*(.72+.28*np.cos(th*(6 if (i+j)%2 else 5)));m=np.zeros((H,W),np.float32);m[s]=(q<l);metti(m,.70);m[s]=(q<.018);metti(m,.18)
    th=np.arctan2(v,u*.62);rr=np.hypot(u*.62,v)
    for k,(R,n,a,c) in enumerate(((.62,16,.10,.80),(.595,16,.10,.16),(.50,16,.10,.55),(.475,16,.09,.22),(.36,12,.14,.86),(.34,12,.14,.30),(.20,8,.20,.92),(.175,8,.20,.14),(.09,8,.25,.85))):metti(rr<R*(1-a+a*np.cos(th*n)**2),c)
    for sx in(-1,1):         # pendenti ai due capi del medaglione
        for sy in(-1,1):q=np.hypot(u-sx*(A-.27),v-sy*.73);t=np.arctan2(v-sy*.73,u-sx*(A-.27));metti(q<.26*(.86+.14*np.cos(t*10)),.80);metti(q<.235*(.86+.14*np.cos(t*10)),.24);metti(q<.13*(.8+.2*np.cos(t*8)),.72);metti(q<.05,.2)
    def bordura(a,b,fondo,passo,tipo):
        nonlocal g;m=(bo>a)&(bo<b);metti(m,fondo);s=np.where(by<bx,u,v+3.1);c=(a+b)/2;w=(b-a)/2;p=((s/passo)%1-.5)*passo;q=bo-c
        if tipo==0:t=np.arctan2(q,p);r_=np.hypot(p,q);metti(m&(r_<w*.80*(.74+.26*np.cos(t*6))),.86);metti(m&(r_<w*.36),.20);p2=((s/passo+.5)%1-.5)*passo;metti(m&(np.abs(p2)+np.abs(q)<w*.42),.62)
        elif tipo==1:metti(m&(np.abs(q-w*.55*np.sin(s/passo*2*math.pi))<w*.22),.84)
        else:metti(m&(np.abs(p)+np.abs(q)<w*.8),.80)
    bordura(.300,.330,.86,.05,3);bordura(.255,.300,.20,.085,1);bordura(.105,.250,.42,.165,0);bordura(.055,.100,.18,.085,1);bordura(0,.050,.60,.06,2)
    for a in(.052,.102,.252,.302,.332):metti(np.abs(bo-a)<.0035,.92)
    c,nn,ro,ao,d=leggi('rough_linen');t=cv2.resize(cv2.cvtColor(c,cv2.COLOR_BGR2GRAY),(341,341),interpolation=cv2.INTER_AREA).astype(np.float32);t/=t.mean();t=np.tile(t,(4,7))[:H,:W];r=np.random.default_rng(3);us=cv2.GaussianBlur(r.random((H//8,W//8)).astype(np.float32),(0,0),9);us=cv2.resize((us-us.min())/np.ptp(us),(W,H));ab=cv2.resize(r.random((H,W//64)).astype(np.float32),(W,H));g=g*(.80+.20*us)*(.93+.14*ab)*t**1.2
    cv2.imwrite(O+'tappeto_d.webp',np.repeat((np.clip(g*1.15,0,1)*255).astype(np.uint8)[...,None],3,2),[cv2.IMWRITE_WEBP_QUALITY,88]);n=alt2nor(cv2.GaussianBlur(g*3+t*1.5,(0,0),.7).astype(np.float32),.55);cv2.imwrite(O+'tappeto_n.webp',((n*.5+.5)*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,88])
libri();tappeto()
a=cv2.imread(O+'libri_d.webp')[:1024,:2048];b=cv2.imread(O+'tappeto_d.webp');cv2.imwrite('/tmp/f/libri.jpg',cv2.resize(np.vstack([a,b]),None,fx=.75,fy=.75,interpolation=cv2.INTER_AREA))
