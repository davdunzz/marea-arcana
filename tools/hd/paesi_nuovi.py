"""Quattro paesi che prima non c'erano, e le strade per arrivarci. Si aggiungono a quelli di paesi.py (assets/dati/paesi.json).
   python3 tools/hd/paesi_nuovi.py rilievo.json uscita.json [anteprima.jpg]
Retequieta: pescatori, case bianche sulla baia.  Ventolana: mulini a vento sul colle.  Cenerbosco: boscaioli e carbonai.  Ultimalba: il paese che vede il sole per primo, con la meridiana di pietre."""
import sys,json,math,heapq,os,collections
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import paesi as P
from paesi import Paese,alt,pend,angoli,_giro,liscia,dist_poli,D,CASE,PORTA,QUI,cammina
def strada(da,ostili=(),q=8.):
    """la via piu' comoda da un paese alla strada piu' vicina: niente acqua, poche salite"""
    n=int(2*P.META/q); K=lambda x,z:(int((x+P.META)/q),int((z+P.META)/q)); X=lambda i:(i+.5)*q-P.META
    vecchie=set()
    for l in D['strade']:
        for x,z,*_ in cammina([tuple(p) for p in l],4.): vecchie.add(K(x,z))
    s=K(*da); d={s:0.}; pr={}; h=[(0.,s)]; fine=None; visti=set()
    while h:
        c,u=heapq.heappop(h)
        if u in visti: continue
        visti.add(u)
        if u in vecchie: fine=u; break
        yu=alt(X(u[0]),X(u[1]))
        for a in(-1,0,1):
            for b in(-1,0,1):
                if not(a or b): continue
                v=(u[0]+a,u[1]+b)
                if not(2<v[0]<n-2 and 2<v[1]<n-2) or v in visti: continue
                x,z=X(v[0]),X(v[1]); y=alt(x,z)
                if y<2.0: continue
                L=q*math.hypot(a,b); g=abs(y-yu)/L; w=pend(x,z,4.)
                if w>.55: continue
                e=c+L*(1+(g*7)**2+(w*3.2)**2+(3. if y<3. else 0)+sum(4. for o in ostili if math.hypot(x-o[0],z-o[1])<o[2]))
                if e<d.get(v,1e18): d[v]=e; pr[v]=u; heapq.heappush(h,(e,v))
    l=[fine]
    while l[-1] in pr: l.append(pr[l[-1]])
    l=[(X(i),X(j)) for i,j in l][::-1]; l=[da]+l[2::3]+[l[-1]]
    m=min(((math.hypot(p[0]-l[-1][0],p[1]-l[-1][1]),tuple(p)) for v in D['strade'] for p in [(x,z) for x,z,*_ in cammina([tuple(k) for k in v],2.)]))[1]
    return [(round(x,1),round(z,1)) for x,z in liscia(l[:-1]+[m],2)]
def cerchio(c,r): return lambda x,z:math.hypot(x-c[0],z-c[1])<r
def retequieta(ril):
    c=(515,908); p=Paese('retequieta',ril,c=c,raggio=106,giro_r=8.5,area=lambda x,z:math.hypot(x-515,z-900)<106,roba=['nassa','rete_mucchio','cesta','barile','cassa2','secchio','panca','barile2','nassa'],vietati=[(515,908,15)],strade=[
      [[(516,898),(520,872),(518,836),(511,796)],6.8,'lastre'],
      [[(424,950),(448,935),(480,936),(512,946),(536,964),(556,990),(584,1012)],5.6,'lastre'],
      [[(515,917),(514,932),(512,946)],6.,'lastre'],
      [[(506,884),(474,880),(440,884),(414,896)],4.8,'terra'],[[(526,884),(556,888),(584,904),(600,930)],4.8,'terra'],
      [[(513,848),(480,842),(446,842)],4.6,'terra'],[[(524,848),(556,852),(588,866)],4.6,'terra'],
      [[(512,812),(484,806),(460,804)],4.4,'terra'],[[(518,812),(548,814),(574,822)],4.4,'terra']])
    tipi=['casa1','casa6','casa3','casa4','casa6','casa1','casa8']
    for l,la,_ in p.vie: [p.fila(l,la,tipi,k,(.7,3.),(.6,2.)) for k in(1,-1)]
    p.piazza=[8.5,'lastre']; p.speciali=[['oggetti/ancora',515,908,30,.55,2.6,400]]
    # la spiaggia: barche in secca, reti ad asciugare, nasse
    r=p.r; n=0
    for i in range(900):
        x,z=r.uniform(415,600),r.uniform(930,1050); y=alt(x,z)
        if not .35<y<1.9 or pend(x,z)>.2: continue
        k=['barchetta','rete','rete','rete_mucchio','nassa','barchetta','nassa','rete_mucchio'][n%8]; w={'barchetta':4.6,'rete':4.4}.get(k,1.8); g=r.uniform(0,360); s=angoli(x,z,math.radians(g),w,w)
        if any(P.tocca(s,o) for o in p.ost) or any(math.hypot(x-q[1],z-q[2])<3 for q in p.cose if q[0] in('barchetta','rete')): continue
        p.cosa(k,x,z,g,1.,0.,220 if k in('barchetta','rete') else 90); p.ost.append(s); n+=1
        if n>=34: break
    return p
def ventolana(ril):
    c=(398,536); p=Paese('ventolana',ril,c=c,raggio=104,giro_r=9.5,area=cerchio(c,104),roba=['sacco_grano','sacchi','fieno','cesta','barile','panca','vaso','secchio','sacco_grano'],vietati=[(398,536,17)],strade=[
      [_giro(398,536,40,18),5.6,'lastre'],
      [[(392,546),(378,572),(366,600),(352,628)],6.,'terra'],[[(388,532),(360,526),(330,522)],5.,'terra'],[[(400,526),(404,498),(400,470),(392,444)],5.,'terra'],[[(408,540),(438,548),(470,556),(492,566)],5.,'terra'],
      [_giro(398,536,74,24,-70,120),5.,'terra'],[_giro(398,536,74,20,150,290),5.,'terra']])
    # i mulini sul filo del colle: prima loro, poi le case
    p.speciali=[]
    # uno e' in piazza, e si vede da ogni strada; gli altri stanno sulle creste attorno, contro il cielo. Tutti con le pale verso il paese
    m=1.25; w=math.radians(331); x,z=round(398+math.cos(w)*19.6,1),round(536+math.sin(w)*19.6,1); p.speciali.append(['edifici/mulino',x,z,299,0.,m,2000]); p.ost.append(angoli(x,z,math.radians(299),11.*m,10.*m,1.))
    for x,z,g in((510,508,284),(508,576,250),(248,496,75),(274,640,130)):
        best=None
        for i in range(200):
            a=i*2.399963; d=22*math.sqrt(i/200); u,v=x+math.cos(a)*d,z+math.sin(a)*d; s=angoli(u,v,math.radians(g),10.5*m,9.5*m)
            if pend(u,v)<.24 and all(math.dist((u,v),q)>9.5 for l,la,_ in p.vie for q in l): best=(round(u,1),round(v,1)); break
        if best: p.speciali.append(['edifici/mulino',*best,g,0.,m,2000]); p.ost.append(angoli(*best,math.radians(g),11.*m,10.*m,1.))
    # la piazza: il pozzo in mezzo e il mercato della farina attorno
    p.piazza=[14.8,'lastre']; p.speciali.append(['oggetti/pozzo',398,536,20,0.,1.,300])
    for b,g in(('banco1',70),('banco2',160),('banco4',242)): w=math.radians(g); p.speciali.append(['oggetti/'+b,round(398+math.cos(w)*13.2,1),round(536+math.sin(w)*13.2,1),(270-g)%360,0.,1.,170])
    tipi=['casa1','casa9','casa2','casa6','casa4','casa1','fienile','casa5']; p.tetto_max={'fienile':4}
    for l,la,_ in p.vie: [p.fila(l,la,tipi,k,(.9,4.),(.8,2.4)) for k in(1,-1)]
    return p
def cenerbosco(ril):
    c=(-508,628); p=Paese('cenerbosco',ril,c=c,raggio=96,giro_r=11.,area=lambda x,z:math.hypot(x+508,z-628)<96 and x<-464,roba=['natura/ceppo','cassa','barile','sacchi','panca','cesta','secchio','natura/ceppo'],vietati=[(-508,628,19)],strade=[
      [[(-510,640),(-518,672),(-530,704),(-545,734)],6.,'terra'],[[(-508,616),(-506,588),(-510,560),(-518,540)],5.4,'terra'],[[(-520,630),(-546,634),(-572,646)],5.,'terra'],[[(-497,630),(-484,640),(-478,668),(-484,700)],5.,'terra'],[[(-514,582),(-540,590),(-560,606)],4.6,'terra'],[[(-524,690),(-506,712),(-492,730)],4.6,'terra']])
    tipi=['casa6','casa9','casa1','casa6','fienile','casa4']; p.tetto_max={'fienile':5}
    for l,la,_ in p.vie: [p.fila(l,la,tipi,k,(1.,5.),(.9,3.)) for k in(1,-1)]
    p.piazza=[7.5,'terra']; p.speciali=[['alberi/quercia2',-508,628,40,-.12,1.35,1500]]
    # cataste di tronchi e fuochi dei carbonai
    r=p.r; n=0
    for i in range(1500):
        a=r.random()*math.tau; q=96*math.sqrt(r.random()); x,z=-508+math.cos(a)*q,628+math.sin(a)*q; g=r.uniform(0,360); s=angoli(x,z,math.radians(g),4.6,3.4)
        if not p.libero(s,margine=.5,strada=.7,ripido=.24,salto=2.): continue
        if n<16:
            for k,(u,v,y) in enumerate(((0,-.95,0),(0,0,0),(0,.95,0),(0,-.48,.82),(0,.48,.82),(0,0,1.6))): p.speciali.append(['natura/tronco',round(x+v*math.sin(math.radians(g)),2),round(z+v*math.cos(math.radians(g)),2),g+r.uniform(-3,3),y-.05,1.,170])
        else: p.speciali.append(['oggetti/falo',round(x,2),round(z,2),g,0.,1.,160])
        p.ost.append(s); n+=1
        if n>=21: break
    return p
def ultimalba(ril):
    c=(1640,-338); p=Paese('ultimalba',ril,c=c,raggio=108,giro_r=16.5,area=cerchio(c,108),roba=['vaso','vaso2','cesta','barile','panca','cassa2','secchio','vaso'],vietati=[(1640,-338,24)],strade=[
      [[(1624,-338),(1598,-340),(1566,-338),(1540,-334)],6.4,'lastre'],[[(1656,-338),(1684,-340),(1712,-342),(1732,-342)],6.4,'lastre'],
      [_giro(1640,-338,52,20),5.4,'lastre'],
      [[(1640,-390),(1642,-416),(1650,-440)],5.,'terra'],[[(1640,-286),(1638,-262),(1634,-240)],5.,'terra'],
      [_giro(1640,-338,84,22,-75,75),5.,'terra'],[_giro(1640,-338,84,18,110,245),5.,'terra']])
    p.grande('chiesa',1610,-372,(0,45,90,-45,180),46)
    tipi=['casa2','casa3','casa4','casa7','casa1','casa8','casa3','casa5']
    for l,la,_ in p.vie: [p.fila(l,la,tipi,k,(.6,2.8),(.6,1.8)) for k in(1,-1)]
    # la meridiana: una colonna al centro, e dodici pietre dove cade l'ombra alle varie ore
    p.piazza=[15.4,'lastre']; p.speciali=[['oggetti/menhir2',1640,-338,15,-.2,1.75,900]]
    for i in range(12): a=i*math.tau/12; p.speciali.append(['oggetti/menhir',round(1640+math.cos(a)*13.2,2),round(-338+math.sin(a)*13.2,2),round(90-math.degrees(a),1),-.35,.62 if i%3 else .85,300])
    return p
if __name__=='__main__':
    ril=json.load(open(sys.argv[1])); O=json.load(open(QUI+'/assets/dati/paesi.json')); O={k:v for k,v in O.items() if k in('portolume','colledoro','borgosalice','brinalba')}; N=[]
    for f,orti,alb,n,arr,da in ((retequieta,5,['frassino2','betulla2','quercia1'],16,[('stenditoio',7,3.6),('pozzo',2,3.2),('carretto',4,3.2),('banco2',2,3.6)],(511,796)),
                         (ventolana,9,['frassino1','quercia3','betulla1'],26,[('stenditoio',4,3.6),('pozzo',2,3.2),('carretto',6,3.2),('balla',12,1.8),('fieno',8,1.8),('banco1',1,3.6)],(352,628)),
                         (cenerbosco,3,['quercia1','quercia2','frassino2','pino1'],44,[('stenditoio',3,3.6),('pozzo',1,3.2),('carretto',5,3.2),('banco3',1,3.6)],(-545,734)),
                         (ultimalba,6,['frassino2','betulla2','quercia2'],34,[('stenditoio',4,3.6),('pozzo',2,3.2),('carretto',4,3.2),('trespolo',2,1.6),('banco4',2,3.6)],(1540,-334))):
        p=f(ril); p.arredo=[(m,[k,0,w]) for m,k,w in arr]; P.rifinisci(p,orti,alb,n); d=p.dati(); d['speciali']=p.speciali; d['piazza']=p.piazza; d['strada']=[[list(q) for q in strada(da)],5.6]; O[p.nome]=d; N.append(p.nome)
        L=sum(math.hypot(d['strada'][0][i+1][0]-d['strada'][0][i][0],d['strada'][0][i+1][1]-d['strada'][0][i][1]) for i in range(len(d['strada'][0])-1))
        print(p.nome,'case',len(p.case),dict(collections.Counter(q[0] for q in p.case)),'cose',len(p.cose),'speciali',len(p.speciali),'alberi',len(p.alberi),'lampioni',len(p.lampioni),'nodi',len(d['nodi']),'archi',len(d['archi']),'strada %d m'%L)
    json.dump(O,open(sys.argv[2],'w'),separators=(',',':')); print('KB',os.path.getsize(sys.argv[2])//1024)
    if len(sys.argv)>3:
        import cv2
        a=cv2.imread(QUI+'/assets/ui/mappa_brumaria.webp'); k=4096/a.shape[0]; F=[]
        for n in N:
            d=O[n]; cx,cz=d['centro']; R=135; S=900; q=S/(2*R); x=int((cx+2048)/k); y=int((cz+2048)/k); r=int(R/k); im=cv2.resize(a[y-r:y+r,x-r:x+r],(S,S),interpolation=cv2.INTER_CUBIC); T=lambda u,v:(int((u-cx+R)*q),int((v-cz+R)*q))
            def box(x,z,w,l,g,col):
                s=np.array([T(*t) for t in angoli(x,z,math.radians(g),w,l)],np.int32); cv2.fillPoly(im,[s],col,cv2.LINE_AA); cv2.polylines(im,[s],True,(20,20,40),1,cv2.LINE_AA)
            for l,la,_ in d['vie']+[[d['strada'][0],d['strada'][1],0]]: cv2.polylines(im,[np.array([T(*t) for t in l],np.int32)],False,(120,170,205),max(1,int(la*q)),cv2.LINE_AA)
            for m,x,z,g in d['case']: w,l=CASE[m]; box(x,z,w,l,g,(60,60,200) if m=='chiesa' else (70,120,215)); u=math.radians(g); px,_=PORTA.get(m,(0,0)); cv2.circle(im,T(x+px*math.cos(u)+l/2*math.sin(u),z-px*math.sin(u)+l/2*math.cos(u)),3,(255,255,255),-1)
            for t in d['cose']: cv2.circle(im,T(t[1],t[2]),2 if t[0] not in('barchetta','rete') else 5,(30,30,30) if t[0]!='recinto' else (40,90,140),-1)
            for t in d['speciali']: cv2.circle(im,T(t[1],t[2]),16 if 'mulino' in t[0] else 5,(200,30,120),2)
            for t in d['alberi']: cv2.circle(im,T(t[1],t[2]),8 if t[0][:4]!='cesp' else 3,(40,110,40),-1)
            for t in d['lampioni']: cv2.circle(im,T(t[0],t[1]),3,(60,240,255),-1)
            for i,j in d['archi']: cv2.line(im,T(*d['nodi'][i][:2]),T(*d['nodi'][j][:2]),(220,90,0),1)
            cv2.putText(im,n,(20,40),0,1.1,(0,0,160),2); F.append(im)
        cv2.imwrite(sys.argv[3],np.vstack([np.hstack(F[:2]),np.hstack(F[2:])]),[1,86])
