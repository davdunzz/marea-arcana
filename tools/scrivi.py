"""Scrive GLB con scheletro comune, colori ai vertici ed eventuali espressioni."""
import json,struct,numpy as np
from personaggi import NOMI,IX,RW,PAR,base as _pb,sk as _psk,m2q
def scrivi_testa(percorso,meshes,occhi,forme=()):
    """meshes: [(nome,[(mat,col,P,N,UV,COL|None,I,J,W,[(dP,dN)...]|None)])]; occhi: [(nome,pivot,mat,P,N,UV,I)]"""
    B=bytearray();acc=[];bv=[]
    def put(a,t,mm=False,tgt=None,norm=False):
        while len(B)%4:B.append(0)
        b=a.tobytes();v={'buffer':0,'byteOffset':len(B),'byteLength':len(b)}
        if tgt:v['target']=tgt
        bv.append(v);B.extend(b);ct={'float32':5126,'uint32':5125,'uint16':5123,'uint8':5121}[a.dtype.name];A={'bufferView':len(bv)-1,'componentType':ct,'count':a.size if t=='SCALAR' else len(a),'type':t}
        if norm:A['normalized']=True
        if mm:b2=a.reshape(len(a),-1);A['min']=[float(x) for x in b2.min(0)];A['max']=[float(x) for x in b2.max(0)]
        acc.append(A);return len(acc)-1
    n=len(NOMI);nodes=[]
    for i in range(n):
        d={'name':NOMI[i]};L=_pb.L[_psk[i]] if PAR[i]>=0 else RW[i];d['translation']=[float(x) for x in L[:3,3]];d['rotation']=[float(x) for x in m2q(L[:3,:3])];ch=[k for k in range(n) if PAR[k]==i]
        if ch:d['children']=ch
        nodes.append(d)
    ib=put(np.linalg.inv(RW).transpose(0,2,1).astype(np.float32).reshape(-1,16),'MAT4');mats=[];MI={};J={'asset':{'version':'2.0'},'scene':0,'skins':[{'joints':list(range(n)),'inverseBindMatrices':ib,'skeleton':0}],'meshes':[]};radici=[0];f=np.float32
    def mat(k,col):
        q=(k,tuple(col))
        if q not in MI:MI[q]=len(mats);mats.append({'name':k,'pbrMetallicRoughness':{'baseColorFactor':[float(x) for x in col],'metallicFactor':0,'roughnessFactor':.8}})
        return MI[q]
    for mn,parti in meshes:
        pr=[];nomi=None
        for(k,col,P,N,U,C,I,jo,w,mo) in parti:
            at={'POSITION':put(P.astype(f),'VEC3',True,34962),'NORMAL':put(N.astype(f),'VEC3',tgt=34962),'TEXCOORD_0':put(U.astype(f),'VEC2',tgt=34962)}
            if C is not None:at['COLOR_0']=put((np.clip(C,0,1)*255+.5).astype(np.uint8),'VEC4',tgt=34962,norm=True)
            W=w.astype(f);W/=W.sum(1,keepdims=True);at['JOINTS_0']=put(jo.astype(np.uint8),'VEC4',tgt=34962);at['WEIGHTS_0']=put(W,'VEC4',tgt=34962)
            q={'attributes':at,'indices':put(I.astype(np.uint32).ravel(),'SCALAR',tgt=34963),'material':mat(k,col)}
            if mo:q['targets']=[{'POSITION':put(a.astype(f),'VEC3',True,34962),'NORMAL':put(b.astype(f),'VEC3',tgt=34962)} for a,b in mo];nomi=list(forme)
            pr.append(q)
        m={'name':mn,'primitives':pr}
        if nomi:m['extras']={'targetNames':nomi};m['weights']=[0.0]*len(nomi)
        J['meshes'].append(m);nodes.append({'name':mn,'mesh':len(J['meshes'])-1,'skin':0});radici.append(len(nodes)-1)
    for(mn,pv,k,P,N,U,I) in occhi:
        J['meshes'].append({'name':mn,'primitives':[{'attributes':{'POSITION':put((P-pv).astype(f),'VEC3',True,34962),'NORMAL':put(N.astype(f),'VEC3',tgt=34962),'TEXCOORD_0':put(U.astype(f),'VEC2',tgt=34962)},'indices':put(I.astype(np.uint32).ravel(),'SCALAR',tgt=34963),'material':mat(k,[1,1,1,1])}]});nodes.append({'name':mn,'mesh':len(J['meshes'])-1,'translation':[float(x) for x in pv]});radici.append(len(nodes)-1)
    J.update(nodes=nodes,accessors=acc,bufferViews=bv,materials=mats,scenes=[{'nodes':radici}])
    while len(B)%4:B.append(0)
    J['buffers']=[{'byteLength':len(B)}];js=json.dumps(J,separators=(',',':')).encode();js+=b' '*(-len(js)%4);open(percorso,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(B))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(B),0x004E4942)+bytes(B));return len(B)
