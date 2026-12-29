#!/usr/bin/env python3
"""L'inglese. Ogni frase italiana del gioco e' la chiave della sua traduzione.
  lingua.py estrai            scrive /tmp/it.txt: le frasi numerate, file per file
  lingua.py manca             elenca le frasi senza traduzione
  lingua.py unisci file.txt   aggiunge a testi/en.json le righe «numero<TAB>inglese» (numeri di /tmp/it.txt)
  lingua.py aggiungi file.txt aggiunge le righe «italiano<TAB>inglese», e toglie le frasi che nel gioco non ci sono piu'"""
import re,sys,json,pathlib
R=pathlib.Path(__file__).resolve().parent.parent;EN=R/'testi/en.json'
ORD=['testi.gd','storia.gd','testi2.gd','storia2.gd','testi3.gd','storia3.gd','isole.gd','incarichi3.gd','scene.gd','scene3.gd','testi_inc.gd','incarichi.gd','arte.gd','magia.gd','pesca.gd','gioco.gd','ui.gd','diario.gd','menu.gd','comodi.gd','pianta.gd','foto.gd','lezioni.gd','scuola.gd','nemico.gd','npc.gd','barca.gd','pg.gd','muta.gd','tentacolo.gd','squalo.gd','tartaruga.gd','luoghi.gd','cielo.gd','suono.gd','g.gd']
NO=re.compile(r'^(\[[a-z]+\] |res://|user://|shader_type|AnimalArmature|Fish_Armature|MI_|(Light|Dark)?Wood$|Fabric$|Sartie$|Linux$|USER(NAME)?$|PIANO $|[a-z0-9_./*%:=\-|]+$|#|[A-Z][a-zA-Z]*_[A-Za-z_]+$|(g?t?x|gtx|gt|rx|rtx|radeon) [a-z]?[0-9]+$| mx$|Soup$|Node3D$|Narratore$|Voci in sala$|Voci oltre la porta$|Giorno $|Prova$|Xaverio$|ABCDEFGHJK|InternetGatewayDevice$|UDP$|Insieme$|da solo$|%s, amici %d|, %d ms$|LineEdit$|PROVA RETE $|\s*$)')
def frasi(f):
    s=f.read_text();out=[]
    for r in s.split('\n'):
        i=0;n=len(r)
        while i<n:
            c=r[i]
            if c=='#':break
            if c=='"':
                j=i+1;t=''
                while j<n and r[j]!='"':
                    if r[j]=='\\':t+={'n':'\n','t':'\t','"':'"','\\':'\\'}.get(r[j+1],r[j+1]);j+=2
                    else:t+=r[j];j+=1
                pre=r[:i].rstrip()[-1:];post=r[j+1:].lstrip()[:1]
                out.append((t,post==':',r[max(0,i-26):i]));i=j+1
            else:i+=1
    return out
def buona(t):
    if NO.match(t) or not re.search(r'[A-Za-zÀ-ú]{2}',t):return False
    return ' ' in t.strip() or bool(re.match(r'^[«…A-ZÀÈ]',t)) or t[-1:] in '.!?…'
# frasi che il programma compone con pezzi troppo corti per essere «frasi»
ALTRE={'dalle %d alle %d':'from %d to %d','poi':'then','mare':'sea','%s: «%s»':'%s: “%s”','«%s»':'“%s”','versione ':'version ','English':'English','Italiano':'Italiano','Lingua · Language':'Lingua · Language','%s  (%d/%d)':'%s  (%d/%d)','%s · %s. %s':'%s · %s. %s','%s · %s. %s.':'%s · %s. %s.','%s!':'%s!'}
def bello(t):
    # virgolette e apostrofi tipografici, come nei testi italiani
    t=re.sub(r'(^|[\s(\[—:«])"',r'\1“',t).replace('"','”');return t.replace("'",'’')
def tutte():
    v={};fs=[R/'game'/n for n in ORD if (R/'game'/n).exists()]+sorted(p for p in (R/'game').glob('*.gd') if p.name not in ORD+['lingua.gd'])
    for f in fs:
        for t,_,_ in frasi(f):
            if buona(t) and t not in v:v[t]=f.name
    return v
if __name__=='__main__':
    v=tutte();en=json.loads(EN.read_text()) if EN.exists() else {}
    if sys.argv[1]=='estrai':
        with open('/tmp/it.txt','w') as f:
            u=''
            for k,(t,n) in enumerate(v.items()):
                if n!=u:f.write(f'== {n}\n');u=n
                f.write(f'{k}\t'+t.replace('\n','\\n')+'\n')
        print(len(v),'frasi',sum(map(len,v)),'caratteri')
    if sys.argv[1]=='manca':
        m=[t for t in v if t not in en];print(len(m),'da tradurre');print('\n'.join(m[:60]));sys.exit(1 if m else 0)
    if sys.argv[1]=='unisci':
        l={}   # i numeri sono quelli di /tmp/it.txt, non quelli di adesso: il codice intanto puo' essere cambiato
        for r in open('/tmp/it.txt'):
            if re.match(r'\d+\t',r):k,t=r.rstrip('\n').split('\t',1);l[int(k)]=t.replace('\\n','\n')
        for r in open(sys.argv[2]):
            if '\t' in r:k,t=r.rstrip('\n').split('\t',1);t=t.replace('\\n','\n');en[l[int(k)]]=None if t=='-' else bello(t)
        en.update(ALTRE);EN.write_text(json.dumps(en,ensure_ascii=False,indent=0));print(len(en),'di',len(v))
    if sys.argv[1]=='aggiungi':
        for r in open(sys.argv[2]):
            if '\t' in r:k,t=r.rstrip('\n').split('\t',1);en[k.replace('\\n','\n')]=bello(t.replace('\\n','\n'))
        via=[k for k in en if k not in v and k not in ALTRE]
        for k in via:del en[k]
        en.update(ALTRE);EN.write_text(json.dumps(en,ensure_ascii=False,indent=0));print(len(en),'frasi, tolte',len(via))
