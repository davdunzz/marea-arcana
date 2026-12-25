"""Suoni di congiunzioni, creature e pesca. Usa gli stessi mattoni di suoni.py."""
import re,sys
src=open(__file__.replace('suoni3.py','suoni.py')).read();exec(src[:src.index('# ambienti')])
R=np.random.default_rng(31)
def somma(n,pezzi):
    y=np.zeros(int(n*SR))
    for s,x in pezzi:
        a=int(s*SR);b=min(len(y),a+len(x))
        if a<len(y):y[a:b]+=x[:b-a]
    return y
# scoperta e livello: arpeggio di campane con una scia che sale
salva('s_sigillo',stanza(somma(2.6,[(i*.085,camp(f,1.7-.1*i,k=3.4)*(.9-.08*i)) for i,f in enumerate((523.3,659.3,784,1046.5,1318.5))]+[(.1,hp(rum(1.6),5200)*env(1.6,.7,.9)*.10)]),2.0,.45),.6)
# ghiaccio che va in pezzi
salva('s_vetro',stanza(somma(1.5,[(0,hp(rum(.05),1800)*np.exp(-t_(.05)*70)*1.6),(0,lp(rum(.25),260)*np.exp(-t_(.25)*18)*1.4)]+[(R.exponential(.16),np.sin(2*np.pi*R.uniform(2300,8200)*t_(.32))*np.exp(-t_(.32)*R.uniform(14,42))*R.uniform(.1,.55)) for _ in range(46)]),1.1,.35),.75)
# scarica tra due punti
z=hp(rum(.55),900)*(R.random(int(.55*SR))<.035)*6+bp(rum(.55),1200,6500)*(np.sin(2*np.pi*120*t_(.55))>.2);salva('s_scarica',stanza(z*np.exp(-t_(.55)*7),.7,.3),.7)
# granchio: chele di legno duro
def cl(f,a=1):return (bp(rum(.07),f*.7,f*1.6)*np.exp(-t_(.07)*75)+np.sin(2*np.pi*f*t_(.07))*np.exp(-t_(.07)*90)*.6)*a
salva('s_granchio',stanza(somma(.75,[(0,cl(1250)),(.075,cl(1050,.7)),(.22,cl(1420,.9)),(.29,cl(1180,.6)),(.42,cl(980,.5))]),.5,.25),.7)
# vespa
d=1.25;f0=172*(1+.05*lento(d,9,2));ph=np.cumsum(f0)/SR;w=sum(np.sin(2*np.pi*ph*k+k)/k**.85 for k in range(1,22))*(.72+.28*np.sin(2*np.pi*31*t_(d)));salva('s_vespa',bp(w,150,5200)*env(d,.12,.45),.55)
# serpente
d=1.0;salva('s_serpente',stanza((bp(rum(d),3800,9500)+.3*bp(rum(d),1500,3000))*env(d,.05,.55)*(.55+.45*lento(d,14,4)),.5,.2),.6)
# affogato: un lamento sott'acqua
d=1.7;fr=np.interp(t_(d)/d,[0,.3,.7,1],[92,120,104,70])*(1+.05*lento(d,7,8));ph=np.cumsum(fr)/SR;v=sum(np.sin(2*np.pi*ph*k)/k**.9 for k in range(1,18));v=bp(v,240,900)+.5*bp(v,1000,1700);bo=np.zeros(int(d*SR))
for _ in range(26):
    s=R.uniform(0,d-.12);q=R.uniform(.03,.09);x=sweep(R.uniform(260,520),R.uniform(620,1300),q)*np.sin(np.pi*t_(q)/q)*R.uniform(.2,.8);a=int(s*SR);bo[a:a+len(x)]+=x
salva('s_affogato',stanza(lp(v*env(d,.25,.7)*.9+bo*.8+lp(rum(d),500)*env(d,.2,.7)*.5,1900),1.6,.45),.7)
# guardiano di pietra
d=2.3;g=lp(rum(d),130)*2.2*env(d,.25,1.1)+bp(rum(d),180,700)*(lento(d,24,5)**3)*env(d,.1,.9)*1.8;fr=np.interp(t_(d)/d,[0,.25,1],[44,58,34]);g+=sum(np.sin(2*np.pi*np.cumsum(fr)/SR*k)/k for k in range(1,12))*env(d,.3,1.2)*.7;salva('s_golem',stanza(g,1.6,.3),.85)
# paglia
d=.7;salva('s_paglia',hp(rum(d),2600)*(lento(d,38,6)**4)*env(d,.04,.35)*2+bp(rum(d),700,1800)*(lento(d,22,7)**4)*env(d,.04,.3),.55)
# mulinello
salva('s_mulinello',somma(.62,[(i*.034,cl(2300+90*(i%3),.55)*.8) for i in range(17)]),.5)
# lupo
d=2.6;fr=np.interp(t_(d)/d,[0,.16,.32,.75,1],[300,470,560,520,360])*(1+.010*np.sin(2*np.pi*5.3*t_(d)));ph=np.cumsum(fr)/SR;h=(np.sin(2*np.pi*ph)+.42*np.sin(4*np.pi*ph)+.16*np.sin(6*np.pi*ph)+.05*bp(rum(d),500,1500))*env(d,.35,1.0);salva('s_lupo',stanza(h,2.8,.6),.6)
# ragno
salva('s_ragno',stanza(somma(.8,[(R.uniform(0,.6),cl(R.uniform(2400,4200),R.uniform(.2,.7))) for _ in range(26)]),.4,.2),.5)
# rana
def gr(f,d):
    t=t_(d);return bp(sum(np.sin(2*np.pi*f*k*t+k)/k**.6 for k in range(1,16))*(np.sin(2*np.pi*34*t)*.5+.5)**2,300,2400)*np.sin(np.pi*t/d)**.7
salva('s_rana',somma(.75,[(0,gr(138,.26)),(.34,gr(150,.32))]),.6)
print()
