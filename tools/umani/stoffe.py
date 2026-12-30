"""Ricamo a filo d'oro (punto pieno, cordoncini, foglie e rosette) e pieghe della stoffa.   python3 tools/umani/stoffe.py → assets/tex/ricamo_d, ricamo_n, pieghe_n (.webp)"""
import numpy as np,cv2,os,math
T=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))+'/assets/tex/';r=np.random.default_rng(4)
W,H=2048,1024          # lungo due larghezze, si ripete in lungo
Z=np.zeros((H,W),np.float32);M=np.zeros((H,W),np.float32);V=np.zeros((H,W),np.float32)
def filo(a,b,sp,z,v):
    """un punto: un tratto di filo tondo, ripetuto a cavallo del bordo"""
    for dx in(-W,0,W):
        p,q=np.array(a)+[dx,0],np.array(b)+[dx,0]
        if max(p[0],q[0])<-20 or min(p[0],q[0])>W+20:continue
        s=lambda x:tuple(np.round(np.asarray(x)*16).astype(int).tolist())
        for k,(c,h) in enumerate(((1.,.72),(.62,.90),(.28,1.))):t=max(1,int(round(sp*c)));cv2.line(Z,s(p),s(q),float(z*h),t,cv2.LINE_AA,4);cv2.line(V,s(p),s(q),float(v*(.70+.30*h)),t,cv2.LINE_AA,4)
        cv2.line(M,s(p),s(q),1.,max(1,int(round(sp))),cv2.LINE_AA,4)
def cordone(y,h,passo=15,z=.9,verso=1):
    for i in range(int(W/passo)):x=i*W/int(W/passo);v=r.normal(.86,.07);filo((x-h*.55*verso,y+h/2),(x+h*.55*verso,y-h/2),passo*.98,z,np.clip(v,.6,1))
def catena(y,h,passo=26,z=.7):
    n=int(W/passo)
    for i in range(n):x=i*W/n;v=np.clip(r.normal(.80,.08),.55,1);filo((x,y),(x+passo*.8,y-h/2),5.,z,v);filo((x,y),(x+passo*.8,y+h/2),5.,z,v*.94)
def gambo(P,h,z=.85):
    """punto erba lungo una curva"""
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];n=max(2,int(s[-1]/9));t=np.linspace(0,s[-1],n);Q=np.stack([np.interp(t,s,P[:,k]) for k in(0,1)],1);d=np.gradient(Q,axis=0);d/=np.linalg.norm(d,axis=1,keepdims=True)+1e-9;m=np.stack([-d[:,1],d[:,0]],1);hh=h if np.ndim(h) else np.full(n,h);hh=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(hh)),hh)
    for i in range(n):v=np.clip(r.normal(.86,.08),.6,1.);filo(Q[i]-m[i]*hh[i]/2-d[i]*hh[i]*.42,Q[i]+m[i]*hh[i]/2+d[i]*hh[i]*.42,8.,z,v)
def foglia(c,a,l,w,z=1.):
    """due meta' a punto pieno, coi fili inclinati verso la punta"""
    u=np.array([math.cos(a),math.sin(a)]);m=np.array([-u[1],u[0]]);n=int(l/6.5)
    for sg in(1,-1):
        for i in range(n):t=(i+.5)/n;b=w*math.sin(math.pi*min(t*1.02,1))**.75*(1-.25*t);p=np.array(c)+u*l*t;v=np.clip(r.normal(.90 if sg>0 else .74,.07),.5,1.);filo(p,p+m*sg*b+u*b*.75,7.4,z*(1.-.12*(sg<0)),v)
def nodo(c,R,z=1.):
    for a in np.arange(0,2*math.pi,.62):filo(np.array(c)+R*.25*np.array([math.cos(a),math.sin(a)]),np.array(c)+R*np.array([math.cos(a+.7),math.sin(a+.7)]),7.,z,np.clip(r.normal(.95,.05),.7,1))
def spirale(c,R,a0,giri,sg,h):
    t=np.linspace(0,1,60);a=a0+sg*giri*2*math.pi*t;q=R*(1-t)**.85;return np.stack([c[0]+q*np.cos(a),c[1]+q*np.sin(a)],1),np.linspace(h,h*.45,60)
cordone(38,44,verso=1);cordone(86,20,passo=11,z=.75,verso=-1);catena(128,20);cordone(H-38,44,verso=-1);cordone(H-86,20,passo=11,z=.75,verso=1);catena(H-128,20)
n=2;L=W/n;x=np.linspace(0,W,400);A=150
for k in range(n):          # tralcio: un'onda per campata, volute dentro ogni ansa, foglie dove si stacca, rosetta al centro
    x0=k*L
    for q,sg in((.25,1),(.75,-1)):
        c=np.array([x0+q*L,H/2+sg*38]);P,h=spirale(c,152,-sg*math.pi/2+.55*sg*0+math.pi*.0,1.55,sg,20.);gambo(P,h,.86)
        for t,l,w,da in((.10,96,30,-.9),(.26,82,26,-1.0),(.43,62,21,-1.05),(.60,44,16,-1.1)):i=int(t*59);d=P[min(i+1,59)]-P[i];a=math.atan2(d[1],d[0])+da*sg*1.;foglia(P[i],a,l,w)
        nodo(P[-1],19)
        for j in range(5):a=2*math.pi*j/5+q*3;foglia(P[-1]+13*np.array([math.cos(a),math.sin(a)]),a,34,13,.97)
        nodo(P[-1],13,1.)
gambo(np.stack([x,H/2-np.sin(x/L*2*math.pi)*A*.98],1),22.,.92)
for k in range(n*2):
    xx=(k*.5)*L;s_=1 if k%2==0 else -1
    for da,l,w in((.0,104,32),(.62,84,26),(-.62,84,26)):foglia((xx,H/2),(-math.pi/2 if s_>0 else math.pi/2)+da+.35*s_,l,w)
    nodo((xx,H/2),20)
    for y in(-1,1):nodo((xx+L*.25,H/2+y*(-s_)*-268*0+y*262),11,.9);nodo((xx+L*.25-34,H/2+y*256),7,.85);nodo((xx+L*.25+34,H/2+y*256),7,.85)
r2=np.random.default_rng(9);fo=cv2.GaussianBlur(r2.normal(0,1,(H,W)).astype(np.float32),(0,0),1.4);tr=np.sin(np.arange(W)*2*math.pi/8.)[None]*.5+np.sin(np.arange(H)*2*math.pi/8.)[:,None]*.5;Zf=np.where(M>.3,.35+.65*Z,.10+.05*tr+fo*.02)
g=cv2.GaussianBlur(np.concatenate([Zf,Zf,Zf],1),(0,0),1.1)[:,W:2*W]*13.;dx=(np.roll(g,-1,1)-np.roll(g,1,1))/2;dy=np.gradient(g,axis=0);n_=np.stack([-dx,dy,np.ones_like(g)],2);n_/=np.linalg.norm(n_,axis=2,keepdims=True)
ao=np.clip(1-(cv2.GaussianBlur(M,(0,0),9)-M)*1.1,.45,1)          # il panno si scurisce accanto al ricamo
V=np.where(M>.05,np.clip(V/np.maximum(M,.3),0,1),ao*.55);rid=lambda a:cv2.resize(a,(1024,512),interpolation=cv2.INTER_AREA)
im=np.stack([rid(np.where(M>.3,0,1-ao)),rid(np.clip(M,0,1)),rid(V)],2);cv2.imwrite(T+'ricamo_d.webp',(np.clip(im,0,1)*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,95])
nn=rid(n_.astype(np.float32));nn/=np.linalg.norm(nn,axis=2,keepdims=True);cv2.imwrite(T+'ricamo_n.webp',((nn[...,::-1]*.5+.5)*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,95])
# ---- pieghe: creste morbide che corrono in verticale, si biforcano e svaniscono
N=1024;gg=np.fft.fftfreq(N)[None]*N;gy=np.fft.fftfreq(N)[:,None]*N
def rum(fx,fy,s,seme):
    w=np.random.default_rng(seme).normal(0,1,(N,N));F=np.fft.fft2(w)*np.exp(-((np.hypot(gg/fx,gy/fy)-1)/s)**2);a=np.fft.ifft2(F).real;return a/a.std()
x,y=np.meshgrid((np.arange(N)+.5)/N,(np.arange(N)+.5)/N)
def creste(k,fase,am,p=1.7):t=np.cos(2*np.pi*(k*x+fase));return ((.5+.5*t)**p)*am
e=lambda s,a=1.6,b=.0:1/(1+np.exp(-(s*a-b)))
h=creste(7,rum(2.5,1.4,.6,1)*.42,e(rum(3,2,.7,2),2.4,.2))*1.+creste(12,rum(4,2,.6,3)*.45+y*1.,e(rum(4,3,.7,4),2.6,.9))*.55+creste(13,rum(4,2.4,.6,5)*.5-y*2.,e(rum(4,3,.7,6),2.6,1.1))*.50+rum(9,6,.8,7)*.045
h=np.real(np.fft.ifft2(np.fft.fft2(h)*np.exp(-(np.hypot(gg,gy)/85)**2)));h=(h-h.min())/(h.max()-h.min());am=.0115*N          # un metro di stoffa, creste di un centimetro
dx=(np.roll(h,-1,1)-np.roll(h,1,1))/2*am;dy=(np.roll(h,-1,0)-np.roll(h,1,0))/2*am;print('pendenza massima',np.abs(dx).max().round(2),np.abs(dx).std().round(3));o=np.stack([np.clip(h,0,1),np.clip(dy*.8+.5,0,1),np.clip(-dx*.8+.5,0,1)],2);cv2.imwrite(T+'pieghe_n.webp',(o*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,95])
cv2.imwrite('/tmp/volti/ricamo.jpg',np.vstack([np.hstack([im[...,1],im[...,2]])*255,np.hstack([nn[...,0]*.5+.5,h[:512,:512],(o[:512,:512,2])])*255]))
