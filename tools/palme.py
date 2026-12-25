"""Palme delle Isole Senza Nome: tronco e fronde modellati qui, la foglia dipinta con cairo."""
import numpy as np,math,cv2,cairocffi as cairo,os
from kit import *
from textures_util import sv
O='/home/claude/marea-arcana/assets/'
# una fronda: nervatura e foglioline, su sfondo trasparente
W,H=256,512;R=np.random.default_rng(3);s=cairo.ImageSurface(cairo.FORMAT_ARGB32,W*2,H*2);c=cairo.Context(s);c.scale(2,2)
for k in range(78):
    t=k/77;y=H-14-t*(H-34);l=(max(math.sin(min(t*.93+.09,1)*math.pi),0)**.62)*(W*.45)*(1-.12*t)+5
    for d in(-1,1):
        a=math.radians(28+34*t+R.normal(0,3));x1=W/2+d*l*math.cos(a*.6)*R.uniform(.92,1.04);y1=y-l*math.sin(a)*.9;w=4.6*(1-.45*t);g=R.uniform(.82,1.15);c.set_source_rgb(.115*g,.27*g+.03*t,.055*g);c.move_to(W/2,y+w);c.curve_to(W/2+d*l*.35,y-l*.10+w,W/2+d*l*.7,(y+y1)/2+w*.7,x1,y1);c.curve_to(W/2+d*l*.6,(y+y1)/2-w*.8,W/2+d*l*.3,y-l*.16-w*.4,W/2,y-w*.8);c.close_path();c.fill()
        c.set_source_rgba(.32,.46,.14,.55);c.set_line_width(.8);c.move_to(W/2,y);c.curve_to(W/2+d*l*.35,y-l*.13,W/2+d*l*.7,(y+y1)/2,x1,y1);c.stroke()
c.set_source_rgb(.33,.36,.13);c.move_to(W/2-3.2,H);c.line_to(W/2+3.2,H);c.line_to(W/2+.6,16);c.line_to(W/2-.6,16);c.close_path();c.fill();s.flush()
a=np.frombuffer(s.get_data(),np.uint8).reshape(H*2,W*2,4).astype(np.float32);a=cv2.resize(a,(W,H),interpolation=cv2.INTER_AREA);al=a[...,3:]/255;rgb=np.where(al>.02,a[...,:3]/np.maximum(al,.02),0);m=(al[...,0]>.35).astype(np.uint8);f=rgb.copy()
for _ in range(20):
    k=cv2.dilate(m,np.ones((3,3),np.uint8));bl=cv2.blur(f*m[...,None],(3,3));w=cv2.blur(m.astype(np.float32),(3,3));e=(k==1)&(m==0);f[e]=bl[e]/np.maximum(w[e],1e-3)[:,None];m=k
f[m==0]=rgb[al[...,0]>.5].mean(0);sv('f_palm_d',np.dstack([np.clip(f,0,255),a[...,3]]).astype(np.uint8),101)
# corteccia ad anelli
n=512;y,x=np.mgrid[0:n,0:n]/n;ri=(y*9+.05*np.sin(x*6.283*3)+.03*np.sin(x*6.283*7+1))%1;b=np.clip(1-np.abs(ri-.5)*2,0,1);g=cv2.GaussianBlur(R.random((n,n)).astype(np.float32),(0,0),2.2);g=(g-g.min())/(np.ptp(g));fi=cv2.GaussianBlur(R.random((n,n)).astype(np.float32),(0,0),sigmaX=.8,sigmaY=9);fi=(fi-fi.min())/np.ptp(fi);he=(ri*.7+fi*.5+g*.25);v=.45+.35*ri+.28*(fi-.5)+.2*(g-.5)-.35*(ri<.06);sv('cort_palm_d',np.clip(np.dstack([v*.30,v*.42,v*.53])*255*1.05,0,255).astype(np.uint8),88)
dx=cv2.Sobel(np.tile(he.astype(np.float32),(3,3)),cv2.CV_32F,1,0,ksize=3)[n:2*n,n:2*n]*2.2;dy=cv2.Sobel(np.tile(he.astype(np.float32),(3,3)),cv2.CV_32F,0,1,ksize=3)[n:2*n,n:2*n]*2.2;N=np.dstack([np.ones_like(dx),dy,-dx]);N/=np.linalg.norm(N,axis=2,keepdims=True);sv('cort_palm_n',((N*.5+.5)*255).astype(np.uint8),90)
def fronda(m,base,an,su,lu,la,seg,giu):
    """striscia che esce, sale e ricade; due falde a V"""
    d=np.array([math.cos(an),0,math.sin(an)]);t=np.array([-d[2],0,d[0]]);P=[];U=[];Nn=[];I=[];p=np.array(base,float);b=su
    for i in range(seg+1):
        k=i/seg;q=d*math.cos(b)+np.array([0,math.sin(b),0]);up=np.cross(t,q);up*=np.sign(up[1]) if up[1] else 1
        for s_ in(-1,0,1):P.append(p+t*s_*la*.5+up*(abs(s_)*-.16*la));U.append([.5+s_*.5,1-k]);w=up*.9+t*s_*.35+np.array([0,.4,0]);Nn.append(w/np.linalg.norm(w))
        p=p+q*lu/seg;b-=giu/seg*(1+k*.8)
    for i in range(seg):
        for s_ in(0,1):a_=i*3+s_;I+=[a_,a_+1,a_+3,a_+1,a_+4,a_+3]
    m.raw('f_palm',P,Nn,U,I)
def palma(nome,alt,curva,seed,nf):
    r=np.random.default_rng(seed);out=[];az=r.uniform(0,6.283)
    for lod in(0,1):
        rr=np.random.default_rng(seed+1);m=Mesh(f'{nome}_{lod}');n_=13 if lod==0 else 5;pts=[[math.cos(az)*curva*(k/(n_-1))**1.9*alt,alt*k/(n_-1)-.25*(k==0),math.sin(az)*curva*(k/(n_-1))**1.9*alt] for k in range(n_)]
        P=np.array(pts);ra=np.interp(np.linspace(0,1,n_),[0,.08,.25,1],[.30,.21,.155,.115]);sg=10 if lod==0 else 5;V=[];N=[];U=[];I=[]
        for i in range(n_):
            t=P[min(i+1,n_-1)]-P[max(i-1,0)];t/=np.linalg.norm(t);u=np.cross([0,0,1.],t);u/=np.linalg.norm(u);v=np.cross(t,u)
            for k in range(sg+1):w=6.2832*k/sg;d=u*math.cos(w)+v*math.sin(w);V.append(P[i]+d*ra[i]);N.append(d);U.append([k/sg*1.0,-P[i][1]*.42])
        for i in range(n_-1):
            for k in range(sg):a=i*(sg+1)+k;b=a+sg+1;I+=[a,b,a+1,b,b+1,a+1]
        m.raw('cort_palm',V,N,U,I);cima=P[-1]
        q=nf if lod==0 else nf//2+1
        for k in range(q):
            an=6.2832*k*(1 if lod==0 else 1.0)/q+rr.normal(0,.16);strato=k%3;fronda(m,cima+np.array([0,.02,0]),an,[1.05,.55,.12][strato]+rr.normal(0,.10),rr.uniform(2.6,3.3)*[.9,1.05,1][strato],(.95 if lod==0 else 1.6)*rr.uniform(.9,1.1),7 if lod==0 else 3,[1.5,1.75,1.55][strato])
        if lod==0:
            for k in range(5):w=k*1.256+.4;m.lathe('cocco',[(.001,-.14),(.09,-.10),(.13,0),(.09,.10),(.001,.14)],8,T(cima[0]+math.cos(w)*.19,cima[1]-.18,cima[2]+math.sin(w)*.19))
        out.append(m)
    write(O+f'models/alberi/{nome}.glb',out);A=np.concatenate([a[0] for l in out[0].p.values() for a in l]);print(nome,[round(float(np.abs(A[:,[0,2]]).max()),2),round(float(A[:,1].max()),2)],out[0].tris(),out[1].tris())
palma('palma1',6.6,.20,4,17);palma('palma2',8.6,.34,9,18)
