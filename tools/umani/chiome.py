"""Capelli a ciocche: ogni ciocca nasce dal cuoio capelluto, segue il pettine, si appoggia alla testa e alle spalle e cade col suo peso.
Le ciocche si legano ai punti del viso di MakeHuman, cosi' la stessa pettinatura calza ogni testa (tools/teste.py la legge con proxy('hair/<nome>/<nome>.json')).
  python3 tools/umani/chiome.py [nome…]   scrive ~/fonti/chiome/<nome>.npz ;   python3 tools/umani/chiome.py tavola   scrive assets/tex/chioma.webp"""
import sys,os,math,numpy as np
_q=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[os.path.dirname(_q),_q]
OUT='/home/claude/fonti/chiome/';A=np.array;TILE=8
ORL=A([[0,1.768],[18,1.769],[36,1.764],[48,1.752],[57,1.735],[63,1.715],[68,1.692],[72,1.678],[78,1.676],[82,1.700],[87,1.709],[100,1.710],[108,1.700],[114,1.676],[122,1.650],[135,1.629],[155,1.612],[180,1.606]])      # dove finisce l'attaccatura: angolo attorno alla testa -> quota
ORLF=A([[0,1.766],[18,1.768],[36,1.766],[48,1.758],[57,1.747],[63,1.730],[68,1.702],[72,1.680],[78,1.674],[82,1.700],[87,1.708],[100,1.709],[108,1.699],[114,1.675],[122,1.650],[135,1.628],[155,1.611],[180,1.605]])
C0=A([0,1.695,-.012]);un=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9);ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
COPRE=('medi','caschetto2','lunghi','ondulati','ricci')
def schiaccia(G,quanto=.08):
    """sotto i capelli lunghi le orecchie stanno piatte contro la testa"""
    x=np.abs(G[:,0]);y=G[:,1];m=(y>1.712)&(y<1.728)&(G[:,2]>-.05)&(G[:,2]<.0)&(x<.10);x0=(np.percentile(x[m],90) if m.any() else .078)-.0015-.017*ss(1.672,1.622,y);k=ss(1.600,1.616,y)*ss(1.716,1.704,y)*ss(-.066,-.052,G[:,2])*ss(.018,.004,G[:,2])*(x<.13);X=np.where(x>x0,x0+(x-x0)*quanto,x);H=G.copy();H[:,0]=np.sign(G[:,0])*(x*(1-k)+X*k);return H      # il lobo segue la mandibola, se no spunta sotto i capelli
class Testa:
    def __init__(s,sesso,piatte=False):
        from scipy.spatial import cKDTree
        import teste as t
        s.t=t;s.V=t.somma(t.V0,t.macro(sesso,1.2,{'caucasian':1.0}));s.c=s.V[t.NK].mean(0);s.G=t.gioco(s.V,s.c);s.G=schiaccia(s.G) if piatte else s.G;s.orlo=ORLF if sesso=='f' else ORL;s.piatte=piatte;Q=t.BODY[:,1:5];T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]);T=T[(s.G[T][...,1]>1.24).all(1)&(np.abs(s.G[T][...,0])<.26).all(1)];s.T=T;N=t.normali(s.G,Q);r=np.random.default_rng(1);k=9;w=r.dirichlet((1,1,1),(len(T),k));P=np.einsum('nkj,njc->nkc',w,s.G[T]);NN=un(np.einsum('nkj,njc->nkc',w,N[T]));s.P=P.reshape(-1,3);s.N=NN.reshape(-1,3);s.k=cKDTree(s.P);s.NV=N
        # le orecchie non fanno da appoggio: i capelli ci passano sopra o dietro
        s.capo=s.P[:,1]>1.58
    def appoggio(s,P):
        """distanza dalla pelle (negativa: dentro) e direzione per uscirne"""
        d,i=s.k.query(P,k=6);v=P[:,None]-s.P[i];n=s.N[i];w=1/np.maximum(d,1e-4)**2;w/=w.sum(1,keepdims=True);return ((v*n).sum(2)*w).sum(1),un((n*w[...,None]).sum(1))
    def attaccatura(s,P):a=np.degrees(np.abs(np.arctan2(P[:,0],P[:,2]-C0[2])));return P[:,1]-np.interp(a,s.orlo[:,0],s.orlo[:,1])
    def radici(s,n,seme,bordo=.0):
        r=np.random.default_rng(seme);T=s.T[(s.attaccatura(s.G[s.T].mean(1))>-.012)&(s.G[s.T].mean(1)[:,1]>1.60)];a=np.linalg.norm(np.cross(s.G[T[:,1]]-s.G[T[:,0]],s.G[T[:,2]]-s.G[T[:,0]]),axis=1);i=r.choice(len(T),n*14,p=a/a.sum());w=r.dirichlet((1,1,1),len(i));P=np.einsum('nj,njc->nc',w,s.G[T[i]]);N=un(np.einsum('nj,njc->nc',w,s.NV[T[i]]));k=(s.attaccatura(P)>bordo)&~((np.abs(P[:,0])>.076)&(P[:,1]<1.705)&(P[:,2]>-.052)&(P[:,2]<.004));P,N=P[k],N[k]
        from scipy.spatial import cKDTree
        lo,hi=.001,.05
        for _ in range(14):          # la distanza minima che lascia proprio n radici
            m=(lo+hi)/2;ok=np.ones(len(P),bool);t=cKDTree(P)
            for a_ in range(len(P)):
                if ok[a_]:q=t.query_ball_point(P[a_],m);ok[q]=False;ok[a_]=True
            if ok.sum()>n:lo=m
            else:hi=m
        i=np.where(ok)[0];return P[i],N[i]
def sparge(P,N,n):
    """tiene n punti, piu' lontani che si puo' uno dall'altro"""
    from scipy.spatial import cKDTree
    lo,hi=.0003,.05
    for _ in range(14):
        m=(lo+hi)/2;ok=np.ones(len(P),bool);t=cKDTree(P)
        for a_ in range(len(P)):
            if ok[a_]:q=t.query_ball_point(P[a_],m);ok[q]=False;ok[a_]=True
        if ok.sum()>n:lo=m
        else:hi=m
    i=np.where(ok)[0];return P[i],N[i]
def cresci(T,P0,N0,L,campo,seme=1,M=44,alza=.55,stacco=.010,strato=None,inerzia=.62,peso=.0,onda=0.,passo=.09,spalle=.026,stringe=.35):
    """fa crescere le ciocche: campo(P,t,radice) -> verso del pettine nel punto dove si e' arrivati. L: lunghezze. -> punti (n,M+1,3)
    vicino alla testa la ciocca le scorre sopra, alla sua altezza (stacco); quando la testa finisce cade col suo peso"""
    r=np.random.default_rng(seme);n=len(P0);strato=r.random(n) if strato is None else strato;ds=L/M;P=P0+N0*.0012;f0=campo(P0,np.zeros(n),P0);D=un(N0*alza+un(f0)*(1-alza)+r.normal(0,.05,(n,3)));O=[P.copy()];f=np.stack([np.arctan2(P0[:,0],P0[:,2]-C0[2])*2.2+P0[:,1]*30,np.arctan2(P0[:,0],P0[:,2]-C0[2])*3.1+1.],1)+r.normal(0,.75,(n,2));g=A([0,-1.,0]);am=onda*r.uniform(.6,1.3,n)
    for k in range(M):
        t=np.full(n,(k+1)/M);d,nn=T.appoggio(P);l=L*t;h=.0022+stacco*(.25+.75*strato)*ss(0,.035,l)+np.where(P[:,1]<1.545,spalle*ss(1.55,1.50,P[:,1]),0);lib=ss(.006,.026,d-h)      # lib: quanto e' ormai staccata dalla testa
        F=un(campo(P,t,P0));F=F*(1-peso*lib)[:,None]+g*(peso*lib)[:,None];F[:,1]=np.where(lib>.25,np.minimum(F[:,1],.12),F[:,1]);den=np.minimum((F*nn).sum(1),0);F=un(F-nn*(den*(1-lib)*(d<h+.006))[:,None])
        F=F+nn*np.clip((h-d)*46,-stringe,1.7)[:,None]*np.where(d<h,1.,1-.75*lib)[:,None]
        D=un(D*inerzia+un(F)*(1-inerzia));P=P+D*ds[:,None];d,nn=T.appoggio(P);P=P+nn*np.maximum(h*.72-d,0)[:,None];O.append(P.copy())
    O=np.stack(O,1)
    if onda:           # le onde si aggiungono alla fine, crescendo verso le punte
        s=np.linspace(0,1,M+1)[None]*L[:,None];tg=un(np.gradient(O,axis=1));u=un(np.cross(tg,un(O-C0)));v=np.cross(tg,u);q=ss(0,.05,s)*am[:,None];O=O+u*(q*np.sin(s/passo*6.283+f[:,:1]))[...,None]+v*(q*.40*np.cos(s/passo*6.283+f[:,1:]))[...,None];sh=O.shape;W=O.reshape(-1,3);d,nn=T.appoggio(W);W=W+nn*np.maximum(.0028-d,0)[:,None];O=W.reshape(sh)
    return O
def taglia(O,L,l2):
    """accorcia ogni ciocca alla sua lunghezza"""
    n,M=O.shape[:2];k=np.clip(l2/L,.05,1)[:,None]*np.linspace(0,1,M)[None]*(M-1);i=np.minimum(k.astype(int),M-2);f=(k-i)[...,None];a=np.arange(n)[:,None];return O[a,i]*(1-f)+O[a,i+1]*f
def fino_a(O,L,y):
    """la lunghezza a cui la ciocca scende sotto la quota y"""
    s=(O[...,1]>y[:,None]);q=np.where(s.all(1),O.shape[1]-1,np.argmin(s,1));return L*np.maximum(q,3)/(O.shape[1]-1)
def _tonda(X):
    """la luce vede una chioma tonda, non tante striscie piatte"""
    c=np.zeros_like(X);c[...,1]=np.minimum(1.705,X[...,1]);c[...,2]=-.012;return un(X-c)
class Chioma:
    def __init__(s,nome,T):s.n=nome;s.T=T;s.P=[];s.U=[];s.F=[];s.C=[];s.K=[];s.TG=[];s.NN=[];s.R=[];s.o=0;s.nc=0
    def ciocche(s,O,larga,seg,seme=1,tipi=(0,1,2,3,4),punta=.55,verso=None,ao=1.,rad=.55,torci=.0,spesso=.022,tono=None,tonda=None,radice=None):
        """un nastro per ciocca. larga: larghezza (una o per ciocca); tipi: quali disegni della tavola"""
        r=np.random.default_rng(seme);n=len(O);k=np.linspace(0,O.shape[1]-1,seg+1).round().astype(int);O=O[:,k];tg=un(np.gradient(O,axis=1));sh=O.shape
        nn=un(O-C0) if verso is None else verso(O);d,q=s.T.appoggio(O.reshape(-1,3));q=q.reshape(sh);w=ss(.05,.01,d.reshape(sh[:2]))[...,None] if verso is None else 0.;nn=un(nn*(1-w)+q*w);lat=un(np.cross(nn,tg));a=(r.normal(0,1,(n,1))*.22+torci*r.uniform(-1,1,(n,1))*np.linspace(0,1,seg+1)[None])[...,None];lat=un(lat*np.cos(a)+np.cross(tg,lat)*np.sin(a));t=np.linspace(0,1,seg+1)[None];lw=(np.broadcast_to(np.asarray(larga,float),(n,))[:,None]*r.uniform(.8,1.2,(n,1))*(rad+(1-rad)*ss(0,.25,t))*(1-(1-punta)*ss(.55,1,t))/2)[...,None]
        ns=(_tonda if tonda is None else tonda)(O);s.TG.append(np.repeat(tg[:,:,None],2,2).reshape(-1,3));s.NN.append(np.stack([un(ns-lat*.30),un(ns+lat*.30)],2).reshape(-1,3));s.R.append(np.full((n*(seg+1)*2,4),-1.) if radice is None else np.repeat(np.c_[radice,np.zeros(n)][:,None],(seg+1)*2,1).reshape(-1,4));s.R[-1][:,3]=np.repeat(np.broadcast_to(np.linspace(0,1,seg+1)[None],(n,seg+1))[...,None],2,2).reshape(-1)
        P=np.stack([O-lat*lw,O+lat*lw],2).reshape(-1,3);ti=r.choice(tipi,n);fl=r.random(n)<.5;u0=(ti%TILE+.03)/TILE;u1=(ti%TILE+.97)/TILE;u0,u1=np.where(fl,u1,u0),np.where(fl,u0,u1);v=(ti//TILE)[:,None]*.5+.004+.492*np.broadcast_to(t,(n,seg+1));U=np.stack([np.stack([np.broadcast_to(u0[:,None],v.shape),v],-1),np.stack([np.broadcast_to(u1[:,None],v.shape),v],-1)],2).reshape(-1,2)
        id_=r.random(n) if tono is None else tono;dd=np.clip(d.reshape(sh[:2])/spesso,0,1);om=(.52+.48*dd)*ao;C=np.stack([om,np.broadcast_to(t,om.shape),np.broadcast_to(id_[:,None],om.shape),np.ones_like(om)],-1);C=np.repeat(C[:,:,None],2,2).reshape(-1,4);b=(np.arange(n)[:,None]*(seg+1)*2+np.arange(seg)[None]*2).reshape(-1)+s.o;s.F.append(np.stack([b,b+1,b+3,b+2],1));s.K.append(np.stack([np.repeat(np.arange(n),seg)+s.nc,np.tile(np.arange(seg),n)],1));s.nc+=n;s.P.append(P);s.U.append(U);s.C.append(C);s.o+=len(P);return s
    def ribelli(s,O,quanti,seme=1,larga=.0075,seg=8,esce=.0035,sviene=.006,tipi=(5,6)):
        """i capelli che scappano: poche ciocche sottili che non seguono le altre"""
        r=np.random.default_rng(seme+77);i=r.choice(len(O),min(quanti,len(O)),False);Q=O[i].copy();t=np.linspace(0,1,O.shape[1])[None];a=r.uniform(0,6.28,(len(i),3,1));f=r.uniform(3,7,(len(i),3,1));o=np.stack([np.sin(a[:,q]+f[:,q]*t) for q in range(3)],-1)-np.sin(a.transpose(0,2,1));Q=Q+o*(sviene*t**1.2)[...,None]+un(Q-C0)*(esce*ss(0,.25,t))[...,None];sh=Q.shape;W=Q.reshape(-1,3);d,nn=s.T.appoggio(W);W=W+nn*np.maximum(.003-d,0)[:,None];return s.ciocche(W.reshape(sh),larga,seg,seme+78,tipi,.4,torci=.6)
    def attacco(s,campo,seme=1,n=420,lungo=(.012,.028),giu=False):
        """i capelli corti sull'orlo della fronte e delle tempie: sempre piu' radi andando verso la pelle, l'attaccatura non e' una riga"""
        T=s.T;P,N=T.radici(2600,seme+40,-.0105);at=T.attaccatura(P);r=np.random.default_rng(seme+41);k=np.where((at<.007)&(r.random(len(P))<np.where(at<0,np.exp(at/.0038),1.)))[0];k=r.permutation(k)[:n];P,N=P[k],N[k];L=r.uniform(*lungo,len(P))*np.where(at[k]<-.003,.62,1.);O=cresci(T,P,N,L,campo,seme+42,10,.16,.0014,None,.5);return s.ciocche(O,.0052,2,seme+43,(15,15,14),.6,ao=.9,rad=.8)
    def ciuffi(s,seme=1,n=30,fine=(1.60,1.66)):
        """le ciocche che sfuggono alla pettinatura e scendono davanti alle orecchie"""
        T=s.T;P,N=T.radici(900,seme+60);a=np.abs(np.degrees(np.arctan2(P[:,0],P[:,2]-C0[2])));k=np.where((a>50)&(a<76)&(T.attaccatura(P)<.030))[0];r=np.random.default_rng(seme+61);k=r.permutation(k)[:n];P,N=P[k],N[k];L=np.full(len(P),.16);f=lambda Q,t,R:np.stack([np.sign(R[:,0])*(.16*ss(1.70,1.74,Q[:,1])-.05),-1.+.25*ss(.35,0,t),.34*ss(.30,0,t)-.10],1);O=cresci(T,P,N,L,f,seme+62,30,.40,.0065,None,.72,.9,.0030,.075);O=taglia(O,L,fino_a(O,L,r.uniform(*fine,len(P))));return s.ciocche(O,.0070,8,seme+63,(4,5,5,6),.35,torci=.5)
    def calotta(s,alto=.0022,fin=.019,tipo=7,ao=.40):
        """il velo di capelli corti sotto le ciocche: niente pelle lucida tra l'una e l'altra"""
        T=s.T;t=T.t;Q=t.TESTA;q=Q[(T.attaccatura(T.G[Q].mean(1))>-.010)&(T.G[Q].mean(1)[:,1]>1.60)&~((np.abs(T.G[Q].mean(1)[:,0])>.077)&(T.G[Q].mean(1)[:,1]<1.702)&(T.G[Q].mean(1)[:,2]>-.050)&(T.G[Q].mean(1)[:,2]<.004))];v,i=np.unique(q,return_inverse=True);at=T.attaccatura(T.G[v]);P=T.G[v]+T.NV[v]*(.0022+(alto-.0022)*ss(.002,.045,at))[:,None];a=ss(-.0075,fin,at)**1.15;an=np.arctan2(P[:,0],P[:,2]+.012);U=np.stack([(tipo%TILE+.06+.88*(np.abs((an*2.4)%2-1)))/TILE,(tipo//TILE)*.5+.004+.492*np.abs((np.clip((P[:,1]-1.59)/.22,0,1)*(1 if tipo==7 else 2.6)+1)%2-1)],1);C=np.stack([np.full(len(v),ao),np.full(len(v),.15),np.full(len(v),.5),a],1);s.F.append(i.reshape(-1,4)+s.o);s.K.append(np.full((len(q),2),-1));g_=un(np.cross(T.NV[v],np.cross(A([0,-1.,-.25]),T.NV[v]))+A([0,-1e-4,0]));s.TG.append(g_);s.NN.append(un(T.NV[v]+_tonda(P)));s.R.append(np.full((len(v),4),-1.));s.P.append(P);s.U.append(U);s.C.append(C);s.o+=len(P);return s
    def radi(s,tr,B):
        R=np.concatenate(s.R)
        if (R[:,0]<0).all() and (R[:,1]<0).all():return {}
        T=s.T;from scipy.spatial import cKDTree
        k=cKDTree(T.G[T.T].mean(1));_,i=k.query(R[:,:3],k=12);best=np.full(len(R),1e9);qt=np.zeros((len(R),3),int);qw=np.zeros((len(R),3))
        for j in range(12):
            t=T.T[i[:,j]];a,b,c=[T.G[t[:,q]] for q in range(3)];v0,v1,v2=b-a,c-a,R[:,:3]-a;d00,d01,d11,d20,d21=[(x*y).sum(1) for x,y in((v0,v0),(v0,v1),(v1,v1),(v2,v0),(v2,v1))];q=np.maximum(d00*d11-d01*d01,1e-14);v=np.clip((d11*d20-d01*d21)/q,0,1);w=np.clip((d00*d21-d01*d20)/q,0,1);z=np.maximum(v+w,1);v,w=v/z,w/z;W=np.stack([1-v-w,v,w],1);e=np.linalg.norm(np.einsum('nj,njc->nc',W,T.G[t])-R[:,:3],axis=1);m=e<best;best[m]=e[m];qt[m]=t[m];qw[m]=W[m]
        return dict(rt=qt.astype(np.int32),rw=qw)
    def salva(s):
        P,U,F,C=[np.concatenate(x) for x in(s.P,s.U,s.F,s.C)];T=s.T;t=T.t;from scipy.spatial import cKDTree
        ce=T.G[T.T].mean(1);k=cKDTree(ce);_,i=k.query(P);tr=T.T[i];a,b,c=[T.G[tr[:,j]] for j in range(3)];v0,v1,v2=b-a,c-a,P-a;d00,d01,d11,d20,d21=[(x*y).sum(1) for x,y in((v0,v0),(v0,v1),(v1,v1),(v2,v0),(v2,v1))];q=np.maximum(d00*d11-d01*d01,1e-12);v=np.clip((d11*d20-d01*d21)/q,0,1);w=np.clip((d00*d21-d01*d20)/q,0,1);z=np.maximum(v+w,1);v,w=v/z,w/z;B=np.stack([1-v-w,v,w],1);X=np.einsum('nj,njc->nc',B,T.V[tr]);Y=t.gioco(X,T.c);e=1e-2;J=np.stack([(t.gioco(X+np.eye(3)[j]*e,T.c)-Y)/e for j in range(3)],2);O=np.linalg.solve(J,(P-Y)[...,None])[...,0]
        os.makedirs(OUT,exist_ok=True);np.savez_compressed(OUT+s.n+'.npz',r=tr.astype(np.int32),w=B,o=O,uv=np.c_[U[:,0],1-U[:,1]],f=np.c_[F,F].astype(np.int32),c=C.astype(np.float32),k=np.concatenate(s.K).astype(np.int32),tg=np.concatenate(s.TG).astype(np.float32),nn=np.concatenate(s.NN).astype(np.float32),rr=np.concatenate(s.R).astype(np.float32),**s.radi(tr,B));print(s.n,'punti',len(P),'triangoli',len(F)*2,flush=True)
# ---------------------------------------------------------------- pettinature
def _az(P):return np.degrees(np.arctan2(P[:,0],P[:,2]-C0[2]))
def _sorte(R,s):
    """un vento diverso per ogni radice, sempre lo stesso"""
    q=np.sin(R@A([[127.1,269.5,419.2],[311.7,183.3,371.9],[74.7,246.1,124.6]])*97.)*43758.5453;return (q-np.floor(q)-.5)*3.2*s
def _riga(x0,avanti=0.,indietro=.10,alto_=(1.742,1.792),davanti=66,viso=.074):
    """dalla riga verso i lati, poi giu' lungo la testa; dietro la corona tutto giu'. Sulle spalle passa davanti o dietro"""
    def f(P,t,R):
        s=np.where(R[:,0]>x0,1.,-1.);ar=np.abs(_az(R));a=np.abs(_az(P));alto=ss(*alto_,P[:,1]);die=ss(95,150,ar);dav=ss(80,35,a);lat=np.maximum(alto*(1-.75*die),ss(viso,viso-.024,np.abs(P[:,0]))*ss(62,40,a)*ss(1.66,1.70,P[:,1]));b=ss(1.640,1.575,P[:,1]);z=np.where(ar<davanti,.46,-.62);dx=np.clip((s*.074-P[:,0])*16,-.6,.6)*b
        return np.stack([s*(lat+.03)*(1-b)+dx,-1.02+.92*np.maximum(alto,lat*.55),avanti*alto*dav-(indietro*(1-alto)*(1-die)+(.95*alto+.05)*die)*(1-b)+z*b],1)
    return f
def corti(T,nome='corti',seme=3,x0=.030,cima=.058,lati=.021,onda=.0,vol=.011,n=1500):
    P,N=T.radici(n,seme);r=np.random.default_rng(seme);alto=ss(1.715,1.765,P[:,1]);fr=ss(60,20,np.abs(_az(P)))*alto;L=(lati+(cima-lati)*alto+fr*.010)*r.uniform(.78,1.15,len(P))
    def f(Q,t,R):s=np.where(R[:,0]>x0,1.,-1.);a=np.abs(_az(R));die=ss(100,150,a);al=ss(1.735,1.785,Q[:,1]);return np.stack([s*al*(.75-.5*die),-1.+.88*al,.62*al*(1-die)-.35*(1-al)*(1-die)-.75*al*die],1)+_sorte(R,.16)
    O=cresci(T,P,N,L,f,seme,26,.42,vol,None,.55,.35,onda,.055);return Chioma(nome,T).calotta().ciocche(O,.0086+.0030*alto,4,seme,(1,2,3,4,5),.45,spesso=.012).ribelli(O,130,seme,.006,4,.002,.003).attacco(f,seme)
def mossi(T):
    seme=5;P,N=T.radici(1350,seme);r=np.random.default_rng(seme);alto=ss(1.70,1.755,P[:,1]);fr=ss(70,15,np.abs(_az(P)))*alto;L=(.036+.044*alto+.012*fr)*r.uniform(.75,1.2,len(P))
    def f(Q,t,R):s=np.where(R[:,0]>-.018,1.,-1.);a=np.abs(_az(R));die=ss(95,145,a);al=ss(1.730,1.785,Q[:,1]);return np.stack([s*al*(.70-.4*die),-1.+.85*al,.70*al*(1-die)-.30*(1-al)*(1-die)-.70*al*die],1)+_sorte(R,.30)*(1-.5*t[:,None])
    O=cresci(T,P,N,L,f,seme,30,.42,.0155,None,.62,.55,.0032,.050);return Chioma('mossi',T).calotta().ciocche(O,.0104,5,seme,(1,2,3,4,5,8),.42,torci=.45,spesso=.016).ribelli(O,170,seme,.0065,5,.004,.007).attacco(f,seme)
def tirati(T):
    seme=7;P,N=T.radici(950,seme);r=np.random.default_rng(seme);alto=ss(1.71,1.765,P[:,1]);L=(.045+.070*alto)*r.uniform(.85,1.1,len(P))
    def f(Q,t,R):a=np.abs(_az(Q));al=ss(1.70,1.77,Q[:,1]);return np.stack([np.sign(R[:,0])*.06,-.95+.90*al*ss(150,100,a),-1.+.75*ss(125,175,a)],1)
    O=cresci(T,P,N,L,f,seme,30,.30,.011,None,.55,.25,.0010,.08);return Chioma('tirati',T).calotta().ciocche(O,.0125,6,seme,(0,1,2,3),.60,spesso=.013).ribelli(O,110,seme,.006,5,.002,.004).attacco(f,seme)
def medi(T):
    seme=9;P,N=T.radici(760,seme);r=np.random.default_rng(seme);L=np.full(len(P),.30);f=_riga(.020,-.12,.42,davanti=0);O=cresci(T,P,N,L,f,seme,56,.32,.0125,None,.66,.90,.0036,.095);a=np.abs(_az(P));y=np.interp(a,[0,40,75,110,180],[1.655,1.640,1.612,1.590,1.572])+r.normal(0,.009,len(P));O=taglia(O,L,np.minimum(fino_a(O,L,y),.27));return Chioma('medi',T).calotta().ciocche(O,.0165,9,seme,(0,1,2,3,4,8),.55,torci=.3).ribelli(O,150,seme,.0075,8,.003,.007).attacco(f,seme)
def caschetto(T):
    seme=11;P,N=T.radici(820,seme);r=np.random.default_rng(seme);az=_az(P);lim=lambda R:(np.abs(_az(R))<42+_sorte(R,9.)[:,0])&(R[:,2]>.024);fr=lim(P);L=np.where(fr,.13,.26);base=_riga(.0,.0,.03)
    def f(Q,t,R):F=base(Q,t,R);return np.where(lim(R)[:,None],np.stack([R[:,0]*1.6,np.full(len(R),-1.),.75*ss(1.745,1.785,Q[:,1])+.04],1),F)
    O=cresci(T,P,N,L,f,seme,56,.30,.0115,None,.62,.95,.0006,.12);y=np.where(fr,1.7185+np.abs(P[:,0])*.05+r.normal(0,.0022,len(P)),1.622+r.normal(0,.0035,len(P)));O=taglia(O,L,fino_a(O,L,y));P2,N2=T.radici(2400,seme+9,-.004);a2=np.abs(_az(P2));k=np.where((a2>36)&(a2<82)&(T.attaccatura(P2)<.034))[0][:230];P2,N2=P2[k],N2[k];L2=np.full(len(P2),.22);O2=cresci(T,P2,N2,L2,_riga(0.,.0,.0,viso=.070),seme+10,48,.16,.0060,None,.60,.95,.0004,.12);O2=taglia(O2,L2,fino_a(O2,L2,1.624+r.normal(0,.004,len(P2))));return Chioma('caschetto2',T).calotta().ciocche(O2,.0125,8,seme+11,(0,1,2,3),.85).ciocche(O,.0165,9,seme,(0,1,2,3),.85).ribelli(O,120,seme,.0065,8,.002,.003).attacco(f,seme)
def lunghi(T,nome='lunghi',seme=13,x0=.0,onda=.0030,fine=1.36,n=580,larga=.0215,passo=.13,tipi=(0,1,2,3,4),seg=15):
    P,N=T.radici(n,seme);r=np.random.default_rng(seme);L=np.full(len(P),.56);f=_riga(x0,.0,.20);O=cresci(T,P,N,L,f,seme,84,.30,.0150,None,.68,.95,onda,passo);a=np.abs(_az(P));y=np.interp(a,[0,45,90,180],[fine+.05,fine+.02,fine,fine-.03])+r.normal(0,.020,len(P));O=taglia(O,L,np.minimum(fino_a(O,L,y),.53));return Chioma(nome,T).calotta().ciocche(O,larga,seg,seme,tipi,.45,torci=.30).ribelli(O,140,seme,.009,seg,.003,.008).attacco(f,seme)
def ondulati(T):return lunghi(T,'ondulati',17,.022,.0085,1.42,540,.0205,.105,(0,1,2,8,8,3),18)
def ricci(T):
    """capelli crespi: un guscio di riccioli minuti, riccioli sopra a scaglie e l'orlo che si sfrangia contro luce"""
    seme=19;r=np.random.default_rng(seme);C=Chioma('ricci',T).calotta().calotta(.020,.030,11,.55).calotta(.033,.040,11,.80);P,N=T.radici(1150,seme);at=T.attaccatura(P);vol=.006+.040*ss(.0,.050,at);h=vol*r.uniform(.35,1.05,len(P))**.6;c=P+N*h[:,None];o=un(c-A([0,1.700,-.010]));u=un(np.cross(o,r.normal(0,1,(len(P),3))));w=np.cross(o,u);tl=un(o*r.uniform(-.55,.55,(len(P),1))+w);l=r.uniform(.022,.034,len(P))*(.55+.45*ss(.0,.03,at))
    t=np.linspace(-.5,.5,5)[None,:,None];O=c[:,None]+tl[:,None]*l[:,None,None]*t-o[:,None]*(t**2*l[:,None,None]*.55);C.ciocche(O,r.uniform(.022,.032,len(P))*(.55+.45*ss(.0,.03,at)),2,seme,(11,11,12),1.,verso=lambda X:un(X-A([0,1.700,-.010])),rad=1.,torci=.0,spesso=.045)
    k=r.permutation(len(P))[:420];o=o[k];c=P[k]+N[k]*(vol[k]*.62)[:,None];O=c[:,None]+un(o+r.normal(0,.30,o.shape))[:,None]*(np.linspace(0,1,4)[None,:,None]*(.010+.022*ss(0,.03,at[k])[:,None,None]));q=un(np.cross(o,r.normal(0,1,o.shape)));return C.ciocche(O,r.uniform(.018,.028,len(k)),2,seme+1,(12,12,12),1.,verso=lambda X:np.repeat(q[:,None],X.shape[1],1),rad=1.,spesso=.045)
def _verso(T,K,seme,n,vol=.0135,peso=0.,larga=.0165,nome='x',basso=0.):
    """tutti i capelli tirati verso un punto dietro la testa"""
    P,N=T.radici(n,seme);D=np.linalg.norm(K-P,axis=1);L=D*1.32+.02
    def f(Q,t,R):v=K-Q;d=np.linalg.norm(v,axis=1,keepdims=True);g=np.stack([np.sign(R[:,0])*.25,np.full(len(R),basso),np.full(len(R),-.55)],1)*ss(.10,.17,d[:,0])[:,None];return un(v)+g
    O=cresci(T,P,N,L,f,seme,40,.22,vol,None,.55,peso,.0004,.1);d=np.linalg.norm(O-K,axis=2);j=np.argmin(d,1);O=taglia(O,L,L*np.maximum(j,4)/(O.shape[1]-1));k=ss(.55,1,np.linspace(0,1,O.shape[1]))[None,:,None];O=O*(1-k)+(K+(O-K)*.22)*k;return Chioma(nome,T).calotta().ciocche(O,larga,8,seme,(0,1,2),.60,spesso=.012).ribelli(O,150,seme,.006,7,.0025,.005).attacco(f,seme).ciuffi(seme)
def coda(T):
    K=A([0,1.728,-.126]);C=_verso(T,K,21,560,nome='coda');r=np.random.default_rng(5);n=130;a=r.uniform(0,6.28,n);q=np.sqrt(r.random(n))*.013;P=K+np.stack([q*np.cos(a),q*np.sin(a),np.full(n,-.004)],1);N=un(np.stack([np.cos(a)*.35,np.sin(a)*.35+.35,np.full(n,-1.)],1));L=r.uniform(.26,.36,n)
    O=cresci(T,P,N,L,lambda Q,t,R:np.stack([np.cos(a)*.10,-.2-1.6*t,-.55*(1-t)],1),6,48,.9,.02,None,.80,.9,.006,.12,stringe=.05);return C.ciocche(O,.020,12,8,(0,1,2,3),.35,verso=lambda X:un(X-(A([0,0,-.120])+X*A([0,1,0]))+1e-5),torci=.5)
def _anello(C,K,ax,R,r0,seme,n=26):
    """un giro di ciocche strette attorno a un punto: il laccio dei capelli"""
    r=np.random.default_rng(seme);u=un(np.cross(ax,[0,1.,.01]));v=np.cross(ax,u);O=[]
    for i in range(n):a0=r.uniform(0,6.28);t=np.linspace(0,1,22);a=a0+t*r.uniform(1.5,3.2);f=r.uniform(0,6.28);O.append(K+R*(u*np.cos(a)[:,None]+v*np.sin(a)[:,None])+ax*(r0*math.sin(f))+(u*np.cos(a)[:,None]+v*np.sin(a)[:,None])*r0*math.cos(f))
    return A(O)
def crocchia(T,nome='crocchia',K=(0,1.744,-.118),seme=23):
    K=A(K,float);C=_verso(T,K,seme,560,nome=nome);r=np.random.default_rng(3);ce=K+un(K-C0)*.022;ax=un(K-C0);u=un(np.cross(ax,[1.,0,.01]));v=np.cross(ax,u);O=[]
    for i in range(150):      # la crocchia: ciocche avvolte in tondo, strato su strato
        q=r.uniform(-1,1);R=.041*math.sqrt(max(.06,1-q*q*.92));t=np.linspace(0,1,24);a=r.uniform(0,6.28)+t*r.uniform(2.0,3.6);h=q*.028+.007*np.sin(a*1.5+i);rr=R*(1+.05*np.sin(a*3+i));O.append(ce+u*(rr*np.cos(a))[:,None]+v*(rr*np.sin(a))[:,None]+ax*h[:,None])
    return C.ciocche(A(O),.0135,8,4,(0,1,2),.7,verso=lambda X:un(X-ce),rad=.8,tonda=lambda X:un(X-ce),spesso=.05)
def _treccia(C,cen,r0,passo,seme,ax,n=15,seg=34,larga=.0074):
    """tre capi intrecciati lungo un cammino; ogni capo e' un fascio di ciocche"""
    r=np.random.default_rng(seme);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(cen,axis=0),axis=1))];M=90;q=np.linspace(0,s[-1],M);P=np.stack([np.interp(q,s,cen[:,k]) for k in range(3)],1);tg=un(np.gradient(P,axis=0));la=un(np.cross(tg,ax));pr=np.cross(la,tg);w=2*math.pi*q/passo;so=1-.45*ss(.55,1,q/q[-1])
    for i in range(3):
        f=w+2*math.pi*i/3;K=P+la*(r0*1.05*np.sin(f)*so)[:,None]+pr*(r0*.62*np.sin(2*f)*so)[:,None];O=[]
        for j in range(n):a=2*math.pi*j/n+r.normal(0,.15);t2=un(np.gradient(K,axis=0));l2=un(np.cross(t2,ax));p2=np.cross(l2,t2);b=a+q/passo*1.4;O.append(K+l2*(r0*.60*np.cos(b)*so)[:,None]+p2*(r0*.55*np.sin(b)*so)[:,None])
        KK=K;C.ciocche(A(O),larga,seg,seme+i,(0,1,2),.9,verso=lambda X,KK=KK,M=M:un(X-KK[np.linspace(0,M-1,X.shape[1]).round().astype(int)][None]),tonda=lambda X,KK=KK,M=M:un(un(X-KK[np.linspace(0,M-1,X.shape[1]).round().astype(int)][None])+.35*pr[np.linspace(0,M-1,X.shape[1]).round().astype(int)][None]),rad=1.,spesso=.02)
    # il ciuffo in fondo
    b=P[-1];t=tg[-1];O=[]
    for j in range(26):a=r.uniform(0,6.28);u=np.linspace(0,1,14)[:,None];O.append(b+t*u*r.uniform(.045,.075)+(la[-1]*math.cos(a)+pr[-1]*math.sin(a))*(.004+.012*np.sin(u*2.4)))
    return C.ciocche(A(O),.010,5,seme+7,(3,4,5),.35)
def _cade(T,K,verso,L,off,lato=0.,M=60):
    P=A(K,float)[None].repeat(1,0);D=un(A(verso,float))[None];O=[P[0].copy()]
    for k in range(M):
        d,nn=T.appoggio(P);h=off+(.030*float(ss(1.56,1.50,P[0,1])) if P[0,1]<1.56 else 0);F=A([[lato*(1 if P[0,1]>1.50 else .2),-1.,0]]);F=un(F+nn*np.clip((h-d)*30,-.4,1.5)[:,None]*(d<h+.03)[:,None]);D=un(D*.72+F*.28);P=P+D*L/M;d,nn=T.appoggio(P);P=P+nn*np.maximum(h*.8-d,0)[:,None];O.append(P[0].copy())
    return A(O)
def treccia(T):
    K=A([0,1.640,-.098]);C=_verso(T,K,27,560,nome='treccia',basso=-.1);return _treccia(C,_cade(T,K,(0,-.5,-1),.36,.020),.0150,.062,5,A([0,.15,-1.]))
def trecce(T):
    seme=29;P,N=T.radici(560,seme);sx=np.sign(P[:,0]+1e-6);K=np.stack([sx*.078,np.full(len(P),1.638),np.full(len(P),-.040)],1);D=np.linalg.norm(K-P,axis=1);L=D*1.4+.02
    def f(Q,t,R):v=K-Q;d=np.linalg.norm(v,axis=1);return un(v)+np.stack([sx*.75,np.full(len(R),.1),np.full(len(R),-.20)],1)*ss(.07,.14,d)[:,None]
    O=cresci(T,P,N,L,f,seme,40,.22,.010,None,.55,0,.0004,.1);d=np.linalg.norm(O-K[:,None],axis=2);j=np.argmin(d,1);O=taglia(O,L,L*np.maximum(j,4)/(O.shape[1]-1));k=ss(.55,1,np.linspace(0,1,O.shape[1]))[None,:,None];O=O*(1-k)+(K[:,None]+(O-K[:,None])*.22)*k;C=Chioma('trecce',T).calotta().ciocche(O,.0165,8,seme,(0,1,2),.60,spesso=.012).ribelli(O,110,seme,.006,7,.0015,.003)
    for s in(-1,1):C=_treccia(C,_cade(T,A([s*.079,1.632,-.034]),(s*.5,-1,.35),.33,.018,s*.10),.0125,.052,6+s,A([s*.35,.1,1.]),11,24,.0078)
    return C
# ---------------------------------------------------------------- barbe: stesse ciocche, ma la radice segue la bocca
def _mask(T,cosa):
    """dove cresce: guance e mento (B), baffi (M), basette fino ai capelli (S)"""
    t=T.t;G=T.G;B=t.BARBA.copy();x=np.abs(G[:,0]);no=np.ones(len(G),bool);no[np.unique(t.TESTA)]=False;S_=ss(.060,.068,x)*ss(.040,.030,G[:,2])*ss(.002,.007,G[:,2])*ss(1.632,1.645,G[:,1])*ss(1.692,1.680,G[:,1]);S_[no]=0;B=np.maximum(B*ss(1.538,1.552,G[:,1]+.35*(G[:,2]-.02)),0);m=np.zeros(len(G))
    # l'interno della bocca non ha barba: si toglie cio' che ha davanti altra pelle
    if not hasattr(T,'dentro'):
        from scipy.spatial import cKDTree
        v=np.unique(t.TESTA);k=cKDTree(G[v][:,:2]);T.dentro=np.zeros(len(G),bool)
        for a_,q in zip(v,k.query_ball_point(G[v][:,:2],.0045)):T.dentro[a_]=abs(G[a_,0])<.040 and 1.585<G[a_,1]<1.650 and G[v[q],2].max()-G[a_,2]>.0045
        fu=un(G-A([0,1.602,.020]));T.dentro|=((T.NV*fu).sum(1)<.12)&(np.abs(G[:,0])<.045)&(G[:,1]>1.565)&(G[:,1]<1.650)&(G[:,2]>.030)
        for _ in range(2):f=t.TESTA[T.dentro[t.TESTA].any(1)];z=np.unique(f);T.dentro[z[(np.abs(G[z,0])<.030)&(G[z,1]>1.600)&(G[z,1]<1.632)&(t.LABBRA[z]>.02)]]=True
    if 'B' in cosa:m=np.maximum(m,B)
    if 'P' in cosa:m=np.maximum(m,B*ss(.036,.022,x))
    if 'M' in cosa:m=np.maximum(m,t.BAFFI*(ss(1.617,1.626,G[:,1]) if cosa=='M' else 1.))
    if 'S' in cosa:m=np.maximum(m,S_)
    m[T.dentro|(x<.0275)&(G[:,1]>1.6080)&(G[:,1]<1.6265)]=0;return m
def _nascono(T,m,n,seme):
    r=np.random.default_rng(seme);f=T.T[(m[T.T]>.05).any(1)];a=np.linalg.norm(np.cross(T.G[f[:,1]]-T.G[f[:,0]],T.G[f[:,2]]-T.G[f[:,0]]),axis=1)*m[f].mean(1);i=r.choice(len(f),n*10,p=a/a.sum());w=r.dirichlet((1,1,1),len(i));P=np.einsum('nj,njc->nc',w,T.G[f[i]]);N=un(np.einsum('nj,njc->nc',w,T.NV[f[i]]));k=np.einsum('nj,nj->n',w,m[f[i]])>r.uniform(.12,.55,len(i))
    from scipy.spatial import cKDTree
    q=np.where(np.abs(T.P[:,0])<.07)[0];q=q[T.P[q,2]>.02];kd=cKDTree(T.P[q][:,:2]);v=(np.abs(P[:,0])<.036)&(P[:,1]>1.572)&(P[:,1]<1.640)      # vicino alla bocca: niente radici che abbiano altra pelle davanti
    for z,l in zip(np.where(v)[0],kd.query_ball_point(P[v][:,:2],.008)):k[z]&=not l or T.P[q[l],2].max()-P[z,2]<.0060
    return sparge(P[k],N[k],n)
def _viso(X):c=np.zeros_like(X);c[...,1]=np.minimum(1.612,X[...,1]+.03);c[...,2]=.030;return un(X-c)
def _giu(P,t,R):x=np.abs(R[:,0]);g=ss(.018,.058,x);return np.stack([np.sign(R[:,0])*.10*g-R[:,0]*1.6*ss(1.575,1.545,P[:,1]),np.full(len(R),-1.),.34*(1-g)*(1-t)-.06*g],1)
def _baffo(su=0.):
    def f(P,t,R):x=np.abs(R[:,0]);s=np.sign(R[:,0]+1e-6);k=ss(.002,.015,x);return np.stack([s*(.22+.90*k),-(1.05-.62*k)+su*1.9*ss(.35,.95,t)*k,-.10*k+.10],1)
    return f
def _velo_viso(C,m,forza,alto,ao=.55,fitto=1.):
    """i peli corti a filo di pelle: da soli fanno la barba di due giorni, sotto le altre riempiono"""
    T=C.T;t=T.t;q=t.TESTA[(m[t.TESTA]>.03).any(1)&~T.dentro[t.TESTA].any(1)];v,i=np.unique(q,return_inverse=True);P=T.G[v]+T.NV[v]*alto;an=np.arctan2(P[:,0],P[:,2]-.02);U=np.stack([(7+.06+.88*np.abs((an*1.9*fitto+.31)%2-1))/TILE,.004+.492*np.abs(((P[:,1]-1.50)/.150*fitto)%2-1)],1);g_=un(np.stack([np.zeros(len(v)),-np.ones(len(v)),.2*np.ones(len(v))],1));C.F.append(i.reshape(-1,4)+C.o);C.K.append(np.full((len(q),2),-1));C.TG.append(g_);C.NN.append(T.NV[v]);C.R.append(np.c_[T.G[v],np.zeros(len(v))]);C.P.append(P);C.U.append(U);C.C.append(np.stack([np.full(len(v),ao),np.full(len(v),.5),np.full(len(v),.5),np.clip(m[v]*1.25,0,1)*forza],1));C.o+=len(P);return C
def _arco(tipo):
    """baffi: i peli scendono dal naso e si raccolgono lungo un arco che finisce a punta"""
    y={'baffi':lambda x:1.6355-.16*x-8.*x*x,'baffoni':lambda x:1.6335-.0085*np.sin(np.pi*np.minimum(x/.042,1))+np.maximum(x-.038,0)*1.05,'lunghi':lambda x:1.6355-.10*x-13.*x*x}[tipo]
    def f(P,t,R):x=np.abs(P[:,0]);s=np.sign(R[:,0]+1e-6);k=ss(.001,.014,np.abs(R[:,0])+t*.010);return np.stack([s*(.12+1.*k),-(1-k)+np.clip((y(x+.008)-P[:,1])*85,-1.4,1.4)*k,.12-.12*k],1)
    return f
def barba(T,tipo):
    seme=dict(ispida=31,corta=33,pizzetto=35,piena=37,lunga=39,baffi=41,baffoni=43)[tipo];r=np.random.default_rng(seme);C=Chioma('barba_'+tipo,T);x_=lambda P:np.abs(P[:,0]);men=lambda P:np.exp(-(x_(P)/.030)**2)*ss(1.622,1.598,P[:,1])
    def getta(cosa,n,L,campo,larga,seg,tipi,M,alza,stacco,peso=.3,onda=0.,passo=.05,sp=.010,torci=.3,k=0,punta=.55):
        P,N=_nascono(T,_mask(T,cosa),n,seme+k);l=np.maximum(L(P)*r.uniform(.75,1.15,len(P)),.004);O=cresci(T,P,N,l,campo,seme+k+1,M,alza,stacco,None,.60,peso,onda,passo,.030,.10);C.ciocche(O,larga,seg,seme+k+2,tipi,punta,torci=torci,spesso=sp,tonda=_viso,radice=P,rad=.8);return O
    m0=_mask(T,'BSM')
    if tipo=='ispida':_velo_viso(C,m0,.56,.0004,.75,3.3);_velo_viso(C,m0,.45,.0012,.95,2.9);getta('BSM',520,lambda P:np.full(len(P),.0048),_giu,.0040,2,(15,),6,.55,.0014,sp=.002)
    elif tipo=='corta':_velo_viso(C,m0,.95,.0008);getta('BS',1050,lambda P:.0115+.010*men(P),_giu,.0082,3,(13,13,14),10,.40,.0042,sp=.006);getta('M',170,lambda P:.0070+.006*ss(.004,.024,x_(P)),_baffo(),.0058,3,(13,14),10,.25,.003,sp=.004,k=5,punta=.4)
    elif tipo=='pizzetto':_velo_viso(C,np.maximum(_mask(T,'PM'),m0*.42),.95,.0008);getta('P',400,lambda P:.016+.022*men(P),_giu,.0074,4,(13,13,14),14,.38,.007,sp=.009,punta=.4);getta('M',190,lambda P:.0080+.013*ss(.004,.024,x_(P)),_arco('baffi'),.0056,5,(13,14),14,.25,.0032,sp=.004,k=5,punta=.35)
    elif tipo=='piena':_velo_viso(C,m0,1.,.0010);getta('BS',1250,lambda P:.018+.026*men(P)+.008*ss(1.62,1.58,P[:,1]),_giu,.0088,4,(13,13,14,8),16,.40,.0100,sp=.013,onda=.0012,passo=.030);getta('M',220,lambda P:.0090+.015*ss(.004,.024,x_(P)),_arco('baffi'),.0060,5,(13,13,14),14,.25,.004,sp=.005,k=5,punta=.4)
    elif tipo=='lunga':
        lu=lambda P:.026+.175*np.exp(-(x_(P)/.034)**2)*ss(1.628,1.592,P[:,1])+.045*ss(1.63,1.57,P[:,1]);_velo_viso(C,m0,1.,.0010);getta('BS',950,lu,_giu,.0106,9,(13,13,14,8,3),44,.36,.014,peso=.8,sp=.018,onda=.0026,passo=.060,punta=.4);getta('M',260,lambda P:.0100+.034*ss(.004,.024,x_(P)),_arco('lunghi'),.0062,7,(13,13,14),20,.25,.005,sp=.006,k=5,punta=.35)
    elif tipo=='baffi':_velo_viso(C,_mask(T,'M'),1.,.0008);getta('M',250,lambda P:.0085+.016*ss(.004,.024,x_(P)),_arco('baffi'),.0060,6,(13,13,14),16,.28,.0042,sp=.006,punta=.35)
    elif tipo=='baffoni':_velo_viso(C,_mask(T,'M'),1.,.0008);getta('M',330,lambda P:.0095+.042*ss(.003,.024,x_(P)),_arco('baffoni'),.0060,10,(13,13,14),26,.28,.0055,sp=.007,punta=.30)
    return C
def sopracciglia(T,k):
    """i peli nascono dove il vecchio disegno era pieno: in dentro salgono, in fuori si coricano verso la tempia"""
    from PIL import Image
    t=T.t;p=f'eyebrows/eyebrow0{k:02d}/eyebrow0{k:02d}.json';a_,uv,f=t.adatta(p,T.V);X=t.gioco(a_,T.c);al=np.asarray(Image.open(t.D+f'proxies/eyebrows/eyebrow0{k:02d}/textures/eyebrow0{k:02d}.png').convert('RGBA'),np.float32)[...,3]/255;H,W=al.shape;r=np.random.default_rng(100+k);Q=np.concatenate([f[:,[0,1,2]],f[:,[0,2,3]]]);UQ=np.concatenate([f[:,[4,5,6]],f[:,[4,6,7]]]);ar=np.linalg.norm(np.cross(X[Q[:,1]]-X[Q[:,0]],X[Q[:,2]]-X[Q[:,0]]),axis=1);i=r.choice(len(Q),9000,p=ar/ar.sum());w=r.dirichlet((1,1,1),len(i));P=np.einsum('nj,njc->nc',w,X[Q[i]]);u=np.einsum('nj,njc->nc',w,uv[UQ[i]]);v_=al[np.clip(((1-u[:,1])*H).astype(int),0,H-1),np.clip((u[:,0]*W).astype(int),0,W-1)];P=P[v_>r.uniform(.45,1.0,len(v_))];d,nn=T.appoggio(P);P=P-nn*(d-.0004)[:,None];P,nn=sparge(P,nn,270);C=Chioma(f'sopra_{k:02d}',T);x=np.abs(P[:,0]);x0,x1=np.percentile(x,3),np.percentile(x,97);q=np.clip((x-x0)/(x1-x0),0,1);s=np.sign(P[:,0]);yc=np.interp(x,*(lambda b:(b[0],b[1]))([np.linspace(x0,x1,9),np.array([np.median(P[np.abs(x-z)<(x1-x0)/9][:,1]) for z in np.linspace(x0,x1,9)])]))
    def campo(Q_,t_,R):sx=np.sign(R[:,0]);qq=np.interp(np.abs(R[:,0]),[x0,x1],[0,1]);return np.stack([sx*(.25+1.1*ss(0,.35,qq)),1.05-1.25*ss(.05,.75,qq)-np.clip((R[:,1]-np.interp(np.abs(R[:,0]),np.sort(x),yc[np.argsort(x)]))*330,-1.1,1.1),.05-.35*qq],1)
    L=np.interp(q,[0,.3,.8,1],[.0066,.0084,.0084,.0064])*r.uniform(.8,1.2,len(P));O=cresci(T,P,nn,L,campo,200+k,8,.22,.0016,None,.5,0.,0.,.05,.03,.2);C.ciocche(O,.0025,2,300+k,(14,14,15),.45,torci=.2,spesso=.0022,tonda=lambda Y:un(T.appoggio(Y.reshape(-1,3))[1].reshape(Y.shape)),radice=P,rad=.85);return C
TUTTE={'corti':(corti,'m'),'mossi':(mossi,'m'),'tirati':(tirati,'m'),'medi':(medi,'m'),'caschetto2':(caschetto,'f'),'lunghi':(lunghi,'f'),'ondulati':(ondulati,'f'),'ricci':(ricci,'f'),'coda':(coda,'f'),'crocchia2':(crocchia,'f'),'treccia':(treccia,'f'),'trecce':(trecce,'f'),**{'barba_'+k:((lambda T,k=k:barba(T,k)),'m') for k in('ispida','corta','pizzetto','piena','lunga','baffi','baffoni')},**{f'sopra_{k:02d}':((lambda T,k=k:sopracciglia(T,k)),'m') for k in range(1,13)}}
def tavola():
    """sedici ciocche dipinte pelo per pelo, in due file: rosso il tono di ogni capello, verde quanto sta sotto agli altri, alfa dove c'e'
    0-6 lisce, dalla piu' fitta alla piu' rada; 7 velo corto; 8 onde; 9-10 boccoli; 11-12 riccioli crespi; 13-14 barba; 15 peluria"""
    import cv2
    w,h,k=256,1024,3;r=np.random.default_rng(12);W,H=w*k,h*k;fo=np.zeros((2*h,8*w,4),np.float32)
    def tratto(L,X,Y,v,z,sp):cv2.polylines(L,[np.round(np.stack([X,Y],1)*16).astype(np.int32)],False,(float(v),float(z),0,1),max(1,int(round(sp))),cv2.LINE_AA,4)
    def dritte(n,sp,cl,co,ma,on=0.):
        L=np.zeros((H,W,4),np.float32);ce=r.uniform(ma+.06,1-ma-.06,max(3,int(n/16)));fa=r.uniform(0,6.28,len(ce))
        for i in range(n):
            u=r.uniform(ma,1-ma);q=np.argmin(np.abs(ce-u));c=ce[q];f=float(np.clip(1-abs(r.normal(0,co)),.35,.995));t=np.linspace(0,1,60);o=r.uniform(0,6.28,3);x=u+(c-u)*cl*t**1.6+.012*np.sin(t*5+o[0])+.006*np.sin(t*11+o[1])+r.normal(0,.03)*t**2+on*np.sin(t*17+fa[q]*.35)*ss(0,.15,t);x=np.clip(x,.012,.988);v=np.clip(r.normal(.70,.16),.30,1.);z=.35+.65*i/n
            for a,b,s_ in((0,36,1.),(35,51,.8),(50,60,.55)):tratto(L,x[a:b]*W,t[a:b]*f*H,v,z,sp*s_*k*.62)
        return L
    def boccoli(n,giri,amp,peli):
        L=np.zeros((H,W,4),np.float32)
        for strato in(0,1):            # prima la parte dietro di ogni boccolo, poi quella davanti
            rr=np.random.default_rng(5+n)
            for i in range(n):
                c=(i+.5)/n*(1-2*amp)+amp+rr.normal(0,.02);f=rr.uniform(.80,.99);fa=rr.uniform(0,6.28);g=giri*rr.uniform(.85,1.15)
                for j in range(peli):
                    t=np.linspace(0,1,260);a=fa+g*6.283*t+rr.normal(0,.16);am=amp*rr.uniform(.72,1.05)*(1-.45*t**2);x=np.clip(c+am*np.sin(a),.012,.988);y=t*f+.010*np.cos(a)+rr.normal(0,.003);z=np.cos(a);v=np.clip(rr.normal(.70,.14),.35,1.)
                    m=(z>=-.05) if strato else (z<.05);b=np.where(m)[0]
                    for q in np.split(b,np.where(np.diff(b)>1)[0]+1):
                        if len(q)>1:tratto(L,x[q]*W,y[q]*H,v*(1. if strato else .55),1. if strato else .42,1.9*k*.62)
        return L
    def crespi(n,bordo):               # la ciocca vera e' larga 3 cm e lunga 3: qui si disegna in proporzione e poi si schiaccia
        w2,h2=1280,1280;L=np.zeros((h2,w2,4),np.float32);mm=w2/30;fa0=r.uniform(0,6.28)
        for i in range(n):
            x,y=r.uniform(.05,.95,2);an=math.atan2(y-.5,x-.5);d=math.hypot(x-.5,y-.5)*2.25+.10*math.sin(an*3+fa0)+.07*math.sin(an*7+fa0*2)+r.normal(0,.07)
            if d>bordo:continue
            R=r.uniform(1.0,2.1)*mm;g=r.uniform(1.4,2.8);t=np.linspace(0,1,46);a=r.uniform(0,6.28)+g*6.283*t;v2=r.uniform(0,6.28);l=r.uniform(1.0,4.2)*mm;X=x*w2+R*np.cos(a)+math.cos(v2)*l*(t-.5);Y=y*h2+R*np.sin(a)*.85+math.sin(v2)*l*(t-.5);z=.35+.65*i/n;vv=np.clip(r.normal(.62,.16),.25,1.)
            for j in range(3):tratto(L,X+r.normal(0,2.2)+j*1.5,Y+r.normal(0,2.2)+j*1.5,np.clip(vv+r.normal(0,.08),.2,1),z,2.6)
        L[:14]=0;L[-14:]=0;L[:,:14]=0;L[:,-14:]=0;return cv2.resize(L,(W,H),interpolation=cv2.INTER_AREA)
    def barba(n,co):
        L=np.zeros((H,W,4),np.float32)
        for i in range(n):u=r.uniform(.10,.90);f=np.clip(1-abs(r.normal(0,co)),.25,.99);t=np.linspace(0,1,40);x=np.clip(u+r.normal(0,.09)*t**1.5+(.5-u)*.35*t**2+.018*np.sin(t*7+r.uniform(0,6)),.012,.988);v=np.clip(r.normal(.68,.18),.28,1.);tratto(L,x[:28]*W,t[:28]*f*H,v,.4+.6*i/n,2.5*k*.62);tratto(L,x[27:]*W,t[27:]*f*H,v,.4+.6*i/n,1.6*k*.62)
        return L
    def velo():
        L=np.zeros((H,W,4),np.float32);n=15000;fo_=np.sort(r.uniform(.30,1.,n))
        for q in range(n):x,y=r.uniform(0,W),r.uniform(0,H);l=r.uniform(45,130);dx=r.normal(0,10);cv2.line(L,(int(x),int(y)),(int(x+dx),int(y+l)),(float(r.uniform(.45,1.)),.6,0,float(fo_[q])),3,cv2.LINE_AA)
        L[...,1]=.6;L[...,3]=np.maximum(L[...,3],.28);return L
    TI=[lambda:dritte(165,2.3,.35,.05,.03),lambda:dritte(135,2.3,.55,.10,.05),lambda:dritte(110,2.2,.70,.16,.07),lambda:dritte(82,2.1,.80,.24,.09),lambda:dritte(62,2.0,.85,.32,.12),lambda:dritte(44,1.9,.85,.40,.14),lambda:dritte(24,1.8,.75,.42,.10),velo,lambda:dritte(125,2.2,.70,.14,.10,.055),lambda:boccoli(5,7,.12,26),lambda:boccoli(3,6,.15,18),lambda:crespi(2600,1.0),lambda:crespi(620,.98),lambda:barba(95,.30),lambda:barba(48,.42),lambda:barba(17,.45)]
    for q,f in enumerate(TI):
        L=f();a=L[...,3];d=L[...,:3]*np.minimum(a,1)[...,None]
        for s_ in(4,14,46) if q!=7 else():b=cv2.GaussianBlur(a,(0,0),s_);c=cv2.GaussianBlur(d,(0,0),s_);m=(a<.5)&(b>1e-3) if s_==4 else (L[...,0]<.01)&(b>1e-4);L[m,:3]=(c/np.maximum(b,1e-4)[...,None])[m]      # il colore resta anche dove non c'e' il capello, per non fare aloni
        y,x=q//8*h,q%8*w;fo[y:y+h,x:x+w]=cv2.resize(np.clip(L,0,1),(w,h),interpolation=cv2.INTER_AREA)
    im=(np.clip(fo,0,1)*255).astype(np.uint8);im[...,3]=np.maximum(im[...,3],1);p=os.path.dirname(os.path.dirname(_q))+'/assets/tex/chioma.webp';cv2.imwrite(p,im[...,[2,1,0,3]],[cv2.IMWRITE_WEBP_QUALITY,92]);print('tavola',os.path.getsize(p)/1e6);cv2.imwrite('/tmp/porto/s/chioma.jpg',(im[...,0:1]*(im[...,3:]/255.)).repeat(3,2).astype(np.uint8)[::2,::2])
if __name__=='__main__':
    ar=sys.argv[1:]
    if 'tavola' in ar:tavola();ar.remove('tavola')
    elif not ar:tavola()
    te={}
    for n in ar or list(TUTTE):
        if n=='-':continue
        f,s=TUTTE[n];k=(s,n in COPRE)
        if k not in te:te[k]=Testa(*k)
        c=f(te[k]);c.n=n;c.salva()
