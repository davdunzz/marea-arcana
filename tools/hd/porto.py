"""Il porto di Portolume: spiana la testa del promontorio a quota banchina e scava l'acqua fonda davanti al muro. Riparte sempre dalla mappa originale."""
import subprocess,math,numpy as np
R='/home/claude/marea-arcana/';F='assets/world/brumaria/altezza.bin';ORIG='9ae3209'
V=np.array([(-318,1186),(-310,1212),(-298,1234.6),(-238,1234.6),(-214,1212),(-203,1194)],float);Q=1.50
g=np.arange(2049)*2.-2048
ss=lambda x:(lambda t:t*t*(3-2*t))(np.clip(x,0,1))
def tratti():
    """[(x, z, giro in gradi, scala)] dei pezzi di banchina"""
    o=[]
    for a,b in zip(V[:-1],V[1:]):
        L=math.dist(a,b);n=max(1,round(L/12));d=(b-a)/L
        for i in range(n):c=a+(b-a)*(i+.5)/n;o.append((round(float(c[0]),2),round(float(c[1]),2),round(math.degrees(math.atan2(-d[1],d[0])),2),round(L/n/12,4)))
    return o
def cortile(c):
    """dentro le mura di Astralba: prato vero fra i lastricati (gli stessi vialetti di astralba.py), selciato solo sotto i vialetti e fuori dal portone"""
    px,pz,a=-800.,-1330.,math.atan2(160,200);R0=100;i0,i1,j0,j1=[int((q+2048)/2) for q in(px-R0,px+R0,pz-R0,pz+R0)];X,Z=np.meshgrid(g[i0:i1]-px,g[j0:j1]-pz);x=X*math.cos(a)-Z*math.sin(a);z=X*math.sin(a)+Z*math.cos(a);r=np.hypot(X,Z)
    f=lambda x0,x1,z0,z1:np.maximum(np.maximum(x0-x,x-x1),np.maximum(z0-z,z-z1))
    d=np.minimum.reduce([f(-26,26,-60,6.4),f(-2.8,2.8,6,100),f(26,35.5,-3,47),f(-35.5,-26,-3,47),f(-26,26,32.4,35.6),np.hypot(x,z-34)-8.6]);w=ss(1-(r-88)/10)*(c[j0:j1,i0:i1,3]<250);v=ss((d-.6)/1.6);b=c[j0:j1,i0:i1].astype(np.float32)
    n=.5+.5*np.sin(x*.21+np.sin(z*.13)*2)*np.cos(z*.17);b[...,1]=b[...,1]*(1-w)+w*(255*(1-ss(d/1.2)));b[...,3]=b[...,3]*(1-w)+w*v*(200+50*n);b[...,2]*=1-w*v;c[j0:j1,i0:i1]=b.clip(0,255).astype(np.uint8)
def paesi(c,h):
    """nelle vie dei paesi, dove mancano le pietre c'e' terra battuta: mai prato in mezzo alla strada (canali bgra)"""
    import cv2;s=c[...,1].copy();m=cv2.morphologyEx((s>36).astype(np.uint8),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9)));m=cv2.erode(m,np.ones((3,3),np.uint8));x=np.hypot(g[None,:]+800,g[:,None]+1330)<115;m[x]=0;m=cv2.GaussianBlur(m*255.,(0,0),.9)/255
    c[...,2]=np.maximum(c[...,2],255.*np.clip((.66-s/255.)/.18,0,1)*m).astype(np.uint8);c[...,3]=(c[...,3]*(1-m)).astype(np.uint8)
    # attorno ai paesi l'erba finiva su un cerchio: ora cresce dovunque non ci sia altro (le case se la tengono lontana da sole)
    vuoto=(c[...,:3].max(-1)<26)&(c[...,3]<120);vuoto[x]=False;v=cv2.GaussianBlur(vuoto*1.,(0,0),.8)*ss((h-1.95)/.85);r=cv2.GaussianBlur(np.random.default_rng(4).random(v.shape).astype(np.float32),(0,0),5);r=(r-r.min())/(np.ptp(r)+1e-6);c[...,3]=np.maximum(c[...,3],(v*(120+130*r)).clip(0,250)).astype(np.uint8)
if __name__=='__main__':
    h=np.frombuffer(subprocess.run(['git','-C',R,'show',f'{ORIG}:{F}'],capture_output=True).stdout,np.float32).reshape(2049,2049).copy()
    i0,i1,j0,j1=[int((q+2048)/2) for q in(-360,-160,1150,1290)];X,Z=np.meshgrid(g[i0:i1],g[j0:j1]);S=np.full(X.shape,1e9);D=S.copy()
    for k,(a,b) in enumerate(zip(V[:-1],V[1:])):
        L=math.dist(a,b);d=(b-a)/L;t=(X-a[0])*d[0]+(Z-a[1])*d[1];n=(X-a[0])*-d[1]+(Z-a[1])*d[0];tc=np.clip(t,0,L);e=np.hypot(X-a[0]-d[0]*tc,Z-a[1]-d[1]*tc);m=e<D-1e-6
        D=np.where(m,e,D);fuori=(t if k==0 else np.zeros_like(t))
        S=np.where(m,np.where(n>0,e,-e),S)          # positivo: verso il mare
    # vicino ai due capi la banchina sfuma nella riva vera
    capo=np.minimum(ss((Z-1184)/8),1.)*np.where((X>-230),ss((Z-1192)/8),1.)
    o=h[j0:j1,i0:i1].copy();giu=np.minimum(o,-3.6-.12*np.clip(S,0,None));f=np.where(S>-2.2,ss((26-S)/10),0);n=o*(1-f)+giu*f
    k=np.where(S<=-2.2,ss((22+S)/9),0);n=np.where(S<=-2.2,o*(1-k)+Q*k,n);h[j0:j1,i0:i1]=o*(1-capo)+n*capo
    import json,os,zstandard;D_=os.path.dirname(R+F)+'/';h=np.where(h<-14,np.round(h*32)/32,np.round(h*128)/128).astype('<f4');open(D_+'altezza_z.bin','wb').write(zstandard.ZstdCompressor(level=19).compress(h.tobytes()))
    if os.path.exists(R+F):os.remove(R+F)
    q=int(json.load(open(D_+'mappa.json'))['foglia']/2);k=2048//q;lim=np.zeros((k,k,2),np.float32)
    for j in range(k):
        for i in range(k):b=h[j*q:(j+1)*q+1,i*q:(i+1)*q+1];lim[j,i]=b.min(),b.max()
    lim.astype('<f4').tofile(D_+'limiti.bin')
    # lastricato fino al muro: niente sabbia ne' erba sulla testa del molo (canali bgra: verde selciato, rosso strada, blu bosco, alfa prato)
    import cv2;G_='assets/world/brumaria/controllo.png';c=cv2.imdecode(np.frombuffer(subprocess.run(['git','-C',R,'show',f'{ORIG}:{G_}'],capture_output=True).stdout,np.uint8),cv2.IMREAD_UNCHANGED);a=c[j0:j1,i0:i1].astype(np.float32)
    m=ss((4.-S)/4.)*ss((Z-1160)/10)*ss((X+318)/6)*ss((-203-X)/6)*np.where(S<1e8,1,0);m=m*ss((74+S)/14)
    a[...,1]=np.maximum(a[...,1],m*255);a[...,0]*=1-m;a[...,3]*=1-m;c[j0:j1,i0:i1]=a.clip(0,255).astype(np.uint8);cortile(c);paesi(c,h);cv2.imwrite(R+G_,c)
    print('banchina',[tuple(t) for t in tratti()]);print('vertici',V.tolist())
    for z in range(1186,1250,6):print(z,*['%5.1f'%h[int((z+2048)/2),int((x+2048)/2)] for x in range(-330,-196,8)])
