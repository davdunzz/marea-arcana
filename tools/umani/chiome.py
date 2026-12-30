"""Capelli a ciocche: ogni ciocca nasce dal cuoio capelluto, segue il pettine, si appoggia alla testa e alle spalle e cade col suo peso.
Le ciocche si legano ai punti del viso di MakeHuman, cosi' la stessa pettinatura calza ogni testa (tools/teste.py la legge con proxy('hair/<nome>/<nome>.json')).
  python3 tools/umani/chiome.py [nome…]   scrive ~/fonti/chiome/<nome>.npz ;   python3 tools/umani/chiome.py tavola   scrive assets/tex/chioma.webp"""
import sys,os,math,numpy as np
_q=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[os.path.dirname(_q),_q]
OUT='/home/claude/fonti/chiome/';A=np.array;TILE=8
ORL=A([[0,1.768],[20,1.770],[40,1.763],[55,1.744],[65,1.727],[74,1.703],[82,1.694],[95,1.699],[110,1.690],[125,1.655],[150,1.614],[180,1.607]])      # dove finisce l'attaccatura: angolo attorno alla testa -> quota
C0=A([0,1.695,-.012]);un=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9);ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
class Testa:
    def __init__(s,sesso):
        from scipy.spatial import cKDTree
        import teste as t
        s.t=t;s.V=t.somma(t.V0,t.macro(sesso,1.2,{'caucasian':1.0}));s.c=s.V[t.NK].mean(0);s.G=t.gioco(s.V,s.c);Q=t.BODY[:,1:5];T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]);T=T[(s.G[T][...,1]>1.24).all(1)&(np.abs(s.G[T][...,0])<.26).all(1)];s.T=T;N=t.normali(s.G,Q);r=np.random.default_rng(1);k=9;w=r.dirichlet((1,1,1),(len(T),k));P=np.einsum('nkj,njc->nkc',w,s.G[T]);NN=un(np.einsum('nkj,njc->nkc',w,N[T]));s.P=P.reshape(-1,3);s.N=NN.reshape(-1,3);s.k=cKDTree(s.P);s.NV=N
        # le orecchie non fanno da appoggio: i capelli ci passano sopra o dietro
        s.capo=s.P[:,1]>1.58
    def appoggio(s,P):
        """distanza dalla pelle (negativa: dentro) e direzione per uscirne"""
        d,i=s.k.query(P,k=6);v=P[:,None]-s.P[i];n=s.N[i];w=1/np.maximum(d,1e-4)**2;w/=w.sum(1,keepdims=True);return ((v*n).sum(2)*w).sum(1),un((n*w[...,None]).sum(1))
    def attaccatura(s,P):a=np.degrees(np.abs(np.arctan2(P[:,0],P[:,2]-C0[2])));return P[:,1]-np.interp(a,ORL[:,0],ORL[:,1])
    def radici(s,n,seme,bordo=.0):
        r=np.random.default_rng(seme);T=s.T[(s.attaccatura(s.G[s.T].mean(1))>-.012)&(s.G[s.T].mean(1)[:,1]>1.60)];a=np.linalg.norm(np.cross(s.G[T[:,1]]-s.G[T[:,0]],s.G[T[:,2]]-s.G[T[:,0]]),axis=1);i=r.choice(len(T),n*14,p=a/a.sum());w=r.dirichlet((1,1,1),len(i));P=np.einsum('nj,njc->nc',w,s.G[T[i]]);N=un(np.einsum('nj,njc->nc',w,s.NV[T[i]]));k=(s.attaccatura(P)>bordo)&~((np.abs(P[:,0])>.0775)&(P[:,1]<1.700)&(P[:,2]>-.065)&(P[:,2]<.03));P,N=P[k],N[k]
        from scipy.spatial import cKDTree
        lo,hi=.001,.05
        for _ in range(14):          # la distanza minima che lascia proprio n radici
            m=(lo+hi)/2;ok=np.ones(len(P),bool);t=cKDTree(P)
            for a_ in range(len(P)):
                if ok[a_]:q=t.query_ball_point(P[a_],m);ok[q]=False;ok[a_]=True
            if ok.sum()>n:lo=m
            else:hi=m
        i=np.where(ok)[0];return P[i],N[i]
def cresci(T,P0,N0,L,campo,seme=1,M=44,alza=.55,stacco=.010,strato=None,inerzia=.62,peso=.0,onda=0.,passo=.09,spalle=.026,rigido=.35):
    """fa crescere le ciocche: campo(P,t,radice) -> verso del pettine. L: lunghezze. -> punti (n,M+1,3)"""
    r=np.random.default_rng(seme);n=len(P0);strato=r.random(n) if strato is None else strato;ds=L/M;P=P0+N0*.0012;D=un(N0*alza+un(campo(P0,np.zeros(n),P0))*(1-alza)+r.normal(0,.05,(n,3)));O=[P.copy()];f=r.uniform(0,6.28,(n,2));g=A([0,-1.,0]);am=onda*r.uniform(.6,1.3,n)
    for k in range(M):
        t=np.full(n,(k+1)/M);d,nn=T.appoggio(P);F=un(campo(P,t,P0));l=L*t;h=.0022+stacco*(.25+.75*strato)*ss(0,.035,l)+np.where(P[:,1]<1.545,spalle*ss(1.55,1.50,P[:,1]),0);vic=ss(.050,.012,d-h)
        F=F-nn*(F*nn).sum(1,keepdims=True)*(vic*(d<h+.004))[:,None];F=F*(1-peso*(1-vic))[:,None]+g*(peso*(1-vic))[:,None];F=un(F)+nn*np.clip((h-d)*42,-rigido,1.6)[:,None]*np.where(d<h,1,vic*.55)[:,None]
        D=un(D*inerzia+un(F)*(1-inerzia))
        P=P+D*ds[:,None];d,nn=T.appoggio(P);s_=np.maximum(h*.72-d,0);P=P+nn*s_[:,None];O.append(P.copy())
    O=np.stack(O,1)
    if onda:           # le onde si aggiungono alla fine, crescendo verso le punte
        s=np.linspace(0,1,M+1)[None]*L[:,None];tg=un(np.gradient(O,axis=1));u=un(np.cross(tg,un(O-C0)));v=np.cross(tg,u);q=ss(0,.05,s)*am[:,None];O=O+u*(q*np.sin(s/passo*6.283+f[:,:1]))[...,None]+v*(q*.55*np.cos(s/passo*6.283+f[:,1:]))[...,None];sh=O.shape;W=O.reshape(-1,3);d,nn=T.appoggio(W);W=W+nn*np.maximum(.0028-d,0)[:,None];O=W.reshape(sh)
    return O
def taglia(O,L,l2):
    """accorcia ogni ciocca alla sua lunghezza"""
    n,M=O.shape[:2];k=np.clip(l2/L,.05,1)[:,None]*np.linspace(0,1,M)[None]*(M-1);i=np.minimum(k.astype(int),M-2);f=(k-i)[...,None];a=np.arange(n)[:,None];return O[a,i]*(1-f)+O[a,i+1]*f
def fino_a(O,L,y):
    """la lunghezza a cui la ciocca scende sotto la quota y"""
    s=(O[...,1]>y[:,None]);q=np.where(s.all(1),O.shape[1]-1,np.argmin(s,1));return L*np.maximum(q,3)/(O.shape[1]-1)
class Chioma:
    def __init__(s,nome,T):s.n=nome;s.T=T;s.P=[];s.U=[];s.F=[];s.C=[];s.K=[];s.o=0;s.nc=0
    def ciocche(s,O,larga,seg,seme=1,tipi=(0,1,2,3,4),punta=.55,verso=None,ao=1.,rad=.55,torci=.0):
        """un nastro per ciocca. larga: larghezza (una o per ciocca)"""
        r=np.random.default_rng(seme);n=len(O);k=np.linspace(0,O.shape[1]-1,seg+1).round().astype(int);O=O[:,k];tg=un(np.gradient(O,axis=1));sh=O.shape
        nn=un(O-C0) if verso is None else verso(O);d,q=s.T.appoggio(O.reshape(-1,3));q=q.reshape(sh);w=ss(.05,.01,d.reshape(sh[:2]))[...,None];nn=un(nn*(1-w)+q*w);lat=un(np.cross(nn,tg));a=(r.normal(0,1,(n,1))*.22+torci*r.uniform(-1,1,(n,1))*np.linspace(0,1,seg+1)[None])[...,None];lat=un(lat*np.cos(a)+np.cross(tg,lat)*np.sin(a));t=np.linspace(0,1,seg+1)[None];lw=(np.broadcast_to(np.asarray(larga,float),(n,))[:,None]*r.uniform(.8,1.2,(n,1))*(rad+(1-rad)*ss(0,.25,t))*(1-(1-punta)*ss(.55,1,t))/2)[...,None]
        P=np.stack([O-lat*lw,O+lat*lw],2).reshape(-1,3);ti=r.choice(tipi,n);fl=r.random(n)<.5;u0=(ti+.03)/TILE;u1=(ti+.97)/TILE;u0,u1=np.where(fl,u1,u0),np.where(fl,u0,u1);v=np.broadcast_to(t,(n,seg+1));U=np.stack([np.stack([np.broadcast_to(u0[:,None],v.shape),v],-1),np.stack([np.broadcast_to(u1[:,None],v.shape),v],-1)],2).reshape(-1,2)
        id_=r.random(n);dd=np.clip(d.reshape(sh[:2])/.022,0,1);om=(.42+.58*dd)*ao;C=np.stack([om,np.broadcast_to(t,om.shape),np.broadcast_to(id_[:,None],om.shape),np.ones_like(om)],-1);C=np.repeat(C[:,:,None],2,2).reshape(-1,4);b=(np.arange(n)[:,None]*(seg+1)*2+np.arange(seg)[None]*2).reshape(-1)+s.o;s.F.append(np.stack([b,b+1,b+3,b+2],1));s.K.append(np.stack([np.repeat(np.arange(n),seg)+s.nc,np.tile(np.arange(seg),n)],1));s.nc+=n;s.P.append(P);s.U.append(U);s.C.append(C);s.o+=len(P);return s
    def calotta(s,alto=.0022,fin=.014):
        """il velo di capelli corti sotto le ciocche: niente pelle lucida tra l'una e l'altra"""
        T=s.T;t=T.t;Q=t.TESTA;q=Q[(T.attaccatura(T.G[Q].mean(1))>-.010)&(T.G[Q].mean(1)[:,1]>1.60)&~((np.abs(T.G[Q].mean(1)[:,0])>.0785)&(T.G[Q].mean(1)[:,1]<1.70)&(T.G[Q].mean(1)[:,2]>-.06))];v,i=np.unique(q,return_inverse=True);P=T.G[v]+T.NV[v]*alto;a=ss(-.006,fin,T.attaccatura(T.G[v]));an=np.arctan2(P[:,0],P[:,2]+.012);U=np.stack([(7+.06+.88*(np.abs((an*2.4)%2-1)))/TILE,np.clip((P[:,1]-1.59)/.22,0,1)],1);C=np.stack([np.full(len(v),.40),np.full(len(v),.15),np.full(len(v),.5),a],1);s.F.append(i.reshape(-1,4)+s.o);s.K.append(np.full((len(q),2),-1));s.P.append(P);s.U.append(U);s.C.append(C);s.o+=len(P);return s
    def salva(s):
        P,U,F,C=[np.concatenate(x) for x in(s.P,s.U,s.F,s.C)];T=s.T;t=T.t;from scipy.spatial import cKDTree
        ce=T.G[T.T].mean(1);k=cKDTree(ce);_,i=k.query(P);tr=T.T[i];a,b,c=[T.G[tr[:,j]] for j in range(3)];v0,v1,v2=b-a,c-a,P-a;d00,d01,d11,d20,d21=[(x*y).sum(1) for x,y in((v0,v0),(v0,v1),(v1,v1),(v2,v0),(v2,v1))];q=np.maximum(d00*d11-d01*d01,1e-12);v=np.clip((d11*d20-d01*d21)/q,0,1);w=np.clip((d00*d21-d01*d20)/q,0,1);z=np.maximum(v+w,1);v,w=v/z,w/z;B=np.stack([1-v-w,v,w],1);X=np.einsum('nj,njc->nc',B,T.V[tr]);Y=t.gioco(X,T.c);e=1e-2;J=np.stack([(t.gioco(X+np.eye(3)[j]*e,T.c)-Y)/e for j in range(3)],2);O=np.linalg.solve(J,(P-Y)[...,None])[...,0]
        os.makedirs(OUT,exist_ok=True);np.savez_compressed(OUT+s.n+'.npz',r=tr.astype(np.int32),w=B,o=O,uv=np.c_[U[:,0],1-U[:,1]],f=np.c_[F,F].astype(np.int32),c=C.astype(np.float32),k=np.concatenate(s.K).astype(np.int32));print(s.n,'punti',len(P),'triangoli',len(F)*2,flush=True)
# ---------------------------------------------------------------- pettinature
def _az(P):return np.degrees(np.arctan2(P[:,0],P[:,2]-C0[2]))
def _riga(x0,avanti=.25,giu=.5,lato=1.):
    """dalla riga verso i lati; in fronte un poco avanti, dietro tutto giu'"""
    def f(P,t,R):
        s=np.sign(R[:,0]-x0+1e-6);a=np.abs(_az(R));die=ss(95,140,a);alto=ss(1.70,1.77,R[:,1]);return np.stack([s*lato*(alto*(1-die)+.15),-(giu*alto+(1-alto)+die*.8),avanti*(1-die)*alto-.28*(1-alto)*(1-die)-.10*die],1)
    return f
def corti(T,nome='corti',seme=3,x0=.030,cima=.072,lati=.026,onda=.0,vol=.016,avanti=.35,n=1050):
    P,N=T.radici(n,seme);r=np.random.default_rng(seme);alto=ss(1.715,1.765,P[:,1]);fr=ss(60,20,np.abs(_az(P)))*alto;L=(lati+(cima-lati)*alto+fr*.016)*r.uniform(.78,1.15,len(P));O=cresci(T,P,N,L,_riga(x0,avanti,.35),seme,28,.45+.25*0,vol,None,.60,.25,onda,.055);C=Chioma(nome,T).calotta();C.ciocche(O,.0125+.004*alto,5,seme,(0,1,2,3,4,5),.50);return C
def mossi(T):
    seme=5;P,N=T.radici(980,seme);r=np.random.default_rng(seme);alto=ss(1.70,1.755,P[:,1]);fr=ss(70,15,np.abs(_az(P)))*alto;L=(.042+.052*alto+.020*fr)*r.uniform(.75,1.2,len(P));gi=r.normal(0,.55,(len(P),3))
    def f(Q,t,R):s=np.sign(R[:,0]+.018);a=np.abs(_az(R));die=ss(90,140,a);return np.stack([s*(.55-.25*fr),-(.35+.9*(1-alto)+die*.5),.75*fr-.25*(1-fr)*(1-die)-.05*die],1)+gi*(1-.4*t[:,None])
    O=cresci(T,P,N,L,f,seme,30,.55,.022,None,.66,.35,.0042,.050);return Chioma('mossi',T).calotta().ciocche(O,.0135,6,seme,(0,1,2,3,4,5,6),.45,torci=.5)
def tirati(T):
    seme=7;P,N=T.radici(900,seme);r=np.random.default_rng(seme);alto=ss(1.71,1.765,P[:,1]);L=(.050+.075*alto)*r.uniform(.85,1.1,len(P))
    def f(Q,t,R):a=np.abs(_az(R));return np.stack([np.sign(R[:,0])*.10,-.18-.75*ss(1.74,1.66,Q[:,1])-.5*ss(110,170,a),-1.+.7*ss(120,175,a)],1)
    O=cresci(T,P,N,L,f,seme,30,.35,.013,None,.55,.12,.0010,.08);return Chioma('tirati',T).calotta().ciocche(O,.0130,6,seme,(0,1,2,3,4),.55)
def medi(T):
    seme=9;P,N=T.radici(640,seme);r=np.random.default_rng(seme);L=np.full(len(P),.30);O=cresci(T,P,N,L,_riga(.018,-.10,.55),seme,48,.40,.020,None,.70,.75,.0055,.095,rigido=.30);a=np.abs(_az(P));y=np.interp(a,[0,40,75,110,180],[1.640,1.628,1.600,1.575,1.560])+r.normal(0,.010,len(P));O=taglia(O,L,np.minimum(fino_a(O,L,y),.27));return Chioma('medi',T).calotta().ciocche(O,.0185,9,seme,(0,1,2,3,4,5),.50,torci=.3)
def caschetto(T):
    seme=11;P,N=T.radici(700,seme);r=np.random.default_rng(seme);az=_az(P);fr=(np.abs(az)<38)&(P[:,2]>.030);L=np.where(fr,.12,.26)
    base=_riga(.0,.12,.62)
    def f(Q,t,R):F=base(Q,t,R);k=fr[:,None];return np.where(k,np.stack([R[:,0]*2.2,-.55-.6*t,np.full(len(R),.9)],1),F)
    O=cresci(T,P,N,L,f,seme,46,.36,.018,None,.70,.92,.0008,.12,rigido=.30);y=np.where(fr,1.7185+np.abs(P[:,0])*.05+r.normal(0,.0025,len(P)),1.612+r.normal(0,.004,len(P)));O=taglia(O,L,fino_a(O,L,y));return Chioma('caschetto',T).calotta().ciocche(O,.0185,9,seme,(0,1,2,3),.80)
def lunghi(T,nome='lunghi',seme=13,x0=.0,onda=.0045,fine=1.36,n=520,larga=.0235,passo=.13):
    P,N=T.radici(n,seme);r=np.random.default_rng(seme);L=np.full(len(P),.56);O=cresci(T,P,N,L,_riga(x0,-.06,.62),seme,64,.34,.020,None,.74,.95,onda,passo,rigido=.28);a=np.abs(_az(P));y=np.interp(a,[0,45,90,180],[fine+.05,fine+.02,fine,fine-.03])+r.normal(0,.020,len(P));O=taglia(O,L,np.minimum(fino_a(O,L,y),.53));return Chioma(nome,T).calotta().ciocche(O,larga,14,seme,(0,1,2,3,4),.40,torci=.35)
def ondulati(T):return lunghi(T,'ondulati',17,.022,.0125,1.42,560,.0225,.085)
def ricci(T):
    seme=19;P,N=T.radici(980,seme);r=np.random.default_rng(seme);L=(.070+.045*ss(1.68,1.77,P[:,1]))*r.uniform(.75,1.2,len(P));gi=r.normal(0,.35,(len(P),3))
    O=cresci(T,P,N,L,lambda Q,t,R:un(R-C0)*1.0+A([0,-.45,0])*t[:,None]+gi,seme,36,.85,.070,None,.80,.10,.0095,.026,rigido=.15);return Chioma('ricci',T).calotta().ciocche(O,.0130,12,seme,(1,2,3,4,5),.60,torci=1.2)
def _verso(T,K,seme,n,vol=.009,peso=0.,larga=.0165,nome='x',basso=0.):
    """tutti i capelli tirati verso un punto dietro la testa"""
    P,N=T.radici(n,seme);D=np.linalg.norm(K-P,axis=1);L=D*1.32+.02
    def f(Q,t,R):v=K-Q;d=np.linalg.norm(v,axis=1,keepdims=True);g=np.stack([np.sign(R[:,0])*.25,np.full(len(R),basso),np.full(len(R),-.55)],1)*ss(.10,.17,d[:,0])[:,None];return un(v)+g
    O=cresci(T,P,N,L,f,seme,40,.22,vol,None,.55,peso,.0004,.1,rigido=.5);d=np.linalg.norm(O-K,axis=2);j=np.argmin(d,1);O=taglia(O,L,L*np.maximum(j,4)/(O.shape[1]-1));k=ss(.55,1,np.linspace(0,1,O.shape[1]))[None,:,None];O=O*(1-k)+(K+(O-K)*.22)*k;return Chioma(nome,T).calotta().ciocche(O,larga,8,seme,(0,1,2),.60)
def coda(T):
    K=A([0,1.728,-.126]);C=_verso(T,K,21,560,nome='coda');r=np.random.default_rng(5);n=130;a=r.uniform(0,6.28,n);q=np.sqrt(r.random(n))*.013;P=K+np.stack([q*np.cos(a),q*np.sin(a),np.full(n,-.004)],1);N=un(np.stack([np.cos(a)*.35,np.sin(a)*.35+.35,np.full(n,-1.)],1));L=r.uniform(.26,.36,n)
    O=cresci(T,P,N,L,lambda Q,t,R:np.stack([np.cos(a)*.10,-.2-1.6*t,-.55*(1-t)],1),6,48,.9,.02,None,.80,.9,.006,.12,rigido=.05);return C.ciocche(O,.020,12,8,(0,1,2,3),.35,verso=lambda X:un(X-(A([0,0,-.120])+X*A([0,1,0]))+1e-5),torci=.5)
def _anello(C,K,ax,R,r0,seme,n=26):
    """un giro di ciocche strette attorno a un punto: il laccio dei capelli"""
    r=np.random.default_rng(seme);u=un(np.cross(ax,[0,1.,.01]));v=np.cross(ax,u);O=[]
    for i in range(n):a0=r.uniform(0,6.28);t=np.linspace(0,1,22);a=a0+t*r.uniform(1.5,3.2);f=r.uniform(0,6.28);O.append(K+R*(u*np.cos(a)[:,None]+v*np.sin(a)[:,None])+ax*(r0*math.sin(f))+(u*np.cos(a)[:,None]+v*np.sin(a)[:,None])*r0*math.cos(f))
    return A(O)
def crocchia(T,nome='crocchia',K=(0,1.744,-.118),seme=23):
    K=A(K,float);C=_verso(T,K,seme,560,nome=nome);r=np.random.default_rng(3);ce=K+un(K-C0)*.022;ax=un(K-C0);u=un(np.cross(ax,[1.,0,.01]));v=np.cross(ax,u);O=[]
    for i in range(150):      # la crocchia: ciocche avvolte in tondo, strato su strato
        q=r.uniform(-1,1);R=.041*math.sqrt(max(.06,1-q*q*.92));t=np.linspace(0,1,24);a=r.uniform(0,6.28)+t*r.uniform(2.0,3.6);h=q*.028+.007*np.sin(a*1.5+i);rr=R*(1+.05*np.sin(a*3+i));O.append(ce+u*(rr*np.cos(a))[:,None]+v*(rr*np.sin(a))[:,None]+ax*h[:,None])
    return C.ciocche(A(O),.0135,8,4,(0,1,2),.7,verso=lambda X:un(X-ce),rad=.8)
def _treccia(C,cen,r0,passo,seme,ax,n=13,seg=26,larga=.0085):
    """tre capi intrecciati lungo un cammino; ogni capo e' un fascio di ciocche"""
    r=np.random.default_rng(seme);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(cen,axis=0),axis=1))];M=90;q=np.linspace(0,s[-1],M);P=np.stack([np.interp(q,s,cen[:,k]) for k in range(3)],1);tg=un(np.gradient(P,axis=0));la=un(np.cross(tg,ax));pr=np.cross(la,tg);w=2*math.pi*q/passo;so=1-.45*ss(.55,1,q/q[-1])
    for i in range(3):
        f=w+2*math.pi*i/3;K=P+la*(r0*1.05*np.sin(f)*so)[:,None]+pr*(r0*.62*np.sin(2*f)*so)[:,None];O=[]
        for j in range(n):a=2*math.pi*j/n+r.normal(0,.15);t2=un(np.gradient(K,axis=0));l2=un(np.cross(t2,ax));p2=np.cross(l2,t2);b=a+q/passo*1.4;O.append(K+l2*(r0*.60*np.cos(b)*so)[:,None]+p2*(r0*.55*np.sin(b)*so)[:,None])
        KK=K;C.ciocche(A(O),larga,seg,seme+i,(0,1,2),.9,verso=lambda X,KK=KK,M=M:un(X-KK[np.linspace(0,M-1,X.shape[1]).round().astype(int)][None]),rad=1.)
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
    O=cresci(T,P,N,L,f,seme,40,.22,.010,None,.55,0,.0004,.1,rigido=.5);d=np.linalg.norm(O-K[:,None],axis=2);j=np.argmin(d,1);O=taglia(O,L,L*np.maximum(j,4)/(O.shape[1]-1));k=ss(.55,1,np.linspace(0,1,O.shape[1]))[None,:,None];O=O*(1-k)+(K[:,None]+(O-K[:,None])*.22)*k;C=Chioma('trecce',T).calotta().ciocche(O,.0165,8,seme,(0,1,2),.60)
    for s in(-1,1):C=_treccia(C,_cade(T,A([s*.079,1.632,-.034]),(s*.5,-1,.35),.33,.018,s*.10),.0125,.052,6+s,A([s*.35,.1,1.]),11,24,.0078)
    return C
TUTTE={'corti':(corti,'m'),'mossi':(mossi,'m'),'tirati':(tirati,'m'),'medi':(medi,'m'),'caschetto2':(caschetto,'f'),'lunghi':(lunghi,'f'),'ondulati':(ondulati,'f'),'ricci':(ricci,'f'),'coda':(coda,'f'),'crocchia2':(crocchia,'f'),'treccia':(treccia,'f'),'trecce':(trecce,'f')}
def tavola():
    """otto ciocche dipinte pelo per pelo: rosso il tono di ogni capello, verde quanto sta sotto agli altri, alfa dove c'e'"""
    import cv2
    H,W=1024,2048;k=2;o=np.zeros((H*k,W*k,4),np.float32);r=np.random.default_rng(12);w=W*k//TILE
    #      quanti, spessore, raccolta in ciocchette, punte corte, margine
    TI=[(150,2.3,.35,.05,.05),(125,2.3,.55,.10,.06),(105,2.2,.70,.16,.08),(80,2.1,.80,.24,.10),(62,2.0,.85,.32,.12),(44,1.9,.85,.40,.14),(26,1.8,.75,.42,.10),(0,0,0,0,0)]
    for q,(n,sp,cl,co,ma) in enumerate(TI):
        x0=q*w
        if n==0:       # il velo corto
            t=np.zeros((H*k,w),np.float32);a=np.zeros((H*k,w),np.float32)
            for _ in range(15000):x,y=r.uniform(0,w),r.uniform(0,H*k);l=r.uniform(30,85);dx=r.normal(0,7);v=float(r.uniform(.45,1.));cv2.line(t,(int(x),int(y)),(int(x+dx),int(y+l)),v,2,cv2.LINE_AA);cv2.line(a,(int(x),int(y)),(int(x+dx),int(y+l)),1.,3,cv2.LINE_AA)
            o[:,x0:x0+w,0]=t;o[:,x0:x0+w,1]=.6;o[:,x0:x0+w,3]=np.clip(a*.65+.42,0,1);continue
        ce=r.uniform(ma+.06,1-ma-.06,max(3,int(n/16)));L=np.zeros((H*k,w,4),np.float32);ordine=np.linspace(0,1,n)
        for i in range(n):
            u=r.uniform(ma,1-ma);c=ce[np.argmin(np.abs(ce-u))];f=1-abs(r.normal(0,co));f=float(np.clip(f,.35,.995));t=np.linspace(0,1,40);on=r.uniform(0,6.28,3);x=u+(c-u)*cl*t**1.6+.012*np.sin(t*5+on[0])+.006*np.sin(t*11+on[1])+r.normal(0,.03)*t**2;y=t*f;P=np.stack([x*w,y*H*k],1);v=float(np.clip(r.normal(.70,.16),.30,1.));z=float(.35+.65*ordine[i])
            for a,b,s_ in[(0,24,1.),(23,34,.8),(33,40,.55)]:cv2.polylines(L,[np.round(P[a:b]*16).astype(np.int32)],False,(v,z,0,1),max(1,int(round(sp*s_*1.25))),cv2.LINE_AA,4)
        o[:,x0:x0+w]=L
    # il colore resta anche dove non c'e' il capello, per non fare aloni
    a=o[...,3];d=o[...,:3]*a[...,None]
    for s_ in(3,9,31):b=cv2.GaussianBlur(a,(0,0),s_);c=cv2.GaussianBlur(d,(0,0),s_);m=(a<.5)&(b>1e-3) if s_==3 else (o[...,0]<.01)&(b>1e-4);o[m,:3]=(c/np.maximum(b,1e-4)[...,None])[m]
    im=cv2.resize(np.clip(o,0,1),(W,H),interpolation=cv2.INTER_AREA);im=(im*255).astype(np.uint8);im[...,3]=np.maximum(im[...,3],1);p=os.path.dirname(os.path.dirname(_q))+'/assets/tex/chioma.webp';cv2.imwrite(p,im[...,[2,1,0,3]],[cv2.IMWRITE_WEBP_QUALITY,92]);print('tavola',os.path.getsize(p)/1e6);cv2.imwrite('/tmp/porto/s/chioma.jpg',np.vstack([(im[...,0:1]*(im[...,3:]/255.)).repeat(3,2),im[...,3:].repeat(3,2)])[::2,::2])
if __name__=='__main__':
    ar=sys.argv[1:]
    if 'tavola' in ar:tavola();ar.remove('tavola')
    elif not ar:tavola()
    te={}
    for n in ar or list(TUTTE):
        if n=='-':continue
        f,s=TUTTE[n]
        if s not in te:te[s]=Testa(s)
        c=f(te[s]);c.n=n;c.salva()
