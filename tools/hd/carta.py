"""La carta del mondo, grande e disegnata: rilievo, boschi albero per albero, campi, strade, onde. Le case dei paesi le disegna il gioco sopra, cosi' restano nitide a ogni ingrandimento.
   python3 tools/hd/carta.py brumaria 3072 ; … isola 2048"""
import sys,json,math,os
import numpy as np,cv2
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/')
def leggi(W,n):
    p=W+'altezza_z.bin'
    if os.path.exists(p): import zstandard; b=zstandard.ZstdDecompressor().decompress(open(p,'rb').read(),max_output_size=n*n*4)
    else: b=open(W+'altezza.bin','rb').read()
    return np.frombuffer(b,np.float32).reshape(n,n)
def carta(nome,N):
    W=A+f'world/{nome}/'; j=json.load(open(W+'mappa.json')); n=int(j['n']); cella=j['cella']; meta=(n-1)/2*cella; k=2*meta/N      # metri per punto
    r=np.random.default_rng(3)
    h=cv2.resize(leggi(W,n).copy(),(N,N),interpolation=cv2.INTER_CUBIC); ct=cv2.resize(cv2.imread(W+'controllo.png',-1),(N,N),interpolation=cv2.INTER_CUBIC); bi=cv2.resize(cv2.imread(W+'bioma.png',-1),(N,N),interpolation=cv2.INTER_CUBIC)
    pj=A+'dati/paesi.json'; paesi=json.load(open(pj)) if nome=='brumaria' else {}      # le strade nuove fra un paese e l'altro
    pi=np.zeros((N,N),np.uint8)
    for t in paesi.values():
        if 'strada' in t: cv2.polylines(pi,[np.array([[(p[0]+meta)/k*16,(p[1]+meta)/k*16] for p in t['strada'][0]],np.int32)],False,235,max(2,round(t['strada'][1]*.8/k)),cv2.LINE_AA,4)
    ct=ct.copy(); ct[...,2]=np.maximum(ct[...,2],cv2.GaussianBlur(pi,(0,0),.8))
    # cv2: B G R A = bosco, selciato, terra, erba  /  palude… (stesso ordine del gioco: r ambra, g umido, b neve)
    ns=np.zeros((N,N),np.float32)
    for q,a in((5,.45),(16,.25),(90,.18),(420,.12)): ns+=cv2.resize(r.random((q,q)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)*a
    ns=(ns-ns.min())/(ns.max()-ns.min()); P=np.array((188,221,238),np.float32)
    hb=cv2.GaussianBlur(h,(0,0),1.6*N/3072); gx=cv2.Sobel(hb,cv2.CV_32F,1,0,ksize=3)/8/k; gy=cv2.Sobel(hb,cv2.CV_32F,0,1,ksize=3)/8/k
    hl=cv2.GaussianBlur(h,(0,0),9*N/3072); lx=cv2.Sobel(hl,cv2.CV_32F,1,0,ksize=3)/8/k; ly=cv2.Sobel(hl,cv2.CV_32F,0,1,ksize=3)/8/k
    luce=np.clip(1-(gx+gy)*.55-(lx+ly)*.45,.40,1.38); terra=h>0
    f=lambda c,i:c[...,i].astype(np.float32)/255
    out=np.empty((N,N,3),np.float32); base=P*(.86+.17*ns[...,None])
    def tinta(m,col,q): 
        v=m[...,None]*q; np.multiply(L,1-v,out=L); np.add(L,np.array(col,np.float32)*v,out=L)
    L=base*np.array((.84,.96,.97),np.float32); tinta(f(bi,1)*.9,(92,132,112),.50); tinta(f(bi,2),(72,138,214),.42); tinta(f(ct,0),(96,142,118),.22); tinta(np.clip(f(bi,0),0,1),(250,248,242),.80)
    nudo=np.clip(np.hypot(gx,gy)*1.5-.75,0,1); tinta(nudo*(1-f(bi,0)*.6),(128,146,160),.50)
    L*=luce[...,None]
    # curve di livello leggere, ogni 12 metri
    fr=np.abs(((hb/12)+.5)%1-.5)*12/np.maximum(np.hypot(cv2.Sobel(hb,cv2.CV_32F,1,0,ksize=3)/8,cv2.Sobel(hb,cv2.CV_32F,0,1,ksize=3)/8),.02); m=np.clip(1.1-fr,0,1)*(h>4); L*=(1-.16*m)[...,None]
    tinta(np.clip(f(ct,2)*1.35,0,1)*(1-f(bi,0)*.35),(70,104,146),.72); tinta(np.clip(f(ct,1)*1.2,0,1),(118,128,140),.55)
    d=cv2.distanceTransform((~terra).astype(np.uint8),cv2.DIST_L2,5)*(3072/N); sea=base*np.array((1.02,.93,.78),np.float32); on=np.clip((np.sin(d*.34)-.35)*3,0,1)*np.exp(-d/46.); sea=sea*(1-.40*on[...,None])+np.array((132,108,66),np.float32)*.40*on[...,None]; sea*=(1-.10*np.exp(-d/150.))[...,None]
    c=np.where(terra[...,None],L,sea); del L,sea
    im=np.clip(c,0,255).astype(np.uint8); del c
    # campi coltivati: solchi
    # boschi: ogni albero e' un ciuffo con la sua ombra
    F=np.fromfile(W+'flora.bin',np.float32).reshape(-1,16); S=N/3072
    PA={'quercia':((62,118,104),4.3),'frassino':((70,130,112),4.0),'betulla':((92,156,140),3.2),'pino':((66,96,74),3.1),'salice':((92,146,126),4.4),'palma':((84,150,120),2.6),'secco':((96,116,132),2.2)}
    al=[]
    for s in j['flora']:
        g=next((x for x in PA if s.startswith(x)),None)
        if not g: continue
        q=j['flora'][s]; o=int(q['o']); v=F[o:o+int(q['n'])]; sc=np.linalg.norm(v[:,[0,4,8]],axis=1); x=(v[:,3]+meta)/k; y=(v[:,11]+meta)/k
        for a,b,t in zip(x,y,sc): al.append((b,a,g,t))
    vie=[]
    occ=np.zeros((N,N),np.uint8)
    for t in paesi.values():
        for q in t['case']: cv2.circle(occ,(int((q[1]+meta)/k),int((q[2]+meta)/k)),int(9/k),1,-1)
        if 'strada' in t: cv2.circle(occ,(int((t['centro'][0]+meta)/k),int((t['centro'][1]+meta)/k)),int(22/k),1,-1)
        for v in t['vie']+([t['strada']] if 'strada' in t else []): cv2.polylines(occ,[np.array([[(p[0]+meta)/k,(p[1]+meta)/k] for p in v[0]],np.int32)],False,1,int(max(2,(v[1]+4)/k)))
    al.sort(); sh=4; F_=1<<sh
    amb=cv2.resize(cv2.imread(W+'bioma.png',-1),(N,N),interpolation=cv2.INTER_AREA)
    for y,x,g,t in al:
        X,Y=int(x),int(y)
        if not(3<=X<N-3 and 3<=Y<N-3) or occ[Y,X]: continue
        col,R=PA[g]; R=R*S*min(max(t,.6),1.5); col=np.array(col,np.float32); b=amb[Y,X]
        if b[2]>110 and g!='pino': col=np.array((58,124,206) if (X*7+Y*3)%3 else (52,92,190),np.float32)
        if b[0]>110: col=col*.45+np.array((235,235,230),np.float32)*.55
        z=.90+.24*((X*13+Y*29)%17)/17; col=col*z*(.80+.20*luce[Y,X]); p=(int(x*F_),int(y*F_)); q=lambda w,e:(int((x+w*S)*F_),int((y+e*S)*F_))
        cv2.circle(im,q(1.5,1.6),int(R*F_),tuple(int(v*.40+im[Y,X,i]*.25) for i,v in enumerate(col)),-1,cv2.LINE_AA,sh); cv2.circle(im,p,int(R*F_),tuple(int(v) for v in np.clip(col*.86,0,255)),-1,cv2.LINE_AA,sh); cv2.circle(im,q(-R/S*.28,-R/S*.30),int(R*.55*F_),tuple(int(v) for v in np.clip(col*1.22,0,255)),-1,cv2.LINE_AA,sh)
    e=cv2.morphologyEx(terra.astype(np.uint8),cv2.MORPH_GRADIENT,np.ones((3,3))); e=cv2.GaussianBlur(e.astype(np.float32),(0,0),.8)[...,None]; im=(im*(1-e*.75)+np.array((40,52,76))*e*.75).astype(np.uint8)
    # bordo che sfuma, come carta vecchia
    x=np.minimum(np.arange(N),N-1-np.arange(N)).astype(np.float32)*3072/N; g=np.minimum(x[None],x[:,None]); im=(im*np.clip(.60+.40*np.clip(g/190.+ns*.25,0,1),0,1)[...,None]).astype(np.uint8)
    cv2.imwrite(A+f'ui/mappa_{nome}.webp',im,[cv2.IMWRITE_WEBP_QUALITY,84]); print(nome,N,len(al),'alberi',os.path.getsize(A+f'ui/mappa_{nome}.webp')//1024,'KB')
if __name__=='__main__': carta(sys.argv[1],int(sys.argv[2]))
