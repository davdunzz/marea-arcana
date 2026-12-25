"""Le otto bacchette. Asse Y, impugnatura attorno a zero, punta a +0,285. Un solo materiale: colore (radice) nei vertici, alfa = quanto si accende; UV2 = metallo, ruvidezza."""
import numpy as np,math,struct,json,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
TAU=2*np.pi;mm=.001
def lisc(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def campana(x,c,w):return np.exp(-((x-c)/w)**2)
_r=np.random.default_rng(5).random((64,64))
def rum(u,v,s=0):
    """rumore liscio, periodico in u ogni 64 celle"""
    u=np.asarray(u,float)+s*7.3;v=np.asarray(v,float)+s*3.1;i=np.floor(u).astype(int);j=np.floor(v).astype(int);f=u-i;g=v-j;f=f*f*(3-2*f);g=g*g*(3-2*g);a=lambda x,y:_r[x&63,y&63];return (a(i,j)*(1-f)+a(i+1,j)*f)*(1-g)+(a(i,j+1)*(1-f)+a(i+1,j+1)*f)*g
class Pezzo:
    def __init__(s):s.V=[];s.N=[];s.U=[];s.C=[];s.M=[];s.I=[];s.n=0
    def agg(s,V,N,U,C,M,I):s.V.append(V);s.N.append(N);s.U.append(U);s.C.append(C);s.M.append(M);s.I.append(np.asarray(I)+s.n);s.n+=len(V)
    def griglia(s,P,col,met,ruv,luce,uv=None,chiuso=True):
        """P (righe, colonne, 3); la prima e l'ultima colonna coincidono se chiuso"""
        n,m=P.shape[:2]
        if chiuso:Pu=np.roll(P[:,:-1],-1,1)-np.roll(P[:,:-1],1,1);Pu=np.concatenate([Pu,Pu[:,:1]],1)
        else:Pu=np.gradient(P,axis=1)
        Pv=np.gradient(P,axis=0);N=np.cross(Pv,Pu);l=np.linalg.norm(N,axis=-1,keepdims=True);N=N/np.maximum(l,1e-15)
        for r,q in((0,1),(n-1,n-2)):
            if (l[r]<1e-12).any():N[r]=N[q].mean(0)/max(np.linalg.norm(N[q].mean(0)),1e-9)
        b=lambda x,k=():np.broadcast_to(np.asarray(x,float),(n,m)+k).reshape((-1,)+k)
        if uv is None:uv=np.stack(np.meshgrid(np.linspace(0,1,m),np.arange(n)/n),-1)
        i=np.arange((n-1))[:,None]*m+np.arange(m-1);I=np.stack([i,i+m,i+m+1,i,i+m+1,i+1],-1).reshape(-1,3)
        s.agg(P.reshape(-1,3),N.reshape(-1,3),uv.reshape(-1,2),np.concatenate([np.sqrt(np.clip(b(col,(3,)),0,1)),b(luce)[:,None]],1),np.stack([b(met),b(ruv)],1),I)
    def tubo(s,A,r,col,met=0.,ruv=.5,luce=0.,n=10):
        """tubo lungo una curva A con raggio r"""
        A=np.asarray(A,float);r=np.broadcast_to(np.asarray(r,float),(len(A),));T_=np.gradient(A,axis=0);T_/=np.linalg.norm(T_,axis=1,keepdims=True);u=np.cross(T_[0],[.31,.87,.38]);u/=np.linalg.norm(u);P=[]
        for a,t,q in zip(A,T_,r):
            u=u-t*(u@t);u/=np.linalg.norm(u);w=np.cross(t,u);f=-np.linspace(0,TAU,n+1);P.append(a+q*(np.outer(np.cos(f),u)+np.outer(np.sin(f),w)))
        s.griglia(np.array(P),col,met,ruv,luce)
    def sfera(s,c,r,col,met=0.,ruv=.2,luce=0.,n=18,m=26,sch=(1,1,1),facce=False):
        t=np.linspace(0,np.pi,n)[:,None];f=np.linspace(0,TAU,m+1)[None];D=np.stack([np.sin(t)*np.cos(f),-np.cos(t)*np.ones_like(f),np.sin(t)*np.sin(f)],-1)
        P=np.array(c)+D*r*np.array(sch)
        if not facce:s.griglia(P,col,met,ruv,luce);return
        for i in range(n-1):
            for j in range(m):
                q=np.array([P[i,j],P[i+1,j],P[i+1,j+1],P[i,j+1]]);N=np.cross(q[1]-q[0],q[2]-q[0])+np.cross(q[2]-q[0],q[3]-q[0]);N/=max(np.linalg.norm(N),1e-12);k=.75+.35*((i*7+j*5)%5)/4;s.agg(q,np.repeat(N[None],4,0),np.zeros((4,2)),np.repeat(np.append(np.sqrt(np.clip(np.array(col)*k,0,1)),luce)[None],4,0),np.repeat([[met,ruv]],4,0),[[0,1,2],[0,2,3]])
    def tornito(s,y,r,col,met,ruv,luce,asse=None):
        m=r.shape[1]-1
        """r,col,... funzioni gia' valutate sulla griglia (len(y), m+1); asse (len(y),2) sposta il centro"""
        f=np.linspace(0,TAU,m+1);a=np.zeros((len(y),2)) if asse is None else asse;P=np.stack([a[:,:1]+r*np.cos(f),np.repeat(y[:,None],m+1,1),a[:,1:]+r*np.sin(f)],-1);uv=np.stack([np.repeat(f[None]/TAU,len(y),0),np.repeat(y[:,None],m+1,1)*10],-1);s.griglia(P,col,met,ruv,luce,uv)
    def scrivi(s,p):
        V,N,U,C,M,I=[np.concatenate(x) for x in(s.V,s.N,s.U,s.C,s.M,s.I)];B=bytearray();acc=[];bv=[]
        def put(a,t,mm_=False,tg=34962,norm=False):
            while len(B)%4:B.append(0)
            bv.append({'buffer':0,'byteOffset':len(B),'byteLength':a.nbytes,'target':tg});B.extend(a.tobytes());A={'bufferView':len(bv)-1,'componentType':{'float32':5126,'uint32':5125,'uint8':5121}[a.dtype.name],'count':a.size if t=='SCALAR' else len(a),'type':t}
            if norm:A['normalized']=True
            if mm_:A['min']=[float(x) for x in a.min(0)];A['max']=[float(x) for x in a.max(0)]
            acc.append(A);return len(acc)-1
        at={'POSITION':put(V.astype('f4'),'VEC3',True),'NORMAL':put(N.astype('f4'),'VEC3'),'TEXCOORD_0':put(U.astype('f4'),'VEC2'),'TEXCOORD_1':put(M.astype('f4'),'VEC2'),'COLOR_0':put((np.clip(C,0,1)*255+.5).astype('u1'),'VEC4',norm=True)};i=put(I.astype('u4').ravel(),'SCALAR',tg=34963)
        while len(B)%4:B.append(0)
        J={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':'bacchetta','mesh':0}],'meshes':[{'name':'bacchetta','primitives':[{'attributes':at,'indices':i,'material':0}]}],'materials':[{'name':'bacchetta','pbrMetallicRoughness':{'metallicFactor':0}}],'accessors':acc,'bufferViews':bv,'buffers':[{'byteLength':len(B)}]}
        j=json.dumps(J,separators=(',',':')).encode();j+=b' '*(-len(j)%4);open(p,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(B))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(B),0x004E4942)+bytes(B));return len(V),len(I)
m_=44;F=np.linspace(0,TAU,m_+1)[None]
def fitto(n):
    global m_,F;m_=n;F=np.linspace(0,TAU,m_+1)[None]
def righe(*tr):return np.concatenate([np.linspace(a,b,n,endpoint=False) for a,b,n in tr]+[[tr[-1][1]]])
def mix(a,b,t):t=np.asarray(t)[...,None];return np.array(a)*(1-t)+np.array(b)*t
def fusto(y,a=5.0,b=1.9):return (a+(b-a)*lisc(.07,.29,y)**.8)*mm
def punta_(y):return np.sqrt(np.clip(1-((y-.283)/.0021).clip(0,1)**2,0,1))
def anello(p,y0,r,h,col,met=1.,ruv=.28,perle=0,asse=(0,0),lu=0.):
    t=np.linspace(-np.pi/2,np.pi/2,11);Y=y0+np.sin(t)*h/2;R=(r+np.cos(t)*h*.42)[:,None]*np.ones_like(F)
    if perle:R=R+.28*mm*np.cos(t)[:,None]*np.cos(perle*F)
    c=mix(np.array(col)*.55,col,np.cos(t)[:,None]*np.ones_like(F));p.tornito(Y,R,c,met,ruv,lu,asse=np.repeat([asse],len(Y),0))
ORO=(.80,.52,.16);ARG=(.74,.76,.80);RAME=(.72,.34,.17);OTT=(.66,.47,.20)
def artigli(p,y0,y1,r0,r1,n,col,met=1.,ruv=.3,sp=1.3,giro=.5):
    for k in range(n):
        t=np.linspace(0,1,14);a=k*TAU/n+giro*t;r=(r0+(r1-r0)*np.sin(t*np.pi*.62)/np.sin(np.pi*.62)*1.0)*mm*(1-.45*lisc(.72,1,t));p.tubo(np.stack([r*np.cos(a),y0+(y1-y0)*t,r*np.sin(a)],1),(sp*(1-.72*t)+.15)*mm,col,met,ruv,n=8)
def b1():
    p=Pezzo();y=righe((-.0235,.062,110),(.062,.105,56),(.105,.285,150));Y=y[:,None]
    man=(6.35+.62*np.abs(np.cos(2.5*F+Y*TAU/.052))**.7)*mm;man=man*(1-.10*campana(Y,-.0235,.006));fo=5.0*mm+(1.9*mm*(1-lisc(.070,.108,Y)))*np.abs(np.cos(3*F+.6))**.55*lisc(.062,.068,Y);fu=fusto(Y)*(1+.05*(rum(F/TAU*64/4,Y*22)-.5)*4*.5)
    cr=np.abs(rum(F*2/TAU*2*2+Y*26,Y*36,1)-.5);cor=(rum(F*64/TAU/5,Y*60,2)-.5);nodi=sum(campana(Y,c,.0045)*(.5+.5*np.cos(F-a))*q for c,a,q in((.132,1.,1.5),(.171,3.6,1.2),(.214,5.4,.9)))*mm
    r=np.where(Y<.062,man,np.where(Y<.105,fo*(1-lisc(.095,.105,Y))+np.maximum(fu,0)*lisc(.095,.105,Y),fu));r=r+cor*.30*mm*lisc(.09,.11,Y)+nodi*lisc(.10,.115,Y);crepa=(1-lisc(.0,.030,cr))*lisc(.112,.125,Y)*(1-lisc(.262,.28,Y));r=(r-crepa*.45*mm)*punta_(Y)
    cav=lisc(.0,.9,np.abs(np.cos(2.5*F+Y*TAU/.052))**.7);g=rum(F*64/TAU/3,Y*18,3)*.6+rum(F*64/TAU/1.5,Y*70,4)*.4;c=mix((.050,.019,.006),(.215,.092,.031),np.where(Y<.062,cav*.8+g*.25,.25+g*.8)*.95);c=mix(c,(.05,.02,.01),crepa*.8);a=np.stack([np.sin(y*31)*1.1*mm*lisc(.09,.2,y),np.sin(y*23+1)*.9*mm*lisc(.09,.2,y)],1)
    p.tornito(y,r,c,0.,.44+.2*g*0,crepa*.95,asse=a);anello(p,.064,6.4*mm,4.2*mm,RAME,perle=16);anello(p,.0585,6.5*mm,1.6*mm,RAME);anello(p,-.0225,5.6*mm,3.0*mm,RAME,perle=12)
    p.sfera((0,-.0315,0),7.4*mm,(.85,.20,.02),0,.10,.50,7,9,(1,1.1,1),True);artigli(p,-.0225,-.0378,5.2,8.2,5,RAME);return p
def treccia(Y,n,a,rs,passo,f0=0.):
    r=np.zeros((len(Y),m_+1));q=np.full_like(r,9.)
    for k in range(n):
        d=(F-(TAU*k/n+f0+passo)+np.pi)%TAU-np.pi;s=a*np.sin(d);ok=np.abs(s)<rs;x=np.where(ok&(np.cos(d)>-.2),a*np.cos(d)+np.sqrt(np.maximum(rs*rs-s*s,0)),0);q=np.where(x>r,np.abs(s)/rs,q);r=np.maximum(r,x)
    return r,q
def b2():
    p=Pezzo();y=righe((-.0225,.070,130),(.070,.285,190));Y=y[:,None];giro=np.where(Y<.07,Y*TAU/.058,.07*TAU/.058+(Y-.07)*TAU/.105);gr=(1-lisc(.055,.10,Y));a=(3.0*gr+1.75*(1-gr)*(1-.62*lisc(.10,.285,Y)))*mm;rs=(3.85*gr+3.15*(1-gr)*(1-.60*lisc(.10,.285,Y)))*mm
    r,q=treccia(Y,3,a,rs,giro);vn=rum(F*64/TAU/2.5+giro*3,Y*30,1);fi=rum(F*64/TAU/1.2+giro*9,Y*24,5);r=(r-(1-lisc(.0,.35,fi))*.16*mm+(vn-.5)*.35*mm)*punta_(Y);inc=lisc(.62,1.,q);c=mix(mix((.145,.135,.105),(.36,.335,.265),vn*.6+fi*.5),(.014,.050,.036),inc*.92)
    ax=np.stack([np.sin(y*26+.6)*1.3*mm*lisc(.08,.2,y),np.cos(y*21)*1.0*mm*lisc(.08,.2,y)-1.0*mm*lisc(.08,.2,y)],1);p.tornito(y,r,c,0.,.62-.2*inc,inc*lisc(.09,.12,Y)*.8,asse=ax)
    t=np.linspace(0,1,150);ya=.078+t*.150;an=t*TAU*2.4+1.;ra=np.interp(ya,y,r.max(1))+.35*mm;A=np.stack([ra*np.cos(an)+np.interp(ya,y,ax[:,0]),ya,ra*np.sin(an)+np.interp(ya,y,ax[:,1])],1);p.tubo(A,(.95-.6*t)*mm,(.055,.21,.115),0,.35,n=8)
    for k in range(9):i=12+k*14;d=A[i]-np.array([np.interp(ya[i],y,ax[:,0]),ya[i],np.interp(ya[i],y,ax[:,1])]);d/=np.linalg.norm(d);p.sfera(A[i]+d*.9*mm,(1.5-.09*k)*mm,(.09,.33,.16),0,.25,0,9,12,(1,1.35,1))
    anello(p,.0725,5.6*mm,3.2*mm,ARG,perle=18);anello(p,.0685,6.1*mm,1.4*mm,ARG);anello(p,-.0215,5.7*mm,3.0*mm,ARG,perle=14)
    f=np.linspace(-2.35,2.35,46);R=8.2*mm;p.tubo(np.stack([R*np.sin(f)*0+R*np.cos(f+np.pi/2+.35),-.0335+R*np.sin(f+np.pi/2+.35)*-1*-1,np.zeros_like(f)],1)*np.array([1,1,1]),(.35+2.15*np.cos(f*.668)**1.2)*mm,ARG,1.,.22,n=12);p.sfera((-.6*mm,-.0325,0),4.1*mm,(.86,.90,.88),0,.14,.42);return p
def b3():
    p=Pezzo();y=righe((-.0225,.064,150),(.064,.100,40),(.100,.285,170));Y=y[:,None];s=np.pi/3
    esa=np.cos(s/2)/np.cos((F+Y*9.)%s-s/2);man=6.95*mm*esa*(1-.09*np.cos(Y*TAU/.029));zg=lambda v:np.abs(((v*1.0)%1)*2-1)
    fu=fusto(Y,5.1,1.8)*(np.cos(s/2)/np.cos((F+Y*2.)%s-s/2))**.8;r=np.where(Y<.064,man,np.where(Y<.1,fu+(1.1*mm)*(1-lisc(.066,.1,Y))*np.maximum(np.cos(6*F),0),fu))
    d1=np.abs((F-(1.2+Y*17+(zg(Y/.034)-.5)*1.25)+np.pi)%TAU-np.pi)*np.maximum(r,1e-4)/mm;d2=np.abs((F-(4.1+Y*12-(zg(Y/.047+.3)-.5)*1.3)+np.pi)%TAU-np.pi)*np.maximum(r,1e-4)/mm;f1=(1-lisc(.42,.72,d1))*lisc(.078,.088,Y)*(1-lisc(.268,.28,Y));f2=(1-lisc(.25,.55,d2))*lisc(.10,.125,Y)*(1-lisc(.21,.24,Y));ful=np.maximum(f1,f2)
    d3=np.abs((F-(2.4+(zg(Y/.021)-.5)*.75)+np.pi)%TAU-np.pi)*6.9;fi=(1-lisc(.35,.6,d3))*(Y<.055)*(Y>-.014);d4=np.abs((F-(2.4+np.pi+(zg(Y/.021)-.5)*.75)+np.pi)%TAU-np.pi)*6.9;fi=np.maximum(fi,(1-lisc(.35,.6,d4))*(Y<.055)*(Y>-.014))
    r=(r-ful*.5*mm-fi*.12*mm)*punta_(Y);g=rum(F*64/TAU/2,Y*34,2);c=mix((.006,.004,.008),(.030,.020,.036),g);c=mix(c,ARG,fi);c=mix(c,(.30,.14,.48),ful*.6);k=np.cumsum(np.where(y>.1,1,0))/100.;ax=np.stack([(np.abs((y*17)%2-1)-.5)*2.0*mm*lisc(.10,.17,y),(np.abs((y*13+.4)%2-1)-.5)*1.6*mm*lisc(.10,.17,y)],1);ax-=ax[0]
    p.tornito(y,r,c,fi,.24+fi*.02,ful,asse=ax);anello(p,.0655,6.2*mm,3.4*mm,ARG,perle=6);anello(p,-.0215,6.0*mm,2.8*mm,ARG)
    for i in range(6):
        a=i*TAU/6+.3;t=np.linspace(0,1,12);R=(6.9-1.4*t)*mm;p.tubo(np.stack([R*np.cos(a+t*.35),.066+t*.0165,R*np.sin(a+t*.35)],1),(1.25*(1-t)+.12)*mm,ARG,1.,.25,n=7)
    q=np.array([[0,-.0205],[5.3*mm,-.0235],[6.3*mm,-.0300],[4.6*mm,-.0365],[0,-.0440]]);H=6
    for i in range(4):
        for j in range(H):
            f0,f1_=j*TAU/H+.2,(j+1)*TAU/H+.2;P=lambda k,f:np.array([q[k,0]*np.cos(f),q[k,1],q[k,0]*np.sin(f)]);Q=np.array([P(i,f0),P(i,f1_),P(i+1,f1_),P(i+1,f0)]);N=np.cross(Q[2]-Q[0],Q[3]-Q[1]);N/=np.linalg.norm(N);N*=np.sign(N@(Q.mean(0)-[0,-.031,0]));I=[[0,1,2],[0,2,3]] if np.cross(Q[1]-Q[0],Q[2]-Q[0])@N<0 or np.cross(Q[2]-Q[0],Q[3]-Q[0])@N<0 else [[0,2,1],[0,3,2]];kk=.6+.5*((i*3+j*5)%4)/3;p.agg(Q,np.repeat(N[None],4,0),np.zeros((4,2)),np.repeat(np.append(np.sqrt(np.array([.36,.13,.72])*kk),.55)[None],4,0),np.repeat([[0,.08]],4,0),I)
    artigli(p,-.0215,-.0335,5.4,7.2,6,ARG,sp=1.0,giro=.0);return p
def b4():
    p=Pezzo();y=righe((-.0215,.066,110),(.066,.285,210));Y=y[:,None];g=np.random.default_rng(4);man=(6.45+.35*np.cos(Y*TAU/.0125))*mm;b=np.zeros((len(y),m_+1))
    for k in range(230):
        yc=g.uniform(-.02,.272);a=g.uniform(0,TAU);w=g.uniform(1.1,2.4)*(1-.45*lisc(.1,.28,yc));da=((F-a+np.pi)%TAU-np.pi)*5.2*(1-.55*lisc(.07,.28,yc));d2=(da**2+((Y-yc)/mm)**2)/w**2;b=np.maximum(b,np.exp(-d2)*w*.42)
    fu=fusto(Y,5.3,2.0);r=(np.where(Y<.066,man,fu)+b*mm*np.where(Y<.06,.45,1.))*punta_(Y);c=mix((.17,.010,.008),(.56,.070,.045),np.clip(b*1.15+.12*rum(F*64/TAU/2,Y*50,1),0,1));c=mix(c,(.95,.72,.60),lisc(.78,.98,b/ (b.max()*.72)));ax=np.stack([np.sin(y*29)*1.7*mm*lisc(.08,.18,y),np.sin(y*37+2)*1.2*mm*lisc(.08,.18,y)],1);p.tornito(y,r,c,0.,.38,lisc(.70,.95,b/(b.max()*.72))*lisc(.08,.1,Y)*.6,asse=ax)
    for k,(yb,a,l) in enumerate(((.084,.4,15),(.098,2.6,13),(.112,4.7,14),(.136,1.5,10),(.158,3.6,9),(.186,5.6,7))):
        t=np.linspace(0,1,16);c0=np.array([np.interp(yb,y,ax[:,0]),yb,np.interp(yb,y,ax[:,1])]);d=np.array([np.cos(a),0,np.sin(a)]);A=c0+np.outer(4*mm+t*l*mm*.62,d)*1+np.outer(t**1.25*l*mm*.95,[0,1,0]);p.tubo(A,(1.75*(1-t)**.55*(1-.02*k)+.42)*mm,(.66,.085,.06),0,.4,n=9);p.sfera(A[-1],.95*mm,(.95,.66,.54),0,.35,.5,8,10)
        m=8;A2=A[m]+np.outer(t*l*mm*.42,d*.35+np.array([-d[2],0,d[0]])*.8)+np.outer(t*l*mm*.4,[0,1,0]);p.tubo(A2,(1.05*(1-t)**.6+.3)*mm,(.70,.10,.075),0,.4,n=7);p.sfera(A2[-1],.65*mm,(.95,.66,.54),0,.35,.5,7,8)
    anello(p,.0675,6.4*mm,3.8*mm,ORO,perle=20);anello(p,-.0205,6.2*mm,3.0*mm,ORO,perle=14);p.sfera((0,-.0300,0),7.6*mm,(.90,.84,.80),0,.12,.12);artigli(p,-.021,-.0325,5.6,8.1,4,ORO,sp=1.15,giro=.9);return p
def b5():
    p=Pezzo();y=righe((-.0235,.064,250),(.064,.285,170));Y=y[:,None];tw=np.where(Y<.064,0,(Y-.064)*TAU/.030*1.0);sp=np.abs(np.sin((F*2-tw)*.5));fu=fusto(Y,5.7,1.35)*(1-.13*(1-lisc(.0,.42,sp)))
    man=6.75*mm-.35*mm*campana(Y,.02,.03);on=lambda y0,fr,am:np.abs(Y-y0-am*np.sin(F*fr+y0*900))/mm;ink=np.zeros((len(y),m_+1))
    for y0,fr,am,w in((-.0145,5,.0011,.36),(-.0112,5,.0011,.30),(.0490,6,.0010,.34),(.0525,6,.0010,.30)):ink=np.maximum(ink,1-lisc(w,w+.35,on(y0,fr,am)))
    for y0 in(-.0185,.0565,.0015,.0365):ink=np.maximum(ink,1-lisc(.18,.46,np.abs(Y-y0)/mm))
    for a in(.9,.9+np.pi):          # una balena incisa su ogni lato
        u=((F-a+np.pi)%TAU-np.pi)*6.75;v=(Y-.019)/mm;co=np.hypot(u/3.4,(v+1)/(8.2-1.2*u*.2));bal=(np.abs(co-1)<.085)*1.+((np.hypot(u-2.2,v+5.5)<.62)*1.);co2=np.abs(v-9.5-np.abs(u)*.55)+np.maximum(np.abs(u)-5.2,0)*5;bal=np.maximum(bal,(co2<.55)*1.);riga=((np.abs((v*1.0+u*.3)%1.5-.75)<.17)&(co<1)&(u<-.4))*1.;ink=np.maximum(ink,np.maximum(bal,riga)*(np.abs(u)<7))
    r=(np.where(Y<.064,man,fu)-ink*.14*mm)*punta_(Y);g=rum(F*64/TAU/4,Y*14,1);c=mix((.42,.32,.18),(.70,.61,.45),g*.7+.3*np.where(Y<.064,.8,lisc(.0,.5,sp)));c=np.where((Y<.064)[...,None],c,mix((.27,.17,.08),c,lisc(.0,.40,sp)));c=mix(c,(.035,.025,.03),ink*.92);p.tornito(y,r,c,0.,.34,(1-lisc(.0,.16,sp))*lisc(.075,.09,Y)*.55)
    anello(p,.0650,6.3*mm,3.6*mm,OTT,perle=0);anello(p,.0607,6.8*mm,1.5*mm,OTT);anello(p,-.0225,6.6*mm,3.2*mm,OTT,perle=24)
    q=np.linspace(0,1,14)[:,None];R=np.where(q<.8,8.0,8.0*np.sqrt(np.clip(1-((q-.8)/.2)**2,0,1)))*mm*np.ones_like(F);R[0]=0;Yq=-.0240-q[:,0]*.0085;p.tornito(Yq[::-1],R[::-1],OTT,1.,.3,0.);t=np.linspace(0,TAU,9)
    for k in range(4):
        a=k*np.pi/2;d=np.array([np.cos(a),0,np.sin(a)]);n_=np.array([-d[2],0,d[0]]);L=6.4 if k%2==0 else 4.2;b=np.array([0,-.03275,0]);V=np.array([b+d*L*mm,b+n_*1.3*mm,b-n_*1.3*mm,b+np.array([0,-1.1*mm,0])]);I=[[0,1,3],[2,0,3]];
        for i in I:
            T3=V[i];N=np.cross(T3[1]-T3[0],T3[2]-T3[0]);N/=np.linalg.norm(N);ord_=[0,1,2]
            if N[1]>0:N=-N
            if np.cross(T3[1]-T3[0],T3[2]-T3[0])@N>0:ord_=[0,2,1]
            p.agg(T3,np.repeat(N[None],3,0),np.zeros((3,2)),np.repeat(np.append(np.sqrt((.62,.09,.05) if k==0 else (.92,.9,.84)),0.)[None],3,0),np.repeat([[0,.4]],3,0),[ord_])
    return p
def b6():
    p=Pezzo();y=righe((-.0225,.066,80),(.066,.285,150));Y=y[:,None];g=rum(F*64/TAU/6,Y*26,1);bo=lisc(.80,.93,rum(F*64/TAU/1.6,Y*150,2));fu=fusto(Y,5.0,1.7)*(1+.05*np.sin(Y*TAU/.031));r=(np.where(Y<.066,5.7*mm,fu)+(g-.5)*.3*mm)*punta_(Y);c=mix((.030,.21,.215),(.17,.58,.52),g);c=mix(c,(.62,.95,.88),bo*.8);p.tornito(y,r,c,0.,.10,.20+.35*lisc(.08,.26,Y)+bo*.45)
    for k in range(4):t=np.linspace(0,1,80);a=k*TAU/4+t*TAU*1.05;R=6.25*mm;p.tubo(np.stack([R*np.cos(a),-.021+t*.086,R*np.sin(a)],1),.72*mm,OTT,1.,.3,n=8)
    for k in range(2):t=np.linspace(0,1,120);a=k*np.pi+t*TAU*2.6;ya=.068+t*.105;R=np.interp(ya,y,r.max(1))+.25*mm;p.tubo(np.stack([R*np.cos(a),ya,R*np.sin(a)],1),(.62-.42*t)*mm,OTT,1.,.3,n=7)
    anello(p,.0665,6.1*mm,4.2*mm,OTT,perle=12);anello(p,-.0215,6.0*mm,3.4*mm,OTT,perle=12);p.sfera((0,-.0325,0),5.2*mm,(1.,.80,.42),0,.1,1.,14,18,(1,1.25,1))
    for k in range(6):a=k*TAU/6;t=np.linspace(0,1,14);R=(5.6+1.4*np.sin(t*np.pi))*mm*(1-.6*lisc(.8,1,t));p.tubo(np.stack([R*np.cos(a),-.0225-t*.0195,R*np.sin(a)],1),.62*mm,OTT,1.,.3,n=7)
    anello(p,-.0418,1.6*mm,2.4*mm,OTT);p.sfera((0,-.0438,0),1.7*mm,OTT,1.,.3,0,9,12);return p
def b7():
    p=Pezzo();y=righe((-.0225,.064,140),(.064,.285,260));Y=y[:,None];fi=lisc(.80,.92,rum(F*64/TAU/1.3,Y*170,3));ven=(1-lisc(.0,.05,np.abs(rum(F*64/TAU/9,Y*40,4)-.5)));lap=mix((.005,.014,.095),(.016,.050,.25),rum(F*64/TAU/5,Y*34,1));man=6.75*mm*np.ones_like(F)*np.ones_like(Y)
    sc=F*3+Y*TAU/.0165;on=np.abs((((Y/.0088)+.42*np.sin(F*4+np.floor(Y/.0088)*np.pi))%1)-.5)*2;inc=(1-lisc(.10,.34,on))*lisc(.07,.078,Y)*(1-lisc(.25,.275,Y));fu=fusto(Y,5.1,1.9);r=(np.where(Y<.064,man,fu)-inc*.34*mm)*punta_(Y);oro=mix(np.array(ORO)*1.02,(.10,.045,.01),inc*.9);c=np.where((Y<.064)[...,None],mix(lap,ORO,np.maximum(fi,ven*.75)),oro);me=np.where(Y<.064,np.maximum(fi,ven*.75),1.);p.tornito(y,r,c,me,np.where(Y<.064,.13,.24+.3*inc),inc*.35)
    for k in range(3):t=np.linspace(0,1,70);a=k*TAU/3-t*TAU*.8;p.tubo(np.stack([6.85*mm*np.cos(a),-.021+t*.084,6.85*mm*np.sin(a)],1),.55*mm,ORO,1.,.22,n=7)
    anello(p,.0650,6.4*mm,4.4*mm,ORO,perle=18);anello(p,.0607,6.9*mm,1.5*mm,ORO);anello(p,-.0215,6.5*mm,3.2*mm,ORO,perle=18);p.sfera((0,-.0310,0),7.4*mm,(.02,.06,.32),0,.08,.10)
    for k in range(3):a=k*TAU/3;t=np.linspace(0,1,20);q=t*np.pi*.94;p.tubo(np.stack([7.7*mm*np.sin(q)*np.cos(a),-.0310+7.7*mm*np.cos(q),7.7*mm*np.sin(q)*np.sin(a)],1),.65*mm,ORO,1.,.22,n=7)
    p.sfera((0,-.0392,0),1.8*mm,ORO,1.,.2,0,9,12);return p
def b8():
    p=Pezzo();y=righe((-.0225,.066,110),(.066,.285,230));Y=y[:,None];v=np.zeros((len(y),m_+1));rim=v.copy();buco=v.copy();k=0;yy=.078
    while yy<.268:
        q=1-.62*lisc(.07,.28,yy);w=2.5*q
        for a in(np.pi-.42,np.pi+.42):
            yc=yy+(.5*w*mm if a>np.pi else 0);d=np.hypot(((F-a+np.pi)%TAU-np.pi)*5.4*q,(Y-yc)/mm)/w;rim=np.maximum(rim,np.exp(-((d-.72)/.24)**2)*q);buco=np.maximum(buco,1-lisc(.30,.62,d))
        yy+=w*2.05*mm
    fu=fusto(Y,5.6,1.5);co=(Y*TAU/.0062+F)%TAU;man=(6.2+.62*np.abs(np.sin(co/2)))*mm;pu=lisc(.72,.9,rum(F*64/TAU/2.2,Y*95,6))*lisc(.075,.09,Y)*(1-lisc(.2,.6,rim+buco));r=(np.where(Y<.066,man,fu+rim*.95*mm-buco*.45*mm))*punta_(Y);g=rum(F*64/TAU/4,Y*30,1);dorso=.5+.5*np.cos(F);c=mix((.030,.070,.080),(.012,.022,.034),dorso);c=mix(c,(.10,.17,.17),g*.45);c=mix(c,(.36,.44,.40),np.clip(rim*.9,0,1));c=mix(c,(.05,.03,.045),buco);fun=mix((.055,.028,.012),(.19,.115,.055),np.abs(np.sin(co/2)));c=np.where((Y<.066)[...,None],fun,c);ax=np.stack([np.sin((y-.09)*38)*3.0*mm*lisc(.09,.19,y),np.cos((y-.09)*30)*2.0*mm*lisc(.09,.19,y)-2.0*mm*lisc(.09,.19,y)],1);p.tornito(y,r,c,0.,np.where(Y<.066,.8,.2),pu*.95,asse=ax)
    anello(p,.0675,6.3*mm,4.0*mm,(.12,.17,.17),ruv=.35,perle=9);anello(p,-.0215,6.2*mm,3.4*mm,(.12,.17,.17),ruv=.35,perle=9)
    t=np.linspace(0,np.pi,30)[:,None];f=F;D=np.stack([np.sin(t)*np.cos(f),np.cos(t)*-1*np.ones_like(f),np.sin(t)*np.sin(f)],-1);P=np.array([0,-.0310,0])+D*7.6*mm;an=np.degrees(np.arccos(np.clip(-D[...,1],-1,1)));iri=(an<48);pup=(an<44)&(np.abs(D[...,0])<.13*np.sqrt(np.clip(1-(D[...,2]/.72)**2,0,1)));c=np.where(iri[...,None],mix((.06,.50,.47),(.60,.95,.35),lisc(12,48,an)),np.array((.60,.62,.50)));c=np.where(pup[...,None],np.array((.004,.006,.01)),c);c=np.where((np.abs(an-49)<4)[...,None],np.array((.01,.03,.035)),c);p.griglia(P,c,0.,.06,np.where(iri&~pup,.6,0.));artigli(p,-.021,-.0325,5.8,8.2,5,(.05,.085,.09),0,.25,1.7,.7);return p
if __name__=='__main__':
    O='/home/claude/marea-arcana/assets/models/oggetti/';sel=[int(a) for a in sys.argv[1:]] or range(1,9)
    for k in sel:fitto({3:84,5:112,7:80}.get(k,48));print('bacchetta',k,*globals()['b%d'%k]().scrivi(O+'bacchetta%d.glb'%k))
