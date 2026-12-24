"""Brumaria: il continente (4 km x 4 km, 2 m per punto)."""
from mappa import *
m=Mappa(2049,2.0,'/home/claude/marea-arcana/assets/world/brumaria');X,Z=m.X,m.Z
P=dict(arrivo=(-330,1640),portolume=(-250,1090),molo=(-268,1215),faro=(-20,1300),colledoro=(-110,560),mulino=(30,470),bivio=(-60,250),
 selva=(-1040,330),caccia=(-760,420),cerchio=(-1230,60),madre=(-1130,470),fonte=(-880,40),
 fangombra=(1010,640),strega=(1090,560),ninfee=(930,760),
 ambra=(560,20),rovine=(690,-190),
 brinalba=(960,-1010),monastero=(890,-760),drago=(1090,-1090),campo=(620,-560),
 lago=(-300,-230),isolotto=(-330,-250),borgosalice=(-420,-850),cancello=(-640,-1130),astralba=(-800,-1330),
 naufragio=(-1330,980),isola1=(1290,1380),isola2=(-1640,-560),isola3=(420,1720))
wx=m.noise(1/520,5,seed=11)*170;wz=m.noise(1/520,5,seed=12)*170;x=X+wx;z=Z+wz
def el(cx,cz,rx,rz,a=0,X=x,Z=z):
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a));dx,dz=X-cx,Z-cz;return 1-np.sqrt(((dx*c+dz*s)/rx)**2+((-dx*s+dz*c)/rz)**2)
def R(k,r,f):return m.R(*P[k],r,f)
L=np.maximum.reduce([el(0,150,1250,900),el(-900,250,800,650),el(900,-150,850,900),el(850,-900,720,620),el(-450,-850,620,620),el(950,650,620,560),
  el(*P['isola1'],130,100,30),el(*P['isola2'],110,150,20),el(*P['isola3'],120,80),el(-1250,900,330,260,25)])
L=np.minimum(L,-el(-290,1420,330,300)+.03) # baia di Portolume
L=np.maximum(L,el(-20,1290,110,120)+.02) # promontorio del faro
L=np.maximum(L,el(*P['astralba'],175,165,X=X+wx*.12,Z=Z+wz*.12))
land=L>0;din=m.dist(~land);dout=m.dist(land)
swn=m.noise(1/260,4,seed=91)*150;swd=np.hypot(X-1000,(Z-660)*1.12)+swn;sw=ss(1-(swd-300)/170);mt=np.clip(m.R(950,-1000,330,520)+m.R(620,-900,120,300)*.5,0,1);col=np.clip(m.R(-60,520,420,300),0,1);sel=np.clip(m.R(-1040,260,480,220),0,1);amb=np.clip(m.R(600,-120,330,220),0,1)
hl=m.noise(1/620,5,seed=21);hm=m.noise(1/210,5,seed=22);hs_=m.noise(1/60,4,seed=23)
A=1-.45*col-.9*sw
h=ss(din/70)*5+ss((din-40)/260)*(20+26*A*np.clip(hl+.45,0,1.4)+11*A*hm+2.4*hs_*A)
h+=sel*ss(din/200)*(np.abs(hm)*20)+amb*ss(din/200)*(12+hm*14)
rd=m.noise(1/680,7,.5,seed=41,t=1,w=(wx*.4,wz*.4));rd2=m.noise(1/240,5,.5,seed=42,t=1)
h+=mt*ss(din/160)*(70+rd*330+rd2*50*mt)
h=h*(1-sw)+sw*np.where(land,.55+ss((din-10)/60)*.4+m.noise(1/70,4,seed=51)*3.4+m.noise(1/22,3,seed=52)*.5,h)
# scogliere a nord-ovest e a est
ang=m.noise(1/900,3,seed=61);cl=np.clip(ss((ang+.02)/.18)*(1-ss((Z-850)/200))*(1-sw)+ss((-Z-950)/250),0,1)
h+=cl*ss(din/22)*land*(16+hm*8)
h=np.where(land,h,-ss(dout/260)*42-dout*.035-ss(dout/16)*1.2)
# lago al livello del mare, collegato alla baia da un fiume navigabile
lag=np.maximum(el(P['lago'][0],P['lago'][1],250,190,15),el(-180,-120,150,120));lg=ss((lag+.35)/.35);h=h*(1-lg)+lg*np.where(lag>0,-ss(lag/.35)*13-.3,2.4*(1-ss((lag+.35)/.35)) )
fi=smooth([(-215,-60),(-190,60),(-250,190),(-330,330),(-390,470),(-360,640),(-420,790),(-440,930),(-400,1060),(-370,1190),(-340,1300)],1)
fp=resample(fi,2);im=np.zeros((m.n,m.n),bool);i,j=m.ix(fp[:,0],fp[:,1]);im[j.round().astype(int),i.round().astype(int)]=1;df=m.dist(im)
w=13+3*hs_;bank=ss(1-(df-w)/46);h=h*(1-bank)+bank*np.where(df<w,-4.2*ss((w-df)/7)-.2,np.minimum(h,1.2+ss((df-w)/46)*8))
m.h=h.astype(np.float32)
print('erosione');m.erode(np.clip(ss((m.h-6)/25)*(.35+.65*mt)*(1-.6*sel),0,1),900000,7,1.5)
m.thermal(np.where(mt>.3,1.35,np.where(cl>.3,2.8,.9)),14)
# rupe di Astralba, gola e ponte
ax,az=P['astralba'];d=np.hypot(X-ax+m.noise(1/50,4,seed=71)*16,Z-az+m.noise(1/50,4,seed=72)*16);k=ss(1-(d-112)/26);m.h=np.where(d<150,m.h*(1-k)+(92+hs_*1.2)*k,m.h).astype(np.float32)
gx,gz=P['cancello'];m.flat(gx,gz,34,60,90)
ux,uz=ax-gx,az-gz;l=math.hypot(ux,uz);ux/=l;uz/=l
t=(X-gx)*ux+(Z-gz)*uz;s_=(X-gx)*-uz+(Z-gz)*ux
go=ss(1-np.abs(t-88)/34)*ss(1-(np.abs(s_)-260)/120);m.h=(m.h*(1-go)+np.minimum(m.h,6+np.abs(s_)*.02+hs_*3)*go).astype(np.float32)
m.flat(ax,az,96,12,92.0)
# spianate dei paesi
m.flat(*P['portolume'],92,80,6.5,.93);m.flat(-262,1190,46,30,2.2,.95);m.flat(*P['faro'],18,26);m.flat(*P['colledoro'],78,90,k=.9);m.flat(*P['mulino'],22,40)
m.flat(*P['borgosalice'],88,90,62,.93);m.flat(*P['rovine'],62,60,k=.9);m.flat(*P['monastero'],48,56);m.flat(*P['drago'],62,60);m.flat(*P['cerchio'],26,30);m.flat(*P['madre'],58,50);m.flat(*P['fonte'],20,24);m.flat(*P['caccia'],16,20);m.flat(*P['strega'],14,12,1.7);m.flat(*P['campo'],16,20);m.flat(*P['isolotto'],16,24,2.4);m.flat(*P['naufragio'],12,20)
rough=ss((m.slope(1)-.4)/.6)*8;roads=[]
rt=[('molo','portolume'),('portolume','faro'),('portolume','colledoro'),('colledoro','mulino'),('colledoro','bivio'),('colledoro','caccia'),('caccia','madre'),('madre','cerchio'),('cerchio','fonte'),('fonte','bivio'),('bivio','ambra'),('ambra','rovine'),('ambra','strega'),('mulino','strega'),('rovine','campo'),('campo','monastero'),('monastero','drago'),('bivio','borgosalice'),('borgosalice','cancello'),('caccia','naufragio')]
for a,b in rt:roads.append(m.route(P[a],P[b],8,avoid=rough))
strada=np.full_like(m.h,1e3);ponti=[]
for r,(a,b) in zip(roads,rt):
    p=resample(r,2);y=m.at(m.h,p[:,0],p[:,1]);wt=y<.35 # attraversamenti: serve un ponte
    lb,n=ndi.label(ndi.binary_closing(wt,iterations=4))
    seg=[]
    for q in range(1,n+1):
        ii=np.where(lb==q)[0]
        if len(ii)*2>8 and ii[0]>4 and ii[-1]<len(p)-5 and 'strega' not in(a,b):i0,i1=max(ii[0]-4,0),min(ii[-1]+4,len(p)-1);seg.append((i0,i1));ponti.append([*map(float,p[i0]),*map(float,p[i1]),a+'-'+b])
    keep=m.h.copy();q,d=m.carve(r,2.1,9,1.3 if 'strega' not in(a,b) else .75,18)
    for i0,i1 in seg:
        c=p[(i0+i1)//2];rr=np.hypot(*(p[i1]-p[i0]))/2-3;mk=m.R(*c,max(rr,3),4);m.h=(m.h*(1-mk)+keep*mk).astype(np.float32)
    strada=np.minimum(strada,d)
print('ponti',ponti)
m.h+=(ss((m.h-2)/4)*ss((strada-4)/12)*m.noise(1/9,2,seed=77)*.25).astype(np.float32)
sl=m.slope(1);H=m.h;n1=m.noise(1/90,4,seed=161);n2=m.noise(1/24,3,seed=162);n3=m.noise(1/260,3,seed=163)
sent=ss(1-(strada-1.9+n2*1.0)/2.2)*(H>.6)
# biomi: r autunno, g palude, b neve, a erica/fiori
neve=np.clip(ss((H-150+n1*35)/60)+m.R(950,-1020,330,260)*ss((H-105+n1*20)/50),0,1)
aut=np.clip(m.R(590,-110,330,190)+.0,0,1);pal=ss(1-(swd-290)/130);fio=ss((n3+.05)/.25)*(1-pal)
vuoto=np.ones_like(H)
for k,r in dict(portolume=132,molo=66,faro=26,colledoro=104,mulino=34,cerchio=30,madre=52,fonte=22,caccia=20,strega=17,rovine=66,monastero=50,drago=66,borgosalice=122,cancello=40,astralba=112,campo=16,isolotto=14).items():vuoto*=1-m.R(*P[k],r,14)
campi=np.zeros_like(H)
CAMPI=[(-205,470,70,44,12),(-10,620,60,46,-8),(110,545,56,60,20),(-190,690,64,40,-15),(60,360,60,44,30),(-250,380,40,44,8)]
for cx,cz,a,b,g in CAMPI:
    c,s=math.cos(math.radians(g)),math.sin(math.radians(g));u=(X-cx)*c+(Z-cz)*s;v=-(X-cx)*s+(Z-cz)*c;q=ss((a/2-np.abs(u))/3)*ss((b/2-np.abs(v))/3);campi=np.maximum(campi,q)
vuoto*=1-campi
lib=ss((strada-4.5)/3)*vuoto;alto=ss((235-H)/40)
bosco=np.clip(sel*ss((n1+.55)/.3)+ss((n1+n3*.9-.10)/.22)*(1-col*.75)*(1-pal)*(1-.25*aut)+aut*ss((n1+.25)/.3)*.8,0,1)*(H>4)
ok=lib*(H>3.4)*ss((.95-sl)/.3)*alto;con=np.clip(ss((H-75+n1*30)/50)+mt*.8,0,1) # conifere in quota
lat=ok*bosco*(1-con)*(1-pal)
n={}
n['quercia']=m.scatter('quercia1',lat*(1-aut)*.5,10,1,.7,1.25)+m.scatter('quercia2',lat*(1-aut)*(.12+.5*sel),17,2,.6,1.05)+m.scatter('quercia3',lat*(1-aut)*.35,10,3,.6,1.2)
n['frassino']=m.scatter('frassino1',lat*(1-aut)*.28,11,4,.6,1.15)+m.scatter('frassino2',lat*(1-aut)*.12,16,5,.6,1.1)
bet=ss((m.noise(1/160,3,seed=170)-.12)/.15)
n['betulla']=m.scatter('betulla1',lat*bet*(1-aut)*.7,8,6,.7,1.2)+m.scatter('betulla2',lat*bet*(1-aut)*.3,11,7,.7,1.1)
n['autunno']=m.scatter('quercia1#a',lat*aut*.6,10,8,.7,1.25)+m.scatter('frassino1#a',lat*aut*.45,11,9,.6,1.15)+m.scatter('betulla1#a',lat*aut*.6,9,10,.7,1.25)+m.scatter('quercia2#a',lat*aut*.2,19,11,.5,.9)
pinz=ok*np.clip(con*(bosco*.9+.25*ss((n1+.2)/.4))+bosco*sel*.18,0,1)*(1-pal)
n['pino']=m.scatter('pino1',pinz*.55*(1-neve),8.5,12,.7,1.25)+m.scatter('pino2',pinz*.5*(1-neve),8,13,.7,1.25)+m.scatter('pino3',pinz*.35*(1-neve),8,14,.6,1.2)
n['neve']=m.scatter('pino1#n',pinz*.55*neve,9,15,.6,1.15)+m.scatter('pino2#n',pinz*.45*neve,9,16,.6,1.15)+m.scatter('pino3#n',pinz*.4*neve,8,17,.5,1.1)
umido=pal*lib*(H>.35)*(H<4.5)
n['palude']=m.scatter('salice1',umido*.5*ss((n1+.4)/.4),17,18,.55,.95)+m.scatter('secco1',umido*.35,14,19,.6,1.1)+m.scatter('secco2',umido*.3,13,20,.6,1.1)
riva_f=ss(1-np.abs(df-24)/9)*lib*(H>.6)*(1-pal);n['salici']=m.scatter('salice1',riva_f*.35,16,21,.45,.8)
sparsi=ok*(1-bosco)*(1-pal)*(1-con);n['sparsi']=m.scatter('quercia1',sparsi*.045*(1-aut),14,22,.8,1.3)+m.scatter('frassino1#a',sparsi*.05*aut,14,23,.8,1.2)+m.scatter('quercia3#a',sparsi*.05*aut,14,24,.8,1.2)
n['cesp']=m.scatter('cespuglio1',ok*(.10+.18*bosco)*(1-neve),7,25,.7,1.5)+m.scatter('cespuglio2',ok*(.08+.12*bosco)*(1-neve),8,26,.7,1.4)+m.scatter('cespuglio3',ok*.10*(1-neve)+riva_f*.3,7,27,.8,1.9)
n['felci']=m.scatter('felce',ok*bosco*(1-neve)*(.25+.5*sel),4.6,28,1.0,2.0)
n['funghi']=m.scatter('fungo',ok*np.clip(sel*bosco*.22+pal*.12,0,1)+umido*.10,8,29,.8,2.2)
roc=np.clip(ss((sl-.5)/.4)*.16+.012+mt*.05+ss(1-np.abs(H-.3)/2.5)*.03,0,1)*lib*(H>-4)*(1-pal*.7)
for i,k in enumerate('ABCDE'):n['r'+k]=m.scatter('roccia'+k,roc,13,40+i,.7,3.4,sink=.35)
sc=cl*ss((sl-1.0)/.5)*lib*(H>-4)+mt*ss((sl-1.0)/.4)*.35*lib
for i,k in enumerate(['scogliaA','scogliaB','scogliaC']):n['s'+k]=m.scatter(k,sc*.22,24,50+i,1.0,2.6,sink=2.6)
m.scatter('scogliaB',ss(1-np.abs(H+5)/4)*.05*ss((Z-700)/200)*(np.hypot(X+290,Z-1420)>330),40,60,.7,2.0,sink=1.5);m.scatter('tronco',ok*bosco*.03,13,61,.8,1.6)
m.scatter('grano',campi*ss((strada-3)/1)*(m.noise(1/30,2,seed=300)>-.9),.95,70,.85,1.2,sink=.05)
tot=sum(v for k,v in n.items() if k[0] not in 'rs' or k in('salici','sparsi'));print(n,'alberi',tot)
erba=np.clip(ss((H-2.6)/1.6)*ss((.95-sl)/.3)*(1-sent*1.3)*(.6+.4*ss((n2+.4)/.6))*(1-bosco*.45)*(1-neve)*(1-campi),0,1);erba=np.where(pal>.4,ss((H-.35)/.5)*.8*(1-sent),erba)
def via(c,x,z0,l,z1,f=5.):return ss(1-(np.abs(m.X-c[0]-x)-l)/f)*ss(1-(np.maximum(m.Z-c[1]-z1,c[1]+z0-m.Z))/f)
citta=np.maximum.reduce([m.R(*P['portolume'],27,13),via(P['portolume'],0,-93,9,92),m.R(-262,1190,30,14),m.R(*P['borgosalice'],25,12),via(P['borgosalice'],0,-62,8,64),m.R(*P['colledoro'],22,14)*.8,m.R(*P['astralba'],88,8),m.R(*P['cancello'],16,8)*.9,m.R(*P['monastero'],26,12)*.8,m.R(*P['rovine'],30,20)*.6])
cn=np.clip(citta*(.75+n2*.9),0,1)*(H>1.4);erba*=1-np.clip(citta*1.1,0,1)
m.save([np.clip(sent+campi*.0,0,1),np.maximum(cn,0),np.clip(bosco*.85+campi*0,0,1),erba],[aut,pal,neve,fio],dict(foglia=64,_campi=campi,_aperto=ndi.gaussian_filter((ss((-H-1.5)/8)*(1-lg)*(1-ss(1-(df-60)/60))).astype(np.float32),16),luoghi={k:[v[0],v[1],m.hh(*v)] for k,v in P.items()},ponti=ponti,campi=CAMPI,strade=[[[round(float(a),1),round(float(b),1)] for a,b in r[::4]] for r in roads]))
preview(m,'/tmp/bru.jpg',[(bosco*.55,(35,75,35)),(aut*.5*bosco,(40,110,215)),(pal*.5,(60,95,80)),(neve,(250,245,240)),(campi,(80,190,220)),(cn,(140,140,150)),(sent,(90,150,190))],P,1500)
print('max',m.h.max(),{k:round(m.hh(*v),1) for k,v in P.items()})
