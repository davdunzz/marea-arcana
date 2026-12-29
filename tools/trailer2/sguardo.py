"""Lo sguardo della pellicola: luce che sborda, curva morbida, ombre fredde e luci calde, grana, bordi piu' scuri."""
import numpy as np,cv2
W,H=1920,816
_yy,_xx=np.mgrid[0:H,0:W].astype(np.float32);_r=np.sqrt(((_xx-W/2)/(W/2))**2*.80+((_yy-H/2)/(H/2))**2*.42)
VIG=(1-.34*np.clip(_r-.42,0,None)**1.7*1.5)[...,None].astype(np.float32)
# esposizione, contrasto, colore, bilanciamento (r,g,b), ombre (r,g,b), luci (r,g,b), nero
L={'giorno':(1.06,1.10,1.02,(1.02,1.0,.98),(-.006,.004,.012),(.018,.006,-.020),.0),
'alba':(1.08,1.10,1.06,(1.04,1.0,.95),(-.004,.002,.016),(.030,.008,-.028),.0),
'oro':(1.06,1.14,1.05,(1.03,1.0,.96),(-.008,.004,.016),(.028,.008,-.026),.0),
'notte':(1.18,1.10,.92,(.97,1.0,1.05),(-.004,.004,.014),(.010,.006,-.004),.0),
'fondo':(1.15,1.12,.95,(.95,1.02,1.04),(-.008,.006,.012),(-.004,.008,.006),.0),
'dentro':(1.08,1.10,1.0,(1.02,1.0,.97),(-.004,.002,.012),(.018,.006,-.016),.0),
'guerra':(1.08,1.18,.94,(1.0,1.0,1.0),(-.008,.002,.016),(.022,.006,-.018),.0)}
def rng(k):return np.random.default_rng(1000+k)
def sfoca(x,s,q=4):
    y=cv2.resize(x,(W//q,H//q),interpolation=cv2.INTER_AREA);y=cv2.GaussianBlur(y,(0,0),s/q);return cv2.resize(y,(W,H),interpolation=cv2.INTER_LINEAR)
def sviluppa(im,look='giorno',k=0,esp=1.,grana=1.,bagliore=1.):
    """im: uint8 RGB -> uint8 RGB"""
    e,c,s,wb,om,lu,ne=L[look];x=im.astype(np.float32)/255.;x=x**2.2*np.array(wb,np.float32)*e*esp
    y=x@np.array([.2126,.7152,.0722],np.float32);m=np.clip((y-.55)/.45,0,1)[...,None]*x
    x+=sfoca(m,9)*np.array([.30,.085,.03],np.float32)*bagliore+sfoca(m,46,8)*np.array([.115,.085,.07],np.float32)*bagliore
    x*=VIG;x=np.maximum(x,0)**(1/2.2);y=(x@np.array([.2126,.7152,.0722],np.float32))[...,None]
    x=y+(x-y)*s*(1-.22*np.clip((y-.72)/.28,0,1));p=.42;x=np.where(x<p,p*(np.maximum(x,0)/p)**c,1-(1-p)*(np.clip(1-x,0,None)/(1-p))**(c*.96))
    a=np.clip(1-y/.55,0,1);b=np.clip((y-.45)/.55,0,1);x=x+a*np.array(om,np.float32)+b*np.array(lu,np.float32)
    x=x*.982+.010      # il nero della pellicola non e' mai nero del tutto
    if grana>0:
        r=rng(k);g=r.standard_normal((H,W),np.float32);g=cv2.GaussianBlur(g,(0,0),.72)*1.9;h=cv2.resize(r.standard_normal((H//2,W//2),np.float32),(W,H),interpolation=cv2.INTER_LINEAR);x=x+((.7*g+.3*h)*.0155*grana*(1.15-.75*np.clip(y[...,0],0,1)))[...,None]
    return (np.clip(x,0,1)*255+.5).astype(np.uint8)
if __name__=='__main__':
    import sys;from PIL import Image
    out=sys.argv[1];I=[]
    for a in sys.argv[2:]:
        f,l=a.split('=');im=np.asarray(Image.open(f).convert('RGB').resize((W,H)));I.append(np.concatenate([cv2.resize(im,(900,382),interpolation=cv2.INTER_AREA),cv2.resize(sviluppa(im,l),(900,382),interpolation=cv2.INTER_AREA)],1))
    Image.fromarray(np.concatenate(I,0)).save(out,quality=90)
