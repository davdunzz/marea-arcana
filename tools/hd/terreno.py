"""I sedici suoli del mondo a 2048 pixel: colore + altezza, normale + ruvidita' + ombra. Scansioni Poly Haven e ambientCG (CC0)."""
import sys,os,glob,numpy as np,cv2
sys.path.insert(0,os.path.dirname(__file__));from scarica import cartella,prendi
A='/home/claude/marea-arcana/assets/tex/';L=2048;G=4
# nome, saturazione, guadagno rgb, forza della normale
STRATI=[('dense_sand',.90,(1.12,1.10,1.06),.8),('forest_leaves_02',.85,(.92,.95,.90),1.),('rocky_trail',.80,(.86,.84,.82),1.),('rocks_ground_08',.75,(.82,.83,.84),1.),
 ('Grass004',.80,(.92,.86,.74),1.),('rock_face_03',.45,(.86,.88,.92),1.2),('snow_02',.50,(1.12,1.14,1.18),.9),('cobblestone_05',.80,(.98,.96,.95),1.1),
 ('brown_mud_02',.75,(.80,.78,.76),1.),('forrest_ground_01',.82,(.80,.80,.76),1.),('marble_cliff_05',.75,(.74,.76,.78),1.2),('ganges_river_pebbles',.85,(.86,.86,.86),1.),
 ('cobblestone_floor_04',.80,(.88,.87,.84),1.),('farm_soil',.80,(.72,.70,.68),1.),('dark_rock',.60,(1.35,1.32,1.34),1.2),('withered_grass',.85,(.80,.80,.76),1.)]
def mappa(n,*chi):
    fs=[f for f in glob.glob(cartella(n)+'**/*.jpg',recursive=True)]
    for c in chi:
        for f in fs:
            if c in os.path.basename(f):return cv2.imread(f,cv2.IMREAD_UNCHANGED)
    return None
def quad(im,s=L):return im if im.shape[0]==s and im.shape[1]==s else cv2.resize(im,(s,s),interpolation=cv2.INTER_AREA if im.shape[0]>s else cv2.INTER_CUBIC)
def gr(im):return im if im.ndim==2 else im[...,0]
def leggi(n):
    """-> colore bgr, normale bgr (gl), ruvido, ombra, altezza"""
    c=quad(mappa(n,'_diff_','_diffuse_','_Color','_col_','_coll1_','_col1_','_albedo_','_col_'));nn=quad(mappa(n,'_nor_gl_','_NormalGL'));arm=mappa(n,'_arm_')
    if arm is not None:arm=quad(arm);ao,ro=arm[...,2],arm[...,1]
    else:ro=quad(gr(mappa(n,'_rough_','_Roughness')));q=mappa(n,'_ao_','_AmbientOcclusion');ao=quad(gr(q)) if q is not None else np.full((L,L),255,np.uint8)
    d=mappa(n,'_disp_','_Displacement');d=quad(gr(d)) if d is not None else cv2.cvtColor(c,cv2.COLOR_BGR2GRAY)
    if d.dtype!=np.uint8:d=(d/257).astype(np.uint8)
    return c,nn,ro,ao,d
def tingi(c,sat,g):
    f=c.astype(np.float32);l=(f@np.array((.11,.59,.30),np.float32))[...,None];f=(l+(f-l)*sat)*np.array(g[::-1],np.float32);return np.clip(f,0,255).astype(np.uint8)
def distendi(d):a,b=np.percentile(d,(1,99));return np.clip((d.astype(np.float32)-a)/max(b-a,1)*255,0,255).astype(np.uint8)
def rinforza(nn,k):
    f=nn.astype(np.float32)/127.5-1;f[...,1:]*=k;f/=np.maximum(np.linalg.norm(f,axis=2,keepdims=True),1e-6);return np.clip(f*127.5+127.5,0,255).astype(np.uint8)
if __name__=='__main__':
    prendi([s[0] for s in STRATI]);D=np.zeros((G*L,G*L,4),np.uint8);N=np.zeros((G*L,G*L,4),np.uint8)
    for i,(n,sat,g,k) in enumerate(STRATI):
        c,nn,ro,ao,d=leggi(n);y,x=(i//G)*L,(i%G)*L;D[y:y+L,x:x+L,:3]=tingi(c,sat,g);D[y:y+L,x:x+L,3]=np.maximum(distendi(d),1);nn=rinforza(nn,k)
        # rosso e verde: normale; blu: ruvidita'; alfa: ombra
        N[y:y+L,x:x+L,2]=nn[...,2];N[y:y+L,x:x+L,1]=nn[...,1];N[y:y+L,x:x+L,0]=ro;N[y:y+L,x:x+L,3]=np.maximum(ao,1);print(i,n,D[y:y+L,x:x+L,:3].reshape(-1,3).mean(0)[::-1].round(),flush=True)
    for n,im in (('terreno_d',D),('terreno_n',N)):
        cv2.imwrite(A+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,88]);print(n,os.path.getsize(A+n+'.webp')/1e6)
