"""Texture originali per gli interni di Astralba: dorsi di libri, parquet, maioliche, tappeti, gonfaloni delle Case, muro dei nomi, lavagna."""
import numpy as np,cv2,math,random,os,sys
import cairocffi as cairo
from PIL import Image,ImageDraw,ImageFont
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/';O=R+'assets/tex/';F=R+'assets/fonts/IMFell.ttf'
rg=random.Random(11);nr=np.random.default_rng(11)
def rumore(w,h,ott=5,seme=0,per=4):
    r=np.random.default_rng(seme);o=np.zeros((h,w),np.float32);a=1.;t=0
    for i in range(ott):
        n=per*2**i;g=r.random((n,n),np.float32);g=np.pad(g,((0,1),(0,1)),'wrap');o+=a*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC);t+=a;a*=.5
    return o/t
def normale(h,forza=2.):
    h=h.astype(np.float32);x=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3,borderType=cv2.BORDER_REPLICATE)*forza;y=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3,borderType=cv2.BORDER_REPLICATE)*forza;l=np.sqrt(x*x+y*y+1);return np.dstack([(-x/l*.5+.5),(y/l*.5+.5),(1/l*.5+.5)])
def salva(n,a,q=88):
    a=np.clip(a*255 if a.dtype!=np.uint8 else a,0,255).astype(np.uint8);Image.fromarray(a).save(O+n+'.webp',quality=q,method=4);print(n,a.shape)
def tela(w,h):s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h);return s,cairo.Context(s)
def leggi(s):
    w,h=s.get_width(),s.get_height();a=np.frombuffer(bytes(s.get_data()),np.uint8).reshape(h,s.get_stride()//4,4)[:,:w].astype(np.float32)/255;al=a[...,3:];rgb=np.where(al>0,a[...,2::-1]/np.maximum(al,1e-4),0);return np.concatenate([rgb,al],2)
hx=lambda s:tuple(int(s[i:i+2],16)/255 for i in(0,2,4))
# ---------- libri: 8 file di dorsi
def libri():
    W=H=2048;rh=256;D=np.zeros((H,W,3),np.float32);Z=np.zeros((H,W),np.float32);D[:]=hx('130c08');cols=['5b1f1a','1f3350','2f4a2c','6b4a22','43254f','7a2f22','24474a','2b2622','8a6a3a','3a2a1c','55343a','1c2b3e','6e5b3f','46301c'];oro=np.array(hx('c89b4a'))
    for r in range(8):
        x=0;y1=(r+1)*rh-4
        while x<W-6:
            w=rg.choice([22,26,30,34,38,44,52,62]);w=min(w,W-x);h=int(rh*rg.uniform(.66,.95));
            if rg.random()<.035:x+=rg.randint(10,40);continue
            c=np.array(hx(rg.choice(cols)))*rg.uniform(.75,1.35);t=(np.arange(w)+.5)/w*2-1;ton=np.sqrt(np.clip(1-t**2*.86,0,1));y0=y1-h;b=np.tile(c,(h,w,1))*(.45+.62*ton[None,:,None]);zz=np.tile(ton*w*.30,(h,1)).astype(np.float32)
            # nervi e fregi
            st=rg.randint(0,3);nn=rg.choice([2,3,4,5])
            for k in range(nn):
                yy=int(h*(.10+.80*k/max(nn-1,1)));e=rg.choice([2,3,4]);s=slice(max(yy-e,0),yy+e);zz[s]+=3.2
                if st!=1:b[max(yy-e-3,0):max(yy-e-1,0)]=oro*(.5+.6*ton[None,:,None]);b[yy+e+1:yy+e+3]=oro*(.5+.6*ton[None,:,None])
            if w>28 and st!=2:
                a,q=int(h*.24),int(h*.24)+int(h*rg.uniform(.10,.2));m=5;et=np.array(hx(rg.choice(['2a1410','c9b48a','15202c','7a1f18'])));b[a:q,m:w-m]=et*(.5+.6*ton[None,m:w-m,None])
                for z in range(a+6,q-4,8):l=rg.randint(max(4,(w-2*m)//3),max(5,w-2*m-6));g=(w-l)//2;b[z:z+3,g:g+l]=oro*(.9 if et.mean()<.4 else .3)
            if st==3:
                yy=int(h*.68);cv2.circle(b,(w//2,yy),max(3,w//5),tuple(float(v) for v in oro),2,cv2.LINE_AA)
            b[-3:]*=.5;b[:4]*=1.25;D[y0:y1,x:x+w]=b;Z[y0:y1,x:x+w]=zz+6;x+=w
        D[r*rh:r*rh+10]*=.4
    n=rumore(W,H,6,3,8);D*=(.72+.56*n)[...,None]
    for r in range(8):om=np.linspace(.55,1,rh)**1.2;D[r*rh:(r+1)*rh]*=om[:,None,None]
    salva('libri_d',D**.92);salva('libri_n',normale(cv2.GaussianBlur(Z,(0,0),.8),.22))
# ---------- parquet a spina di pesce
def parquet():
    S=1024;src=cv2.cvtColor(cv2.imread(O+'legnoC_d.webp'),cv2.COLOR_BGR2RGB).astype(np.float32)/255;s2=cv2.cvtColor(cv2.imread(O+'legnoS_d.webp'),cv2.COLOR_BGR2RGB).astype(np.float32)/255;D=np.zeros((S,S,3),np.float32);Z=np.zeros((S,S),np.float32);a=64;n=4
    # tassellatura a L: listelli a x 4a
    L=a*n
    def lis(x,y,vert,c):
        w,h=(a,L) if vert else (L,a);t=src if c%3 else s2;ox,oy=rg.randint(0,1024-L),rg.randint(0,512-a);p=t[oy:oy+a,ox:ox+L]*rg.uniform(.78,1.12);p=np.rot90(p).copy() if vert else p.copy();z=np.ones((h,w),np.float32);z[:3]=z[-3:]=0;z[:,:3]=z[:,-3:]=0;p*=(.45+.55*cv2.GaussianBlur(z,(0,0),1.2))[...,None]
        ys=(np.arange(h)+y)%S;xs=(np.arange(w)+x)%S;D[np.ix_(ys,xs)]=p;Z[np.ix_(ys,xs)]=z*rg.uniform(.75,1)
    k=0
    for j in range(S//a):
        for i in range(S//(2*L)):lis(j*a+i*2*L,j*a,False,k);lis(j*a+i*2*L+L,j*a-L+a,True,k+1);k+=1
    D=cv2.GaussianBlur(D,(0,0),.5);D=D*np.array([1.0,.90,.80]);D=(D*.72+D.mean(2,keepdims=True)*.28)*1.12;salva('parquet_d',D);salva('parquet_n',normale(cv2.GaussianBlur(Z,(0,0),1.)+D.mean(2)*.6,1.3))
# ---------- maioliche con la stella delle maree
def maiolica():
    S=1024;s,c=tela(S,S);q=S//2
    c.set_source_rgb(*hx('b8ac94'));c.paint()
    def stella(x,y,r,k,n=8,fr=.55,rot=0.):
        c.new_path()
        for i in range(2*n):
            a=math.pi*i/n+rot;rr=r if i%2==0 else r*fr;c.line_to(x+math.cos(a)*rr,y+math.sin(a)*rr)
        c.close_path();c.set_source_rgb(*hx(k));c.fill()
    for i in range(2):
        for j in range(2):
            x,y=i*q,j*q;b=(i+j)%2;c.rectangle(x,y,q,q);c.set_source_rgb(*hx('3c4650' if b else 'b9ab8d'));c.fill();m=q/2
            stella(x+m,y+m,q*.44,'26303a' if not b else 'a8966c',8,.62);stella(x+m,y+m,q*.36,'b78a42' if not b else '2f5a63',8,.62,math.pi/8);stella(x+m,y+m,q*.25,'e0d3b4' if not b else '1f2a33',8,.5);stella(x+m,y+m,q*.12,'7a2a22' if not b else 'c99a4a',8,.6)
            for (cx,cy) in((x,y),(x+q,y),(x,y+q),(x+q,y+q)):
                c.save();c.rectangle(x,y,q,q);c.clip();c.arc(cx,cy,q*.17,0,7);c.set_source_rgb(*hx('8a3b2a' if not b else 'b78a42'));c.fill();c.arc(cx,cy,q*.11,0,7);c.set_source_rgb(*hx('d9caa6' if not b else '26303a'));c.fill();c.restore()
    D=leggi(s)[...,:3];Z=np.ones((S,S),np.float32)
    for k in range(4):
        e=k*S//4
        for d in range(-3,3):Z[(e+d)%S,:]=0;Z[:,(e+d)%S]=0
    g=cv2.GaussianBlur(Z,(0,0),1.4);n=rumore(S,S,6,7,6);n2=rumore(S,S,7,8,16);D=D*(.40+.60*g)[...,None]*(.66+.62*n)[...,None];D*=(1-.35*np.clip((n2-.62)*8,0,1))[...,None];salva('maiolica_d',D);salva('maiolica_n',normale(g*1.2+n2*.5,1.4))
# ---------- tappeto (tinto dal gioco)
def tappeto():
    W,H=1024,512;s,c=tela(W,H);c.set_source_rgb(.42,.42,.42);c.paint()
    def rett(m,k,l=None):
        c.rectangle(m,m,W-2*m,H-2*m);c.set_source_rgb(k,k,k)
        if l:c.set_line_width(l);c.stroke()
        else:c.fill()
    rett(14,.9,8);rett(30,.55);rett(34,.95,3)
    n=26
    for i in range(n):
        for (x,y) in((52+i*(W-104)/(n-1),56),(52+i*(W-104)/(n-1),H-56)):c.arc(x,y,9,0,7);c.set_source_rgb(.95,.95,.95);c.fill();c.arc(x,y,5,0,7);c.set_source_rgb(.35,.35,.35);c.fill()
    for i in range(11):
        for (x,y) in((56,92+i*(H-184)/10),(W-56,92+i*(H-184)/10)):c.arc(x,y,9,0,7);c.set_source_rgb(.95,.95,.95);c.fill()
    rett(80,.9,5);rett(88,.36)
    for x in range(5):
        cx=W/2+(x-2)*158
        for r,k in((118,.62),(104,.40),(84,.85),(74,.30),(46,.95),(36,.45),(14,1)):
            c.new_path()
            for i in range(32):a=math.pi*i/16;rr=r*(1 if i%2==0 else .80);c.line_to(cx+math.cos(a)*rr*.72,H/2+math.sin(a)*rr*1.2)
            c.close_path();c.set_source_rgb(k,k,k);c.fill()
    c.set_line_width(2.5);c.set_source_rgba(.95,.95,.95,.8)
    for x in range(60):
        px,py=rg.uniform(100,W-100),rg.choice([rg.uniform(96,140),rg.uniform(H-140,H-96)]);c.arc(px,py,rg.uniform(4,9),0,rg.uniform(3,6));c.stroke()
    D=leggi(s)[...,:3];f=(np.sin(np.arange(W)*2.2)*.06+1)[None,:]*(np.sin(np.arange(H)*2.2)*.06+1)[:,None];n=rumore(W,H,6,5,6);D=D*f[...,None]*(.66+.6*n)[...,None];salva('tappeto_d',D)
# ---------- gonfaloni delle Case: faro, abisso, tempesta
def gonfaloni():
    w,h=512,1024;s,c=tela(w*3,h);fondi=[('7a5210','d9a63a','ffe9b0'),('0d4a52','2fb5b8','c8f6f0'),('33195c','8a55d6','e6d4ff')]
    for k,(sc,ch,lu) in enumerate(fondi):
        c.save();c.translate(k*w,0);c.new_path();c.move_to(18,0);c.line_to(w-18,0);c.line_to(w-18,h-170);c.line_to(w/2,h-14);c.line_to(18,h-170);c.close_path();p=c.copy_path();g=cairo.LinearGradient(0,0,0,h);g.add_color_stop_rgb(0,*[v*1.15 for v in hx(sc)]);g.add_color_stop_rgb(1,*[v*.6 for v in hx(sc)]);c.set_source(g);c.fill_preserve();c.clip()
        # damasco
        c.set_line_width(2);c.set_source_rgba(*hx(ch),.13)
        for j in range(0,14):
            for i in range(0,7):
                x=i*86+(43 if j%2 else 0);y=j*82;c.arc(x,y,26,0,7);c.stroke();c.arc(x,y,12,0,7);c.stroke();c.move_to(x-36,y);c.line_to(x,y+40);c.line_to(x+36,y);c.line_to(x,y-40);c.close_path();c.stroke()
        c.append_path(p) if False else None
        for i,(lw,a) in enumerate(((26,1.),(8,1.))):
            m=30 if i==0 else 58;c.new_path();c.move_to(m,-20);c.line_to(m,h-178-(m-30)*.2);c.line_to(w/2,h-30-(m-30)*1.12);c.line_to(w-m,h-178-(m-30)*.2);c.line_to(w-m,-20);c.set_source_rgba(*(hx('c79a45') if i==0 else hx(lu)),.95 if i==0 else .55);c.set_line_width(16 if i==0 else 4);c.stroke()
        c.translate(w/2,410);c.set_line_join(cairo.LINE_JOIN_ROUND);c.set_line_cap(cairo.LINE_CAP_ROUND)
        # scudo tondo
        c.arc(0,0,176,0,7);g=cairo.RadialGradient(0,-60,20,0,0,190);g.add_color_stop_rgb(0,*hx(ch));g.add_color_stop_rgb(1,*hx(sc));c.set_source(g);c.fill_preserve();c.set_source_rgb(*hx('d8ae5a'));c.set_line_width(12);c.stroke();c.arc(0,0,152,0,7);c.set_line_width(3);c.stroke()
        c.arc(0,0,150,0,7);c.clip();L=hx(lu)
        if k==0: # faro
            for a in(-1,1):
                g=cairo.LinearGradient(0,0,a*170,0);g.add_color_stop_rgba(0,*L,.95);g.add_color_stop_rgba(1,*L,0);c.move_to(0,-74);c.line_to(a*175,-124);c.line_to(a*175,-14);c.close_path();c.set_source(g);c.fill()
            c.set_source_rgb(*hx('3a2405'));c.move_to(-34,96);c.line_to(-20,-44);c.line_to(20,-44);c.line_to(34,96);c.close_path();c.fill();c.rectangle(-28,-56,56,12);c.fill();c.rectangle(-17,-96,34,42);c.fill();c.move_to(-26,-94);c.line_to(0,-124);c.line_to(26,-94);c.close_path();c.fill();c.set_source_rgb(*L);c.rectangle(-11,-88,22,28);c.fill();c.set_source_rgba(*L,.9)
            for y in(-10,34):c.move_to(-23-(y+44)*.1,y);c.line_to(23+(y+44)*.1,y);c.line_to(25+(y+60)*.1,y+18);c.line_to(-25-(y+60)*.1,y+18);c.close_path();c.fill()
            c.set_source_rgb(*hx('4a2f0a'));c.move_to(-150,96)
            for i in range(31):c.line_to(-150+i*10,96+math.sin(i*1.25)*7)
            c.line_to(150,170);c.line_to(-150,170);c.close_path();c.fill()
        elif k==1: # abisso: conchiglia a spirale fra le onde
            c.set_source_rgb(*L);c.set_line_width(13);c.new_path()
            for i in range(170):a=i*.092;r=5+i*.57;c.line_to(math.cos(a+.5)*r,math.sin(a+.5)*r*.95)
            c.stroke();c.set_line_width(5)
            for i in range(9):a=.5+12.4+i*.36;r=68;c.move_to(math.cos(a)*r,math.sin(a)*r*.95);c.line_to(math.cos(a)*(r+30),math.sin(a)*(r+30)*.95);c.stroke()
            for j in range(3):
                c.set_source_rgba(*L,.8-j*.2);c.set_line_width(7);c.new_path()
                for i in range(41):c.line_to(-160+i*8,112+j*17+math.sin(i*.75+j)*7)
                c.stroke()
        else: # tempesta: nube e fulmine
            c.set_source_rgb(*hx('1c0b38'))
            for (x,y,r) in((-66,-46,44),(-20,-74,52),(38,-62,48),(78,-34,38),(0,-34,58)):c.arc(x,y,r,0,7);c.fill()
            c.set_source_rgb(*L);c.new_path()
            for (x,y) in((14,-52),(-50,34),(-6,30),(-32,120),(54,12),(10,16),(44,-52)):c.line_to(x,y)
            c.close_path();c.fill();c.set_line_width(5);c.set_source_rgba(*L,.55)
            for i in range(7):x=-96+i*32;c.move_to(x,30);c.line_to(x-16,74);c.stroke()
        c.restore();c.save();c.translate(k*w,0);c.set_source_rgb(*hx('d8ae5a'));c.select_font_face('serif');c.restore()
    a=leggi(s);im=Image.fromarray((a*255).astype(np.uint8),'RGBA');d=ImageDraw.Draw(im);f=ImageFont.truetype(F,96)
    for k,t in enumerate(('FARO','ABISSO','TEMPESTA')):
        ff=ImageFont.truetype(F,96 if k<2 else 66);b=d.textbbox((0,0),t,font=ff);d.text((k*w+w/2-b[2]/2,662),t,font=ff,fill=(228,190,110,255))
    a=np.asarray(im).astype(np.float32)/255;W=w*3;f=(np.sin(np.arange(W)*1.6)*.045+1)[None,:]*(np.sin(np.arange(h)*1.6)*.045+1)[:,None];n=rumore(W,h,5,9,6);pieghe=1+.10*np.sin(np.arange(W)/w*2*math.pi*3.5)[None,:];a[...,:3]*=(f*(.74+.5*n)*pieghe)[...,None];salva('gonfaloni_d',a,90)
# ---------- muro dei nomi
def nomi():
    W,H=2048,1024;n=rumore(W,H,7,21,6);n2=rumore(W,H,5,22,24);D=np.dstack([.30+.26*n,.31+.26*n,.35+.27*n])*(.75+.4*n2)[...,None];im=Image.new('L',(W,H),0);d=ImageDraw.Draw(im);nn="Ada Agnese Alba Aldo Alma Amerigo Anselmo Arturo Azzurra Baldo Beatrice Bice Bruno Caio Celeste Chiara Cosimo Dalia Dario Delia Diana Dora Edda Egle Elia Elvira Emma Enea Ercole Ester Ettore Fausto Fiamma Flora Folco Furio Gaia Gemma Gilda Giona Greta Guido Ida Igor Ilaria Ines Iride Isotta Ivo Lapo Lea Leda Leone Lia Livia Lorenzo Luce Lucio Magda Mara Marta Mattia Melchiorre Milo Mira Nadia Nerina Nilde Nina Noè Norma Oliva Olga Omero Orsola Ottavia Paolo Pia Pietro Primo Quinto Rachele Remo Renata Rita Rocco Rosa Ruggero Sabina Samuele Santo Selene Silvia Sofia Stella Teo Tea Tilde Tosca Tullio Ugo Uma Valerio Vanda Vera Viola Virginia Vito Zeno Zoe Zita".split();y=14;vuoti=[]
    while y<H-30:
        x=rg.randint(8,40);sz=rg.choice([34,40,46,54]);f=ImageFont.truetype(F,sz)
        while x<W-60:
            t=rg.choice(nn);b=d.textbbox((0,0),t,font=f)
            if x+b[2]>W-8:break
            if rg.random()<.16:vuoti.append((x,y+int(sz*.2),b[2],int(sz*.95)))
            else:d.text((x,y),t,font=f,fill=255)
            x+=b[2]+rg.randint(18,44)
        y+=int(sz*1.12)
    m=np.asarray(im).astype(np.float32)/255;graffi=np.zeros((H,W),np.float32)
    for (x,yy,w,h) in vuoti:
        for k in range(int(w/3)):x0=x+rg.uniform(-4,w);y0=yy+rg.uniform(0,h);cv2.line(graffi,(int(x0),int(y0)),(int(x0+rg.uniform(10,34)),int(y0+rg.uniform(-9,9))),rg.uniform(.4,1),1,cv2.LINE_AA)
    z=n*1.2+n2*.5-cv2.GaussianBlur(m,(0,0),1.1)*2.4-graffi*.9;D*=(1-.62*cv2.GaussianBlur(m,(0,0),.7))[...,None];D*=(1+.35*graffi)[...,None];salva('nomi_d',D);salva('nomi_n',normale(z,.75));salva('nomi_m',np.dstack([m,cv2.GaussianBlur(m,(0,0),5),graffi]),84)
# ---------- lavagna di pozioni
def lavagna(en=False):
    T=(['Infuso di Marea','1. petali di ninfea','2. sale di luna','3. fuoco lento (LENTO)','4. mescolare, non litigare','5. sperare','vietato assaggiare'],['Tide Infusion','1. water lily petals','2. moon salt','3. low fire (LOW)','4. stir, do not argue','5. hope','no tasting'])[en]
    W,H=1024,512;n=rumore(W,H,6,31,5);D=np.dstack([.07+.06*n,.11+.08*n,.10+.07*n]);im=Image.new('L',(W,H),0);d=ImageDraw.Draw(im);f1=ImageFont.truetype(F,46);f2=ImageFont.truetype(R+'assets/fonts/Alegreya-Italic.ttf',30);d.text((44,26),T[0],font=f1,fill=235)
    for i,t in enumerate(T[1:6]):d.text((60,100+i*52),t,font=f2,fill=205)
    d.line((520,60,520,460),fill=120,width=3)
    d.ellipse((610,250,880,430),outline=220,width=4);d.arc((600,215,890,290),0,360,fill=220,width=4)
    for i in range(7):x=640+i*36;d.arc((x,120+(i%3)*24,x+30,150+(i%3)*24),0,360,fill=180,width=3)
    for i in range(5):x=660+i*42;d.line((x,470,x+8,436,x+18,470),fill=200,width=3)
    d.text((575,58),T[6],font=f2,fill=190);d.text((560,372),'?',font=f1,fill=150)
    g=np.asarray(im).astype(np.float32)/255*(.55+.75*rumore(W,H,6,33,48));p=cv2.GaussianBlur(rumore(W,H,4,34,5),(0,0),12);D=D+np.clip(p-.52,0,1)[...,None]*.35+g[...,None]*np.array([.86,.86,.80]);salva('lavagna_en_d' if en else 'lavagna_d',D)
def lavagna_en():lavagna(True)
if __name__=='__main__':
    q=sys.argv[1:] or ['libri','parquet','maiolica','tappeto','gonfaloni','nomi','lavagna','lavagna_en']
    for k in q:globals()[k]()
