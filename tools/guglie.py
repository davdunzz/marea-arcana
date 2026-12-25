"""I faraglioni delle Isole Senza Nome: scolpiti con un campo di distanza (gobbe, archi, scanalature d'acqua) e poi ridotti."""
from kit import *
import numpy as np,json,trimesh
from scipy import ndimage as ndi
from skimage import measure
O='/home/claude/marea-arcana/assets/models/arcipelago/'
def smin(a,b,k):h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def caps(P,a,b,r0,r1):
    a,b=np.array(a,float),np.array(b,float);d=b-a;t=np.clip(((P-a)@d)/(d@d),0,1);return np.linalg.norm(P-(a+t[...,None]*d),axis=-1)-(r0+(r1-r0)*t)
def rumore(sh,passo,seme):
    """rumore liscio a passo dato (in caselle) per ogni asse"""
    r=np.random.default_rng(seme);g=[max(3,int(np.ceil(n/p))+3) for n,p in zip(sh,passo)];b=r.random(g).astype(np.float32);z=[n/p for n,p in zip(sh,passo)];c=np.meshgrid(*[np.linspace(1,1+q,n,dtype=np.float32) for n,q in zip(sh,z)],indexing='ij');return ndi.map_coordinates(b,c,order=3,mode='nearest')*2-1
FORME={
 'guglia0':[((0,-.35,0),(.02,.70,.01),.225,.165),((.05,.55,-.03),(.07,.86,-.04),.13,.075)],
 'guglia1':[((-.10,-.35,0),(-.13,.74,.03),.185,.115),((.15,-.35,.04),(.17,.50,.02),.175,.105)],
 'guglia2':[((-.34,-.35,0),(-.27,.50,.02),.155,.125),((.33,-.35,.05),(.25,.46,.0),.165,.12),((-.27,.52,.02),(.25,.50,0),.115,.125),((-.10,.60,0),(-.14,.74,.02),.10,.06)],
 'guglia3':[((0,-.35,0),(.10,.88,.05),.150,.070)],
 'guglia4':[((-.10,-.35,-.05),(-.08,.25,-.04),.27,.235),((.13,-.35,.08),(.11,.22,.07),.25,.22)]}
ci={}
for n,(nome,f) in enumerate(FORME.items()):
    e=1/118;xs=np.arange(-.62,.62,e,dtype=np.float32);ys=np.arange(-.16,1.02,e,dtype=np.float32);X,Y,Z=np.meshgrid(xs,ys,xs,indexing='ij');P=np.stack([X,Y,Z],-1);d=None
    for a,b,r0,r1 in f:q=caps(P,a,b,r0,r1);d=q if d is None else smin(d,q,.055)
    del P;sh=X.shape;u=1/e
    fl=rumore(sh,(.10*u,.62*u,.10*u),n*9+1);gr=rumore(sh,(.24*u,.30*u,.24*u),n*9+2);fi=rumore(sh,(.032*u,.05*u,.032*u),n*9+3);st=np.sin((Y+gr*.035)*62.)
    d=d-gr*.050-(np.abs(fl)*2-.62)*.034-fi*.0085-st*.0042-np.where(Y>.25,rumore(sh,(.07*u,.10*u,.07*u),n*9+4)*.016,0)
    d=d+.030*np.exp(-((Y-.035)/.030)**2)-.022*np.exp(-((Y+.05)/.045)**2)      # il mare ha mangiato la roccia proprio al pelo dell'acqua
    v,fa,_,_=measure.marching_cubes(d.astype(np.float32),0,spacing=(e,e,e));v+=np.array([xs[0],ys[0],xs[0]]);t=trimesh.Trimesh(v,fa[:,::-1],process=True);t=max(t.split(only_watertight=False),key=lambda q:len(q.faces));t=t.simplify_quadric_decimation(face_count={'guglia2':4200,'guglia1':3400}.get(nome,2800));t.fix_normals()
    if t.vertex_normals[np.argmax(t.vertices[:,1])][1]<0:t.invert()
    N=t.vertex_normals;V=t.vertices;U=np.stack([V[:,0]+V[:,2],V[:,1]],1);m=Mesh(nome);m.raw('faraglione',V.tolist(),N.tolist(),U.tolist(),t.faces.reshape(-1).tolist());write(O+nome+'.glb',[m])
    # dove puo' crescere qualcosa
    fn=t.face_normals;c=t.triangles_center;ok=(fn[:,1]>.80)&(c[:,1]>.20);r=np.random.default_rng(n);k=np.argwhere(ok)[:,0];k=k[np.argsort(-c[k,1]+r.random(len(k))*.25)];l=[]
    for i in k:
        if all(np.linalg.norm(c[i]-q)>.085 for q in l):l.append(c[i])
        if len(l)>=16:break
    ci[nome]=[[round(float(x),4) for x in q] for q in l];print(nome,len(t.faces),t.bounds.round(2).tolist(),'ciuffi',len(l))
json.dump(ci,open('/home/claude/marea-arcana/assets/world/arcipelago/guglie.json','w'))
