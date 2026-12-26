"""Erba e piantine: fili raddrizzati da steli scansionati (niente trasparenze: sono strisce di geometria), e un atlante di piante basse fotografate dai modelli veri."""
import sys,os,glob,math,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import load,Mesh,write;from scarica import cartella,prendi;from raster import *
A='/home/claude/marea-arcana/assets/hd/';MO='/home/claude/marea-arcana/assets/models/natura/'
def fili(n,quanti):
    """-> lista di (colore 512x64, normale 512x64), dalla punta (alto) alla base"""
    c=cv2.imread(glob.glob(cartella(n)+'*_Color.jpg')[0]);o=cv2.imread(glob.glob(cartella(n)+'*_Opacity.jpg')[0],0);nn=cv2.imread(glob.glob(cartella(n)+'*_NormalGL.jpg')[0]);k,la,st,_=cv2.connectedComponentsWithStats((o>120).astype(np.uint8));R=[]
    for i in np.argsort(-st[1:,4])[:quanti*2]+1:
        x,y,w,h,a=st[i]
        if h<w*2.2 or h<300:continue
        m=(la==i);ys=np.linspace(y+2,y+h-3,512);L=np.zeros(512);D=np.zeros(512)
        for j,yy in enumerate(ys):
            q=np.where(m[int(yy),x:x+w])[0];L[j],D[j]=(q[0]+x,q[-1]+x) if len(q) else (np.nan,np.nan)
        ok=~np.isnan(L);L=np.interp(np.arange(512),np.where(ok)[0],L[ok]);D=np.interp(np.arange(512),np.where(ok)[0],D[ok]);g=np.ones(31)/31;L=np.convolve(np.pad(L,15,'edge'),g,'valid');D=np.convolve(np.pad(D,15,'edge'),g,'valid')
        u=np.linspace(.12,.88,64)[None];mx=(L[:,None]+(D-L)[:,None]*u).astype(np.float32);my=np.repeat(ys[:,None],64,1).astype(np.float32);R.append((cv2.remap(c,mx,my,cv2.INTER_AREA),cv2.remap(nn,mx,my,cv2.INTER_AREA)))
        if len(R)==quanti:break
    return R
def atlante_fili():
    L=fili('Foliage001',9)+fili('Foliage006',5)+fili('Foliage008',0);L=(L*2)[:16];C=np.zeros((512,1024,3),np.uint8);N=np.zeros((512,1024,3),np.uint8)
    for i,(c,n) in enumerate(L):
        f=c.astype(np.float32);m=f.reshape(-1,3).mean(0);l=f.mean(2,keepdims=True)/m.mean();f=np.clip((f/m*.12+l*.88)*128,0,255);C[:,i*64:(i+1)*64]=f;N[:,i*64:(i+1)*64]=n    # medio = grigio 128: il colore lo da' il prato
    cv2.imwrite(A+'filo_d.webp',C,[cv2.IMWRITE_WEBP_QUALITY,92]);cv2.imwrite(A+'filo_n.webp',N,[cv2.IMWRITE_WEBP_QUALITY,92]);print('fili',len(L))
def ciuffo(nome,n,seg,larg,raggio,alto,seme,piega=.9,sparso=.35):
    """fili veri in metri: il colore del vertice porta (altezza lungo il filo, caso, 0)"""
    r=np.random.default_rng(seme);m=Mesh(nome);P=[];N=[];U=[];I=[];C=[]
    for i in range(n):
        d=raggio*math.sqrt((i+.5)/n);a=i*2.39996+r.normal(0,.25);b=np.array([d*math.cos(a),0,d*math.sin(a)]);dr=a+r.normal(0,.9);le=r.uniform(sparso,1.)**.8*(.35+.65*(1-d/raggio*.5));h=alto*le;w=larg*r.uniform(.7,1.3)*(.7+.3*le);cu=piega*r.uniform(.25,1.25);t0=r.uniform(.02,.28);f=np.array([math.cos(dr),0,math.sin(dr)]);s=np.array([-math.sin(dr),0,math.cos(dr)]);k=int(r.integers(16));q=r.random();o=len(P);p=b.copy();an=t0
        for j in range(seg+1):
            t=j/seg;ww=w*(1-t**2.2*.96)*(.75+.5*min(t*3,1))*.5;tang=np.array([0,math.cos(an),0])+f*math.sin(an);nr=f*-math.cos(an)+np.array([0,math.sin(an),0]);nr=-nr if nr[1]<0 else nr
            if j<seg:
                for z in(-1,1):P.append(p+s*z*ww);N.append(nr+s*z*.45);U.append(((k+(z+1)/2)/16,1-t));C.append((t,q,0,1))
            else:P.append(p);N.append(nr);U.append(((k+.5)/16,0));C.append((1,q,0,1))
            p=p+tang*h/seg;an+=cu/seg*(1+t)
        for j in range(seg-1):a0=o+j*2;I+=[a0,a0+1,a0+3,a0,a0+3,a0+2]
        a0=o+(seg-1)*2;I+=[a0,a0+1,a0+2]
    N=np.array(N);N/=np.linalg.norm(N,axis=1,keepdims=True);m.raw('filo',P,N,U,I,None,C);return m
def stella(nome,n=3,incl=.22):
    """tre carte incrociate, un poco aperte: ogni istanza sceglie la pianta dall'atlante"""
    m=Mesh(nome);P=[];N=[];U=[];I=[];C=[]
    for i in range(n):
        a=i*math.pi/n+.3;c,s=math.cos(a),math.sin(a);o=len(P)
        for y in(0,1):
            for x in(-1,1):P.append([c*x*.5-s*incl*y*(1 if i%2 else -1),y,s*x*.5+c*incl*y*(1 if i%2 else -1)]);N.append([c*x*.35,.85,s*x*.35]);U.append(((x+1)/2,1-y));C.append((y,i/n,1,1))
        I+=[o,o+1,o+3,o,o+3,o+2]
    N=np.array(N);N/=np.linalg.norm(N,axis=1,keepdims=True);m.raw('piantina',P,N,U,I,None,C);return m
# sedici piante: quattro da prato fiorito, quattro da prato, quattro da bosco, quattro da riva e palude
PIANTE=[('dandelion_01','dandelion_01_a_LOD0'),('flower_heliophila','flower_heliophila_small'),('flower_ursinia','flower_ursinia_a_LOD0'),('flower_gazania','flower_gazania_h_LOD0'),
 ('grass_medium_01','grass_medium_01_tall_a_LOD0'),('grass_medium_02','grass_medium_02_e'),('weed_plant_02','weed_plant_02_a_LOD0'),('grass_medium_01','grass_medium_01_large_b_LOD0'),
 ('fern_02','fern_02_a'),('nettle_plant','nettle_plant_tall_b_LOD0'),('periwinkle_plant','periwinkle_plant_01_LOD0'),('celandine_01','celandine_01_c_LOD0'),
 ('shrub_03','shrub_03_a'),('shrub_sorrel_01','shrub_sorrel_01_a'),('flower_empodium','flower_empodium_a_LOD0'),('grass_medium_02','grass_medium_02_d')]
def ph(n,nodo):
    D=[x for x in load(glob.glob(cartella(n)+'*.gltf')[0]) if x[0]==nodo] or [x for x in load(glob.glob(cartella(n)+'*.gltf')[0]) if x[0].startswith(nodo)][:1];R=[]
    for nn,m,P,N,U,I,c in D:
        f=[x for x in glob.glob(cartella(n)+'textures/'+m+'_*') if '_diff' in x];g=glob.glob(cartella(n)+'textures/'+m+'_nor_gl_*');al=cv2.imread('/home/claude/vecchio/assets/tex/fern_02_d.webp',-1)[...,3] if n=='fern_02' else None;R.append((P,N,U,I,con_alfa(cv2.imread(f[0])[...,::-1].copy(),al),cv2.imread(g[0])[...,::-1].copy() if g else None))
    return R
def atlante_piante(L=512):
    C=np.zeros((4*L,4*L,3),np.float32);K=np.zeros((4*L,4*L),np.float32);N=np.zeros((4*L,4*L,3),np.float32);N[...,2]=1;mis=[]
    for i,(n,nodo) in enumerate(PIANTE):
        R=ph(n,nodo);P=np.concatenate([x[0] for x in R]);lo,hi=P.min(0),P.max(0);c0=(lo+hi)/2;a=math.radians(20);z=np.array([math.sin(.6)*math.cos(a),math.sin(a),math.cos(.6)*math.cos(a)]);x=np.cross([0,1.,0],z);x/=np.linalg.norm(x);V=np.stack([x,np.cross(z,x),z]);q=P@V.T;h=max((q[:,0].max()-q[:,0].min())/2,(q[:,1].max()-q[:,1].min())/2)*1.03;ce=np.array([(q[:,0].max()+q[:,0].min())/2,q[:,1].min()+h,0])@V
        c,al,nn,Z,ss=fotografa(R,V,ce,(h,h),L,L,3,.5);ao=occlusione(Z,al,L*ss*.02,1.4/h*.25);c=c*(.45+.55*ao[...,None]);c,al,nn,_=riduci(c,al,nn,ss);al[:,:2]=0;al[:,-2:]=0;al[:2]=0;y0,x0=i//4*L,i%4*L;C[y0:y0+L,x0:x0+L]=c;K[y0:y0+L,x0:x0+L]=np.clip(al*1.15,0,1);N[y0:y0+L,x0:x0+L]=nn;mis.append(round(2*h,2))
    cv2.imwrite(A+'piantine_d.webp',np.dstack([np.clip(C,0,1)[...,::-1]*255,K*255]).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,90]);cv2.imwrite(A+'piantine_n.webp',np.clip(N*127.5+127.5,0,255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,88]);print('piantine, lato vero in metri',mis)
if __name__=='__main__':
    prendi(['Foliage001','Foliage006','Foliage008']+sorted({p[0] for p in PIANTE}));atlante_fili();atlante_piante()
    L=[ciuffo('erba_0',28,4,.0110,.20,.46,3),ciuffo('erba_1',14,2,.022,.30,.46,5),ciuffo('erba_2',10,1,.052,.60,.44,7,.5),stella('fiori_0')];write(MO+'erba.glb',L);print([(m.name,m.tris()) for m in L])
