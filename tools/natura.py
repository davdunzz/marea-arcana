from kit import *
import numpy as np,cv2
L='/home/claude/lete/assets/models/nature.glb';O='/home/claude/marea-arcana/assets/models/natura/';D=load(L)
def pick(n):
    r=[x for x in D if x[0]==n]
    if not r:
        import json as J;b=open(L,'rb').read();l=struct.unpack('<I',b[12:16])[0];j=J.loads(b[20:20+l]);raise SystemExit([x.get('name') for x in j['nodes']])
    return r
def m_(n,out,M=None,center=True):
    m=Mesh(out);P=np.concatenate([x[2] for x in pick(n)]);c=(P.min(0)+P.max(0))/2;b=np.eye(4);b[:3,3]=[-c[0],-P[:,1].min(),-c[2]] if center else [0,0,0]
    for x in pick(n):m.raw(x[1],x[2],x[3],x[4],x[5],(M if M is not None else np.eye(4))@b)
    print(out,(P.max(0)-P.min(0)).round(2));return m
for k in 'ABCDE':write(O+f'roccia{k}.glb',[m_(f'rock{k}_0',f'roccia{k}_0'),m_(f'rock{k}_1',f'roccia{k}_1')])
for a,b in(('cliffA','scogliaA'),('cliffB','scogliaB'),('cliffC','scogliaC'),('slab','lastra'),('log','tronco'),('stump','ceppo')):write(O+b+'.glb',[m_(a,b+'_0')])
f=Mesh('felce_0');r=np.random.default_rng(3)
for i in range(9): # ciuffo di fronde curve, disegnate sulla texture delle felci
    a=i*40+r.uniform(-14,14);R=T(ry=a);u0=[.12,.345,.555,.77][i%4];n=5;le=r.uniform(.62,.9);P=[];N=[];U=[];I=[]
    for k in range(n+1):
        t=k/n;x=le*math.sin(t*1.25)*.95;y=le*(t*.95-t*t*.62)
        for s in(-1,1):P.append([s*.115*(1 if k<n else .4),y+abs(s)*.0,x]);N.append([s*.3,1,-.2+t*.5]);U.append([u0+s*.055,.86-t*.72 if i%4 in(0,1,3) else .86-t*.62])
    for k in range(n):q=k*2;I+=[q,q+1,q+2,q+1,q+3,q+2]
    N=np.array(N);N/=np.linalg.norm(N,axis=1,keepdims=True);f.raw('felce',P,N,U,I,R)
write(O+'felce.glb',[f])
g=Mesh('fungo_0')
for i,(x,z,s) in enumerate([(0,0,1),(.16,.07,.62),(-.11,.13,.5),(.03,-.16,.42)]):
    M=T(x,0,z,i*80,s,rx=6*(i%3-1));g.lathe('gambo',[(.028,0),(.02,.08),(.024,.17)],7,M);g.lathe('cappello',[(.0,.155),(.075,.15),(.098,.165),(.085,.205),(.045,.236),(0,.245)],10,M)
write(O+'fungo.glb',[g])
# erba: ciuffi di fili veri (x,z = larghezza e posizione, y = 0..1 lungo il filo)
def ciuffo(name,n,seg,wid,sp,seed,fiore=False):
    r=np.random.default_rng(seed);m=Mesh(name)
    for i in range(n):
        a=r.uniform(0,360);d=sp*math.sqrt(r.random());x,z=d*math.cos(i*2.4),d*math.sin(i*2.4);c,s=math.cos(math.radians(a)),math.sin(math.radians(a));h=r.uniform(.6,1);w=wid*r.uniform(.7,1.2);le=r.uniform(.05,.28);P=[];I=[]
        for k in range(seg+1):
            t=k/seg;ww=w*(1-t**1.6)*.5;off=le*t*t
            if k<seg:P+=[[x+c*-ww+s*off,t*h,z+s*-ww-c*off],[x+c*ww+s*off,t*h,z+s*ww-c*off]]
            else:P.append([x+s*off,h,z-c*off])
        for k in range(seg-1):q=k*2;I+=[q,q+1,q+2,q+1,q+3,q+2]
        q=(seg-1)*2;I+=[q,q+1,q+2];m.raw('filo',P,[[0,1,0]]*len(P),[[0,0]]*len(P),I)
        if fiore:
            hx,hz=x+s*le,z-c*le
            for k in range(6):
                b=math.radians(k*60);r_=.030;P=[[hx,h,hz],[hx+r_*math.cos(b-.45),h+.022,hz+r_*math.sin(b-.45)],[hx+r_*1.25*math.cos(b),h+.012,hz+r_*1.25*math.sin(b)],[hx+r_*math.cos(b+.45),h+.022,hz+r_*math.sin(b+.45)]];m.raw('petalo',P,[[0,1,0]]*4,[[0,0]]*4,[0,1,2,0,2,3])
            m.raw('centro',[[hx+.016*math.cos(k*1.57),h+.02,hz+.016*math.sin(k*1.57)] for k in range(4)],[[0,1,0]]*4,[[0,0]]*4,[0,1,2,0,2,3])
    return m
write(O+'erba.glb',[ciuffo('erba_0',10,3,.026,.26,1),ciuffo('erba_1',7,2,.055,.46,2),ciuffo('fiori_0',5,3,.012,.22,5,True)])

g=Mesh('grano_0');r=np.random.default_rng(8)
for i in range(7):
    a=r.uniform(0,6.28);x,z=.22*math.cos(i*.9)*r.random()**.5,.22*math.sin(i*.9)*r.random()**.5;h=r.uniform(.78,1.02);lx,lz=.10*math.cos(a),.10*math.sin(a);w=.008
    for b in(0,1.57):
        c,s_=math.cos(a+b),math.sin(a+b);P=[[x-w*c,0,z-w*s_],[x+w*c,0,z+w*s_],[x+lx+w*c,h,z+lz+w*s_],[x+lx-w*c,h,z+lz-w*s_]];g.raw('spiga',P,[[s_,.3,-c]]*4,[[0,0]]*4,[0,1,2,0,2,3])
        W=.026;P=[[x+lx*.8,h*.8,z+lz*.8],[x+lx+W*c,h*.93,z+lz+W*s_],[x+lx*1.25,h*1.12,z+lz*1.25],[x+lx-W*c,h*.93,z+lz-W*s_]];g.raw('spiga',P,[[s_,.3,-c]]*4,[[0,0]]*4,[0,1,2,0,2,3])
write(O+'grano.glb',[g])
