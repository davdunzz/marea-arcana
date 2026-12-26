"""Il corpo di MakeHuman (CC0) portato sullo scheletro del gioco: posa a T, pesi sulle nostre ossa, e la posa di riposo su cui si drappeggiano i vestiti."""
import sys,os,math,json,struct,functools,numpy as np
_q=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[_q,os.path.dirname(_q)]
from mh import pacco
from personaggi import NOMI,IX,PJ,PAR,RW
import teste as TE
S=TE.S;_m,_A=pacco('base.pack');OSSA=[b['name'] for b in _m['bones']];GI=_m['joints'];NB=len(NOMI)
def nome_gioco(n):
    """da quale delle nostre ossa dipende un osso di MakeHuman"""
    b,_,l=n.partition('.');l={'L':'_l','R':'_r'}.get(l,'')
    if b.startswith('upperarm'):return 'upperarm'+l
    if b.startswith('lowerarm'):return 'lowerarm'+l
    if b.startswith('finger'):
        a,k=b[6:].split('-');return {'1':'thumb','2':'index','3':'middle','4':'ring','5':'pinky'}[a]+f'_0{k}'+l
    if b.startswith(('wrist','metacarpal')):return 'hand'+l
    if b.startswith(('clavicle','shoulder')):return 'clavicle'+l
    if b.startswith('upperleg'):return 'thigh'+l
    if b.startswith('lowerleg'):return 'calf'+l
    if b.startswith('foot'):return 'foot'+l
    if b.startswith('toe'):return 'ball'+l
    if b.startswith('pelvis') or b in('root','spine05'):return 'pelvis'
    return {'spine04':'spine_01','spine03':'spine_02','spine02':'spine_03','spine01':'spine_03','breast':'spine_03','neck01':'neck_01','neck02':'neck_01','neck03':'neck_01'}.get(b,'Head')
MAP=np.array([IX[nome_gioco(n)] for n in OSSA])
PESI=np.zeros((_m['vertexCount'],NB),np.float32)
for v in range(_m['vertexCount']):
    a,b=_A['wOff'][v],_A['wOff'][v+1];np.add.at(PESI[v],MAP[_A['wBone'][a:b]],_A['wVal'][a:b])
PESI/=np.maximum(PESI.sum(1,keepdims=True),1e-9)
def rot(a,b):
    """rotazione minima che porta a su b"""
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
def in_t(V):
    """V: vertici MakeHuman gia' modellati -> vertici in metri nella posa a T dello scheletro"""
    J=lambda n:V[GI[n]].mean(0);M=np.zeros((NB,3,4));c=V[TE.NK].mean(0);anca=J('upperleg01.L____head');spalla=J('upperarm01.L____head')
    ky=(1.534-.971)/(c[1]-anca[1]);kx=S;tor=np.array([[kx,0,0,0],[0,ky,0,1.534-ky*c[1]],[0,0,S,-.041-S*c[2]]])
    for i in range(NB):M[i]=tor
    def seg(b,h,t,a,z,Rp=None,lar=1.):
        """osso b: il tratto h-t di MakeHuman va sul tratto a-z nostro"""
        h,t,a,z=[np.asarray(q,float) for q in(h,t,a,z)];d=t-h;l=np.linalg.norm(d);u=d/l;D=z-a;L=np.linalg.norm(D);R=rot((Rp@u) if Rp is not None else u,D/L);R=R@Rp if Rp is not None else R;A=R@(S*lar*(np.eye(3)-np.outer(u,u))+(L/l)*np.outer(u,u));M[IX[b]]=np.c_[A,a-A@h];return R
    for s,l in(('L','l'),('R','r')):
        P=lambda n:PJ[IX[n+'_'+l]];q=lambda n:J(f'{n}.{s}____head')
        R=seg('upperarm_'+l,q('upperarm01'),q('lowerarm01'),P('upperarm'),P('lowerarm'));R=seg('lowerarm_'+l,q('lowerarm01'),q('wrist'),P('lowerarm'),P('hand'),R)
        Rh=seg('hand_'+l,q('wrist'),q('finger3-1'),P('hand'),P('middle_01'),R)
        for k,n in(('1','thumb'),('2','index'),('3','middle'),('4','ring'),('5','pinky')):
            r=Rh
            for i in(1,2,3):a=f'{n}_0{i}';z=f'{n}_0{i+1}' if i<3 else f'{n}_04_leaf';r=seg(a+'_'+l,q(f'finger{k}-{i}'),q(f'finger{k}-{i+1}') if i<3 else J(f'finger{k}-3.{s}____tail'),P(a),P(z),r,.96)
        # la clavicola accompagna la spalla dove la vuole lo scheletro
        d=P('upperarm')-(tor[:,:3]@q('upperarm01')+tor[:,3]);m=tor.copy();m[:,3]+=d*.75;M[IX['clavicle_'+l]]=m
        R=seg('thigh_'+l,q('upperleg01'),q('lowerleg01'),P('thigh'),P('calf'));R=seg('calf_'+l,q('lowerleg01'),q('foot'),P('calf'),P('foot'),R)
        # il piede resta orizzontale: solo scala e spostamento
        f=q('foot');A=np.eye(3)*S;M[IX['foot_'+l]]=np.c_[A,P('foot')-A@f];M[IX['ball_'+l]]=M[IX['foot_'+l]]
    H=np.einsum('vb,bij->vij',PESI,M);return np.einsum('vij,vj->vi',H,np.c_[V,np.ones(len(V))])
# ---------------------------------------------------------------- animazioni del gioco
def _glb(f):b=open(f,'rb').read();l=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+l]),b[28+l:]
@functools.lru_cache(None)
def _anim(k):return _glb(f'/home/claude/marea-arcana/assets/models/personaggi/{k}.glb')
def q2m(q):x,y,z,w=q/np.linalg.norm(q);return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def posa(nome='fermo',t=0.,ritocchi=None):
    """matrici 4x4 (riposo -> posa) di ogni osso a un istante di un'animazione"""
    for f in('anim','anim2'):
        j,b=_anim(f);a=[x for x in j['animations'] if x['name'].removesuffix('-loop')==nome]
        if a:a=a[0];break
    def acc(i):q=j['accessors'][i];v=j['bufferViews'][q['bufferView']];n={'SCALAR':1,'VEC3':3,'VEC4':4}[q['type']];return np.frombuffer(b,np.float32,q['count']*n,v.get('byteOffset',0)+q.get('byteOffset',0)).reshape(-1,n)
    N=j['nodes'];loc={}
    for i,n in enumerate(N):
        if n.get('name') in IX:loc[n['name']]=[np.array(n.get('translation',[0,0,0]),float),np.array(n.get('rotation',[0,0,0,1]),float)]
    for c in a['channels']:
        n=N[c['target']['node']].get('name')
        if n not in IX:continue
        s=a['samplers'][c['sampler']];T=acc(s['input'])[:,0];V=acc(s['output']);k=min(np.searchsorted(T,t),len(T)-1);v=V[k].astype(float)
        if c['target']['path']=='rotation':loc[n][1]=v
        elif c['target']['path']=='translation':loc[n][0]=v
    G=np.zeros((NB,4,4))
    for i,n in enumerate(NOMI):
        L=np.eye(4);R=q2m(loc[n][1]);L[:3,:3]=R;L[:3,3]=loc[n][0]
        if ritocchi and n in ritocchi:L[:3,:3]=ritocchi[n]@L[:3,:3] if False else L[:3,:3]
        G[i]=(G[PAR[i]]@L) if PAR[i]>=0 else L
    return np.stack([G[i]@np.linalg.inv(np.r_[RW[i][:3],[[0,0,0,1]]]) for i in range(NB)])
def lbs(P,W,M):H=np.einsum('vb,bij->vij',W,M);return np.einsum('vij,vj->vi',H,np.c_[P,np.ones(len(P))])[:,:3]
def lbs_inv(P,W,M):H=np.einsum('vb,bij->vij',W,M);return np.einsum('vij,vj->vi',np.linalg.inv(H),np.c_[P,np.ones(len(P))])[:,:3]
FC=_A['faceVerts'].reshape(-1,4).astype(int);FU=_A['faceUVs'].reshape(-1,4).astype(int);UV=_A['uvs'].reshape(-1,2)
PELLE=np.zeros(len(TE.V0),bool);PELLE[np.unique(TE.BODY[:,1:5])]=True      # solo la pelle, senza gli aiuti (capelli, gonne, giunture)
FACCE=FC[PELLE[FC].all(1)];FACCEU=FU[PELLE[FC].all(1)]
def corpo(sesso='m',eta=1.,peso=.5,muscoli=.5,tratti=None):
    V=TE.somma(TE.V0,TE.macro(sesso,eta,{'caucasian':1.},peso,muscoli));V=TE.somma(V,tratti or {});return in_t(V),V
def tri(Q):return np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]])
# ---------------------------------------------------------------- anteprima veloce
def foto(file,maglie,occhio=(0,1.0,4.2),mira=(0,.95,0),lato=700,alto=900,fov=26,campioni=12):
    """maglie: [(P, I, colore)]"""
    import bpy;bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=campioni;sc.cycles.use_denoising=False;sc.render.resolution_x=lato;sc.render.resolution_y=alto;sc.render.film_transparent=False
    B=lambda P:np.stack([P[:,0],-P[:,2],P[:,1]],1)
    for k,(P,I,c) in enumerate(maglie):
        m=bpy.data.meshes.new(f'm{k}');m.from_pydata(B(np.asarray(P,float)).tolist(),[],np.asarray(I).reshape(-1,3).tolist());m.shade_smooth();o=bpy.data.objects.new(f'm{k}',m);sc.collection.objects.link(o);mt=bpy.data.materials.new(f'c{k}');mt.use_nodes=True;b=mt.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=.75;m.materials.append(mt)
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.6,.75,1);w.node_tree.nodes['Background'].inputs[1].default_value=.55
    l=bpy.data.lights.new('s','SUN');l.energy=3.2;l.angle=.05;o=bpy.data.objects.new('s',l);o.rotation_euler=(math.radians(48),0,math.radians(35));sc.collection.objects.link(o)
    from mathutils import Vector;ca=bpy.data.cameras.new('c');ca.angle=math.radians(fov);o=bpy.data.objects.new('c',ca);e=Vector((occhio[0],-occhio[2],occhio[1]));t=Vector((mira[0],-mira[2],mira[1]));o.location=e;o.rotation_euler=(t-e).to_track_quat('-Z','Y').to_euler();sc.collection.objects.link(o);sc.camera=o;sc.render.filepath=file;sc.render.image_settings.file_format='JPEG';bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    q=[];P,V=corpo('m',1.,.5,.6);F,_=corpo('f',1.,.45,.5);q.append((P+[-3.2,0,0],tri(FACCE),(.62,.42,.32)));print(P[PELLE].max(0).round(3),P[PELLE].min(0).round(3))
    for i,(s,n) in enumerate(((P,'fermo'),(P,'fermo2'),(P,'fermo3'),(F,'ascolta'),(F,'parla'),(F,'fermo3'),(F,'cammina'))):q.append((lbs(s,PESI,posa(n,.5))+[i*.95-2.0,0,0],tri(FACCE),(.62,.42,.32)))
    foto('/tmp/f/corpo.jpg',q,(0,1.1,8.2),(0,.9,0),1700,560,48)
