"""Le sagome degli alberi lontani: otto fotografie per specie, colore e normale vista da chi guarda."""
import sys,os,json,numpy as np,cv2
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H_,os.path.dirname(H_)]
from kit import load;from raster import *;import anteprima as an
R='/home/claude/marea-arcana/assets/';L=512
G={'sagome':['quercia1','quercia2','quercia3','frassino1','frassino2','betulla1','betulla2','pino1','pino2','pino3','salice1','secco1','secco2'],'sagome2':['palma1','palma2']}
FR={'quercia':(1,1,.92),'faggio':(1,1,.95),'betulla':(1.05,1.03,.90),'salice':(1.02,1,.95),'pino1':(1,1,1)}
def una(nome,riga,C,N,info):
    D=[x for x in load(R+f'models/alberi/{nome}.glb') if x[0]==nome+'_0'];P=np.concatenate([x[2] for x in D]);rg=float(np.hypot(P[:,0],P[:,2]).max())*1.01;al=float(P[:,1].max())*1.015;info[nome]=[rg,al]
    parti=[(x[2],x[3],x[4],x[5],*an.texmat(x[1])) for x in D]
    for v in range(8):
        a=v/8*2*np.pi;z=np.array([np.sin(a),0,np.cos(a)]);V=np.stack([np.cross([0,1.,0],z),[0,1.,0],z]);c,A,n,Z,ss=fotografa(parti,V,np.array([0,al/2,0]),(rg,al/2),L,L,3 if len(P)<60000 else 2,.40);ao=occlusione(Z,A,L*ss*.020,.55);c=c*(.34+.66*ao[...,None]);c,A,n,_=riduci(c,A,n,ss)
        A[:2]=0;A[:,:2]=0;A[:,-2:]=0;C[riga*L:(riga+1)*L,v*L:(v+1)*L]=np.dstack([np.clip(c,0,1)[...,::-1]*255,np.clip(A*1.25,0,1)*255]);N[riga*L:(riga+1)*L,v*L:(v+1)*L]=np.clip(n*127.5+127.5,0,255)[...,::-1]
    print(nome,[round(x,1) for x in info[nome]],flush=True)
for g in sys.argv[1:] or list(G):
    n=len(G[g]);C=np.zeros((n*L,8*L,4),np.uint8);N=np.zeros((n*L,8*L,3),np.uint8);info={}
    for i,x in enumerate(G[g]):una(x,i,C,N,info)
    cv2.imwrite(R+f'hd/{g}_d.webp',C,[cv2.IMWRITE_WEBP_QUALITY,86]);cv2.imwrite(R+f'hd/{g}_n.webp',N,[cv2.IMWRITE_WEBP_QUALITY,82]);json.dump(info,open(R+f'models/alberi/{g}.json','w'));print(g,os.path.getsize(R+f'hd/{g}_d.webp')/1e6,os.path.getsize(R+f'hd/{g}_n.webp')/1e6)
