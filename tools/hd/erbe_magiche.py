"""Le erbe da pozione: piante vere scansionate (Poly Haven, CC0), snellite. Per ognuna un cespo da raccogliere.
uso: erbe_magiche.py [nome …]      prova: erbe_magiche.py varianti nome → /tmp/er/nome.glb con tutte le varianti in fila"""
import sys,os,glob,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import load,Mesh,write,T;from scarica import cartella;from raster import riempi;from alberi_veri import snellisci
A='/home/claude/marea-arcana/assets/hd/';O='/home/claude/marea-arcana/assets/models/erbe/'
# nome: (modello, scala, correzione colore, alfa dal nero?, [(variante, triangoli, x, z, giro, scala)])
def giro(n,r,f):return [f(k,r*np.cos(k*2.4),r*np.sin(k*2.4)*.9) for k in range(n)]
import random;_r=random.Random(7)
_m=['c','d','e','f','a','g','b']
E={'soffione':('dandelion_01',1.7,(1,1,1),True,[('dandelion_01_e_LOD0',2000,0,0,0,1.),('dandelion_01_d_LOD0',1500,.13,.1,140,1.)]),
   'pervinca':('periwinkle_plant',1.35,(.72,.78,1.25),True,[('periwinkle_plant_03_LOD0',2600,0,0,0,1.),('periwinkle_plant_04_LOD0',1900,.20,.08,120,1.),('periwinkle_plant_05_LOD0',1500,-.13,.18,250,1.05),('periwinkle_plant_06_LOD0',900,.05,-.2,40,1.1)]),
   'muschio':('moss_01',3.6,(1.05,1.1,.9),True,[(f'moss_01_{_m[k%7]}_LOD0',30,.024*np.sqrt(k)*np.cos(k*2.4),.024*np.sqrt(k)*np.sin(k*2.4),_r.uniform(0,360),_r.uniform(.75,1.25)*(1.15-.006*k)) for k in range(104)]),
   'acetosella':('shrub_sorrel_01',2.0,(1,1,1),False,[(f'shrub_sorrel_01_{v}',1200,x,z,g,1.) for v,x,z,g in(('d',0,0,0),('e',.17,.06,70),('b',-.16,.09,160),('a',.03,-.17,230),('d',-.10,-.16,130),('k',.08,.15,20),('k',-.05,.06,190))]),
   'gazania':('flower_gazania',1.5,(1,1,1),True,[('flower_gazania_h_LOD0',2600,0,0,0,1.),('flower_gazania_e_LOD0',1500,.27,.18,100,.9)]),
   'eliofila':('flower_heliophila',1.45,(.66,.80,1.45),False,[('flower_heliophila_small',4200,0,0,0,1.),('flower_heliophila_small',4200,.13,.12,130,1.1),('flower_heliophila_small',3400,-.14,.08,250,.95),('flower_heliophila_small',3400,.02,-.15,60,1.05)]),
   'ortica':('nettle_plant',2.0,(1,1,1),True,[('nettle_plant_tall_a_LOD0',2200,0,0,0,1.),('nettle_plant_tall_b_LOD0',2200,.17,.10,120,.95),('nettle_plant_medium_a_LOD0',1500,-.16,.08,250,1.1),('nettle_plant_medium_b_LOD0',1400,.02,-.18,60,1.2)]),
   'brina':('crystalline_iceplant',1.7,(.78,1.12,1.55),True,[('crystalline_iceplant_a_LOD0',1800,0,0,0,1.),('crystalline_iceplant_d_LOD0',900,.26,.14,80,1.)]),
   'radice':('food_ginger_01',.85,(.86,.74,.60),False,[('food_ginger_01',3200,0,0,20,1.)]),'luna':('moon_rock_01',1.9,(1.0,1.08,1.28),False,[('moon_rock_01_LOD0',1500,0,0,0,1.),('moon_rock_01_LOD1',700,.19,.09,110,.55),('moon_rock_01_LOD1',500,-.14,.12,240,.4)]),
   'conchiglia':('lambis_shell',1.5,(1,1,1),False,[('lambis_shell',2600,0,0,30,1.)])}
def nodi(m):
    D={}
    for n,mat,P,N,U,I,c in load(glob.glob(cartella(m)+'*.gltf')[0]):D[n]=(np.asarray(P,float),np.asarray(N,float),np.asarray(U,float),np.asarray(I).ravel())
    return D
def trama(k,lato=512):
    m,_,tinta,nero,_2=E[k];C=cartella(m)+'textures/';c=cv2.imread(glob.glob(C+'*_diff_*')[0]);n=cv2.imread(glob.glob(C+'*_nor_gl_*')[0])
    a=np.full(c.shape[:2],255,np.uint8)
    if nero:
        v=c.max(2);b=(v<11).astype(np.uint8);q,l,st,_c=cv2.connectedComponentsWithStats(b,connectivity=8);grandi=np.isin(l,[i for i in range(1,q) if st[i,4]>900]);a=np.where(grandi,0,255).astype(np.uint8);a=cv2.GaussianBlur(cv2.erode(a,np.ones((3,3),np.uint8)),(0,0),1.1)
    im=np.dstack([c.astype(np.float32)/255*(a[...,None]/255.),a/255.]);s=cv2.resize(im,(lato,lato),interpolation=cv2.INTER_AREA);al=s[...,3];f=riempi(s[...,:3],al)*np.array(tinta[::-1],np.float32)
    cv2.imwrite(A+f'e_{k}_d.webp',np.dstack([np.clip(f*255,0,255),np.clip(al*255,0,255)]).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,88]);cv2.imwrite(A+f'e_{k}_n.webp',cv2.resize(n,(lato,lato),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,84])
def cespo(k,pezzi):
    m,s,*_=E[k];D=nodi(m);M=Mesh('erba')
    for v,tri,x,z,ry,sc in pezzi:
        P,N,U,I=D[v];o=np.array([(P[:,0].min()+P[:,0].max())/2,0,(P[:,2].min()+P[:,2].max())/2]);q=snellisci(P-o,N,U,I,tri,float(os.environ.get('ERR',.02))) if len(I)//3>tri else (P-o,N,U,I)
        NN=np.asarray(q[1])*.6+np.array([0,.55,0]);NN/=np.linalg.norm(NN,axis=1,keepdims=True);y=q[0][:,1];h=max(y.max(),1e-3);oc=np.clip(.45+.65*y/h,0,1)
        M.raw('e_'+k,q[0],NN if k not in('radice','luna','conchiglia') else q[1],q[2],q[3],T(x=x,z=z,ry=ry,s=s*sc),np.stack([oc,oc,oc,np.ones(len(oc))],1))
    return M
def tubo(M,mat,P,r0,r1,n=6,uv=(.05,.05)):
    P=np.asarray(P,float);L=len(P);V=[];N=[];I=[]
    for i in range(L):
        t=P[min(i+1,L-1)]-P[max(i-1,0)];t/=np.linalg.norm(t);a=np.cross(t,[1,0,.2]);a/=np.linalg.norm(a);b=np.cross(t,a);r=r0+(r1-r0)*i/(L-1)
        for k in range(n):w=k*2*np.pi/n;d=a*np.cos(w)+b*np.sin(w);V.append(P[i]+d*r);N.append(d)
    for i in range(L-1):
        for k in range(n):a,b,c,d=i*n+k,i*n+(k+1)%n,(i+1)*n+k,(i+1)*n+(k+1)%n;I+=[a,c,b,b,c,d]
    M.raw(mat,V,N,np.tile(uv,(len(V),1)),I)
def soffioni(M):
    """la testa: ogni seme e' un quadratino piantato su una sfera, con il suo ombrellino"""
    k=512;im=np.zeros((k,k,4),np.float32);yy,xx=np.mgrid[0:k,0:k];r=np.random.default_rng(3)
    def riga(a,b,w,v,al):
        L=np.zeros((k,k),np.uint8);cv2.line(L,(int(a[0]),int(a[1])),(int(b[0]),int(b[1])),255,w,cv2.LINE_AA);m=(L/255.*al)[...,None];im[...,:3]=im[...,:3]*(1-m)+np.array(v)*m;im[...,3:]=np.maximum(im[...,3:],m)
    riga((256,500),(256,250),5,(.62,.70,.62),.95);cv2.ellipse(L0:=np.zeros((k,k),np.uint8),(256,470),(9,36),0,0,360,255,-1,cv2.LINE_AA);m=(L0/255.)[...,None];im[...,:3]=im[...,:3]*(1-m)+np.array((.20,.36,.50))*m;im[...,3:]=np.maximum(im[...,3:],m)
    for i in range(46):
        a=np.pi*(1.0+(i+.5)/46)+r.normal(0,.03);l=r.uniform(190,240);p=(256+np.cos(a)*l,250+np.sin(a)*l*.82);riga((256,250),p,2,(1.,1.,1.),r.uniform(.6,.95))
        for t in np.linspace(.35,1,9):q=(256+(p[0]-256)*t,250+(p[1]-250)*t);w=a+r.choice([-1,1])*r.uniform(.5,1.);riga(q,(q[0]+np.cos(w)*16,q[1]+np.sin(w)*16),1,(1,1,1),.5)
    s=cv2.resize(im,(256,256),interpolation=cv2.INTER_AREA);a=s[...,3];cv2.imwrite(A+'e_seme_d.webp',np.dstack([np.clip(riempi(s[...,:3]*a[...,None],a)*300+18,0,255),np.clip(a*255*1.25,0,255)]).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,90])
    for x,z,h,R in((.01,.0,.40,.066),(.12,.05,.30,.058),(-.09,.09,.34,.062)):
        P=[np.array([x*.25+x*.75*t+.02*np.sin(t*3+x*40),h*t,z*.25+z*.75*t]) for t in np.linspace(0,1,7)];tubo(M,'e_gambo',P,.0042,.0034);c=P[-1]+np.array([0,.012,0]);n=72;V=[];N=[];U=[];I=[]
        for i in range(n):
            y=1-2*(i+.5)/n*.94;w=i*2.39996;q=np.sqrt(max(0,1-y*y));d=np.array([np.cos(w)*q,y,np.sin(w)*q]);a=np.cross(d,[.3,1,.2]);a/=np.linalg.norm(a);b=np.cross(d,a);w2=r.uniform(0,3.14);u=a*np.cos(w2)+b*np.sin(w2);m0=R*.44
            for e in(0,1):
                g=u if e==0 else np.cross(d,u);j=len(V);V+=[c+d*R*.08-g*m0,c+d*R*.08+g*m0,c+d*R*1.12+g*m0,c+d*R*1.12-g*m0];N+=[d]*4;U+=[(0,1),(1,1),(1,0),(0,0)];I+=[j,j+1,j+2,j,j+2,j+3]
        M.raw('e_seme',V,N,U,I)
def funghi():
    """il fungo lanterna: cappelli torniti, lisci, con le lamelle sotto"""
    M=Mesh('erba');r=random.Random(5)
    for x,z,h,R,inc,g in((0,0,.21,.085,.10,0),(.13,.05,.14,.060,.22,1.2),(-.10,.08,.16,.066,.20,2.6),(.05,-.12,.10,.045,.26,4.),(-.06,-.10,.075,.036,.3,5.2),(.17,-.05,.06,.028,.3,.4)):
        d=np.array([np.cos(g),0,np.sin(g)]);P=[np.array([x,0,z])+np.array([0,h*t,0])+d*inc*h*t*t for t in np.linspace(0,1,7)];tubo(M,'e_gambof',P,R*.20,R*.13,9);c=P[-1];up=np.array([0,1,0])+d*inc*1.3;up/=np.linalg.norm(up);a=np.cross(up,[0,.2,1]);a/=np.linalg.norm(a);b=np.cross(a,up)
        for mat,prof in(('e_cappello',[(0,.62),(.22,.60),(.45,.52),(.68,.37),(.86,.17),(.97,-.02),(1.0,-.12)]),('e_lamelle',[(1.0,-.12),(.90,-.10),(.6,.02),(.3,.08),(.10,.10)])):
            K=22;V=[];N=[];U=[];I=[]
            for i,(q,y) in enumerate(prof):
                p0,p1=prof[max(i-1,0)],prof[min(i+1,len(prof)-1)];tx,ty=p1[0]-p0[0],p1[1]-p0[1];nx,ny=(-ty,tx) if mat=='e_cappello' else (-ty,tx);l=np.hypot(nx,ny) or 1;nx/=l;ny/=l
                if mat=='e_cappello' and ny<0 and i<5:nx,ny=-nx,-ny
                if mat=='e_cappello':nx,ny=abs(nx),(ny if i>4 else abs(ny))
                else:nx,ny=nx*.2,-abs(ny)-.3
                for k in range(K):w=k*2*np.pi/K;e=a*np.cos(w)+b*np.sin(w);onda=1+.03*np.sin(w*5+x*30);V.append(c+e*q*R*onda+up*y*R);n=e*nx+up*ny;N.append(n/np.linalg.norm(n));U.append((k/K*4,i/(len(prof)-1)))
            for i in range(len(prof)-1):
                for k in range(K):q,w,e,t=i*K+k,i*K+(k+1)%K,(i+1)*K+k,(i+1)*K+(k+1)%K;I+=[q,w,e,w,t,e]
            M.raw(mat,V,N,U,I)
    return M
ORDINE=['soffione','acetosella','pervinca','gazania','eliofila','ortica','muschio','radice','brina','luna','conchiglia','fungo']
def icone(lato=200):
    """dodici ritratti trasparenti, quattro per riga, per il diario e il calderone"""
    import anteprima as Q;from raster import fotografa,occlusione,lin,srgb
    TI={'e_gambo':(150,165,95),'e_gambof':(215,225,205),'e_cappello':(70,205,205),'e_lamelle':(190,255,235)};O_=np.zeros((lato*3,lato*4,4),np.uint8)
    for i,k in enumerate(ORDINE):
        D=load(O+k+'.glb');X=np.concatenate([x[2] for x in D]);V=Q.vista(18,20 if k not in('muschio','luna','conchiglia') else 34);q=X@V.T;lo,hi=np.percentile(q,.4,axis=0),np.percentile(q,99.6,axis=0);c=((lo+hi)/2)@V;z=max((hi-lo)[:2])/2*1.08
        pa=[(x[2],x[3],x[4],x[5],*((np.array([*TI[x[1]],255],np.uint8),None) if x[1] in TI else Q.texmat(x[1]))) for x in D];C,A_,N,Z,ss=fotografa(pa,V,c,(z,z),lato,lato,2,.35);ao=occlusione(Z,A_,lato*ss*.012,1.2/z/2)
        s=np.array((.35,.66,.66));s/=np.linalg.norm(s);L=lin((C*255).astype(np.uint8))*(np.clip(N@s,0,1)[...,None]*np.array([2.9,2.7,2.4])+np.array([.62,.68,.80])*(.6+.4*N[...,1:2]))*(.4+.6*ao[...,None]);L=L/(1+L*.3)
        im=np.dstack([srgb(np.clip(L,0,1)).astype(np.float32)*A_[...,None],A_*255]);im=cv2.resize(im,(lato,lato),interpolation=cv2.INTER_AREA);al=np.maximum(im[...,3:]/255,1e-3);y,x=(i//4)*lato,(i%4)*lato;O_[y:y+lato,x:x+lato]=np.clip(np.dstack([im[...,2::-1]/al,im[...,3]]),0,255)
    cv2.imwrite('/home/claude/marea-arcana/assets/tex/erbe_icone.webp',O_,[cv2.IMWRITE_WEBP_QUALITY,90])
if __name__=='__main__':
    os.makedirs(O,exist_ok=True);v=sys.argv[1:]
    if v and v[0]=='varianti':
        for k in v[1:]:
            D=nodi(E[k][0]);trama(k);x=0;L=[]
            for n,(P,N,U,I) in D.items():w=np.ptp(P[:,0])*E[k][1];L.append((n,2500,x+w/2,0,0,1));x+=w*1.08;print(k,n,len(I)//3,np.round(np.ptp(P,axis=0)*E[k][1],2),'y0',round(P[:,1].min(),3))
            write(f'/tmp/er/{k}.glb',[cespo(k,L)])
        sys.exit()
    if v==['icone']:icone();sys.exit()
    for k in v or list(E)+['fungo']:
        if k=='fungo':M=funghi()
        else:
            trama(k);M=cespo(k,E[k][4])
            if k=='soffione':soffioni(M)
        write(O+k+'.glb',[M]);print(k,M.tris())
