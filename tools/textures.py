"""Prepara tutte le texture del gioco (sorgenti: Quaternius, LETE, ez-tree)."""
import cv2,numpy as np,os,glob
K='/home/claude/j-ponzo/gltf-medieval-village-megakit/glTF/';L='/home/claude/lete/assets/tex/';Z='/home/claude/tools/npm/node_modules/@dgreenheck/ez-tree/src/lib/assets/';O='/home/claude/marea-arcana/assets/tex/'
rd=lambda f:cv2.imread(f,cv2.IMREAD_UNCHANGED)
def sv(n,im,q=88):
    if q>100:cv2.imwrite(O+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,101])
    else:cv2.imwrite(O+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,q])
rs=lambda im,s:cv2.resize(im,(s,s) if isinstance(s,int) else s,interpolation=cv2.INTER_AREA)
def hsv(im,h=0,s=1,v=1):
    a=im[...,3:] if im.shape[2]==4 else None;x=cv2.cvtColor(im[...,:3],cv2.COLOR_BGR2HSV).astype(np.float32);x[...,0]=(x[...,0]+h/2)%180;x[...,1]=np.clip(x[...,1]*s,0,255);x[...,2]=np.clip(x[...,2]*v,0,255);r=cv2.cvtColor(x.astype(np.uint8),cv2.COLOR_HSV2BGR);return np.dstack([r,a]) if a is not None else r
def paint(im,k=4,mix=.75):
    p=cv2.xphoto.oilPainting(im[...,:3],k,1);p=cv2.edgePreservingFilter(p,flags=1,sigma_s=18,sigma_r=.25);return cv2.addWeighted(p,mix,im[...,:3],1-mix,0)
# --- kit medievale
for n,s in [('Brick',1024),('Plaster',1024),('RedBrick',1024),('RockTrim',1024),('RoundTiles',1024),('UnevenBrick',1024),('WoodTrim',1024),('MetalOrnaments',512)]:
    d=rs(rd(K+f'T_{n}_BaseColor.png')[...,:3],s);sv(n+'_d',d,90)
    f=K+f'T_{n}_Normal.png'
    if os.path.exists(f):sv(n+'_n',rs(rd(f)[...,:3],s),93)
    f=K+(f'T_{n}_ORM.png' if n in('Plaster','RockTrim') else f'T_{n}_Roughness.png')
    if os.path.exists(f):sv(n+'_r',rs(rd(f)[...,1],512),88)
sv('RoundTilesBlu_d',hsv(rs(rd(K+'T_RoundTiles_BaseColor.png')[...,:3],1024),205,.62,.72),90)
w=rd(K+'T_WoodTrim_BaseColor.png')[...,:3];wn=rd(K+'T_WoodTrim_Normal.png')[...,:3];wr=rd(K+'T_WoodTrim_Roughness.png')[...,1]
for n,a,b in [('legnoC',10,620),('legnoS',650,1250)]: # fasce di tavole, ripetibili
    sv(n+'_d',cv2.resize(w[a:b],(1024,512),interpolation=cv2.INTER_AREA),90);sv(n+'_n',cv2.resize(wn[a:b],(1024,512),interpolation=cv2.INTER_AREA),93)
v=rd(K+'T_VineLeaf_png.png');sv('foglia_edera',np.dstack([np.full(v.shape[:2],70,np.uint8),np.full(v.shape[:2],150,np.uint8),np.full(v.shape[:2],82,np.uint8),v[...,3] if v[...,3].min()<255 else v[...,0]]),92)
# --- terreno: albedo + altezza (alfa), normale xy + ruvidita'
lay=[];nor=[];S=1024
def layer(d,n,h=0,s=1,v=1,k=4,mix=.8,rough=.9,tint=None):
    d=rs(d[...,:3],S);d=hsv(paint(d,k,mix),h,s,v)
    if tint is not None:d=np.clip(d.astype(np.float32)*np.array(tint[::-1]),0,255).astype(np.uint8)
    n=rs(n[...,:3],S);n=cv2.GaussianBlur(n,(0,0),1.2)
    g=cv2.cvtColor(d,cv2.COLOR_BGR2GRAY).astype(np.float32);g=cv2.GaussianBlur(g,(0,0),1.5);lo,hi=np.percentile(g,[2,98]);g=np.clip((g-lo)/(hi-lo+1e-3),0,1)*255
    lay.append(np.dstack([d,g.astype(np.uint8)]));r=np.clip(rough*255-(g-128)*.12,0,255).astype(np.uint8);nor.append(np.dstack([r,n[...,1],n[...,2]]))
t=lambda i,x:rd(L+f'ter{i}_{x}.webp')
layer(t(0,'d'),t(0,'n'),4,1.35,1.28,rough=.93)                              #0 sabbia
layer(t(1,'d'),t(1,'n'),8,.95,.95,rough=.95)                              #1 sottobosco
layer(t(2,'d'),t(2,'n'),2,1.1,1.25,rough=.95)                             #2 sentiero
layer(t(3,'d'),t(3,'n'),0,.8,1.0,rough=.9)                                #3 ghiaia
layer(t(4,'d'),t(4,'n'),6,1.12,1.12,5,.85,rough=.95)                       #4 prato
layer(t(5,'d'),t(5,'n'),0,1,1.25,5,.85,rough=.85,tint=(1.0,.98,.95))       #5 roccia
sn=t(0,'d')[...,:3].astype(np.float32).mean(2);sn=(sn-sn.mean())*.7+232;layer(np.dstack([np.clip(sn+10,0,255),np.clip(sn+3,0,255),np.clip(sn-4,0,255)]).astype(np.uint8),t(0,'n'),rough=.6) #6 neve
layer(rs(rd(K+'T_UnevenBrick_BaseColor.png'),1024),rs(rd(K+'T_UnevenBrick_Normal.png'),1024),0,.8,1.0,2,.3,rough=.8) #7 acciottolato
layer(t(7,'d'),t(7,'n'),10,1.2,.62,rough=.45)                              #8 fango
cv2.imwrite(O+'terreno_d.png',np.vstack(lay));cv2.imwrite(O+'terreno_n.png',np.vstack(nor))
# --- LETE: riuso diretto
for n in ['fire','smoke','explosion','rune','scorch','stained_glass_d','fern_02_d','needles_d']:sv(n,rd(L+n+'.webp'),92)
for n in ['rock_moss_set_01','rock_moss_set_02','coastal_cliff_01','namaqualand_cliff_01','namaqualand_cliff_02','coast_land_rocks_04','montaigle_ruins_01','montaigle_ruins_02','montaigle_ruins_03','portal','statue','stone_tiles','dead_tree','tree_trunk','pine_bark']:
    f=L+n+'_d.webp'
    if not os.path.exists(f):print('manca',n);continue
    d=rd(f)[...,:3];sv(n+'_d',hsv(paint(d,3,.6),0,1.05,1.3),88)
    nn=rd(L+n+'_n.webp')[...,:3].copy();r=nn[...,0].copy();x=nn[...,2].astype(np.float32)/127.5-1;y=nn[...,1].astype(np.float32)/127.5-1;nn[...,0]=np.clip(np.sqrt(np.clip(1-x*x-y*y,0,1))*127.5+127.5,0,255);sv(n+'_n',nn,92)
# --- alberi ez-tree
print(sorted(glob.glob(Z+'*/*')))
