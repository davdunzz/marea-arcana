"""Il ricamo d'oro sul bordo della manica: onde che si arricciano, lune e stelle, a punto pieno. RG rilievo, B maschera, A filo."""
import numpy as np,scipy.ndimage as ndi
from PIL import Image,ImageDraw
W,H,K=1024,256,3
def tratto(d,P,w):
    P=np.array(P)*K
    for i in range(len(P)):r=w[i]*K/2;d.ellipse([P[i,0]-r,P[i,1]-r,P[i,0]+r,P[i,1]+r],fill=255)
def fitto(P,n=900):
    P=np.array(P,float);s=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]);t=np.linspace(0,s[-1],n);return np.stack([np.interp(t,s,P[:,0]),np.interp(t,s,P[:,1])],1)
im=Image.new('L',((W+512)*K,H*K),0);d=ImageDraw.Draw(im);dirz=np.zeros((H,W))
for y,w in((14,7),(27,4),(H-14,7),(H-27,4)):d.rectangle([0,(y-w/2)*K,(W+512)*K,(y+w/2)*K],fill=255)
P=256
for k in range(-1,6):
    x0=k*P;cx,cy=x0+P*.60,128;R=62;f=np.linspace(0,2.75*np.pi,400);r=R*(1-f/(2.75*np.pi)*.80);S=np.stack([cx-r*np.sin(f)*1.0,cy-r*np.cos(f)],1)      # parte dalla cresta e si arriccia verso sinistra
    S[:,0]=2*cx-S[:,0]                                                  # verso destra
    t=np.linspace(0,1,200);c0,c1,c2,c3=[np.array(q,float) for q in((x0-P*.18,H-44),(x0+P*.22,H-40),(x0+P*.24,cy-R),(cx,cy-R))];C=((1-t)**3)[:,None]*c0+(3*(1-t)**2*t)[:,None]*c1+(3*(1-t)*t*t)[:,None]*c2+(t**3)[:,None]*c3
    L=fitto(np.concatenate([C,S[1:]]));u=np.linspace(0,1,len(L));w=3+17*np.sin(np.clip(u*1.35,0,1)*np.pi)**.8*(1-u*.5)+3*(1-u);tratto(d,L,w);d.ellipse([(cx-6)*K,(cy-2)*K,(cx+10)*K,(cy+14)*K],fill=255)
    # sotto l'onda, una seconda riga sottile
    t=np.linspace(0,1,300);L=np.stack([x0+t*P,H-48-13*np.sin(t*np.pi)**2*0-6*np.cos(t*2*np.pi)],1);tratto(d,L,np.full(300,4.5))
    mx,my=x0+P*.10,74
    if k%2==0:                                                            # luna calante
        d.ellipse([(mx-24)*K,(my-24)*K,(mx+24)*K,(my+24)*K],fill=255);d.ellipse([(mx-9)*K,(my-26)*K,(mx+33)*K,(my+16)*K],fill=0)
    else:
        q=np.arange(16)*np.pi/8;r=np.where(np.arange(16)%2==0,np.where(np.arange(16)%4==0,27,15),5.5);d.polygon([v*K for a,b in zip(q,r) for v in(mx+b*np.sin(a),my-b*np.cos(a))],fill=255)
    for a,b in((.36,48),(.88,52)):d.ellipse([(x0+P*a-4.5)*K,(b-4.5)*K,(x0+P*a+4.5)*K,(b+4.5)*K],fill=255)
M=np.asarray(im.resize((W+512,H),Image.LANCZOS),float)/255;M=M[:,256:256+W] if 1 else M
M2=np.concatenate([M,M,M],1);e=ndi.distance_transform_edt(M2>.5)[:,W:2*W];h=1-np.exp(-e/3.6)
# punto pieno: fili inclinati che seguono la forma
g=ndi.gaussian_filter(e,3,mode='wrap');gy,gx=np.gradient(g);an=np.arctan2(gy,gx);Y,X=np.mgrid[0:H,0:W];filo=.5+.5*np.sin((X*np.cos(.6)+Y*np.sin(.6))*2*np.pi/5.2)
n=np.random.default_rng(2);filo=np.clip(filo+ndi.gaussian_filter(n.normal(0,1,(H,W)),1.2,mode='wrap')*.35,0,1);al=M*(h*2.6+filo*.55)
al=ndi.gaussian_filter(al,.7,mode=('nearest','wrap'));dx=(np.roll(al,-1,1)-np.roll(al,1,1))/2;dy=np.gradient(al,axis=0);N=np.stack([-dx,dy,np.full_like(dx,.55)],-1);N/=np.linalg.norm(N,axis=-1,keepdims=True)
o=np.stack([N[...,0]*.5+.5,N[...,1]*.5+.5,M,np.clip(.45+.55*filo*h,0,1)],-1);Image.fromarray((np.clip(o,0,1)*255+.5).astype('u1')).save('/home/claude/marea-arcana/assets/tex/mano_ricamo.png')
v=(np.clip(M*(.35+.65*filo*h),0,1)*255).astype('u1');Image.fromarray(v).save('/tmp/f/ri.png')
