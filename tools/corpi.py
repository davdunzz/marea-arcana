"""Corpi comuni a tutti i personaggi: abiti Quaternius (CC0) e vesti da mago originali, senza testa. I colori li mette il gioco."""
from teste import *
from personaggi import corpo,pezzo,Q as QF,lisci,PJ
OC='/home/claude/marea-arcana/assets/models/corpi/';os.makedirs(OC,exist_ok=True)
B1=np.array([1,1,1,1.])
def fondi(parti):
    g={}
    for p in parti:g.setdefault((p[0],tuple(p[1])),[]).append(p)
    out=[]
    for(k,c),l in g.items():
        o=0;I=[]
        for p in l:I.append(np.asarray(p[6]).reshape(-1,3)+o);o+=len(p[2])
        C=[p[5] if p[5] is not None else np.tile([0,0,0,1.],(len(p[2]),1)) for p in l];q=lambda i:np.concatenate([p[i] for p in l]);out.append((k,list(c),q(2),q(3),q(4),np.concatenate(C),np.concatenate(I),q(7),q(8),None))
    return out
def sup(mat,f,nu,nv,pesi,uv=(3,2),liber=None,chiusa=False,fuori=None):
    """superficie f(u,v)->P con normali morbide; liber(u,v)->quanto si muove al vento"""
    u,v=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1));u=u.ravel();v=v.ravel();P=f(u,v);e=1e-3
    lo=(lambda t:t) if chiusa else (lambda t:np.clip(t,0,1));du=f(lo(u+e),v)-f(lo(u-e),v);dv=f(u,np.clip(v+e,0,1))-f(u,np.clip(v-e,0,1));N=np.cross(dv,du);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    c=np.array([0,0,-.035]) if fuori is None else fuori;s=np.median((N*(P-np.c_[np.full(len(P),c[0]),P[:,1],np.full(len(P),c[2])])).sum(1));N=N if s>=0 else -N;n=nu+1;I=np.array([[a,a+1,a+n,a+1,a+n+1,a+n] for i in range(nv) for a in range(i*n,i*n+nu)]).reshape(-1,3)
    fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);I=I if np.median((fn*N[I[:,0]]).sum(1))>0 else I[:,::-1];j,w=pesi(P);C=np.zeros((len(P),4));C[:,3]=1;C[:,0]=liber(u,v) if liber else 0
    return (mat,[1,1,1,1],P,N,np.c_[u*uv[0],v*uv[1]],C,I,j,w)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def pesi_gonna(P,legge=1.0):
    y=P[:,1];x=P[:,0];side=np.clip(.5+x/.24,0,1);t=sm(1.02,.55,y)*.80*legge;pel=1-t;j=np.tile([IX['pelvis'],IX['thigh_l'],IX['thigh_r'],0],(len(P),1));w=np.stack([pel,t*side,t*(1-side),np.zeros(len(P))],1);k=sm(.56,.22,y)*.5*legge;d=side>.5;j[:,3]=np.where(d,IX['calf_l'],IX['calf_r']);w[:,3]=k*np.where(d,w[:,1],w[:,2]);w[:,1]-=np.where(d,w[:,3],0);w[:,2]-=np.where(d,0,w[:,3]);return j,w
def giro(y,ampia=1.0):
    """raggi della gonna alle varie altezze (di lato, davanti-dietro)"""
    t=np.clip((1.09-y)/1.0,0,1);return .172+.165*t**.78*ampia,.142+.180*t**.78*ampia,-.035-.02*t
def pieghe(a,t,f=0.):return np.cos(a*11+f)*.5+np.cos(a*7+1.3+t*1.1+f)*.33+np.cos(a*17+.6)*.17
def gonna(mat,y0,y1,ampia=1.0,scarto=0.,apre=None,seg=72,piega=.085,fase=0.,uvs=(5,3),vita=1.0):
    """apre=(gradi in vita, gradi all'orlo): la veste si apre davanti"""
    def f(u,v):
        y=y0+(y1-y0)*v;t=np.clip((1.09-y)/1.0,0,1);o=np.radians(apre[0]+(apre[1]-apre[0])*v**1.3) if apre else 0.;a=o+u*(2*math.pi-2*o);rx,rz,cz=giro(y,ampia);k=1+scarto/.2+piega*t**.8*pieghe(a,t,fase);k=k+(.02*np.exp(-((a-o)/.12)**2)+.02*np.exp(-((2*math.pi-o-a)/.12)**2))*(1 if apre else 0);k=k*(1-(1-vita)*sm(.74,1.06,y));yy=y-.012*t*np.cos(a*3+1)*(v>.9)
        return np.stack([rx*k*np.sin(a),yy,cz+rz*k*np.cos(a)],1)
    return f,sup(mat,f,seg,16,pesi_gonna,uvs,lambda u,v:np.clip((v-.25)/.75,0,1)**1.4*(1.09-y1>.6),chiusa=not apre)
def bordo_da(f,ax,p0,p1,spes,nu,nv=2,uv=(1,1),pesi=pesi_gonna,lib=None,mat='ricamo',spazio=.004):
    """striscia ricamata appoggiata sopra una superficie: ax='u' corre lungo u con v tra p0 e p1"""
    e=2e-3
    def g(u,v):
        a,b=(u,p0+(p1-p0)*v) if ax=='u' else (p0+(p1-p0)*v,u);P=f(a,b);du=f(np.clip(a+e,0,1),b)-f(np.clip(a-e,0,1),b);dv=f(a,np.clip(b+e,0,1))-f(a,np.clip(b-e,0,1));N=np.cross(dv,du);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);s=np.sign((N*(P-np.c_[np.zeros(len(P)),P[:,1],np.full(len(P),-.035)])).sum(1,keepdims=True));return P+N*s*spazio*spes
    return sup(mat,g,nu,nv,pesi,uv,lib)
def anello(mat,y0,y1,rx,rz,cz,pesi,seg=48,uv=(6,1),gonf=0.,nv=3):
    def f(u,v):a=u*2*math.pi;k=1+gonf*np.sin(v*math.pi);return np.stack([rx(v)*k*np.sin(a),y0+(y1-y0)*v,cz+rz(v)*k*np.cos(a)],1)
    return sup(mat,f,seg,nv,pesi,uv,chiusa=True)
def fisso(b,b2=None,k=1.):
    def p(P):j=np.tile([IX[b],IX[b2 or b],0,0],(len(P),1));return j,np.tile([k,1-k,0,0],(len(P),1))
    return p
def manica(s,larga=1.0,fin=.685,mat='stoffa1'):
    b='l' if s>0 else 'r'
    def pe(P):x=P[:,0]*s;t=sm(.36,.50,x);q=1-sm(.12,.23,x);j=np.tile([IX['upperarm_'+b],IX['lowerarm_'+b],IX['spine_03'],0],(len(P),1));return j,np.stack([(1-t)*(1-q),t,q*(1-t),np.zeros(len(P))],1)
    def f(u,v):
        a=u*2*math.pi;x=.105+(fin-.105)*v;r=.080-.012*np.clip(1-v*6,0,1)+.012*np.sin(v*9)*(1-v)+.066*np.clip(v-.25,0,1)**1.5*larga/.65;cade=.085*np.clip(v-.35,0,1)**1.6*larga;cy=1.462-(cade*.45);k=1+.05*np.cos(a*6+v*3)*v+.025*np.cos(a*3+v*14)*(1-abs(v-.45));y=np.cos(a);return np.stack([s*(x-.012*np.cos(a*2)*v),cy+y*r*k-np.where(y<0,-y*cade,0),-.07+np.sin(a)*r*k*.84],1)
    c=np.array([0,0,0]);q=sup(mat,f,28,14,pe,(2,3),lambda u,v:np.clip(v-.4,0,1)*.5*np.clip(-np.cos(u*2*math.pi)+.2,0,1),chiusa=True)
    def orienta(q,cen):
        m,c_,P,N,U,C,I,j,w=q;R=P-np.c_[P[:,0],np.full(len(P),1.45),np.full(len(P),-.07)]
        if np.median((N*R).sum(1))<0:N=-N;I=I[:,::-1]
        return (m,c_,P,N,U,C,I,j,w)
    q=orienta(q,c);g=lambda u,v:f(u,.905+.095*v)*np.array([1,1,1])+0
    def h(u,v):
        P=g(u,v);R=P-np.c_[P[:,0],np.full(len(P),1.45),np.full(len(P),-.07)];return P+R/np.linalg.norm(R,axis=1,keepdims=True)*.005
    o=orienta(sup('ricamo',h,28,2,pe,(5,1),lambda u,v:.35*np.clip(-np.cos(u*2*math.pi)+.2,0,1),chiusa=True),c);d=orienta(sup('stoffa2',lambda u,v:f(u,.55+.44*v)*1.0+np.array([0,.0,0])-(f(u,.55+.44*v)-np.c_[f(u,.55+.44*v)[:,0],np.full(len(u),1.45),np.full(len(u),-.07)])*.06,28,4,pe,(2,1),chiusa=True),c)
    d=(d[0],d[1],d[2],-d[3],d[4],d[5],d[6][:,::-1],d[7],d[8]);return [q,o,d]
def pesi_spalle(P):side=np.clip(np.abs(P[:,0])/.23,0,1)**1.8*.62;l=P[:,0]>0;j=np.tile([IX['spine_03'],0,0,0],(len(P),1));j[:,1]=np.where(l,IX['upperarm_l'],IX['upperarm_r']);return j,np.stack([1-side,side,np.zeros(len(P)),np.zeros(len(P))],1)
def mantellina(fondo=1.285,mat='stoffa3'):
    yy=np.array([1.578,1.545,1.515,1.462,1.385,fondo]);rx=np.array([.078,.104,.180,.252,.292,.306]);rz=np.array([.078,.094,.126,.158,.184,.200]);zz=np.array([-.045,-.045,-.045,-.040,-.035,-.030]);tt=np.linspace(0,1,6)
    def f(u,v):a=u*2*math.pi;y=np.interp(v,tt,yy);k=1+.045*np.clip(v-.4,0,1)*pieghe(a,v);return np.stack([np.interp(v,tt,rx)*k*np.sin(a),y+.018*np.clip(v-.8,0,1)*5*np.cos(a)*0-.03*np.clip(v-.5,0,1)*np.abs(np.cos(a)),np.interp(v,tt,zz)+np.interp(v,tt,rz)*k*np.cos(a)],1)
    return [sup(mat,f,60,12,pesi_spalle,(4,1.5),lambda u,v:np.clip(v-.7,0,1)*.5,chiusa=True),bordo_da(f,'u',.90,1.0,1.4,60,2,(11,1),pesi_spalle)]
def colletto(alto=.050,mat='ricamo'):return [anello(mat,1.535,1.535+alto,lambda v:.088+.012*v*0-.006*v,lambda v:.086-.004*v,-.047,fisso('neck_01','spine_03',.45),36,(7,1))]
def cintura(y=1.075,h=.055,mat='cuoioC',larga=1.0):
    p=lambda P:(np.tile([IX['pelvis'],IX['spine_01'],0,0],(len(P),1)),np.tile([.55,.45,0,0],(len(P),1)));q=[anello(mat,y-h/2,y+h/2,lambda v:.183*larga+0*v,lambda v:.153*larga+0*v,-.035,p,48,(6,1),.03)]
    def fib(u,v):a=u*2*math.pi;r=.036*v;return np.stack([r*np.sin(a)*1.05,y+r*np.cos(a),-.035+.153*larga+.012-.010*v**4+0*a],1)
    q.append(sup('fibbia',fib,20,4,p,(1,1),chiusa=True,fuori=np.array([0,0,-5.])));return q
def fascia(y=1.075):
    """una coda della fascia che pende sul fianco"""
    def f(u,v):yy=y-.02-.46*v;rx,rz,cz=giro(yy);a=.42+.10*(u-.5)*(1+v*.6)*2+.05*np.sin(v*5);k=1.055+.03*np.sin(v*7);return np.stack([rx*k*np.sin(a),yy,cz+rz*k*np.cos(a)],1)
    return [sup('ricamo',f,4,14,pesi_gonna,(1,5),lambda u,v:v*.9)]
def mantello(y1=.17,largo=1.0):
    def f(u,v):
        a=math.pi+(u-.5)*2*math.radians(100)*(1-.10*v);y=1.525-(1.525-y1)*v**.95;w=np.clip(v*5,0,1);rx=.155+.085*w+.17*v**1.1*largo;rz=.105+.055*w+.22*v**1.15*largo;k=1+(.02+.085*v)*pieghe(a*1.0,v,2.1);return np.stack([rx*k*np.sin(a),y,-.045+rz*k*np.cos(a)],1)
    def p(P):t=sm(1.36,.85,P[:,1]);side=np.clip(np.abs(P[:,0])/.25,0,1)**2*.35*(P[:,1]>1.38);j=np.tile([IX['spine_03'],IX['pelvis'],0,0],(len(P),1));j[:,2]=np.where(P[:,0]>0,IX['upperarm_l'],IX['upperarm_r']);return j,np.stack([(1-t)*(1-side),t*(1-side),side,np.zeros(len(P))],1)
    lib=lambda u,v:np.clip(v-.15,0,1)**1.2*1.15;d=sup('stoffa3',f,60,22,p,(4,3),lib);q=[d,bordo_da(f,'u',.955,1.0,1.4,60,2,(12,1),p,lambda u,v:np.full(len(u),1.0)),bordo_da(f,'v',0,.028,1.4,22,1,(9,1),p,lambda u,v:np.clip(u-.15,0,1)**1.2),bordo_da(f,'v',.972,1,1.4,22,1,(9,1),p,lambda u,v:np.clip(u-.15,0,1)**1.2)]
    for s in(1,-1):
        def sp(u,v,s=s):a=u*2*math.pi;r=.024*v;return np.stack([s*.105+r*np.sin(a),1.500+r*np.cos(a),.092+.010*(1-v**3)],1)
        q.append(sup('fibbia',sp,14,3,fisso('spine_03'),(1,1),chiusa=True,fuori=np.array([0,0,-5.])))
    return q
def tonda(q):return (q[0],q[1],q[2],q[3],q[4],q[5],q[6],q[7],q[8])
def abito(tipo,solo=None,togli=(),veste=False):
    """parti Quaternius: la pelle diventa 'cute', la stoffa resta (o diventa veste)"""
    out=[]
    for(m,c,P,N,U,I,j,w) in corpo(tipo,solo=solo,togli=togli):
        m=m.split('#')[0];C=np.tile([0,0,0,1.],(len(P),1))
        if m=='pelle':m='cute';C=np.tile([1/1.6]*3+[1.],(len(P),1))
        elif veste:m='stoffa1'
        out.append((m,[1,1,1,1],P,N,U,C,np.asarray(I).reshape(-1,3),j,w))
    return out
def taglia(p,f):
    """via le facce nascoste sotto la veste"""
    m,c,P,N,U,C,I,j,w=p;k=f(P)[I].any(1);I=I[k];v=np.unique(I);x=np.full(len(P),-1);x[v]=np.arange(len(v));return (m,c,P[v],N[v],U[v],C[v],x[I],j[v],w[v])
def mago(t,ampia=1.0,sciarpa=False,mant=False,fondo=1.285,larga=1.0,corta=False):
    y1=.085 if not corta else .30;vi=.885 if t=='cf' else 1.0;r=[taglia(p,lambda P:(P[:,1]>1.07)&(P[:,1]<fondo+.05)) for p in abito(t,togli=('Pauldron','Bracer','Belt','Legs','Arms'),veste=True)]+[taglia(p,lambda P:np.abs(P[:,0])>.56) for p in abito(t,solo=('Arms',),togli=('Bracer',)) if p[0]=='cute' or t=='cf']
    f,g=gonna('stoffa1',1.105,y1,ampia,0.,(5,17),vita=vi);f2,g2=gonna('stoffa2',1.10,y1+.025,ampia,-.016,None,56,.05,1.,vita=vi);r+=[g,g2]
    r+=[bordo_da(f,'u',.945,1.0,1.4,72,2,(16,1),lib=lambda u,v:np.ones(len(u))),bordo_da(f,'v',0,.021,1.5,16,1,(9,1),lib=lambda u,v:np.clip((u-.25)/.75,0,1)**1.4),bordo_da(f,'v',.979,1,1.5,16,1,(9,1),lib=lambda u,v:np.clip((u-.25)/.75,0,1)**1.4)]
    r+=manica(1,larga)+manica(-1,larga)+cintura(larga=.905 if t=='cf' else 1.0)+fascia()+colletto()+mantellina(fondo)
    if mant:r+=mantello()
    return r
def grembiule(donna=False,gonf=0.):
    """grembiule da bottega"""
    pz=(lambda y:.052*np.exp(-((y-1.27)/.085)**2)) if donna else (lambda y:0*y)
    def f(u,v):
        y=1.36-.78*v;a=(u-.5)*2*np.interp(v,[0,.28,.36,1],[.62,.66,1.12,1.02]);t=np.clip((1.09-y)/1.,0,1);rx=np.where(y>1.09,np.interp(y,[1.09,1.2,1.36],[.176,.182,.186]),.180+.075*t);rz=np.where(y>1.09,np.interp(y,[1.09,1.2,1.36],[.150,.158,.150]),.150+.085*t);k=1.03+.018*np.cos(a*9)*v+gonf*np.clip((1.09-y)/.35,0,1);return np.stack([rx*k*np.sin(a),y,-.030+rz*k*np.cos(a)+pz(y)],1)
    def p(P):y=P[:,1];s=sm(1.05,1.25,y);j,w=pesi_gonna(P,.75);b=y>1.02;j2=j.copy();w2=w.copy();j2[b]=[IX['pelvis'],IX['spine_01'],IX['spine_02'],0];w2[b]=np.stack([(1-s)*.6,(1-s)*.4,s,0*s],1)[b];return j2,w2
    o=[sup('stoffaG',f,20,18,p,(2,3),lambda u,v:np.clip(v-.4,0,1)*.8)]
    for s in(1,-1):
        def b(u,v,s=s):t=v;q_=[0,.2,.4,.6,.8,1];x=s*np.interp(t,q_,[.100,.112,.116,.106,.070,.0]);y=np.interp(t,q_,[1.350,1.440,1.520,1.560,1.552,1.535]);z=np.interp(t,q_,[.124,.122,.078,-.018,-.105,-.138]);return np.stack([x+(u-.5)*.022*s*(1-.0*t),y+(u-.5)*.006,z],1)
        o.append(sup('stoffaG',b,2,10,fisso('spine_03'),(.2,2),fuori=np.array([0,0,-.04])))
    return o
def sottana(lunga=.12,ampia=.86):
    """gonna di paese, chiusa, con una balza ricamata"""
    f,g=gonna('stoffa1',1.10,lunga,ampia,.012,None,64,.075,2.,vita=.86);return [g,bordo_da(f,'u',.955,1.0,1.3,64,2,(14,1),lib=lambda u,v:np.ones(len(u)))]
def scrivi_corpo(n,parti):
    from scrivi import scrivi_testa
    f_=fondi([tuple(p) for p in parti]);k=scrivi_testa(OC+n+'.glb',[('corpo',f_)],[]);print(n,k//1024,'KB',sum(len(p[6]) for p in parti),'tri',len(f_),'superfici')
def cappuccio():
    """cappuccio alzato, con dentro solo buio: e' la persona che gioca"""
    h=[];
    for (m,c,P,N,U,I,j,w) in pezzo(QF+'Male_Ranger.gltf',lambda n:'Hood' in n):h.append(('stoffa3',[1,1,1,1],P,N,U*.6,np.tile([0,0,0,1.],(len(P),1)),np.asarray(I).reshape(-1,3),j,w))
    c=np.array([0,1.665,.015])
    def f(u,v):a=u*2*math.pi;b=(v-.5)*math.pi;return np.stack([c[0]+.088*np.cos(b)*np.sin(a),c[1]+.115*np.sin(b),c[2]+.090*np.cos(b)*np.cos(a)],1)
    h.append(sup('buio',f,16,10,fisso('Head'),chiusa=True,fuori=c));return h
if __name__=='__main__':
    scrivi_corpo('eroe',mago('cm',1.05,mant=True,larga=1.15)+cappuccio())
    scrivi_corpo('cm',abito('cm'));scrivi_corpo('cf',abito('cf'));scrivi_corpo('rm',abito('rm'));scrivi_corpo('rf',abito('rf'));scrivi_corpo('cm_g',abito('cm')+grembiule());scrivi_corpo('cf_g',abito('cf')+grembiule(True,.10));gambe=lambda t:[p for p in abito(t,togli=('Legs',))];scrivi_corpo('cf_s',gambe('cf')+sottana());scrivi_corpo('cf_sg',gambe('cf')+sottana()+grembiule(True,.30));scrivi_corpo('cm_c',abito('cm')+mantellina(1.30));scrivi_corpo('cm_m',abito('cm')+mantello(.42,.8))
    scrivi_corpo('mago_m',mago('cm'));scrivi_corpo('mago_f',mago('cf',.92));scrivi_corpo('prof_m',mago('cm',1.08,mant=True,larga=1.25));scrivi_corpo('prof_f',mago('cf',1.0,mant=True,larga=1.25));scrivi_corpo('allievo_m',mago('cm',.82,larga=.8,fondo=1.33));scrivi_corpo('allievo_f',mago('cf',.80,larga=.8,fondo=1.33))
