"""Dagli alberi scansionati di Poly Haven (milioni di triangoli, un ago per volta) ad alberi per il gioco:
tronco semplificato e, al posto di ogni ramo, la fotografia di un ramo vero messa nello stesso punto e con lo stesso verso."""
import sys,os,glob,math,numpy as np,cv2,json
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import load,Mesh,write;from scarica import cartella,prendi;from raster import *
from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components;from scipy.spatial import cKDTree
import meshoptimizer as mo
import ctypes as ct
_f=mo.simplifier.lib.meshopt_simplifyWithAttributes;_f.restype=ct.c_size_t;_f.argtypes=[ct.c_void_p,ct.c_void_p,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_void_p,ct.c_size_t,ct.c_float,ct.c_uint,ct.c_void_p]
A='/home/claude/marea-arcana/assets/hd/';M='/home/claude/marea-arcana/assets/models/alberi/'
def comp(P,I):
    q=np.round(P*20000).astype(np.int64);_,inv=np.unique(q,axis=0,return_inverse=True);inv=inv.ravel();J=inv[I.reshape(-1,3)];n=inv.max()+1
    g=coo_matrix((np.ones(len(J)*2,np.int8),(np.r_[J[:,0],J[:,1]],np.r_[J[:,1],J[:,2]])),shape=(n,n));k,l=connected_components(g,directed=False);return k,l[inv]
def snellisci(P,N,U,I,tri,err=.05,blocca=False,pota=False):
    """meno triangoli, tenendo forma, normali e uv"""
    I=np.asarray(I,np.uint32).ravel();P=np.asarray(P,np.float32);at=np.concatenate([np.asarray(N,np.float32),np.asarray(U,np.float32)],1).astype(np.float32);d=np.zeros(len(I),np.uint32);e=np.zeros(1,np.float32)
    v=lambda x:x.ctypes.data_as(ct.c_void_p);wg=np.array([.5,.5,.5,1.,1.],np.float32);at=np.ascontiguousarray(at);P=np.ascontiguousarray(P);n=_f(v(d),v(I),len(I),v(P),len(P),12,v(at),20,v(wg),5,None,int(tri*3),err,(mo.SIMPLIFY_LOCK_BORDER if blocca else 0)|(mo.SIMPLIFY_PRUNE if pota else 0),v(e))
    J=d[:n].astype(np.int64);u,inv=np.unique(J,return_inverse=True);return P[u].astype(float),np.asarray(N)[u],np.asarray(U)[u],inv.ravel()
def tex(n,suf,lato=None):
    f=[x for x in glob.glob(cartella(suf)+'textures/'+n+'_*') if any(k in x for k in ('_diff_','_diffuse_'))];g=glob.glob(cartella(suf)+'textures/'+n+'_nor_gl_*');c=cv2.imread(f[0])[...,::-1].copy();nn=cv2.imread(g[0])[...,::-1].copy() if g else None;return (con_alfa(c) if 'twig' in n or 'leaves' in n else c),nn
def salva_tex(nome,ph,mat,lato=2048,sat=1.,g=1.):
    c,nn=tex(mat,ph);c=c[...,:3];
    if lato!=c.shape[0]:c=cv2.resize(c,(lato,lato),interpolation=cv2.INTER_AREA);nn=cv2.resize(nn,(lato,lato),interpolation=cv2.INTER_AREA)
    f=c.astype(np.float32);l=f.mean(2,keepdims=True);c=np.clip((l+(f-l)*sat)*g,0,255).astype(np.uint8);cv2.imwrite(A+nome+'_d.webp',c[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,88]);cv2.imwrite(A+nome+'_n.webp',nn[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,88])
class Albero:
    def __init__(s,ph,nodo,tronco,rami,rametti,secchi=None):
        s.ph=ph;D={m:(P,N,U,I.astype(np.int64)) for nn,m,P,N,U,I,c in load(glob.glob(cartella(ph)+'*.gltf')[0]) if nn==nodo};s.D=D;s.T=D[tronco];s.nT=tronco;s.R=D[rami];s.nR=rami;s.F=D[rametti];s.nF=rametti;s.S=D.get(secchi) if secchi else None;s.nS=secchi
        P=s.T[0];b=P[P[:,1]<P[:,1].min()+.5];s.o=np.array([b[:,0].mean(),0,b[:,2].mean()])
        for k in ('T','R','F','S'):
            q=getattr(s,k)
            if q is not None:setattr(s,k,(q[0]-s.o,)+q[1:])
        # asse del tronco, quota per quota
        P=s.T[0];ys=np.linspace(P[:,1].min(),P[:,1].max(),40);s.ax=np.array([[P[np.abs(P[:,1]-y)<.35][:,0].mean(),y,P[np.abs(P[:,1]-y)<.35][:,2].mean()] for y in ys if (np.abs(P[:,1]-y)<.35).sum()>3])
        s.alto=max(s.F[0][:,1].max(),P[:,1].max())
    def asse(s,y):return np.stack([np.interp(y,s.ax[:,1],s.ax[:,0]),y,np.interp(y,s.ax[:,1],s.ax[:,2])],-1)
    def dividi(s):
        P,N,U,I=s.R;k,l=comp(P,I);d=np.linalg.norm(P-s.asse(P[:,1]),axis=1);s.kr=k;s.lr=l;B=[];V=[]
        ordine=np.argsort(l,kind='stable');tagli=np.searchsorted(l[ordine],np.arange(k+1));base=np.zeros((k,3));cima=np.zeros((k,3));lun=np.zeros(k);dmin=np.zeros(k)
        for c in range(k):
            v=ordine[tagli[c]:tagli[c+1]];i=v[np.argmin(d[v])];q=np.linalg.norm(P[v]-P[i],axis=1);base[c]=P[v[q<max(.06,q.max()*.04)]].mean(0);cima[c]=P[v[np.argmax(q)]];lun[c]=q.max();dmin[c]=d[v].min()
        s.base,s.cima,s.lun,s.dmin=base,cima,lun,dmin;s.v=(ordine,tagli)
        PF,NF,UF,IF=s.F;kf,lf=comp(PF,IF);n=np.bincount(lf,minlength=kf).astype(float);ce=np.stack([np.bincount(lf,PF[:,i],kf)/n for i in range(3)],1);t=cKDTree(P);_,j=t.query(ce,workers=-1);s.twig=l[j][lf];s.tri=s.twig[IF.reshape(-1,3)[:,0]];s.ot=np.argsort(s.tri,kind='stable');s.tt=np.searchsorted(s.tri[s.ot],np.arange(k+1))
        print(s.ph,'rami',k,'lunghezze',np.percentile(lun,(10,50,90)).round(2),'aghi',kf,flush=True)
        # principali: nascono dal tronco. Gli altri si attaccano al ramo piu' vicino gia' attaccato
        s.pri=np.where((dmin<.42)&(lun>.45))[0];s.padre=np.full(k,-1);s.padre[s.pri]=s.pri;tp=cKDTree(P[np.isin(l,s.pri)]);lp=l[np.isin(l,s.pri)];_,j=tp.query(base);q=lp[j];s.padre=np.where(s.padre<0,q,s.padre)
    def cornice(s,V,b,c):
        """assi locali di un ramo: y lungo il ramo, z la normale del ventaglio (verso l'alto), x di lato"""
        y=c-b;y/=np.linalg.norm(y)+1e-9;Q=V-b;Q=Q-np.outer(Q@y,y);w,E=np.linalg.eigh(Q.T@Q/len(Q));z=E[:,0]-y*(E[:,0]@y);
        for e in (E[:,0],E[:,1],np.array([0,1.,0])):
            z=e-y*(e@y)
            if np.linalg.norm(z)>.3:break
        z/=np.linalg.norm(z)
        if z[1]<0:z=-z
        # i ventagli guardano in su: se il piano e' ripido lo si raddrizza un po'
        up=np.array([0,1.,0])-y*y[1];up/=np.linalg.norm(up)+1e-9;z=z*.55+up*.45;z/=np.linalg.norm(z);return np.stack([np.cross(y,z),y,z])
    def ramo(s,cs):
        """tutto cio' che appartiene ai rami cs: vertici e triangoli degli aghi, e il legno"""
        IF=s.F[3].reshape(-1,3)[np.concatenate([s.ot[s.tt[c]:s.tt[c+1]] for c in cs])];IR=s.R[3].reshape(-1,3);IR=IR[np.isin(s.lr[IR[:,0]],cs)];return IF,IR
    def scatta(s,cs,b,c,lato,ctx):
        IF,IR=s.ramo(cs);VF=s.F[0][np.unique(IF)];R=s.cornice(VF,b,c);q=(VF-b)@R.T;L=np.percentile(q[:,1],99.7);w=np.percentile(np.abs(q[:,0]),99.7);h=max(w,L/2)*1.03
        u=np.unique(IF);m=np.zeros(len(s.F[0]),np.int64);m[u]=np.arange(len(u));u2=np.unique(IR);m2=np.zeros(len(s.R[0]),np.int64);m2[u2]=np.arange(len(u2))
        parti=[(s.F[0][u],s.F[1][u],s.F[2][u],m[IF],*ctx[0]),(s.R[0][u2],s.R[1][u2],s.R[2][u2],m2[IR],*ctx[1])]
        # la base del ramo un filo sopra il bordo basso
        C,Aa,Nn,Z,ss=fotografa(parti,R,b+R[1]*h*.985,(h,h),lato,lato,3,.5);ao=occlusione(Z,Aa,lato*ss*.012,5.);C=C*(.45+.55*ao[...,None]);k_=cv2.dilate((Aa>0).astype(np.uint8),np.ones((lato//60*2+1,)*2,np.uint8));n_,la,st,_c=cv2.connectedComponentsWithStats(k_)
        # via i ciuffi volanti: resta solo cio' che e' attaccato al ramo
        if n_>2:Aa=Aa*(la==1+int(np.argmax([(Aa*(la==i)).sum() for i in range(1,n_)])));C=C*Aa[...,None]
        C,Aa,Nn,_=riduci(C,Aa,Nn,ss);return C,Aa,Nn,h,L,w
def costruisci(nome,ph,nodo,tronco,rami,rametti,secchi,scala,lato=1024,tri_tronco=(3200,420),sat=.85,g=(1.,1.,1.),n_spr=12,doppie=.45,seme=1,gonfia=1.12,max_carte=720,lod1_gonfia=1.0,tronco_tex=None):
    s=Albero(ph,nodo,tronco,rami,rametti,secchi);s.dividi();r=np.random.default_rng(seme);ctx=(tex(rametti,ph),tex(rami,ph));nT=np.bincount(s.tri,minlength=s.kr).astype(float)
    # quali rami fotografare: folti, di tutte le misure
    dens=nT/np.maximum(s.lun,.2);ok=np.where((nT>np.percentile(nT[nT>0],35))&(s.lun>.18))[0];q=np.quantile(s.lun[ok],np.linspace(0,1,n_spr+1));scelti=[]
    for i in range(n_spr):
        c=[x for x in ok if q[i]<=s.lun[x]<=q[i+1] and x not in scelti];c.sort(key=lambda x:-dens[x]);
        if c:scelti.append(c[min(len(c)-1,int(r.integers(0,max(1,len(c)//4))))])
    G=4;C=np.zeros((G*lato,G*lato,3),np.float32);AA=np.zeros((G*lato,G*lato),np.float32);NN=np.zeros((G*lato,G*lato,3),np.float32);NN[...,2]=1;info=[]
    def posa(k,x):
        c,a,n=x[:3];y0,x0=(k//G)*lato,(k%G)*lato;a=a.copy();a[:2]=0;a[:,:2]=0;a[:,-2:]=0;C[y0:y0+lato,x0:x0+lato]=c;AA[y0:y0+lato,x0:x0+lato]=a;NN[y0:y0+lato,x0:x0+lato]=n
    for k,c in enumerate(scelti):x=s.scatta([c],s.base[c],s.cima[c],lato,ctx);posa(k,x);info.append((c,x[3],x[4],x[5],s.lun[c]))
    # e quattro rami interi, per gli alberi a mezza distanza
    fig={p:np.where(s.padre==p)[0] for p in s.pri};tot={p:nT[fig[p]].sum() for p in s.pri};P4=sorted(s.pri,key=lambda p:-tot[p]);P4=[P4[int(len(P4)*f)] for f in (.04,.16,.34,.58)];inf4=[]
    for k,p in enumerate(P4):x=s.scatta(fig[p],s.base[p],s.cima[p],lato,ctx);posa(12+k,x);inf4.append((p,x[3],x[4],x[5],s.lun[p]))
    f=C*255;l=f.mean(2,keepdims=True);f=(l+(f-l)*sat)*np.array(g);im=np.dstack([np.clip(f,0,255)[...,::-1],AA*255]).astype(np.uint8)
    cv2.imwrite(A+'fr_'+nome+'_d.webp',im,[cv2.IMWRITE_WEBP_QUALITY,88]);cv2.imwrite(A+'fr_'+nome+'_n.webp',np.clip(NN*127.5+127.5,0,255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,86])
    fm='f_'+nome;S=T_(scala);m0=Mesh(nome+'_0');m1=Mesh(nome+'_1')
    def carta(m,k,h,R,b,sc,prof,giro=0.,stretta=1.,pezzi=2):
        """riquadro k dell'atlante, con la base in b, piegato secondo il profilo del ramo"""
        X,Y,Z=R;cg,sg=math.cos(giro),math.sin(giro);X2=X*cg+Z*sg;Z2=Z*cg-X*sg;u0,v0=(k%G)/G,(k//G)/G;P=[];Nn=[];U=[];I=[]
        for j in range(pezzi+1):
            t=j/pezzi;y=(t*2-.015)*h*sc;zz=np.interp(y,prof[0],prof[1]) if prof is not None else 0.
            for q in(-1,1):P.append(b+Y*y+X2*q*h*sc*stretta+Z*zz);Nn.append(Z2);U.append((u0+(q+1)/2/G,v0+(1-t)/G))
        for j in range(pezzi):a=j*2;I+=[a,a+1,a+3,a,a+3,a+2]
        m.raw(fm,(np.array(P))*scala,Nn,U,I)
    ord_=np.argsort(-nT);n=0
    for c in ord_:
        if nT[c]<8 or n>=max_carte:break
        IF,_=s.ramo([c]);V=s.F[0][np.unique(IF)];
        if len(V)<12:continue
        R=s.cornice(V,s.base[c],s.cima[c]);q=(V-s.base[c])@R.T;L=np.percentile(q[:,1],99);w=np.percentile(np.abs(q[:,0]),97);k=int(np.argmin([abs(math.log(max(L,.05)/i[2]))+abs(math.log(max(w,.05)/i[3]))*.6 for i in info]));sc=max(L/info[k][2],w/info[k][3]*.85)*gonfia;sc=min(sc,L/info[k][2]*1.5);ys=np.linspace(0,L,5);pr=(ys,np.array([0]+[np.median(q[np.abs(q[:,1]-y)<L*.2,2]) if (np.abs(q[:,1]-y)<L*.2).any() else 0. for y in ys[1:]]))
        carta(m0,k,info[k][1],R,s.base[c],sc,pr,r.uniform(-.25,.25));n+=1
        if r.random()<doppie:carta(m0,int(r.integers(len(info))) if r.random()<.3 else k,info[k][1],R,s.base[c],sc*.92,pr,math.pi/2+r.uniform(-.35,.35),.72,1)
    for p in s.pri:
        IF,_=s.ramo(fig[p]);
        if len(IF)<30:continue
        V=s.F[0][np.unique(IF)];R=s.cornice(V,s.base[p],s.cima[p]);q=(V-s.base[p])@R.T;L=np.percentile(q[:,1],99);w=np.percentile(np.abs(q[:,0]),97);L=max(L,.05);w=max(w,.03);k=int(np.argmin([abs(math.log(L/i[2]))+abs(math.log(w/i[3]))*.6 for i in inf4]));sc=max(L/inf4[k][2],w/inf4[k][3]*.9)*lod1_gonfia;sc=min(sc,L/inf4[k][2]*1.6);ys=np.linspace(0,L,5);pr=(ys,np.array([0]+[np.median(q[np.abs(q[:,1]-y)<L*.2,2]) if (np.abs(q[:,1]-y)<L*.2).any() else 0. for y in ys[1:]]))
        carta(m1,12+k,inf4[k][1],R,s.base[p],sc,pr,0.,1.,3);carta(m1,12+k,inf4[k][1],R,s.base[p],sc,pr,math.pi/2,.62,2)
    # legno: tronco, rami principali, rami secchi
    cm=tronco_tex or ('c_'+nome)
    for m,t in((m0,tri_tronco[0]),(m1,tri_tronco[1])):P,N,U,I=snellisci(*s.T,t);P=P.copy();P[P[:,1]<.15,1]-=.35;m.raw(cm,P*scala,N,U,I)
    IR=s.R[3].reshape(-1,3);k=s.lun[s.lr[IR[:,0]]]>.55;P,N,U,I=snellisci(s.R[0],s.R[1],s.R[2],IR[k],3600,.02);m0.raw('r_'+nome,P*scala,N,U,I)
    if s.S is not None:P,N,U,I=snellisci(*s.S,1500,.02);m0.raw('r_'+nome if secchi==rami else 'c_secchi',P*scala,N,U,I)
    write(M+nome+'.glb',[m0,m1]);print(nome,'triangoli',m0.tris(),m1.tris(),'carte',n,'alto',round(s.alto*scala,1),{k:sum(len(a[3])//3 for a in v) for k,v in m0.p.items()},flush=True);return s
def T_(s):return s
if __name__=='__main__':
    L=sys.argv[1:] or ['pino1','pino2','pino3'];prendi(['fir_tree_01','pine_tree_01','fir_sapling_medium'])
    if 'pino1' in L:
        costruisci('pino1','fir_tree_01','fir_tree_01_a_LOD0','fir_tree_01_trunk_a','fir_tree_01_bark','fir_tree_01_twig','fir_tree_01_dead_branches',1.10,g=(1.0,1.02,.92));salva_tex('c_pino1','fir_tree_01','fir_tree_01_trunk_a',2048,.85);salva_tex('r_pino1','fir_tree_01','fir_tree_01_bark',1024,.85)
    if 'pino2' in L:
        costruisci('pino2','pine_tree_01','pine_tree_01_c_LOD0','pine_tree_01_trunk_c','pine_tree_01_bark','pine_tree_01_twig','pine_tree_01_dead_branches',.95,sat=1.15,g=(.84,1.06,.72));salva_tex('c_pino2','pine_tree_01','pine_tree_01_trunk_c' if glob.glob(cartella('pine_tree_01')+'textures/pine_tree_01_trunk_c*') else 'pine_tree_01_trunk_a',2048,.85);salva_tex('r_pino2','pine_tree_01','pine_tree_01_bark',1024,.85)
    if 'pino3' in L:
        costruisci('pino3','fir_sapling_medium','fir_sapling_medium_a_LOD0','fir_sapling_medium_branches','fir_sapling_medium_branches','fir_sapling_medium_twigs','fir_sapling_medium_branches_dead',1.25)
