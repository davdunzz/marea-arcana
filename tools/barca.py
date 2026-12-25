#!/usr/bin/env python3
# La barca del protagonista: scafo a fasciame, vela quadra con la spirale, prua arricciata.
import math,sys,os,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
from PIL import Image,ImageDraw,ImageFilter
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/assets/';O=R+'models/oggetti/'
Z0,LU=-2.9,6.2
def bb(s):return 1.08*(1-((s-.38)/.62)**2.4) if s>.38 else 1.08-.30*((.38-s)/.38)**2
def tp(s):return .60+(.65*((s-.35)/.65)**2.2 if s>.35 else .15*((.35-s)/.35)**2)
def bt(s):return -.42+(.17*((.3-s)/.3)**2 if s<.3 else 0)+(((s-.55)/.45)**2.6*1.25 if s>.55 else 0)
def P(s,u,d=0.):
    t=u*math.pi/2;b=max(bb(s)-d,.02);return [b*math.sin(t)**.7,bt(s)+d+(tp(s)-bt(s)-d)*(1-math.cos(t))**.9 if u>0 else bt(s)+d,Z0+LU*s]
m=Mesh('barca');NS=26;NU=9
CORDA=(.42,.31,.19,1);m.colors['paglia']=CORDA;m.colors['cordame']=CORDA;m.colors['stendA']=(.10,.27,.38,1)
def fascia(mat,a,b,c,d,s0,s1,k,gira):
    # quadrilatero con la venatura che corre lungo lo scafo, senza stacchi
    q=np.array([a,b,c,d],'f4');n=np.cross(q[1]-q[0],q[3]-q[0]);n=n/max(np.linalg.norm(n),1e-9);v=k*.31;uv=np.array([[s0*2.1+v,v],[s1*2.1+v,v],[s1*2.1+v,v+.10],[s0*2.1+v,v+.10]],'f4');I=[0,1,2,0,2,3]
    if gira:n=-n;I=[0,2,1,0,3,2]
    m.raw(mat,q,np.tile(n,(4,1)).astype('f4'),uv,np.array(I,'u4'))
for lato in(1,-1):
    f=lambda q:[q[0]*lato,q[1],q[2]]
    for i in range(NS):
        s0,s1=i/NS,(i+1)/NS
        for k in range(NU):
            u0,u1=k/NU,(k+1)/NU;e=.022 # ogni corso di fasciame sporge un poco su quello sotto
            a,b,c,d=P(s0,u0,-e),P(s1,u0,-e),P(s1,u1,0),P(s0,u1,0);fascia('stendA' if k==NU-1 else 'legnoC',f(a),f(b),f(c),f(d),s0,s1,k,lato>0)
            a,b,c,d=P(s0,u0,.05),P(s1,u0,.05),P(s1,u1,.05),P(s0,u1,.05);fascia('legnoC',f(a),f(b),f(c),f(d),s0,s1,k+3,lato<0)
    # bordo, listello d'oro, ordinate
    m.tube('legnoS',[f([P(s/20,1)[0]-.02,P(s/20,1)[1]+.02,P(s/20,1)[2]]) for s in range(21)],.055,6)
    m.tube('oroP',[f([P(s/20,(NU-1)/NU)[0]+.02,P(s/20,(NU-1)/NU)[1],P(s/20,(NU-1)/NU)[2]]) for s in range(20)],.016,5)
    for i in range(2,15,2):
        s=i/16;m.tube('legnoC',[f(P(s,.25+j*.75/6,.07)) for j in range(7)],.035,5)
# specchio di poppa
for k in range(NU):
    a,b=P(0,k/NU),P(0,(k+1)/NU);z=Z0
    for dz,rv in((-.0,0),(.05,1)):
        q=[[-a[0],a[1],z+dz],[a[0],a[1],z+dz],[b[0],b[1],z+dz],[-b[0],b[1],z+dz]];m.quad('legnoC',*(q[::-1] if not rv else q),uv=.5)
m.box('legnoS',1.7,.07,.12,T(0,tp(0)-.02,Z0+.02),.5)
# paiolato: tavole a -0.12
for j in range(-3,4):
    x=j*.25;zz=[z for z in np.linspace(-2.75,2.4,60) if True]
    ok=[]
    for z in zz:
        s=(z-Z0)/LU;y=-.12;r=(y-bt(s)-.05)/(tp(s)-bt(s)-.05)
        if r<=0:continue
        th=math.acos(max(1-r**(1/.9),0));ok.append(z) if (bb(s)-.05)*math.sin(th)**.7>abs(x)+.13 else None
    if ok:m.box('legnoC',.235,.035,max(ok)-min(ok),T(x,-.14,(max(ok)+min(ok))/2),.5)
# panche, base dell'albero, timone
for z,w in((-2.25,1.62),(-.15,1.98),(1.05,1.72)):
    m.box('legnoS',w,.055,.34,T(0,.27,z),.5)
    for x in(-w*.3,w*.3):m.box('legnoC',.07,.36,.28,T(x,-.1,z),.5)
m.cyl('legnoS',.085,5.25,10,T(0,-.15,1.05),.5,r2=.055);m.lathe('oroP',[(.0,.0),(.09,.04),(.10,.10),(.05,.17),(0,.2)],10,T(0,5.08,1.05))
m.tube('legnoS',[[0,.80,Z0-.10],[0,.86,Z0+.35],[.10,.80,Z0+1.05]],.035,6);m.box('legnoC',.06,1.15,.34,T(0,-.55,Z0-.18),.5)
for x in(-.05,.05):m.box('ferro',.02,.05,.3,T(x,.35,Z0-.1),.5)
# prua arricciata con lanterna
pr=[[0,.35,3.10],[0,.85,3.30],[0,1.30,3.44],[0,1.68,3.50]]+[[0,1.86+.24*math.sin(a),3.26+.24*math.cos(a)*(1-(a/7)*.0)] for a in np.linspace(0,1,2)]
c=[];r=.27
for a in np.linspace(-.2,2*math.pi*1.15,22):rr=r*(1-a/9.5);c.append([0,1.72+rr*math.sin(a),3.22+rr*math.cos(a)])
m.tube('legnoS',[[0,-.02,2.72],[0,.40,3.10],[0,.85,3.30],[0,1.30,3.43]]+c,.075,7,r2=.035)
m.lathe('ferro',[(.0,.34),(.05,.31),(.11,.25),(.10,.235)],8,T(0,1.02,3.62));m.lathe('lampada',[(.055,.06),(.075,.12),(.07,.20),(.05,.235)],8,T(0,1.02,3.62));m.lathe('ferro',[(0,0),(.10,.01),(.10,.045),(.06,.06)],8,T(0,1.02,3.62));m.tube('ferro',[[0,1.36,3.62],[0,1.45,3.60],[0,1.47,3.47]],.012,5)
# corda arrotolata e cime
for k in range(4):m.tube('paglia',[[.42+(.20-k*.012)*math.cos(a),-.09+k*.035,1.75+(.20-k*.012)*math.sin(a)] for a in np.linspace(0,2*math.pi,15)],.02,5)
for x in(-1,1):
    m.cima([[0,4.95,1.05],[x*1.02,.70,-.55]],.008);m.tube('ferro',[[x*1.02,.72,-.55],[x*1.02,.56,-.55]],.03,5)
m.cima([[0,4.95,1.05],[0,1.40,3.40]],.008)
write(O+'barca.glb',[m]);print('barca',m.tris())
# ---------- vela, con il perno sull'albero
v=Mesh('vela');v.colors['paglia']=CORDA;v.colors['cordame']=CORDA;W,H,Y0=3.5,2.5,2.35;nx,ny=14,10
def q(i,j):
    a,b=i/nx*2-1,j/ny;l=W/2*(.93+.07*b);pan=.62*(1-a*a)*math.sin(math.pi*(.12+b*.80))**.8;return [a*l,Y0+H*b+.10*(1-b)*(a*a)*-1+.05*(1-b),.13+pan]
Pp,N,UV,I=[],[],[],[]
for j in range(ny+1):
    for i in range(nx+1):
        p=np.array(q(i,j));dx=np.array(q(min(i+1,nx),j))-np.array(q(max(i-1,0),j));dy=np.array(q(i,min(j+1,ny)))-np.array(q(i,max(j-1,0)));n=np.cross(dx,dy);Pp.append(p);N.append(n/np.linalg.norm(n));UV.append([i/nx,1-j/ny])
for j in range(ny):
    for i in range(nx):a=j*(nx+1)+i;I+=[a,a+1,a+nx+2,a,a+nx+2,a+nx+1]
v.raw('velaMarea',np.array(Pp,'f4'),np.array(N,'f4'),np.array(UV,'f4'),np.array(I,'u4'))
v.tube('legnoS',[[-W/2-.2,Y0+H+.05,.10],[0,Y0+H+.12,.12],[W/2+.2,Y0+H+.05,.10]],.05,7)
for x in(-1,1):v.cima([[x*W/2*.93,Y0-.05,.13],[x*.98,.66,-1.15]],.008)
for i in range(9):x=(i/8*2-1)*W/2*.98;v.tube('paglia',[[x,Y0+H-.06,.14],[x,Y0+H+.12,.16],[x,Y0+H+.13,.05],[x,Y0+H-.04,.06]],.014,4)
write(O+'barca_vela.glb',[v]);print('vela',v.tris())
# ---------- tela dipinta
S=1024;g=np.random.default_rng(3);b=np.zeros((S,S,3),'f4')+[226,212,182]
yy,xx=np.mgrid[0:S,0:S]
for k in range(0,8,2):
    x0=k*S/8+S/16;ma=(np.clip(1-np.abs(xx-x0-S/16)/(S/16)*1.02,0,1)>0).astype('f4')*.72;b=b*(1-ma[...,None])+np.array([46,92,122])*ma[...,None]
im=Image.fromarray(b.astype('u1')).convert('RGB');d=ImageDraw.Draw(im,'RGBA')
d.ellipse([S/2-210,S/2-210,S/2+210,S/2+210],fill=(226,212,182,255));pt=[]
for a in np.linspace(0,2*math.pi*2.6,400):r=16+a*10.6;pt.append((S/2+r*math.cos(a),S/2+r*math.sin(a)))
for w,cc in((34,(178,120,44,255)),(20,(212,154,66,255))):d.line(pt,fill=cc,width=w,joint='curve')
d.ellipse([S/2-200,S/2-200,S/2+200,S/2+200],outline=(46,92,122,255),width=10)
for k in range(1,8):d.line([(k*S/8,0),(k*S/8,S)],fill=(90,78,60,70),width=3)
for k in(S*.18,S*.36):d.line([(0,k),(S,k)],fill=(90,78,60,80),width=5)
n=np.asarray(Image.fromarray((g.random((64,64))*255).astype('u1')).resize((S,S),3),'f4')/255-.5;n2=g.random((S,S)).astype('f4')-.5;a=np.asarray(im,'f4')*(1+n[...,None]*.22+n2[...,None]*.07);Image.fromarray(np.clip(a,0,255).astype('u1')).save(R+'tex/velaMarea_d.webp',quality=90)
