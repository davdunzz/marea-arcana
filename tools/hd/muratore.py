"""Il muratore: muri, travi, conci, finestre, porte, camini e tetti con forme vere. Tutto finisce nel materiale 'strati' (UV in metri, strato e tinta in UV2).
Colore dei vertici: r ombra, g pulito, b asciutto, a sorte del pezzo."""
import sys,os,math,random,json,numpy as np
_q=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[_q,os.path.dirname(_q)]
from kit import Mesh,T,write
from strati import I as ST,TI,S,R as RADICE,L as LATO,C as COLONNE
A3=lambda v:np.asarray(v,float)
def unit(v):v=A3(v);return v/max(np.linalg.norm(v),1e-9)
_lib=None
def libere(st,w,h):
    """punti (in metri) dove un rettangolo w x h della scansione non incontra fughe: un concio deve essere una pietra sola"""
    global _lib
    f=_q+'/pietre.json';w,h=max(.1,math.ceil(w*10)/10),max(.1,math.ceil(h*10)/10)
    if _lib is None:_lib=json.load(open(f)) if os.path.exists(f) else {}
    k=f'{st}_{w:.1f}_{h:.1f}'
    if k not in _lib:
        import cv2
        a=np.load('/home/claude/fonti/altezze.npy')[ST[st]];m=S[st][1];kw,kh=max(1,int(w/m*256)),max(1,int(h/m*256));b=np.tile(a,(2,2)).astype(np.float32);e=cv2.erode(cv2.GaussianBlur(b,(0,0),1.2),np.ones((kh,kw)),anchor=(0,0),borderType=cv2.BORDER_REPLICATE)[:256,:256];ys,xs=np.unravel_index(np.argsort(-e,axis=None)[:9000],e.shape);l=[]
        for a_,b_ in zip(xs,ys):
            if all(abs(a_-c)+abs(b_-d)>30 for c,d in l):l.append((int(a_),int(b_)))
            if len(l)>=9:break
        _lib[k]=[[round(c/256*m,3),round(d/256*m,3)] for c,d in l];json.dump(_lib,open(f,'w'))
    return _lib[k]
ORIZ={'assi','dipinto','pavimento'}       # scansioni con la venatura in orizzontale
class Muratore(Mesh):
    def __init__(s,name='m',seed=0,d=0):super().__init__(name);s.r=random.Random(seed);s.d=d     # d=1: il modello da lontano, stesse sagome con pochi triangoli
    def v(s,st,P,N,UV,I,M=None,C=None,ti='',mat='strati',fermo=False):
        P=A3(P)
        if C is None:C=np.tile([1,1,1,s.r.random()],(len(P),1))
        return s.raw(mat,P,N,UV,I,M,A3(C),None,(ST[st]+(.25 if fermo else 0),TI[ti]))
    def caso(s,k=20.):return s.r.random()*k,s.r.random()*k
    def faccia(s,st,a,b,c,d,M=None,ti='',C=None,uo=None,gira=False,due=False,ca=None):
        """quadrilatero a b c d (antiorario visto da fuori), a-b in basso"""
        fermo=uo is not None and st=='blocchi';a,b,c,d=map(A3,(a,b,c,d));n=unit(np.cross(b-a,d-a));u=unit(b-a);w=np.cross(n,u);uo=uo or s.caso();q=[]
        for p in(a,b,c,d):x,y=(p-a)@u,(p-a)@w;q.append([uo[0]+y,uo[1]+x] if gira else [uo[0]+x,uo[1]-y])
        ca=s.r.random() if ca is None else ca;C=[[1,1,1,ca]]*4 if C is None else [list(k)+[ca] if len(k)==3 else k for k in C];s.v(st,[a,b,c,d],[n]*4,q,[0,1,2,0,2,3],M,C,ti,fermo=fermo)
        if due:s.v(st,[a,b,c,d],[-n]*4,q,[0,2,1,0,3,2],M,C,ti)
        return s
    def parete(s,M,x0,x1,y0,y1,buchi=(),st='pietra',ti='',z=0.,piede=None,gronda=None,prof=.25,dentro=False,uo=None,passo=1.6,spalla=None,ca=.5,sporco=1.):
        """muro piano nel riquadro x0..x1 y0..y1 (z in fuori) con buchi [(x0,x1,y0,y1)] e le loro spalle; sporco al piede, ombra sotto la gronda, colature sotto i davanzali"""
        X={x0,x1};Y={y0,y1}
        for b in buchi:X|={b[0],b[1]};Y|={b[2],b[3]}
        for q in ((piede+.12,piede+.45,piede+1.0) if piede is not None else ())+((gronda-.18,gronda-.6) if gronda is not None else ()):
            if y0+.03<q<y1-.03 and all(abs(q-w)>.04 for w in Y):Y.add(q)
        X=sorted(x for x in X if x0-1e-6<=x<=x1+1e-6);Y=sorted(y for y in Y if y0-1e-6<=y<=y1+1e-6)
        def fitto(l,p):
            o=[l[0]]
            for a in l[1:]:n=max(1,int(math.ceil((a-o[-1])/p)));b=o[-1];o+=[b+(a-b)*(k+1)/n for k in range(n)]
            return o
        X=fitto(X,passo);Y=fitto(Y,passo);uo=uo or s.caso();nx=len(X);P=[];C=[];I=[]
        for y in Y:
            for x in X:
                P.append((x,y,z));ao=g=b=1.
                if piede is not None:h=y-piede;ao*=1-.35*math.exp(-max(h,0)/.22);g*=1-.80*sporco*math.exp(-max(h,0)/.42);b*=1-.85*sporco*math.exp(-max(h,0)/.36)
                if gronda is not None:ao*=1-.55*math.exp(-max(gronda-y,0)/.28)
                for q in buchi:
                    if q[0]-.05<=x<=q[1]+.05 and 0<=q[2]-y<1.1:g*=1-.40*sporco*(1-(q[2]-y)/1.1)
                C.append((ao,g,b,ca))
        for j in range(len(Y)-1):
            for i in range(nx-1):
                cx,cy=(X[i]+X[i+1])/2,(Y[j]+Y[j+1])/2
                if any(q[0]<cx<q[1] and q[2]<cy<q[3] for q in buchi):continue
                a=j*nx+i;I+=[a,a+1,a+nx+1,a,a+nx+1,a+nx] if not dentro else [a,a+nx+1,a+1,a,a+nx,a+nx+1]
        s.v(st,P,[(0,0,-1. if dentro else 1.)]*len(P),[(uo[0]+(-x if dentro else x),uo[1]-y) for x,y,_ in P],I,M,C,ti)
        ss,tt=spalla or (st,ti)
        for q in buchi:
            if dentro or prof<=0:continue
            a,b,c,d=q[:4];f=z-prof;o=(.62,1,1);e=(1,1,1)
            s.faccia(ss,(a,c,z),(a,c,f),(a,d,f),(a,d,z),M,tt,[e,o,o,e]);s.faccia(ss,(b,c,f),(b,c,z),(b,d,z),(b,d,f),M,tt,[o,e,e,o]);s.faccia(ss,(a,d,z),(a,d,f),(b,d,f),(b,d,z),M,tt,[(.8,1,1),(.5,1,1),(.5,1,1),(.8,1,1)])
            if c>y0+.01:s.faccia(ss,(a,c,f),(a,c,z),(b,c,z),(b,c,f),M,tt)
        return s
    def trave(s,a,b,w,h,M=None,ti='bruno',su=(0,1,0),n=2,sm=.012,storta=.006,st='trave',C=None,teste=True):
        """trave squadrata a mano: spigoli smussati, un filo storta, venatura nel verso giusto. w lungo il lato, h lungo 'su'"""
        a,b=A3(a),A3(b);t=unit(b-a);L=np.linalg.norm(b-a);su=A3(su)
        if s.d and (max(w,h)<.10 or L<.35):return s
        if abs(t@su)>.97:su=A3((0,0,1)) if abs(t[2])<.9 else A3((1,0,0))
        if s.d:
            x=unit(np.cross(su,t));y=np.cross(t,x);W,H=w/2,h/2;q=[(W,-H),(W,H),(-W,H),(-W,-H)];uo=s.caso();ca=s.r.random();P=[];N=[];U=[];I=[];per=0
            for i in range(4):
                p0,p1=q[i],q[(i+1)%4];nn=unit(x*(p1[1]-p0[1])+y*(p0[0]-p1[0]));e=len(P);P+=[a+x*p0[0]+y*p0[1],a+x*p1[0]+y*p1[1],b+x*p1[0]+y*p1[1],b+x*p0[0]+y*p0[1]];N+=[nn]*4;l=math.dist(p0,p1);U+=[(uo[0]+per,uo[1]),(uo[0]+per+l,uo[1]),(uo[0]+per+l,uo[1]+L),(uo[0]+per,uo[1]+L)];per+=l;k=np.cross(P[e+1]-P[e],P[e+2]-P[e]);I+=[e,e+1,e+2,e,e+2,e+3] if k@nn>0 else [e,e+2,e+1,e,e+3,e+2]
            if st in ORIZ:U=[(b_,a_) for a_,b_ in U]
            return s.v(st,P,N,U,I,M,[(*(C or (1,1,1)),ca)]*len(P),ti)
        x=unit(np.cross(su,t));y=np.cross(t,x);W,H=w/2,h/2;q=[(W-sm,-H),(W,-H+sm),(W,H-sm),(W-sm,H),(-W+sm,H),(-W,H-sm),(-W,-H+sm),(-W+sm,-H)];per=np.concatenate([[0],np.cumsum([math.dist(q[i],q[(i+1)%8]) for i in range(8)])]);r=s.r
        J=[(0,0,1)]+[(r.uniform(-1,1)*storta,r.uniform(-1,1)*storta,1+r.uniform(-1,1)*storta*2) for _ in range(n-1)]+[(0,0,1)];P=[];N=[];U=[];I=[];uo=s.caso();ca=r.random();C0=C or (1,1,1)
        for i in range(8):
            p0,p1=q[i],q[(i+1)%8];nn=unit(x*(p1[1]-p0[1])+y*(p0[0]-p1[0]));k0=len(P)
            for k in range(n+1):
                o=a+t*L*k/n+x*J[k][0]+y*J[k][1]
                for p,u in((p0,per[i]),(p1,per[i+1])):P.append(o+(x*p[0]+y*p[1])*J[k][2]);N.append(nn);U.append((uo[0]+u,uo[1]+L*k/n))
            for k in range(n):e=k0+k*2;I+=[e,e+1,e+3,e,e+3,e+2]
        if teste:
            for o,f in((a,-1),(b,1)):
                k0=len(P);P+=[o+x*p[0]+y*p[1] for p in q];N+=[t*f]*8;U+=[(uo[0]+p[0]*.6,uo[1]+p[1]*.25) for p in q]
                for k in range(1,7):I+=[k0,k0+k,k0+k+1] if f>0 else [k0,k0+k+1,k0+k]
        P,I=A3(P),np.array(I).reshape(-1,3);k=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);g=np.einsum('ij,ij->i',k,A3(N)[I[:,0]])<0;I[g]=I[g][:,::-1]
        if st in ORIZ:U=[(b_,a_) for a_,b_ in U]
        return s.v(st,P,N,U,I,M,[(*C0,ca)]*len(P),ti)
    def blocco(s,sx,sy,sz,M=None,st='blocchi',ti='',sm=.018,storta=.008,C=None,libera=True,facce='xXyYzZ',ca=None):
        """concio di pietra (base a y=0, centrato in x e z): spigoli consumati, angoli non perfetti"""
        if s.d:
            if min(sx,sy,sz)<.05 or sx*sy*sz<.012:return s
            ca=s.r.random() if ca is None else ca;x,y,z=sx/2,sy,sz/2;Q={'Z':((-x,0,z),(x,0,z),(x,y,z),(-x,y,z)),'z':((x,0,-z),(-x,0,-z),(-x,y,-z),(x,y,-z)),'X':((x,0,z),(x,0,-z),(x,y,-z),(x,y,z)),'x':((-x,0,-z),(-x,0,z),(-x,y,z),(-x,y,-z)),'Y':((-x,y,z),(x,y,z),(x,y,-z),(-x,y,-z)),'y':((-x,0,-z),(x,0,-z),(x,0,z),(-x,0,z))}
            uo=s.r.choice(libere(st,max(sx,sz),sy)) if libera and st in('blocchi','arenaria') else None
            for k in facce:
                if k!='y':s.faccia(st,*Q[k],M,ti,[C or (1,1,1)]*4,uo and (uo[0],uo[1]+sy),ca=ca)
            return s
        r=s.r;x,y,z=sx/2,sy,sz/2;sm=min(sm,x*.45,y*.22,z*.45);V={};P=[];N=[];U=[];I=[];sf={}
        def ang(i,j,k):
            if (i,j,k) not in sf:sf[i,j,k]=np.array([r.uniform(-1,1)*storta for _ in range(3)])
            return sf[i,j,k]
        uo=r.choice(libere(st,max(sx,sz),sy)) if libera and st in('blocchi','arenaria') else s.caso()
        def pt(i,j,k,ax):
            p=np.array([i*x,(y if j>0 else 0.),k*z]);d=np.array([-i*sm,(-sm if j>0 else sm),-k*sm]);d[ax]=0;return p+d+ang(i,j,k)
        def f(ax,sg,q,n):
            k0=len(P)
            for c in q:
                p=pt(*c,ax);P.append(p);N.append(n)
                if ax==1:U.append((uo[0]+p[0]+x,uo[1]+p[2]+z))
                elif ax==0:U.append((uo[0]+p[2]+z,uo[1]+sy-p[1]))
                else:U.append((uo[0]+p[0]+x,uo[1]+sy-p[1]))
            I.extend([k0,k0+1,k0+2,k0,k0+2,k0+3])
        F={'Z':(2,1,[(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)],(0,0,1)),'z':(2,-1,[(1,-1,-1),(-1,-1,-1),(-1,1,-1),(1,1,-1)],(0,0,-1)),'X':(0,1,[(1,-1,1),(1,-1,-1),(1,1,-1),(1,1,1)],(1,0,0)),'x':(0,-1,[(-1,-1,-1),(-1,-1,1),(-1,1,1),(-1,1,-1)],(-1,0,0)),'Y':(1,1,[(-1,1,1),(1,1,1),(1,1,-1),(-1,1,-1)],(0,1,0)),'y':(1,-1,[(-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1)],(0,-1,0))}
        for k in facce:f(*F[k][:3],F[k][3])
        nm={'X':((1,0,0),0),'x':((-1,0,0),0),'Y':((0,1,0),1),'y':((0,-1,0),1),'Z':((0,0,1),2),'z':((0,0,-1),2)};ks=[k for k in 'xXyYzZ' if k in facce]
        for a_ in range(len(ks)):
            for b_ in range(a_+1,len(ks)):
                (na,ia),(nb,ib)=nm[ks[a_]],nm[ks[b_]]
                if ia==ib:continue
                ic=3-ia-ib;e=[0,0,0];e[ia]=na[ia];e[ib]=nb[ib];q=[]
                for sg in(-1,1):e2=list(e);e2[ic]=sg;q.append((pt(*e2,ia),pt(*e2,ib)))
                n=unit(A3(na)+A3(nb));k0=len(P);P.extend([q[0][0],q[1][0],q[1][1],q[0][1]]);N.extend([n]*4);U.extend([(uo[0]+v[0]+v[2]*.5+x,uo[1]+sy-v[1]) for v in(q[0][0],q[1][0],q[1][1],q[0][1])])
                t=np.cross(q[1][0]-q[0][0],q[1][1]-q[0][0]);I.extend([k0,k0+1,k0+2,k0,k0+2,k0+3] if t@n>0 else [k0,k0+2,k0+1,k0,k0+3,k0+2])
        for i in(-1,1):
            for j in(-1,1):
                for k in(-1,1):
                    if not all(q in facce for q in('X' if i>0 else 'x','Y' if j>0 else 'y','Z' if k>0 else 'z')):continue
                    q=[pt(i,j,k,ax) for ax in(0,1,2)];n=unit((i,j,k));k0=len(P);P.extend(q);N.extend([n]*3);U.extend([(uo[0]+v[0]+v[2]*.5+x,uo[1]+sy-v[1]) for v in q]);t=np.cross(q[1]-q[0],q[2]-q[0]);I.extend([k0,k0+1,k0+2] if t@n>0 else [k0,k0+2,k0+1])
        ca=r.random() if ca is None else ca;C=(1,1,1) if C is None else C
        return s.v(st,P,N,U,I,M,[(*C,ca)]*len(P),ti,fermo=libera and st in('blocchi','arenaria'))
    def asse(s,sx,sy,sz,M=None,st='trave',ti='miele',verso='y',C=None,storta=.003,sm=.005):
        """tavola: scatola smussata con la venatura lungo 'verso' (x, y, z); base a y=0"""
        a,b={'x':((-sx/2,sy/2,0),(sx/2,sy/2,0)),'y':((0,0,0),(0,sy,0)),'z':((0,sy/2,-sz/2),(0,sy/2,sz/2))}[verso];w,h={'x':(sz,sy),'y':(sx,sz),'z':(sx,sy)}[verso];su=(0,1,0) if verso!='y' else (0,0,1)
        return s.trave(a,b,w,h,M,ti,su,1,sm,storta,st,C)
    # ---------------------------------------------------------------- aperture
    def vetro(s,x0,x1,y0,y1,z,M,tipo=0.,ca=None):
        ca=s.r.random() if ca is None else ca
        s.raw('vetroC',[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],[(0,0,1)]*4,[(x0,-y0),(x1,-y0),(x1,-y1),(x0,-y1)],[0,1,2,0,2,3],M,A3([(1,1,1,ca)]*4),None,(tipo,0))
    def finestra(s,M,w,h,ti_t='bruno',ti_p=None,prof=.14,davanzale='legno',tipo=0.,croce=(1,1),architrave=True,fiori=False,apre=None,sp=.075):
        """finestra col telaio, i traversi, il davanzale, gli scuri aperti; origine al centro del bordo basso, z=0 filo del muro"""
        r=s.r;z=-prof;an_=[apre if apre is not None else r.choice([172,170,168,165,150,174]) for _ in(0,1)]
        for x in(-1,1):s.trave((x*(w/2-sp/2),0,z),(x*(w/2-sp/2),h,z),sp,.09,M,ti_t,(0,0,1),1,.008,.002)
        for y in(sp/2,h-sp/2):s.trave((-w/2+sp,y,z),(w/2-sp,y,z),.09,sp,M,ti_t,(0,1,0),1,.008,.002)
        for i in range(croce[0]):x=-w/2+w*(i+1)/(croce[0]+1);s.trave((x,sp,z),(x,h-sp,z),.045,.055,M,ti_t,(0,0,1),1,.006,.001)
        for i in range(croce[1]):y=h*(i+1)/(croce[1]+1)*(1.06 if croce[1]==1 else 1);s.trave((-w/2+sp,y,z),(w/2-sp,y,z),.05,.045,M,ti_t,(0,1,0),1,.006,.001)
        s.vetro(-w/2+.04,w/2-.04,.04,h-.04,z-.012,M,tipo)
        if davanzale=='pietra':s.blocco(w+.24,.085,prof+.16,M@T(0,-.085,-prof/2+.05,0,1,-3),'blocchi','calda',.012,.004,(1,.85,.8))
        elif davanzale:s.asse(w+.18,.05,prof+.12,M@T(0,-.045,-prof/2+.05,0,1,-3),'trave',ti_t,'x')
        if architrave:s.trave((-w/2-.13,h+.075,.012),(w/2+.13,h+.075,.012),.11,.15,M,ti_t,(0,1,0),2,.014,.004)
        if ti_p:
            for q in(-1,1):
                an=an_[q>0];H=M@T(q*(w/2+.005),0,.02,q*an);lw=w/2-.01;n=3
                if s.d:s.faccia('dipinto',(-q*lw if q>0 else 0,0,0),(0 if q>0 else lw,0,0),(0 if q>0 else lw,h,0),(-q*lw if q>0 else 0,h,0),H,ti_p,None,None,False,True);continue
                for i in range(n):s.asse(lw/n-.006,h-.02,.024,H@T(-q*(lw*(i+.5)/n),.01+r.uniform(-.004,.004),0),'dipinto',ti_p,'y',None,.002,.004)
                for y in(h*.2,h*.8):s.asse(lw-.05,.075,.02,H@T(-q*lw/2,y-.04,-.022),'dipinto',ti_p,'x',None,.001,.004);s.asse(lw*.8,.03,.008,H@T(-q*lw*.42,y-.015,.015),'ferro','','x',None,0,.002)
        if fiori:
            s.asse(w*.92,.17,.18,M@T(0,.0,.13),'trave','miele','x');s.verde(M@T(0,.17,.13),w*.84,.16,.22)
        return s
    def verde(s,M,w,d,h,n=9,mat='piantine'):
        """ciuffi di fiori in una cassetta: foglietti incrociati dall'atlante delle piantine (uv di un riquadro 4x4)"""
        r=s.r
        if s.d:n=max(2,n//4)
        for i in range(n):
            x=-w/2+w*(i+.5)/n+r.uniform(-.03,.03);z=r.uniform(-d/2,d/2)*.7;k=r.choice([(0,0),(1,0),(2,1),(3,1),(0,2),(1,3)]);hh=h*r.uniform(.75,1.25)
            for a in(r.uniform(0,90),r.uniform(90,180)):
                c,q=math.cos(math.radians(a))*hh*.55,math.sin(math.radians(a))*hh*.55;P=[(x-c,-.03,z-q),(x+c,-.03,z+q),(x+c,hh,z+q),(x-c,hh,z-q)];s.raw('fioriC',P,[(0,.8,.6)]*4,[(k[0]/4,(k[1]+1)/4),((k[0]+1)/4,(k[1]+1)/4),((k[0]+1)/4,k[1]/4),(k[0]/4,k[1]/4)],[0,1,2,0,2,3],M,A3([(1,1,1,r.random())]*4))
    def _anta(s,H,w,h,n,st,ti,r):
        for i in range(n):
            lw=w/n;s.asse(lw-.006,h-.02,.05,H@T(lw*(i+.5),.015,r.uniform(-.004,.004)),st,ti,'y',(1,.75,.8),.002,.006)
        for y in(.35,h*.52,h-.4):
            for q in(1,-1):s.asse(w*.86,.065,.012,H@T(w*.44,y,q*.031),'ferro','','x',None,0,.003)
            for i in range(5):s.v_chiodo(H@T(w*(.08+.18*i),y+.032,.037))
        s.cylm('ferro','carbone',.018,.09,8,H@T(w*.88,1.08,.03,0,1,90));s.anello(H@T(w*.88,1.04,.075),.062,.011)
    def porta(s,M,w=1.12,h=2.3,ti='miele',ti_t='bruno',aperta=None,cornice='legno',arco=False,scalino=True,st='assiV',lanterna=False):
        """portone di tavole con bandelle di ferro; origine a terra al centro del vano, z=0 filo del muro. aperta: gradi dell'anta"""
        r=s.r;H=M@T(-w/2,0,-.16,-(aperta or 0));n=5
        if s.d:s.faccia(st,(0,0,.025),(w,0,.025),(w,h,.025),(0,h,.025),H,ti,None,None,False,True)
        else:s._anta(H,w,h,n,st,ti,r)
        if cornice=='legno':
            for x in(-1,1):s.trave((x*(w/2+.09),-.05,.0),(x*(w/2+.09),h+.02,.0),.18,.24,M,ti_t,(0,0,1),2,.018,.006,C=(1,.7,.75))
            s.trave((-w/2-.26,h+.11,.012),(w/2+.26,h+.11,.012),.26,.2,M,ti_t,(0,1,0),2,.018,.006)
        elif cornice=='pietra':
            y=0;k=0
            while y<h-.02:
                e=min(r.uniform(.24,.34),h-y);e=h-y if h-y-e<.12 else e
                for x in(-1,1):b=.30 if (k+(x>0))%2 else .20;s.blocco(b,e-.012,.34,M@T(x*(w/2+b/2),y,-.10),'blocchi','calda',.02,.006,(1,.6 if y<.3 else .9,.6 if y<.3 else 1))
                y+=e;k+=1
            nn=7;R0=w/2+.02
            if arco:
                for i in range(nn):
                    a=math.pi*(i+.5)/nn;s.blocco(math.pi*(R0+.16)/nn*.96,.30,.36,M@T(math.cos(a)*(R0),h+math.sin(a)*R0*.55,-.10,0,1,0,math.degrees(a)-90),'blocchi','calda',.02,.006)
            else:s.blocco(w+.56,.30,.36,M@T(0,h,-.10),'blocchi','calda',.025,.006)
        if scalino:s.blocco(w+.5,.17,.52,M@T(0,-.15,.14),'blocchi','calda',.03,.010,(1,.65,.7))
        return s
    def v_chiodo(s,M,r=.013):
        if s.d:return s
        s.v('ferro',[(r,0,0),(0,r,0),(-r,0,0),(0,-r,0),(0,0,r*.8)],[(.6,0,.8),(0,.6,.8),(-.6,0,.8),(0,-.6,.8),(0,0,1)],[(0,0)]*5,[0,1,4,1,2,4,2,3,4,3,0,4],M)
    def cylm(s,st,ti,r,h,seg=12,M=None,r2=None,cap=True,C=None):
        if s.d:
            if max(r,r2 or 0)<.05:return s
            seg=max(5,seg//2)
        t=Mesh();t.cyl('x',r,h,seg,None,1.,r2,cap)
        for k,l in t.p.items():
            for P,N,U,I in l:
                U=A3(U).copy();U[:,0]*=2*math.pi*max(r,r2 or 0)/max(1,round(2*math.pi*max(r,r2 or 0)));s.v(st,P,N,U+A3(s.caso()),I,M,None if C is None else [C]*len(P),ti)
        return s
    def tubo(s,st,ti,pts,r,seg=8,M=None,r2=None,C=None):
        if s.d:
            if r<.03:return s
            seg=max(4,seg//2)
        t=Mesh();t.tube('x',pts,r,seg,None,1.,r2);P,N,U,I=t.p['x'][0];U=A3(U).copy();U[:,0]*=2*math.pi*r/max(1,round(2*math.pi*r));return s.v(st,P,N,U+A3(s.caso()),I,M,None if C is None else [C]*len(P),ti)
    def fune(s,pts,r,ti='corda',passo=None,seg=5):
        """una corda vera: tre legnoli ritorti"""
        if s.d:return s.tubo('lino',ti,pts,r,4)
        p=A3(pts);l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))];n=max(3,int(l[-1]/(passo or r*1.45)));u=np.linspace(0,l[-1],n);p=np.stack([np.interp(u,l,p[:,i]) for i in range(3)],1)
        for _ in range(2):p[1:-1]=(p[:-2]+2*p[1:-1]+p[2:])/4
        t=np.gradient(p,axis=0);t/=np.linalg.norm(t,axis=1,keepdims=True);a=np.cross(t,[0,1.,0]);k=np.linalg.norm(a,axis=1)<.05;a[k]=[1,0,0];a/=np.linalg.norm(a,axis=1,keepdims=True);b=np.cross(t,a)
        for j in range(3):an=(u/(r*7.5)*2*math.pi+j*2*math.pi/3)[:,None];s.tubo('lino',ti,[tuple(x) for x in p+(a*np.cos(an)+b*np.sin(an))*r*.52],r*.55,seg)
        return s
    def tornio(s,st,ti,prof,seg=16,M=None,smooth=True,C=None,arc=360,cy=None):
        if s.d and seg>12:seg=max(10,seg//2)
        t=Mesh();t.lathe('x',prof,seg,None,1.,smooth,arc);P,N,U,I=t.p['x'][0];rm=max(p[0] for p in prof);U=A3(U).copy();U[:,0]*=2*math.pi*rm*arc/360/max(1,round(2*math.pi*rm));ca=s.r.random()
        if cy:C=[(*cy(p[1]),ca) for p in P]
        return s.v(st,P,N,U+A3(s.caso()),I,M,C if C is None or np.ndim(C)==2 else [C]*len(P),ti)
    def anello(s,M,R=.06,r=.01,seg=14,st='ferro',ti='carbone'):return s if s.d else s.tubo(st,ti,[(R*math.cos(2*math.pi*k/seg),R*math.sin(2*math.pi*k/seg),0) for k in range(seg+1)],r,6,M)
    # ---------------------------------------------------------------- tetti
    def _falda(s,o,u,w,L,H,passo_u,passo_v):
        """griglia di una falda: o angolo basso, u lungo la gronda, w verso il colmo"""
        return max(1,round(L/passo_u)),max(1,round(H/passo_v))
    def piana(s,st,o,u,w,L,H,ti='',z=.03,mu=.72):
        o,u,w=A3(o),unit(u),unit(w);n=np.cross(u,w);o=o+n*z;k=max(1,int(L/3));m=S[st][1]
        for i in range(k):a,b=L*i/k,L*(i+1)/k;s.v(st,[o+u*a,o+u*b,o+u*b+w*H,o+u*a+w*H],[n]*4,[(a,-.0645*m if st=='tegole' else 0),(b,-.0645*m if st=='tegole' else 0),(b,-H),(a,-H)],[0,1,2,0,2,3],None,[(.9,.9,mu,.5),(.9,.9,mu,.5),(1,1,.95,.5),(1,1,.95,.5)],ti)
        return s
    def tegole(s,o,u,w,L,H,ti='',buco=None,muschio=.35):
        """tegole vere una per una: o angolo in basso a sinistra visto da fuori, u verso della gronda, w verso il colmo. buco(x,y) -> True salta"""
        if s.d:return s.piana('tegole',o,u,w,L,H,ti)
        o,u,w=A3(o),unit(u),unit(w);n=np.cross(u,w);r=np.random.default_rng(s.r.randrange(1<<30));cu,cv=.182,.333;nx,ny=max(1,round(L/cu)),max(1,round(H/cv));du,dv=L/nx,H/ny;lung=dv*1.16
        xs=np.array([0,.20,.52,.84,1.06])*du;hs=np.array([.004,.044,.060,.022,.002]);K=len(xs);sp=.016
        X,Y=np.meshgrid(np.arange(nx),np.arange(ny));X=X.ravel();Y=Y.ravel()
        if buco is not None:k=np.array([not buco((a+.5)*du,(b+.5)*dv) for a,b in zip(X,Y)]);X,Y=X[k],Y[k]
        m=len(X);jx=r.normal(0,.005,m);jy=r.normal(0,.008,m);gi=r.normal(0,.018,m);al=np.abs(r.normal(0,.004,m));ca=np.clip(r.normal(.5,.22,m),0,1)
        # sopra: due file di punti (sotto e in alto), davanti: il labbro
        b0=np.stack([xs,np.zeros(K),hs+.030],1);b1=np.stack([xs,np.full(K,lung),hs*.94+.004],1);lab=np.stack([xs,np.zeros(K),hs+.030-sp-.012],1);loc=np.concatenate([b0,b1,b0,lab])
        nz=np.gradient(hs,xs);nt=np.stack([-nz,np.full(K,-.08),np.ones(K)],1);nt/=np.linalg.norm(nt,axis=1,keepdims=True);nf=np.tile([0,-1,.1],(K,1));nl=np.concatenate([nt,nt,nf,nf])
        c,q=np.cos(gi)[:,None],np.sin(gi)[:,None];lx=loc[None,:,0]-du/2;ly=loc[None,:,1];gx=lx*c-ly*q+du/2+X[:,None]*du+jx[:,None];gy=lx*q+ly*c+Y[:,None]*dv+jy[:,None];gz=loc[None,:,2]+al[:,None]
        P=o+gx[...,None]*u+gy[...,None]*w+gz[...,None]*n;N=(nl[:,0:1]*u+nl[:,1:2]*w+nl[:,2:3]*n)[None].repeat(m,0)
        ci,cj=r.integers(0,11,m),r.integers(0,6,m);fu=xs/du/1.06;U0=np.concatenate([fu,fu,fu,fu]);V0=np.concatenate([np.full(K,.985),np.full(K,.02),np.full(K,.985),np.full(K,1.05)]);U=np.stack([(ci[:,None]+.02+U0[None]*.96)/11+.0597,(cj[:,None]+V0[None])/6+.0645],-1)*S['tegole'][1]
        i=np.arange(K-1);f1=np.stack([i,i+1,i+1+K,i,i+1+K,i+K],1).ravel();f2=np.stack([i+3*K,i+1+3*K,i+1+2*K,i+3*K,i+1+2*K,i+2*K],1).ravel();I=(np.concatenate([f1,f2])[None]+np.arange(m)[:,None]*4*K).ravel()
        mu=np.clip(1-muschio*np.clip(.35+r.random(m)*.9+(1-Y/ny)*.35,0,1),0,1);ao=np.concatenate([np.ones(K),np.full(K,.55),np.full(K,.7),np.full(K,.35)]);C=np.stack([np.tile(ao,(m,1)),np.full((m,4*K),.92),np.repeat(mu[:,None],4*K,1),np.repeat(ca[:,None],4*K,1)],-1)
        s.v('tegole',P.reshape(-1,3),N.reshape(-1,3),U.reshape(-1,2),I,None,C.reshape(-1,4),ti);return s
    def coppi(s,o,u,w,L,H,ti='',muschio=.3):
        """tetto di coppi: file tonde dalla gronda al colmo, disegno della scansione, bordo ondulato vero"""
        if s.d:return s.piana('tegoleR',o,u,w,L,H,ti)
        o,u,w=A3(o),unit(u),unit(w);n=np.cross(u,w);m=S['tegoleR'][1];du=m/23;nx=max(1,round(L/du));k=L/(nx*du);f=np.array([0,.25,.5,.75]);h=np.array([0,.034,.046,.034]);r=np.random.default_rng(s.r.randrange(1<<30));ny=max(2,int(H/.75));xs=np.append((np.arange(nx)[:,None]+f[None]).ravel(),nx)*du;hs=np.append(np.tile(h,nx),0)
        ys=np.linspace(0,H,ny+1);jz=r.normal(0,.010,(ny+1,nx+1));jz[0]*=.6;ix=np.minimum((xs/du).astype(int),nx);uo=r.integers(0,23)*du;vo=r.random()*m;X,Y=np.meshgrid(xs,ys);Z=hs[None]+jz[:,ix]+.03;P=o+(X*k)[...,None]*u+Y[...,None]*w+Z[...,None]*n
        g=np.gradient(hs,xs);nn=np.stack([-g,np.zeros_like(g),np.ones_like(g)],1);nn/=np.linalg.norm(nn,axis=1,keepdims=True);N=np.repeat((nn[:,0:1]*u+nn[:,2:3]*n)[None],ny+1,0);U=np.stack([X+uo+.0,vo-Y],-1);K=len(xs);i,j=np.meshgrid(np.arange(K-1),np.arange(ny));a=(j*K+i).ravel();I=np.stack([a,a+1,a+1+K,a,a+1+K,a+K],1).ravel()
        C=np.ones((ny+1,K,4));C[...,2]=1-muschio*(.4+.6*r.random((ny+1,K)));C[...,3]=.5;C[...,0]=np.where(h[(np.arange(K)%4)]>0.03,1,.55)[None];s.v('tegoleR',P.reshape(-1,3),N.reshape(-1,3),U.reshape(-1,2),I,None,C.reshape(-1,4),ti)
        P2=np.concatenate([P[0],P[0]-n*.035]);N2=np.tile(-w,(2*K,1));U2=np.concatenate([np.stack([xs+uo,np.full(K,vo)],1),np.stack([xs+uo,np.full(K,vo+.04)],1)]);i=np.arange(K-1);s.v('tegoleR',P2,N2,U2,np.stack([i+K,i+K+1,i+1,i+K,i+1,i],1).ravel(),None,np.tile([.6,.9,.9,.4],(2*K,1)),ti);return s
    def corsi(s,o,u,w,L,H,st='scandole',ti='',file=None,spes=None,muschio=.35,passo=.9,tr=None,mult=1):
        """lastre o scandole: ogni fila e' un gradino vero, allineato alle file della scansione. tr(y) -> (x0,x1) per falde a trapezio"""
        if s.d and tr is None:return s.piana(st,o,u,w,L,H,ti,.015)
        spes=spes or {'ardesia':.012}.get(st,.022);o,u,w=A3(o),unit(u),unit(w);n=np.cross(u,w);m=S[st][1];file=file or {'scandole':26,'ardesia':29}[st];dv=m/file*mult;ny=max(1,round(H/dv));k=H/(ny*dv);r=np.random.default_rng(s.r.randrange(1<<30));vo=r.integers(0,file)*m/file;uo=r.random()*m;P=[];N=[];U=[];I=[];C=[]
        for j in range(ny):
            y0,y1=j*dv*k,(j+1)*dv*k;a0,a1=tr(y0) if tr else (0,L);b0,b1=tr(y1) if tr else (0,L);K=max(1,int((a1-a0)/passo));t=np.linspace(0,1,K+1);z=spes+r.normal(0,.004,K+1);e=len(P);mu=1-muschio*(.3+.7*r.random(K+1));ca=.5+r.normal(0,.08)
            for q,(xx0,xx1,y,zz,v,ao) in enumerate(((a0,a1,y0,z,-j*dv,1.),(b0,b1,y1,np.full(K+1,.002),-(j+1)*dv,.75),(a0,a1,y0,z,-j*dv,.45),(a0,a1,y0,np.full(K+1,-.002),-j*dv+.02,.25))):
                x=xx0+(xx1-xx0)*t;P+=list(o+x[:,None]*u+y*w+zz[:,None]*n);N+=[unit(n-w*spes/dv*.5) if q<2 else unit(n*.35-w)]*(K+1);U+=[(uo+a,vo+v) for a in x];C+=[(ao,.92,mu[i],ca) for i in range(K+1)]
            i=np.arange(K);I.append(np.stack([i,i+1,i+1+K+1,i,i+1+K+1,i+K+1],1).ravel()+e);g=2*(K+1);I.append(np.stack([i+g+K+1,i+g+K+2,i+g+1,i+g+K+1,i+g+1,i+g],1).ravel()+e)
        return s.v(st,P,N,U,np.concatenate(I),None,C,ti)
    def paglia(s,o,u,w,L,H,ti='',spes=.32):
        """tetto di paglia: un materasso spesso dal bordo tondo, pettinato verso la gronda"""
        o,u,w=A3(o),unit(u),unit(w);n=np.cross(u,w);r=np.random.default_rng(s.r.randrange(1<<30));nx=max(4,int(L/.35)) if not s.d else 3;pr=[(.10,-.02),(-.04,.05),(-.10,.14),(-.06,.24),(.06,spes)]+[(H*q,spes+.02) for q in(.15,.35,.6,.85,1.)];K=len(pr);uo=s.caso();P=[];N=[];U=[];C=[];l=0
        for j,(y,z) in enumerate(pr):
            if j:l+=math.dist(pr[j],pr[j-1])
            d=(pr[min(j+1,K-1)][0]-pr[max(j-1,0)][0],pr[min(j+1,K-1)][1]-pr[max(j-1,0)][1]);nn=unit(w*-d[1]+n*d[0])
            for i in range(nx+1):b=r.normal(0,.018);P.append(o+u*(L*i/nx)+w*(y+b)+n*(z+r.normal(0,.016)));N.append(nn);U.append((uo[0]+L*i/nx,uo[1]-l));C.append((.35 if j<1 else .7 if j<3 else 1,.8 if j<5 else 1,.75+.25*r.random(),.5))
        I=[]
        for j in range(K-1):
            for i in range(nx):a=j*(nx+1)+i;I+=[a,a+1,a+nx+2,a,a+nx+2,a+nx+1]
        s.v('paglia',P,N,U,I,None,C,ti)
        for i,f in((0,-1),(nx,1)):     # i fianchi del materasso
            q=[P[j*(nx+1)+i] for j in range(K)];b=[p-n*((p-o)@n)+n*-.02 for p in q];k=len(q);PP=q+b;I=[]
            for j in range(k-1):I+=[j,j+1,j+1+k,j,j+1+k,j+k] if f>0 else [j,j+1+k,j+1,j,j+k,j+1+k]
            s.v('paglia',PP,[u*f]*(2*k),[(uo[0]+(p-o)@n,uo[1]-(p-o)@w) for p in PP],I,None,[(.8,.9,.9,.4)]*(2*k),ti)
        return s
    def colmo(s,a,b,st='tegole',ti='',passo=.36,r=.13):
        """tegole tonde sul colmo, una sull'altra"""
        a,b=A3(a),A3(b);t=unit(b-a);L=np.linalg.norm(b-a);n=max(1,round(L/passo)) if not s.d else max(1,round(L/3));d=L/n;x=unit(np.cross((0,1,0),t));y=np.cross(t,x);q=s.r
        for i in range(n):
            o=a+t*(d*i);k=6;P=[];N=[];U=[];I=[];ci,cj=q.randrange(11),q.randrange(6);rr=r*q.uniform(.96,1.05);j=q.uniform(-.008,.008)
            for e,(l,g) in enumerate(((0,1.10),(d*1.10,.94),(0,1.10),(0,.94))):
                for m in range(k+1):
                    an=math.radians(-8+196*m/k);v=x*math.cos(an)+y*math.sin(an)*.86;P.append(o+t*l+v*rr*g+y*(j-r*.45));N.append(v if e<2 else -t);U.append(((ci+.05+.9*m/k)/11*2+.12,(cj+(.95 if e!=1 else .05))/6*2+.129) if st=='tegole' else (m/k*.4+ci*.3,(l+cj*.2)))
            for m in range(k):g=k+1;I+=[m,m+g,m+g+1,m,m+g+1,m+1,m+2*g,m+2*g+1,m+3*g+1,m+2*g,m+3*g+1,m+3*g]
            P,I=A3(P),np.array(I).reshape(-1,3);c=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);f=np.einsum('ij,ij->i',c,A3(N)[I[:,0]])<0;I[f]=I[f][:,::-1];s.v(st,P,N,U,I,None,[(1,.9,.75,q.random())]*len(P),ti)
        return s
    def camino(s,x,z,y0,y1,w=.8,d=.62,st='mattoni',ti='',vasi=2,M=None):
        M=np.eye(4) if M is None else M;h=y1-y0
        for ry,a,b in((0,w,d),(180,w,d),(90,d,w),(-90,d,w)):s.parete(M@T(x,0,z,ry)@T(0,0,b/2),-a/2,a/2,y0,y1,(),st,ti,0,None,None,0,sporco=.5)
        for i,(k,e) in enumerate(((.10,.10),(.18,.10),(.06,.07))):s.blocco(w+k,e,d+k,M@T(x,y1+[0,.10,.20][i],z),'blocchi','calda',.015,.004,(1,.6,.6))
        for i in range(vasi):
            q=x+(i-(vasi-1)/2)*.34;s.tornio('tegole','cotto',[(.12,0),(.10,.30),(.13,.33),(.13,.38),(.085,.38),(.075,.2)],12,M@T(q,y1+.27,z))
        return s

# ---------------------------------------------------------------- i modelli fatti con i vecchi materiali passano ai nuovi strati
VECCHI={'MI_Brick':('blocchi',''),'MI_UnevenBrick':('pietra',''),'MI_RedBrick':('mattoni',''),'MI_Plaster':('intonaco','crema'),'MI_RockTrim':('blocchi','calda'),'MI_RoundTiles':('tegole',''),'legnoS':('trave','bruno'),'legnoC':('trave','miele'),'calce':('intonaco','bianco'),'calceRossa':('intonaco','rosso'),
 'ferro':('ferro','carbone'),'tegolaFerro':('ferro','verde'),'pietraC':('liscia','fredda'),'lastrico':('lastre',''),'pietraCastello':('blocchi','castello'),'TegoleBlu':('ardesia',''),'tela':('lino','vela'),'oro':('ferro','oro'),'oroP':('ferro','oro'),'rame':('ferro','rame'),'acciaio':('ferro','bianco'),'cuoio':('cuoio',''),'paglia':('paglia','')}
def rinnova(o,tab=None,per=2.,d=0,nome=None):
    """un Mesh del kit coi vecchi nomi -> Muratore con gli strati; le UV del kit valgono metri x .5. Il legno prende la venatura sul lato lungo"""
    tab={**VECCHI,**(tab or {})};m=Muratore(nome or o.name,7,d)
    for k,l in o.p.items():
        for a,c,g,w in zip(l,o.vc[k],o.tg[k],o.w2[k]):
            if k not in tab:m.raw(k,*a,None,c,g,w);m.colors.setdefault(k,o.colors.get(k,[1,1,1,1]));continue
            st,ti=tab[k][:2];U=A3(a[2])*per
            if st in('trave','assiV','boiserie') and np.ptp(U[:,0])>np.ptp(U[:,1]):U=U[:,::-1]
            if st in ORIZ and np.ptp(U[:,0])<np.ptp(U[:,1]):U=U[:,::-1]
            ca=m.r.random();C=np.tile([1,1,1,ca],(len(a[0]),1)) if c is None else c;m.raw('strati',a[0],a[1],U+A3(m.caso()),a[3],None,C,None,(ST[st],TI[ti]))
    m.col=list(o.col);return m
