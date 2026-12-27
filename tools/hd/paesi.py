"""I paesi grandi: strade nuove, case in fila lungo le strade, mura, orti, alberi, lampioni e il reticolo su cui camminano i passanti.
Legge il rilievo di quello che c'e' gia' (test/rilievo.tscn) e non tocca niente: riempie il vuoto. Scrive assets/dati/paesi.json.
   python3 tools/hd/paesi.py rilievo.json [anteprima.jpg]"""
import json,sys,math,random,os
import numpy as np
QUI=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W=QUI+'/assets/world/brumaria/'; D=json.load(open(W+'mappa.json')); N=D['n']; C=D['cella']; META=(N-1)/2*C
import zstandard
H=np.frombuffer(zstandard.ZstdDecompressor().decompress(open(W+'altezza_z.bin','rb').read(),max_output_size=N*N*4),np.float32).reshape(N,N)
def alt(x,z):
    fx=(x+META)/C; fz=(z+META)/C; i=int(fx); j=int(fz); fx-=i; fz-=j; return float((H[j,i]*(1-fx)+H[j,i+1]*fx)*(1-fz)+(H[j+1,i]*(1-fx)+H[j+1,i+1]*fx)*fz)
def pend(x,z,e=2.5): return math.hypot(alt(x+e,z)-alt(x-e,z),alt(x,z+e)-alt(x,z-e))/(2*e)
# misure (larga, profonda): il fronte con la porta guarda +z
CASE={'casa1':(7.1,9.5),'casa2':(7.3,10.3),'casa3':(5.0,8.7),'casa4':(7.2,8.1),'casa5':(7.3,12.4),'casa6':(5.6,9.4),'casa7':(7.1,10.0),'fienile':(9.7,14.6),'magazzino':(9.1,13.4),'torre':(5.8,5.7),'torrione':(5.8,5.7),'chiesa':(17.0,21.5),'municipio':(13.6,15.4)}
PORTA={'casa1':(0,4),'casa2':(0,4),'casa3':(1,3),'casa4':(0,3),'casa5':(0,5),'casa6':(1,4),'casa7':(0,4)}      # dove si bussa, visto dal centro della casa
def angoli(x,z,a,mx,mz,ex=0.):
    c,s=math.cos(a),math.sin(a); mx=mx/2+ex; mz=mz/2+ex; return [(x+u*c+v*s,z-u*s+v*c) for u,v in((-mx,-mz),(mx,-mz),(mx,mz),(-mx,mz))]
def _assi(p): return [(p[1][0]-p[0][0],p[1][1]-p[0][1]),(p[3][0]-p[0][0],p[3][1]-p[0][1])]
def tocca(p,q):
    """due rettangoli girati si toccano?"""
    for ax,az in _assi(p)+_assi(q):
        l=math.hypot(ax,az) or 1; ax/=l; az/=l; a=[x*ax+z*az for x,z in p]; b=[x*ax+z*az for x,z in q]
        if max(a)<min(b) or max(b)<min(a): return False
    return True
def dist_seg(px,pz,a,b):
    vx,vz=b[0]-a[0],b[1]-a[1]; l=vx*vx+vz*vz; t=0 if l==0 else max(0,min(1,((px-a[0])*vx+(pz-a[1])*vz)/l)); return math.hypot(px-a[0]-t*vx,pz-a[1]-t*vz)
def dist_poli(px,pz,l): return min(dist_seg(px,pz,l[i],l[i+1]) for i in range(len(l)-1))
def dist_rett(q,l):
    """distanza fra un rettangolo e una spezzata"""
    d=1e9
    for i in range(len(l)-1):
        a,b=l[i],l[i+1]; n=max(2,int(math.hypot(b[0]-a[0],b[1]-a[1])/1.5))
        for k in range(n+1):
            t=k/n; p=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); u=_assi(q); r=[]
            for ax,az in u: L=math.hypot(ax,az); w=((p[0]-q[0][0])*ax+(p[1]-q[0][1])*az)/L; r.append(max(0,-w,w-L))
            d=min(d,math.hypot(*r))
    return d
def cammina(l,passo):
    """punti lungo una spezzata, ogni «passo» metri: (x, z, dx, dz, s)"""
    s=0.; o=[]
    for i in range(len(l)-1):
        a,b=l[i],l[i+1]; L=math.hypot(b[0]-a[0],b[1]-a[1])
        if L<1e-6: continue
        dx,dz=(b[0]-a[0])/L,(b[1]-a[1])/L; t=(-s)%passo if o else 0.
        while t<L: o.append((a[0]+dx*t,a[1]+dz*t,dx,dz,s+t)); t+=passo
        s+=L
    return o
def liscia(l,giri=2):
    for _ in range(giri):
        o=[l[0]]
        for i in range(len(l)-1): a,b=l[i],l[i+1]; o+=[(a[0]*.75+b[0]*.25,a[1]*.75+b[1]*.25),(a[0]*.25+b[0]*.75,a[1]*.25+b[1]*.75)]
        l=o+[l[-1]]
    return l
class Paese:
    def __init__(s,nome,ril,**k):
        s.nome=nome; s.__dict__.update(k); s.r=random.Random('paese-'+nome); s.giro_r=k.get('giro_r',9.5); s.case=[]; s.cose=[]; s.lampioni=[]; s.alberi=[]; s.mura=[]; s.pezzi=[]; s.torri=[]; s.ost=[]; s.cerchi=[]; s.tetto_max={}; R=s.raggio+60; cx,cz=s.c
        s.vie=[(liscia([tuple(p) for p in q[0]]) if len(q[0])>2 else [tuple(p) for p in q[0]],q[1],q[2] if len(q)>2 else 'terra') for q in s.strade]
        s.vecchie=[]
        for q in D['strade']:
            l=[tuple(p) for p in q if math.hypot(p[0]-cx,p[1]-cz)<R+60]
            if len(l)>1: s.vecchie.append(l)
        for o in ril['cose']:
            if math.hypot(o['c'][0]-cx,o['c'][1]-cz)>R: continue
            f=o['f'].replace('.glb',''); a=math.radians(o['g']); mx,mz,my=o['m']; albero=f.rstrip('0123456789') in('quercia','frassino','betulla','salice','cespuglio')
            if albero and not s.tieni_albero(o): continue
            if albero: s.cerchi.append((o['p'][0],o['p'][1],2.6 if f[:4]!='cesp' else .8)); continue
            if my<.12 or max(mx,mz)<.05: continue
            s.ost.append(angoli(o['c'][0],o['c'][1],a,mx,mz,.15))
        for o in ril['tesori']: s.cerchi.append((o['p'][0],o['p'][1],3.2))
        for o in ril['bestie']:
            if math.hypot(o['p'][0]+58,o['p'][1]-600)>14: s.cerchi.append((o['p'][0],o['p'][1],6.))
        for o in ril['inter']: s.cerchi.append((o['p'][0],o['p'][1],2.6))
        s.percorsi=[]
        for o in ril['gente']:
            for p in [o['p']]+o['turni']: s.cerchi.append((p[0],p[1],2.0))
            if len(o['giro'])>1: s.percorsi.append([tuple(p[:2]) for p in o['giro']+o['giro'][:1]])
        for p in s.vietati: s.cerchi.append(p)
    def tieni_albero(s,o):
        if math.hypot(o['p'][0]-s.c[0],o['p'][1]-s.c[1])<24: return True
        return s.nome=='portolume' and math.hypot(o['p'][0]+268,o['p'][1]-1215)<42
    def libero(s,q,via=None,margine=.5,strada=.35,ripido=.17,salto=1.7,porta=None):
        """q: rettangolo. Niente ostacoli, strade, dislivelli o acqua"""
        x=sum(p[0] for p in q)/4; z=sum(p[1] for p in q)/4
        if not s.area(x,z): return False
        h=[alt(*p) for p in q]+[alt(x,z)]
        if porta is not None and max(h)-alt(*porta)>.75: return False
        if min(h)<2.2 or max(h)-min(h)>salto or pend(x,z)>ripido: return False
        r=math.hypot(q[0][0]-x,q[0][1]-z)
        g=[(x+(p[0]-x)*(1+margine/r),z+(p[1]-z)*(1+margine/r)) for p in q]
        for o in s.ost:
            if math.hypot(o[0][0]-x,o[0][1]-z)<r+18+math.hypot(o[2][0]-o[0][0],o[2][1]-o[0][1]) and tocca(g,o): return False
        for cx,cz,cr in s.cerchi:
            if math.hypot(cx-x,cz-z)<r+cr:
                u=_assi(q); w=[]
                for ax,az in u: L=math.hypot(ax,az); t=((cx-q[0][0])*ax+(cz-q[0][1])*az)/L; w.append(max(0,-t,t-L))
                if math.hypot(*w)<cr: return False
        for l,la,_ in s.vie:
            if dist_rett(q,l)<la/2+strada-.02: return False
        for l in s.vecchie:
            if dist_rett(q,l)<4.3: return False
        for l in s.percorsi:
            if dist_rett(q,l)<1.5: return False
        for l in s.mura:
            if dist_rett(q,l)<2.4: return False
        return True
    def fila(s,l,la,tipi,lato,gioco=(.5,2.2),arretra=(.5,1.3),da=0.,a=1e9,salta=0.):
        """case una accanto all'altra lungo un lato della strada, con la porta verso chi passa"""
        P=cammina(l,.5); t=da; ult=''; n=0; fine=min(a,P[-1][4])
        while t<fine:
            k=min(range(len(P)),key=lambda i:abs(P[i][4]-t)); messa=False; lista=[q for q in tipi if q!=ult] or tipi
            for m in s.r.sample(lista,len(lista)):
                if sum(c[0]==m for c in s.case)>=s.tetto_max.get(m,999): continue
                w,p=CASE[m]; c=t+w/2
                if c+w/2>fine+.5: continue
                x,z,dx,dz,_=P[min(range(len(P)),key=lambda i:abs(P[i][4]-c))]; nx,nz=-dz*lato,dx*lato; d=la/2+s.r.uniform(*arretra)+p/2
                hx,hz=x+nx*d,z+nz*d; g=math.atan2(-nx,-nz)+math.radians(s.r.uniform(-2.5,2.5)); q=angoli(hx,hz,g,w,p)
                if s.r.random()<salta or not s.libero(q,porta=(hx+math.sin(g)*(p/2+.6),hz+math.cos(g)*(p/2+.6))): continue
                s.case.append([m,round(hx,2),round(hz,2),round(math.degrees(g),1)]); s.ost.append(angoli(hx,hz,g,w,p,.2)); s.davanti(m,hx,hz,g,w,p); ult=m; t+=w+s.r.uniform(*gioco); messa=True; n+=1; break
            if not messa: t+=1.
        return n
    def grande(s,m,x,z,giri,R=30):
        """un edificio importante: il posto libero piu' vicino a quello voluto"""
        w,l=CASE[m]; best=None
        for i in range(900):
            a=i*2.399963; d=R*math.sqrt(i/900)
            for g in giri:
                q=angoli(x+math.cos(a)*d,z+math.sin(a)*d,math.radians(g),w,l)
                if s.libero(q,margine=.6,strada=.6,ripido=.2,salto=2.2): best=(round(x+math.cos(a)*d,2),round(z+math.sin(a)*d,2),g); break
            if best: break
        print(s.nome,m,best); assert best; s.case.append([m,*best]); s.ost.append(angoli(best[0],best[1],math.radians(best[2]),w,l,.6))
    def davanti(s,m,x,z,g,w,p):
        """quello che la gente tiene davanti a casa"""
        c,sn=math.cos(g),math.sin(g); f=lambda u,v:(x+u*c+v*sn,z-u*sn+v*c); r=s.r; px=PORTA.get(m,(0,p/2))[0]
        for lato in(-1,1):
            u=lato*(w/2-.75)
            if abs(u-px)<1.2 or r.random()<.32: continue
            k=r.choice(s.roba); a=f(u,p/2+r.uniform(.32,.5)); s.cosa(k,*a,math.degrees(g)+r.uniform(-14,14) if k in('panca',) else r.uniform(0,360))
            if k=='panca': continue
            if r.random()<.5: b=f(u-lato*.62,p/2+.42); s.cosa(r.choice(['cesta','sacco','vaso','barile3','secchio','cassa2','vaso2']),*b,r.uniform(0,360))
    def cosa(s,m,x,z,g=0.,sc=1.,dy=0.,vis=0): s.cose.append([m,round(x,2),round(z,2),round(g%360,1)]+([round(sc,2),round(dy,2),vis] if sc!=1. or dy or vis else []))
    def lumi(s,l,la,passo=21.):
        for i,(x,z,dx,dz,t) in enumerate(cammina(l,passo)):
            lato=1 if i%2 else -1; d=la/2-.35; px,pz=x-dz*lato*d,z+dx*lato*d
            if not s.area(px,pz) or any(math.hypot(px-q[0],pz-q[1])<11 for q in s.lampioni) or any(tocca(angoli(px,pz,0,.6,.6),o) for o in s.ost) or any(math.hypot(px-c[0],pz-c[1])<c[2] for c in s.cerchi) or min(dist_poli(px,pz,q[0])-q[1]/2 for q in s.vie)<-.6: continue
            s.lampioni.append([round(px,2),round(pz,2),round(math.degrees(math.atan2(dx*lato,dz*lato)),1)]); s.ost.append(angoli(px,pz,0,.7,.7))
    def muro(s,l,porte):
        """mura da 8 m, torri agli angoli, varchi dove passano le strade"""
        s.mura.append(l)
        for i in range(len(l)-1):
            a,b=l[i],l[i+1]; L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,math.ceil(L/8-.02)); dx,dz=(b[0]-a[0])/L,(b[1]-a[1])/L
            for k in range(n):
                t=(k+.5)*L/n; x,z=a[0]+dx*t,a[1]+dz*t
                if any(math.hypot(x-p[0],z-p[1])<p[2] for p in porte): continue
                s.pezzi.append([round(x,2),round(z,2),round(math.degrees(math.atan2(-dz,dx)),1),round(L/n/8,3)])
        for i in range(len(l)):
            if any(math.hypot(l[i][0]-p[0],l[i][1]-p[1])<p[2] for p in porte): continue
            s.torri.append([round(l[i][0],2),round(l[i][1],2),s.r.uniform(0,360)])
    def orto(s,x,z,g,mx,mz):
        """un recinto con file di ortaggi"""
        a=math.radians(g); q=angoli(x,z,a,mx,mz,.4)
        if not s.libero(q,margine=.4,strada=.9,ripido=.2): return False
        c,sn=math.cos(a),math.sin(a); f=lambda u,v:(x+u*c+v*sn,z-u*sn+v*c); r=s.r; tipo=r.choice(['cavolo','zucca','cavolo','mais'])
        for lato in((-1,0),(1,0),(0,-1),(0,1)):
            L=mz if lato[0] else mx; n=max(1,round(L/2.2))
            for k in range(n):
                t=(k+.5)*L/n-L/2; u,v=(lato[0]*mx/2,t) if lato[0] else (t,lato[1]*mz/2)
                if lato==(0,1) and k==n//2: continue      # il passaggio
                s.cosa('recinto',*f(u,v),g+(90 if lato[0] else 0),1.,0.,110)
        for i in range(int((mx-1.2)/1.1)+1):
            for k in range(int((mz-1.2)/(.8 if tipo!='zucca' else 1.2))+1): s.cosa(tipo,*f(-mx/2+.8+i*1.1,-mz/2+.8+k*(.8 if tipo!='zucca' else 1.2)),r.uniform(0,360),r.uniform(.8,1.15),0.,60)
        s.ost.append(q); return True
    def pascolo(s,x,z,g,mx,mz):
        """il recinto delle mucche, col passaggio da un lato"""
        a=math.radians(g); c,sn=math.cos(a),math.sin(a)
        for lato in((-1,0),(1,0),(0,-1),(0,1)):
            L=mz if lato[0] else mx; n=round(L/2.25)
            for k in range(n):
                t=(k+.5)*L/n-L/2; u,v=(lato[0]*mx/2,t) if lato[0] else (t,lato[1]*mz/2)
                if lato!=(0,1) or k not in(n//2,n//2-1): s.cosa('recinto',x+u*c+v*sn,z-u*sn+v*c,g+(90 if lato[0] else 0),1.,0.,130)
        s.ost.append(angoli(x,z,a,mx,mz,.6))
    def verde(s,n,alb,d0=5.,siepi=.35):
        k=0
        for _ in range(n*40):
            if k>=n: break
            a=s.r.random()*math.tau; r=s.raggio*math.sqrt(s.r.random()); x,z=s.c[0]+math.cos(a)*r,s.c[1]+math.sin(a)*r; sie=s.r.random()<siepi; m=1.6 if sie else 3.4
            if not s.libero(angoli(x,z,0,m,m),margine=.3,strada=1.0 if not sie else .4,ripido=.35,salto=3) or any(math.hypot(x-q[1],z-q[2])<(d0 if not sie else 2.6) for q in s.alberi): continue
            s.alberi.append([('cespuglio%d'%s.r.randint(1,3)) if sie else s.r.choice(alb),round(x,2),round(z,2),round(s.r.uniform(0,360),1),round(s.r.uniform(.8,1.2) if sie else s.r.uniform(.5,.78),2)]); k+=1
    def rete(s):
        """dove camminano i passanti: nodi ogni 7 m lungo le strade, uniti dove le strade si toccano"""
        P=[]; A=set(); da=[]
        for l,la in [(q[0],q[1]) for q in s.vie]+[(q,6.) for q in s.vecchie]+[([(s.c[0]+s.giro_r*math.cos(i*math.tau/12),s.c[1]+s.giro_r*math.sin(i*math.tau/12)) for i in range(13)],4.)]*(s.giro_r>0):
            L=[p for p in cammina(l,7.) if s.area(p[0],p[1]) or math.hypot(p[0]-s.c[0],p[1]-s.c[1])<s.raggio]; u=len(P); prima=None
            for p in L:
                if any(tocca(angoli(p[0],p[1],0,.9,.9),o) for o in s.ost): prima=None; continue
                P.append((round(p[0],2),round(p[1],2),round(la/2-.9,2))); da.append(id(l))
                if prima is not None and math.hypot(P[-1][0]-P[prima][0],P[-1][1]-P[prima][1])<9.5: A.add((prima,len(P)-1))
                prima=len(P)-1
        for i in range(len(P)):
            v=sorted((math.hypot(P[i][0]-P[j][0],P[i][1]-P[j][1]),j) for j in range(len(P)) if da[j]!=da[i])
            for d,j in v[:2]:
                if d<(6.5 if math.hypot(P[i][0]-s.c[0],P[i][1]-s.c[1])>30 else 11.) and not any(tocca([(P[i][0]-.5,P[i][1]-.5),(P[i][0]+.5,P[i][1]-.5),(P[j][0]+.5,P[j][1]+.5),(P[j][0]-.5,P[j][1]+.5)],o) for o in s.ost): A.add((min(i,j),max(i,j)))
        return P,sorted(A)
    def dati(s):
        P,A=s.rete(); return {'centro':list(s.c),'raggio':s.raggio,'case':s.case,'cose':s.cose,'alberi':s.alberi,'lampioni':s.lampioni,'mura':getattr(s,'pezzi',[]),'torri':getattr(s,'torri',[]),'vie':[[[[round(p[0],1),round(p[1],1)] for p in l],la,t] for l,la,t in s.vie],'nodi':P,'archi':A}
CASE.update({'casa8':(5.0,9.6),'casa9':(7.2,13.2)}); PORTA.update({'casa8':(1,4),'casa9':(0,6)})
def _giro(cx,cz,r,n=16,da=0.,a=360.,schiaccia=1.): return [(cx+r*math.cos(math.radians(da+(a-da)*i/n)),cz+r*schiaccia*math.sin(math.radians(da+(a-da)*i/n))) for i in range(n+1)]
def dentro(poli):
    def f(x,z):
        d=False; n=len(poli)
        for i in range(n):
            (x1,z1),(x2,z2)=poli[i],poli[(i+1)%n]
            if (z1>z)!=(z2>z) and x<(x2-x1)*(z-z1)/(z2-z1)+x1: d=not d
        return d
    return f
ROBA=['barile','cassa','sacchi','cesta','vaso','vaso2','barile2','panca','secchio','cassa3','fieno']
def portolume(ril):
    c=(-250,1090); citta=[(-346,1128),(-344,1060),(-333,1012),(-304,990),(-257,1003),(-243,1003),(-205,986),(-168,992),(-149,1028),(-146,1078),(-150,1122),(-168,1168),(-222,1182),(-300,1182),(-330,1166)]; borgo=[(-345,985),(-300,880),(-140,860),(-105,985),(-145,1020),(-205,980),(-250,998),(-304,984)]
    a,b=dentro(citta),dentro(borgo)
    p=Paese('portolume',ril,c=c,raggio=118,area=lambda x,z:a(x,z) or b(x,z),roba=ROBA,vietati=[(-249,1002,7.5),(-186,993,8),(-250,1090,24)],strade=[
      [[(-250,1072),(-250,1004)],8.,'lastre'],                                   # la via grande, fino alla porta nord
      [[(-256,1046.3),(-268,1046.3),(-290,1047),(-317,1046)],4.6,'lastre'],      # vicolo del forno
      [[(-303,1003),(-314,1022),(-318,1046),(-319,1085),(-316,1120),(-308,1148),(-296,1161),(-268,1162)],5.6,'lastre'],       # via delle mura, a ovest
      [[(-319,1088),(-303,1089)],4.2,'terra'],
      [[(-244,1046.3),(-232,1046.3),(-213,1047),(-190,1046),(-172,1046)],4.6,'lastre'],
      [[(-184,1008),(-172,1022),(-170,1046),(-169,1080),(-172,1108),(-184,1130),(-196,1147)],5.6,'lastre'],     # via dei cordai, a est
      [[(-226,1098),(-205,1096),(-188,1095),(-169,1094)],4.6,'lastre'],
      [[(-250,1000),(-254,972),(-263,940),(-282,912)],5.4,'terra'],              # fuori porta
      [[(-256,966),(-228,960),(-196,956),(-176,957)],4.8,'terra'],
      [[(-264,938),(-230,926),(-192,918),(-166,916)],4.8,'terra']])
    p.muro([(-345,1122),(-344,1060),(-333,1012),(-304,990),(-257,1002.5)],[(-249,1002,8.5)]); p.torri+=[[-193.6,987.2,9.],[-178.4,989.8,9.]]; p.muro([(-241.5,1002.5),(-205,985),(-168,991),(-149,1027),(-145.5,1078),(-149,1120)],[(-249,1002,8.5),(-186,988.5,7.4)])
    p.grande('chiesa',-296,1108,(90,0,-90,180),45); p.grande('municipio',-196,1078,(-90,180,0,90),45)
    tipi=['casa1','casa2','casa3','casa4','casa5','casa7','casa8','casa8','casa3']
    for l,la,_ in p.vie[:7]: [p.fila(l,la,tipi,k) for k in(1,-1)]
    for l in p.vecchie:
        for k in(1,-1): p.fila(l,8.8,tipi,k)
    fuori=['casa1','casa6','casa9','casa6','casa4','fienile','casa9']
    for l,la,_ in p.vie[7:]: [p.fila(l,la,fuori,k,(1.5,7.),(1.5,4.)) for k in(1,-1)]
    return p
def colledoro(ril):
    c=(-110,560); campi=[angoli(q[0],q[1],-math.radians(q[4]),q[2]+5,q[3]+5) for q in D['campi']]; tondo=lambda x,z:math.hypot(x+110,z-560)<104 or (-215<x<10 and 385<z<500)
    p=Paese('colledoro',ril,c=c,raggio=112,area=lambda x,z:tondo(x,z) and not any(tocca(angoli(x,z,0,1,1),q) for q in campi),roba=['fieno','sacchi','cesta','zucca','barile','panca','vaso','sacco_grano','cavolo'],vietati=[(-110,560,20),(-62,392,20)],strade=[
      [[(-114,497),(-146,503),(-170,524),(-180,556),(-174,590),(-150,614),(-114,625)],5.6,'terra'],
      [[(-106,625),(-76,618),(-52,600)],5.2,'terra'],
      [[(-106,497),(-78,500),(-56,514),(-44,533)],5.6,'terra'],
      [[(-124,560),(-150,559),(-178,558)],4.8,'terra'],
      [[(-108,452),(-140,448),(-166,436),(-188,420)],5.,'terra'],
      [[(-108,446),(-74,446),(-40,436),(-12,420)],5.,'terra'],
      [[(-180,556),(-198,552)],4.4,'terra']])
    tipi=['casa1','casa6','casa9','casa2','casa6','casa4','casa1','casa9','fienile']
    p.grande('chiesa',-72,474,(-90,90,0),30)
    p.pascolo(-62,392,12,30,24)
    for l,la,_ in p.vie: [p.fila(l,la,tipi,k,(.8,4.5),(.8,2.6)) for k in(1,-1)]
    for l in p.vecchie:
        for k in(1,-1): p.fila(l,8.8,tipi,k,(1.,6.),(.8,2.4))
    return p
def borgosalice(ril):
    c=(-420,-850); p=Paese('borgosalice',ril,c=c,raggio=100,area=lambda x,z:math.hypot(x+420,z+850)<101,roba=['vaso','vaso2','barile','cesta','libro','calderone','panca','candela','cassa2','sacchi'],vietati=[(-420,-850,22)],strade=[
      [_giro(-420,-850,60,22),5.6,'lastre'],
      [[(-452,-851),(-466,-851),(-480,-850),(-506,-846)],4.8,'lastre'],
      [[(-404,-862),(-384,-866),(-362,-866),(-334,-868)],4.8,'lastre'],
      [[(-420,-829),(-420,-812),(-419,-790),(-418,-764)],6.,'lastre'],
      [_giro(-420,-850,86,26,-40,250),5.2,'lastre']])
    p.tetto_max={'torre':9}; p.grande('municipio',-455,-872,(60,90,45,0),40)
    tipi=['casa2','casa3','casa5','casa7','casa4','casa8','casa3','torre']
    for l,la,_ in p.vie: [p.fila(l,la,tipi,k) for k in(1,-1)]
    for l in p.vecchie:
        for k in(1,-1): p.fila(l,8.8,tipi,k)
    return p
def brinalba(ril):
    c=(890,-760); p=Paese('brinalba',ril,giro_r=0,c=c,raggio=66,area=lambda x,z:math.hypot(x-890,z+760)<63,roba=['barile','cassa','sacchi','fieno','panca','secchio'],vietati=[(890,-745,13),(892,-786,6)],strade=[[_giro(890,-760,36,18,-20,300),5.,'terra']])
    tipi=['casa1','casa6','casa4','casa1','casa9','casa3']
    for l,la,_ in p.vie: p.fila(l,la,tipi,-1,(1.,4.),(.8,2.)); p.fila(l,la,tipi,1,(1.,4.),(.8,2.))
    return p
def rifinisci(p,orti,alb,n,vecchie_la=8.):
    for l,la,_ in p.vie: p.lumi(l,la)
    for l in p.vecchie: p.lumi(l,vecchie_la,24.)
    k=0
    for _ in range(orti*60):
        if k>=orti: break
        a=p.r.random()*math.tau; r=p.raggio*math.sqrt(p.r.random()); k+=p.orto(round(p.c[0]+math.cos(a)*r,1),round(p.c[1]+math.sin(a)*r,1),p.r.uniform(0,90),p.r.uniform(5,9),p.r.uniform(4.5,7))
    for m,q in p.arredo:
        w=q[2]
        for _ in range(q[0]*50):
            a=p.r.random()*math.tau; r=p.raggio*math.sqrt(p.r.random()); x,z=p.c[0]+math.cos(a)*r,p.c[1]+math.sin(a)*r; g=p.r.uniform(0,360); s_=angoli(x,z,math.radians(g),w,w)
            if p.libero(s_,margine=.3,strada=.5,ripido=.2): p.cosa(m,x,z,g); p.ost.append(s_); q[1]+=1
            if q[1]>=q[0]: break
    p.verde(n,alb); return p
if __name__=='__main__':
    ril=json.load(open(sys.argv[1])); O={}; V=[]
    for f,orti,alb,n,arr in ((portolume,9,['quercia1','quercia2','frassino2','betulla2'],60,[('stenditoio',7,3.6),('pozzo',3,3.2),('carretto',7,3.2),('balla',5,1.8),('ceppo_',0,2)]),(colledoro,12,['quercia3','frassino1','betulla1','quercia2'],46,[('stenditoio',5,3.6),('pozzo',2,3.2),('carretto',8,3.2),('balla',16,1.8),('fieno',12,1.8)]),
                         (borgosalice,7,['salice1','betulla1','betulla2','quercia1'],52,[('stenditoio',4,3.6),('pozzo',2,3.2),('carretto',4,3.2),('calderone',5,1.8),('trespolo',4,1.6)]),(brinalba,0,['pino1','pino2','pino3'],16,[('carretto',2,3.2),('pozzo',1,3.2),('balla',3,1.8)])):
        p=f(ril); p.arredo=[(m,[k,0,w]) for m,k,w in arr if k]; rifinisci(p,orti,alb,n); d=p.dati(); O[p.nome]=d; V.append(p)
        import collections; print(p.nome,'case',len(p.case),dict(collections.Counter(c[0] for c in p.case)),'cose',len(p.cose),'alberi',len(p.alberi),'lampioni',len(p.lampioni),'mura',len(d['mura']),'torri',len(d['torri']),'nodi',len(d['nodi']),'archi',len(d['archi']))
    json.dump(O,open(QUI+'/assets/dati/paesi.json','w'),separators=(',',':')); print('KB',os.path.getsize(QUI+'/assets/dati/paesi.json')//1024)
    if len(sys.argv)>2:
        sys.path.insert(0,'/home/claude/paesi'); import carta as K; from PIL import Image
        def disegna(d):
            def f(dr,T,box,k):
                for l,la,_ in d['vie']: dr.line([T(*p) for p in l],fill=(235,205,150),width=max(1,int(la*k)))
                for m in d['mura']: box(m[0],m[1],8*m[3],1.4,m[2],(90,90,100))
                for m in d['torri']: box(m[0],m[1],5.6,5.6,m[2],(60,60,80))
                for m,x,z,g in d['case']: w,l=CASE[m]; box(x,z,w,l,g,(220,60,60) if m in('chiesa','municipio') else (235,150,60),(50,20,10)); a=math.radians(g); px,pp=PORTA.get(m,(0,l/2)); x0,y0=T(x+px*math.cos(a)+(l/2)*math.sin(a),z-px*math.sin(a)+(l/2)*math.cos(a)); dr.ellipse((x0-2,y0-2,x0+2,y0+2),fill=(255,255,255))
                for q in d['cose']: x0,y0=T(q[1],q[2]); dr.point((x0,y0),fill=(20,20,20)); dr.ellipse((x0-1,y0-1,x0+1,y0+1),fill=(60,60,60))
                for q in d['alberi']: x0,y0=T(q[1],q[2]); r=5 if q[0][:4]!='cesp' else 2; dr.ellipse((x0-r,y0-r,x0+r,y0+r),fill=(20,95,40))
                for q in d['lampioni']: x0,y0=T(q[0],q[1]); dr.ellipse((x0-2,y0-2,x0+2,y0+2),fill=(255,240,60))
                for a_,b_ in d['archi']: dr.line([T(*d['nodi'][a_][:2]),T(*d['nodi'][b_][:2])],fill=(0,90,220))
            return f
        F=[K.carta(*O[n]['centro'],R,'/tmp/%s.jpg'%n,S=900,ril=ril,piano=disegna(O[n])) for n,R in(('portolume',150),('colledoro',150),('borgosalice',115),('brinalba',90))]
        I=Image.new('RGB',(1800,1800)); [I.paste(x,((i%2)*900,(i//2)*900)) for i,x in enumerate(F)]; I.save(sys.argv[2],quality=88)
