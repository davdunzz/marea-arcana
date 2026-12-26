"""Scarica i materiali scansionati (Poly Haven e ambientCG, CC0) dalle copie pubbliche su github.com/zuujis-cc0.
uso: scarica.py nome nome …   (nomi Poly Haven, oppure ambientCG come Grass004)      controlla ogni file con l'impronta del suo elenco"""
import json,sys,os,subprocess,hashlib,glob
B=os.environ.get('FONTI','/home/claude/fonti/zuujis/');I=json.load(open(B+'indice.json'));DOVE={}
for d,p,t,f in I:
    if d.startswith(('polyhaven','ambientcg')):DOVE[p.split('/')[-1]]=(d,p)
def cartella(n):d,p=DOVE[n];return f'{B}{d}/{p}/'+('2k/' if d.startswith('poly') else '2K-JPG/')
def prendi(nomi):
    per={}
    for n in nomi:
        if n not in DOVE:print('manca',n);continue
        if not os.path.isdir(cartella(n)):per.setdefault(DOVE[n][0],[]).append(DOVE[n][1]+('/2k/*' if DOVE[n][0].startswith('poly') else '/2K-JPG/*.jpg'))
    for d,l in per.items():
        q=[]
        for p in l:q+=[p] if not p.endswith('/2k/*') else [p,p.replace('/2k/*','/2k/textures/*')]
        r=subprocess.run(['prendi',d,'MANIFEST.tsv',*q],capture_output=True,text=True);t=(r.stdout+r.stderr).strip()
        if t:print(d,t[-200:])
    male=0;tot=0
    for n in nomi:
        if n not in DOVE:continue
        d,p=DOVE[n];M={x.split('\t')[0]:x.split('\t') for x in open(f'{B}{d}/MANIFEST.tsv').read().split('\n')[1:] if x}
        fs=[f for f in glob.glob(glob.escape(cartella(n))+'**/*',recursive=True) if os.path.isfile(f)]
        if not fs:print('vuoto',n);male+=1;continue
        for f in fs:
            k=os.path.relpath(f,B+d);tot+=os.path.getsize(f)
            if k in M and hashlib.sha256(open(f,'rb').read()).hexdigest()!=M[k][2]:print('IMPRONTA DIVERSA',k);male+=1
    print(len(nomi),'richiesti',f'{tot/1e6:.0f} MB','problemi',male)
if __name__=='__main__':prendi(sys.argv[1:])
