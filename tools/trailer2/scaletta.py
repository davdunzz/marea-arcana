"""La scaletta: quale ripresa, da che secondo, quante battute (2,5 s), quale sguardo."""
BAR=2.5;FPS=24;Q='/home/claude/lavoro/trailer2/'
# ripresa, da, battute, sguardo, volume dei suoi suoni (dB), altro
S=[('alba',.35,1.5,'alba',-4,{'apre':1.3,'espo':.86}),('nave1',.3,1,'notte',-3,{}),('nave2',.25,1,'notte',-5,{}),('affonda',.15,1.5,'fondo',-4,{}),('spiaggia',.9,1,'alba',-4,{'apre':.35}),
('lux',.45,2,'notte',-3,{'apre':.5}),
('vela',.9,1.5,'oro',-6,{}),('porto',.3,1,'giorno',-9,{}),('mulini',.4,.75,'oro',-9,{}),('cavallo',.6,.75,'oro',-6,{}),('astralba',1.8,.75,'oro',-10,{}),('astralba2',.9,1.25,'oro',-10,{}),('scale',.4,1,'dentro',-10,{}),('biblioteca',.5,.5,'dentro',-12,{}),('pozioni',.3,.5,'dentro',-9,{}),('scope',1.2,1,'oro',-6,{'espo':1.28}),
('erbe',.4,1,'notte',-6,{}),('calderone',.3,.5,'notte',-6,{}),('insieme',.3,1.5,'oro',-6,{'espo':1.15}),
('silenti',.3,1,'guerra',-6,{}),('ignis',1.35,.5,'guerra',-5,{}),('fulgur',.4,.5,'guerra',-5,{}),('duello',.3,.5,'guerra',-7,{}),('sorvolo',.6,.5,'giorno',-5,{}),('ruggito',.55,.75,'oro',-4,{}),('soffio',.45,1,'guerra',-5,{}),('tarta3',.4,.5,'oro',-6,{}),('vulcano',.1,.75,'guerra',-5,{}),
('muta1',.3,1,'guerra',-3,{}),('muta2',.1,1,'guerra',-2,{}),
('sfida',.3,1,'guerra',-6,{'lampo':.3}),('volo1',.2,1.5,'alba',-8,{}),('aurora',.3,1.5,'notte',-10,{}),
('titolo',.1,4,'alba',-8,{'chiude':1.6})]
VOCI=[('1','epico',1.0,0),('2','epico',4.35,0),('3','epico',9.3,0),('4','epico',15.5,0),('5','epico',21.1,0),('6','epico',31.1,0),('7','epico',46.35,0),('8','epico',50.35,1.5),('9','voragine',68.3,1),('10','epico',81.1,0),('11','epico',83.0,0)]
TESTI={'1':"C’è un mare che ricorda ogni cosa.",'2':"Tranne i nomi. Quelli, se li tiene.",'3':"Una notte si è preso il tuo.",'4':"Ma le tue mani ricordano la magia.",'5':"Davanti a te, un mondo intero.",'6':"E una scuola che ti aspettava.",'7':"E nessuno ha detto che devi farlo da solo.",'8':"Perché laggiù, qualcosa si è svegliato.",'9':"Come ti chiami?"}
def inizio(n):
    import os,json;p=Q+f'girati/{n}.json';return float(json.load(open(p))['t0']) if os.path.exists(p) else 0.
def tempi():
    t=0.;f=0;R=[]
    for s in S:
        t+=s[2]*BAR;q=round(t*FPS)-f;R.append((s,f,q));f+=q
    return R,f
if __name__=='__main__':
    R,f=tempi();print(f,'fotogrammi',f/FPS,'s');[print('%-11s %6.2f  %4.2f s'%(s[0],a/FPS,q/FPS)) for s,a,q in R]
