"""Arredi e oggetti: Quaternius (CC0) riscalati in metri + pezzi originali."""
from kit import *
import random
G='/home/claude/trebeljahr/quaternius-showcase/public/glb/';O='/home/claude/marea-arcana/assets/models/oggetti/'
LL='/home/claude/lete/assets/models/props.glb'
# nome: (file, altezza o dimensione in metri, asse 'h' altezza / 'm' massima, collisione)
S={'sacco':('medieval_village_pack/Bag',.75,'m',1),'sacchi':('medieval_village_pack/Bags',1.3,'m',1),'panca':('medieval_village_pack/Bench_1',1.9,'m',1),'panca2':('medieval_village_pack/Bench_2',1.9,'m',1),'falo':('medieval_village_pack/Bonfire',1.5,'m',0),'fieno':('medieval_village_pack/Hay',1.2,'h',1),
'banco1':('medieval_village_pack/MarketStand_1',2.7,'h',2),'banco2':('medieval_village_pack/MarketStand_2',2.7,'h',2),'pacco':('medieval_village_pack/Package_1',.8,'m',1),'pacco2':('medieval_village_pack/Package_2',.8,'m',1),'gazebo':('medieval_village_pack/Gazebo',4.2,'h',0),'pozzo':('medieval_village_pack/Well',3.2,'h',2),'calderone':('medieval_village_pack/Cauldron',1.0,'h',1),'carretto':('medieval_village_pack/Cart',2.6,'h',2),
'barile':('modular_dungeon_1/Barrel2',1.05,'h',1),'cassa':('medieval_village_pack/Crate',.9,'h',1),'ossa':('modular_dungeon_pack/Bones2',.8,'m',0),'libro_ap':('modular_dungeon_pack/Book_Open',.42,'m',0),'candela':('modular_dungeon_pack/Candle',.30,'h',0),'candelabro':('modular_dungeon_pack/Candelabrum_tall',1.7,'h',0),'tappeto':('modular_dungeon_pack/Carpet',4.0,'m',0),'forziere_ap':('modular_dungeon_pack/Chest_gold',.95,'h',1),'forziere':('rpg_items_pack/Chest_Closed',.72,'h',1),
'colonna':('modular_dungeon_pack/Column',5,'h',1),'colonna_r':('modular_dungeon_pack/Column_Broken2',2.8,'h',1),'colonna_t':('modular_dungeon_pack/Column_Broken',2.5,'m',1),'torcia':('modular_dungeon_pack/Torch_wall',.95,'h',0),'arco':('modular_dungeon_1/Arch',4.4,'h',0),'stendardo':('modular_dungeon_1/Banner',3.4,'h',0),'stendardo_m':('modular_dungeon_1/Banner_wall',3.0,'h',0),'secchio':('modular_dungeon_1/Bucket',.42,'h',0),'sedia':('modular_dungeon_1/Chair',1.15,'h',1),'ragnatela':('modular_dungeon_1/Cobweb',1.2,'m',0),
'piedistallo':('modular_dungeon_1/Pedestal2',1.15,'h',1),'piedistallo2':('modular_dungeon_1/Pedestal',1.0,'h',1),'cavallo_st':('modular_dungeon_1/Statue_Horse',5.2,'h',1),'tavolone':('modular_dungeon_1/Table_Big',.80,'h',1),'tavolo':('modular_dungeon_1/Table_Small',.80,'h',1),'vaso':('modular_dungeon_1/Vase',.55,'h',1),'cristallo1':('rpg_items_pack/Crystal2',1.0,'h',0),'cristallo2':('rpg_items_pack/Crystal3',1.0,'h',0),'stella':('rpg_items_pack/Star',.5,'h',0),'moneta':('rpg_items_pack/Coin',.3,'h',0),'teschio':('rpg_items_pack/Skull',.24,'h',0),
'pozione1':('modular_dungeon_pack/Potion',.28,'h',0),'pozione2':('modular_dungeon_pack/Potion3',.26,'h',0),'pozione3':('modular_dungeon_pack/Potion5',.26,'h',0),'pozione4':('modular_dungeon_pack/Potion2',.24,'h',0),'libro':('rpg_items_pack/Book1_Closed',.32,'h',0),'pergamena':('rpg_items_pack/Scroll',.34,'m',0),'chiave':('rpg_items_pack/Key1',.34,'m',0),'sgabello':('house_interior_pack/Stool',.62,'h',1),'cassettone':('house_interior_pack/Drawer_1',.95,'h',1),'letto':('house_interior_pack/Bed_Single',2.2,'m',1),'tavolo_t':('house_interior_pack/Table_RoundLarge',.8,'h',1),
'tenda':('survival_pack/Tent',2.2,'h',1),'fiaccola':('survival_pack/WoodenTorch',1.9,'h',0),'canna':('cute_fish_pack/FishingRod_Lvl1',2.4,'h',0),'pesce':('cute_fish_pack/Tuna',.7,'m',0),'zucca':('crops_pack/Pumpkin_Crop',.5,'h',0),'cavolo':('crops_pack/Lettuce_Crop',.36,'h',0),'mela':('crops_pack/Apple_Crop',.12,'h',0),'grano':('crops_pack/Wheat_4',1.05,'h',0),'mais':('crops_pack/Corn_4',2.0,'h',0),'campana':('medieval_village_pack/Bell',1.1,'h',0),'recinto':('medieval_village_pack/Fence',2.2,'m',1),
'barca_scafo':('ships_pack/BoatWSail',6.4,'m',0),'veliero':('ships_pack/Sail_ship',34,'m',0),'barchetta':('ships_pack/Boat',4.6,'m',0),'spada':('rpg_items_pack/Sword',1.1,'m',0),'ascia':('rpg_items_pack/Axe_small',.7,'m',0),'corona':('rpg_items_pack/Crown',.24,'h',0)}
info={}
for n,(f,d,a,c) in S.items():
    P=load(G+f+'.glb');A=np.concatenate([p[2] for p in P]);mn,mx=A.min(0),A.max(0);sz=mx-mn;s=d/(sz[1] if a=='h' else sz.max());M=T(s=s);M[:3,3]=[-(mn[0]+mx[0])/2*s,-mn[1]*s,-(mn[2]+mx[2])/2*s]
    if n in('barca_scafo','barchetta','veliero'): # nodi separati, si puo' animare la vela
        ms=[]
        for p in P:
            m=next((q for q in ms if q.name==p[0].replace(' ','_')),None)
            if not m:m=Mesh(p[0].replace(' ','_'));ms.append(m)
            m.colors.setdefault(p[1],p[6]);m.raw(p[1],p[2],p[3],p[4],p[5],M)
        print(n,(sz*s).round(2),[q.name for q in ms]);write(O+n+'.glb',ms);continue
    m=Mesh(n)
    for p in P:
        k=p[1] if p[1]!='none' else 'grigio';m.colors.setdefault(k,p[6]);m.raw(k,p[2],p[3],p[4],p[5],M)
    q=sz*s
    if c==1:m.colbox(q[0]*.94,q[1]*.98,q[2]*.94)
    if c==2:m.colbox(q[0]*.9,min(q[1],1.0),q[2]*.9)
    info[n]=[float(x) for x in q];write(O+n+'.glb',[m])
# LETE: rovine, statua, arco, lanterna, chiesa
for a,b in(('ruinA','rovinaA'),('ruinB','rovinaB'),('ruinC','rovinaC'),('statue','statua'),('portal','portale'),('skull','cranio')):
    P=[x for x in load(LL) if x[0]==a];A=np.concatenate([p[2] for p in P]);mn,mx=A.min(0),A.max(0);m=Mesh(b);M=T(-(mn[0]+mx[0])/2,-mn[1],-(mn[2]+mx[2])/2)
    for p in P:m.raw(p[1],p[2],p[3],p[4],p[5],M)
    for p in P:
        if b!='cranio':m.colmesh((M[:3,:3]@p[2].T).T+M[:3,3],p[5])
    print(b,(mx-mn).round(2));write(O+b+'.glb',[m])
r=random.Random(5)
COL={'libroR':[.45,.07,.06,1],'libroB':[.06,.13,.36,1],'libroV':[.07,.27,.13,1],'libroG':[.62,.42,.09,1],'libroP':[.28,.10,.36,1],'carta':[.86,.79,.62,1],'cuoio':[.30,.15,.07,1],'oroP':[.80,.55,.16,1],'cera':[.94,.89,.76,1],'pietraR':[.42,.44,.50,1],'gemma':[.35,.85,1,1],'rame':[.62,.33,.18,1],'vetroV':[.20,.75,.40,1],'vetroR':[.85,.20,.28,1],'vetroA':[.25,.50,.95,1],'paglia':[.80,.62,.28,1],'nero':[.07,.07,.08,1],'arazzo':[.10,.16,.38,1]}
def new(n):m=Mesh(n);m.colors.update(COL);return m
def libri(m,x0,x1,y,z,M=None):
    x=x0
    while x<x1-.05:
        w=r.uniform(.03,.07);h=r.uniform(.2,.3);d=r.uniform(.17,.22);k=r.choice(['libroR','libroB','libroV','libroG','libroP','cuoio'])
        if r.random()<.93:m.box(k,w,h,d,(np.eye(4) if M is None else M)@T(x+w/2,y,z,rz=r.choice([0,0,0,0,-6])),1);m.box('oroP',w*1.02,.014,d*1.01,(np.eye(4) if M is None else M)@T(x+w/2,y+h*.75,z),1)
        x+=w+.004
def scaffale(n,w=2,h=3,rip=6,tipo='libri'):
    m=new(n)
    for s in(-1,1):m.box('legnoS',.08,h,.36,T(s*(w/2-.04),0,0),.7)
    m.box('legnoS',w,h,.03,T(0,0,-.17),.7);m.box('legnoS',w+.12,.12,.44,T(0,h,0),.7);m.box('legnoS',w+.08,.14,.4,T(0,0,.01),.7)
    for i in range(rip):
        y=.14+i*(h-.2)/rip;m.box('legnoC',w-.14,.04,.33,T(0,y,0),.7)
        if tipo=='libri':libri(m,-w/2+.1,w/2-.1,y+.04,.02)
        else:
            x=-w/2+.2
            while x<w/2-.12:
                k=r.choice(['vetroV','vetroR','vetroA','rame','cera']);q=r.uniform(.045,.075);m.lathe(k,[(0,0),(q,.01),(q*1.15,q*1.3),(q*.35,q*2.3),(q*.35,q*3.1),(0,q*3.1)],9,T(x,y+.04,r.uniform(-.05,.06)));m.cyl('cuoio',q*.3,.03,7,T(x,y+.04+q*3.1,0));x+=r.uniform(.15,.26)
    m.colbox(w,h,.4);return m
write(O+'libreria.glb',[scaffale('libreria')]);write(O+'libreria_alta.glb',[scaffale('libreria_alta',2.4,5.2,10)]);write(O+'scaffale_poz.glb',[scaffale('scaffale_poz',2,2.4,5,'poz')])
m=new('banco_bott');m.box('legnoS',3,.95,.7,T(),.6);m.box('legnoC',3.2,.08,.85,T(0,.95,0),.6);[m.box('legnoC',.06,.8,.04,T(-1.3+i*.65,.08,.36),.6) for i in range(5)];m.colbox(3.1,1.03,.8);write(O+'bancone.glb',[m])
m=new('lampione');m.cyl('ferro',.14,.25,8);m.cyl('ferro',.055,2.9,8,T(0,.2,0));m.tube('ferro',[[0,2.9,0],[.12,3.15,0],[.42,3.2,0],[.55,3.05,0]],.028,6);m.box('ferro',.30,.04,.30,T(.55,2.55,0));m.lathe('ferro',[(.26,2.95),(.1,3.08),(0,3.12)],4,T(.55,0,0,45),smooth=False);m.box('lampada',.2,.34,.2,T(.55,2.6,0));[m.box('ferro',.025,.4,.025,T(.55+.13*a,2.57,.13*b)) for a in(-1,1) for b in(-1,1)];m.colcyl(.1,3);write(O+'lampione.glb',[m])
m=new('lanterna');m.box('ferro',.2,.03,.2);m.box('lampada',.14,.22,.14,T(0,.03,0));[m.box('ferro',.018,.26,.018,T(.09*a,.02,.09*b)) for a in(-1,1) for b in(-1,1)];m.lathe('ferro',[(.17,.27),(.05,.36),(0,.37)],4,T(ry=45),smooth=False);m.tube('ferro',[[.05*math.cos(a),.40+.05*math.sin(a),0] for a in np.linspace(0,6.28,12)],.008,5);write(O+'lanterna.glb',[m])
m=new('braciere');m.lathe('ferro',[(.38,0),(.32,.06),(.09,.2),(.08,.72),(.2,.85),(.52,1.02),(.56,1.15),(.47,1.12),(.1,.95)],16);m.lathe('nero',[(.46,1.06),(0,1.1)],12);m.colcyl(.42,1.1);write(O+'braciere.glb',[m])
m=new('lampadario');m.lathe('ferro',[(1.2,0),(1.28,.05),(1.2,.1),(1.12,.05),(1.2,0)],28);[m.box('ferro',2.4,.05,.05,T(0,.03,0,a)) for a in(0,60,120)]
for k in range(12):a=math.radians(k*30);m.cyl('candela',.035,.2,7,T(1.2*math.cos(a),.1,1.2*math.sin(a)));m.lathe('fiamma',[(0,.3),(.022,.34),(.012,.40),(0,.44)],6,T(1.2*math.cos(a),0,1.2*math.sin(a)))
[m.tube('ferro',[[1.2*math.cos(a),.1,1.2*math.sin(a)],[0,1.4,0]],.012,4) for a in(0,2.09,4.18)];m.cyl('ferro',.015,3.6,5,T(0,1.4,0));write(O+'lampadario.glb',[m])
m=new('candela_vol');m.cyl('candela',.032,.24,8);m.lathe('fiamma',[(0,.25),(.018,.285),(.011,.34),(0,.385)],6);write(O+'candela_vol.glb',[m])
def pietra_runica(n,h,seed):
    q=np.random.default_rng(seed);m=new(n);N=9;pr=[(.62,-.8),(.6,0),(.55,h*.35),(.46,h*.7),(.3,h*.95),(0,h)];m.lathe('pietraR',pr,N,uv=.5,smooth=False,sz=.55)
    for a in m.p['pietraR']:
        P=a[0];k=np.round(P*50)/50;P+=np.stack([np.sin(k[:,1]*3.1+k[:,0]*5+seed)*.05,np.sin(k[:,0]*4+k[:,2]*3+seed)*.06,np.sin(k[:,1]*2.3+k[:,2]*4+seed)*.03],1)
    m.colcyl(.55,h,T(s=(1,1,.7)),8);return m
write(O+'menhir.glb',[pietra_runica('menhir',2.6,1)]);write(O+'menhir2.glb',[pietra_runica('menhir2',3.8,4)])
m=new('leggio');m.cyl('legnoS',.28,.08,8);m.cyl('legnoS',.06,1.0,8,T(0,.05,0));m.box('legnoC',.6,.04,.46,T(0,1.05,0,rx=22));m.box('legnoC',.6,.05,.04,T(0,.99,.22,rx=22));m.colcyl(.3,1.1);write(O+'leggio.glb',[m])
# bacchette, scopa, diario, pagina
for i,(k,pr) in enumerate([('legnoC',[(.0,-.07),(.013,-.065),(.014,-.02),(.017,0),(.011,.012),(.0125,.06),(.0095,.075),(.0075,.2),(.0035,.36),(0,.362)]),('legnoS',[(0,-.08),(.016,-.07),(.010,-.045),(.015,-.02),(.010,0),(.016,.03),(.009,.05),(.007,.2),(.003,.37),(0,.372)]),('nero',[(0,-.075),(.018,-.06),(.012,-.03),(.012,.05),(.018,.062),(.008,.08),(.006,.22),(.003,.35),(0,.352)])]):
    m=new(f'bacchetta{i+1}');m.lathe(k,pr,10,uv=6);m.lathe('oroP',[(.0125,.052),(.0145,.056),(.0145,.064),(.011,.068)],10);write(O+f'bacchetta{i+1}.glb',[m])
m=new('scopa');m.tube('legnoS',[[0,0,-1.1],[0,.03,-.4],[0,-.01,.3],[0,.02,.75]],.022,8,uv=2);m.cyl('oroP',.045,.12,10,T(0,.02,.7,rx=90))
for i in range(90):a=r.uniform(0,6.28);d=r.uniform(0,.03);e=r.uniform(.07,.17);l=r.uniform(.5,.72);m.tube('paglia',[[d*math.cos(a),.02+d*math.sin(a),.76],[e*1.05*math.cos(a),.02+e*math.sin(a),.76+l*.5],[e*.62*math.cos(a),.02+e*.62*math.sin(a),.76+l]],.006,4)
write(O+'scopa.glb',[m])
m=new('diario');m.box('cuoio',.20,.045,.28,T(),4);m.box('carta',.185,.035,.265,T(.004,.005,0),4);m.box('oroP',.208,.05,.02,T(0,-.002,.09),4);m.box('oroP',.208,.05,.02,T(0,-.002,-.09),4);m.lathe('gemma',[(.03,.045),(.02,.058),(0,.062)],6);write(O+'diario.glb',[m])
m=new('pagina');P=[];N_=[];U=[];I=[]
for i in range(9):
    for j in(0,1):t=i/8;P.append([(j-.5)*.24,(t-.5)*.32,.03*math.sin(t*5)+.015*math.cos(j*3+t*4)]);N_.append([0,0,1]);U.append([j,1-t])
for i in range(8):q=i*2;I+=[q,q+1,q+3,q,q+3,q+2]
m.raw('pagina',P,N_,U,I);write(O+'pagina.glb',[m])
# supporto per campana del vento, sigilli, altare
m=new('trespolo');[m.tube('legnoS',[[s*.9,-1,.5*q],[s*.1,3.2,0]],.09,7) for s in(-1,1) for q in(-1,1)];m.tube('legnoS',[[-.3,3.1,0],[.3,3.1,0]],.1,7);m.tube('ferro',[[0,3.1,0],[0,2.7,0]],.02,5);m.colcyl(.7,3);write(O+'trespolo.glb',[m])
m=new('altare');m.lathe('MI_Brick',[(1.5,-1),(1.5,.25),(1.25,.25),(1.25,.5),(.55,.5),(.45,.6),(.45,1.15),(.7,1.25),(.7,1.38),(0,1.38)],8,uv=.5,smooth=False);m.colcyl(1.5,.25);m.colcyl(1.25,.5);m.colcyl(.6,1.38);write(O+'altare.glb',[m])
m=new('macigno');m.box('MI_Brick',1,1,1,T(),.5);m.box('oroP',1.02,.06,1.02,T(0,.47,0));write(O+'blocco.glb',[m])
m=new('sigillo');m.lathe('oroP',[(0,-.02),(.16,-.02),(.18,0),(.16,.02),(.12,.012),(0,.012)],24);m.lathe('gemma',[(.08,.012),(.05,.035),(0,.04)],6);write(O+'sigillo.glb',[m])
json.dump(info,open('/home/claude/build/oggetti.json','w'))
