"""I cartelli agli incroci: per ogni strada che parte, i posti a cui porta e quanti metri mancano, contati lungo la strada.
   python3 tools/hd/cartelli.py        -> assets/dati/cartelli.json"""
import json,math,heapq,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import paesi as P
from paesi import D,QUI,cammina,alt,pend
O=json.load(open(QUI+'/assets/dati/paesi.json')); L=D['luoghi']
NOMI={k:(O[k]['centro'][0],O[k]['centro'][1]) for k in O}
for a,b in(('astralba','cancello'),('selva','caccia'),('fangombra','strega'),('ambra','ambra'),('rovine','rovine'),('cerchio','cerchio'),('madre','madre')): NOMI[a]=tuple(L[b][:2])
vie=[[(p[0],p[1]) for p in s] for s in D['strade']]+[[tuple(p) for p in O[k]['strada'][0]] for k in O if 'strada' in O[k]]
for k in O:      # le strade nuove finiscono al bordo del paese: da li' alla piazza si va dritti
    if 'strada' in O[k]: vie.append([tuple(O[k]['strada'][0][0]),tuple(O[k]['centro'])])
N=[];E={}
def lega(a,b):
    d=math.dist(N[a],N[b]); E.setdefault(a,{})[b]=d; E.setdefault(b,{})[a]=d
DI=[]
for v in vie:
    q=None; primo=len(N)
    for x,z,*_ in cammina([tuple(p) for p in v],6.):
        N.append((x,z))
        if q is not None: lega(q,len(N)-1)
        q=len(N)-1
    DI.append((primo,len(N)))
G={}
for i,(x,z) in enumerate(N): G.setdefault((int(x//12),int(z//12)),[]).append(i)
for i,(x,z) in enumerate(N):
    for a in(-1,0,1):
        for b in(-1,0,1):
            for j in G.get((int(x//12)+a,int(z//12)+b),()):
                if j>i and j not in E.get(i,{}) and math.dist(N[i],N[j])<11: lega(i,j)
# le strade vecchie si fermano qualche metro prima dell'incrocio: ogni capo si attacca alla strada piu' vicina
for n,(p,u) in enumerate(DI):
    for e in(p,u-1):
        for m,(p2,u2) in enumerate(DI):
            if m==n: continue
            j=min(range(p2,u2),key=lambda j:math.dist(N[j],N[e]))
            if math.dist(N[j],N[e])<27: lega(e,j)
def dij(s):
    d={s:0.};pr={};h=[(0.,s)]
    while h:
        c,u=heapq.heappop(h)
        if c>d[u]:continue
        for v,w in E.get(u,{}).items():
            if c+w<d.get(v,1e18): d[v]=c+w;pr[v]=u;heapq.heappush(h,(c+w,v))
    return d,pr
R={}
for k,c in NOMI.items(): s=min(range(len(N)),key=lambda i:math.dist(N[i],c)); R[k]=dij(s)
def rami(i,r0=16.,r1=30.):
    c=N[i];V=[j for j in range(len(N)) if r0<=math.dist(N[j],c)<=r1];S=set(V);visti=set();o=[]
    for j in V:
        if j in visti: continue
        g=[];st=[j];visti.add(j)
        while st:
            u=st.pop();g.append(u)
            for w in E.get(u,{}):
                if w in S and w not in visti: visti.add(w);st.append(w)
        o.append(g)
    # solo i rami che partono davvero da qui
    dent={j for j in range(len(N)) if math.dist(N[j],c)<r0+3}
    return [g for g in o if any(w in dent for u in g for w in E.get(u,{})) and max(math.dist(N[u],c) for u in g)>r1-7]
cand=[]
for i in range(len(N)):
    if any(math.dist(N[i],O[k]['centro'])<O[k]['raggio']+4 for k in O) or alt(*N[i])<1.5: continue
    r=rami(i)
    if len(r)>=3: cand.append((len(r),-sum(math.dist(N[i],N[min(g,key=lambda u:math.dist(N[u],N[i]))]) for g in r),i,r))
cand.sort(key=lambda t:(-t[0],-t[1])); scelti=[]
for n,_,i,r in cand:
    if all(math.dist(N[i],N[j])>70 for j,_ in scelti): scelti.append((i,r))
OST=[(q[1],q[2],7.5) for t in O.values() for q in t['case']]+[(q[1],q[2],2.) for t in O.values() for q in t['cose']]+[(q[1],q[2],2.6) for t in O.values() for q in t['alberi']]
out=[]
for i,r in scelti:
    c=N[i]; A=[]
    for g in r: x=sum(N[u][0] for u in g)/len(g)-c[0];z=sum(N[u][1] for u in g)/len(g)-c[1];A.append(math.atan2(z,x))
    posti=[[] for _ in r]
    for k,(d,pr) in R.items():
        if i not in d: continue
        u=i
        while u in pr and math.dist(N[u],c)<18: u=pr[u]
        if math.dist(N[u],c)<14: continue
        b=min(range(len(r)),key=lambda q:min(math.dist(N[u],N[w]) for w in r[q])); posti[b].append((d[i],k))
    f=[]
    for a,p in zip(A,posti):
        p.sort(); p=[q for q in p if 50<q[0]<2600]; paesi=[q for q in p if q[1] in O or q[1]=='astralba']; s=p[:1]+[q for q in paesi if q not in p[:1]][:2 if len(r)<4 else 1]
        for m,k in s: f.append([round(math.degrees(math.atan2(-math.sin(a),math.cos(a))),1),k,int(round(m/10)*10)])
    if not f: continue
    # il palo sta nello spicchio piu' largo fra due strade
    B=sorted(A); w=max(((B[(j+1)%len(B)]-B[j])%math.tau or math.tau,B[j]) for j in range(len(B))); m=w[1]+w[0]/2; best=None
    for q in range(60):
        a=m+(q%7-3)*.12; d=5.2+q//7*.7; x,z=c[0]+math.cos(a)*d,c[1]+math.sin(a)*d
        if pend(x,z)<.45 and alt(x,z)>1.2 and all(math.hypot(x-u,z-v)>e for u,v,e in OST) and min(math.dist((x,z),n) for n in N if math.dist(n,c)<40)>4.4: best=(x,z); break
    if best: f.sort(key=lambda t:t[2]); out.append({'p':[round(best[0],2),round(best[1],2)],'v':f[:6]})
# e uno a ogni uscita di paese: chi parte sa dove va
for k in O:
    c=O[k]['centro']; r0=O[k]['raggio']+9; dentro=lambda i:math.dist(N[i],c)<r0; usc=[]
    for i in range(len(N)):
        if dentro(i) or not any(dentro(w) for w in E.get(i,{})): continue
        if any(math.dist(N[i],N[j])<45 for j in usc) or any(math.dist(N[i],t['p'])<75 for t in out): continue
        usc.append(i)
    for i in usc:
        f=[]; a0=None
        for q,(d,pr) in R.items():
            if q==k or i not in d or not 50<d[i]<2600: continue
            u=i; giro=False
            while u in pr: u=pr[u]; giro=giro or dentro(u)
            if giro: continue
            u=i
            while u in pr and math.dist(N[u],N[i])<20: u=pr[u]
            f.append([round(math.degrees(math.atan2(-(N[u][1]-N[i][1]),N[u][0]-N[i][0])),1),q,int(round(d[i]/10)*10)])
        if not f: continue
        f.sort(key=lambda t:t[2]); f=f[:1]+[t for t in f[1:] if t[1] in O or t[1]=='astralba'][:3]
        x,z=N[i]; f.append([round(math.degrees(math.atan2(-(c[1]-z),c[0]-x)),1),k,int(round(math.dist(N[i],c)/10)*10)])
        a=math.radians(-f[0][0]); best=None
        for q in range(240):
            l=1 if q%2 else -1; d=3.9+q//16*.6; h=(q//2%8)*2.2; u,v=x+math.cos(a)*h-math.sin(a)*d*l,z+math.sin(a)*h+math.cos(a)*d*l
            if pend(u,v)<.45 and alt(u,v)>1.2 and all(math.hypot(u-e,v-g)>w for e,g,w in OST) and min(math.dist((u,v),n) for n in N if math.dist(n,(x,z))<40)>3.6: best=(u,v); break
        if best: out.append({'p':[round(best[0],2),round(best[1],2)],'v':f})
json.dump(out,open(QUI+'/assets/dati/cartelli.json','w'),separators=(',',':'),ensure_ascii=False)
print(len(out),'cartelli su',len(cand),'punti'); [print([round(v) for v in t['p']],' '.join('%s %dm (%d)'%(k,m,a) for a,k,m in t['v'])) for t in out]
