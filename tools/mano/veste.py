"""Manica, cordone, polsino di lino e gemello: tutto nello spazio della camera, come la mano. Colori: R ombra fuori, G ombra dentro, B quanto si muove."""
import sys;sys.argv=sys.argv[:1]
from esporta import *;import pickle,manica
from bacchette import Pezzo,TAU as T2,mm,ORO,ARG,mix,lisc
V0,P,F,(NU,NV)=pickle.load(open('manica.pkl','rb'));fz=np.load('fp.npz');T,R=fz['T'],fz['R'];e=-FA;G_=P.reshape(NV,NU,3)
import scipy.ndimage as ndi
# un filo di liscio: via le punte della simulazione
for _ in range(2):G_=G_*.5+.125*(np.roll(G_,1,1)+np.roll(G_,-1,1))+.25*np.concatenate([G_[:1]*.5+G_[1:2]*.5,(G_[:-2]+G_[2:])/2,G_[-1:]*.5+G_[-2:-1]*.5])
import manica as mz
# la stoffa non entra mai nel polsino
q=G_-T;ss=q@e;x_=q@mz.lato;y_=q@mz.alto;rx=.0368+.055*np.clip(ss,0,None)+.0030;ry=.0308+.060*np.clip(ss,0,None)+.0030;k_=np.sqrt((x_/rx)**2+(y_/ry)**2);sp_=np.where((k_<1)&(ss<.045),1/np.maximum(k_,.2)-1,0);print('spinti',(sp_>0).sum());sp_=ndi.gaussian_filter(sp_,(1.2,1.2),mode=('nearest','wrap'))*1.5;G_=G_+(sp_*x_)[...,None]*mz.lato+(sp_*y_)[...,None]*mz.alto
Gz=np.concatenate([G_,G_[:,:1]],1);n,m=Gz.shape[:2];Pu=np.roll(G_,-1,1)-np.roll(G_,1,1);Pv=np.gradient(G_,axis=0);N=np.cross(Pv,Pu);N/=np.linalg.norm(N,axis=-1,keepdims=True)
c=G_.mean(1,keepdims=True)
if ((N*(G_-c)).sum(-1)>0).mean()<.5:N=-N;verso=-1
else:verso=1
i=np.arange(n-1)[:,None]*m+np.arange(m-1);I=np.stack([i,i+m,i+m+1,i,i+m+1,i+1],-1).reshape(-1,3)
Vf=Gz.reshape(-1,3);nf=np.cross(Vf[I[:,1]]-Vf[I[:,0]],Vf[I[:,2]]-Vf[I[:,0]]);Nz=np.concatenate([N,N[:,:1]],1).reshape(-1,3)
if (nf*Nz[I[:,0]]).sum(1).mean()<0:I=I[:,[0,2,1]]
# ombre: la stoffa su se stessa, il polsino, la mano
Vp,Fp=sagoma_polsino(T);d=open('/home/claude/marea-arcana/assets/models/personaggi/mano_presa.glb','rb').read();k=struct.unpack('<I',d[12:16])[0];J=js.loads(d[20:20+k]);B_=d[28+k:];a=lambda q:(lambda A,v:np.frombuffer(B_,{5126:'f4',5125:'u4'}[A['componentType']],A['count']*{'VEC3':3,'SCALAR':1}[A['type']],v['byteOffset']))(J['accessors'][q],J['bufferViews'][J['accessors'][q]['bufferView']]);pr=J['meshes'][0]['primitives'][0];Vm=a(pr['attributes']['POSITION']).reshape(-1,3).astype(float);Im=a(pr['indices']).reshape(-1,3).astype(int)[::4]
Vo=np.concatenate([Vf,Vp]);To=np.concatenate([I,tri(np.array(Fp))+len(Vf)]);fuori=ao(Vf+Nz*8e-4,Nz,Vo,To,.07,48);dentro=ao(Vf-Nz*8e-4,-Nz,Vo,To,.09,48);print('ombre manica',fuori.mean().round(2),dentro.mean().round(2))
Lr=np.linalg.norm(np.diff(Gz[0],axis=0),axis=1).sum();u=np.linspace(0,Lr,m)[None]*np.ones((n,1));v=np.concatenate([np.zeros((1,NU)),np.cumsum(np.linalg.norm(np.diff(G_,axis=0),axis=2),0)]);v=np.concatenate([v,v[:,:1]],1);print('bordo',Lr.round(3),'lunghezza',v.max().round(3))
basso=lisc(-.01,-.11,Gz[...,1]-(T[1]));lib=np.clip(1-v/ v.max(),0,1)**1.3*(.12+.88*basso)
O='/home/claude/marea-arcana/assets/models/personaggi/';parti=[('manica','veste',Vf,Nz,np.stack([u.ravel(),v.ravel()],1),np.stack([fuori,dentro,lib.ravel(),np.ones(len(Vf))],1),I,None,None)]
# cordone attorcigliato sul bordo
ff=lambda A,k:np.stack([np.interp(np.linspace(0,len(A),k*len(A)+1),np.arange(len(A)+1),np.append(A[:,q],A[0,q])) for q in range(A.shape[1])],1)
bor=ff(G_[0],2);bor[:-1]=ndi.gaussian_filter1d(bor[:-1],1.2,axis=0,mode='wrap');bor[-1]=bor[0];nb_=ff(N[0],2);sm=ff(np.stack([fuori.reshape(n,m)[0,:-1],lib[0,:-1]],1),2);tg=np.roll(bor[:-1],-1,0)-np.roll(bor[:-1],1,0);tg=np.concatenate([tg,tg[:1]]);tg/=np.linalg.norm(tg,axis=1,keepdims=True);w=np.cross(tg,nb_);w/=np.linalg.norm(w,axis=1,keepdims=True);nn=np.cross(w,tg);h=10;f=np.linspace(0,T2,h+1);r=2.3*mm;D=nn[:,None]*np.cos(f)[None,:,None]+w[:,None]*np.sin(f)[None,:,None];Pc=bor[:,None]+D*r;s_=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(bor,axis=0),axis=1))]);nc=len(bor);i=np.arange(nc-1)[:,None]*(h+1)+np.arange(h);Ic=np.stack([i,i+h+1,i+h+2,i,i+h+2,i+1],-1).reshape(-1,3);Pc_=Pc.reshape(-1,3);nf=np.cross(Pc_[Ic[:,1]]-Pc_[Ic[:,0]],Pc_[Ic[:,2]]-Pc_[Ic[:,0]])
if (nf*D.reshape(-1,3)[Ic[:,0]]).sum(1).mean()<0:Ic=Ic[:,[0,2,1]]
giri=round(s_[-1]/.0075);parti.append(('cordone','cordone',Pc_,D.reshape(-1,3),np.stack([(s_/s_[-1]*giri)[:,None]*np.ones(h+1),np.ones(nc)[:,None]*f/T2],-1).reshape(-1,2),np.repeat(np.stack([.35+.65*sm[:,0],np.zeros(nc),sm[:,1],np.ones(nc)],1),h+1,0),Ic,None,None))
# polsino di lino: bordo girato, pieghe piccole, un'apertura con il gemello
lato=manica.lato;alto=manica.alto;mq=72;t=np.linspace(0,T2,mq+1);sez=[]
def anello_(s,dr,pie):
    rx=.0368+.055*max(s,0)+dr;ry=.0308+.060*max(s,0)+dr;o=pie*(np.sin(t*5+s*160)*.45+np.sin(t*9-s*210+1.)*.35+np.sin(t*3+s*90)*.5)*mm;q=1+0*t;return T+e*s+np.outer(np.cos(t)*(rx+o),lato)+np.outer(np.sin(t)*(ry+o),alto)
prof=[(.030,-2.2),(.016,-2.0),(.004,-1.8),(-.0035,-1.75),(-.0052,-1.3),(-.0058,-.6),(-.0055,.1),(-.0044,.55),(-.0025,.62),(-.0006,.60),(.0000,.30),(.0006,.60),(.0030,.62),(.0055,.62),(.0061,.30),(.0067,.60),(.010,.60),(.014,.58),(.018,.45),(.022,-.4),(.027,-2.6),(.034,-6.)]
Q=np.array([anello_(s,dr*mm,lisc(.001,.03,s)*1.5+.12) for s,dr in prof]);p=Pezzo();p.griglia(Q,(1,1,1),0,.9,0);Vq,Nq,Iq=p.V[0],p.N[0],p.I[0];cc=T+e*((Vq-T)@e)[:,None];est=np.arange(len(Vq))//(mq+1)>=6
if ((Nq*(Vq-cc)).sum(1)[est]>0).mean()<.5:Nq=-Nq;Iq=Iq[:,[0,2,1]]
Vo2=np.concatenate([Vf,Vq,Vm]);To2=np.concatenate([I,Iq+len(Vf),Im+len(Vf)+len(Vq)]);oq=ao(Vq+Nq*6e-4,Nq,Vo2,To2,.035,48);sq=np.repeat([s for s,_ in prof],mq+1);parti.append(('polsino','lino',Vq,Nq,np.stack([np.tile(t,len(prof))*.036,sq],1),np.stack([oq,oq,0*oq,np.ones(len(oq))],1),Iq,None,None))
def orienta_(I_,V_,N_):nf=np.cross(V_[I_[:,1]]-V_[I_[:,0]],V_[I_[:,2]]-V_[I_[:,0]]);g=(nf*N_[I_[:,0]]).sum(1)<0;I_=I_.copy();I_[g]=I_[g][:,[0,2,1]];return I_
parti=[(a_,b_,V_,N_,U_,C_,orienta_(I_,V_,N_),j_,w_) for a_,b_,V_,N_,U_,C_,I_,j_,w_ in parti]
scrivi(O+'veste.glb',parti,[np.eye(4)]*15,T)
# gemello: un piccolo sole d'oro, nello spazio della camera
av=np.radians(np.arange(360));Cb=T+e*.0095+np.outer(np.cos(av)*.0385,lato)+np.outer(np.sin(av)*.0325,alto);Nb=np.outer(np.cos(av)/.0368,lato)+np.outer(np.sin(av)/.0308,alto);Nb/=np.linalg.norm(Nb,axis=1,keepdims=True);an=av[np.argmax((Nb*-Cb/np.linalg.norm(Cb,axis=1,keepdims=True)).sum(1))]-np.radians(14);print('gemello a',np.degrees(an).round());cb=T+e*-.0004+lato*np.cos(an)*(.0368+.0011+.0006)+alto*np.sin(an)*(.0308+.0011+.0007);nb2=lato*np.cos(an)/.0368+alto*np.sin(an)/.0308;nb2/=np.linalg.norm(nb2);xb=np.cross(nb2,e);xb/=np.linalg.norm(xb);Mb=np.stack([xb,nb2,np.cross(xb,nb2)],1)
p=Pezzo();q=np.linspace(0,1,12)[:,None];f=np.linspace(0,T2,49)[None];rr=np.where(q<.55,q/.55*3.1,3.1+(q-.55)/.45*1.1)*mm*(1+.05*np.cos(16*f)*(q>.5));yy=np.where(q<.55,1.5-.5*(q/.55)**2,1.45-(q-.55)/.45*1.4)*mm*np.ones_like(f);p.griglia(np.stack([rr*np.cos(f),yy,rr*np.sin(f)],-1)[::-1],mix(np.array(ORO)*.55,ORO,np.where(np.abs(q-.55)<.07,0.,1.)*np.ones_like(f)),1.,.24,0.);p.sfera((0,1.45*mm,0),1.35*mm,(.05,.05,.06),0,.1,1.,8,16,(1,.6,1))
p.V=[x@Mb.T+cb for x in p.V];p.N=[x@Mb.T for x in p.N];p.scrivi(O+'gemello.glb')
# anello della Casa: nel riferimento della prima falange dell'indice (x fianco, y lungo il dito, z palmo)
Mo=fz['os'][DITA.index('f2-1')];q=(fz['P']-Mo[:3,3])@Mo[:3,:3];TA=.0150;s_=(np.abs(q[:,1]-TA)<.0022)&(np.hypot(q[:,0],q[:,2])<.017);x2,z2=q[s_,0],q[s_,2];A2=np.stack([x2,z2,np.ones_like(x2)],1);so=np.linalg.lstsq(A2,-(x2**2+z2**2),rcond=None)[0];cx,cz=-so[0]/2,-so[1]/2;ra=np.hypot(x2-cx,z2-cz);print('dito: centro',round(cx*1e3,2),round(cz*1e3,2),'raggio',(ra.min()*1e3).round(2),(ra.mean()*1e3).round(2),(ra.max()*1e3).round(2))
p=Pezzo();f=np.linspace(0,T2,65);g=np.linspace(0,T2,13)[:,None];ri=ra.mean()+.05*mm;la=(1.35+.95*np.clip(-np.sin(f),0,1)**3)*mm;sp=(.62+.35*np.clip(-np.sin(f),0,1)**3)*mm;rr=ri+sp*(1+np.cos(g))+.10*mm*np.cos(g).clip(0,1)*np.cos(f*22);p.griglia(np.stack([rr*np.cos(f),la*np.sin(g)*np.ones_like(f),rr*np.sin(f)],-1),mix(np.array(ORO)*.45,ORO,(np.cos(g).clip(0,1)*(.6+.4*np.cos(f*22)))),1.,.25,0.)
ce=np.array([0,0,-(ri+1.7*mm)]);q=np.linspace(0,1,10)[:,None];f2=np.linspace(0,T2,41)[None]
rr=np.where(q<.5,1,1-.12*(q-.5)*2)*np.ones_like(f2);p.griglia(np.stack([rr*4.6*mm*np.cos(f2),rr*5.5*mm*np.sin(f2),ce[2]+1.1*mm-(q*2.6*mm)*np.ones_like(f2)],-1),ORO,1.,.24,0.);t=np.linspace(0,np.pi/2,10)[:,None];p.griglia(np.stack([4.05*mm*np.sin(t)*np.cos(f2),4.95*mm*np.sin(t)*np.sin(f2),ce[2]-1.35*mm-1.9*mm*np.cos(t)*np.ones_like(f2)],-1),(.05,.05,.06),0.,.05,1.)
for k in range(8):a_=k*T2/8+.39;p.sfera((4.75*mm*np.cos(a_),5.7*mm*np.sin(a_),ce[2]-1.4*mm),.62*mm,ORO,1.,.22,0,6,9)
for q in range(len(p.V)):          # normali verso l'esterno dove la griglia gira al contrario
    I_=p.I[q]-(p.I[q].min());V_=p.V[q];nf=np.cross(V_[I_[:,1]]-V_[I_[:,0]],V_[I_[:,2]]-V_[I_[:,0]]);ce_=np.array([0,0,0]) if q==0 else ce+np.array([0,0,1.2*mm]) if q<3 else V_.mean(0)
    if q==0:rad=V_*np.array([1,0,1]);rad/=np.linalg.norm(rad,axis=1,keepdims=True);ce_=rad*(ri+sp.mean())
    if ((p.N[q]*(V_-ce_)).sum(1)>0).mean()<.5:p.N[q]=-p.N[q]
    if (nf*p.N[q][I_[:,0]]).sum()<0:p.I[q]=p.I[q][:,[0,2,1]]
p.V=[x+np.array([cx,TA,cz]) for x in p.V];p.scrivi(O+'anello.glb');print('fatto',{a_:len(I_) for a_,_,_,_,_,_,I_,_,_ in parti})
