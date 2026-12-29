"""finale.py gruppo gruppo … : scrive film.json per le riprese definitive, coi tagli presi dalla scaletta"""
import sys,json;sys.path.insert(0,'/home/claude/lavoro/trailer2')
from scaletta import *
D={s[0]:(max(s[1]-.09,0),s[1]+s[2]*BAR+.22) for s in S}
J=[{'nome':g.replace(',','-'),'scene':g,'foto':'0','q':'3','ris':'1920x816','pezzo':'0/1','tagli':';'.join('%s=%.3f-%.3f'%(n,*D[n]) for n in g.split(','))} for g in sys.argv[1:]]
json.dump({'suoni':'','gruppi':J},open('/home/claude/film/test/film.json','w'),indent=0);print(len(J),'gruppi',round(sum(D[n][1]-D[n][0] for g in sys.argv[1:] for n in g.split(','))*24),'fotogrammi')
