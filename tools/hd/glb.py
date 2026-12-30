"""Legge e riscrive un .glb semplice (solo numeri, niente immagini): per i ritocchi dopo la cottura della luce."""
import json,struct,numpy as np
T={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'};C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
class Glb:
    def __init__(s,f):
        s.f=f;d=open(f,'rb').read();n=struct.unpack('<I',d[12:16])[0];s.j=json.loads(d[20:20+n]);s.b=bytearray(d[28+n:]);s.mat=[x['name'] for x in s.j['materials']];s.nuovi={}
    def acc(s,i):
        if i in s.nuovi:return s.nuovi[i]
        a=s.j['accessors'][i];v=s.j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);c=C[a['type']];return np.frombuffer(bytes(s.b[o:o+a['count']*c*np.dtype(T[a['componentType']]).itemsize]),T[a['componentType']]).reshape(-1,c).copy()
    def metti(s,i,v):s.nuovi[i]=v
    def scrivi(s,f=None):
        o=bytearray();bv=[]
        for i,a in enumerate(s.j['accessors']):
            v=s.acc(i);t=s.j['bufferViews'][a['bufferView']].get('target');v=v.astype(T[a['componentType']]);d=v.tobytes()
            while len(o)%4:o+=b'\0'
            q={'buffer':0,'byteOffset':len(o),'byteLength':len(d)}
            if t:q['target']=t
            bv.append(q);o+=d;a['bufferView']=i;a.pop('byteOffset',None);a['count']=len(v)
            if 'min' in a:a['min']=[float(x) for x in v.min(0)];a['max']=[float(x) for x in v.max(0)]
        s.j['bufferViews']=bv
        while len(o)%4:o+=b'\0'
        s.j['buffers']=[{'byteLength':len(o)}];J=json.dumps(s.j,separators=(',',':'),ensure_ascii=False).encode()
        while len(J)%4:J+=b' '
        open(f or s.f,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(J)+len(o))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(o),0x004E4942)+bytes(o))
