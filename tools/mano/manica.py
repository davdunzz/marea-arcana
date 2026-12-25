"""La manica larga da mago: stoffa simulata con la gravita' attorno all'avambraccio, poi polsino e cordone."""
from vedi import *;import sys,pickle
F_=np.load('fp.npz');T=F_['T'];R=F_['R'];fa=np.array([-.38,.44,-.81]);fa/=np.linalg.norm(fa);e=-fa
su=np.array([0,1.,0]);lato=np.cross(su,e);lato/=np.linalg.norm(lato);alto=np.cross(e,lato)       # assi attorno all'avambraccio: lato, alto
S=5.
def tubo(sez,n=32):
    """sez: [(s,rx,ry,dx,dy)] lungo l'avambraccio (s positivo verso il gomito)"""
    t=np.linspace(0,2*np.pi,n,endpoint=False);V=np.concatenate([T+e*s+np.outer(np.cos(t)*rx+dx,lato)+np.outer(np.sin(t)*ry+dy,alto) for s,rx,ry,dx,dy in sez]);m=len(sez);return V,[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(m-1) for j in range(n)]
def simula(NU=104,NV=46,LU=.27,fotogrammi=46,punta=.050,R1=.086,R0=.060,seme=1,davanti=.004):
    pulisci();sc=bpy.context.scene;sc.gravity=(0,-9.81*1.0,0);sc.frame_start=1;sc.frame_end=fotogrammi
    # braccio (con la mano) come ostacolo
    Vb_,Fb=tubo([(-.09,.030,.020,0,0),(-.04,.036,.024,0,0),(0,.034,.027,0,0),(.05,.034,.029,0,0),(.12,.040,.036,0,0),(.22,.046,.043,0,0),(.40,.048,.046,0,0)],28);b=oggetto('br',Vb_*S,Fb);b.modifiers.new('c','COLLISION');b.collision.thickness_outer=.012;b.collision.cloth_friction=18
    t=np.linspace(0,2*np.pi,NU,endpoint=False);V=[];g=np.random.default_rng(seme)
    for i in range(NV):
        v=i/(NV-1);r=R1+(R0-R1)*min(v*1.25,1)**.8;giu=np.clip(-np.sin(t),0,1)**1.6;s=davanti-punta*giu*(1-v)**2+v*LU;rr=r*(1+.035*np.sin(t*7+v*9+seme)*(1-v)+.02*np.sin(t*13-v*14));cy=-(r-.034)*(1-v*.6);V.append(T+np.outer(s,e)+np.outer(np.cos(t)*rr,lato)+np.outer(np.sin(t)*rr+cy,alto))
    V=np.concatenate(V);F=[[i*NU+j,(i+1)*NU+j,(i+1)*NU+(j+1)%NU,i*NU+(j+1)%NU] for i in range(NV-1) for j in range(NU)]
    o=oggetto('ma',V*S,F);vg=o.vertex_groups.new(name='pin');vg.add([(NV-1)*NU+j for j in range(NU)]+[(NV-2)*NU+j for j in range(NU)],1.,'REPLACE')
    for i in range(0,NV-2):
        for j in range(NU):
            w_=max(0,(np.sin(t[j])-.80)/.20)
            if w_>0:vg.add([i*NU+j],float(min(1,w_*(1. if i<2 else .16))),'REPLACE')
    c=o.modifiers.new('cl','CLOTH');q=c.settings;q.quality=9;q.mass=.35;q.tension_stiffness=22;q.compression_stiffness=16;q.shear_stiffness=5;q.bending_stiffness=.55;q.tension_damping=8;q.compression_damping=8;q.shear_damping=6;q.bending_damping=.6;q.air_damping=2.2;q.vertex_group_mass='pin';q.shrink_min=-.13
    k=c.collision_settings;k.use_collision=True;k.distance_min=.010;k.collision_quality=4;k.use_self_collision=True;k.self_distance_min=.012;k.self_friction=6
    c.point_cache.frame_start=1;c.point_cache.frame_end=fotogrammi
    for f in range(1,fotogrammi+1):sc.frame_set(f)
    dg=bpy.context.evaluated_depsgraph_get();me=o.evaluated_get(dg).to_mesh();P=np.zeros(len(me.vertices)*3,'f4');me.vertices.foreach_get('co',P);return V,P.reshape(-1,3).astype(float)/S,np.array(F),(NU,NV)
if __name__=='__main__':
    V0,P,F,d=simula();pickle.dump((V0,P,F,d),open('manica.pkl','wb'));print('spostamento medio',np.linalg.norm(P-V0,axis=1).mean().round(4),np.isfinite(P).all(),P.min(0).round(3),P.max(0).round(3))
    pulisci();o=oggetto('m',P,F,(.10,.16,.34),sub=1,ru=.8);Vb_,Fb=tubo([(-.09,.030,.020,0,0),(-.04,.036,.024,0,0),(0,.034,.027,0,0),(.05,.034,.029,0,0),(.12,.040,.036,0,0),(.22,.046,.043,0,0),(.40,.048,.046,0,0)],28)
