"""I quadri della scuola: dipinti e arazzi antichi di pubblico dominio (raccolta di Eleazzaar su OpenGameArt), ritagliati dalla loro cornice, con la grana della tela e la vernice screpolata.
Scrive assets/hd/quadriA_d.webp e _n.webp e tools/hd/quadri.json (nome -> riquadro, proporzioni).   python3 -I tools/hd/quadri.py"""
import cv2,json,os,numpy as np
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))+'/';F='/home/claude/fonti/zuujis/opengameart-texture-28/30-authentic-medieval-or-least-old-paintings/30-paintings/painting-%02d.jpg'
L=512                      # nome: (numero, v = in piedi / o = coricato)
Q={'castello':(1,'o'),'burrasca':(2,'o'),'liocorno':(3,'o'),'assedio':(4,'o'),'cavalieri':(16,'o'),'scriba':(19,'o'),'mostri':(25,'o'),'corvo':(27,'o'),'giunche':(33,'o'),'citta':(34,'o'),'baia':(35,'o'),'cascata':(36,'o'),'torre':(38,'o'),
 'dama':(20,'v'),'saggio':(21,'v'),'bambina':(22,'v'),'tigre':(23,'v'),'basilisco':(24,'v'),'drago':(29,'v'),'galeone':(32,'v'),'guglie':(37,'v'),'gola':(39,'v'),'gigante':(28,'v')}
C=6;P={};r=np.random.default_rng(3);q=[(n,*v) for n,v in Q.items() if os.path.exists(F%v[0])];righe=-(-len(q)//C);D=np.zeros((righe*L,C*L,3),np.uint8);A=np.zeros((righe*L,C*L),np.float32)
for i,(n,k,v) in enumerate(q):
    im=cv2.imread(F%k)[...,:3];im=im[4:402,4:508] if v=='o' else im[4:508,4:402];h,w=im.shape[:2];im=cv2.resize(im,(L,L),interpolation=cv2.INTER_LANCZOS4);sf=cv2.GaussianBlur(im,(0,0),1.2);im=np.clip(im.astype(np.float32)*1.45-sf.astype(np.float32)*.45,0,255)
    l=im.mean(2);im=im*np.array([.86,.95,1.])*.86+np.array([2,6,9])      # la vernice ingiallita
    y,x=i//C*L,i%C*L;D[y:y+L,x:x+L]=im.clip(0,255);g=l-cv2.GaussianBlur(l,(0,0),3);xx,yy=np.meshgrid(np.arange(L),np.arange(L));tela=np.sin(xx*1.35)*np.sin(yy*1.35)
    cr=cv2.GaussianBlur(r.normal(0,1,(L,L)).astype(np.float32),(0,0),7);cr=np.abs(cr)/np.abs(cr).max();cr=np.exp(-(cr/.012)**2);A[y:y+L,x:x+L]=np.clip(g/30,-1,1)*.55+tela*.22-cr*.5;P[n]=[x/(C*L),y/(righe*L),(x+L)/(C*L),(y+L)/(righe*L),round(w/h,3)]
gx=cv2.Sobel(A,cv2.CV_32F,1,0)*.22;gy=cv2.Sobel(A,cv2.CV_32F,0,1)*.22;N=np.stack([-gx,gy,np.ones_like(gx)],-1);N/=np.linalg.norm(N,axis=2,keepdims=True)
cv2.imwrite(R+'assets/hd/quadriA_d.webp',D,[cv2.IMWRITE_WEBP_QUALITY,90]);cv2.imwrite(R+'assets/hd/quadriA_n.webp',((N[...,::-1]*.5+.5)*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,84]);json.dump(P,open(R+'tools/hd/quadri.json','w'));print(len(q),D.shape,[round(os.path.getsize(R+f'assets/hd/quadriA_{c}.webp')/1e6,2) for c in'dn'])
cv2.imwrite('/tmp/porto/s/quadriA.jpg',cv2.resize(D,None,fx=.4,fy=.4,interpolation=cv2.INTER_AREA))
