"""Stoffa e ricamo delle vesti: trama, grinze e un motivo di onde, lune e stelle filato in oro."""
import numpy as np,math
from PIL import Image,ImageFilter
import cairocffi as C
T='/home/claude/marea-arcana/assets/tex/'
def norm(h,k):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*k;gy=(np.roll(h,-1,0)-np.roll(h,1,0))*k;n=np.stack([-gx,gy,np.ones_like(h)],2);n/=np.linalg.norm(n,axis=2,keepdims=True);return ((n*.5+.5)*255+.5).astype(np.uint8)
def rum(n,f,seed):
    """rumore che si ripete"""
    r=np.random.default_rng(seed);F=np.fft.rfft2(r.standard_normal((n,n)));ky=np.fft.fftfreq(n)[:,None]*n;kx=np.fft.rfftfreq(n)[None]*n;k=np.hypot(kx,ky);F*=np.exp(-((k-f)/(f*.45))**2);h=np.fft.irfft2(F,(n,n));return h/h.std()
n=512;y,x=np.mgrid[:n,:n]
filo=np.sin(2*math.pi*(x+y)*32/n)*.5+np.sin(2*math.pi*(x-y)*64/n)*.25;gr=rum(n,5,1)*.9+rum(n,11,2)*.35;h=filo*.55+gr*7+rum(n,90,3)*.35
Image.fromarray(norm(h,.55)).save(T+'tessuto_n.webp',quality=94,method=6)
d=.86+.05*filo+.035*rum(n,40,5)+.03*rum(n,7,6);Image.fromarray((np.clip(d,0,1)*255).astype(np.uint8)).convert('RGB').save(T+'tessuto_d.webp',quality=90,method=6)
# ricamo 512x128: onde che si rincorrono, luna, stella
W,H=1024,256;s=C.ImageSurface(C.FORMAT_ARGB32,W,H);c=C.Context(s);c.set_source_rgb(0,0,0);c.paint();c.set_source_rgb(1,1,1);c.set_line_cap(C.LINE_CAP_ROUND)
for yy,l in((14,20),(H-14,20),(44,7),(H-44,7)):c.set_line_width(l);c.move_to(-9,yy);c.line_to(W+9,yy);c.stroke()
for k in range(-1,5):
    X=k*256+128
    c.set_line_width(17);c.new_path()
    for i in range(140):
        t=i/139;a=t*3.4*math.pi;r=46*(1-t)**.8+4;px=X+math.cos(a+math.pi)*r-18;py=H/2+8+math.sin(a+math.pi)*r;(c.move_to if i==0 else c.line_to)(px,py)
    c.stroke();c.set_line_width(13);c.move_to(X-70,H/2+8);c.curve_to(X-70,H/2-70,X+30,H/2-92,X+92,H/2-26);c.stroke();c.move_to(X-70,H/2+14);c.curve_to(X-92,H/2+66,X-130,H/2+70,X-164,H/2+44);c.stroke()
    c.save();c.translate(X+88,H/2+30)
    if k%2==0:
        c.arc(0,0,25,0,2*math.pi);c.fill();c.set_source_rgb(0,0,0);c.arc(11,-6,21,0,2*math.pi);c.fill();c.set_source_rgb(1,1,1)
    else:
        for i in range(8):
            a=i*math.pi/4;r=29 if i%2==0 else 9;(c.move_to if i==0 else c.line_to)(math.cos(a)*r,math.sin(a)*r)
        c.close_path();c.fill()
    c.restore()
    for q in(-1,1):c.arc(X-10+q*118,H/2-q*52,6,0,2*math.pi);c.fill()
m=np.frombuffer(s.get_data(),np.uint8).reshape(H,W,4)[...,0].astype(np.float32)/255;yy,xx=np.mgrid[:H,:W];fil=.80+.20*np.sin((xx+yy)*2*math.pi/8)
hh=np.asarray(Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2)),np.float32)/255;o=np.stack([m*fil,m,m],2)
Image.fromarray((np.clip(o,0,1)*255).astype(np.uint8)).resize((512,128),Image.LANCZOS).save(T+'ricamo_d.webp',quality=93,method=6);Image.fromarray(norm(hh*9+m*np.sin((xx+yy)*2*math.pi/8)*.5,.6)).resize((512,128),Image.LANCZOS).save(T+'ricamo_n.webp',quality=93,method=6)
