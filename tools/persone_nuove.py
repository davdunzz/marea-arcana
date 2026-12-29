"""Persone dei paesi nuovi: le aggiunge a assets/persone.json e ne fa la testa, senza rifare le altre.   python3 tools/persone_nuove.py [cartella di uscita]"""
import json,os,sys
QUI=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
N={
"sarda":{"c":"cf_s2","t":"8fa8b8","v":["2f4a68","4a4a48","7a3a30"],"oro":"c0a060","pelle":"b8785a","peli":"e0dcd4","occhi":"blue","testa":{"sesso":"f","eta":2.0,"peso":.62,"ciglio":7,"capelli":"nodo","testa":"fazzoletto","rosa":1.7,"tratti":{"head/head-round":.3}}},
"tonno":{"c":"cm_c","t":"d0c8b0","v":["3a5570","5a4a38","2a3a4a"],"oro":"c0a060","pelle":"a8684a","peli":"2a1c14","occhi":"brown","testa":{"sesso":"m","eta":1.45,"peso":.95,"muscoli":.7,"ciglio":12,"capelli":"short04","barba":"piena","rosa":1.8,"tratti":{"head/head-round":.7}}},
"girandola":{"c":"cf_sg","t":"e8dcc0","v":["b5762a","6a5a44","e0c080"],"oro":"c0a060","pelle":"d9a58a","peli":"8a3a1a","occhi":"green","testa":{"sesso":"f","eta":1.5,"peso":.72,"ciglio":3,"capelli":"nodo","testa":"paglia","rosa":1.9}},
"pippo":{"c":"cm2","t":"c86a4a","v":["4a6a3a","6a5a44","d0a040"],"oro":"c0a060","pelle":"c98e68","peli":"2a1a12","occhi":"brown","testa":{"sesso":"m","eta":.08,"ciglio":5,"capelli":"short02","rosa":2.0,"tratti":{"head/head-round":.5}}},
"tizzo":{"c":"cm_c","t":"6a6460","v":["3a3230","3a3430","5a2a20"],"oro":"c0a060","pelle":"8a5a40","peli":"1c1612","occhi":"brown","testa":{"sesso":"m","eta":1.7,"peso":.45,"muscoli":.75,"ciglio":9,"capelli":"short02","barba":"lunga","rosa":1.2,"tratti":{"nose/nose-hump-incr":.7}}},
"ghianda":{"c":"cf_s2","t":"a8a078","v":["4a5a34","5a4a30","6a7a3a"],"oro":"c0a060","pelle":"c89878","peli":"b8b4a8","occhi":"green","testa":{"sesso":"f","eta":2.0,"peso":.28,"ciglio":11,"capelli":"long01","rosa":1.3,"tratti":{"chin/chin-prominent-incr":.5}}},
"gnomone":{"c":"prof_m","v":["4a3a5a","d8ccb0","3a2c48"],"oro":"d0a850","pelle":"d8a890","peli":"f0ece4","occhi":"ice","testa":{"sesso":"m","eta":2.0,"peso":.25,"ciglio":5,"capelli":"short01","barba":"pizzetto","occhiali":True,"rosa":1.0,"tratti":{"nose/nose-scale-vert-incr":.6}}},
"mattina":{"c":"cf_s2","t":"f0c0a0","v":["d08a5a","6a5a44","f0dcb0"],"oro":"c0a060","pelle":"e4b494","peli":"b0703a","occhi":"lightblue","testa":{"sesso":"f","eta":.06,"ciglio":7,"capelli":"ponytail01","rosa":2.1}},
"bussola":{"c":"rm","t":"c8b890","v":["5a2a34","6a5a44","b5852a"],"oro":"c0a060","pelle":"7a4a2e","peli":"d8d4cc","occhi":"brown","testa":{"sesso":"m","eta":1.9,"peso":.7,"etnia":{"caucasian":.4,"african":.6},"ciglio":9,"capelli":"short04","barba":"corta","testa":"fazzoletto","orecchini":True}}}
if __name__=='__main__':
    p=QUI+'/assets/persone.json'; d=json.load(open(p)); fuori=sys.argv[1] if len(sys.argv)>1 else QUI+'/assets/teste/'
    if len(sys.argv)<2: d.update(N); open(p,'w').write(json.dumps(d,ensure_ascii=False)); sys.exit()
    sys.path.insert(0,QUI+'/tools'); import teste as T
    print('uscita',T.RAW if hasattr(T,'RAW') else '?'); T.RAW=fuori; T.OT=fuori; os.makedirs(fuori,exist_ok=True); T.fai('medio','m',1.1,ciglio=1,barba_='piena')
    # prima tutti gli altri, nello stesso ordine di sempre: chi usa per primo un taglio di capelli decide quali punti restano sotto al cappello
    def lum(h): return (int(h[:2],16)*.35+int(h[2:4],16)*.5+int(h[4:],16)*.15)/255
    for k,v in d.items():
        if k not in N and 'testa' in v: t=dict(v['testa']); [t.__setitem__(a+'_',t.pop(a)) for a in('barba','testa','occhiali','orecchini') if a in t]; T.fai(k,lum=lum(v['peli']),**t)
    for k,v in N.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]: continue
        t=dict(v['testa']); [t.__setitem__(a+'_',t.pop(a)) for a in('barba','testa','occhiali','orecchini') if a in t]; h=v['peli']
        print(k,T.salva(k,T.fai(k,lum=(int(h[:2],16)*.35+int(h[2:4],16)*.5+int(h[4:],16)*.15)/255,**t))//1024,'KB',flush=True)
