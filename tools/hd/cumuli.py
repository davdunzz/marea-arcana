"""La pianta delle nuvole: una mappa (24 km, si ripete) di cupole a gruppi, grandi, medie e piccole. Il pittore di nuvole ci appoggia la base piatta e poi la scava col rumore 3D.
Prima la copertura veniva da un rumore sfocato e i fianchi delle nuvole erano muri dritti."""
import numpy as np,cv2
N,P=1024,24000.;px=P/N;r=np.random.default_rng(12)
def liscio(per,seed):          # rumore periodico liscio, media 0, ampiezza circa 1
    q=np.random.default_rng(seed);f=np.fft.fftfreq(N,1/N);k=np.hypot(*np.meshgrid(f,f));c=N*px/per;a=np.exp(-((k-c)/(c*.6))**2)*(k>0);z=np.fft.ifft2(a*np.exp(2j*np.pi*q.random((N,N)))).real;return z/z.std()
W1,W2=liscio(2600,1),liscio(2600,2);w1,w2=liscio(900,3),liscio(900,4);L=liscio(8500,5);yy,xx=np.mgrid[0:N,0:N]*px;S=np.zeros((N,N))
xw,yw=xx+W1*300+w1*85,yy+W2*300+w2*85
def cupole(n,R0,R1,h0,h1,soglia):
    global S
    fatti=0
    while fatti<n:
        x,y=r.random(2)*P;l=L[int(y/px)%N,int(x/px)%N]
        if r.random()>1/(1+np.exp(-(l-soglia)*3.2)):continue
        R=r.uniform(R0,R1);h=r.uniform(h0,h1)*(1+.12*np.clip(l,-1,1.5));a=r.random()*np.pi;e=r.uniform(.62,1.);dx=(xw-x+P/2)%P-P/2;dy=(yw-y+P/2)%P-P/2;u=(dx*np.cos(a)+dy*np.sin(a))/R;v=(-dx*np.sin(a)+dy*np.cos(a))/(R*e);S+=(h*np.clip(1-u*u-v*v,0,1)**.62)**5;fatti+=1
cupole(20,1500,2500,.95,1.25,.25);cupole(80,800,1500,.70,1.02,.0);cupole(230,380,800,.48,.78,-.35)
H=S**.2;H=cv2.GaussianBlur(np.tile(H,(3,3)).astype(np.float32),(0,0),2.2)[N:2*N,N:2*N];print('copre',[(t,round(float((H>t).mean()),2)) for t in(.05,.35,.5,.8,1.)],H.max())
cv2.imwrite('/home/claude/marea-arcana/assets/tex/cumuli.png',np.clip(H/1.3*255,0,255).astype(np.uint8))
