"""Icone, icona del gioco, mappe in stile pergamena, font."""
import cairocffi as ca,math,numpy as np,cv2,json,os
from fontTools.ttLib import TTFont
from PIL import Image
A='/home/claude/marea-arcana/assets/'
for a,b in {'alegreya-latin-400-normal':'Alegreya','alegreya-latin-400-italic':'Alegreya-Italic','alegreya-latin-700-normal':'Alegreya-Bold','alegreya-sans-latin-500-normal':'AlegreyaSans','alegreya-sans-latin-700-normal':'AlegreyaSans-Bold','im-fell-english-sc-latin-400-normal':'IMFell'}.items():
    f=TTFont('/home/claude/lete/assets/fonts/'+a+'.woff2');f.flavor=None;f.save(A+'fonts/'+b+'.ttf')
os.makedirs(A+'ui',exist_ok=True);S=192
def icona(n,fn):
    s=ca.ImageSurface(ca.FORMAT_ARGB32,S,S);c=ca.Context(s);c.scale(S/100,S/100);c.set_source_rgba(1,1,1,1);c.set_line_width(5.2);c.set_line_cap(ca.LINE_CAP_ROUND);c.set_line_join(ca.LINE_JOIN_ROUND);fn(c);b=np.ndarray((S,S,4),np.uint8,buffer=s.get_data()).copy();b[...,:3]=255;cv2.imwrite(A+f'ui/{n}.png',b)
def lux(c):
    c.arc(50,50,15,0,7);c.fill()
    for i in range(8):a=i*math.pi/4;r=40 if i%2==0 else 33;c.move_to(50+23*math.cos(a),50+23*math.sin(a));c.line_to(50+r*math.cos(a),50+r*math.sin(a));c.stroke()
def ignis(c):
    c.move_to(52,8);c.curve_to(56,28,80,38,78,62);c.curve_to(76,82,62,92,50,92);c.curve_to(34,92,22,80,22,63);c.curve_to(22,50,30,44,33,33);c.curve_to(40,38,42,43,42,50);c.curve_to(52,40,54,24,52,8);c.close_path();c.fill();c.set_operator(ca.OPERATOR_CLEAR);c.move_to(51,54);c.curve_to(54,64,64,66,62,77);c.curve_to(60,86,42,87,40,76);c.curve_to(39,68,50,64,51,54);c.fill()
def vis(c):
    c.save();c.translate(50,34);c.rotate(math.pi/4);c.rectangle(-15,-15,30,30);c.fill();c.restore()
    for r,y in((30,70),(20,82)):c.save();c.translate(50,y-8);c.scale(1,.32);c.arc(0,0,r,0.15,math.pi-.15);c.restore();c.stroke()
    for x in(14,86):c.move_to(x,52);c.line_to(x,24);c.stroke();c.move_to(x-8,33);c.line_to(x,23);c.line_to(x+8,33);c.stroke()
def ventus(c):
    for y,x1,r,s in((36,62,13,-1),(54,74,12,1),(70,50,9,1)):
        c.move_to(12,y);c.line_to(x1,y)
        if s<0:c.arc_negative(x1,y-r,r,math.pi/2,-math.pi*.85)
        else:c.arc(x1,y+r,r,-math.pi/2,math.pi*.85)
        c.stroke()
def nexus(c):
    for i in range(3):a=i*2*math.pi/3-math.pi/2;c.arc(50+15*math.cos(a),52+15*math.sin(a),21,0,7);c.stroke()
    c.arc(50,52,5,0,7);c.fill()
def scutum(c):
    c.move_to(50,10);c.curve_to(62,20,74,22,84,22);c.curve_to(84,56,74,78,50,91);c.curve_to(26,78,16,56,16,22);c.curve_to(26,22,38,20,50,10);c.close_path();c.stroke();c.move_to(50,28);c.line_to(50,72);c.move_to(33,46);c.line_to(67,46);c.stroke()
def gelum(c):
    for i in range(6):
        c.save();c.translate(50,50);c.rotate(i*math.pi/3);c.move_to(0,0);c.line_to(0,-40);c.stroke();c.move_to(-10,-35);c.line_to(0,-25);c.line_to(10,-35);c.stroke();c.move_to(-7,-20);c.line_to(0,-13);c.line_to(7,-20);c.stroke();c.restore()
def fulgur(c):c.move_to(60,6);c.line_to(24,55);c.line_to(47,55);c.line_to(38,94);c.line_to(77,40);c.line_to(53,40);c.close_path();c.fill()
def volatus(c):
    c.set_line_width(5.5);c.move_to(88,16);c.line_to(42,60);c.stroke();c.move_to(48,52);c.line_to(33,67);c.curve_to(24,66,14,74,8,90);c.curve_to(24,88,36,80,37,71);c.close_path();c.fill()
    for i in(0,1,2):c.move_to(58+i*8,72-i*3);c.line_to(76+i*8,56-i*5);c.stroke() if i<0 else c.new_path()
    c.set_line_width(3.5);c.move_to(56,78);c.line_to(74,60);c.stroke();c.move_to(68,82);c.line_to(84,66);c.stroke()
for f in(lux,vis,ignis,ventus,nexus,scutum,gelum,fulgur,volatus):icona('i_'+f.__name__,f)
def stella(c,x,y,R,r,n=4):
    for i in range(n*2):a=i*math.pi/n-math.pi/2;q=R if i%2==0 else r;(c.move_to if i==0 else c.line_to)(x+q*math.cos(a),y+q*math.sin(a))
    c.close_path();c.fill()
def app(n):
    s=ca.ImageSurface(ca.FORMAT_ARGB32,n,n);c=ca.Context(s);c.scale(n/100,n/100);r=22;c.arc(r,r,r,math.pi,1.5*math.pi);c.arc(100-r,r,r,1.5*math.pi,0);c.arc(100-r,100-r,r,0,.5*math.pi);c.arc(r,100-r,r,.5*math.pi,math.pi);c.close_path();c.clip()
    g=ca.LinearGradient(0,0,0,100);g.add_color_stop_rgb(0,.05,.09,.24);g.add_color_stop_rgb(.55,.16,.22,.48);g.add_color_stop_rgb(1,.85,.50,.36);c.set_source(g);c.paint()
    c.set_source_rgb(1,.94,.78);c.arc(50,40,23,0,7);c.fill();g=ca.LinearGradient(0,10,0,70);g.add_color_stop_rgb(0,.07,.11,.28);g.add_color_stop_rgb(1,.17,.22,.46);c.set_source(g);c.arc(60,34,20,0,7);c.fill()
    c.set_source_rgb(1,.96,.85);stella(c,66,30,9,2.4);stella(c,22,20,4,1.2);stella(c,82,14,3,.9)
    for y,k,col in((66,9,(.10,.44,.55)),(76,7,(.06,.30,.44)),(87,5,(.03,.17,.30))):
        c.set_source_rgb(*col);c.move_to(-5,y)
        for i in range(5):x=-5+i*24+(y%11);c.curve_to(x+6,y-k,x+14,y-k,x+15,y+1);c.curve_to(x+16,y+k*.6,x+20,y+k*.5,x+24,y)
        c.line_to(110,110);c.line_to(-5,110);c.close_path();c.fill()
    b=np.ndarray((n,n,4),np.uint8,buffer=s.get_data()).copy();a=b[...,3:]/255.;b[...,:3]=np.clip(b[...,:3]/np.maximum(a,1e-3),0,255);return Image.fromarray(b[...,[2,1,0,3]])
I='/home/claude/marea-arcana/icons/';os.makedirs(I,exist_ok=True);app(512).save(I+'icona.png');app(256).save(I+'icona.ico',sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
# mappe disegnate
def pergamena(nome,n):
    W=A+f'world/{nome}/';j=json.load(open(W+'mappa.json'));h=np.fromfile(W+'altezza.bin','<f4').reshape(j['n'],j['n']);ct=cv2.imread(W+'controllo.png',-1);bi=cv2.resize(cv2.imread(W+'bioma.png',-1),(n,n),interpolation=cv2.INTER_CUBIC).astype(np.float32)/255;h=cv2.resize(h,(n,n),interpolation=cv2.INTER_AREA);ct=cv2.resize(ct,(n,n),interpolation=cv2.INTER_AREA).astype(np.float32)/255
    r=np.random.default_rng(3);ns=sum(cv2.resize(r.random((k,k)).astype(np.float32),(n,n),interpolation=cv2.INTER_CUBIC)*a for k,a in((5,.5),(16,.3),(90,.2),(400,.15)));ns=(ns-ns.min())/(ns.max()-ns.min())
    P=np.array((196,226,240),np.float32)*(.80+.22*ns[...,None]);c=P.copy();gy,gx=np.gradient(cv2.GaussianBlur(h,(0,0),1.2));k=(2*(j['n']-1)/2*j['cella'])/n;sh=np.clip(1+(gx*-.7+gy*-.7)/k*1.1,.45,1.35)[...,None];L=(h>0).astype(np.float32)[...,None]
    land=P*np.array((.80,.95,.97),np.float32);land=land*(1-.30*ct[...,0:1])+np.array((70,120,95),np.float32)*.30*ct[...,0:1];land=land*(1-.5*bi[...,2:3])+np.array((70,130,215),np.float32)*.5*bi[...,2:3];land=land*(1-.45*bi[...,1:2])+np.array((90,120,95),np.float32)*.45*bi[...,1:2];land=land*(1-.7*bi[...,0:1])+np.array((246,244,238),np.float32)*.7*bi[...,0:1];land*=sh
    pa=np.clip(ct[...,2]*1.6,0,1)[...,None];land=land*(1-pa*.75)+np.array((58,84,128),np.float32)*pa*.75;ci=np.clip(ct[...,1]*1.3,0,1)[...,None];land=land*(1-ci*.5)+np.array((90,95,120),np.float32)*ci*.5
    d=cv2.distanceTransform((h<=0).astype(np.uint8),cv2.DIST_L2,5);sea=P*np.array((.98,.93,.80),np.float32);on=(np.sin(d*.62)>.55)*np.exp(-d/26.);sea=sea*(1-.42*on[...,None])+np.array((120,100,60),np.float32)*.42*on[...,None]
    c=sea*(1-L)+land*L;e=cv2.morphologyEx((h>0).astype(np.uint8),cv2.MORPH_GRADIENT,np.ones((3,3)));c[e>0]=c[e>0]*.35+np.array((40,52,76))*.65
    g=np.minimum.reduce([np.arange(n)[None].repeat(n,0),n-1-np.arange(n)[None].repeat(n,0),np.arange(n)[:,None].repeat(n,1),n-1-np.arange(n)[:,None].repeat(n,1)]);c*=np.clip(.62+.38*np.clip(g/90.+ns*.25,0,1),0,1)[...,None];cv2.imwrite(A+f'ui/mappa_{nome}.webp',np.clip(c,0,255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,88])
pergamena('isola',1024);pergamena('brumaria',1536)
