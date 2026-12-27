"""Le pareti scansionate sono gusci tagliati di netto: qui i bordi si piegano all'indietro, cosi' spariscono nel pendio (o l'uno nell'altro, negli scogli in mare).
Si lancia dopo rocce.py; un segno nel file evita di piegarle due volte."""
import json,struct,cv2,numpy as np
from scipy import ndimage as ndi
O='/home/claude/marea-arcana/assets/models/natura/'
def piega(k,D,A):
    f=O+k+'.glb';b=bytearray(open(f,'rb').read());l=struct.unpack('<I',b[12:16])[0];j=json.loads(bytes(b[20:20+l]));bi=bytearray(b[28+l:])
    if j['asset'].get('extras',{}).get('bordi'):print(k,'gia piegata');return
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];n={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1}[a['type']];o=v.get('byteOffset',0)+a.get('byteOffset',0);assert not v.get('byteStride') or v['byteStride']==n*4;return np.frombuffer(bi,np.uint32 if a['componentType']==5125 else np.float32,a['count']*n,o).reshape(-1,n).astype(np.float64 if a['componentType']!=5125 else np.int64),o
    pr=[m['primitives'][0] for m in j['meshes']];P,_=acc(pr[0]['attributes']['POSITION']);I=acc(pr[0]['indices'])[0].reshape(-1,3)
    # la sagoma vista di fronte, senza i buchini della scansione; la distanza dal bordo si sfuma, altrimenti la piega fa le costole
    q=.08;lo=P[:,:2].min(0)-1;S=np.ceil((P[:,:2].max(0)+1-lo)/q).astype(int);im=np.zeros((S[1],S[0]),np.uint8);X=np.round((P[:,:2]-lo)/q*16).astype(np.int32)
    for a in I:cv2.fillConvexPoly(im,X[a],1,cv2.LINE_8,4)
    im=ndi.binary_fill_holes(cv2.morphologyEx(im,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)));di=ndi.gaussian_filter(ndi.distance_transform_edt(im)*q,D*.30/q);gy,gx=np.gradient(di,q);su=lambda a,p:ndi.map_coordinates(a,[(p[:,1]-lo[1])/q-.5,(p[:,0]-lo[0])/q-.5],order=1,mode='nearest')
    for p in pr:
        P,o=acc(p['attributes']['POSITION']);N,on=acc(p['attributes']['NORMAL']);d=su(di,P);t=np.clip((d-.05*D)/D,0,1);f_=A*(1-t*t*(3-2*t));df=-A*6*t*(1-t)/D;gr=np.c_[su(gx,P),su(gy,P)]*df[:,None]
        P[:,2]-=f_;N[:,0]+=gr[:,0]*N[:,2];N[:,1]+=gr[:,1]*N[:,2];N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);bi[o:o+P.size*4]=P.astype('<f4').tobytes();bi[on:on+N.size*4]=N.astype('<f4').tobytes();a=j['accessors'][p['attributes']['POSITION']];a['min'],a['max']=P.min(0).astype(np.float32).tolist(),P.max(0).astype(np.float32).tolist()
    j['asset'].setdefault('extras',{})['bordi']=1;s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(f,'wb').write(struct.pack('<4sIIII',b'glTF',2,28+len(s)+len(bi),len(s),0x4E4F534A)+s+struct.pack('<II',len(bi),0x004E4942)+bytes(bi))
def punte(k,L=7.5,giu=.88,indietro=1.6):
    """una parete tagliata a squadra finisce come le rocce vere: le due estremita' scendono verso terra, ognuna a modo suo"""
    f=O+k+'.glb';b=bytearray(open(f,'rb').read());l=struct.unpack('<I',b[12:16])[0];j=json.loads(bytes(b[20:20+l]));bi=bytearray(b[28+l:])
    if j['asset'].get('extras',{}).get('punte'):print(k,'ha gia le punte');return
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];n={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1}[a['type']];o=v.get('byteOffset',0)+a.get('byteOffset',0);return np.frombuffer(bi,np.float32,a['count']*n,o).reshape(-1,n).astype(np.float64),o
    pr=[m['primitives'][0] for m in j['meshes']];P0=acc(pr[0]['attributes']['POSITION'])[0];x0,x1,H=P0[:,0].min(),P0[:,0].max(),P0[:,1].max();r=np.random.default_rng(11);R=r.uniform(0,6.28,(2,8))
    def onda(t,q):return .28*np.sin(t*.62+q[0])+.20*np.sin(t*1.31+q[1])
    def campo(P):
        # si abbassa e si tira indietro, senza mai spostare i punti di lato: cosi' nessun triangolo si rovescia
        Q=P.copy()
        for lato in(0,1):
            d=(P[:,0]-x0) if lato==0 else (x1-P[:,0]);u=1-np.clip(d/(L*(1-.22*lato)),0,1);u=u*u*(3-2*u);q=R[lato]
            Q[:,1]-=P[:,1]*np.clip(giu*u*(1+1.5*(1-u)*onda(P[:,0]*1.3,q[:2])),0,.88);Q[:,2]-=indietro*u*(1+1.1*(1-u)*onda(P[:,1]*1.1,q[2:4]))
        return Q
    for p in pr:
        P,o=acc(p['attributes']['POSITION']);N,on=acc(p['attributes']['NORMAL']);e=.02;Q=campo(P);J=np.stack([(campo(P+np.eye(3)[i]*e)-campo(P-np.eye(3)[i]*e))/(2*e) for i in range(3)],2)
        N=np.einsum('nij,nj->ni',np.linalg.inv(J).transpose(0,2,1),N);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);print(k,'verso',np.linalg.det(J).min().round(2),np.linalg.det(J).max().round(2))
        bi[o:o+Q.size*4]=Q.astype('<f4').tobytes();bi[on:on+N.size*4]=N.astype('<f4').tobytes();a=j['accessors'][p['attributes']['POSITION']];a['min'],a['max']=Q.min(0).astype(np.float32).tolist(),Q.max(0).astype(np.float32).tolist()
    j['asset'].setdefault('extras',{})['punte']=1;s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(f,'wb').write(struct.pack('<4sIIII',b'glTF',2,28+len(s)+len(bi),len(s),0x4E4F534A)+s+struct.pack('<II',len(bi),0x004E4942)+bytes(bi))
def lontane(tri=180):
    """un terzo modello, da poche decine di triangoli, per le scogliere all'orizzonte: si saldano le cuciture e ogni triangolo riprende le uv dall'isola che copre"""
    import sys;sys.path.insert(0,O+'../../../tools');from alberi_veri import snellisci;from kit import load,Mesh,write;from scipy.spatial import cKDTree;from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components
    ms=[]
    for k in('scogliaA','scogliaB','scogliaC'):
        n,m,P,N,U,I,c=load(O+k+'.glb')[1];I=np.asarray(I).ravel().astype(int);T=I.reshape(-1,3);e=np.concatenate([T[:,[0,1]],T[:,[1,2]]]);_,isola=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(P),len(P))),False)
        _,ix,iv=np.unique(np.round(P,2),axis=0,return_index=True,return_inverse=True);p,no,_u,i=snellisci(P[ix],N[ix],U[ix],iv.ravel()[I],tri,.9);i=i.reshape(-1,3);vicino=T[cKDTree(P[T].mean(1)).query(p[i].mean(1))[1],0];Q=p[i].reshape(-1,3);M=no[i].reshape(-1,3);V=np.zeros((len(Q),2));qi=np.repeat(isola[vicino],3)
        for s in np.unique(qi):a=np.flatnonzero(isola==s);z=qi==s;V[z]=U[a[cKDTree(P[a]).query(Q[z])[1]]]
        x=Mesh(k+'_2');x.raw(m,Q,M,V,np.arange(len(Q)));ms.append(x);print(k,len(T),'->',len(i))
    write(O+'scoglie_lontane.glb',ms)
if __name__=='__main__':piega('scogliaA',2.6,3.4);piega('scogliaB',1.1,1.7);piega('scogliaC',2.4,3.0);punte('scogliaA');lontane()
