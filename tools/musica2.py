"""Libro Secondo: la scuola di giorno, la cripta, il Primo Silente, la Festa delle Lanterne. Il Tema della Marea torna ogni volta, travestito."""
import sys
from musica import *
def scuola():
    # 6/8 allegro: pizzicati, fagotto che inciampa, clarinetto e celesta
    b=Br(118,21);A1=['F','C','Dm','Bb','F','C','Bb','F'];A2=['Dm','Am','Bb','F','Gm','C','F','F'];M1='C5:1 F5:1 A5:1 G5:2 E5:1 F5:2 D5:1 D5:3 C5:1 F5:1 A5:1 G5:1 A5:1 Bb5:1 A5:2 G5:1 F5:3';M2='A5:2 F5:1 E5:2 C5:1 D5:1 E5:1 F5:1 A5:3 Bb5:2 G5:1 E5:2 C5:1 F5:3 r:3';M3='D5:3 A5:2 G5:1 F5:3 E5:2 D5:1 C5:3 E5:2 G5:1 A5:6'
    def base(t,pr,v=54):
        for c in pr:
            r,q=ac(c);b.n('fagotto',t,.8,r+36+(12 if r<5 else 0),v+12);b.n('pizz',t+1,.5,r+q[1]+60-(12 if r>7 else 0),v);b.n('pizz',t+2,.5,r+q[2]+60-(12 if r>7 else 0),v-4);b.n('contrabbasso',t,1.4,r+36-(12 if r>7 else 0)+0,v);t+=3
        return t
    t=base(0,['F','C','F','C'])
    for k in range(3):
        b.mel('clarinetto' if k!=1 else 'flauto',t,M1,78);t0=t;t=base(t,A1)
        if k:b.mel('celesta',t0,M1,50,12)
        b.mel('flauto' if k!=1 else 'clarinetto',t,M2,76);t0=t;t=base(t,A2)
        if k==1:b.mel('violini',t,M3,66);b.mel('oboe',t,M3,58);b.acc('violini2',t,PA,3,42,3);b.arp('arpa',t,PA,3,.5,46,4,(0,2,4,5,4,2));base(t,PA,44);t+=24
        if k==2:b.acc('violini2',t0-24,A1+A2,3,40,4)
        b.perc(t-24,t,[(0,54,26),(1.5,54,18)],3)
    b.arp('celesta',t,['F','C','Bb','F'],3,.5,52,5,(0,1,2,3,4,5));b.acc('violini2',t,['F','C','Bb','F'],3,38,3);b.salva('scuola',{'clarinetto':92,'flauto':90,'fagotto':88,'pizz':96,'celesta':80,'violini2':60,'violini':80,'contrabbasso':78},{'clarinetto':50,'flauto':76,'fagotto':84,'pizz':44,'celesta':96},rev=.6)
def cripta():
    # il tema, lentissimo, come sentito da sotto una porta
    b=Br(56,22);t=0
    for i in range(28):b.n('contrabbasso',i*4,4.4,26 if i%4<2 else (24 if i%4==2 else 21),50);b.n('violoncello',i*4,4.4,38 if i%4<2 else (36 if i%4==2 else 33),42)
    b.mel('celesta',4,'D5:3 A5:2 G5:1 F5:3 E5:2 D5:1 C5:3 E5:2 G5:1 A5:8',60);b.mel('coro2',28,'D4:4 F4:4 E4:4 C4:4 D4:8',46);b.mel('viella',36,'A4:4 G4:2 F4:2 E4:4 D4:4',52)
    b.mel('carillon',52,'A5:2 D6:2 C6:1 A5:3 G5:2 F5:2 E5:4 r:4 F5:2 E5:2 D5:6',52);b.acc('pad',48,['Dm','Dm','F','C','Bb','Am','Dm','Dm'],4,34,3);b.mel('flauto',80,'D5:3 A5:2 B5:1 C6:4 B5:2 A5:2 G5:6 F5:2 E5:2 D5:8',50);b.acc('coro',80,['Dm','F','C','Am','Dm','Bb','Am','Dm'],4,38,4)
    r=random.Random(5)
    for i in range(26):b.n('vibra',r.uniform(2,108),3,r.choice([74,77,81,86,88,93]),r.randint(26,42))
    for i in(16,44,72,100):b.n('timpani',i,2,38,40);b.n('timpani',i+.5,2,38,28)
    b.salva('cripta',{'contrabbasso':96,'violoncello':84,'celesta':86,'coro2':80,'viella':66,'carillon':80,'pad':80,'vibra':60,'flauto':74,'coro':78},{'celesta':80,'carillon':44,'vibra':100,'viella':34},rev=.95,coda=6)
def aurelio():
    # valzer in re minore: qualcuno che balla da solo da quarant'anni
    b=Br(176,23);P1=['Dm','Dm','Gm','Dm','Bb','Gm','A','A7'.replace('A7','A')];P2=['Bb','F','C','Dm','Gm','Dm','A','Dm'];M1='D5:2 A5:1 A5:2 G5:1 Bb5:2 A5:1 F5:3 D5:2 F5:1 G5:2 Bb5:1 A5:3 C#5:3';M2='D6:2 Bb5:1 A5:2 F5:1 G5:2 E5:1 D5:3 G5:2 Bb5:1 A5:2 F5:1 E5:1 F5:1 C#5:1 D5:3'
    def val(t,pr,v,pes):
        for c in pr:
            r,q=ac(c);b.n('contrabbasso',t,1.0,r+36-(12 if r>7 else 0),v+14)
            for z in(1,2):[b.n('pizz' if not pes else 'violini2',t+z,.6,r+x+60-(12 if r>7 else 0),v) for x in q]
            if pes:b.n('trombe',t,2.4,r+48-(12 if r>7 else 0),v-6)
            t+=3
        return t
    t=val(0,P1[:4],52,False)
    for k in range(4):
        pes=k>=1;b.mel(['violino','violini','violini','violini'][k],t,M1,84);b.mel('oboe' if k<2 else 'corno',t,M1,62,0 if k<2 else -12);t0=t;t=val(t,P1,54+k*4,pes);b.mel(['violino','violini','violini','violini'][k],t,M2,86);
        if k>=1:b.acc('coro',t0,P1+P2,3,50+k*7,4);b.perc(t0,t0+48,[(0,36,70),(0,41,60),(1,41,30),(2,41,34)],3)
        if k>=2:b.mel('flauto',t0,M1,60,12);b.mel('flauto',t,M2,60,12);b.arp('arpa',t0,P1+P2,3,.5,48,4,(0,2,4,5,4,2))
        if k==3:b.mel('trombe',t,M2,70,-12);b.perc(t0,t0+48,[(0,49,38)],24)
        t=val(t,P2,56+k*4,pes)
        if k==1:
            b.mel('celesta',t,'D5:3 A5:2 G5:1 F5:3 E5:2 D5:1 C5:3 E5:2 G5:1 A5:6',72);b.mel('coro2',t,'D4:6 F4:6 E4:6 A4:6',44);[b.n('contrabbasso',t+i*6,5.8,26,50) for i in range(4)];t+=24
    b.mel('violini',t,'D6:3 A5:3 F5:3 D5:6',80);b.acc('coro',t,['Dm','Dm','A','Dm','Dm'],3,60,4);b.n('timpani',t+12,3,38,80);b.salva('aurelio',{'violini':92,'violino':96,'violini2':70,'coro':90,'trombe':66,'contrabbasso':96,'corno':76,'pizz':90,'timpani':90,'perc':92,'celesta':88,'flauto':74},{'violini':44,'corno':92,'trombe':80,'arpa':34,'celesta':84},rev=.75)
def festa():
    # le lanterne: il tema in maggiore, campanelle e coro
    b=Br(88,24);PA=['D','A','Bm','G','D','G','A','D'];PB=['G','D','Em','Bm','G','A','D','D'];M1='D5:1.5 A5:1 G5:.5 F#5:1.5 E5:1 D5:.5 B4:1.5 D5:1 F#5:.5 A5:3 D5:1.5 A5:1 B5:.5 D6:1.5 B5:1 A5:.5 G5:1.5 F#5:1 E5:.5 D5:3';M2='B5:1.5 D6:1 B5:.5 A5:1.5 F#5:1 D5:.5 G5:1.5 F#5:1 E5:.5 F#5:3 G5:1.5 B5:1 D6:.5 E6:1.5 C#6:1 A5:.5 D6:3 D6:3';t=0
    b.arp('carillon',0,['D','G','D','A'],3,.5,56,5,(0,1,2,3,4,2));t=12
    for k in range(3):
        b.mel('flauto' if k==0 else 'violini',t,M1,78);b.arp('arpa',t,PA,3,.5,50,4,(0,2,4,5,4,2));b.acc('violini2',t,PA,3,42+k*5,3);b.bas('contrabbasso',t,PA,3,56);
        if k:b.acc('coro',t,PA,3,46+k*6,4);b.mel('carillon',t,M1,46,12);b.perc(t,t+24,[(0,54,24),(1.5,54,20)],3)
        t+=24;b.mel('clarinetto' if k==0 else 'corno',t,M2,72,0 if k==0 else -12);b.mel('violini',t,M2,70 if k else 50);b.arp('arpa',t,PB,3,.5,50,4,(0,2,4,5,4,2));b.acc('violini2',t,PB,3,44+k*5,3);b.bas('contrabbasso',t,PB,3,58)
        if k:b.acc('coro',t,PB,3,50+k*6,4);b.bas('timpani',t,PB[::4],12,50,2,((0,.1),))
        t+=24
    b.arp('celesta',t,['D','G','A','D'],3,.5,54,5,(0,1,2,3,4,5));b.acc('coro',t,['D','G','A','D'],3,44,4);b.n('campane' if 'campane' in IST else 'vibra',t+12,6,74,60);b.salva('festa',{'flauto':94,'violini':88,'coro':82,'carillon':84,'arpa':84,'corno':72,'violini2':66,'clarinetto':88},{'arpa':40,'carillon':88,'flauto':72,'corno':94},rev=.8,coda=5)
if __name__=='__main__':
    for k in sys.argv[1:] or ['scuola','cripta','aurelio','festa']:globals()[k]()
