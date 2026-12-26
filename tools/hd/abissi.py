"""Chi abita il mare delle Isole Senza Nome: la tartaruga-isola, la Muta coi tentacoli, i coralli. Forme fitte, con squame, rughe e creste vere; il disegno fine lo mettono gli shader.
   python3 tools/hd/abissi.py [tartaruga muta tentacolo coralli]"""
import sys,os,math,numpy as np
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import Mesh,write,T
from bestie import fratt,celle,sm
O=os.path.join(H_,'../../assets/models/arcipelago/')
def un(a):return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
def norm(P,I):
    """normali morbide anche sulla cucitura (i punti doppi contano come uno)"""
    _,g=np.unique(np.round(P/np.ptp(P,axis=0).max()*1e5),axis=0,return_inverse=True);g=g.ravel();t=I.reshape(-1,3);X=P[t];f=np.cross(X[:,1]-X[:,0],X[:,2]-X[:,0]);N=np.zeros((g.max()+1,3))
    for i in range(3):np.add.at(N,g[t[:,i]],f)
    return un(N)[g]
def rete(F,nu,nv):
    u,v=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1));P=F(u.ravel(),v.ravel());i,j=np.meshgrid(np.arange(nu),np.arange(nv));a=(j*(nu+1)+i).ravel();I=np.stack([a,a+1,a+nu+2,a,a+nu+2,a+nu+1],1).ravel();N=norm(P,I);c=P.mean(0)
    if ((P-c)*N).sum()<0:I=I.reshape(-1,3)[:,::-1].ravel();N=-N
    return P,I,N,u.ravel(),v.ravel()
def sposta(P,I,N,h):Q=P+N*h[:,None];return Q,norm(Q,I)*np.sign((norm(Q,I)*N).sum(1).mean())
def ell(r,f=lambda P:P):
    def g(u,v):a=u*2*np.pi;p=v*np.pi;return f(np.stack([np.cos(a)*np.sin(p)*r[0],np.cos(p)*r[1],np.sin(a)*np.sin(p)*r[2]],1))
    return g
def tubo(C,R,piatto=1.):
    C=np.array(C,float);R=np.array(R,float);s=np.linspace(0,1,len(C))
    def g(u,v):
        from scipy.interpolate import CubicSpline
        c=CubicSpline(s,C);p=c(v);t=un(c(v,1));r=np.interp(v,s,R);x=un(np.cross(np.tile([0,1.,0],(len(v),1)),t));y=np.cross(t,x);a=u*2*np.pi;return p+x*(np.cos(a)*r)[:,None]+y*(np.sin(a)*r*piatto)[:,None]
    return g
# ---------------------------------------------------------------- la tartaruga
def scudi(P,lato,seme=1,fondo=.16):
    """squame grandi: alte al centro, solchi stretti in mezzo -> (altezza 0-1, solco 0-1, caso)"""
    q=P/lato+(fratt(P/lato*.9,3,seme+20)[:,None]-.5)*.55;a,b,c=celle(q,seme);s=sm(.0,fondo*2,b-a);return s*(1.05-.55*a),s,c
def pelle_t(m,mat,F,nu,nv,lato,alto,rughe=None,corno=None,spesso=None):
    P,I,N,u,v=rete(F,nu,nv);h,s,c=scudi(P,lato);h2,s2,_=scudi(P,lato*.30,5);g=fratt(P*.28,4,3);k=np.ones(len(P)) if corno is None else 1-corno(P)
    d=(h*alto+h2*alto*.22)*k+(g-.5)*alto*1.1
    if rughe is not None:r=rughe(P,u,v);d=d*(1-r[1])+r[0]*r[1];s=s*(1-r[1])+np.clip(.35+r[0]/max(np.abs(r[0]).max(),1e-6)*.65,0,1)*r[1]
    if spesso is not None:d=d*np.clip(spesso(u,v)/(alto*2.2),0,1)      # dove la pinna e' sottile le due facce non si devono incrociare
    Q,N2=sposta(P,I,N,d);su=sm(.05,.75,N2[:,1]+(g-.5)*.9);C=np.c_[np.clip(.22+.78*s*(.55+.45*s2),0,1)*(1-0*k),su*np.clip(k+.0,0,1)*sm(.38,.62,fratt(P*.13,3,9)+.12),np.where(k<.5,.98,c*.8),np.where(k<.5,0.,1.)];m.raw(mat,Q,N2,np.c_[u*6,v*6],I,None,np.clip(C,0,1))
def tartaruga():
    def cranio(P):
        x,y,z=P.T;z2=z/13.;Q=P.copy();Q[:,0]*=1-.30*np.clip(z2,0,1)**1.6;Q[:,1]*=1-.22*np.clip(z2,0,1)**2;Q[:,1]+=np.where(y>0,1.2*np.exp(-((z2-.15)/.35)**2),0);Q[:,1]-=2.6*np.exp(-((z2-1.02)/.20)**2)*np.exp(-(x/2.6)**2)
        oc=np.exp(-((np.abs(x)-6.2)/1.6)**2-((z-3.6)/2.6)**2-((y-1.7)/1.9)**2);Q[:,0]-=np.sign(x)*oc*1.5;ar=np.exp(-((np.abs(x)-5.2)/2.2)**2-((z-3.0)/4.4)**2-((y-4.4)/1.3)**2);Q[:,1]+=ar*1.3;Q[:,0]+=np.sign(x)*ar*.7
        # la bocca: una piega lunga che gira intorno al becco
        bo=np.exp(-((y+2.3+.05*(z-6)-.02*(z-6)**2)/.34)**2)*sm(-2.,1.5,z);Q-=un(P)*(bo*.62)[:,None];na=np.exp(-((np.abs(x)-.85)/.34)**2-((y-1.35)/.30)**2)*sm(9.,10.5,z);Q[:,2]-=na*.9;return Q
    corno=lambda P:sm(8.2,10.2,P[:,2]+(fratt(P*.5,3,4)-.5)*2.);t=Mesh('testa');pelle_t(t,'scaglie',ell((7.4,6.4,13.0),cranio),230,150,1.75,.34,None,corno)
    pelle_t(t,'scaglie',ell((5.6,1.5,10.0),lambda P:P+np.array([0,-4.3,1.6])),120,50,1.1,.20,None,corno)
    P=[]
    for s in(-1,1):
        def oc(u,v,s=s):a=u*2*np.pi;p=v*np.pi;return np.stack([np.cos(a)*np.sin(p)*1.55+5.35*s,np.cos(p)*1.75+1.75,np.sin(a)*np.sin(p)*1.75+3.7],1)
        P_,I,N,u,v=rete(oc,36,24);t.raw('occhio_tart',P_,N,np.c_[u,v],I)
    pal=[]
    for s,n in((-1,'palpebra_r'),(1,'palpebra_l')):
        def pa(u,v):return np.stack([np.cos(u*2*np.pi)*np.sin(v*1.75)*2.0,np.cos(v*1.75)*1.86,np.sin(u*2*np.pi)*np.sin(v*1.75)*2.0],1)
        q=Mesh(n);pelle_t(q,'scaglie',pa,60,26,.42,.07,lambda P,u,v:(.05*np.sin(v*46+fratt(P*1.2,2,3)*5),np.full(len(P),.6)));pal.append((q,T(5.32*s,1.75,3.7)))
    def pieghe(fr,amp,q=.75):return lambda P,u,v:(amp*(np.abs(np.sin(v*fr+(fratt(P*.16,3,6)-.5)*7.))**.6-.5),np.full(len(P),q))
    co=Mesh('collo');pelle_t(co,'scaglie',tubo([[0,-9,-30],[0,-5.2,-20],[0,-1.6,-10],[0,-.6,-1]],[8.4,7.0,5.8,5.3],.86),150,90,1.5,.28,pieghe(34,.85))
    def pinna(l,w,sp,cur):
        def f(u,v):
            a=u*2*np.pi;k=v;c=np.sin(np.clip(k*1.0,0,1)*np.pi)**.55*w*(1-.35*k)+.05;x=np.cos(a)*c+cur*k**1.7*l*.35;y=np.sin(a)*sp*((1-.75*k)*np.clip(np.sin(np.clip(k,0.02,1)*np.pi)+.25*(1-k),0,1)+.09);return np.stack([x,y+np.sin(k*2.2)*2.0,k*l],1)
        return f
    lama=lambda sp:(lambda u,k:np.abs(np.sin(u*2*np.pi))*sp*(1-.75*k)*np.clip(np.sin(np.clip(k,0.02,1)*np.pi)+.25*(1-k),0,1))
    pa=Mesh('pinna_a');pelle_t(pa,'scaglie',pinna(58,12.5,3.0,1),110,170,2.5,.36,spesso=lama(3.0));pp=Mesh('pinna_p');pelle_t(pp,'scaglie',pinna(30,9.5,2.6,.5),90,100,1.9,.28,spesso=lama(2.6))
    cd=Mesh('coda');pelle_t(cd,'scaglie',tubo([[0,0,0],[0,-.5,9],[0,-1.6,17]],[4.0,2.4,.2],.7),70,70,1.0,.16,pieghe(26,.35,.6));L=[t,*pal,co,pa,pp,cd];write(O+'tartaruga.glb',L);print('tartaruga',[(x[0] if isinstance(x,tuple) else x).tris() for x in L])
# ---------------------------------------------------------------- la Muta
def muta():
    def mant(P):
        x,y,z=P.T;k=(y/11+1)/2;Q=P.copy();s=np.interp(k,[0,.18,.42,.72,1],[1.25,1.02,.82,1.05,.55]);Q[:,0]*=s;Q[:,2]*=s;Q[:,1]+=np.where(y>0,y*.18,0)-1.5*np.exp(-((k-.3)/.1)**2);Q[:,2]-=np.clip(k-.4,0,1)**1.6*9;oc=np.exp(-((np.abs(x)-5.2)/2.0)**2-((k-.32)/.09)**2)*(z>0);Q[:,2]+=oc*1.6;return Q
    P,I,N,u,v=rete(ell((8.6,11.,8.2),mant),220,170);ce=np.array([[4.6*s,-3.6,7.2] for s in(-1,1)]);do=np.min(np.linalg.norm((P[:,None]-ce[None])*[1,1,.7],axis=2),axis=1)
    ru=1-np.abs(fratt(P*np.array([.34,.13,.34]),4,3)*2-1);a,b,c=celle(P*.95,4);pap=sm(.42,.12,a)*(c>.55);g=fratt(P*.16,3,8);gi=np.exp(-((do-2.35)/.42)**2)*.55+np.exp(-((do-3.2)/.36)**2)*.32;h=(ru-.5)*.75*(.5+g)+pap*.30*sm(.40,.62,g)+(g-.5)*1.3+gi+(fratt(P*1.6,3,5)-.5)*.16
    Q,N2=sposta(P,I,N,h);m=Mesh('testa');m.raw('muta',Q,N2,np.c_[u*8,v*6],I);L=[m]
    for s in(-1,1):P,I,N,u,v=rete(ell((1.75,1.55,1.3)),40,28);e=Mesh('occhio_'+('l' if s>0 else 'r'));e.raw('occhio_muta',P,N,np.c_[u,v],I);L.append((e,T(4.6*s,-3.6,7.2,s*18)))
    write(O+'muta.glb',L);print('muta',m.tris())
RT=lambda y:np.interp(y/18,[0,.06,.3,.7,.95,1],[1.35,1.22,.92,.46,.14,.01])
def tentacolo():
    def ten(u,v):a=u*2*np.pi;y=(1-v)*18.;r=RT(y);return np.stack([np.cos(a)*r,y,np.sin(a)*r*(1-.18*np.clip(np.sin(a),0,1))],1)
    P,I,N,u,v=rete(ten,32,112);r=RT(P[:,1]);an=np.arctan2(P[:,2],P[:,0]);ve=np.exp(-((an-np.pi/2)/.75)**2);ru=1-np.abs(fratt(P*np.array([1.1,2.6,1.1]),3,3)*2-1);a,b,c=celle(P*2.6,4);h=r*((ru-.5)*.10+sm(.40,.1,a)*(c>.6)*.09)*(1-ve*.8)+(fratt(P*.5,3,2)-.5)*r*.16;Q,N2=sposta(P,I,N,h);te=Mesh('tentacolo');te.raw('muta',Q,N2,np.c_[u*3,v*9],I)
    for k in range(30):
        y=.7+k*.565;rr=float(RT(y))
        for s in(-1,1):
            q=rr*.35*(1-.22*(k%2));c=np.array([s*rr*.40,y+(.10 if s>0 else -.05),rr*.85])
            def V(u,v,c=c,q=q):
                a=u*2*np.pi;w=np.interp(v,[0,.18,.40,.55,.70,.86,1],[.80,.92,1.06,1.0,.70,.42,.02]);z=np.interp(v,[0,.18,.40,.55,.70,.86,1],[-.45,.05,.40,.50,.26,.10,.06]);w=w*(1+.045*np.cos(a*9)*sm(.35,.55,v)*sm(1.,.7,v));return np.stack([c[0]+np.cos(a)*q*w,c[1]+np.sin(a)*q*w,c[2]+q*z],1)
            P,I,N,u,v=rete(V,14,8);N=N*np.sign(N[(v>.35)&(v<.5)][:,2].mean() or 1)
            if N[(v>.35)&(v<.5)][:,2].mean()<0:N=-N
            te.raw('ventosa',P,N,np.c_[u,v],I)
    write(O+'tentacolo.glb',[te]);print('tentacolo',te.tris())
# ---------------------------------------------------------------- i coralli
def coralli():
    R=np.random.default_rng(4)
    def ramo(m,mat,p,d,l,r,c0,c1,k0,k1,seg=7,punta=True):
        """un tratto curvo, bitorzoluto; il colore schiarisce verso la punta"""
        n=5;x=un(np.cross(d,[.3,.9,.2]));cu=un(np.cross(d,x))*R.normal(0,.22)*l
        def F(u,v):a=u*2*np.pi;c=p+d*(l*v)[:,None]+cu*(v*v)[:,None];rr=r*(1-.28*v)*(np.where(v>.88,np.sqrt(np.clip(1-((v-.88)/.125)**2,0,1)),1) if punta else 1);y=np.cross(d,x);return c+(x*np.cos(a)[:,None]+y*np.sin(a)[:,None])*rr[:,None]
        P,I,N,u,v=rete(F,seg,n if not punta else n+3);h=(fratt(P*26,2,3)-.5)*r*.55;P,N=sposta(P,I,N,h);k=(k0+(k1-k0)*v)[:,None]**1.5;m.raw(mat,P,N,np.c_[u,v],I,None,np.c_[c0*(1-k)+c1*k,np.ones(len(P))]);return p+d*l+cu,un(d*l+cu*2)
    def corno(m,p,d,l,r,liv,tot,c0,c1):
        fine=liv==0;q,d2=ramo(m,'corallo_r',p,d,l,r,c0,c1,1-(liv+1)/(tot+1),1-liv/(tot+1),7 if liv>1 else 6,fine)
        if not fine:
            for k in range(3 if R.random()<.55 else 2):e=un(d2+R.normal(0,.55,3)+np.array([0,.30,0]));corno(m,q-d2*r*.4,e,l*R.uniform(.66,.90),r*.76,liv-1,tot,c0,c1)
    A=lambda *a:np.array(a,float);m=Mesh('corallo0')
    for k in range(5):a=k*1.2566+R.normal(0,.25);corno(m,A(math.cos(a)*.09,-.10,math.sin(a)*.09),un(A(math.cos(a)*.62,1,math.sin(a)*.62)),.24,.046,3,3,A(.36,.17,.11),A(.80,.62,.47))
    write(O+'corallo0.glb',[m]);n0=m.tris()
    m=Mesh('corallo1');R=np.random.default_rng(9)      # la gorgonia: un ventaglio fitto
    def vent(p,a,l,r,liv):
        q=p+A(math.sin(a)*l,math.cos(a)*l,R.normal(0,.010)*(6-liv));k=1-liv/6;ramo(m,'corallo_v',p,un(q-p),float(np.linalg.norm(q-p)),r,A(.17,.035,.13),A(.50,.16,.34),k,min(1,k+.17),5 if liv<4 else 7,liv==0)
        if liv:
            for s in((-1,1) if R.random()<.86 else (-1,0,1)):vent(q,a*.93+s*R.uniform(.20,.42),l*R.uniform(.74,.92),r*.70,liv-1)
    vent(A(0,-.1,0),0,.22,.034,6);write(O+'corallo1.glb',[m]);n1=m.tris()
    # corallo cervello: solchi a labirinto
    def cup(u,v):a=u*2*np.pi;p=v*np.pi*.60;return np.stack([np.cos(a)*np.sin(p)*.62,np.cos(p)*.50-.06,np.sin(a)*np.sin(p)*.56],1)
    P,I,N,u,v=rete(cup,150,60);w=fratt(P*4.2,3,6)*2-1+(fratt(P*9,2,7)-.5)*.5;la=np.sin(w*17.);cr=sm(-.35,.55,la);h=cr*.017+(fratt(P*3,3,2)-.5)*.06+(fratt(P*60,2,3)-.5)*.004;Q,N2=sposta(P,I,N,h);c=A(.19,.125,.045)*(1-cr)[:,None]+A(.52,.39,.17)*cr[:,None];m=Mesh('corallo2');m.raw('corallo_g',Q,N2,np.c_[u,v],I,None,np.c_[c*(.75+.5*fratt(P*5,3,9))[:,None],np.ones(len(P))]);write(O+'corallo2.glb',[m]);n2=m.tris()
    m=Mesh('corallo3');R=np.random.default_rng(2)       # spugne a canna, vuote dentro
    for k in range(9):
        a=R.uniform(0,6.28);r=R.uniform(.03,.30);hh=R.uniform(.40,1.15);w=R.uniform(.060,.105);x,z=math.cos(a)*r,math.sin(a)*r;ix,iz=R.normal(0,.10)+x*.35,R.normal(0,.10)+z*.35
        def F(u,v):
            an=u*2*np.pi;y=np.interp(v,[0,.62,.70,1],[-.10,hh,hh+.012,hh*.55]);rr=np.interp(v,[0,.30,.62,.67,.72,1],[w*.70,w*.98,w*1.18,w*1.10,w*.80,w*.55]);q=np.clip(y/hh,0,1)**1.4;return np.stack([x+ix*q+np.cos(an)*rr,y,z+iz*q+np.sin(an)*rr],1)
        P,I,N,u,v=rete(F,16,30);ce_=celle(P*A(30,22,30),4);h=(sm(.5,.15,ce_[0])*-.010+(fratt(P*7,3,3)-.5)*.026)*sm(.99,.60,v);Q,N2=sposta(P,I,N,h);N2*=1;de=sm(.68,.75,v);c=A(.42,.27,.075)*(1-de)[:,None]+A(.10,.055,.02)*de[:,None];m.raw('corallo_l',Q,N2,np.c_[u,v],I,None,np.c_[c*(.6+.8*fratt(P*9,3,5))[:,None]*(1-.35*sm(.4,.1,ce_[0]))[:,None],np.ones(len(P))])
    write(O+'corallo3.glb',[m]);print('coralli',n0,n1,n2,m.tris())
if __name__=='__main__':
    for n in sys.argv[1:] or ['tartaruga','muta','tentacolo','coralli']:globals()[n]()
