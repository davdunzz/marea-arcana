"""Oggetti scansionati (Poly Haven, CC0) dentro due array di texture: arrediA (paese, porto, navi) e arrediB (case e castello).
vero('modello') restituisce un Muratore pronto da comporre con gli altri pezzi.   python3 veri.py scrive gli atlanti."""
import sys,os,glob,json,numpy as np,cv2
_q=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[_q,os.path.dirname(_q)]
from kit import load,Mesh,T
from muratore import Muratore,TI
from scarica import cartella,prendi
from alberi_veri import snellisci
R='/home/claude/marea-arcana/';L=2048
# modello: lato della tessera (per ogni materiale, o uno per tutti)
A={'dutch_ship_large_01_hull':2048,'dutch_ship_large_01_rigging':2048,'ship_pinnace_hull':2048,'ship_pinnace_rigging':1024,'ship_pinnace_deck':1024,'ship_pinnace_details':1024,'ship_pinnace_aft':1024,'ship_pinnace_interior':1024,'cannon_01':1024,'gothic_statue':2048,
 'wine_barrel_01':1024,'wooden_barrels_01_barrel01':1024,'wooden_barrels_01_barrel02':1024,'wooden_barrels_01_pieces':1024,'wooden_crate_01':1024,'wooden_crate_02':1024,'treasure_chest':1024,'wooden_bucket_01':1024,'wooden_bucket_02':1024,'wicker_basket_01':1024,'wicker_basket_02':1024,
 'planter_box_01':1024,'planter_pot_clay':512,'wooden_lantern_01':1024,'Lantern_01':1024,'stone_fire_pit':1024,'painted_wooden_bench':1024,'wooden_ladder_02':1024,'kite_shield_a':1024,'kite_shield_b':1024,'kite_shield':1024,'horse_statue_01':1024,'marble_bust_01':1024,'concrete_cat_statue':512,'lion_head':1024,
 'wooden_axe':512,'hatchet':512,'wooden_hammer_01':512,'cross_pein_hammer':512,'picke_dirty_01':512,'rusted_spade_01':512,'wooden_broom':512,'spinning_wheel_01':1024,'jug_01':512,'ceramic_pot':1024,'ceramic_vase_01':512,'ceramic_vase_02':512,'ceramic_vase_04':512,'antique_ceramic_vase_01':1024,
 'brass_pot_01':512,'brass_pot_02':512,'brass_pan_01':512,'food_apple_01':512,'food_pears_asian_01':512,'food_pomegranate_01':512,'lemon':512,'sweet_potato':512,'yellow_onion':512,'croissant':512,'wooden_bowl_01':512,'wooden_bowl_02':512,'wooden_cutting_board':512,'wooden_spoon':512,'carved_wooden_plate':512,
 'antique_estoc':1024,'ornate_medieval_dagger':512,'ornate_medieval_mace':512,'ornate_war_hammer':512,'lambis_shell':512,'seadogs_compass':512,'gallinera_chair':1024,'wooden_stool_01':1024,'wooden_stool_02':512,'vintage_oil_lamp':512,'wooden_candlestick':512,'large_castle_door':2048,'large_iron_gate':1024}
B={'GothicBed_01':2048,'GothicCabinet_01':2048,'GothicCommode_01':1024,'drawer_cabinet':1024,'WoodenTable_01':1024,'WoodenTable_02':512,'WoodenTable_03':1024,'wooden_table_02':1024,'round_wooden_table_01':1024,'round_wooden_table_02':1024,'gothic_coffee_table':1024,'WoodenChair_01':1024,'GreenChair_01':1024,'ArmChair_01':1024,'Sofa_01':1024,
 'ClassicConsole_01':1024,'bar_chair_round_01':1024,'wooden_bookshelf_worn':1024,'Shelf_01':1024,'vintage_cabinet_01':1024,'painted_wooden_cabinet':1024,'painted_wooden_cabinet_02':1024,'painted_wooden_shelves':512,'old_bed_frame':1024,'Rockingchair_01':1024,'vintage_wooden_drawer_01':1024,'Chandelier_03':1024,'lantern_chandelier_01':1024,
 'brass_candleholders':1024,'fancy_picture_frame_01':1024,'fancy_picture_frame_02':1024,'ornate_mirror_01':1024,'vintage_grandfather_clock_01':1024,'mantel_clock_01':1024,'chemistry_set':1024,'vintage_microscope':1024,'magnifying_glass_01':512,'book_encyclopedia_set_01':1024,'chess_set':1024,'brass_vase_01':512,'brass_vase_02':512,'brass_vase_03':512,'brass_vase_04':512,
 'brass_goblets':512,'tea_set_01':1024,'wine_bottles_01':512,'scandinavian_masonry_heater':1024,'standing_chalkboard_01':1024,'throw_pillows_01':512,'bull_head':1024,'binder_notebook':512}
MODELLI={}
_j={}
def gltf(n):
    if n not in _j:f=glob.glob(cartella(n)+'*.gltf')[0];_j[n]=(f,json.load(open(f)))
    return _j[n]
def mappe(n):
    """materiale -> file di colore, normale e arm"""
    f,j=gltf(n);d=os.path.dirname(f)+'/';im=lambda t:None if t is None else d+j['images'][j['textures'][t['index']]['source']]['uri'].replace('%20',' ');o={}
    for m in j['materials']:p=m.get('pbrMetallicRoughness',{});o[m['name']]=(im(p.get('baseColorTexture')),im(m.get('normalTexture')),im(p.get('metallicRoughnessTexture')),m.get('alphaMode'),p.get('baseColorFactor',[1,1,1,1]),p.get('metallicFactor',1),p.get('roughnessFactor',1))
    return o
SALTA=('glass','sails','vetro','flame','liquid','picture','canvas','face')          # materiali che nel gioco hanno il loro
def lato(tab,mod,mat):return tab.get(mat) or tab.get(mod)
def elenco():
    """[(tabella, modello, materiale, lato)] per tutti i materiali da mettere negli atlanti"""
    o=[];nomi=json.load(open(_q+'/veri_modelli.json')) if False else None
    for sig,tab in(('A',A),('B',B)):
        visti=set();mod=sorted({m for m in list(tab)+['dutch_ship_large_01','ship_pinnace','wooden_barrels_01'] if _ha(m)}) if sig=='A' else sorted(tab)
        for m in mod:
            for mt in mappe(m):
                if any(k in mt.lower() for k in SALTA) or (m,mt) in visti:continue
                l=lato(tab,m,mt)
                if l:visti.add((m,mt));o.append((sig,m,mt,l))
    return o
def _ha(m):
    try:return bool(glob.glob(cartella(m)+'*.gltf'))
    except Exception:return False
def pacco():
    """posto di ogni materiale: {(modello, materiale): (tabella, strato, x, y, lato)}"""
    f=_q+'/veri_posti.json'
    if os.path.exists(f):
        P={tuple(k.split('|')):v for k,v in json.load(open(f)).items()};nuovi=[e for e in elenco() if (e[1],e[2]) not in P]
        for sig,m,mt,s in sorted(nuovi,key=lambda e:-e[3]):         # i nuovi vanno nei posti rimasti liberi: gli altri non si muovono
            n=max(v[1] for v in P.values() if v[0]==sig)+1;M=np.zeros((n,L//256,L//256),bool)
            for a,st,x,y,l in [v for v in P.values() if v[0]==sig]:M[st,y//256:(y+l)//256,x//256:(x+l)//256]=True
            z=max(s//256,1);k=next((a,x*256,y*256) for a in range(n) for y in range(0,L//256,z) for x in range(0,L//256,z) if not M[a,y:y+z,x:x+z].any());P[m,mt]=(sig,*k,s);print('nuovo',m,mt,P[m,mt])
        if nuovi:json.dump({'|'.join(k):v for k,v in P.items()},open(f,'w'))
        return P
    P={}
    for sig in'AB':
        l=sorted([e for e in elenco() if e[0]==sig],key=lambda e:-e[3]);st=0;lib=[]          # liberi: (strato,x,y,lato)
        for _,m,mt,s in l:
            lib.sort(key=lambda q:(q[3],q[0]));k=next((q for q in lib if q[3]>=s),None)
            if k is None:k=(st,0,0,L);st+=1
            else:lib.remove(k)
            a,x,y,w=k
            while w>s:w//=2;lib+=[(a,x+w,y,w),(a,x,y+w,w),(a,x+w,y+w,w)]
            P[m,mt]=(sig,a,x,y,s)
        print(sig,'strati',st)
    json.dump({'|'.join(k):v for k,v in P.items()},open(f,'w'));return P
POSTI=None
def posti():
    global POSTI
    if POSTI is None:POSTI=pacco()
    return POSTI
_red={}
def vero(n,tri=4000,nodi=None,escludi=(),ti='',ca=.5,base=True,err=.03,M=None,altri=None,scala=1.,scuro=1.,pota=False,pulito=1.,secco=1.):
    """un oggetto scansionato, coi piedi a y=0 e centrato. nodi: solo quelli che contengono una di queste parole"""
    k=(n,tri,tuple(nodi or ()),tuple(escludi),base,err,pota)
    if k not in _red:
        q=[p for p in load(gltf(n)[0]) if (not nodi or any(w in p[0] for w in nodi)) and not any(w in p[0] for w in escludi)];tot=sum(len(p[5])//3 for p in q);PP=np.concatenate([p[2] for p in q]);o=np.array([(PP[:,0].min()+PP[:,0].max())/2,PP[:,1].min(),(PP[:,2].min()+PP[:,2].max())/2]) if base else np.zeros(3);l=[]
        for nn,mt,P,N,U,I,c in q:
            t=len(I)//3;w=max(12,int(tri*t/tot))
            if w<t:P,N,U,I=snellisci(P,N,U,I,w,err,False,pota)
            l.append((nn,mt,P-o,N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9),U,I))
        _red[k]=l
    m=Muratore(n);ps=posti()
    for nn,mt,P,N,U,I in _red[k]:
        p=ps.get((n,mt))
        if p is None:
            if altri and mt in altri or altri and '*' in altri:nm=(altri.get(mt) or altri['*']);m.raw(nm,P*scala,N,U,I,M);m.colors.setdefault(nm,[1,1,1,1])
            continue
        sig,a,x,y,s=p;u=U-np.floor((U.min(0)+U.max(0))/2);u=np.clip(u,.002,.998);u=(u*s+(x,y))/L;m.raw('arredi'+sig,P*scala,N,u,I,M,np.tile([scuro,pulito,secco,ca],(len(P),1)),None,(a,TI[ti]))
    return m
TINGI={'Sofa_01':(.235,.040,.034),'ArmChair_01':(.055,.105,.070)}         # le stoffe chiare delle poltrone si tingono: velluto rosso cupo e verde bosco
def _tingi(d,c):
    f=(d[...,::-1]/255.)**2.2;l=f.mean(-1);sa=(f.max(-1)-f.min(-1))/np.maximum(f.max(-1),1e-3);k=(np.clip((l-.10)/.12,0,1)*np.clip((.45-sa)/.15,0,1))[...,None];g=cv2.GaussianBlur(np.random.default_rng(1).normal(0,1,l.shape).astype(np.float32),(0,0),.8)*.10+1;return (np.clip(f*(1-k)+np.array(c)*(l/.42*g)[...,None]*k,0,1)**(1/2.2)*255+.5).astype(np.uint8)[...,::-1]
def _im(f,s,fl=cv2.IMREAD_COLOR):
    im=cv2.imread(f,fl);return im if im.shape[0]==s else cv2.resize(im,(s,s),interpolation=cv2.INTER_AREA)
if __name__=='__main__':
    f=_q+'/veri_posti.json'
    if os.path.exists(f) and '--tutto' in sys.argv:os.remove(f)
    P=posti()
    for sig,col in(('A',6),('B',5)):
        n=max(v[1] for v in P.values() if v[0]==sig)+1;rg=-(-n//col);D=np.zeros((rg*L,col*L,4),np.uint8);N=np.zeros((rg*L,col*L,4),np.uint8);N[...,1:3]=128;N[...,3]=255;D[...,3]=1
        if [q for q in sys.argv[1:] if q in 'AB'] and sig not in sys.argv[1:]:continue
        for (m,mt),(s_,a,x,y,s) in P.items():
            if s_!=sig:continue
            fd,fn,fa,al,bc,mf,rf=mappe(m)[mt];Y,X=(a//col)*L+y,(a%col)*L+x;d=_im(fd,s) if fd else np.full((s,s,3),[int(255*v**(1/2.2)) for v in bc[2::-1]],np.uint8);arm=_im(fa,s) if fa else np.dstack([np.full((s,s),int(255*mf),np.uint8),np.full((s,s),int(255*rf),np.uint8),np.full((s,s),255,np.uint8)]);nn=_im(fn,s) if fn else np.full((s,s,3),(255,128,128),np.uint8)
            if m in TINGI:d=_tingi(d,TINGI[m])
            D[Y:Y+s,X:X+s,:3]=d;D[Y:Y+s,X:X+s,3]=np.maximum(arm[...,0],1);N[Y:Y+s,X:X+s,2]=nn[...,2];N[Y:Y+s,X:X+s,1]=nn[...,1];N[Y:Y+s,X:X+s,0]=arm[...,1];N[Y:Y+s,X:X+s,3]=np.maximum(arm[...,2],1)
        for k,im in(('d',D),('n',N)):g=f'{R}assets/hd/arredi{sig}_{k}.webp';cv2.imwrite(g,im,[cv2.IMWRITE_WEBP_QUALITY,84 if k=='d' else 80]);print(sig,k,im.shape,round(os.path.getsize(g)/1e6,1),'MB',flush=True)
