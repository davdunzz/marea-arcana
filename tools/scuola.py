"""Astralba, gli interni: stanze costruite per procedura, con la luce delle candele e delle finestre precalcolata nei vertici.
uso: python3 tools/scuola.py [stanza ...] [spp=128] [senzaluce=1]"""
from kit import *
import random,sys,time
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/';OUT=R+'assets/models/scuola/';OGG=R+'assets/models/oggetti/'
A=np.array;rg=random.Random(5);PC='pietraCastello'
COL={'oroP':[.80,.55,.16,1],'libroR':[.16,.045,.035,1],'libroB':[.05,.065,.11,1],'libroV':[.055,.085,.045,1],'libroG':[.23,.145,.07,1],'libroP':[.11,.065,.05,1],'cuoio':[.20,.10,.05,1],'cera':[.94,.89,.76,1],'carta':[.86,.78,.60,1],'casaS':[.5,.5,.5,1],'casaC':[.8,.8,.8,1],'nero':[.02,.02,.025,1],'velluto':[.16,.03,.05,1],'verdeL':[.05,.30,.14,1],'osso':[.75,.70,.58,1]}
CALDO=(1.0,.72,.46);FUOCO=(1.0,.56,.28);VERDE=(.50,1.0,.60);LUNA=(.56,.72,1.0);ORO=(1.0,.82,.54)
class St:
    def __init__(s,nome,c,passo=.85):s.n=nome;s.m=Mesh(nome);s.m.colors.update(COL);s.c=A(c,float);s.lum=[];s.rt=[];s.passo=passo;s.fuochi=[];s.posti={};s.omb=[]
    def luce(s,x,y,z,e,c=CALDO,r=.10,rt=0,fiamma=True):
        """e = luminosita' a un metro; rt = energia della luce vera per persone e oggetti mobili"""
        s.lum.append((x,y,z,e,c,r))
        if rt:s.rt.append([round(v,2) for v in(x,y,z)]+list(c)+[round(rt,2),round(3.0+2.0*math.sqrt(e),1),1 if fiamma else 0])
    def posto(s,k,x,y,z,yaw=0):s.posti[k]=[round(x,3),round(y,3),round(z,3),yaw]
def faccia(st,mat,q,n,uv=.4):
    q=[A(v,float) for v in q];n=A(n,float);n=n/max(np.linalg.norm(n),1e-9);cr=np.cross(q[1]-q[0],q[2]-q[0])
    if np.linalg.norm(cr)<1e-7:cr=np.cross(q[2]-q[0],q[-1]-q[0])
    if np.linalg.norm(cr)<1e-9:return
    if cr@n<0:q=q[::-1]
    if abs(n[1])>.7:U=[[v[0]*uv,v[2]*uv] for v in q]
    else:t=A([-n[2],0,n[0]]);t/=max(np.linalg.norm(t),1e-9);U=[[(v@t)*uv,-v[1]*uv] for v in q]
    st.m.raw(mat,q,[n]*len(q),U,[0,1,2]+([0,2,3] if len(q)==4 else []))
def cassa(st,mat,x0,x1,y0,y1,z0,z1,f='xXyYzZ',uv=.4,col=False):
    for k,q,n in(('X',[[x1,y0,z0],[x1,y0,z1],[x1,y1,z1],[x1,y1,z0]],(1,0,0)),('x',[[x0,y0,z0],[x0,y0,z1],[x0,y1,z1],[x0,y1,z0]],(-1,0,0)),('Y',[[x0,y1,z0],[x1,y1,z0],[x1,y1,z1],[x0,y1,z1]],(0,1,0)),('y',[[x0,y0,z0],[x1,y0,z0],[x1,y0,z1],[x0,y0,z1]],(0,-1,0)),('Z',[[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1]],(0,0,1)),('z',[[x0,y0,z0],[x1,y0,z0],[x1,y1,z0],[x0,y1,z0]],(0,0,-1))):
        if k in f:faccia(st,mat,q,n,uv)
    if col:colb(st,x0,x1,y0,y1,z0,z1)
def colb(st,x0,x1,y0,y1,z0,z1):st.m.colbox(x1-x0,y1-y0,z1-z0,T((x0+x1)/2,y0,(z0+z1)/2))
def barra(st,mat,p0,p1,w,h,uv=.8,cap=True,m=None):
    """trave a sezione rettangolare: p0 e p1 stanno al centro della faccia inferiore; la venatura corre lungo la trave"""
    m=m or st.m;p0,p1=A(p0,float),A(p1,float);d=p1-p0;L=np.linalg.norm(d);d=d/L;up=A([0,1.,0]) if abs(d[1])<.95 else A([1.,0,0]);s=np.cross(d,up);s/=np.linalg.norm(s);u=np.cross(s,d);a=s*w/2;b=u*h;o=rg.random()*3
    for q,n,k in(([p0+a,p1+a,p1+a+b,p0+a+b],s,h),([p1-a,p0-a,p0-a+b,p1-a+b],-s,h),([p0+a+b,p1+a+b,p1-a+b,p0-a+b],u,w),([p1+a,p0+a,p0-a,p1-a],-u,w)):
        cr=np.cross(q[1]-q[0],q[2]-q[0]);U=[[o,k*uv],[o+L*uv,k*uv],[o+L*uv,0],[o,0]];I=[0,1,2,0,2,3] if cr@n>0 else [0,2,1,0,3,2];m.raw(mat,q,[n]*4,U,I)
    if cap:
        for p,n in((p0,-d),(p1,d)):
            q=[p+a,p-a,p-a+b,p+a+b];cr=np.cross(q[1]-q[0],q[2]-q[0]);m.raw(mat,q,[n]*4,[[0,0],[w*uv,0],[w*uv,h*uv],[0,h*uv]],[0,1,2,0,2,3] if cr@n>0 else [0,2,1,0,3,2])
def colbarra(st,p0,p1,w,h):
    p0,p1=A(p0,float),A(p1,float);d=p1-p0;d2=A([d[0],0,d[2]]);s=np.cross(d2/np.linalg.norm(d2),[0,1.,0])*w/2;P=[]
    for q in(p0,p1):
        for y in(0,h):
            for k in(-1,1):P.append(q+s*k+A([0,y,0]))
    st.m.colmesh(P,[0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6,0,2,6,0,6,4,1,5,7,1,7,3])
def alz(w,k=1.):return math.sqrt((w*k)**2-(w*k-w/2)**2)
def arc(w,h,x,k=1.):
    """altezza dell'ogiva larga w e alta h alla distanza x dal centro"""
    Q=w*k;return h-alz(w,k)+math.sqrt(max(0,Q*Q-(abs(x)+Q-w/2)**2))
def B(t,y,w,h,k=1.,prof=.5,vetro=None,fondo=None,mont=1,cor=.13):return dict(t=t,y=y,w=w,h=h,k=k,prof=prof,vetro=vetro,fondo=fondo,mont=mont,cor=cor)
def parete(st,a,b,y0,y1,mat=PC,buchi=(),uv=.4,sp=.5,col=True,zocc=True):
    """muro da a a b (x,z) con la faccia verso il centro della stanza; i buchi sono ogive (porte, finestre, nicchie)"""
    a,b=A(a,float),A(b,float);L=np.linalg.norm(b-a);d=(b-a)/L;n=A([d[1],-d[0]])
    if n@(st.c[[0,2]]-a)<0:n=-n
    P=lambda t,y,o=0.:[a[0]+d[0]*t+n[0]*o,y,a[1]+d[1]*t+n[1]*o];N=[n[0],0,n[1]];D=A([d[0],0,d[1]])
    def cm(t0,t1,ya,yb):
        if yb-ya>.02 and t1-t0>.02:st.m.colmesh([P(t,y,o) for t in(t0,t1) for y in(ya,yb) for o in(0,-sp)],[0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6,0,2,6,0,6,4,1,5,7,1,7,3])
    ts=0
    for f in sorted(buchi,key=lambda f:f['t']):
        w,h,k=f['w'],f['h'],f['k'];t0,t1=f['t']-w/2,f['t']+w/2;pr=f['prof']
        if t0>ts+.01:
            faccia(st,mat,[P(ts,y0),P(t0,y0),P(t0,y1),P(ts,y1)],N,uv)
            if col:cm(ts,t0,y0,y1)
        ts=t1;M=12;yb=f['y']
        for i in range(M):
            u0,u1=-w/2+w*i/M,-w/2+w*(i+1)/M;e0,e1=yb+arc(w,h,u0,k),yb+arc(w,h,u1,k);faccia(st,mat,[P(f['t']+u0,e0),P(f['t']+u1,e1),P(f['t']+u1,y1),P(f['t']+u0,y1)],N,uv)
            dy,du=e1-e0,u1-u0;l=math.hypot(dy,du);nn=D*(dy/l)+A([0,-du/l,0]);faccia(st,'pietraC',[P(f['t']+u0,e0),P(f['t']+u1,e1),P(f['t']+u1,e1,-pr),P(f['t']+u0,e0,-pr)],nn,.5)
        if yb>y0+.01:faccia(st,mat,[P(t0,y0),P(t1,y0),P(t1,yb),P(t0,yb)],N,uv)
        hs=yb+h-alz(w,k)
        for s_ in(-1,1):t=f['t']+s_*w/2;faccia(st,'pietraC',[P(t,yb),P(t,hs),P(t,hs,-pr),P(t,yb,-pr)],-s_*D,.5)
        faccia(st,'pietraC',[P(t0,yb),P(t1,yb),P(t1,yb,-pr),P(t0,yb,-pr)],[0,1,0],.5)
        pts=[(-w/2,0)]+[(-w/2+w*i/M,arc(w,h,-w/2+w*i/M,k)) for i in range(M+1)]+[(w/2,0)]
        if f['cor']:st.m.tube('pietraC',[P(f['t']+x,yb+y,.03) for x,y in pts],f['cor'],6,uv=.5)
        g=f['vetro'] or f['fondo']
        if g:
            o=-pr+.03;c=P(f['t'],yb+h*.4,o);Q=[c]+[P(f['t']+x,yb+y,o) for x,y in pts[1:-1]]+[P(f['t']+w/2,yb,o),P(f['t']-w/2,yb,o)];U=[[.5,.6]]+[[x/w+.5,1-y/h] for x,y in pts[1:-1]]+[[1,1],[0,1]];nq=len(Q)-1;I=[]
            for i in range(nq):I+=[0,1+i,1+(i+1)%nq]
            cr=np.cross(A(Q[1])-A(Q[0]),A(Q[2])-A(Q[0]))
            if cr@A(N)<0:I=A(I).reshape(-1,3)[:,::-1].ravel()
            if f['fondo'] and not f['vetro']:U=[[(A(q)@D)*uv,-q[1]*uv] for q in Q]
            st.m.raw(g,Q,[N]*len(Q),U,I)
        if f['vetro']:
            for j in range(f['mont']):x=-w/2+w*(j+1)/(f['mont']+1);st.m.tube('pietraC',[P(f['t']+x,yb,-pr+.10),P(f['t']+x,yb+arc(w,h,x,k)-.05,-pr+.10)],.055,5,uv=.5)
            if f['mont']==1:
                for s_ in(-1,1):st.m.tube('pietraC',[P(f['t']+s_*(w/2-w/2*i/6),yb+h-alz(w,k)+arc(w/2,alz(w/2),(w/2*i/6)-w/4) if False else yb+h-alz(w,k)+math.sqrt(max(0,(w/2)**2-(w/2*i/6-0)**2))*.0+arc(w/2,alz(w/2)*1.0,w/4-w/2*i/6),-pr+.10) for i in range(7)],.05,5,uv=.5)
            barra(st,'pietraC',P(t0-.18,yb-.20,.06),P(t1+.18,yb-.20,.06),.34,.20,.5);
            if col:cm(t0,t1,yb,yb+h)
        elif f['fondo'] and col:
            if yb<y0+.01 or (f['fondo']=='buio' and h>3):st.m.colmesh([P(t,y,o) for t in(t0-.2,t1+.2) for y in(yb-.4,yb) for o in(.02,-pr-.3)],[0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6,0,2,6,0,6,4,1,5,7,1,7,3])
            st.m.colmesh([P(t,y,o) for t in(t0-.3,t1+.3) for y in(yb,yb+h) for o in(-pr,-pr-.3)],[0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6,0,2,6,0,6,4,1,5,7,1,7,3])
        elif col:
            st.m.colmesh([P(t,y,o) for t in(t0-.2,t1+.2) for y in(yb-.4,yb) for o in(.02,-pr-.02)],[0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6,0,2,6,0,6,4,1,5,7,1,7,3])      # il pavimento del passaggio
            for s_ in(-1,1):t=f['t']+s_*w/2;e=.3*s_;st.m.colmesh([P(t+q,y,o) for q in(min(0,e),max(0,e)) for y in(yb,yb+h) for o in(0,-pr)],[0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6,0,2,6,0,6,4,1,5,7,1,7,3])
        if col:cm(t0,t1,yb+h-.25,y1);cm(t0,t1,y0,yb)
    if ts<L-.01:
        faccia(st,mat,[P(ts,y0),P(L,y0),P(L,y1),P(ts,y1)],N,uv)
        if col:cm(ts,L,y0,y1)
    if zocc:
        ts=0
        for f in sorted([f for f in buchi if f['y']<=y0+.01],key=lambda f:f['t'])+[None]:
            e=L if f is None else f['t']-f['w']/2-.12
            if e>ts+.1:barra(st,'pietraC',P(ts,y0,.05),P(e,y0,.05),.12,.32,.5,False)
            if f:ts=f['t']+f['w']/2+.12
    return P
def piano(st,mat,x0,x1,z0,z1,y,uv=.4,giu=False,col=True,sp=.4):
    faccia(st,mat,[[x0,y,z0],[x1,y,z0],[x1,y,z1],[x0,y,z1]],(0,-1 if giu else 1,0),uv)
    if col:colb(st,x0,x1,*((y,y+sp) if giu else (y-sp,y)),z0,z1)
def balaustra(st,p0,p1,h=1.0,passo=.42,mat='pietraC',mano='legnoS',col=True):
    p0,p1=A(p0,float),A(p1,float);L=np.linalg.norm((p1-p0)[[0,2]]);n=max(2,int(L/passo));barra(st,mat,p0,p1,.26,.12,.5);barra(st,mano,p0+[0,h-.10,0],p1+[0,h-.10,0],.20,.12)
    for i in range(n):q=p0+(p1-p0)*(i+.5)/n;st.m.lathe(mat,[(.05,.10),(.075,.22),(.045,.42),(.075,.62),(.05,h-.08)],6,T(*q),.6)
    if col:colbarra(st,p0,p1,.22,h+.12)
def pilastrino(st,x,y,z,h=1.15,mat='pietraC'):cassa(st,mat,x-.16,x+.16,y,y+h,z-.16,z+.16,uv=.5,col=True);st.m.lathe('oroP',[(0,h),(.11,h+.02),(.15,h+.14),(.10,h+.25),(0,h+.30)],10,T(x,y,z))
def scala(st,p0,p1,w,mat='pietraC',lato=PC,bal=(1,1),ped=.17,sotto=.38,tapp=None,m_bal='pietraC'):
    p0,p1=A(p0,float),A(p1,float);d=p1-p0;ri=d[1];L=math.hypot(d[0],d[2]);t=A([d[0],0,d[2]])/L;s=np.cross(t,[0,1.,0]);n=max(2,int(round(ri/ped)));u=A([0,1.,0])
    P=lambda l,y,o:p0+t*l+s*o+u*y
    for i in range(n):
        a,b=L*i/n,L*(i+1)/n;y0,y1=ri*i/n,ri*(i+1)/n;faccia(st,mat,[P(a-.03,y1,-w/2),P(b,y1,-w/2),P(b,y1,w/2),P(a-.03,y1,w/2)],u,.5);faccia(st,mat,[P(a,y0,-w/2),P(a,y1,-w/2),P(a,y1,w/2),P(a,y0,w/2)],-t,.5)
        for k in(-1,1):faccia(st,lato,[P(a,max(ri*a/L-sotto,0) if i<2 else ri*a/L-sotto,k*w/2),P(b,ri*b/L-sotto,k*w/2),P(b,y1,k*w/2),P(a,y1,k*w/2)],s*k,.5)
        if tapp:faccia(st,tapp,[P(a-.035,y1+.012,-w*.30),P(b,y1+.012,-w*.30),P(b,y1+.012,w*.30),P(a-.035,y1+.012,w*.30)],u,.5);faccia(st,tapp,[P(a-.036,y0,-w*.30),P(a-.036,y1+.012,-w*.30),P(a-.036,y1+.012,w*.30),P(a-.036,y0,w*.30)],-t,.5)
    faccia(st,lato,[P(0,-sotto*.2,-w/2),P(L,ri-sotto,-w/2),P(L,ri-sotto,w/2),P(0,-sotto*.2,w/2)],-u+t*.3,.5)
    e=L/n*.5;Q=[P(-e,0,-w/2),P(-e,0,w/2),P(L-e,ri,-w/2),P(L-e,ri,w/2),P(L+.05,ri,-w/2),P(L+.05,ri,w/2),P(L+.05,ri-sotto,-w/2),P(L+.05,ri-sotto,w/2),P(sotto*L/ri,-.02,-w/2),P(sotto*L/ri,-.02,w/2)];st.m.colmesh(Q,[0,2,1,1,2,3,2,4,3,3,4,5,4,6,5,5,6,7,6,8,7,7,8,9,8,0,9,9,0,1,0,8,2,2,8,6,2,6,4,1,3,9,3,7,9,3,5,7])
    for k,on in zip((-1,1),bal):
        if on:balaustra(st,P(.12,ri*.12/L+.10,k*(w/2-.13)),P(L-.05,ri+.05,k*(w/2-.13)),.95,mat=m_bal)
def colonna(st,x,z,y0,h,r=.35,mat='pietraC',col=True,seg=14,fusto=None):
    st.m.lathe(mat,[(r*1.5,0),(r*1.5,.18),(r*1.32,.24),(r*1.38,.36),(r*1.08,.50)],seg,T(x,y0,z),.5);st.m.lathe(fusto or mat,[(r,.46),(r*1.02,h*.33),(r*.90,h-.85)],seg,T(x,y0,z),.5);st.m.lathe(mat,[(r*.90,h-.9),(r*1.12,h-.82),(r*1.0,h-.70),(r*1.10,h-.55),(r*1.62,h-.16),(r*1.62,h)],seg,T(x,y0,z),.5)
    if col:st.m.colcyl(r*1.15,h,T(x,y0,z),8)
FV=lambda t:math.sqrt(max(0,4-(abs(t)+1)**2))/1.7320508
def FD(t):return -(1 if t>0 else -1)*(abs(t)+1)/(1.7320508*math.sqrt(max(.05,4-(abs(t)+1)**2)))
def volta(st,x0,x1,z0,z1,y,h,mat='calce',nerv='pietraC',n=10,lun='',lmat=PC,r=.11,uv=.4):
    """crociera ogivale su una campata"""
    cx,cz,hx,hz=(x0+x1)/2,(z0+z1)/2,(x1-x0)/2,(z1-z0)/2;g=np.linspace(-1,1,n+1)
    def pt(u,v,b):return [cx+u*hx,y+h*(FV(u) if b else FV(v)),cz+v*hz]
    def nn(u,v,b):q=A([h*FD(u)/hx,-1,0]) if b else A([0,-1,h*FD(v)/hz]);return q/np.linalg.norm(q)
    def tri(vs,b):
        P=[pt(u,v,b) for u,v in vs];N=[nn(u,v,b) for u,v in vs];U=[[(p[2]*uv if b else p[0]*uv),(u if b else v)*(hx if b else hz)*1.15*uv] for p,(u,v) in zip(P,vs)];cr=np.cross(A(P[1])-A(P[0]),A(P[2])-A(P[0]));st.m.raw(mat,P,N,U,[0,1,2] if cr@N[0]>0 else [0,2,1])
    for i in range(n):
        for j in range(n):
            u0,u1,v0,v1=g[i],g[i+1],g[j],g[j+1];cu,cv=abs(u0+u1)/2,abs(v0+v1)/2
            if abs(cu-cv)<1e-6:
                q=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)];dg=((u0+u1)*(v0+v1)>0);T1,T2=([q[0],q[1],q[2]],[q[0],q[2],q[3]]) if dg else ([q[0],q[1],q[3]],[q[1],q[2],q[3]])
                for t in(T1,T2):c=A(t).mean(0);tri(t,abs(c[0])<abs(c[1]))
            else:b=cu<cv;q=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)];tri(q[:3],b);tri([q[0],q[2],q[3]],b)
    # anche le volte si toccano: chi salta con Ventus non deve finire dietro ai muri
    q=np.linspace(-1,1,7);st.m.colmesh([[cx+u*hx,y+h*max(FV(u),FV(v))+.04,cz+v*hz] for u in q for v in q],sum([[i*7+j,i*7+j+1,i*7+j+8,i*7+j,i*7+j+8,i*7+j+7] for i in range(6) for j in range(6)],[]))
    for k in lun:
        L=[([x0 if k=='x' else x1,cz+t*hz] if k in'xX' else [cx+t*hx,z0 if k=='z' else z1]) for t in q];st.m.colmesh([[a,yy,b] for (a,b),t in zip(L,q) for yy in(y-.05,y+h*FV(t)+.05)],sum([[i*2,i*2+1,i*2+3,i*2,i*2+3,i*2+2] for i in range(6)],[]))
    if nerv:
        G=np.linspace(-1,1,17)
        for s in(1,-1):st.m.tube(nerv,[[cx+t*hx,y+h*FV(t)-.05,cz+s*t*hz] for t in G],r,6,uv=.5)
        for s in(1,-1):st.m.tube(nerv,[[cx+s*hx,y+h*FV(t)-.05,cz+t*hz] for t in G],r*1.3,6,uv=.5);st.m.tube(nerv,[[cx+t*hx,y+h*FV(t)-.05,cz+s*hz] for t in G],r*1.3,6,uv=.5)
        st.m.lathe('oroP',[(0,-.22),(.16,-.18),(.24,-.05),(.24,.05)],10,T(cx,y+h-.06,cz))
    G=np.linspace(-1,1,13)
    for k in lun:
        for t0,t1 in zip(G,G[1:]):
            if k in'xX':X=x0 if k=='x' else x1;faccia(st,lmat,[[X,y,cz+t0*hz],[X,y,cz+t1*hz],[X,y+h*FV(t1),cz+t1*hz],[X,y+h*FV(t0),cz+t0*hz]],(1 if k=='x' else -1,0,0))
            else:Z=z0 if k=='z' else z1;faccia(st,lmat,[[cx+t0*hx,y,Z],[cx+t1*hx,y,Z],[cx+t1*hx,y+h*FV(t1),Z],[cx+t0*hx,y+h*FV(t0),Z]],(0,0,1 if k=='z' else -1))
def botte(st,l0,l1,c0,c1,y,h,asse='x',mat='calce',nerv='legnoS',passo=6.25,lun=(1,1),lmat=PC,n=16,rn=.18):
    """volta a botte ogivale lungo un asse"""
    cc,hc=(c0+c1)/2,(c1-c0)/2;G=np.linspace(-1,1,n+1);PX=(lambda l,t:[l,y+h*FV(t),cc+t*hc]) if asse=='x' else (lambda l,t:[cc+t*hc,y+h*FV(t),l]);nl=max(1,int(round((l1-l0)/passo)))
    def NN(t):q=A([0,-1,h*FD(t)/hc]) if asse=='x' else A([h*FD(t)/hc,-1,0]);return q/np.linalg.norm(q)
    acc=0
    for t0,t1 in zip(G,G[1:]):
        P=[PX(l0,t0),PX(l1,t0),PX(l1,t1),PX(l0,t1)];dl=np.linalg.norm(A(P[3])-A(P[0]));U=[[l0*.4,acc*.4],[l1*.4,acc*.4],[l1*.4,(acc+dl)*.4],[l0*.4,(acc+dl)*.4]];acc+=dl;N=[NN(t0),NN(t0),NN(t1),NN(t1)];cr=np.cross(A(P[1])-A(P[0]),A(P[2])-A(P[0]));st.m.raw(mat,P,N,U,[0,1,2,0,2,3] if cr@N[0]>0 else [0,2,1,0,3,2])
    q=np.linspace(-1,1,9);st.m.colmesh([PX(l,t) for t in q for l in(l0,l1)],sum([[i*2,i*2+1,i*2+3,i*2,i*2+3,i*2+2] for i in range(8)],[]))
    for e,l in((lun[0],l0),(lun[1],l1)):
        if e:st.m.colmesh([[PX(l,t)[0],yy,PX(l,t)[2]] for t in q for yy in(y-.05,PX(l,t)[1])],sum([[i*2,i*2+1,i*2+3,i*2,i*2+3,i*2+2] for i in range(8)],[]))
    if nerv:
        for i in range(nl+1):l=l0+(l1-l0)*i/nl;st.m.tube(nerv,[A(PX(l,t))-[0,.08,0] for t in G],rn,6,uv=.6)
        for t in(-.62,-.3,0,.3,.62):st.m.tube(nerv,[A(PX(l0,t))-[0,.05,0],A(PX(l1,t))-[0,.05,0]],rn*.6,5,uv=.6)
    for e,l,s in((lun[0],l0,1),(lun[1],l1,-1)):
        if e:
            for t0,t1 in zip(G,G[1:]):a,b=PX(l,t0),PX(l,t1);faccia(st,lmat,[[a[0],y,a[2]],[b[0],y,b[2]],b,a],(s,0,0) if asse=='x' else (0,0,s))
_ob={}
def ogg(st,nome,x,y,z,ry=0,s=1.,col=False,mats=None,rx=0,rz=0):
    M=T(x,y,z,ry,s,rx,rz);mp={}
    for q in load4(OGG+nome+'.glb'):
        k=(mats or {}).get(q[1],q[1]);c=list(q[6]) if q[1]!='none' else [.28,.16,.09,1];b=k;i=0
        if 'wood' in k.lower() and max(c[:3])>.30:f=.27/max(c[:3]);c=[c[0]*f,c[1]*f*.86,c[2]*f*.74,1]
        while k in st.m.colors and np.abs(A(st.m.colors[k][:3])-A(c[:3])).max()>.02 and b not in COL and k!=(mats or {}).get(q[1]):i+=1;k=f'{b}~{i}'
        mp[q[1]]=k;st.m.colors.setdefault(k,c)
        st.m.raw(k,q[2],q[3],q[4],q[5],M)
    if col:
        if nome not in _ob:a=np.concatenate([q[2] for q in load4(OGG+nome+'.glb')]);_ob[nome]=(a.min(0),a.max(0))
        a,b=_ob[nome];st.m.colbox((b[0]-a[0])*.94,b[1]-a[1],(b[2]-a[2])*.94,M@T((a[0]+b[0])/2,a[1],(a[2]+b[2])/2))
def candela(st,x,y,z,h=.22,r=.028,m=None):(m or st.m).cyl('cera',r,h,7,T(x,y,z),cap=True);(m or st.m).lathe('fiamma',[(0,-.01),(.020,.035),(.013,.075),(0,.13)],6,T(x,y+h+.02,z))
def applique(st,x,y,z,nx,nz,e=2.6,col=CALDO,rt=0,doppia=True):
    """candeliere a muro; n = direzione verso la stanza"""
    l=math.hypot(nx,nz);nx/=l;nz/=l;st.m.lathe('oroP',[(0,-.22),(.09,-.14),(.05,0),(.09,.14),(0,.24)],8,T(x+nx*.05,y,z+nz*.05));tx,tz=-nz,nx
    for s in((-1,1) if doppia else (0,)):
        px,pz=x+nx*.30+tx*s*.20,z+nz*.30+tz*s*.20;st.m.tube('oroP',[[x+nx*.05,y-.06,z+nz*.05],[x+nx*.22+tx*s*.12,y-.13,z+nz*.22+tz*s*.12],[px,y-.02,pz]],.018,5);st.m.lathe('oroP',[(.015,0),(.075,.02),(.08,.05)],8,T(px,y-.02,pz));candela(st,px,y+.02,pz,.17)
    st.luce(x+nx*.42,y+.34,z+nz*.42,e,col,.07,rt)
def corona(st,x,y,z,r=1.6,n=12,ys=None,e=26,rt=0,piani=1,col=CALDO):
    """lampadario ad anello con candele: ogni fiamma fa la sua luce"""
    fia=[]
    for p in range(piani):
        rr=r*(1-.34*p);yy=y+p*.75;st.m.tube('ferro',[[x+rr*math.cos(a),yy,z+rr*math.sin(a)] for a in np.linspace(0,2*math.pi,25)],.045,6);nn=max(5,int(n*(1-.3*p)))
        for i in range(nn):a=2*math.pi*(i+.5*p)/nn;px,pz=x+rr*math.cos(a),z+rr*math.sin(a);st.m.lathe('ferro',[(.02,0),(.09,.03),(.095,.06)],7,T(px,yy+.02,pz));candela(st,px,yy+.06,pz,.26);fia.append((px,yy+.42,pz))
        for i in range(4):a=math.pi*i/2+p*.4;st.m.tube('ferro',[[x+rr*math.cos(a),yy,z+rr*math.sin(a)],[x,yy+.95+(.0 if p<piani-1 else .5),z]],.018,5)
    if ys:st.m.tube('ferro',[[x,y+(piani-1)*.75+1.4,z],[x,ys,z]],.028,5)
    st.m.lathe('ferro',[(0,-.35),(.10,-.22),(.05,0),(.05,piani*.75+.7)],8,T(x,y+.2,z))
    for q in fia:st.luce(*q,e/len(fia),col,.03)
    st.omb.append([round(x,2),round(y+.45,2),round(z,2),round(e,1)])
    if rt:st.rt.append([round(x,2),round(y+.3,2),round(z,2)]+list(col)+[rt,round(5+2.0*math.sqrt(e),1),1])
def lanterna(st,x,y,z,ys=None,e=3.5,col=CALDO,rt=0,mat='lampada',s=1.):
    m=st.m;m.colors.setdefault('lampadaV',[.35,1.,.5,1]);m.lathe(mat,[(.075*s,.05*s),(.10*s,.16*s),(.075*s,.30*s)],8,T(x,y,z));m.lathe('ferro',[(0,0),(.12*s,.02*s),(.12*s,.05*s),(.09*s,.05*s)],8,T(x,y,z));m.lathe('ferro',[(.13*s,.30*s),(.10*s,.36*s),(.02*s,.46*s),(.02*s,.5*s)],8,T(x,y,z))
    for i in range(4):a=math.pi/4+i*math.pi/2;m.tube('ferro',[[x+.105*s*math.cos(a),y+.04*s,z+.105*s*math.sin(a)],[x+.105*s*math.cos(a),y+.31*s,z+.105*s*math.sin(a)]],.010*s,4)
    if ys:m.tube('ferro',[[x,y+.48*s,z],[x,ys,z]],.012,4)
    st.luce(x,y-.12,z,e,col,.10,rt)
def scaffale(st,x,y,z,ry,L,H,fondo=.40,doppio=False,vuoto=0.,mat='legnoS',col=True,passo=.44):
    """scaffale: base al centro davanti, guarda +z; dorsi in texture piu' libri veri che sporgono"""
    t=Mesh();t.colors.update(COL);s2=St('t',(0,0,0));s2.m=t;F=(1,-1) if doppio else (1,);dz=fondo if doppio else 0
    for sx in(-1,1):barra(s2,mat,[sx*(L/2-.035),0,-fondo-(dz if doppio else 0)+.0 if False else -fondo-dz],[sx*(L/2-.035),0,.02],.07,H,.6)
    barra(s2,mat,[-L/2-.06,H,-(fondo+dz)/2],[L/2+.06,H,-(fondo+dz)/2],fondo+dz+.14,.10,.6);barra(s2,mat,[-L/2-.02,H-.14,-(fondo+dz)/2],[L/2+.02,H-.14,-(fondo+dz)/2],fondo+dz+.06,.14,.6)
    if not doppio:faccia(s2,mat,[[-L/2,0,-fondo+.02],[L/2,0,-fondo+.02],[L/2,H,-fondo+.02],[-L/2,H,-fondo+.02]],(0,0,1),.6)
    n=max(1,int((H-.32)/passo));hr=(H-.32)/n
    for f in F:
        zf=0. if f>0 else -(fondo+dz);faccia(s2,mat,[[-L/2,0,zf],[L/2,0,zf],[L/2,.16,zf],[-L/2,.16,zf]],(0,0,f),.6)
        for i in range(n):
            y0=.16+i*hr;barra(s2,mat,[-L/2+.05,y0-.03,zf-f*fondo/2],[L/2-.05,y0-.03,zf-f*fondo/2],fondo-.02,.035,.6,False)
            if rg.random()<vuoto:continue
            r=rg.randint(0,7);u0=rg.random();lu=(L-.14)/2.9;hb=min(hr-.05,.40);zb=zf-f*.075;q=[[-(L/2-.07),y0+.005,zb],[L/2-.07,y0+.005,zb],[L/2-.07,y0+hb,zb],[-(L/2-.07),y0+hb,zb]]
            if f<0:q=[q[1],q[0],q[3],q[2]]
            v1,v0=(r+.985)/8,(r+.985)/8-min(hb/.36,.97)/8;t.raw('libri',q,[[0,0,f]]*4,[[u0,v1],[u0+lu,v1],[u0+lu,v0],[u0,v0]],[0,1,2,0,2,3])
            for k in range(rg.randint(2,int(2+L*1.2))):
                w,h,p=rg.uniform(.035,.07),rg.uniform(.23,min(.34,hb)),rg.uniform(.015,.05);xx=rg.uniform(-L/2+.12,L/2-.12);z1=zb+f*p;c='libro'+rg.choice('RBVGP')
                if rg.random()<.12:w,h=rg.uniform(.22,.30),rg.uniform(.10,.2)
                P=lambda a,b,cc:[xx+a*w/2,y0+b*h,cc]
                faccia(s2,c,[P(-1,0,z1),P(1,0,z1),P(1,1,z1),P(-1,1,z1)],(0,0,f));faccia(s2,'carta',[P(-1,1,z1),P(1,1,z1),P(1,1,zb-f*.01),P(-1,1,zb-f*.01)],(0,1,0))
                for a in(-1,1):faccia(s2,c,[P(a,0,z1),P(a,0,zb-f*.01),P(a,1,zb-f*.01),P(a,1,z1)],(a,0,0))
    M=T(x,y,z,ry);st.m.add(t,M)
    if col:st.m.colbox(L,H,fondo+dz,M@T(0,0,-(fondo+dz)/2))
def scaletta(st,x,y,z,ry,H):
    t=Mesh();s=St('t',(0,0,0));s.m=t;q=.9
    for a in(-.24,.24):barra(s,'legnoC',[a,0,q],[a,H,.10],.05,.07)
    for i in range(1,int(H/.32)):k=i*.32/H;barra(s,'legnoC',[-.24,i*.32,q+(.10-q)*k],[.24,i*.32,q+(.10-q)*k],.05,.04,cap=False)
    st.m.add(t,T(x,y,z,ry))
def quadro(st,x,y,z,ry,w,h,k,nome=None):
    """quadro della tavola 4x2; origine al centro, guarda +z"""
    t=Mesh();t.colors.update(COL);s=St('t',(0,0,0));s.m=t;b=.09
    if k>=0:
        u,v=(k%4)/4,(k//4)/2;e=.004;t.raw('quadri',[[-w/2,-h/2,.035],[w/2,-h/2,.035],[w/2,h/2,.035],[-w/2,h/2,.035]],[[0,0,1]]*4,[[u+e,v+.5-e],[u+.25-e,v+.5-e],[u+.25-e,v+e],[u+e,v+e]],[0,1,2,0,2,3])
    for a,c in(((-w/2-b/2,-h/2-b),(-w/2-b/2,h/2+b)),((w/2+b/2,-h/2-b),(w/2+b/2,h/2+b))):t.box('oroP',b,c[1]-a[1],.08,T(a[0],a[1],.04))
    for yy in(-h/2-b,h/2):t.box('oroP',w,b,.08,T(0,yy,.04))
    for sx in(-1,1):
        for sy in(-1,1):t.lathe('oroP',[(0,-.05),(.09,0),(0,.05)],6,T(sx*(w/2+b/2),sy*(h/2+b/2),.07,rx=90))
    st.m.add(t,T(x,y,z,ry))
    if nome:c=T(x,y,z,ry)@A([0,0,.1,1]);st.posto(nome,*c[:3],ry)
def gonfalone(st,x,y,z,ry,k,h=3.6):
    w=h*.5;t=Mesh();n=6;P=[];U=[];I=[]
    for i in range(n+1):
        for j in(0,1):a=i/n;P.append([(-.5+a)*w,-h*j,.04+.05*math.sin(a*9.4)*(.3+.7*j)]);U.append([(k+a)/3,j])
    for i in range(n):q=i*2;I+=[q,q+1,q+2,q+2,q+1,q+3]
    t.raw('gonfaloni',P,[[0,0,1]]*len(P),U,I);t.cyl('legnoS',.035,w+.3,8,T(-w/2-.15,.02,.05,rz=-90));[t.lathe('oroP',[(0,-.08),(.07,0),(0,.08)],8,T(s*(w/2+.2),.02,.05)) for s in(-1,1)];st.m.add(t,T(x,y,z,ry))
def tappeto(st,x,y,z,ry,w,l,mat='tappetoR'):
    t=Mesh();nx=max(1,int(l/1.2));t.raw(mat,[[a*w/2,.018,b*l/2] for a in(-1,1) for b in(-1,1)],[[0,1,0]]*4,[[0,0],[1,0],[0,1],[1,1]],[0,1,2,2,1,3])
    for s in(-1,1):t.box(mat,w,.018,.01,T(0,0,s*l/2))
    st.m.add(t,T(x,y,z,ry))
def tavolo(st,x,y,z,ry,w,l,h=.80,mat='legnoC',gambe='legnoS',col=True):
    t=Mesh();s=St('t',(0,0,0));s.m=t;n=max(2,int(round(w/.28)))
    for i in range(n):barra(s,mat,[-w/2+(i+.5)*w/n,h-.06,-l/2],[-w/2+(i+.5)*w/n,h-.06,l/2],w/n-.006,.06,.7)
    for a in(-1,1):barra(s,gambe,[0,h-.16,a*(l/2-.35)],[0,h-.158,a*(l/2-.35)+.001],.1,.1) if False else None;t.box(gambe,w*.82,.10,.10,T(0,h-.16,a*(l/2-.35)));[t.box(gambe,.10,h-.14,.10,T(b*w*.33,0,a*(l/2-.35))) for b in(-1,1)];t.box(gambe,w*.78,.07,.07,T(0,.14,a*(l/2-.35)))
    t.box(gambe,.07,.09,l-.75,T(0,.13,0));st.m.add(t,T(x,y,z,ry))
    if col:st.m.colbox(w,h,l,T(x,y,z,ry))
def lume(st,x,y,z,col=VERDE,e=1.5,rt=0):
    """lume da tavolo con paralume di vetro verde"""
    m=st.m;m.lathe('oroP',[(.10,0),(.10,.02),(.025,.05),(.02,.30),(.05,.32)],10,T(x,y,z));m.colors.setdefault('verdeL',COL['verdeL']);m.lathe('lumeV',[(.045,.44),(.12,.42),(.17,.33),(.165,.32)],12,T(x,y,z));st.luce(x,y+.27,z,e,ORO,.05,rt)
def libroap(st,x,y,z,ry=0,s=1.):ogg(st,'libro_ap',x,y,z,ry,s)
def pila(st,x,y,z,n=4):
    for i in range(n):w,h,d=rg.uniform(.20,.28),rg.uniform(.035,.06),rg.uniform(.26,.34);st.m.box('libro'+rg.choice('RBVGP'),w,h,d,T(x+rg.uniform(-.02,.02),y,z+rg.uniform(-.02,.02),rg.uniform(-25,25)),2);y+=h
    return y
def armatura(st,x,y,z,ry,s=1.):
    """armatura vuota da corridoio"""
    t=Mesh();M='acciaio';t.colors['acciaio']=[.42,.45,.50,1]
    for a in(-1,1):t.lathe(M,[(.07,0),(.10,.06),(.075,.12),(.065,.42),(.09,.50),(.075,.56),(.105,.92)],10,T(a*.13,0,0));t.lathe(M,[(.0,-.02),(.075,0),(.06,.07),(0,.08)],8,T(a*.13,.02,.09,s=(1,1,1.7)));t.lathe(M,[(0,.13),(.13,.10),(.15,0),(.10,-.10)],10,T(a*.31,1.42,0));t.lathe(M,[(.055,0),(.075,.24),(.06,.28),(.07,.52)],8,T(a*.36,.86,.05,rz=-a*4))
    t.lathe(M,[(.19,.88),(.23,.96),(.17,1.08),(.235,1.30),(.20,1.50),(.09,1.56)],14,sz=.78);t.lathe(M,[(.08,1.55),(.115,1.62),(.125,1.76),(.09,1.88),(0,1.93)],12);t.box('nero',.17,.025,.02,T(0,1.75,.118));t.lathe('velluto',[(0,0),(.05,.05),(.07,.2),(.02,.34),(0,.36)],8,T(0,1.90,-.04,rx=-28))
    t.lathe('legnoS',[(.02,0),(.02,2.0)],6,T(.44,0,.12));t.lathe(M,[(0,.34),(.05,.10),(.02,0)],6,T(.44,1.98,.12));t.cyl('pietraC',.42,.18,8,T(0,-.18,0),.5);st.m.add(t,T(x,y+.18*s,z,ry,s));st.m.colcyl(.40*s,2.1*s,T(x,y,z),6)
# ==================== stanze ====================
STANZE={}
def stanza(f):STANZE[f.__name__]=f;return f
LIV=[0.,7.,14.];AH=24.
@stanza
def scale():
    """il Salone delle Scale: tre piani di ballatoi, la scala che gira e quella che non porta da nessuna parte"""
    s=St('scale',(0,0,0),1.1);H=12.;G=9.;por=dict(w=2.6,h=4.2);cu=[(-H,-H),(H,-H),(H,H),(-H,H)]
    ni=lambda t:B(t,.35,1.7,3.3,prof=.75,fondo='pietraC',cor=.10);fi=lambda t,y,w,h:B(t,y,w,h,prof=.6,vetro='vetrata')
    # N(z=-12) da -x a +x ; E(x=12) da -z a +z ; S(z=12) ; O(x=-12)
    lati={'N':((-H,-H),(H,-H)),'E':((H,-H),(H,H)),'S':((-H,H),(H,H)),'O':((-H,-H),(-H,H))}
    b0={'N':[ni(5),B(12,0,prof=2.4,**por,fondo='buio'),ni(19)],'S':[ni(5),B(12,0,prof=2.4,**por,fondo='buio'),ni(19)],'E':[ni(5),B(12,0,prof=1.0,**por),ni(19)],'O':[ni(5),B(12,0,prof=.8,**por),ni(19)]}
    b1={'N':[fi(5,9.6,1.7,3.4),fi(19,9.6,1.7,3.4)],'S':[fi(5,9.6,1.7,3.4),B(12,7,prof=1.25,**por),fi(19,9.6,1.7,3.4)],'E':[fi(5,9.4,1.7,3.6),fi(12,9.2,2.2,4.2),fi(19,9.4,1.7,3.6)],'O':[B(12,7,prof=1.25,**por)]}
    b2={'N':[fi(4.5,16.2,1.9,5.0),B(12,14,prof=2.4,**por,fondo='buio'),fi(19.5,16.2,1.9,5.0)],'S':[fi(5,16.0,2.2,5.6),fi(12,15.6,3.4,7.2),fi(19,16.0,2.2,5.6)],'E':[fi(4.5,16.2,1.9,5.0),B(12,14,prof=1.0,**por),fi(19.5,16.2,1.9,5.0)],'O':[B(5.2,19.9,1.9,3.2,prof=2.3,fondo='buio',cor=.13),fi(18.6,17.6,1.7,4.6)]}
    for k,(a,b) in lati.items():parete(s,a,b,0,7,buchi=b0[k]);parete(s,a,b,7,14,buchi=b1[k]);parete(s,a,b,14,AH,buchi=b2[k])
    for y in(6.45,13.45,AH-.4):
        for k,(a,b) in lati.items():barra(s,'pietraC',[a[0]*.985,y,a[1]*.985],[b[0]*.985,y,b[1]*.985],.42,.40,.5)
    # soffitto: gola di legno e cielo incantato
    I=7.6;YT=28.
    for (a,b) in zip(cu,cu[1:]+cu[:1]):
        n=-(A(a)+A(b))/2;n=n/np.linalg.norm(n);q0,q1=A(a)*I/H,A(b)*I/H;faccia(s,'legnoS',[[a[0],AH,a[1]],[b[0],AH,b[1]],[q1[0],YT-1,q1[1]],[q0[0],YT-1,q0[1]]],(n[0],-1.1,n[1]),.35)
        for i in range(9):t=i/8;p,q=A(a)*(1-t)+A(b)*t,q0*(1-t)+q1*t;barra(s,'legnoC',[p[0]*.99,AH-.1,p[1]*.99],[q[0],YT-1.12,q[1]],.22,.26)
        barra(s,'oroP',[q0[0],YT-1.15,q0[1]],[q1[0],YT-1.15,q1[1]],.30,.24)
    s.m.raw('soffitto',[[-I,YT,-I],[I,YT,-I],[I,YT,I],[-I,YT,I]],[[0,-1,0]]*4,[[0,0],[1,0],[1,1],[0,1]],[0,1,2,0,2,3])
    # pavimento
    piano(s,'maiolica',-G,G,-G,G,0,.25)
    for x0,x1,z0,z1 in((-H,H,-H,-G),(-H,H,G,H),(-H,-G,-G,G),(G,H,-G,G)):piano(s,'lastrico',x0,x1,z0,z1,0,.4)
    s.m.lathe('oroP',[(3.05,.012),(3.25,.012)],40,T(0,0,5.6));s.m.lathe('oroP',[(2.45,.012),(2.55,.012)],40,T(0,0,5.6))
    # ballatoi
    for L in(1,2):
        y=LIV[L]
        for x0,x1,z0,z1 in((-H,H,-H,-G),(-H,H,G,H),(-H,-G,-G,G),(G,H,-G,G)):
            piano(s,'parquet',x0,x1,z0,z1,y,.5,sp=.34);faccia(s,'legnoS',[[x0,y-.34,z0],[x1,y-.34,z0],[x1,y-.34,z1],[x0,y-.34,z1]],(0,-1,0),.4)
        for (a,b) in zip(cu,cu[1:]+cu[:1]):
            a2,b2=A(a)*G/H,A(b)*G/H;n=-(a2+b2)/2;n=n/np.linalg.norm(n);barra(s,'legnoC',[a2[0],y-.42,a2[1]],[b2[0],y-.42,b2[1]],.24,.44)
            for i in range(9):
                t=(i+.5)/9;p=A(a)*(1-t)+A(b)*t;q=a2*(1-t)+b2*t;barra(s,'legnoC',[p[0]*.99,y-.60,p[1]*.99],[q[0],y-.60,q[1]],.20,.24)
                if i%2==0:s.m.tube('legnoC',[[p[0]*.985,y-2.0,p[1]*.985],[p[0]*.985+n[0]*.5,y-1.25,p[1]*.985+n[1]*.5],[p[0]*.985+n[0]*1.5,y-.62,p[1]*.985+n[1]*1.5]],.09,6)
    # balaustre, con i varchi per le scale
    e=G+.12
    def bal(y,pts):
        for p,q in pts:balaustra(s,[p[0],y,p[1]],[q[0],y,q[1]])
        for p in {tuple(v) for w in pts for v in w}:pilastrino(s,p[0],y,p[1])
    bal(7,[((-e,-e),(-1.75,-e)),((1.75,-e),(6.45,-e)),((-e,-e),(-e,-1.45)),((-e,1.45),(-e,e)),((-e,e),(-1.45,e)),((1.45,e),(e,e)),((e,-e),(e,e))])
    bal(14,[((-e,-e),(-1.45,-e)),((1.45,-e),(e,-e)),((e,-e),(e,-1.45)),((e,1.45),(e,e)),((6.45,e),(-e,e)),((-e,e),(-e,-e))])
    # scalone d'onore, scala di levante
    scala(s,[0,0,3.6],[0,7,-9],3.4,tapp='tappetoS');s.m.colors['tappetoS']=[.30,.04,.05,1]
    for x in(-1.7,1.7):s.m.cyl('pietraC',.30,1.25,8,T(x,0,3.75),.5,col=True);s.m.lathe('oroP',[(0,0),(.13,.03),(.19,.2),(.12,.36),(0,.42)],12,T(x,1.25,3.75))
    scala(s,[7.8,7,-9],[7.8,14,9],2.35)
    # la centoquarantaduesima
    scala(s,[-11.2,14,7.2],[-11.2,19.9,-5.2],1.5,bal=(0,1));piano(s,'pietraC',-12,-10.45,-8.4,-5.2,19.9,.5,sp=.34);cassa(s,PC,-12,-10.45,14,19.56,-8.4,-5.2,'XzZ',.4,col=True);balaustra(s,[-10.58,19.9,-5.2],[-10.58,19.9,-8.3]);balaustra(s,[-10.6,19.9,-8.3],[-11.9,19.9,-8.3]);pilastrino(s,-10.58,19.9,-8.3)
    # pilastri d'angolo
    for x in(-1,1):
        for z in(-1,1):
            colonna(s,x*G,z*G,0,AH-.4,.42);[s.m.cyl('pietraC',.15,AH-1.2,7,T(x*G+a*.44,0,z*G+b*.44),.5,cap=False) for a in(-1,1) for b in(-1,1)]
    # armature e statue nelle nicchie, quadri
    for x,z,r in((-7,-12.35,0),(7,-12.35,0),(-7,12.35,180),(7,12.35,180),(-12.35,-7,90),(-12.35,7,90),(12.35,-7,-90),(12.35,7,-90)):armatura(s,x,.35,z,r)
    q=0
    for (x,y,z,r,w,h) in((-11.9,10.2,-6.5,90,1.5,1.9),(-11.9,10.2,6.5,90,1.5,1.9),(-11.9,9.9,-3.6,90,1.1,1.4),(-11.9,9.9,3.6,90,1.1,1.4),(-3.6,10.0,11.9,180,1.2,1.5),(3.6,10.0,11.9,180,1.2,1.5),(-9.6,10.2,11.9,180,1.2,1.5),(9.6,10.2,11.9,180,1.2,1.5),(-4.4,3.0,-11.9,0,1.2,1.5),(4.4,3.0,-11.9,0,1.2,1.5),(-4.4,3.0,11.9,180,1.2,1.5),(4.4,3.0,11.9,180,1.2,1.5),(11.9,3.0,-4.4,-90,1.2,1.5),(11.9,3.0,4.4,-90,1.2,1.5),(-11.9,3.0,-4.4,90,1.2,1.5),(-11.9,3.0,4.4,90,1.2,1.5),(-4.2,17.4,-11.9,0,1.3,1.6),(4.2,17.4,-11.9,0,1.3,1.6)):quadro(s,x,y,z,r,w,h,q%7,'ritratto%d'%q);q+=1
    quadro(s,0,11.0,-11.85,0,2.7,3.4,7,'quadro_vuoto')
    for k,(x,z,r) in enumerate(((-9.1,11.85,180),(9.1,11.85,180),(11.85,-9.1,-90),(11.85,9.1,-90),(-11.85,9.4,90))):gonfalone(s,x,20.6 if k<4 else 5.9,z,r,k%3,3.6)
    for x,z,r,k in((-9.6,-11.85,0,0),(9.6,-11.85,0,2),(-11.85,-9.6,90,1),(-11.85,9.6,90,0),(11.85,-9.6,-90,2),(11.85,9.6,-90,1)):gonfalone(s,x,6.0,z,r,k,3.4)
    # luci
    corona(s,0,18.4,0,2.9,24,YT-.1,e=75,rt=2.6,piani=3)
    for y in(2.7,9.6,16.7):
        for i in(-1,1):
            for x,z,nx,nz in((i*2.4,-11.95,0,1),(i*2.4,11.95,0,-1),(-11.95,i*2.4,1,0),(11.95,i*2.4,-1,0)):
                if y==9.6 and abs(z)<3 and x>0:continue
                if y==16.7 and x<-11:continue
                applique(s,x,y,z,nx,nz,3.4,rt=.9 if i>0 else 0)
    for x,y,z in((-5.2,9.5,-5),(4.3,11.2,6.1),(-6.2,13.2,3.6),(-3.2,7.4,6.6),(3.8,16.2,-5.6),(-5.8,17.2,-3.4),(5.0,5.2,1.6),(-4.8,4.6,1.2)):lanterna(s,x,y,z,YT-1.2,6,rt=1.1 if y<10 else 0,s=1.5)
    # posti
    s.posto('p_sala',0,0,13.4,180);s.posto('p_cortile',0,0,-13.4,0);s.posto('p_torre',0,14,-13.4,0);s.posto('p_cripta',-13.7,19.9,-6.8,90);s.posto('scala_giro',0,7,0)
    return s
def giro():
    s=St('giro',(0,0,0),1.0);scala(s,[0,-3.5,8.85],[0,3.5,-8.85],2.5,mat='pietraC',lato='pietraCastello',tapp='tappetoS',sotto=.45);s.m.colors['tappetoS']=[.07,.12,.34,1]
    for z,y in((8.75,-3.5),(-8.75,3.5)):
        for x in(-1.0,1.0):s.m.lathe('oroP',[(0,0),(.10,.02),(.14,.12),(.09,.24),(0,.3)],10,T(x,y+1.1,z))
    # ingranaggi sotto la pancia: e' una scala, ma con delle opinioni
    for r,z in((1.1,0),(.7,1.5),(.6,-1.35)):
        t=Mesh();t.lathe('oroP',[(r*.8,-.06),(r,-.06),(r,.06),(r*.8,.06)],20);[t.box('oroP',.16,.12,.14,T(math.cos(a)*(r+.05),-.06,math.sin(a)*(r+.05),-math.degrees(a))) for a in np.linspace(0,2*math.pi,14,endpoint=False)];[t.box('oroP',r*1.7,.06,.10,T(0,-.03,0,a)) for a in(0,60,120)];s.m.add(t,T(0,-.86-z*7/17.7*1.0,z,0,1,21.6*1))
    return s
@stanza
def biblioteca():
    s=St('biblioteca',(-33,7,0),.95);X0,X1,Z,Y=-52.,-14.5,9.,7.;GA=12.4;n=6;L=(X1-X0)/n;zb=6.4
    parete(s,(X1,-Z),(X1,Z),Y,16,buchi=[B(9,Y,2.6,4.2,prof=1.25)]);parete(s,(X0,-Z),(X0,Z),Y,16,buchi=[B(3.4,8.6,1.7,3.2,prof=.6,vetro='piombo'),B(14.6,8.6,1.7,3.2,prof=.6,vetro='piombo')])
    for z in(-Z,Z):parete(s,(X0,z),(X1,z),Y,16)
    botte(s,X0,X1,-Z,Z,16,4.6,mat='voltaBlu',passo=L,lun=(1,1));s.m.colors['voltaBlu']=[.05,.09,.20,1]
    # rosone
    C=[X0+.06,16.4,0];r=3.0;N=40;pr=lambda a,q:[C[0],C[1]+q*math.cos(a),C[2]+q*math.sin(a)]
    for i in range(N):a0,a1=2*math.pi*i/N,2*math.pi*(i+1)/N;s.m.raw('rosone',[C,pr(a0,r),pr(a1,r)],[[1,0,0]]*3,[[.5,.5]]+[[.5+.5*math.sin(a),.5-.5*math.cos(a)] for a in(a0,a1)],[0,2,1] if np.cross(A(pr(a0,r))-C,A(pr(a1,r))-C)[0]<0 else [0,1,2])
    for q,w in((r,.20),(r*.62,.09),(r*.24,.08)):s.m.tube('pietraC',[pr(2*math.pi*i/N,q) for i in range(N+1)],w,6)
    for i in range(12):a=2*math.pi*i/12;s.m.tube('pietraC',[pr(a,r*.24),pr(a,r)],.05,5)
    piano(s,'parquet',X0,X1,-Z,Z,Y,.5)
    # ballatoio a ferro di cavallo
    gal=[(X0,X1,-Z,-zb),(X0,-26.2,zb,Z),(X0,X0+2.6,-zb,zb)]
    for x0,x1,z0,z1 in gal:piano(s,'parquet',x0,x1,z0,z1,GA,.5,sp=.3);faccia(s,'legnoS',[[x0,GA-.3,z0],[x1,GA-.3,z0],[x1,GA-.3,z1],[x0,GA-.3,z1]],(0,-1,0),.4)
    for z,x1 in((-zb,X1),(zb,-26.2)):barra(s,'legnoC',[X0,GA-.40,z],[x1,GA-.40,z],.24,.42);balaustra(s,[X0+2.6,GA,z*1.01],[x1-.05,GA,z*1.01],mat='legnoC')
    barra(s,'legnoC',[X0+2.6,GA-.40,-zb],[X0+2.6,GA-.40,zb],.24,.42);balaustra(s,[X0+2.55,GA,-zb],[X0+2.55,GA,zb],mat='legnoC')
    scala(s,[-16.4,Y,8.25],[-26.2,GA,8.25],1.45,mat='legnoC',lato='legnoS',bal=(1,0),m_bal='legnoC');balaustra(s,[-26.25,GA,6.5],[-26.25,GA,7.45],mat='legnoC')
    for i in range(1,n):
        x=X0+i*L
        for z in(-zb,zb):
            if z>0 and x>-26:colonna(s,x,z,Y,9.0,.26,'legnoC',fusto='legnoS');continue
            colonna(s,x,z,Y,GA-Y-.4,.27,'legnoC',fusto='legnoS');colonna(s,x,z,GA,16-GA+.1,.19,'legnoC',fusto='legnoS',col=False)
        for sg in(-1,1):s.m.tube('legnoC',[[x,15.9,sg*zb],[x,17.4,sg*(zb-.4)],[x,18.6,sg*(zb-1.7)]],.12,6)
    # scaffali a muro
    for i in range(n):
        xc=X0+(i+.5)*L
        for z,ry in((-Z+.45,0),(Z-.45,180)):
            if z>0 and xc>-28:
                if xc<-22:scaffale(s,-27.9,Y,z,ry,1.9,2.6)
                continue
            for k in(-1,1):scaffale(s,xc+k*L/4,Y,z,ry,L/2-.12,4.85)
            for k in(-1,1):scaffale(s,xc+k*L/4,GA,z,ry,L/2-.12,3.4)
    for z in(-6,6):scaffale(s,X1-.45,Y,z*1.15,-90,3.0,5.0) if z<0 else None
    scaffale(s,X1-.45,Y,-3.9,-90,1.9,5.0);scaffale(s,X1-.45,Y,3.9,-90,1.9,4.2)
    # scaffali doppi in navata e tavoli di lettura
    for i in(1,2,3,4):
        xc=X0+(i+.5)*L
        for z in(-4.55,4.55):scaffale(s,xc,Y,z+.36,0,4.3,2.7,.36,True)
    for i,x in enumerate((-21.6,-27.6,-33.6,-39.6)):
        tappeto(s,x,Y,0,90,3.0,5.2,'tappetoB');tavolo(s,x,Y,0,90,1.35,3.9)
        for sg in(-1,1):
            ogg(s,'panca2',x-.95,Y,sg*1.12,0,(1,.95,1),True);ogg(s,'panca2',x+.95,Y,sg*1.12,0,(1,.95,1),True)
            lume(s,x+sg*1.0,Y+.8,0,e=2.0,rt=.7 if sg>0 else 0)
        libroap(s,x-.3,Y+.81,.35,20,1.1);libroap(s,x+.6,Y+.81,-.36,190,1.1);pila(s,x-1.45,Y+.8,-.30,4);pila(s,x+1.5,Y+.8,.32,3);candela(s,x,Y+.80,0,.18,.03)
        s.posto('lettura%d'%i,x+.95,Y,1.12,180);s.posto('lettura%db'%i,x-.95,Y,-1.12,0)
    s.m.colors.update({'tappetoB':[.10,.17,.32,1],'tappetoR':[.40,.07,.07,1]})
    # banco del bibliotecario, mappamondo, scalette
    cassa(s,'legnoS',-19.6,-17.4,Y,Y+1.02,-5.2,-4.6,uv=.6,col=True);barra(s,'legnoC',[-19.75,Y+1.02,-4.88],[-17.25,Y+1.02,-4.88],.86,.07);cassa(s,'legnoS',-19.6,-19.1,Y,Y+1.02,-6.3,-5.2,uv=.6,col=True);barra(s,'legnoC',[-19.35,Y+1.02,-6.4],[-19.35,Y+1.02,-5.25],.64,.07);pila(s,-18.9,Y+1.09,-4.95,6);libroap(s,-18.2,Y+1.10,-4.9,180,1.2);lume(s,-17.6,Y+1.09,-4.9,e=1.6,rt=.8);s.posto('bibliotecario',-18.4,Y,-5.9,0)
    for x,z,ry in((-30.4,-8.0,0),(-43.0,-8.0,0),(-36.5,8.0,180)):scaletta(s,x,Y,z-.45*(1 if ry==0 else -1),ry,4.2)
    s.m.lathe('legnoS',[(.34,0),(.30,.06),(.06,.14),(.05,.5),(.20,.62)],12,T(-18.7,Y,4.7));s.m.lathe('mappamondo',[(.46*math.cos(a),.46*math.sin(a)) for a in np.linspace(-math.pi/2,math.pi/2,13)],24,T(-18.7,Y+1.12,4.7,rz=18));s.m.colors['mappamondo']=[.12,.30,.36,1];s.m.tube('oroP',[[-18.7+.54*math.cos(a),Y+1.12+.54*math.sin(a),4.7] for a in np.linspace(0,2*math.pi,25)],.02,5);s.m.colcyl(.5,1.6,T(-18.7,Y,4.7),8)
    # la Sezione Muta: cancellata in fondo
    xg=X0+L-.1
    for z0,z1 in((-Z,-1.3),(1.3,Z)):
        nb=int((z1-z0)/.17)
        for i in range(nb+1):z=z0+(z1-z0)*i/nb;s.m.cyl('ferro',.017,4.6,5,T(xg,Y,z),cap=False);s.m.lathe('ferro',[(.03,0),(0,.16)],5,T(xg,Y+4.6,z))
        for y in(.25,2.3,4.3):barra(s,'ferro',[xg,Y+y,z0],[xg,Y+y,z1],.05,.06)
        colb(s,xg-.08,xg+.08,Y,Y+5,z0,z1)
    ogg(s,'leggio',-50.3,Y,0,90,1.15,True);[candela(s,-50.9,Y+q*.0,z,.5,.05) for q,z in((0,-1.2),(0,1.2))];tappeto(s,-49.6,Y,0,0,2.4,3.6,'tappetoN');s.m.colors['tappetoN']=[.10,.08,.14,1];s.posto('registro',-50.25,Y+1.24,0,90);s.posto('cancello_muto',xg,Y,0,90)
    s.luce(-50.6,Y+1.9,0,3.0,LUNA,.15,.9,False)
    for z in(-3.2,3.2):s.m.lathe('pietraC',[(.36,0),(.36,.1),(.24,.18),(.22,.9),(.34,1.0),(.34,1.08)],12,T(-50.6,Y,z),.5);s.m.colcyl(.36,1.1,T(-50.6,Y,z),8);ogg(s,'cranio' if z<0 else 'cristallo2',-50.6,Y+1.08,z,90,1.6 if z<0 else .7);s.luce(-50.2,Y+1.9,z,1.2,LUNA,.08)
    for i,x in enumerate((-20.4,-26.6,-32.8,-39.2,-45.6)):corona(s,x,14.4,0,1.55,10,20.4,e=34,rt=1.7 if i<4 else 0)
    for i in range(1,n):
        for z in(-1,1):
            x=X0+i*L
            if z>0 and x>-26:continue
            applique(s,x,Y+2.9,z*(zb-.26),0,-z,2.6,rt=0,doppia=False);lanterna(s,x+L/2,Y+4.3,z*7.7,GA-.3,2.2) if x+L/2<X1-1 else None
            applique(s,x,GA+2.0,z*(zb-.2),0,-z,2.2,doppia=False)
    quadro(s,X1-.05,14.2,0,-90,1.5,1.9,3,'ritratto_biblio')
    return s
@stanza
def pozioni():
    """aula di pozioni, sotto il salone"""
    s=St('pozioni',(-29,-4,0),.8);X0,X1,Z,Y=-38.,-20.,9.,-4.;MU='MI_UnevenBrick';yv=-1.0;hv=2.5
    nb=lambda t:B(t,-3.0,1.9,2.1,.75,prof=.7,fondo='pietraC',cor=.10)
    parete(s,(X1,-Z),(X1,Z),Y,yv,MU,[B(9,Y,2.6,2.9,.62,prof=.02)] if False else [],zocc=False) if False else None
    # muro d'ingresso con l'arco dello scalone
    parete(s,(X1,-Z),(X1,Z),Y,yv+hv*.999,MU,[B(9,Y,3.0,3.5,.72,prof=.03)],zocc=False)
    parete(s,(X0,-Z),(X0,Z),Y,yv,MU,zocc=False);parete(s,(X0,-Z),(X1,-Z),Y,yv,MU,[nb(3),nb(15)],zocc=False);parete(s,(X0,Z),(X1,Z),Y,yv,MU,[nb(3),nb(9),nb(15)],zocc=False)
    for i in range(3):
        for j in range(3):volta(s,X0+i*6,X0+i*6+6,-Z+j*6,-Z+j*6+6,yv,hv,MU,lun=('x' if i==0 else '')+('z' if j==0 else '')+('Z' if j==2 else ''),lmat=MU,uv=.35)
    for i in(1,2):
        for j in(1,2):colonna(s,X0+i*6,-Z+j*6,Y,yv-Y+.15,.42)
    for i in range(4):
        for z in(-Z+.12,Z-.12):
            if i in(1,2):s.m.cyl('pietraC',.22,yv-Y,8,T(X0+i*6,Y,z),.5)
    piano(s,'lastrico',X0,X1,-Z,Z,Y,.45)
    # scalone d'accesso con volta inclinata
    a0,a1=-12.8,X1;w=1.5
    scala(s,[a1+.0,Y,0],[a0,0,0],3.0,bal=(0,0));st2=St('t',(-16,-1,0));st2.m=s.m
    for z in(-w,w):
        faccia(s,MU,[[a0,0,z],[a1,Y,z],[a1,Y+3.4,z],[a0,2.6,z]],(0,0,-z),.35);s.m.colmesh([[a0,-1,z],[a1-1,Y-1,z],[a1-1,Y+4,z],[a0,4.4,z]],[0,1,2,0,2,3,0,2,1,0,3,2]);barra(s,'legnoS',[a1,Y+1.0,z*.93],[a0,1.0,z*.93],.07,.09)
    # volta: dal colmo della porta del salone (4.2) all'arco dell'aula
    G=np.linspace(-1,1,13);ya=lambda t:arc(2.6,4.2,t*1.3);yb=lambda t:Y+arc(3.0,3.5,t*1.5,.72)
    for t0,t1 in zip(G,G[1:]):faccia(s,MU,[[a0,ya(t0),t0*1.3],[a0,ya(t1),t1*1.3],[a1,yb(t1),t1*1.5],[a1,yb(t0),t0*1.5]],(0,-1,-(t0+t1)*2),.35)
    for z in(-1,1):faccia(s,MU,[[a0,0,z*1.3],[a0,ya(1),z*1.3],[a1,yb(1),z*1.5],[a1,Y,z*1.5]],(0,0,-z),.35)
    applique(s,-16.2,.9,-1.42,0,1,2.2,VERDE,.8);applique(s,-16.2,.9,1.42,0,-1,2.2,VERDE,0)
    # cattedra e lavagna
    cassa(s,'legnoC',X0,X0+2.4,Y,Y+.22,-3.2,3.2,'YXzZ',.6,col=True);tavolo(s,X0+1.6,Y+.22,0,0,.85,3.0);faccia(s,'lavagna',[[X0+.10,Y+1.1,1.6],[X0+.10,Y+1.1,-1.6],[X0+.10,Y+2.7,-1.6],[X0+.10,Y+2.7,1.6]],(1,0,0));P=s.m.p['lavagna'].pop();U=[];
    for p in P[0]:U.append([(1.6-p[2])/3.2,(Y+2.7-p[1])/1.6])
    s.m.p['lavagna'].append((P[0],P[1],A(U),P[3]))
    for z0,z1,y in((-1.7,1.7,1.0),(-1.7,1.7,2.7)):barra(s,'legnoS',[X0+.10,Y+y,z0],[X0+.10,Y+y,z1],.10,.10)
    for z in(-1.65,1.65):cassa(s,'legnoS',X0+.05,X0+.15,Y+1.0,Y+2.8,z-.05,z+.05)
    pila(s,X0+1.5,Y+1.03,1.0,3);ogg(s,'pozione3',X0+1.6,Y+1.02,-.9,0,1.3);ogg(s,'pozione1',X0+1.45,Y+1.02,-.6,0,1.2);libroap(s,X0+1.65,Y+1.03,.2,90,1.2);s.posto('ortica',X0+.75,Y+.22,.6,90)
    # banchi degli studenti: calderone su fornello di pietra
    def banco(x,z,k):
        s.m.cyl('pietraC',.62,.42,10,T(x,Y,z),.5,col=False);s.m.colcyl(.75,1.3,T(x,Y,z),8);s.m.lathe('ferro',[(.0,.44),(.34,.46),(.56,.70),(.60,.98),(.50,1.20),(.55,1.26),(.50,1.27),(.46,1.18)],16,T(x,Y,z));s.m.lathe('brace',[(.52,.425),(0,.44)],10,T(x,Y,z));s.m.colors['brace']=[1.,.32,.06,1]
        c='brodo%d'%k;s.m.colors[c]=[[.15,.85,.35,1],[.55,.25,.95,1],[.20,.65,.95,1],[.95,.45,.15,1],[.9,.25,.55,1],[.3,.9,.8,1]][k];s.m.lathe(c,[(.47,1.12),(0,1.13)],14,T(x,Y,z));s.luce(x,Y+1.75,z,1.4,tuple(s.m.colors[c][:3]),.2,.7 if k%2==0 else 0,False);s.luce(x,Y+.62,z+.75,.5,FUOCO,.1)
        tavolo(s,x+1.45,Y,z,0,.7,1.9);ogg(s,rg.choice(['pozione1','pozione2','pozione4']),x+1.4,Y+.8,z+.6,0,1.2);ogg(s,'pozione3',x+1.55,Y+.8,z+.35,0,1.1);s.m.lathe('pietraC',[(.03,0),(.10,.03),(.12,.13),(.10,.13),(.02,.05)],10,T(x+1.45,Y+.8,z-.1),1);s.m.tube('legnoC',[[x+1.45,Y+.86,z-.1],[x+1.58,Y+1.06,z-.02]],.018,5);libroap(s,x+1.42,Y+.81,z-.62,90)
    for k,(x,z) in enumerate(((-34.6,-5.9),(-28.6,-5.9),(-34.6,5.9),(-28.6,5.9),(-23.4,5.9))):banco(x,z,k)
    s.posto('calderone',-29.2,Y,0,90);tappeto(s,-29.2,Y,0,0,3.6,3.6,'tappetoV');s.m.colors['tappetoV']=[.07,.20,.12,1]
    # dispensa degli ingredienti, lungo il muro nord accanto all'ingresso
    for x in(-24.8,-22.6):
        ogg(s,'scaffale_poz',x,Y,-8.65,0,1,True)
    tavolo(s,-23.7,Y,-6.6,90,.8,4.2,.86);s.posto('dispensa',-23.7,Y+.86,-6.6,180)
    for x,z in((-31,-8.6),(-33.2,8.62),(-31,8.62)):ogg(s,'scaffale_poz',x,Y,z,0 if z<0 else 180,1,True)
    # vasi luminosi nelle nicchie
    for (x,z,sg) in((-35,-9.35,1),(-23,-9.35,1),(-35,9.35,-1),(-29,9.35,-1),(-23,9.35,-1)):
        for k in range(3):
            c='vaso%d'%rg.randint(0,3);s.m.colors.update({'vaso0':[.30,1.,.55,1],'vaso1':[.35,.75,1.,1],'vaso2':[1.,.62,.25,1],'vaso3':[.75,.40,1.,1]});xx=x-.55+k*.55;h=rg.uniform(.30,.55);s.m.lathe(c,[(.0,0),(.13,.01),(.15,.08),(.15,h*.8),(.07,h),(.07,h+.05)],10,T(xx,-3.0,z));s.m.cyl('cuoio',.08,.06,8,T(xx,-3.0+h+.04,z));s.luce(xx,-3.0+h*.5+.05,z+sg*.42,.55,tuple(s.m.colors[c][:3]),.1)
    for x,z in((-32,-3),(-26,-3),(-32,3),(-26,3)):
        for a,(nx,nz) in enumerate(((1,0),(-1,0))):applique(s,x+nx*.40,Y+2.0,z,nx,nz,2.0,FUOCO if a else CALDO,1.0 if a==0 else 0,False)
    for x,z in((-35,0),(-29,0),(-23,0),(-29,-6),(-29,6)):lanterna(s,x,yv+1.0,z,yv+hv-.1,4.2,(.78,1.,.66),1.0 if z==0 else 0,s=1.6,mat='lampadaV')
    for x,z in((-37,-8),(-36.6,7.8),(-20.9,7.9),(-21.2,-3.2)):ogg(s,rg.choice(['barile','cassa','barile']),x,Y,z,rg.uniform(0,90),1,True)
    ogg(s,'barile',-20.9,Y,6.8,20,1,True);s.posto('pozioni_in',-21.6,Y,0,-90)
    for i,(x,z) in enumerate(((-33.0,-7.1),(-27.0,-7.1),(-33.0,7.0),(-27.0,7.0),(-24.8,7.4))):s.posto('banco%d'%i,x-1.5,Y,z,180 if z<0 else 0) if False else s.posto('banco%d'%i,[-34.6,-28.6,-34.6,-28.6,-23.4][i],Y,(-7.15 if z<0 else 7.15),0 if z<0 else 180)
    return s
@stanza
def duelli():
    s=St('duelli',(32,0,0),1.0);X0,X1,Z,Y=14.,50.,8.,0.;H=7.6;n=6;L=(X1-X0)/n
    fi=[B(i*L+L/2,3.7,1.6,3.3,prof=.6,vetro='piombo') for i in range(n)]
    parete(s,(X0,-Z),(X0,Z),Y,H,buchi=[B(8,Y,2.6,4.2,prof=1.0)]);parete(s,(X1,-Z),(X1,Z),Y,H)
    for z in(-Z,Z):parete(s,(X0,z),(X1,z),Y,H,buchi=fi)
    # tetto a capriate
    for sg in(-1,1):faccia(s,'legnoS',[[X0,H,sg*Z],[X1,H,sg*Z],[X1,H+4.2,0],[X0,H+4.2,0]],(0,-2,-sg),.4)
    for x,sg in((X0,1),(X1,-1)):faccia(s,PC,[[x,H,-Z],[x,H,Z],[x,H+4.2,0]],(sg,0,0))
    for i in range(n+1):
        x=min(max(X0+i*L,X0+.2),X1-.2);barra(s,'legnoC',[x,H-.1,-Z],[x,H-.1,Z],.30,.38);barra(s,'legnoC',[x,H+.2,0],[x,H+4.0,0],.24,.24)
        for sg in(-1,1):barra(s,'legnoC',[x,H-.05,sg*Z],[x,H+3.95,0],.28,.30);barra(s,'legnoC',[x,H+.25,sg*3.6],[x,H+2.2,sg*3.4],.2,.2) if False else barra(s,'legnoC',[x,H+.2,sg*.3],[x,H+1.9,sg*3.9],.20,.22);s.m.tube('legnoC',[[x,H-2.0,sg*(Z-.1)],[x,H-.9,sg*(Z-.6)],[x,H-.05,sg*(Z-1.9)]],.13,6);s.m.cyl('pietraC',.26,H-2,8,T(x,Y,sg*(Z-.08)),.5)
    for z in(-5.4,-2.7,2.7,5.4):y=H+4.2*(1-abs(z)/Z)-.2;barra(s,'legnoC',[X0,y,z],[X1,y,z],.18,.2)
    piano(s,'parquet',X0,X1,-Z,Z,Y,.5)
    # pedana
    a,b=20.6,43.4;cassa(s,'legnoS',a,b,0,.62,-1.75,1.75,'xXzZ',.6);barra(s,'legnoC',[a-.05,.62,0],[b+.05,.62,0],3.62,.08,.6);colb(s,a,b,0,.70,-1.75,1.75)
    for z in(-1.72,1.72):barra(s,'oroP',[a,.60,z],[b,.60,z],.10,.05)
    faccia(s,'tappetoD',[[a+.3,.715,-1.25],[b-.3,.715,-1.25],[b-.3,.715,1.25],[a+.3,.715,1.25]],(0,1,0));s.m.colors['tappetoD']=[.07,.12,.30,1];P=s.m.p['tappetoD'].pop();U=[[(p[0]-a)/7.6,(p[2]+1.25)/2.5] for p in P[0]];s.m.p['tappetoD'].append((P[0],P[1],A(U),P[3]))
    for x,d in((a,-1),(b,1)):
        for i in range(3):cassa(s,'legnoC',*sorted((x+d*(i*.36),x+d*(i+1)*.36)),0,.70-.2*(i+0)-.10*(i>0)*0-(.0 if i else .0)-.03,-1.1,1.1,'xXYzZ',.6)
        s.m.colmesh([[x,.70,-1.1],[x,.70,1.1],[x+d*1.3,0,-1.1],[x+d*1.3,0,1.1]],[0,1,2,1,3,2,0,2,1,1,2,3])
    s.posto('pedana_a',23.2,.70,0,90);s.posto('pedana_b',40.8,.70,0,-90);s.posto('pedana_c',32,.70,0)
    # gradinate
    for sg in(-1,1):
        for i in range(2):z0,z1=sg*(5.5+i*1.1),sg*(5.5+(i+1)*1.1);cassa(s,'legnoS',20,44,0,.42+i*.42,*sorted((z0,z1)),'xXzZ',.6,col=True);barra(s,'legnoC',[20,.42+i*.42,(z0+z1)/2],[44,.42+i*.42,(z0+z1)/2],1.12,.05,.6)
        for i in range(8):s.posto('spalto%s%d'%('a' if sg<0 else 'b',i),21.8+i*2.9,.05 if i%2 else .47,sg*(5.72 if i%2 else 6.76),0 if sg<0 else 180)     # il posto e' dove poggiano i piedi, sotto il sedere: ci si siede sul gradino dietro
    # parete di fondo: stemmi, vetrina dei trofei
    for k in range(3):gonfalone(s,X1-.06,6.6,(k-1)*3.4,-90,k,4.2)
    for sg in(-1,1):s.m.add(_arma(),T(X1-.12,5.6,sg*6.2,-90))
    cassa(s,'legnoS',X1-.75,X1-.05,0,2.1,-7.6,-4.6,uv=.6,col=True);[ogg(s,o,X1-.45,2.1,-7.2+i*.55,-90,q) for i,(o,q) in enumerate((('corona',1.3),('stella',.35),('corona',1.),('cristallo1',.45),('forziere',.55)))]
    for z in(4.9,6.2,7.4):ogg(s,'banco1' if False else 'cassa',X1-.6,0,z,rg.uniform(-8,8),.9,True)
    for z in(-5.9,5.9):ogg(s,'panca',15.2,0,z,90 if z<0 else 90,1,True)
    ogg(s,'libreria',14.45 if False else 14.3,0,-4.6,90,1,True);quadro(s,X0+.05,3.2,4.6,90,1.3,1.6,5,'ritratto_duelli')
    s.posto('duelli_in',15.6,0,0,90);s.posto('maestro_duelli',19.0,0,-3.1,60)
    for i,x in enumerate((19.4,26,32,38,44.8)):corona(s,x,6.2,0,1.35,10,H+3.7,e=30,rt=1.7)
    for i in range(1,n):
        for z in(-1,1):applique(s,X0+i*L,2.9,z*(Z-.34),0,-z,2.4,rt=0)
    for z in(-3.2,3.2):applique(s,X0,2.9,z,1,0,2.6,rt=.8 if z>0 else 0);applique(s,X1,2.6,z*.55,-1,0,2.6)
    return s
def _arma():
    t=Mesh()
    for a in(-38,38):
        for q in load4(OGG+'spada.glb'):t.raw(q[1],*q[2:6],T(0,-.9,.02,0,1.7)@T(0,0,0,0,1,0,a)@T(0,-.1,0))
    t.lathe('oroP',[(0,.05),(.28,.03),(.34,0)],16,T(0,-.1,.10,rx=90));t.colors.update(COL)
    for q in load4(OGG+'spada.glb'):t.colors[q[1]]=q[6]
    return t
@stanza
def comune():
    """sala comune della Casa e dormitorio sul soppalco"""
    s=St('comune',(0,7,24),.8);X,Z0,Z1,Y=9.5,14.5,33.5,7.;H=13.4;SP=10.5;zs=27.4
    parete(s,(-X,Z0),(X,Z0),Y,H,buchi=[B(X,Y,2.6,4.2,prof=1.25)]);parete(s,(-X,Z1),(X,Z1),Y,H,buchi=[B(3.2,11.6,1.5,1.7,.8,prof=.5,vetro='piombo',mont=1),B(9.5,11.6,1.5,1.7,.8,prof=.5,vetro='piombo'),B(15.8,11.6,1.5,1.7,.8,prof=.5,vetro='piombo')])
    parete(s,(X,Z0),(X,Z1),Y,H,buchi=[B(3.0,8.3,2.0,3.9,prof=.7,vetro='piombo',mont=2)]);parete(s,(-X,Z0),(-X,Z1),Y,H,buchi=[])
    # boiserie
    def bois(a,b,h=2.5,salta=()):
        a,b=A(a,float),A(b,float);L=np.linalg.norm(b-a);d=(b-a)/L;n=A([d[1],-d[0]]);n=n if n@(A([0,24.])-a)>0 else -n;P=lambda t,y,o:[a[0]+d[0]*t+n[0]*o,Y+y,a[1]+d[1]*t+n[1]*o];ts=[(0,L)]
        for x0,x1 in salta:ts=[(p,q) for u,v in ts for p,q in((u,min(v,x0)),(max(u,x1),v)) if q-p>.05]
        for u,v in ts:
            faccia(s,'legnoS',[P(u,0,.05),P(v,0,.05),P(v,h,.05),P(u,h,.05)],(n[0],0,n[1]),.6);k=max(1,int(round((v-u)/1.05)))
            for y,w in((0,.24),(h-.42,.12),(h-.05,.14)):barra(s,'legnoC',P(u,y,.08),P(v,y,.08),.10 if y<h-.1 else .22,w)
            for i in range(k+1):t=u+(v-u)*i/k;barra(s,'legnoC',P(t,0,.08),P(t,h,.08),.10,.07) if False else cassa(s,'legnoC',*sorted((P(t-.05*abs(d[0]),0,.05)[0]-(.03*abs(n[0])),P(t+.05*abs(d[0]),0,.05)[0]+.03*abs(n[0]))),Y,Y+h,*sorted((P(t-.05*abs(d[1]),0,.05)[2]-.03*abs(n[1]),P(t+.05*abs(d[1]),0,.05)[2]+.03*abs(n[1]))),uv=.7)
    bois((-X,Z0),(X,Z0),salta=((X-1.45,X+1.45),));bois((-X,Z0),(-X,Z1),salta=((4.6,8.8),));bois((X,Z0),(X,Z1),1.15,salta=())
    # soffitto a cassettoni
    faccia(s,'legnoS',[[-X,H,Z0],[X,H,Z0],[X,H,Z1],[-X,H,Z1]],(0,-1,0),.4);colb(s,-X,X,H,H+.3,Z0,Z1)
    for i in range(7):z=Z0+(i+.0)*(Z1-Z0)/6;z=min(max(z,Z0+.15),Z1-.15);barra(s,'legnoC',[-X,H-.36,z],[X,H-.36,z],.30,.36)
    for i in range(6):x=-X+(i+.5)*2*X/6;barra(s,'legnoC',[x,H-.24,Z0],[x,H-.24,Z1],.20,.24)
    piano(s,'parquet',-X,X,Z0,Z1,Y,.5)
    # soppalco con i letti
    piano(s,'parquet',-X,X,zs,Z1,SP,.5,sp=.28);faccia(s,'legnoS',[[-X,SP-.28,zs],[X,SP-.28,zs],[X,SP-.28,Z1],[-X,SP-.28,Z1]],(0,-1,0),.4);barra(s,'legnoC',[-X,SP-.42,zs],[X,SP-.42,zs],.28,.44)
    for i in range(7):x=-X+.4+i*(2*X-.8)/6;barra(s,'legnoC',[x,SP-.44,zs],[x,SP-.44,Z1],.18,.18)
    balaustra(s,[-X+.1,SP,zs+.05],[6.85,SP,zs+.05],mat='legnoC');scala(s,[8.1,Y,20.2],[8.1,SP,27.4],1.9,mat='legnoC',lato='legnoS',bal=(1,0) if False else (0,1),m_bal='legnoC') if False else scala(s,[8.1,Y,20.4],[8.1,SP,27.4],1.9,mat='legnoC',lato='legnoS',bal=(1,1),m_bal='legnoC')
    for x in(-4.2,3.6):colonna(s,x,zs+.1,Y,SP-Y-.42,.17,'legnoC',fusto='legnoS')
    def letto(x,z,i):
        ogg(s,'letto',x,SP,z,0,(1.05,1,1),False,{'DarkRed':'casaS','Red':'casaC'});s.m.colbox(1.2,.62,2.2,T(x,SP,z))
        for a in(-1,1):
            for b in(-1,1):s.m.cyl('legnoS',.05,2.35,7,T(x+a*.66,SP,z+b*1.12),col=False);s.m.lathe('oroP',[(0,0),(.06,.05),(0,.14)],7,T(x+a*.66,SP+2.35,z+b*1.12))
        for a in(-1,1):barra(s,'legnoS',[x+a*.66,SP+2.25,z-1.12],[x+a*.66,SP+2.25,z+1.12],.06,.08);barra(s,'legnoS',[x-.66,SP+2.25,z+a*1.12],[x+.66,SP+2.25,z+a*1.12],.06,.08)
        faccia(s,'casaS',[[x-.7,SP+2.34,z-1.15],[x+.7,SP+2.34,z-1.15],[x+.7,SP+2.34,z+1.15],[x-.7,SP+2.34,z+1.15]],(0,-1,0),.8);faccia(s,'casaS',[[x-.7,SP+2.36,z-1.15],[x+.7,SP+2.36,z-1.15],[x+.7,SP+2.36,z+1.15],[x-.7,SP+2.36,z+1.15]],(0,1,0),.8)
        for a in(-1,1):
            for z0 in(z+.72,z-1.1):
                for q in range(4):o=.03*(-1)**q;faccia(s,'casaC',[[x+a*.68+o,SP+.25,z0+q*.10],[x+a*.68-o,SP+.25,z0+(q+1)*.10],[x+a*.68-o,SP+2.28,z0+(q+1)*.10],[x+a*.68+o,SP+2.28,z0+q*.10]],(a,0,o*8),.8)
        ogg(s,'forziere',x,SP,z-1.62,180,1.05,True)
        s.m.box('legnoS',.5,.55,.42,T(x+1.05,SP,z+.95),.7,col=True);candela(s,x+1.05,SP+.55,z+.95,.16,.03);s.luce(x+1.05,SP+1.0,z+.80,1.3,CALDO,.05,.5 if i%2==0 else 0);s.posto('letto%d'%i,x,SP+.6,z,180)
    for i,x in enumerate((-7.9,-4.4,-.9,2.6)):letto(x,32.2,i)
    # camino
    zc=Z0+6.7;x=-X;cassa(s,'MI_Brick',x,x+.9,Y,Y+3.0,zc-2.0,zc-1.15,'XzZY',.5,col=True);cassa(s,'MI_Brick',x,x+.9,Y,Y+3.0,zc+1.15,zc+2.0,'XzZY',.5,col=True);cassa(s,'MI_Brick',x,x+.9,Y+1.75,Y+3.0,zc-1.15,zc+1.15,'Xy',.5,col=True);faccia(s,'MI_Brick',[[x+.02,Y,zc-1.15],[x+.02,Y,zc+1.15],[x+.02,Y+1.75,zc+1.15],[x+.02,Y+1.75,zc-1.15]],(1,0,0),.5);barra(s,'legnoS',[x+.5,Y+2.95,zc-2.3],[x+.5,Y+2.95,zc+2.3],1.2,.18);faccia(s,PC,[[x+.75,Y+3.13,zc-1.5],[x+.75,Y+3.13,zc+1.5],[x+.15,H,zc+.9],[x+.15,H,zc-.9]],(1,.12,0))
    for sg in(-1,1):faccia(s,PC,[[x,Y+3.13,zc+sg*1.5],[x+.75,Y+3.13,zc+sg*1.5],[x+.15,H,zc+sg*.9],[x,H,zc+sg*.9]],(0,.1,sg))
    cassa(s,'pietraC',x,x+1.7,Y,Y+.10,zc-2.1,zc+2.1,'XYzZ',.5,col=True);[s.m.cyl('legnoS',.09,1.3,7,T(x+.32+q*.22,Y+.16+(q%2)*.12,zc-.65+q*.04,rx=90)) for q in range(3)];s.fuochi.append([x+.5,Y+.25,zc,1.25]);s.luce(x+.75,Y+.7,zc,26,FUOCO,.35,2.6);quadro(s,x+.55,Y+4.4,zc,90,1.4,1.8,6,'ritratto_comune');[candela(s,x+.5,Y+3.13,zc+q,.2) for q in(-1.9,-1.6,1.7,2.0)];ogg(s,'teschio',x+.5,Y+3.13,zc-1.2,90,1.2);s.luce(x+.7,Y+3.6,zc+1.8,1.0);s.luce(x+.7,Y+3.6,zc-1.7,1.0)
    # poltrone attorno al fuoco
    def poltrona(px,pz,ry,w=.95):ogg(s,'divano_v' if w>1.5 else 'poltrona_v',px,Y,pz,ry,1);s.m.colbox(w+.1,.95,.85,T(px,Y,pz,ry))
    tappeto(s,-5.6,Y,zc,0,4.4,5.6,'tappetoC');s.m.colors['tappetoC']=[.5,.5,.5,1];poltrona(-3.7,zc,-90,1.9);poltrona(-6.2,zc-2.5,25);poltrona(-6.2,zc+2.5,155);tavolo(s,-5.5,Y,zc,0,.8,1.3,.44);pila(s,-5.6,Y+.44,zc+.3,3);candela(s,-5.4,Y+.44,zc-.3,.14,.035);s.luce(-5.4,Y+.85,zc-.3,.8);s.posto('poltrona0',-3.95,Y,zc-.45,-90);s.posto('poltrona1',-6.05,Y,zc-2.3,25);s.posto('poltrona2',-6.05,Y,zc+2.3,155);s.posto('focolare',-7.0,Y,zc,-90)
    # studio sotto il soppalco
    for px in(-6.6,-1.2):
        tavolo(s,px,Y,30.4,90,1.1,2.6);lume(s,px+.7,Y+.8,30.4,e=2.2,rt=.8);libroap(s,px-.3,Y+.81,30.2,10,1.1);pila(s,px-.9,Y+.8,30.6,4)
        for sg in(-1,1):ogg(s,'panca2',px,Y,30.4+sg*1.0,0,1,True)
        s.posto('studio%d'%int(px<-3),px+.4,Y,29.4,0)
    for px in(-7.6,-4.0,-.4,3.2):scaffale(s,px,Y,Z1-.42,180,3.3,2.85)
    tavolo(s,4.6,Y,17.4,0,1.2,1.2,.76);ogg(s,'sgabello',3.5,Y,17.4,0,1);ogg(s,'sgabello',5.7,Y,17.4,0,1);ogg(s,'libro_ap',4.5,Y+.77,17.3,30,1.1);candela(s,4.9,Y+.76,17.7,.18,.03);s.luce(4.9,Y+1.25,17.6,1.2);s.posto('gioco',5.7,Y,17.4,-90)
    for k,(px,pz,r) in enumerate(((-6.4,14.6,0),(6.4,14.6,0))):gonfalone(s,px,12.6,pz,r,3+k,3.0) if False else None
    tappeto(s,4.6,Y,17.4,0,4.0,4.0,'tappetoC')
    tavolo(s,1.6,Y,23.6,0,1.3,3.8);s.posto('compiti0',.55,Y,23.0,90);s.posto('compiti1',2.65,Y,24.3,-90)
    for sg in(-1,1):ogg(s,'panca',1.6+sg*1.15,Y,23.6,90,1.15,True)
    candela(s,1.6,Y+.80,23.6,.24,.035);candela(s,1.75,Y+.80,23.75,.15,.03);s.luce(1.6,Y+1.35,23.6,2.2,CALDO,.05,.9);libroap(s,1.25,Y+.81,22.8,80,1.15);libroap(s,2.0,Y+.81,24.5,-95,1.1);pila(s,1.75,Y+.80,22.3,5);pila(s,1.35,Y+.80,25.0,3);ogg(s,'pergamena',1.5,Y+.80,24.2,30,1.1)
    # bacheca degli avvisi, accanto alla porta
    bx,by,bz=-4.9,Y+1.05,Z0+.13;cassa(s,'legnoS',bx-1.25,bx+1.25,by,by+1.5,bz,bz+.05,'XYZxy',.7);[barra(s,'legnoC',[bx-1.3,by+q*1.5,bz+.05],[bx+1.3,by+q*1.5,bz+.05],.10,.11) for q in(0,1)];[cassa(s,'legnoC',bx+q*1.27-.06,bx+q*1.27+.06,by-.05,by+1.58,bz,bz+.10,'XYZxy',.7) for q in(-1,1)]
    for q,(u,v,w,h,g) in enumerate(((-.95,.85,.34,.46,-4),(-.50,.80,.42,.56,3),(.05,.92,.36,.40,-2),(.52,.74,.40,.60,5),(.98,.88,.30,.42,-6),(-.85,.22,.44,.38,4),(-.22,.18,.40,.48,-3),(.40,.16,.34,.42,2),(.90,.20,.40,.50,-5))):
        c_,s_=math.cos(math.radians(g)),math.sin(math.radians(g));pp=[[bx+u+x_*c_-y_*s_,by+v+x_*s_+y_*c_,bz+.062+q*.0012] for x_,y_ in((-w/2,0),(w/2,0),(w/2,h),(-w/2,h))];faccia(s,['carta','cera','carta'][q%3],pp,(0,0,1),1.);s.m.lathe('oroP',[(0,.0),(.018,.01),(0,.03)],6,T(bx+u,by+v+h*.93,bz+.065,rx=90))
    s.posto('bacheca',bx,Y,Z0+1.3,180);candela(s,bx+1.45,Y+2.62,Z0+.16,.18)
    # bauli di chi e' appena arrivato, sotto la finestra
    ogg(s,'forziere',8.5,Y,15.6,-90,1.25,True);ogg(s,'cassa',8.6,Y,17.1,12,.9,True);ogg(s,'forziere',8.55,Y+.72,17.05,-80,.9);ogg(s,'barile',-8.7,Y,15.4,0,.9,True);ogg(s,'scopa',-8.05,Y+1.60,14.90,8,1.1,rx=78);ogg(s,'scopa',-7.6,Y+1.61,14.87,-6,1.1,rx=80)
    s.posto('gonf0',-6.2,12.4,14.62,0);s.posto('gonf1',6.2,12.4,14.62,0);s.posto('gonf2',-9.42,12.4,29.6,90)
    corona(s,-3.2,10.9,zc,1.5,12,H-.3,e=30,rt=1.8);corona(s,4.8,10.9,18.6,1.1,8,H-.3,e=18,rt=1.4)
    for px in(-7,0,5):lanterna(s,px,SP-1.0,30.4,SP-.3,3.0,rt=.9 if px==0 else 0,s=1.4)
    for px in(-6.2,-2.6,.9):lanterna(s,px,12.2,30.6,H-.1,2.4,rt=.8 if px==-2.6 else 0,s=1.3)
    for px in(-3.2,3.2):applique(s,px,Y+3.2,Z0,0,1,2.0)
    s.posto('comune_in',0,Y,16.0,0)
    return s
@stanza
def studio():
    """lo studio della Preside"""
    s=St('studio',(20,14,0),.7);X0,X1,Z,Y=14.,26.,6.,14.;H=19.2;c=2.4
    P=[(X0,-Z+c),(X0+c,-Z),(X1-c,-Z),(X1,-Z+c),(X1,Z-c),(X1-c,Z),(X0+c,Z),(X0,Z-c)]
    for i in range(8):
        a,b=P[i],P[(i+1)%8];L=math.dist(a,b);bu=[]
        if i==7:bu=[B(L/2,Y,2.6,4.2,prof=1.0)]
        if i==3:bu=[B(L/2,15.0,3.6,4.0,.8,prof=.9,vetro='vetrata',mont=2)]
        if i in(0,2,4,6):bu=[B(L/2,15.6,1.3,2.7,prof=.5,vetro='piombo')]
        parete(s,a,b,Y,H,buchi=bu);m=A([(a[0]+b[0])/2-20,(a[1]+b[1])/2]);barra(s,'pietraC',[a[0]*.99+.2,H-.3,a[1]*.985],[b[0]*.99+.2,H-.3,b[1]*.985],.34,.34,.5)
        q0,q1=[20+(a[0]-20)*.52,a[1]*.52],[20+(b[0]-20)*.52,b[1]*.52];faccia(s,'legnoS',[[a[0],H,a[1]],[b[0],H,b[1]],[q1[0],H+2.4,q1[1]],[q0[0],H+2.4,q0[1]]],(-m[0],-4,-m[1]),.5);barra(s,'oroP',[a[0]*.995+.1,H,a[1]*.99],[q0[0],H+2.35,q0[1]],.18,.2);barra(s,'oroP',[q0[0],H+2.3,q0[1]],[q1[0],H+2.3,q1[1]],.22,.18)
    Q=[[20+(p[0]-20)*.52,H+2.6,p[1]*.52] for p in P];s.m.raw('soffitto',[[20,H+2.6,0]]+Q,[[0,-1,0]]*9,[[.5,.5]]*9,sum([[0,1+i,1+(i+1)%8] for i in range(8)],[]))
    piano(s,'parquet',X0,X1,-Z,Z,Y,.5);tappeto(s,19.4,Y,0,90,4.2,6.6,'tappetoP');s.m.colors['tappetoP']=[.10,.13,.36,1]
    for x in(17.6,19.9,22.2):
        for z,ry in((-Z+.44,0),(Z-.44,180)):scaffale(s,x,Y,z,ry,2.2,3.6)
    cassa(s,'legnoC',21.6,25.8,Y,Y+.24,-2.9,2.9,'xYzZ',.6,col=True);tavolo(s,22.9,Y+.24,0,0,1.15,2.9,.82);ogg(s,'sedia',24.3,Y+.24,0,-90,1.25,True,{'Main':'velluto'});libroap(s,22.8,Y+1.07,.1,-90,1.3);pila(s,22.8,Y+1.06,1.05,5);lume(s,22.7,Y+1.06,-1.05,e=2.4,rt=1.0);ogg(s,'pergamena',23.1,Y+1.06,.6,30,1.2);s.posto('eudora_studio',24.0,Y+.24,1.75,-90);s.posto('scrivania',22.8,Y+1.07,.1,-90)
    # sfera armillare
    x,z=17.0,3.4;s.m.lathe('legnoS',[(.40,0),(.34,.08),(.07,.18),(.06,.75),(.14,.85)],12,T(x,Y,z));s.m.colcyl(.42,1.9,T(x,Y,z),8)
    for r,a,b in((.62,0,0),(.56,60,20),(.50,-50,60),(.44,90,0)):s.m.tube('oroP',[(T(x,Y+1.5,z,b,1,a)@A([r*math.cos(t),0,r*math.sin(t),1]))[:3] for t in np.linspace(0,2*math.pi,33)],.018,5)
    s.m.lathe('gemma',[(.13*math.cos(a),.13*math.sin(a)) for a in np.linspace(-1.57,1.57,9)],14,T(x,Y+1.5,z));s.luce(x,Y+1.5,z,1.6,LUNA,.14,.7,False)
    # trespolo, clessidra, ritratto coperto
    x,z=17.0,-3.5;s.m.lathe('legnoS',[(.36,0),(.30,.07),(.10,.14)],10,T(x,Y,z))
    for sg in(-1,0,1):s.m.tube('oroP',[[x+.28*math.cos(sg*2.09),Y+.1,z+.28*math.sin(sg*2.09)],[x+.28*math.cos(sg*2.09),Y+1.25,z+.28*math.sin(sg*2.09)]],.022,5)
    s.m.lathe('vetroC',[(.02,.68),(.22,.90),(.20,1.16),(0,1.20)],14,T(x,Y,z));s.m.lathe('vetroC',[(0,.16),(.20,.20),(.22,.46),(.02,.68)],14,T(x,Y,z));s.m.colors['vetroC']=[.75,.9,.95,1];s.m.lathe('sabbia',[(0,.17),(.18,.20),(.16,.34),(0,.42)],12,T(x,Y,z));s.m.colors['sabbia']=[1.,.78,.35,1];s.m.lathe('legnoS',[(0,1.22),(.34,1.24),(.34,1.31),(0,1.32)],10,T(x,Y,z));s.m.colcyl(.36,1.3,T(x,Y,z),8)
    corona(s,20,17.9,0,1.25,10,H+2.5,e=24,rt=1.7,piani=2);[applique(s,14.0 if False else 14.02,Y+2.6,q,1,0,2.0) for q in(-2.6,2.6)];s.posto('studio_in',15.4,Y,0,90);quadro(s,X1-.9,Y+4.25,4.85,-135,.9,1.1,4,'ritratto_studio')
    return s
@stanza
def cripta():
    """sotto la scala che non porta da nessuna parte"""
    s=St('cripta',(0,-60,-40),1.3);Y=-60.;MU=PC
    def cam(z0,z1,x,h,c):s.c=A([0,Y,c]);return None
    por=dict(w=2.6,h=3.6,k=.75)
    # 1. galleria dei nomi
    z0,z1,X,H=-20.,-58.,3.2,Y+4.6;s.c=A([0,Y,-39])
    for x in(-X,X):
        P=s.m.p.get('nomi',[]);k=len(P);parete(s,(x,z0),(x,z1),Y,H,'nomi',zocc=False,uv=.14);barra(s,'pietraC',[x*.985,Y,z0],[x*.985,Y,z1],.3,.42,.5);barra(s,'pietraC',[x*.985,H-.25,z0],[x*.985,H-.25,z1],.3,.3,.5)
        for q in range(k,len(s.m.p['nomi'])):
            p=s.m.p['nomi'][q];s.m.p['nomi'][q]=(p[0],p[1],A([[(v[2]*(-1 if x<0 else 1))/9.2,(H-v[1])/4.6] for v in p[0]]),p[3])
    parete(s,(-X,z0),(X,z0),Y,H,buchi=[B(X,Y,prof=1.6,fondo='buio',**por)],zocc=False);parete(s,(-X,z1),(X,z1),Y,H,buchi=[B(X,Y,prof=1.0,**por)],zocc=False);botte(s,z1,z0,-X,X,H,2.0,'z',PC,'pietraC',5.4,(1,1),rn=.14);piano(s,'lastrico',-X,X,z1,z0,Y,.45)
    for i in range(6):z=z0-3.5-i*6.2;[s.m.cyl('pietraC',.24,4.6,8,T(x*.96,Y,z),.5) for x in(-X,X)]
    for i,z in enumerate((-24,-36.5,-49,-56)):s.luce(0,Y+3.6,z,.55 if i else 2.4,LUNA,.3,.4,False)
    s.posto('cripta_in',0,Y,-22.2,180);s.posto('nomi_a',0,Y,-40)
    # 2. sala delle statue
    z0,z1,X,H=-59.,-77.,9.,Y+4.6;s.c=A([0,Y,-68])
    parete(s,(-X,z0),(X,z0),Y,H,buchi=[B(X,Y,prof=.02,**por)],zocc=False);parete(s,(-X,z1),(X,z1),Y,H,buchi=[B(X,Y,prof=2.0,**por)],zocc=False)
    for x in(-X,X):parete(s,(x,z0),(x,z1),Y,H,buchi=[B(t,Y+.3,2.0,3.4,prof=.9,fondo='pietraC') for t in(3,9,15)])
    for i in range(3):
        for j in range(3):volta(s,-X+i*6,-X+i*6+6,z1+j*6,z1+j*6+6,H,2.7,PC,lun=('x' if i==0 else '')+('X' if i==2 else '')+('z' if j==0 else '')+('Z' if j==2 else ''))
    for i in(1,2):
        for j in(1,2):colonna(s,-X+i*6,z1+j*6,Y,4.7,.40)
    piano(s,'lastrico',-X,X,z1,z0,Y,.45)
    for x in(-9.3,9.3):
        for z in(-62,-68,-74):armatura(s,x,Y+.3,z,90 if x<0 else -90,1.15)
    for x in(-6,6):s.m.lathe('pietraC',[(1.1,0),(1.1,.10),(.95,.12)],20,T(x,Y,-72.5),.5);s.m.lathe('oroP',[(.86,.125),(.95,.125)],24,T(x,Y,-72.5));s.posto('piastra%d'%int(x>0),x,Y+.12,-72.5)
    s.luce(0,Y+4.6,-68,7,LUNA,.4,1.4,False);[s.luce(x,Y+1.0,-72.5,.8,ORO,.3) for x in(-6,6)];s.posto('statue',0,Y,-68);s.posto('lastra_a',0,Y,-78)
    # 3. il salto: il ponte che c'e' solo se lo guardi
    z0,z1,X,H=-79.,-115.,8.,Y+11.;s.c=A([0,Y,-97]);F=Y-22.
    parete(s,(-X,z0),(X,z0),Y,H,buchi=[B(X,Y,prof=.02,**por)],zocc=False);parete(s,(-X,z1),(X,z1),Y,H,buchi=[B(X,Y,prof=2.0,**por)],zocc=False)
    for x in(-X,X):parete(s,(x,z0),(x,z1),Y-22,H,buchi=[B(t,Y+4.6,1.8,4.2,prof=.6,fondo='nebula') for t in(6,18,30)],zocc=False);[s.m.cyl('pietraC',.34,33,8,T(x*.97,Y-22,z),.5) for z in(-85,-91,-97,-103,-109)]
    piano(s,'lastrico',-X,X,-86,z0,Y,.45,sp=1.);piano(s,'lastrico',-X,X,z1,-108,Y,.45,sp=1.);faccia(s,PC,[[-X,F,-86],[X,F,-86],[X,Y,-86],[-X,Y,-86]],(0,0,-1));faccia(s,PC,[[-X,F,-108],[X,F,-108],[X,Y,-108],[-X,Y,-108]],(0,0,1))
    for z in(-85.8,-108.2):barra(s,'pietraC',[-X,Y-.3,z],[X,Y-.3,z],.5,.34,.5)
    botte(s,z1,z0,-X,X,H,4.0,'z',PC,'pietraC',6,(1,1),rn=.2);s.m.raw('muto',[[-X,F+2,-108],[X,F+2,-108],[X,F+2,-86],[-X,F+2,-86]],[[0,1,0]]*4,[[0,0],[1,0],[1,1],[0,1]],[0,2,1,0,3,2]);s.luce(0,Y-14,-97,40,LUNA,1.,0);s.luce(0,Y+5,-83,6,LUNA,.3,1.2,False);s.luce(0,Y+5,-111,6,ORO,.3,1.2,False);s.posto('salto_a',0,Y,-82);s.posto('salto_b',0,Y,-111.5);s.posto('salto_bordo',0,Y,-86);s.posto('lastra_b',0,Y,-116)
    # 4. sala dei bracieri
    z0,z1,X,H=-117.,-135.,9.,Y+4.6;s.c=A([0,Y,-126])
    parete(s,(-X,z0),(X,z0),Y,H,buchi=[B(X,Y,prof=.02,**por)],zocc=False);parete(s,(-X,z1),(X,z1),Y,H,buchi=[B(X,Y,prof=2.0,**por)],zocc=False)
    for x in(-X,X):parete(s,(x,z0),(x,z1),Y,H,buchi=[B(t,Y+.9,1.6,2.8,prof=.6,fondo='pietraC') for t in(3,15)])
    for i in range(3):
        for j in range(3):volta(s,-X+i*6,-X+i*6+6,z1+j*6,z1+j*6+6,H,2.9,PC,lun=('x' if i==0 else '')+('X' if i==2 else '')+('z' if j==0 else '')+('Z' if j==2 else ''))
    for i in(1,2):
        for j in(1,2):colonna(s,-X+i*6,z1+j*6,Y,4.7,.40)
    piano(s,'maiolica',-X,X,z1,z0,Y,.25);[gonfalone(s,x,Y+4.2,z,r,k,3.0) for k,(x,z,r) in enumerate(((-8.93,-126,90),(0,-117.06,180),(8.93,-126,-90))) if k!=1]
    for k,(x,z) in enumerate(((-6,-126),(0,-130.5),(6,-126),(0,-121.5))):s.posto('bracq%d'%k,x,Y,z)
    s.luce(0,Y+4.8,-126,6,LUNA,.4,1.2,False);s.posto('bracieri',0,Y,-126);s.posto('lastra_c',0,Y,-136)
    # 5. vestibolo dell'Ultima Porta
    z0,z1,X,H=-137.,-159.,8.,Y+10.;s.c=A([0,Y,-148])
    parete(s,(-X,z0),(X,z0),Y,H,buchi=[B(X,Y,prof=.02,**por)],zocc=False);parete(s,(-X,z1),(X,z1),Y,H,buchi=[B(X,Y,6.0,9.2,prof=2.2,fondo='buio',cor=.34)],zocc=False)
    for x in(-X,X):parete(s,(x,z0),(x,z1),Y,H,buchi=[B(t,Y+2.4,1.7,5.4,prof=.7,fondo='nebula') for t in(5.5,11,16.5)])
    botte(s,z1,z0,-X,X,H,4.2,'z',PC,'pietraC',5.5,(1,1),rn=.22);piano(s,'lastrico',-X,X,z1,z0,Y,.45)
    for x in(-5,5):
        for z in(-142.5,-148,-153.5):colonna(s,x,z,Y,10.0,.5)
    for i in range(3):cassa(s,'pietraC',-4.4+i*.4,4.4-i*.4,Y+i*.18,Y+(i+1)*.18,z1,z1+3.4-i*.6,'xXYZ',.5,col=True)
    s.luce(0,Y+5.5,-156,14,LUNA,.5,2.0,False);s.luce(0,Y+6,-143,6,LUNA,.4,1.2,False);s.posto('vestibolo',0,Y,-146);s.posto('ultima_porta',0,Y+.54,-159.6)
    return s
# ==================== luce precalcolata ====================
VETRI={'vetrata','piombo','rosone'}
SPECIALI=VETRI|{'soffitto','fiamma','muto','nebula','buio','vetroC'}
def albedo(k,c):
    k=k.split('~')[0];d={'strati':(.20,.15,.11),'arrediA':(.17,.12,.08),'arrediB':(.17,.13,.09),'pietraCastello':(.34,.32,.30),'pietraC':(.42,.40,.38),'lastrico':(.26,.25,.23),'MI_UnevenBrick':(.27,.25,.22),'MI_Brick':(.33,.30,.27),'legnoC':(.24,.15,.09),'legnoS':(.13,.075,.045),'parquet':(.24,.13,.07),'maiolica':(.30,.27,.21),'calce':(.6,.56,.5),'libri':(.13,.08,.06),'nomi':(.18,.18,.2),'gonfaloni':(.22,.18,.2),'quadri':(.15,.12,.09),'lavagna':(.03,.05,.04),'ferro':(.05,.05,.055)}
    if k in d:return d[k]
    if k.startswith('tappeto'):return tuple(min(.8,v*.75) for v in c[:3])
    return tuple(min(.8,max(.02,v)) for v in c[:3])
def tassella(P,N,U,I,passo):
    """divide i triangoli troppo grandi, spezzando i lati lunghi nel punto medio (i lati in comune si spezzano allo stesso modo); le strisce sottili si dividono meno"""
    l3=np.stack([np.linalg.norm(P[I[:,a]]-P[I[:,b]],axis=1) for a,b in((0,1),(1,2),(2,0))],1).max(1);al=np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1)/np.maximum(l3,1e-9);W=passo*np.clip(.45/np.maximum(al,1e-6),1,3.2)
    for _ in range(9):
        E=np.stack([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]],1);l=np.linalg.norm(P[E[...,0]]-P[E[...,1]],axis=2);e=np.sort(E.reshape(-1,2),axis=1);key=e[:,0].astype(np.int64)*len(P)+e[:,1];uk,inv=np.unique(key,return_inverse=True);inv=inv.ravel();so=np.full(len(uk),1e9);np.minimum.at(so,inv,np.repeat(W,3));lg=l.ravel()>so[inv]
        if not lg.any():break
        uk,inv=np.unique(key[lg],return_inverse=True);a,b=(uk//len(P)).astype(int),(uk%len(P)).astype(int);n0=len(P);P=np.concatenate([P,(P[a]+P[b])/2]);q=N[a]+N[b];q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-9);N=np.concatenate([N,q]);U=np.concatenate([U,(U[a]+U[b])/2]);mid=np.full(len(key),-1,np.int64);mid[lg]=n0+inv.ravel();mid=mid.reshape(-1,3);O=[];Q=[]
        c=(mid>=0).sum(1);O.append(I[c==0]);Q.append(W[c==0])
        for r in range(3):
            J=np.roll(I,-r,1);M=np.roll(mid,-r,1);s=(c==1)&(M[:,0]>=0)
            if s.any():O+=[np.stack([J[s,0],M[s,0],J[s,2]],1),np.stack([M[s,0],J[s,1],J[s,2]],1)];Q+=[W[s]]*2
            s=(c==2)&(M[:,2]<0)
            if s.any():O+=[np.stack([M[s,0],J[s,1],M[s,1]],1),np.stack([J[s,0],M[s,0],M[s,1]],1),np.stack([J[s,0],M[s,1],J[s,2]],1)];Q+=[W[s]]*3
        s=c==3
        if s.any():O+=[np.stack([I[s,0],mid[s,0],mid[s,2]],1),np.stack([mid[s,0],I[s,1],mid[s,1]],1),np.stack([mid[s,2],mid[s,1],I[s,2]],1),mid[s]];Q+=[W[s]]*4
        I=np.concatenate(O);W=np.concatenate(Q)
    return P,N,U,I
def prepara(st):
    """un blocco per materiale, gia' tassellato"""
    out={}
    for k,l in st.m.p.items():
        o=0;PP=[];NN=[];UU=[];II=[]
        for P,N,U,I in l:PP.append(P);NN.append(N);UU.append(U);II.append(I.reshape(-1,3).astype(np.int64)+o);o+=len(P)
        P,N,U,I=np.concatenate(PP),np.concatenate(NN),np.concatenate(UU),np.concatenate(II)
        ar=np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1);I=I[ar>1e-9]
        if k not in SPECIALI:P,N,U,I=tassella(P,N,U,I,st.passo)
        out[k]=(P,N,U,I)
    return out
def cuoci(st,bl,spp,attorno=None):
    import bpy
    t0=time.time();bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.device='CPU';sc.cycles.samples=spp;sc.cycles.max_bounces=4;sc.cycles.diffuse_bounces=4;sc.cycles.glossy_bounces=0;sc.cycles.caustics_reflective=False;sc.cycles.caustics_refractive=False;sc.cycles.use_denoising=False;sc.cycles.sample_clamp_indirect=4.;sc.world=bpy.data.worlds.new('w');sc.world.color=(0,0,0)
    B_=lambda P:np.stack([P[:,0],-P[:,2],P[:,1]],1)
    def maglia(nome,P,I,mat=None):
        m=bpy.data.meshes.new(nome);m.vertices.add(len(P));m.vertices.foreach_set('co',B_(P).astype(np.float32).ravel());m.loops.add(I.size);m.loops.foreach_set('vertex_index',I.ravel().astype(np.int32));m.polygons.add(len(I));m.polygons.foreach_set('loop_start',np.arange(0,I.size,3,dtype=np.int32));m.update();m.validate();o=bpy.data.objects.new(nome,m);sc.collection.objects.link(o)
        if mat:m.materials.append(mat)
        return o
    vetri=[]
    for k,(P,N,U,I) in list(bl.items())+(list(attorno[1].items()) if attorno else []):
        if k in('fiamma','buio','vetroC') or k.startswith('lampada'):continue
        mt=bpy.data.materials.new(k);mt.use_nodes=True;nt=mt.node_tree;nt.nodes.clear();ou=nt.nodes.new('ShaderNodeOutputMaterial')
        if k in VETRI or k in('soffitto','nebula','muto'):
            e=nt.nodes.new('ShaderNodeEmission');nt.links.new(e.outputs[0],ou.inputs[0]);e.inputs[0].default_value=(1,1,1,1) if k in VETRI else (.35,.5,1,1);e.inputs[1].default_value=0;vetri.append((k,e))
        else:
            b=nt.nodes.new('ShaderNodeBsdfDiffuse');b.inputs[0].default_value=(*albedo(k,st.m.colors.get(k,[.5,.5,.5,1])),1);nt.links.new(b.outputs[0],ou.inputs[0])
        maglia('g_'+k,P,I,mt)
    # copia rientrata di mezzo dito: evita i vertici sepolti negli angoli
    chi=[k for k in bl if k not in SPECIALI];off={};PP=[];II=[];o=0
    for k in chi:
        P,N,U,I=bl[k];c=np.zeros_like(P);w=np.zeros(len(P));ce=P[I].mean(1)
        for q in range(3):np.add.at(c,I[:,q],ce);np.add.at(w,I[:,q],1)
        d=c/np.maximum(w,1)[:,None]-P;l=np.linalg.norm(d,axis=1,keepdims=True);d=d/np.maximum(l,1e-9)*np.minimum(l*.25,.07);d[w==0]=0;PP.append(P+d+N*.014);II.append(I+o);off[k]=(o,len(P));o+=len(P)
    PP=np.concatenate(PP);II=np.concatenate(II);sonda=maglia('sonda',PP,II);sonda.data.materials.append(bpy.data.materials.new('s'));sonda.data.materials[0].use_nodes=True
    for a in('visible_camera','visible_diffuse','visible_glossy','visible_transmission','visible_shadow'):setattr(sonda,a,False)
    NN=np.concatenate([bl[k][1] for k in chi]);sonda.data.normals_split_custom_set_from_vertices(B_(NN).astype(np.float32).tolist())
    lam=[]
    for x,y,z,e,c,r in st.lum+(attorno[0].lum if attorno else []):l=bpy.data.lights.new('l','POINT');l.energy=e*35;l.color=c;l.shadow_soft_size=r;ob=bpy.data.objects.new('l',l);ob.location=(x,-z,y);sc.collection.objects.link(ob);lam.append(ob)
    bk=sc.render.bake;bk.use_pass_direct=True;bk.use_pass_indirect=True;bk.use_pass_color=False;bk.target='VERTEX_COLORS';bpy.context.view_layer.objects.active=sonda;sonda.select_set(True);R_=[]
    for giro in(0,1):
        for k,e in vetri:e.inputs[1].default_value=({'soffitto':.16,'nebula':.5,'muto':.10}.get(k,0) if giro==0 else (1.6 if k in VETRI else 0))
        for ob in lam:ob.hide_render=giro==1
        if giro==1 and not any(k in VETRI for k,_ in vetri):R_.append(np.zeros((len(PP),3)));continue
        a=sonda.data.color_attributes.new('g%d'%giro,'FLOAT_COLOR','POINT');sonda.data.color_attributes.active_color=a;bpy.ops.object.bake(type='DIFFUSE');a=sonda.data.color_attributes['g%d'%giro];v=np.zeros(len(PP)*4,np.float32);a.data.foreach_get('color',v);R_.append(v.reshape(-1,4)[:,:3].astype(np.float64))
    # unisce i vertici coincidenti e ammorbidisce il rumore lungo la superficie
    PO=np.concatenate([bl[k][0] for k in chi]);q=np.concatenate([np.round(PO*250),np.round(NN*3)],1).astype(np.int64);_,g=np.unique(q,axis=0,return_inverse=True);g=g.ravel();ng=g.max()+1;cn=np.bincount(g,minlength=ng);ed=np.concatenate([II[:,[0,1]],II[:,[1,2]],II[:,[2,0]]]);ed=ed[(NN[ed[:,0]]*NN[ed[:,1]]).sum(1)>.85];ea,eb=g[ed[:,0]],g[ed[:,1]];m=ea!=eb;ea,eb=ea[m],eb[m];out=[]
    for r in R_:
        h=np.stack([np.bincount(g,r[:,c],ng)/cn for c in range(3)],1)
        for _ in range(3):
            s=np.zeros_like(h);w=np.bincount(ea,minlength=ng)+np.bincount(eb,minlength=ng)
            for c in range(3):s[:,c]=np.bincount(ea,h[eb,c],ng)+np.bincount(eb,h[ea,c],ng)
            h=np.where(w[:,None]>0,h*.5+s/np.maximum(w,1)[:,None]*.5,h)
        out.append(h[g])
    mx=out[0].max(1,keepdims=True);out[0]=out[0]*np.where(mx>.9,(.9+1.1*(1-np.exp(-(mx-.9)/1.1)))/np.maximum(mx,1e-6),1.)      # vicino alle fiamme non deve bruciarsi tutto
    L=np.concatenate([out[0],out[1].mean(1,keepdims=True)],1);print(st.n,'luce in',round(time.time()-t0),'s; vertici',len(L),'media',out[0].mean().round(3),'p95',np.percentile(out[0],95).round(2),'finestre',out[1].mean().round(3),flush=True)
    return {k:L[a:a+n] for k,(a,n) in off.items()}
def scrivi(st,bl,luce):
    bin_=bytearray();acc=[];bv=[];mats=[];pr=[]
    def put(a,t,ct,mm=False,norm=False,target=34962):
        while len(bin_)%4:bin_.append(0)
        b=a.tobytes();bv.append({'buffer':0,'byteOffset':len(bin_),'byteLength':len(b),'target':target});bin_.extend(b);d={'bufferView':len(bv)-1,'componentType':ct,'count':a.size if t=='SCALAR' else len(a),'type':t}
        if mm:d['min']=[float(x) for x in a.min(0)];d['max']=[float(x) for x in a.max(0)]
        if norm:d['normalized']=True
        acc.append(d);return len(acc)-1
    for k,(P,N,U,I) in bl.items():
        c=st.m.colors.get(k,[1,1,1,1]);mats.append({'name':k,'pbrMetallicRoughness':{'baseColorFactor':[float(x) for x in c],'roughnessFactor':.8,'metallicFactor':0}});at={'POSITION':put(P.astype(np.float32),'VEC3',5126,True),'NORMAL':put(N.astype(np.float32),'VEC3',5126),'TEXCOORD_0':put(U[:,:2].astype(np.float32),'VEC2',5126)}
        if U.shape[1]>2:at['TEXCOORD_1']=put(U[:,2:].astype(np.float32),'VEC2',5126)
        if k in luce:at['COLOR_0']=put((np.sqrt(np.clip(luce[k]/4,0,1))*65535).round().astype(np.uint16),'VEC4',5123,norm=True)
        pr.append({'attributes':at,'indices':put(I.astype(np.uint32).ravel(),'SCALAR',5125,target=34963),'material':len(mats)-1})
    nodes=[{'name':st.n,'mesh':0}];ms=[{'name':st.n,'primitives':pr}]
    if st.m.col:
        o=0;I=[];P=[]
        for p,i in st.m.col:I+=[i+o,i.reshape(-1,3)[:,::-1].ravel()+o];P.append(p);o+=len(p)      # le collisioni valgono da tutti e due i lati
        ms.append({'name':st.n+'_c','primitives':[{'attributes':{'POSITION':put(np.concatenate(P).astype(np.float32),'VEC3',5126,True)},'indices':put(np.concatenate(I).astype(np.uint32),'SCALAR',5125,target=34963)}]});nodes.append({'name':st.n+'-colonly','mesh':1})
    while len(bin_)%4:bin_.append(0)
    j={'asset':{'version':'2.0','generator':'marea-arcana scuola'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':ms,'materials':mats,'accessors':acc,'bufferViews':bv,'buffers':[{'byteLength':len(bin_)}]};js=json.dumps(j,separators=(',',':')).encode();js+=b' '*(-len(js)%4);os.makedirs(OUT,exist_ok=True)
    with open(OUT+st.n+'.glb','wb') as f:f.write(struct.pack('<III',0x46546C67,2,28+len(js)+len(bin_))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bin_),0x004E4942)+bytes(bin_))
    print(st.n,'triangoli',sum(len(b[3]) for b in bl.values()),'materiali',len(mats),'MB',round(len(bin_)/1e6,2),flush=True)
def ricolla(st):
    """rifa' solo le collisioni di un modello gia' cotto (solocol=1)"""
    f=OUT+st.n+'.glb';b=open(f,'rb').read();l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);bi=bytearray(b[28+l:]);p=j['meshes'][1]['primitives'][0];a0=p['attributes']['POSITION'];v0=j['accessors'][a0]['bufferView'];del bi[j['bufferViews'][v0]['byteOffset']:];del j['accessors'][a0:];del j['bufferViews'][v0:]
    o=0;I=[];P=[]
    for q,i in st.m.col:I+=[i+o,i.reshape(-1,3)[:,::-1].ravel()+o];P.append(q);o+=len(q)
    P=np.concatenate(P).astype(np.float32);I=np.concatenate(I).astype(np.uint32)
    for a,t,ct,tg in((P,'VEC3',5126,34962),(I,'SCALAR',5125,34963)):
        while len(bi)%4:bi.append(0)
        j['bufferViews'].append({'buffer':0,'byteOffset':len(bi),'byteLength':a.nbytes,'target':tg});bi.extend(a.tobytes());d={'bufferView':len(j['bufferViews'])-1,'componentType':ct,'count':len(a),'type':t}
        if t=='VEC3':d['min']=[float(x) for x in a.min(0)];d['max']=[float(x) for x in a.max(0)]
        j['accessors'].append(d)
    p['attributes']['POSITION']=a0;p['indices']=a0+1;j['buffers'][0]['byteLength']=len(bi);js=json.dumps(j,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
    with open(f,'wb') as h:h.write(struct.pack('<III',0x46546C67,2,28+len(js)+len(bi))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bi),0x004E4942)+bytes(bi))
    print(st.n,'collisioni rifatte,',len(I)//3,'triangoli',flush=True)
if __name__=='__main__':
    ar=[a for a in sys.argv[1:] if '=' not in a];op=dict(a.split('=') for a in sys.argv[1:] if '=' in a);J=R+'assets/dati/scuola.json';os.makedirs(R+'assets/dati',exist_ok=True);dati=json.load(open(J)) if os.path.exists(J) else {}
    for k in ar or list(STANZE):
        solo=k=='giro';k='scale' if solo else k;rg.seed(sum(map(ord,k)));st=STANZE[k]()
        if op.get('solocol'):ricolla(st);dati[k]={'luci':st.rt,'fuochi':[[round(float(v),2) for v in f] for f in st.fuochi],'posti':st.posti};(ricolla(giro()) if k=='scale' else None);continue
        bl=prepara(st)
        if not solo:lu={} if op.get('senzaluce') else cuoci(st,bl,int(op.get('spp',128)));scrivi(st,bl,lu);dati[k]={'luci':st.rt,'fuochi':[[round(float(v),2) for v in f] for f in st.fuochi],'posti':st.posti}
        if k=='scale':
            # la scala che gira prende la luce del salone, a meta' corsa
            g=giro();bg=prepara(g);su={m:(b[0]+A([0,10.5,0]),*b[1:]) for m,b in bg.items()};scrivi(g,bg,{} if op.get('senzaluce') else cuoci(g,su,int(op.get('spp',128)),(st,bl)))
    json.dump(dati,open(J,'w'),separators=(',',':'))
