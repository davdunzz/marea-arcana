"""Colonna sonora originale: scritta qui nota per nota e suonata con FluidR3 (MIT) tramite FluidSynth."""
import mido,subprocess,os,random,numpy as np
O='/home/claude/marea-arcana/assets/audio/';B='/home/claude/build/musica/';os.makedirs(B,exist_ok=True)
SF='/usr/share/sounds/sf2/FluidR3_GM.sf2'
IST=dict(arpa=46,violini=48,violini2=49,coro=52,coro2=53,flauto=73,recorder=74,ocarina=79,whistle=78,corno=60,liuto=24,chitarra=25,celesta=8,carillon=10,vibra=11,pizz=45,violoncello=42,contrabbasso=43,violino=40,clarinetto=71,oboe=68,fagotto=70,fisa=21,trombe=61,timpani=47,marimba=12,pad=89,pad2=94,pianoforte=0,dulcimer=15,cornamusa=109,viella=110)
N={'C':0,'C#':1,'Db':1,'D':2,'Eb':3,'D#':3,'E':4,'F':5,'F#':6,'Gb':6,'G':7,'Ab':8,'G#':8,'A':9,'Bb':10,'A#':10,'B':11}
def p(n):return N[n[:-1]]+12*(int(n[-1])+1)
Q={'':(0,4,7),'m':(0,3,7),'7':(0,4,7,10),'m7':(0,3,7,10),'M7':(0,4,7,11),'sus4':(0,5,7),'sus2':(0,2,7),'9':(0,4,7,14),'m9':(0,3,7,14),'dim':(0,3,6)}
def ac(c):
    r=c[:2] if len(c)>1 and c[1] in '#b' else c[:1];return N[r],Q[c[len(r):]]
class Br:
    def __init__(s,bpm,seed=1):s.bpm=bpm;s.ev=[];s.ch={};s.r=random.Random(seed);s.pan={};s.fine=0
    def c(s,i):
        if i not in s.ch:s.ch[i]=[c for c in range(16) if c!=9][len(s.ch)]
        return s.ch[i]
    def n(s,i,t,d,k,v=70):
        t=max(0,t+s.r.uniform(-.012,.012));s.ev.append((t,t+d,9 if i=='perc' else s.c(i),k,int(max(1,min(127,v+s.r.uniform(-5,5))))));s.fine=max(s.fine,t+d)
    def mel(s,i,t,txt,v=78,tr=0,leg=.96):
        """melodia: 'D5:2 A5:1 r:1 ...'"""
        for x in txt.split():
            a,d=x.split(':');d=float(d)
            if a!='r':s.n(i,t,d*leg,p(a)+tr,v+(4 if t%4<.01 else 0))
            t+=d
        return t
    def acc(s,i,t,prog,dur=4,v=52,ott=4,larg=True):
        for c in prog:
            r,q=ac(c);[s.n(i,t,dur*.98,r+x+12*(ott+1)-(12 if r>7 else 0),v) for x in q]
            t+=dur
        return t
    def bas(s,i,t,prog,dur=4,v=62,ott=2,pat=((0,1.0),)):
        for c in prog:
            r,q=ac(c)
            for a,l in pat:s.n(i,t+a*dur,l*dur*.95,r+12*(ott+1),v)
            t+=dur
    def arp(s,i,t,prog,dur=4,step=.5,v=56,ott=4,forma=(0,1,2,3,4,3,2,1)):
        for c in prog:
            r,q=ac(c);sc=[r+x+12*o for o in range(3) for x in q[:3]];n=int(dur/step)
            for k in range(n):s.n(i,t+k*step,step*2.2,sc[forma[k%len(forma)]]+12*(ott+1)-(12 if r>7 else 0),v+(8 if k%4==0 else 0))
            t+=dur
    def perc(s,t0,t1,pat,passo):
        t=t0
        while t<t1-.01:
            for a,k,v in pat:s.n('perc',t+a,.2,k,v)
            t+=passo
    def salva(s,nome,vol={},pan={},rev=.8,gain=.55,coda=3.5,prog={}):
        mf=mido.MidiFile(ticks_per_beat=480);tr=mido.MidiTrack();mf.tracks.append(tr);tr.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(s.bpm)))
        for i,c in s.ch.items():tr.append(mido.Message('program_change',channel=c,program=IST[i]));tr.append(mido.Message('control_change',channel=c,control=7,value=vol.get(i,90)));tr.append(mido.Message('control_change',channel=c,control=10,value=pan.get(i,64)));tr.append(mido.Message('control_change',channel=c,control=91,value=100))
        tr.append(mido.Message('control_change',channel=9,control=91,value=80));tr.append(mido.Message('control_change',channel=9,control=7,value=vol.get('perc',80)))
        e=[]
        for a,b,c,k,v in s.ev:e+=[(a,1,c,k,v),(b,0,c,k,0)]
        e.sort(key=lambda x:(x[0],x[1]));t=0
        for a,on,c,k,v in e:d=int(round(a*480));tr.append(mido.Message('note_on' if on else 'note_off',channel=c,note=k,velocity=v,time=max(0,d-t)));t=max(t,d)
        f=B+nome+'.mid';mf.save(f);subprocess.run(['fluidsynth','-ni','-g',str(gain),'-r','44100','-o','synth.reverb.room-size=0.86','-o','synth.reverb.level=%.2f'%rev,'-o','synth.reverb.width=60','-o','synth.reverb.damp=0.25','-F',B+nome+'.wav',SF,f],capture_output=True)
        L=s.fine*60/s.bpm+coda;subprocess.run(['ffmpeg','-y','-loglevel','error','-i',B+nome+'.wav','-t','%.2f'%L,'-af',f'loudnorm=I=-19:TP=-2:LRA=9,afade=t=in:d=0.6,afade=t=out:st={L-3:.2f}:d=3','-ar','44100','-c:a','libvorbis','-q:a','4',O+'m_'+nome+'.ogg']);print(nome,'%.0fs'%L)
# Tema della Marea (re dorico): il motivo ritorna in tutti i brani
T1='D5:3 A5:2 G5:1 F5:3 E5:2 D5:1 C5:3 E5:2 G5:1 A5:6'
T2='D5:3 A5:2 B5:1 C6:3 B5:2 A5:1 G5:3 F5:2 E5:1 D5:6'
T3='F5:3 C6:2 Bb5:1 A5:3 G5:2 F5:1 E5:3 G5:2 A5:1 D5:6'
PA=['Dm','Dm','F','C','C','G','Am','Am'];PB=['Dm','Dm','F','F','G','Am','Dm','Dm'];PC=['F','Bb','F','Bb','C','Am','Dm','Dm']
def tema():
    b=Br(92,1);b.arp('arpa',0,['Dm','F','C','G'],6,.5,56,4,(0,2,4,5,4,2,0,2,4,6,4,2));t=24
    for k,(m,pr) in enumerate([(T1,PA),(T2,PB),(T3,PC),(T2,PB)]):
        b.mel('flauto' if k<2 else 'violini',t,m,80 if k<2 else 84);
        if k==1:b.mel('oboe',t,m,54,-12)
        if k>=2:b.mel('corno',t,m,66,-12);b.mel('flauto',t,m,56,12)
        b.acc('violini2',t,pr,3,44+k*6,3);b.bas('contrabbasso',t,pr,3,60+k*5);b.arp('arpa',t,pr,3,.5,50,4,(0,2,4,5,4,2))
        if k>=1:b.acc('coro',t,pr,3,40+k*8,4)
        if k>=2:b.perc(t,t+24,[(0,41,50),(3,41,36)],6);b.bas('timpani',t,pr[::4],12,56,2,((0,.1),))
        t+=24
    b.arp('celesta',t,['Dm','F','C','Dm'],6,.5,50,5,(0,2,4,5,4,2,0,2,4,6,4,2));b.acc('violini2',t,['Dm','F','C','Dm'],6,40,3);b.salva('tema',{'flauto':96,'violini':88,'violini2':70,'coro':78,'arpa':84,'corno':70},{'arpa':40,'flauto':70,'corno':90,'celesta':84})
def isola():
    b=Br(66,2);P=['Dm9','Am7','BbM7','F','Gm7','Dm','C','Dm'];t=0
    for g in range(3):
        b.acc('pad',t,P,4,40,3);b.arp('arpa',t,P,4,.5,46,4,(0,2,4,6,5,4,2,3))
        if g:b.mel('flauto' if g==1 else 'ocarina',t,'r:2 A5:2 G5:3 E5:1 F5:4 r:1 C5:1 F5:2 G5:3 F5:1 D5:4 E5:3 G5:1 D5:4',64);b.acc('violini',t,P,4,36,3)
        if g==2:b.mel('violoncello',t,'D3:4 E3:4 F3:4 A3:4 Bb3:4 A3:4 G3:4 D3:4',58)
        t+=32
    b.salva('isola',{'pad':62,'arpa':92,'flauto':84,'violini':60},{'arpa':44,'flauto':78},.95)
def mare_():
    b=Br(176,3);t=0
    M='D5:2 F5:1 A5:2 A5:1 G5:2 F5:1 E5:3 F5:2 G5:1 A5:2 C6:1 D6:3 A5:3 D6:2 C6:1 A5:2 G5:1 F5:2 E5:1 D5:3 E5:2 F5:1 E5:2 C5:1 D5:6'
    P=['Dm','F','C','C','F','C','Dm','Am','Dm','F','Dm','Gm','Am','C','Dm','Dm'];M2='A5:2 A5:1 Bb5:2 A5:1 G5:3 E5:3 F5:2 F5:1 G5:2 F5:1 E5:3 C5:3 D5:2 E5:1 F5:2 G5:1 A5:2 Bb5:1 C6:3 D6:2 C6:1 A5:2 G5:1 D5:6';P2=['F','Bb','C','C','Bb','F','C','Am','Bb','F','Bb','C','Dm','Am','Dm','Dm']
    for g,(m,pr,i) in enumerate([(M,P,'whistle'),(M,P,'violino'),(M2,P2,'fisa'),(M,P,'violini'),(M2,P2,'violini'),(M,P,'whistle')]):
        b.mel(i,t,m,82);
        if g in(3,4):b.mel('corno',t,m,70,-12);b.mel('whistle',t,m,56)
        b.bas('contrabbasso',t,pr,3,70,2,((0,.6),(2/3,.3)));b.acc('violini2',t,pr,3,42+g*3,3);b.arp('chitarra',t,pr,3,.5,48,3,(0,2,3,4,3,2))
        b.perc(t,t+48,[(0,41,64),(2,54,40),(3,45,48),(4.5,54,34),(5,54,42)] if g else [(0,41,40)],6);t+=48
    b.salva('mare',{'whistle':80,'violino':92,'fisa':70,'violini':92,'violini2':62,'perc':78},{'violino':76,'fisa':46},.7)
def villaggio():
    b=Br(112,4);M='G5:1 A5:.5 B5:.5 D6:1 B5:1 A5:1 G5:.5 A5:.5 E5:2 G5:1 A5:.5 B5:.5 C6:1 B5:1 A5:3 r:1 B5:1 C6:.5 D6:.5 E6:1 D6:1 B5:1 G5:.5 A5:.5 B5:2 C6:1 B5:.5 A5:.5 G5:1 F#5:1 G5:3 r:1';P=['G','Em','C','D','Em','G','Am7','G'];M2='E5:1 G5:1 B5:1.5 A5:.5 G5:1 F#5:1 E5:2 D5:1 G5:1 A5:1.5 B5:.5 A5:4 E5:1 G5:1 B5:1.5 C6:.5 D6:1 C6:1 B5:2 A5:1 B5:.5 A5:.5 G5:1 F#5:1 G5:4';P2=['Em','Em','G','D','Em','G','C','G'];t=0
    for g,(m,pr,i) in enumerate([(M,P,'recorder'),(M2,P2,'recorder'),(M,P,'violino'),(M2,P2,'dulcimer'),(M,P,'recorder')]):
        b.mel(i,t,m,76);b.arp('liuto',t,pr,4,.5,54,3,(0,4,2,4,3,4,2,4));b.bas('pizz',t,pr,4,60,2,((0,.3),(.5,.3)))
        if g>1:b.acc('violini2',t,pr,4,34,3)
        b.perc(t,t+32,[(0,41,38),(1,54,34),(1.5,54,24),(2,41,30),(3,54,36)],4);t+=32
    b.salva('villaggio',{'recorder':84,'liuto':92,'violini2':56,'perc':66},{'liuto':44,'recorder':74},.6)
def selva():
    b=Br(72,5);P=['Em9','CM7','Am9','B','Em','G','F#m7','B7'];t=0
    for g in range(3):
        b.acc('pad2',t,P,4,40,3);b.arp('celesta',t,P,4,.5,44,5,(0,2,4,5,3,2,4,1));b.bas('contrabbasso',t,P,4,48)
        if g:b.mel('clarinetto' if g==1 else 'flauto',t,'E5:3 F#5:1 G5:2 B5:2 A5:3 C6:1 B5:4 G5:3 F#5:1 D5:2 G5:2 F#5:2 E5:2 D#5:4',62);b.acc('coro',t,P,4,34+g*4,4)
        t+=32
    b.salva('selva',{'pad2':64,'celesta':80,'coro':66},{'celesta':82},.95)
def montagna():
    b=Br(60,6);P=['Bm','G','D','A','Em7','Bm','G','F#'];t=0
    for g in range(3):
        b.acc('violini',t,P,4,44+g*6,3);b.acc('coro',t,P,4,38+g*8,4);b.bas('contrabbasso',t,P,4,54)
        if g:b.mel('corno',t,'B4:3 C#5:1 D5:3 B4:1 A4:2 F#4:2 E4:4 G4:3 A4:1 B4:4 D5:2 B4:2 A#4:4',72)
        if g==2:b.mel('violini2',t,'F#5:4 G5:4 A5:4 C#6:4 B5:4 D6:4 B5:4 A#5:4',58);b.perc(t,t+32,[(0,41,56),(3,41,34)],8)
        t+=32
    b.salva('montagna',{'coro':84,'corno':84},{},1.0)
def palude():
    b=Br(84,7);P=['Cm','Ab','Fm','G','Cm','Db','Ab','G'];t=0
    for g in range(3):
        b.arp('marimba',t,P,4,1,50,3,(0,2,1,2));b.bas('fagotto',t,P,4,56,2,((0,.4),(.625,.2)));b.acc('pad',t,P,4,32,3)
        if g:b.mel('clarinetto',t,'r:1 G4:.5 Ab4:.5 G4:1 Eb4:1 C4:3 r:1 F4:1 Ab4:1 G4:.5 F4:.5 D4:1 G4:3 r:1 C5:1.5 B4:.5 C5:1 G4:1 Ab4:2 F4:2 Eb4:1 C4:1 Eb4:2 D4:3 r:1',66)
        if g==2:b.mel('ocarina',t,'C6:4 Eb6:4 C6:4 B5:4 G5:4 Ab5:4 C6:4 B5:4',44)
        b.perc(t,t+32,[(1,76,26),(2.5,77,28),(3,76,20)],4);t+=32
    b.salva('palude',{'pad':56,'clarinetto':84},{'marimba':80},.9)
def battaglia():
    b=Br(148,8);P=['Dm','Dm','Bb','C','Dm','Dm','Gm','A'];t=0
    for g in range(4):
        for k,c in enumerate(P):
            r,q=ac(c)
            for j in range(8):b.n('violini2',t+k*4+j*.5,.42,r+(q[0],q[0],q[2],q[0],q[1],q[0],q[2],q[1])[j]+48,74 if j%2==0 else 58);b.n('violoncello',t+k*4+j*.5,.42,r+36,70 if j%4==0 else 54)
        b.perc(t,t+32,[(0,41,96),(1.5,41,70),(2,45,74),(3,41,84),(3.5,43,66)],4)
        if g:b.mel('corno',t,'D4:3 A4:1 G4:2 F4:2 Bb4:3 A4:1 G4:2 E4:2 D4:3 F4:1 A4:2 D5:2 C5:2 Bb4:2 A4:4',88);b.mel('trombe',t,'D4:3 A4:1 G4:2 F4:2 Bb4:3 A4:1 G4:2 E4:2 D4:3 F4:1 A4:2 D5:2 C5:2 Bb4:2 A4:4',66+g*5)
        if g>1:b.acc('coro2',t,P,4,72,4)
        t+=32
    b.salva('battaglia',{'violini2':100,'corno':90,'coro2':74,'perc':100},{},.55,.5,2.5)
def astralba():
    b=Br(126,9);t=0;M='D5:2 F#5:1 A5:3 B5:2 A5:1 F#5:3 G5:2 A5:1 B5:3 A5:6 D6:2 C#6:1 B5:3 A5:2 F#5:1 D5:3 E5:2 F#5:1 G5:2 E5:1 D5:6';P=['D','D','G','D','Em7','G','A','A7','Bm','Bm','D','D','Em7','A7','D','D'];M2='B5:3 F#5:3 G5:2 A5:1 B5:3 C#6:3 A5:3 F#5:6 G5:3 D5:3 E5:2 F#5:1 G5:3 A5:2 B5:1 C#6:3 D6:6';P2=['Bm','Bm','G','G','A','A','F#m7','F#m7','G','G','Em7','Em7','A','A7','D','D']
    for g,(m,pr) in enumerate([(M,P),(M2,P2),(M,P),(M2,P2),(M,P)]):
        i=['celesta','flauto','violini','violini','celesta'][g];b.mel(i,t,m,80,12 if g==0 else 0);b.arp('arpa',t,pr,3,.5,48,4,(0,2,4,5,4,2))
        b.bas('contrabbasso',t,pr,3,56,2,((0,.3),));[b.acc('pizz',t+1,[c],1,38,3) for c in []];b.acc('violini2',t,pr,3,38+(6 if 1<g<4 else 0),3)
        if g in(2,3):b.mel('corno',t,m,70,-12);b.acc('coro',t,pr,3,54,4);b.mel('carillon',t,m,46,12);b.perc(t,t+48,[(0,41,44)],6)
        t+=48
    b.salva('astralba',{'celesta':92,'arpa':84,'violini':90,'violini2':66,'coro':78},{'arpa':44,'celesta':80},.9)
def jingle(n,i,txt,bpm=120,prog=None):
    b=Br(bpm,11);b.mel(i,0,txt,88)
    if prog:b.acc('violini2',0,prog,2,54,4);b.mel('carillon',0,txt,60,12)
    b.salva(n,{},{},.9,.6,2.2)
if __name__=='__main__':
    for f in(tema,isola,mare_,villaggio,selva,montagna,palude,battaglia,astralba):f()
    jingle('j_missione','arpa','D5:.33 F#5:.33 A5:.34 D6:1 A5:.5 F#6:1.5',130,['D','D']);jingle('j_incantesimo','celesta','D5:.25 E5:.25 G5:.25 A5:.25 B5:.25 D6:.25 G6:1.5',130,['G','D'])
