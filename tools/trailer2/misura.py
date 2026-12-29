import sys,numpy as np,soundfile as sf,pyloudnorm as pl
from scipy.signal import butter,sosfilt
p=sys.argv[1] if len(sys.argv)>1 else '/home/claude/lavoro/trailer2/grezza.wav';x,sr=sf.read(p,always_2d=True);BAR=2.5;m=pl.Meter(sr);print('integrato %.1f LUFS, picco %.2f'%(m.integrated_loudness(x),np.abs(x).max()))
nb=int(len(x)/sr/BAR);L=[m.integrated_loudness(x[int(b*BAR*sr):int((b+1)*BAR*sr)]) for b in range(nb)];print('LUFS',[round(l) for l in L])
B=[('sub',22,55),('bassi',55,140),('medi-b',140,500),('medi',500,2000),('presenza',2000,5000),('aria',5000,14000)]
for n,a,b in B:
    y=sosfilt(butter(3,[a,b],'band',fs=sr,output='sos'),x.mean(1));print(n.ljust(9),[round(float(20*np.log10(np.sqrt((y[int(k*BAR*sr):int((k+1)*BAR*sr)]**2).mean())+1e-9))) for k in range(nb)])
