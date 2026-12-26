"""Il guardaroba: camicie, calzoni, farsetti, gonne, vesti da mago, mantelli, stivali, cinture. Ogni figura e' un corpo umano vero vestito a strati; le pieghe vengono dalla simulazione.
Scrive assets/models/corpi/*.glb (UV in metri di stoffa, UV2 = distanza dall'orlo e posizione lungo l'orlo, colore: r vento, g ombra, b usura)."""
from sarto import *
from scipy.spatial import cKDTree
import zlib,struct,json
OUT='/home/claude/marea-arcana/assets/models/corpi/'
BR=[i for i,n in enumerate(NOMI) if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb'))]
def random_(k):return np.random.default_rng(int(k)+5)
def fuse(l,nome=''):
    """piu' pezzi in uno"""
    o=u=0;T=[];R=[];Q=[];W=[];U=[];UQ=[]
    for p in l:T.append(p.T);R.append(p.R);Q.append(p.Q+o);W.append(p.W);U.append(p.U);UQ.append(p.UQ+u);o+=len(p.T);u+=len(p.U)
    return Pezzo(np.concatenate(T),np.concatenate(R),np.concatenate(Q),np.concatenate(W),np.concatenate(U),np.concatenate(UQ),nome)
class Figura:
    def __init__(s,sesso='m',eta=1.,peso=.5,muscoli=.5,tratti=None,anim='fermo3'):
        s.c=Corpo(sesso,eta,peso,muscoli,tratti,anim);s.f=sesso=='f';s.l=[];s.tor=s.c.W[:,BR].sum(1)<.25;s.petto();s.k=cKDTree(s.c.R);s.kt=cKDTree(s.c.T if hasattr(s.c,'T') else s.c.P);s.cute=None;s.campi=[]
    # ---- servizi
    def petto(s):
        """la stoffa e il cuoio passano tesi: niente dettagli del petto; nelle donne il busto fa ponte"""
        c=s.c;P=c.P.copy();busto=c.W[:,BR].sum(1)<.4;e=grafo(c.Q,len(P));l=np.linalg.norm(P[e[:,0]]-P[e[:,1]],axis=1);fit=np.bincount(e.ravel(),np.repeat(l,2),len(P))/np.maximum(np.bincount(e.ravel(),minlength=len(P)),1)
        punte=[]
        for sg in(1,-1):i=np.where(busto&(P[:,2]>0)&(P[:,0]*sg>.045)&(P[:,0]*sg<.165)&(P[:,1]>1.20)&(P[:,1]<1.42))[0];punte.append(i[np.argsort(fit[i])[:24]])
        m=sm(1.10,1.17,P[:,1])*sm(1.46,1.41,P[:,1])*sm(.215,.180,np.abs(P[:,0]))*sm(-.03,.01,P[:,2])*(c.W[:,BR].sum(1)<.4);L=liscia(P,c.Q,20 if s.f else 40,.6);P=P*(1-m[:,None])+L*m[:,None]
        tor=(c.W[:,BR].sum(1)<.3)&(P[:,2]>-.05);ys=np.arange(1.04,1.47,.02);xs=np.linspace(-.24,.24,97);H=np.full((len(ys),len(xs)),-9.)
        for i,y in enumerate(ys):
            q=P[tor&(np.abs(P[:,1]-y)<.013)][:,[0,2]]
            if len(q)<8:continue
            q=q[np.argsort(q[:,0])];h=[]                       # inviluppo superiore: il contorno teso davanti
            for a in q:
                while len(h)>1 and (h[-1][0]-h[-2][0])*(a[1]-h[-2][1])-(h[-1][1]-h[-2][1])*(a[0]-h[-2][0])>=0:h.pop()
                h.append(a)
            h=np.array(h);H[i]=np.interp(xs,h[:,0],h[:,1],left=-9,right=-9)
        from scipy.ndimage import map_coordinates,gaussian_filter1d
        H=gaussian_filter1d(H,1.2,axis=0);z=map_coordinates(H,[(P[:,1]-ys[0])/.02,(P[:,0]+.24)/.005],order=1,mode='nearest');k=m*(.72 if s.f else .55)*(z>-1);P[:,2]=np.where(z>P[:,2],P[:,2]*(1-k)+z*k,P[:,2]);m2=sm(1.02,1.10,P[:,1])*sm(1.47,1.42,P[:,1])*sm(.22,.185,np.abs(P[:,0]))*sm(-.04,0,P[:,2])*busto;P=P*(1-m2[:,None])+liscia(P,c.Q,34,.6)*m2[:,None];
        mo=sm(.96,1.00,P[:,1])*sm(1.16,1.11,P[:,1])*sm(.10,.05,np.abs(P[:,0]))*sm(-.02,.02,P[:,2])*busto;P=P*(1-mo[:,None])+liscia(P,c.Q,60,.6)*mo[:,None]          # e niente ombelico
        for q_ in punte:          # la punta del seno si sostituisce con una superficie tonda, adattata a cio' che la circonda
            a=P[q_].mean(0);d=np.linalg.norm(P-a,axis=1);an=busto&(d>.034)&(d<.064);n=unit(normali(P,c.Q)[an].mean(0));u=unit(np.cross(n,[0,1,0]));w=np.cross(n,u);q=P-a;x,y,h=q@u,q@w,q@n;F=lambda x,y:np.stack([np.ones_like(x),x,y,x*x,x*y,y*y],1);k=np.linalg.lstsq(F(x[an],y[an]),h[an],rcond=None)[0];s_=sm(.052,.030,d)*busto;P=P+n*((F(x,y)@k-h)*s_)[:,None]
        c.P=P;c.N=normali(P,c.Q);c.R=lbs(P,c.W,c.M)
    def stringi(s,p,campo,spess=.0085):
        """dove un capo preme sull'altro, quello sotto si schiaccia sul corpo; e le facce del tutto coperte si tolgono"""
        if not hasattr(p,'R0'):return
        f=campo(p.T0);w=sm(-.022,.012,f)[:,None];p.R=p.R*(1-w)+(p.R0+p.N0*(spess-p.sc0[:,None]))*w;s.nascondi(p,lambda T:campo(p.T0)-.034,('T0','R0','N0','sc0'));p.T=s.aT(p.R,p.W)
    def pesi(s,X,n=6):d,i=s.k.query(X,n);w=1/np.maximum(d,1e-3)**2;w/=w.sum(1,keepdims=True);return np.einsum('vk,vkb->vb',w,s.c.W[i])
    def aT(s,R,W):return lbs_inv(R,W,s.c.M)
    def metti(s,p,mat,vento=0.,orlo=True,usura=0.,spess=.004,chiudi=True,doppio=False):
        """aggiunge il pezzo finito alla figura (dalla posa di riposo torna a quella a T)"""
        p.T=s.aT(p.R,p.W);p.mat=mat;p.vento=np.broadcast_to(np.asarray(vento,float),len(p.T)).copy();p.usura=usura;p.orlo=orlo;p.spess=spess;p.chiudi=chiudi;s.l.append(p);return p
    def coll(s,ultimi=2):return [(s.c.R,s.c.Q)]+[(p.R,p.Q) for p in [q for q in s.l if len(q.R)>1500][-ultimi:]] if ultimi else [(s.c.R,s.c.Q)]
    def anello(s,y,nu,mar=.0,largo=10,strati=True,braccia=False):
        """contorno (convesso) del corpo vestito a quota y nella posa di riposo -> punti (nu,3)"""
        X=[s.c.R[s.tor]]+([p.R[p.W[:,BR].sum(1)<.25] for p in s.l] if strati else []);X=np.concatenate(X);k=np.abs(X[:,1]-y)<.022;X=X[k];cx,cz=(X[:,0].max()+X[:,0].min())/2,(X[:,2].max()+X[:,2].min())/2;a=np.arctan2(X[:,0]-cx,X[:,2]-cz);r=np.hypot(X[:,0]-cx,X[:,2]-cz);t=np.arange(nu)*2*np.pi/nu;d=np.abs((a[None]-t[:,None]+np.pi)%(2*np.pi)-np.pi);q=np.where(d<np.radians(75),r[None]*np.cos(d),0)
        h=q.max(1)     # funzione d'appoggio: il contorno teso, come una cintura
        dt=2*np.pi/nu;h1=(np.roll(h,-1)-np.roll(h,1))/(2*dt);x=h*np.sin(t)+h1*np.cos(t);z=h*np.cos(t)-h1*np.sin(t);P=np.stack([x,np.zeros(nu),z],1);P=P+unit(P)*mar;f=np.ones(9)/9
        for i in(0,2):P[:,i]=np.convolve(np.r_[P[-4:,i],P[:,i],P[:4,i]],f,'valid')
        return P+[cx,y,cz]
    def griglia(s,P,chiuso=True,nome='',u=None,v=None):
        """P: (nv,nu,3) in posa di riposo -> Pezzo"""
        nv,nu=P.shape[:2];R=P.reshape(-1,3);j,i=np.meshgrid(np.arange(nv-1),np.arange(nu if chiuso else nu-1),indexing='ij');j,i=j.ravel(),i.ravel();a=j*nu+i;b=j*nu+(i+1)%nu;Q=np.stack([a,a+nu,b+nu,b],1);n=normali(R,Q)
        c=R.mean(0);
        if np.median(((R-[c[0],0,c[2]])*[1,0,1]*n).sum(1))<0:Q=Q[:,::-1]
        L=np.linalg.norm(np.diff(P,axis=0),axis=2).mean(1);vv=np.concatenate([[0],np.cumsum(L)]) if v is None else v;cir=np.linalg.norm(np.roll(P,-1,1)-P,axis=2).sum(1).max() if chiuso else np.linalg.norm(np.diff(P,axis=1),axis=2).sum(1).max()
        nU=nu+1 if chiuso else nu;uu=np.linspace(0,cir,nU);U=np.stack([np.tile(uu,nv),-np.repeat(vv,nU)],1);a=j*nU+i;UQ=np.stack([a,a+nU,a+nU+1,a+1],1)
        if (Q[0,0]!=0 or Q[0,1]!=nu):UQ=UQ[:,::-1]
        return Pezzo(R,R,Q,s.pesi(R),U,UQ,nome)
    # ---- tagli
    def camicia(s,mat='lino2',polso=.660,collo=1.500,fondo=.93,largo=(.05,.15),sboffo=0.,scosta=.011,scollo=0.,giri=46,rimbocca=None):
        cam=lambda T:np.minimum.reduce([collo-T[:,1]-(T[:,2]+.03)*(.55+scollo)-scollo*.04+np.clip(np.abs(T[:,0])-.085,0,1)*2,polso-np.abs(T[:,0]),T[:,1]-fondo]);sc=lambda T:scosta+sboffo*np.sin(np.clip((np.abs(T[:,0])-.20)/(polso-.20),0,1)*np.pi)
        s.campi.append(cam);p=ritaglio(s.c,cam,sc,0,'camicia');p.R0=p.R.copy();p.T0=p.T.copy();p.N0=normali(p.R,p.Q);p.sc0=np.broadcast_to(sc(p.T),len(p.T)).copy();ax=np.abs(p.T[:,0]);b=cam(p.T);pin=np.maximum.reduce([sm(polso-.022,polso-.004,ax),sm(.030,.008,collo-p.T[:,1]-(p.T[:,2]+.03)*(.55+scollo)-scollo*.04),sm(1.075,1.06,p.T[:,1])*(ax<.25)]);simula(p,pin,s.coll(),giri,piega=1.6,massa=.22,allarga=largo[0]+(largo[1]-largo[0])*sm(.21,.32,ax));s.metti(p,mat);return p
    def calzoni(s,mat='lana3',orlo=.37,largo=.10,scosta=.013,giri=40,vita=1.09):
        cam=lambda T:np.minimum(vita-T[:,1],T[:,1]-orlo);cam2=lambda T:np.minimum(cam(T),.23-np.abs(T[:,0]));p=ritaglio(s.c,cam2,scosta,0,'calzoni');y=p.T[:,1];pin=np.maximum(sm(orlo+.03,orlo+.008,y),sm(.99,1.03,y))
        if largo:simula(p,pin,s.coll(3),giri,piega=2.6,massa=.35,allarga=largo*(.35+.65*sm(orlo,orlo+.22,y)))
        s.metti(p,mat);return p
    def farsetto(s,mat='cuo1',fondo=.95,spalla=.170,collo=1.495,apertura=.0,scolv=.0,scosta=.020,manica=None,sim=None,largo=-.03,giri=22,nome='farsetto',sotto=None):
        """giacca senza maniche (o con manica fino a 'manica'); apertura: mezza larghezza davanti in vita, scolv: quanto scende la scollatura a V"""
        lim=manica or spalla
        def cam(T):
            ax=np.abs(T[:,0]);l=[collo-T[:,1]-(T[:,2]+.03)*.55+np.clip(ax-.075,0,1)*2,lim-ax+(0 if manica else (T[:,1]-1.40)*.10),T[:,1]-fondo]
            if scolv or apertura:
                v=apertura+np.clip(T[:,1]-(collo-scolv),0,1)*.42;d=(ax-v)*.92
                if not apertura:gi=(collo-scolv)-T[:,1];d=np.where(gi>0,np.hypot(ax,gi),d)       # sotto la punta della V la stoffa e' chiusa
                l.append(np.where(T[:,2]>-.02,d,1.))
            return np.minimum.reduce(l)
        s.campi.append(cam)
        if sotto is not None:s.stringi(sotto,cam)
        p=ritaglio(s.c,cam,scosta,0,nome);p.R0=p.R.copy();p.T0=p.T.copy();p.N0=normali(p.R,p.Q);p.sc0=np.full(len(p.T),scosta);b=np.concatenate(bordi(p.Q));fe=np.isin(np.arange(len(p.T)),b);k=sm(.30,.20,np.abs(p.T[:,0]))[:,None];L=liscia(p.T,p.Q,5,.6,fe);p.T=p.T*(1-k)+np.where(np.abs(L[:,2:3])>np.abs(p.T[:,2:3])-.004,L,L*[1,1,0]+p.T*[0,0,1]*.5+L*[0,0,1]*.5)*k;p.R=lbs(p.T,p.W,s.c.M)
        if sim:
            b=np.concatenate(bordi(p.Q));pin=np.zeros(len(p.T));y=p.T[:,1];pin=np.maximum(sm(1.03,1.0,y)*(np.abs(p.T[:,0])<.25),sm(1.43,1.47,y)*(np.abs(p.T[:,0])<.16))
            if manica:pin=np.maximum(pin,sm(manica-.02,manica-.004,np.abs(p.T[:,0])))
            pin[b]=1.
            simula(p,pin,s.coll(),giri,piega=4.,massa=.4,allarga=largo)
        fuori(p,s.coll(2),.0045 if not sim else .003,3 if not sim else 1);s.metti(p,mat);return p
    def gonnella(s,mat='lana1',y0=1.075,y1=.62,orlo=.33,nu=150,nv=44,pieghe=17,amp=.022,giri=60,piega=1.4,vento=.7,apri=0.,mar=.004,fronte=1.,ell=.86,massa=.35,seme=0):
        """gonna o falda dalla vita all'orlo; orlo: raggio in fondo; apri: gradi di apertura davanti"""
        A=s.anello(y0,nu,mar);c=A.mean(0);d=A-c;d[:,1]=0;r0=np.linalg.norm(d,axis=1);u=d/r0[:,None];t=np.arange(nu)*2*np.pi/nu;rg=np.random.default_rng(seme);fa=rg.uniform(0,6.28,4);Vv=np.linspace(0,1,nv);P=np.zeros((nv,nu,3))
        for j,v in enumerate(Vv):
            r1=orlo*np.sqrt((np.sin(t))**2+(ell*np.cos(t))**2);k=v**.8;r=r0*(1-k)+np.maximum(r1,r0)*k+amp*sm(0,.35,v)*(np.cos(t*pieghe+fa[0])+.5*np.cos(t*(pieghe*.62//1)+fa[1]));P[j]=c+u*r[:,None];P[j,:,1]=y0+(y1-y0)*v
        if apri:
            o=np.radians(apri);m=nu;tt=o+(2*np.pi-2*o)*np.linspace(0,1,m);idx=tt/(2*np.pi)*nu;i0=np.floor(idx).astype(int)%nu;f=(idx-np.floor(idx))[None,:,None];P=P[:,i0]*(1-f)+P[:,(i0+1)%nu]*f
        p=s.griglia(P,not apri,'gonnella');v=np.repeat(Vv,P.shape[1]);pin=sm(.045,.012,v);simula(p,pin,s.coll(),giri,piega=piega,massa=massa,tens=14.,allarga=0.);p.W=s.pesi_gonna(p.R);s.metti(p,mat,vento*sm(.25,1.,v)**1.3);return p
    def pesi_gonna(s,R):
        y=R[:,1];x=R[:,0];side=np.clip(.5+x/.26,0,1);side=side*side*(3-2*side);t=sm(1.04,.60,y)*.82;W=np.zeros((len(R),NB));W[:,IX['pelvis']]=1-t;k=sm(.58,.24,y)*.45;W[:,IX['thigh_l']]=t*side*(1-k);W[:,IX['thigh_r']]=t*(1-side)*(1-k);W[:,IX['calf_l']]=t*side*k;W[:,IX['calf_r']]=t*(1-side)*k;return W
    def grembiule(s,mat='lino3',y0=1.06,y1=.44,mezzo=.20,giri=45,pettorina=False):
        nu,nv=44,54;A=s.anello(y0,360,.006);a=np.linspace(-1,1,nu)*np.degrees(1)*1.;P=np.zeros((nv,nu,3));ang=(np.linspace(-58,58,nu)).astype(int)%360;b=A[ang]
        for j,v in enumerate(np.linspace(0,1,nv)):P[j]=b;P[j,:,1]=y0+(y1-y0)*v;P[j,:,2]+=.24*v**.8;P[j,:,0]*=1+.15*v
        p=s.griglia(P,False,'grembiule');v=np.repeat(np.linspace(0,1,nv),nu);n=normali(p.R,p.Q)
        if np.median(n[:,2])<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
        simula(p,sm(.10,.05,v),s.coll(3),giri,piega=2.4,massa=.3,allarga=.0);fuori(p,s.coll(3)[1:],.007,3);p.W=s.pesi_gonna(p.R);s.metti(p,mat,.6*sm(.3,1,v));return p
    def cintura(s,mat='cuoio',y=1.055,h=.046,sp=.005,fib=True,coda=.16,borsa=False,mar=.002,pend=0.):
        nu=96;A=s.anello(y,nu,mar);A[:,1]+=pend*np.cos(np.arange(nu)*2*np.pi/nu-.6);c=A.mean(0);n=A-c;n[:,1]=0;n=unit(n);pr=[(-h/2,0),(-h/2+.003,sp),(h/2-.003,sp),(h/2,0)];P=np.stack([A+[0,a,0]+n*b for a,b in pr[::-1]]);p=s.griglia(P,True,'cintura');W=np.zeros((len(p.R),NB));W[:,IX['pelvis']]=.6;W[:,IX['spine_01']]=.4;p.W=W;s.metti(p,mat,0,False,.5,0,False);f=A[0]+n[0]*(sp+.001)
        if fib:
            q=[];w_,h_=.030,h*.66
            for a in np.linspace(0,2*np.pi,25)[:-1]:e=(abs(math.cos(a))**4+abs(math.sin(a))**4)**-.25;q.append((w_*e*math.cos(a),h_*e*math.sin(a)))
            s.tubetto([f+[x,y_,.004-abs(x)*.12] for x,y_ in q],.0042,'fibbia',W[0],True);s.tubetto([f+[-w_,0,.005],f+[0,0,.008],f+[w_*1.05,0,.005]],.0028,'fibbia',W[0])
        if coda:       # la punta che avanza pende di lato
            m=8;k=(np.arange(m)*coda/m);b=A[6]+n[6]*(sp+.003);P=np.stack([np.stack([b+[-.016+.003*math.sin(i*.8),-x,.003*math.sin(i*1.3)],b+[.016+.003*math.sin(i*.8),-x,.003*math.sin(i*1.3)]]) for i,x in enumerate(k)]);p=s.griglia(P,False,'coda');p.W=np.repeat(W[:1],len(p.R),0);s.metti(p,mat,.15,False,.5)
        if borsa:s.scarsella(A[int(nu*borsa)],n[int(nu*borsa)],W[0])
        return p
    def scarsella(s,b,n,w,mat='cuoio'):
        """borsa di cuoio appesa alla cintura"""
        t=np.cross([0,1,0],n);nu=28;P=[]
        for y,a,d in((.012,.035,.004),(0,.050,.016),(-.03,.058,.028),(-.075,.066,.036),(-.115,.060,.032),(-.135,.040,.018),(-.138,.004,.003)):
            q=[]
            for th in np.linspace(0,2*np.pi,nu,endpoint=False):e=(abs(math.cos(th))**3+abs(math.sin(th))**3)**(-1/3);q.append(b+n*(.022+d*e*math.cos(th)*1.0+.006)+t*(a*e*math.sin(th))+np.array([0,y,0]))
            P.append(q)
        p=s.griglia(A3(P),True,'borsa');p.W=np.repeat(w[None],len(p.R),0);s.metti(p,mat,0,False,.7);o=b+n*.034;q=[];
        for v in np.linspace(0,1,7):q.append([o+n*(.030*math.sin(v*2.2)+.004)+t*(.056*x*(1-.35*v**4))+np.array([0,.014-.085*v+.0*abs(x),0]) for x in np.linspace(-1,1,12)])
        p=s.griglia(A3(q),False,'patta');k=normali(p.R,p.Q)
        if np.median(k@n)<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
        p.W=np.repeat(w[None],len(p.R),0);s.metti(p,mat,0,True,.7);s.tubetto([o+n*.040+[0,-.066,0],o+n*.040+[0,-.082,0]],.006,'fibbia',w)
    def tubetto(s,pts,r,mat,w=None,chiuso=False,seg=7,usura=0.):
        P=A3(pts);n=len(P);d=np.roll(P,-1,0)-np.roll(P,1,0) if chiuso else np.gradient(P,axis=0);d=unit(d);a=np.array([0,1.,0]) if abs(d[:,1]).mean()<.8 else np.array([1.,0,0]);x=unit(np.cross(d,a));y=np.cross(d,x);t=np.arange(seg)*2*np.pi/seg;G=np.stack([P+(x*math.cos(k)+y*math.sin(k))*r for k in t],1);G=np.concatenate([G,G[:1]]) if chiuso else G;p=s.griglia(G,True,'tubo')
        c=np.repeat(np.concatenate([P,P[:1]]) if chiuso else P,seg,0);
        if np.median(((p.R-c)*normali(p.R,p.Q)).sum(1))<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
        p.W=s.pesi(p.R) if w is None else np.repeat(w[None],len(p.R),0);s.metti(p,mat,0,False,usura,0,False);return p
    def stivali(s,mat='cuoio',alto=.40,risvolto=.0,scosta=.012,suola=True,crespe=1.):
        """scarpa o stivale a sezioni orizzontali: ogni sezione e' il contorno teso del piede"""
        W0=s.c.W;leg=W0[:,[IX[n] for n in('foot_l','ball_l','calf_l','foot_r','ball_r','calf_r','thigh_l','thigh_r')]].sum(1)>.6;nu=60
        ys=np.concatenate([[.016,.026,.036,.047,.058,.069,.080,.091,.102,.114,.127,.142,.160,.180],np.arange(.205,alto-.012,.026),[alto]]);ys=ys[ys<=alto+1e-6];t=np.arange(nu)*2*np.pi/nu
        for sg,l in((1,'l'),(-1,'r')):
            X=s.c.P[leg&(s.c.P[:,0]*sg>0)&(s.c.P[:,1]<alto+.06)];P=np.zeros((len(ys),nu,3));C=[];cx0=X[X[:,1]<.03]
            for k,y in enumerate(ys):
                q=X[np.abs(X[:,1]-y)<(.012 if y<.13 else .016)];c=np.array([(q[:,0].max()+q[:,0].min())/2,(q[:,2].max()+q[:,2].min())/2]);C.append(c);d=q[:,[0,2]]-c;h=(d[:,0][None]*np.sin(t)[:,None]+d[:,1][None]*np.cos(t)[:,None]).max(1);P[k,:,1]=h
            C=np.array(C);H=P[:,:,1].copy()
            for _ in range(3):H[1:-1]=H[1:-1]*.5+(H[:-2]+H[2:])*.25;C[1:-1]=C[1:-1]*.5+(C[:-2]+C[2:])*.25
            f=np.ones(5)/5;dt=2*np.pi/nu;r=random_(sg);puls=[]
            for k,y in enumerate(ys):
                h=np.convolve(np.r_[H[k,-2:],H[k],H[k,:2]],f,'valid');h1=(np.roll(h,-1)-np.roll(h,1))/(2*dt);x=h*np.sin(t)+h1*np.cos(t);z=h*np.cos(t)-h1*np.sin(t);n=np.stack([np.sin(t),np.cos(t)],1);g=scosta+(.004 if y<.05 else 0)+.006*sm(.05,.03,y)*sm(-.2,1,np.cos(t))+.0035*crespe*np.sin(y*105+np.sin(t*2+sg)*1.5)*sm(.09,.13,y)*sm(.34,.22,y);P[k]=np.stack([C[k,0]+x+n[:,0]*g,np.full(nu,y),C[k,1]+z+n[:,1]*g],1)
            P[-1,:,1]+=.012*np.cos(t)     # il bordo sale un poco davanti
            p=s.griglia(P[::-1],True,'stivale');k0=np.repeat(P[::-1].mean(1),nu,0)
            if np.median(((p.R-k0)*normali(p.R,p.Q)*[1,0,1]).sum(1))<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
            y,z=p.R[:,1],p.R[:,2];cz=C[0,1];W=np.zeros((len(p.R),NB));a=sm(.055,.135,y);b=sm(cz+.035,cz+.085,z)*(1-a);W[:,IX['calf_'+l]]=a;W[:,IX['ball_'+l]]=b;W[:,IX['foot_'+l]]=1-a-b;p.W=W;p.R=lbs(p.R,W,s.c.M);s.metti(p,mat,0,True,.9)
            if suola:
                B=P[0];c=np.array([C[0,0],0,C[0,1]]);ta=sm(cz-.035,cz-.060,B[:,2]);v=lambda k,y:np.stack([c[0]+(B[:,0]-c[0])*k,y,c[2]+(B[:,2]-c[2])*k],1);G=np.stack([v(.96,np.full(nu,.024)),v(1.022,np.full(nu,.021)),v(1.022,.008*(1-ta)+.0*ta),v(.985,.006*(1-ta)),v(.5,.007*(1-ta)),v(.02,.007*(1-ta))]);q=s.griglia(G,True,'suola');k0=np.array([c[0],.012,c[2]])
                if np.median(((q.R-k0)*normali(q.R,q.Q)).sum(1))<0:q.Q=q.Q[:,::-1];q.UQ=q.UQ[:,::-1]
                b=sm(cz+.035,cz+.085,q.R[:,2]);W=np.zeros((len(q.R),NB));W[:,IX['ball_'+l]]=b;W[:,IX['foot_'+l]]=1-b;q.W=W;q.R=lbs(q.R,W,s.c.M);s.metti(q,'cuoioN',0,False,1.,0,False)
            if risvolto:
                k=np.flatnonzero(ys>=alto-risvolto-1e-6);G=[];
                for e,q_ in enumerate(np.linspace(1,0,6)):y=alto-risvolto*(1-q_);base=np.stack([np.interp(y,ys,P[:,i,a]) for a in(0,2) for i in range(nu)]).reshape(2,nu).T;n=unit(base-C[-1]);G.append(np.stack([base[:,0]+n[:,0]*(.005+.010*math.sin(q_*1.6)),np.full(nu,y)+.012*np.cos(t)*1.0+.004,base[:,1]+n[:,1]*(.005+.010*math.sin(q_*1.6))],1))
                q=s.griglia(A3(G),True,'risvolto');k0=np.repeat(A3(G).mean(1),nu,0)
                if np.median(((q.R-k0)*normali(q.R,q.Q)).sum(1))<0:q.Q=q.Q[:,::-1];q.UQ=q.UQ[:,::-1]
                W=np.zeros((len(q.R),NB));W[:,IX['calf_'+l]]=1;q.W=W;q.R=lbs(q.R,W,s.c.M);s.metti(q,mat,0,True,.8)
        if alto>.2:                # sotto lo stivale i calzoni non servono: chi li mette dopo li taglia li'
            s.alto=alto
    def bracciali(s,mat='cuoio',a=.500,b=.655,scosta=.017,lacci=True,sotto=()):
        for q in sotto:s.stringi(q,lambda T:np.minimum(np.abs(T[:,0])-a,b-np.abs(T[:,0]))-.004)
        for sg in(1,-1):
            p=ritaglio(s.c,lambda T:np.minimum(T[:,0]*sg-a,b-T[:,0]*sg),lambda T:scosta-.006*sm(a,b,T[:,0]*sg),0,'bracciale');s.metti(p,mat,0,True,.8)
    def guanti(s,mat='cuoioN',da=.650,scosta=.0030):p=ritaglio(s.c,lambda T:np.abs(T[:,0])-da,lambda T:scosta+.010*sm(.70,.655,np.abs(T[:,0])),0,'guanti');s.metti(p,mat,0,True,.7);return p
    def mantellina(s,mat='lana3',r1=.36,y0=1.500,giri=60,nu=132,nv=34,collo=.094,vento=.35,piega=2.):
        """cappa corta che cade sulle spalle"""
        n=s.c.R[(np.abs(s.c.P[:,1]-1.52)<.02)&(np.abs(s.c.P[:,0])<.09)];c=(n.max(0)+n.min(0))/2;t=np.arange(nu)*2*np.pi/nu;P=np.zeros((nv,nu,3))
        for j,v in enumerate(np.linspace(0,1,nv)):r=collo+(r1-collo)*v;P[j]=np.stack([c[0]+r*1.08*np.sin(t),y0+.016-.05*v**2-.032*np.cos(t)*(1-.5*v)+.010*np.cos(t*9)*v,c[2]+r*np.cos(t)*.92],1)
        p=s.griglia(P,True,'mantellina');v=np.repeat(np.linspace(0,1,nv),nu);simula(p,sm(.10,.03,v),s.coll(4),giri,piega=piega,massa=.45,allarga=0.);fuori(p,s.coll(4),.006,2);p.W=s.pesi_spalle(p.R);s.metti(p,mat,vento*sm(.5,1,v));return p
    def pesi_spalle(s,R):
        W=s.pesi(R,10);b=W[:,BR].sum(1);k=np.where(b>.45,.45/np.maximum(b,1e-6),1.);X=W.copy();X[:,BR]*=k[:,None];X[:,IX['spine_03']]+=1-X.sum(1);return X
    def mantello(s,mat='lana3',y1=.16,gradi=205,r=.30,giri=80,nu=92,nv=92,vento=1.,piega=1.8,y0=1.515,orlo=.42):
        """mantello lungo appuntato sulle spalle"""
        n=s.c.R[(np.abs(s.c.P[:,1]-1.50)<.02)&(np.abs(s.c.P[:,0])<.10)];c=(n.max(0)+n.min(0))/2;t=np.radians(np.linspace(180-gradi/2,180+gradi/2,nu));P=np.zeros((nv,nu,3));L=np.linspace(0,1,nv);sp=.24
        for j,v in enumerate(L):
            if v<.16:q=v/.16;rr=.095+(r-.095)*q;y=y0+.02-.03*q**2
            else:q=(v-.16)/.84;rr=r+(orlo-r)*q;y=y0-.012+(y1-y0+.012)*q
            P[j]=np.stack([c[0]+rr*1.12*np.sin(t),y+0*t,c[2]-.01+rr*np.cos(t)+.016*np.cos(t*13)*sm(.1,.4,v)],1)
        p=s.griglia(P,False,'mantello');v=np.repeat(L,nu);simula(p,sm(.05,.018,v),s.coll(5),giri,piega=piega,massa=.5,allarga=0.,tens=16.);fuori(p,s.coll(5)[1:],.006,2);W=s.pesi_spalle(p.R);k=sm(1.38,.95,p.R[:,1])[:,None];Z=np.zeros_like(W);Z[:,IX['spine_03']]=.35;Z[:,IX['pelvis']]=.65;p.W=W*(1-k)+Z*k;s.metti(p,mat,vento*sm(.15,1,v)**1.2);return p
    def maniche(s,mat='vell1',da=.17,a=.640,largo=.115,giri=70,piega=1.6,vento=.5,fodera=None):
        """maniche larghe da mago: tubi svasati che pendono"""
        for sg in(1,-1):
            nu,nv=72,54;sp=PJ[IX['upperarm_l']]*[sg,1,1];P=np.zeros((nv,nu,3));t=np.arange(nu)*2*np.pi/nu;L=np.linspace(0,1,nv)
            for j,v in enumerate(L):x=da+(a-da)*v;r=.072+largo*np.clip(v-.12,0,1)**1.35;P[j]=np.stack([np.full(nu,sg*x)-sg*.02*np.cos(t)*0,sp[1]+r*np.cos(t)-(.35*r*sm(.2,1,v)),sp[2]-.004+r*.92*np.sin(t)],1)
            T=P.reshape(-1,3);d,i=s.kt.query(np.c_[np.clip(np.abs(T[:,0]),.10,.66)*sg,np.full(len(T),sp[1]),np.full(len(T),sp[2])],8);W=s.c.W[i].mean(1);k=[IX[n+('_l' if sg>0 else '_r')] for n in('upperarm','lowerarm')];x=np.abs(T[:,0]);W=np.zeros((len(T),NB));e=sm(.36,.52,x);b=sm(.12,.23,x);W[:,k[0]]=b*(1-e);W[:,k[1]]=b*e;W[:,IX['clavicle_'+('l' if sg>0 else 'r')]]=(1-b)*.4;W[:,IX['spine_03']]=(1-b)*.6
            R=lbs(T,W,s.c.M);p=s.griglia(R.reshape(nv,nu,3),True,'manica');p.R=R;N=normali(R,p.Q);ce=np.repeat(R.reshape(nv,nu,3).mean(1),nu,0)
            if np.median(((R-ce)*N).sum(1))<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
            p.W=W;v=np.repeat(L,nu);simula(p,sm(.10,.03,v),s.coll(2),giri,piega=piega,massa=.32,allarga=0.);s.metti(p,mat,vento*sm(.45,1,v))
    def colletto(s,mat='lana1',h=.036,mar=.010,y=1.506,apri=24):
        n=s.c.R[(np.abs(s.c.P[:,1]-(y+.028))<.012)&(np.abs(s.c.P[:,0])<.072)&(s.c.W[:,IX['Head']]<.6)];c=(n.max(0)+n.min(0))/2;rx,rz=(n[:,0].max()-n[:,0].min())/2+mar,(n[:,2].max()-n[:,2].min())/2+mar;t=np.radians(np.linspace(apri,360-apri,56));P=np.stack([np.stack([c[0]+(rx+.004*v)*np.sin(t),y-.012+h*v+.014*np.cos(t+np.pi)*1.-.010*0*t,c[2]+(rz+.004*v)*np.cos(t)],1) for v in np.linspace(1,0,6)]);p=s.griglia(P,False,'colletto');N=normali(p.R,p.Q);
        if np.median(((p.R-c)*N).sum(1))<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
        p.W=s.pesi(p.R);s.metti(p,mat,0,True,.2);return p
    def scaldacollo(s,mat='lana3',giri=26,r=.150,h=.20,piega=2.5):
        """cappuccio abbassato: un rotolo morbido attorno al collo, che dietro si apre in una borsa di stoffa"""
        n=s.c.R[(np.abs(s.c.P[:,1]-1.50)<.02)&(np.abs(s.c.P[:,0])<.10)];c=(n.max(0)+n.min(0))/2;nu,nv=132,40;t=np.arange(nu)*2*np.pi/nu;L=np.linspace(0,1,nv);rg=np.random.default_rng(int(r*1e4)+len(s.l));fa=rg.uniform(0,6.28,4);P=np.zeros((nv,nu,3));die=.5-.5*np.cos(t);dav=np.exp(-((t-np.pi)%(2*np.pi)-np.pi)**2/.30);dav=np.exp(-np.minimum(t,2*np.pi-t)**2/.32)
        rr=np.interp(L,[0,.10,.24,.42,.60,.80,1],[.066,.074,.098,.126,.150,.176,.205]);yy=np.interp(L,[0,.10,.24,.42,.60,.80,1],[1.500,1.528,1.546,1.536,1.508,1.478,1.452])
        from scipy.ndimage import gaussian_filter1d as gf;rr,yy=gf(rr,1.6,mode='nearest'),gf(yy,1.6,mode='nearest')
        for j,v in enumerate(L):
            k=sm(.15,.95,v);on=.010*np.sin(3*t+fa[0]+v*5)+.007*np.sin(5*t+fa[1]-v*7)+.004*np.sin(9*t+fa[2]+v*9);ra=rr[j]*(1+.16*die*k)+on*sm(.08,.5,v);y=yy[j]-.030*np.cos(t)*(1-.3*k)-.040*dav*k-.055*die**3*k+.006*np.sin(4*t+fa[3]+v*8)*k;P[j]=np.stack([c[0]+ra*1.10*np.sin(t),y,c[2]-.006+ra*np.cos(t)*(1.0-.05*k)],1)
        p=s.griglia(P,True,'scaldacollo');v=np.repeat(L,nu);simula(p,sm(.16,.06,v),s.coll(3),giri,piega=piega*2,massa=.35,allarga=0.,tens=14.);fuori(p,s.coll(3),.005,2);p.W=s.pesi_spalle(p.R);s.metti(p,mat,.1);return p
    def cappuccio(s,mat='vell1',giri=55,piega=2.2):
        """cappuccio alzato, con dentro solo buio: e' chi gioca"""
        h=s.c.R[(s.c.R[:,1]>1.60)&(np.abs(s.c.R[:,0])<.12)];a,b=h.min(0),h.max(0);cx=(a[0]+b[0])/2;cz=(a[2]+b[2])/2-.010;top=b[1]+.030;rx,rz=(b[0]-a[0])/2+.026,(b[2]-a[2])/2+.030;y0=1.475;nu,nv=108,64;P=np.zeros((nv,nu,3));L=np.linspace(0,1,nv);cu=top-.125;oy=s.c.occhi[:,1].mean()
        for j,v in enumerate(L):
            y=y0+(top-y0)*np.sin(v*np.pi/2)**.92 if v>0 else y0;k=np.sqrt(np.clip(1-(np.clip(y-cu,0,None)/(top-cu+1e-6))**2,0,1));col=sm(1.66,1.475,y);X=(rx+.085*col)*k;Z=(rz+.030*col)*k;ap=np.radians(47)*sm(1.50,1.60,y)*np.sqrt(np.clip(1-(np.clip(y-(oy-.045),0,None)/.105)**2,0,1));t=np.linspace(ap,2*np.pi-ap,nu);bo=np.exp(-((np.minimum(t-ap,2*np.pi-ap-t))/.22)**2)*sm(1.52,1.62,y)*k
            P[j]=np.stack([cx+(X+.006*np.cos(t*9)*k)*np.sin(t)*(1+.05*bo),y+.020*bo*k,cz-.018*col+Z*np.cos(t)+.050*bo],1)
        p=s.griglia(P,False,'cappuccio');v=np.repeat(L,nu);i=np.tile(np.arange(nu),nv);ed=np.minimum(i,nu-1-i);yy=p.R[:,1];pin=np.maximum(sm(.10,.03,v),sm(top-.125,top-.070,yy));simula(p,pin,s.coll(4),giri,piega=piega,massa=.45,allarga=.02,tens=14.);W=s.pesi_spalle(p.R);k=sm(1.52,1.64,p.R[:,1])[:,None];Z=np.zeros_like(W);Z[:,IX['Head']]=.8;Z[:,IX['neck_01']]=.2;p.W=W*(1-k)+Z*k;s.metti(p,mat,.10)
        nu,nv=28,18;t,u=np.meshgrid(np.arange(nu)*2*np.pi/nu,np.linspace(.02,.98,nv)*np.pi);H=(top-.050+1.55)/2;E=np.stack([cx+(rx-.026)*np.sin(u)*np.sin(t),H+(top-.050-1.55)/2*np.cos(u),cz-.012+(rz-.034)*np.sin(u)*np.cos(t)],-1);q=s.griglia(E,True,'buio');q.W=np.zeros_like(q.W);q.W[:,IX['Head']]=1;s.metti(q,'buio',0,False,0,0,False);return p
    def bottoni(s,xy,mat='fibbia',r=.0085,z=None):
        """bottoni o borchie lungo una linea: (x, y) in posa a T, appoggiati al vestito piu' esterno"""
        X=np.concatenate([p.T for p in s.l if len(p.T)>1500]);W=np.concatenate([p.W for p in s.l if len(p.T)>1500]);k=X[:,2]>-.02
        for x,y in xy:
            d=np.hypot(X[k][:,0]-x,X[k][:,1]-y);q=np.argsort(d)[:14];i=q[np.argmax(X[k][q][:,2])];o=X[k][i];w=W[k][i];t=np.arange(9)*2*np.pi/9;P=np.stack([np.stack([x+r*a*np.sin(t),y+r*a*np.cos(t),np.full(9,o[2]+b)],1) for a,b in((1.,-.002),(1.,.003),(.7,.0055),(0.,.006))]);p=s.griglia(P,True,'bottone');n=normali(p.R,p.Q)
            if np.median(n[:,2])<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
            p.W=np.repeat(w[None],len(p.R),0);p.R=lbs(p.R,p.W,s.c.M);s.metti(p,mat,0,False,0,0,False)
    def lacci(s,y0,y1,n,mezzo=.022,mat='filo'):
        """stringhe incrociate sul davanti"""
        X=np.concatenate([p.T for p in s.l if len(p.T)>1500]);W=np.concatenate([p.W for p in s.l if len(p.T)>1500]);k=X[:,2]>-.02;X,W=X[k],W[k]
        def su(x,y):d=np.hypot(X[:,0]-x,X[:,1]-y);q=np.argsort(d)[:10];return np.array([x,y,X[q][:,2].max()+.004]),W[q[0]]
        ys=np.linspace(y0,y1,n)
        for a,b in zip(ys,ys[1:]):
            for sg in(1,-1):p0,w=su(-sg*mezzo,a);p1,_=su(sg*mezzo,b);m=(p0+p1)/2+[0,0,.004+.002*(sg>0)];q=s.tubetto(lbs(np.stack([p0,m,p1]),np.repeat(w[None],3,0),s.c.M),.0024,mat,w,False,5)
    def tracolla(s,mat='cuoio',h=.042,lato=1):
        """cinghia a tracolla"""
        n=80;a=np.linspace(0,2*np.pi,n,endpoint=False);X=np.concatenate([s.c.R[s.tor]]+[p.R[p.W[:,BR].sum(1)<.3] for p in s.l if len(p.R)>1500]);c=np.array([0,1.24,X[:,2].mean()]);ax=unit(A3([lato*.62,.78,0.]));bx=np.array([0,0,1.]);nn=np.cross(ax,bx);d=(X-c)@nn;k=np.abs(d)<.03;Y=X[k]-c;u,v=Y@ax,Y@bx;ang=np.arctan2(u,v);r=np.hypot(u,v);R=[]
        for t in a:e=np.abs((ang-t+np.pi)%(2*np.pi)-np.pi);q=e<.35;R.append((r[q]*np.cos(e[q])).max() if q.any() else .2)
        R=np.array(R);R=np.convolve(np.r_[R[-3:],R,R[:3]],np.ones(7)/7,'valid')+.006;o=c+np.outer(np.sin(a)*R,ax)+np.outer(np.cos(a)*R,bx);P=np.stack([o+nn*h/2,o+nn*h*.4+unit(o-c)*.004,o-nn*h*.4+unit(o-c)*.004,o-nn*h/2]);p=s.griglia(P,True,'tracolla');N=normali(p.R,p.Q)
        if np.median(((p.R-c)*N).sum(1))<0:p.Q=p.Q[:,::-1];p.UQ=p.UQ[:,::-1]
        p.W=s.pesi_spalle(p.R);s.metti(p,mat,0,True,.7,.0,False);return p
    def pelle(s,mani=.640,collo=1.44,avambraccio=None,scollo=None):
        """la pelle che si vede: mani (da x>mani), base del collo"""
        def cam(T):
            l=[np.abs(T[:,0])-mani]
            l.append(np.minimum(T[:,1]-(scollo or 1.445),np.minimum(1.515-T[:,1]-(T[:,2]+.03)*.45,.155-np.abs(T[:,0]))))
            g=np.maximum.reduce(l)
            for q in s.campi:g=np.where(np.abs(T[:,0])<.5,np.minimum(g,.030-q(T)),g)
            return g
        P0,Q0,W0=s.c.p0,s.c.q0,s.c.w0/s.c.w0.sum(1,keepdims=True);te=s.c.testa0;vt=np.zeros(len(P0),bool);vt[Q0[~te]]=True;anello=vt[Q0].any(1);k=(cam(P0)[Q0].mean(1)>0)&(~te|anello);af=np.zeros(len(P0));af[Q0[te]]=.007;af[vt]=np.where(af[vt]>0,.0012,0);n0=normali(P0,Q0);R0=lbs(P0,W0,s.c.M);nr=normali(R0,Q0);Q,T,R,W=compatta(Q0[k],P0-n0*af[:,None],R0-nr*af[:,None],W0);UQ,U=compatta(s.c.uq0[k],s.c.u0);p=Pezzo(T,R,Q,W,np.c_[U[:,0],1-U[:,1]],UQ,'pelle');p.mat='cute';p.vento=np.zeros(len(T));p.usura=0;p.orlo=False;p.spess=0;p.chiudi=False;s.l.append(p);return p
    def nascondi(s,p,campo,altri=()):
        """toglie da un pezzo le facce coperte (campo(T) > 0)"""
        k=~(campo(p.T)[p.Q]>0).all(1);v=np.unique(p.Q[k]);ix=np.full(len(p.T),-1);ix[v]=np.arange(len(v));p.Q=ix[p.Q[k]];p.UQ=p.UQ[k];p.T,p.R,p.W,p.vento=p.T[v],p.R[v],p.W[v],p.vento[v]
        for a in altri:setattr(p,a,getattr(p,a)[v])
        return p
# ---------------------------------------------------------------- finitura: orli, spessore, ombra, scrittura
def finisci(f,nome,quota=1.):
    parti=[];t0=time.time()
    for p in f.l:
        if len(p.Q)==0:continue
        N=normali(p.R,p.Q);B=[b for b in bordi(p.Q) if len(b)>5];db=np.full(len(p.R),9.);ar=np.zeros(len(p.R))
        if B:
            X=[];A=[]
            for b in B:q=p.R[b];l=np.linalg.norm(np.roll(q,-1,0)-q,axis=1);X.append(q);A.append(np.concatenate([[0],np.cumsum(l)[:-1]]))
            X=np.concatenate(X);A=np.concatenate(A);d,i=cKDTree(X).query(p.R);db=d;ar=A[i]
        if not p.orlo:db=np.full(len(p.R),9.)
        Q,T,R,W,NN,ve,DB,AR=p.Q,p.T,p.R,p.W,N,p.vento,db,ar;U,UQ=p.U,p.UQ
        if p.chiudi and p.spess and B:         # il bordo si ripiega in dentro: la stoffa ha uno spessore
            for b in B:
                n=len(b);o=len(T);oU=len(U);e=unit(p.R[b]-p.R.mean(0));k=np.arange(n);kk=(k+1)%n;dentro=np.zeros((n,3))
                # verso l'interno del pezzo: media dei vicini non di bordo
                g=grafo(p.Q,len(p.R));isb=np.zeros(len(p.R),bool);isb[b]=True;s_=np.zeros_like(p.R);c_=np.zeros(len(p.R));m=isb[g[:,0]]&~isb[g[:,1]];np.add.at(s_,g[m,0],p.R[g[m,1]]);np.add.at(c_,g[m,0],1);m=isb[g[:,1]]&~isb[g[:,0]];np.add.at(s_,g[m,1],p.R[g[m,0]]);np.add.at(c_,g[m,1],1);dd=np.where(c_[b][:,None]>0,unit(s_[b]/np.maximum(c_[b],1)[:,None]-p.R[b]),0)
                r1=p.R[b]-N[b]*p.spess;r2=r1+dd*.018-N[b]*.002;Rn=np.concatenate([r1,r2]);Wn=np.concatenate([W[b],W[b]]);Tn=lbs_inv(Rn,Wn,f.c.M);R=np.concatenate([R,Rn]);T=np.concatenate([T,Tn]);W=np.concatenate([W,Wn]);NN=np.concatenate([NN,unit(-dd+0*N[b]),-N[b]]);ve=np.concatenate([ve,ve[b],ve[b]]);DB=np.concatenate([DB,np.full(n,.0),np.full(n,.0)]);AR=np.concatenate([AR,AR[b],AR[b]])
                ub=np.zeros((3*n,2));l=np.concatenate([[0],np.cumsum(np.linalg.norm(np.roll(p.R[b],-1,0)-p.R[b],axis=1))[:-1]]);ub[:n]=np.c_[l,0*l];ub[n:2*n]=np.c_[l,0*l+p.spess];ub[2*n:]=np.c_[l,0*l+p.spess+.018];U=np.concatenate([U,ub]);q1=np.stack([b[kk],b[k],o+k,o+kk],1);q2=np.stack([o+kk,o+k,o+n+k,o+n+kk],1);Q=np.concatenate([Q,q1,q2]);UQ=np.concatenate([UQ,np.stack([oU+kk,oU+k,oU+n+k,oU+n+kk],1),np.stack([oU+n+kk,oU+n+k,oU+2*n+k,oU+2*n+kk],1)])
        # un vertice per ogni coppia (posizione, tessitura)
        key=np.stack([Q.ravel(),UQ.ravel()],1);uq,inv=np.unique(key,axis=0,return_inverse=True);inv=inv.reshape(-1,4);v,u=uq.T;I=np.concatenate([inv[:,[0,1,2]],inv[:,[0,2,3]]]);w=W[v];j=np.argsort(-w,1)[:,:4];wj=np.take_along_axis(w,j,1);wj/=np.maximum(wj.sum(1,keepdims=True),1e-9)
        # normali nella posa a T
        NT=normali(T,Q);NT=np.where((np.linalg.norm(NT,axis=1)<.5)[:,None],NN,NT);C=np.zeros((len(v),4));C[:,0]=np.clip(ve[v],0,1);C[:,1]=1;C[:,2]=p.usura;C[:,3]=1;parti.append([p.mat,T[v],NT[v],U[u],np.c_[np.clip(DB[v],0,9.),AR[v]],C,I,j,wj,R[v],NN[v]])
    ombra(parti,f);g={}
    for q in parti:g.setdefault(q[0],[]).append(q)
    fuori=[]
    for m,l in g.items():
        o=0;I=[]
        for q in l:I.append(q[6]+o);o+=len(q[1])
        fuori.append([m]+[np.concatenate([q[i] for q in l]) for i in(1,2,3,4,5)]+[np.concatenate(I)]+[np.concatenate([q[i] for q in l]) for i in(7,8)])
    if quota<1:fuori=[sfoltisci(x,quota) for x in fuori]
    n=scrivi_glb(OUT+nome+'.glb',fuori);print(nome,'triangoli',sum(len(x[6]) for x in fuori),'vertici',sum(len(x[1]) for x in fuori),'KB',n//1024,{x[0]:len(x[6]) for x in fuori},round(time.time()-t0,1),'s',flush=True);return fuori
def ombra(parti,f,camp=48):
    """occlusione ambientale nelle pieghe, calcolata nella posa di riposo"""
    import bpy;bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=camp;sc.cycles.use_denoising=False;w=bpy.data.worlds.new('w');sc.world=w;w.light_settings.distance=.35;P=np.concatenate([q[9]+q[10]*.0015 for q in parti]);o=0;I=[]
    for q in parti:I.append(q[6]+o);o+=len(q[9])
    I=np.concatenate(I);ex=len(P);cp=f.c.R;cq=np.concatenate([f.c.Q[:,[0,1,2]],f.c.Q[:,[0,2,3]]])
    def ogg(P,I,n):m=bpy.data.meshes.new(n);m.from_pydata(np.stack([P[:,0],-P[:,2],P[:,1]],1).tolist(),[],I.tolist());m.shade_smooth();x=bpy.data.objects.new(n,m);sc.collection.objects.link(x);return x
    a=ogg(P,I,'a');b=ogg(cp-f.c.NR*.004,cq,'b');mt=bpy.data.materials.new('m');mt.use_nodes=True;a.data.materials.append(mt);k=a.data.color_attributes.new('ao','FLOAT_COLOR','POINT');a.data.color_attributes.active_color=k;bpy.context.view_layer.objects.active=a;a.select_set(True);sc.render.bake.target='VERTEX_COLORS';bpy.ops.object.bake(type='AO');v=np.zeros(ex*4,np.float32);a.data.color_attributes['ao'].data.foreach_get('color',v);v=v.reshape(-1,4)[:,0];o=0
    for q in parti:
        n=len(q[9]);a_=np.clip(.25+.85*v[o:o+n],0,1);o+=n
        if q[0]=='cute':q[5][:,:3]=(.62*np.clip(.45+.6*a_,0,1))[:,None]
        else:q[5][:,1]=a_
def sfoltisci(x,q):
    m,P,N,U,U2,C,I,j,w=x
    if len(I)<600:return x
    import fast_simplification
    raise NotImplementedError
def scrivi_glb(percorso,parti):
    from personaggi import base as _pb,sk as _psk,m2q
    B=bytearray();acc=[];bv=[]
    def put(a,t,mm=False,tgt=None,norm=False):
        while len(B)%4:B.append(0)
        b=a.tobytes();v={'buffer':0,'byteOffset':len(B),'byteLength':len(b)}
        if tgt:v['target']=tgt
        bv.append(v);B.extend(b);A={'bufferView':len(bv)-1,'componentType':{'float32':5126,'uint32':5125,'uint16':5123,'uint8':5121}[a.dtype.name],'count':a.size if t=='SCALAR' else len(a),'type':t}
        if norm:A['normalized']=True
        if mm:A['min']=[float(x) for x in a.min(0)];A['max']=[float(x) for x in a.max(0)]
        acc.append(A);return len(acc)-1
    n=len(NOMI);nodes=[]
    for i in range(n):
        L=_pb.L[_psk[i]] if PAR[i]>=0 else RW[i];d={'name':NOMI[i],'translation':[float(x) for x in L[:3,3]],'rotation':[float(x) for x in m2q(L[:3,:3])]};ch=[k for k in range(n) if PAR[k]==i]
        if ch:d['children']=ch
        nodes.append(d)
    ib=put(np.linalg.inv(RW).transpose(0,2,1).astype(np.float32).reshape(-1,16),'MAT4');mats=[];pr=[];f=np.float32
    for m,P,N,U,U2,C,I,j,w in parti:
        mats.append({'name':m,'pbrMetallicRoughness':{'baseColorFactor':[1,1,1,1],'metallicFactor':0,'roughnessFactor':.8}});W8=np.round(w*65535).astype(np.uint16)
        pr.append({'attributes':{'POSITION':put(P.astype(f),'VEC3',True,34962),'NORMAL':put(N.astype(f),'VEC3',tgt=34962),'TEXCOORD_0':put(U.astype(f),'VEC2',tgt=34962),'TEXCOORD_1':put(U2.astype(f),'VEC2',tgt=34962),'COLOR_0':put((np.clip(C,0,1)*255+.5).astype(np.uint8),'VEC4',tgt=34962,norm=True),'JOINTS_0':put(j.astype(np.uint8),'VEC4',tgt=34962),'WEIGHTS_0':put(w.astype(f),'VEC4',tgt=34962)},'indices':put(I.astype(np.uint32).ravel(),'SCALAR',tgt=34963),'material':len(mats)-1})
    nodes.append({'name':'corpo','mesh':0,'skin':0});J={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0,n]}],'nodes':nodes,'skins':[{'joints':list(range(n)),'inverseBindMatrices':ib,'skeleton':0}],'meshes':[{'name':'corpo','primitives':pr}],'materials':mats,'accessors':acc,'bufferViews':bv}
    while len(B)%4:B.append(0)
    J['buffers']=[{'byteLength':len(B)}];js=json.dumps(J,separators=(',',':')).encode();js+=b' '*(-len(js)%4);open(percorso,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(B))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(B),0x004E4942)+bytes(B));return len(B)
def copri(f,sotto,sopra,dist=.09,anelli=1):
    """toglie da 'sotto' le facce che non si vedono: da ogni punto partono raggi verso fuori, coperto se 'sopra' li ferma tutti"""
    from mathutils.bvhtree import BVHTree;from mathutils import Vector
    b=BVHTree.FromPolygons([Vector(v) for v in sopra.R],[tuple(int(x) for x in q) for q in sopra.Q]);N=normali(sotto.R,sotto.Q);n=len(N);cop=np.ones(n,bool);u=unit(np.cross(N,[0.,1,.01]));w=np.cross(N,u)
    for a,c in((0,0),(.75,0),(-.75,0),(0,.75),(0,-.75),(.6,.6),(-.6,-.6),(.6,-.6),(-.6,.6)):
        D=unit(N+u*a+w*c)
        for k in np.flatnonzero(cop):
            if b.ray_cast(Vector(sotto.R[k]-D[k]*.012),Vector(D[k]),dist)[0] is None:cop[k]=False
    e=grafo(sotto.Q,n)
    for _ in range(anelli):s=cop.copy();s[e[:,0]]&=cop[e[:,1]];s[e[:,1]]&=cop[e[:,0]];cop=s
    k=~cop[sotto.Q].all(1);v=np.unique(sotto.Q[k]);ix=np.full(n,-1);ix[v]=np.arange(len(v));sotto.Q=ix[sotto.Q[k]];sotto.UQ=sotto.UQ[k];sotto.T,sotto.R,sotto.W,sotto.vento=sotto.T[v],sotto.R[v],sotto.W[v],sotto.vento[v]
    for a in('T0','R0','N0','sc0'):
        if hasattr(sotto,a):setattr(sotto,a,getattr(sotto,a)[v])
def striscia(f,p,mezzo,y0,y1,mat='jac1',alza=.0035,dietro=False):
    """fascia ricamata sul davanti di un pezzo: segue le sue pieghe"""
    T=p.T;N=normali(p.R,p.Q);k=(np.abs(T[:,0])<mezzo)&(T[:,1]>y0)&(T[:,1]<y1)&((T[:,2]<-.03) if dietro else (T[:,2]>-.03));q=k[p.Q].all(1)
    if not q.any():return
    v=np.unique(p.Q[q]);ix=np.full(len(T),-1);ix[v]=np.arange(len(v));n=Pezzo(T[v],p.R[v]+N[v]*alza,ix[p.Q[q]],p.W[v],np.c_[T[v][:,0]*1.0,-T[v][:,1]],ix[p.Q[q]],'striscia');f.metti(n,mat,p.vento[v],True)
COLORI={'ombra':(.05,.04,.07),'occhi':(.9,.6,.9),'buio':(.01,.01,.012),'lino':(.72,.67,.58),'lana1':(.24,.17,.11),'lana2':(.30,.27,.20),'lana3':(.12,.10,.085),'cuo':(.20,.11,.06),'cuoio':(.17,.095,.05),'cuoioN':(.05,.04,.035),'fibbia':(.60,.42,.16),'cute':(.62,.42,.32),'vell':(.07,.10,.26),'jac':(.4,.3,.12),'filo':(.09,.06,.04),'acciaio':(.35,.36,.38),'maglia':(.25,.26,.28)}
# ---------------------------------------------------------------- le figure
FIG={}
def fig(n):
    def d(g):FIG[n]=g;return g
    return d
@fig('cm')
def _():       # contadino, marinaio: camicia, tunica corta senza maniche, stivali
    f=Figura('m',1.,.5,.6);f.stivali(alto=.38,risvolto=.05);f.calzoni('lana3',orlo=.33,largo=.11);c=f.camicia('lino2',sboffo=.012,scollo=.06);f.gonnella('lana1',y0=1.07,y1=.70,orlo=.27,nu=120,nv=30,pieghe=11,giri=40,vento=.4);v=f.farsetto('lana1',fondo=1.02,scolv=.17,scosta=.021,sim=True,giri=20,sotto=c);copri(f,c,v);f.cintura(borsa=.18);f.lacci(1.34,1.46,5,.030);f.pelle();return f
@fig('cm2')
def _():       # tunica al ginocchio con le maniche, brache, scarpe basse, cappuccio abbassato
    f=Figura('m',1.,.42,.45);f.stivali(alto=.135);f.calzoni('lino3',orlo=.10,largo=.07,scosta=.009);f.gonnella('lana1o',y0=1.07,y1=.56,orlo=.30,nu=130,nv=40,pieghe=12,giri=45,vento=.5);v=f.farsetto('lana1o',fondo=1.02,manica=.645,scosta=.016,sim=True,giri=44,largo=.10,collo=1.49);f.cintura(h=.038,coda=.22);f.scaldacollo('lana3',giri=45);f.pelle();return f
@fig('cm_c')
def _():       # gilet di cuoio aperto sulla camicia, fascia in vita
    f=Figura('m',1.,.5,.55);f.stivali(alto=.40);f.calzoni('lana3',orlo=.36,largo=.13,scosta=.018);c=f.camicia('lino2',sboffo=.022,scollo=.16,polso=.655);v=f.farsetto('cuo1',fondo=.90,scolv=.32,apertura=.030,scosta=.019,sotto=c);copri(f,c,v);f.cintura(mat='lana2',y=1.06,h=.075,fib=False,coda=.26);f.bottoni([(.052,y) for y in(1.10,1.15,1.20)]);f.pelle(scollo=1.38);return f
@fig('cm_g')
def _():       # l'oste: grosso, grembiule, maniche sboffate
    f=Figura('m',1.15,.92,.45);f.stivali(alto=.135);f.calzoni('lana3',orlo=.10,largo=.08);c=f.camicia('lino2',sboffo=.030,polso=.600,scollo=.05);v=f.farsetto('lana1',fondo=.96,scolv=.20,scosta=.021,sim=True,giri=18,sotto=c);copri(f,c,v);f.grembiule('lino3',y0=1.05,y1=.42);f.cintura(mat='lino3',h=.030,fib=False,coda=0);f.bottoni([(0,y) for y in(1.12,1.17,1.22,1.27)],'cuoioN',.010);f.pelle(mani=.585);return f
@fig('cm_m')
def _():       # il capitano: giaccone lungo, mantello, stivali alti, guanti
    f=Figura('m',1.1,.5,.7);f.stivali(alto=.47,risvolto=.075);f.calzoni('lana3',orlo=.42,largo=.08);c=f.camicia('lino2',polso=.665);f.gonnella('lana1o',y0=1.07,y1=.52,orlo=.31,nu=130,nv=42,pieghe=10,giri=45,vento=.6,apri=11);v=f.farsetto('lana1o',fondo=1.02,manica=.630,scolv=.12,scosta=.022,sim=True,giri=32,largo=.07,sotto=c);copri(f,c,v);f.cintura(h=.056);f.tracolla();f.bottoni([(s*.038,y) for y in(1.13,1.19,1.25,1.31) for s in(1,-1)],r=.0095);f.mantello('lana3o',giri=70);f.colletto('lana1o');f.guanti();f.pelle(mani=.95);return f
def _ronda(s,m):
    f=Figura(s,1.,.5,.65 if s=='m' else .55);f.stivali(alto=.44,risvolto=.06);f.calzoni('lana3',orlo=.39,largo=.07);f.gonnella('lana1',y0=1.07,y1=.66,orlo=.275,nu=120,nv=30,pieghe=9,giri=36,vento=.3,apri=6);c=f.farsetto('lana1',fondo=1.02,manica=.650,scosta=.017,sim=True,giri=34,largo=.09);v=f.farsetto('cuo2',fondo=.97,spalla=.176 if s=='m' else .158,scolv=.10,scosta=.027,sotto=c);copri(f,c,v);f.cintura(h=.05,borsa=.80);f.tracolla(lato=1);f.bracciali(sotto=[c]);f.lacci(1.12,1.36,7,.020);f.scaldacollo('lana3',giri=45);f.guanti('cuoioN') if m else None;f.pelle(mani=.95 if m else .640);return f
@fig('rm')
def _():return _ronda('m',False)
@fig('rf')
def _():return _ronda('f',True)
def _guardia(s):
    f=Figura(s,1.05,.5,.75 if s=='m' else .6);f.stivali(alto=.45,risvolto=.05);f.calzoni('lana3',orlo=.40,largo=.06);f.gonnella('maglia',y0=1.08,y1=.74,orlo=.265,nu=120,nv=26,pieghe=7,giri=34,vento=.1,massa=.9,piega=.6);c=f.farsetto('maglia',fondo=1.03,manica=.500,scosta=.017,sim=True,giri=28,largo=.06);g=f.gonnella('lana1r',y0=1.07,y1=.60,orlo=.29,nu=120,nv=36,pieghe=9,giri=40,vento=.5,apri=0);v=f.farsetto('lana1',fondo=1.02,spalla=.178 if s=='m' else .160,scosta=.028,sim=True,giri=16,sotto=c);copri(f,c,v);f.cintura(h=.054);f.bracciali('acciaioP',.485,.655,.019,sotto=[c]);f.guanti('cuoio');f.tracolla();f.scaldacollo('maglia',giri=40,r=.140,h=.15,piega=.8);f.pelle(mani=.95);return f
@fig('gm')
def _():return _guardia('m')
@fig('gf')
def _():return _guardia('f')
def _paesana(gr,scialle=False,s2=False):
    f=Figura('f',1.05 if gr else 1.,.52 if gr else .42,.45);f.stivali(alto=.115);c=f.camicia('lino2',sboffo=.026 if not s2 else .010,scollo=.10,polso=.640,largo=(.05,.17));f.gonnella('lana1o',y0=1.085,y1=.07,orlo=.39,nu=170,nv=70,pieghe=19,giri=64)
    if s2:v=f.farsetto('lana1o',fondo=1.05,manica=.420,scolv=.13,scosta=.016,collo=1.475,sotto=c)
    else:v=f.farsetto('cuo3' if gr else 'lana3',fondo=1.05,spalla=.152,scolv=.20,apertura=.012,scosta=.018,collo=1.47,sotto=c)
    copri(f,c,v)
    if gr:f.grembiule('lino3',mezzo=.2,y1=.36)
    f.cintura(mat='lino3' if gr else 'cuoio',h=.030,fib=not gr,coda=0 if gr else .20,borsa=0 if gr else .20)
    if not s2:f.lacci(1.10,1.27,7,.020)
    if scialle:f.mantellina('lana3',r1=.35,giri=54,vento=.4)
    f.pelle(scollo=1.37,mani=.625);return f
@fig('cf_s')
def _():return _paesana(False)
@fig('cf_s2')
def _():return _paesana(False,True,True)
@fig('cf_sg')
def _():return _paesana(True)
def _mago(s,cappa=True,mant=False,larga=.115,orlo=.37,allievo=False):
    f=Figura(s,1.2 if not allievo else .8,.45,.45);f.stivali(alto=.115);cc=f.camicia('lino2',polso=.655,collo=1.505) if allievo else None
    if not allievo:f.gonnella('vell2',y0=1.08,y1=.06,orlo=orlo-.03,nu=120,nv=50,pieghe=13,giri=44,vento=.5)
    f.gonnella('vell1r',y0=1.085,y1=.055,orlo=orlo,nu=170,nv=72,pieghe=15 if not allievo else 11,giri=66,vento=.8,apri=0 if allievo else 13,mar=.007);v=f.farsetto('vell1',fondo=1.03,spalla=.205 if s=='m' else .185,scosta=.022,scolv=.09 if allievo else .14,sim=True,giri=20);f.maniche('vell1r',a=.635,largo=larga,giri=60)
    if cc:copri(f,cc,v)
    f.cintura(mat='jac2' if not allievo else 'cuoio',y=1.06,h=.062 if not allievo else .036,fib=allievo,coda=.42 if not allievo else .18)
    if cappa:f.mantellina('vell3r' if not allievo else 'lana3r',r1=.36 if not allievo else .285,giri=54)
    if mant:f.mantello('vell3o',giri=70,y1=.12)
    f.colletto('lino2' if allievo else 'jac1',h=.040);f.pelle(mani=.600);return f
@fig('mago_m')
def _():return _mago('m')
@fig('mago_f')
def _():return _mago('f')
@fig('prof_m')
def _():return _mago('m',True,True,.135,.39)
@fig('prof_f')
def _():return _mago('f',True,True,.13,.39)
@fig('allievo_m')
def _():return _mago('m',True,False,.075,.33,True)
@fig('allievo_f')
def _():return _mago('f',True,False,.075,.33,True)
@fig('eroe')
def _():       # chi gioca: veste da viaggio, mantello e cappuccio
    f=Figura('m',1.,.45,.55);f.stivali(alto=.42,risvolto=.06);f.calzoni('lana3',orlo=.37,largo=.10);c=f.camicia('lino2',sboffo=.012);f.gonnella('vell1o',y0=1.07,y1=.50,orlo=.31,nu=130,nv=44,pieghe=11,giri=46,vento=.6,apri=9);v=f.farsetto('vell1o',fondo=1.02,manica=.560,scolv=.10,scosta=.021,sim=True,giri=30,largo=.07,sotto=c);copri(f,c,v);f.cintura(h=.05,borsa=.2);f.tracolla();f.mantello('vell3r',giri=70);f.bracciali(sotto=[c,v]);f.cappuccio('vell3o');f.pelle();return f
@fig('silente')
def _():       # i Silenti: una veste vuota, col cappuccio alzato e due braci al posto degli occhi
    f=Figura('m',1.3,.30,.35);f.gonnella('ombra',y0=1.10,y1=.02,orlo=.43,nu=150,nv=66,pieghe=17,amp=.030,giri=56,piega=1.0,vento=1.);f.farsetto('ombra',fondo=1.04,spalla=.205,scosta=.024,sim=True,giri=16);f.maniche('ombra',a=.690,largo=.165,giri=62,piega=1.0,vento=.9);f.mantello('ombra',giri=66,y1=.05,gradi=230,orlo=.50);f.guanti('ombra',da=.600,scosta=.001);f.mantellina('ombra',r1=.35,giri=50,vento=.6);f.cappuccio('ombra')
    h=f.c.R[(f.c.R[:,1]>1.60)&(np.abs(f.c.R[:,0])<.12)];cx=f.c.occhi[:,0].mean();ey=f.c.occhi[:,1].mean();zf=f.c.occhi[:,2].mean()+.020
    for sg in(1,-1):
        t,u=np.meshgrid(np.arange(12)*2*np.pi/12,np.linspace(.05,.95,7)*np.pi);E=np.stack([cx+sg*.033+.013*np.sin(u)*np.sin(t),ey+.0045*np.cos(u)+sg*0+.006*np.sin(u)*np.sin(t)*sg,zf+.006*np.sin(u)*np.cos(t)],-1);q=f.griglia(E,True,'brace');q.W=np.zeros_like(q.W);q.W[:,IX['Head']]=1;f.metti(q,'occhi',0,False,0,0,False)
    return f
def _elmo(f,mat='acciaioP'):
    """elmo chiuso: calotta, visiera a becco con la feritoia, gorgiera"""
    h=f.c.R[(f.c.R[:,1]>1.60)&(np.abs(f.c.R[:,0])<.12)];a,b=h.min(0),h.max(0);cx=(a[0]+b[0])/2;cz=(a[2]+b[2])/2;rx,rz=(b[0]-a[0])/2+.022,(b[2]-a[2])/2+.024;top=b[1]+.028;nu=72
    def guscio(ys,f_r,nome,m=mat,sx=1.):
        t=np.arange(nu)*2*np.pi/nu;P=[]
        for y in ys:
            k,becco=f_r(y);fr=np.exp(-(np.minimum(t,2*np.pi-t)/.55)**2);P.append(np.stack([cx+rx*k*sx*np.sin(t),np.full(nu,y),cz+rz*k*np.cos(t)+becco*fr],1))
        q=f.griglia(np.array(P),True,nome);q.W=np.zeros_like(q.W);q.W[:,IX['Head']]=1;f.metti(q,m,0,False,.6,.003,True);return q
    ey=f.c.occhi[:,1].mean();cu=top-.105;D=lambda y:math.sqrt(max(0,1-(max(0,y-cu)/(top-cu))**2))
    guscio(np.r_[np.linspace(ey+.006,cu,5),cu+(top-.0008-cu)*np.sin(np.linspace(.12,1.55,12))],lambda y:(D(y),.004),'calotta')
    guscio(np.linspace(ey-.158,ey-.008,14),lambda y:(1.012-.13*float(sm(ey-.085,ey-.150,np.array(y))),.004+.052*float(np.exp(-((y-(ey-.052))/.040)**2))),'visiera')
    guscio(np.linspace(ey-.012,ey+.010,3),lambda y:(.93,.0),'fessura','buio')
    guscio(np.linspace(ey+.002,ey+.022,4),lambda y:(1.030,.006),'cerchio','fibbia')
    # gorgiera
    q=guscio(np.linspace(ey-.215,ey-.140,8),lambda y:(.90+.20*float(sm(ey-.165,ey-.215,np.array(y))),.004),'gorgiera');q.W[:]=0;q.W[:,IX['neck_01']]=.5;q.W[:,IX['spine_03']]=.5;q.T=f.aT(q.R,q.W)
    # cresta
    n=22;an=np.linspace(-.25,2.6,n);P=np.stack([np.stack([np.full(n,cx+s*.004),cu+(top-cu+.004+z)*np.sin(an),cz+(rz+.004+z)*np.cos(an)],1) for s,z in((1,0),(1,.012),(-1,.012),(-1,0))]);q=f.griglia(P,False,'cresta');q.W=np.zeros_like(q.W);q.W[:,IX['Head']]=1;f.metti(q,'fibbia',0,False,.4,0,False)
@fig('armatura')
def _():       # armatura vuota: maglia di ferro sotto, piastre di acciaio sopra, elmo chiuso
    f=Figura('m',1.,.5,.72);ax=lambda T:np.abs(T[:,0]);A='acciaioP'
    f.farsetto('maglia',fondo=.98,manica=.660,scosta=.011,collo=1.515);f.calzoni('maglia',orlo=.10,largo=0,scosta=.009);f.stivali(mat=A,alto=.44,risvolto=0,scosta=.013,crespe=0.)
    def lastra(campo,sc,nome):p=ritaglio(f.c,campo,sc,0,nome);f.metti(p,A,0,True,.8,.004);return p
    f.farsetto(A,fondo=1.055,spalla=.148,scosta=.032,collo=1.480,nome='corazza')
    for i in range(4):          # falde: quattro lame che si coprono
        y=1.052-.036*i;P=[]
        for v in np.linspace(0,1,5):a_=f.anello(y-.048*v,120,.034+.006*i+.010*v,strati=False);a_[:,1]=y-.048*v;P.append(a_)
        q=f.griglia(np.array(P),True,'falda');q.W=np.zeros_like(q.W);q.W[:,IX['pelvis']]=.8;q.W[:,IX['spine_01']]=.2;f.metti(q,A,0,False,.8,.004)
    f.cintura(mat='cuoio',y=1.075,h=.030,mar=.022)
    g=lambda a,b,c:(lambda T:sm(a-.02,a+c,ax(T))*sm(b+.02,b-c,ax(T)))
    lastra(lambda T:np.minimum(np.minimum(ax(T)-.128,.262-ax(T)),T[:,1]-1.335),lambda T:.022+.030*g(.128,.262,.06)(T),'spallaccio');lastra(lambda T:np.minimum(ax(T)-.250,.318-ax(T)),lambda T:.028-.004*sm(.25,.32,ax(T)),'lama');lastra(lambda T:np.minimum(ax(T)-.306,.374-ax(T)),lambda T:.022-.004*sm(.30,.37,ax(T)),'lama')
    lastra(lambda T:np.minimum(ax(T)-.384,.468-ax(T)),lambda T:.018+.020*g(.384,.468,.035)(T),'cubitiera');f.bracciali(A,.472,.655,.019);f.guanti(A,da=.640,scosta=.006)
    gm=lambda T:.24-ax(T);lastra(lambda T:np.minimum.reduce([T[:,1]-.570,.835-T[:,1],gm(T)]),lambda T:.021+0*ax(T),'cosciale');lastra(lambda T:np.minimum.reduce([T[:,1]-.455,.585-T[:,1],gm(T)]),lambda T:.020+.022*sm(.45,.52,T[:,1])*sm(.59,.52,T[:,1])*sm(-.04,.02,T[:,2]),'ginocchiera')
    _elmo(f);return f
def provino(file,figure,dietro=False,**k):
    """fotografa le figure (in posa di riposo) una accanto all'altra"""
    m=[]
    for i,f in enumerate(figure):
        x=(i-(len(figure)-1)/2)*.95;g=np.array([-1,1,-1.]) if dietro else 1.
        for p in f.l:c=next(v for n,v in sorted(COLORI.items(),key=lambda q:-len(q[0])) if p.mat.startswith(n));m.append((p.R*g+[x,0,0],np.concatenate([p.Q[:,[0,1,2]],p.Q[:,[0,2,3]]]),c))
        k0=(f.c.P[:,1]>1.40)&(np.abs(f.c.P[:,0])<.12);T=tri(f.c.Q);m.append((f.c.R*g+[x,0,0],T[k0[T].all(1)],(.62,.42,.32)))
    foto(file,m,**{**dict(occhio=(0,1.15,3.2+1.35*len(figure)),mira=(0,.92,0),lato=620*len(figure),alto=1180,fov=30,campioni=28),**k})

if __name__=='__main__':
    q=[a for a in sys.argv[1:] if '=' not in a] or list(FIG);op=dict(a.split('=') for a in sys.argv[1:] if '=' in a);l=[]
    for n in q:t0=time.time();print('==',n,flush=True);f=FIG[n]();__import__('pickle').dump([(q.nome,q.mat,q.T,q.R,q.Q) for q in f.l],open(f'/tmp/fig_{n}.pkl','wb'));finisci(f,n);__import__('rimbocca').rimbocca(n);__import__('rimbocca').orli(n);__import__('rimbocca').pelle(n);print('   fatto in',round(time.time()-t0),'s',flush=True);l.append(f)
    if 'foto' in op:provino(op['foto'],l)
