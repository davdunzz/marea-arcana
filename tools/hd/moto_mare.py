"""Il moto fine del mare: uno spettro JONSWAP vero (trasformata di Fourier) che si ripete ogni 6 secondi, 48 fotogrammi da 256x256 in una texture 3D.
rosso e verde: pendenza; blu: altezza; alfa: dove la cresta si ripiega e fa schiuma."""
import numpy as np,cv2,os
N,L,TT,F=256,24.,6.,48;g=9.81;r=np.random.default_rng(11)
k1=np.fft.fftfreq(N,L/N)*2*np.pi;KX,KZ=np.meshgrid(k1,k1);K=np.hypot(KX,KZ);K[0,0]=1e-6;om=np.sqrt(g*K);w0=2*np.pi/TT;om=np.maximum(np.round(om/w0),1)*w0      # frequenze intere: il ciclo si chiude
V=6.5;wp=.855*g/V*1.6;sg=np.where(om<=wp,.07,.09);S=om**-5.*np.exp(-1.25*(wp/om)**4)*3.3**np.exp(-(om-wp)**2/(2*sg**2*wp**2));th=np.arctan2(KZ,KX)-.55;D=np.where(np.cos(th)>0,np.cos(th)**2,0)*.92+.08
lam=2*np.pi/K;banda=np.clip((9.5-lam)/3,0,1)*np.clip((lam-.22)/.12,0,1);A=np.sqrt(np.maximum(S*D/np.maximum(K,.05)**1.5,0))*banda;A[0,0]=0
h0=(r.normal(size=(N,N))+1j*r.normal(size=(N,N)))*A;hm=np.conj(np.roll(np.flip(h0,(0,1)),1,(0,1)));q=[]
for f in range(F):
    t=TT*f/F;H=h0*np.exp(1j*om*t)+hm*np.exp(-1j*om*t);i=lambda x:np.fft.ifft2(x).real;q.append((i(H),i(1j*KX*H),i(1j*KZ*H),i(KX*KX/K*H),i(KZ*KZ/K*H),i(KX*KZ/K*H)))
q=np.array(q);s=.17/np.sqrt((q[:,1]**2+q[:,2]**2).mean()/2);q*=s;ch=1.1;J=(1-ch*q[:,3])*(1-ch*q[:,4])-(ch*q[:,5])**2;print('pendenza',q[:,1].std().round(3),'altezza',q[:,0].std().round(3),'J',np.percentile(J,(1,5,50)).round(2))
im=np.zeros((6*N,8*N,4),np.uint8)
for f in range(F):
    y,x=(f//8)*N,(f%8)*N;e=lambda v,m:np.clip(v/m*127.5+127.5,0,255).astype(np.uint8);im[y:y+N,x:x+N]=np.dstack([e(q[f,0],q[:,0].std()*3.5),e(q[f,2],.7),e(q[f,1],.7),np.clip((.62-J[f])/.62*255,0,255).astype(np.uint8)])
O='/home/claude/marea-arcana/assets/tex/moto_mare.png';cv2.imwrite(O,im);print(os.path.getsize(O)/1e6,'MB')
open(O+'.import','w').write('[remap]\n\nimporter="3d_texture"\ntype="CompressedTexture3D"\n\n[deps]\n\nsource_file="res://assets/tex/moto_mare.png"\n\n[params]\n\ncompress/mode=3\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=8\nslices/vertical=6\n')
