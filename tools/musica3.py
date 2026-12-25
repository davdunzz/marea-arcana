"""Libro Terzo. Il Tema della Marea, qui, e' una melodia che nessuno si ricorda piu' tutta: si interrompe sempre un po' piu' avanti.
Il salto con cui comincia (re-la) e' il nome del mare."""
import sys
from musica import *
IST.update(vetro=92,cristallo=98,campane=14,tremolo=44,ottoni=61,tuba=58,taiko=116,voce=54,mandola=25,ance=22,violoncelli=42)
def isole():
    b=Br(60,31);PR=['Dm9','Am7','BbM7','F','Gm7','Dm9','Am7','Dm9'];t=0
    F=['D5:3 A5:5 r:4','D5:3 A5:2 G5:3 r:4','D5:3 A5:2 G5:1 F5:4 r:2','D5:3 A5:2 G5:1 F5:3 E5:2 D5:4 r:9']
    b.acc('pad',0,PR*3,6,34,3);b.arp('arpa',0,PR[:4],6,1,40,4,(0,2,4,3,5,2));t=12
    for k,f in enumerate(F):b.mel(['recorder','viella','recorder','flauto'][k],t,f,70);b.mel('celesta',t+8,'A5:1 D6:3',34);t+=16 if k<3 else 24
    b.arp('dulcimer',60,PR[2:]+PR[:2],6,1.5,38,4,(0,3,1,4));b.bas('contrabbasso',24,PR*2,6,44)
    b.mel('violoncello',84,'D3:3 A3:5 r:2 G3:2 F3:3 E3:2 D3:5',58);b.mel('recorder',112,'D5:3 A5:7',58);b.acc('coro2',96,['Dm','C','Bb','Dm'],6,30,4)
    r=random.Random(8)
    for i in range(22):b.n('vetro',r.uniform(4,130),4,r.choice([62,69,74,76,81]),r.randint(20,34))
    b.salva('isole',{'pad':76,'arpa':74,'recorder':88,'viella':70,'flauto':84,'celesta':62,'dulcimer':54,'violoncello':84,'contrabbasso':74,'coro2':56,'vetro':52},{'arpa':44,'dulcimer':90,'recorder':58,'violoncello':76},rev=.95,coda=6)
def bonaccia():
    b=Br(50,32)
    for i in range(14):b.n('contrabbasso',i*6,6.6,[26,26,27,26][i%4],44);b.n('vetro',i*6+1.5,5,[62,63,62,57][i%4],34)
    b.acc('voce',12,['Dm','Eb','Dm','Dm'],9,24,3);b.mel('cristallo',9,'D6:4 r:8 A5:4 r:7 Eb6:3 D6:6 r:9 A5:3 Bb5:5 r:8 D6:8',36);b.mel('violoncello',30,'D2:8 r:4 Eb2:6 D2:10',44)
    r=random.Random(3)
    for i in range(16):b.n('vibra',r.uniform(6,80),5,r.choice([74,75,81,86,87]),r.randint(18,30))
    for i in(20,47,71):b.n('timpani',i,3,26,30)
    b.salva('bonaccia',{'contrabbasso':92,'vetro':72,'voce':48,'cristallo':58,'violoncello':70,'vibra':50,'timpani':80},{'cristallo':96,'vibra':30},rev=1.0,coda=7)
def altomare():
    # sott'acqua: un valzer di campane che la citta' balla ancora
    b=Br(80,33);P1=['Dm','Bb','F','C','Dm','Gm','A','Dm'];P2=['F','C','Bb','F','Gm','Dm','A','Dm'];M='D5:2 A5:1 A5:3 G5:2 F5:1 E5:3 F5:2 D5:1 Bb4:2 D5:1 C#5:3 D5:3';M2='A5:2 C6:1 C6:2 G5:1 Bb5:2 A5:1 F5:3 G5:2 Bb5:1 A5:2 F5:1 E5:2 C#5:1 D5:3';t=0
    b.mel('campane',0,'D4:3 A4:3 F4:3 D4:3',44);t=12
    for k in range(3):
        for pr,m in((P1,M),(P2,M2)):
            b.mel(['cristallo','celesta','carillon'][k],t,m,58);b.acc('pad',t,pr,3,30+k*4,3)
            if k:b.mel('coro2' if k==1 else 'flauto',t,m,42 if k==1 else 60,-12 if k==1 else 0);b.arp('arpa',t,pr,3,.5,38,4,(0,2,4,5,4,2))
            for i,c in enumerate(pr):r_,q=ac(c);b.n('vibra',t+i*3,3,r_+48,34);[b.n('vibra',t+i*3+z,1.2,r_+q[z]+60,24) for z in(1,2)]
            t+=24
        b.n('campane',t-3,5,62,36)
    b.mel('campane',t,'D4:3 A4:3 D4:6',42);b.salva('altomare',{'cristallo':70,'celesta':80,'carillon':74,'pad':66,'coro2':56,'flauto':70,'arpa':66,'vibra':66,'campane':64},{'cristallo':50,'arpa':90,'vibra':40},rev=1.0,coda=6)
def muta():
    # 7/8: il mare che inciampa
    b=Br(168,34);t=0;O=[38,38,45,38,39,38,44];U=['Dm','Dm','Eb','Dm','Bb','Gm','Eb','A']
    def ost(t,n,v,oct_=0,al=0):
        for k in range(n):
            tr=[0,0,1,0,-4,5,1,-5][k%8] if al else 0
            for i,x in enumerate(O):b.n('contrabbasso',t+k*3.5+i*.5,.45,x+tr+oct_,v+(14 if i in(0,3,5) else 0));b.n('violoncello',t+k*3.5+i*.5,.45,x+tr+12,v-6+(12 if i in(0,3,5) else 0))
        return t+n*3.5
    def tam(t,n,v):
        for k in range(n):
            for i,q in((0,1),(1.5,.7),(2.5,.85),(3.0,.4)):b.n('taiko',t+k*3.5+i,.6,45 if i else 38,int(v*q));b.n('perc',t+k*3.5+i,.2,41 if i else 36,int(v*q*.9))
            if k%4==0:b.n('perc',t+k*3.5,1,49,int(v*.55))
    e=ost(0,4,58);tam(7,2,60);t=e
    A='D4:3.5 A4:3.5 G4:2 F4:1.5 Eb4:3.5 D4:2 F4:1.5 G4:3.5 Eb4:3.5 C#4:3.5';B2='D5:2 Eb5:1.5 D5:2 A4:1.5 Bb4:2 A4:1.5 G4:3.5 F4:2 G4:1.5 Bb4:3.5 A4:7'
    for k in range(3):
        ost(t,8,62+k*4,0,1);tam(t,8,74+k*6);b.mel('ottoni',t,A,78+k*4);b.mel('corno',t,A,74,-12);b.acc('tremolo',t,U,3.5,46+k*5,4)
        if k:b.acc('coro',t,U,3.5,60+k*8,4)
        t+=28;ost(t,8,64+k*4,0,1);tam(t,8,78+k*6);b.mel('violini',t,B2,82+k*3);b.mel('ottoni',t,B2,62+k*4,-12);b.acc('coro',t,U,3.5,56+k*8,4)
        for i in range(0,28,1):b.n('violini2',t+i,.4,[74,75,74,69,70,69,67][i%7]-(0 if k<2 else -0),44+k*4)
        t+=28
        if k==1:   # il mare trattiene il fiato, e prova a dire il suo nome
            b.mel('voce',t,'D4:7 A4:7 D4:3.5 A4:3.5 G4:3.5 r:3.5',60);b.n('contrabbasso',t,14,26,50);b.n('contrabbasso',t+14,14,26,50);b.mel('vetro',t,'D5:7 A5:7 D5:7 A5:7',44);tam(t+21,2,56);t+=28
    b.n('contrabbasso',t,4,26,96);b.n('ottoni',t,3,50,90);b.n('ottoni',t,3,57,86);b.n('perc',t,2,49,90);b.n('taiko',t,2,36,100);b.salva('muta',{'contrabbasso':98,'violoncello':84,'ottoni':78,'corno':78,'tremolo':66,'coro':88,'violini':86,'violini2':62,'taiko':96,'voce':70,'vetro':66,'perc':74},{'violini':44,'ottoni':84,'corno':94,'violini2':30},rev=.7,coda=4)
def dondola():
    # una ninna nanna per un'isola
    b=Br(66,35);PR=['F','F','Bb','F','Dm','Gm','C','F'];M='C5:1.5 A4:.5 G4:1 C5:1.5 A4:.5 G4:1 D5:1 Bb4:1 G4:1 A4:3 F4:1.5 A4:.5 D5:1 D5:1 C5:1 Bb4:1 G4:2 E4:1 F4:3';t=0
    b.arp('carillon',0,['F','Bb'],3,.5,44,5,(0,1,2,3,2,1));t=6
    for k in range(3):
        b.mel(['carillon','ocarina','violini'][k],t,M,[62,72,74][k],12 if k==0 else 0);b.acc('pad',t,PR,3,32+k*6,3);b.bas('violoncello',t,PR,3,48+k*4,2)
        if k:b.arp('arpa',t,PR,3,.5,42,4,(0,2,4,5,4,2));b.mel('carillon',t,M,40,12)
        if k==2:b.acc('coro',t,PR,3,42,4);b.mel('corno',t,M,56,-12)
        t+=24
    b.arp('carillon',t,['F','Bb','F'],3,.5,40,5,(0,1,2,3,2,1));b.salva('dondola',{'carillon':84,'ocarina':80,'violini':82,'pad':70,'violoncello':82,'arpa':74,'coro':66,'corno':66},{'carillon':58,'arpa':88},rev=.95,coda=5)
def festa3():
    # saltarello: tutti i nomi insieme
    b=Br(176,36);PA=['D','D','G','D','A','A','G','A'];PB=['Bm','F#m','G','D','Em','A','D','D'];M1='D5:1 F#5:.5 A5:1 F#5:.5 D6:1.5 A5:1.5 B5:1 A5:.5 G5:1 B5:.5 A5:1.5 F#5:1.5 E5:1 F#5:.5 G5:1 E5:.5 C#5:1.5 A4:1.5 B4:1 D5:.5 G5:1 F#5:.5 E5:3'.replace('D5:1 F#5:.5','D5:1 F#5:.5');M2='B5:1 C#6:.5 D6:1 B5:.5 A5:1.5 F#5:1.5 G5:1 A5:.5 B5:1 G5:.5 F#5:3 E5:1 F#5:.5 G5:1 B5:.5 A5:1 G5:.5 E5:1 C#5:.5 D5:1.5 A5:1.5 D5:3';t=0
    def base(t,pr,v):
        for i,c in enumerate(pr):
            r,q=ac(c);b.n('contrabbasso',t+i*3,1.2,r+36-(12 if r>7 else 0),v+14);b.n('contrabbasso',t+i*3+1.5,1.2,r+q[2]+36-(12 if r+q[2]>9 else 0),v+6)
            for z in(0,1,1.5,2.5):[b.n('mandola',t+i*3+z,.5,r+x+60-(12 if r>7 else 0),v-(0 if z in(0,1.5) else 10)) for x in q]
        b.perc(t,t+len(pr)*3,[(0,54,46),(.5,54,22),(1,54,30),(1.5,54,42),(2,54,22),(2.5,54,30)],3);b.perc(t,t+len(pr)*3,[(0,41,46),(1.5,41,34)],3)
    base(0,PA[:4],52);t=12
    for k in range(3):
        for m,pr in((M1,PA),(M1,PA),(M2,PB),(M2,PB)):
            i=['fisa','flauto','violino'][(k+(m==M2))%3];b.mel(i,t,m,82)
            if k:b.mel('fisa' if i!='fisa' else 'clarinetto',t,m,62,-12 if i!='fisa' else 0)
            if k==2:b.mel('flauto',t,m,58,12);b.acc('violini2',t,pr,3,44,4)
            base(t,pr,54+k*3);t+=24
    [b.n('mandola',t,1.5,x,84) for x in(62,66,69,74)];b.n('contrabbasso',t,1.5,38,90);b.n('fisa',t,1.5,74,80);b.salva('festa3',{'fisa':80,'flauto':88,'violino':88,'clarinetto':78,'mandola':78,'contrabbasso':92,'violini2':62,'perc':72},{'fisa':46,'flauto':80,'violino':90,'mandola':34},rev=.6,coda=3)
def finale3():
    # il tema, per la prima volta, tutto intero e in maggiore
    b=Br(78,37);A=['D','A','Bm','G','D','Em','A','A'];C=['D','A','Bm','F#m','G','D','A','D'];D_=['G','A','F#m','Bm','G','A','D','D']
    M1='D5:3 A5:2 G5:1 F#5:3 E5:2 D5:1 C#5:3 E5:2 G5:1 A5:6';M2='D5:3 A5:2 B5:1 C#6:3 B5:2 A5:1 G5:3 F#5:2 E5:1 D5:6';M3='B5:3 D6:2 C#6:1 A5:3 C#6:2 B5:1 G5:3 B5:2 E5:1 F#5:2 A5:1 D6:3';t=0
    b.mel('recorder',0,'D5:3 A5:9',66);b.acc('pad',0,['D','G'],6,34,3);t=12
    b.mel('recorder',t,M1,76);b.arp('arpa',t,A,3,.5,44,4,(0,2,4,5,4,2));b.acc('pad',t,A,3,36,3);t+=24
    b.mel('violoncello',t,M2,82,-24);b.mel('flauto',t,M2,58);b.arp('arpa',t,C,3,.5,48,4,(0,2,4,5,4,2));b.acc('violini2',t,C,3,46,3);b.bas('contrabbasso',t,C,3,58);t+=24
    b.mel('violini',t,M3,88);b.mel('corno',t,M3,72,-12);b.arp('arpa',t,D_,3,.5,52,4,(0,2,4,5,4,2));b.acc('coro',t,D_,3,60,4);b.acc('violini2',t,D_,3,54,3);b.bas('contrabbasso',t,D_,3,68);b.bas('timpani',t,D_[::2],6,60,2,((0,.1),));t+=24
    b.mel('violini',t,M2,96);b.mel('flauto',t,M2,76,12);b.mel('ottoni',t,M2,74,-12);b.acc('coro',t,C,3,78,4);b.arp('arpa',t,C,3,.5,58,4,(0,2,4,5,4,2));b.acc('violini2',t,C,3,62,3);b.bas('contrabbasso',t,C,3,76);b.perc(t,t+24,[(0,49,44)],12);b.bas('timpani',t,C[::2],6,70,2,((0,.1),(.5,.1)));b.mel('campane',t,'D4:12 A4:6 D4:6',58);t+=24
    b.mel('recorder',t,'D5:3 A5:2 G5:1 F#5:3 E5:3 D5:9',66);b.arp('celesta',t,['D','A','G','D','D','D','D'],3,.5,38,5,(0,1,2,3,2,1));b.acc('pad',t,['D','A','G','D'],6 if 0 else 4.5,34,3);b.mel('carillon',t+15,'D5:1.5 A5:6',52);b.salva('finale3',{'recorder':88,'pad':70,'arpa':82,'violoncello':92,'flauto':78,'violini2':70,'contrabbasso':92,'violini':94,'corno':80,'coro':88,'timpani':84,'ottoni':74,'campane':66,'celesta':66,'carillon':72},{'arpa':42,'flauto':82,'corno':92,'violoncello':70},rev=.9,coda=6)
if __name__=='__main__':
    for k in sys.argv[1:] or ['isole','bonaccia','altomare','muta','dondola','festa3','finale3']:globals()[k]()
