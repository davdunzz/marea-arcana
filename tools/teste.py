"""Teste vere: forme, capelli, occhi e ciglia di MakeHuman (risorse CC0), con palpebre, sopracciglia e bocca che si muovono."""
from skin import *
import math,sys,functools
from PIL import Image,ImageFilter
D='/home/claude/mh/d/package/public/data/';OT='/home/claude/marea-arcana/assets/teste/';os.makedirs(OT,exist_ok=True)
_z=np.load('/home/claude/mh/w/makehuman/data/targets.npz',allow_pickle=True)
_b=json.load(open(D+'models/human_full_size.json'));V0=np.array(_b['vertices']).reshape(-1,3);UV0=np.array(_b['uvs'][0]).reshape(-1,2);F0=np.array(_b['faces']).reshape(-1,10);MN=[m['DbgName'] for m in _b['materials']];BODY=F0[F0[:,5]==MN.index('body')]
S=.1075;DZ=-.058;DY=8.4488
def tg(n):return _z['targets/'+n+'.index'].astype(int),_z['targets/'+n+'.vector']*1e-3
def somma(V,ws):
    V=V.copy()
    for n,w in ws.items():
        if w==0:continue
        l=[n]
        if n.startswith('*'):l=[a+n[1:] for a in('l-','r-')];l=[('%s/%s'%(n[1:].split('/')[0],p+n[1:].split('/',1)[1])) for p in('l-','r-')]
        for q in l:
            i,v=tg(q);V[i]+=v*w
    return V
def macro(sesso,eta,etnia,peso=.5,muscoli=.5):
    """eta: 0 ragazzo, 1 giovane, 2 vecchio"""
    ws={};E=[('child',max(0,1-eta)*.62),('young',1-abs(1-eta) if eta>=1 else 1-(1-eta)*.62),('old',max(0,eta-1))];g={'m':'male','f':'female'}[sesso]
    for e,we in E:
        if we<=0:continue
        for r,wr in etnia.items():ws[f'macrodetails/{r}-{g}-{e}']=we*wr
        for m,wm in(('min',max(0,1-2*muscoli)),('average',1-abs(1-2*muscoli)),('max',max(0,2*muscoli-1))):
            for p,wp in(('min',max(0,1-2*peso)),('average',1-abs(1-2*peso)),('max',max(0,2*peso-1))):
                if wm*wp*we>0:ws[f'macrodetails/universal-{g}-{e}-{m}muscle-{p}weight']=we*wm*wp
    return ws
JI=_b['metadata']['joint_pos_idxs'];EYL,EYR,NK,HD=[JI[k] for k in('eye.L____head','eye.R____head','neck01____head','head____head')]
def normali(V,Q):
    T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]);n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);N=np.zeros_like(V)
    for k in range(3):np.add.at(N,T[:,k],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
@functools.lru_cache(None)
def pelle_tex(n):
    f=dict(gm='young_caucasian_male/textures/young_lightskinned_male_diffuse',gf='young_caucasian_female/textures/young_lightskinned_female_diffuse',vm='old_caucasian_male/textures/old_lightskinned_male_diffuse',vf='old_caucasian_female/textures/old_lightskinned_female_diffuse',mm='middleage_caucasian_male/textures/middleage_lightskinned_male_diffuse',mf='middleage_caucasian_female/textures/middleage_lightskinned_female_diffuse',am='young_african_male/textures/young_darkskinned_male_diffuse',af='young_african_female/textures/young_darkskinned_female_diffuse')[n]
    return np.asarray(Image.open(D+'skins/'+f+'.png').convert('RGB').filter(ImageFilter.GaussianBlur(.55)),np.float32)/255
def campiona(a,uv):
    h,w=a.shape[:2];x=np.clip(uv[:,0]*w-.5,0,w-1.001);y=np.clip((1-uv[:,1])*h-.5,0,h-1.001);i=x.astype(int);j=y.astype(int);fx=(x-i)[:,None];fy=(y-j)[:,None]
    return a[j,i]*(1-fx)*(1-fy)+a[j,i+1]*fx*(1-fy)+a[j+1,i]*(1-fx)*fy+a[j+1,i+1]*fx*fy
def maschera(ns):
    """quanto un vertice partecipa a una forma: serve a sapere dove sono labbra, guance, naso"""
    m=np.zeros(len(V0))
    for n in ns:i,v=tg(n);l=np.linalg.norm(v,axis=1);m[i]=np.maximum(m[i],l/l.max())
    return m
ES='expression/units/caucasian/'
FORME={'bocca':{ES+'mouth-open':.62},'o':{ES+'mouth-pursing':.75,ES+'mouth-open':.30},'sorriso':{ES+'mouth-corner-puller':.85,ES+'mouth-elevation':.10},'triste':{ES+'mouth-depression':.75,ES+'eyebrows-left-inner-up':.8,ES+'eyebrows-right-inner-up':.8},'palpebre':{ES+'eye-left-closure':1.0,ES+'eye-right-closure':1.0},'sopra':{ES+'eyebrows-left-up':1.0,ES+'eyebrows-right-up':1.0},'cipiglio':{ES+'eyebrows-left-down':1.0,ES+'eyebrows-right-down':1.0}}
ACC={'treccine':'elvs_double_mh_braid','francese':'elvs_french_braid_variation','crocchia':'elvs_reverse_french_braid_bun','nodo':'rehmanpolanski_hair_bun_brown','caschetto':'toigo_curled_under_bob'}
# le pettinature a ciocche prendono il posto di quelle di MakeHuman, che erano gusci dipinti (tools/umani/chiome.py)
CHIOME='/home/claude/fonti/chiome/';NUOVI={'short01':['corti'],'short02':['mossi'],'short03':['medi'],'short04':['tirati'],'bob01':['caschetto2'],'bob02':['caschetto2'],'caschetto':['caschetto2'],'long01':['lunghi','ondulati'],'ponytail01':['coda'],'crocchia':['crocchia2'],'nodo':['crocchia2'],'francese':['treccia'],'treccine':['trecce'],'afro01':['ricci']}
def pettina(nome,capelli):l=NUOVI.get(capelli);return capelli if not l else l[sum(map(ord,nome))%len(l)]
@functools.lru_cache(None)
def proxy(p):
    k=p.split('/')[1] if p.startswith('hair/') else ''
    if os.path.exists(CHIOME+k+'.npz') and k:z=np.load(CHIOME+k+'.npz');return z['r'],z['w'],z['o'],z['uv'],z['f'],None
    if k in ACC:
        sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))+'/umani');from mh import pacco
        m,A=pacco(f'proxies/hair_{ACC[k]}.pack');fs=A['faceSizes'].astype(np.int64);st=np.concatenate([[0],np.cumsum(fs)[:-1]]).astype(np.int64);g=lambda a:np.stack([A[a][st+np.minimum(i,fs-1)] for i in range(4)],1).astype(int);return A['refs'].reshape(-1,3).astype(int),A['weights'].reshape(-1,3).astype(float),(A['offsets'].reshape(-1,3).astype(float),m['scale']),A['uvs'].reshape(-1,2).astype(float),np.concatenate([g('faceVerts'),g('faceUVs')],1),None
    j=json.load(open(D+'proxies/'+p));m=j['metadata'];return np.array(m['ref_vIdxs']),np.array(m['weights'],float),np.array(m['offsets'],float),np.array(j['uvs'][0]).reshape(-1,2),np.array(j['faces']).reshape(-1,10)[:,[1,2,3,4,6,7,8,9]],np.array(j['vertices']).reshape(-1,3)
def adatta(p,V):
    r,w,o,uv,f,v0=proxy(p)
    if isinstance(o,tuple):o=o[0]*np.array([abs(V[a][i]-V[b][i])/d for i,(a,b,d) in enumerate(o[1])])
    if r.ndim==1:r=r.reshape(-1,3) if len(r)==3*len(w) else np.stack([r]*3,1)
    if w.ndim==1:w=np.stack([w]*3,1)/3
    return (V[r]*w[...,None]).sum(1)+o,uv,f
from personaggi import NOMI,IX,RW,PAR,base as _pb,sk as _psk,m2q
# ---- la testa
LABBRA=maschera(['mouth/mouth-lowerlip-volume-incr','mouth/mouth-upperlip-volume-incr']);GUANCE=maschera(['cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr']);NASO=maschera(['nose/nose-point-width-incr','nose/nose-point-up'])
ALTE=BODY[(V0[BODY[:,1:5]][...,1]>5.05).all(1)&(np.abs(V0[BODY[:,1:5]][...,0])<1.15).all(1)];TESTA=ALTE[:,1:5];TUV=ALTE[:,6:10]
_mo=np.zeros(len(V0))
for ws in FORME.values():_mo=np.maximum(_mo,np.linalg.norm(somma(V0,ws)-V0,axis=1))
MOSSE=_mo>.004
def gioco(P,c):
    """dalle misure MakeHuman allo scheletro del gioco"""
    P=(P-c)*S+np.array([0,1.534,-.041]);y=P[:,1]+P[:,2]*.45;h=np.clip((y-1.535)/.062,0,1);h=h*h*(3-2*h)*math.radians(8.5);q=P-np.array([0,1.612,-.03]);cs,sn=np.cos(h),np.sin(h);return np.stack([P[:,0],1.612+q[:,1]*cs+q[:,2]*sn,-.03-q[:,1]*sn+q[:,2]*cs],1)
def pesi(P):
    y=P[:,1]+P[:,2]*.45;h=np.clip((y-1.535)/.062,0,1);h=h*h*(3-2*h);n=np.clip((P[:,1]-1.455)/.075,0,1);n=n*n*(3-2*n);j=np.tile([IX['Head'],IX['neck_01'],IX['spine_03'],0],(len(P),1));return j,np.stack([h,(1-h)*n,(1-h)*(1-n),np.zeros(len(P))],1)
def unici(Q,UQ):
    """vertici separati dove le coordinate della texture si dividono"""
    k=np.stack([Q.ravel(),UQ.ravel()],1);u,inv=np.unique(k,axis=0,return_inverse=True);return u[:,0],u[:,1],inv.reshape(-1,4)
def tri(Q):return np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]])
def smo(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
_ax=np.abs(V0[:,0]);_y=V0[:,1];_zz=V0[:,2]
_su=np.where(_ax<.16,6.47,np.where(_ax<.34,6.47+(_ax-.16)/.18*.25,6.72+(_ax-.34)*.75))
_lab=1-smo(.05,.25,LABBRA)
_sotto=6.13+(np.minimum(_ax,.80)/.65)**1.7*.50      # sotto la mascella la barba finisce: il collo e' nudo
BARBA=(1-smo(-.05,.05,_y-_su))*smo(-.07,.09,_y-_sotto)*smo(.30,.55,_zz)*_lab
BAFFI=smo(-.03,.03,_y-(6.695-smo(.13,.30,_ax)*.22))*(1-smo(-.03,.03,_y-(6.875-_ax*.28)))*(1-smo(.30,.37,_ax))*smo(1.2,1.35,_zz)*_lab
_no=np.ones(len(V0),bool);_no[np.unique(TESTA)]=False;BARBA[_no]=0;BAFFI[_no]=0
MENTO=np.exp(-((_ax/.30)**2))*(1-smo(6.40,6.62,_y))*smo(.9,1.25,_zz)
FB=['bocca','o','sorriso']
def dmz(d):d=np.round(d,4);d[np.linalg.norm(d,axis=1)<2.5e-4]=0;return d,np.zeros_like(d)
def _solo(P):return np.tile([IX['Head'],0,0,0],(len(P),1)),np.tile([1.,0,0,0],(len(P),1))
def pelo(V,VM,N,NM,c,masc,lun,strati,giu=.75):
    """barba a strati: tanti gusci sottili bucati da una trama di peli"""
    f=TESTA[(masc[TESTA]>.02).sum(1)>=2];v=np.unique(f);ix=np.full(len(V0),-1);ix[v]=np.arange(len(v));q=ix[f];uv=np.c_[np.arctan2(V0[v][:,0],V0[v][:,2]+.1)*2.6,V0[v][:,1]*1.55]
    def gusci(V,N):
        out=[]
        for k in range(strati):
            t=(k+.15)/strati;d=N[v]*(1-giu*.45*t)+np.array([0,-1,0])*giu*t;d/=np.linalg.norm(d,axis=1,keepdims=True);out.append(gioco(V[v],c)+d*(lun[v]*masc[v]**.6*t)[:,None])
        return np.concatenate(out)
    P=gusci(V,N);nv=len(v);C=np.concatenate([np.c_[np.full(nv,(k+.15)/strati),masc[v],np.zeros(nv),np.ones(nv)] for k in range(strati)]);I=np.concatenate([tri(q)+k*nv for k in range(strati)]);j,w=_solo(P);n0=np.tile(N[v],(strati,1))
    mo=[dmz(gusci(VM[k],NM[k])-P) for k in FB];return ('pelo',[1,1,1,1],P,n0,np.tile(uv,(strati,1)),C,I,j,w,mo)
def ciocche(V,VM,N,c,anc,L,seme,largh=.020,verso=None,punta=.5,seg=5):
    """ciocche lunghe appese al volto"""
    r=np.random.default_rng(seme);P=[];U=[];I=[];NN=[];R=[];T=[]
    for i,a in enumerate(anc):
        p0=gioco(V[a:a+1],c)[0]-N[a]*.003;n=N[a]*np.array([1,.25,1]);n/=np.linalg.norm(n);l=L[i];fine=p0+np.array([-p0[0]*punta+r.normal(0,.007),-l,.010+r.normal(0,.007)]) if verso is None else p0+verso(p0,l,r);mezzo=(p0+fine)/2+n*(.020 if verso is None else .009)+np.array([0,.012 if verso is None else .004,0]);la=np.cross(n,fine-p0+np.array([1e-5,0,0]));la/=max(np.linalg.norm(la),1e-9);u0=r.uniform(.04,.24)+(.31 if r.random()<.5 else 0);b=len(P)
        for s in range(seg+1):
            t=s/seg;p=p0*(1-t)**2+mezzo*2*t*(1-t)+fine*t*t;w=largh*(.75+.5*math.sin(math.pi*min(t*1.2,1)))*(1-t*.62)*r.uniform(.9,1.1)
            for q in(-1,1):P.append(p+la*q*w/2);U.append([u0+.028*(q+1),.10+.835*t]);m=n+la*q*.45;NN.append(m/np.linalg.norm(m));R.append(a);T.append(t)
            if s<seg:k=b+s*2;I+=[[k,k+1,k+2],[k+1,k+3,k+2]]
    P=np.array(P);R=np.array(R);T=np.array(T)[:,None];j,w=_solo(P);return ('barba_ciocche',[1,1,1,1],P,np.array(NN),np.array(U),None,np.array(I),j,w,[dmz((VM[k][R]-V[R])*S*(1-T*.35)) for k in FB])
def barba(tipo,V,VM,N,NM,c):
    o=[];r=np.random.default_rng(11);zz=np.zeros(len(V0))
    if tipo=='ispida':return [pelo(V,VM,N,NM,c,np.clip(BARBA+BAFFI,0,1)*.62,zz+.0045,2,.4)]
    if tipo=='corta':return [pelo(V,VM,N,NM,c,np.clip(BARBA+BAFFI,0,1)*.9,.012+.010*MENTO,5)]
    if tipo=='pizzetto':m=np.clip(BARBA*np.exp(-((_ax/.27)**6))+BAFFI,0,1);return [pelo(V,VM,N,NM,c,m,.012+.030*MENTO,6)]
    if tipo in('piena','lunga'):o=[pelo(V,VM,N,NM,c,np.clip(BARBA+BAFFI,0,1),.022+.024*MENTO,7)]
    if tipo=='lunga':
        k=np.where((BARBA>.45)&(_y<6.62)&(_zz>.75))[0];k=r.choice(k,90,p=(lambda p:p/p.sum())((.25+MENTO[k])));o.append(ciocche(V,VM,N,c,k,[(.10+.17*math.exp(-(abs(V0[a][0])/.32)**2))*r.uniform(.8,1.1) for a in k],3,.026))
    if tipo in('baffi','lunga','piena','baffoni'):
        k=np.where((BAFFI>.35)&(_y>6.68)&(_ax>.015))[0];k=r.choice(k,46 if tipo!='piena' else 30);g=1.35 if tipo=='baffoni' else 1.;o.append(ciocche(V,VM,N,c,k,[r.uniform(.026,.042)*g for _ in k],5,.0085,lambda p,l,r:np.array([math.copysign(l*.80,p[0]),-l*(.42 if tipo!='baffoni' else .22)+r.normal(0,.002),-.010]),seg=4))
        if tipo in('baffi','baffoni'):o.insert(0,pelo(V,VM,N,NM,c,BAFFI,zz+.010,5,.6))
    return o
def _sup(*a,**k):
    from corpi import sup;return sup(*a,**k)
def _testa(P):return _solo(P)
def cappello(h=.42,piega=.13,lato=.03,tesa=.150,y0=1.733,rx=.094,rz=.115,cz=.006,giu=.02):
    def anello(a,r):return np.stack([(rx+r)*np.sin(a),0*a,cz+(rz+r)*np.cos(a)],1)
    def incl(P):P=P.copy();P[:,1]+=(P[:,2]-cz)*.10;return P
    def te(u,v):a=u*2*math.pi;P=anello(a,tesa*v-.004);P[:,1]=y0+.012*np.sin(a*2+.6)*v-giu*v*v+.016*np.sin(a*3+2)*v*v+.006*np.sin(v*math.pi);return incl(P)
    def co(u,v):
        a=u*2*math.pi;t=v;k=(1-t)**.92*(1+.03*np.sin(a*3+t*9)*(t>.1))*(1-.13*np.exp(-((t-.52)/.05)**2)-.12*np.exp(-((t-.74)/.045)**2)+.05*np.exp(-((t-.62)/.05)**2));P=np.stack([rx*k*np.sin(a)+lato*t**2.2,y0+.004+h*(t-.18*t**3)-.05*t**4+.012*np.sin(a+1)*np.sin(t*12)*(1-t),cz+rz*k*np.cos(a)-piega*t**2.1],1);return incl(P)
    def fa(u,v):a=u*2*math.pi;t=.02+.115*v;k=(1-t)**.92*1.035;return incl(np.stack([rx*k*np.sin(a),y0+.004+h*t,cz+rz*k*np.cos(a)-piega*t**2.1],1))
    def fi(u,v):a=u*2*math.pi;s=.024*v;q=np.maximum(np.abs(np.sin(a)),np.abs(np.cos(a)));return incl(np.stack([s*np.sin(a)/q,y0+.004+h*.078+s*np.cos(a)/q*1.05,cz+rz*.97+.007-.004*v**4],1))
    f=np.array([0,0,cz]);return [_sup('stoffa3',te,44,5,_testa,(6,1),chiusa=True,fuori=f),_sup('stoffa3',co,36,18,_testa,(3,2),chiusa=True,fuori=f),_sup('ricamo',fa,36,2,_testa,(4,1),chiusa=True,fuori=f),_sup('fibbia',fi,24,3,_testa,chiusa=True,fuori=np.array([0,0,-5.]))]
def paglia(tesa=.125,y0=1.735,mat='pagliaC',h=.105,rx=.094,rz=.115,cz=.006,nastro=True):
    def f(u,v):a=u*2*math.pi;r=np.interp(v,[0,.45,.5,.72,.86,1],[tesa,.004,0,-.012,-.035,-.0925]);y=np.interp(v,[0,.45,.5,.72,.86,1],[-.012,0,.006,h*.75,h,h*.99]);return np.stack([(rx+r*np.where(v>.9,1,1))*np.sin(a),y0+y+.010*np.sin(a*2+1)*(v<.45)*(1-v/.45),cz+(rz+r*1.2)*np.cos(a)],1)
    o=[_sup(mat,f,40,18,_testa,(10,8),chiusa=True,fuori=np.array([0,0,cz]))]
    if nastro:o.append(_sup('ricamo',lambda u,v:np.stack([(rx+.003)*np.sin(u*2*math.pi),y0+.008+.03*v,cz+(rz+.003)*np.cos(u*2*math.pi)],1),40,1,_testa,(4,1),chiusa=True,fuori=np.array([0,0,cz])))
    return o
def fazzoletto(V,N,c,sp=.016,mat='stoffa3',nodo=True):
    """un telo sulla testa, dalla fronte alla nuca"""
    piano=_y-(7.82+(_zz-1.45)*.62);m=piano>0;f=TESTA[m[TESTA].all(1)];v=np.unique(f);ix=np.full(len(V0),-1);ix[v]=np.arange(len(v));b=smo(0,.22,piano[v]);P=gioco(V[v],c)+N[v]*((.35+.65*b)*sp)[:,None];P+=N[v]*(.0022*np.sin(P[:,0]*90)*np.sin(P[:,1]*70+P[:,2]*60))[:,None];j,w=_testa(P);o=[(mat,[1,1,1,1],P,N[v],np.c_[P[:,0]*9,P[:,2]*9+P[:,1]*5],np.tile([0,0,0,1.],(len(P),1)),tri(ix[f]),j,w)]
    if nodo:
        d=gioco(V[np.where(m&(_zz<.2))[0]],c);q=d[np.argmin(d[:,1])];q=np.array([0,q[1]+.02,q[2]-.012])
        for s in(1,-1):o.append(_sup(mat,lambda u,v,s=s:q+np.stack([s*(.010+.045*v)+(u-.5)*(.012+.035*v),-.075*v-.012*(u-.5)*s,-.012*np.sin(v*3)-.004*np.cos(u*6)],1),4,5,_testa,(1,1),lambda u,v:v*.8,fuori=np.array([0,0,.05])))
    return o
def elmo(y0=1.728):
    def f(u,v):a=u*2*math.pi;r=np.interp(v,[0,.3,.34,.6,.85,1],[.055,.004,0,-.004,-.040,-.096]);y=np.interp(v,[0,.3,.34,.6,.85,1],[-.022,0,.006,.055,.108,.128]);return np.stack([(.100+r)*np.sin(a),y0+y,.006+(.121+r*1.22)*np.cos(a)],1)
    return [_sup('acciaio',f,40,20,_testa,(4,2),chiusa=True,fuori=np.array([0,0,.006])),_sup('fibbia',lambda u,v:np.stack([.101*np.sin(u*2*math.pi),y0+.004+.012*v,.006+.122*np.cos(u*2*math.pi)],1),40,1,_testa,chiusa=True,fuori=np.array([0,0,.006]))]
def tubo(mat,pt,r,seg=6):
    pt=np.array(pt);n=len(pt)-1
    def f(u,v):
        k=v*n;i=np.clip(k.astype(int),0,n-1);t=(k-i)[:,None];p=pt[i]*(1-t)+pt[i+1]*t;d=pt[i+1]-pt[i];d/=np.linalg.norm(d,axis=1,keepdims=True);s=np.cross(d,np.array([.1,1,.2]));s/=np.maximum(np.linalg.norm(s,axis=1,keepdims=True),1e-6);q=np.cross(d,s);a=u*2*math.pi;return p+(s*np.cos(a)[:,None]+q*np.sin(a)[:,None])*r
    m=_sup(mat,f,seg,n,_testa,chiusa=True);return m
def occhiali(pv,V,c,r=.0235,mat='fibbia'):
    o=[];z=max(p[2] for p in pv)+.030
    for p in pv:o.append(tubo(mat,[[p[0]+math.sin(a)*r,p[1]-.003+math.cos(a)*r*.92,z-abs(math.sin(a))*abs(p[0]+math.sin(a)*r)*.10] for a in np.linspace(0,2*math.pi,21)],.0019,5))
    o.append(tubo(mat,[[-abs(pv[0][0])+r,pv[0][1]+.003,z],[0,pv[0][1]+.008,z+.003],[abs(pv[0][0])-r,pv[0][1]+.003,z]],.0019,5))
    for s in(1,-1):e=gioco(V[12330 if s>0 else np.argmin(np.linalg.norm(V0-V0[12330]*np.array([-1,1,1]),axis=1))][None],c)[0];o.append(tubo(mat,[[s*(abs(pv[0][0])+r),pv[0][1]+.003,z-.006],[s*(abs(e[0])+.003),pv[0][1]+.004,e[2]+.012],[s*(abs(e[0])+.002),pv[0][1]-.012,e[2]-.012]],.0016,5))
    return o
def orecchini(V,c):
    o=[]
    for s in(1,-1):e=gioco(V[12330 if s>0 else np.argmin(np.linalg.norm(V0-V0[12330]*np.array([-1,1,1]),axis=1))][None],c)[0];o.append(tubo('fibbia',[[e[0],e[1]-.006+math.cos(a)*.009,e[2]+math.sin(a)*.009] for a in np.linspace(0,2*math.pi,13)],.0011,5))
    return o
BUONO={'eyebrows/eyebrows-trans-up':.40,ES+'eyebrows-left-inner-up':.55,ES+'eyebrows-right-inner-up':.55,'*eyes/eye-height2-incr':.30}
# ---- quello che e' uguale per tutti si scrive una volta sola; di ogni persona restano solo posizioni, normali e colori
COM={}
def q3(P,k=8192):return (np.round(np.asarray(P)*k)/k).astype(np.float32)
def qn(N):return (np.round(np.asarray(N)*64)/64).astype(np.float32)
def comune(k,**a):
    if 'i' in a:a['i']=np.asarray(a['i']).reshape(-1,3)[:,::-1].ravel()        # Godot guarda i triangoli al contrario
    if k not in COM:COM[k]={n:(v.astype(np.int32) if v.dtype.kind in 'iu' else v.astype(np.float32)) for n,v in a.items()}
def gira(P):return q3(P)
_VN=None
def fai(nome,sesso='m',eta=1.0,etnia=None,peso=.5,muscoli=.5,tratti=None,pelle=None,ciglio=1,capelli=None,rosa=1.0,barba_=None,testa_=None,occhiali_=False,orecchini_=False,lum=.2):
    ws=dict(BUONO);ws.update(tratti or {});V=somma(V0,macro(sesso,eta,etnia or {'caucasian':1.0},peso,muscoli));V=somma(V,ws);c=V[NK].mean(0);N=normali(V,BODY[:,1:5]);R={}
    VM={k:somma(V,w) for k,w in FORME.items()} if any(k not in COM for k in('viso','denti',f'sopracciglia{ciglio:02d}','ciglia_'+sesso)) or barba_ else None
    dl=lambda A,B:np.where((np.linalg.norm((A-B)*S,axis=1)<2.5e-4)[:,None],0,q3((A-B)*S,32768))
    tx=pelle_tex(pelle or {'m':'g' if eta<1.3 else('m' if eta<1.7 else 'v'),'f':'g' if eta<1.3 else('m' if eta<1.7 else 'v')}[sesso]+sesso);CV=campiona(tx,UV0);rif=np.median(CV[np.unique(TUV[(V0[TESTA][...,2]>1.0).all(1)])],0);mos=(MOSSE[TESTA]).any(1)
    for mn,sel in(('viso',mos),('nuca',~mos)):
        v,u,q=unici(TESTA[sel],TUV[sel]);P=gioco(V[v],c);r=np.ones((len(v),3))       # il disegno della pelle sta nella texture: nei vertici restano labbra, guance e ombra della barba
        lb=np.clip(LABBRA[v]*1.5-.35,0,1)[:,None]*(V0[v][:,2:3]>1.0);kl=.42 if sesso=='f' else .16;r=r*(1-lb*kl)+lb*kl*(np.array([.95,.46,.46]) if sesso=='f' else np.array([.90,.58,.53]));gu=(np.clip(GUANCE[v]*1.2,0,1)*.13*rosa)[:,None];r=r*(1+gu*np.array([.35,-.55,-.45]));na=(np.clip(NASO[v]-.3,0,1)*.10*rosa)[:,None];r=r*(1+na*np.array([.3,-.6,-.5]))
        if barba_:b=(np.clip(BARBA+BAFFI if barba_ not in('baffi','baffoni') else BAFFI,0,1)[v]*.50*(1-min(lum*1.25,1)))[:,None];r=r*(1-b)
        ib=((UV0[u][:,0]<.16)&(UV0[u][:,1]>.5)|(UV0[u][:,0]>.75)&(UV0[u][:,1]<.16))[:,None];r=np.where(ib,r*np.array([.30,.16,.15]),r);R[mn+'_p']=q3(P);R[mn+'_n']=qn(N[v]);R[mn+'_c']=np.c_[np.round(np.clip(r/1.6,0,1)*64)/64,np.ones(len(r))].astype(np.float32)
        if mn not in COM:
            j,w=pesi(P);x=dict(id=v,uv=np.c_[UV0[u][:,0],1-UV0[u][:,1]],i=tri(q).ravel(),j=j.ravel(),w=w.ravel())
            if mn=='viso':
                for k in FORME:D_=dl(gioco(VM[k][v],c)/S,P/S);x['d_'+k]=D_;n=qn(normali(VM[k],BODY[:,1:5])[v]-N[v]);n[(D_==0).all(1)]=0;x['n_'+k]=n
            comune(mn,**x)
    f=F0[F0[:,5]==MN.index('helper-upper-teeth')];v2,u2,q2=unici(f[:,1:5],f[:,6:10]);R['denti_p']=q3(gioco(V[v2],c));R['denti_n']=qn(normali(V,f[:,1:5])[v2])
    if 'denti' not in COM:comune('denti',uv=UV0[u2],i=tri(q2).ravel(),**{'d_'+k:dl(gioco(VM[k][v2],c)/S,gioco(V[v2],c)/S) for k in FORME})
    for p,m_,kk in((f'eyebrows/eyebrow0{ciglio:02d}/eyebrow0{ciglio:02d}.json',f'sopracciglia{ciglio:02d}','sopra'),('eyelashes/eyelashes02/eyelashes02.json' if sesso=='f' else 'eyelashes/eyelashes04/eyelashes04.json','ciglia_'+sesso,'ciglia')):
        A,uv,f=adatta(p,V);v2,u2,q2=unici(f[:,:4],f[:,4:]);R[kk+'_p']=q3(gioco(A[v2],c));R[kk+'_n']=qn(normali(A,f[:,:4])[v2])
        if m_ not in COM:comune(m_,uv=np.c_[uv[u2][:,0],1-uv[u2][:,1]],i=tri(q2).ravel(),**{'d_'+k:dl(gioco(adatta(p,VM[k])[0][v2],c)/S,gioco(A[v2],c)/S) for k in FORME})
    A,uv,f=adatta('eyes/Low-Poly/Low-Poly.json',V);pv=[]
    for s,b in((1,'l'),(-1,'r')):
        g=f[(A[f[:,:4]][...,0]*s>0).all(1)];v2,u2,q2=unici(g[:,:4],g[:,4:]);P2=gioco(A[v2],c);o=(P2.max(0)+P2.min(0))/2;ra=(P2.max(0)-P2.min(0))[0]/2;N2=P2-o;N2/=np.linalg.norm(N2,axis=1,keepdims=True);pv+=[*o,ra];comune('occhio_'+b,p=q3((P2-o)/ra),n=qn(N2),uv=np.c_[uv[u2][:,0],1-uv[u2][:,1]],i=tri(q2).ravel())
    R['occhi']=np.array(pv,np.float32);R['tipo']=dict(sopra=f'sopracciglia{ciglio:02d}',ciglia='ciglia_'+sesso);TT=R['tipo']
    if barba_:
        r=np.random.default_rng(11);dv={x:i for i,x in reversed(list(enumerate(np.concatenate([COM['viso']['id'],COM['nuca']['id']]))))}
        def gus(masc,lun,strati,giu=.75):
            k_=f'pelo_{barba_}'
            if k_ in COM:return
            f=TESTA[(masc[TESTA]>.02).sum(1)>=2];v=np.unique(f);ix=np.full(len(V0),-1);ix[v]=np.arange(len(v));comune(k_,da=np.array([dv[x] for x in v]),uv=np.c_[np.arctan2(V0[v][:,0],V0[v][:,2]+.1)*2.6,V0[v][:,1]*1.55],m=masc[v],l=lun[v]*masc[v]**.6,i=tri(ix[f]).ravel(),s=np.array([strati]),g=np.array([giu]))
        zz=np.zeros(len(V0));M=np.clip(BARBA+BAFFI,0,1)
        if barba_=='ispida':gus(M*.62,zz+.0045,2,.4)
        elif barba_=='corta':gus(M*.9,.012+.010*MENTO,5)
        elif barba_=='pizzetto':gus(np.clip(BARBA*np.exp(-((_ax/.27)**6))+BAFFI,0,1),.012+.030*MENTO,6)
        elif barba_ in('piena','lunga'):gus(M,.022+.024*MENTO,7)
        else:gus(BAFFI,zz+.010,5,.6)
        TT['pelo']=f'pelo_{barba_}';cc=[]
        if barba_=='lunga':k=np.where((BARBA>.45)&(_y<6.62)&(_zz>.75))[0];k=r.choice(k,min(280,8*len(k)),p=(lambda p:p/p.sum())((.25+MENTO[k])));cc.append(ciocche(V,VM,N,c,k,[(.10+.17*math.exp(-(abs(V0[a][0])/.32)**2))*r.uniform(.8,1.1) for a in k],3,.0115))
        if barba_ in('baffi','lunga','piena','baffoni'):k=np.where((BAFFI>.35)&(_y>6.68)&(_ax>.015))[0];k=r.choice(k,170 if barba_!='piena' else 120);g=1.35 if barba_=='baffoni' else 1.;cc.append(ciocche(V,VM,N,c,k,[r.uniform(.026,.042)*g for _ in k],5,.0038,lambda p,l,r:np.array([math.copysign(l*.80,p[0]),-l*(.42 if barba_!='baffoni' else .22)+r.normal(0,.002),-.010]),seg=4))
        if cc:
            R['ciocche_p']=q3(np.concatenate([x[2] for x in cc]));R['ciocche_n']=qn(np.concatenate([x[3] for x in cc]));TT['ciocche']='ciocche_'+barba_;o=0;I=[]
            for x in cc:I.append(np.asarray(x[6]).ravel()+o);o+=len(x[2])
            comune('ciocche_'+barba_,uv=np.concatenate([x[4] for x in cc]),i=np.concatenate(I),**{'d_'+k:q3(np.concatenate([x[9][n][0] for x in cc]),32768) for n,k in enumerate(FB)})
    cz=.006
    if capelli:
        capelli=pettina(nome,capelli);p=f'hair/{capelli}/{capelli}.json';A,uv,f=adatta(p,V);P=gioco(A,c);Q=f;ck=f'cap_{capelli.lower()}'+({'mago':'_h','magos':'_h','paglia':'_h','elmo':'_h','fazzoletto':'_f'}.get(testa_,''))
        if testa_ in('mago','magos','paglia','elmo'):
            y0=1.733+(P[:,2]-cz)*.10;su=(P[:,1]>y0+.014)[f[:,:4]].all(1);Q=f[~su];ax,az=(.081,.099);al=smo(-.05,-.005,P[:,1]-y0);l=np.sqrt((P[:,0]/ax)**2+((P[:,2]-cz)/az)**2);k=1+(np.minimum(1,1/np.maximum(l,1e-6))-1)*al;P=P.copy();P[:,0]*=k;P[:,2]=cz+(P[:,2]-cz)*k
        elif testa_=='fazzoletto':
            r_=gioco(V,c);t=__import__('scipy.spatial',fromlist=['cKDTree']).cKDTree(r_[np.unique(TESTA)]);d,i=t.query(P);vv=np.unique(TESTA)[i];piano=_y[vv]-(7.82+(_zz[vv]-1.45)*.62);su=(piano>.10)[f[:,:4]].all(1);Q=f[~su];k=smo(-.35,.05,piano)[:,None];P=P*(1-k)+(r_[vv]+N[vv]*np.minimum(d,.010)[:,None])*k
        if ck in COM:v2,q2=COM[ck]['v2'],COM[ck]['q2'].reshape(-1,4)
        else:
            v2,u2,q2=unici(Q[:,:4],Q[:,4:]);j,w=pesi(P[v2]);basso=np.clip((1.60-P[v2][:,1])/.12,0,1);w=w*(1-basso[:,None]);w[:,2]+=basso;cc_=np.load(CHIOME+capelli+'.npz')['c'][v2] if os.path.exists(CHIOME+capelli+'.npz') else None;comune(ck,v2=v2,q2=q2.ravel(),uv=np.c_[uv[u2][:,0],1-uv[u2][:,1]],i=tri(q2).ravel(),j=j.ravel(),w=w.ravel(),**({} if cc_ is None else {'c':cc_}))
        if os.path.exists(CHIOME+capelli+'.npz') and 'l1' not in COM[ck]:      # da lontano: meno anelli per ciocca, poi una ciocca si' e una no
            K=np.load(CHIOME+capelli+'.npz')['k'];K=K if len(K)==len(q2) else K[~su]
            for n_,pas,ogni in((1,2,1),(2,4,2)):
                o=[q2[K[:,0]<0]];m=(K[:,0]>=0)&(K[:,0]%ogni==0);Kq,Qq=K[m],q2[m];g_=Kq[:,0].astype(np.int64)*64+Kq[:,1]//pas;_,i0=np.unique(g_,return_index=True);i1=np.r_[i0[1:],len(g_)]-1;o.append(np.c_[Qq[i0][:,:2],Qq[i1][:,2:]]);COM[ck]['l%d'%n_]=tri(np.concatenate(o)).reshape(-1,3)[:,::-1].ravel().astype(np.int32)
        P2=P[v2];g=np.zeros_like(P2);T_=tri(q2);fn=np.cross(P2[T_[:,1]]-P2[T_[:,0]],P2[T_[:,2]]-P2[T_[:,0]]);[np.add.at(g,T_[:,k],fn) for k in range(3)];N2=g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-12);ce=np.repeat((gioco(V[HD],c).mean(0)+np.array([0,.09,.0]))[None],len(P2),0);ce[:,1]=np.minimum(ce[:,1],P2[:,1]);ra=P2-ce;ra/=np.linalg.norm(ra,axis=1,keepdims=True);N2=np.where((N2*ra).sum(1,keepdims=True)<0,-N2,N2);N2=N2*.45+ra*.55;N2/=np.linalg.norm(N2,axis=1,keepdims=True)
        R['cap_p']=q3(P2);R['cap_n']=qn(N2);TT['cap']=ck
    ac=[];TT['acc']=[]
    if testa_ in('mago','magos','paglia','elmo'):
        k='acc_'+testa_;TT['acc'].append(k)
        if k not in COM:
            from corpi import fondi
            for n,x in enumerate(fondi({'mago':cappello,'magos':lambda:cappello(.36,.17,-.06,.165,giu=.045),'paglia':paglia,'elmo':elmo}[testa_]())):comune(f'{k}#{n}#{x[0]}',p=q3(x[2]),n=qn(x[3]),uv=x[4],c=x[5],i=x[6].ravel())
            COM[k]={}
    if testa_=='fazzoletto':ac+=fazzoletto(V,N,c)
    if occhiali_:ac+=occhiali([np.array(pv[:3]),np.array(pv[4:7])],V,c)
    if orecchini_:ac+=orecchini(V,c)
    if ac:
        from corpi import fondi
        k='suo_'+('f' if testa_=='fazzoletto' else '')+('o' if occhiali_ else '')+('r' if orecchini_ else '');TT['suo']=k
        for n,x in enumerate(fondi(ac)):R[f'suo{n}_p']=q3(x[2]);R[f'suo{n}_n']=qn(x[3]);comune(f'{k}#{n}#{x[0]}',uv=x[4],c=x[5],i=x[6].ravel())
        COM.setdefault(k,{})
    return R
import zlib
RAW=OT
def salva(nome,R):
    """file .bin: lunghezza dell'intestazione, intestazione JSON, blocco zlib"""
    H={};B=bytearray()
    for k,v in R.items():
        if isinstance(v,(dict,list)):H[k]=v;continue
        a=np.ascontiguousarray(v);H[k]=[len(B),a.nbytes,{(1,'i'):'i',(1,'f'):'f',(2,'f'):'v%d'%(a.shape[-1])}[(a.ndim,a.dtype.kind)]];B+=a.tobytes()
    os.makedirs(RAW,exist_ok=True);z=zlib.compress(bytes(B),9);h=json.dumps({'h':H,'n':len(B)},separators=(',',':')).encode();open(RAW+nome+'.bin','wb').write(struct.pack('<I',len(h))+h+z);return len(z)
def texture():
    """capelli, ciglia e sopracciglia in grigio con trasparenza: il colore lo mette il gioco"""
    T='/home/claude/marea-arcana/assets/tex/'
    def g(src,dst,sz=512,media=.62,gamma=.8):
        i=Image.open(D+'proxies/'+src).convert('RGBA');a=np.asarray(i,np.float32)/255;l=(a[...,:3]@np.array([.35,.45,.2]));m=a[...,3]>.5;q=np.percentile(l[m],96);l=np.clip(l/max(q,1e-3),0,1)**gamma;l=l*media/max(l[m].mean(),1e-3);l=np.clip(l,0,1);al=a[...,3].copy();al[:4]=al[-4:]=0;al[:,:4]=al[:,-4:]=0;al[int(512*.965):,:int(512*.33)]*=0 if 'hair/' in src else 1
        o=np.zeros((*l.shape,4),np.uint8);o[...,0]=o[...,1]=o[...,2]=l*255;o[...,3]=al*255;Image.fromarray(o).resize((sz,sz),Image.LANCZOS).save(T+dst+'.webp',quality=92,method=6)
    for a,b in(('short01','short01'),('short02','short02'),('short03','short03'),('short04','short04'),('bob01','bob01'),('bob02','bob02'),('long01','long01'),('Braid01','braid01'),('ponytail01','ponytail01'),('afro01','afro')):g(f'hair/{a}/textures/{b}_diffuse.png','cap_'+a.lower())
    g('eyelashes/eyelashes02/textures/eyelashes02.png','ciglia_f',256,.2);g('eyelashes/eyelashes04/textures/eyelashes04.png','ciglia_m',256,.2)
    for k in range(1,13):g(f'eyebrows/eyebrow0{k:02d}/textures/eyebrow0{k:02d}.png',f'sopracciglia{k:02d}',256,.5)
    for k in('brown','blue','green','grey','brownlight','lightblue','deepblue','bluegreen','ice'):Image.open(D+f'proxies/eyes/Low-Poly/textures/{k}_eye.png').convert('RGB').save(T+f'occhio_{k}.webp',quality=92,method=6)
def pelo_tex():
    """trama dei peli: ogni punto ha una lunghezza a caso"""
    r=np.random.default_rng(3);n=256;a=np.zeros((n,n));yy,xx=np.mgrid[:n,:n]
    for _ in range(2600):
        x,y=r.integers(0,n,2);l=r.uniform(.35,1);R=r.uniform(1.1,2.1);X=np.arange(x-3,x+4)%n;Y=np.arange(y-3,y+4)%n;d=np.hypot(*np.meshgrid(np.arange(-3,4),np.arange(-3,4)))/R;a[np.ix_(Y,X)]=np.maximum(a[np.ix_(Y,X)],l*np.clip(1.15-d*.55,0,1))
    Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).convert('RGB').save('/home/claude/marea-arcana/assets/tex/pelo.webp',quality=95,method=6)
PERSONE='/home/claude/marea-arcana/assets/persone.json'
if __name__=='__main__':
    if 'tex' in sys.argv:texture();pelo_tex()
    C_=json.load(open(PERSONE));tot=0;[os.remove(RAW+x) for x in (os.listdir(RAW) if os.path.isdir(RAW) else [])]
    fai('medio','m',1.1,ciglio=1,barba_='piena')       # la testa media fissa pesi e movimenti comuni
    for k,d in C_.items():
        if 'testa' in d:t=dict(d['testa']);[t.__setitem__(a+'_',t.pop(a)) for a in('barba','testa','occhiali','orecchini') if a in t];h=d['peli'];tot+=salva(k,fai(k,lum=(int(h[:2],16)*.35+int(h[2:4],16)*.5+int(h[4:],16)*.15)/255,**t))
    F={}
    for k,a in COM.items():
        for n,v in a.items():
            if n not in('v2','q2'):F[k+'/'+n]=v.reshape(-1,3) if v.ndim==2 and v.shape[1]==3 else v
    print('teste',tot//1024,'KB  comune',salva('_comune',F)//1024,'KB',len(COM),'pezzi')
