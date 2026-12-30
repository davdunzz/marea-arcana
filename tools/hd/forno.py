"""La luce degli interni calcolata raggio per raggio (Cycles) e stesa in mappe: penombre, contatti sotto i mobili, rimbalzi di colore, pietre che si fanno ombra da sole.
Le superfici grandi prendono la luce da una mappa (TEXCOORD_2 del modello), gli arredi scansionati, gia' fitti di vertici, dai vertici come prima.
uso: python3 tools/hd/forno.py comune [px=34] [spp=192] [bozza=1]      scrive assets/models/scuola/<stanza>.glb e build/luce/<stanza>.npz; poi tools/luce.gd fa le mappe per la scheda video
Mappe: L rgb = candele e fuochi; F r = finestre, g = quanta di L viene dal fuoco; G rg = da che parte arriva la luce delle candele, ba = quella delle finestre (pendenza attorno alla normale)"""
import sys,os,time,ctypes,glob
sys.path.insert(0,os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import scuola as S
from scuola import *
import xatlas,cv2,pickle
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
LU=R+'build/luce/'
# quanto valgono le superfici nella mappa rispetto alle altre: i soffitti alti meno, tavoli e gradini di piu'
DENS={'legnoS':.8,'calce':.6,'voltaBlu':.6,'pietraCastello':1.,'ferro':.6,'oroP':.7,'libri':.7,'cera':.5}
# strato della scansione, misura, giro: come DENTRO in game/mats.gd
STR={'pietraC':(5,2.0,0),'pietraCastello':(1,2.0,0),'MI_Brick':(1,2.0,0),'MI_UnevenBrick':(0,2.0,0),'lastrico':(20,2.2,0),'legnoS':(9,1.7,1),'legnoC':(9,1.7,1),'parquet':(23,2.0,0),'maiolica':(21,2.4,0),'calce':(6,2.0,0)}
def tab(n):
    t=open(R+'shaders/strati_tab.gdshaderinc').read();a=t.index(f'const float {n}[');return [float(x) for x in t[t.index('](',a)+2:t.index(')',a)].split(',')]
SC,RI,RG,RO=[tab(n) for n in('SC','RI','RG','RO')]
_alt={}
def altezza(s):
    """l'altezza della pietra scansionata, letta dallo stesso foglio che usa il gioco"""
    if not _alt:
        im=cv2.imread(R+'assets/hd/strati_d.webp',cv2.IMREAD_UNCHANGED);l=im.shape[1]//7;_alt['l']=l;_alt['im']=im[...,3].copy()
    if s not in _alt:l=_alt['l'];a=_alt['im'][s//7*l:s//7*l+l,s%7*l:s%7*l+l];_alt[s]=cv2.GaussianBlur(cv2.resize(a,(512,512),interpolation=cv2.INTER_AREA),(0,0),1.).astype(np.float32)/255
    return _alt[s]
def caso(r):return ((r.astype(np.int64).astype(np.uint32)*np.uint32(2654435761))>>16).astype(np.float64)/65536.       # lo stesso conto di strati: file scorse a caso
def rilievo(k,U):
    s,m,g=STR[k];q=(U[:,::-1] if g else U[:,:2])*m*SC[s];x,y=q[:,0].copy(),q[:,1]
    if RG[s]>0:x+=caso(np.floor((y-RO[s])*RG[s]))
    a=altezza(s);h=a[np.floor((y%1)*512).astype(int)%512,np.floor((x%1)*512).astype(int)%512];return (h-.7)*RI[s]*m*SC[s]*(1/SC[s])      # in metri
def blocchi(st):
    out={}
    for k,l in st.m.p.items():
        o=0;PP=[];NN=[];UU=[];II=[]
        for P,N,U,I in l:PP.append(P);NN.append(N);UU.append(U);II.append(I.reshape(-1,3).astype(np.int64)+o);o+=len(P)
        P,N,U,I=np.concatenate(PP),np.concatenate(NN),np.concatenate(UU),np.concatenate(II);ar=np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1);out[k]=(P,N,U,I[ar>1e-9])
    return out
def lin_(c):c=np.asarray(c,float)/255;return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)
_med={}
def tinte(k,P,U,col):
    """di che colore e' davvero ogni punto, per i rimbalzi: la media della scansione per la tinta del pezzo"""
    b=k.split('~')[0].split('#')[0]
    if b.startswith('strati'):
        if 's' not in _med:
            m=[]
            for f,c in(('strati_d',7),('interni_d',4)):
                im=cv2.imread(R+f'assets/hd/{f}.webp',cv2.IMREAD_REDUCED_COLOR_8)[...,::-1];l=im.shape[1]//c;m+=[lin_(im[y*l:y*l+l,x*l:x*l+l]).mean((0,1)) for y in range(im.shape[0]//l) for x in range(c)]
            t=open(R+'shaders/strati_tab.gdshaderinc').read();a=t.index('](',t.index('const vec3 TI'));_med['s']=np.array(m);_med['t']=np.array([[float(v) for v in q.split(',')] for q in t[a+2:].split('vec3(')[1:] for q in [q.split(')')[0]]])
        st=np.clip(np.floor(U[:,2]+.5).astype(int),0,len(_med['s'])-1);ti=np.clip(np.floor(U[:,3]+.5).astype(int),0,len(_med['t'])-1);return np.clip(_med['s'][st]*_med['t'][ti],.015,.75)
    if b.startswith('tappeto'):return np.tile([.13,.075,.055],(len(P),1))
    if b in('casaS','casaC'):return np.tile([.10,.09,.08] if b=='casaS' else [.22,.20,.17],(len(P),1))
    return np.tile(albedo(k.split('#')[0],col),(len(P),1))
def dividi(bl):
    """i pezzi grandi prendono la luce dalla mappa, quelli minuti o gia' fitti di punti dai vertici: si guarda pezzo per pezzo"""
    out={}
    for k,(P,N,U,I) in bl.items():
        if k.split('~')[0] in SPECIALI or k.startswith('lampada') or k in('lumeV','brace'):out[k]=(P,N,U,I);continue
        q=np.round(P*1000).astype(np.int64);_,g=np.unique(q,axis=0,return_inverse=True);g=g.ravel();n=g.max()+1;e=g[I];c=connected_components(coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,2]])),(n,n)),False)[1][g];nc=c.max()+1;ct=c[I[:,0]]
        ar=np.bincount(ct,np.linalg.norm(np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]),axis=1)/2,nc);nt=np.maximum(np.bincount(ct,minlength=nc),1);lo=np.full((nc,3),1e9);hi=np.full((nc,3),-1e9)
        for a in range(3):np.minimum.at(lo[:,a],c,P[:,a]);np.maximum.at(hi[:,a],c,P[:,a])
        v=(np.sqrt(2*ar/nt)<.088)|(np.linalg.norm(hi-lo,axis=1)<.60)
        for nome,s_ in((k,~v[ct]),(k+'#v',v[ct])):
            if s_.any():J=I[s_];u,inv=np.unique(J,return_inverse=True);out[nome]=(P[u],N[u],U[u],inv.reshape(-1,3))
    return out
def srotola(bl,chi,px,lato):
    at=xatlas.Atlas()
    for k in chi:P,N,U,I=bl[k];at.add_mesh((P*DENS.get(k.split('~')[0],1.)).astype(np.float32),I.astype(np.uint32),N.astype(np.float32))
    c=xatlas.ChartOptions();c.max_iterations=1;c.normal_deviation_weight=2.;c.max_cost=2.;p=xatlas.PackOptions();p.padding=3;p.bilinear=True;p.blockAlign=True;p.texels_per_unit=float(px);p.resolution=0;p.create_image=False;t=time.time();at.generate(c,p)
    while max(at.width,at.height)>lato:          # non ci sta: un poco meno fitta
        px*=min(.97,lato/max(at.width,at.height));at=None;return srotola(bl,chi,px,lato)
    out={}
    for i,k in enumerate(chi):v,I,uv=at[i];P,N,U,_=bl[k];out[k]=(P[v],N[v],np.c_[U[v],uv.astype(np.float64)] if U.shape[1]>2 else np.c_[U[v],np.zeros((len(v),0)),uv],I.astype(np.int64))
    w,h=(at.width+7)//8*8,(at.height+7)//8*8;s=A([at.width/w,at.height/h]);print('  mappa',w,'x',h,'riempita',round(at.utilization*100),'%  texel al metro',round(px),' pezzi',at.chart_count,' in',round(time.time()-t),'s',flush=True)
    for k in chi:out[k][2][:,-2:]*=s
    return out,w,h
class Pulito:
    """Open Image Denoise, quello dentro Blender, usato sulle mappe di luce"""
    def __init__(s):
        import bpy;b=os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(bpy.__file__))));b=[p for p in(os.path.dirname(bpy.__file__),b,os.path.join(sys.prefix,'lib/python%d.%d/site-packages/bpy'%sys.version_info[:2]),'/usr/local/lib/python%d.%d/site-packages/bpy'%sys.version_info[:2]) if glob.glob(p+'/lib/libOpenImageDenoise.so*')][0]
        for p in glob.glob(b+'/lib/libtbb.so*'):ctypes.CDLL(p,mode=ctypes.RTLD_GLOBAL)
        o=s.o=ctypes.CDLL(glob.glob(b+'/lib/libOpenImageDenoise.so*')[0]);V=ctypes.c_void_p;o.oidnNewDevice.restype=V;o.oidnNewFilter.restype=V;o.oidnGetDeviceError.restype=ctypes.c_int;s.d=V(o.oidnNewDevice(1));o.oidnCommitDevice(s.d)
    def __call__(s,a):
        o=s.o;V=ctypes.c_void_p;Z=ctypes.c_size_t;a=np.ascontiguousarray(a,np.float32);b=np.zeros_like(a);h,w=a.shape[:2];f=V(o.oidnNewFilter(s.d,b'RT'))
        for n,x in((b'color',a),(b'output',b)):o.oidnSetSharedFilterImage(f,n,x.ctypes.data_as(V),3,Z(w),Z(h),Z(0),Z(0),Z(0))
        o.oidnSetFilterInt(f,b'maxMemoryMB',1500);o.oidnSetFilterBool(f,b'hdr',ctypes.c_bool(True));o.oidnCommitFilter(f);o.oidnExecuteFilter(f);m=ctypes.c_char_p()
        if o.oidnGetDeviceError(s.d,ctypes.byref(m)):raise RuntimeError(m.value)
        o.oidnReleaseFilter(f);return b
def riempi(a,buono,giri=0):
    """i punti vuoti o sepolti prendono la luce dei vicini buoni (a cascata: dal piccolo al grande)"""
    L=[(np.where(buono[...,None],a,0).astype(np.float32),buono.astype(np.float32))]
    while min(L[-1][1].shape)>4:
        c,w=L[-1];h,l=w.shape;h2,l2=(h+1)//2,(l+1)//2;c=cv2.copyMakeBorder(c,0,h2*2-h,0,l2*2-l,cv2.BORDER_CONSTANT);w=cv2.copyMakeBorder(w,0,h2*2-h,0,l2*2-l,cv2.BORDER_CONSTANT);c=c.reshape(h2*2,l2*2,-1);s=lambda x:x[::2,::2]+x[1::2,::2]+x[::2,1::2]+x[1::2,1::2];cw=s(c*w[...,None]);ww=s(w);L.append((np.where(ww[...,None]>0,cw/np.maximum(ww,1e-9)[...,None],0),np.minimum(ww,1.)))
    c=L[-1][0]
    for q,w in L[-2::-1]:u=cv2.resize(c,(w.shape[1],w.shape[0]),interpolation=cv2.INTER_LINEAR).reshape(q.shape);c=np.where(w[...,None]>0,q,u)
    return c
def cuoci2(st,bl,spp,px,lato,passo=.075,bozza=False):
    import bpy
    t0=time.time();bl=dividi(bl);chi=[k for k in bl if k.split('~')[0] not in SPECIALI and not k.startswith('lampada') and k not in('lumeV','brace')];vert=[k for k in chi if k.endswith('#v')];map_=[k for k in chi if k not in vert];print(st.n,'vertici:',sum(len(bl[k][0]) for k in vert),'in',len(vert),'materiali; mappa:',[(k,len(bl[k][3])) for k in map_],flush=True)
    ne,w,h=srotola(bl,map_,px,lato);bl={**bl,**ne}
    bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';cy=sc.cycles;cy.device='CPU';cy.max_bounces=5;cy.diffuse_bounces=5;cy.glossy_bounces=0;cy.transmission_bounces=0;cy.caustics_reflective=False;cy.caustics_refractive=False;cy.use_denoising=False;cy.sample_clamp_indirect=6.;cy.use_light_tree=True;cy.use_adaptive_sampling=False;sc.world=bpy.data.worlds.new('w');sc.world.color=(0,0,0)
    B_=lambda P:np.stack([P[:,0],-P[:,2],P[:,1]],1)
    def maglia(nome,P,I,mats,mi=None,N=None,uv=None,alb=None):
        m=bpy.data.meshes.new(nome);m.vertices.add(len(P));m.vertices.foreach_set('co',B_(P).astype(np.float32).ravel());m.loops.add(I.size);m.loops.foreach_set('vertex_index',I.ravel().astype(np.int32));m.polygons.add(len(I));m.polygons.foreach_set('loop_start',np.arange(0,I.size,3,dtype=np.int32))
        for q in mats:m.materials.append(q)
        if mi is not None:m.polygons.foreach_set('material_index',mi.astype(np.int32))
        m.update()
        if uv is not None:u=m.uv_layers.new(name='luce');u.data.foreach_set('uv',np.stack([uv[I.ravel(),0],1-uv[I.ravel(),1]],1).astype(np.float32).ravel())
        if N is not None:m.normals_split_custom_set_from_vertices(B_(N).astype(np.float32).tolist())
        if alb is not None:c=m.color_attributes.new('alb','FLOAT_COLOR','POINT');c.data.foreach_set('color',np.c_[alb,np.ones(len(alb))].astype(np.float32).ravel())
        o=bpy.data.objects.new(nome,m);sc.collection.objects.link(o);return o
    img=bpy.data.images.new('luce',w,h,alpha=True,float_buffer=True);vetri=[];tutti=[]
    def mater(k,map=False):
        mt=bpy.data.materials.new(k);nt=mt.node_tree;nt.nodes.clear();ou=nt.nodes.new('ShaderNodeOutputMaterial');b0=k.split('~')[0]
        if b0 in VETRI or b0 in('soffitto','nebula','muto'):e=nt.nodes.new('ShaderNodeEmission');nt.links.new(e.outputs[0],ou.inputs[0]);e.inputs[0].default_value=(1,1,1,1) if b0 in VETRI else (.35,.5,1,1);e.inputs[1].default_value=0;vetri.append((b0,e))
        else:
            b=nt.nodes.new('ShaderNodeBsdfDiffuse');at=nt.nodes.new('ShaderNodeAttribute');at.attribute_name='alb';nt.links.new(at.outputs[0],b.inputs[0]);nt.links.new(b.outputs[0],ou.inputs[0])
            # il secondo vestito serve a trovare i punti sepolti: brilla solo il rovescio delle facce
            g=nt.nodes.new('ShaderNodeNewGeometry');e=nt.nodes.new('ShaderNodeEmission');nt.links.new(g.outputs['Backfacing'],e.inputs[1]);ad=nt.nodes.new('ShaderNodeAddShader');nt.links.new(b.outputs[0],ad.inputs[0]);nt.links.new(e.outputs[0],ad.inputs[1]);tutti.append((nt,ou,b,ad))
        if map:im=nt.nodes.new('ShaderNodeTexImage');im.image=img;nt.nodes.active=im;im.select=True
        return mt
    for k,(P,N,U,I) in bl.items():
        if k in('fiamma','buio','vetroC','brace') or k.startswith('lampada') or k=='lumeV' or k in map_:continue
        maglia('g_'+k,P,I,[mater(k)],alb=tinte(k,P,U,st.m.colors.get(k.split('#')[0],[.5,.5,.5,1])))
    # la maglia della mappa: tassellata fine dove la pietra ha rilievo, spostata con l'altezza della scansione
    PP=[];NN=[];LL=[];II=[];MI=[];ms=[];AL=[];o=0
    for j,k in enumerate(map_):
        P,N,U,I=bl[k];b0=k.split('~')[0];r=b0 in('pietraCastello','MI_Brick','MI_UnevenBrick','lastrico')
        if r and not bozza:
            P,N,U,I=tassella(P,N,U,I,passo);h_=rilievo(b0,U)
            # sui bordi di ogni pezzo niente spostamento: gli spigoli restano chiusi
            e=np.sort(np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]),axis=1);q=e[:,0]*len(P)+e[:,1];u,c=np.unique(q,return_counts=True);bo=u[c==1];f=np.ones(len(P));f[(bo//len(P)).astype(int)]=0;f[(bo%len(P)).astype(int)]=0;P=P+N*(h_*f)[:,None]
        PP.append(P);NN.append(N);AL.append(tinte(k,P,U,st.m.colors.get(k,[.5,.5,.5,1])));LL.append(U[:,-2:]);II.append(I+o);MI.append(np.full(len(I),j));ms.append(mater(k,True));o+=len(P)
    PP,NN,LL,II,MI,AL=[np.concatenate(x) for x in(PP,NN,LL,II,MI,AL)];ob=maglia('mappa',PP,II,ms,MI,NN,LL,AL);print('  triangoli da cuocere',len(II),flush=True)
    # vertici degli arredi: la copia rientrata di mezzo dito
    off={};VP=[];VI=[];VN=[];o=0
    for k in vert:
        P,N,U,I=bl[k];c=np.zeros_like(P);wg=np.zeros(len(P));ce=P[I].mean(1)
        for q in range(3):np.add.at(c,I[:,q],ce);np.add.at(wg,I[:,q],1)
        d=c/np.maximum(wg,1)[:,None]-P;l=np.linalg.norm(d,axis=1,keepdims=True);d=d/np.maximum(l,1e-9)*np.minimum(l*.25,.05);d[wg==0]=0;VP.append(P+d+N*.012);VI.append(I+o);VN.append(N);off[k]=(o,len(P));o+=len(P)
    so=None
    if vert:
        VP,VI,VN=[np.concatenate(x) for x in(VP,VI,VN)];so=maglia('sonda',VP,VI,[bpy.data.materials.new('s')],None,VN);pass
        for a in('visible_camera','visible_diffuse','visible_glossy','visible_transmission','visible_shadow'):setattr(so,a,False)
    lam=[]
    for x,y,z,e,c,r in st.lum:l=bpy.data.lights.new('l','POINT');l.energy=e*35;l.color=c;l.shadow_soft_size=r;q=bpy.data.objects.new('l',l);q.location=(x,-z,y);sc.collection.objects.link(q);lam.append((q,tuple(c)==FUOCO))
    bk=sc.render.bake;bk.use_pass_direct=True;bk.use_pass_indirect=True;bk.use_pass_color=False;bk.margin=0;bk.use_clear=True;vl=bpy.context.view_layer
    def scegli(q):
        for x in bpy.data.objects:x.select_set(False)
        q.select_set(True);vl.objects.active=q
    def luci(cand,fuo,fin):
        for q,f in lam:q.hide_render=not(fuo if f else cand)
        for k,e in vetri:e.inputs[1].default_value={'soffitto':.16,'nebula':.5,'muto':.10}.get(k,0) if cand and k not in VETRI else (1.6 if fin and k in VETRI else 0)
    def mappa(n,scala=1,nn=None):
        nonlocal img
        t=time.time();cy.samples=max(1,n);W,H=w//scala,h//scala
        if (img.size[0],img.size[1])!=(W,H):img.scale(W,H)
        img.pixels.foreach_set(np.zeros(W*H*4,np.float32))
        if nn is not None:ob.data.normals_split_custom_set_from_vertices(B_(nn).astype(np.float32).tolist())
        scegli(ob);bk.target='IMAGE_TEXTURES';bpy.ops.object.bake(type='DIFFUSE',margin=0,use_clear=True);a=np.empty(W*H*4,np.float32);img.pixels.foreach_get(a);a=a.reshape(H,W,4)[::-1];print('  mappa',W,'x',H,n,'raggi in',round(time.time()-t),'s',flush=True);return a[...,:3].copy(),a[...,3]>.5
    def nei_vertici(n):
        cy.samples=n;scegli(so);bk.target='VERTEX_COLORS';a=so.data.color_attributes.new('g','FLOAT_COLOR','POINT');so.data.color_attributes.active_color=a;bpy.ops.object.bake(type='DIFFUSE');a=so.data.color_attributes['g'];v=np.zeros(len(VP)*4,np.float32);a.data.foreach_get('color',v);so.data.color_attributes.remove(a);return v.reshape(-1,4)[:,:3].astype(np.float64)
    ha_v=any(k in VETRI for k,_ in vetri);ha_f=any(f for _,f in lam);pul=Pulito()
    # punti sepolti dietro altre facce
    for nt,ou,b,e in tutti:nt.links.new(e.outputs[0],ou.inputs[0])
    luci(False,False,False);cy.max_bounces=1;cy.diffuse_bounces=1;s_,cop=mappa(8);cy.max_bounces=5;cy.diffuse_bounces=5
    for nt,ou,b,e in tutti:nt.links.new(b.outputs[0],ou.inputs[0])
    buono=cop&(s_.mean(2)<.55);print('  coperti',round(cop.mean()*100),'%  sepolti',round((cop&~buono).sum()/max(cop.sum(),1)*100,1),'%',flush=True);res={}
    def pulisci(a,b,s=1):
        g=buono if s==1 else cv2.resize(buono.astype(np.uint8),(a.shape[1],a.shape[0]),interpolation=cv2.INTER_NEAREST)>0;return np.maximum(pul(riempi(a,b&g)),0)
    luci(True,True,False);a,c=mappa(spp);res['L']=pulisci(a,c)
    if ha_f:luci(False,True,False);a,c=mappa(max(spp//2,8));f=pulisci(a,c);res['fuoco']=np.clip(f.mean(2)/np.maximum(res['L'].mean(2),1e-4),0,1)
    if ha_v:luci(False,False,True);a,c=mappa(spp);res['fin']=pulisci(a,c).mean(2)
    # da dove arriva la luce: tre cotture con la normale inclinata di 45 gradi
    up=np.where(np.abs(NN[:,1:2])>.9,A([[1.,0,0]]),A([[0,1.,0]]));Tg=np.cross(up,NN);Tg/=np.maximum(np.linalg.norm(Tg,axis=1,keepdims=True),1e-9);Bg=np.cross(NN,Tg);s2=math.sqrt(.5)
    for nome,on,ar in(('gc',(True,True,False),True),('gf',(False,False,True),ha_v)):
        if not ar or bozza:continue
        luci(*on);E=[]
        for q in range(3):f=2*math.pi*q/3;a,c=mappa(max(spp//2,8),2,s2*NN+s2*(math.cos(f)*Tg+math.sin(f)*Bg));E.append(pulisci(a,c,2).mean(2))
        m=np.maximum(sum(E)/3,1e-4);res[nome]=np.stack([sum(e*math.cos(2*math.pi*q/3) for q,e in enumerate(E)),sum(e*math.sin(2*math.pi*q/3) for q,e in enumerate(E))],2)*(2/3)/s2/m[...,None]
    # vicino alle fiamme la luce non deve bruciarsi tutta
    x=res['L'].max(2,keepdims=True);res['L']=res['L']*np.where(x>1.4,(1.4+1.6*(1-np.exp(-(x-1.4)/1.6)))/np.maximum(x,1e-6),1.)
    lv={}
    if vert:
        G=[]
        for on in((True,True,False),(False,False,True)):
            if on[2] and not ha_v:G.append(np.zeros((len(VP),3)));continue
            luci(*on);G.append(nei_vertici(max(spp//2,32)))
        L=np.concatenate([G[0],G[1].mean(1,keepdims=True)],1)
        # i vertici finiti dentro un altro pezzo prendono la luce dei vicini che guardano dalla stessa parte
        for nt,ou,b,e in tutti:nt.links.new(e.outputs[0],ou.inputs[0])
        luci(False,False,False);cy.max_bounces=1;cy.diffuse_bounces=1;male=nei_vertici(12).mean(1)>.40;cy.max_bounces=5;cy.diffuse_bounces=5
        for nt,ou,b,e in tutti:nt.links.new(b.outputs[0],ou.inputs[0])
        print('  vertici sepolti',round(male.mean()*100,1),'%',flush=True)
        if male.any() and not male.all():from scipy.spatial import cKDTree;X6=np.c_[VP,VN*.12];_,i=cKDTree(X6[~male]).query(X6[male],4);L[male]=L[~male][i].mean(1)
        PO=np.concatenate([bl[k][0] for k in vert]);q=np.concatenate([np.round(PO*250),np.round(VN*3)],1).astype(np.int64);_,g=np.unique(q,axis=0,return_inverse=True);g=g.ravel();ng=g.max()+1;cn=np.bincount(g,minlength=ng);L=np.stack([np.bincount(g,L[:,c],ng)/cn for c in range(4)],1)[g];lv={k:L[a:a+n] for k,(a,n) in off.items()}
    # le sonde: la luce nell'aria, per chi si muove. Sei facce minuscole per punto, una per verso
    mu=[k for k in map_ if k.startswith('pietraCast') or k in('calce','MI_UnevenBrick')];lo=np.min([bl[k][0].min(0) for k in mu],0)+.3;hi=np.max([bl[k][0].max(0) for k in mu],0)-.3;pa=max(1.,float((np.prod(hi-lo)/16000)**(1/3)));nn=np.maximum(np.ceil((hi-lo)/pa).astype(int)+1,2);g=np.stack(np.meshgrid(*[np.arange(q) for q in nn],indexing='ij'),-1).transpose(2,1,0,3).reshape(-1,3)*pa+lo
    AX=A([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]],float);VP=[];VN=[]
    for n_ in AX:
        t1=np.roll(n_,1);t2=np.cross(n_,t1)
        for q in range(3):VP.append(g+(t1*math.cos(q*2.094)+t2*math.sin(q*2.094))*.002+n_*.002);VN.append(np.repeat(n_[None],len(g),0))
    m=len(g);VP=np.concatenate(VP);VN=np.concatenate(VN);VI=np.concatenate([np.stack([np.arange(m)+(f*3+q)*m for q in range(3)],1) for f in range(6)]);so=maglia('aria',VP,VI,[bpy.data.materials.new('s')],None,VN);[setattr(so,a_,False) for a_ in('visible_camera','visible_diffuse','visible_glossy','visible_transmission','visible_shadow')];t=time.time();sei=lambda v:v.reshape(6,3,m,3).mean(1)
    for nt,ou,b,e in tutti:nt.links.new(e.outputs[0],ou.inputs[0])
    luci(False,False,False);cy.max_bounces=1;cy.diffuse_bounces=1;male=sei(nei_vertici(6)).mean((0,2));cy.max_bounces=5;cy.diffuse_bounces=5
    for nt,ou,b,e in tutti:nt.links.new(b.outputs[0],ou.inputs[0])
    lu=lambda v:v.mean(-1);D=np.zeros((m,12),np.float32);luci(True,True,False);v=sei(nei_vertici(20 if bozza else 48));D[:,:3]=v.mean(0);D[:,3:6]=np.stack([lu(v[2*q]-v[2*q+1])/2 for q in range(3)],1)
    if ha_v:luci(False,False,True);v=sei(nei_vertici(20 if bozza else 48));D[:,6]=lu(v).mean(0);D[:,7:10]=np.stack([lu(v[2*q]-v[2*q+1])/2 for q in range(3)],1)
    D[:,10]=male<.22;os.makedirs(R+'assets/luce',exist_ok=True);open(R+'assets/luce/'+st.n+'_p.bin','wb').write(b'SND1'+struct.pack('<3I4f',*[int(q) for q in nn],*[float(q) for q in lo],pa)+D.tobytes());print('  sonde',nn,'passo',round(pa,2),'buone',round(D[:,10].mean()*100),'% in',round(time.time()-t),'s',flush=True)
    os.makedirs(LU,exist_ok=True);Z=np.zeros((h,w),np.float32);F=np.stack([np.sqrt(np.clip(res.get('fin',Z)/4,0,1)),res.get('fuoco',Z)],2);G=np.concatenate([np.clip(.5+res[q]/6,0,1) if q in res else np.full((h//2,w//2,2),.5) for q in('gc','gf')],2) if 'gc' in res or 'gf' in res else np.full((8,8,4),.5)
    rr=np.random.default_rng(1)
    with open(LU+st.n+'.raw','wb') as f:f.write(struct.pack('<4I',w,h,G.shape[1],G.shape[0])+res['L'].astype(np.float16).tobytes()+(F*255+rr.random(F.shape)).clip(0,255).astype(np.uint8).tobytes()+(G*255+rr.random(G.shape)).clip(0,255).astype(np.uint8).tobytes())
    np.savez(LU+st.n+'.npz',**{k:v.astype(np.float16) for k,v in res.items()});print(st.n,'cotta in',round(time.time()-t0),'s; L media',res['L'].mean().round(3),'p99',np.percentile(res['L'],99).round(2),flush=True);return bl,lv,map_
def scrivi2(st,bl,lv,map_):
    """il modello: UV della mappa in TEXCOORD_2, luce dei vertici in COLOR_0 solo dove serve"""
    sc_=st.m.col;import json as J
    bin_=bytearray();acc=[];bv=[];mats=[];pr=[]
    def put(a,t,ct,mm=False,norm=False,target=34962):
        while len(bin_)%4:bin_.append(0)
        b=a.tobytes();bv.append({'buffer':0,'byteOffset':len(bin_),'byteLength':len(b),'target':target});bin_.extend(b);d={'bufferView':len(bv)-1,'componentType':ct,'count':a.size if t=='SCALAR' else len(a),'type':t}
        if mm:d['min']=[float(x) for x in a.min(0)];d['max']=[float(x) for x in a.max(0)]
        if norm:d['normalized']=True
        acc.append(d);return len(acc)-1
    for k,(P,N,U,I) in bl.items():
        kk=k.split('#')[0];c=st.m.colors.get(kk,[1,1,1,1]);mats.append({'name':kk,'pbrMetallicRoughness':{'baseColorFactor':[float(x) for x in c],'roughnessFactor':.8,'metallicFactor':0}});at={'POSITION':put(P.astype(np.float32),'VEC3',5126,True),'NORMAL':put(N.astype(np.float32),'VEC3',5126),'TEXCOORD_0':put(U[:,:2].astype(np.float32),'VEC2',5126)}
        if k in map_:
            if U.shape[1]>4:at['TEXCOORD_1']=put(U[:,2:4].astype(np.float32),'VEC2',5126)
            at['TEXCOORD_2']=put(U[:,-2:].astype(np.float32),'VEC2',5126)
        else:
            if U.shape[1]>2:at['TEXCOORD_1']=put(U[:,2:4].astype(np.float32),'VEC2',5126)
            if k in lv:at['COLOR_0']=put((np.sqrt(np.clip(lv[k]/4,0,1))*65535).round().astype(np.uint16),'VEC4',5123,norm=True)
        pr.append({'attributes':at,'indices':put(I.astype(np.uint32).ravel(),'SCALAR',5125,target=34963),'material':len(mats)-1})
    nodes=[{'name':st.n,'mesh':0}];ms=[{'name':st.n,'primitives':pr}]
    if sc_:
        o=0;I=[];P=[]
        for p,i in sc_:I+=[i+o,i.reshape(-1,3)[:,::-1].ravel()+o];P.append(p);o+=len(p)
        ms.append({'name':st.n+'_c','primitives':[{'attributes':{'POSITION':put(np.concatenate(P).astype(np.float32),'VEC3',5126,True)},'indices':put(np.concatenate(I).astype(np.uint32),'SCALAR',5125,target=34963)}]});nodes.append({'name':st.n+'-colonly','mesh':1})
    while len(bin_)%4:bin_.append(0)
    j={'asset':{'version':'2.0','generator':'marea-arcana forno'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':ms,'materials':mats,'accessors':acc,'bufferViews':bv,'buffers':[{'byteLength':len(bin_)}]};js=J.dumps(j,separators=(',',':')).encode();js+=b' '*(-len(js)%4);os.makedirs(OUT,exist_ok=True)
    with open(OUT+st.n+'.glb','wb') as f:f.write(struct.pack('<III',0x46546C67,2,28+len(js)+len(bin_))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bin_),0x004E4942)+bytes(bin_))
    print(st.n,'triangoli',sum(len(b[3]) for b in bl.values()),'vertici',sum(len(b[0]) for b in bl.values()),'materiali',len(mats),'MB',round(len(bin_)/1e6,2),flush=True)
class Finta:
    """la stanza riletta da un file: basta per cuocerla su un altro computer, senza le scansioni"""
    def __init__(s,d):s.__dict__.update(d);s.m=type('M',(),dict(colors=d['colors'],col=d['col']))()
def fai(k):
    import interni;rg.seed(sum(map(ord,k)));st=STANZE[k]();bl=blocchi(st);os.makedirs(LU,exist_ok=True)
    d=dict(n=st.n,lum=st.lum,rt=st.rt,fuochi=[[round(float(v),2) for v in f] for f in st.fuochi],posti=st.posti,omb=st.omb,colors=st.m.colors,col=st.m.col);bl={k_:(P.astype(np.float32),N.astype(np.float32),U.astype(np.float32),I.astype(np.int32)) for k_,(P,N,U,I) in bl.items()};pickle.dump((d,bl),open(LU+k+'.geo','wb'));print(k,'costruita:',sum(len(b[3]) for b in bl.values()),'triangoli',flush=True)
if __name__=='__main__':
    ar=[a for a in sys.argv[1:] if '=' not in a];op=dict(a.split('=') for a in sys.argv[1:] if '=' in a)
    for k in ar:
        if op.get('geo')!='1':fai(k)
        if op.get('solo')=='geo':continue
        d,bl=pickle.load(open(LU+k+'.geo','rb'));st=Finta(d);bl={q:(P.astype(float),N.astype(float),U.astype(float),I.astype(np.int64)) for q,(P,N,U,I) in bl.items()};bl,lv,map_=cuoci2(st,bl,int(op.get('spp',192)),float(op.get('px',34)),int(op.get('lato',4096)),bozza=op.get('bozza')=='1');scrivi2(st,bl,lv,map_)
        J=R+'assets/dati/scuola.json';dati=json.load(open(J));dati[k]={'luci':st.rt,'fuochi':st.fuochi,'posti':st.posti,'ombre':st.omb+[[round(f[0],2),round(f[1]+.40,2),round(f[2],2),26.] for f in st.fuochi]};json.dump(dati,open(J,'w'),separators=(',',':'))
