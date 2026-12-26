"""Rocce, scogliere, tronchi e ceppi scansionati: pochi triangoli, e il dettaglio di quelli tolti cotto nella normale."""
import sys,os,glob,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import load,Mesh,write,T;from scarica import cartella,prendi;from raster import *;from alberi_veri import snellisci
A='/home/claude/marea-arcana/assets/hd/';O='/home/claude/marea-arcana/assets/models/natura/'
def prendi_modello(n,nodo=None):
    D=[x for x in load(glob.glob(cartella(n)+'*.gltf')[0]) if nodo is None or x[0]==nodo];x=D[0];return x[1],(x[2],x[3],x[4],x[5].astype(np.int64))
def mappe(n,m):
    f=lambda *k:next((x for x in sorted(glob.glob(cartella(n)+'textures/'+m+'_*')) if any(q in x for q in k)),None)
    if f('_diff')is None:m=[os.path.basename(x).split('_diff')[0] for x in glob.glob(cartella(n)+'textures/*_diff*')][0]
    c,nn=[cv2.imread(f(k))[...,::-1].copy() for k in ('_diff','_nor_gl_')];a=f('_arm_')
    if a:arm=cv2.imread(a)[...,::-1].copy()
    else:r=cv2.imread(f('_rough_'),0);arm=np.dstack([np.full_like(r,255),r,np.zeros_like(r)])
    return c,nn,arm
def salva3(nome,c,n,o,L,q=88):
    for s,im in (('d',c),('n',n),('o',o)):
        if im is None:continue
        if im.shape[0]!=L:im=cv2.resize(im,(L,L),interpolation=cv2.INTER_AREA)
        cv2.imwrite(A+f'{nome}_{s}.webp',im[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,q])
def tinta(c,sat,g):f=c.astype(np.float32);l=f.mean(2,keepdims=True);return np.clip((l+(f-l)*sat)*np.array(g),0,255).astype(np.uint8)
def roccia(out,n,nodo,mat,tri,L=2048,lato=None,sat=.8,g=(1,1,1),posa=None,taglia=None,scala=1.,err=.02,nodi=('_0','_1')):
    """out: file. lato: la misura massima diventa questa (None: com'e')"""
    m,hi=prendi_modello(n,nodo);P,N,U,I=hi;I=I.reshape(-1,3)
    if taglia is not None:k=taglia(P[I].mean(1));I=I[k];u,inv=np.unique(I,return_inverse=True);P,N,U,I=P[u],N[u],U[u],inv.reshape(-1,3)
    hi=(P,N,U,I);c,nn,arm=mappe(n,m);M=Mesh;ms=[];lo=snellisci(P,N,U,I,tri[0],err);nb,G=cuoci(hi,lo,nn,L);salva3(mat,tinta(c,sat,g),nb,arm,L)
    b0,b1=P.min(0),P.max(0);s=scala if lato is None else lato/max((b1-b0)[[0,2]]);R=T(s=s)@T(-(b0[0]+b1[0])/2,-b0[1],-(b0[2]+b1[2])/2);R=posa@R if posa is not None else R
    for i,t in enumerate(tri):
        q=lo if i==0 else snellisci(*lo,t,.25);x=M(out+nodi[i]);x.raw(mat,*q,R,None,G if i==0 else tangenti(q[0],q[1],q[2],q[3]));ms.append(x)
    write(O+out+'.glb',ms);V=np.concatenate([a[0] for l in ms[0].p.values() for a in l]);print(out,[m.tris() for m in ms],(V.max(0)-V.min(0)).round(2),flush=True)
if __name__=='__main__':
    L=sys.argv[1:];si=lambda k:not L or k in L
    gr=(.90,.93,.98)
    if si('rocce'):
        for k,(n,nodo,mt) in {'rocciaA':('rock_moss_set_01','rock_moss_set_01_rock01','rocciaA'),'rocciaB':('rock_moss_set_02','rock_moss_set_02_rock13','rocciaB'),'rocciaC':('rock_moss_set_01','rock_moss_set_01_rock05','rocciaC'),'rocciaD':('namaqualand_boulder_04',None,'rocciaD'),'rocciaE':('rock_moss_set_02','rock_moss_set_02_rock10','rocciaE')}.items():roccia(k,n,nodo,mt,(3000,300),1024 if 'set' in n else 1024,1.0,.62 if k!='rocciaD' else .30,gr)
    if si('scoglie'):
        m,h=prendi_modello('coastal_cliff_02');x=h[0][:,0];x0=(x.min()+x.max())/2
        roccia('scogliaA','coastal_cliff_02',None,'scogliaA',(15000,1300),2048,None,.70,(.92,.95,1.0),taglia=lambda c:np.abs(c[:,0]-x0)<11.2)
        roccia('scogliaB','namaqualand_cliff_01',None,'scogliaB',(9000,900),2048,None,.45,(.86,.89,.94));roccia('scogliaC','namaqualand_cliff_02',None,'scogliaC',(14000,1200),2048,None,.45,(.84,.87,.92))
        roccia('lastra','coast_land_rocks_04',None,'lastra',(9000,900),2048,None,.6,(.9,.92,.96))
    if si('legni'):roccia('tronco','dead_tree_trunk_02',None,'tronco',(3200,300),1024,None,.8,(.9,.9,.9));roccia('ceppo','tree_stump_01',None,'ceppo',(2600,300),1024,1.35,.85,(.92,.92,.92));roccia('radici','root_cluster_01',None,'radici',(5000,500),1024,None,.8,(.9,.9,.9))
