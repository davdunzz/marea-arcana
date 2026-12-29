"""prendi.py : porta in girati/ le riprese definitive arrivate (l'ultima di ognuna) e i suoni registrati a parte; dice cosa manca"""
import os,shutil,json,sys
sys.path.insert(0,'/home/claude/lavoro/trailer2')
from scaletta import *
A='/tmp/w/a/';RUN=[x for x in (sys.argv[1:] or ['52592665516','52591316737','52586039775','52583304159'])]
# di queste vale solo la versione rifatta
SOLO={'muta1': ['52592665516'], 'muta2': ['52592665516'], 'sfida': ['52592665516'], 'tarta3': ['52592665516'], 'nave2': ['52591316737'], 'affonda': ['52591316737'], 'spiaggia': ['52591316737'], 'vela': ['52591316737'], 'duello': ['52591316737'], 'aurora': ['52591316737'], 'astralba2': ['52591316737'], 'scope': ['52586039775'], 'nave1': ['52600317036'], 'alba': ['52600317036'], 'cavallo': ['52600317036'], 'vulcano': ['52600317036'], 'insieme': ['52600317036'], 'fulgur': ['52602355664'], 'sorvolo': ['52602355664'], 'ruggito': ['52602355664'], 'calderone': ['52602355664'], 'volo1': ['52602355664','52583304159'], 'lux': ['52583304159'], 'porto': ['52583304159'], 'mulini': ['52583304159'], 'astralba': ['52583304159'], 'scale': ['52583304159'], 'biblioteca': ['52583304159'], 'pozioni': ['52583304159'], 'erbe': ['52583304159'], 'silenti': ['52583304159'], 'ignis': ['52583304159'], 'soffio': ['52583304159'], 'titolo': ['52583304159']}
nuove=[];manca=[]
for s in S:
    n=s[0];t=None
    for r in SOLO.get(n,RUN):
        for g in (os.listdir(A+r) if os.path.isdir(A+r) else []):
            if g.startswith('film-') and os.path.exists(f'{A}{r}/{g}/{n}.mp4'):t=f'{A}{r}/{g}/';break
        if t:break
    if not t:manca.append(n);continue
    d=Q+'girati/'
    if not os.path.exists(d+n+'.mp4') or os.path.getmtime(d+n+'.mp4')<os.path.getmtime(t+n+'.mp4') or os.path.getsize(d+n+'.mp4')!=os.path.getsize(t+n+'.mp4'):
        for e in('.mp4','.wav','.json'):shutil.copy2(t+n+e,d+n+e)
        nuove.append(n);v=Q+f'scene/{n}.mp4';os.path.exists(v) and os.remove(v)
    q=Q+f'suoni9/{n}.wav'
    if os.path.exists(q):
        a=json.load(open(Q+f'suoni9/{n}.json'))['t0'];b=json.load(open(d+n+'.json'))['t0']
        if abs(a-b)>.05:print('tempi diversi',n,a,b)
        shutil.copy2(q,d+n+'.wav')
print('nuove:',*nuove);print('mancano:',*manca)
