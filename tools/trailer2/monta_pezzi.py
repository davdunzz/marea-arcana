"""monta_pezzi.py : sviluppa solo le scene di cui e' arrivata la ripresa e che non sono ancora pronte"""
import sys,os;sys.path.insert(0,'/home/claude/lavoro/trailer2')
from monta import *
if __name__=='__main__':
    R,F=tempi();T=[a for a in R if os.path.exists(Q+f'girati/{a[0][0]}.mp4') and not os.path.exists(Q+f'scene/{a[0][0]}.mp4')]
    with ProcessPoolExecutor(2) as P:
        for n,e in P.map(scena,T):print(n,e or 'ok',end=' ',flush=True)
    print()
