"""Dove crescono le erbe da pozione: ognuna nel suo ambiente, lontane fra loro, mai in mezzo alle case.
   python3 tools/hd/erbe_posti.py [anteprima.jpg]  -> assets/dati/erbe.json      poi: test/erbe.tscn -- pulisci (toglie quelle finite dentro una roccia)"""
import json,os,sys,math
import numpy as np
from scipy.spatial import cKDTree
from scipy import ndimage as ndi
import cv2
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from paesi import D,H,N,C,META,QUI,W
O=json.load(open(QUI+'/assets/dati/paesi.json'));L=D['luoghi'];rng=np.random.default_rng(12)
M=700000;X=rng.uniform(-META+60,META-60,M);Z=rng.uniform(-META+60,META-60,M)
def legge(a,x,z,ordine=1):
    k=a.shape[0];f=(k-1)/(2*META) if k==N else k/(2*META);return ndi.map_coordinates(a,[(z+META)*f,(x+META)*f],order=ordine,mode='nearest')
gz,gx=np.gradient(ndi.gaussian_filter(H,1.),C);S=np.hypot(gx,gz);Y=legge(H,X,Z);sl=legge(S,X,Z);tieni=(Y>.2)&(sl<1.);X,Z,Y,sl=[a[tieni] for a in(X,Z,Y,sl)]
ct=cv2.imread(W+'controllo.png',-1).astype(np.float32)/255;bi=cv2.imread(W+'bioma.png',-1).astype(np.float32)/255;cr,cg,cb=[legge(ct[...,i],X,Z) for i in(2,1,0)];br,bg,bb=[legge(bi[...,i],X,Z) for i in(2,1,0)]
# alberi, rocce, strade, paesi, acque dolci
F=np.fromfile(W+'flora.bin','<f4').reshape(-1,16)
def flora(nomi):return np.concatenate([F[D['flora'][n]['o']:D['flora'][n]['o']+D['flora'][n]['n']][:,[3,11]] for n in D['flora'] if any(n.startswith(q) for q in nomi)])
T=cKDTree(flora(('quercia','frassino','betulla','pino','salice')));R=cKDTree(flora(('roccia','scoglia','tronco')));P=np.stack([X,Z],1)
nalb=np.array([len(q) for q in T.query_ball_point(P,11.,workers=-1)]);dalb=T.query(P)[0];droc=R.query(P)[0]
st=[]
for l in [[(p[0],p[1]) for p in s] for s in D['strade']]+[[tuple(p) for p in O[k]['strada'][0]] for k in O if 'strada' in O[k]]:
    l=np.array(l,float);d=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(l,axis=0).T))]);t=np.arange(0,d[-1],2.);st.append(np.stack([np.interp(t,d,l[:,0]),np.interp(t,d,l[:,1])],1))
dstr=cKDTree(np.concatenate(st)).query(P)[0];dpae=np.min([np.hypot(X-O[k]['centro'][0],Z-O[k]['centro'][1])-O[k]['raggio'] for k in O],0)
acqua=H<-.05;lab,q=ndi.label(acqua);mare=lab[0,0] or lab[2,2];dolce=acqua&(lab!=mare);am=np.argwhere(dolce)[::3]*C-META;print('acque dolci',q,len(am));dac=cKDTree(am[:,::-1]).query(P)[0]
smare=np.argwhere((lab==mare)&~ndi.binary_erosion(lab==mare,iterations=1))*C-META;dma=cKDTree(smare[:,::-1]).query(P)[0]
vic=lambda *n:np.min([np.hypot(X-L[k][0],Z-L[k][1]) for k in n],0)
prato=(cr<.25)&(cg<.25)&(bb<.2)&(bg<.3)
REGOLE={      # nome: (condizione, distanza minima fra due, quante)
 'soffione':(prato&(sl<.32)&(dalb>9)&(Y>3)&(Y<125)&(dpae>15),105,62),
 'acetosella':(prato&(sl<.45)&(dstr>3.2)&(dstr<9)&(dalb<14)&(Y>2.5)&(dpae>0),95,50),
 'pervinca':(prato&(sl<.5)&(nalb>=5)&(dalb>1.3)&(Y>3)&(dpae>20)&(dstr>8),95,48),
 'gazania':(prato&(sl<.4)&(dalb>7)&(Y>8)&(Z>60)&(dpae>5)&(np.min([np.hypot(X-O[k]['centro'][0],Z-O[k]['centro'][1]) for k in('colledoro','ventolana')],0)<520),70,46),
 'eliofila':((sl<.5)&(dac<9)&(Y<2.6)&(bb<.2),38,40),
 'ortica':(prato&(sl<.5)&(vic('rovine','cerchio','strega','caccia','campo','monastero','fonte','naufragio','madre')<75)&(vic('rovine','cerchio','strega','caccia','campo','monastero','fonte','naufragio','madre')>9),24,44),
 'muschio':((sl<.8)&(cr<.3)&(bb<.15)&(droc<3.4)&(droc>1.1)&((nalb>=3)|(bg>.4))&(Y>1.2),85,48),
 'radice':(prato&(sl<.5)&(nalb>=7)&(dalb>1.4)&(dstr>28)&(dpae>60)&(Y>3),110,32),
 'brina':((bb>.55)&(sl<.5)&(cg<.6),75,46),
 'luna':((sl<.55)&(Y>70)&((cg>.35)|(Y>150))&(dpae>25)&(vic('astralba','cancello')>170),85,34),
 'conchiglia':((sl<.22)&(Y>.35)&(Y<1.5)&(dma<14)&(dac>40)&(bg<.2),90,64),
 'fungo':((sl<.6)&(nalb>=3)&(dalb>1.1)&(dalb<3.2)&(bb<.2)&(Y>2)&(dpae>5),90,60)}
occ=[];U={}
for k,(c,dm,n) in REGOLE.items():
    i=np.flatnonzero(c);rng.shuffle(i);pr=[]
    for j in i:
        p=(X[j],Z[j])
        if all((p[0]-a)**2+(p[1]-b)**2>dm*dm for a,b in pr) and all((p[0]-a)**2+(p[1]-b)**2>49 for a,b in occ):pr.append(p);
        if len(pr)>=n*1.18:break
    occ+=pr;U[k]=[[round(float(a),1),round(float(b),1)] for a,b in pr];print(f'{k:11s} candidati {len(i):6d}  scelte {len(pr)}')
json.dump({'brumaria':U},open(QUI+'/assets/dati/erbe.json','w'),separators=(',',':'));print('in tutto',sum(map(len,U.values())))
if len(sys.argv)>1:
    n=1100;im=cv2.resize(np.clip(H,-20,200),(n,n));im=np.where(im[...,None]<0,np.array([120,80,40.]),np.array([70,120,80.])+im[...,None]*.6);im=np.ascontiguousarray(np.clip(im,0,255).astype(np.uint8))
    for q,(k,l) in enumerate(U.items()):
        col=cv2.cvtColor(np.uint8([[[q*15,230,255]]]),cv2.COLOR_HSV2BGR)[0,0].tolist()
        for a,b in l:cv2.circle(im,(int((a+META)/(2*META)*n),int((b+META)/(2*META)*n)),5,col,-1)
        cv2.putText(im,k,(8,20+q*18),0,.5,col,1)
    cv2.imwrite(sys.argv[1],im)
