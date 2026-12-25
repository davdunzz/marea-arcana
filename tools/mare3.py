"""Modelli del Libro Terzo: tartaruga, tentacoli, relitti, palafitte, campanile, fornace."""
import sys,os,math,numpy as np
from kit import *
from bestie import griglia,tubo,rum,pezzo
R_='/home/claude/marea-arcana/assets/models/';O=R_+'arcipelago/';os.makedirs(O,exist_ok=True)
def ell(f=lambda P,u,v:P,nu=40,nv=26,uv=(4,2),r=(1,1,1)):
    def g(u,v):
        a=u*6.28318;p=v*3.14159;P=np.stack([np.cos(a)*np.sin(p)*r[0],np.cos(p)*r[1],np.sin(a)*np.sin(p)*r[2]],1);return f(P,u,v)
    return griglia(g,nu,nv,uv)
# ---------- la tartaruga: testa (con bocca e palpebre), collo, pinne. Guarda verso +z
def cranio(P,u,v):
    x,y,z=P.T;z2=z/13.;Q=P.copy();Q[:,0]*=1-.30*np.clip(z2,0,1)**1.6;Q[:,1]*=1-.22*np.clip(z2,0,1)**2;Q[:,1]+=np.where(y>0,1.2*np.exp(-((z2-.15)/.35)**2),0)
    Q[:,1]-=2.6*np.exp(-((z2-1.02)/.20)**2)*np.exp(-(x/2.6)**2)            # il becco
    oc=np.exp(-((np.abs(x)-6.2)/1.6)**2-((z-3.6)/2.6)**2-((y-1.7)/1.9)**2);Q[:,0]-=np.sign(x)*oc*1.5
    ar=np.exp(-((np.abs(x)-5.2)/2.2)**2-((z-3.0)/4.4)**2-((y-4.4)/1.3)**2);Q[:,1]+=ar*1.3;Q[:,0]+=np.sign(x)*ar*.7
    return Q+rum(P,.16,.55)[:,None]*np.array([1,1,1])*np.clip(1-z2*.5,0,1)[:,None]+rum(P,.07,1.6)[:,None]
t=pezzo('testa',('scaglie',ell(cranio,64,40,(9,5),(7.4,6.4,13.0))))
t.raw('scaglie',*ell(lambda P,u,v:P*np.array([1-.0,1,1])+np.array([0,-4.3,1.6]),30,16,(6,3),(5.6,1.5,10.0)))
for s in(-1,1):t.raw('occhio_tart',*ell(lambda P,u,v,s=s:P+np.array([5.35*s,1.75,3.7]),20,14,(1,1),(1.55,1.75,1.75)))
pal=[]
for s,n in((-1,'palpebra_r'),(1,'palpebra_l')):
    pal.append((pezzo(n,('scaglie',griglia(lambda u,v:np.stack([np.cos(u*6.28318)*np.sin(v*1.75)*2.0,np.cos(v*1.75)*1.86,np.sin(u*6.28318)*np.sin(v*1.75)*2.0],1),24,9,(3,1)))),T(5.32*s,1.75,3.7)))
col=pezzo('collo',('scaglie',tubo([[0,-9,-30],[0,-5.2,-20],[0,-1.6,-10],[0,-.6,-1]],[8.4,7.0,5.8,5.3],34,.86,9)))
def pinna(l,w,sp,cur):
    def f(u,v):
        a=u*6.28318;k=v;c=np.sin(np.clip(k*1.04,0,1)*3.14159)**.55*w*(1-.35*k);x=np.cos(a)*c+cur*k**1.7*l*.35;y=np.sin(a)*sp*(1-.75*k)*np.clip(np.sin(np.clip(k,0.02,1)*3.14159)+.25*(1-k),0,1);return np.stack([x,y+np.sin(k*2.2)*2.0,k*l],1)+rum(np.stack([x,y,k*l],1),.10,.5)[:,None]
    return griglia(f,30,30,(4,7))
pa=pezzo('pinna_a',('scaglie',pinna(58,12.5,3.0,1)));pp=pezzo('pinna_p',('scaglie',pinna(30,9.5,2.6,.5)));co=pezzo('coda',('scaglie',tubo([[0,0,0],[0,-.5,9],[0,-1.6,17]],[4.0,2.4,.2],14,.7,3)))
write(O+'tartaruga.glb',[t,*pal,col,pa,pp,co]);print('tartaruga',sum((x[0] if isinstance(x,tuple) else x).tris() for x in[t,*pal,col,pa,pp,co]))
# ---------- tentacolo: dritto lungo +y, lo piega lo shader. Colore ai vertici: r=altezza 0-1
def ten(u,v):
    a=u*6.28318;k=v[...];y=(1-v)*18.;r=np.interp(1-v,[0,.06,.3,.7,.95,1],[1.35,1.22,.92,.46,.14,.01]);return np.stack([np.cos(a)*r,y,np.sin(a)*r*(1-.18*np.clip(np.sin(a),0,1))],1)
te=pezzo('tentacolo',('muta',griglia(ten,20,46,(3,9))))
for k in range(26):
    y=.8+k*.64;r=np.interp(y/18,[0,.06,.3,.7,.95,1],[1.35,1.22,.92,.46,.14,.01])
    for s in(-1,1):
        q=r*.34*(1-.25*(k%2));c=np.array([s*r*.38,y,r*.80]);te.raw('ventosa',*griglia(lambda u,v,c=c,q=q:np.stack([c[0]+np.cos(u*6.2832)*q*np.interp(v,[0,.45,.8,1],[1,1.05,.55,.02]),c[1]+np.sin(u*6.2832)*q*np.interp(v,[0,.45,.8,1],[1,1.05,.55,.02]),c[2]+q*np.interp(v,[0,.45,.8,1],[-.35,.45,.38,.10])],1),9,4,(1,1)))
write(O+'tentacolo.glb',[te]);print('tentacolo',te.tris())
def mant(P,u,v):
    x,y,z=P.T;k=(y/11+1)/2;Q=P.copy();s=np.interp(k,[0,.18,.42,.72,1],[1.25,1.02,.82,1.05,.55]);Q[:,0]*=s;Q[:,2]*=s;Q[:,1]+=np.where(y>0,y*.18,0)-1.5*np.exp(-((k-.3)/.1)**2);Q[:,2]-=np.clip(k-.4,0,1)**1.6*9
    oc=np.exp(-((np.abs(x)-5.2)/2.0)**2-((k-.32)/.09)**2)*(z>0);Q[:,2]+=oc*1.6;return Q+rum(P,.28,.32)[:,None]+rum(P,.10,1.1)[:,None]
mu=pezzo('testa',('muta',ell(mant,60,44,(8,6),(8.6,11.,8.2))));oc=[]
for s in(-1,1):oc.append((pezzo('occhio_'+('l' if s>0 else 'r'),('occhio_muta',ell(nu=22,nv=16,uv=(1,1),r=(1.75,1.55,1.3)))),T(4.6*s,-3.6,7.2,s*18)))
write(O+'muta.glb',[mu,*oc]);print('muta',mu.tris())
# ---------- relitti: il veliero spezzato in due, senza vele intere
P_=load(R_+'oggetti/veliero.glb')
for n,f in(('prua',lambda c:c[:,2]>-1.5+.8*np.sin(c[:,0]*2.1)+.5*np.sin(c[:,1]*3.3)),('poppa',lambda c:c[:,2]<=-1.5+.8*np.sin(c[:,0]*2.1)+.5*np.sin(c[:,1]*3.3))):
    m=Mesh(n);r=np.random.default_rng(4)
    for(nn,mn,P,N,U,I,c) in P_:
        T3=np.asarray(I).reshape(-1,3);ce=np.asarray(P)[T3].mean(1);k=f(ce)
        if mn=='Fabric':k&=(r.random(len(k))>.42)&(ce[:,1]<14)
        if mn in('DarkRed',):k&=False
        if ((ce[:,1]>13)&(mn!='Fabric')).any():k&=~(ce[:,1]>13.5)
        if k.any():m.colors.setdefault(mn,c);m.raw(mn,P,N,U,T3[k])
    V=np.concatenate([a[0] for l in m.p.values() for a in l]);b=[V.min(0),V.max(0)];m.colbox(6.0,4.6,b[1][2]-max(b[0][2],-17) if n=='prua' else 15.5,T(0,.2,(5.2 if n=='prua' else -9.2)));write(O+f'relitto_{n}.glb',[m]);print(n,m.tris(),b[0].round(1),b[1].round(1))
# ---------- palafitta: assito 9x11 su pali, con scaletta e ringhiera
r=np.random.default_rng(9);m=Mesh('palafitta')
for k in range(18):m.box('legnoC',.46,.10,11+r.uniform(-.25,.25),T(-4.25+k*.5,-.10+r.uniform(-.015,.015),r.uniform(-.1,.1),r.uniform(-.6,.6)),.6)
for z in(-4.6,-1.5,1.5,4.6):m.box('legnoS',9.3,.20,.22,T(0,-.32,z),.5)
for x in(-4.3,0,4.3):
    for z in(-5,0,5):m.cyl('legnoS',.17,7.6 if (abs(x)<1 or z) else 7.6,9,T(x+r.normal(0,.05),-7.4,z,0,1,r.normal(0,1.2),r.normal(0,1.2)),.6,r2=.14)
for x,z0,z1 in((-4.4,-5.2,5.2),(4.4,-5.2,5.2)):
    for z in np.linspace(z0,z1,6):m.box('legnoS',.10,1.0,.10,T(x,0,z),.6)
    m.box('legnoS',.09,.09,z1-z0,T(x,.95,(z0+z1)/2),.6);m.box('legnoS',.06,.06,z1-z0,T(x,.5,(z0+z1)/2),.6);m.colbox(.14,1.05,z1-z0,T(x,0,(z0+z1)/2))
for x0,x1 in((-4.4,-1.1),(1.1,4.4)):
    for x in np.linspace(x0,x1,3):m.box('legnoS',.10,1.0,.10,T(x,0,-5.3),.6)
    m.box('legnoS',x1-x0,.09,.09,T((x0+x1)/2,.95,-5.3),.6);m.colbox(x1-x0,1.05,.14,T((x0+x1)/2,0,-5.3))
m.colbox(9.2,.34,11.1,T(0,-.34,0))
for k in range(12):m.box('legnoC',1.7,.08,.34,T(0,-.14-k*.24,5.75+k*.36),.6)
for s in(-1,1):m.box('legnoS',.10,.16,5.2,T(s*.85,-1.62,7.75,0,1,33.5),.6)
m.colmesh([[-.9,-.05,5.5],[.9,-.05,5.5],[.9,-2.95,9.9],[-.9,-2.95,9.9]],[0,1,2,0,2,3,0,2,1,0,3,2]);write(O+'palafitta.glb',[m]);print('palafitta',m.tris())
# ---------- campanile sommerso: tronco quadro, loggia con archi, cuspide
m=Mesh('campanile');M=T();w=5.2
for k,(y,h_,s_) in enumerate(((-1.5,8.5,1.0),(7.0,.45,1.12),(7.45,3.6,.96))):
    if k<2:m.box('pietraC',w*s_,h_,w*s_,T(0,y,0),.35);m.colbox(w*s_,h_,w*s_,T(0,y,0))
for sx in(-1,1):
    for sz in(-1,1):m.box('pietraC',1.15,3.9,1.15,T(sx*1.95,7.45,sz*1.95),.35);m.colbox(1.15,3.9,1.15,T(sx*1.95,7.45,sz*1.95))
for a in range(4):
    for k in range(9):
        t0,t1=math.pi*k/9,math.pi*(k+1)/9;ri,re=1.37,1.62;Q=T(0,0,0,a*90);p=lambda t,r_,z:np.array([math.cos(t)*r_,9.55+math.sin(t)*r_*.95,z]);q=Mesh();q.quad('pietraC',p(t0,re,2.5),p(t1,re,2.5),p(t1,ri,2.5),p(t0,ri,2.5),.4,two=True);q.quad('pietraC',p(t0,ri,2.5),p(t1,ri,2.5),p(t1,ri,1.4),p(t0,ri,1.4),.4,two=True);m.add(q,Q)
        x0,x1=math.cos(t0)*re,math.cos(t1)*re;q=Mesh();q.quad('pietraC',(x0,9.55+math.sin(t0)*re*.95,2.5),(x1,9.55+math.sin(t1)*re*.95,2.5),(x1,11.4,2.5),(x0,11.4,2.5),.4,two=True);m.add(q,Q)
m.box('pietraC',w*1.14,.5,w*1.14,T(0,11.35,0),.35);m.colbox(w*1.14,.5,w*1.14,T(0,11.35,0));m.lathe('TegoleBlu',[(3.9,0),(2.1,2.6),(.9,5.4),(.05,8.2)],4,T(0,11.8,0,45),.35,smooth=False);m.lathe('fibbia',[(.05,8.0),(.22,8.3),(.08,8.6),(.02,9.6)],8,T(0,11.8,0))
for k in range(3):m.box('nero',.7,1.9,.08,T(0,1.0+k*2.4,w/2+.01),1)
write(O+'campanile.glb',[m]);print('campanile',m.tris())
# ---------- fornace del vetro: forno a cupola, bocca accesa, camino
m=Mesh('fornace');m.lathe('MI_Brick',[(2.5,0),(2.55,1.0),(2.35,1.8),(1.75,2.6),(.85,3.05),(.55,3.1),(.5,5.4),(.62,5.45),(.62,5.7),(.36,5.7),(.36,5.2)],22,uv=.45);m.colcyl(2.5,3.0);m.box('MI_Brick',2.0,1.9,.7,T(0,0,2.35),.5);m.colbox(2.0,1.9,.7,T(0,0,2.35))
m.quad('brace',(-.62,.45,2.712),(.62,.45,2.712),(.62,1.35,2.712),(-.62,1.35,2.712));m.box('nero',1.5,.09,.5,T(0,.35,2.85),1)
for k in range(7):a=math.pi*k/6;m.box('pietraC',.26,.34,.24,T(math.cos(a)*.78,.98+math.sin(a)*.62,2.70,0,1,0,math.degrees(a)-90),.6)
write(O+'fornace.glb',[m]);print('fornace',m.tris())
