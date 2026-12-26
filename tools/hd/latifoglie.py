"""Querce, faggi, betulle, salici e cespugli: rami che crescono dentro una chioma, con le fronde vere di fronde.py."""
import sys,os,math,glob,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import Mesh,write;from scarica import cartella,prendi
A='/home/claude/marea-arcana/assets/hd/';M='/home/claude/marea-arcana/assets/models/alberi/'
n_=lambda v:v/(np.linalg.norm(v)+1e-9)
def ruota(v,ax,a):ax=n_(ax);return v*math.cos(a)+np.cross(ax,v)*math.sin(a)+ax*(ax@v)*(1-math.cos(a))
class Chioma:
    """ellissoide bitorzoluto: dice quanto un ramo puo' allungarsi in una direzione"""
    def __init__(s,c,r,r0,bozzi=.18,seme=0):s.c=np.array(c,float);s.r=np.array(r,float);g=np.random.default_rng(seme);s.d=[n_(g.normal(size=3)) for _ in range(14)];s.a=g.uniform(-1,1,14)*bozzi;s.r0=r0
    def f(s,p):
        q=(p-s.c)/s.r;l=np.linalg.norm(q);d=q/(l+1e-9);b=1+sum(a*max(0,(d@e))**6 for a,e in zip(s.a,s.d));return l/b
    def spazio(s,p,d,m=60.):
        lo,hi=0.,m
        if s.f(p+d*.1)>1:return .3
        for _ in range(14):
            k=(lo+hi)/2
            if s.f(p+d*k)<1:lo=k
            else:hi=k
        return lo
def linea(g,p,d,L,n,nodi,su,giu=0.):
    P=[p.copy()];d=n_(d);k=g.normal(size=3)*nodi
    for i in range(n):
        k=k*.6+g.normal(size=3)*nodi*.8;d=n_(d+k/ max(n,1)*2.2+np.array([0,su/n-giu*(i/n)**1.5/n*2,0]));p=p+d*L/n;P.append(p.copy())
    return np.array(P)
def tubo(m,mat,P,r,seg,giri=1.,radici=0.,g=None,vs=1.,S=1.):
    """tubo con la corteccia: u gira un numero intero di volte, v in metri"""
    n=len(P);V=[];N=[];U=[];I=[];C=[];T=np.gradient(P,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9;a=n_(np.cross(T[0],[.13,.02,1.]));L=0;ph=g.uniform(0,6.28) if g is not None else 0.;k=max(1,round(6.283*r[min(1,n-1)]*vs))
    for i in range(n):
        a=n_(a-T[i]*(a@T[i]));b=np.cross(T[i],a)
        if i:L+=np.linalg.norm(P[i]-P[i-1])
        for j in range(seg+1):
            w=2*math.pi*j/seg;d=a*math.cos(w)+b*math.sin(w);rr=r[i]
            if radici:h=P[i][1];rr*=1+(.55+.55*max(0,math.cos(w*5+ph))+.25*math.cos(w*2+ph*2))*math.exp(-max(h,0)/radici)
            V.append(P[i]+d*rr);N.append(d);U.append((j/seg*k,-L*vs));o=min(1.,.45+max(P[i][1],0)*.5);C.append((o,1,1,1))
    for i in range(n-1):
        for j in range(seg):q=i*(seg+1)+j;w=q+seg+1;I+=[q,q+1,w,w,q+1,w+1]
    m.raw(mat,np.array(V)*S,N,U,I,None,C)
def albero(nome,fronda,cort,H,tronco,r0,chioma,primi=11,ang=(38,72),secondi=6,ang2=(35,60),carta=1.05,passo=.42,nodi=.16,su=.35,giu=0.,capi=1,apre_capi=28,bozzi=.2,seme=1,radici=.45,terzi=True,pende=0.,lod=(1.0,.34,1.75),giri_c=3.,vs=1.5,min_fuori=.42,pieghe=.10,vivo=True,scala_lod1=None,seg0=14,steli=1,coppia=.35,S=1.,sottili=.009):
    g=np.random.default_rng(seme);CH=Chioma(*chioma,bozzi=bozzi,seme=seme+50);rami=[];punte=[]   # rami: (linea, raggi, livello)
    for st in range(steli):
        base=np.zeros(3) if steli==1 else np.array([math.cos(st*2.4),0,math.sin(st*2.4)])*r0*3.2*math.sqrt(st/steli);d0=np.array([g.normal(0,.05),1,g.normal(0,.05)]) if steli==1 else n_(base*(.9/r0/3)+np.array([g.normal(0,.2),1.,g.normal(0,.2)]))
        Lt=H*(1. if capi==1 else tronco) if steli==1 else H*g.uniform(.7,1.)
        T=linea(g,base,d0,Lt,14 if capi==1 else 7,nodi*.30,.15);T[0,1]-=.4 if steli==1 else .12
        if capi==1:
            R=r0*(1-np.linspace(0,1,len(T))**1.25*.94);rami.append((T,R,0));madri=[(T,R,tronco,1.)]
        else:
            R=r0*np.linspace(1,.80,len(T));td=n_(T[-1]-T[-2]);cp=((.32,.97),(.62,.85),(.86,.63),(1.02,.33),(1.08,.02))      # in cima il tronco si chiude a cupola: i rami principali ne escono, senza il gradino del tubo tagliato
            rami.append((np.concatenate([T,[T[-1]+td*r0*.80*x for x,_ in cp]]),np.concatenate([R,[r0*.80*y for _,y in cp]]),0));madri=[]
            for c in range(capi):
                az=c*2*math.pi/capi+g.uniform(-.4,.4);an=math.radians(apre_capi*g.uniform(.7,1.25));d=n_(np.array([math.cos(az)*math.sin(an),math.cos(an),math.sin(az)*math.sin(an)]));p=T[-1]-np.array([0,r0*.4,0]);L=CH.spazio(p,d)*g.uniform(.88,1.0);l=linea(g,p,d,L,11,nodi,su);rr=r0*.80*capi**-.42*(1-np.linspace(0,1,len(l))**1.1*.90);rq=rr.copy();rq[0]*=1.38;rq[1]*=1.12;rami.append((l,rq,1));madri.append((l,rr,.22,.8))
        az=g.uniform(0,6.28)
        for l,rr,t0,_ in madri:
            np_=primi if capi==1 else max(3,round(primi/capi))
            for i in range(np_):
                t=t0+(1-t0)*((i+g.uniform(.1,.9))/np_)**.92*.97;k=t*(len(l)-1);j=min(int(k),len(l)-2);p=l[j]+(l[j+1]-l[j])*(k-j);T_=n_(l[j+1]-l[j]);az+=2.4+g.uniform(-.35,.35);lat=n_(np.cross(T_,[math.cos(az),.1,math.sin(az)]));an=math.radians(ang[1]+(ang[0]-ang[1])*t+g.uniform(-8,8));d=n_(T_*math.cos(an)+lat*math.sin(an));L=min(CH.spazio(p,d)*g.uniform(.82,1.02),H*.6);r=min(rr[j]*.62,.012+L*.020)
                if L<.4:continue
                q=linea(g,p,d,L,max(4,int(L/.7)),nodi,su,giu);rq=r*(1-np.linspace(0,1,len(q))**.9*.85);rami.append((q,rq,2));punte.append((q,.45,1.))
                az2=g.uniform(0,6.28);n2=max(2,int(secondi*min(1.,L/ (H*.30))))
                for a in range(n2):
                    t2=.22+.76*(a+g.uniform(.1,.9))/n2;k=t2*(len(q)-1);j=min(int(k),len(q)-2);p2=q[j]+(q[j+1]-q[j])*(k-j);T2=n_(q[j+1]-q[j]);az2+=2.4+g.uniform(-.4,.4);la=n_(np.cross(T2,[math.cos(az2),.25,math.sin(az2)]));an=math.radians(g.uniform(*ang2));d2=n_(T2*math.cos(an)+la*math.sin(an));L2=min(CH.spazio(p2,d2)*g.uniform(.80,1.0),L*g.uniform(.38,.62));
                    if L2<.25:continue
                    s2=linea(g,p2,d2,L2,max(3,int(L2/.6)),nodi*1.1,su*.6,giu*1.5);rs=max(.007,rq[j]*.5)*(1-np.linspace(0,1,len(s2))**.9*.8);rami.append((s2,rs,3));punte.append((s2,.16,1.))
    # le fronde: lungo gli ultimi rami, col palmo verso il cielo e verso fuori
    carte=[]
    if vivo:
        for l,t0,t1 in punte:
            le=np.linalg.norm(np.diff(l,axis=0),axis=1).sum();n=max(1,int(le*(t1-t0)/passo));sg=1 if g.random()<.5 else -1
            for i in range(n+1):
                t=t0+(t1-t0)*(i/n if n else 1.);k=min(t,.999)*(len(l)-1);j=int(k);p=l[j]+(l[min(j+1,len(l)-1)]-l[j])*(k-j);T_=n_(l[min(j+1,len(l)-1)]-l[max(j-1,0)] if j+1>=len(l) else l[j+1]-l[j]);fu=CH.f(p)
                if fu<min_fuori and g.random()>.25:continue
                sg=-sg;fuori=n_((p-CH.c)/CH.r**1.2);su_=n_(np.array([0,1.,0])*.8+fuori*.9+g.normal(size=3)*.34);lat=n_(np.cross(T_,su_));a=0. if i==n else math.radians(g.uniform(30,62))*sg;d=n_(T_*math.cos(a)+lat*math.sin(a)+np.array([0,-pende,0])+g.normal(size=3)*.12);carte.append((p,d,su_,carta*g.uniform(.78,1.2),fu,int(g.integers(4)),g.random()))
    out=[]
    for l in (0,1):
        m=Mesh(f'{nome}_{l}')
        for P,R,liv in rami:
            if l==0:
                if liv==3 and R[0]<sottili and len(rami)>260 and vivo:continue
                seg=seg0 if liv==0 else (9 if liv==1 else (6 if liv==2 and R[0]>.045 else (4 if liv==2 else 3)));Q,RR=P,R
                if liv>=2:s=np.linspace(0,len(P)-1,max(3,int(len(P)*.62))).round().astype(int);Q,RR=P[s],R[s]
            else:
                if liv==3 or (liv==2 and R[0]<.05):continue
                seg={0:7,1:5,2:3}[liv];s=np.linspace(0,len(P)-1,max(3,len(P)//3)).round().astype(int);Q,RR=P[s],R[s]
            tubo(m,cort,Q,RR,seg,giri_c*max(RR[0]/r0,.25) if liv<2 else 1,radici if liv==0 and steli==1 else 0.,np.random.default_rng(seme),vs,S)
        if vivo:
            fm='f_'+fronda;P=[];N=[];U=[];I=[];C=[];gg=np.random.default_rng(seme+9)
            for (p,d,su_,k,fu,v,q) in carte:
                if l==1:
                    if q>lod[1]:continue
                    k=k*lod[2]
                def una(d,su_,k,giro,pz):
                    z=n_(su_-d*(su_@d));x=np.cross(d,z);x2=x*math.cos(giro)+z*math.sin(giro);z2=z*math.cos(giro)-x*math.sin(giro);u0,v0=(v%2)*.5,(v//2)*.5;o=len(P)
                    ao=np.clip(.30+.70*fu**1.6,0,1)*(.72+.28*np.clip((p[1]-CH.c[1])/CH.r[1]*.5+.5,0,1))
                    for j in range(pz+1):
                        t=j/pz;c=p+d*k*(t-.02)-z2*pieghe*k*t*t*1.4
                        for s in(-1,1):
                            w=c+x2*s*k*.5;P.append(w);f=n_((w-CH.c)/CH.r);N.append(n_(f*.62+z2*.42+np.array([0,.18,0])));U.append((u0+(s+1)*.25,v0+(1-t)*.5));C.append((ao,1,1,1))
                    for j in range(pz):a=o+j*2;I.extend([a,a+1,a+3,a,a+3,a+2])
                una(d,su_,k,0.,2 if l==0 else 1)
                if gg.random()<(coppia if l==0 else .5):una(d,su_,k*.95,math.pi/2+gg.uniform(-.4,.4),1)
            m.raw(fm,np.array(P)*S,N,U,I,None,C)
        out.append(m)
    write(M+nome+'.glb',out);V=np.concatenate([a[0] for l in out[0].p.values() for a in l]);print(nome,'triangoli',out[0].tris(),out[1].tris(),'fronde',len(carte),'alto %.1f largo %.1f'%(V[:,1].max(),np.abs(V[:,[0,2]]).max()),{k:sum(len(a[3])//3 for a in v) for k,v in out[0].p.items()},flush=True)
def abete(nome,H,Rm,r0,seme=1,passo_v=.42,rami=6.5,pianta='pino1',spoglio=.03):
    """abete giovane, fitto fino a terra: palchi di rami coperti dalle fronde fotografate dell'abete grande"""
    g=np.random.default_rng(seme);out=[];T_=linea(g,np.zeros(3),np.array([g.normal(0,.02),1,g.normal(0,.02)]),H,16,.03,.1);T_[0,1]-=.3;R=r0*(1-np.linspace(0,1,len(T_))**1.0*.97);RR=[];K=[]
    y=H*spoglio;az=0.
    while y<H*.985:
        f=1-y/H;n=max(3,int(rami*(.55+.45*min(1,f*2.5))+g.uniform(-.5,.9)))
        for i in range(n):
            az=i*2*math.pi/n+g.uniform(-.3,.3)+y*3.1;yy=y+g.uniform(-.5,.5)*passo_v;f2=max(0,1-yy/H);L=Rm*(f2**.78)*g.uniform(.80,1.10)+.16;an=math.radians(np.interp(f2,[0,.15,.5,1],[52,34,8,-8])+g.uniform(-6,6));d=np.array([math.cos(az)*math.cos(an),math.sin(an),math.sin(az)*math.cos(an)]);k=np.interp(yy,T_[:,1],np.arange(len(T_)));p=np.array([np.interp(k,np.arange(len(T_)),T_[:,q]) for q in range(3)]);l=linea(g,p,d,L,5,.10,.10 if f2<.3 else .16);RR.append((l,max(.006,L*.011)*(1-np.linspace(0,1,6)*.8)))
            m=max(1,int(L/.34));lat=n_(np.cross(d,[0,1.,0]))
            for j in range(m+1):
                t=(j+.35)/(m+.35) if j<m else 1.;c=t*(len(l)-1)*.999;q=int(c);b=l[q]+(l[q+1]-l[q])*(c-q);D=n_(l[q+1]-l[q]);sg=[0] if j==m else [1,-1]
                for s in sg:
                    a=math.radians(g.uniform(42,58))*s;e=n_(D*math.cos(a)+lat*math.sin(a)+np.array([0,-.10,0])+g.normal(size=3)*.07);sz=(.50+.42*L*(1-t)*.9+.12)*g.uniform(.85,1.15) if s else min(.95,.42+L*.22);up=n_(np.array([0,1.,0])+D*.12+g.normal(size=3)*.16);K.append((b,e,up,sz,f2,t,int(g.integers(12)),g.random()))
        y+=passo_v*(.62+.38*f)
    for l_ in (0,1):
        m=Mesh(f'{nome}_{l_}');q=np.linspace(0,len(T_)-1,14 if l_==0 else 5).round().astype(int);tubo(m,'c_'+pianta,T_[q],R[q],10 if l_==0 else 5,1,.3,np.random.default_rng(1),.5)
        if l_==0:
            for l,r in RR:
                if r[0]>.010:s=[0,2,5];tubo(m,'r_'+pianta,l[s],r[s],3,1,0.,None,.8)
        P=[];N=[];U=[];I=[];C=[]
        for (b,e,up,sz,f2,t,k,z) in K:
            if l_==1:
                if z>.30:continue
                sz*=1.72
            x=n_(np.cross(e,up));zz=np.cross(x,e);zz=-zz if zz[1]<0 else zz;o=len(P);pz=2 if l_==0 else 1;ao=np.clip(.34+.66*t,0,1)*(.70+.30*(1-f2))
            for j in range(pz+1):
                w=j/pz;c=b+e*sz*(w-.02)-zz*.07*sz*w*w
                for s in(-1,1):P.append(c+x*s*sz*.5);fu=n_(np.array([P[-1][0],.0,P[-1][2]])+1e-6);N.append(n_(fu*.55+zz*.55+np.array([0,.25,0])));U.append(((k%4+(s+1)/2)/4,(k//4+1-w)/4));C.append((ao,1,1,1))
            for j in range(pz):a=o+j*2;I+=[a,a+1,a+3,a,a+3,a+2]
        m.raw('f_'+pianta,P,N,U,I,None,C);out.append(m)
    write(M+nome+'.glb',out);V=np.concatenate([a[0] for l in out[0].p.values() for a in l]);print(nome,'triangoli',out[0].tris(),out[1].tris(),'carte',len(K),'alto %.1f largo %.1f'%(V[:,1].max(),np.abs(V[:,[0,2]]).max()),flush=True)
def corteccia(nome,f_col,f_nor,lato=2048,sat=.9,g=1.):
    c=cv2.imread(f_col) if f_col.endswith('jpg') else np.asarray(__import__('PIL.Image',fromlist=['x']).open(f_col).convert('RGB'))[...,::-1];n=cv2.imread(f_nor) if f_nor.endswith('jpg') else np.asarray(__import__('PIL.Image',fromlist=['x']).open(f_nor).convert('RGB'))[...,::-1].copy()
    if not f_nor.endswith('jpg'):
        q=n.astype(np.float32)/127.5-1;q[...,0]=np.sqrt(np.clip(1-q[...,1]**2-q[...,2]**2,0,1));n=np.clip(q*127.5+127.5,0,255).astype(np.uint8)
    if c.shape[0]!=lato:c=cv2.resize(c,(lato,lato),interpolation=cv2.INTER_AREA if c.shape[0]>lato else cv2.INTER_CUBIC)
    f=c.astype(np.float32);l=f.mean(2,keepdims=True);cv2.imwrite(A+nome+'_d.webp',np.clip((l+(f-l)*sat)*g,0,255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,88]);cv2.imwrite(A+nome+'_n.webp',n,[cv2.IMWRITE_WEBP_QUALITY,88])
SP={
 'quercia1':lambda:albero('quercia1','quercia','c_quercia',16.3,.26,.40,((0,9.9,0),(7.6,6.6,7.6),3),primi=26,capi=4,apre_capi=36,seme=11,nodi=.24,secondi=9,passo=.37),
 'quercia2':lambda:albero('quercia2','quercia','c_quercia',29,.24,.78,((0,17.5,0),(13.2,11.8,13.2),3),primi=36,capi=5,apre_capi=38,seme=23,nodi=.24,secondi=10,carta=1.45,passo=.52,radici=.8),
 'quercia3':lambda:albero('quercia3','quercia','c_quercia',16.6,.30,.36,((0.6,10.4,-.4),(6.9,6.3,6.6),3),primi=24,capi=3,apre_capi=30,seme=37,nodi=.26,secondi=9,passo=.36),
 'frassino1':lambda:albero('frassino1','faggio','c_faggio',19.4,.24,.34,((0,12.0,0),(6.4,8.0,6.4),3),primi=26,seme=5,nodi=.13,ang=(30,68),secondi=7,su=.45,bozzi=.14,passo=.37),
 'frassino2':lambda:albero('frassino2','faggio','c_faggio',22.6,.22,.46,((0,13.6,0),(8.2,9.4,8.2),3),primi=30,capi=1,seme=15,nodi=.15,ang=(32,72),secondi=7,su=.42,carta=1.15,passo=.46,bozzi=.16),
 'betulla1':lambda:albero('betulla1','betulla','c_betulla',16.8,.22,.19,((0,10.3,0),(3.7,6.9,3.7),3),primi=26,seme=3,nodi=.14,ang=(26,56),secondi=5,su=.25,giu=.9,carta=.92,passo=.30,pende=.42,radici=.25,vs=1.1),
 'betulla2':lambda:albero('betulla2','betulla','c_betulla',21.2,.24,.26,((0,13.0,0),(4.5,8.6,4.5),3),primi=32,seme=9,nodi=.13,ang=(26,54),secondi=5,su=.25,giu=.8,carta=1.0,passo=.33,pende=.42,radici=.3,vs=1.1),
 'salice1':lambda:albero('salice1','salice','c_salice',19.5,.20,.72,((0,11.6,0),(10.6,8.2,10.6),3),primi=30,capi=5,apre_capi=40,seme=60,nodi=.18,secondi=8,su=.1,giu=3.2,carta=1.55,passo=.50,pende=1.6,radici=.8,min_fuori=.25,coppia=.5),
 'secco1':lambda:albero('secco1','quercia','c_secco',14.6,.30,.34,((0,8.6,0),(5.6,5.6,5.6),3),primi=13,capi=2,apre_capi=24,seme=71,nodi=.42,secondi=5,vivo=False),
 'secco2':lambda:albero('secco2','quercia','c_secco',13.8,.18,.30,((0,7.6,0),(5.4,5.8,5.4),3),primi=17,seme=83,nodi=.40,secondi=5,vivo=False,ang=(40,85)),
 'cespuglio1':lambda:albero('cespuglio1','nocciolo','c_faggio',2.2,.15,.030,((0,1.15,0),(1.45,1.15,1.45),3),primi=7,steli=8,seme=2,nodi=.25,secondi=3,ang=(25,55),carta=.72,passo=.26,min_fuori=.3,vs=1.,seg0=5,lod=(1,.30,1.75)),
 'cespuglio2':lambda:albero('cespuglio2','siepe','c_quercia',2.6,.15,.030,((0,1.35,0),(1.5,1.35,1.5),3),primi=7,steli=8,seme=8,nodi=.3,secondi=3,ang=(25,60),carta=.78,passo=.27,min_fuori=.3,vs=1.,seg0=5,lod=(1,.30,1.75)),
 'cespuglio3':lambda:albero('cespuglio3','siepe','c_quercia',1.05,.1,.016,((0,.52,0),(1.05,.56,1.05),3),primi=4,steli=9,seme=4,nodi=.3,secondi=2,ang=(30,70),carta=.56,passo=.20,min_fuori=.25,vs=1.,seg0=4,lod=(1,.32,1.7))}
SP['pino3']=lambda:abete('pino3',11.1,2.75,.15,4)
SP['madre']=lambda:albero('madre','quercia','c_quercia',98,.20,3.5,((0,60,0),(60,46,60),3),primi=60,capi=7,apre_capi=46,seme=2024,nodi=.24,secondi=16,carta=3.4,passo=1.35,radici=4.,vs=.42,seg0=30,sottili=.17,bozzi=.25,lod=(1,.36,1.7))
if __name__=='__main__':
    prendi(['Bark001','bark_brown_02','bark_willow_02']);W='/home/claude/fonti/npm/webgpu-trees/package/assets/bark/';j=lambda n:(glob.glob(cartella(n)+'**/*_Color.jpg',recursive=True)+glob.glob(cartella(n)+'**/*_diff*_2k.jpg',recursive=True))[0];k=lambda n:(glob.glob(cartella(n)+'**/*_NormalGL.jpg',recursive=True)+glob.glob(cartella(n)+'**/*_nor_gl_2k.jpg',recursive=True))[0]
    L=sys.argv[1:]
    if not L or 'cortecce' in L:corteccia('c_quercia',j('Bark001'),k('Bark001'),2048,.8,.82);corteccia('c_faggio',j('bark_brown_02'),k('bark_brown_02'),2048,.75,.95);corteccia('c_salice',j('bark_willow_02'),k('bark_willow_02'),1024,.85,.9);corteccia('c_betulla',W+'birch.albedo.avif',W+'birch.normal.avif',1024,.9,.92);corteccia('c_secco',j('Bark001'),k('Bark001'),1024,.35,1.05)
    for n in SP:
        if not L or n in L:SP[n]()
