"""L'occhio dipinto: fibre dell'iride (rosso), cripte (verde), venuzze del bianco (blu). Il colore lo mette il gioco.   python3 tools/umani/iride.py → assets/tex/occhio.webp"""
import numpy as np,cv2,os,math
n=1024;r=np.random.default_rng(7);yy,xx=np.mgrid[:n,:n];x=(xx+.5)/n*2-1;y=(yy+.5)/n*2-1;R=np.hypot(x,y);T=np.arctan2(y,x)
def fibre(q,forza,giro,seme):
    """rumore stirato lungo il raggio, che ondeggia un poco"""
    g=np.random.default_rng(seme);W=q;H=48;a=g.normal(0,1,(H,W)).astype(np.float32);a=cv2.GaussianBlur(np.concatenate([a,a,a],1),(0,0),sigmaX=.9,sigmaY=5.)[:,W:2*W];a=(a-a.mean())/a.std();t=(T/(2*math.pi)%1+giro*np.sin(R*7+seme)*.004)%1;u=(t*W).astype(np.float32);v=(np.clip(R,0,1)*(H-1)).astype(np.float32);b=np.concatenate([a,a[:,:2]],1);return cv2.remap(b,u,v,cv2.INTER_CUBIC)*forza
F=fibre(380,.55,1.,1)+fibre(760,.45,-1.3,2)+fibre(130,.35,.8,3);F=.5+F*.17
co=np.exp(-((R-.46-.022*np.sin(T*9+1.)-.016*np.sin(T*17))/.055)**2);F=F+co*.16                 # il cercetto attorno alla pupilla
cr=np.zeros((n,n),np.float32)                    # cripte: piccole losanghe scure tra le fibre
for _ in range(70):
    a=r.uniform(0,2*math.pi);d=r.uniform(.42,.86);l=r.uniform(.03,.085);w=r.uniform(.008,.022);c=np.array([math.cos(a),math.sin(a)]);p=np.stack([c*(d-l),c*d+np.array([-c[1],c[0]])*w,c*(d+l),c*d-np.array([-c[1],c[0]])*w]);cv2.fillPoly(cr,[np.round((p*.5+.5)*n*16).astype(np.int32)],float(r.uniform(.35,1.)),cv2.LINE_AA,4)
cr=cv2.GaussianBlur(cr,(0,0),2.2)
ve=np.zeros((n,n),np.float32)                    # venuzze: partono dagli angoli e si dividono andando verso l'iride
def vena(p,a,l,w,f,k=0):
    for _ in range(int(l/.012)):
        a+=r.normal(0,.22);q=p+np.array([math.cos(a),math.sin(a)*.8])*.012;s=lambda z:tuple(np.round((z*.5+.5)*n*16).astype(int).tolist())
        if np.hypot(*q)<.56:return
        cv2.line(ve,s(p),s(q),float(f),max(1,int(round(w))),cv2.LINE_AA,4);p=q;f*=.985
        if k<3 and r.random()<.07:vena(p,a+r.choice([-1,1])*r.uniform(.3,.8),l*.5,w*.7,f*.8,k+1)
for sx in(-1,1):
    for _ in range(26):y0=r.normal(0,.28);vena(np.array([sx*math.sqrt(max(.0,.96-y0*y0)),y0]),(math.pi if sx>0 else 0)+r.normal(0,.35),r.uniform(.15,.45),r.uniform(1,2.6),r.uniform(.35,1.))
ve=np.clip(ve+cv2.GaussianBlur(ve,(0,0),6)*.7,0,1)
o=np.stack([ve,np.clip(cr,0,1),np.clip(F,0,1)],2);p=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))+'/assets/tex/occhio.webp';cv2.imwrite(p,(o*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,92]);print(os.path.getsize(p)/1e3,'KB')
