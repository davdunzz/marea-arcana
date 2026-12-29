#!/usr/bin/env python3
"""Due giochi veri collegati fra loro: uno ospita, l'altro entra.   python3 tools/insieme.py   (con un numero: quel tanto di giochi insieme; con «barca»: solo la prova a bordo)"""
import subprocess,sys,os,tempfile,time
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def main(quanti=0,solo=''):
    d=tempfile.mkdtemp(); f=os.path.join(d,'codice.txt'); G=os.environ.get('GODOT','godot')
    chi=['ospita']+['entra%d'%k for k in range(2,quanti+1)] if quanti else ['ospita','entra']
    P=[subprocess.Popen([G,'--headless','--path',R,'--audio-driver','Dummy','res://test/insieme.tscn','--','fa='+k.rstrip('1234567890'),'codice='+f]+(['gruppo=%d=%d'%(i+1,quanti)] if quanti else [])+(['solo='+solo] if solo else []),stdout=open(os.path.join(d,k+'.log'),'w'),stderr=subprocess.STDOUT) for i,k in enumerate(chi)]
    t=time.time()
    while time.time()-t<420 and any(p.poll() is None for p in P): time.sleep(.5)
    guai=0
    for p,k in zip(P,chi):
        if p.poll() is None: p.kill(); print('INSIEME',k,'PROBLEMA non finisce'); guai+=1
        elif p.returncode: guai+=1
        for r in open(os.path.join(d,k+'.log'),errors='replace'):
            if r.startswith('INSIEME') or 'SCRIPT ERROR' in r or ('at:' in r and 'res://' in r) or 'rpc' in r.lower(): print(r.rstrip()[:260]); guai+='SCRIPT ERROR' in r
    print('INSIEME guai',guai,'in %d s'%(time.time()-t)); return 1 if guai else 0
if __name__=='__main__': sys.exit(main(*((int(sys.argv[1]),) if sys.argv[1:] and sys.argv[1].isdigit() else (0,sys.argv[1]) if sys.argv[1:] else ())))
