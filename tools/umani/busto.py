"""La stoffa sul petto non segue i muscoli: fa ponte tra un rilievo e l'altro e cade dritta fino alla cintura. Si puo' rilanciare senza danni.
   python3 tools/umani/busto.py [cm rm …]      (senza nomi: tutti i corpi)"""
import json,struct,sys,os,glob
sys.path[:0]=[os.path.dirname(os.path.abspath(__file__)),os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
import numpy as np
from scipy.ndimage import grey_dilation,grey_erosion,gaussian_filter,map_coordinates
from scipy.interpolate import griddata
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/models/corpi/')
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1));unit=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
STOFFE=('lana','lino','vell','maglia');SOPRA=('filo','fibbia','cuoioN','cuoio','jac');PA=.004;XS=np.arange(-.26,.2601,PA);YS=np.arange(1.02,1.50,PA)
def palla(r):
    n=int(r*.80/PA);g=np.arange(-n,n+1)*PA;x,y=np.meshgrid(g,g);d=x*x+y*y;return np.where(d<r*r*.64,np.sqrt(np.maximum(r*r-d,0))-r,-9.),d<r*r*.64
def ponte(H,r):
    """una palla di raggio r rotola sul davanti: dove non entra, la stoffa resta tesa"""
    s,f=palla(r);return grey_erosion(grey_dilation(H,footprint=f,structure=s,mode='nearest'),footprint=f,structure=s,mode='nearest')
def busto(nome,r=.155):
    p=D+nome+'.glb';b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);t=20+n;B=bytearray(b[t+8:]);massimo=0.
    def prendi(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];d=CT[a['componentType']];return a,o,np.frombuffer(bytes(B[o:o+a['count']*c*d().itemsize]),d).reshape(-1,c).copy()
    gx,gy=np.meshgrid(XS,YS);fuori=None;strati=[];rigidi=[];pr=[(q,j['materials'][q['material']]['name']) for m in j['meshes'] for q in m['primitives']]
    def sposta(z0,P):return map_coordinates(z0,[(P[:,1]-YS[0])/PA,(P[:,0]-XS[0])/PA],order=1,mode='nearest')
    def mappa(P,usati):
        k=usati&(P[:,2]>-.06)&(np.abs(P[:,0])<.25)&(P[:,1]>1.0)&(P[:,1]<1.52);i=np.where(k)[0]
        if len(i)<200:return None,None
        ce=np.round(P[i][:,:2]/PA).astype(int);o=np.argsort(-P[i][:,2]);_,u=np.unique(ce[o],axis=0,return_index=True);i=i[o[u]];H=griddata(P[i][:,:2],P[i][:,2],(gx,gy),'linear');V=np.zeros(gx.shape);V[np.clip(np.round((P[i][:,1]-YS[0])/PA).astype(int),0,len(YS)-1),np.clip(np.round((P[i][:,0]-XS[0])/PA).astype(int),0,len(XS)-1)]=1;return np.where(np.isfinite(H),H,-.06),grey_dilation(V,size=5)>0
    # il cuoio e' rigido: resta com'e', ma chi gli sta sotto deve saperlo
    for q,mt in pr:
        if mt.startswith(('cuo1','cuo2','cuo3')):
            _,_,P=prendi(q['attributes']['POSITION']);_,_,I=prendi(q['indices']);u=np.zeros(len(P),bool);u[I.ravel().astype(int)]=True;H,V=mappa(P.astype(float),u)
            if H is not None:strati.append((H,V));rigidi.append((H,V))
    altezza=lambda x:-np.median(x[2]) if 0 else 0
    ordine_=[]
    for q,mt in pr:
        if mt.startswith(SOPRA) or not mt.startswith(STOFFE):ordine_.append((1e9 if mt.startswith(SOPRA) else 2e9,q,mt));continue
        _,_,P=prendi(q['attributes']['POSITION']);k=(np.abs(P[:,0])<.12)&(P[:,1]>1.15)&(P[:,1]<1.38)&(P[:,2]>0);ordine_.append((-float(np.median(P[k,2])) if k.sum()>20 else 0.,q,mt))
    for _,q,mt in sorted(ordine_,key=lambda x:x[0]):
        su=mt.startswith(SOPRA)
        if not su and not mt.startswith(STOFFE):continue
        a,o,P=prendi(q['attributes']['POSITION']);_,on,N=prendi(q['attributes']['NORMAL']);_,_,I=prendi(q['indices']);I=I.reshape(-1,3).astype(int);P=P.astype(float);x=np.abs(P[:,0]);m=sm(1.085,1.13,P[:,1])*sm(1.475,1.42,P[:,1])*sm(.215,.170,x)*sm(-.035,.005,P[:,2])
        if su:
            if fuori is None or not (m>0).any():continue
            if mt.startswith('cuoio') and mt!='cuoioN' and (m>.5).sum()<40:continue
            dz=sposta(fuori,P)*m
        else:
            # solo la stoffa a contatto col corpo: cappe e mantelli stanno piu' fuori e cadono da soli
            if mt.endswith('r') or (m>.5).sum()<300:continue
            usati=np.zeros(len(P),bool);usati[I.ravel()]=True;H,V=mappa(P,usati)
            if H is None:continue
            H0=H.copy();co=np.abs(XS)>.178;e0=[int(np.argmin(np.abs(XS+.178))),int(np.argmin(np.abs(XS-.178)))];H[:,co]=np.where(XS[co]<0,H[:,[e0[0]]],H[:,[e0[1]]])-(np.abs(XS[co])-.178)*3.2;al=YS>1.445;H[al]=H[int(np.argmin(np.abs(YS-1.445)))][None]-(YS[al]-1.445)[:,None]*1.2;C=gaussian_filter(ponte(H,r),2.2);C=np.maximum(C,H);d_=np.clip(gaussian_filter(C-H,1.6),0,.035);
            if mt.startswith('lino'):
                for h2,v2 in rigidi:d_=np.where(grey_dilation(v2.astype(np.uint8),size=3)>0,0,d_)
            for h2,v2 in strati:d_=np.where(v2,np.minimum(d_,np.maximum(h2-H0-.0045,0)),d_)
            d_=gaussian_filter(d_,1.);strati.append((H0+d_,V));dz=sposta(d_,P)*m;fuori=d_ if fuori is None else np.maximum(fuori,d_)
        if dz.max()<.0005:continue
        P[:,2]+=dz;massimo=max(massimo,dz.max());_,g=np.unique(np.round(P,5),axis=0,return_inverse=True);g=g.ravel();fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);S=np.zeros((g.max()+1,3));[np.add.at(S,g[I[:,c]],fn) for c in range(3)];n2=unit(S[g]);tocca=(m>.02)&(np.linalg.norm(S[g],axis=1)>0)&((n2*N).sum(1)>-.2)
        # le pieghe piccole del petto si lisciano nella luce: restano quelle della stoffa
        N=np.where(tocca[:,None],unit(N*(1-m[:,None])+n2*m[:,None]),N);B[o:o+12*len(P)]=P.astype(np.float32).tobytes();B[on:on+12*len(P)]=N.astype(np.float32).tobytes();a['min']=[float(v) for v in P.min(0)];a['max']=[float(v) for v in P.max(0)]
    s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(p,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(s)+8+len(B))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B));print(nome,'spostato al massimo',round(massimo*1000,1),'mm',flush=True)
def cappe(nome):
    p=D+nome+'.glb';b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);t=20+n;B=bytearray(b[t+8:]);tot=0;giu=0
    if j['asset'].get('extras',{}).get('cappe'):return
    def prendi(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];d=CT[a['componentType']];return a,o,np.frombuffer(bytes(B[o:o+a['count']*c*d().itemsize]),d).reshape(-1,c).copy()
    stoffe=[]
    for m in j['meshes']:
        for q in m['primitives']:
            mt=j['materials'][q['material']]['name'];a,o,P=prendi(q['attributes']['POSITION'])
            if mt!='cute' and mt.startswith(STOFFE+('cuo1','cuo2','cuo3')):stoffe.append(P[(P[:,1]>1.25)&(np.abs(P[:,0])<.26)].astype(float))
            if not (mt.startswith(('vell3r','lana3r')) or mt=='lana3' and nome in('cf_s2','cm2','rf','rm')):continue
            _,on,N=prendi(q['attributes']['NORMAL']);_,_,C=prendi(q['attributes']['COLOR_0']);_,oc,_=prendi(q['attributes']['COLOR_0']);_,_,I=prendi(q['indices']);I=I.reshape(-1,3).astype(int);P=P.astype(float);su=P[I].mean(1)[:,1]>1.22;_,g=np.unique(np.round(P,5),axis=0,return_inverse=True);g=g.ravel();ng=g.max()+1;X=np.zeros((ng,3));X[g]=P;F=g[I[su]]
            if len(F)<500:continue
            e=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0);e=e[e[:,0]!=e[:,1]];gr=np.maximum(np.bincount(e.ravel(),minlength=ng),1)[:,None]
            def media(Y):s_=np.zeros_like(Y);np.add.at(s_,e[:,0],Y[e[:,1]]);np.add.at(s_,e[:,1],Y[e[:,0]]);return s_/gr
            def norme(X):f=np.cross(X[F[:,1]]-X[F[:,0]],X[F[:,2]]-X[F[:,0]]);S=np.zeros_like(X);[np.add.at(S,F[:,c],f) for c in range(3)];return unit(S),unit(f)
            # quanto una faccia guarda da un'altra parte rispetto al suo vicinato largo: li' la piega e' collassata
            nv,nf=norme(X);la=nv.copy()
            for _ in range(14):la=unit(media(la)+la*.3)
            st=np.zeros(ng);cat=1-np.clip((nf*la[F].mean(1)).sum(1),-1,1);[np.maximum.at(st,F[:,c],cat) for c in range(3)];w=sm(.42,.85,st)[:,None]
            for _ in range(5):w=np.maximum(w,media(w)*.96)
            if w.max()<=0:continue
            Y=X.copy()
            for _ in range(26):Y=Y+(media(Y)-Y)*.55*np.clip(w*1.4,0,1)*(gr>0)
            nv,_=norme(Y);m_=np.isin(g,np.unique(F))&(w[g][:,0]>.01);tot+=int(m_.sum());P=np.where(m_[:,None],Y[g],P);N=np.where(m_[:,None],unit(N*(1-w[g])+nv[g]*w[g]),N);k=w[g][:,0]*m_;M=float(np.iinfo(C.dtype).max) if C.dtype.kind=='u' else 1.;C[:,1]=np.maximum(C[:,1],(np.clip(.82*k,0,1)*M).astype(C.dtype));B[o:o+12*len(P)]=P.astype(np.float32).tobytes();B[on:on+12*len(P)]=N.astype(np.float32).tobytes();B[oc:oc+C.nbytes]=C.tobytes();a['min']=[float(v) for v in P.min(0)];a['max']=[float(v) for v in P.max(0)]
    from scipy.spatial import cKDTree
    if stoffe:
        k=cKDTree(np.concatenate(stoffe))
        for m in j['meshes']:
            for q in m['primitives']:
                if j['materials'][q['material']]['name']!='cute':continue
                a,o,P=prendi(q['attributes']['POSITION']);_,_,N=prendi(q['attributes']['NORMAL']);P=P.astype(float);z=(P[:,1]>1.28)&(P[:,1]<1.53)&(np.abs(P[:,0])<.22);d,_=k.query(P,k=3);d=d.mean(1);s_=np.where(z,sm(.030,.010,d)*.0085,0);giu=int((s_>.001).sum());P=P-unit(N.astype(float))*s_[:,None];B[o:o+12*len(P)]=P.astype(np.float32).tobytes();a['min']=[float(v) for v in P.min(0)];a['max']=[float(v) for v in P.max(0)]
    j['asset'].setdefault('extras',{})['cappe']=1;s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(p,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(s)+8+len(B))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B));print('   pieghe riaperte',tot,' pelle sotto l orlo',giu,flush=True)
_corpi={}
def misure(nome):
    """le misure del corpo che il guardaroba ha vestito (sesso, eta', peso, muscoli)"""
    import guardaroba as g
    class Basta(Exception):pass
    def spia(s,sesso='m',eta=1.,peso=.5,muscoli=.5,tratti=None,anim='fermo3'):raise Basta((sesso,eta,peso,muscoli,tratti))
    v=g.Figura.__init__;g.Figura.__init__=spia
    try:g.FIG[nome]()
    except Basta as e:return e.args[0]
    finally:g.Figura.__init__=v
def sottopelle(nome):
    """sotto gli scolli la pelle continua: niente buchi ne' denti tra il collo, il petto e la camicia. E i polsini della camicia stanno dentro le maniche larghe"""
    import guardaroba as g;from scipy.spatial import cKDTree
    p=D+nome+'.glb';b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);t=20+n;B=bytearray(b[t+8:])
    if j['asset'].get('extras',{}).get('sottopelle'):return
    mi=misure(nome)
    if mi not in _corpi:_corpi[mi]=g.Corpo(*mi)
    c=_corpi[mi];P0,Q0,W0=c.p0,c.q0,c.w0/c.w0.sum(1,keepdims=True);N0=g.normali(P0,Q0);st=[];cute=None
    def prendi(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];d=CT[a['componentType']];return a,o,np.frombuffer(bytes(B[o:o+a['count']*k*d().itemsize]),d).reshape(-1,k).copy()
    for m in j['meshes']:
        for q in m['primitives']:
            mt=j['materials'][q['material']]['name']
            if mt=='cute':cute=q;continue
            a,o,P=prendi(q['attributes']['POSITION'])
            if mt.startswith(STOFFE+('cuo',)):st.append(P[(P[:,1]>1.20)&(np.abs(P[:,0])<.30)].astype(float))
            if nome.startswith('allievo') and mt=='lino2':
                x=np.abs(P[:,0]);k=x>.36
                for sg in(1,-1):
                    kk=k&(P[:,0]*sg>0)
                    if kk.sum()<20:continue
                    # asse dell'avambraccio, a fette
                    F=P[kk].astype(float);fx=np.round(np.abs(F[:,0])/.02).astype(int);ce=np.zeros((len(F),2))
                    for f in np.unique(fx):z=fx==f;ce[z]=(F[z][:,1:].max(0)+F[z][:,1:].min(0))/2
                    F[:,1:]=ce+(F[:,1:]-ce)*(1-.13*sm(.36,.44,np.abs(F[:,0]))*sm(.668,.650,np.abs(F[:,0])))[:,None];P[kk]=F
                B[o:o+12*len(P)]=P.astype(np.float32).tobytes()
    k_=cKDTree(np.concatenate(st));reg=(P0[Q0][...,1]>1.30).all(1)&(P0[Q0][...,1]<1.565).all(1)&(np.abs(P0[Q0][...,0])<.215).all(1);Q=Q0[reg];UQ=c.uq0[reg];d,_=k_.query(P0,k=3);d=d.mean(1);giu=.0014+.0065*sm(.034,.012,d)+.004*sm(1.545,1.565,P0[:,1]);P1=P0-N0*giu[:,None];ch=np.stack([Q.ravel(),UQ.ravel()],1);u,inv=np.unique(ch,axis=0,return_inverse=True);inv=inv.ravel().reshape(-1,4);v,uu=u.T;I=np.concatenate([inv[:,[0,1,2]],inv[:,[0,2,3]]]);w=W0[v];jj=np.argsort(-w,1)[:,:4];wj=np.take_along_axis(w,jj,1);wj/=np.maximum(wj.sum(1,keepdims=True),1e-9);U=np.c_[c.u0[uu][:,0],1-c.u0[uu][:,1]]
    nu={'POSITION':P1[v].astype(np.float32),'NORMAL':N0[v].astype(np.float32),'TEXCOORD_0':U.astype(np.float32),'TEXCOORD_1':np.tile([9.,0.],(len(v),1)).astype(np.float32),'COLOR_0':None,'JOINTS_0':jj,'WEIGHTS_0':wj.astype(np.float32)}
    if cute is None or 'POSITION' not in cute['attributes']:return
    _,_,I0=prendi(cute['indices']);base=0
    for k,i in cute['attributes'].items():
        a,o,X=prendi(i);base=len(X)
        if k=='COLOR_0':M=float(np.iinfo(X.dtype).max) if X.dtype.kind=='u' else 1.;Y=np.full((len(v),X.shape[1]),.62*M);Y[:,3:]=M
        else:Y=nu[k]
        Z=np.concatenate([X,np.asarray(Y).astype(X.dtype)]);B.extend(b'\0'*(-len(B)%4));j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':Z.nbytes,'target':34962});B.extend(Z.tobytes());a['bufferView']=len(j['bufferViews'])-1;a.pop('byteOffset',0);a['count']=len(Z)
        if k=='POSITION':a['min']=[float(x) for x in Z.min(0)];a['max']=[float(x) for x in Z.max(0)]
    Z=np.concatenate([I0.reshape(-1,3).astype(np.uint32),(I+base).astype(np.uint32)]);a=j['accessors'][cute['indices']];B.extend(b'\0'*(-len(B)%4));j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':Z.nbytes,'target':34963});B.extend(Z.tobytes());a['bufferView']=len(j['bufferViews'])-1;a.pop('byteOffset',0);a['count']=int(Z.size);a['componentType']=5125;a.pop('min',0);a.pop('max',0)
    j['buffers'][0]['byteLength']=len(B);j['asset'].setdefault('extras',{})['sottopelle']=1;s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(p,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(s)+8+len(B))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B));print('   sottopelle',len(I),'triangoli',mi,flush=True)
def tessuto(nome):
    """trama e ordito dritti: sul tronco le coordinate della stoffa si riavvolgono attorno al corpo (quelle del corpo umano facevano un vortice sul petto)"""
    p=D+nome+'.glb';b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);t=20+n;B=bytearray(b[t+8:]);tot=0
    if j['asset'].get('extras',{}).get('tessuto'):return
    for m in j['meshes']:
        for q in m['primitives']:
            mt=j['materials'][q['material']]['name']
            if mt.endswith('r') or not mt.startswith(('lana','lino','vell','cuo1','cuo2','cuo3')):continue
            dat={}
            for k,i in list(q['attributes'].items())+[('I',q['indices'])]:
                a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);d=CT[a['componentType']];c=1 if k=='I' else {'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];dat[k]=np.frombuffer(bytes(B[o:o+a['count']*c*d().itemsize]),d).reshape(-1,3 if k=='I' else c).copy()
            P=dat['POSITION'].astype(float);I=dat['I'].astype(int);U=dat['TEXCOORD_0'].astype(float);C=P[I].mean(1);x=np.abs(C[:,0]);tor=(C[:,1]>1.0)&(C[:,1]<1.56)&(x<.178+.03*np.clip((1.30-C[:,1])/.1,0,1))
            # solo i pezzi ritagliati sul corpo (gonne e cinture hanno gia' la loro stoffa dritta): lo dice quanto la trama e' storta
            e=I[tor]
            if len(e)<300:continue
            dv=np.abs((U[e[:,1]]-U[e[:,0]]))+np.abs((U[e[:,2]]-U[e[:,0]]));_,gr=np.unique(np.round(P,5),axis=0,return_inverse=True);gr=gr.ravel()
            # componenti: si tiene il tronco dei pezzi che salgono oltre il petto
            from scipy.sparse import coo_matrix
            from scipy.sparse.csgraph import connected_components
            g=gr[I];ng=gr.max()+1;cc=connected_components(coo_matrix((np.ones(len(g)*2),(np.r_[g[:,0],g[:,1]],np.r_[g[:,1],g[:,2]])),(ng,ng)),False)[1];ct=cc[g[:,0]];alto=np.zeros(cc.max()+1);np.maximum.at(alto,ct,C[:,1]);largo=np.bincount(ct,minlength=cc.max()+1);tor&=(alto[ct]>1.30)&(largo[ct]>900)
            if tor.sum()<300:continue
            cz=-.035;an=np.arctan2(P[:,0],P[:,2]-cz);T=I[tor];AN=an[T];giro=(AN.max(1)-AN.min(1))>np.pi;AN=np.where(giro[:,None]&(AN<0),AN+2*np.pi,AN);UN=np.stack([AN*.150,-P[T][...,1]],2);chi=np.stack([T.ravel(),(np.repeat(giro[:,None],3,1)&(an[T]<0)).ravel().astype(int)],1);u,inv=np.unique(chi,axis=0,return_inverse=True);inv=inv.ravel();base=len(P);Unew=np.zeros((len(u),2));Unew[inv]=UN.reshape(-1,2);I2=I.copy();I2[tor]=base+inv.reshape(-1,3);nuovi={k:np.concatenate([w,w[u[:,0]]]) for k,w in dat.items() if k!='I'};nuovi['TEXCOORD_0'][base:]=Unew.astype(np.float32);v_=np.unique(I2);ix=np.full(base+len(u),-1);ix[v_]=np.arange(len(v_));nuovi={k:w[v_] for k,w in nuovi.items()};nuovi['I']=ix[I2].astype(np.uint32);tot+=int(tor.sum())
            for k,w in nuovi.items():
                while len(B)%4:B.append(0)
                i=q['indices'] if k=='I' else q['attributes'][k];a=j['accessors'][i];j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':w.nbytes,'target':34963 if k=='I' else 34962});B.extend(w.tobytes());a['bufferView']=len(j['bufferViews'])-1;a.pop('byteOffset',0)
                if k=='I':a['count']=int(w.size);a['componentType']=5125;a.pop('min',0);a.pop('max',0)
                else:
                    a['count']=len(w)
                    if k=='POSITION':a['min']=[float(x) for x in w.min(0)];a['max']=[float(x) for x in w.max(0)]
    if not tot:return
    # si buttano i pezzi di file rimasti orfani
    N=bytearray();bv=[]
    for a in j['accessors']:v=j['bufferViews'][a['bufferView']];c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];o=v.get('byteOffset',0)+a.pop('byteOffset',0);l=a['count']*c*CT[a['componentType']]().itemsize;N.extend(b'\0'*(-len(N)%4));d={'buffer':0,'byteOffset':len(N),'byteLength':l};d.update({'target':v['target']} if 'target' in v else {});bv.append(d);N.extend(B[o:o+l]);a['bufferView']=len(bv)-1
    N.extend(b'\0'*(-len(N)%4));B=N;j['bufferViews']=bv;j['buffers'][0]['byteLength']=len(B);j['asset'].setdefault('extras',{})['tessuto']=1;s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(p,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(s)+8+len(B))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(B),b'BIN\0')+bytes(B));print('   trama dritta su',tot,'triangoli',flush=True)
if __name__=='__main__':
    for n in sys.argv[1:] or [os.path.basename(p)[:-4] for p in sorted(glob.glob(D+'*.glb'))]:
        if n not in('silente','armatura'):busto(n);cappe(n);sottopelle(n);tessuto(n)
