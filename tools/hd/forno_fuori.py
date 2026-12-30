"""Cuoce la luce delle stanze sui computer di GitHub (ramo forno): qui si costruisce la stanza, la' si fanno i conti, qui torna il risultato.
  manda comune:px=34,spp=96 studio:…   |   apri <stanza> (lo usa il computer di GitHub)   |   ritira <numero della corsa>"""
import sys,os,json,lzma,pickle,subprocess,shutil,glob,numpy as np
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))+'/';F='/home/claude/fornace/'
def pl(a):b=np.ascontiguousarray(a);return np.frombuffer(b.tobytes(),np.uint8).reshape(-1,b.dtype.itemsize).T.tobytes()
def lp(b,t,forma):n=np.dtype(t).itemsize;return np.frombuffer(np.frombuffer(b,np.uint8).reshape(n,-1).T.tobytes(),t).reshape(forma)
def chiudi(k):
    d,bl=pickle.load(open(R+f'build/luce/{k}.geo','rb'));o=bytearray();h=[]
    for n,(P,N,U,I) in bl.items():
        l=[pl(np.diff(np.round(P*20000).astype(np.int32),axis=0,prepend=0).astype(np.int32)),pl(np.diff(np.round(N*8000).astype(np.int16),axis=0,prepend=0).astype(np.int16)),pl(U.astype(np.float32).T.copy()),pl(np.diff(I.astype(np.int32).ravel(),prepend=0).astype(np.int32))];h.append((n,len(P),U.shape[1],len(I)))
        for x in l:o+=x
    os.makedirs(F+'forno',exist_ok=True);d['col']=[(np.asarray(p,np.float32),np.asarray(i,np.int32)) for p,i in d['col']];z=lzma.compress(pickle.dumps((d,h,bytes(o))),preset=6);open(F+f'forno/{k}.xz','wb').write(z);return len(z)
def apri(k):
    d,h,o=pickle.loads(lzma.decompress(open(R+f'forno/{k}.xz','rb').read()));bl={};q=0
    def pr(n):
        nonlocal q
        q+=n;return o[q-n:q]
    for n,v,u,t in h:P=np.cumsum(lp(pr(v*12),np.int32,(v,3)),axis=0)/20000;N=np.cumsum(lp(pr(v*6),np.int16,(v,3)).astype(np.int32),axis=0)/8000;U=lp(pr(v*u*4),np.float32,(u,v)).T;I=np.cumsum(lp(pr(t*12),np.int32,(t*3,)).astype(np.int64)).reshape(-1,3);bl[n]=(P.astype(np.float32),N.astype(np.float32),U.copy(),I.astype(np.int32))
    os.makedirs(R+'build/luce',exist_ok=True);pickle.dump((d,bl),open(R+f'build/luce/{k}.geo','wb'))
def sh(*a,dove=F):return subprocess.run(a,cwd=dove,check=True,capture_output=True,text=True).stdout.strip()
if __name__=='__main__':
    c=sys.argv[1]
    if c=='apri':apri(sys.argv[2])
    elif c=='manda':
        sh('git','merge','-q','--no-edit','-X','theirs','interni');l=[]
        for a in sys.argv[2:]:k,_,op=a.partition(':');print(k,round(chiudi(k)/1e6,2),'MB');l.append({'stanza':k,'op':op.replace(',',' ')})
        json.dump(l,open(F+'forno/lista.json','w'),indent=1);sh('git','add','-A');sh('git','commit','--allow-empty','-qm','Forno: '+' '.join(x['stanza'] for x in l)+' [skip ci]' if 0 else 'Forno: '+' '.join(x['stanza'] for x in l));sh('git','push','-q','-u','origin','forno');print('spinto')
    elif c=='ritira':
        T='/tmp/w/ritirate/';shutil.rmtree(T,ignore_errors=True);sh('gh','run','download',sys.argv[2],'-R','davdunzz/marea-arcana','-D',T,dove=R);J=R+'assets/dati/scuola.json';dati=json.load(open(J))
        for g in sorted(glob.glob(T+'*/')):
            k=os.path.basename(g[:-1]).replace('stanza-','')
            for p in glob.glob(g+'**',recursive=True):
                n=os.path.basename(p)
                if n.endswith('.glb'):shutil.copy(p,R+'assets/models/scuola/'+n)
                elif n.endswith('_p.bin'):shutil.copy(p,R+'assets/luce/'+n)
                elif n.endswith('.raw'):os.makedirs(R+'build/luce',exist_ok=True);shutil.copy(p,R+'build/luce/'+n)
                elif n=='scuola.json':dati[k]=json.load(open(p))[k]
            print('ritirata',k)
        json.dump(dati,open(J,'w'),separators=(',',':'))
