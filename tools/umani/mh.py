"""Corpi umani veri: maglia di base, forme, pelli, capelli e abiti di MakeHuman (CC0), letti dal pacchetto pubblico ara3d-data."""
import gzip,struct,json,os,numpy as np
D='/home/claude/fonti/npm/ara3d-data/package/assets/'
def pacco(f):
    b=gzip.open(D+f).read();n=struct.unpack('<I',b[4:8])[0];h=json.loads(b[8:8+n]);o=8+n;A={}
    for a in h['arrays']:
        t={'Uint32Array':np.uint32,'Float32Array':np.float32,'Uint8Array':np.uint8,'Uint16Array':np.uint16,'Int16Array':np.int16,'Int8Array':np.int8,'Int32Array':np.int32}[a['type']];A[a['name']]=np.frombuffer(b,t,a['length'],o+a['offset'])
    return h['meta'],A
