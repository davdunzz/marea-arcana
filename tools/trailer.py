"""Il filmato di presentazione: musica scritta apposta sui tagli, cartelli, montaggio.
   python3 tools/trailer.py musica|cartelli|monta      (le riprese arrivano da test/trailer.tscn, registrate con --write-movie)"""
import sys,os,subprocess,json,re
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from musica import *
IST.update(vetro=92,campane=14,tremolo=44,ottoni=61,tuba=58,taiko=116,violoncelli=42)
BPM=108;BAR=3*60/BPM;D_='/home/claude/lavoro/trailer/'
def musica():
    b=Br(BPM,71);PA_=['Dm','Dm','F','C','C','G','Am','Am']
    # il mare di notte
    b.acc('pad',0,['Dm','Bb','Dm'],6,44,3);b.bas('contrabbasso',0,['Dm','Bb','Dm'],6,58,1);b.arp('arpa',3,['Dm','Dm','Bb','Bb'],3,.5,44,4,(0,2,4,5,4,2));b.mel('recorder',6,'D5:3 A5:4 r:2',66);b.bas('timpani',0,['Dm'],3,70,2,((0,.3),));b.n('perc',0,.4,35,84);b.mel('vetro',9,'D6:3 A5:3',40)
    # la mano ricorda: il tema si apre, un leggio alla volta
    t=15;b.mel('flauto',t,T1,78);b.mel('violini',t+12,' '.join(T1.split()[6:]),60);b.arp('arpa',t,PA_,3,.5,54,4,(0,2,4,5,4,2))
    for k,c in enumerate(PA_):b.acc('violini2',t+k*3,[c],3,40+k*4,3)
    b.bas('contrabbasso',t,PA_,3,62);b.mel('corno',t+12,'C4:3 B3:3 C4:3 E4:3',56);b.bas('timpani',t+12,['C','Am'],6,54,2,((0,.1),))
    # le stanze della scuola, il volo: sale
    t=39;P3=['F','Bb','F','Bb','C'];M3='F5:3 C6:2 Bb5:1 A5:3 G5:2 F5:1 E5:1 G5:1 A5:1';b.mel('violini',t,M3,86);b.mel('flauto',t,M3,64,12);b.mel('celesta',t,M3,60,12);b.arp('arpa',t,P3,3,.5,58,4,(0,2,4,5,4,2));b.acc('coro',t,P3,3,56,4);b.acc('violini2',t,P3,3,58,3);b.bas('contrabbasso',t,P3,3,72)
    for k in range(24):b.n('perc',t+9+k*.25,.2,38,26+k*3.4)
    for k in range(6):b.n('perc',t+12+k*.5,.3,41,50+k*9)
    # gli incantesimi, le creature: archi stretti, tamburi, corni
    t=54;PB_=['Dm','Dm','Bb','C','Dm','F','Gm','A','Bb','C','A'];H='D4:2 A4:1 G4:2 F4:1 Bb4:2 A4:1 G4:2 E4:1 D4:2 F4:1 A4:3 D5:2 C5:1 Bb4:1 A4:1 G4:1 Bb4:2 D5:1 C5:2 E5:1 A4:3'
    for k,c in enumerate(PB_):
        r,q=ac(c)
        for j in range(12):b.n('violini2',t+k*3+j*.25,.22,r+(q[0],q[2],q[0],q[1],q[0],q[2],q[0],q[1],q[0],q[2],q[1],q[2])[j]+(48 if r<8 else 36)+12*(j%4==3 and k>5),(84 if j%4==0 else 62)+k)
        for j in range(6):b.n('violoncelli',t+k*3+j*.5,.4,r+36-(12 if r>7 else 0),84 if j%2==0 else 64)
        b.acc('coro',t+k*3,[c],3,58+k*4,4);b.n('contrabbasso',t+k*3,2.6,r+24+(12 if r<3 else 0),76)
    b.mel('ottoni',t,H,84);b.mel('corno',t,H,92);b.mel('ottoni',t+12,' '.join(H.split()[8:]),74)
    b.perc(t,t+33,[(0,41,112),(0,35,104),(1,41,70),(1.5,43,88),(2,41,96),(2.5,45,78),(2.75,45,66)],3);b.perc(t,t+33,[(0,49,64)],6);b.bas('timpani',t,PB_,3,84,2,((0,.1),(.667,.1)))
    # l'occhio: tutto si ferma
    t=87;b.n('perc',t,.6,35,120);b.n('perc',t,.6,41,118);b.n('violoncelli',t,2.8,38,92);b.n('contrabbasso',t,2.8,26,86);b.mel('vetro',t+.5,'D6:2.4',50);b.acc('violini2',t+1,['A7'],2,46,4)
    for k in range(8):b.n('perc',t+2+k*.125,.15,38,46+k*9)
    # si accendono le luci: maggiore, tutti
    t=90;PC_=['D','A','Bm','F#m','G','A','D','D'];M2='D5:3 A5:2 B5:1 C#6:3 B5:2 A5:1 G5:3 F#5:2 E5:1 D5:6'
    b.mel('violini',t,M2,102);b.mel('flauto',t,M2,82,12);b.mel('ottoni',t,M2,88,-12);b.mel('corno',t,M2,84,-12);b.acc('coro',t,PC_,3,88,4);b.acc('coro',t,PC_,3,66,3);b.arp('arpa',t,PC_,3,.5,66,4,(0,2,4,5,4,2));b.acc('violini2',t,PC_,3,74,3);b.bas('contrabbasso',t,PC_,3,88);b.bas('timpani',t,PC_[:7],3,88,2,((0,.1),(.667,.08)));b.mel('campane',t,'D4:6 B3:6 G3:6 D4:6',76);b.perc(t,t+18,[(0,41,96),(0,49,58),(2,41,70)],3);b.n('perc',t+18,.6,49,104);b.n('perc',t+18,.6,35,116);b.n('perc',t+18,.6,41,112)
    t=114;b.mel('recorder',t,'D5:1.5 A5:5',64);b.arp('celesta',t-3,['D','D','D'],3,.5,44,5,(0,1,2,3,2,1));b.acc('pad',t-6,['D','D'],6,48,3)
    b.salva('trailer',{'recorder':88,'pad':74,'arpa':80,'violini':96,'violini2':84,'violoncelli':92,'corno':92,'ottoni':86,'coro':92,'contrabbasso':96,'timpani':96,'campane':70,'celesta':70,'vetro':60,'perc':104},{'arpa':42,'flauto':80,'corno':92,'violoncelli':74},rev=.85,gain=.5,coda=5)
    # niente livellatore: il piano resta piano e il forte arriva forte
    os.remove(O+'m_trailer.ogg');w=B+'trailer.wav';r=subprocess.run(['ffmpeg','-hide_banner','-i',w,'-t','71','-af','ebur128','-f','null','-'],capture_output=True,text=True).stderr;I=float(re.findall(r'I:\s+(-?[\d.]+) LUFS',r)[-1])
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',w,'-t','71','-af',f'highpass=f=28,volume={-14.5-I:.2f}dB,alimiter=limit=0.89:attack=4:release=120,afade=t=in:d=0.4,afade=t=out:st=67:d=4','-ar','48000',D_+'musica.wav']);print('battuta',round(BAR,4),'volume di partenza',I)
# ---------- i tagli: girato, numero del piano, da che secondo del piano, quante battute
TAGLI=[('i1',0,1.4,3),('i1',1,1.2,2),('i2',0,.25,2),('c1',0,.4,2),('c1',1,.9,2),('c1',2,.8,2),('b2a',0,.5,1),('b2b',0,.5,1),('b2c',0,.5,1),('c3',0,.7,2),('c2a',0,.25,1),('c2a',1,.3,1),('c2',0,.3,1),('s1',0,.35,1),('c3',2,.35,1),('s1',1,.5,1),('a1',0,.5,2),('a1',1,.6,1),('a3',1,.4,2),('a3',2,.2,1),('c3',4,1.0,1.5),('a1',4,3.2,1.5),('c3',1,0.,2),('a2',0,0.,4.5)]
# la luce di qualche piano: un po' piu' di contrasto dove c'e' foschia, un filo d'ombra in meno di notte
LUCE={('c1',0):'contrast=1.08:saturation=1.12',('c1',1):'contrast=1.13:saturation=1.16:gamma=0.97',('c1',2):'contrast=1.08:saturation=1.10',('a1',0):'contrast=1.18:saturation=1.22:gamma=0.93',('c3',1):'contrast=1.06:saturation=1.10',('c3',4):'contrast=1.04:saturation=1.05:gamma=1.10',('a1',1):'contrast=1.05:saturation=1.08:gamma=1.08',('a2',0):'contrast=1.12:saturation=1.45:gamma=0.68'}
FRASI=[(.95,3.6,'Una notte il mare si è preso il tuo nome.'),(5.6,2.6,'E tutto il resto.'),(8.6,3.0,'Le tue mani, però, ricordano la magia.'),(13.7,2.8,'C’è un mondo, oltre la tempesta.'),(18.6,2.9,'E una scuola che ti aspettava.'),(30.2,1.6,'Nove incantesimi.'),(31.9,1.6,'Dieci modi di unirli.'),(36.9,2.9,'Creature che hanno un nome.'),(40.2,2.9,'Isole che l’hanno perso.'),(45.2,2.9,'E un mare che non risponde più.'),(50.6,4.0,'Tre libri. Una storia sola.'),(55.2,2.9,'E il mago lo scegli tu.')]
FPS=24
def _ft(n,s):
    from PIL import ImageFont;return ImageFont.truetype('/home/claude/marea-arcana/assets/fonts/%s.ttf'%n,s)
def _scritta(W,H,righe,ombra=10):
    """righe: [(testo, carattere, grandezza, colore, y del centro)] in frazioni di altezza"""
    from PIL import Image,ImageDraw,ImageFilter
    im=Image.new('RGBA',(W,H),(0,0,0,0));om=Image.new('L',(W,H),0);d=ImageDraw.Draw(im);o=ImageDraw.Draw(om)
    for t,f,g,c,y in righe:
        F=_ft(f,int(H*g));o.text((W/2,H*y),t,font=F,fill=255,anchor='mm',stroke_width=max(1,H//360))
    b=om.filter(ImageFilter.GaussianBlur(H/ombra/10));b2=om.filter(ImageFilter.GaussianBlur(H/220));a=np.clip(np.asarray(b,float)*1.35+np.asarray(b2,float)*.75,0,215).astype('u1');im.paste((4,7,16,255),(0,0),Image.fromarray(a));im.putalpha(Image.fromarray(a))
    for t,f,g,c,y in righe:d.text((W/2,H*y),t,font=_ft(f,int(H*g)),fill=c,anchor='mm')
    return im
def cartelli(W=1920,H=1080):
    os.makedirs(D_+'c',exist_ok=True);L=[]
    for k,(t,d,x) in enumerate(FRASI):_scritta(W,H,[(x,'Alegreya-Italic',.062,(250,246,236,255),.835)]).save(D_+f'c/{k:02d}.png');L.append((D_+f'c/{k:02d}.png',t,d))
    T=sum(b for *_,b in TAGLI[:-1])*BAR
    _scritta(W,H,[('Marea Arcana','IMFell',.215,(255,243,214,255),.40)],8).save(D_+'c/t1.png');L.append((D_+'c/t1.png',T+.15,6.9))
    _scritta(W,H,[('Gratis, per Windows','Alegreya',.058,(240,196,108,255),.565)]).save(D_+'c/t2.png');L.append((D_+'c/t2.png',T+1.55,5.5))
    _scritta(W,H,[('github.com/davdunzz/marea-arcana','Alegreya',.036,(250,246,236,255),.655)]).save(D_+'c/t3.png');L.append((D_+'c/t3.png',T+2.4,4.65));return L
def monta(dove='/tmp/t/',W=1920,H=1080,uscita=None):
    uscita=uscita or D_+'Marea Arcana - trailer.mp4';os.makedirs(D_+'s',exist_ok=True);piani={};lista=[];tt=0.;fr=0
    for f in set(a for a,*_ in TAGLI):piani[f]=[(int(x.split()[1]),float(x.split()[2])) for x in open(dove+f'g_{f}.log') if x.startswith('PIANO')]
    for k,(f,n,da,b) in enumerate(TAGLI):
        tt+=b*BAR;q=round(tt*FPS)-fr;fr+=q;inizio=piani[f][n][0]/FPS+da+2/FPS;ex='' if (f,n)!=TAGLI[0][:2] else ',fade=t=in:st=0:d=1.1'
        if n+1<len(piani[f]):assert inizio+q/FPS<=piani[f][n+1][0]/FPS+.05,(f,n,inizio+q/FPS,piani[f][n+1][0]/FPS)
        if k==len(TAGLI)-1:ex=',vignette=angle=PI/5.4'      # il titolo si legge meglio su un'alba piu' carica
        if k==20:ex=',fade=t=in:st=0:d=0.35:color=white'
        subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',f'{inizio:.4f}','-i',dove+f'g_{f}.avi','-frames:v',str(q),'-vf',f'scale={W}:{H}:flags=lanczos,eq={LUCE.get((f,n),"contrast=1.05:saturation=1.07")}{ex},format=yuv420p','-r',str(FPS),'-c:v','libx264','-preset','veryfast','-crf','12','-an',D_+f's/{k:02d}.mp4'],check=True)
        d=q/FPS;subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',f'{inizio:.4f}','-i',dove+f'g_{f}.avi','-t',f'{d:.4f}','-vn','-af',f'apad=whole_dur={d:.4f},afade=t=in:d=0.05,afade=t=out:st={d-.09:.4f}:d=0.09','-ar','48000','-ac','2',D_+f's/{k:02d}.wav'],check=True);lista.append(k)
    open(D_+'s/v.txt','w').write(''.join(f"file '{k:02d}.mp4'\n" for k in lista));open(D_+'s/a.txt','w').write(''.join(f"file '{k:02d}.wav'\n" for k in lista))
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','concat','-i',D_+'s/v.txt','-c','copy',D_+'s/v.mp4'],check=True);subprocess.run(['ffmpeg','-y','-loglevel','error','-f','concat','-i',D_+'s/a.txt',D_+'s/a.wav'],check=True)
    C=cartelli(W,H);T=fr/FPS;inp=['-i',D_+'s/v.mp4','-i',D_+'s/a.wav','-i',D_+'musica.wav'];f='';u='0:v'
    for k,(p_,t,d) in enumerate(C):
        inp+=['-loop','1','-framerate',str(FPS),'-t',f'{d:.3f}','-i',p_];fi=.45 if k<len(FRASI) else .9;f+=f'[{k+3}:v]format=rgba,fade=t=in:st=0:d={fi}:alpha=1'+(f',fade=t=out:st={d-.4:.3f}:d=0.4:alpha=1' if k<len(FRASI) else '')+f',setpts=PTS+{t:.3f}/TB[c{k}];[{u}][c{k}]overlay=eof_action=pass[v{k}];';u=f'v{k}'
    f+=f'[{u}]fade=t=out:st={T-1.3:.3f}:d=1.3[v];[1:a]volume=0.62[e];[2:a]volume=1.0[m];[e][m]amix=inputs=2:duration=longest:normalize=0,alimiter=limit=0.84:level=disabled,afade=t=out:st={T-1.6:.3f}:d=1.6,atrim=0:{T:.3f}[a]'
    subprocess.run(['ffmpeg','-y','-loglevel','error',*inp,'-filter_complex',f,'-map','[v]','-map','[a]','-c:v','libx264','-preset','veryfast','-crf','14','-pix_fmt','yuv420p','-c:a','aac','-b:a','256k',D_+'s/tutto.mp4'],check=True)
    # due copie: una bella grande, e una leggera per i messaggi
    for nome,h,v in((uscita,H,'9.5M'),(uscita[:-4]+' leggero.mp4',720,'3.3M')):
        subprocess.run(['ffmpeg','-y','-loglevel','error','-i',D_+'s/tutto.mp4','-vf',f'scale=-2:{h}:flags=lanczos','-c:v','libx264','-preset','medium','-b:v',v,'-maxrate',f'{float(v[:-1])*1.6:.1f}M','-bufsize',f'{float(v[:-1])*2:.1f}M','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart',nome],check=True);print(os.path.basename(nome),round(T,2),'s',os.path.getsize(nome)//1048576,'MB')
if __name__=='__main__':
    for k in sys.argv[1:]:globals()[k]()
