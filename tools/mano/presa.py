from posa import *
from scipy.optimize import minimize
import pickle
RB=.0070
N0=np.zeros_like(P0)
for a,b_,c_ in((0,1,2),(0,2,3)):
    n=np.cross(P0[Q[:,b_]]-P0[Q[:,a]],P0[Q[:,c_]]-P0[Q[:,a]])
    for k in(a,b_,c_):np.add.at(N0,Q[:,k],n)
N0/=np.maximum(np.linalg.norm(N0,axis=1,keepdims=True),1e-12)
class Asta:
    def __init__(s,B,A):s.B=np.array(B,float);s.d=np.array(A,float)-s.B;s.d/=np.linalg.norm(s.d)
    def dist(s,X):Y=X-s.B;return np.linalg.norm(Y-np.outer(Y@s.d,s.d),axis=1)
    def lungo(s,X):return (X-s.B)@s.d
def dito(k,soglia=.6):return np.where(W[:,[OS.index('f%d-%d'%(k,i)) for i in(1,2,3)]].sum(1)>soglia)[0]
def polpa(k,s=.55):
    f,b,dd=assi('f%d-3'%k);v=np.where(W[:,OS.index('f%d-3'%k)]>.75)[0];return v[(N0[v]@b)>s]
PALMO=np.where((W[:,[OS.index(n) for n in('polso','mc2','mc3','mc4','mc5')]].sum(1)>.6)&(N0[:,2]>.2))[0]
def dentro(D):return (np.minimum(D-RB+.0005,0)**2).sum()*5e6
def tocca(D):return (np.sort(D-RB)[:4].mean()+.0002)**2*3e7
def nm(f,x0,n=1600):
    r=minimize(f,x0,method='Nelder-Mead',options=dict(maxiter=n,maxfev=n*2,xatol=.02,fatol=1e-4,adaptive=True));return r.x,r.fun
def calcola():
    base={'mc4':(4,),'mc5':(9,)}
    # 1: bacchetta, indice che la aggancia da sopra, pollice disteso sul fianco
    v2,v1,p1=dito(2),dito(1),polpa(1)
    f_,b_,_=assi('f2-2');vol=np.where((W[:,OS.index('f2-2')]+W[:,OS.index('f2-3')]>.7)&((N0@b_)>.45))[0]
    x0=np.array([-.1,4.5,3.3, 2.9,9.9,3.6, 44,0,48, 16,12,-10,14,8],float);sc=np.array([.35,.5,.3,.4,.4,.4, 9,2.5,10, 10,10,10,9,8],float)
    def scomp(x):
        A={**base,'f2-1':(x[6],x[7]),'f2-2':(x[8],),'f2-3':(x[8]*.58,),'f1-1':(x[9],x[10],x[11]),'f1-2':(x[12],),'f1-3':(x[13],)};return Asta(x[:3]/100,x[3:6]/100),A
    def f(q):
        x=x0+q*sc;S,A=scomp(x);G=pose(A);X=lambda v:pelle(P0[v],W[v],G);e=dentro(S.dist(X(v2)))+dentro(S.dist(X(v1)))+dentro(S.dist(P0[PALMO]))
        X1=X(p1);e+=tocca(S.dist(X(vol)))+tocca(S.dist(X1))+tocca(S.dist(P0[PALMO]))*.3+(S.lungo(X1).mean()-.064)**2*4e4
        b=X1.mean(0)-S.B;b-=S.d*(b@S.d);b/=np.linalg.norm(b);e+=max(.80-b@np.array([.86,-.2,.46]),0)**2*60      # il pollice sta dal lato di chi guarda
        # l'indice fa da gancio: la nocca sta oltre il legno, la punta torna indietro sopra
        ni=(G['f2-2']@np.append(TESTA['f2-2'],1))[:3];pu=(G['f2-3']@np.append(CODA['f2-3'],1))[:3];un=np.cross(np.array([1.,0,0]),S.d);un/=np.linalg.norm(un)
        for p,g in((pu,1),):
            r=p-S.B;r-=S.d*(r@S.d);e+=max(.009-r[2]*g,0)**2*4e5
        return e+(q**2).sum()*.5
    best=None
    for seme in range(4):
        q0=np.random.default_rng(seme).normal(0,.3,len(x0))*(seme>0);q,e=nm(f,q0,3500);q,e=nm(f,q,3000)
        if best is None or e<best[1]:best=(q,e)
        print('giro',seme,round(e,2))
    x=x0+best[0]*sc;S,A=scomp(x);print('bacchetta',x[:6].round(2),'indice',x[6:9].round(1),'pollice',x[9:].round(1))
    for k,x0_,quota in((3,(56,0,64,34),.040),(4,(66,-3,74,38),.014)):
        v,p=dito(k),polpa(k)
        def g(x):
            G=pose({**A,f'f{k}-1':(x[0],x[1]),f'f{k}-2':(x[2],),f'f{k}-3':(x[3],)});X=lambda v:pelle(P0[v],W[v],G);Xp=X(p);return dentro(S.dist(X(v)))+tocca(S.dist(Xp))+(S.lungo(Xp).mean()-quota)**2*2e4+(((x-np.array(x0_))/np.array([14,4,14,12]))**2).sum()
        x,e=nm(g,np.array(x0_,float));A.update({f'f{k}-1':(x[0],x[1]),f'f{k}-2':(x[2],),f'f{k}-3':(x[3],)});print('dito',k,x.round(1),round(e,2))
    A.update({'f5-1':(58,-7),'f5-2':(60,),'f5-3':(30,)});return S,A
if __name__=='__main__':
    S,A=calcola();pickle.dump((S.B,S.d,A),open('presa.pkl','wb'));from vedi import *
    G=pose(A);P=pelle(P0,W,G);c=np.array([.005,.075,.02]);Vc,Fc=cilindro(S.B-S.d*.05,S.B+S.d*.30,RB,.003)
    for k in range(1,6):print('dito',k,'distanza %.1f mm'%((S.dist(P[dito(k)]).min()-RB)*1000))
    print('palmo %.1f mm'%((S.dist(P[PALMO]).min()-RB)*1000))
    for k,(e,u) in enumerate([((.30,.02,.16),(0,1,0)),((-.05,.05,.36),(0,1,0)),((.12,-.16,-.26),(0,1,0)),((.24,.30,.10),(0,1,0))]):
        pulisci();oggetto('m',P,Q,(.80,.56,.44),sub=2,ru=.45,sss=.12);oggetto('b',Vc,Fc,(.25,.12,.05),ru=.4);scatta(f'/tmp/f/p{k}.jpg',c+np.array(e),c,30,640,640,12,su=u,luce=(e[0]-.1,.5,e[2]+.1))
