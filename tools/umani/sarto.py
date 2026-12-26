"""Il sarto: pezzi di vestito ritagliati sul corpo (o tubi e teli liberi), drappeggiati con la simulazione dei tessuti di Blender nella posa di riposo e riportati nella posa a T.
Cosi' le pieghe sono quelle vere della stoffa quando il personaggio sta fermo."""
import sys,os,math,time,numpy as np
from corpo import *
A3=lambda v:np.asarray(v,float)
def unit(v,ax=-1):return v/np.maximum(np.linalg.norm(v,axis=ax,keepdims=True),1e-9)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def suddividi(P,Q,at,U=None,UQ=None):
    """Catmull-Clark su quadrilateri; at: attributi per vertice (pesi) mediati; U/UQ: coordinate di tessitura con i loro indici"""
    n=len(P);E=np.stack([Q,np.roll(Q,-1,1)],2).reshape(-1,2);e=np.sort(E,1);k=e[:,0].astype(np.int64)*n+e[:,1];uk,inv=np.unique(k,return_inverse=True);inv=inv.reshape(-1,4);a,b=uk//n,uk%n;m=len(uk);FP=P[Q].mean(1);cnt=np.bincount(inv.ravel(),minlength=m);es=np.zeros((m,3));np.add.at(es,inv.ravel(),np.repeat(FP,4,0));bordo=cnt==1;EP=(P[a]+P[b])/2;EP=np.where(bordo[:,None],EP,(P[a]+P[b]+es)/(2+np.maximum(cnt,1))[:,None])
    val=np.bincount(np.concatenate([a,b]),minlength=n).astype(float);fs=np.zeros((n,3));np.add.at(fs,Q.ravel(),np.repeat(FP,4,0));fc=np.bincount(Q.ravel(),minlength=n).astype(float);mi=(P[a]+P[b])/2;ms=np.zeros((n,3));np.add.at(ms,a,mi);np.add.at(ms,b,mi);v=np.maximum(val,1)[:,None];V=(fs/np.maximum(fc,1)[:,None]+2*ms/v+(v-3)*P)/v
    bv=np.zeros(n,bool);bv[a[bordo]]=bv[b[bordo]]=True;bs=np.zeros((n,3));bc=np.zeros(n);np.add.at(bs,a[bordo],mi[bordo]);np.add.at(bs,b[bordo],mi[bordo]);np.add.at(bc,a[bordo],1);np.add.at(bc,b[bordo],1);V=np.where(bv[:,None],P*.5+bs/np.maximum(bc,1)[:,None]*.5,V);V=np.where((fc==0)[:,None],P,V)
    P2=np.concatenate([V,EP,FP]);at2=np.concatenate([at,(at[a]+at[b])/2,at[Q].mean(1)]);fi=np.arange(len(Q))+n+m;ei=inv+n;Q2=np.concatenate([np.stack([Q[:,i],ei[:,i],fi,ei[:,i-1]],1) for i in range(4)])
    if U is None:return P2,Q2,at2
    nu=len(U);Eu=np.stack([UQ,np.roll(UQ,-1,1)],2).reshape(-1,2);eu=np.sort(Eu,1);ku=eu[:,0].astype(np.int64)*nu+eu[:,1];ukk,iu=np.unique(ku,return_inverse=True);iu=iu.reshape(-1,4);U2=np.concatenate([U,(U[ukk//nu]+U[ukk%nu])/2,U[UQ].mean(1)]);fu=np.arange(len(UQ))+nu+len(ukk);UQ2=np.concatenate([np.stack([UQ[:,i],iu[:,i]+nu,fu,iu[:,i-1]+nu],1) for i in range(4)]);return P2,Q2,at2,U2,UQ2
def compatta(Q,*vs):v=np.unique(Q);ix=np.full(Q.max()+1,-1);ix[v]=np.arange(len(v));return (ix[Q],*[a[v] for a in vs])
def normali(P,Q):
    T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]) if Q.shape[1]==4 else Q;n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);N=np.zeros_like(P);[np.add.at(N,T[:,k],n) for k in range(3)];return unit(N)
def bordi(Q):
    """anelli di vertici sul bordo della maglia"""
    k=Q.shape[1];E=np.stack([Q,np.roll(Q,-1,1)],2).reshape(-1,2);s=set(map(tuple,E.tolist()));nx={a:b for a,b in s if (b,a) not in s};o=[]
    while nx:
        a,b=next(iter(nx.items()));l=[a];del nx[a]
        while b in nx:l.append(b);b=nx.pop(b)
        o.append(np.array(l))
    return o
def grafo(Q,n):
    E=np.stack([Q,np.roll(Q,-1,1)],2).reshape(-1,2);e=np.unique(np.sort(E,1),axis=0);return e
def liscia(P,Q,giri=1,k=.5,fermi=None):
    e=grafo(Q,len(P));c=np.bincount(e.ravel(),minlength=len(P))[:,None]
    for _ in range(giri):
        s=np.zeros_like(P);np.add.at(s,e[:,0],P[e[:,1]]);np.add.at(s,e[:,1],P[e[:,0]]);q=P+(s/np.maximum(c,1)-P)*k;P=q if fermi is None else np.where(fermi[:,None],P,q)
    return P
class Corpo:
    """corpo suddiviso una volta, in posa a T e in posa di riposo"""
    def __init__(s,sesso='m',eta=1.,peso=.5,muscoli=.5,tratti=None,anim='fermo3',t=.5):
        s.sesso=sesso;P,s.V=corpo(sesso,eta,peso,muscoli,tratti);oc=np.array([P[TE.EYL].mean(0),P[TE.EYR].mean(0)]);q,p,w=compatta(FACCE,P,PESI);s.testa0=(TE.V0[FACCE][...,1]>5.05).all(1)&(np.abs(TE.V0[FACCE][...,0])<1.15).all(1);UQ,U=compatta(FACCEU,UV);s.P,s.Q,s.W,s.U,s.UQ=suddividi(p,q,w,U,UQ);s.W/=s.W.sum(1,keepdims=True);s.M=posa(anim,t);s.Mt=s.M;s.R=lbs(s.P,s.W,s.M);s.N=normali(s.P,s.Q);s.NR=normali(s.R,s.Q);mt=np.asarray(s.M[IX['Head']]);s.occhi=oc@mt[:3,:3].T+mt[:3,3];s.p0,s.q0,s.w0,s.uq0,s.u0=p,q,w,UQ,U
class Pezzo:
    """un pezzo di stoffa: T posa a T, R posa di riposo, Q quadrilateri, W pesi, U metri di stoffa (per angolo: UQ)"""
    def __init__(s,T,R,Q,W,U,UQ=None,nome=''):s.T,s.R,s.Q,s.W,s.U,s.UQ,s.nome=A3(T),A3(R),np.asarray(Q),A3(W),A3(U),np.asarray(Q if UQ is None else UQ),nome
def metri(P,Q,U,UQ):
    """scala ogni isola di texture perche' un'unita' valga un metro di stoffa"""
    n=len(U);par=np.arange(n)
    def r(a):
        while par[a]!=a:par[a]=par[par[a]];a=par[a]
        return a
    for q in UQ:
        a=r(q[0])
        for b in q[1:]:par[r(b)]=a
    ra=np.array([r(i) for i in range(n)]);is_=ra[UQ[:,0]];cr=lambda A:np.linalg.norm(np.cross(P[A[:,1]]-P[A[:,0]],P[A[:,3]]-P[A[:,0]]),axis=1);a3=cr(Q);d1,d2=U[UQ[:,1]]-U[UQ[:,0]],U[UQ[:,3]]-U[UQ[:,0]];a2=np.abs(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0]);o=U.copy()
    for i in np.unique(is_):k=is_==i;f=math.sqrt(a3[k].sum()/max(a2[k].sum(),1e-9));o[ra==i]*=f
    return o
def ritaglio(c,campo,scosta=.010,sudd=0,nome='',giri=6):
    """pezzo ritagliato sul corpo: campo(T) > 0 e' dentro (metri dal bordo); il bordo viene portato esattamente sulla linea; scosta: distanza dalla pelle (numero o funzione di T)"""
    f=campo(c.P);k=f[c.Q].mean(1)>0;Q,T,N,W=compatta(c.Q[k],c.P,c.N,c.W);UQ,U=compatta(c.UQ[k],c.U)
    # tiene solo la parte grande: niente isole
    e=grafo(Q,len(T));par=np.arange(len(T))
    for _ in range(200):
        m=np.minimum(par[e[:,0]],par[e[:,1]]);q=par.copy();np.minimum.at(q,e[:,0],m);np.minimum.at(q,e[:,1],m);q=q[q]
        if (q==par).all():break
        par=q
    v,n=np.unique(par[Q[:,0]],return_counts=True);buone=v[n>n.max()*.3];k=np.isin(par[Q[:,0]],buone);Q,T,N,W=compatta(Q[k],T,N,W);UQ,U=compatta(UQ[k],U)
    b=np.concatenate(bordi(Q));h=2e-3
    for _ in range(giri):
        x=T[b];f0=campo(x);g=np.stack([(campo(x+np.eye(3)[i]*h)-campo(x-np.eye(3)[i]*h))/(2*h) for i in range(3)],1);T[b]=x-g*(f0/np.maximum((g*g).sum(1),.2))[:,None]*.8
    def snap(k,q=.8):
        x=T[k];f0=campo(x);g=np.stack([(campo(x+np.eye(3)[i]*h)-campo(x-np.eye(3)[i]*h))/(2*h) for i in range(3)],1);T[k]=x-g*(f0/np.maximum((g*g).sum(1),.2))[:,None]*q
    for l in bordi(Q):          # i vertici dell'orlo si ridistribuiscono lungo il taglio: niente dentini
        for _ in range(14):T[l]=T[l]*.4+(np.roll(T[l],1,0)+np.roll(T[l],-1,0))*.3;snap(l)
        snap(l,1.)
    T=liscia(T,Q,4,.45,np.isin(np.arange(len(T)),b));s=scosta(T) if callable(scosta) else np.full(len(T),scosta);N=unit(liscia(N,Q,6,.6));T=T+N*s[:,None]
    for _ in range(sudd):T,Q,W,U,UQ=suddividi(T,Q,W,U,UQ)
    # i pesi si rileggono dove il vertice e' finito davvero: orli lisci anche quando il braccio scende
    if not hasattr(c,'kt'):from scipy.spatial import cKDTree;c.kt=cKDTree(c.P)
    d,i=c.kt.query(T-N*s[:,None] if len(N)==len(T) else T,8);w=1/np.maximum(d,2e-3)**1.5;w/=w.sum(1,keepdims=True);W=np.einsum('vk,vkb->vb',w,c.W[i]);W/=W.sum(1,keepdims=True);return Pezzo(T,lbs(T,W,c.M),Q,W,metri(T,Q,U,UQ),UQ,nome)
def tubo_libero(c,anelli,nu,pesi,u0=0.,chiuso=True,nome=''):
    """tubo o telo a griglia: anelli(v 0..1) -> funzione dell'angolo; tutto in posa di RIPOSO; pesi(T approssimata)"""
    raise NotImplementedError
def fuori(p,strati,m=.004,giri=3,lisc=1,fermi=None):
    """porta il pezzo almeno a distanza m da cio' che sta sotto"""
    from mathutils.bvhtree import BVHTree;from mathutils import Vector
    bs=[BVHTree.FromPolygons([Vector(v) for v in R],[tuple(int(x) for x in q) for q in Q]) for R,Q in strati]
    for g in range(giri):
        X=p.R
        for b in bs:
            Y=X.copy()
            for k,x in enumerate(X):
                l,n,_,d=b.find_nearest(Vector(x),.07)
                if l is None:continue
                v=x-np.array(l);n=np.array(n);e=v@n
                if np.linalg.norm(v-e*n)>.5*abs(e)+.003:continue       # oltre l'orlo di un pezzo aperto non c'e' niente da scansare
                if e<m:Y[k]=np.array(l)+np.array(n)*m
            X=Y
        d=X-p.R;p.R=p.R+(liscia(d,p.Q,10,.55)*1.35 if lisc else d)       # la spinta si spalma: gli orli restano dritti
    return p
def simula(p,pin,coll,giri=60,massa=.25,tens=12.,piega=.6,allarga=.08,grav=1.,qualita=6,attrito=8.,dist=.004,auto=False,smorza=6.,vento=None,rest=None,spinta=0.,rifinisci=2):
    """Blender Cloth. pin: 0..1 per vertice (1 = cucito fermo); coll: [(P,Q)] corpi e stoffe sotto; allarga: quanta stoffa in piu' del corpo"""
    import bpy;t0=time.time();bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;B=lambda P:np.stack([P[:,0],-P[:,2],P[:,1]],1)
    def ogg(P,Q,n):m=bpy.data.meshes.new(n);m.from_pydata(B(P).tolist(),[],np.asarray(Q).tolist());m.update();o=bpy.data.objects.new(n,m);sc.collection.objects.link(o);return o
    for i,(a,b) in enumerate(coll):o=ogg(a,b,f'c{i}');o.modifiers.new('c','COLLISION');k=o.collision;k.thickness_outer=.002;k.thickness_inner=.03;k.cloth_friction=attrito;k.damping=.6
    o=ogg(p.R,p.Q,'s');g=o.vertex_groups.new(name='pin')
    for i,w in enumerate(pin):
        if w>.01:g.add([i],float(w),'REPLACE')
    sc.gravity=(0,0,-9.81*grav);md=o.modifiers.new('t','CLOTH');s=md.settings;s.quality=qualita;s.mass=massa;s.tension_stiffness=s.compression_stiffness=tens;s.shear_stiffness=tens*.4;s.bending_stiffness=piega;s.tension_damping=s.compression_damping=smorza;s.shear_damping=smorza;s.bending_damping=.6;s.air_damping=2.;s.vertex_group_mass='pin';s.pin_stiffness=1.
    if allarga is not None and np.ndim(allarga)==0:s.shrink_min=-allarga
    elif allarga is not None:      # stoffa abbondante solo dove serve
        h=o.vertex_groups.new(name='largo');mx=float(np.max(allarga));mn=float(np.min(allarga));[h.add([i],float((a-mn)/max(mx-mn,1e-6)),'REPLACE') for i,a in enumerate(allarga)];s.vertex_group_shrink='largo';s.shrink_min=-mn;s.shrink_max=-mx
    if spinta:s.use_pressure=True;s.uniform_pressure_force=spinta
    q=md.collision_settings;q.collision_quality=3;q.distance_min=dist;q.use_self_collision=auto;q.self_distance_min=.004;q.friction=attrito;sc.frame_start=1;sc.frame_end=giri+1;md.point_cache.frame_start=1;md.point_cache.frame_end=giri+1
    for f in range(1,giri+2):sc.frame_set(f)
    d=bpy.context.evaluated_depsgraph_get();m=o.evaluated_get(d).data;X=np.zeros(len(p.R)*3,np.float32);m.vertices.foreach_get('co',X);X=X.reshape(-1,3).astype(float);R=np.stack([X[:,0],X[:,2],-X[:,1]],1)
    if not np.isfinite(R).all():print('  simulazione esplosa',p.nome);return p
    print('  ',p.nome,len(p.R),'vertici',round(time.time()-t0,1),'s, spostamento medio',np.linalg.norm(R-p.R,axis=1).mean().round(4),flush=True);p.R=liscia(R,p.Q,rifinisci,.45,np.asarray(pin)>.98) if rifinisci else R;return p
if __name__=='__main__':
    c=Corpo('m',1.,.5,.6);print('corpo',len(c.P),len(c.Q))
    # camicia: collo, polsi, sotto la cintura
    campo=lambda T:np.minimum.reduce([1.500-T[:,1]+np.abs(T[:,0])*.0-(T[:,2]+.03)*.55,.665-np.abs(T[:,0]),T[:,1]-.86])
    s=ritaglio(c,campo,.012,0,'camicia');print(len(s.T),len(s.Q),[len(b) for b in bordi(s.Q)])
    ax=np.abs(s.T[:,0]);pin=np.maximum.reduce([sm(.645,.660,ax),sm(1.475,1.495,s.T[:,1]-(-s.T[:,2]*.0)+(s.T[:,2]+.03)*.55)*(ax<.12),sm(1.075,1.06,s.T[:,1])*(ax<.25)])
    s=simula(s,pin,[(c.R,c.Q)],50,allarga=.05+.13*sm(.20,.30,ax))
    foto('/tmp/f/camicia.jpg',[(c.R+[-.6,0,0],tri(c.Q),(.62,.42,.32)),(s.R+[-.6,0,0],tri(s.Q),(.75,.72,.66)),(s.R+[.6,0,0],tri(s.Q),(.75,.72,.66))],(0,1.35,3.4),(0,1.15,0),1500,900,42,24)
