"""Mini libreria per comporre modelli: legge glTF/GLB, unisce pezzi per materiale, aggiunge forme semplici, scrive GLB."""
import json,struct,os,math,numpy as np
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
_cache={}
def T(x=0,y=0,z=0,ry=0,s=1,rx=0,rz=0):
    """trasformazione: scala, poi rotazioni in gradi (x,z,y), poi posizione"""
    a,b,c=[math.radians(v) for v in (rx,ry,rz)]
    Rx=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]])
    Ry=np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]])
    Rz=np.array([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]])
    S=np.diag(s if hasattr(s,'__len__') else [s]*3)
    M=np.eye(4);M[:3,:3]=Ry@Rz@Rx@S;M[:3,3]=[x,y,z];return M
def quat(q):
    x,y,z,w=q;return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def load(path):
    """-> lista di (nodo, materiale, P,N,UV,idx, colore)"""
    if path in _cache:return _cache[path]
    if path.endswith('.glb'):
        b=open(path,'rb').read();l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);bufs=[b[28+l:]]
    else:
        j=json.load(open(path));bufs=[open(os.path.join(os.path.dirname(path),x['uri'].replace('%20',' ')),'rb').read() for x in j['buffers']]
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];n=NC[a['type']];dt=np.dtype(CT[a['componentType']]);o=v.get('byteOffset',0)+a.get('byteOffset',0);st=v.get('byteStride',0) or n*dt.itemsize
        raw=np.frombuffer(bufs[v['buffer']],np.uint8,count=(a['count']-1)*st+n*dt.itemsize,offset=o)
        r=np.lib.stride_tricks.as_strided(raw,(a['count'],n*dt.itemsize),(st,1)).copy().view(dt).reshape(a['count'],n)
        if a.get('normalized'):r=r.astype(np.float32)/np.iinfo(dt).max
        return r
    out=[]
    def walk(ni,M):
        n=j['nodes'][ni];L=np.eye(4)
        if 'matrix' in n:L=np.array(n['matrix']).reshape(4,4).T
        else:
            R=quat(n.get('rotation',[0,0,0,1]))@np.diag(n.get('scale',[1,1,1]));L[:3,:3]=R;L[:3,3]=n.get('translation',[0,0,0])
        W=M@L
        if 'mesh' in n:
            for p in j['meshes'][n['mesh']]['primitives']:
                A=p['attributes'];P=acc(A['POSITION']).astype(np.float64);N=acc(A['NORMAL']).astype(np.float64) if 'NORMAL' in A else np.zeros_like(P);UV=acc(A['TEXCOORD_0']).astype(np.float64) if 'TEXCOORD_0' in A else np.zeros((len(P),2))
                I=acc(p['indices']).ravel().astype(np.uint32) if 'indices' in p else np.arange(len(P),dtype=np.uint32)
                m=j['materials'][p['material']] if 'material' in p else {'name':'none'}
                P=(W[:3,:3]@P.T).T+W[:3,3];NM=np.linalg.inv(W[:3,:3]).T;N=(NM@N.T).T;N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
                out.append((n.get('name',''),m['name'],P,N,UV,I,m.get('pbrMetallicRoughness',{}).get('baseColorFactor',[1,1,1,1])))
        for c in n.get('children',[]):walk(c,W)
    for r in j['scenes'][j.get('scene',0)]['nodes']:walk(r,np.eye(4))
    _cache[path]=out;return out
def load4(path,suf='_0'):
    """come load, ma solo il modello da vicino e con le UV a quattro colonne (u, v, strato, tinta) quando c'e' TEXCOORD_1"""
    b=open(path,'rb').read();l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);bi=b[28+l:];nomi=[n.get('name','') for n in j['nodes'] if 'mesh' in n and not n.get('name','').endswith('colonly')];due=any(n.endswith('_0') for n in nomi) and any(n.endswith('_1') for n in nomi);out=[]
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];n=NC[a['type']];dt=np.dtype(CT[a['componentType']]);return np.frombuffer(bi,dt,a['count']*n,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    for n in j['nodes']:
        if 'mesh' not in n or n.get('name','').endswith('colonly') or (due and not n['name'].endswith(suf)):continue
        L=np.array(n['matrix']).reshape(4,4).T if 'matrix' in n else np.eye(4)
        for p in j['meshes'][n['mesh']]['primitives']:
            A=p['attributes'];m=j['materials'][p['material']];P=(L[:3,:3]@acc(A['POSITION']).astype(float).T).T+L[:3,3];N=(L[:3,:3]@acc(A['NORMAL']).astype(float).T).T;U=acc(A['TEXCOORD_0']).astype(float)
            if m['name'].split('~')[0] in('strati','arrediA','arrediB'):U=np.c_[U,acc(A['TEXCOORD_1']).astype(float)] if 'TEXCOORD_1' in A else np.c_[U,np.zeros((len(U),2))]
            out.append((n['name'],m['name'],P,N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9),U,acc(p['indices']).ravel().astype(np.uint32),m.get('pbrMetallicRoughness',{}).get('baseColorFactor',[1,1,1,1])))
    return out
class Mesh:
    def __init__(s,name='m'):s.name=name;s.p={};s.vc={};s.tg={};s.w2={};s.colors={};s.col=[];s.colquads=[]
    def raw(s,mat,P,N,UV,I,M=None,C=None,G=None,W=None):
        P=np.asarray(P,float);N=np.asarray(N,float);UV=np.asarray(UV,float);I=np.asarray(I,np.uint32).ravel()
        if M is not None:
            P=(M[:3,:3]@P.T).T+M[:3,3];NM=np.linalg.inv(M[:3,:3]).T;N=(NM@N.T).T;N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
            if np.linalg.det(M[:3,:3])<0:I=I.reshape(-1,3)[:,::-1].ravel()
            if G is not None:G=np.asarray(G,float).copy();G[:,:3]=(M[:3,:3]@G[:,:3].T).T;G[:,:3]/=np.maximum(np.linalg.norm(G[:,:3],axis=1,keepdims=True),1e-9);G[:,3]*=np.sign(np.linalg.det(M[:3,:3]))
        s.p.setdefault(mat,[]).append((P,N,UV,I));s.vc.setdefault(mat,[]).append(None if C is None else np.asarray(C,float));s.tg.setdefault(mat,[]).append(G);s.w2.setdefault(mat,[]).append(W);return s
    def gltf(s,path,M=None,mats=None,only=None,skip=None):
        for (nn,mn,P,N,UV,I,c) in load(path):
            if only and mn not in only:continue
            if skip and mn in skip:continue
            k=(mats or {}).get(mn,mn);s.colors.setdefault(k,c);s.raw(k,P,N,UV,I,M)
        return s
    def add(s,o,M=None):
        M=np.eye(4) if M is None else M
        for k,l in o.p.items():
            s.colors.setdefault(k,o.colors.get(k,[1,1,1,1]))
            for a,c,g,w in zip(l,o.vc.get(k,[None]*len(l)),o.tg.get(k,[None]*len(l)),o.w2.get(k,[None]*len(l))):s.raw(k,*a,M,c,g,w)
        for P,I in o.col:s.colmesh(P,I,M)
        return s
    def quad(s,mat,a,b,c,d,uv=1.0,uvo=(0,0),two=False):
        a,b,c,d=[np.asarray(v,float) for v in(a,b,c,d)];n=np.cross(b-a,d-a);n/=max(np.linalg.norm(n),1e-9);w=np.linalg.norm(b-a)*uv;h=np.linalg.norm(d-a)*uv;w2=np.linalg.norm(c-d)*uv
        u,v=uvo;s.raw(mat,[a,b,c,d],[n]*4,[[u,v+h],[u+w,v+h],[u+(w+w2)/2,v],[u+(w-w2)/2,v]],[0,1,2,0,2,3])
        if two:s.raw(mat,[a,b,c,d],[-n]*4,[[u,v+h],[u+w,v+h],[u+(w+w2)/2,v],[u+(w-w2)/2,v]],[0,2,1,0,3,2])
        return s
    def box(s,mat,sx,sy,sz,M=None,uv=1.0,col=False,faces='xXyYzZ'):
        """scatola centrata in x,z con base a y=0"""
        M=np.eye(4) if M is None else M;x,z=sx/2,sz/2;t=Mesh();c=lambda i,j,k:[x*i,sy*j,z*k]
        if 'Z' in faces:t.quad(mat,c(-1,0,1),c(1,0,1),c(1,1,1),c(-1,1,1),uv)
        if 'z' in faces:t.quad(mat,c(1,0,-1),c(-1,0,-1),c(-1,1,-1),c(1,1,-1),uv)
        if 'X' in faces:t.quad(mat,c(1,0,1),c(1,0,-1),c(1,1,-1),c(1,1,1),uv)
        if 'x' in faces:t.quad(mat,c(-1,0,-1),c(-1,0,1),c(-1,1,1),c(-1,1,-1),uv)
        if 'Y' in faces:t.quad(mat,c(-1,1,1),c(1,1,1),c(1,1,-1),c(-1,1,-1),uv)
        if 'y' in faces:t.quad(mat,c(-1,0,-1),c(1,0,-1),c(1,0,1),c(-1,0,1),uv)
        s.add(t,M)
        if col:s.colbox(sx,sy,sz,M)
        return s
    def lathe(s,mat,prof,seg=16,M=None,uv=1.0,smooth=True,arc=360,sx=1,sz=1,flip=False):
        """profilo [(r,y),...] ruotato attorno a y"""
        prof=np.asarray(prof,float);n=len(prof);M=np.eye(4) if M is None else M
        d=np.gradient(prof,axis=0);nr=np.stack([d[:,1],-d[:,0]],1);nr/=np.maximum(np.linalg.norm(nr,axis=1,keepdims=True),1e-9)
        L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(prof,axis=0),axis=1))]);rm=max(prof[:,0].max(),.01)
        P=[];N=[];U=[];I=[]
        rows=[(i,) for i in range(n)]
        if smooth:
            for k in range(seg+1):
                a=math.radians(arc*k/seg);ca,sa=math.cos(a),math.sin(a)
                for i in range(n):P.append([prof[i,0]*ca*sx,prof[i,1],prof[i,0]*sa*sz]);N.append([nr[i,0]*ca/sx,nr[i,1],nr[i,0]*sa/sz]);U.append([k/seg*max(1,round(2*math.pi*rm*uv)),-L[i]*uv])
            for k in range(seg):
                for i in range(n-1):a=k*n+i;b=a+n;I+=[a,a+1,b,b,a+1,b+1]
        else:
            for k in range(seg):
                a0,a1,am=[math.radians(arc*q/seg) for q in(k,k+1,k+.5)]
                for i in range(n-1):
                    e=prof[i+1]-prof[i];q=np.array([e[1],-e[0]]);q/=max(np.linalg.norm(q),1e-9);b=len(P)
                    for (a,ii) in((a0,i),(a0,i+1),(a1,i+1),(a1,i)):P.append([prof[ii,0]*math.cos(a)*sx,prof[ii,1],prof[ii,0]*math.sin(a)*sz]);N.append([q[0]*math.cos(am)/sx,q[1],q[0]*math.sin(am)/sz]);U.append([(a/math.radians(arc))*max(1,round(2*math.pi*rm*uv)),-L[ii]*uv])
                    I+=[b,b+1,b+2,b,b+2,b+3]
        N=np.array(N);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
        I=np.array(I)
        if flip:I=I.reshape(-1,3)[:,::-1].ravel();N=-N
        return s.raw(mat,P,N,U,I,M)
    def cyl(s,mat,r,h,seg=12,M=None,uv=1.0,r2=None,cap=True,col=False,smooth=True):
        r2=r if r2 is None else r2;s.lathe(mat,[(r,0),(r2,h)],seg,M,uv,smooth)
        if cap:
            for y,rr,f in((h,r2,1),(0,r,-1)):
                if rr<=0:continue
                P=[[0,y,0]]+[[rr*math.cos(2*math.pi*k/seg),y,rr*math.sin(2*math.pi*k/seg)] for k in range(seg)];I=[]
                for k in range(seg):a,b=1+k,1+(k+1)%seg;I+=[0,b,a] if f>0 else [0,a,b]
                s.raw(mat,P,[[0,f,0]]*len(P),[[p[0]*uv,p[2]*uv] for p in P],I,M)
        if col:s.colcyl(max(r,r2),h,M)
        return s
    def tube(s,mat,pts,r,seg=8,M=None,uv=1.0,r2=None):
        pts=np.asarray(pts,float);n=len(pts);P=[];N=[];U=[];I=[];L=0;up=np.array([0,1,0.01])
        for i in range(n):
            t=pts[min(i+1,n-1)]-pts[max(i-1,0)];t/=max(np.linalg.norm(t),1e-9);u=up if abs(t@up)<.95 else np.array([1,0,0.01]);a=np.cross(u,t);a/=np.linalg.norm(a);b=np.cross(t,a);rr=r if r2 is None else r+(r2-r)*i/(n-1)
            if i:L+=np.linalg.norm(pts[i]-pts[i-1])
            for k in range(seg+1):
                w=2*math.pi*k/seg;d=a*math.cos(w)+b*math.sin(w);P.append(pts[i]+d*rr);N.append(d);U.append([k/seg*max(1,round(6.28*r*uv)),L*uv])
        for i in range(n-1):
            for k in range(seg):a=i*(seg+1)+k;b=a+seg+1;I+=[a,a+1,b,b,a+1,b+1]
        return s.raw(mat,P,N,U,I,M)
    def cima(s,pts,r,seg=4,mat='cordame'):
        # corda sottile: il raggio viaggia nella u, e lo shader la tiene larga almeno un pixel
        q=Mesh('t');q.tube(mat,pts,r,seg)
        for P,N,U,I in q.p[mat]:s.raw(mat,P,N,np.stack([np.full(len(P),r),np.asarray(U)[:,1]*.02],1),I)
        return s
    # collisioni
    def colmesh(s,P,I,M=None):
        P=np.asarray(P,float)
        if M is not None:P=(M[:3,:3]@P.T).T+M[:3,3]
        s.col.append((P,np.asarray(I,np.uint32).ravel()));return s
    def colbox(s,sx,sy,sz,M=None):
        x,z=sx/2,sz/2;P=[[i*x,j*sy,k*z] for i in(-1,1) for j in(0,1) for k in(-1,1)]
        return s.colmesh(P,[0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6,0,2,6,0,6,4,1,5,7,1,7,3],M)
    def colcyl(s,r,h,M=None,seg=8):
        P=[[r*math.cos(2*math.pi*k/seg),y,r*math.sin(2*math.pi*k/seg)] for y in(0,h) for k in range(seg)]+[[0,0,0],[0,h,0]];I=[]
        for k in range(seg):q=(k+1)%seg;I+=[k,k+seg,q,q,k+seg,q+seg,2*seg,k,q,2*seg+1,q+seg,k+seg]
        return s.colmesh(P,I,M)
    def tris(s):return sum(len(a[3])//3 for l in s.p.values() for a in l)
def write(path,meshes,skipcol=False):
    """meshes: lista di Mesh (un nodo ciascuno) oppure (Mesh, matrice)"""
    bin_=bytearray();acc=[];bv=[];mats=[];mi={};nodes=[];ms=[]
    def put(a,t,target=None,mm=False):
        while len(bin_)%4:bin_.append(0)
        b=a.tobytes();v={'buffer':0,'byteOffset':len(bin_),'byteLength':len(b)}
        if target:v['target']=target
        bv.append(v);bin_.extend(b);A={'bufferView':len(bv)-1,'componentType':5126 if a.dtype==np.float32 else 5125,'count':a.size if t=='SCALAR' else len(a),'type':t}
        if mm:A['min']=[float(x) for x in a.min(0)];A['max']=[float(x) for x in a.max(0)]
        acc.append(A);return len(acc)-1
    for m in meshes:
        M=None
        if isinstance(m,tuple):m,M=m
        pr=[]
        for k,l in m.p.items():
            if k not in mi:mi[k]=len(mats);c=m.colors.get(k,[1,1,1,1]);mats.append({'name':k,'pbrMetallicRoughness':{'baseColorFactor':[float(x) for x in c],'roughnessFactor':.8,'metallicFactor':0}})
            o=0;I=[]
            for a in l:I.append(a[3]+o);o+=len(a[0])
            P=np.concatenate([a[0] for a in l]).astype(np.float32);N=np.concatenate([a[1] for a in l]).astype(np.float32);U=np.concatenate([a[2] for a in l]).astype(np.float32);I=np.concatenate(I).astype(np.uint32)
            q={'POSITION':put(P,'VEC3',34962,True),'NORMAL':put(N,'VEC3',34962),'TEXCOORD_0':put(U,'VEC2',34962)};vc=m.vc.get(k,[])
            if any(c is not None for c in vc):q['COLOR_0']=put(np.concatenate([np.ones((len(a[0]),4)) if c is None else (c if c.shape[1]==4 else np.c_[c,np.ones(len(c))]) for a,c in zip(l,vc)]).astype(np.float32),'VEC4',34962)
            w2=m.w2.get(k,[])
            if any(w is not None for w in w2):q['TEXCOORD_1']=put(np.concatenate([np.zeros((len(a[0]),2)) if w is None else (np.tile(np.asarray(w,float),(len(a[0]),1)) if np.ndim(w)==1 else w) for a,w in zip(l,w2)]).astype(np.float32),'VEC2',34962)
            tg=m.tg.get(k,[])
            if tg and all(g is not None for g in tg):q['TANGENT']=put(np.concatenate(tg).astype(np.float32),'VEC4',34962)
            pr.append({'attributes':q,'indices':put(I,'SCALAR',34963),'material':mi[k]})
        n={'name':m.name}
        if pr:ms.append({'name':m.name,'primitives':pr});n['mesh']=len(ms)-1
        if M is not None:n['matrix']=[float(x) for x in M.T.ravel()]
        nodes.append(n)
        if m.col and not skipcol:
            o=0;I=[];P=[]
            for p,i in m.col:I.append(i+o);P.append(p);o+=len(p)
            P=np.concatenate(P).astype(np.float32);I=np.concatenate(I).astype(np.uint32)
            ms.append({'name':m.name+'_c','primitives':[{'attributes':{'POSITION':put(P,'VEC3',34962,True)},'indices':put(I,'SCALAR',34963)}]});n={'name':m.name+'-colonly','mesh':len(ms)-1}
            if M is not None:n['matrix']=[float(x) for x in M.T.ravel()]
            nodes.append(n)
    while len(bin_)%4:bin_.append(0)
    j={'asset':{'version':'2.0','generator':'marea-arcana kit'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':ms,'materials':mats,'accessors':acc,'bufferViews':bv,'buffers':[{'byteLength':len(bin_)}]}
    js=json.dumps(j,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
    os.makedirs(os.path.dirname(path) or '.',exist_ok=True)
    with open(path,'wb') as f:f.write(struct.pack('<III',0x46546C67,2,28+len(js)+len(bin_))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bin_),0x004E4942)+bytes(bin_))
