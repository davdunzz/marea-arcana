"""Il montaggio: ogni ripresa sviluppata in un file suo, poi unite senza ricomprimere, poi il suono.   monta.py [nomi da rifare…]"""
import os,sys,subprocess,json,numpy as np,cv2
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0,'/home/claude/lavoro/trailer2')
from scaletta import *
import sguardo as G
from PIL import Image,ImageDraw,ImageFont,ImageFilter
W,H=1920,1080;BH=(H-G.H)//2;CA='/home/claude/marea-arcana/assets/fonts/';X264=['-c:v','libx264','-preset','medium','-crf','15','-pix_fmt','yuv420p','-r','24','-g','48','-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709']
def carattere(n,s):return ImageFont.truetype(CA+n+'.ttf',s)
def riga(t,n,s,col,larg=0.,alone=0.):
    """una riga di testo, con le lettere distanziate -> RGBA premoltiplicato float (alto, largo, 4)"""
    f=carattere(n,s);w=[f.getlength(c) for c in t];tot=int(sum(w)+larg*(len(t)-1))+2*s;h=int(s*2.2);im=Image.new('L',(tot,h),0);d=ImageDraw.Draw(im);x=s
    for c,k in zip(t,w):d.text((x,h/2),c,font=f,fill=255,anchor='lm');x+=k+larg
    a=np.asarray(im,np.float32)/255.;return a,np.array(col,np.float32)
def stampa(im,a,col,cx,cy,al,om=.0,alone=0.,ca=(1.,.80,.45)):
    """im float 0..1; scritta centrata in (cx,cy)"""
    h,w=a.shape;x=int(round(cx-w/2));y=int(round(cy-h/2));x0,y0=max(x,0),max(y,0);x1,y1=min(x+w,im.shape[1]),min(y+h,im.shape[0])
    if al<=0 or x1<=x0 or y1<=y0:return
    s=a[y0-y:y1-y,x0-x:x1-x];z=im[y0:y1,x0:x1]
    if om>0:o=np.clip(cv2.GaussianBlur(s,(0,0),14)*1.5+cv2.GaussianBlur(s,(0,0),4)*.6,0,1)[...,None]*om*al;z*=1-o
    if alone>0:z+=(cv2.GaussianBlur(s,(0,0),22)*1.3+cv2.GaussianBlur(s,(0,0),7)*.5)[...,None]*np.array(ca,np.float32)*alone*al
    q=(s*al)[...,None];z*=1-q;z+=col*q
def morbido(a,b,x):x=min(max((x-a)/(b-a),0.),1.);return x*x*(3-2*x)
SOTT=[]
def sottotitoli():
    for n,chi,t,_ in VOCI:
        if n in TESTI:
            import soundfile as sf;i=sf.info(Q+f'voce/{n}_{chi}.wav');SOTT.append((t,t+i.duration+.45,riga(TESTI[n],'Alegreya-Italic' if n!='9' else 'IMFell',46,(.93,.91,.86),.6)))
def titolo(im,t):
    """t: secondi dall'inizio della scena del titolo"""
    s=.62+.38*(1-morbido(0,.7,t));k=morbido(.05,.55,t)
    if k<=0:return
    a,c=riga('MAREA ARCANA','IMFell',int(168),(1.,.955,.84),10+t*1.6);y=G.H*.425+BH;im[BH:BH+G.H]*=1-.44*k;stampa(im,a,c,W/2,y,k,.5,.30+.9*np.exp(-t*2.2))
    z=morbido(1.0,2.2,t);l=int(330*z);yy=int(y+112);
    if l>4:
        g=np.linspace(-1,1,2*l);im[yy:yy+2,W//2-l:W//2+l]=im[yy:yy+2,W//2-l:W//2+l]*(1-(1-np.abs(g)**2.5)[None,:,None]*.9)+np.array([.94,.76,.42],np.float32)*((1-np.abs(g)**2.5)*.9)[None,:,None]
    stampa(im,*riga('Riprenditi il tuo nome','Alegreya-Italic',58,(.97,.93,.85),1.5),W/2,y+172,morbido(2.7,3.5,t),.6)
    stampa(im,*riga('GRATIS, PER WINDOWS','Alegreya',34,(.95,.78,.45),7),W/2,y+262,morbido(4.7,5.5,t),.6)
    stampa(im,*riga('github.com/davdunzz/marea-arcana','Alegreya',28,(.90,.88,.84),1.5),W/2,y+312,morbido(5.3,6.1,t),.6)
def scena(a):
    (n,da,_,look,_,piu),f0,q=a;p=Q+f'girati/{n}.mp4';o=Q+f'scene/{n}.mp4';tmp=Q+f'scene/{n}.tmp.mp4'
    if not os.path.exists(p):p=None
    if not SOTT:sottotitoli()
    da=da-inizio(n);r=subprocess.Popen(['ffmpeg','-loglevel','error','-i',p,'-vf',f'trim=start_frame={max(int(round(da*FPS)),0)},setpts=PTS-STARTPTS,atadenoise=0a=0.05:0b=0.10:1a=0.05:1b=0.10:2a=0.05:2b=0.10:s=5,scale={G.W}:{G.H}:flags=lanczos','-frames:v',str(q),'-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE) if p else None
    w=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','24','-i','-',*X264,tmp],stdin=subprocess.PIPE);ult=None
    for k in range(q):
        b=r.stdout.read(G.W*G.H*3) if r else None
        if b and len(b)==G.W*G.H*3:ult=np.frombuffer(b,np.uint8).reshape(G.H,G.W,3)
        t=(f0+k)/FPS;im=np.zeros((H,W,3),np.float32);im[BH:BH+G.H]=G.sviluppa(ult,look,f0+k,esp=piu.get('espo',1.),grana=.75)/255. if ult is not None else .08;tl=k/FPS
        if 'apre' in piu:im*=morbido(-.02,piu['apre'],tl)
        if 'lampo' in piu:im[BH:BH+G.H]+=(1-morbido(0,piu['lampo'],tl))*.85
        if n=='titolo':titolo(im,tl)
        if 'chiude' in piu:im*=1-morbido(q/FPS-piu['chiude'],q/FPS-.05,tl)
        for a0,a1,(m,c) in SOTT:
            if a0-.1<t<a1:stampa(im,m,c,W/2,H-BH/2-4,min(morbido(a0-.1,a0+.2,t),1-morbido(a1-.25,a1,t)))
        w.stdin.write((np.clip(im,0,1)*255+.5).astype(np.uint8).tobytes())
    w.stdin.close();w.wait()
    if r:r.stdout.close();r.terminate();r.wait()
    if w.returncode==0:os.replace(tmp,o)
    return n,w.returncode
def unisci(nome='Marea Arcana - Trailer.mp4'):
    R,F=tempi();open(Q+'scene/l.txt','w').write(''.join(f"file '{s[0]}.mp4'\n" for s,_,_ in R));subprocess.run(['ffmpeg','-y','-loglevel','error','-f','concat','-safe','0','-i',Q+'scene/l.txt','-c','copy',Q+'scene/tutto.mp4'],check=True)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',Q+'scene/tutto.mp4','-i',Q+'suono.wav','-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','320k','-t',str(F/FPS),'-movflags','+faststart',Q+'fine.tmp.mp4'],check=True);os.replace(Q+'fine.tmp.mp4',Q+nome);print(nome,F/FPS,'s',os.path.getsize(Q+nome)//1048576,'MB')
if __name__=='__main__':
    os.makedirs(Q+'scene',exist_ok=True);R,F=tempi();v=sys.argv[1:];T=[a for a in R if (not v and not os.path.exists(Q+f'scene/{a[0][0]}.mp4')) or a[0][0] in v]
    with ProcessPoolExecutor(2) as P:
        for n,e in P.map(scena,T):print(n,e or '',end=' ',flush=True)
    print();unisci()
