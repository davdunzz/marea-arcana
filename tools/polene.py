"""Le tre polene di Mastro Olmo: volpe, dragonessa, civetta. Legno intagliato, guardano verso +z."""
from kit import *
from bestie import griglia,tubo,rum
import numpy as np,math
O='/home/claude/marea-arcana/assets/models/arcipelago/'
def ell(c,r,f=lambda P:P,nu=26,nv=18,R=None):
    c=np.array(c,float);r=np.array(r,float)
    def g(u,v):
        a=u*6.28318;p=v*3.14159;P=np.stack([np.cos(a)*np.sin(p),np.cos(p),np.sin(a)*np.sin(p)],1);P=f(P)*r
        if R is not None:P=P@np.array(R).T
        return P+c
    return griglia(g,nu,nv,(3,2))
rx=lambda a:np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]])
rz=lambda a:np.array([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]])
ry=lambda a:np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])
def collo(m,mat='legnoC'):   # voluta che risale dalla prua
    m.raw(mat,*tubo([[0,-.62,-.30],[0,-.40,-.10],[0,-.16,.04],[0,.10,.10],[0,.30,.12]],[.17,.19,.19,.175,.15],16,1.0,4))
    for s in(-1,1):m.raw('fibbia',*tubo([[s*.14,-.50,-.22],[s*.20,-.28,-.02],[s*.21,-.05,.08],[s*.17,.08,.12]],[.022,.028,.026,.012],8,1.0,3))
def orecchio(m,x,y,z,h,w,a,mat='legnoC'):
    def g(u,v):
        q=u*6.28318;r=(1-v)**.8;return np.stack([np.cos(q)*w*r,v*h,np.sin(q)*w*.42*r],1)@rz(a).T+np.array([x,y,z])
    m.raw(mat,*griglia(g,14,8,(1,1)))
V=Mesh('volpe');collo(V)
def vol(P):
    Q=P.copy();z=P[:,2];k=np.clip(z,0,1);Q[:,0]*=1-.62*k**.9;Q[:,1]*=1-.52*k;Q[:,1]-=.18*k;Q[:,2]=np.where(z>0,z*1.75,z*.9);return Q
V.raw('legnoC',*ell((0,.42,.16),(.215,.20,.23),vol,34,24));V.raw('cocco',*ell((0,.355,.565),(.034,.028,.03)))
for s in(-1,1):
    orecchio(V,s*.125,.55,.06,.25,.085,-s*.26);orecchio(V,s*.122,.565,.085,.17,.050,-s*.26,'fibbia');V.raw('fibbia',*ell((s*.112,.47,.30),(.030,.022,.026)));V.raw('legnoS',*tubo([[s*.10,.40,.40],[s*.20,.36,.22],[s*.23,.30,.05]],[.012,.03,.008],8,1.0,2))
write(O+'_p1.glb',[V])
D=Mesh('drago');collo(D)
def dra(P):
    Q=P.copy();z=P[:,2];k=np.clip(z,0,1);Q[:,0]*=1-.42*k;Q[:,1]*=1-.36*k;Q[:,1]+=np.where(P[:,1]>0,.10*np.exp(-((z-.92)/.16)**2),0);Q[:,2]=np.where(z>0,z*1.9,z);return Q
D.raw('legnoC',*ell((0,.44,.16),(.20,.17,.23),dra,34,24));D.raw('legnoC',*ell((0,.33,.24),(.13,.055,.28)))
for s in(-1,1):
    D.raw('legnoS',*tubo([[s*.10,.56,.06],[s*.15,.68,-.06],[s*.17,.76,-.22],[s*.15,.80,-.36]],[.045,.036,.024,.006],10,1.0,3));D.raw('fibbia',*ell((s*.135,.485,.29),(.032,.026,.036)));D.raw('cocco',*ell((s*.045,.475,.585),(.016,.013,.018)))
    for k in range(4):orecchio(D,s*(.13+.006*k),.50-.085*k,.05-.012*k,.20-.02*k,.052,-s*(.95+.22*k),'legnoS')
for k in range(5):orecchio(D,0,.60-.09*k*(k>1),.06-.10*k,.12-.012*k,.040,0,'legnoS')
write(O+'_p2.glb',[D])
C=Mesh('civetta');collo(C);C.raw('legnoC',*ell((0,.44,.13),(.225,.225,.20),lambda P:P*np.array([1,1,1])[None]*(1-.10*np.clip(P[:,2:],0,1)),34,24))
for s in(-1,1):
    def disco(u,v,s=s):
        a=u*6.28318;r=v*.115*(1+.05*np.cos(a*12));return np.stack([np.cos(a)*r+s*.098,np.sin(a)*r+.475,.305+.035*np.cos(v*1.57)-(np.cos(a)*r+s*.098)**2*.9],1)
    C.raw('legnoS',*griglia(disco,30,6,(2,1)));C.raw('fibbia',*ell((s*.098,.475,.335),(.052,.052,.026)));C.raw('cocco',*ell((s*.098,.475,.352),(.026,.026,.018)));orecchio(C,s*.135,.60,.12,.17,.055,-s*.5)
    for k in range(3):C.raw('legnoS',*ell((s*(.155-.012*k),.02-.13*k,.02-.075*k),(.062,.16,.10),lambda P:P))
orecchio(C,0,.44,.33,.11,.030,math.pi,'fibbia');write(O+'_p3.glb',[C]);
import os
[os.remove(O+f'_p{k}.glb') for k in(1,2,3)];write(O+'polene.glb',[V,D,C]);print(V.tris(),D.tris(),C.tris())
