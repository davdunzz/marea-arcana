#!/usr/bin/env python3
"""Due giochi veri collegati fra loro: uno ospita, l'altro entra.   python3 tools/insieme.py"""
import subprocess,sys,os,tempfile,time
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def main(muto=False):
    d=tempfile.mkdtemp(); f=os.path.join(d,'codice.txt'); G=os.environ.get('GODOT','godot')
    P=[subprocess.Popen([G,'--headless','--path',R,'--audio-driver','Dummy','res://test/insieme.tscn','--','fa='+k,'codice='+f],stdout=open(os.path.join(d,k+'.log'),'w'),stderr=subprocess.STDOUT) for k in ('ospita','entra')]
    t=time.time()
    while time.time()-t<420 and any(p.poll() is None for p in P): time.sleep(.5)
    guai=0
    for p,k in zip(P,('ospita','entra')):
        if p.poll() is None: p.kill(); print('INSIEME',k,'PROBLEMA non finisce'); guai+=1
        elif p.returncode: guai+=1
        for r in open(os.path.join(d,k+'.log'),errors='replace'):
            if r.startswith('INSIEME') or 'SCRIPT ERROR' in r or ('at:' in r and 'res://' in r) or 'rpc' in r.lower(): print(r.rstrip()[:260]); guai+='SCRIPT ERROR' in r
    print('INSIEME guai',guai,'in %d s'%(time.time()-t)); return 1 if guai else 0
if __name__=='__main__': sys.exit(main())
