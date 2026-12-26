"""Rumore 3D che si ripete, per le nuvole volumetriche: rosso = forma (perlin-worley), verde = dettaglio (worley)."""
import numpy as np,cv2
from numba import njit,prange
N=128
@njit(cache=True)
def h(i,j,k,s):
    n=(i*73856093)^(j*19349663)^(k*83492791)^(s*2654435761);n=(n^(n>>13))*1274126177;n&=0xffffffff;n=(n^(n>>16))*2246822519;n&=0xffffffff;return ((n^(n>>13))&0xffffff)/16777215.
@njit(parallel=True,cache=True)
def worley(f,s):
    o=np.zeros((N,N,N),np.float32)
    for z in prange(N):
        for y in range(N):
            for x in range(N):
                px,py,pz=x*f/N,y*f/N,z*f/N;ix,iy,iz=int(px),int(py),int(pz);m=9.
                for a in range(-1,2):
                    for b in range(-1,2):
                        for c in range(-1,2):
                            q,w,e=(ix+a)%f,(iy+b)%f,(iz+c)%f;dx=ix+a+h(q,w,e,s)-px;dy=iy+b+h(q,w,e,s+7)-py;dz=iz+c+h(q,w,e,s+13)-pz;d=dx*dx+dy*dy+dz*dz
                            if d<m:m=d
                o[z,y,x]=1.-min(1.,m**.5)
    return o
@njit(parallel=True,cache=True)
def perlin(f,s):
    o=np.zeros((N,N,N),np.float32)
    def _():pass
    for z in prange(N):
        for y in range(N):
            for x in range(N):
                px,py,pz=x*f/N,y*f/N,z*f/N;ix,iy,iz=int(px),int(py),int(pz);fx,fy,fz=px-ix,py-iy,pz-iz
                u,v,w=fx*fx*fx*(fx*(fx*6-15)+10),fy*fy*fy*(fy*(fy*6-15)+10),fz*fz*fz*(fz*(fz*6-15)+10);r=0.
                for a in range(2):
                    for b in range(2):
                        for c in range(2):
                            q,ww,e=(ix+a)%f,(iy+b)%f,(iz+c)%f;t=h(q,ww,e,s)*6.2831853;g=h(q,ww,e,s+5)*2-1;k=(1-g*g)**.5
                            d=(np.cos(t)*k)*(fx-a)+(np.sin(t)*k)*(fy-b)+g*(fz-c);r+=d*(u if a else 1-u)*(v if b else 1-v)*(w if c else 1-w)
                o[z,y,x]=r
    return o
def n01(a):a=a-a.min();return a/a.max()
p=n01(sum(perlin(4*2**i,i+1)*.5**i for i in range(5)));w1=worley(4,1)*.625+worley(8,2)*.25+worley(16,3)*.125;w2=worley(8,4)*.625+worley(16,5)*.25+worley(32,6)*.125
w1=n01(w1);w2=n01(w2);pw=np.clip((p-(w1-1.)*.55)/(1+.55),0,1);pw=n01(pw)
b=np.clip((pw-(1-w2)*.28)/(1-.28),0,1);b=n01(b);de=n01(worley(6,11)*.6+worley(12,12)*.27+worley(24,13)*.13)
G=np.zeros((8*N,16*N,3),np.uint8)
for z in range(N):y,x=(z//16)*N,(z%16)*N;G[y:y+N,x:x+N,2]=(b[z]*255).astype(np.uint8);G[y:y+N,x:x+N,1]=(de[z]*255).astype(np.uint8)
cv2.imwrite('/home/claude/marea-arcana/assets/tex/nuvole3d.png',G);print(np.percentile(b,(5,25,50,75,95)),np.percentile(de,(5,50,95)))
