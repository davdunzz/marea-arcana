"""Effetti sonori e ambienti sintetizzati da zero."""
import numpy as np,subprocess,os,sys
from scipy.signal import butter,sosfilt,fftconvolve,sosfiltfilt
O='/home/claude/marea-arcana/assets/audio/';SR=44100;R=np.random.default_rng(7)
t_=lambda d:np.arange(int(d*SR))/SR
rum=lambda d:R.standard_normal(int(d*SR))
def bp(x,a,b,o=2):return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2):return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2):return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def env(d,a=.01,r=.3,k=1):t=t_(d);return np.clip(t/a,0,1)*np.clip((d-t)/r,0,1)**k
def lento(d,f,s=0):
    n=max(4,int(d*f)+3);v=np.random.default_rng(s).random(n);return np.interp(np.linspace(0,n-1,int(d*SR)),np.arange(n),v)
def loop(x,f=1.5):
    n=int(f*SR);w=np.linspace(0,1,n);y=x[:-n].copy();y[:n]=y[:n]*np.sqrt(w)+x[-n:]*np.sqrt(1-w);return y
def stanza(x,d=1.6,m=.35,b=5000):
    ir=rum(d)*np.exp(-t_(d)*5/d);ir=lp(ir,b);ir/=np.sqrt((ir**2).sum());w=fftconvolve(x,ir);y=np.zeros(len(w));y[:len(x)]=x;return y*(1-m*.4)+w*m
def salva(n,x,g=.8,loopa=False,st=False):
    x=np.asarray(x,float);x=x/max(np.abs(x).max(),1e-9)*g;f='/tmp/_s.raw';(x*32767).astype('<i2').tofile(f)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac','1' if x.ndim==1 else '2','-i',f,'-c:a','libvorbis','-q:a','3',O+n+'.ogg']);print(n,end=' ')
def sweep(f0,f1,d,c=1):t=t_(d);f=f0*(f1/f0)**((t/d)**c);return np.sin(2*np.pi*np.cumsum(f)/SR)
def camp(f,d,part=((1,1,1),(2.0,.6,.8),(2.4,.45,.7),(3.0,.35,.5),(4.5,.25,.35),(6.8,.12,.2)),k=3):
    t=t_(d);return sum(a*np.sin(2*np.pi*f*r*t+i)*np.exp(-t*k/dd) for i,(r,a,dd) in enumerate(part))
# ambienti
d=22;on=np.zeros(int(d*SR))
for i in range(4):
    p=R.uniform(4.8,6.2);e=np.clip(np.sin(2*np.pi*(t_(d)/p+i*.27)),0,1)**2.2;on+=lp(rum(d),R.uniform(500,1500))*e*.8+hp(lp(rum(d),6500),1800)*np.roll(e,int(.55*SR))**1.6*.16
salva('a_onde',loop(on+lp(rum(d),220)*.35),.75)
v=np.zeros(int(18*SR))
for i,(a,b) in enumerate(((180,420),(350,800),(700,1500))):v+=bp(rum(18),a,b)*lento(18,.55,i)**2*(1.2,1,.35)[i]
salva('a_vento',loop(v),.7)
salva('a_pioggia',loop(hp(rum(10),900)*.5+bp(rum(10),300,900)*.35+sum(np.convolve((R.random(int(10*SR))<.0009)*R.random(int(10*SR)),np.sin(2*np.pi*f*t_(.012))*np.exp(-t_(.012)*300),'same') for f in(1700,2600,3900))*2.2),.6)
f=lp(rum(8),320)*.6*(.6+.4*lento(8,3,3));cr=(R.random(int(8*SR))<.00035)*R.random(int(8*SR));f+=np.convolve(cr,bp(rum(.02),1200,7000)*np.exp(-t_(.02)*260),'same')*9;salva('a_fuoco',loop(f),.6)
g=np.zeros(int(16*SR))
for i in range(5):
    fr=R.uniform(3900,5200);ph=R.uniform(0,3);ri=R.uniform(.9,1.7);tt=t_(16);g+=np.sin(2*np.pi*fr*tt)*(np.sin(2*np.pi*R.uniform(26,34)*tt)>0)*((tt+ph)%ri<ri*.38)*R.uniform(.2,1)
salva('a_grilli',loop(lp(g,7000)),.35)
g=np.zeros(int(24*SR))
for i in range(34):
    s=int(R.uniform(0,22)*SR);k=R.integers(2,7);b=R.uniform(2300,4600);a=R.uniform(.25,1);p=s
    for q in range(k):
        du=R.uniform(.05,.16);x=sweep(b*R.uniform(.9,1.25),b*R.uniform(.8,1.3),du)*np.sin(np.pi*t_(du)/du)**1.2*a
        if p+len(x)<len(g):g[p:p+len(x)]+=x
        p+=int((du+R.uniform(.02,.09))*SR)
salva('a_uccelli',loop(stanza(g,1.4,.45)[:int(24*SR)]),.42)
g=np.zeros(int(20*SR))
for i in range(6):
    s=int(R.uniform(0,17)*SR);p=s
    for q in range(R.integers(2,5)):
        du=R.uniform(.28,.5);tt=t_(du);fr=np.interp(tt/du,[0,.25,1],[900,1450,820]);c=np.cumsum(fr)/SR;x=(np.sin(2*np.pi*c)+.5*np.sin(4*np.pi*c)+.35*np.sin(6*np.pi*c))*np.sin(np.pi*tt/du)**.8*(1+.3*np.sin(2*np.pi*42*tt))*R.uniform(.5,1)
        if p+len(x)<len(g):g[p:p+len(x)]+=x
        p+=int((du+.08)*SR)
salva('a_gabbiani',loop(lp(stanza(g,1.6,.4)[:int(20*SR)],4200)),.42)
salva('a_palude',loop(sum(np.convolve((R.random(int(14*SR))<.00003*k)*1.,sweep(90*k+60,70*k+40,.22)*np.sin(np.pi*t_(.22)/.22)*(np.sin(2*np.pi*38*t_(.22))>0),'same') for k in(1,2,3))+lp(rum(14),200)*.05),.4)
salva('a_magia',loop(sum(np.sin(2*np.pi*f*t_(12)+i)*lento(12,.7,i+20)**2 for i,f in enumerate((220,277.2,329.6,440,554.4,659.3,880)))*.5+bp(rum(12),2500,6000)*lento(12,1.5,40)**3*.25),.35)
# incantesimi
sc=lambda f,d,k=5:np.sin(2*np.pi*f*t_(d))*np.exp(-t_(d)*k)
def sparso(notes,passo,d,k=5):
    y=np.zeros(int(d*SR))
    for i,f in enumerate(notes):
        x=camp(f,1.2,((1,1,1),(2,.35,.6),(3,.18,.4)),k);s=int(i*passo*SR);e=min(len(y),s+len(x));y[s:e]+=x[:e-s]
    return y
salva('s_lux',stanza(sparso([880,1174.7,1318.5,1760],.06,1.6)+bp(rum(1.6),3000,8000)*env(1.6,.05,1.4,2)*.12,1.8,.5),.6)
salva('s_ignis',stanza(bp(rum(.75),200,2400)*env(.75,.02,.7,1.6)+lp(rum(.75),260)*env(.75,.01,.5)*1.4+sweep(420,120,.75)*env(.75,.01,.6)*.25,.7,.2),.75)
salva('s_scoppio',stanza(lp(rum(1.4),900)*np.exp(-t_(1.4)*5)*1.3+sweep(130,34,1.4)*np.exp(-t_(1.4)*4)*1.6+hp(rum(1.4),2000)*np.exp(-t_(1.4)*14)*.4,1.2,.3),.85)
tt=t_(3);salva('s_vis',loop((np.sin(2*np.pi*110*tt)+.6*np.sin(2*np.pi*165.5*tt)+.4*np.sin(2*np.pi*221*tt))*(1+.25*np.sin(2*np.pi*5*tt))+bp(rum(3),600,1400)*.25,.6),.42)
salva('s_vis_lancio',stanza(bp(rum(.5),300,3000)*env(.5,.01,.45,2)+sweep(700,90,.5)*env(.5,.005,.4)*.7,.6,.25),.7)
x=rum(1.15);a=bp(x,250,900)*env(1.15,.12,.9,1.3);b_=bp(x,900,3200)*env(1.15,.22,.8,1.6);salva('s_ventus',stanza(a+b_*.7,.8,.25),.75)
salva('s_nexus',stanza(sparso([392,493.9,587.3,740,880,987.8,1174.7,1480,1760],.085,2.4,3.4)+np.sin(2*np.pi*196*t_(2.4))*env(2.4,.4,1.6)*.35,2.2,.55),.65)
ic=sum(np.convolve((R.random(int(1.1*SR))<.0022)*R.random(int(1.1*SR)),sc(f,.06,70),'same') for f in(2900,4300,5600,7200))*3*env(1.1,.005,1.0,1.4);salva('s_gelum',stanza(ic+sweep(1900,3600,1.1)*env(1.1,.01,.9,2)*.18+hp(rum(1.1),4500)*env(1.1,.01,.6,2)*.25,1.5,.45),.65)
z=rum(.9);z=np.sign(np.sin(2*np.pi*np.cumsum(120+900*lento(.9,60,9))/SR))*.4+hp(z,1500)*.7;salva('s_fulgur',stanza(z*env(.9,.001,.8,3)+lp(rum(.9),300)*np.exp(-t_(.9)*6)*1.6,1.6,.35),.8)
salva('s_scutum',stanza(sweep(180,360,1.1)*env(1.1,.08,.9)+sparso([440,659.3,880],.05,1.1)*.5+bp(rum(1.1),900,2600)*env(1.1,.05,.9,2)*.2,1.4,.4),.6)
salva('s_volatus',stanza(bp(rum(1.4),400,2600)*env(1.4,.35,.9,1.2)+sparso([587,740,880,1175],.09,1.4)*.45,1.2,.35),.65)
salva('s_vuoto',lp(rum(.25),500)*env(.25,.01,.2)*.6+sweep(240,130,.25)*env(.25,.005,.2),.4)
# oggetti e interfaccia
salva('s_raccogli',stanza(sparso([987.8,1318.5,1975.5],.055,.9,6),1.2,.4),.55);salva('s_stella',stanza(sparso([1174.7,1480,1760,2349.3],.07,1.3,4),1.8,.5),.55)
salva('s_pagina',bp(rum(.42),1500,7500)*(np.exp(-((t_(.42)-.09)/.05)**2)+.8*np.exp(-((t_(.42)-.27)/.06)**2)),.5);salva('s_clic',sc(1250,.07,70)+sc(2500,.07,110)*.4,.35);salva('s_passa',sc(900,.05,90),.2)
salva('s_forziere',stanza(np.concatenate([bp(rum(.35),180,900)*env(.35,.02,.3)*(1+.8*np.sin(2*np.pi*24*t_(.35))),sparso([784,1046.5,1318.5,1568],.06,1.1)*.8]),1,.3),.65)
salva('s_colpo',lp(rum(.28),1400)*np.exp(-t_(.28)*22)+sweep(210,60,.28)*np.exp(-t_(.28)*14),.75);salva('s_ferito',lp(rum(.4),700)*np.exp(-t_(.4)*12)+sweep(150,45,.4)*np.exp(-t_(.4)*9)*1.2,.8)
tt=t_(1.5);w=np.cumsum(np.interp(tt/1.5,[0,.3,1],[520,760,210])*(1+.03*np.sin(2*np.pi*7*tt)))/SR;salva('s_lamento',stanza((np.sin(2*np.pi*w)+.5*np.sin(2*np.pi*w*1.51)+.35*np.sin(2*np.pi*w*2.02))*np.sin(np.pi*tt/1.5)+bp(rum(1.5),500,1800)*np.sin(np.pi*tt/1.5)*.5,2.4,.6),.5)
salva('s_dissolvi',stanza(bp(rum(1.3),700,5000)*env(1.3,.05,1.2,1.7)*lento(1.3,30,4)+sweep(600,90,1.3)*env(1.3,.02,1.1)*.35,1.8,.5),.55)
tt=t_(2.6);fr=np.interp(tt/2.6,[0,.12,.5,1],[70,120,95,50]);c=np.cumsum(fr*(1+.06*lento(2.6,40,5)))/SR;ro=sum(np.sin(2*np.pi*c*k+k)/k**.7 for k in range(1,26));ro=ro*.4+bp(rum(2.6),120,900)*1.1;ro=bp(ro,70,1500)*(1+.7*np.sin(2*np.pi*27*tt))*np.clip(tt/.18,0,1)*np.clip((2.6-tt)/1.3,0,1);salva('s_ruggito',stanza(np.tanh(ro*1.6),2.2,.4),.9)
salva('s_ali',lp(rum(.6),420)*np.sin(np.pi*t_(.6)/.6)**2,.7);salva('s_soffio',bp(rum(2.2),140,2200)*env(2.2,.15,.8)*(1+.25*lento(2.2,25,8)),.75)
salva('s_campana',stanza(camp(392,3.6,k=2.2),2.5,.4),.65);salva('s_campanile',stanza(camp(174.6,6,k=2.6),3,.4),.7)
tu=lp(rum(5.5),190)*np.interp(t_(5.5),[0,.04,.6,1.4,2.4,5.5],[0,1,.55,.75,.3,0])*(.5+lento(5.5,9,2));salva('s_tuono',stanza(tu+hp(lp(rum(5.5),2500),400)*np.exp(-t_(5.5)*9)*.5,3,.4,1200),.9)
salva('s_tuffo',lp(rum(.9),2600)*env(.9,.01,.8,2)+bp(rum(.9),200,700)*env(.9,.03,.6)*.9,.65);salva('s_bracciata',lp(rum(.6),1500)*np.sin(np.pi*t_(.6)/.6)**2,.35)
salva('s_cigolio',stanza((sum(np.sin(2*np.pi*np.cumsum(np.interp(t_(.8)/.8,[0,1],[210*k,170*k])*(1+.05*lento(.8,30,k)))/SR)/k for k in(1,2,3,5)))*env(.8,.1,.5)*(lento(.8,45,6)**2),.8,.3),.35);salva('s_pietra',stanza(lp(rum(1.6),420)*(lento(1.6,24,7)**1.5)*env(1.6,.08,.6),1.2,.3),.75)
salva('s_porta',stanza(np.concatenate([bp(rum(.5),160,700)*(lento(.5,30,1)**2)*.8,lp(rum(.3),300)*np.exp(-t_(.3)*14)*2]),.9,.3),.6);salva('s_salto',bp(rum(.22),300,1300)*env(.22,.02,.18),.3);salva('s_atterra',lp(rum(.25),360)*np.exp(-t_(.25)*18),.55)
for i in range(1,5):
    salva(f'p_erba{i}',bp(rum(.19),900+i*120,5200)*env(.19,.02,.15,1.5)*lento(.19,60,i)+lp(rum(.19),260)*np.exp(-t_(.19)*26)*.7,.34);salva(f'p_legno{i}',(sc(150+i*14,.16,34)+sc(310+i*22,.16,48)*.6)+lp(rum(.16),900)*np.exp(-t_(.16)*50)*.7,.5);salva(f'p_neve{i}',bp(rum(.24),1300,4200)*env(.24,.03,.19)*(lento(.24,90,i+4)**2),.36)
# voci mormorate: sillabe con formanti, tono diverso per personaggio
VO=dict(a=(730,1090),e=(530,1840),i=(300,2250),o=(570,840),u=(320,870))
for i,(vo,k) in enumerate((('a',1),('e',1.08),('i',1.12),('o',.95),('u',.92),('a',1.15),('o',1.05),('e',.97))):
    du=.15;tt=t_(du);f0=150*k;c=np.cumsum(np.interp(tt/du,[0,.4,1],[f0,f0*1.1,f0*.93]))/SR;x=2*(c%1)-1;y=sum(bp(x,f*.9,f*1.12,1)*g for f,g in zip(VO[vo],(1,.6)))+bp(rum(du),2500,5000)*np.exp(-tt*60)*.08;salva(f'v_{i+1}',lp(y,3200)*np.sin(np.pi*np.clip(tt/du,0,1))**.6,.5)
print()
