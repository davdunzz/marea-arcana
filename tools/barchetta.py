#!/usr/bin/env python3
"""La barchetta da pesca: fasciame sovrapposto, ordinate, due panche, paiolato e remi. Stesse misure di prima (4,6 m, chiglia a y=0, prua verso +z)."""
import math,sys,os,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
O=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/assets/models/oggetti/'
Z0,LU=-2.2,4.4
def bb(s):return .86*(1-max((s-.42)/.58,0)**2.3)-.20*max((.42-s)/.42,0)**1.8        # mezza larghezza al bordo
def tp(s):return .74+.34*max((s-.40)/.60,0)**2.2+.10*max((.40-s)/.40,0)**2          # altezza del bordo
def bt(s):return .02+.10*max((.25-s)/.25,0)**2+.62*max((s-.62)/.38,0)**2.4           # chiglia
def P(s,u,d=0.):
    b=max(bb(s)-d,.015);t=u*math.pi/2;return [b*math.sin(t)**.62,bt(s)+d+(tp(s)-bt(s)-d)*(1-math.cos(t))**.86 if u>0 else bt(s)+d,Z0+LU*s]
m=Mesh('barchetta');NS=20;NU=6;m.colors['stendA']=(.10,.27,.38,1);m.colors['paglia']=(.42,.31,.19,1)
def fascia(mat,a,b,c,d,s0,s1,k,gira):
    q=np.array([a,b,c,d],'f4');n=np.cross(q[1]-q[0],q[3]-q[0]);n=n/max(np.linalg.norm(n),1e-9);v=k*.31;uv=np.array([[s0*1.6+v,v],[s1*1.6+v,v],[s1*1.6+v,v+.12],[s0*1.6+v,v+.12]],'f4');I=[0,1,2,0,2,3]
    if gira:n=-n;I=[0,2,1,0,3,2]
    m.raw(mat,q,np.tile(n,(4,1)).astype('f4'),uv,np.array(I,'u4'))
for l in(1,-1):
    f=lambda q:[q[0]*l,q[1],q[2]]
    for i in range(NS):
        s0,s1=i/NS,(i+1)/NS
        for k in range(NU):
            u0,u1=k/NU,(k+1)/NU
            fascia('stendA' if k==NU-1 else 'legnoC',f(P(s0,u0,-.020)),f(P(s1,u0,-.020)),f(P(s1,u1,0)),f(P(s0,u1,0)),s0,s1,k,l>0)
            fascia('legnoC',f(P(s0,u0,.040)),f(P(s1,u0,.040)),f(P(s1,u1,.040)),f(P(s0,u1,.040)),s0,s1,k+3,l<0)
    m.tube('legnoS',[f([P(s/18,1)[0]-.012,P(s/18,1)[1]+.012,P(s/18,1)[2]]) for s in range(19)],.042,6)
    for i in range(2,13,2):m.tube('legnoS',[f(P(i/14,.22+j*.78/5,.055)) for j in range(6)],.026,5)
    # scalmo
    z=-.30;s=(z-Z0)/LU;x=P(s,1)[0]
    for dz in(-.055,.055):m.tube('ferro',[f([x-.01,tp(s)+.03,z+dz]),f([x-.01,tp(s)+.13,z+dz])],.012,5)
# specchio di poppa: tavole orizzontali, dentro e fuori
for k in range(NU):
    a,b=P(0,k/NU),P(0,(k+1)/NU)
    for dz,rv in((0,0),(.045,1)):q=[[-a[0],a[1],Z0+dz],[a[0],a[1],Z0+dz],[b[0],b[1],Z0+dz],[-b[0],b[1],Z0+dz]];m.quad('legnoC',*(q[::-1] if not rv else q),uv=.5)
m.box('legnoS',bb(0)*2-.04,.055,.09,T(0,tp(0)-.02,Z0+.02),.5)
# ruota di prua e chiglia
m.tube('legnoS',[[0,bt(s)-.02,Z0+LU*s] for s in np.linspace(.04,.985,16)]+[[0,tp(1)*.92,Z0+LU*1.004],[0,tp(1)+.07,Z0+LU*1.012]],.036,6)
# paiolato alto: l'acqua resta sotto le tavole
for j in range(-2,3):
    x=j*.23;ok=[]
    for z in np.linspace(-2.05,1.75,50):
        s=(z-Z0)/LU;r=(.30-bt(s)-.04)/(tp(s)-bt(s)-.04)
        if r>0 and (bb(s)-.04)*math.sin(math.acos(max(1-min(r,1)**(1/.86),0)))**.62>abs(x)+.115:ok.append(z)
    if ok:m.box('legnoC',.215,.03,max(ok)-min(ok),T(x,.285,(max(ok)+min(ok))/2),.5)
# e un fondo pieno, che chiude le fessure
z0,z1=-2.0,1.55;m.box('legnoS',.95,.01,z1-z0,T(0,.262,(z0+z1)/2),.5)
for z,w in((-1.35,1.40),(.20,1.62),(1.25,1.10)):
    m.box('legnoS',w,.045,.27,T(0,.56,z),.5);m.box('legnoC',.05,.26,.20,T(0,.30,z),.5)
# remi appoggiati sulle panche
for x,a in((-.34,1.2),(.36,-1.6)):
    M=T(x,.612,-.10,a,1,0,0);m.add(o:=Mesh('r'));p=lambda q:list((M[:3,:3]@np.array(q)+M[:3,3]))
    m.tube('legnoS',[p([0,0,-1.45]),p([0,0,1.05])],.021,6);m.box('legnoC',.13,.018,.52,M@T(0,0,1.28),.5)
# cima arrotolata a prua
for k in range(3):m.tube('paglia',[[(.15-k*.012)*math.cos(a),.325+k*.028,1.55*.55+(.15-k*.012)*math.sin(a)+.0] for a in np.linspace(0,2*math.pi,13)],.016,5)
m.tube('paglia',[[.13,.34,.86],[.05,.42,1.3],[0,tp(.97)-.06,Z0+LU*.965]],.012,5)
write(O+'barchetta.glb',[m]);print('barchetta',m.tris())
