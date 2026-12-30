"""Gli interni di Astralba rifatti: boiserie a pergamena, cornici sagomate, camini scolpiti, tende a pieghe, tappeti annodati, libri veri, lampadari di ferro.
Si compone col muratore e con gli oggetti scansionati; la luce la cuoce tools/hd/forno.py. Ogni stanza tiene porte, posti e misure di prima (tools/scuola.py)."""
import sys,os,math,random,numpy as np
_q=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[_q,os.path.dirname(_q)]
from scuola import *
import scuola as SC_
from muratore import Muratore,ST,TI,unit
from oggetti_hd import telo,forma,fila_libri,libro_s,cera,candela_,CL,vero,rumore_,nuovo,bottiglia,sacco_
cos=lambda g:math.cos(math.radians(g));sin=lambda g:math.sin(math.radians(g))
FE=('ferro','carbone')
def metti(s,m,M=None):
    """un pezzo del muratore dentro la stanza: strato e tinta nelle UV, il tono del pezzo nella parte decimale della tinta"""
    M=np.eye(4) if M is None else M
    for k,l in m.p.items():
        s.m.colors.setdefault(k,m.colors.get(k,[1,1,1,1]))
        for q,(P,N,U,I) in enumerate(l):
            w=m.w2[k][q];c=m.vc[k][q];U=A(U,float)
            if k.split('~')[0].startswith(('strati','arredi')):
                w=A((0,0) if w is None else w,float);w=np.broadcast_to(w,(len(U),2)).copy() if w.ndim==1 else w.copy()
                if c is not None and k.startswith('strati'):w[:,1]=np.floor(w[:,1]+.5)+(np.clip(A(c)[:,3],0,1)-.5)*.8
                U=np.c_[U[:,:2],w]
            s.m.raw(k,P,N,U[:,:4],I,M)
    for P,I in m.col:s.m.colmesh(P,I,M)
def sullo(a,b,verso):
    """T di una parete da a a b (x,z): x locale lungo il muro, z locale verso 'verso'. -> (matrice con y=0, lunghezza)"""
    a,b=A(a,float),A(b,float);d=(b-a)/np.linalg.norm(b-a)
    if A([-d[1],d[0]])@(A(verso,float)-a)<0:a,b=b,a;d=-d
    return T(a[0],0,a[1],math.degrees(math.atan2(-d[1],d[0]))),float(np.linalg.norm(b-a))
# ---------------------------------------------------------------- sagome
def pr(*q):
    """profilo di una cornice: punti (sporgenza, cammino) e tratti curvi ('v' pancia, 'c' gola, 's' esse, dove arriva)"""
    o=[A(q[0],float)]
    for x in q[1:]:
        if isinstance(x[0],str):
            p=o[-1];e=A(x[1:3],float);n=x[3] if len(x)>3 else 5;d=e-p
            for i in range(1,n+1):
                t=i/n*math.pi/2;u=i/n
                if x[0]=='v':o.append(p+d*[math.sin(t),1-math.cos(t)])
                elif x[0]=='w':o.append(p+d*[1-math.cos(t),math.sin(t)])
                else:o.append(p+d*[u*u*(3-2*u),u] if abs(d[1])>abs(d[0]) else p+d*[u,u*u*(3-2*u)])
        else:o.append(A(x,float))
    return np.array(o)
def modanatura(m,st,ti,prof,path,n,M=None,chiusa=False,tappi=True,tondo=34.,ca=None):
    """una sagoma che corre lungo un cammino piano (normale n), con gli angoli tagliati a quarantacinque. prof: (lungo n, di lato)"""
    p=A(path,float);n=unit(n);k=len(p);prof=A(prof,float);sg=k if chiusa else k-1;t=[unit(p[(i+1)%k]-p[i]) for i in range(sg)];s_=[np.cross(n,q) for q in t];lis=math.cos(math.radians(tondo));ca=m.r.random() if ca is None else ca
    L=[];Sm=[]
    for i in range(k):
        a=s_[(i-1)%sg] if (i>0 or chiusa) else s_[0];b=s_[i%sg] if (i<sg or chiusa) else s_[-1];v=a+b;l=np.linalg.norm(v);v=b if l<1e-6 else v/l;L.append(v/max(v@b,.35));Sm.append(v if a@b>lis else None)
    d=np.diff(prof,axis=0);ln=np.maximum(np.linalg.norm(d,axis=1),1e-9);nq=np.stack([d[:,1],-d[:,0]],1)/ln[:,None];cp=np.r_[0,np.cumsum(ln)];cl=np.r_[0,np.cumsum([np.linalg.norm(p[(i+1)%k]-p[i]) for i in range(sg)])];uo=m.caso();P=[];N=[];U=[];I=[]
    for j in range(len(d)):
        na=nq[j]+nq[j-1] if j>0 and nq[j]@nq[j-1]>lis else nq[j];nb=nq[j]+nq[j+1] if j+1<len(d) and nq[j]@nq[j+1]>lis else nq[j];na=na/np.linalg.norm(na);nb=nb/np.linalg.norm(nb)
        for i in range(sg):
            e=len(P)
            for q,u in((i,0),((i+1)%k,1)):
                S_=Sm[q] if Sm[q] is not None else s_[i]
                for w,nn,c in((prof[j],na,cp[j]),(prof[j+1],nb,cp[j+1])):P.append(p[q]+n*w[0]+L[q]*w[1]);N.append(n*nn[0]+S_*nn[1]);U.append((uo[0]+c,uo[1]+cl[i+u]))
            I+=[e,e+1,e+3,e,e+3,e+2]
    if tappi and not chiusa:
        for q,f in((0,-1),(k-1,1)):
            e=len(P);c=prof.mean(0);P+=[p[q]+n*c[0]+L[q]*c[1]]+[p[q]+n*w[0]+L[q]*w[1] for w in prof];tt=t[0] if q==0 else t[-1];N+=[tt*f]*(len(prof)+1);U+=[(uo[0]+w[0],uo[1]+w[1]) for w in [c,*prof]]
            for j in range(len(prof)):I+=[e,e+1+j,e+1+(j+1)%len(prof)]
    P,N=A(P),A(N);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);I=np.array(I).reshape(-1,3);g=np.einsum('ij,ij->i',np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),N[I].sum(1))<0;I[g]=I[g][:,::-1];m.v(st,P,N,U,I,M,[(1,1,1,ca)]*len(P),ti);return m
def giro_cornice(m,st,ti,prof,w,dp,y,M=None):
    """cornice attorno a un blocco addossato al muro (z=0): prof = (altezza, sporgenza), dall'alto in basso"""
    return modanatura(m,st,ti,prof,[(w/2,y,0),(w/2,y,dp),(-w/2,y,dp),(-w/2,y,0)],(0,1,0),M,tappi=False)
CAPPELLO=pr((0,.155),(.125,.155),(.138,.150),(.142,.140),(.142,.112),('s',.090,.075,6),(.082,.075),(.082,.060),('w',.046,.030,5),(.040,.030),(.040,.012),(.022,.006),(.022,0),(0,0))[::-1]      # la cornice in cima alla boiserie
BATTI=pr((0,0),(.034,0),(.034,.150),('s',.016,.190,6),(.010,.200),(0,.200))
QUADRO_=pr((0,0),(.006,.004),('v',.010,.010,4),(.010,.016),('s',-.016,.040,6),(-.020,.044),(-.020,.054),(-.003,.112),(.001,.114))      # dal telaio al centro del pannello
OGIVA=pr((-.05,-.035),(-.05,-.012),(-.028,.0),('v',.030,.045,6),('w',.030,.095,5) if False else (.030,.060),('c',.052,.082,5),('v',.095,.122,6),(.060,.158),(.060,.178),('c',.022,.215,5),('v',.050,.245,4),('v',.018,.272,3) if False else (.018,.272),(0,.272))
def pannello(m,M,w,h,ti,st='noce',prof=QUADRO_):
    modanatura(m,st,ti,prof,[(0,0,0),(w,0,0),(w,h,0),(0,h,0)],(0,0,1),M,chiusa=True);b=prof[-1][1];a=prof[-1][0];m.faccia(st,(b,b,a),(w-b,b,a),(w-b,h-b,a),(b,h-b,a),M,ti)
def pergamena(m,M,w,h,ti,st='noce',pieghe=5):
    """pannello a pergamena: il legno scolpito come una stoffa piegata, con gli orli a onda"""
    modanatura(m,st,ti,pr((0,0),(.006,.004),('v',.010,.010,4),(.010,.016),('s',-.022,.036,6)),[(0,0,0),(w,0,0),(w,h,0),(0,h,0)],(0,0,1),M,chiusa=True);b=.036;m.faccia(st,(b,b,-.022),(w-b,b,-.022),(w-b,h-b,-.022),(b,h-b,-.022),M,ti)
    x0,x1=b+.014,w-b-.014;W=x1-x0;nx=pieghe*10+1;P=[];N=[];U=[];I=[];uo=m.caso();ca=m.r.random();X=np.linspace(0,1,nx);f=np.abs(((X*pieghe)%1)-.5)*2;Z=-.018+.034*np.where(f<.32,0,np.sin((f-.32)/.68*math.pi/2)**.8)*np.where(np.abs(X-.5)>.5-.004,0,1)
    onda=.030*np.abs(np.cos(X*pieghe*math.pi))**.7+.012*np.cos((X-.5)*math.pi)
    for i in range(nx):
        x=x0+W*X[i];y0,y1=b+.012+(.040-onda[i]),h-b-.012-(.040-onda[i]);i0,i1=max(0,i-1),min(nx-1,i+1);dz=(Z[i1]-Z[i0])/(W*(X[i1]-X[i0]));n=unit((-dz,0,1))
        for y,z in((y0,-.022),(y0+.002,Z[i]),(y1-.002,Z[i]),(y1,-.022)):P.append((x,y,z));N.append(n if -.0215<z else unit(n+A([0,(-1 if y<h/2 else 1)*1.2,0])));U.append((uo[0]+x,uo[1]-y))
    for i in range(nx-1):
        for j in range(3):a=i*4+j;I+=[a,a+4,a+5,a,a+5,a+1]
    m.v(st,P,N,U,I,M,[(1,1,1,ca)]*len(P),ti)
def rosetta(m,M,r=.05,st='noce',ti='nero',petali=8):
    """rosetta intagliata, guarda +z"""
    n=petali*6;P=[(0,0,r*.42)];N=[(0,0,1)];I=[];anelli=((.28,.40),(.36,.18),(.72,.34),(1.,.0))
    for k,z in anelli:
        for i in range(n):a=2*math.pi*i/n;f=.84+.16*abs(math.cos(petali*a/2)) if k>.4 else 1;P.append((r*k*f*math.cos(a),r*k*f*math.sin(a),r*z*(f if k>.4 else 1)));N.append(unit((math.cos(a)*(k-.3),math.sin(a)*(k-.3),.8)))
    for i in range(n):
        j=(i+1)%n;I+=[0,1+i,1+j]
        for k in range(len(anelli)-1):a,b=1+k*n+i,1+k*n+j;I+=[a,a+n,b+n,a,b+n,b]
    m.v(st,P,N,[(p[0],p[1]) for p in P],I,M,None,ti)
def boiserie(s,a,b,y,h,verso,passo=.78,ti='',st='noce',buchi=(),sp=.06,pieghe=5,fregio=True):
    """rivestimento di legno da a a b: zoccolo, montanti, pannelli a pergamena, fregio con rosette e cornice. buchi: tratti [t0,t1] da saltare (porte, camini), misurati da a"""
    M,L=sullo(a,b,verso);gir=np.linalg.norm(A(a,float)-A([M[0,3],M[2,3]]))>.01;tr=[(0.,L)]
    for u0,u1 in buchi:
        if gir:u0,u1=L-u1,L-u0
        tr=[(p,q) for u,v in tr for p,q in((u,min(v,u0)),(max(u,u1),v)) if q-p>.12]
    Q=M@T(0,y,0)
    for u,v in tr:
        m=Muratore('b',int(abs(u*97+v*31+y*7))+3);W=v-u;n=max(1,round(W/passo));c=W/n;mw=.105;hz=.24;hf=h-.155;y2=hf-.36 if fregio else hf-.02
        B_=lambda x0,y0,z0,x1,y1,z1,w,hh,su=(0,0,1),t=ti:m.trave((u+x0,y0,z0),(u+x1,y1,z1),w,hh,Q,t,su,1,.004,0.,st)
        for i in range(n+1):x=min(max(i*c,mw/2),W-mw/2);B_(x,0,sp/2,x,hf,sp/2,mw,sp)
        for y0,hh in((hz-.05,.13),(y2,.105) if fregio else (hf-.09,.10),(hf-.055,.11)):
            for i in range(n):x0,x1=max(i*c,0)+mw/2,min((i+1)*c,W)-mw/2;B_(x0,y0,sp/2,x1,y0,sp/2,.0+hh,sp-.001,(0,0,1))
        for i in range(n):
            x0=u+i*c+mw/2;w=c-mw;yb=hz+.015;ht=y2-.0525-yb
            if i==0:x0+=mw/2;w-=mw/2
            if i==n-1:w-=mw/2
            pergamena(m,Q@T(x0,yb,sp),w,ht,ti,st,max(3,round(w/.125)))
            if fregio:pannello(m,Q@T(x0,y2+.0525,sp),w,hf-.11-(y2+.0525),ti,st,QUADRO_*[1,.62]);rosetta(m,Q@T(x0+w/2,y2+.0525+(hf-.11-y2-.0525)/2,sp-.004),.052,st,ti)
        modanatura(m,st,ti,BATTI*[1,1.2],[(u,0,sp),(v,0,sp)],(0,0,1),Q);modanatura(m,st,ti,CAPPELLO+[0,0],[(u,hf,0),(v,hf,0)],(0,0,1),Q@T(0,0,sp*.0));metti(s,m)
def ogiva(s,M,w,h,k=1.,prof=OGIVA,st='levigata',ti='fredda',n=22,capitelli=True,sc=1.):
    """la cornice di un arco a punta, con i capitelli all'imposta e i piedini. M: centro della base, z verso la stanza"""
    m=Muratore('o',int(w*100+h*10));Y=h-alz(w,k);pts=[(-w/2,0,0),(-w/2,Y,0)]+[(x,arc(w,h,x,k),0) for x in [-w/2+w*(1-math.cos(math.pi*i/n))/2 for i in range(1,n)]]+[(w/2,Y,0),(w/2,0,0)];modanatura(m,st,ti,prof*sc,pts,(0,0,1),M,tondo=40)
    if capitelli:
        for sx in(-1,1):
            x=sx*(w/2+.12*sc);m.tornio(st,ti,[(.075*sc,-.16),(.085*sc,-.15),(.080*sc,-.13),(.090*sc,-.06),(.135*sc,-.01),(.150*sc,.02),(.150*sc,.05),(.10*sc,.07)],14,M@T(x,Y,.035*sc));m.blocco(.36*sc,.20,.20*sc,M@T(x,0,.04*sc),st,ti,.012,0,None,False);m.blocco(.33*sc,.06,.17*sc,M@T(x,.20,.035*sc),st,ti,.02,0,None,False)
    metti(s,m)
def traforo(s,M,w,h,k=1.,prof=.12,st='levigata',ti='fredda'):
    """il traforo di una finestra a punta: colonnina, due archetti e un occhio a quattro lobi. M: centro del davanzale, z verso la stanza, z=0 a filo del vetro"""
    m=Muratore('t',int(w*50+h));P_=pr((0,-.045),(.030,-.045),('v',.062,-.012,4),(.062,.012),('w',.030,.045,4) if False else (.030,.045),(0,.045));Y=h-alz(w,k);q=w/2
    modanatura(m,st,ti,P_,[(0,0,0),(0,Y+.02,0)],(0,0,1),M)
    for sx in(-1,1):
        c=sx*q/2;hs=Y+alz(q,1.)*.92;modanatura(m,st,ti,P_*.9,[(c-q/2,Y*.98,0)]+[(c+x,arc(q,hs,x,1.),0) for x in np.linspace(-q/2,q/2,13)]+[(c+q/2,Y*.98,0)],(0,0,1),M,tondo=40)
    yo=Y+alz(q,1.)*.92+min(q*.42,(h-Y-alz(q,1.)*.92)*.50);r=min(q*.36,(h-Y)*.26)
    if r>.10:
        modanatura(m,st,ti,P_*.8,[(r*math.cos(-a),yo+r*math.sin(-a),0) for a in np.linspace(0,2*math.pi,24,False)],(0,0,1),M,chiusa=True,tondo=40)
        for i in range(4):a=math.pi/4+i*math.pi/2;m.tubo(st,ti,[(r*.46*math.cos(a)+r*.36*math.cos(b),yo+r*.46*math.sin(a)+r*.36*math.sin(b),.02) for b in np.linspace(a-2.2,a+2.2,11)],.020,6,M)
    metti(s,m)
# ---------------------------------------------------------------- stoffe
def tenda(s,M,w,h,raccolta=.42,mat='casaS',st=None,ti='',pieghe=9,seme=1,lati=(-1,1),cade=.02):
    """due teli di velluto su un bastone, raccolti da un cordone. M: centro in alto, z verso la stanza"""
    r=random.Random(seme);m=Muratore('t',seme);m.tubo('noce','nero',[(-w/2-.22,0,.10),(w/2+.22,0,.10)],.024,10)
    for sx in(-1,1):m.tornio('ferro','oro',[(0,-.07),(.03,-.05),(.045,0),(.03,.05),(.012,.08),(0,.09)],12,T(sx*(w/2+.24),0,.10,0,1,0,-90*sx));m.blocco(.05,.08,.12,T(sx*(w/2+.10),-.04,.04),'ferro','carbone',.008,0,None,False)
    ny,nx=26,pieghe*8+1
    for sx in lati:
        G=[];f0=r.uniform(0,6.28);W=w/2*1.02
        for j in range(ny+1):
            t=j/ny;q=math.exp(-((t-raccolta)/.13)**2);lar=(1-.66*q)*(1-.10*t)*(1. if t<raccolta else .82+.18*min(1,max(0,(.13-(t-raccolta))/.13)));am=(.030+.036*t)*(1-.55*q)+.012*q;riga=[]
            for i in range(nx):u=i/(nx-1);fa=u*pieghe*2*math.pi+f0+.35*math.sin(t*5+u*7+f0);riga.append((sx*(w/2+.08-u*W*lar)+.010*math.cos(fa)*am/.05,-t*(h-cade)+(.006*math.sin(fa) if j==ny else -.03*q*math.sin(u*math.pi)),.10+am*math.sin(fa)+.012*math.sin(fa*.5+t*4)+.035*q))
            G.append(riga)
        G=A(G);dx=np.gradient(G,axis=1);dy=np.gradient(G,axis=0);N=np.cross(dy,dx);N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9);N=-N if N[...,2].mean()<0 else N
        UV=np.stack([np.linspace(0,W*1.9,nx)[None].repeat(ny+1,0),np.linspace(0,h,ny+1)[:,None].repeat(nx,1)],-1).reshape(-1,2);I=[]
        for j in range(ny):
            for i in range(nx-1):a=j*nx+i;I+=[a,a+nx,a+nx+1,a,a+nx+1,a+1]
        P=G.reshape(-1,3);I=np.array(I).reshape(-1,3);NN=N.reshape(-1,3);g=np.einsum('ij,ij->i',np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),NN[I[:,0]])<0;I[g]=I[g][:,::-1]
        if st:m.v(st,P,NN,UV,I,None,None,ti,mat='strati2')
        else:s.m.raw(mat,P,NN,UV*.5,I,M)
        yk=-raccolta*(h-cade);xk=sx*(w/2+.08-W*.17);m.fune([(xk+W*.20*math.cos(a),yk-.05*math.sin(a/2)+.02*math.cos(a),.135+.085*math.sin(a)) for a in np.linspace(0,2*math.pi,15)],.016,'oro');m.tornio('lino','oro',[(0,.0),(.022,-.01),(.028,-.05),(.018,-.07),(.040,-.20),(.036,-.205),(0,-.20)],10,T(xk-sx*.02,yk-.03,.235))
    metti(s,m,M)
def arazzo(s,M,w,h,mat,uv,seme=1):
    """stoffa appesa a un bastone, con le pieghe che scendono; uv: [u0,v0,u1,v1] nella tavola"""
    r=random.Random(seme);nx,ny=22,16;G=np.array([[(w*(i/nx-.5),-h*j/ny,.035+(.018+.030*j/ny)*math.sin(i/nx*2*math.pi*2.6+seme)+.010*math.sin(i*.9+j*.4+seme)) for i in range(nx+1)] for j in range(ny+1)]);dx=np.gradient(G,axis=1);dy=np.gradient(G,axis=0);N=np.cross(dy,dx);N/=np.linalg.norm(N,axis=2,keepdims=True);U=np.array([[(uv[0]+(uv[2]-uv[0])*i/nx,uv[1]+(uv[3]-uv[1])*j/ny) for i in range(nx+1)] for j in range(ny+1)]);I=[]
    for j in range(ny):
        for i in range(nx):a=j*(nx+1)+i;I+=[a,a+nx+1,a+nx+2,a,a+nx+2,a+1]
    s.m.raw(mat,G.reshape(-1,3),N.reshape(-1,3),U.reshape(-1,2),I,M);m=Muratore('a',seme);m.tubo('noce','nero',[(-w/2-.12,.02,.04),(w/2+.12,.02,.04)],.022,8,M)
    for sx in(-1,1):m.tornio('ferro','oro',[(0,-.05),(.025,-.03),(.036,0),(.025,.03),(0,.06)],10,M@T(sx*(w/2+.14),.02,.04,0,1,0,-90*sx))
    n=int(w/.045)
    for i in range(n):x=-w/2+w*(i+.5)/n;z=.035+.048*math.sin((i+.5)/n*2*math.pi*2.6+seme);m.tornio('lino','oro',[(0,0),(.010,-.01),(.014,-.07),(0,-.075)],5,M@T(x,-h+.01,z))
    metti(s,m)
def tappeto(st,x,y,z,ry,w,l,mat='tappetoR',frangia=True,seme=None):
    """tappeto annodato: spesso un dito, con qualche onda e le frange. Il disegno e' un quarto, specchiato"""
    r=random.Random(seme if seme is not None else int(abs(x*31+z*17)*10));nx,nz=max(4,int(w/.32)//2*2),max(4,int(l/.32)//2*2);f=[r.uniform(0,6.28) for _ in range(4)];P=[];U=[];I=[];M=T(x,y,z,ry)
    alt=lambda a,b:.020+.0035*(math.sin(a*5+f[0])*math.sin(b*3.3+f[1])+math.sin(a*2.1+b*4.4+f[2]))
    for j in range(nz+1):
        for i in range(nx+1):a,b=-w/2+w*i/nx,-l/2+l*j/nz;P.append((a,alt(a,b),b));U.append((abs(2*i/nx-1),abs(2*j/nz-1)))
    G=A(P).reshape(nz+1,nx+1,3);N=np.cross(np.gradient(G,axis=0),np.gradient(G,axis=1));N/=np.linalg.norm(N,axis=2,keepdims=True)
    for j in range(nz):
        for i in range(nx):a=j*(nx+1)+i;I+=[a,a+nx+1,a+nx+2,a,a+nx+2,a+1]
    st.m.raw(mat,P,N.reshape(-1,3),U,I,M)
    for (i0,j0,di,dj,n,nn) in((0,0,1,0,nx,(0,0,-1)),(0,nz,1,0,nx,(0,0,1)),(0,0,0,1,nz,(-1,0,0)),(nx,0,0,1,nz,(1,0,0))):       # il bordo
        q=[];uv=[];J=[]
        for t in range(n+1):p=G[j0+dj*t,i0+di*t];q+=[p,(p[0],.0,p[2])];u=U[(j0+dj*t)*(nx+1)+i0+di*t];uv+=[(u[0]*.996,u[1]*.996),(u[0]*.99,u[1]*.99)]
        for t in range(n):a=t*2;J+=[a,a+1,a+3,a,a+3,a+2]
        J=np.array(J).reshape(-1,3);k=np.cross(A(q[1])-A(q[0]),A(q[3])-A(q[0]))@A(nn)<0;st.m.raw(mat,q,[nn]*len(q),uv,J[:,::-1] if k else J,M)
    if frangia:
        m=Muratore('f',7);n=int(w/.020);P=[];N=[];U_=[];I=[]
        for e in(-1,1):
            for i in range(n):
                xx=-w/2+w*(i+.5)/n;lu=r.uniform(.055,.085);dx=r.uniform(-.018,.018);k=len(P);z0=e*l/2;P+=[(xx-.0055,.013,z0),(xx+.0055,.013,z0),(xx+dx+.004,.004,z0+e*lu),(xx+dx-.004,.004,z0+e*lu)];N+=[(0,1,0)]*4;U_+=[(xx,0),(xx+.011,0),(xx+.011,lu),(xx,lu)];I+=[k,k+1,k+2,k,k+2,k+3] if e<0 else [k,k+2,k+1,k,k+3,k+2]
        m.v('lino',P,N,U_,I,M,None,'crema',mat='strati2');metti(st,m)
# ---------------------------------------------------------------- fuoco e candele
def lume_c(s,x,y,z,e=.55,rt=0,col=CALDO):s.luce(x,y,z,e,col,.018,rt)
def lampadario(s,x,y,z,ys,k=1.,e=26.,rt=1.8):
    """il lampadario di ferro e legno con dodici candele vere"""
    ogg(s,'lampadario',x,y,z,15,k)
    for i in range(12):a=i*30+15;s.luce(x+1.18*k*cos(a-15),y+(.085+.03+.15+.07)*k,z-1.18*k*sin(a-15)*-1,e/12,CALDO,.02)
    s.omb.append([round(x,2),round(y+.35*k,2),round(z,2),round(e,1)])
    if rt:s.rt.append([round(x,2),round(y+.3,2),round(z,2)]+list(CALDO)+[rt,round(5+2.0*math.sqrt(e),1),1])
def braccio(s,M,e=1.5,rt=0,n=2):
    """candeliere da muro di ferro battuto: scudo, volute, coppe e candele di cera colata. M: attacco al muro, z verso la stanza"""
    m=Muratore('w',int(abs(M[0,3]*13+M[2,3]*7))+1);m.tornio(*FE,[(0,-.17),(.035,-.15),(.055,-.08),(.045,.02),(.060,.08),(.030,.15),(0,.18)],14,M@T(0,0,.012,s=(1,1,.35)));rosetta(m,M@T(0,-.02,.028),.034,'ferro','oro',6);L_=[]
    for q in((-1,1) if n==2 else (0,)):
        X=q*.17;pts=[(0,-.04,.03),(q*.03,-.12,.09),(q*.09,-.14,.17),(X*.92,-.09,.235),(X,-.01,.25)];pts=[tuple(np.interp(t,range(5),[p[c] for p in pts]) for c in range(3)) for t in np.linspace(0,4,17)];m.tubo(*FE,pts,.0085,7,M);m.tubo(*FE,[(q*.05+.035*cos(b)*(q or 1),-.075+.035*sin(b),.10+.0*b) for b in range(-150,150,25)],.006,6,M)
        m.tornio('ferro','oro',[(.008,-.02),(.014,0),(.048,.012),(.052,.024),(.018,.02),(.021,.05),(.018,.05)],14,M@T(X,.0,.25));candela_(m,M@T(X,.035,.25),.0185,.155,int(abs(q)*3+q+2));p=M@A([X,.035+.155+.075,.25,1]);L_.append(p)
    metti(s,m)
    for i,p in enumerate(L_):s.luce(*p[:3],e/len(L_),CALDO,.02,rt if i==0 else 0)
def candele(s,x,y,z,n=3,r=.10,seme=1,e=.55,rt=0,piatto=True):
    """un gruppetto di candele di altezze diverse, su un piattino"""
    q=random.Random(seme);m=Muratore('k',seme)
    if piatto:m.tornio('ferro','bronzo',[(0,.002),(r*1.25,.002),(r*1.42,.014),(r*1.36,.016),(r*1.2,.007),(0,.007)],20)
    for i in range(n):
        a=q.uniform(0,40)+i*360/n;d=r*.62 if n>1 else 0;h=q.uniform(.07,.20);candela_(m,T(d*cos(a),.006,d*sin(a)),q.uniform(.018,.028),h,seme*7+i);s.luce(x+d*cos(a),y+h+.08,z+d*sin(a),e/n,CALDO,.018,rt if i==0 else 0)
    metti(s,m,T(x,y,z))
def ceppo(m,M,l,r,seme,ti='bruno'):
    q=random.Random(seme);no=rumore_(seed=seme);f=[q.uniform(0,6.28) for _ in range(3)];forma(m,'trave',ti,lambda a,t:(r*(1+.10*math.sin(3*math.radians(a)+f[0])+.05*no((a*.03,t*4,0)))*(1. if .004<t<.996 else .0)*cos(a),(t-.5)*l,r*(1+.10*math.sin(3*math.radians(a)+f[0])+.05*no((a*.03,t*4,0)))*(1. if .004<t<.996 else .0)*sin(a)),14,8,M)
def camino(s,M,w=4.0,luce=2.25,h=1.72,dp=.95,soff=6.4,e=34,quadro_=None,seme=3):
    """il camino grande di pietra: focolare di mattoni anneriti, colonnine, architrave con le rosette, mensola, cappa che sale. M: centro sul pavimento, z verso la stanza"""
    m=Muratore('c',seme);b=(w-.5-luce)/2;st,ti='levigata','calda';X=luce/2
    m.blocco(w+.55,.13,dp+1.05,M@T(0,0,(dp+1.05)/2),'levigata','fredda',.018,.002,None,False);giro_cornice(m,'levigata','fredda',pr((.0,.03),(-.02,.045),('v',-.05,.045,3) if False else (-.05,.045),(-.13,.02)),w+.55,dp+1.05,.13,M)
    y0=.13
    # il focolare: fianchi che si stringono, fondo, cielo, piano
    ff=lambda *q,ti_='grigio':m.faccia('refrattario',*q,M,ti_)
    ff((-X,y0,dp-.14),(-X*.78,y0,.06),(-X*.78,y0+h+.3,.06),(-X,y0+h+.3,dp-.14));ff((X*.78,y0,.06),(X,y0,dp-.14),(X,y0+h+.3,dp-.14),(X*.78,y0+h+.3,.06));ff((-X*.78,y0,.06),(X*.78,y0,.06),(X*.78,y0+h+.3,.06),(-X*.78,y0+h+.3,.06))
    m.faccia('refrattario',(-X,y0+.004,dp-.12),(X,y0+.004,dp-.12),(X*.78,y0+.004,.06),(-X*.78,y0+.004,.06),M,'carbone');m.faccia('refrattario',(-X*.78,y0+h+.28,.06),(X*.78,y0+h+.28,.06),(X,y0+h+.28,dp-.12),(-X,y0+h+.28,dp-.12),M,'carbone')
    m.blocco(1.05,.95,.045,M@T(0,y0,.075),'ferro','carbone',.02,0,None,False);rosetta(m,M@T(0,y0+.52,.115),.24,'ferro','carbone',8);m.tubo(*FE,[(.38*cos(a),y0+.50+.33*sin(a),.118) for a in range(0,361,20)],.014,6,M)
    # spalle a conci e colonnine
    for sx in(-1,1):
        cx=sx*(X+b/2);yy=y0
        for i in range(5):hh=[.34,.30,.36,.31,h-1.31][i];m.blocco(b-.004*i,hh-.006,dp-.03*(i%2),M@T(cx,yy,(dp-.03*(i%2))/2),'levigata',m.r.choice(['calda','','fredda']),.014,.002,None,False);yy+=hh
        xc=sx*(X+.17);zc=dp+.075;m.blocco(.26,.16,.24,M@T(xc,y0,zc),st,ti,.016,0,None,False)
        m.tornio(st,ti,[(.112,.16),(.112,.185),(.095,.20),(.104,.225),(.074,.25),(.070,.30),(.068,h-.40),(.074,h-.36),(.090,h-.35),(.076,h-.335),(.082,h-.28),(.125,h-.15),(.140,h-.10),(.140,h-.06),(.0,h-.06)],18,M@T(xc,y0-.0,zc))
        for i in range(8):a=i*45;m.tubo(st,ti,[(xc+.080*cos(a),y0+h-.30,zc+.080*sin(a)),(xc+.108*cos(a),y0+h-.21,zc+.108*sin(a)),(xc+.150*cos(a),y0+h-.135,zc+.150*sin(a)),(xc+.158*cos(a),y0+h-.165,zc+.158*sin(a))],.016,6,M)
        m.blocco(.30,.07,.29,M@T(xc,y0+h-.07,zc-.0),st,ti,.012,0,None,False)
    # architrave con le rosette, mensola
    yl=y0+h;m.blocco(w-.5+.04,.46,dp+.10,M@T(0,yl,(dp+.10)/2),st,ti,.014,0,None,False);giro_cornice(m,st,ti,pr((.075,.0),(.060,.028),('v',.030,.036,4),(.0,.0)),w-.46,dp+.10,yl,M);nr=7
    for i in range(nr):x=(i-(nr-1)/2)*(w-.9)/nr;rosetta(m,M@T(x,yl+.245,dp+.10),.085 if i%2 else .105,st,ti,8 if i%2 else 12)
    for i in range(nr+1):x=(i-nr/2)*(w-.9)/nr;m.blocco(.035,.25,.022,M@T(x,yl+.12,dp+.108),st,ti,.007,0,None,False)
    ym=yl+.46;giro_cornice(m,st,ti,pr((.17,.0),(.17,.150),('v',.145,.172,4),(.120,.172),(.110,.160),('s',.045,.062,7),(.035,.062),(.035,.045),('w',.0,.0,5)),w-.46,dp+.10,ym,M);m.blocco(w-.46+.02,.17,dp+.10,M@T(0,ym,(dp+.10)/2),st,ti,.004,0,None,False);ym+=.17
    # la cappa
    w0,d0,w1,d1=w-.75,dp-.06,w*.50,.46;hc=soff-ym;R_=5
    for i in range(R_):
        t0,t1=i/R_,(i+1)/R_;k=lambda t:(w0+(w1-w0)*t**.85,d0+(d1-d0)*t**.85,ym+hc*t);(a0,b0,c0),(a1,b1,c1)=k(t0),k(t1);U=(i*1.7,i*.47)
        m.faccia('blocchi',(-a0/2,c0,b0),(a0/2,c0,b0),(a1/2,c1,b1),(-a1/2,c1,b1),M,'castello',uo=(U[0],U[1]));m.faccia('blocchi',(a0/2,c0,b0),(a0/2,c0,0),(a1/2,c1,0),(a1/2,c1,b1),M,'castello',uo=(U[0]+3,U[1]));m.faccia('blocchi',(-a0/2,c0,0),(-a0/2,c0,b0),(-a1/2,c1,b1),(-a1/2,c1,0),M,'castello',uo=(U[0]+5,U[1]))
    # alari, ceppi, brace, attrezzi
    for sx in(-1,1):
        x=sx*.46;m.tubo(*FE,[(x,y0+.02,.62),(x,y0+.12,.60),(x,y0+.13,.30),(x,y0+.12,.14)],.013,6,M);m.tornio(*FE,[(.045,0),(.05,.015),(.022,.04),(.016,.20),(.026,.24),(.016,.28),(.018,.40),(.040,.45),(.026,.50),(0,.53)],12,M@T(x,y0,.70));m.tubo(*FE,[(x-.13,y0+.01,.74),(x-.06,y0+.10,.71),(x,y0+.13,.70),(x+.06,y0+.10,.71),(x+.13,y0+.01,.74)],.011,6,M)
    for i,(x,y,z,l,r,ry,rz) in enumerate(((0,.215,.34,1.12,.085,2,1),(.05,.205,.52,1.05,.072,-5,-2),(-.03,.345,.43,1.0,.075,7,4),(.20,.42,.38,.70,.055,-24,14),(-.28,.41,.47,.62,.05,30,-12))):ceppo(m,M@T(x,y0+y,z,ry)@T(0,0,0,0,1,0,90+rz),l,r,seme*9+i,'nero' if i%2 else 'bruno')
    metti(s,m);q=random.Random(5)
    for i in range(46):x,z=q.gauss(0,.26),q.uniform(.22,.60);rr=q.uniform(.022,.055);s.m.lathe('brace' if q.random()<.62 else 'nero',[(0,0),(rr,rr*.35),(rr*.8,rr*.9),(0,rr*1.2)],6,M@T(max(-.62,min(.62,x)),y0+.004+q.uniform(0,.05),z,q.uniform(0,90)))
    s.m.colors['brace']=[1,.3,.05,1];f=M@A([0,y0+.30,.43,1]);s.fuochi.append([*f[:3],1.15]);p=M@A([0,y0+.52,.55,1]);s.luce(*p[:3],e*.70,FUOCO,.26,2.6);p=M@A([0,y0+.20,.45,1]);s.luce(*p[:3],e*.30,(1.,.42,.14),.22)
    # corpo solido
    for sx in(-1,1):s.m.colbox(b+.1,3.,dp+.1,M@T(sx*(X+b/2),0,dp/2))
    s.m.colbox(w,4.,.25,M@T(0,0,.12));s.m.colbox(w,.14,dp+1.05,M@T(0,0,(dp+1.05)/2));s.m.colbox(luce,1.2,.5,M@T(0,0,.35));s.m.colbox(w,1.,dp+.2,M@T(0,yl,dp/2))
    return ym                 # la quota della mensola
# ---------------------------------------------------------------- pavimenti e soffitti
MOD=.22                 # le fughe tra i listoni le disegna lo shader: la UV x conta i listoni, uno per unita'
def _tavole(m,W0,W1,L0,L1,w,f,su,ti,st,lung=(1.7,3.6),r=None):
    """tavole una accanto all'altra: f(u,v) -> punto. Ognuna col suo tono e la sua venatura"""
    r=r or m.r;P=[];N=[];U=[];I=[];C=[];W_=[];tin=[TI[t] for t in ti];n=max(1,round((W1-W0)/w));w=(W1-W0)/n
    for i in range(n):
        a=L0-r.uniform(0,lung[0])
        while a<L1-.02:
            b=min(a+r.uniform(*lung),L1);a0=max(a,L0)
            if b-a0>.05:
                k=len(P);ca=r.random();t=r.choice(tin);o=r.randrange(60);v=r.random()*9
                for u_,v_,x,y in((W0+i*w,a0,0,0),(W0+(i+1)*w,a0,1,0),(W0+(i+1)*w,b,1,b-a0),(W0+i*w,b,0,b-a0)):P.append(f(u_,v_));N.append(su);U.append((o+x,v+y));C.append((1,1,1,ca));W_.append((ST[st],t))
                I+=[k,k+1,k+2,k,k+2,k+3]
                if b<L1-.02:          # la testa della tavola: una fessura scura
                    k=len(P)
                    for u_,v_ in((W0+i*w,b-.0022),(W0+(i+1)*w,b-.0022),(W0+(i+1)*w,b+.0022),(W0+i*w,b+.0022)):P.append(A(f(u_,v_))+A(su)*.0008);N.append(su);U.append((o+.5,v));C.append((1,1,1,.5));W_.append((ST[st],TI['nero']))
                    I+=[k,k+1,k+2,k,k+2,k+3]
            a=b if b<L1 else L1
    P,N,I=A(P),A(N),np.array(I).reshape(-1,3);g=np.einsum('ij,ij->i',np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),N[I[:,0]])<0;I[g]=I[g][:,::-1];m.raw('stratiP',P,N,U,I,None,A(C),None,A(W_))
def listoni(s,x0,x1,z0,z1,y,larg=.235,ti=('quercia','quercia','quercia2','quercia3'),st='rovere',seme=1,asse='z'):
    """pavimento di listoni di quercia, uno per uno"""
    m=Muratore('l',seme)
    if asse=='z':_tavole(m,x0,x1,z0,z1,larg,lambda u,v:(u,y,v),(0,1,0),ti,st)
    else:_tavole(m,z0,z1,x0,x1,larg,lambda u,v:(v,y,u),(0,1,0),ti,st)
    metti(s,m);colb(s,x0,x1,y-.4,y,z0,z1)
def assito(s,x0,x1,z0,z1,y,k=1.35,ti='cera_v',seme=1,asse='z',giu=.4):
    """pavimento vecchio di rovere, dalla scansione di uno vero: 35 file di listelli per giro. Ogni fascia parte da un'altra fila e da un altro punto, cosi' il disegno non si ripete mai"""
    m=Muratore('a',seme);r=random.Random(seme*7+1);L=2.4*k;f=L/35;W0,W1,V0,V1=(x0,x1,z0,z1) if asse=='z' else (z0,z1,x0,x1);a=W0;P=[];U=[];I=[];C=[]
    while a<W1-1e-4:
        n=r.randrange(6,13);b=min(a+n*f,W1)
        if W1-b<f*2:b=W1
        o=r.random()*2.4;v=r.randrange(35)/35*2.4;gi=r.random()<.5;e=len(P)
        for w,l in((a,V0),(b,V0),(b,V1),(a,V1)):P.append((w,y,l) if asse=='z' else (l,y,w));lu=(l-V0)/k;U.append((o+(-lu if gi else lu),v+(w-a)/k))
        I+=[e,e+1,e+2,e,e+2,e+3];C+=[(1,1,1,.42+.16*r.random())]*4;a=b
    P=A(P);I=np.array(I).reshape(-1,3);g=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]])[:,1]<0;I[g]=I[g][:,::-1];m.raw('strati',P,[(0,1,0)]*len(P),U,I,None,A(C,float),None,(ST['listoni'],TI[ti]));metti(s,m);colb(s,x0,x1,y-giu,y,z0,z1)
def cassettoni(s,x0,x1,z0,z1,y,nx,nz,ti='trave',st='rovere',ht=.34,wt=.30,mensole=True):
    """soffitto a cassettoni: travi maestre sagomate, travetti, tavolato, mensole di pietra al muro"""
    m=Muratore('s',int(nx*7+nz));cx,cz=(x1-x0)/nx,(z1-z0)/nz
    _tavole(m,x0,x1,z0,z1,.24,lambda u,v:(u,y,v),(0,-1,0),('soffitto','soffitto','soffitto','cera_v'),'noce')
    def tr(a,b,w,h):
        d=unit(A(b)-A(a));lat=np.cross((0,1,0),d);m.trave((a[0],y-h/2,a[2]),(b[0],y-h/2,b[2]),w,h,None,ti,(0,1,0),3,.022,.003,st)
        for sg in(-1,1):o=lat*sg*(w/2);p0,p1=(A(a)+o,A(b)+o) if sg>0 else (A(b)+o,A(a)+o);p0[1]=p1[1]=y;modanatura(m,st,ti,pr((-.075,.0),(-.068,.012),('s',-.012,.050,5),(.0,.052))[::-1],[p0,p1],(0,1,0),None,tappi=False)
    for j in range(nz+1):z=min(max(z0+j*cz,z0+wt/2),z1-wt/2);tr((x0,0,z),(x1,0,z),wt,ht)
    for i in range(1,nx):tr((x0+i*cx,0,z0),(x0+i*cx,0,z1),wt*.62,ht*.66)
    for i in range(1,nx):
        for j in range(1,nz):q=T(x0+i*cx,y-ht-.002,z0+j*cz);rosetta(m,q@T(0,0,0,0,1,90),.13,st,ti,10)
    if mensole:
        for j in range(1,nz):
            for sx in(-1,1):
                z=z0+j*cz;x=x0 if sx<0 else x1;M=T(x,y-ht,z,90 if sx<0 else -90)
                for q,(h,d) in enumerate(((.12,.42),(.11,.32),(.11,.20))):m.blocco(.30-.02*q,h-.004,d,M@T(0,-(q+1)*.115,d/2),'levigata','fredda',.022,.001,None,False)
                rosetta(m,M@T(0,-.062,.42),.045,'levigata','fredda',6)
    metti(s,m);colb(s,x0,x1,y,y+.3,z0,z1)
# ---------------------------------------------------------------- mobili e cose
def sc(s,nome,tri,x,y,z,ry=0,k=1.,col=None,**o):
    """un oggetto scansionato, a terra; col=(largo, alto, fondo) per non attraversarlo"""
    metti(s,vero(nome,tri,scala=k,**o),T(x,y,z,ry))
    if col:s.m.colbox(*col,T(x,y,z,ry))
def libri_a_terra(s,x,y,z,n,seme):
    r=random.Random(seme);m=Muratore('l',seme);h=0
    for i in range(n):w=r.uniform(.028,.060);libro_s(m,T(r.uniform(-.02,.02),h+w/2,r.uniform(-.02,.02),r.uniform(-28,28),1,0,90)@T(0,-.13,0),w,r.uniform(.22,.29),r.uniform(.17,.21),r.choice(CL),r.random(),r.choice([0,1,2]));h+=w+.001
    metti(s,m,T(x,y,z,r.uniform(0,180)));return y+h
def rotolo(m,M,l=.30,r=.018,ti='crema'):m.tubo('lino',ti,[(-l/2,0,0),(l/2,0,0)],r,9,M);m.tubo('lino','rosso',[(0,r*1.05*cos(a),r*1.05*sin(a)) for a in range(0,361,40)],.0025,4,M)
def scrittoio(s,x,y,z,ry,seme):
    """quello che resta su un tavolo dove si studia: libri aperti, pergamene, calamaio con la penna"""
    r=random.Random(seme);M=T(x,y,z,ry);m=Muratore('q',seme);rotolo(m,M@T(r.uniform(-.1,.1),.018,.16,r.uniform(-30,30)));rotolo(m,M@T(.18,.016,.10,r.uniform(20,60)),.24,.015)
    m.tornio('ferro','notte',[(0,0),(.032,0),(.036,.01),(.036,.035),(.018,.048),(.016,.058),(.022,.062)],12,M@T(-.30,0,-.05));p=[(-.30,.05,-.05),(-.33,.14,-.08),(-.39,.24,-.13)];m.tubo('lino','bianco',p,.0022,4,M)
    P=[];N=[];U=[];I=[]
    for i in range(7):t=i/6;c=A([-.31-.085*t-.0*t,.09+.17*t,-.06-.075*t]);w=.022*math.sin(math.pi*min(1,t*.92+.10))**.7;P+=[c+A([w,0,-w*.3]),c-A([w,0,-w*.3])];N+=[unit((.3,.5,.8))]*2;U+=[(0,t*.2),(.04,t*.2)]
    for i in range(6):a=i*2;I+=[a,a+1,a+3,a,a+3,a+2]
    m.v('lino',P,N,U,I,M,None,'crema',mat='strati2');metti(s,m)
def cuscino_(k,ti,st='velluto',cordone='giallo',H=None,seme=None):
    """un cuscino imbottito: lati un po' rientrati, quattro punte con la nappa, grinze che partono dalla cucitura, la conca al centro"""
    m=Muratore('u',int(k*100) if seme is None else seme);no=rumore_(int(k*97));a=k/2;H=H or .185*k;n=30;g=np.sin(np.linspace(-1,1,n+1)*math.pi/2);U,V=np.meshgrid(g,g)
    px=a*U*(1-.085*(1-V*V));pz=a*V*(1-.085*(1-U*U));e=((1-U*U)*(1-V*V)).clip(0);h=H*e**.36
    gr=np.sin(V*15.+.8*np.sin(U*4))*np.exp(-(1-abs(U))/.20)*(1-V**8)+np.sin(U*14.+1.3+.7*np.sin(V*5))*np.exp(-(1-abs(V))/.20)*(1-U**8);an=np.arctan2(1-abs(V)+1e-3,1-abs(U)+1e-3);pu=np.sin(an*11)*np.exp(-np.hypot(1-abs(U),1-abs(V))/.34)
    for giu in(0,1):
        y=h*(1+.13*gr*e**.10+.16*pu)+.016*k*np.array([no((x*7,giu*3.,z*7)) for x,z in zip(px.ravel(),pz.ravel())]).reshape(px.shape)*e**.4
        y=y*(1-.20*np.exp(-((U-.12)**2+(V+.08)**2)/.22)) if not giu else -y*.82
        y=np.where(e<1e-9,0,y);G=np.stack([px,y,pz],-1);N=np.cross(np.gradient(G,axis=0),np.gradient(G,axis=1));N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9)
        if (N[n//2,n//2,1]<0)!=bool(giu):N=-N
        I=[]
        for j in range(n):
            for i in range(n):q=j*(n+1)+i;I+=[q,q+n+1,q+1,q+1,q+n+1,q+n+2] if not giu else [q,q+1,q+n+1,q+1,q+n+2,q+n+1]
        m.v(st,G.reshape(-1,3),N.reshape(-1,3),np.stack([px,pz],-1).reshape(-1,2)+A(m.caso()),I,None,None,ti)
    if cordone:
        L=[(px[0,i],0,pz[0,i]) for i in range(n)]+[(px[i,n],0,pz[i,n]) for i in range(n)]+[(px[n,n-i],0,pz[n,n-i]) for i in range(n)]+[(px[n-i,0],0,pz[n-i,0]) for i in range(n+1)];m.tubo('lino',cordone,L,.0080*k/.5,6)
        for sx in(-1,1):
            for sz in(-1,1):
                q=.020*k/.5;D=T(sx*(a+.2*q),-.1*q,sz*(a+.2*q),math.degrees(math.atan2(sx,sz)))@T(0,0,0,0,1,62);m.tornio('lino',cordone,[(0,.0),(.55*q,.25*q),(.55*q,.75*q),(.30*q,1.0*q),(.62*q,1.35*q),(.85*q,3.1*q),(0,3.1*q)],9,D)
    return m
def cuscino(s,x,y,z,ry,k,mat_ti,inc=0,st='velluto',cordone='giallo'):metti(s,cuscino_(k,mat_ti,st,cordone),T(x,y,z,ry)@T(0,0,0,0,1,inc))
def plaid(s,M,w,l,ti='',st='tartan',seme=2,giu=.30):
    """una coperta buttata su uno schienale. M: colmo dello schienale"""
    m=Muratore('p',seme);no=rumore_(seme);G=[]
    for i in range(19):
        t=i/18*2-1;riga=[]
        for j in range(17):u=j/16-.5;d=abs(t)*l/2;y=-max(0,d-.06)*1.;zz=np.sign(t)*(min(d,.06)+.02+.03*abs(t));riga.append((u*w*(1+.05*math.sin(t*3+u*5)),y+.012*no((u*5,t*3,0))+.012,zz+.018*math.sin(u*17+t*2)*abs(t)))
        G.append(riga)
    telo(m,G,ti,st);metti(s,m,M)

def coperta(s,x,y,z,ry,w=.46,l=.36,ti='',st='tartan',seme=2,strati_=4,h=.026):
    """una coperta piegata: strati morbidi uno sull'altro, il bordo tondo dalla parte della piega"""
    m=Muratore('p',seme);r=random.Random(seme);no=rumore_(seme)
    for q in range(strati_):
        a=r.uniform(-.012,.012);b=r.uniform(-.014,.014);y0=q*h
        def f(g,t,q=q,a=a,b=b,y0=y0):
            e=max(0,1-abs(2*t-1)**7)**.5;c,s_=cos(g),sin(g);u=np.sign(c)*abs(c)**.16*w/2;v=np.sign(s_)*abs(s_)**.55;return (u*(1-.012*(1-e))+a,y0+h/2+v*h*.54*(1+.18*no((u*7,t*3,q)))-.010*(abs(u)/(w/2))**4*(q+1)*.5,(t-.5)*l*(1-.0*e)+b)
        forma(m,st,ti,f,28,10)
    metti(s,m,T(x,y,z,ry))
def cornice_q(s,M,w,h,k,nome=None,ti='oro'):
    """quadro con la cornice intagliata e dorata. k: riquadro della tavola 4x2; M: centro, z verso la stanza"""
    u,v=(k%4)/4,(k//4)/2;e=.004;s.m.raw('quadri',[[-w/2,-h/2,.020],[w/2,-h/2,.020],[w/2,h/2,.020],[-w/2,h/2,.020]],[[0,0,1]]*4,[[u+e,v+.5-e],[u+.25-e,v+.5-e],[u+.25-e,v+e],[u+e,v+e]],[0,1,2,0,2,3],M);m=Muratore('q',k+1);W,H=w+.30,h+.30
    modanatura(m,'ferro',ti,pr((.0,.0),(.030,.0),(.034,.010),('v',.062,.034,5),('w',.040,.066,5),(.040,.078),('v',.056,.092,4),('w',.030,.112,5),(.030,.124),('s',.012,.150,6),(.012,.158)),[(-W/2,-H/2,0),(W/2,-H/2,0),(W/2,H/2,0),(-W/2,H/2,0)],(0,0,1),None,chiusa=True)
    for sx in(-1,1):
        for sy in(-1,1):rosetta(m,T(sx*(W/2-.06),sy*(H/2-.06),.052),.072,'ferro',ti,10)
    for sy in(-1,1):rosetta(m,T(0,sy*(H/2-.045),.054),.055,'ferro',ti,8)
    for sx in(-1,1):rosetta(m,T(sx*(W/2-.045),0,.054),.055,'ferro',ti,8)
    metti(s,m,M)
    if nome:c=M@A([0,0,.1,1]);s.posto(nome,*[float(q) for q in c[:3]],int(round(math.degrees(math.atan2(M[0,2],M[2,2])))))
QA=__import__('json').load(open(os.path.join(_q,'quadri.json'))) if os.path.exists(os.path.join(_q,'quadri.json')) else {}
ORNATA=pr((.0,.0),(.030,.0),(.034,.010),('v',.062,.034,5),('w',.040,.066,5),(.040,.078),('v',.056,.092,4),('w',.030,.112,5),(.030,.124),('s',.012,.150,6),(.012,.158));SEVERA=pr((0,0),(.036,0),(.040,.010),(.040,.030),('w',.020,.060,5),(.020,.072),(.026,.076),(.010,.098),(.010,.104))
def dipinto(s,M,nome,lar,alt=None,stile='oro',seme=1):
    """un quadro antico con la sua cornice. M: centro, z verso la stanza"""
    u0,v0,u1,v1,k=QA[nome];w=lar;h=alt or lar/k;e=.0015;s.m.raw('quadriA',[[-w/2,-h/2,.016],[w/2,-h/2,.016],[w/2,h/2,.016],[-w/2,h/2,.016]],[[0,0,1]]*4,[[u0+e,v1-e],[u1-e,v1-e],[u1-e,v0+e],[u0+e,v0+e]],[0,1,2,0,2,3],M);m=Muratore('q',seme);f=max(.55,min(1.,min(w,h)/1.1))
    b=(.150 if stile=='oro' else .098)*f;W,H=w+2*b,h+2*b;st,ti=('ferro','oro') if stile=='oro' else ('noce','nero');modanatura(m,st,ti,(ORNATA if stile=='oro' else SEVERA)*f,[(-W/2,-H/2,0),(W/2,-H/2,0),(W/2,H/2,0),(-W/2,H/2,0)],(0,0,1),None,chiusa=True)
    if stile=='oro':
        for sx in(-1,1):
            for sy in(-1,1):rosetta(m,T(sx*(W/2-.06*f),sy*(H/2-.06*f),.052*f),.072*f,'ferro',ti,10)
        for sy in(-1,1):rosetta(m,T(0,sy*(H/2-.045*f),.054*f),.055*f,'ferro',ti,8)
    else:modanatura(m,'ferro','oro',pr((.010,0),('v',.018,.006,3),('w',.010,.012,3)),[(-w/2-.012,-h/2-.012,0),(w/2+.012,-h/2-.012,0),(w/2+.012,h/2+.012,0),(-w/2-.012,h/2+.012,0)],(0,0,1),None,chiusa=True)
    metti(s,m,M)
def ringhiera(s,p0,p1,h=1.0,st='rovere',ti='bruno',passo=.17,testa=(1,1)):
    """balaustra di legno tornito: corrimano sagomato, colonnine a vaso, pilastrini alle estremita'"""
    p0,p1=A(p0,float),A(p1,float);d=p1-p0;L=np.linalg.norm(d[[0,2]]);t=unit(d);m=Muratore('r',int(abs(p0[0]*7+p0[2]*13))+1);V=unit((d[0],0,d[2]));lat=np.cross((0,1,0),V)
    m.trave(p0+[0,.045,0],p1+[0,.045,0],.13,.09,None,ti,(0,1,0),1,.012,0,st)
    PF=pr((.0,-.055),(.012,-.066),(.030,-.066),('v',.048,-.052,4),('v',.072,-.0,6),('w',.048,.052,6) if False else (.066,.028),(.048,.052),('w',.030,.066,4),(.012,.066),(.0,.055))
    modanatura(m,st,ti,PF,[p0+[0,h-.07,0],p1+[0,h-.07,0]],unit(np.cross(lat,t)) if np.cross(lat,t)[1]>0 else -unit(np.cross(lat,t)),None);n=max(2,int(L/passo))
    for i in range(n):
        q=p0+d*(i+.5)/n;hb=h-.16;m.tornio(st,ti,[(.024,0),(.024,.05),(.034,.06),(.036,.075),(.022,.095),(.020,.12),(.036,.19),(.043,.25),(.034,.33),(.020,.42),(.018,.47),(.030,.485),(.030,.505),(.018,.52),(.020,.60),(.024,hb-.10),(.032,hb-.075),(.032,hb-.055),(.022,hb-.04),(.024,hb)],10,T(q[0],q[1]+.09,q[2]))
    for q,on in((p0,testa[0]),(p1,testa[1])):
        if not on:continue
        a=math.degrees(math.atan2(V[0],V[2]));M=T(*q,a);m.blocco(.17,h+.14,.17,M@T(0,-.02,0),st,ti,.012,0,None,False);giro=pr((.05,.0),(.045,.022),('v',.02,.030,4),(.0,.0));modanatura(m,st,ti,giro,[(.085,h+.08,-.085),(.085,h+.08,.085),(-.085,h+.08,.085),(-.085,h+.08,-.085)],(0,1,0),M,chiusa=True)
        m.tornio(st,ti,[(.0,.145),(.030,.142),(.034,.128),(.050,.105),(.068,.065),(.062,.028),(.040,.010),(.045,.0),(.09,-.005)][::-1],14,M@T(0,h+.14,0))
        for r_ in range(4):rosetta(m,M@T(0,h*.62,0,r_*90)@T(0,0,.085),.045,st,ti,6)
    metti(s,m);colbarra(s,p0,p1,.22,h+.12)
def scala_legno(s,p0,p1,w,st='rovere',ti='bruno',sponde=(1,1)):
    """scala di legno: pedate col bordo tondo, alzate, fiancali; per camminarci vale il corpo liscio di prima"""
    tmp=St('t',(0,0,0));scala(tmp,p0,p1,w,bal=(0,0));s.m.col+=tmp.m.col;p0,p1=A(p0,float),A(p1,float);d=p1-p0;ri=d[1];L=math.hypot(d[0],d[2]);t=A([d[0],0,d[2]])/L;lat=np.cross(t,[0,1.,0]);n=max(2,int(round(ri/.17)));m=Muratore('s',5);a=math.degrees(math.atan2(t[0],t[2]))
    for i in range(n):
        q=p0+t*(L*(i+.5)/n)+A([0,ri*(i+1)/n,0]);M=T(*q,a);m.trave((-w/2,-.02,-.0),(w/2,-.02,-.0),L/n+.045,.040,M@T(0,0,-.012),ti,(0,1,0),1,.013,.001,st);m.faccia(st,(w/2,-ri/n-.0,-L/n/2+.012),(-w/2,-ri/n-.0,-L/n/2+.012),(-w/2,-.035,-L/n/2+.012),(w/2,-.035,-L/n/2+.012),M,ti)
    for sg in(-1,1):o=lat*sg*(w/2+.025);m.trave(p0+o+[0,-.02,0]-t*.05,p1+o+[0,-.02,0],.05,.40,None,ti,(0,1,0),1,.010,.001,st)
    m.faccia(st,*[(p0+t*.10+lat*sg*w/2*e+[0,-.10,0]) if k==0 else (p1+lat*sg*w/2*e+[0,-.18,0]) for k,sg,e in((0,1,1),(0,-1,1),(1,-1,1),(1,1,1))],None,ti,None,None,False,True);metti(s,m)
    for sg,on in zip((-1,1),sponde):
        if on:o=lat*sg*(w/2+.025);ringhiera(s,p0+o+[0,.16,0],p1+o+[0,.16,0],.92,st,ti,.21)
def vetrina_finestra(s,a,b,buco,verso,tende=True,mat='casaS',seme=1,traf=True,bottom=.10):
    """tutto quello che sta attorno a una finestra del muro a-b: traforo, cornice, tende"""
    a,b=A(a,float),A(b,float);d=(b-a)/np.linalg.norm(b-a);c=a+d*buco['t'];M,_=sullo(a,b,verso);R_=M.copy();R_[:3,3]=[c[0],buco['y'],c[1]];w,h,k=buco['w'],buco['h'],buco['k']
    if traf:traforo(s,R_@T(0,0,-buco['prof']+.05),w,h,k)
    ogiva(s,R_,w,h,k,pr((-.05,-.03),(-.05,-.012),('v',.026,.030,5),(.026,.045),('c',.012,.075,4),('v',.040,.105,5),(.034,.13),(.0,.14)),capitelli=False)
    m=Muratore('d',seme);m.blocco(w+.40,.10,buco['prof']*.0+.34,R_@T(0,-.10,.10),'levigata','fredda',.02,.001,None,False);metti(s,m)
    if tende:tenda(s,R_@T(0,h+.22,.02),w+.62,h+.22+.35,.52,mat,seme=seme,pieghe=7)
    return R_
# ---------------------------------------------------------------- altre cose piccole
def lume2(s,x,y,z,e=1.5,rt=0):
    """lume da tavolo d'ottone col paralume di vetro verde"""
    m=Muratore('l',3);m.tornio('ferro','oro',[(0,0),(.095,0),(.100,.010),(.085,.020),(.040,.032),(.020,.055),(.014,.10),(.024,.13),(.014,.16),(.012,.27),(.022,.29),(.012,.31),(.012,.43),(.020,.445),(0,.46)],20);m.tubo('ferro','oro',[(.012,.31,0),(.05,.325,0),(.07,.31,0)],.004,5);metti(s,m,T(x,y,z));s.m.lathe('lumeV',[(.030,.445),(.075,.435),(.125,.395),(.160,.330),(.156,.328)],26,T(x,y,z));s.luce(x,y+.29,z,e,ORO,.045,rt)
def pelle_pecora(s,x,y,z,ry,k=1.):
    m=Muratore('p',5);no=rumore_(8);G=[]
    for j in range(9):
        t=j/8;G.append([((.40*t*(1+.16*cos(4*a+20)+.08*cos(2*a)+.05*no((cos(a)*2,sin(a)*2,0))))*cos(a)*k,.034*(1-t**5)+.008*no((t*3*cos(a),1,t*3*sin(a)))*(1-t),(.62*t*(1+.16*cos(4*a+20)+.06*no((cos(a)*2,sin(a)*2,3))))*sin(a)*k) for a in range(0,361,9)])
    telo(m,G,'','pelliccia');metti(s,m,T(x,y+.022,z,ry))
def tenda_letto(s,x,y,z,sx,h,seme):
    """una cortina raccolta contro la colonnina del letto"""
    q=random.Random(seme);n=30;ny=14;P=[]
    for j in range(ny+1):
        t=j/ny;w=.34*(1-.45*math.exp(-((t-.45)/.16)**2))
        for i in range(n+1):u=i/n;f=u*5*2*math.pi+seme;P.append((x+sx*(.0)+.030*math.sin(f)*(.7+.5*t),y+h*(1-t),z+(u-.5)*w))
    G=A(P).reshape(ny+1,n+1,3);N=np.cross(np.gradient(G,axis=0),np.gradient(G,axis=1));N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9);N*=np.sign((N[...,0]*sx).mean() or 1);U=np.stack([np.linspace(0,1.,n+1)[None].repeat(ny+1,0),np.linspace(0,h*.5,ny+1)[:,None].repeat(n+1,1)],-1);I=[]
    for j in range(ny):
        for i in range(n):a=j*(n+1)+i;I+=[a,a+n+1,a+n+2,a,a+n+2,a+1]
    I=np.array(I).reshape(-1,3);p=G.reshape(-1,3);nn=N.reshape(-1,3);g=np.einsum('ij,ij->i',np.cross(p[I[:,1]]-p[I[:,0]],p[I[:,2]]-p[I[:,0]]),nn[I[:,0]])<0;I[g]=I[g][:,::-1];s.m.raw('casaS',p,nn,U.reshape(-1,2),I)
def letto_c(s,x,y,z,i,h=2.42):
    """letto gotico col baldacchino e le cortine della Casa"""
    ogg(s,'letto_v',x,y,z,0,1.);s.m.colbox(1.5,.62,2.2,T(x,y,z));m=Muratore('b',i);w,l=.86,1.16
    for a in(-1,1):
        for b in(-1,1):m.tornio('noce','',[(.045,0),(.050,.05),(.034,.08),(.030,.55),(.040,.60),(.028,.66),(.024,1.5),(.034,1.56),(.026,1.62),(.024,h-.05),(.034,h)],10,T(x+a*w,y,z+b*l));m.tornio('ferro','oro',[(.028,0),(.040,.03),(.030,.07),(.0,.12)],10,T(x+a*w,y+h+.10,z+b*l));tenda_letto(s,x+a*w,y+.05,z+b*(l-.22),a,h-.05,i*4+a+b*2)
    for a in(-1,1):m.trave((x+a*w,y+h+.04,z-l-.05),(x+a*w,y+h+.04,z+l+.05),.07,.11,None,'',(0,1,0),1,.008,0,'noce')
    for b in(-1,1):m.trave((x-w-.05,y+h+.04,z+b*l),(x+w+.05,y+h+.04,z+b*l),.07,.11,None,'',(0,1,0),1,.008,0,'noce')
    metti(s,m)
    for f,yy in((-1,h+.0),(1,h+.02)):faccia(s,'casaS',[[x-w,y+yy,z-l],[x+w,y+yy,z-l],[x+w,y+yy,z+l],[x-w,y+yy,z+l]],(0,f,0),.5)
    for b in(-1,1):       # la balza
        G=[[(x-w+2*w*q/28,y+h+.0-k*.16-(.05*abs(math.sin(q/28*math.pi*6)) if k else 0),z+b*(l+.045+.010*math.sin(q*1.3))) for q in range(29)] for k in(0,1)];P=A(G).reshape(-1,3);J=[]
        for q in range(28):J+=[q,q+29,q+30,q,q+30,q+1]
        s.m.raw('casaC',P,[[0,0,b]]*58,[[p[0]*.5,-p[1]*.5] for p in P],J if b<0 else A(J,int).reshape(-1,3)[:,::-1].ravel())
def cornice_muro(s,a,b,y,verso,prof=None,st='levigata',ti='conci'):
    """un corso di pietra sagomato lungo tutto il muro"""
    M,L=sullo(a,b,verso);m=Muratore('c',int(y*10));modanatura(m,st,ti,pr((.0,-.07),(.030,-.055),('v',.060,-.030,4),('w',.040,.010,4) if False else (.060,.0),(.085,.012),(.092,.050),(.0,.085)) if prof is None else prof,[(0,y,0),(L,y,0)],(0,0,1),M);metti(s,m)
def candelabro_t(s,x,y,z,ry=0,e=1.5,rt=0):ogg(s,'candelabro',x,y,z,ry,1.);[s.luce(x+.385*cos(k*72),y+1.62,z+.385*sin(k*72),e/6,CALDO,.02) for k in range(5)];s.luce(x,y+1.80,z,e/6,CALDO,.02,rt);s.m.colcyl(.22,1.6,T(x,y,z),6)
NUOVE={}
def rifatta(f):NUOVE[f.__name__]=f;STANZE[f.__name__]=f;return f
@rifatta
def comune():
    """sala comune della Casa: camino grande, boiserie a pergamena, soppalco coi letti, finestre con le tende della Casa"""
    s=St('comune',(0,7,24),.8);X,Z0,Z1,Y=9.5,14.5,33.5,7.;H=13.4;SP=10.5;zs=27.4;zc=21.2;L,D,F_,R_=((-X,Z0),(-X,Z1)),((X,Z0),(X,Z1)),((-X,Z0),(X,Z0)),((-X,Z1),(X,Z1));CE=(0,24);hb=1.55
    fin=lambda t:B(t,8.75,1.5,3.45,prof=.62,vetro='piombo',mont=0,cor=0);sin_=[fin(2.1),fin(11.2)];por=B(X,Y,2.6,4.2,prof=1.25,cor=0);alte=[B(t,11.6,1.5,1.7,.8,prof=.5,vetro='piombo',mont=0,cor=0) for t in(3.2,9.5,15.8)];gr=B(3.0,8.3,2.0,3.9,prof=.7,vetro='piombo',mont=0,cor=0)
    parete(s,*F_,Y,H,buchi=[por],zocc=False);parete(s,*R_,Y,H,buchi=alte,zocc=False);parete(s,*D,Y,H,buchi=[gr],zocc=False);parete(s,*L,Y,H,buchi=sin_,zocc=False)
    for q in sin_:vetrina_finestra(s,*L,q,CE,seme=int(q['t']))
    vetrina_finestra(s,*D,gr,CE,seme=9)
    for q in alte:vetrina_finestra(s,*R_,q,CE,tende=False,seme=4)
    ogiva(s,T(0,Y,Z0),2.6,4.2);boiserie(s,*F_,Y,hb,CE,buchi=[(X-1.3-.34,X+1.3+.34)],fregio=False);boiserie(s,*L,Y,hb,CE,buchi=[(zc-Z0-2.05,zc-Z0+2.05)],fregio=False);boiserie(s,(X,Z0),(X,20.2),Y,hb-.42,CE,fregio=False);boiserie(s,(4.05,Z1),(X,Z1),Y,hb,CE,fregio=False)
    for q in(L,F_,D):cornice_muro(s,*q,SP-.02,CE)
    assito(s,-X,X,Z0,Z1,Y,seme=3);cassettoni(s,-X,X,Z0,Z1,H,6,6)
    # il soppalco
    assito(s,-X,X,zs+.02,Z1,SP,seme=5,asse='x');m=Muratore('sop',3)
    _tavole(m,-X,X,zs,Z1,.24,lambda u,v:(u,SP-.07,v),(0,-1,0),('soffitto','cera_v'),'noce')
    for i in range(14):x=-X+.35+i*(2*X-.7)/13;m.trave((x,SP-.15,zs+.1),(x,SP-.15,Z1),.13,.17,None,'bruno',(0,1,0),2,.012,.003,'rovere')
    m.trave((-X,SP-.26,zs+.02),(X,SP-.26,zs+.02),.30,.48,None,'bruno',(0,1,0),4,.020,.003,'rovere');FR=pr((.0,-.05),(.030,-.04),('v',.055,-.012,4),(.055,.012),('s',.018,.05,6),(.0,.055))
    for y_ in(SP-.44,SP-.06):modanatura(m,'rovere','bruno',FR,[(X,y_,zs-.13),(-X,y_,zs-.13)],(0,0,-1))
    for i in range(16):rosetta(m,T(-X+.6+i*(2*X-1.2)/15,SP-.25,zs-.132,180),.075,'rovere','bruno',8)
    for x in(-4.2,3.6):
        z=zs+.10;m.blocco(.40,.22,.40,T(x,Y,z),'levigata','fredda',.02,.001,None,False);m.tornio('rovere','bruno',[(.165,.22),(.165,.30),(.140,.33),(.155,.38),(.120,.44),(.112,.50),(.106,1.6),(.100,2.45),(.125,2.50),(.105,2.56),(.140,2.70),(.190,2.82),(.200,2.86),(.200,2.92),(0,2.92)],20,T(x,Y,z),cy=lambda y:(1,1,1))
        for a in range(8):an=a*45+22.5;m.tubo('rovere','bruno',[(x+(.108-.006*t)*cos(an),Y+.52+1.9*t,z+(.108-.006*t)*sin(an)) for t in(0,.5,1)],.016,6)
        for sg in(-1,1):
            pts=[(x+sg*(.10+.95*(1-cos(90*t))),Y+2.05+.97*sin(90*t),z) for t in np.linspace(0,1,8)]
            for p,q in zip(pts,pts[1:]):m.trave(p,(q[0]+(q[0]-p[0])*.06,q[1]+(q[1]-p[1])*.06,z),.10,.13,None,'bruno',(0,1,0) if abs(q[1]-p[1])<abs(q[0]-p[0]) else (1,0,0),1,.012,0,'rovere',teste=False)
        s.m.colcyl(.20,SP-Y,T(x,Y,z),8)
    metti(s,m);ringhiera(s,[-X+.1,SP,zs+.05],[6.95,SP,zs+.05]);scala_legno(s,[8.1,Y,20.4],[8.1,SP,27.4],1.9)
    for i,x in enumerate((-7.9,-4.4,-.9,2.6)):
        z=32.2;letto_c(s,x,SP,z,i);ogg(s,'forziere',x,SP,z-1.72,180,1.05,True);sc(s,'round_wooden_table_02',1400,x+1.28,SP,z+.75,20*i,.66,(.5,.5,.5));candele(s,x+1.28,SP+.495,z+.75,2,.05,i+3,1.1,.5 if i%2==0 else 0);s.posto('letto%d'%i,x,SP+.6,z,180)
        if i<3:tappeto(s,x+1.75,SP,30.4,90,1.3,2.0,'tappetoB',seme=i)
    # camino e quel che c'e' sopra
    C=T(-X,Y,zc,90);ym=camino(s,C,soff=H-Y);cornice_q(s,C@T(0,4.42,.80),1.4,1.8,6,'ritratto_comune');sm=lambda x,z=1.04:(C@A([x,ym,z,1]))[:3]
    for x,n,se in((-1.45,3,2),(1.42,3,5)):p=sm(x);candele(s,*p,n,.085,se,1.5,.0)
    p=sm(0,1.02);sc(s,'mantel_clock_01',3000,*p,90,1.7);p=sm(-.82,1.05);sc(s,'brass_vase_02',1800,*p,30,.62);p=sm(.80,1.05);ogg(s,'teschio',*p,115,1.15);p=sm(1.02,1.05);libri_a_terra(s,*p,3,8)
    # attorno al fuoco
    def poltrona(px,pz,ry,w=.95):ogg(s,'divano_v' if w>1.5 else 'poltrona_v',px,Y,pz,ry,1);s.m.colbox(w+.1,.95,.85,T(px,Y,pz,ry))
    tappeto(s,-5.2,Y,zc,0,4.4,5.6,'tappetoC',seme=1);poltrona(-3.7,zc,-90,1.9);poltrona(-6.2,zc-2.5,25);poltrona(-6.2,zc+2.5,155);sc(s,'gothic_coffee_table',5200,-5.45,Y+.02,zc,90,.80,(1.1,.46,1.1));tv=Y+.02+.448
    sc(s,'tea_set_01',4200,-5.42,tv,zc+.12,80,.72);candele(s,-5.72,tv,zc-.30,3,.075,4,1.1);sc(s,'binder_notebook',500,-5.2,tv,zc-.33,130,.6);libri_a_terra(s,-5.05,tv,zc+.40,2,6)
    coperta(s,-3.80,Y+.505,zc+.62,82);cuscino(s,-3.62,Y+.60,zc-.62,-80,.40,'oro',62);cuscino(s,-3.58,Y+.60,zc+.10,-100,.36,'blu',60);cuscino(s,-6.75,Y+.10,zc+.95,20,.52,'bordo');cuscino(s,-4.65,Y+.10,zc+1.75,75,.55,'verde',4);pelle_pecora(s,-6.95,Y+.012,zc-.10,8,1.05)
    for px,pz,se in((-7.15,zc-3.05,3),(-7.05,zc+3.10,6)):sc(s,'round_wooden_table_02',1800,px,Y,pz,30,.70,(.52,.5,.52));candele(s,px+.08,Y+.525,pz,2,.05,se,.9);sc(s,'brass_goblets',1200,px-.10,Y+.525,pz+.06,40,.50,nodi=['01'])
    libri_a_terra(s,-6.95,Y,zc-1.85,5,3);libri_a_terra(s,-3.0,Y,zc+1.45,4,9);s.posto('poltrona0',-3.95,Y,zc-.45,-90);s.posto('poltrona1',-6.05,Y,zc-2.3,25);s.posto('poltrona2',-6.05,Y,zc+2.3,155);s.posto('focolare',-6.9,Y,zc,-90)
    # la legna accanto al fuoco
    m=Muratore('lg',4)
    for i in range(3):
        for j in range(5-i):ceppo(m,T(-.36+j*.18+i*.09,.09+i*.155,0,m.r.uniform(-3,3))@T(0,0,0,0,1,90),.52+m.r.uniform(-.05,.05),.085,40+i*7+j,'bruno' if (i+j)%3 else 'tabacco')
    metti(s,m,T(-9.05,Y,zc+2.45,90))
    # studio sotto il soppalco
    for i in range(6):ogg(s,'libreria',-7.85+i*2.14,Y,Z1-.24,180,1.);s.m.colbox(2.1,3.,.45,T(-7.85+i*2.14,Y,Z1-.24))
    scaletta(s,-2.45,Y,Z1-.46,180,2.95)
    for px in(-6.6,-1.2):
        ogg(s,'tavolo_t',px,Y,30.4,0,1.);s.m.colbox(2.6,.8,1.3,T(px,Y,30.4));lume2(s,px+.78,Y+.80,30.4,2.2,.8);libroap(s,px-.3,Y+.81,30.12,10,1.1);libri_a_terra(s,px-.95,Y+.80,30.6,4,int(px*-10));scrittoio(s,px+.25,Y+.80,30.25,180,int(px*-7));libroap(s,px+.35,Y+.81,30.72,190,1.05)
        for sg in(-1,1):ogg(s,'panca2',px,Y,30.4+sg*1.05,0,1,True)
        s.posto('studio%d'%int(px<-3),px+.4,Y,29.4,0);tappeto(s,px,Y,30.4,90,2.5,3.9,'tappetoB',seme=int(px*-3))
    sc(s,'GothicCabinet_01',7000,-X+.62,Y,29.6,90,1.,(1.7,2.3,1.0));sc(s,'vintage_grandfather_clock_01',5200,-X+.30,Y,27.05,90,1.08,(.6,2.2,.4));sc(s,'marble_bust_01',2600,-X+.55,Y+2.36,29.6,80,1.)
    # tavolo da gioco davanti alla finestra
    sc(s,'round_wooden_table_01',4200,4.6,Y+.012,17.4,10,.78);s.m.colcyl(.52,.78,T(4.6,Y,17.4),10);sc(s,'chess_set',9000,4.6,Y+.012+.782,17.4,90,.98);sc(s,'brass_goblets',900,4.98,Y+.794,17.68,0,.45,nodi=['02']);candele(s,4.30,Y+.794,17.76,2,.05,7,1.0,.6);ogg(s,'sedia',3.48,Y,17.4,90,1);ogg(s,'sedia',5.72,Y,17.4,-90,1);s.posto('gioco',5.7,Y,17.4,-90);tappeto(s,4.6,Y,17.4,90,2.9,3.7,'tappetoB',seme=5)
    # tavolo grande dei compiti
    ogg(s,'tavolone',1.6,Y,23.6,0,(1,1,1.2));s.m.colbox(1.4,.8,3.7,T(1.6,Y,23.6));s.posto('compiti0',.55,Y,23.0,90);s.posto('compiti1',2.65,Y,24.3,-90)
    for sg in(-1,1):ogg(s,'panca',1.6+sg*1.15,Y,23.6,-90*sg,(1.6,1,1),True)
    candele(s,1.6,Y+.80,23.6,5,.12,12,2.4,.9);libroap(s,1.25,Y+.81,22.95,80,1.15);libroap(s,2.0,Y+.81,24.3,-95,1.1);libri_a_terra(s,1.8,Y+.80,22.35,5,13);libri_a_terra(s,1.4,Y+.80,25.05,3,14);scrittoio(s,1.55,Y+.80,24.4,-90,3);scrittoio(s,1.62,Y+.80,22.9,90,8);sc(s,'carved_wooden_plate',900,2.02,Y+.80,23.35,0,.9);sc(s,'food_apple_01',500,1.98,Y+.83,23.35,0,.9);sc(s,'food_pears_asian_01',500,2.07,Y+.83,23.40,0,.9);ogg(s,'pergamena',1.5,Y+.80,23.9,30,1.1)
    # accanto alla porta: bacheca, bauli, scope; di la' il canterano con lo specchio
    bx,by,bz=-4.9,Y+hb+.16,Z0+.02;m=Muratore('b',9);m.faccia('assi',(bx-1.25,by,bz+.03),(bx+1.25,by,bz+.03),(bx+1.25,by+1.35,bz+.03),(bx-1.25,by+1.35,bz+.03),None,'bruno');modanatura(m,'rovere','bruno',pr((0,0),(.045,0),(.050,.012),('v',.070,.040,4),('s',.036,.085,6),(.034,.10),(.028,.105)),[(bx-1.33,by-.08,bz),(bx+1.33,by-.08,bz),(bx+1.33,by+1.43,bz),(bx-1.33,by+1.43,bz)],(0,0,1),chiusa=True);metti(s,m)
    for q,(u,v,w,h,g) in enumerate(((-.95,.78,.34,.46,-4),(-.50,.72,.42,.56,3),(.05,.84,.36,.40,-2),(.52,.68,.40,.58,5),(.98,.80,.30,.42,-6),(-.85,.18,.44,.38,4),(-.22,.14,.40,.48,-3),(.40,.12,.34,.42,2),(.90,.16,.40,.50,-5))):
        P=[];U=[];J=[];n=6
        for j in range(n+1):
            for i in(0,1):t=j/n;P.append(((i-.5)*w,-h*(1-t)*1.+h,.006+q*.0015+.020*max(0,.45-t)**1.5*(1.4 if i else .8)));U.append((i*.4,t*.5))
        for j in range(n):a=j*2;J+=[a,a+1,a+3,a,a+3,a+2]
        s.m.raw(['carta','cera','carta'][q%3],P,[[0,0,1]]*len(P),U,J,T(bx+u,by+v,bz+.034)@T(0,0,0,0,1,0,g));s.m.lathe('oroP',[(0,.0),(.018,.01),(0,.03)],8,T(bx+u,by+v+h*.93,bz+.048,rx=90))
    s.posto('bacheca',bx,Y,Z0+1.3,180);ogg(s,'barile',-8.85,Y,15.35,0,.85,True);ogg(s,'scopa',-8.25,Y+1.60,14.95,8,1.1,rx=78);ogg(s,'scopa',-7.9,Y+1.61,14.92,-6,1.1,rx=80);ogg(s,'forziere',-7.0,Y,15.05,0,1.15,True)
    sc(s,'GothicCommode_01',5200,4.55,Y,Z0+.42,0,1.12,(1.3,1.35,.65));sc(s,'ornate_mirror_01',2600,4.55,Y+hb+.20,Z0+.045,0,1.55);candele(s,4.15,Y+1.355,Z0+.42,3,.08,21,1.2,.6);sc(s,'antique_ceramic_vase_01',2200,4.98,Y+1.355,Z0+.40,0,.78);sc(s,'vintage_cabinet_01',7000,7.55,Y,Z0+.42,0,1.,(2.0,2.2,.65));sc(s,'seadogs_compass',700,4.55,Y+1.355,Z0+.50,20,1.2)
    for x in(-2.15,2.15):candelabro_t(s,x,Y,15.15,20*x,1.7,.7)
    # sotto la scala
    ogg(s,'forziere',8.5,Y,25.9,-90,1.25,True);ogg(s,'cassa',8.35,Y,24.6,12,.95,True);ogg(s,'barile2',8.75,Y,23.6,0,.9,True);libri_a_terra(s,8.3,Y+.84,24.55,5,17);sc(s,'kite_shield',2400,0,11.45,Z0+.10,0,.95);s.posto('gonf0',-5.3,13.2,14.62,0);s.posto('gonf1',6.6,13.2,14.62,0);s.posto('gonf2',-9.42,13.2,31.7,90)
    for sg in(-1,1):metti(s,vero('antique_estoc',1500,scala=1.05),T(0,11.98,Z0+.06,0,1,0,sg*52)@T(0,-.75,0))
    # quadri e un arazzo
    dipinto(s,T(4.55,Y+4.15,Z0+.088),'burrasca',1.9);dipinto(s,T(7.75,Y+3.35,Z0+.088),'galeone',.95,None,'noce',3);dipinto(s,T(-7.2,Y+3.75,Z0+.088),'saggio',1.0,None,'oro',5);dipinto(s,T(6.8,Y+2.55,Z1-.03,180),'castello',1.5,None,'noce',7);dipinto(s,T(X-.03,Y+2.75,14.95+.62,-90),'basilisco',.62,None,'noce',8);dipinto(s,T(-X+.03,SP+1.75,29.0,90),'giunche',1.5,None,'noce',9)
    # luci
    lampadario(s,-3.2,10.75,zc,H,1.,30,1.8);lampadario(s,4.8,10.95,18.6,H,.82,18,1.4)
    for x,z,ry in((-3.3,Z0,0),(3.3,Z0,0),(-X,18.35,90),(-X,23.98,90),(X,19.95,-90)):braccio(s,T(x,Y+3.0,z,ry),1.9)
    for px in(-7,.0,5):lanterna(s,px,SP-1.1,30.4,SP-.3,3.0,rt=.9 if px==0 else 0,s=1.4)
    for px in(-6.2,-2.6,.9):lanterna(s,px,12.2,30.6,H-.1,2.4,rt=.8 if px==-2.6 else 0,s=1.3)
    s.posto('comune_in',0,Y,16.0,0);return s
