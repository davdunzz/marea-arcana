from musica90 import *
M=mel
def ostinato(b,cc,v,s=('vc_s','cb_s'),fig=(0,0,0,1,0,0,2,0,0,1,0,3),alto=None,v_alto=.5,acc_=(1,0,0,.6,0,0,.9,0,0,.6,0,.4)):
    """ottavi stretti: la figura sale e scende sulle note dell'accordo"""
    p=0
    for c,d in cc:
        r,q=acc(c);f=fondo(c,36)
        for k in range(d):
            u=int(p+k)%12;g=v*(.72+.28*acc_[u]);x=(0,7,12,q[1])[fig[u]] if fig[u]!=3 else q[1]+12
            suona(s[0],b*BAR+(p+k)*U,U*.9,f+x,g)
            if len(s)>1 and u%3==0:suona(s[1],b*BAR+(p+k)*U,U*.9,fondo(c,28),g)
            if alto:
                n=note(c,alto,alto+16);h=n[(0,2,1,3,2,1,0,2,1,3,2,1)[u]%len(n)];suona('va_s' if alto<62 else 'vl_s',b*BAR+(p+k)*U,U*.9,h,v_alto*(.75+.25*acc_[u]))
        p+=d
def galoppo(b0,b1,v=.8,pieno=False):
    """i tamburi dell'avventura"""
    for b in range(b0,b1):
        t=b*BAR
        for u,k,g in((0,'cassa',1),(0,'taiko',.95),(3,'taiko_p',.7),(5,'taiko_p',.55),(6,'taiko',.85),(8,'taiko_p',.5),(9,'taiko_p',.75),(10,'tom',.5),(11,'tom',.6)):tamburo(k,t+u*U,v*g,pan=(-.25 if u%2 else .2))
        if pieno:
            for u in range(12):tamburo('rullante_p' if u%3 else 'rullante',t+u*U,v*(.42 if u%3 else .62),pan=.12)
def battaglia(b0,b1,v=.85):
    for b in range(b0,b1):
        t=b*BAR
        for u,k,g in((0,'cassa',1.05),(0,'taiko',1),(0,'basso_fff',.7),(2,'taiko_p',.6),(3,'taiko',.8),(5,'tom',.7),(6,'cassa',.9),(6,'taiko',.95),(8,'taiko_p',.65),(9,'taiko',.8),(10,'tom',.7),(11,'taiko',.75)):tamburo(k,t+u*U,v*g,pan=(-.3 if u%4>1 else .25))
        for u in range(24):tamburo('rullante_p',t+u*U/2,v*(.34+.2*(u%6==0)+.012*u),pan=.1)
def timpani(t,m,v):
    """il timpano piu' vicino alla nota"""
    L=TAM['timp'];b=min(range(len(L)),key=lambda i:abs(TIMP[i]-m)+(0 if 'v5' in L[i] or 'v4' in L[i] else .5));tamb=colpo_(L[b],round(m-TIMP[b],1));metti(tamb,t,10**((-25+22*v)/20),'perc',-.05)
TIMP=[]
for p in TAM['timp']:
    x=leggi(R+p);a=attacco(x);y=x.mean(1)[a+int(.1*SR):a+int(1.1*SR)];S=np.abs(np.fft.rfft(y*np.hanning(len(y)),1<<18));f=np.fft.rfftfreq(1<<18,1/SR);k=(f>60)&(f<200);TIMP.append(float(69+12*np.log2(f[k][np.argmax(S[k])]/440)))
print('timpani',[round(x,1) for x in TIMP])
# ===== A (0-5): il mare, la tempesta, il fondo
tappeto('cb',0,[('Dm',24),('Dm',12),('Dm',12),('Bb',12),('A',12)],26,38,.28,quante=1)
tappeto('vc',0,[('Dm',18),('Dm',18),('Bb',12),('Gm',12),('A',12)],38,52,.22,.34,quante=2)
tappeto('va_t',1.5,[('Dm',12),('Bb',12),('Gm',12),('Dm',6),('A7',12)],55,69,.18,.42,quante=2)
coro(0,[('Dm',18),('Dm',12),('Bb',12),('Gm',12),('A',12)],57,72,.20,quante=3,prog=53)
M('arpa',0,'D3:3 A3:3 D4:3 F4:3 A4:6 r:6 D3:3 A3:3 E4:3 F4:3 | '.replace('| ','')+'Bb2:3 F3:3 D4:3 F4:3 r:12 G2:3 D3:3 Bb3:3 D4:3',.42)
M('corno',.25,'A3:3 D4:9 A4:6 G4:2 F4:1 E4:12',.24,lega=.08)
M('fl_e',2.75,'A5:4 G5:2 F5:3 E5:3 D5:9',.3,lega=.05)
rampa('sale',1.5*BAR,.42,2.6);tamburo('cassa',1.5*BAR,.85);tamburo('basso_fff',1.5*BAR,.8);tuffo(1.5*BAR,.62);tamburo('gong_p',1.5*BAR,.5)
for k,(b,v) in enumerate(((2,.5),(2.25,.42),(2.5,.62),(3,.62),(3.25,.5))):tamburo('cassa',b*BAR,v);tamburo('taiko_p',b*BAR+U,v*.7)
rampa('sale_m',3.5*BAR,.5,2.0);tamburo('basso_fff',3.5*BAR,.9);tuffo(3.5*BAR,.8,70,24,4.2)
tamburo('cassa_p',4*BAR,.45);tamburo('cassa_p',4.5*BAR,.45)
# ===== B (6-7): la bacchetta si accende
tappeto('vl_t',6,[('Dm',6),('Dm',6),('Bb',6),('A',6)],69,84,.12,.62,quante=2);tappeto('va_t',6,[('Dm',12),('Bb',6),('A',6)],57,69,.2,.62,quante=2)
tappeto('vc',6,[('Dm',12),('Bb',6),('A',6)],38,50,.3,.6,quante=1);coro(6,[('Dm',12),('Bb',6),('A',6)],57,74,.22,.5,quante=4)
tamburo('campanelli',6.44*BAR,.55);tamburo('campanelli',6.48*BAR,.42,2)
ostinato(7,[('Dm',6),('A',6)],.42);M('corno',7,'D4:3 F4:3 A4:6',.36,cresc=.3);rampa('sale',8*BAR,.8,3.4);rampa('timp_r',8*BAR,.72,2.4);soffio(7*BAR,8*BAR,.62);rampa('rullo',8*BAR,.5,1.6)
# ===== C (8-16): l'avventura
C1=[('Dm',6),('Bb',3),('C',3),('Dm',3),('F',3),('Gm',3),('A7',3),('Bb',3),('C',3),('Dm',3),('Am',3),('Gm',6),('A',6)]
C2=[('Dm',6),('Bb',3),('C',3),('Dm',3),('Bb',3),('F',3),('Dm',3),('Gm',3),('C',3),('F',3),('Bb',3),('Bb',3),('C',3),('D',6)]
T1='D4:2 A4:1 G4:2 F4:1 Bb4:2 A4:1 G4:2 E4:1 D4:2 F4:1 A4:3 D5:2 C5:1 Bb4:1 A4:1 G4:1 Bb4:2 D5:1 C5:2 E5:1 D5:2 C5:1 A4:3 Bb4:2 C5:1 D5:2 E5:1 C#5:6'
T2='D5:2 A5:1 G5:2 F5:1 Bb5:2 A5:1 G5:2 E5:1 F5:2 A5:1 D6:3 C6:2 Bb5:1 A5:1 G5:1 F5:1 G5:2 Bb5:1 A5:2 G5:1 F5:2 E5:1 D5:2 C5:1 Bb4:2 D5:1 E5:2 G5:1 A5:6'
ostinato(8,C1,.62,alto=57,v_alto=.45);ostinato(12,C2,.70,alto=69,v_alto=.5)
M('corno',8,T1,.78);M('corno',8,T1,.70,-12);M('vc',8,T1,.62,-12);M('va',8,T1,.60)
M('vl',12,T2,.80);M('vl',12,T2,.66,-12);M('tr',12,T2,.62,-12);M('fl',12,T2,.55);M('corno',12,'F4:6 D4:3 E4:3 F4:3 F4:3 A4:3 F4:3 G4:3 E4:3 F4:3 F4:3 F4:3 G4:3 F#4:6',.66)
for b,cc,v in((8,C1,.52),(12,C2,.66)):tappeto('tbn',b,cc,46,62,v,quante=3);tappeto('tuba',b,cc,34,46,v,quante=1);tappeto('cb',b,cc,26,38,v,quante=1)
coro(12,C2,57,76,.52,.66,quante=4)
galoppo(8,12,.74);galoppo(12,16,.84,True)
for b in(8,12):tamburo('piatto',b*BAR,.80);tamburo('tutti',b*BAR,.75)
tamburo('piatto_m',10*BAR,.55);tamburo('piatto_m',14*BAR,.6);tuffo(8*BAR,.72);tuffo(12*BAR,.6)
for b,c in enumerate(C1[:0]):pass
for bb,cc in((8,C1),(12,C2)):
    p=0
    for c,d in cc:timpani(bb*BAR+p*U,fondo(c,41),.62 if p%6==0 else .45);p+=d
rampa('sale_c',12*BAR,.55,1.2);rampa('timp_r',12*BAR,.6,1.3);rampa('sale_m',16*BAR,.62,1.8)
# 16: il volo, largo
tappeto('vl',16,[('D',6),('G',3),('A',3)],69,86,.72,.5,quante=3);tappeto('va',16,[('D',6),('G',3),('A',3)],57,69,.62,.45,quante=2);tappeto('vc',16,[('D',6),('G',3),('A',3)],45,57,.62,.42,quante=2);tappeto('cb',16,[('D',6),('G',3),('A',3)],26,38,.6,.4,quante=1)
M('corno',16,'F#4:2 A4:1 D5:3 B4:2 C#5:1 E5:3',.80);M('corno',16,'D4:6 G4:3 A4:3',.7);tappeto('tbn',16,[('D',6),('G',3),('A',3)],50,64,.66,.4,quante=3);tappeto('tuba',16,[('D',6),('G',3),('A',3)],34,46,.62,.4,quante=1);coro(16,[('D',6),('G',3),('A',3)],62,81,.68,.42,quante=4)
tamburo('piatto',16*BAR,.85);tamburo('cassa',16*BAR,1);tamburo('taiko',16*BAR,.95);tamburo('basso_fff',16*BAR,.8);timpani(16*BAR,50,.8);tuffo(16*BAR,.65);M('arpa',16,'D4:.5 E4:.5 F#4:.5 A4:.5 B4:.5 D5:.5 E5:.5 F#5:.5 A5:.5 B5:.5 D6:1 r:6',.5)
# ===== D (17-19): la notte che brilla, gli amici
DD=[('Bb',6),('F',6),('C',6),('Dm',6),('Bb',6),('C',6)]
tappeto('va',17,DD,55,69,.24,.32,quante=2);tappeto('vc',17,DD,41,55,.24,.34,quante=1);tappeto('vl',17,DD,69,81,.14,.30,quante=2);coro(17,DD,60,76,.18,.3,quante=3,prog=53)
M('fl',17,'D5:2 F5:1 A5:3 G5:2 F5:1 C5:3 E5:2 G5:1 C6:3 A5:2 G5:1 F5:3 D5:2 F5:1 Bb5:3 A5:2 G5:1 E5:3',.5,lega=.04)
p=0
for c,d in DD:
    n=note(c,58,86)
    for k in range(d):suona('arpa',17*BAR+(p+k)*U,U*2,n[(0,2,4,3,5,4)[k]%len(n)],.38)
    suona('arpa',17*BAR+p*U,U*6,fondo(c,36),.45);p+=d
tamburo('campanelli',17*BAR+.05,.5);rampa('sale',20*BAR,.78,2.6);rampa('timp_r',20*BAR,.74,2.0);soffio(19*BAR,20*BAR,.6);rampa('rullo',20*BAR,.5,1.3)
# ===== E (20-25): la battaglia
E1=[('Dm',12),('Bb',6),('C',6),('Dm',12),('F',6),('Gm',6),('Bb',6),('C',6),('Eb',6),('A7',6)]
ostinato(20,E1[:1],.58,fig=(0,0,1,0,0,2,0,0,1,0,3,2),alto=57,v_alto=.35);ostinato(21,E1[1:],.80,fig=(0,0,1,0,0,2,0,0,1,0,3,2),alto=57,v_alto=.62);
p=0
for c,d in E1:
    n=note(c,69,88)
    for k in range(d*2):
        if 20*BAR+(p+k/2)*U>=22*BAR:suona('vl_s',20*BAR+(p+k/2)*U,U*.45,n[(0,1,2,1,3,2)[k%6]%len(n)],.55+.012*(p/6)+(.12 if k%6==0 else 0))
    p+=d
H1='D4:3 F4:2 E4:1 D4:2 A3:1 C4:3 | D4:2 F4:1 A4:3 G4:2 F4:1 E4:2 C4:1 | D4:2 A4:1 D5:3 C5:2 A4:1 F4:3 | A4:2 C5:1 F5:3 D5:2 Bb4:1 G4:3 | D5:2 F5:1 Bb5:3 E5:2 G5:1 C6:3 | Eb5:3 G5:2 Bb5:1 A5:3 C#5:3'.replace('| ','')
H1=H1.split(' ',4)[4] if False else 'D4:2 F4:1 A4:3 G4:2 F4:1 E4:2 C4:1 D4:2 A4:1 D5:3 C5:2 A4:1 F4:3 A4:2 C5:1 F5:3 D5:2 Bb4:1 G4:3 D5:2 F5:1 Bb5:3 E5:2 G5:1 C6:3 Eb5:3 G5:2 Bb5:1 A5:3 C#5:3'
M('corno',21,H1,.86);M('tbn',21,H1,.76,-12);M('vc',21,H1,.7,-12);M('tr',22,'D5:2 A5:1 D6:3 C6:2 A5:1 F5:3 A5:2 C6:1 F5:3 D5:2 Bb5:1 G5:3 D5:2 F5:1 Bb5:3 E5:2 G5:1 C6:3 Eb5:3 G5:2 Bb5:1 A5:3 C#6:3',.74)
p=0
for c,d in E1:
    for u in((0,2) if d==6 else ((0,) if p==0 else (0,2,6,8,11))):
        for x in note(c,48,64)[:3]:suona('tbn_s',20*BAR+(p+u)*U,U,x,.86 if u%6==0 else .7)
        suona('tuba_s',20*BAR+(p+u)*U,U,fondo(c,34),.85);suona('corno_s',20*BAR+(p+u)*U,U,note(c,57,72)[1],.8)
    p+=d
tappeto('cb',20,E1,26,38,.72,quante=1);coro(21,E1[1:],57,76,.6,.9,quante=4);coro(22,E1[3:],69,84,.5,.86,quante=2)
battaglia(20,21,.62);battaglia(21,26,.86);tamburo('piatto',21*BAR,.85);tamburo('tutti',21*BAR,.9);tuffo(21*BAR,.7);rampa('sale_c',21*BAR,.6,1.2);p=0
for c,d in E1:timpani(20*BAR+p*U,fondo(c,41),.78);p+=d
for b in(20,22,24):tamburo('piatto',b*BAR,.85);tuffo(b*BAR,.66)
tamburo('gong',20*BAR,.62);tamburo('tutti',20*BAR,.9);bramito(20*BAR,.55,26,2.0);rampa('sale_c',22*BAR,.6,1.2);rampa('sale_c',24*BAR,.62,1.2);tamburo('incudine',22*BAR,.5);tamburo('incudine',24*BAR,.55)
rampa('sale',26*BAR,.9,3.2);rampa('timp_r',26*BAR,.85,2.4);soffio(25*BAR,26*BAR,.75)
# ===== F (26-27): silenzio, l'occhio
bramito(26*BAR,.95,26,4.2);tamburo('basso_fff',26*BAR,1.05);tamburo('cassa',26*BAR,1);tamburo('gong',26*BAR,.85);tuffo(26*BAR,.95,58,22,4.6)
suona('vl',26.6*BAR,3.2,'A6',.10,lega=.6);suona('vl',26.8*BAR,2.9,'Bb6',.06,lega=.8)
for t in(26.8,27.3):tamburo('cassa_p',t*BAR,.62);tamburo('cassa_p',t*BAR+.24,.46)
rovescio('piatto',28*BAR,.75,2.0);rovescio('gong',28*BAR,.55,2.4);soffio(27.3*BAR,28*BAR,.6);rampa('rullo',28*BAR,.55,1.1)
# ===== G (28-31): si alzano in quattro. Maggiore, tutti
G1=[('D',6),('A',6),('Bm',6),('F#m',6),('G',6),('A',6),('Bb',6),('C',6)]
MG='D5:6 A5:4 B5:2 C#6:6 B5:4 A5:2 G5:6 F#5:4 E5:2 D5:4 F5:2 E5:4 G5:2'
M('vl',28,MG,.92);M('vl',28,MG,.8,12);M('tr',28,MG,.84);M('corno',28,MG,.9,-12);M('fl',28,MG,.7,12)
M('corno',28,'F#4:3 G4:3 A4:6 D5:3 C#5:3 A4:6 B4:3 A4:3 C#5:3 E5:3 D5:6 C5:3 E5:3',.8)
for s,lo,hi,v,q in(('va',57,71,.8,2),('vc',45,57,.8,2),('cb',26,38,.82,1),('tbn',50,66,.84,3),('tuba',34,46,.84,1)):tappeto(s,28,G1,lo,hi,v,quante=q)
ostinato(28,G1,.62,fig=(0,1,2,1,0,1,2,1,0,1,2,3),alto=69,v_alto=.5);coro(28,G1,60,79,.82,.98,quante=5);coro(28,G1,72,86,.6,.8,quante=2)
for b in range(28,32):
    t=b*BAR
    for u,k,g in((0,'cassa',1),(0,'taiko',.95),(3,'taiko_p',.6),(6,'taiko',.9),(6,'cassa',.8),(9,'taiko_p',.7),(10,'tom',.55),(11,'tom',.65)):tamburo(k,t+u*U,.9*g,pan=(-.2 if u%2 else .2))
    tamburo('piatto' if b in(28,30) else 'piatto_m',t,.9 if b==28 else .72)
p=0
for c,d in G1:timpani(28*BAR+p*U,fondo(c,41),.82);timpani(28*BAR+(p+4)*U,fondo(c,41),.5);p+=d
tuffo(28*BAR,.8);tuffo(30*BAR,.55);rampa('sale',32*BAR,.86,3.0);rampa('timp_r',32*BAR,.85,2.2)
# ===== H (32-35): il titolo
for s,ns,v in(('vl',('D5','A5','D6','F#6'),.92),('va',('F#4','A4'),.8),('vc',('D3','A3'),.8),('tr',('D5','A5'),.85),('corno',('D4','F#4','A4'),.9),('tbn',('D3','A3','F#4'),.9),('tuba',('D2',),.9),('cb',('D1','D2'),.85)):
    for n in ns:suona(s,32*BAR,3.4,n,v,v*.35,ril=1.2)
coro(32,[('D',18)],62,82,.95,.4,quante=5)
for k,v in(('piatto',1.),('cassa',1.05),('basso_fff',1.),('taiko',1.),('gong',.7),('tutti',.95)):tamburo(k,32*BAR,v)
timpani(32*BAR,50,.95);tuffo(32*BAR,.95,66,26,4.0)
tappeto('va',33.4,[('D',10),('Bb',6),('D',14)],57,69,.26,.12,quante=2);tappeto('vc',33.4,[('D',10),('Bb',6),('D',14)],45,57,.26,.12,quante=1)
M('corno',33.5,'A3:3 D4:6 A4:6 G4:2 F#4:1 D4:9',.42,lega=.08,cresc=-.16);M('arpa',33.5,'D3:1 A3:1 D4:1 F#4:1 A4:1 D5:1 F#5:1 A5:4 r:1 Bb2:1 F3:1 D4:1 F4:1 Bb4:1 D5:1 D3:1 A3:1 D4:1 F#4:1 A4:1 D5:1 A5:1 D6:6',.40)
tamburo('cassa_p',34.5*BAR,.5);tuffo(34.5*BAR,.45,50,28,3.0)
rendi_coro()
# ===== la sala e il missaggio
def ir(sec,seme):
    r=np.random.default_rng(seme);n=int(sec*1.3*SR);x=r.normal(0,1,(n,2));k=np.arange(n)/SR;o=np.zeros_like(x)
    for lo,hi,rt in((90,250,sec*1.05),(250,1000,sec),(1000,3500,sec*.82),(3500,9000,sec*.48)):o+=sosfilt(butter(2,[lo,hi],'band',fs=SR,output='sos'),x,axis=0)*np.exp(-6.9*k/rt)[:,None]
    o*=np.minimum(k/.03,1)[:,None];d=int(.021*SR);y=np.zeros((n+d,2));y[d:]=o
    for t,g,p in((.011,.5,-.6),(.017,.42,.7),(.023,.38,-.2),(.031,.34,.5),(.041,.28,-.8),(.053,.22,.3),(.067,.18,-.4)):
        i=int(t*SR);y[i]+=np.array([1-p,1+p])*g*np.sqrt((o**2).sum()/2)*.13
    return (y/np.sqrt((y**2).sum()/2)).astype(np.float32)
sala=ir(2.5,4);secco=np.zeros((N,2),np.float32);manda=np.zeros((N,2),np.float32)
HP={'vl':170,'vl_s':190,'vl_t':190,'va':120,'va_s':130,'va_t':130,'vc':60,'vc_s':60,'cb':34,'cb_s':34,'corno':85,'corno_s':85,'tr':150,'tr_d':150,'tr_s':150,'tbn':70,'tbn_s':70,'tuba':38,'tuba_s':38,'arpa':70,'fl':220,'fl_e':220,'coro':160,'perc':28,'effetti':22}
FAM={'archi':('vl','vl_s','vl_t','va','va_s','va_t','vc','vc_s','vc_t','cb','cb_s'),'ottoni':('corno','corno_s','tr','tr_d','tr_s','tbn','tbn_s','tuba','tuba_s'),'altro':('arpa','fl','fl_e','ob'),'coro':('coro',),'perc':('perc',),'effetti':('effetti',)}
VOL=json.load(open(QUI+'volumi.json')) if os.path.exists(QUI+'volumi.json') else {'archi':0,'ottoni':0,'altro':0,'coro':0,'perc':0,'effetti':0}
for k,x in B.items():
    if not np.abs(x).max():continue
    pan,riv,db=POSTO[k];db+=VOL[[f for f in FAM if k in FAM[f]][0]];x=sosfilt(butter(2,HP.get(k,40),'high',fs=SR,output='sos'),x,axis=0)
    if k in('tr','tr_d','tr_s','tbn','tbn_s'):x=sosfilt(butter(1,8200,'low',fs=SR,output='sos'),x,axis=0)
    m=x.mean(1,keepdims=True);x=m+(x-m)*.9;a=np.array([min(1,1-pan),min(1,1+pan)]);x=x*a*10**(db/20);np.save(f'/tmp/w/b_{k}.npy',x.astype(np.float32));secco+=x.astype(np.float32);manda+=(x*riv).astype(np.float32)
bagnato=np.stack([fftconvolve(manda[:,c],sala[:,c])[:N] for c in(0,1)],1);bagnato=sosfilt(butter(2,150,'high',fs=SR,output='sos'),bagnato,axis=0);mix=secco+bagnato*1.15
sf.write(QUI+'grezza.wav',mix.astype(np.float32),SR,subtype='FLOAT');np.save('/tmp/w/mix.npy',mix.astype(np.float32));print('picco',np.abs(mix).max(),'rms per battuta',[round(float(20*np.log10(np.sqrt((mix[int(b*BAR*SR):int((b+1)*BAR*SR)]**2).mean())+1e-9)),1) for b in range(NB)])
for f,L in FAM.items():
    s=sum(np.load(f'/tmp/w/b_{k}.npy') for k in L if os.path.exists(f'/tmp/w/b_{k}.npy') and np.abs(B[k]).max()>0) if any(np.abs(B[k]).max()>0 for k in L) else None
    if s is not None:print(f,[round(float(20*np.log10(np.sqrt((s[int(b*BAR*SR):int((b+1)*BAR*SR)]**2).mean())+1e-9))) for b in range(NB)])
