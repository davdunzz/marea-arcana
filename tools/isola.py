"""Scoglio di Nessuno: l'isola del prologo (1 km, 1 m per punto)."""
from mappa import *
m=Mappa(1025,1.0,'/home/claude/marea-arcana/assets/world/isola');X,Z=m.X,m.Z
wx=m.noise(1/140,4,seed=3)*46;wz=m.noise(1/140,4,seed=9)*46
x=X+wx;z=Z+wz
def el(cx,cz,rx,rz,a=0):
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a));dx,dz=x-cx,z-cz;return 1-np.sqrt(((dx*c+dz*s)/rx)**2+((-dx*s+dz*c)/rz)**2)
L=np.maximum.reduce([el(0,10,235,215),el(20,-205,75,95),el(-175,-10,105,130),el(165,40,110,130),el(150,-140,85,90)])
L=np.minimum(L,el(248,122,62,46,30)*-1+.02) # caletta di Tobia
L=np.minimum(L,-el(-60,268,95,42)+.05) # baia del naufragio
land=L>0;din=m.dist(~land);dout=m.dist(land)
h=np.where(land,ss(din/42)*4.2+ss((din-25)/120)*13,-ss(dout/150)*26-dout*.03-ss(dout/10)*.6)
h+=np.where(land,ss((din-20)/60),0)*(m.noise(1/95,5,seed=21)*9+m.noise(1/30,3,seed=5)*1.6)
h+=m.R(-25,-15,45,120)*30+m.R(-10,-40,20,70)*12*(1+m.noise(1/40,4,seed=8)*.5)
# scogliere a nord e a ovest
cl=np.clip(ss((-Z-60)/90)+ss((-X-120)/70)*.7,0,1)*land
h+=cl*ss(din/13)*(17+m.noise(1/60,4,seed=31)*9)
h+=m.R(130,-130,34,34)*17*land
m.h=h.astype(np.float32);m.erode(ss((h-3)/10)*.8,160000,4,1.0);m.thermal(np.where(cl>.2,3.2,1.1),12)
P=dict(inizio=(12,226),relitto=(-52,206),rune=(-128,138),tempio=(-22,2),rovi=(-190,-12),vento=(132,-132),faro=(22,-222),tobia=(168,92),caletta=(206,132),falo=(158,104),varco=(120,470))
m.flat(*P['tobia'],15,16,4.6);m.flat(*P['rune'],13,14);m.flat(*P['tempio'],24,20);m.flat(*P['rovi'],24,16);m.flat(*P['vento'],15,12);m.flat(*P['faro'],15,12);m.flat(*P['relitto'],8,14,1.3,.6)
rough=ss((m.slope(2)-.35)/.5)*6
roads=[]
for a,b in [('inizio','relitto'),('relitto','rune'),('rune','rovi'),('rune','tempio'),('inizio','tobia'),('tobia','tempio'),('rovi','tempio'),('tempio','vento'),('vento','faro'),('tempio','faro'),('tobia','caletta'),('vento','tobia')]:
    r=m.route(P[a],P[b],5,avoid=rough);roads.append(r)
strada=np.full_like(m.h,1e3)
for r in roads:p,d=m.carve(r,1.3,5.5,.9,9);strada=np.minimum(strada,d)
m.h+=(ss((m.h-1.5)/3)*ss((strada-3)/8)*m.noise(1/7,2,seed=77)*.22).astype(np.float32)
sl=m.slope(1);H=m.h;n1=m.noise(1/38,4,seed=61);n2=m.noise(1/13,3,seed=62)
sent=ss(1-(strada-1.1+n2*.8)/1.6)*(H>1)
bosco=np.clip(ss((n1+.12)/.35)*ss((H-4.5)/4)*ss((1.0-sl)/.4)+.12*ss((H-5)/3),0,1)
vuoto=np.ones_like(H)
for k,r in dict(inizio=15,relitto=18,rune=17,tempio=30,rovi=27,vento=22,faro=22,tobia=22,caletta=18).items():vuoto*=1-m.R(*P[k],r,7)
lib=ss((strada-3.0)/2)*vuoto;ok=lib*(H>3.2)*ss((1.05-sl)/.3)
print('pini',m.scatter('pino1',bosco*ok*.42,6.8,1,.55,.95),m.scatter('pino2',bosco*ok*.42,6.4,2,.6,1.05),m.scatter('pino3',bosco*ok*.4+ok*.05,6,3,.6,1.2))
m.scatter('secco2',ok*(1-bosco)*.06,8,4,.5,.9);m.scatter('quercia3',ok*ss((n1+.3)/.3)*(1-bosco)*.10*(H>6),9,5,.45,.75)
m.scatter('cespuglio1',ok*.16,4.5,6,.7,1.3);m.scatter('cespuglio3',ss((strada-2)/2)*vuoto*(H>2.6)*ss((1.2-sl)/.4)*.2,4,7,.8,1.7)
m.scatter('felce',ok*bosco*.6,2.6,8,.9,1.7)
roc=ss((sl-.45)/.5)*(H>-6)*lib;riva=ss(1-np.abs(H-.3)/2.4)*lib
for i,k in enumerate('ABCDE'):
    m.scatter('roccia'+k,roc*.10+riva*.035+ok*.012,7,20+i,.6,2.2,sink=.25)
for i,k in enumerate(['scogliaA','scogliaB','scogliaC']):
    m.scatter(k,cl*ss((sl-.9)/.6)*.30*lib*(H>-3),15,30+i,.7,1.5,sink=1.6)
m.scatter('scogliaB',ss(1-np.abs(H+4)/3)*(np.hypot(X-120,Z-330)>120)*.05*ss((H+8)/2),17,40,.6,1.7,sink=1.0)
m.scatter('tronco',ok*bosco*.03,7,50,.7,1.2)
erba=np.clip(ss((H-2.4)/1.4)*ss((1.0-sl)/.35)*(1-sent*1.2)*(.55+.45*ss((n2+.4)/.6))*(1-bosco*.35),0,1)
for k,r in dict(tempio=17,rune=8,faro=9).items():erba*=1-m.R(*P[k],r,6)*.85
m.save([sent,m.R(*P['tempio'],18,6)*.9+m.R(*P['rune'],8,4)*.8+m.R(*P['faro'],10,4)*.9,bosco*.9,erba],[np.zeros_like(H),np.zeros_like(H),np.zeros_like(H),ss((n1+.3)/.8)*.6],dict(foglia=32,_aperto=ndi.gaussian_filter(ss((-H-1.5)/7).astype(np.float32),12)*(1-.6*m.R(*P['caletta'],26,30)),luoghi={k:[v[0],v[1],m.hh(*v)] for k,v in P.items()},strade=[[[round(float(a),1),round(float(b),1)] for a,b in r[::2]] for r in roads]))
preview(m,'/tmp/isola.jpg',[(sent,(90,140,175)),(bosco*.5,(40,80,40))],P)
print('max',m.h.max(),{k:round(m.hh(*v),1) for k,v in P.items()})
