"""Le costruzioni delle Isole Senza Nome: palafitta, campanile sommerso, fornace del vetro, il veliero spezzato in due. Misure e collisioni come prima.
   python3 tools/hd/isole.py [palafitta campanile fornace poppa prua]"""
import sys
from borgo import *
from kit import Mesh,write
OA='/home/claude/marea-arcana/assets/models/arcipelago/'
def bagna(m,y0,y1,k0=.15):
    """alghe e umido: dal tutto verde sotto y0 al pulito sopra y1"""
    for i,_ in enumerate(m.w2.get('strati',[])):
        P=m.p['strati'][i][0];C=m.vc['strati'][i];k=np.clip((P[:,1]-y0)/(y1-y0),0,1);C[:,1]=np.minimum(C[:,1],k0+(1-k0)*k);C[:,2]=np.minimum(C[:,2],.05+.95*np.clip(k*1.15,0,1))
# ---------------------------------------------------------------- la palafitta dei pescatori
def palafitta(d=0):
    m=Muratore('palafitta_%d'%d,9,d);r=random.Random(9);w,L=9.2,11.1;p=.235;n=int(L/p)
    if d:m.faccia('assi',(-w/2,0,L/2),(w/2,0,L/2),(w/2,0,-L/2),(-w/2,0,-L/2),None,'miele',[(1,.8,.9)]*4)
    else:
        for i in range(n):
            z=-L/2+p*(i+.5);g=r.uniform(-1.6,1.6)
            for a,b in((-w/2+r.uniform(-.12,.05),g-.006),(g+.006,w/2+r.uniform(-.05,.12))):m.asse(b-a,.05,p-.014,T((a+b)/2,-.05+r.uniform(-.006,.006),z,r.uniform(-.25,.25)),'trave',r.choice(['miele','','','miele','bruno']),'x',(1,.75+.25*r.random(),.85),.006,.007)
    for z in(-4.6,-1.5,1.5,4.6):m.trave((-w/2-.12,-.20,z),(w/2+.12,-.20,z),.24,.26,None,'bruno',(0,1,0),5)
    for x in(-4.3,0,4.3):m.trave((x,-.42,-L/2-.1),(x,-.42,L/2+.1),.22,.24,None,'bruno',(0,1,0),6)
    for x in(-4.3,0,4.3):
        for z in(-5,0,5):
            su=1.25+r.uniform(-.1,.15) if x and z else -.06;h=7.4+su;yv=lambda y:(1,min(1,max(.1,(y-3.9)/1.8)),min(1,max(0.,(y-4.1)/1.8)));m.tornio('trave','bruno',[(.17,0),(.20,1.9),(.19,4.6),(.18,6.2),(.165,h-.05),(.13,h),(0,h+.01)],12,T(x+r.normalvariate(0,.05),-7.4,z,r.uniform(0,90),1,r.normalvariate(0,.8),r.normalvariate(0,.8)),True,None,360,yv)
            if not d and su>0:
                for q in range(4):m.anello(T(x,-.36+.045*q,z,0,1,90),.20,.021,12,'lino','corda')
    if not d:
        for x in(-4.3,4.3):
            for a,b in((-5,0),(5,0)):m.trave((x,-3.6,a),(x,-.6,b),.13,.13,None,'bruno',(1,0,0),3,.01,.008,'trave',(1,.35,.3))
        for z in(-5,5):
            for a,b in((-4.3,0),(4.3,0)):m.trave((a,-3.6,z),(b,-.6,z),.13,.13,None,'bruno',(0,0,1),3,.01,.008,'trave',(1,.35,.3))
    def ringhiera(a,b,k):
        a,b=A3(a),A3(b);k=max(1,k)
        for i in range(k+1):q=a+(b-a)*i/k;m.trave(q,q+A3((0,1.02+r.uniform(-.02,.03),0)),.10,.10,None,'bruno',(0,0,1),2)
        m.trave(a+A3((0,.98,0)),b+A3((0,.98,0)),.085,.10,None,'miele',(0,1,0),max(2,k*2))
        if not d:
            for i in range(k):q0,q1=a+(b-a)*i/k,a+(b-a)*(i+1)/k;m.tubo('lino','corda',[tuple(q0+(q1-q0)*t+A3((0,.56-.13*math.sin(math.pi*t),0))) for t in np.linspace(0,1,7)],.017,5)
    for x in(-4.4,4.4):ringhiera((x,0,-5.3),(x,0,5.3),6);m.colbox(.14,1.05,10.4,T(x,0,0))
    for a,b in((-4.4,-1.1),(1.1,4.4)):ringhiera((a,0,-5.3),(b,0,-5.3),2);m.colbox(b-a,1.05,.14,T((a+b)/2,0,-5.3))
    m.colbox(9.2,.34,11.1,T(0,-.34,0))
    for k in range(12):m.asse(1.72+r.uniform(-.03,.03),.05,.33,T(0,-.14-k*.24,5.75+k*.36,r.uniform(-.6,.6)),'trave',r.choice(['miele','','bruno']),'x',(1,max(.2,.9-k*.07),max(.1,.9-k*.08)),.006,.007)
    for s in(-1,1):
        m.trave((s*.80,-.26,5.45),(s*.80,-3.16,9.9),.10,.24,None,'bruno',(0,1,0),6,.01,.008,'trave',(1,.6,.5))
        for k in(0,1,2):z=5.75+k*1.95;y=-.14-(z-5.75)/.36*.24;m.trave((s*.92,y-.1,z),(s*.92,y+.95,z),.075,.075,None,'bruno',(0,0,1),2)
        if not d:m.tubo('lino','corda',[(s*.92,.78-t*2.6+.0-.10*math.sin(t*2*math.pi)**2,5.75+t*3.9) for t in np.linspace(0,1,13)],.018,5)
    m.colmesh([[-.9,-.05,5.5],[.9,-.05,5.5],[.9,-2.95,9.9],[-.9,-2.95,9.9]],[0,1,2,0,2,3,0,2,1,0,3,2]);return m
# ---------------------------------------------------------------- il campanile sommerso
def campanile(d=0):
    m=Muratore('campanile_%d'%d,7,d);r=random.Random(7);w=5.2
    for si,(ry,pos,L) in enumerate(LATI(w,w)):
        x,z=pos(0);M=T(x,0,z,ry);B=[(-.30,.30,1.0+k*2.4,2.5+k*2.4) for k in range(3)]
        m.parete(M,-L/2,L/2,-1.5,7.0,B,'blocchi','calda' if si%2 else '',0,None,7.0,.40)
        for b in B:
            m.faccia('ferro',(b[0],b[2],-.36),(b[1],b[2],-.36),(b[1],b[3],-.36),(b[0],b[3],-.36),M,'nero',[(.2,1,1)]*4)
            for s in(-1,1):
                for u in range(5):m.blocco(.18 if u%2 else .27,.29,.13,M@T(s*(.30+(.09 if u%2 else .135)),b[2]+.30*u,-.02),'blocchi','calda',.014,.005)
            m.blocco(1.06,.26,.16,M@T(0,b[3],-.02),'blocchi','calda',.02,.005);m.blocco(.96,.14,.22,M@T(0,b[2]-.14,.01),'blocchi','calda',.02,.005)
        # la loggia: un arco per lato
        ri,re=1.37,1.66;yc=9.55;K=11
        for zz,vs in((0.,False),(-1.0,True)):
            for k in range(K):
                t0,t1=math.pi*k/K,math.pi*(k+1)/K;a,b=(math.cos(t0)*ri,yc+math.sin(t0)*ri*.95,zz),(math.cos(t1)*ri,yc+math.sin(t1)*ri*.95,zz);q=[a,b,(b[0],11.36,zz),(a[0],11.36,zz)];m.faccia('blocchi',*(q[::-1] if not vs else q),M@T(0,0,-.10),'calda' if si%2 else '')
                if not vs:m.faccia('blocchi',(a[0],a[1],-1.0),(a[0],a[1],0),(b[0],b[1],0),(b[0],b[1],-1.0),M@T(0,0,-.10),'calda',[(.55,1,1)]*4)
        if not d:
            for k in range(K):t=math.pi*(k+.5)/K;m.blocco(.30,.36,.20,M@T(math.cos(t)*(ri+.02),yc+math.sin(t)*(ri+.02)*.95,-.06,0,1,0,math.degrees(t)-90),'blocchi','calda',.022,.006)
    for sx in(1,-1):
        for sz in(1,-1):
            conci(m,sx*w/2,sz*w/2,-1.5,7.0,sx,sz,'blocchi','calda',.62,.38);y=7.45;k=0
            while y<11.34:
                h=min(.44,11.35-y);m.blocco(1.16 if k%2 else 1.10,h-.008,1.10 if k%2 else 1.16,T(sx*1.95,y,sz*1.95,r.uniform(-.5,.5)),'blocchi','calda' if (k+sx+sz)%3 else '',.024,.006);y+=h;k+=1
            m.blocco(1.34,.16,1.34,T(sx*1.95,9.46,sz*1.95),'blocchi','calda',.03,.004)
    cornice(m,w,7.0,'blocchi','calda',.45,.32);cornice(m,w-.1,11.35,'blocchi','calda',.5,.36);m.faccia('lastre',(-w/2,7.45,w/2),(w/2,7.45,w/2),(w/2,7.45,-w/2),(-w/2,7.45,-w/2),None,'',[(.85,.7,.6)]*4)
    m.faccia('assi',(-w/2,11.36,-w/2),(w/2,11.36,-w/2),(w/2,11.36,w/2),(-w/2,11.36,w/2),None,'bruno',[(.4,1,1)]*4);m.trave((-w/2,10.9,0),(w/2,10.9,0),.24,.28,None,'bruno',(0,1,0),3)
    guglia_q(m,w+.2,11.83,8.2,'ardesia','',.30);bagna(m,2.5,10.5,.18)
    m.colbox(w,8.5,w,T(0,-1.5,0));m.colbox(w*1.12,.45,w*1.12,T(0,7.0,0));m.colbox(w*1.14,.5,w*1.14,T(0,11.35,0))
    for sx in(-1,1):
        for sz in(-1,1):m.colbox(1.15,3.9,1.15,T(sx*1.95,7.45,sz*1.95))
    return m
# ---------------------------------------------------------------- la fornace del vetro
def fornace(d=0):
    m=Muratore('fornace_%d'%d,8,d);r=random.Random(8);fu=lambda y:(1,min(1,.55+y*.4),min(1,.35+y*.5)) if y<4.4 else (max(.12,1-(y-4.4)*.75),1,1)
    m.tornio('mattoni','',[(2.52,0),(2.55,.5),(2.55,1.0),(2.48,1.4),(2.35,1.8),(2.08,2.22),(1.75,2.6),(1.30,2.90),(.90,3.06),(.62,3.16)],30 if not d else 12,None,True,None,360,fu)
    m.tornio('mattoni','',[(.62,3.08),(.60,3.6),(.56,5.2),(.56,5.32)],14 if not d else 8,None,True,None,360,fu);m.tornio('mattoni','calda' if 'calda' in TI else '',[(.56,5.30),(.70,5.38),(.70,5.62),(.60,5.70),(.36,5.70),(.36,5.1)],14 if not d else 8,None,False,None,360,fu)
    n=20
    for k in range(n if not d else 0):
        a=360*(k+.5)/n
        if abs((a+180)%360-180)<24:continue
        m.blocco(2*math.pi*2.72/n-.014,.36+r.uniform(-.02,.03),.40,T(2.66*sin(a),0,2.66*cos(a),a),'blocchi',r.choice(['','calda','']),.03,.012,(1,.6,.5))
    if not d:
        for y,ra in((1.02,2.575),(2.02,2.24)):m.anello(T(0,y,0,0,1,90),ra,.028,40,'ferro','carbone')
        for q in range(8):a=q*45+22;m.v_chiodo(T(2.60*sin(a),1.02,2.60*cos(a),a),.03)
    # la bocca: avancorpo di mattoni con l'arco, piano di ferro, brace
    m.parete(T(0,0,2.70),-1.0,1.0,0,1.95,[(-.66,.66,.42,1.40)],'mattoni','',0,0.,1.95,.36)
    for s in(-1,1):m.parete(T(s*1.0,0,2.35,90*s),-.36,.36,0,1.95,(),'mattoni','',0,0.,1.95,0)
    m.faccia('blocchi',(-1.06,1.95,2.76),(1.06,1.95,2.76),(1.06,1.98,1.7),(-1.06,1.98,1.7),None,'calda');m.blocco(2.14,.10,.22,T(0,1.90,2.70),'blocchi','calda',.02,.004)
    if not d:
        for k in range(11):t=180*(k+.5)/11;m.blocco(.20,.32,.16,T(.76*cos(t),.98+.50*sin(t),2.72,0,1,0,t-90),'mattoni','',.012,.006,(.6,1,1))
        for s in(-1,1):
            for u in range(4):m.blocco(.24,.145,.14,T(s*.78,.40+u*.150,2.72),'mattoni','',.012,.006,(.7,1,1))
        for s,h in((-1.35,1.55),(-1.48,1.7),(1.42,1.45)):m.tubo('ferro','carbone',[(s,0.02,3.05),(s*.97,h,2.72)],.018,6);m.tubo('ferro','carbone',[(s*.97-.09,h,2.72),(s*.97+.09,h,2.72)],.016,6)
        for k in range(9):m.tornio('trave','bruno',[(0,0),(.075,.0),(.07,.62),(0,.62)],8,T(1.75+(k%5)*.17-(k//5)*-.08,.09+(k//5)*.15,3.05,0,1,-90,r.uniform(-4,4)))
    m.quad('brace',(-.66,.42,2.585),(.66,.42,2.585),(.66,1.42,2.585),(-.66,1.42,2.585));m.blocco(1.62,.09,.62,T(0,.34,2.86),'ferro','carbone',.012,.003);m.colcyl(2.6,3.0);m.colbox(2.1,1.95,.75,T(0,0,2.35));return m
# ---------------------------------------------------------------- il veliero spezzato
from oggetti_hd import nave
_GIU=-2.32      # porta il ponte della nave scansionata, davanti alla passerella, alla quota di quello di prima
PONTE=lambda z:4.88+(-5.-z)*.111      # il ponte sale verso poppa
def _sezione(P,z,ys):
    """mezza larghezza dello scafo a quota y, vicino a z"""
    k=np.abs(P[:,2]-z)<.8;Q=P[k];return [float(np.abs(Q[np.abs(Q[:,1]-y)<.42][:,0]).max()) if (np.abs(Q[:,1]-y)<.42).any() else .3 for y in ys]
def relitto(parte,d=0):
    k=1 if not d else .16;s=-1 if parte=='poppa' else 1;z0=-1.2 if s<0 else 1.0;r=random.Random(21 if s<0 else 22);g=np.random.default_rng(4);on=g.uniform(0,6.28,(5,))
    pezzi={'hull':int(16000*k),'aft':int(20000*k),'details':int(15000*k),'deck':int(7000*k),'interior':int(5000*k),'rigging':int(30000*k),'sails':int(9000*k)}
    if s>0:pezzi.pop('aft')
    m=nave('%s_%d'%(parte,d),'ship_pinnace',pezzi,T(0,2.1+_GIU,0),None,d>0,.12 if d else .05)
    strappo=lambda P:z0+s*(-.55+.75*np.sin(P[:,1]*1.9+on[0]+P[:,0]*.7)+.55*np.sin(P[:,1]*4.3+on[1])+.35*np.sin(P[:,0]*5.1+on[2]))
    S=[]
    for n in list(m.p):
        for i,(P,N,U,I) in enumerate(m.p[n]):
            t=np.asarray(I).reshape(-1,3);c=P[t].mean(1);v=(c[:,2]-strappo(c))*s>0
            if n=='arrediA2':v&=(c[:,1]<(15.5 if s<0 else 17.5)+np.sin(c[:,2]*3)*.8)&((c[:,2]<-7.2) if s<0 else (c[:,2]>6.4))&((np.abs(c[:,0])<1.1)|(c[:,1]<9.5))
            if n=='veleP':v&=(s>0)&(c[:,2]>5.5)&(c[:,1]<16.5)&(np.sin(c[:,0]*2.1+on[3])+np.sin(c[:,1]*2.7+on[4])+np.sin(c[:,0]*5.3+c[:,1]*3.1)*.6<.9)
            if s<0:v&=~((c[:,0]<-3.3)&(c[:,1]>4.55)&(np.abs(c[:,2]+5.0)<1.35))      # il varco per la passerella
            J=t[v];q=np.unique(J);ix=np.full(len(P),-1);ix[q]=np.arange(len(q))
            f=lambda a:np.asarray(a)[q] if a is not None and np.ndim(a) and len(a)==len(P) else a
            m.p[n][i]=(P[q],N[q],np.asarray(U)[q],ix[J].ravel().astype(np.uint32));m.vc[n][i]=f(m.vc[n][i]);m.tg[n][i]=f(m.tg[n][i]);m.w2[n][i]=f(m.w2[n][i])
            if n=='arrediA':S.append(P[q])
        if not sum(len(x[3]) for x in m.p[n]):
            for D in(m.p,m.vc,m.tg,m.w2):D.pop(n,None)
    S=np.concatenate(S)
    # le ossa: costole di quercia che restano fuori dallo strappo, tavole scheggiate, bagli del ponte
    ys=np.arange(-1.5,5.6,.7);C=lambda y:(1,.35 if y<1 else .6,.3 if y<1 else .6)
    for q in range(4 if not d else 2):
        z=z0-s*(.15+q*.62);xs=_sezione(S,z0+s*.8,ys)
        for lato in(-1,1):
            fin=len(ys)-r.randint(0,3) if q<2 else r.randint(5,8);p=[(lato*max(.12,x-.16),y,z+r.uniform(-.04,.04)) for x,y in zip(xs,ys)][:fin]
            for a,b in zip(p[:-1],p[1:]):m.trave(a,b,.20,.17,None,'bruno',(0,0,1),1,.012,.008,'trave',C(a[1]))
            if not d:a,b=A3(p[-2]),A3(p[-1]);m.trave(b,b+(b-a)*r.uniform(.3,.7),.10,.09,None,'bruno',(0,0,1),1,.01,.02,'trave',C(4))
    if not d:
        for q in range(34):
            y=r.uniform(-.9,5.3);x=_sezione(S,z0+s*.9,[y])[0];lu=r.uniform(.7,2.1);lato=r.choice((-1,1));m.asse(lu,.24,.05,T(lato*(x-.03),y,z0+s*.35-s*lu/2+s*r.uniform(0,.3),90,1,0,r.uniform(-7,7)),'trave',r.choice(['bruno','','bruno','miele']),'x',C(y),.02,.01)
        for q in range(15):x=r.uniform(-3.7,3.7);lu=r.uniform(.6,1.7);m.asse(.21,.05,lu,T(x,PONTE(z0)-.05,z0+s*.2-s*lu/2,r.uniform(-6,6),1,r.uniform(-4,5)),'trave',r.choice(['miele','','bruno']),'z',(1,.8,.8),.02,.01)
        for q in range(3):z=z0-s*(q*.7-.5);m.trave((-3.6+r.random(),PONTE(z)-.22,z),(3.6-r.random()*2,PONTE(z)-.22,z),.18,.20,None,'bruno',(0,1,0),3)
        # l'albero maestro spezzato e le cime che pendono
        m.tornio('trave','bruno',[(.30,0),(.29,1.5),(.27,2.6),(.20,2.9),(.10,3.35),(.02,3.5)],12,T(.05,PONTE(z0)-.4,z0+s*1.6,0,1,s*4,6))
        for q in range(6):x=r.uniform(-3.4,3.4);z=z0+s*.1;m.tubo('lino','corda',[(x,4.9,z+s*.5),(x+r.uniform(-.1,.1),4.86,z),(x+r.uniform(-.2,.2),4.1,z-s*.16),(x+r.uniform(-.3,.3),2.6+r.random(),z-s*.12)],.022,5)
        for q in range(26 if s>0 else 14):      # alghe secche e reti appese
            y=r.uniform(.2,2.2);z=z0+s*r.uniform(1.,14.);x=_sezione(S,z,[y])[0]
    bagna(m,-1.2,3.4,.12)
    if s<0:
        m.colbox(8.4,4.0,15.6,T(0,.2,-9.2));a,e=-12.2,-1.4;m.colmesh([[-3.6,PONTE(e),e],[3.6,PONTE(e),e],[3.6,PONTE(a),a],[-3.6,PONTE(a),a]],[0,1,2,0,2,3,0,2,1,0,3,2])
        for lato,z1,z2 in((1,-11.9,-1.4),(-1,-11.9,-6.35),(-1,-3.65,-1.4)):m.colbox(.35,2.0,z2-z1,T(lato*3.62,PONTE((z1+z2)/2)-.9,(z1+z2)/2))
        m.colbox(5.2,3.2,2.2,T(0,3.9,-2.35));m.colcyl(.32,4,T(0,5,-9.0));m.colbox(2.3,.5,2.2,T(0,PONTE(-6.9)-.18,-6.9))      # il boccaporto grande con la ringhiera, l'albero, il portello
    else:m.colbox(8.0,4.6,13.5,T(0,.2,7.6));m.colbox(4.0,4.4,3.4,T(0,.6,16.0))
    return m
def scrivi3(nome,f,dentro=None):
    a,b=f(0),f(1);b.col=[];dentro=dentro or nome;c=Mesh(dentro);c.col=a.col;a.col=[];a.name,b.name=dentro+'_0',dentro+'_1';write(OA+nome+'.glb',[a,b,c]);print(nome,a.tris(),b.tris(),flush=True)
if __name__=='__main__':
    q=sys.argv[1:]
    for n,f in {'palafitta':palafitta,'campanile':campanile,'fornace':fornace,'poppa':lambda d:relitto('poppa',d),'prua':lambda d:relitto('prua',d)}.items():
        if not q or n in q:scrivi3({'poppa':'relitto_poppa','prua':'relitto_prua'}.get(n,n),f,n)
