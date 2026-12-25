"""Personaggi: corpi e teste Quaternius (CC0) su uno scheletro unico, vesti e cappelli da mago originali, animazioni riportate."""
from skin import *
import math,sys
Q="/home/claude/mesh2motion/mesh2motion-assets/CC0-packs/Quaternius/Modular Character Outfits - Fantasy[Standard]/Exports/glTF (Godot-Unreal)/Outfits/"
S='/home/claude/trebeljahr/quaternius-showcase/public/glb/';O='/home/claude/marea-arcana/assets/models/personaggi/';os.makedirs(O,exist_ok=True)
base=G(Q+'Male_Peasant.gltf');sk=base.j['skins'][0]['joints'];NOMI=[base.j['nodes'][k]['name'] for k in sk];IX={n:i for i,n in enumerate(NOMI)};RW=np.stack([base.W[k] for k in sk]);PJ=RW[:,:3,3]
PAR=[NOMI.index(base.j['nodes'][base.par[k]]['name']) if base.j['nodes'][base.par[k]].get('name') in IX else -1 for k in sk]
M1={'Root':'root','Hips':'pelvis','Abdomen':'spine_01','Torso':'spine_02','Chest':'spine_03','Neck':'neck_01','Head':'Head'}
for a,b in(('L','l'),('R','r')):
    M1.update({f'Shoulder.{a}':f'clavicle_{b}',f'UpperArm.{a}':f'upperarm_{b}',f'LowerArm.{a}':f'lowerarm_{b}',f'Hand.{a}':f'hand_{b}',f'UpperLeg.{a}':f'thigh_{b}',f'LowerLeg.{a}':f'calf_{b}',f'Foot.{a}':f'foot_{b}'})
    for f in('Index','Middle','Ring','Pinky','Thumb'):
        for k in range(1,5):M1[f'{f}{k}.{a}']=f'{f.lower()}_0{min(k,3)}_{b}'
def lisci(P,I,N0,ang=62):
    """normali morbide sui vertici saldati"""
    k=np.round(P*4000).astype(np.int64);_,inv=np.unique(k,axis=0,return_inverse=True);inv=inv.ravel();T=I.reshape(-1,3);fn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);N=np.zeros((inv.max()+1,3))
    for q in range(3):np.add.at(N,inv[T[:,q]],fn)
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12);n=N[inv];ok=(n*N0).sum(1)>math.cos(math.radians(ang));return np.where(ok[:,None],n,N0)
_g={}
def pezzo(path,filtro,mats=None,togli=(),smooth=False):
    """parti di un personaggio, spostate sullo scheletro comune"""
    if path not in _g:_g[path]=(G(path),)
    g=_g[path][0];out=[];k=g.j['skins'][0]['joints'];src={g.j['nodes'][i]['name']:g.W[i][:3,3] for s in g.j['skins'] for i in s['joints']}
    for(mn,mat,col,P,N,U,I,names,jo,w) in g.skins():
        if not filtro(mn) or mat in togli:continue
        mp=np.array([IX[M1.get(n,n)] if M1.get(n,n) in IX else IX['Head'] for n in names]);off=np.stack([PJ[mp[i]]-src[n] for i,n in enumerate(names)]);D=(off[jo]*w[...,None]).sum(1);P2=P+D
        N2=lisci(P2,I,N) if smooth else N
        out.append([(mats or {}).get(mat,mat),col,P2,N2,U,I,mp[jo],w])
    return out
def rigid(mat,col,m,joint):
    out=[]
    for k,l in m.p.items():
        for P,N,U,I in l:out.append([k if mat is None else mat,m.colors.get(k,col),P,N,U,I,np.tile([IX[joint],0,0,0],(len(P),1)),np.tile([1.,0,0,0],(len(P),1))])
    return out
ss=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
def anelli(mat,col,rings,seg,pesi,uvs=(3,2)):
    """superficie ad anelli: rings=[(centro,rx,rz,y,piega)] ; pesi(P)->(joints,weights)"""
    P=[];U=[]
    for i,(c,rx,rz,y,pg) in enumerate(rings):
        for k in range(seg+1):
            a=2*math.pi*k/seg;f=1+pg*(math.cos(a*9+.4)*.6+math.cos(a*5+1.3+i*.12)*.4);P.append([c[0]+rx*f*math.sin(a),y,c[1]+rz*f*math.cos(a)]);U.append([k/seg*uvs[0],i/len(rings)*uvs[1]])
    I=[];n=seg+1
    for i in range(len(rings)-1):
        for k in range(seg):a=i*n+k;I+=[a,a+n,a+1,a+1,a+n,a+n+1]
    P=np.array(P);I=np.array(I,np.uint32);N=lisci(P,I,np.tile([0,1.,0],(len(P),1)),181);c=np.array([0,0,-.03]);s=np.sign((N*(P-np.c_[np.zeros(len(P)),P[:,1],np.full(len(P),-.03)])).sum(1));
    if np.median(s)<0:N=-N;I=I.reshape(-1,3)[:,::-1].ravel()
    j,w=pesi(P);return [mat,col,P,N,np.array(U),I,j,w]
def veste(col,bordo,lunga=.09,ampia=1.0):
    def pg(P):
        y=P[:,1];x=P[:,0];side=np.clip(.5+x/.22,0,1);t=ss((1.02-y)/.42);c=ss((.56-y)/.3)*.62;pel=1-t*.86;j=np.tile([IX['pelvis'],IX['thigh_l'],IX['thigh_r'],0],(len(P),1));w=np.stack([pel,(1-pel)*side,(1-pel)*(1-side),np.zeros(len(P))],1)
        k=c>0.02;j2=j.copy();w2=w.copy();dom=side>.5;j2[k,3]=np.where(dom[k],IX['calf_l'],IX['calf_r']);w2[k,3]=c[k]*(1-pel[k]);w2[k,0]*=1;w2[k,1]*=(1-c[k]);w2[k,2]*=(1-c[k]);w2/=w2.sum(1,keepdims=True);return j2,w2
    R=[];ys=[1.10,1.04,.96,.86,.74,.62,.50,.38,.26,.16,lunga]
    for i,y in enumerate(ys):t=(1.10-y)/1.0;R.append(((0,-.035-.02*t),(.176+.160*t**.7*ampia),(.150+.175*t**.7*ampia),y,.015+.075*t))
    out=[anelli('veste',col,R,44,pg)];a=R[-1];out.append(anelli('bordo',bordo,[(a[0],a[1]*1.012,a[2]*1.012,lunga+.055,.09),(a[0],a[1]*1.02,a[2]*1.02,lunga-.006,.09)],44,pg))
    out.append(anelli('bordo',bordo,[((0,-.035),.186,.161,1.108,.0),((0,-.035),.192,.167,1.05,.0)],30,lambda P:(np.tile([IX['pelvis'],IX['spine_01'],0,0],(len(P),1)),np.tile([.6,.4,0,0],(len(P),1)))))
    return out
def maniche(col,bordo,larga=1.0,fin=.68):
    out=[]
    for s,b in((1,'l'),(-1,'r')):
        def pe(P,b=b,s=s):
            x=P[:,0]*s;t=ss((x-.38)/.12);h=ss((x-.66)/.06)*.0;j=np.tile([IX['upperarm_'+b],IX['lowerarm_'+b],IX['hand_'+b],0],(len(P),1));return j,np.stack([1-t,t-h,h,np.zeros(len(P))],1)
        xs=[.20+(fin-.20)*q/6 for q in range(7)];seg=18;P=[];U=[]
        for i,x in enumerate(xs):
            t=i/(len(xs)-1);r=.078+.060*t**1.6*larga
            for k in range(seg+1):a=2*math.pi*k/seg;P.append([s*x,1.46+math.cos(a)*r-(.045*t*t*larga if math.cos(a)<0 else 0)*(-math.cos(a)),-.07+math.sin(a)*r*.86]);U.append([k/seg*2,t*2])
        n=seg+1;I=[]
        for i in range(len(xs)-1):
            for k in range(seg):a=i*n+k;I+=[a,a+n,a+1,a+1,a+n,a+n+1]
        P=np.array(P);I=np.array(I,np.uint32);N=lisci(P,I,np.tile([0,1.,0],(len(P),1)),181);rad=P-np.c_[P[:,0],np.full(len(P),1.46),np.full(len(P),-.07)]
        if np.median((N*rad).sum(1))<0:N=-N;I=I.reshape(-1,3)[:,::-1].ravel()
        j,w=pe(P);out.append(['veste',col,P,N,np.array(U),I,j,w]);L=len(xs)-1;q=slice((L-1)*n,(L+1)*n);P2=P[q].copy();P2[:n]=P[L*n:(L+1)*n]*.85+P[(L-1)*n:L*n]*.15;P2=P2+N[q]*.004;I2=[]
        for k in range(seg):I2+=[k,k+n,k+1,k+1,k+n,k+n+1]
        I2=np.array(I2,np.uint32);
        if s*1<0 or True:
            fn=np.cross(P2[I2[1]]-P2[I2[0]],P2[I2[2]]-P2[I2[0]]);I2=I2 if fn@N[q][0]>0 else I2.reshape(-1,3)[:,::-1].ravel()
        out.append(['bordo',bordo,P2,N[q],np.array(U)[q],I2,j[q],w[q]])
    return out
def mantellina(col,bordo):
    def p(P):side=np.clip(np.abs(P[:,0])/.22,0,1)**1.5*.55;l=P[:,0]>0;j=np.tile([IX['spine_03'],0,0,0],(len(P),1));j[:,1]=np.where(l,IX['upperarm_l'],IX['upperarm_r']);return j,np.stack([1-side,side,np.zeros(len(P)),np.zeros(len(P))],1)
    R=[((0,-.045),.074,.074,1.575,0),((0,-.045),.095,.088,1.545,0),((0,-.045),.165,.115,1.515,.01),((0,-.04),.225,.140,1.46,.02),((0,-.035),.245,.158,1.38,.035),((0,-.03),.250,.170,1.30,.05)]
    return [anelli('veste',col,R,40,p),anelli('bordo',bordo,[((0,-.03),.254,.173,1.325,.048),((0,-.03),.257,.176,1.290,.052)],40,p),anelli('bordo',bordo,[((0,-.045),.080,.080,1.585,0),((0,-.045),.100,.094,1.548,0)],24,p)]
from kit import Mesh,T
def cappello(col,bordo,h=.44,piega=.13,y=1.745):
    m=Mesh();m.colors['veste']=col;m.colors['bordo']=bordo;seg=26;prof=[(.115,-.012),(.255,-.02),(.262,-.004),(.122,.012),(.112,.03),(.112,.075),(.086,.19),(.058,.30),(.030,.39),(.004,h)];P=[];U=[]
    for i,(r,yy) in enumerate(prof):
        t=max(0,(yy-.05)/h)
        for k in range(seg+1):a=2*math.pi*k/seg;w=.020*math.sin(a*2+.6) if 1<=i<=2 else 0;P.append([r*math.sin(a)+.05*t*t,y+yy+w-.10*t**3*(piega>0),r*1.08*math.cos(a)-.02-piega*t**1.8]);U.append([k/seg*3,i*.4])
    n=seg+1;P=np.array(P);U=np.array(U);qt=[[a,a+1,a+n,a+1,a+n+1,a+n] for i in range(len(prof)-1) for a in range(i*n,i*n+seg)]
    I=np.array(qt,np.uint32).ravel();N=lisci(P,I,np.tile([0,1.,0],(len(P),1)),181)
    m.raw('veste',P,N,U,I);a=slice(4*n,6*n);Pb=P[a]*1.0;c=np.array([0,0,-.02]);Pb=Pb+(Pb-np.c_[np.zeros(len(Pb)),Pb[:,1],np.full(len(Pb),-.02)])*.05;I2=np.array([[k,k+1,k+n,k+1,k+n+1,k+n] for k in range(seg)],np.uint32).ravel();m.raw('bordo',Pb,N[a],U[a],I2);return rigid(None,col,m,'Head')
def occhi(c=(1,1,1,1)):
    m=Mesh();m.colors['occhi']=list(c)
    for s in(1,-1):m.lathe('occhi',[(0,-.016),(.017,0),(0,.016)],8,T(s*.034,1.70,.055))
    return rigid(None,c,m,'Head')
def scrivi(nome,parti,anims=None):
    bin_=bytearray();acc=[];bv=[]
    def put(a,t,mm=False,tg=None):
        while len(bin_)%4:bin_.append(0)
        b=a.tobytes();v={'buffer':0,'byteOffset':len(bin_),'byteLength':len(b)};
        if tg:v['target']=tg
        bv.append(v);bin_.extend(b);ct={'float32':5126,'uint32':5125,'uint16':5123,'uint8':5121}[a.dtype.name];A={'bufferView':len(bv)-1,'componentType':ct,'count':a.size if t=='SCALAR' else len(a),'type':t}
        if mm:b2=a.reshape(len(a),-1);A['min']=[float(x) for x in b2.min(0)];A['max']=[float(x) for x in b2.max(0)]
        acc.append(A);return len(acc)-1
    n=len(NOMI);nodes=[]
    for i in range(n):
        b=base.j['nodes'][sk[i]];d={'name':NOMI[i]};L=base.L[sk[i]] if PAR[i]>=0 else RW[i]
        d['matrix' if False else 'translation']=[float(x) for x in L[:3,3]];d['rotation']=[float(x) for x in m2q(L[:3,:3])];ch=[k for k in range(n) if PAR[k]==i]
        if ch:d['children']=ch
        nodes.append(d)
    ib=put(np.linalg.inv(RW).transpose(0,2,1).astype(np.float32).reshape(-1,16),'MAT4');mats=[];mi={};pr={}
    for(k,col,P,N,U,I,j,w) in parti:pr.setdefault((k,tuple(col)),[]).append((P,N,U,I,j,w))
    prims=[]
    for(k,col),l in pr.items():
        o=0;II=[]
        for a in l:II.append(a[3]+o);o+=len(a[0])
        c=lambda q:np.concatenate([a[q] for a in l]);W=c(5).astype(np.float32);W/=W.sum(1,keepdims=True)
        mats.append({'name':k,'pbrMetallicRoughness':{'baseColorFactor':[float(x) for x in col],'metallicFactor':0,'roughnessFactor':.8}})
        prims.append({'attributes':{'POSITION':put(c(0).astype(np.float32),'VEC3',True,34962),'NORMAL':put(c(1).astype(np.float32),'VEC3',tg=34962),'TEXCOORD_0':put(c(2).astype(np.float32),'VEC2',tg=34962),'JOINTS_0':put(c(4).astype(np.uint8),'VEC4',tg=34962),'WEIGHTS_0':put(W,'VEC4',tg=34962)},'indices':put(np.concatenate(II).astype(np.uint32),'SCALAR',tg=34963),'material':len(mats)-1})
    J={'asset':{'version':'2.0'},'scene':0,'nodes':nodes,'accessors':acc,'bufferViews':bv,'skins':[{'joints':list(range(n)),'inverseBindMatrices':ib,'skeleton':0}]}
    J['meshes']=[{'name':'corpo','primitives':prims}];nodes.append({'name':'corpo','mesh':0,'skin':0});J['scenes']=[{'nodes':[0,n]}];J['materials']=mats
    if anims:
        J['animations']=[]
        for(nm,t,rot,tr) in anims:
            ti=put(t.astype(np.float32),'SCALAR');acc[ti]['min']=[float(t[0])];acc[ti]['max']=[float(t[-1])];sa=[];ch=[]
            for i in rot:sa.append({'input':ti,'output':put(rot[i].astype(np.float32),'VEC4'),'interpolation':'LINEAR'});ch.append({'sampler':len(sa)-1,'target':{'node':i,'path':'rotation'}})
            for i in tr:sa.append({'input':ti,'output':put(tr[i].astype(np.float32),'VEC3'),'interpolation':'LINEAR'});ch.append({'sampler':len(sa)-1,'target':{'node':i,'path':'translation'}})
            J['animations'].append({'name':nm,'samplers':sa,'channels':ch})
    while len(bin_)%4:bin_.append(0)
    J['buffers']=[{'byteLength':len(bin_)}];js=json.dumps(J,separators=(',',':')).encode();js+=b' '*(-len(js)%4);open(O+nome+'.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(bin_))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bin_),0x004E4942)+bytes(bin_))
def m2q(m):
    m=m/np.linalg.norm(m,axis=0);t=np.trace(m)
    if t>0:s=math.sqrt(t+1)*2;q=[(m[2,1]-m[1,2])/s,(m[0,2]-m[2,0])/s,(m[1,0]-m[0,1])/s,s/4]
    else:
        i=int(np.argmax(np.diag(m)));j,k=(i+1)%3,(i+2)%3;s=math.sqrt(max(1e-12,1+m[i,i]-m[j,j]-m[k,k]))*2;q=[0]*4;q[i]=s/4;q[j]=(m[j,i]+m[i,j])/s;q[k]=(m[k,i]+m[i,k])/s;q[3]=(m[k,j]-m[j,k])/s
    q=np.array(q);return q/np.linalg.norm(q)
def animazioni():
    g=G('/home/claude/j-ponzo/gltf-universal-animation-library/glTF/AnimationLibrary_Godot_Standard.gltf');sj=g.j['skins'][0]['joints'];nm={g.j['nodes'][i]['name']:i for i in sj}
    mp={'root':'root','DEF-hips':'pelvis','DEF-spine.001':'spine_01','DEF-spine.002':'spine_02','DEF-spine.003':'spine_03','DEF-neck':'neck_01','DEF-head':'Head'}
    for A,b in(('L','l'),('R','r')):
        mp.update({f'DEF-shoulder.{A}':f'clavicle_{b}',f'DEF-upper_arm.{A}':f'upperarm_{b}',f'DEF-forearm.{A}':f'lowerarm_{b}',f'DEF-hand.{A}':f'hand_{b}',f'DEF-thigh.{A}':f'thigh_{b}',f'DEF-shin.{A}':f'calf_{b}',f'DEF-foot.{A}':f'foot_{b}',f'DEF-toe.{A}':f'ball_{b}'})
        for f in('index','middle','ring','pinky'):
            for k in(1,2,3):mp[f'DEF-f_{f}.0{k}.{A}']=f'{f}_0{k}_{b}'
        for k in(1,2,3):mp[f'DEF-thumb.0{k}.{A}']=f'thumb_0{k}_{b}'
    inv={v:nm[k] for k,v in mp.items()};order=[n for n in NOMI if n in inv];rr={n:g.W[inv[n]][:3,:3]/np.linalg.norm(g.W[inv[n]][:3,:3],axis=0) for n in order};C={n:rr[n].T@(RW[IX[n]][:3,:3]) for n in order}
    vuoi={'Idle_Loop':'fermo','Idle_Talking_Loop':'parla','Idle_Torch_Loop':'torcia','Walk_Loop':'cammina','Walk_Formal_Loop':'passeggia','Jog_Fwd_Loop':'corri','Sprint_Loop':'scatta','Sitting_Idle_Loop':'seduto','Sitting_Talking_Loop':'seduto_parla','Dance_Loop':'balla','Death01':'muore','Fixing_Kneeling':'aggiusta','Hit_Chest':'colpito','Interact':'interagisce','PickUp_Table':'prende','Spell_Simple_Enter':'inc_entra','Spell_Simple_Idle_Loop':'inc_fermo','Spell_Simple_Shoot':'inc_lancia','Spell_Simple_Exit':'inc_esce','Sword_Attack':'attacca','Crouch_Idle_Loop':'accucciato','Swim_Fwd_Loop':'nuota','Swim_Idle_Loop':'galleggia','Driving_Loop':'guida','Jump_Loop':'aria'}
    out=[]
    for a in g.j['animations']:
        if a['name'] not in vuoi:continue
        ch={};dur=0
        for c in a['channels']:
            s=a['samplers'][c['sampler']];t=g.acc(s['input']).ravel().astype(float);v=g.acc(s['output']).astype(float)
            if s.get('interpolation')=='CUBICSPLINE':v=v.reshape(len(t),3,-1)[:,1]
            ch[(c['target']['node'],c['target']['path'])]=(t,v);dur=max(dur,t[-1])
        n=max(2,int(round(dur*24))+1);T_=np.linspace(0,dur,n);rot={IX[k]:np.zeros((n,4)) for k in order if k!='root'};tr={IX['pelvis']:np.zeros((n,3))};prev={}
        def samp(node,path,t,d):
            if (node,path) not in ch:return d
            tt,v=ch[(node,path)];i=min(max(np.searchsorted(tt,t)-1,0),len(tt)-2) if len(tt)>1 else 0
            if len(tt)==1:return v[0]
            f=np.clip((t-tt[i])/max(tt[i+1]-tt[i],1e-9),0,1);a_,b_=v[i],v[i+1]
            if path=='rotation' and a_@b_<0:b_=-b_
            r=a_+(b_-a_)*f;return r/np.linalg.norm(r) if path=='rotation' else r
        for f,t in enumerate(T_):
            W={}
            def wm(i):
                if i in W:return W[i]
                nd=g.j['nodes'][i];M=np.eye(4);M[:3,:3]=quat(samp(i,'rotation',t,nd.get('rotation',[0,0,0,1])))@np.diag(samp(i,'scale',t,nd.get('scale',[1,1,1])));M[:3,3]=samp(i,'translation',t,nd.get('translation',[0,0,0]));W[i]=M if g.par[i]<0 else wm(g.par[i])@M;return W[i]
            TW={'root':RW[IX['root']][:3,:3]}
            for k in order:
                m=wm(inv[k])[:3,:3];m=m/np.linalg.norm(m,axis=0);
                if k!='root':TW[k]=m@C[k]
            for k in order:
                if k=='root':continue
                p=PAR[IX[k]];pn=NOMI[p];R=TW[pn].T@TW[k];q=m2q(R)
                if k in prev and prev[k]@q<0:q=-q
                prev[k]=q;rot[IX[k]][f]=q
            h=wm(inv['pelvis'])[:3,3]-g.W[inv['pelvis']][:3,3];d=PJ[IX['pelvis']]+h*(PJ[IX['pelvis']][1]/g.W[inv['pelvis']][1,3]);tr[IX['pelvis']][f]=(np.linalg.inv(RW[IX['root']])@np.array([*d,1]))[:3]
        out.append((vuoi[a['name']]+('-loop' if 'Loop' in a['name'] else ''),T_,rot,tr))
    return out
C=lambda h:[((int(h[i:i+2],16)/255)**2.2) for i in(0,2,4)]+[1.0]
PELLE=C('d9a07c');mM=lambda t:{'MI_Peasant':'MI_Peasant#'+t,'MI_Ranger':'MI_Ranger#'+t}
def corpo(tipo,tinta='ffffff',pelle='d9a07c',solo=None,togli=()):
    f={'cm':'Male_Peasant','cf':'Female_Peasant','rm':'Male_Ranger','rf':'Female_Ranger'}[tipo];p=pezzo(Q+f+'.gltf',lambda n:(solo is None or any(s in n for s in solo)) and not any(s in n for s in togli) and 'Hood' not in n,{**mM(tinta),'MI_Regular_Male':'pelle','MI_Regular_Female':'pelle'})
    for x in p:
        if x[0]=='pelle':x[1]=C(pelle)
        else:x[1]=[1,1,1,1]
    return p
def testa(pack,f,capelli=None,pelle='d9a07c',togli=(),cambia=None):
    p=pezzo(S+f'modular_{pack}/{f}.glb',lambda n:n.endswith('Head'),{'Skin':'pelle','Skin_Darker':'pelle'},togli,True)
    for x in p:
        if x[0]=='pelle':x[1]=C(pelle)
        elif capelli and (x[0].startswith('Hair') or x[0] in('Eyebrows','Moustache') or (x[0].startswith('Brown') and pack=='women') or (f=='Formal' and x[0]=='Red')):x[1]=C(capelli)
        if cambia and x[0] in cambia:x[1]=C(cambia[x[0]])
        x[0]='pelle' if x[0]=='pelle' else 'tinta'
    return p
def intero(pack,f,cambia=None,togli=(),pelle='d9a07c'):
    p=pezzo(S+f'modular_{pack}/{f}.glb',lambda n:'Backpack' not in n,None,togli,True)
    for x in p:
        if x[0].startswith('Skin'):x[1]=C(pelle)
        elif cambia and x[0] in cambia:x[1]=C(cambia[x[0]])
        x[0]='pelle' if x[0].startswith('Skin') else 'tinta'
    return p
def mago(tipo,col,bordo,head,cap=True,tinta='808080',pelle='d9a07c',h=.44,mant=True):
    c,b=C(col),C(bordo);r=corpo(tipo,tinta,pelle,togli=('Pauldron','Bracer','Belt','Legs'))+veste(c,b)+maniche(c,b)+head
    if mant:r+=mantellina(c,b)
    if cap:r+=cappello(c,b,h)
    return r
if __name__=='__main__':
    ORO='c9973a';P={}
    P['tobia']=corpo('cm','c8d2dc','c98f6a')+testa('men','Adventurer','5a4632','c98f6a')
    P['brezza']=corpo('rf','8fb0e0')+testa('women','Formal','a8361c')
    P['olmo']=mago('cm','2f5a3a',ORO,testa('men','King','e8e6e0','d9a98a',('Gold',)),h=.36)
    P['berta']=corpo('cf','e8d0b0')+testa('women','Casual','c89a4a')
    P['spiga']=corpo('cf','b8a890')+testa('women','Medieval','d8d4cc','d2a184',cambia={'Brown':'6a5038','LightBrown':'7a6044','DarkBrown':'4a3828','White':'dcd8d0'})
    P['elio']=corpo('rm','c8e0a8','b97f5a')+testa('men','Casual2','3a2618','b97f5a')
    P['ortica']=intero('women','Witch',{'Purple':'3d5a2c','Gold':'8a7a3a','Hair_Black':'8a8a80','Brown2':'3a3020','Brown':'2c2418'},pelle='b9c08a')
    P['eudora']=mago('cf','1c2f6e','d8b35a',testa('women','Suit','dfe2ea',togli=()),tinta='5060a0',h=.52)
    P['silvano']=mago('cm','5c2a6e',ORO,testa('men','Suit','4a4038','c9a080'),tinta='705080')
    P['monaco']=mago('cm','6e6a62','8a8478',testa('men','Farmer','a09888',togli=('Beige','Red')),cap=False,tinta='807868')
    P['oste']=corpo('cm','d8a888')+testa('men','Worker','6a4a2c',togli=('Worker_Yellow','Yellow','Worker_Vest'))
    P['mercante']=corpo('rm','e0a070','a8744e',togli=('Pauldron',))+testa('men','Farmer','2c2018','a8744e')
    P['paesano1']=corpo('cm','b0c4a8')+testa('men','Casual','6a4a2a');P['paesano2']=corpo('cm','c0a8c8','8c5a3c')+testa('men','Suit','1c1410','8c5a3c');P['paesano3']=corpo('cm','d0c090')+testa('men','Farmer','8a6a3a')
    P['paesana1']=corpo('cf','a8c0d8')+testa('women','Formal','4a2c1a');P['paesana2']=corpo('cf','d8a8a0','8c5a3c')+testa('women','Casual','20160f','8c5a3c');P['paesana3']=corpo('rf','b0c890')+testa('women','Suit','b06a30')
    P['guardia']=intero('men','King',{'Gold':'b8bcc8','Blue':'27457a','Beige':'c8c8c8','Hair_White':'5a4028'},togli=())
    P['studente1']=mago('cm','17306a','d8a83a',testa('men','Casual','7a4a22'),cap=False,tinta='506090');P['studente2']=mago('cf','4a1f66','b8c4e0',testa('women','Casual','d8b060'),cap=False,tinta='705090');P['studente3']=mago('cm','0f4f52','d8c890',testa('men','Casual2','1c1410','8c5a3c'),cap=True,tinta='407070',pelle='8c5a3c',h=.40);P['studente4']=mago('cf','17306a','d8a83a',testa('women','Formal','c0441c'),cap=True,tinta='506090',h=.40)
    # ---- Libro Secondo: allievi delle tre Case (abito scuro, mantellina e bordi del colore della Casa) e nuovi professori
    CS=[('7a4f0c','e0ac42'),('0c4a50','35bcbe'),('3a1a68','9564e0')]
    def allievo(t,k,head,pelle='d9a07c',cap=False,h=.38):
        c,b=C('171a26'),C(CS[k][1]);r=corpo(t,'3a3c48',pelle,togli=('Pauldron','Bracer','Belt','Legs'))+veste(c,b)+maniche(c,b)+head+mantellina(C(CS[k][0]),b);return r+cappello(c,b,h) if cap else r
    P['nico']=allievo('cm',1,testa('men','Casual','b0481a','e8b592'),'e8b592');P['viola']=allievo('cf',1,testa('women','SciFi','2a1c34','d8a888',cambia={'Hair_Black':'33203f','Blue':'5a3a78'}),'d8a888')
    P['fiammetta']=allievo('cf',2,testa('women','Formal','d8481a','e8b592'),'e8b592');P['bianca']=allievo('cf',0,testa('women','Suit','ecdcae','e8b592'),'e8b592');P['kofi']=allievo('cm',2,testa('men','Casual2','140e0c','6a3f26'),'6a3f26')
    P['orso']=allievo('cm',0,testa('men','Adventurer','4a3020','c98f6a'),'c98f6a');P['tommaso']=allievo('cm',0,testa('men','Suit','6a4424'),cap=True);P['livio']=allievo('cm',2,testa('men','Beach','e2d4a0','e4b494',togli=('Earrings',)),'e4b494')
    P['st_f1']=allievo('cf',0,testa('women','Soldier','3a2418','8c5a3c'),'8c5a3c');P['st_a1']=allievo('cm',1,testa('men','Casual','201610','a8744e'),'a8744e',True);P['st_a2']=allievo('cf',1,testa('women','Casual','c89a4a'));P['st_t1']=allievo('cf',2,testa('women','Punk','8a3ad0',togli=('Pink',)) if False else testa('women','Adventurer','5a3018','c98f6a'),'c98f6a',True);P['st_t2']=allievo('cm',2,testa('men','Punk','2a1a4a','d9a07c',togli=('Earrings',),cambia={'Red':'6a3ac0','Red_Dark':'4a2890'}));P['st_f2']=allievo('cm',0,testa('men','Casual2','8a5a2a'))
    P['nives']=mago('cf','26364a','c4ccd8',testa('women','Soldier','ccd2da','d2a184'),cap=False,tinta='4a5a70');P['quinto']=mago('cm','4c3524','b89a58',testa('men','Worker','a8a296','d2a080',togli=('Worker_Yellow','Yellow','Worker_Vest')),cap=False,tinta='6a5440');P['aurelio']=mago('cm','1c2f6e','d8b35a',testa('men','King','f0eee8','d9b094',('Gold',)),cap=False,tinta='5060a0')
    if '--nuovi' in sys.argv:P={k:v for k,v in P.items() if k in('nico','viola','fiammetta','bianca','kofi','orso','tommaso','livio','st_f1','st_f2','st_a1','st_a2','st_t1','st_t2','nives','quinto','aurelio')}
    hood=pezzo(Q+'Male_Ranger.gltf',lambda n:'Hood' in n,{'MI_Ranger':'ombra'});bl=[0,0,0,1]
    si=[['ombra',bl]+x[2:] for x in corpo('cm',solo=('Body','Arms'))+veste(bl,bl,.02,1.25)+maniche(bl,bl,1.7)+mantellina(bl,bl)+hood]
    if '--nuovi' in sys.argv:
        for k,v in P.items():scrivi(k,v);print(k,sum(len(x[5])//3 for x in v),end=' ')
        sys.exit()
    P['silente']=si+occhi()
    P['braccia']=corpo('rm','8896b8',solo=('Arms',),togli=('Bracer',))+maniche(C('1c2c58'),C(ORO),.12,.60)
    for k,v in P.items():scrivi(k,v);print(k,sum(len(x[5])//3 for x in v),end=' ')
    scrivi('anim',[P['silente'][-1]],animazioni());print('ok')
