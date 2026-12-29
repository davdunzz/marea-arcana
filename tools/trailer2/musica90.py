"""La musica del filmato: tema originale del gioco, in 12/8, scritto sui tagli (una battuta = 2,5 s = 60 fotogrammi)."""
import sys,os,json,subprocess,functools,numpy as np,soundfile as sf,soxr
sys.path.insert(0,'/home/claude/lavoro/trailer2')
from orchestra import *
import orchestra as O
D=json.load(open(CA));BAR=2.5;U=BAR/12;NB=36;N=int((NB*BAR+4)*SR);RNG=np.random.default_rng(11)
MIDI=lambda n:12*(int(n[-1])+1)+{**PC,'Db':1,'Eb':3,'Gb':6,'Ab':8,'Bb':10}[n[:-1]]
# posto in sala: (sinistra/destra, quanto e' lontano, volume)
POSTO={'vl':(-.38,.30,0),'vl_s':(-.36,.22,0),'vl_t':(-.38,.34,-2),'va':(.10,.30,-1),'va_s':(.12,.22,-1),'va_t':(.1,.36,-3),'vc':(.34,.28,0),'vc_s':(.32,.2,1),'vc_t':(.34,.34,-2),'cb':(.42,.26,0),'cb_s':(.40,.2,1),'arpa':(-.45,.34,1),
'corno':(-.22,.44,2),'corno_s':(-.22,.40,1),'tr':(.16,.40,0),'tr_d':(.16,.40,0),'tr_s':(.16,.36,-1),'tbn':(.30,.38,0),'tbn_s':(.30,.34,0),'tuba':(.36,.36,0),'tuba_s':(.36,.32,0),'fl':(-.08,.38,1),'fl_e':(-.08,.38,1),'ob':(.06,.36,0),'coro':(0,.50,0),'perc':(0,.34,0),'effetti':(0,.12,0)}
B={k:np.zeros((N,2),np.float32) for k in POSTO}
@functools.lru_cache(700)
def campione(p,a,semi):
    x=leggi(R+p)[max(a-int(.003*SR),0):]
    if abs(semi)>.01:x=soxr.resample(x,SR,SR/2**(semi/12),quality='HQ')
    return x.astype(np.float32)
_giro={}
def _scegli(s,m,liv):
    q=D[s];L=[z for z in q['l'] if z[3]==liv] or q['l'];ot=q['ot'];f=lambda z:z[1]+ot
    def sc(z):
        d=((z[2]-ot+6)%12)-6;return d if abs(d)<.32 else 0.
    v=min(abs(f(z)+sc(z)-m)+(.4 if f(z)>m else 0) for z in L);C=[z for z in L if abs(f(z)+sc(z)-m)+(.4 if f(z)>m else 0)<=v+.05];k=(s,m);_giro[k]=_giro.get(k,-1)+1;z=C[_giro[k]%len(C)];return z,m-f(z)-sc(z)
SOST={'vl','va','vc','cb','corno','tr','tr_d','tbn','tuba','fl','fl_e','ob','vl_t','va_t','vc_t'}
ANT={'vl':.07,'va':.07,'vc':.07,'cb':.08,'corno':.05,'tbn':.03,'tuba':.03,'tr':.03,'tr_d':.03,'fl':.05,'fl_e':.05,'ob':.04,'vl_t':.05,'va_t':.05,'vc_t':.05,'vl_s':.012,'va_s':.012,'vc_s':.014,'cb_s':.02,'corno_s':.015,'tr_s':.01,'tbn_s':.01,'tuba_s':.015,'arpa':.004}
RIL={'vl':.30,'va':.32,'vc':.34,'cb':.36,'corno':.30,'tr':.20,'tr_d':.20,'tbn':.24,'tuba':.26,'fl':.18,'fl_e':.18,'ob':.16,'vl_t':.3,'va_t':.3,'vc_t':.3,'arpa':2.6}
def suona(s,t,d,m,v,v2=None,ril=None,bus=None,lega=0.):
    """una nota: v = quanto forte (0..1), v2 = dove arriva se cresce o cala"""
    if isinstance(m,str):m=MIDI(m)
    t=t+RNG.normal(0,.005)-ANT.get(s,0);liv=sorted({z[3] for z in D[s]['l']});v=float(np.clip(v+RNG.normal(0,.015),0,1));sost=s in SOST;r=ril or RIL.get(s,.12);n=int((d+r*3)*SR) if sost or s=='arpa' else int(1.6*SR)
    pos=v*(len(liv)-1);a=int(np.floor(min(pos,len(liv)-1-1e-6))) if len(liv)>1 else 0;coppie=[(liv[a],1.)] if len(liv)==1 else [(liv[a],np.cos((pos-a)*np.pi/2)),(liv[min(a+1,len(liv)-1)],np.sin((pos-a)*np.pi/2))]
    if not sost:coppie=[max(coppie,key=lambda c:c[1])];coppie=[(coppie[0][0],1.)]
    out=np.zeros((n,2),np.float32)
    for l,g in coppie:
        if g<.12:continue
        z,semi=_scegli(s,m,l);x=campione(z[0],z[4],round(semi+RNG.normal(0,.025),2))
        if sost and len(x)<n:      # il campione finisce prima della nota: si riattacca al suo interno, sfumando
            q=x;f=int(.35*SR);a0=int(.9*SR);corpo=q[a0:max(len(q)-int(.6*SR),a0+f*3)];y=q[:a0+len(corpo)].copy()
            while len(y)<n:w=np.linspace(0,1,f)[:,None]**.5;y=np.concatenate([y[:-f],y[-f:]*w[::-1]+corpo[:f]*w,corpo[f:]])
            x=y
        x=x[:n];tar=-33+19*v if sost else -30+16*v;out[:len(x)]+=x*g*10**((tar-z[6])/20)
    e=np.ones(n);k=np.arange(n)/SR
    if sost or s=='arpa':e=np.where(k>d,np.exp(-(k-d)/r*2.2),1.);at=int((.012+lega)*SR);e[:at]*=np.linspace(0,1,at)
    if v2 is not None:e*=10**(np.interp(k,[0,d],[0,(v2-v)*22])/20)
    e[-400:]*=np.linspace(1,0,400);i=int(t*SR);j=max(-i,0);b=B[bus or s];i=max(i,0);o=(out*e[:,None])[j:];o=o[:max(0,len(b)-i)];b[i:i+len(o)]+=o.astype(np.float32)
def mel(s,b,txt,v=.6,tr=0,lega=.02,leg=1.02,cresc=0.):
    """melodia: 'D4:2 A4:1 r:3', in ottavi; b = battuta da cui parte"""
    q=[x.split(':') for x in txt.split()];tot=sum(float(d) for _,d in q);p=0.
    for a,d in q:
        d=float(d)
        if a!='r':
            f=v+cresc*p/tot+(.05 if p%3==0 else 0)
            for y in a.split('+'):suona(s,b*BAR+p*U,d*U*leg,MIDI(y)+tr,f,lega=lega if p>0 else 0)
        p+=d
AC={'':(0,4,7),'m':(0,3,7),'7':(0,4,7,10),'sus':(0,5,7),'9':(0,2,4,7),'m9':(0,2,3,7),'dim':(0,3,6),'5':(0,7)}
def acc(c):
    r=c[:2] if len(c)>1 and c[1] in '#b' else c[:1];return {**PC,'Db':1,'Eb':3,'Gb':6,'Ab':8,'Bb':10}[r],AC[c[len(r):]]
def note(c,basso,alto):r,q=acc(c);return [n for n in range(basso,alto+1) if (n-r)%12 in q]
def fondo(c,basso):r,_=acc(c);return basso+(r-basso)%12
def tappeto(s,b,cc,basso,alto,v,v2=None,quante=3):
    """accordi tenuti: cc = [(accordo, ottavi)]"""
    p=0;pr=None
    for c,d in cc:
        n=note(c,basso,alto)
        if pr:n=sorted(n,key=lambda x:min(abs(x-y) for y in pr))[:quante]
        else:n=n[:quante]
        pr=n
        for x in n:suona(s,b*BAR+p*U,d*U*1.03,x,v,v2,lega=.05)
        p+=d
# ---------- tamburi, piatti, colpi
P1='Percussion/';P2='VSCO 1 Percussion/'
@functools.lru_cache(200)
def colpo_(p,semi):
    x=leggi(R+p);a=attacco(x,.08);x=x[max(a-int(.002*SR),0):];x=x/(np.abs(x).max()+1e-9)
    return soxr.resample(x,SR,SR/2**(semi/12),quality='HQ') if semi else x
import glob as _g
def _trova(*m):
    r=[]
    for k in m:r+=sorted(os.path.relpath(p,R) for p in _g.glob(R+k))
    return r
TAM={'cassa':_trova(P1+'BDrumNewhit_v[567]_*'),'cassa_p':_trova(P1+'BDrumNewhit_v[23]_*'),'taiko':_trova(P2+'drums/other/ethnic/giant/mallet/*_hit_f*',P2+'drums/other/ethnic/giant/sticks/*_hit_f*'),'taiko_p':_trova(P2+'drums/other/ethnic/giant/sticks/*_hit_m*',P2+'drums/other/ethnic/giant/mallet/*_hit_mf*',P2+'drums/other/ethnic/giant/hand/*_hit_f*'),'tom':_trova(P2+'drums/tenor/*/tenorH_ff*',P2+'drums/tenor/*/tenorL_ff*'),'bordo':_trova(P2+'drums/other/ethnic/giant/EthnicLargeStick_rim*'),'basso_fff':_trova(P2+'drums/bass/bdrum_fff*',P2+'drums/bass/bdrum3_fff*'),'rullo_cassa':_trova(P2+'drums/bass/bdrum_roll_long*'),'piatto':_trova(P1+'cymbal-crash1_ff_*',P1+'cymbal-crash1_ff*'),'piatto_m':_trova(P1+'cymbal-crash1_mf*'),'sale':_trova(P1+'susCymb1-cresc-Long*'),'sale_m':_trova(P1+'susCymb1-cresc-Median*'),'sale_c':_trova(P1+'susCymb1-cresc-Short*'),'gong':_trova(P1+'gongHit_fff*'),'gong_p':_trova(P1+'gongHit_mf*'),'tutti':_trova(P1+'timpsnaretenor_fff*'),'rullante':_trova(P1+'Snare2-HitSN_v[45]*'),'rullante_p':_trova(P1+'Snare2-HitSN_v[23]*'),'rullo':_trova(P1+'Snare2-rollSN*'),'campanelli':_trova(P1+'BellTree_Stroke[12]*'),'incudine':_trova(P1+'Anvil_Hit1_v3*'),'timp':_trova(P1+'Timpani/Timpani*_Hit_v[35]*',P1+'Timpani/*/Timpani*_Hit_v[35]*',P1+'Timpani*Hit_v[35]*'),'timp_r':_trova(P1+'Timpani/Rolls/*v5*',P1+'Timpani/*/*Roll_v5*')}
def metti(x,t,g,bus='perc',pan=0.):
    i=int(t*SR)
    if i<0:x=x[-i:];i=0
    b=B[bus];x=x[:max(0,len(b)-i)];a=(pan+1)*np.pi/4;b[i:i+len(x)]+=(x*np.array([np.cos(a),np.sin(a)])*1.414*g).astype(np.float32)
def tamburo(k,t,v=.8,semi=0,pan=0.,fino=None,db=0):
    L=TAM[k];n=_giro.get(k,-1)+1;_giro[k]=n;x=colpo_(L[n%len(L)],semi)
    if fino:m=int(fino*SR);x=x[:m]*np.interp(np.arange(min(m,len(x))),[0,m*.8,m],[1,1,0])[:,None]
    metti(x,t+RNG.normal(0,.003),10**((-26+22*v+db)/20),'perc',pan)
def rovescio(k,t,v=.7,dura=2.2):x=colpo_(TAM[k][0],0)[:int(dura*SR)][::-1].copy();x[:2000]*=np.linspace(0,1,2000)[:,None];metti(x,t-dura,10**((-24+22*v)/20),'effetti')
def rampa(k,t_fine,v=.7,dura=None):      # un crescendo che arriva giusto sul colpo
    x=colpo_(TAM[k][0],0);e=np.convolve(np.abs(x).max(1),np.ones(2400)/2400,'same');p=int(np.argmax(e));x=x[:p+int(.05*SR)].copy();x[-2400:]*=np.linspace(1,0,2400)[:,None]
    if dura:x=x[-int(dura*SR):].copy();x[:4800]*=np.linspace(0,1,4800)[:,None]
    metti(x,t_fine-len(x)/SR+.05,10**((-24+22*v)/20),'perc')
def tuffo(t,v=.8,f0=62,f1=27,dura=2.6):
    n=int(dura*SR);k=np.arange(n)/SR;f=f1+(f0-f1)*np.exp(-k*3.2);x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-k*1.7);x=np.tanh(x*1.6)*.7;x[:200]*=np.linspace(0,1,200);metti(np.repeat(x[:,None],2,1),t,10**((-24+20*v)/20),'effetti')
def soffio(t0,t1,v=.5,basso=300,alto=7000):
    """un vento che monta e si ferma di colpo"""
    n=int((t1-t0)*SR);k=np.linspace(0,1,n);r=np.random.default_rng(int(t0*100));x=r.normal(0,1,(n,2));o=np.zeros_like(x);M=2048;w=np.hanning(M);fr=np.fft.rfftfreq(M,1/SR)
    for i in range(0,n-M,M//2):
        c=basso*(alto/basso)**(k[i]**1.4);g=np.exp(-.5*(np.log(np.maximum(fr,1)/c)/.42)**2)
        for ch in(0,1):o[i:i+M,ch]+=np.fft.irfft(np.fft.rfft(x[i:i+M,ch]*w)*g,M)
    o*=(k**2.2)[:,None];o/=np.abs(o).max()+1e-9;o[-300:]*=np.linspace(1,0,300)[:,None];metti(o,t0,10**((-26+22*v)/20),'effetti')
def bramito(t,v=.8,nota=26,dura=3.0):
    """ottoni bassi tutti insieme, sporcati: il verso di qualcosa di enorme"""
    n=int((dura+1)*SR);x=np.zeros((n,2),np.float32)
    for s,m in(('tuba',nota+12),('tuba',nota+12.08),('tbn',nota+12),('tbn',nota+19),('tbn',nota+24),('corno',nota+24)):
        z,semi=_scegli(s,m,max(q[3] for q in D[s]['l']));y=campione(z[0],z[4],round(semi+RNG.normal(0,.05),2))[:n];x[:len(y)]+=y*10**((-20-z[6])/20)
    k=np.arange(n)/SR;x=np.tanh(x*3.2)*.5;x*=(np.exp(-k*1.0)*np.interp(k,[0,.04,dura,dura+1],[0,1,.7,0]))[:,None];metti(x,t,10**((-20+18*v)/20),'effetti')
# ---------- il coro: le voci di FluidR3, con le vocali aperte
CO=[]
def coro(b,cc,basso,alto,v,v2=None,quante=4,prog=52):
    p=0;pr=None
    for c,d in cc:
        n=note(c,basso,alto);n=(sorted(n,key=lambda x:min(abs(x-y) for y in pr))[:quante] if pr else n[-quante:]);pr=n
        for x in n:CO.append((b*BAR+p*U,d*U*1.05,x,v,v if v2 is None else v2,prog))
        p+=d
def rendi_coro():
    import mido
    m=mido.MidiFile(ticks_per_beat=480);tr=mido.MidiTrack();m.tracks.append(tr);tr.append(mido.MetaMessage('set_tempo',tempo=500000));ev=[]
    for ch,pg in((0,52),(1,53)):ev+=[(0,mido.Message('program_change',channel=ch,program=pg)),(0,mido.Message('control_change',channel=ch,control=91,value=0)),(0,mido.Message('control_change',channel=ch,control=93,value=20))]
    for t,d,n,v,v2,pg in CO:
        ch=0 if pg==52 else 1;ev+=[(t-.05,mido.Message('note_on',channel=ch,note=n,velocity=int(30+90*v))),(t+d-.05,mido.Message('note_off',channel=ch,note=n))]
    ev.sort(key=lambda e:(e[0],e[1].type!='note_off'));u=0
    for t,g in ev:k=int(max(t,0)*960);tr.append(g.copy(time=max(k-u,0)));u=max(k,u)
    m.save('/tmp/w/coro.mid');subprocess.run(['fluidsynth','-ni','-g','0.7','-R','0','-C','0','-r',str(SR),'-F','/tmp/w/coro.wav','/usr/share/sounds/sf2/FluidR3_GM.sf2','/tmp/w/coro.mid'],capture_output=True);x,_=sf.read('/tmp/w/coro.wav',dtype='float32',always_2d=True);x=x[:N];x=sosfilt(butter(2,[140,7500],'band',fs=SR,output='sos'),x,axis=0);r=np.sqrt((x**2).mean())+1e-9;x=x*10**(-27/20)/r*1.
    B['coro'][:len(x)]+=x.astype(np.float32)
