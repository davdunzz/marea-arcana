"""Pelle, capelli e occhi ad alta definizione da MakeHuman (CC0): il colore e' diviso per il tono medio, cosi' ogni personaggio mette il suo.
-> assets/hd/pelle_{g,m,v}{m,f}_{d,n}.webp, assets/hd/pori_n.webp, assets/tex/cap_*.webp, occhio_*.webp"""
import cv2,numpy as np,os,sys
T='/home/claude/fonti/npm/ara3d-data/package/assets/textures/';H='/home/claude/marea-arcana/assets/hd/';X='/home/claude/marea-arcana/assets/tex/'
lin=lambda a:np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4);srg=lambda a:np.where(a<=.0031308,a*12.92,1.055*np.clip(a,0,None)**(1/2.4)-.055)
def nor(h,k):gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)*k;gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)*k;n=np.dstack([np.ones_like(h),gy,-gx]);return ((n/np.linalg.norm(n,axis=2,keepdims=True)*.5+.5)*255).astype(np.uint8)
def pelli():
    for e,a in(('g','young'),('m','middleage'),('v','old')):
        for s,b in(('m','male'),('f','female')):
            c=cv2.imread(f'{T}skin_{a}_caucasian_{b}.jpg').astype(np.float32)/255;l=lin(c);h=c.shape[0];f=l[int(.42*h):int(.56*h),int(.775*h):int(.90*h)].reshape(-1,3);med=np.median(f,0)
            r=l/med;g=r@np.array([.15,.55,.30]);g=g[...,None];r=g+(r-g)*.85          # scarto dal tono medio
            d=np.clip(srg(np.clip(r*.45,0,1)),0,1);cv2.imwrite(H+f'pelle_{e}{s}_d.webp',(d*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,90])
            lu=np.log(np.maximum(g[...,0],.05)).astype(np.float32);hp=cv2.GaussianBlur(lu,(0,0),1.1)-cv2.GaussianBlur(lu,(0,0),9);hp=np.clip(hp,-.35,.35);cv2.imwrite(H+f'pelle_{e}{s}_n.webp',nor(hp,{'g':1.6,'m':2.4,'v':3.2}[e]),[cv2.IMWRITE_WEBP_QUALITY,90]);print(e+s,med.round(2)[::-1])
def pori(n=512):
    """grana della pelle: solchi fini a losanga e pori"""
    r=np.random.default_rng(4);k=1500;p=r.random((k,2))*n;yy,xx=np.mgrid[:n,:n].astype(np.float32);f1=np.full((n,n),1e9,np.float32);f2=f1.copy()
    for x,y in p:
        X=np.arange(int(x)-34,int(x)+35);Y=np.arange(int(y)-34,int(y)+35);dx=(X-x)[None]*1.;dy=(Y-y)[:,None];d=(dx*dx+dy*dy*1.5).astype(np.float32);ix=np.ix_(Y%n,X%n);a=f1[ix];b=f2[ix];f2[ix]=np.where(d<a,a,np.minimum(b,d));f1[ix]=np.minimum(a,d)
    e=np.sqrt(f2)-np.sqrt(f1);h=np.clip(e/4.5,0,1);h=h*(2-h)-.8*np.exp(-f1/2.6)*(r.random((n,n))*0+.8);h=np.tile(h.astype(np.float32),(3,3));h=cv2.GaussianBlur(h,(0,0),1.0)[n:2*n,n:2*n];b=np.tile(h,(3,3));cv2.imwrite(H+'pori_n.webp',nor(b,1.0)[n:2*n,n:2*n],[cv2.IMWRITE_WEBP_QUALITY,92])
def capelli():
    for n,s in(('treccine','elvs_double_mh_braid'),('francese','elvs_french_braid_variation'),('crocchia','elvs_reverse_french_braid_bun'),('nodo','rehmanpolanski_hair_bun_brown'),('caschetto','toigo_curled_under_bob')):
        a=cv2.imread(f'{T}hair_{s}.png',-1);q=cv2.imread(f'{T}hair_{s}_dye.png',-1);al=a[...,3] if a.shape[2]==4 else (q[...,3] if q.shape[2]==4 else np.full(a.shape[:2],255,np.uint8));l=(q[...,:3].astype(np.float32)@np.array([.15,.55,.30],np.float32))/255;l=cv2.resize(l,(al.shape[1],al.shape[0]));m=al>128;p=np.percentile(l[m],97);l=np.clip(l/max(p,1e-3),0,1)**.85;l=np.clip(l*.60/max(l[m].mean(),1e-3),0,1);w=(al>20).astype(np.float32);b=cv2.GaussianBlur(l*w,(0,0),6)/np.maximum(cv2.GaussianBlur(w,(0,0),6),1e-3);l=np.where(w>0,l,b);z=np.dstack([(l*255).astype(np.uint8)]*3+[al]);z=cv2.resize(z,(1024,1024),interpolation=cv2.INTER_AREA) if al.shape[0]>1024 else z;cv2.imwrite(X+f'cap_{n}.webp',z,[cv2.IMWRITE_WEBP_QUALITY,92]);print(n,a.shape,z.shape)
    for n in('afro01','bob01','bob02','braid01','long01','ponytail01','short01','short02','short03','short04'):
        a=cv2.imread(f'{T}hair_{n}.png',-1);o=cv2.imread(f'{T}hair_{n}_dye.png',-1);q=o if o is not None and o.shape[2]==4 else a;q=cv2.resize(q,(a.shape[1],a.shape[0]),interpolation=cv2.INTER_AREA) if q.shape!=a.shape else q;old=cv2.imread(X+f'cap_{n}.webp',-1);al=a[...,3] if a.shape[2]==4 else cv2.resize(old[...,3],(a.shape[1],a.shape[0]),interpolation=cv2.INTER_CUBIC);l=(q[...,:3].astype(np.float32)@np.array([.15,.55,.30],np.float32))/255;m=al>128;p=np.percentile(l[m],97);l=np.clip(l/max(p,1e-3),0,1)**.85;l=np.clip(l*.60/max(l[m].mean(),1e-3),0,1)
        # il colore sotto la trasparenza si allarga, cosi' ai bordi non resta un filo nero
        w=(al>20).astype(np.float32);b=cv2.GaussianBlur(l*w,(0,0),6)/np.maximum(cv2.GaussianBlur(w,(0,0),6),1e-3);l=np.where(w>0,l,b);print(n,a.shape,q.shape,old.shape)
        z=np.dstack([(l*255).astype(np.uint8)]*3+[al]);
        # ritagli gia' decisi per la versione piccola: valgono anche qui
        mo=cv2.resize(old[...,3],(al.shape[1],al.shape[0]),interpolation=cv2.INTER_LINEAR);z[...,3]=np.where(mo<6,0,al);cv2.imwrite(X+f'cap_{n}.webp',z,[cv2.IMWRITE_WEBP_QUALITY,92])
def peli():
    for k in range(1,13):
        a=cv2.imread(f'{T}eyebrows_eyebrow{k:03d}.png',-1);al=a[...,3].astype(np.float32);l=a[...,:3].mean(2);m=al>100;l=np.clip(l*.5*255/max(l[m].mean(),1),0,255);z=np.dstack([l.astype(np.uint8)]*3+[np.clip(al,0,255).astype(np.uint8)]);cv2.imwrite(X+f'sopracciglia{k:02d}.webp',z,[cv2.IMWRITE_WEBP_QUALITY,93])
    for n,k in(('f','02'),('m','04')):a=cv2.imread(f'{T}eyelashes_eyelashes{k}.png',-1);z=np.dstack([np.full(a.shape[:2],52,np.uint8)]*3+[a[...,3]]);cv2.imwrite(X+f'ciglia_{n}.webp',z,[cv2.IMWRITE_WEBP_QUALITY,93]);print(k,a.shape)
def occhi():
    for k in('brown','blue','green','grey','brownlight','lightblue','deepblue','bluegreen','ice'):a=cv2.imread(f'{T}eyes_{k}.png');old=cv2.imread(X+f'occhio_{k}.webp');print(k,a.shape,old.shape);cv2.imwrite(X+f'occhio_{k}.webp',a if a.shape[0]<=1024 else cv2.resize(a,(1024,1024),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,92])
if __name__=='__main__':[globals()[k]() for k in(sys.argv[1:] or ['pelli','pori','capelli','occhi'])]
