import cv2,numpy as np
O='/home/claude/marea-arcana/assets/tex/'
rd=lambda f:cv2.imread(f,cv2.IMREAD_UNCHANGED)
def sv(n,im,q=88):
    if q>100:cv2.imwrite(O+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,101])
    else:cv2.imwrite(O+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,q])
rs=lambda im,s:cv2.resize(im,(s,s) if isinstance(s,int) else s,interpolation=cv2.INTER_AREA)
def hsv(im,h=0,s=1,v=1):
    a=im[...,3:] if im.shape[2]==4 else None;x=cv2.cvtColor(im[...,:3],cv2.COLOR_BGR2HSV).astype(np.float32);x[...,0]=(x[...,0]+h/2)%180;x[...,1]=np.clip(x[...,1]*s,0,255);x[...,2]=np.clip(x[...,2]*v,0,255);r=cv2.cvtColor(x.astype(np.uint8),cv2.COLOR_HSV2BGR);return np.dstack([r,a]) if a is not None else r
def paint(im,k=4,mix=.75):
    p=cv2.xphoto.oilPainting(im[...,:3],k,1);p=cv2.edgePreservingFilter(p,flags=1,sigma_s=18,sigma_r=.25);return cv2.addWeighted(p,mix,im[...,:3],1-mix,0)
