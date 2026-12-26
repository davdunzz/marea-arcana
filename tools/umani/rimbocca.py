"""La camicia sta dentro i calzoni: toglie dai corpi il lembo che resterebbe fuori sotto la cintura. Si puo' rilanciare senza danni.
   python3 tools/umani/rimbocca.py cm rm …"""
import json,struct,sys,os
import numpy as np
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/models/corpi/')
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def rimbocca(nome,y=1.058):
    p=D+nome+'.glb';b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);t=20+n;B=bytearray(b[t+8:]);tolti=0
    def off(i):a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];return a,v.get('byteOffset',0)+a.get('byteOffset',0),v.get('byteStride',0)
    nomi=lambda q:j['materials'][q['material']]['name'].split('.')[0]
    allievo=nome.startswith('allievo')      # sotto la veste nera si vedono solo il collo e i polsini: il resto bucherebbe le maniche
    if not allievo and not any(nomi(q)=='lana3' for m in j['meshes'] for q in m['primitives']):return 0      # senza calzoni niente da rimboccare
    for m in j['meshes']:
        for q in m['primitives']:
            if nomi(q)!='lino2':continue
            a,o,s=off(q['attributes']['POSITION']);assert not s or s==12;P=np.frombuffer(bytes(B[o:o+12*a['count']]),np.float32).reshape(-1,3)
            if not allievo and not .88<P[:,1].min()<.98:continue
            a,o,_=off(q['indices']);d=CT[a['componentType']];I=np.frombuffer(bytes(B[o:o+a['count']*d().itemsize]),d).reshape(-1,3);X=np.abs(P[:,0]);buono=(X>=.53)|((X<.12)&(P[:,1]>1.36)) if allievo else P[:,1]>=y;k=buono[I].any(1);J=I[k];B[o:o+J.size*d().itemsize]=J.astype(d).tobytes();tolti+=len(I)-len(J);a['count']=int(J.size)
            if 'min' in a:a['min']=[int(J.min())];a['max']=[int(J.max())]
    if tolti:
        s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);out=b'glTF'+struct.pack('<II',2,12+8+len(s)+8+len(B))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B);open(p,'wb').write(out)
    return tolti
def _unit(a):return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
def orli(nome,largo=.012):
    """Il risvolto degli orli (la stoffa che si ripiega in dentro) in curva a volte usciva dalla parte sbagliata, come dentini neri intorno al collo e alle maniche: lo rifa' perpendicolare all'orlo."""
    p=D+nome+'.glb';b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);t=20+n;B=bytearray(b[t+8:]);tot=0
    def prendi(i,c):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);d=CT[a['componentType']];k=a['count']*(1 if a['type']=='SCALAR' else c);assert v.get('byteStride',0) in(0,c*d().itemsize);return o,np.frombuffer(bytes(B[o:o+k*d().itemsize]),d).reshape(-1,c).copy()
    for m in j['meshes']:
        for q in m['primitives']:
            A=q['attributes'];oP,P=prendi(A['POSITION'],3);oN,N=prendi(A['NORMAL'],3);_,U=prendi(A['TEXCOORD_0'],2);_,V=prendi(A['TEXCOORD_1'],2);_,I=prendi(q['indices'],3);I=I.astype(int);z=V[:,0]<1e-6;fatto=False
            for sp in(.002,.003,.004,.005,.006):
                S1=z&(np.abs(U[:,1]-sp)<2e-5);S2=z&(np.abs(U[:,1]-sp-.018)<2e-5)
                if S2.sum()<10:continue
                S0=z&(np.abs(U[:,1])<1e-6);pa=np.full(len(P),-1);pb=np.full(len(P),-1);v=I[S2[I].any(1)&S1[I].any(1)];w=I[S1[I].any(1)&S0[I].any(1)]
                for a,c in((0,1),(1,2),(2,0),(1,0),(2,1),(0,2)):
                    k=S2[v[:,a]]&S1[v[:,c]]&(np.abs(U[v[:,a],0]-U[v[:,c],0])<1e-6);pa[v[k,a]]=v[k,c]
                    k=S1[w[:,a]]&S0[w[:,c]]&(np.abs(U[w[:,a],0]-U[w[:,c],0])<1e-6);pb[w[k,a]]=w[k,c]
                # per ogni punto: normale della stoffa di fuori e direzione verso l'interno del pezzo
                _,gr=np.unique(np.round(P,5),axis=0,return_inverse=True);gr=gr.ravel();F=I[~(S1[I].any(1)|S2[I].any(1))];X=P[F].astype(float);fn=np.cross(X[:,1]-X[:,0],X[:,2]-X[:,0]);nf=np.zeros((gr.max()+1,3));ce=np.zeros_like(nf);cc=X.mean(1)
                for i in range(3):np.add.at(nf,gr[F[:,i]],fn);np.add.at(ce,gr[F[:,i]],_unit(cc-X[:,i]))
                E={}
                for x in v[S2[v].sum(1)==2]:
                    a,c=[y for y in x if S2[y]];E.setdefault(a,[]).append(c);E.setdefault(c,[]).append(a)
                visti=set()
                for a in E:
                    if a in visti:continue
                    g=[a];visti.add(a)
                    while True:
                        s=[x for x in E[g[-1]] if x not in visti]
                        if not s:break
                        visti.add(s[0]);g.append(s[0])
                    g=np.array(g);g=g[(pa[g]>=0)];g=g[pb[pa[g]]>=0]
                    if len(g)<8:continue
                    p0=P[pb[pa[g]]].astype(float);l=min(3,len(g)//6);giro=lambda a,w=(1,2,3,2,1):sum(np.roll(a,i-len(w)//2,0)*k for i,k in enumerate(w))
                    no=_unit(giro(nf[gr[pb[pa[g]]]],(1,2,3,3,3,2,1)));liscio=giro(p0)/9;tg=_unit(np.roll(liscio,-l,0)-np.roll(liscio,l,0));no=_unit(no-(no*tg).sum(1)[:,None]*tg)
                    dentro=giro(ce[gr[pb[pa[g]]]]);x=np.cross(no,tg);s=np.sign(np.median((_unit(dentro)*x).sum(1))) or 1.;x=x*s;p1=p0-no*sp
                    for _ in range(2):x=_unit(np.roll(x,1,0)+2*x+np.roll(x,-1,0))
                    P[pa[g]]=p1.astype(np.float32);P[g]=(p1+x*largo-no*.003).astype(np.float32);N[g]=(-no).astype(np.float32);N[pa[g]]=_unit(-x-no*.25).astype(np.float32);tot+=len(g);fatto=True
            if fatto:
                B[oP:oP+P.nbytes]=P.tobytes();B[oN:oN+N.nbytes]=N.tobytes();a=j['accessors'][A['POSITION']];a['min']=[float(x) for x in P.min(0)];a['max']=[float(x) for x in P.max(0)]
    if tot:
        s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(p,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(s)+8+len(B))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B))
    return tot
def pelle(nome,oltre=.015,giu=.008):
    """Tra il bordo del vestito e la pelle non devono restare fessure: la pelle continua ancora un poco sotto la stoffa (non verso il collo: li' c'e' la testa). E vicino al collo si scurisce meno, cosi' si unisce a quella della testa."""
    p=D+nome+'.glb';b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);t=20+n;B=bytearray(b[t+8:])
    if j['asset'].get('extras',{}).get('pelle'):return 0
    tot=0
    for m in j['meshes']:
        for q in m['primitives']:
            if j['materials'][q['material']]['name'].split('.')[0]!='cute':continue
            dat={}
            for k,i in list(q['attributes'].items())+[('I',q['indices'])]:
                a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);d=CT[a['componentType']];c=1 if k=='I' else NC[a['type']];dat[k]=np.frombuffer(bytes(B[o:o+a['count']*c*d().itemsize]),d).reshape(-1,3 if k=='I' else c).copy()
            P=dat['POSITION'].astype(float);I=dat['I'].astype(int);_,gr=np.unique(np.round(P,5),axis=0,return_inverse=True);gr=gr.ravel();C=dat['COLOR_0'];M=float(np.iinfo(C.dtype).max) if C.dtype.kind=='u' else 1.;a_=np.clip((C[:,:3]/M/.62-.45)/.6,0,1);C[:,:3]=(.62*(.84+.16*a_)*M).astype(C.dtype)
            e=np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]);ge=gr[e];chi={(x,y) for x,y in ge};sp=np.array([(y,x) not in chi and x!=y for x,y in ge]);e=e[sp]      # lati di bordo
            X=P[I];fn=np.cross(X[:,1]-X[:,0],X[:,2]-X[:,0]);nf=np.zeros((gr.max()+1,3));ce=np.zeros_like(nf);cc=X.mean(1)
            for i in range(3):np.add.at(nf,gr[I[:,i]],fn);np.add.at(ce,gr[I[:,i]],_unit(cc-X[:,i]))
            nf=_unit(nf);G={}
            for x,y in gr[e]:G.setdefault(x,set()).add(y);G.setdefault(y,set()).add(x)
            pos=np.zeros((gr.max()+1,3));pos[gr]=P;vv=np.unique(e);bb=np.unique(gr[e]);fu=np.zeros_like(nf)
            for x in bb:
                l=list(G[x]);tg=_unit(pos[l[0]]-pos[l[-1]]) if len(l)>1 else _unit(pos[l[0]]-pos[x]);f_=-(ce[x]-nf[x]*(ce[x]@nf[x]));f_=f_-tg*(f_@tg);fu[x]=_unit(f_)
            for _ in range(4):
                z=fu.copy()
                for x in bb:z[x]=_unit(fu[x]*2+sum(fu[y] for y in G[x]))
                fu=z
            ix=np.full(len(P),-1);ix[vv]=len(P)+np.arange(len(vv));nuovi={k:np.concatenate([w,w[vv]]) for k,w in dat.items() if k!='I'};su=np.clip((.55-fu[gr[vv],1])/.4,0,1)[:,None];np_=P[vv]+fu[gr[vv]]*oltre*su-nf[gr[vv]]*giu*(.2+.8*su);nuovi['POSITION']=np.concatenate([P,np_]).astype(np.float32)
            if 'TEXCOORD_0' in nuovi:nuovi['TEXCOORD_0'][len(P):,1]+=oltre
            x,y=e.T;I2=np.concatenate([I,np.stack([y,x,ix[x]],1),np.stack([y,ix[x],ix[y]],1)]);nuovi['I']=I2.astype(np.uint32);tot+=len(I2)-len(I)
            for k,w in nuovi.items():
                while len(B)%4:B.append(0)
                i=q['indices'] if k=='I' else q['attributes'][k];a=j['accessors'][i];j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':w.nbytes,'target':34963 if k=='I' else 34962});B.extend(w.tobytes());a['bufferView']=len(j['bufferViews'])-1;a.pop('byteOffset',0)
                if k=='I':a['count']=int(w.size);a['componentType']=5125;a.pop('min',0);a.pop('max',0)
                else:
                    a['count']=len(w)
                    if k=='POSITION':a['min']=[float(x) for x in w.min(0)];a['max']=[float(x) for x in w.max(0)]
    while len(B)%4:B.append(0)
    j['buffers'][0]['byteLength']=len(B);j['asset'].setdefault('extras',{})['pelle']=1
    s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(p,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(s)+8+len(B))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B))
    return tot
if __name__=='__main__':
    for n in sys.argv[1:] or sorted(x[:-4] for x in os.listdir(D) if x.endswith('.glb')):print(n,rimbocca(n),'triangoli in meno,',orli(n),'punti di orlo rifatti,',pelle(n),'triangoli di pelle in piu')
