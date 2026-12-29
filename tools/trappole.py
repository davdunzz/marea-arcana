#!/usr/bin/env python3
"""La trappola dell'else: in GDScript «if a: x; if b: y» seguito da «else:» attacca l'else al secondo if, non al primo.
Il motore non dice niente e il gioco fa un'altra cosa. Qui si trovano tutti i casi.   python3 tools/trappole.py"""
import re,glob,os,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def pezzi(riga):
    ## le istruzioni di una riga, spezzate a «;» e «:» fuori da stringhe e parentesi
    t=re.sub(r'"(?:[^"\\]|\\.)*"|\'(?:[^\'\\]|\\.)*\'','""',riga).split('#')[0]; d=0; p=['']
    for i,c in enumerate(t):
        if c in '([{': d+=1
        elif c in ')]}': d-=1
        if d==0 and (c==';' or (c==':' and t[i+1:i+2]!='=')): p.append(''); continue
        p[-1]+=c
    return [x.strip() for x in p]
def main():
    guai=0
    for f in sorted(sum((glob.glob(os.path.join(R,d,'*.gd')) for d in ('boot','game','test')),[])):
        L=open(f,encoding='utf8').read().split('\n')
        for i in range(len(L)-1):
            a=re.match(r'\t*',L[i]).group(); b=re.match(r'\t*',L[i+1]).group()
            if a!=b or not re.match(r'(elif|else)\b',L[i+1].strip()) or not re.match(r'(if|elif|for|while)\b',L[i].strip()): continue
            if any(re.match(r'if\b',x) for x in pezzi(L[i].strip())[1:]): guai+=1; print(f'{os.path.relpath(f,R)}:{i+1}  {L[i].strip()[:120]}  ||  {L[i+1].strip()[:50]}')
    print('TRAPPOLE',guai); return 1 if guai else 0
if __name__=='__main__': sys.exit(main())
