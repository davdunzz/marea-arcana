"""Dipinge i ritratti della scuola: python3 ritratti.py cartella   (0.png … 7.png da test/ritratti.tscn) -> assets/tex/quadri_d.webp, tavola 4x2"""
import sys,os,cv2,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bestie import celle,fratt,R
def kuwahara(im,r):
    """pennellate: ogni punto prende la media del quadrante piu' uniforme"""
    f=im.astype(np.float32);k=(r+1,r+1);best=None;o=np.zeros_like(f)
    for ax in(0,r):
        for ay in(0,r):
            m=cv2.blur(f,k,anchor=(ax,ay),borderType=cv2.BORDER_REFLECT);v=(cv2.blur(f*f,k,anchor=(ax,ay),borderType=cv2.BORDER_REFLECT)-m*m).sum(-1)
            if best is None:best=v.copy();o[:]=m
            else:q=v<best;best[q]=v[q];o[q]=m[q]
    return o
def dipingi(im,seme):
    h,w=640,512;im=cv2.resize(im,(w,h),interpolation=cv2.INTER_AREA);im=(255*(im/255.)**1.12*.88).astype(np.uint8);dett=im.astype(np.float32);a=kuwahara(im,5);a=kuwahara(a,3);b=kuwahara(im,2);yy,xx=np.mgrid[0:h,0:w];vi=np.exp(-(((xx-w*.5)/(w*.30))**2+((yy-h*.34)/(h*.24))**2))[...,None];o=a*(1-vi*.85)+(b*.55+dett*.45)*vi*.85          # il volto e' piu' finito del resto
    p=np.stack([xx.ravel(),yy.ravel(),np.full(w*h,seme*7.)],1).astype(np.float32);n=fratt(p*[.35,.045,1],3,seme).reshape(h,w);tr=(np.sin(xx*2.2)*np.sin(yy*2.2)*.5+.5);c=celle(p*[.055,.055,1],seme+3);cr=np.clip(1-(c[1]-c[0]).reshape(h,w)/.035,0,1)*np.clip((fratt(p*.011,3,seme+9).reshape(h,w)-.42)*5,0,1)
    o=o/255;o=o**1.02*(1+(n[...,None]-.5)*.22)*(1+(tr[...,None]-.5)*.05)*(1-.38*cr[...,None]);o=o*np.array([.70,.90,1.0])*1.06+np.array([.006,.012,.018]);vg=1-.45*np.clip(np.hypot((xx-w/2)/(w*.62),(yy-h/2)/(h*.62))**3,0,1);return (np.clip(o*vg[...,None],0,1)*255+.5).astype(np.uint8)
if __name__=='__main__':
    d=sys.argv[1];A=np.zeros((1280,2048,3),np.uint8)
    for i in range(8):A[(i//4)*640:(i//4)*640+640,(i%4)*512:(i%4)*512+512]=dipingi(cv2.imread(f'{d}/{i}.png'),i+1)
    cv2.imwrite(R+'assets/tex/quadri_d.webp',A,[cv2.IMWRITE_WEBP_QUALITY,90]);cv2.imwrite('/tmp/f/quadri.jpg',cv2.resize(A,(1400,875),interpolation=cv2.INTER_AREA))
