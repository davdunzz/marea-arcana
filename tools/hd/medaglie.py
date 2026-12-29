"""Aggiunge all'atlante delle medaglie i segni disegnati da noi (caselle dalla 31 in poi): porta, sacca, chiave, campana, pentola."""
import math,os,numpy as np
from PIL import Image
try: import cairocffi as ca
except ImportError: import cairo as ca
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/ui/medaglie.png')
def casella(f):
    n=512; s=ca.ImageSurface(ca.FORMAT_ARGB32,n,n); c=ca.Context(s); c.scale(n/128,n/128); c.set_source_rgba(1,1,1,1); c.set_line_cap(ca.LINE_CAP_ROUND); c.set_line_join(ca.LINE_JOIN_ROUND); f(c)
    a=np.ndarray((n,n,4),np.uint8,buffer=s.get_data())[...,3].copy(); return Image.fromarray(a).resize((128,128),Image.LANCZOS)
def via(c): c.set_operator(ca.OPERATOR_DEST_OUT)
def su(c): c.set_operator(ca.OPERATOR_OVER)
def porta(c):
    c.move_to(26,116); c.line_to(26,52); c.arc(64,52,38,math.pi,0); c.line_to(102,116); c.close_path(); c.fill(); via(c)
    c.set_line_width(4); c.move_to(34,116); c.line_to(34,53); c.arc(64,53,30,math.pi,0); c.line_to(94,116); c.stroke()
    for x in (49,64,79): c.move_to(x,30 if x==64 else 34); c.line_to(x,112); c.set_line_width(2.6); c.stroke()
    c.arc(64,66,11,0,7); c.fill(); su(c); c.arc(64,66,8,0,7); c.set_line_width(4.6); c.stroke(); c.arc(64,57,3.6,0,7); c.fill()
def sacca(c):      # un pacco con lo spago
    c.move_to(64,16); c.line_to(112,40); c.line_to(112,90); c.line_to(64,114); c.line_to(16,90); c.line_to(16,40); c.close_path(); c.fill(); via(c); c.set_line_width(4)
    c.move_to(16,40); c.line_to(64,64); c.line_to(112,40); c.stroke(); c.move_to(64,64); c.line_to(64,114); c.stroke(); c.set_line_width(3.2); c.move_to(40,28); c.line_to(88,52); c.line_to(88,102); c.stroke(); c.move_to(88,28); c.line_to(40,52); c.line_to(40,102); c.stroke()
def chiave(c):
    c.save(); c.translate(64,64); c.rotate(-math.pi/4); c.translate(-64,-64); c.arc(64,30,21,0,7); c.fill(); c.rectangle(58,48,12,70); c.fill(); c.rectangle(68,92,18,9); c.fill(); c.rectangle(68,107,24,9); c.fill(); c.rectangle(52,54,24,6); c.fill(); via(c); c.arc(64,30,10.5,0,7); c.fill(); c.restore()
    su(c)
def campana(c):
    c.move_to(18,96); c.curve_to(34,86,32,70,34,52); c.curve_to(37,30,50,22,64,22); c.curve_to(78,22,91,30,94,52); c.curve_to(96,70,94,86,110,96); c.close_path(); c.fill(); c.arc(64,18,7,0,7); c.set_line_width(5); c.stroke(); c.arc(64,104,10,0,math.pi); c.fill(); via(c); c.set_line_width(3.4); c.move_to(30,84); c.line_to(98,84); c.stroke()
    c.move_to(46,74); c.curve_to(47,54,50,42,58,34); c.set_line_width(4); c.stroke()
def pentola(c):
    c.move_to(20,60); c.curve_to(18,100,40,112,64,112); c.curve_to(88,112,110,100,108,60); c.close_path(); c.fill(); c.rectangle(14,50,100,9); c.fill(); c.set_line_width(6)
    for x in (36,92): c.move_to(x,106); c.line_to(x-6 if x<64 else x+6,120); c.stroke()
    c.set_line_width(5.4)
    for x in (42,64,86): c.move_to(x,42); c.curve_to(x-9,34,x+9,26,x,16); c.stroke()
    via(c); c.set_line_width(4); c.move_to(32,72); c.curve_to(34,88,42,97,54,101); c.stroke()
def foglia(c):
    c.move_to(20,108); c.curve_to(14,50,52,16,112,14); c.curve_to(114,72,82,112,36,100); c.close_path(); c.fill(); via(c); c.set_line_width(4.4); c.move_to(24,112); c.curve_to(44,82,68,56,96,32); c.stroke(); c.set_line_width(3)
    for x,y,u,v in ((50,80,44,54),(66,64,62,40),(52,79,76,84),(70,60,94,64)): c.move_to(x,y); c.line_to(u,v); c.stroke()
    su(c); c.set_line_width(6); c.move_to(14,120); c.line_to(28,104); c.stroke()
def boccetta(c):
    c.rectangle(48,10,32,12); c.fill(); c.rectangle(54,24,20,26); c.fill(); c.arc(64,80,38,0,7); c.fill(); via(c); c.arc(64,80,30,math.pi*1.02,math.pi*1.98); c.close_path(); c.fill(); c.arc(52,92,5,0,7); c.fill(); c.arc(72,98,7,0,7); c.fill(); c.arc(76,82,3.6,0,7); c.fill()
def amici(c):
    for x,s in ((40,1.),(88,1.)): c.arc(x,38,17,0,7); c.fill(); c.move_to(x-28,112); c.curve_to(x-28,70,x-14,60,x,60); c.curve_to(x+14,60,x+28,70,x+28,112); c.close_path(); c.fill()
    via(c); c.set_line_width(4); c.move_to(64,62); c.line_to(64,114); c.stroke(); su(c); c.set_line_width(7); c.move_to(48,88); c.line_to(80,88); c.stroke()
def ciurma(c):
    c.move_to(10,78); c.curve_to(24,112,104,112,118,78); c.close_path(); c.fill()
    for x in (34,58,82): c.arc(x,50,9.5,0,7); c.fill(); c.rectangle(x-10,60,20,16); c.fill()
    c.set_line_width(5); c.move_to(104,76); c.line_to(104,14); c.stroke(); c.move_to(100,16); c.curve_to(76,20,70,34,72,38); c.line_to(100,38); c.close_path(); c.fill(); c.set_line_width(4.5); c.move_to(8,118); c.curve_to(24,110,32,126,48,118); c.curve_to(64,110,72,126,88,118); c.curve_to(100,112,108,120,120,116); c.stroke()
im=Image.open(P).convert('RGBA'); a=np.array(im)
if a.shape[0]<896: a=np.vstack([a,np.zeros((896-a.shape[0],768,4),np.uint8)])      # sette righe
for k,f in enumerate((porta,sacca,chiave,campana,pentola,foglia,boccetta,amici,ciurma)):
    i=31+k; x,y=(i%6)*128,(i//6)*128; m=np.array(casella(f)); a[y:y+128,x:x+128,:3]=255; a[y:y+128,x:x+128,3]=m
Image.fromarray(a).save(P); print('fatto')
