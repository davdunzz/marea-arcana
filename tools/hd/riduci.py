"""Ultima passata sulle tavole grandi: 1536 punti per strato (un punto ogni millimetro circa a grandezza naturale) e fronde a 2048, per non far pesare troppo il gioco. Si puo' rilanciare: salta cio' che e' gia' della misura giusta."""
import os;os.environ['OPENCV_IMGCODECS_WEBP_MAX_FILE_SIZE']='300000000'
import cv2,sys
H='/home/claude/marea-arcana/assets/'
T={'hd/strati':(7,1536),'hd/arrediA':(6,1536),'hd/arrediB':(5,1536),'tex/terreno':(4,1536),'hd/fr_pino1':(1,2048),'hd/fr_pino2':(1,2048),'hd/sagome':(1,3072),'hd/sagome2':(1,3072)}
for n,(c,l) in T.items():
    for k,q in(('d',88),('n',84)):
        f=f'{H}{n}_{k}.webp';im=cv2.imread(f,-1)
        if im is None:print('manca',f);continue
        if im.shape[1]<=c*l:print(n,k,'gia a posto',im.shape);continue
        h=round(im.shape[0]*c*l/im.shape[1]);a=cv2.resize(im,(c*l,h),interpolation=cv2.INTER_AREA);cv2.imwrite(f,a,[cv2.IMWRITE_WEBP_QUALITY,q]);print(n,k,im.shape,'->',a.shape,round(os.path.getsize(f)/1e6,1),'MB',flush=True)
