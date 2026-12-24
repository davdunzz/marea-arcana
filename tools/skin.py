"""Lettura di mesh con ossa e scrittura GLB con scheletro."""
import json,struct,os,numpy as np
from kit import quat,CT,NC
class G:
    def __init__(s,path):
        if path.endswith('.glb'):
            b=open(path,'rb').read();l=struct.unpack('<I',b[12:16])[0];s.j=json.loads(b[20:20+l]);s.b=[b[28+l:]]
        else:s.j=json.load(open(path));s.b=[open(os.path.join(os.path.dirname(path),x['uri'].replace('%20',' ')),'rb').read() for x in s.j['buffers']]
        n=s.j['nodes'];s.par=[-1]*len(n)
        for i,x in enumerate(n):
            for c in x.get('children',[]):s.par[c]=i
        s.L=[s.loc(x) for x in n];s.W=[None]*len(n)
        for i in range(len(n)):s.w(i)
    def loc(s,n):
        if 'matrix' in n:return np.array(n['matrix']).reshape(4,4).T
        M=np.eye(4);M[:3,:3]=quat(n.get('rotation',[0,0,0,1]))@np.diag(n.get('scale',[1,1,1]));M[:3,3]=n.get('translation',[0,0,0]);return M
    def w(s,i):
        if s.W[i] is None:s.W[i]=s.L[i] if s.par[i]<0 else s.w(s.par[i])@s.L[i]
        return s.W[i]
    def acc(s,i):
        a=s.j['accessors'][i];v=s.j['bufferViews'][a['bufferView']];n=NC[a['type']];dt=np.dtype(CT[a['componentType']]);o=v.get('byteOffset',0)+a.get('byteOffset',0);st=v.get('byteStride',0) or n*dt.itemsize
        raw=np.frombuffer(s.b[v['buffer']],np.uint8,count=(a['count']-1)*st+n*dt.itemsize,offset=o);r=np.lib.stride_tricks.as_strided(raw,(a['count'],n*dt.itemsize),(st,1)).copy().view(dt).reshape(a['count'],n)
        return r.astype(np.float32)/np.iinfo(dt).max if a.get('normalized') else r
    def skins(s):
        """-> lista (nome mesh, materiale, colore, P,N,UV,I, giunti(nomi), pesi) in posa di riposo, metri"""
        out=[]
        for ni,n in enumerate(s.j['nodes']):
            if 'mesh' not in n or 'skin' not in n:continue
            sk=s.j['skins'][n['skin']];ib=s.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);J=np.stack([s.W[k] for k in sk['joints']])@ib;names=[s.j['nodes'][k]['name'] for k in sk['joints']]
            for p in s.j['meshes'][n['mesh']]['primitives']:
                A=p['attributes'];P=s.acc(A['POSITION']).astype(float);N=s.acc(A['NORMAL']).astype(float);U=s.acc(A['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in A else np.zeros((len(P),2));jo=s.acc(A['JOINTS_0']).astype(int);w=s.acc(A['WEIGHTS_0']).astype(float);w/=np.maximum(w.sum(1,keepdims=True),1e-9)
                B=(J[jo]*w[...,None,None]).sum(1);P=np.einsum('nij,nj->ni',B,np.c_[P,np.ones(len(P))])[:,:3];N=np.einsum('nij,nj->ni',B[:,:3,:3],N);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
                m=s.j['materials'][p['material']];out.append((s.j['meshes'][n['mesh']]['name'],m['name'],m.get('pbrMetallicRoughness',{}).get('baseColorFactor',[1,1,1,1]),P,N,U,s.acc(p['indices']).ravel().astype(np.uint32),[names[k] for k in range(len(names))],jo,w))
        return out
