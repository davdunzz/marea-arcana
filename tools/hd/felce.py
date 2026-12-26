"""Felci vere, in due misure di dettaglio."""
import sys,os,glob,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import load,Mesh,write,T;from scarica import cartella;from raster import *;from alberi_veri import snellisci
A='/home/claude/marea-arcana/assets/hd/';O='/home/claude/marea-arcana/assets/models/natura/';C=cartella('fern_02')
c=cv2.imread(glob.glob(C+'textures/fern_02_diff*')[0]);n=cv2.imread(glob.glob(C+'textures/fern_02_nor_gl*')[0]);al=cv2.imread('/home/claude/vecchio/assets/tex/fern_02_d.webp',-1)[...,3]
al=cv2.resize(al,(2048,2048),interpolation=cv2.INTER_CUBIC).astype(np.float32);al=np.clip((al-128)*2.2+128,0,255);im=np.dstack([c.astype(np.float32),al]);im[...,:3]*=al[...,None]/255;s=cv2.resize(im,(1024,1024),interpolation=cv2.INTER_AREA);a=s[...,3]/255
rgb=riempi(s[...,:3]/255,a)*255;f=rgb;l=f.mean(2,keepdims=True);f=(l+(f-l)*.82)*np.array([.80,.92,.86]);cv2.imwrite(A+'felce_d.webp',np.dstack([np.clip(f,0,255),s[...,3]]).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,90]);cv2.imwrite(A+'felce_n.webp',cv2.resize(n,(1024,1024),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,88])
D={x[0]:x for x in load(glob.glob(C+'*.gltf')[0])};ms=[]
for i,(nodo,tri) in enumerate((('fern_02_b',760),('fern_02_b',120))):
    P,N,U,I=D[nodo][2:6];q=snellisci(P,N,U,I,tri,.3);b0,b1=P.min(0),P.max(0);m=Mesh(f'felce_{i}');M=T(s=1.45)@T(-(b0[0]+b1[0])/2,-b0[1],-(b0[2]+b1[2])/2);p=q[0]-np.array([(b0[0]+b1[0])/2,b0[1],(b0[2]+b1[2])/2]);r=np.hypot(p[:,0],p[:,2])/.5
    NN=q[1]*.5+np.stack([p[:,0]/.5,np.full(len(p),.9),p[:,2]/.5],1)*.6;NN/=np.linalg.norm(NN,axis=1,keepdims=True);o=np.clip(.35+.75*r,0,1);m.raw('felce',q[0],NN,q[2],q[3],M,np.stack([o,o,o,np.ones(len(o))],1));ms.append(m)
write(O+'felce.glb',ms);print([m.tris() for m in ms])
