"""I materiali scansionati di case, castello, navi e arredi in due soli array di texture (28 strati da 2048): cosi' un edificio intero e' un disegno solo.
Scrive assets/hd/strati_d.webp (colore + altezza), strati_n.webp (normale xy, ruvidita', ombra) e shaders/strati_tab.gdshaderinc (misure per strato).  Poly Haven, CC0."""
import sys,os,numpy as np,cv2
sys.path.insert(0,os.path.dirname(__file__));from scarica import prendi
from terreno import leggi,tingi,distendi,rinforza
R='/home/claude/marea-arcana/';L=2048;C=7
# nome: (scansione, metri coperti, saturazione, guadagno rgb, forza normale, neutro, rilievo in metri, ruvidita' moltiplicata, metallo, quanto prende il muschio)
S={
 'pietra':('castle_wall_slates',2.6,.85,(1.,.98,.96),1.1,0,.045,1.,0,.8),
 'blocchi':('medieval_blocks_03',2.4,.85,(1.18,1.16,1.12),1.1,0,.030,1.,0,.8),
 'sasso':('castle_wall_varriation',2.8,.80,(.98,.97,.95),1.1,0,.045,1.,0,.8),
 'mattoni':('castle_brick_02_white',2.6,.80,(1.,.97,.95),1.1,0,.025,1.,0,.6),
 'arenaria':('large_sandstone_blocks_01',2.4,.80,(1.,1.,1.),1.,0,.020,1.,0,.8),
 'liscia':('old_stone_wall_02',3.0,.55,(1.16,1.18,1.20),.8,0,.008,1.,0,.7),
 'intonaco':('plastered_wall',2.4,.6,(1.06,1.05,1.03),1.6,0,.0,1.,0,.35),
 'intonacoV':('rough_plaster_broken',2.6,.75,(1.08,1.08,1.10),1.1,0,.015,1.,0,.35),
 'intonacoR':('damaged_plaster',2.8,.75,(1.10,1.10,1.08),1.1,0,.015,1.,0,.35),
 'trave':('rough_wood',1.6,.7,(1.10,1.06,1.02),1.2,0,.010,1.,0,.4),
 'assi':('weathered_brown_planks',2.0,.70,(1.12,1.08,1.05),1.2,0,.010,1.,0,.4),
 'assiV':('medieval_wood',2.0,.75,(1.05,1.03,1.),1.2,0,.018,1.,0,.4),
 'tegole':('roof_09',2.0,.95,(1.06,1.,.97),1.1,0,.045,1.,0,.9),
 'tegoleR':('clay_roof_tiles_02',2.6,.62,(.86,.92,.98),1.1,0,.035,1.,0,.9),
 'scandole':('roof_slates_02',2.6,.80,(1.,.98,.95),1.2,0,.018,1.,0,1.),
 'ardesia':('roof_slates_03',3.0,.9,(.92,.98,1.08),1.2,0,.014,.9,0,.8),
 'paglia':('reed_roof_03',2.2,.85,(1.08,1.04,.96),1.4,0,.030,1.,0,.9),
 'dipinto':('blue_painted_planks',1.6,1.,(1.,1.,1.),1.1,.62,.008,.9,0,.2),
 'ferro':('metal_plate_02',1.0,.45,(.80,.82,.86),1.,0,.0,.85,.85,0),
 'pavimento':('old_wood_floor',2.0,.85,(1.22,1.12,1.02),1.1,0,.006,.9,0,0),
 'lastre':('monastery_stone_floor',2.6,.70,(1.22,1.20,1.18),1.1,0,.020,.95,0,.6),
 'scacchi':('floor_tiles_06',2.4,.80,(1.05,1.05,1.05),1.,0,.0,.85,0,0),
 'boiserie':('wooden_panels',2.2,.80,(1.05,1.02,1.),1.1,0,.020,.9,0,0),
 'parquet':('herringbone_parquet',2.0,.85,(.95,.92,.88),1.,0,.0,.85,0,0),
 'velluto':('velour_velvet',.7,1.,(1.,1.,1.),1.2,.60,.0,1.,0,0),
 'lino':('rough_linen',.5,1.,(1.,1.,1.),1.3,.70,.0,1.,0,0),
 'cuoio':('brown_leather',.8,.85,(1.1,1.06,1.02),1.2,0,.0,.9,0,0),
 'jacquard':('quatrefoil_jacquard_fabric',.9,1.,(1.,1.,1.),1.2,.60,.0,1.,0,0)}
# i materiali fini degli interni stanno in un foglio a parte (interni_d/_n, 8 strati da 1536), letto solo dentro la scuola: stessi numeri, dopo quelli di sopra. 'gira': la venatura va messa in verticale
S2={
 'noce':('dark_wood',1.3,.62,(.92,.96,1.02),1.1,0,.0,.92,0,0),
 'rovere':('oak_veneer_01',1.1,.80,(1.,1.,1.),1.4,0,.0,.82,0,0),
 'listoni':('old_wooden_floor_02',2.4,.80,(1.15,1.12,1.10),1.1,0,.0,.9,0,0),
 'levigata':('marble_01',2.6,.75,(1.,1.,1.02),1.1,0,.0,.85,0,0),
 'refrattario':('dark_brick_wall',1.9,.8,(1.,.98,.96),1.2,0,.012,1.,0,0),
 'damasco':('floral_jacquard',.9,1.,(1.,1.,1.),1.5,.60,.0,.85,0,0),
 'pelliccia':('curly_teddy_natural',.45,.7,(.95,.95,.95),1.3,0,.0,1.,0,0),
 'tartan':('wool_boucle',.30,.9,(1.,1.,1.),1.3,0,.0,1.,0,0)}
GIRA={'noce'};NB=len(S);S.update(S2)
NOMI=list(S);I={n:i for i,n in enumerate(NOMI)}
# tinte: la seconda cifra di UV2 sceglie una riga
TINTE={'':(1,1,1),'nero':(.30,.27,.25),'bruno':(.46,.36,.28),'miele':(.86,.66,.46),'calce':(1.16,1.12,1.03),'ocra':(1.10,.88,.58),'rosa':(1.10,.80,.66),'salvia':(.78,.86,.68),'porto':(.60,.76,.86),
 'blu':(.20,.36,.50),'verde':(.20,.36,.24),'rosso':(.50,.13,.09),'giallo':(.78,.56,.20),'fredda':(.80,.86,.94),'calda':(1.10,1.,.86),'cotto':(1.12,.80,.62),'crema':(1.20,1.10,.88),'grigio':(.60,.60,.62),
 'bianco':(1.45,1.42,1.36),'viola':(.34,.20,.46),'oro':(17.,11.6,4.2),'rame':(13.,6.4,3.6),'corda':(.95,.78,.52),'vela':(1.25,1.12,.90),'azzurro':(.36,.60,.80),'carbone':(.42,.40,.39),'muschio':(.62,.72,.42),'teck':(.95,.62,.40),'pelle':(.80,.52,.34),'bordo':(.40,.07,.10),'notte':(.10,.14,.26),'castello':(.96,1.04,1.22),
 'zucca':(4.2,2.15,.80),'foglia':(.62,.95,.36),'osso':(1.40,1.28,1.02),'acciaio':(8.,8.2,8.6),'bronzo':(6.4,4.2,1.9),'pesce':(5.5,6.2,7.0),'tabacco':(.66,.44,.26),'lilla':(.80,.62,.95),'lavagna':(.70,.72,.78),'cornice':(.78,.80,.84),'marmo':(1.5,1.46,1.40),'notturno':(.10,.16,.34),'boiserie':(.50,.52,.50),'quercia':(.44,.37,.30),'quercia2':(.37,.31,.25),'quercia3':(.51,.43,.35),'conci':(.60,.60,.60),'soffitto':(1.02,1.24,1.20),'trave':(.33,.295,.255),'cera_v':(.92,.90,.88)}
TN=list(TINTE);TI={n:i for i,n in enumerate(TN)}
def pezza(im,su,giu):
    """ritaglia le righe su..giu e le fa ripetere senza salto: le ultime si sciolgono nelle prime"""
    h=giu-su;f=h//6;a=im[su:giu].astype(np.float32);w=np.linspace(0,1,f)[:,None,None] if a.ndim==3 else np.linspace(0,1,f)[:,None];a[:f]=a[:f]*w+a[h-f:]*(1-w);return cv2.resize(a[:h-f].clip(0,255).astype(np.uint8),(L,L),interpolation=cv2.INTER_CUBIC)
GIUNTI=((0.,(.136,.470,.777)),(.2035,(.041,.281,.663,.843)),(.404,(.020,.377,.571)),(.609,(.310,.749,.949)),(.811,(.006,.184,.519,.641)))
def da_normali(nn):
    """altezza per medieval_blocks_03, consegnata senza rilievo: le fughe (lette a occhio, precisate sulle normali) piu' la grana della pietra"""
    f=nn.astype(np.float32)/127.5-1;H=f.shape[0];g=np.full((H,H),1e3,np.float32);ys=np.arange(H)[:,None];xs=np.arange(H)[None];Y=[int(r[0]*H) for r in GIUNTI]
    for a in Y:g=np.minimum(g,np.minimum(abs(ys-a),H-abs(ys-a)).astype(np.float32)*np.ones((1,H)))
    for a,b,(_,X) in zip(Y,Y[1:]+[H],GIUNTI):
        k=np.r_[np.ones(7),np.zeros(3),-np.ones(7)]/7
        for x0 in X:
            v=[]
            for y in range(a,b-20,40):
                c=f[max(a+6,y-40):min(b-6,y+80),:,2].mean(0);x=int(x0*H);w=np.arange(x-34,x+35);s=np.convolve(np.take(c,np.arange(x-44,x+45),mode='wrap'),k,'same')[10:-10];v.append((y+20,w[np.argmax(np.abs(s)*np.exp(-((w-x)/26.)**2))]))
            v=np.array(v,float);m=np.median(v[:,1]);u=v[np.abs(v[:,1]-m)<13];r=np.polyfit(u[:,0],u[:,1],1) if len(u)>3 else (0,m);xx=(r[0]*ys[a:b]+r[1]).astype(np.float32);d=np.minimum(np.abs(xs-xx),H-np.abs(xs-xx));g[a:b]=np.minimum(g[a:b],d)
    g=cv2.GaussianBlur(np.minimum(g,60),(0,0),3);h=np.clip((g-6)/15,0,1);h=h*h*(3-2*h);gr=cv2.GaussianBlur(f[...,1]-f[...,2],(0,0),3);gr=(gr-gr.mean())/gr.std();return (h*.80+np.clip(gr*.05,-.12,.12)*h+.12).astype(np.float32)
CORSI={'blocchi':(5,0.),'arenaria':(4,.069),'ardesia':(29,.002)}       # file orizzontali regolari: lo shader le fa scorrere a caso, cosi' il disegno non si ripete mai
def tabella():
    f=lambda l:','.join(('%.4f'%v).rstrip('0').rstrip('.')+('' if '.' in ('%.4f'%v).rstrip('0').rstrip('.') else '.') for v in l);n=len(S);V=list(S.values())
    t='// scritto da tools/hd/strati.py\n'+f'const int NS={n};\nconst int NT={len(TN)};\nconst float SC[{n}]=float[]({f([1/v[1] for v in V])});\nconst float RI[{n}]=float[]({f([v[6]/v[1] for v in V])});\nconst float RU[{n}]=float[]({f([v[7] for v in V])});\nconst float ME[{n}]=float[]({f([v[8] for v in V])});\nconst float RG[{n}]=float[]({f([CORSI.get(k,(0,0))[0] for k in S])});\nconst float RO[{n}]=float[]({f([CORSI.get(k,(0,0))[1] for k in S])});\nconst float MU[{n}]=float[]({f([v[9] for v in V])});\n'
    t+=f'const vec3 TI[{len(TN)}]=vec3[]('+','.join('vec3('+f(TINTE[k])+')' for k in TN)+');\n';open(R+'shaders/strati_tab.gdshaderinc','w').write(t)
if __name__=='__main__' and '--tab' in sys.argv:tabella()
elif __name__=='__main__':
    if 'interni' in sys.argv:
        prendi([v[0] for v in S2.values()]);L=1536;D=np.zeros((2*L,4*L,4),np.uint8);N=np.zeros((2*L,4*L,4),np.uint8)
        for i,(n,(src,m,sat,g,k,neu,ri,ru,me,mu)) in enumerate(S2.items()):
            c,nn,ro,ao,d=leggi(src)
            if n in GIRA:c,ro,ao,d=[np.rot90(q).copy() for q in(c,ro,ao,d)];nn=np.rot90(nn).copy();q=nn.copy();q[...,2]=255-nn[...,1];q[...,1]=nn[...,2];nn=q
            if neu:l=c.astype(np.float32)@np.array((.11,.59,.30),np.float32);l=l/max(l.mean(),1)*neu*255*.72;c=np.repeat(np.clip(l,0,255).astype(np.uint8)[...,None],3,2)
            r_=lambda q:cv2.resize(q,(L,L),interpolation=cv2.INTER_AREA);c,nn,ro,ao,d=[r_(q) for q in(c,nn,ro,ao,d)]
            y,x=(i//4)*L,(i%4)*L;D[y:y+L,x:x+L,:3]=tingi(c,sat,g);D[y:y+L,x:x+L,3]=np.maximum(distendi(d),1);nn=rinforza(nn,k);N[y:y+L,x:x+L,2]=nn[...,2];N[y:y+L,x:x+L,1]=nn[...,1];N[y:y+L,x:x+L,0]=ro;N[y:y+L,x:x+L,3]=np.maximum(ao,1);print(NB+i,n,D[y:y+L,x:x+L,:3].reshape(-1,3).mean(0)[::-1].round(),'ruv',ro.mean().round(),flush=True)
        for n,im in(('interni_d',D),('interni_n',N)):cv2.imwrite(R+'assets/hd/'+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,88]);print(n,os.path.getsize(R+'assets/hd/'+n+'.webp')/1e6)
        tabella();sys.exit()
    S={k:v for k,v in list(S.items())[:NB]};prendi([v[0] for v in S.values()]);rg=-(-len(S)//C);D=np.zeros((rg*L,C*L,4),np.uint8);N=np.zeros((rg*L,C*L,4),np.uint8)
    for i,(n,(src,m,sat,g,k,neu,ri,ru,me,mu)) in enumerate(S.items()):
        c,nn,ro,ao,d=leggi(src)
        if n=='blocchi':d=da_normali(nn)
        if n=='paglia':c,nn,ro,ao,d=[pezza(q,640,2010) for q in(c,nn,ro,ao,d)]
        if n=='ardesia':       # le prime due file sono la lattoneria del colmo: al loro posto due file qualsiasi
            for q in(c,nn,ro,ao,d):q[:141]=q[847:988]
        if neu:    # stoffe e vernici: resta il disegno, il colore lo da' la tinta
            l=c.astype(np.float32)@np.array((.11,.59,.30),np.float32);l=l/max(l.mean(),1)*neu*255*.72;c=np.repeat(np.clip(l,0,255).astype(np.uint8)[...,None],3,2)
        y,x=(i//C)*L,(i%C)*L;D[y:y+L,x:x+L,:3]=tingi(c,sat,g);D[y:y+L,x:x+L,3]=np.maximum(distendi(d),1);nn=rinforza(nn,k)
        N[y:y+L,x:x+L,2]=nn[...,2];N[y:y+L,x:x+L,1]=nn[...,1];N[y:y+L,x:x+L,0]=ro;N[y:y+L,x:x+L,3]=np.maximum(ao,1);print(i,n,D[y:y+L,x:x+L,:3].reshape(-1,3).mean(0)[::-1].round(),'ruv',ro.mean().round(),flush=True)
    for n,im in(('strati_d',D),('strati_n',N)):cv2.imwrite(R+'assets/hd/'+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,86]);print(n,os.path.getsize(R+'assets/hd/'+n+'.webp')/1e6)
    np.save('/home/claude/fonti/altezze.npy',np.stack([cv2.resize(D[(i//C)*L:(i//C)*L+L,(i%C)*L:(i%C)*L+L,3],(256,256),interpolation=cv2.INTER_AREA) for i in range(len(S))]))
    tabella()
