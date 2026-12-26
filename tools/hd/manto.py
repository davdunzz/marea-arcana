"""Animali col pelo vero: le sagome CC0 di Quaternius vengono levigate (la superficie liscia passa per i vertici originali), pettinate lungo le ossa e coperte di gusci di pelo.
Riparte sempre dai modelli del commit originale. Restano scheletro e animazioni."""
import sys,os,json,struct,subprocess,math,numpy as np
from scipy import sparse
R='/home/claude/marea-arcana/';D='assets/models/creature/';ORIG='9ae3209';NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16};CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
unit=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9);sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
class Glb:
    def __init__(s,b):l=struct.unpack('<I',b[12:16])[0];s.j=json.loads(b[20:20+l]);s.b=bytearray(b[28+l:])
    def acc(s,i):
        a=s.j['accessors'][i];v=s.j['bufferViews'][a['bufferView']];n=NC[a['type']];dt=np.dtype(CT[a['componentType']]);o=v.get('byteOffset',0)+a.get('byteOffset',0);st=v.get('byteStride',0) or n*dt.itemsize;raw=np.frombuffer(bytes(s.b[o:o+(a['count']-1)*st+n*dt.itemsize]),np.uint8);r=np.lib.stride_tricks.as_strided(raw,(a['count'],n*dt.itemsize),(st,1)).copy().view(dt).reshape(a['count'],n);return r.astype(np.float32)/np.iinfo(dt).max if a.get('normalized') else r
    def put(s,a,t,mm=False,tgt=None,norm=False):
        while len(s.b)%4:s.b.append(0)
        v={'buffer':0,'byteOffset':len(s.b),'byteLength':a.nbytes}
        if tgt:v['target']=tgt
        s.j['bufferViews'].append(v);s.b.extend(a.tobytes());A={'bufferView':len(s.j['bufferViews'])-1,'componentType':{'float32':5126,'uint32':5125,'uint16':5123,'uint8':5121}[a.dtype.name],'count':a.size if t=='SCALAR' else len(a),'type':t}
        if norm:A['normalized']=True
        if mm:A['min']=[float(x) for x in a.min(0)];A['max']=[float(x) for x in a.max(0)]
        s.j['accessors'].append(A);return len(s.j['accessors'])-1
    def compatta(s):
        """butta i dati rimasti senza padrone"""
        uso=set()
        for m in s.j['meshes']:
            for p in m['primitives']:uso|=set(p['attributes'].values())|({p['indices']} if 'indices' in p else set())
        for a in s.j.get('animations',[]):
            for q in a['samplers']:uso|={q['input'],q['output']}
        for k in s.j.get('skins',[]):uso.add(k.get('inverseBindMatrices'))
        uso=sorted(x for x in uso if x is not None);nuovo=Glb.__new__(Glb);nb=bytearray();acc=[];bv=[];mp={}
        for i in uso:
            a=dict(s.j['accessors'][i]);v=dict(s.j['bufferViews'][a['bufferView']]);r=s.acc(i) if not a.get('normalized') else None
            if r is None:o=v.get('byteOffset',0)+a.get('byteOffset',0);n=NC[a['type']]*np.dtype(CT[a['componentType']]).itemsize;raw=bytes(s.b[o:o+a['count']*n])
            else:raw=np.ascontiguousarray(r).tobytes()
            while len(nb)%4:nb.append(0)
            w={'buffer':0,'byteOffset':len(nb),'byteLength':len(raw)}
            if 'target' in v:w['target']=v['target']
            bv.append(w);nb.extend(raw);a['bufferView']=len(bv)-1;a.pop('byteOffset',None);mp[i]=len(acc);acc.append(a)
        for m in s.j['meshes']:
            for p in m['primitives']:
                p['attributes']={k:mp[v] for k,v in p['attributes'].items()}
                if 'indices' in p:p['indices']=mp[p['indices']]
        for a in s.j.get('animations',[]):
            for q in a['samplers']:q['input'],q['output']=mp[q['input']],mp[q['output']]
        for k in s.j.get('skins',[]):
            if 'inverseBindMatrices' in k:k['inverseBindMatrices']=mp[k['inverseBindMatrices']]
        s.j['accessors'],s.j['bufferViews'],s.b=acc,bv,nb
    def scrivi(s,f):
        s.compatta()
        while len(s.b)%4:s.b.append(0)
        s.j['buffers']=[{'byteLength':len(s.b)}];js=json.dumps(s.j,separators=(',',':')).encode();js+=b' '*(-len(js)%4);open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(s.b))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(s.b),0x004E4942)+bytes(s.b));return len(s.b)
def originale(n):return Glb(subprocess.run(['git','-C',R,'show',f'{ORIG}:{D}{n}.glb'],capture_output=True).stdout)
# ---------------------------------------------------------------- suddivisione di Loop come matrice sparsa
def loop(T,n):
    E=np.stack([T,np.roll(T,-1,1)],2).reshape(-1,2);op=np.roll(T,1,1).ravel();e=np.sort(E,1);k=e[:,0].astype(np.int64)*n+e[:,1];uk,inv=np.unique(k,return_inverse=True);inv=inv.ravel();a,b=uk//n,uk%n;m=len(uk);cnt=np.bincount(inv,minlength=m);opp=sparse.csr_matrix((np.ones(len(op)),(inv,op)),(m,n));bo=cnt!=2;r=np.arange(m);H=sparse.csr_matrix((np.where(bo,.5,.375),(r,a)),(m,n))+sparse.csr_matrix((np.where(bo,.5,.375),(r,b)),(m,n))+sparse.diags(np.where(bo,0,.125))@opp
    A=sparse.csr_matrix((np.ones(2*m),(np.r_[a,b],np.r_[b,a])),(n,n));val=np.asarray(A.sum(1)).ravel();be=np.where(val==3,3/16,3/(8*np.maximum(val,1)));bv=np.zeros(n,bool);bv[a[bo]]=bv[b[bo]]=True;Ab=sparse.csr_matrix((np.ones(2*bo.sum()),(np.r_[a[bo],b[bo]],np.r_[b[bo],a[bo]])),(n,n));vb=np.asarray(Ab.sum(1)).ravel()
    V=sparse.diags(np.where(bv,.75,1-val*be))+sparse.diags(np.where(bv,0,be))@A+sparse.diags(np.where(bv,.25/np.maximum(vb,1),0))@Ab;i3=inv.reshape(-1,3)+n;T2=np.concatenate([np.stack([T[:,0],i3[:,0],i3[:,2]],1),np.stack([T[:,1],i3[:,1],i3[:,0]],1),np.stack([T[:,2],i3[:,2],i3[:,1]],1),i3]);return sparse.vstack([V,H]).tocsr(),T2
def normali(P,T):n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);N=np.zeros_like(P);[np.add.at(N,T[:,k],n) for k in range(3)];return unit(N)
def medie(T,n):E=np.unique(np.sort(np.stack([T,np.roll(T,-1,1)],2).reshape(-1,2),1),axis=0);A=sparse.csr_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n));return sparse.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
# ---------------------------------------------------------------- specie: colori naturali e pelo (lunghezze in frazione dell'altezza al garrese)
G=lambda r,g,b:(r,g,b)
SPECIE={
 'lupo':dict(col={'Main':G(.105,.088,.070),'Main_Light':G(.36,.31,.24),'Nose':G(.012,.011,.011)},zampa=0.66,corpo=.058,collo=.085,testa=.018,zampe=0.013,coda=.105,muso=.006,ventre=.30,dorso=.55,occhio=(.30,.17,.03)),
 'volpe':dict(col={'Main':G(.33,.115,.030),'Main_Light':G(.58,.52,.44),'Grey':G(.030,.024,.022),'Black':G(.012,.011,.011)},zampa=0.72,corpo=.062,collo=.080,testa=.022,zampe=0.011,coda=.150,muso=.006,ventre=.35,dorso=.75,occhio=(.35,.17,.03)),
 'cane':dict(col={'Main':G(.29,.140,.050),'Main_Light':G(.60,.52,.41),'Black':G(.012,.011,.011)},zampa=0.76,corpo=.040,collo=.055,testa=.018,zampe=.014,coda=.080,muso=.006,ventre=.25,dorso=.80,occhio=(.05,.025,.012)),
 'cervo':dict(col={'Material.003':G(.31,.225,.145),'Material':G(.165,.085,.042),'Material.010':G(.060,.035,.022),'Material.001':G(.030,.022,.016)},zampa=0.86,corpo=.016,collo=.050,testa=.008,zampe=.005,coda=.030,muso=.003,ventre=.20,dorso=.75,occhio=(.018,.010,.006)),
 'cerva':dict(col={'Main_Light':G(.45,.35,.24),'Main':G(.185,.098,.050),'Main_Dark':G(.080,.045,.026),'Hooves':G(.030,.022,.016),'Eye_Lighter':G(.10,.055,.030)},zampa=0.86,corpo=.015,collo=.020,testa=.007,zampe=.005,coda=.028,muso=.003,ventre=.25,dorso=.75,occhio=(.018,.010,.006)),
 'cavallo':dict(col={'Main':G(.098,.040,.016),'Hair':G(.016,.012,.010),'Main_Dark':G(.045,.022,.012),'Muzzle':G(.030,.022,.018),'Hooves':G(.060,.048,.036),'Main_Light':G(.13,.056,.024)},zampa=0.95,corpo=0,collo=0,testa=0,zampe=0,coda=.05,muso=0,ventre=.05,dorso=.85,crine=.022,lunga=.80,folta=.13,lucido=.55,occhio=(.018,.010,.006)),
 'nuvola':dict(col={'Main':G(.62,.60,.56),'Hair':G(.80,.77,.70),'Muzzle':G(.24,.17,.15),'Hooves':G(.20,.16,.11),'Main_Light':G(.52,.50,.48)},zampa=0.95,corpo=0,collo=0,testa=0,zampe=0,coda=.05,muso=0,ventre=.0,dorso=.92,crine=.022,lunga=.98,folta=.15,lucido=.5,occhio=(.018,.012,.010)),
 'asino':dict(col={'Main_Light':G(.46,.41,.35),'Main':G(.135,.112,.092),'Hair':G(.028,.022,.018),'Muzzle':G(.42,.36,.30),'Hooves':G(.030,.024,.020),'Main_Dark':G(.030,.024,.020)},zampa=0.88,corpo=.020,collo=.024,testa=.012,zampe=.008,coda=.04,muso=.004,ventre=.35,dorso=.75,crine=.040,occhio=(.018,.010,.006)),
 'ragno':dict(col={'Material':G(.020,.0145,.0115)},gusci=10,corpo=.075,collo=0,testa=.05,zampe=.022,coda=0,muso=.02,ventre=.1,dorso=.8,occhi='veri',liv=2,teso=.5,lucido=.35,occhio=(.010,.002,.002),disegno='ragno'),
 'vespa':dict(col={'Black':G(.018,.014,.011),'Orange':G(.30,.085,.012),'Yellow':G(.52,.27,.028)},gusci=10,corpo=.045,collo=.03,testa=.020,zampe=.008,coda=0,muso=.0,ventre=0,dorso=.95,occhi='veri',liv=1,teso=.5,lucido=.75,occhio=(.03,.012,.004),disegno='vespa'),
 'mucca':dict(col={'Main':G(.150,.062,.024),'Main_Light':G(.60,.53,.43),'Muzzle':G(.33,.19,.14),'Hooves':G(.045,.035,.026),'Horns':G(.44,.36,.24)},zampa=0.92,corpo=0.006,collo=.012,testa=0.007,zampe=.006,coda=.03,muso=.002,ventre=.10,dorso=.85,occhio=(.018,.010,.006))}
OCCHI=('Eye','Eyes','Material.011');NUDI=('Hooves','Nose','Horns','Black','Material.001','Muzzle');ALI=('LightBlue',)
def fai(n,gusci=16):
    q=SPECIE[n];g=originale(n);sk=g.j['skins'][0]['joints'];NO=[g.j['nodes'][i].get('name','') for i in sk];nb=len(NO);par={c:i for i,x in enumerate(g.j['nodes']) for c in x.get('children',[])};ib=g.acc(g.j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float);pz=[]
    def loc(x):
        if 'matrix' in x:return np.array(x['matrix'],float).reshape(4,4).T
        a,b,c,d=x.get('rotation',[0,0,0,1]);m=np.eye(4);m[:3,:3]=np.array([[1-2*(b*b+c*c),2*(a*b-c*d),2*(a*c+b*d)],[2*(a*b+c*d),1-2*(a*a+c*c),2*(b*c-a*d)],[2*(a*c-b*d),2*(b*c+a*d),1-2*(a*a+b*b)]])@np.diag(x.get('scale',[1,1,1]));m[:3,3]=x.get('translation',[0,0,0]);return m
    GW={}
    def gw(i):
        if i not in GW:GW[i]=(gw(par[i]) if i in par else np.eye(4))@loc(g.j['nodes'][i])
        return GW[i]
    # dallo spazio della maglia al mondo (Y in alto): lo stesso per tutte le ossa nella posa di legatura
    b0=NO.index('Body');M0=gw(sk[b0])@ib[b0];BPm=np.linalg.inv(ib)[:,:3,3];BP=(M0[:3,:3]@BPm.T).T+M0[:3,3];Mi=np.linalg.inv(M0);SK=abs(np.linalg.det(gw(par[sk[b0]])[:3,:3]))**(1/3) if sk[b0] in par else 1.;nodo={x['mesh']:i for i,x in enumerate(g.j['nodes']) if 'mesh' in x}
    for mi,m in enumerate(g.j['meshes']):
        for p in m['primitives']:
            a=p['attributes'];mt=g.j['materials'][p['material']]['name'];P=g.acc(a['POSITION']).astype(float);I=g.acc(p['indices']).ravel().astype(int).reshape(-1,3);X=np.zeros((len(P),nb))
            if 'JOINTS_0' in a:J=g.acc(a['JOINTS_0']).astype(int);W=g.acc(a['WEIGHTS_0']).astype(float);[np.add.at(X,(np.arange(len(P)),J[:,k]),W[:,k]) for k in range(4)];P=(M0[:3,:3]@P.T).T+M0[:3,3]
            else:X[:,NO.index('Head')]=1;m_=gw(nodo[mi]);P=(m_[:3,:3]@P.T).T+m_[:3,3]
            pz.append((mt if m['name']!='Stag_Horns' else 'CORNA',P,X,I))
    # tutto in una maglia saldata; occhi e corna a parte
    al=max(p[1][:,1].max() for p in pz if p[0]!='CORNA');schiena=np.percentile(np.concatenate([p[1][:,1] for p in pz if p[0]!='CORNA']),80);H=float(BP[NO.index('Torso' if 'Torso' in NO else 'Thorax')][1]);V=[];X=[];F=[];M=[];o=0;eye=[];cor=[]
    for mt,P,W,I in pz:
        if mt.startswith(OCCHI) and mt!='Eye_Lighter':eye.append((mt,P,W,I))
        if mt in('CORNA','Horns','LightBlue') or (mt=='Material.001' and q.get('occhi')=='veri'):cor.append((mt,P,W,I));continue
        V.append(P);X.append(W);F.append(I+o);M+=[mt]*len(I);o+=len(P)
    V=np.concatenate(V);X=np.concatenate(X);F=np.concatenate(F);M=np.array(M);_,ix,inv=np.unique(np.round(V*1e4).astype(np.int64),axis=0,return_index=True,return_inverse=True);inv=inv.ravel();V,X=V[ix],X[ix];F=inv[F];ok=(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2]);F,M=F[ok],M[ok];X/=np.maximum(X.sum(1,keepdims=True),1e-9);nv=len(V)
    cm={k:np.array(v) for k,v in q['col'].items()};fc=np.array([cm.get(m,cm.get('Main',cm.get('Material',np.array((.02,.015,.012))))) if not m.startswith(OCCHI) else np.array((.016,.012,.010)) for m in M]);w=np.zeros(nv);c=np.zeros((nv,3));nu=np.zeros(nv);cr=np.zeros(nv)
    for k in range(3):np.add.at(c,F[:,k],fc);np.add.at(w,F[:,k],1);np.add.at(nu,F[:,k],np.isin(M,NUDI).astype(float));np.add.at(cr,F[:,k],(M=='Hair').astype(float))
    c/=w[:,None];nu/=w;cr/=w
    S1,F1=sparse.identity(nv,format='csr'),F
    if q.get('liv',2)==2:S1,F1=loop(F,nv)
    S2,F2=loop(F1,S1.shape[0]);S=S2@S1;C=V.copy();gusci=q.get('gusci',gusci)
    for _ in range(14):C+=(V-(S@C)[:nv])*.75
    C=V*(1-q.get('teso',.45))+C*q.get('teso',.45)
    GA=[(i,NO.index(g.j['nodes'][ch[0]]['name'])) for i,x in enumerate(NO) if 'LowerLeg' in x or 'UpperLeg' in x or x.startswith('BackLeg') for ch in [[c for c in g.j['nodes'][sk[i]].get('children',[]) if g.j['nodes'][c].get('name') in NO]] if ch]
    def asciutto(P,Wn):
        D=np.zeros_like(P)
        for i,c in GA:
            a,b=BP[i],BP[c];ab=b-a;u=np.clip(((P-a)@ab)/max(ab@ab,1e-9),0,1);f=q.get('zampa',.8) if 'Lower' in NO[i] else (1+q.get('zampa',.8))/2;D+=(Wn[:,i]*(f-1))[:,None]*(P-(a+u[:,None]*ab))
        return P+D
    def livello(S,T):
        P=S@C;A=medie(T,len(P));Wn=np.maximum(S@X,0);Wn/=Wn.sum(1,keepdims=True);P=asciutto(P,Wn);co=S@c;nn=S@nu;cc=S@cr
        for _ in range(3 if S is not S1 else 1):co=co*.5+(A@co)*.5
        return P,T,normali(P,T),Wn,np.clip(co,0,1),np.clip(nn,0,1),np.clip(cc,0,1),A
    # lunghezza e verso del pelo
    zo=lambda f:[i for i,x in enumerate(NO) if f(x)];Z=dict(testa=zo(lambda x:x.startswith(('Head','Ear'))),collo=zo(lambda x:x.startswith('Neck')),zampe=zo(lambda x:'Leg' in x or 'FF' in x or 'IK' in x),spalle=zo(lambda x:'Shoulder' in x),coda=zo(lambda x:x.startswith('Tail')),corpo=zo(lambda x:x in('Body','Back','Root') or x.startswith(('Torso','Thorax','Abdomen'))))
    figli={i:[k for k in range(nb) if par.get(sk[k])==sk[i]] for i in range(nb)};verso=unit(BP[NO.index('Body')]*[1,0,1]-BP[NO.index('Head')]*[1,0,1]);DB=np.zeros((nb,3))
    for i,x in enumerate(NO):
        d=(np.mean([BP[k] for k in figli[i]],0)-BP[i]) if figli[i] else (BP[i]-BP[NO.index(g.j['nodes'][par[sk[i]]].get('name'))] if par.get(sk[i]) is not None and g.j['nodes'][par[sk[i]]].get('name') in NO else verso);d=unit(d+1e-6)
        if 'Leg' in x or 'FF' in x or 'IK' in x or 'Shoulder' in x:d=unit(d*(1 if d[1]<0 else -1)+[0,-.8,0]+verso*.35)
        elif not x.startswith(('Tail','Ear')):d=unit((d if d@verso>0 else -d)+[0,-.18,0]+verso*.5)
        DB[i]=d
    def pelo(P,N,Wn,nn,cc,A):
        L=sum(Wn[:,Z[k]].sum(1)*v for k,v in dict(testa=q['testa'],collo=q['collo'],zampe=q['zampe'],spalle=(q['corpo']+q['zampe'])/2,coda=q['coda'],corpo=q['corpo']).items());te=Wn[:,NO.index('Head')];hd=BP[NO.index('Head')];av=(P-hd)@-verso;mu=te*sm(.10*H,.42*H,av);L=L*(1-mu)+q['muso']*mu;L=L*(1-nn);
        if q['corpo']==0:L=L*sm(.25,.6,cc)
        if 'crine' in q:L=np.where(cc>.25,np.maximum(L,q['crine']*sm(.2,.7,cc)),L)
        L=L*H
        for _ in range(2):L=L*.5+(A@L)*.5
        d=Wn@DB;d=np.where((cc>.4)[:,None],d+[0,-1.2,0],d)
        for _ in range(6):d=d*.4+(A@d)*.6
        d=d-N*(d*N).sum(1,keepdims=True);return L,unit(d)
    def tinta(P,N,co,nn,Wn):
        """schiena piu' scura, pancia piu' chiara, sfumature a chiazze"""
        zp=Wn[:,Z['zampe']].sum(1);k=N[:,1:2];s=np.where(k>0,1-(1-q['dorso'])*sm(.25,.95,k)*(1-zp[:,None]*.6),1+q['ventre']*sm(.2,.95,-k));return np.clip(co*np.where(nn[:,None]>.6,1,s),0,1)
    def disegna(P,N,co,Wn):
        k=q.get('disegno')
        if k=='ragno':
            ab=Wn[:,NO.index('Abdomen')];a0=BP[NO.index('Abdomen')];s=(P-a0)@verso;x=np.abs(P[:,0]);l=max(np.ptp(s[ab>.8]),1e-6);v=(s-s[ab>.8].min())/l;zz=np.abs(((v*5.5-x/l*5.0)%1)-.5)*2;sp=sm(.62,.30,zz)*sm(.34,.20,x/l)*sm(.0,.4,N[:,1])*sm(.05,.2,v)*sm(1.,.8,v)*ab;co=co*(1-sp[:,None])+np.array((.165,.105,.055))*sp[:,None];an=np.zeros(len(P))
            for i,x_ in enumerate(NO):
                if 'Leg' in x_:an+=Wn[:,i]*np.exp(-(np.linalg.norm(P-BP[i],axis=1)/(.16*H*1.6))**2)
            co=co*(1-.7*an[:,None])+np.array((.13,.080,.042))*.7*an[:,None]
        if k=='vespa':
            ch=[BP[NO.index(x)] for x in('Abdomen','Abdomen2','Abdomen3','Sting')];ab=Wn[:,[NO.index(x) for x in('Abdomen','Abdomen2','Abdomen3','Sting')]].sum(1);l=np.cumsum([0]+[np.linalg.norm(b-a) for a,b in zip(ch,ch[1:])]);best=np.full(len(P),1e9);v=np.zeros(len(P))
            for i,(a,b) in enumerate(zip(ch,ch[1:])):
                u=(P-a)@(b-a)/((b-a)@(b-a));u=u if i==0 else np.maximum(u,0);u=u if i==len(ch)-2 else np.minimum(u,1);dd=np.linalg.norm(P-a-u[:,None]*(b-a),axis=1);k_=dd<best;best=np.where(k_,dd,best);v=np.where(k_,l[i]+u*(l[i+1]-l[i]),v)
            v=v/l[-1];lato_=np.abs(P[:,0])/.35;s=sm(.36,.46,np.abs(((v*4.6)%1)-.5)*2-.18*np.cos(lato_*3));ne=np.array((.016,.011,.008));gi=np.array((.50,.24,.018));am=gi*(1-s[:,None])+ne*s[:,None];th=Wn[:,NO.index('Thorax')];he=Wn[:,NO.index('Head')];tc_=np.array((.070,.036,.014));co=co*0+ne;co=co*(1-ab[:,None])+am*ab[:,None];co=co*(1-th[:,None])+tc_*th[:,None];fa=he*sm(-.1,.5,-(N@verso));co=co*(1-fa[:,None])+np.array((.42,.20,.02))*fa[:,None]
        return co
    prim=[]
    def agg(mat,P,N,T,Wn,C4,U,U2,I):
        ver=T
        U_=(np.c_[U,U2]);P=(Mi[:3,:3]@P.T).T+Mi[:3,3];nm=np.linalg.inv(Mi[:3,:3]).T;N=unit((nm@N.T).T);T=None if T is None else unit((Mi[:3,:3]@T.T).T);k_=1/SK;U2=np.c_[U2[:,0],U2[:,1]*k_]
        if np.linalg.det(Mi[:3,:3])<0:I=I[:,::-1]
        j=np.argsort(-Wn,1)[:,:4];wj=np.take_along_axis(Wn,j,1).astype(np.float32);wj/=wj.sum(1,keepdims=True);f=np.float32;at={'POSITION':g.put(P.astype(f),'VEC3',True,34962),'NORMAL':g.put(N.astype(f),'VEC3',tgt=34962),'TEXCOORD_0':g.put(U.astype(f),'VEC2',tgt=34962),'TEXCOORD_1':g.put(U2.astype(f),'VEC2',tgt=34962),'COLOR_0':g.put((np.sqrt(np.clip(C4,0,1))*65535+.5).astype(np.uint16),'VEC4',tgt=34962,norm=True),'JOINTS_0':g.put(j.astype(np.uint16),'VEC4',tgt=34962),'WEIGHTS_0':g.put(wj,'VEC4',tgt=34962)}
        if ver is not None and mat=='manto':at['TEXCOORD_2']=g.put(ver[:,:2].astype(f),'VEC2',tgt=34962);at['TEXCOORD_3']=g.put(np.c_[ver[:,2],ver[:,2]*0].astype(f),'VEC2',tgt=34962)
        if T is not None:at['TANGENT']=g.put(np.c_[T,np.ones(len(T))].astype(f),'VEC4',tgt=34962)
        g.j['materials'].append({'name':mat,'pbrMetallicRoughness':{'baseColorFactor':[1,1,1,1],'metallicFactor':0,'roughnessFactor':.8}});prim.append(({'attributes':at,'indices':g.put(I.astype(np.uint32).ravel(),'SCALAR',tgt=34963),'material':len(g.j['materials'])-1},len(I)))
    P,T,N,Wn,co,nn,cc,A=livello(S,F2);L,d=pelo(P,N,Wn,nn,cc,A);co=disegna(P,N,tinta(P,N,co,nn,Wn),Wn);agg('manto',P,N,d,Wn,np.c_[co,np.clip(nn+q.get('lucido',0)*(1-nn)*.6,0,1)],P[:,:2],np.c_[P[:,2],L],T);base=prim;prim=[]
    # occhi: due biglie dentro le orbite
    if eye and q.get('occhi')!='veri':
        EP=np.concatenate([e[1][np.unique(e[3])] for e in eye]);EW=np.concatenate([e[2][np.unique(e[3])] for e in eye])
        for sg in(1,-1):
            k=EP[:,0]*sg>0
            if not k.any():continue
            X_=EP[k];ce=(X_.max(0)+X_.min(0))/2;r=max(np.ptp(X_[:,1]),np.ptp(X_[:,2]))*q.get('bulbo',.44);ce=ce-[sg*r*.55,0,0];a=np.linspace(0,np.pi,11);b=np.linspace(0,2*np.pi,17);A_,B_=np.meshgrid(a,b,indexing='ij');NN=np.stack([np.cos(A_)*sg,np.sin(A_)*np.cos(B_),np.sin(A_)*np.sin(B_)],-1).reshape(-1,3);PP=ce+NN*r;I=[]
            for i in range(10):
                for k2 in range(16):u=i*17+k2;I+=[[u,u+17,u+1],[u+1,u+17,u+18]]
            I=np.array(I);v=np.cross(PP[I[:,1]]-PP[I[:,0]],PP[I[:,2]]-PP[I[:,0]]);I=np.where(((v*NN[I].sum(1)).sum(1)<0)[:,None],I[:,::-1],I);wm=np.repeat(EW[k].mean(0)[None],len(PP),0);iri=np.exp(-(A_.ravel()/.62)**6);pu=np.exp(-(A_.ravel()/.30)**6);cl=np.array(q['occhio'])*iri[:,None]*(1-pu[:,None])+.004;agg('occhio_b',PP,NN,None,wm,np.c_[cl,np.ones(len(PP))],PP[:,:2],np.zeros((len(PP),2)),I)
    for mt,P0,W0,I0 in cor:
        _,ix,inv=np.unique(np.round(P0*1e4).astype(np.int64),axis=0,return_index=True,return_inverse=True);P1,W1=P0[ix],W0[ix];I1=inv.ravel()[I0];I1=I1[(I1[:,0]!=I1[:,1])&(I1[:,1]!=I1[:,2])&(I1[:,0]!=I1[:,2])];s1,f1=loop(I1,len(P1));C1=P1.copy()
        for _ in range(8):C1+=(P1-(s1@C1)[:len(P1)])*.6
        PP=s1@C1;WW=s1@W1;NN=normali(PP,f1)
        if mt in('Material.001','LightBlue'):agg('occhio_b' if mt!='LightBlue' else mt,PP,NN,None,WW/WW.sum(1,keepdims=True),np.c_[np.repeat(np.array(q['occhio'])[None],len(PP),0),np.ones(len(PP))],PP[:,:2],np.c_[PP[:,2],np.zeros(len(PP))],f1);continue
        t=sm(PP[:,1].min(),PP[:,1].max(),PP[:,1])[:,None];cl=np.array(q['col'].get('Horns',(.115,.075,.045)))*(1-t)+np.array((.46,.38,.27))*t;agg('corno',PP,NN,None,WW/WW.sum(1,keepdims=True),np.c_[cl,np.full(len(PP),.3)],PP[:,:2],np.c_[PP[:,2],np.zeros(len(PP))],f1)
    if q.get('corpo')==0:
        # criniera, ciuffo e coda a ciocche: nastri che cadono seguendo il collo
        from scipy.spatial import cKDTree
        r=np.random.default_rng(5);tr=cKDTree(P);tc=[i for i,x in enumerate(NO) if x.startswith('Tail')];ha=np.array(q['col']['Hair']);PV=[];NV=[];WV=[];CV=[];UV=[];UX=[];IV=[];nn_=0
        def nastro(path,Ns,W_,larg,tinta_):
            nonlocal nn_
            n_=len(path);D=unit(np.gradient(path,axis=0));B=unit(np.cross(D,Ns));se=r.random();v=np.linspace(0,1,n_);lg=larg*(.55+.45*np.sin(np.pi*np.clip(v*.8+.12,0,1)))
            for u in(0,.5,1):PV.append(path+B*((u-.5)*lg)[:,None]+Ns*(.10*larg*(1-abs(u-.5)*2)));NV.append(unit(Ns+B*(u-.5)*1.3));WV.append(W_);CV.append(np.c_[np.repeat((ha*tinta_)[None],n_,0),v]);UV.append(np.c_[np.full(n_,u),v]);UX.append(np.c_[np.full(n_,se),np.full(n_,larg)])
            for c_ in range(2):
                for i in range(n_-1):a=nn_+c_*n_+i;b=a+n_;IV.extend([[a,b,a+1],[a+1,b,b+1]])
            nn_+=3*n_
        ne=BP[NO.index('Neck1')];te=BP[NO.index('Head')];ax=unit(te-ne);su=unit(np.cross(ax,[1,0,0]));su=su if su[1]>0 else -su;mh=(cc>.5)&(Wn[:,tc].sum(1)<.3)&(abs(P[:,0])<.2);tt=(P-ne)@ax;cre=[];bi=np.linspace(tt[mh].min(),tt[mh].max(),26)
        for a,b in zip(bi[:-1],bi[1:]):
            k=np.where(mh&(tt>=a)&(tt<=b))[0]
            if len(k):cre.append(k[np.argmax(P[k]@su)])
        cre=np.array(cre);Lc=q['lunga']
        for i in range(330):
            s=r.random();j=s*(len(cre)-1);a=int(j);b=min(a+1,len(cre)-1);p0=P[cre[a]]*(1-j+a)+P[cre[b]]*(j-a);ciuffo=s>.90;lato=1. if r.random()<.90 else -1.;p0=p0+[r.normal(0,.012),0,0]-su*.02;d=unit(su*.30+np.array([lato*1.,.1,0])*(.3 if ciuffo else 1)+(ax*.9 if ciuffo else -ax*.1)+r.normal(0,.10,3));le=Lc*(.72 if ciuffo else 1)*r.uniform(.62,1.08);off=.018+.050*r.random();pa=[p0];ns=[N[cre[a]]]
            for q_ in range(9):
                d=unit(d*.62+np.array([0,-1.,0])*.62+r.normal(0,.05,3));x=pa[-1]+d*le/9
                for _ in range(3):
                    _,z=tr.query(x);sd=(x-P[z])@N[z]
                    if sd<off:x=x+N[z]*(off-sd)
                d=unit(x-pa[-1]);pa.append(x);ns.append(unit(N[tr.query(x)[1]]+ns[-1]*.8))
            pa=np.array(pa);z=tr.query(pa)[1];w0=Wn[cre[a]];ww=Wn[z]*.35+w0*.65;nastro(pa,np.array(ns),ww/ww.sum(1,keepdims=True),r.uniform(.055,.10),r.uniform(.75,1.3))
        ch=np.array([BP[i] for i in tc]);ch=np.vstack([ch,ch[-1]+(ch[-1]-ch[-2])*1.1+[0,-.05,0]]);ns_=len(ch)-1;e1=np.array([1.,0,0])
        for i in range(260):
            th=r.uniform(0,2*np.pi);t0=r.uniform(0,.45)**1.2*ns_;t1=ns_*r.uniform(.86,1.0);s=np.linspace(0,1,10);u=t0+(t1-t0)*s;a=np.minimum(u.astype(int),ns_-1);f=(u-a)[:,None];ce=ch[a]*(1-f)+ch[a+1]*f;Dq=unit(ch[a+1]-ch[a]);e2=unit(np.cross(Dq,e1));R0=q['folta']*r.uniform(.55,1.1)*(.30+.9*np.sin(np.pi*np.clip(u/ns_,0,1)**.75*.86+.10));ra=e1*np.cos(th)+e2*np.sin(th);pa=ce+ra*R0[:,None]+np.cumsum(r.normal(0,.006,(10,3)),0);pa[:,1]-=.16*s**2*r.random();ww=np.zeros((10,nb))
            for k_ in range(10):b_=min(a[k_],len(tc)-1);ww[k_,tc[b_]]+=1-f[k_,0];ww[k_,tc[min(b_+1,len(tc)-1)]]+=f[k_,0]
            nastro(pa,unit(ra+0.),ww,r.uniform(.05,.09),r.uniform(.75,1.3))
        agg('crine',np.concatenate(PV),np.concatenate(NV),None,np.concatenate(WV),np.concatenate(CV),np.concatenate(UV),np.concatenate(UX),np.array(IV))
    base+=prim;prim=[]
    # gusci: la maglia media ripetuta, ogni volta un poco piu' lontana dalla pelle; restano solo i triangoli col pelo
    P,T,N,Wn,co,nn,cc,A=livello(S1,F1);L,d=pelo(P,N,Wn,nn,cc,A);co=disegna(P,N,tinta(P,N,co,nn,Wn),Wn);k=L[T].max(1)>.0022*H;T=T[k];v=np.unique(T);ix=np.full(len(P),-1);ix[v]=np.arange(len(v));T=ix[T];P,N,Wn,co,L,d=P[v],N[v],Wn[v],co[v],L[v],d[v];n_=len(v);hs=(np.arange(gusci)+1)/gusci
    agg('pelo_b',np.tile(P,(gusci,1)),np.tile(N,(gusci,1)),np.tile(d,(gusci,1)),np.tile(Wn,(gusci,1)),np.c_[np.tile(co,(gusci,1)),np.repeat(hs,n_)],np.tile(P[:,:2],(gusci,1)),np.c_[np.tile(P[:,2],gusci),np.tile(L,gusci)],np.concatenate([T+i*n_ for i in range(gusci)]));gus=prim
    # due maglie sullo stesso scheletro: il corpo e il suo pelo
    ni=[i for i,x in enumerate(g.j['nodes']) if 'mesh' in x];na=ni[-1] if g.j['meshes'][g.j['nodes'][ni[-1]]['mesh']]['name']!='Stag_Horns' else ni[0];pa=par.get(na)
    for i in ni:g.j['nodes'][i].pop('mesh',None);
    g.j['meshes']=[{'name':n,'primitives':[p for p,_ in base]},{'name':'pelo','primitives':[p for p,_ in gus]}];g.j['nodes'][na]['mesh']=0;k=len(g.j['nodes']);x={kk:vv for kk,vv in g.j['nodes'][na].items() if kk in('skin','translation','rotation','scale','matrix')};x.update(name='pelo',mesh=1);g.j['nodes'].append(x)
    (g.j['nodes'][pa].setdefault('children',[]) if pa is not None else g.j['scenes'][g.j.get('scene',0)]['nodes']).append(k)
    for i in ni:
        if i!=na:g.j['nodes'][i].pop('skin',None)
    used=sorted({p['material'] for m in g.j['meshes'] for p in m['primitives']});mp={a:i for i,a in enumerate(used)};g.j['materials']=[g.j['materials'][a] for a in used]
    for m in g.j['meshes']:
        for p in m['primitives']:p['material']=mp[p['material']]
    for kk in('textures','images','samplers'):g.j.pop(kk,None)
    b=g.scrivi(R+D+n+'.glb');print(n,'altezza',round(H,2),'corpo',sum(x for _,x in base),'pelo',sum(x for _,x in gus),'MB',round(b/1e6,2),flush=True)
if __name__=='__main__':
    for n in sys.argv[1:] or SPECIE:fai(n)
    # grana del pelo: punti morbidi in un cubo che si ripete (128^3 in tavola 16x8)
    r=np.random.default_rng(2);from scipy import ndimage as ndi;v=r.random((128,128,128)).astype(np.float32);v=ndi.gaussian_filter(v,.85,mode='wrap');v=(v.argsort(axis=None).argsort().reshape(v.shape)/v.size*255).astype(np.uint8);import cv2;cv2.imwrite(R+'assets/tex/pelo3d.png',np.vstack([np.hstack([v[y*16+x] for x in range(16)]) for y in range(8)]))
