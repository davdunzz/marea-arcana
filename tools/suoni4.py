"""Suoni del Libro Terzo: sirene, il grido di Marea, gabbiani, gorgo, balene lontane."""
src=open(__file__.replace('suoni4.py','suoni3.py')).read();exec(src[:src.index('# scoperta e livello')].replace("__file__.replace('suoni3.py','suoni.py')","__file__.replace('suoni4.py','suoni.py')"))
R=np.random.default_rng(41)
VO={'a':((760,90,1.),(1180,110,.62),(2750,170,.22),(3600,220,.12)),'e':((480,80,1.),(1850,130,.46),(2600,170,.24),(3500,220,.1)),'o':((470,80,1.),(840,90,.5),(2600,170,.10),(3300,220,.05)),'u':((330,70,1.),(720,90,.30),(2400,170,.06),(3200,220,.03)),'m':((270,60,1.),(1000,140,.10),(2200,200,.04),(3000,250,.02))}
def voce(d,nota,voc,vib=5.4,prof=.011,fiato=.05,rit=0,det=0):
    """una voce cantata: impulsi della glottide passati nelle formanti, vocale che cambia nel tempo. nota e voc: [(tempo 0-1, valore)]"""
    n=int(d*SR);t=np.arange(n)/SR;f=np.exp(np.interp(t/d,[a for a,_ in nota],[np.log(b) for _,b in nota]))*2**(det/1200)*(1+prof*np.sin(2*np.pi*vib*t+rit)*np.clip(t/.5,0,1))*(1+.004*lento(d,9,int(abs(det)*7+rit*10)+3)[:n]);ph=np.cumsum(f)/SR;y=np.zeros(n)
    for k in range(1,34):
        fk=f*k;g=np.zeros(n)
        for j in range(4):
            c=np.interp(t/d,[a for a,_ in voc],[VO[v][j][0] for _,v in voc]);w=np.interp(t/d,[a for a,_ in voc],[VO[v][j][1] for _,v in voc])*1.35;q=np.interp(t/d,[a for a,_ in voc],[VO[v][j][2] for _,v in voc]);g+=q/(1+((fk-c)/w)**2)
        y+=np.sin(2*np.pi*ph*k+k*k*.7)*g/k**.55*(fk<11000)
    return y+fiato*bp(rum(d),900,5200)[:n]*(.5+.5*lento(d,16,5)[:n])
# sirena: due voci sullo stesso respiro, che salgono e si perdono
d=3.4;s=sum(voce(d,[(0,440),(.16,440),(.30,659.3),(.62,659.3),(.78,587.3),(1,523.3)],[(0,'u'),(.25,'o'),(.5,'a'),(.85,'o'),(1,'u')],5.1+.3*k,.013,.10,k*1.7,dt)*a for k,(dt,a) in enumerate(((-7,1.),(6,.8),(1203,.16))))*env(d,.55,1.3);salva('s_sirena',stanza(s,3.2,.62),.7)
# il grido: «Ma-re-a», una voce davanti e tante dietro, poi il vento
d=4.2;N_=[(0,330),(.05,440),(.20,452),(.24,494),(.40,494),(.45,659.3),(.75,659.3),(1,622)];W=[(0,'m'),(.035,'m'),(.07,'a'),(.20,'a'),(.225,'u'),(.255,'e'),(.42,'e'),(.50,'a'),(1,'a')];t=t_(d);A=np.interp(t/d,[0,.03,.08,.20,.225,.26,.45,.80,1],[0,.35,1,.95,.45,1,1,.9,0])
v=voce(d,N_,W,5.6,.012,.07,0,0)*A;co=sum(voce(d,N_,W,5.0+.2*k,.012,.06,k*1.1,q) for k,q in enumerate((-14,-5,8,15,-1205,1196)))*A
g=np.concatenate([np.zeros(int(.55*SR)),co*.13])[:len(v)];u=bp(rum(d+2.4),160,1500)*np.interp(t_(d+2.4),[0,1.8,3.2,d+2.4],[0,.12,.55,0]);y=np.zeros(int((d+2.4)*SR));y[:len(v)]+=v*.62+g;y+=u*1.1;y+=lp(rum(d+2.4),120)*np.interp(t_(d+2.4),[0,1.9,2.6,d+2.4],[0,0,1.6,0]);salva('s_marea',stanza(y,3.6,.55),.85)
# gabbiano: tre strilli che scendono
def gab(d,f0,f1):
    t=t_(d);f=np.interp(t/d,[0,.12,.35,1],[f0*.72,f0,f0*.93,f1])*(1+.02*lento(d,40,7));ph=np.cumsum(f)/SR;y=sum(np.sin(2*np.pi*ph*k+.5*k)*a for k,a in((1,.55),(2,1),(3,.75),(4,.42),(5,.2),(6,.1)));return y*env(d,.03,d*.55)*(.82+.18*np.sin(2*np.pi*46*t))+bp(rum(d),1500,5000)*env(d,.02,d*.5)*.25
salva('s_gabbiano',stanza(somma(1.7,[(0,gab(.42,1050,720)),(.45,gab(.30,1120,800)*.8),(.80,gab(.26,1080,790)*.6),(1.1,gab(.24,1040,770)*.45)]),1.0,.28),.6)
# gorgo: acqua che gira
d=4.0;w=np.sin(2*np.pi*(.9*t_(d)+.10*t_(d)**2));z=(lp(rum(d),240)*1.8+bp(rum(d),260,1300)*(.6+.4*w)*.9+hp(rum(d),2400)*(.5+.5*np.roll(w,4000))*.18)*env(d,.6,1.2);salva('s_gorgo',stanza(z,1.6,.3),.8)
# balena lontana: un lamento che attraversa l'acqua
d=5.0;f=np.interp(t_(d)/d,[0,.2,.45,.6,.8,1],[150,240,210,330,270,120])*(1+.012*lento(d,5,8));ph=np.cumsum(f)/SR;b_=(np.sin(2*np.pi*ph)+.35*np.sin(4*np.pi*ph)+.14*np.sin(6*np.pi*ph))*env(d,1.0,1.7)*(.7+.3*lento(d,3,2));salva('s_balena',lp(stanza(b_,4.0,.6),1500),.6)
