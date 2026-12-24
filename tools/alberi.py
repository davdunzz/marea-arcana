import json,glob,os,numpy as np,cv2
from kit import *
B='/home/claude/build/trees/';O='/home/claude/marea-arcana/assets/'
Z='/home/claude/tools/npm/node_modules/@dgreenheck/ez-tree/src/lib/assets/'
from textures_util import hsv,paint,sv,rs,rd
for n in ['oak','birch','pine','willow']:
    d=rd(Z+f'bark/{n}_color_1k.jpg');sv(f'cort_{n}_d',hsv(paint(rs(d,512),3,.6),0,1.05,1.25),88);sv(f'cort_{n}_n',rs(rd(Z+f'bark/{n}_normal_1k.jpg'),512),90)
for n in ['oak','ash','aspen','pine']:
    d=rd(Z+f'leaves/{n}_color.png');d=rs(d,512);c=paint(d,2,.5);a=d[...,3]
    m=(a>100).astype(np.uint8);f=c.copy() # allarga il colore sotto i bordi trasparenti
    for _ in range(24):
        k=cv2.dilate(m,np.ones((3,3),np.uint8));bl=cv2.blur(f*m[...,None],(3,3)).astype(np.float32);w=cv2.blur(m.astype(np.float32),(3,3));e=(k==1)&(m==0);f[e]=np.clip(bl[e]/np.maximum(w[e],1e-3)[:,None],0,255);m=k
    f[m==0]=c[a>100].mean(0);print(n,c[a>100].mean(0));sv(f'f_{n}_d',np.dstack([f,a]),101)
def quads(f,keep,grow,cen,rad,seed=0):
    P=np.array(f['p']).reshape(-1,4,3);N=np.array(f['n']).reshape(-1,4,3);U=np.array(f['u']).reshape(-1,4,2);I=np.array(f['i'][:6]);r=np.random.default_rng(seed)
    if keep<1: # due piani per foglia: li teniamo in coppia
        g=len(P)//2;s=np.sort(r.choice(g,int(g*keep),replace=False));s=np.stack([s*2,s*2+1],1).ravel();P,N,U=P[s],N[s],U[s]
    c=P.mean(1,keepdims=True);P=c+(P-c)*grow
    out=(c-cen)/rad;out[...,1]=out[...,1]*.9+.25;out/=np.maximum(np.linalg.norm(out,axis=2,keepdims=True),1e-6);N2=out*.8+(P-c)/np.maximum(np.linalg.norm(P-c,axis=2,keepdims=True),1e-6)*.35;N2/=np.linalg.norm(N2,axis=2,keepdims=True)
    k=len(P);return P.reshape(-1,3),N2.reshape(-1,3),U.reshape(-1,2),(I[None]+np.arange(k)[:,None]*4).ravel()
info={}
for f in sorted(glob.glob(B+'*.json')):
    n=os.path.basename(f)[:-5];j=json.load(open(f));s=j['s'];M=T(s=s);b=j['b'];out=[]
    BP=np.array(b['p']).reshape(-1,3);U=np.array(b['u']).reshape(-1,2)
    F=j['f'] if n[:5]!='secco' else None
    if F:
        LP=np.array(F['p']).reshape(-1,3);cen=(LP.min(0)+LP.max(0))/2;cen[1]=LP[:,1].min()*.6+LP[:,1].max()*.4;rad=(LP.max(0)-LP.min(0))/2
    for l in (0,1):
        m=Mesh(f'{n}_{l}');ix=np.array(b['i'] if l==0 else b['l'],np.uint32);used,inv=np.unique(ix,return_inverse=True)
        m.raw('cort_'+j['bark'],BP[used],np.array(b['n']).reshape(-1,3)[used],U[used],inv.astype(np.uint32),M)
        if F:
            k,g=(1,1) if l==0 else ((.3,1.75) if n!='madre' else (.4,1.55))
            if n=='salice1':k,g=(.55,1.3) if l==0 else (.16,2.3)
            m.raw('f_'+j['leaf'],*quads(F,k,g,cen,rad),M)
        out.append(m)
    write(O+f'models/alberi/{n}.glb',out);allp=np.concatenate([a[0] for l in out[0].p.values() for a in l]);info[n]=[float(np.abs(allp[:,[0,2]]).max()),float(allp[:,1].max()),out[0].tris(),out[1].tris()];print(n,[round(x,1) for x in info[n]])
json.dump(info,open('/home/claude/build/alberi.json','w'))
