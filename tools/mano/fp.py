from presa import *;from vedi import *;import sys
Bq,dq,A=pickle.load(open('presa.pkl','rb'));A['f5-1']=(66,-6);A['f5-2']=(66,);A['f5-3']=(32,)
G=pose(A);P=pelle(P0,W,G);S=Asta(Bq,Bq+dq);L0=.066      # la bacchetta: il pomolo sporge dal palmo
def tra(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
def orienta(teta,verso,gira=0.):
    base=np.stack([[0,1.,0],[0,0,-1.],[-1.,0,0]],1);R=rot([0,0,-1.],-teta)@base;w=R@S.d;v=np.array(verso,float);v/=np.linalg.norm(v);return rot(v,gira)@tra(w,v)@R
def avambraccio(R,verso):
    """piega il polso: l'avambraccio arriva da dove vogliamo. Restituisce la rotazione dell'osso nel riferimento della mano"""
    v=np.array(verso,float);v/=np.linalg.norm(v);y=R.T@v;M=tra(np.array([0,1.,0]),y);a=math.degrees(math.acos(np.clip(y[1],-1,1)));return M,a
def braccio(P,M):
    # l'avambraccio gira attorno al polso; il passaggio e' sfumato su quattro centimetri
    q=W[:,OS.index('avambraccio')].copy();X=P@M.T;H=P.copy();u=np.clip((-P0[:,1]+.012)/.045,0,1);u=u*u*(3-2*u);u*=(q>.02)|(P0[:,1]<.02)
    # interpola l'angolo, non le posizioni: cosi' il polso non si strozza
    from scipy.spatial.transform import Rotation as Ro
    rv=Ro.from_matrix(M).as_rotvec();O=np.empty_like(P)
    for k in range(len(P)):O[k]=Ro.from_rotvec(rv*u[k]).apply(P[k])
    return O
if __name__=='__main__':
    N=[]
    for k,(t,v,fa,centro) in enumerate([(20,(-.28,.38,-.88),(-.30,.36,-.88),(.15,-.135,-.36)),(35,(-.30,.40,-.86),(-.32,.38,-.86),(.15,-.135,-.36)),(50,(-.32,.40,-.86),(-.32,.40,-.86),(.15,-.135,-.36)),(35,(-.40,.42,-.81),(-.45,.45,-.78),(.16,-.135,-.36)),(20,(-.34,.50,-.80),(-.30,.55,-.78),(.15,-.14,-.36)),(35,(-.25,.55,-.80),(-.25,.60,-.76),(.14,-.14,-.36))]):
        R=orienta(t,v);M,a=avambraccio(R,fa);c0=np.array([.012,.085,.03]);T=np.array(centro)-R@c0;X=braccio(P,M)@R.T+T;Vc,Fc=cilindro(S.B-S.d*.045,S.B+S.d*.29,.0072,.0028);Vc=Vc@R.T+T
        print(k,'mano verso',(R@np.array([0,1.,0])).round(2),'piega del polso',round(a),'punta',(Vc[-1]).round(2))
        pulisci();oggetto('m',X,Q,(.80,.56,.44),sub=2,ru=.45,sss=.12);oggetto('b',Vc,Fc,(.25,.12,.05),ru=.4);scatta(f'/tmp/f/q{k}.jpg',(0,0,0),(0,0,-1),80,960,540,10,luce=(-.4,1,.5));N.append(f'/tmp/f/q{k}.jpg')
