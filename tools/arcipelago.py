"""Isole Senza Nome: l'arcipelago del Libro Terzo (4 km, 2 m per punto). Quasi tutto mare."""
from mappa import *
m=Mappa(2049,2.0,'/home/claude/marea-arcana/assets/world/arcipelago');m.compatta=True;X,Z=m.X,m.Z
wx=m.noise(1/190,4,seed=13)*40;wz=m.noise(1/190,4,seed=29)*40;x=X+wx;z=Z+wz;f1=m.noise(1/60,4,seed=5);f2=m.noise(1/22,3,seed=6)
def el(cx,cz,rx,rz,a=0,X_=None,Z_=None):
    A=x if X_ is None else X_;B=z if Z_ is None else Z_;c,s=math.cos(math.radians(a)),math.sin(math.radians(a));dx,dz=A-cx,B-cz;return 1-np.sqrt(((dx*c+dz*s)/rx)**2+((-dx*s+dz*c)/rz)**2)
hyp=lambda cx,cz:np.hypot(X-cx,Z-cz)
CAPO=(-430,-1180);TART=(820,-760);CIMI=(-1330,-120);VETR=(1330,420);SIRE=(-820,980);SOTT=(330,1120);ULTI=(-60,1760)
isolette=[(-900,-560,44,9),(430,-260,36,7),(900,1500,52,10),(1600,-380,46,12),(-1530,880,48,8),(-1640,-1180,58,14),(1500,-1500,66,13),(640,-1560,38,6),(-1150,1610,54,9),(-60,-700,30,5)]
capo=np.maximum(el(*CAPO,172,104,10),el(-292,-1262,66,60));capo=np.minimum(capo,-el(-452,-1052,74,60)*1.0+.03)
ulti=el(*ULTI,84,66,20);isol=np.maximum.reduce([el(a,b,r,r*.8,k*37) for k,(a,b,r,_) in enumerate(isolette)])
rc=hyp(*CIMI);th=np.arctan2(Z-CIMI[1],X-CIMI[0]);var=lambda g,w:ss((np.cos(th-math.radians(g))-math.cos(math.radians(w)))/.14)
# una secca a ferro di cavallo, aperta a nord-est e a sud: dentro, la rada dei relitti
cimi=(1-np.abs(rc-214+f1*56)/(36+f2*16+20*np.sin(th*2.3+.6)))*.9-var(-42,33)*2-var(98,15)*2
cimi=np.maximum.reduce([cimi,el(CIMI[0]+16,CIMI[1]-6,40,28,30),el(-1250,-60,30,19,-20),el(-1392,-60,20,13,50),el(-1300,8,17,12,10),el(-1218,-172,15,10,70)])
rv=np.hypot(x-VETR[0],z-VETR[1]);vetr=1-rv/244
L=np.maximum.reduce([capo,ulti,isol,cimi*.6,vetr]);land=L>0
# la distanza dalla riva, addolcita: quella a scalini dei pixel disegnava spiagge a denti di sega e tratti dritti col righello
sd=ndi.gaussian_filter(m.dist(~land)-m.dist(land),1.7);sd+=(f2*4.6+m.noise(1/9,2,seed=91)*1.2)*np.exp(-(sd/12)**2);land=sd>0;din=np.clip(sd,0,None);dout=np.clip(-sd,0,None)
h=np.where(land,ss(din/34)*3.6+ss((din-20)/90)*9,-ss(dout/110)*15-ss((dout-90)/420)*22-ss(dout/8)*.5)
h+=np.where(land,ss((din-16)/50),0)*(f1*4.5+f2*1.2);h+=np.where(land,0,ss(dout/160)*m.noise(1/130,4,seed=71)*6)
# Capolume: promontorio del faro, conca del paese
h+=m.R(-286,-1276,22,46)*17*land;h+=m.R(-520,-1230,30,80)*9*land
# isolette: ognuna la sua quota
for a,b,r,al in isolette:h+=m.R(a,b,r*.18,r*.7)*al*land
# cimitero: secche basse
g=ss((rc-300)/-60);h=np.where(land,h*(1-g)+np.minimum(h,1.2+f1*2.6+ss(din/14)*1.7)*g,h);h=np.where((~land)&(rc<330),np.maximum(h,-7.5+f2*1.5-ss((rc-260)/60)*18),h)
# vulcano
co=104*np.clip(1-rv/206,0,1)**1.32*(1+f1*.10);h+=np.where(land,co*ss(din/30),0);cr=hyp(*VETR);k=ss((66-cr)/14);h=h*(1-k)+np.minimum(h,57+np.clip(cr/50,0,1.4)**5*38)*k
# la tartaruga: cupola a piastre
a=math.radians(-42);u=(X-TART[0])*math.cos(a)+(Z-TART[1])*math.sin(a);v=-(X-TART[0])*math.sin(a)+(Z-TART[1])*math.cos(a);d=np.hypot(u/128,v/92);cup=np.where(d<.93,31.5*(1-np.clip(d/.93,0,1)**1.8)+1.9,1.9-ss((d-.92)/.17)*5.5)      # il bordo e' una spiaggia: ci si sale a piedi
cen=[(k*46,0) for k in(-2.1,-1.05,0,1.05,2.1)]+[(k*52,s*50) for k in(-1.5,-.5,.5,1.5) for s in(-1,1)]+[(math.cos(t)*122,math.sin(t)*86) for t in np.linspace(0,2*np.pi,23)[:-1]]
D=np.sort(np.stack([np.hypot(u-p,v-q)*(1.0 if i<13 else 1.12) for i,(p,q) in enumerate(cen)]),0);so=D[1]-D[0];gr=1-ss((so-1.0)/7)
cup+=np.where(d<1.02,(ss(so/30)*2.6-gr*2.3)*ss((.95-d)/.10),0);M=ss((1.17-d)/.05);tart=cup*M+h*(1-M);h=np.where(d<1.18,np.maximum(tart,h),h)
# le guglie delle sirene
rs_=hyp(*SIRE);gu=m.noise(1/30,3,seed=44)+m.noise(1/75,2,seed=45)*.5;gg=ss((gu-.22)/.13)*ss((236-rs_)/40)*ss((rs_-44)/12);h=np.where(rs_<380,np.maximum(h,-9+gg*(9.35+f1*1.7)+f1*2.2*ss((rs_-60)/80)-ss((rs_-185+f1*60)/170)*26),h);h=np.maximum(h,np.where(rs_<60,-9+ss((34-rs_)/9)*11.4,-99))
# la citta' sommersa: un altopiano a dieci metri di fondo, a terrazze
rt=hyp(*SOTT);pi=-9.2+np.round(ss((150-rt)/120)*3)*.9;h=np.where(rt<380,np.maximum(h,pi-ss((rt-150+f1*50)/190)*28+(f2*.3+f1*1.6)*ss((rt-125)/50)),h)
m.h=h.astype(np.float32);er=ss((h-4)/8)*.7*(1-ss((1.2-d)/.1))*(1-ss((300-rs_)/20))*(rt>270);m.erode(er*(1-ss((70-cr)/10)),260000,4,1.2);m.thermal(np.where((rs_<300)|(cr<80),6.0,1.25),8)
P=dict(arrivo=(0,-1870),capo=(-448,-1140),molo=(-452,-1096),faro=(-286,-1276),piazza=(-452,-1142),tartaruga=TART,guscio=(812,-752),testa=(706,-658),cimitero=(CIMI[0]+14,CIMI[1]-6),relitto=(-1250,-60),vetro=(1330,420),fornace=(1128,470),cratere=(1330,420),sabbia=(1150,560),sirene=SIRE,sommersa=SOTT,campanile=(330,1062),ultima=ULTI,casa=(-66,1748),occhio=(60,220))
for i,(a_,b_,r_,_) in enumerate(isolette):P['isoletta%d'%i]=(a_,b_)
m.flat(*P['piazza'],24,20,4.0);m.flat(-520,-1160,14,16,5.2);m.flat(-392,-1186,14,16,6.4);m.flat(*P['faro'],13,12);m.flat(*P['casa'],11,11,5.6);m.flat(*P['fornace'],18,16,5.0);m.flat(*P['relitto'],10,12,1.5,.7)
rough=ss((m.slope(2)-.35)/.5)*6;roads=[]
for a_,b_ in [('piazza','molo'),('piazza','faro'),((-452,-1142),(-520,-1160)),((-452,-1142),(-392,-1186)),('fornace','sabbia'),('fornace',(1330,378)),('casa',(-86,1806))]:
    q=m.route(P[a_] if isinstance(a_,str) else a_,P[b_] if isinstance(b_,str) else b_,6,avoid=rough,slope=5.0);roads.append(q)
strada=np.full_like(m.h,1e3)
for q in roads:p,dd=m.carve(q,1.5,6,.9,9);strada=np.minimum(strada,dd)
m.h+=(ss((m.h-1.5)/3)*ss((strada-3)/8)*m.noise(1/9,2,seed=77)*.20).astype(np.float32)
sl=m.slope(1);H=m.h;n1=m.noise(1/40,4,seed=61);n2=m.noise(1/14,3,seed=62);vul=ss((262-cr)/40);sulg=d<1.0
sent=ss(1-(strada-1.2+n2*.8)/1.6)*(H>1);piaz=m.R(*P['piazza'],17,6)*.9+m.R(*P['faro'],8,4)*.8
citta=ss((150-rt)/20)*ss((-H-4)/2)*(.55+.45*ss((n2+.2)/.3))
vuoto=np.ones_like(H)
for k_,r_ in dict(piazza=26,faro=17,casa=15,fornace=22,molo=12).items():vuoto*=1-m.R(*P[k_],r_,7)
lib=ss((strada-3.0)/2)*vuoto*(1-gr*.9*sulg);ok=lib*(H>2.2)*ss((1.05-sl)/.3)*(1-vul);costa=ss(1-np.abs(H-3.2)/2.6)
print('palme',m.scatter('palma1',ok*(costa*.42+.07+sulg*.05),6.2,1,.75,1.2),m.scatter('palma2',ok*(costa*.34+.06+sulg*.05),6.6,2,.75,1.25))
m.scatter('cespuglio1',ok*(.18+.12*sulg),4.6,6,.7,1.4);m.scatter('cespuglio3',ok*.2,4.2,7,.8,1.7);m.scatter('felce',ok*ss((H-5)/3)*.4+ok*sulg*.2,3.0,8,1.0,2.0)
m.scatter('secco1',lib*vul*(cr>84)*(H>4)*ss((1.1-sl)/.3)*.06,8,4,.5,.95);m.scatter('secco2',lib*vul*(cr>84)*(H>4)*ss((1.1-sl)/.3)*.05,8,5,.5,.9);m.scatter('fungo',ok*sulg*.05,5,9,.8,2.2)
roc=ss((sl-.45)/.5)*(H>-5)*lib;riva=ss(1-np.abs(H-.3)/2.4)*lib
for i,k_ in enumerate('ABCDE'):m.scatter('roccia'+k_,(roc*.07+riva*.028+ok*.008+vul*lib*(H>3)*(.03+.05*ss((cr-90)/40))*(cr>40)+ss((-H-3)/2)*ss((H+12)/3)*(rt>150)*.012)*(1-sulg*.9),7,20+i,.6,2.4,sink=.25)
for i,k_ in enumerate(['scogliaA','scogliaB','scogliaC']):m.scatter(k_,ss((sl-1.0)/.6)*.16*lib*(H>-4)*(1-sulg)*(cr>75),15,30+i,.7,1.5,sink=1.6)
m.scatter('scogliaB',ss(1-np.abs(H+4)/3)*.012*ss((H+8)/2)*(rt>230)*(hyp(-452,-1000)>140)*(d>1.4),17,40,.6,1.7,sink=1.0)
# i faraglioni: dove il fondo affiora fra le guglie si pianta una roccia in piedi
gm=(H>-.7)&(rs_<268)&(rs_>42);ed=ndi.distance_transform_edt(gm)*m.c;rg_=np.random.default_rng(12);ci=np.argwhere(gm&(ed>1.9));rg_.shuffle(ci);guglie=[]
ci=sorted(map(tuple,ci),key=lambda q:-ed[q]+rg_.random()*1.2)
for i_,j_ in ci:
    x_,z_=float(X[i_,j_]),float(Z[i_,j_]);r_=float(np.clip(ed[i_,j_]/4.6,.42,1.25))
    if all((x_-g[0])**2+(z_-g[1])**2>(3.6*(r_+g[2])+1.2)**2 for g in guglie):guglie.append([round(x_,1),round(z_,1),round(r_,2),int(rg_.integers(0,360))])
print('guglie',len(guglie))
erba=np.clip(ss((H-2.0)/1.3)*ss((1.0-sl)/.35)*(1-sent*1.2)*(.5+.5*ss((n2+.4)/.6))*(1-vul)*(1-gr*.85*sulg),0,1)
for k_,r_ in dict(piazza=17,faro=9,casa=5).items():erba*=1-m.R(*P[k_],r_,6)*.85
m.save([sent,np.clip(piaz+citta,0,1),np.clip(sulg*.45*(1-gr)+ok*ss((H-6)/4)*.4,0,1),erba],[gr*sulg*.6,np.zeros_like(H),np.zeros_like(H),ss((n1+.25)/.6)*.8],dict(foglia=64,guglie=guglie,vulcano=[1330,420,238,292],_aperto=ndi.gaussian_filter(ss((-H-1.5)/8).astype(np.float32),6)*(1-.6*m.R(*P['molo'],30,40)),luoghi={k_:[q[0],q[1],m.hh(*q)] for k_,q in P.items()},ponti=[],campi=[],strade=[[list(map(float,w)) for w in q[::4]] for q in roads]))
preview(m,'/tmp/arci.jpg',[(sent,(90,140,175)),(citta,(200,160,90)),(vul*(H>0)*.7,(30,30,40))],P,1300)
print('max',m.h.max(),{k_:round(m.hh(*q),1) for k_,q in P.items()})
