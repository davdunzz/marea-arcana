"""Creature senza pelo (drago, serpente, squalo, balena, delfino, manta, pesci, rana, gabbiano): sagoma levigata, mappa nuova e pelle cotta punto per punto.
Riparte dai modelli del commit originale; restano scheletro e animazioni."""
import sys,os,ctypes,cv2,numpy as np,io
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from manto import *
if not os.path.exists('/tmp/cotto.so'):subprocess.run(['gcc','-O3','-march=native','-ffast-math','-fopenmp','-shared','-fPIC','-o','/tmp/cotto.so',R+'tools/hd/c/cotto.c','-lm'],check=True)
_l=ctypes.CDLL('/tmp/cotto.so');fp=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float))
def raster(uv,W,H):uv=np.ascontiguousarray(uv,np.float32);i=np.empty((H,W),np.int32);b=np.zeros((H,W,3),np.float32);_l.raster(fp(uv),len(uv),W,H,i.ctypes.data_as(ctypes.POINTER(ctypes.c_int)),fp(b));return i,b
def celle(p,s=1):p=np.ascontiguousarray(p,np.float32);o=np.empty((len(p),3),np.float32);_l.celle(fp(p),len(p),ctypes.c_uint(s),fp(o));return o[:,0],o[:,1],o[:,2]
def fratt(p,ott=5,s=1):p=np.ascontiguousarray(p,np.float32);o=np.empty(len(p),np.float32);_l.frattale(fp(p),len(p),ott,ctypes.c_uint(s),fp(o));return o
def mixc(a,b,t):t=np.asarray(t)[...,None];return np.asarray(a,float)*(1-t)+np.asarray(b,float)*t
def carica(n):
    g=originale(n);sk=g.j['skins'][0]['joints'];NO=[g.j['nodes'][i].get('name','') for i in sk];nb=len(NO);par={c:i for i,x in enumerate(g.j['nodes']) for c in x.get('children',[])};ib=g.acc(g.j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
    def loc(x):
        if 'matrix' in x:return np.array(x['matrix'],float).reshape(4,4).T
        a,b,c,d=x.get('rotation',[0,0,0,1]);m=np.eye(4);m[:3,:3]=np.array([[1-2*(b*b+c*c),2*(a*b-c*d),2*(a*c+b*d)],[2*(a*b+c*d),1-2*(a*a+c*c),2*(b*c-a*d)],[2*(a*c-b*d),2*(b*c+a*d),1-2*(a*a+b*b)]])@np.diag(x.get('scale',[1,1,1]));m[:3,3]=x.get('translation',[0,0,0]);return m
    GW={}
    def gw(i):
        if i not in GW:GW[i]=(gw(par[i]) if i in par else np.eye(4))@loc(g.j['nodes'][i])
        return GW[i]
    # posa di riposo: le ossa come stanno nel file; ogni vertice portato nel mondo con i suoi pesi
    MB=np.array([gw(sk[i])@ib[i] for i in range(nb)]);nodo={x['mesh']:i for i,x in enumerate(g.j['nodes']) if 'mesh' in x};V=[];X=[];F=[];M=[];U=[];o=0
    for mi,m in enumerate(g.j['meshes']):
        for p in m['primitives']:
            a=p['attributes'];P=g.acc(a['POSITION']).astype(float);I=(g.acc(p['indices']).ravel().astype(int) if 'indices' in p else np.arange(len(P))).reshape(-1,3);w=np.zeros((len(P),nb));J=g.acc(a['JOINTS_0']).astype(int);W=g.acc(a['WEIGHTS_0']).astype(float);[np.add.at(w,(np.arange(len(P)),J[:,k]),W[:,k]) for k in range(4)];w/=np.maximum(w.sum(1,keepdims=True),1e-9);V.append(P);X.append(w);F.append(I+o);M+=[g.j['materials'][p['material']]['name']]*len(I);U.append(g.acc(a['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in a else np.zeros((len(P),2)));o+=len(P)
    V=np.concatenate(V);X=np.concatenate(X);F=np.concatenate(F);U=np.concatenate(U)[F];M=np.array(M);d=np.linalg.norm(np.ptp(V,axis=0));_,ix,inv=np.unique(np.round(V/d*2e5).astype(np.int64),axis=0,return_index=True,return_inverse=True);inv=inv.ravel();V,X=V[ix],X[ix];F=inv[F];ok=(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2]);F,M,U=F[ok],M[ok],U[ok];b0=np.argmax(X.sum(0));Mw=MB[b0]
    tex=None
    for m in g.j.get('images',[]):
        v=g.j['bufferViews'][m['bufferView']];o=v.get('byteOffset',0);tex=cv2.imdecode(np.frombuffer(bytes(g.b[o:o+v['byteLength']]),np.uint8),cv2.IMREAD_UNCHANGED);break
    return g,NO,sk,par,V,X,F,M,U,Mw,tex
def mappa(P,T,ang=66,marg=.004,gruppi=None):
    """isole UV con Blender"""
    if gruppi is not None:k=T+gruppi[:,None].astype(np.int64)*len(P);uq,iv=np.unique(k,return_inverse=True);P=P[uq%len(P)];T=iv.reshape(-1,3)
    import bpy;bpy.ops.wm.read_factory_settings(use_empty=True);me=bpy.data.meshes.new('m');me.vertices.add(len(P));me.vertices.foreach_set('co',np.asarray(P,np.float32).ravel());me.loops.add(len(T)*3);me.loops.foreach_set('vertex_index',T.astype(np.int32).ravel());me.polygons.add(len(T));me.polygons.foreach_set('loop_start',np.arange(0,len(T)*3,3,dtype=np.int32));me.update(calc_edges=True);ob=bpy.data.objects.new('m',me);bpy.context.scene.collection.objects.link(ob);bpy.context.view_layer.objects.active=ob;ob.select_set(True);me.uv_layers.new(name='u');bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=np.radians(ang),island_margin=marg,area_weight=.6,scale_to_bounds=False);bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.pack_islands(rotate=True,scale=True,margin_method='FRACTION',margin=marg*.6,shape_method='CONCAVE');bpy.ops.object.mode_set(mode='OBJECT');u=np.empty(len(T)*6,np.float32);me.uv_layers[0].data.foreach_get('uv',u);u=u.reshape(-1,3,2);u[...,1]=1-u[...,1];return u
def riempi(im,ok):
    """allarga i colori nei margini fra le isole"""
    d,l=cv2.distanceTransformWithLabels((~ok).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);ys,xs=np.where(ok);lut=np.zeros(l.max()+1,np.int64);lut[l[ys,xs]]=ys*ok.shape[1]+xs;return im.reshape(-1,*im.shape[2:])[lut[l]]
def fai(n,liv,teso,pelle,lato=1024,forza=1.,ang=66,forma=None,taglia=0):
    g,NO,sk,par,V,X,F,M,U,Mw,tex=carica(n);nv=len(V);S=sparse.identity(nv,format='csr');T=F;UC=U
    for _ in range(liv):
        s,T2=loop(T,S.shape[0]);S=s@S;a,b,c=UC[:,0],UC[:,1],UC[:,2];ab,bc,ca=(a+b)/2,(b+c)/2,(c+a)/2;UC=np.concatenate([np.stack([a,ab,ca],1),np.stack([b,bc,ab],1),np.stack([c,ca,bc],1),np.stack([ab,bc,ca],1)]);T=T2
    C=V.copy()
    for _ in range(14):C+=(V-(S@C)[:nv])*.75
    C=V*(1-teso)+C*teso;P=S@C;Wn=np.maximum(S@X,0);Wn/=Wn.sum(1,keepdims=True);MT=np.tile(M,4**liv);W3=(Mw[:3,:3]@P.T).T+Mw[:3,3];seg=np.sign(np.linalg.det(Mw[:3,:3]))
    if forma:W3=forma(W3,Wn,NO);P=(np.linalg.inv(Mw[:3,:3])@(W3-Mw[:3,3]).T).T
    N3=normali(W3,T)*seg;UV=mappa(W3,T,ang,gruppi=np.floor(W3[T].mean(1)[:,2]/taglia).astype(int)+999 if taglia else None);tid,bc=raster(UV,lato,lato);ok=tid>=0;t=tid[ok];b=bc[ok].astype(float);it=lambda A:(A[T[t]]*b[:,:,None]).sum(1);p=it(W3);nn=unit(it(N3));vecchia=None
    if tex is not None:
        u=(UC[t]*b[:,:,None]).sum(1);u=u-np.floor(u);xy=(u*[tex.shape[1],tex.shape[0]]-.5).astype(np.float32);vecchia=np.concatenate([cv2.remap(tex[...,:3],xy[None,i:i+30000,0],xy[None,i:i+30000,1],cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)[0] for i in range(0,len(xy),30000)]);vecchia=(vecchia[:,::-1]/255.)**2.2
    w=lambda f:it(Wn[:,[i for i,x in enumerate(NO) if f(x)]].sum(1)[:,None])[:,0]
    alb,h,ru=pelle(dict(p=p,n=nn,mat=MT[t],vecchia=vecchia,w=w,NO=NO,BP=None));e1=W3[T[:,1]]-W3[T[:,0]];e2=W3[T[:,2]]-W3[T[:,0]];A3=np.linalg.norm(np.cross(e1,e2),axis=1);f1=UV[:,1]-UV[:,0];f2=UV[:,2]-UV[:,0];A2=np.abs(f1[:,0]*f2[:,1]-f1[:,1]*f2[:,0]);sc=np.sqrt(A3.sum()/A2.sum())/lato
    im=np.zeros((lato,lato,3),np.float32);im[ok]=alb;im=riempi(im,ok);H=np.zeros((lato,lato),np.float32);H[ok]=h;H=riempi(H,ok);RU=np.full((lato,lato),.8,np.float32);RU[ok]=ru;RU=riempi(RU,ok);gx=cv2.Sobel(H,cv2.CV_32F,1,0,ksize=3)/8/sc*forza;gy=cv2.Sobel(H,cv2.CV_32F,0,1,ksize=3)/8/sc*forza;er=cv2.erode(ok.astype(np.uint8),np.ones((3,3),np.uint8))>0;gx=riempi(gx,er);gy=riempi(gy,er);nm=np.stack([-gx,gy,np.ones_like(gx)],-1);nm/=np.linalg.norm(nm,axis=-1,keepdims=True)
    d=np.dstack([(np.clip(im,0,1)**(1/2.2)*255+.5)[...,::-1],np.clip(RU,0,1)*255]).astype(np.uint8);cv2.imwrite(R+f'assets/hd/bestia_{n}_d.webp',d,[cv2.IMWRITE_WEBP_QUALITY,90]);cv2.imwrite(R+f'assets/hd/bestia_{n}_n.webp',(nm[...,::-1]*127.5+127.5+.5).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,92])
    # modello: un vertice per ogni coppia posizione-mappa
    k=np.c_[T.ravel(),np.round(UV.reshape(-1,2)*65536).astype(np.int64)];_,ix,inv=np.unique(k,axis=0,return_index=True,return_inverse=True);vi=T.ravel()[ix];uu=UV.reshape(-1,2)[ix];I=inv.ravel().reshape(-1,3);PP=P[vi];nm3=np.linalg.inv(np.linalg.inv(Mw[:3,:3])).T;NN=unit((np.linalg.inv(np.linalg.inv(Mw[:3,:3])).T@N3[vi].T).T);j=np.argsort(-Wn[vi],1)[:,:4];wj=np.take_along_axis(Wn[vi],j,1).astype(np.float32);wj/=wj.sum(1,keepdims=True);f=np.float32
    if seg<0:pass
    g.j['materials']=[{'name':'bestia_'+n,'pbrMetallicRoughness':{'baseColorFactor':[1,1,1,1],'metallicFactor':0,'roughnessFactor':.6}}];pr={'attributes':{'POSITION':g.put(PP.astype(f),'VEC3',True,34962),'NORMAL':g.put(NN.astype(f),'VEC3',tgt=34962),'TEXCOORD_0':g.put(uu.astype(f),'VEC2',tgt=34962),'JOINTS_0':g.put(j.astype(np.uint16),'VEC4',tgt=34962),'WEIGHTS_0':g.put(wj,'VEC4',tgt=34962)},'indices':g.put(I.astype(np.uint32).ravel(),'SCALAR',tgt=34963),'material':0};ni=[i for i,x in enumerate(g.j['nodes']) if 'mesh' in x]
    for i in ni[1:]:g.j['nodes'][i].pop('mesh');g.j['nodes'][i].pop('skin',None)
    g.j['meshes']=[{'name':n,'primitives':[pr]}];g.j['nodes'][ni[0]]['mesh']=0
    for kk in('textures','images','samplers'):g.j.pop(kk,None)
    by=g.scrivi(R+D+n+'.glb');print(n,'triangoli',len(I),'vertici',len(PP),'texel',round(sc*1000,2),'mm','pieno',round(ok.mean(),2),'MB',round(by/1e6,2),'ingombro',np.ptp(W3,axis=0).round(2),W3.min(0).round(2),flush=True)
L=lambda *a:np.array(a,float)
def rugosita(p,s,o=4):return fratt(p*s,o,3)
# ---------------------------------------------------------------- le pelli
def drago(c):
    p,n,v=c['p'],c['n'],c['vecchia'];lum=v.sum(1)/3;red=v[:,0]-np.maximum(v[:,1],v[:,2]);sat=v.max(1)-v.min(1);ala=c['w'](lambda x:'wing' in x or 'feather' in x or 'membrane' in x);testa=c['w'](lambda x:'head' in x or 'mouth' in x or 'jaw' in x or 'horn' in x);chiaro=sm(.34,.5,lum)*(1-sm(.10,.22,sat));membr=sm(.05,.14,red)*sm(.35,.8,ala);bocca=sm(.10,.25,red)*(testa>.4)
    q=p+(fratt(p*3,3,9)[:,None]-.5)*.10;big=celle(q*L(15,17,13),1);sma=celle(q*L(44,48,40),2);te=sm(.3,.7,testa);zam=c['w'](lambda x:'leg' in x or 'ankle' in x or 'foot' in x or 'toes' in x);pic=np.clip(te+sm(.4,.8,zam)*.8+sm(.4,.8,ala)*.9,0,1);bordo=lambda k:sm(.02,.34,k[1]-k[0]);hb=bordo(big)*(.7+.5*big[2])*(1-big[0]*.55);hs=bordo(sma)*(.7+.5*sma[2]);pl=hb*(1-pic)+hs*pic*.42+hs*.10*(1-pic);fin=fratt(p*90,4,5);gro=fratt(p*2.2,5,6)
    base=mixc(L(.030,.034,.030),L(.085,.075,.052),sm(.35,.7,gro));base=mixc(base,L(.16,.115,.070),sm(.25,.9,-n[:,1])*.8*(1-ala));base=base*(.55+.75*(big[2]*(1-pic)+sma[2]*pic))[:,None]*(.30+.85*np.clip(pl*1.5,0,1))[:,None]*(.8+.4*fin)[:,None]
    ven=1-np.abs(fratt(p*L(5,5,8),4,11)*2-1);ven=sm(.80,.98,ven);v2=1-np.abs(fratt(p*17,3,12)*2-1);v2=sm(.86,.99,v2);mem=mixc(L(.150,.040,.026),L(.070,.022,.018),sm(.3,.7,gro))*(.75+.5*fin)[:,None];mem=mixc(mem,L(.045,.012,.012),np.clip(ven*.8+v2*.5,0,1));cor=mixc(L(.34,.29,.21),L(.10,.075,.05),sm(.35,.75,fratt(p*L(60,14,60),4,8)));boc=L(.20,.045,.040)*(.7+.6*fin)[:,None]
    a=mixc(base,mem,membr);a=mixc(a,cor,chiaro*(1-membr));a=mixc(a,boc,bocca);h=pl*.016*(1-membr)*(1-chiaro)+fin*.0022+membr*(ven*.010+v2*.005)+chiaro*fratt(p*L(70,16,70),3,8)*.006;r=.62-.20*np.clip(pl,0,1)*(1-membr)+.10*fin;r=np.where(bocca>.5,.25,r);return a,h,r
def serpente(c):
    p,n=c['p'],c['n'];z=p[:,2];te=c['w'](lambda x:'head' in x.lower() or 'mouth' in x);yc=.055;an=np.arctan2(p[:,0],p[:,1]-yc);u=z/.0235;v=an/np.pi*13;row=np.floor(u);d_=[]
    # squame a rombo embricate, chiglia al centro
    best=np.full(len(z),9.);ce=np.zeros(len(z));hh=np.zeros(len(z))
    for r_ in(-1,0,1,2):
        ur=row+r_;off=(ur%2)*.5;vc=np.round(v-off)+off;du=(u-ur)/1.55;dv=(v-vc)/.62;q=np.abs(du)**1.6+np.abs(dv)**1.6;k=q<best;best=np.where(k,q,best);ce=np.where(k,np.sin(ur*12.9898+vc*78.233)*43758.5453%1,ce);hh=np.where(k,(1-np.clip(q,0,1))**.5*.7+.35*(u-ur)*.4+.25*np.exp(-(dv/.10)**2)*(np.abs(du)<.7),hh)
    ven=sm(.55,.80,-n[:,1]);pl=np.abs((z/.047)%1-.5)*2;hv=1-pl**6;zig=np.abs(((z/.36)%1)*2-1);dor=np.abs(an)/np.pi;mac=sm(.03,-.03,dor-(.10+.17*zig));orlo=np.exp(-((dor-(.10+.17*zig))/.030)**2);lat=np.exp(-(((z/.36+.5)%1-.5)/.16)**2-((dor-.50)/.09)**2);gr=fratt(p*9,4,4);fi=fratt(p*160,3,5)
    a=mixc(L(.19,.155,.085),L(.115,.10,.060),gr);a=mixc(a,L(.028,.021,.015),mac*.93);a=mixc(a,L(.30,.25,.15),orlo*.55);a=mixc(a,L(.035,.027,.018),lat*.85);a=mixc(a,L(.36,.30,.20)*(1-.5*sm(.4,.8,gr)[:,None]*0),ven);a*=((.60+.62*np.clip(hh,0,1)*(1-ven)+.62*hv*ven)*(.82+.36*ce)*(.85+.3*fi))[:,None]
    v=c['vecchia'];boc=(te>.5)&(v[:,0]>v[:,1]*1.35)&(v[:,0]>.25)&(v[:,2]>.10);T_=celle(p*L(48,48,40),7);ht=sm(.02,.25,T_[1]-T_[0]);h=(hh*(1-ven)+hv*.8*ven)*.0052;tt=sm(.45,.8,te);h=h*(1-tt)+ht*.0035*tt;a=mixc(a,mixc(L(.15,.12,.07),L(.05,.04,.026),sm(.3,.7,gr))*(.55+.6*ht)[:,None],tt*(1-ven)*.9);a=np.where(boc[:,None],L(.30,.10,.085),a);r=np.where(boc,.25,.46-.12*np.clip(hh,0,1)+.1*fi);return a,h+fi*.0004,r
def mare(sopra,sotto,confine=.0,sfuma=.25,macchie=None,solchi=0,scala=1.):
    def f(c):
        p,n=c['p'],c['n'];k=1/scala;gr=fratt(p*2.6*k,5,3);fi=fratt(p*38*k,4,4);y=n[:,1]+(gr-.5)*.55;t=sm(confine-sfuma,confine+sfuma,y);a=mixc(sotto,sopra,t)*(.80+.40*gr)[:,None]*(.90+.2*fi)[:,None];h=fi*.0012*scala;r=.36+.16*gr
        if macchie is not None:q=celle(p*7*k,9);m=sm(.42,.30,q[0])*(q[2]>.70)*sm(.4,.6,gr);a=mixc(a,macchie,m*.75);h=h+m*.006*scala;r=r+m*.3
        if solchi:b=sm(.15,.55,-n[:,1])*(p[:,2]>solchi);s=np.abs(np.sin(np.arctan2(p[:,0],-p[:,1]+p[:,1].max())*46));a=a*(1-.55*b*(1-s)**2)[:,None];h=h+b*s*.020*scala
        gr2=fratt(p*L(1.5,14,3)*k,4,14);a=a*(1-.25*sm(.62,.80,gr2)*t)[:,None];return a,h,r
    return f
def squalo(c):
    a,h,r=mare(L(.085,.098,.108),L(.50,.50,.47),-.12,.20)(c);v=c['vecchia'];lum=v.mean(1);ros=v[:,0]-v[:,2];den=(lum>.55)&(v.max(1)-v.min(1)<.12);boc=ros>.12;fi=fratt(c['p']*30,4,4);a=np.where(boc[:,None],L(.24,.055,.050)*(.6+.8*fi)[:,None],a);a=np.where(den[:,None],L(.62,.58,.48)*(.7+.4*fi)[:,None],a);occ=(lum<.02);a=np.where(occ[:,None],L(.008,.008,.009),a);return a,h,np.where(boc|den,.25,np.where(occ,.08,r))
def rana(c):
    p,n,m=c['p'],c['n'],c['mat'];d=np.ptp(p,axis=0).max();q=p/d;gr=fratt(q*7,5,3);fi=fratt(q*120,4,4);w1=celle(q*34,5);w2=celle(q*90,6);ver=sm(.46,.20,w1[0])*(w1[2]>.45)+sm(.45,.2,w2[0])*.35;ma=sm(.50,.58,fratt(q*9,4,8));a=mixc(L(.100,.155,.036),L(.045,.065,.018),ma);a=mixc(a,L(.20,.20,.07),sm(.2,.5,ver)*.45);a=mixc(a,L(.46,.40,.25),sm(.10,.55,-n[:,1])*.85);a=np.where((m=='Yellow')[:,None],mixc(L(.48,.42,.27),L(.36,.28,.13),gr),a);a=a*(.45+.42*fi)[:,None]*L(1.05,.92,.85);oc=(m=='Red');pu=(m=='Black');ra=fratt(q*L(260,40,260),3,2);a=np.where(oc[:,None],mixc(L(.50,.30,.045),L(.20,.09,.015),ra),a);a=np.where(pu[:,None],L(.004,.004,.004),a);h=np.where(oc|pu,0,(ver*.010+fi*.0022)*d);return a,h,np.where(oc|pu,.05,.30+.15*fi)
def squame(col,col2,pan,cel,riga=None):
    def f(c):
        p,n,m=c['p'],c['n'],c['mat'];d=np.ptp(p,axis=0).max();q=p/d;ax=int(np.argmax(np.ptp(p,axis=0)));z=q[:,ax];y=q[:,1];u=z*cel;v=y*cel*1.15;row=np.floor(u);hh=np.zeros(len(z));best=np.full(len(z),9.);ce=np.zeros(len(z))
        for r_ in(-1,0,1):ur=row+r_;off=(ur%2)*.5;vc=np.round(v-off)+off;dd=np.hypot((u-ur)/1.05,(v-vc)/.72);k=(dd<1)&(ur*1.<best*1.+1e9)&(dd<best);best=np.where(k,dd,best);ce=np.where(k,np.sin(ur*12.99+vc*78.23)*43758.5%1,ce);hh=np.where(k,1-dd**2,hh)
        fi=fratt(q*90,4,4);gr=fratt(q*6,4,3);pin=(m=='Fins');rag=np.abs(np.sin((y*1.0+z*.35)*150));a=mixc(pan,col,sm(-.15,.35,n[:,1]+(gr-.5)*.4));a=mixc(a,col2,sm(.45,.7,gr)*.6)
        if riga is not None:a=riga(a,m,q,gr)
        a=a*(.55+.6*hh)[:,None]*(.85+.3*ce)[:,None];a=np.where(pin[:,None],np.asarray(col2)*(.5+.7*rag)[:,None],a);return a,np.where(pin,rag*.002,hh*.0035)*d,np.where(pin,.45,.24+.2*fi)
    return f
def gabbiano(c):
    p,n,v=c['p'],c['n'],c['vecchia'];sat=v.max(1)-v.min(1);gia=(sat>.18)&(v[:,0]>v[:,2]*1.8);ne=v.mean(1)<.06;x=np.abs(p[:,0]);z=p[:,2];al=sm(.16,.26,x);u=np.where(al>.5,x*16,z*24);w=np.where(al>.5,z*9,p[:,0]*22+p[:,1]*22);co=np.floor(w);fu=w-co-.5;ur=u+np.where(co%2==0,.5,0);ro=np.floor(ur);t=ur-ro;bo=t-(1-.55*(fu*2)**2);h=np.where(bo<0,t*.6+.4*(1-np.abs(fu)*2),.0);bar=np.abs(np.sin((t*3+np.abs(fu)*5)*34+ro*2));id_=np.sin(ro*12.99+co*78.23)*43758.5%1;fi=fratt(p*60,3,4);gr=sm(.2,.6,n[:,1])*np.maximum(al,sm(.03,.10,p[:,1]-.30)*sm(-.55,-.2,-np.abs(z)))
    a=mixc(L(.56,.555,.54),L(.235,.255,.272),gr);pu=sm(1.22,1.34,x+(fu*.03));a=mixc(a,L(.022,.022,.024),pu);bi=sm(1.50,1.54,x)*(1-sm(1.60,1.64,x));a=mixc(a,L(.7,.7,.69),bi*.9);a=a*(.72+.34*np.clip(h+.3,0,1))[:,None]*(.94+.10*bar)[:,None]*(.94+.12*id_)[:,None];a=np.where(gia[:,None],L(.62,.36,.05)*(.75+.4*fi)[:,None],a);a=np.where((ne&(x<.2))[:,None],L(.01,.01,.01),a);return a,np.where(gia|(ne&(x<.2)),fi*.001,h*.006+bar*.0004),np.where(gia,.4,np.where(ne&(x<.2),.08,.78))
def balena_forma(P,W,NO):return P
LAV={'drago':dict(liv=2,teso=.5,pelle=drago,lato=2048),'serpente':dict(liv=2,teso=.6,pelle=serpente,lato=2048,taglia=.42),'squalo':dict(liv=1,teso=.7,pelle=squalo,lato=1024),
 'rana':dict(liv=1,teso=.5,pelle=rana,lato=1024),'uccello':dict(liv=2,teso=.5,pelle=gabbiano,lato=1024),
 'balena':dict(liv=3,teso=.4,pelle=mare(L(.030,.038,.046),L(.30,.31,.30),-.35,.22,L(.42,.41,.37),.6),lato=2048),'delfino':dict(liv=3,teso=.4,pelle=mare(L(.090,.105,.120),L(.46,.46,.45),-.05,.35),lato=1024),'manta':dict(liv=3,teso=.4,pelle=mare(L(.022,.028,.036),L(.55,.55,.53),-.1,.15,L(.05,.055,.06)),lato=1024),
 'pesce1':dict(liv=2,teso=.4,pelle=squame(L(.17,.20,.20),L(.30,.17,.09),L(.60,.60,.55),44),lato=512),
 'pesce3':dict(liv=2,teso=.4,pelle=squame(L(.62,.13,.012),L(.42,.07,.008),L(.70,.22,.04),44,lambda a,m,q,g:np.where((m=='Stripes')[:,None],L(.72,.70,.64),np.where((m=='Outline')[:,None],L(.012,.012,.012),a))),lato=512)}
if __name__=='__main__':
    for n in sys.argv[1:] or LAV:fai(n,**LAV[n])
