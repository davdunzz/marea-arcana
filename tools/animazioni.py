"""Altri gesti per tutti i personaggi: animazioni Mesh2Motion (CC0) lette da Blender e riportate sullo scheletro comune."""
import bpy,sys,math,numpy as np
from personaggi import *
A='/home/claude/mesh2motion/mesh2motion-assets/'
H='rigs/human/%s.blend';E_='emotes/animation-human-';I_='idles/animation-human-';T_='activities/animation-human-';M_='emotions/animation-human-';L_='locomotion/animation-human-';C_='combat/';B_='abilities/animation-human-';Z_='zombie/animation-human-';F_='motion-capture/animations/human/animation-human-%s.blend'
# nome -> (file, ciclo, fps)
CLIP={'saluta':(E_+'greeting',0),'annuisce':(E_+'head-nod',0),'applaude':(E_+'clapping',1),'canta':(E_+'singing',1),'balla2':(E_+'dance-charleston',1),'balla3':(E_+'dance-simple',1),
'arrabbiato':(M_+'angry',1),'confuso':(M_+'confused',1),'nega':(M_+'reject',0),'trema':(M_+'shiver',1),'piange':(M_+'sit-ground-crying',1),'stanco':(M_+'tired-hunched',1),'vittoria':(M_+'victory',1),
'conserte':(I_+'idle-foldarms',1),'ascolta':(I_+'idle-listening',1),'ringhiera':(I_+'idle-rail',1),'fermo2':(I_+'idle-a',1),'fermo3':(I_+'idle-subtle',1),'medita':(I_+'meditate',1),'prega':(I_+'pray',1),'siede_terra':(I_+'sit-ground-idle',1),'dorme':(I_+'sleeping',1),'inginocchia':(I_+'kneel',1),'lanterna':(I_+'idle-lantern',1),'ferito':(I_+'idle-hurt',1),
'martella':(T_+'hammering',1),'miete':(T_+'farm-harvest',1),'semina':(T_+'farm-plantseed',1),'innaffia':(T_+'farm-watering',1),'spacca':(T_+'chop-wood',1),'scava':(T_+'shovel-dig',1),'suona':(T_+'guitar-playing',1),'tamburo':(T_+'drumming',1),'beve':(T_+'consume',0),'bussa':(T_+'knock',0),'raccoglie':(T_+'pick-up',0),'tira_fune':(T_+'rope-pull',1),'scrive':(T_+'sitting-writing',1),
'lenza_lancia':('@fishing-cast',0),'lenza_tira':('@fishing-reel',1),'lenza_presa':('@fishing-catch',0),'esulta':('@cheer-two-arms',1),'esulta1':('@cheer-one-arms',1),'saluto':('@salute',0),'chiama':('@help-one-arm',1),
'trasporta':(L_+'walk-carry',1),'barcolla':(L_+'drunk-walk',1),'cammina_f':(L_+'walk-female',1),'guardingo':(L_+'walk-cautious',1),
'levita':(B_+'levitate-idle',1),'esplode':(B_+'two-hand-blast',0),'carica_magia':(B_+'power-up',1),'bastone':(C_+'melee/animation-human-staff-combo',0),'bastone2':(C_+'melee/animation-human-staff-spin',0),'fendente':(C_+'melee/animation-human-two-handed-overhead-slam',0),'spazzata':(C_+'melee/animation-human-two-handed-horizontal-swing',0),'stordito':(C_+'reactions/animation-human-dizzy',1),'travolto':(C_+'reactions/animation-human-hit-knockback',0),'cade':(C_+'reactions/animation-human-death-B',0),'cade2':(C_+'reactions/animation-human-death-C',0)}
CLIP.update({'morto_fermo':(Z_+'zombie-idle',1),'morto_cammina':(Z_+'zombie-walk',1),'morto_corre':(Z_+'zombie-run',1),'morto_attacca':(Z_+'zombie-scratch',0),'morto_urla':(Z_+'zombie-yell',0),'morto_sorge':(Z_+'zombie-rise',0)})
Z2Y=np.array([[1,0,0],[0,0,1],[0,-1,0]],float)
SRC=['root','pelvis','spine_01','spine_02','spine_03','neck_01','head']+[a+b for b in('_l','_r') for a in('clavicle','upperarm','lowerarm','hand','thigh','calf','foot','ball','index_01','index_02','index_03','middle_01','middle_02','middle_03','ring_01','ring_02','ring_03','pinky_01','pinky_02','pinky_03','thumb_01','thumb_02','thumb_03')]
TG=lambda n:'Head' if n=='head' else n
def leggi(f):
    bpy.ops.wm.open_mainfile(filepath=A+(F_%f[1:] if f[0]=='@' else H%f));o=[o for o in bpy.context.view_layer.objects if o.type=='ARMATURE'][0];sc=bpy.context.scene;a=o.animation_data.action if o.animation_data and o.animation_data.action else [a for a in bpy.data.actions][0];f0,f1=[int(round(x)) for x in a.frame_range]
    R0={n:np.array(o.data.bones[n].matrix_local)[:3,:3] for n in SRC if n in o.data.bones};P0=np.array(o.data.bones['pelvis'].matrix_local)[:3,3];fr=list(range(f0,f1+1,2)) if f1-f0>8 else list(range(f0,f1+1))
    if fr[-1]!=f1:fr.append(f1)
    RR=[];PP=[]
    for q in fr:
        sc.frame_set(q);ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());RR.append({n:np.array(ev.pose.bones[n].matrix)[:3,:3] for n in R0});PP.append(np.array(ev.pose.bones['pelvis'].matrix)[:3,3])
    return (np.array(fr)-f0)/sc.render.fps,R0,P0,RR,PP
def nz(m):return m/np.linalg.norm(m,axis=0)
def riporta(nome,f,ciclo):
    t,R0,P0,RR,PP=leggi(f);n=len(t);ordine=[k for k in NOMI if k in [TG(x) for x in R0] and k!='root'];inv={TG(x):x for x in R0};C={k:(Z2Y@nz(R0[inv[k]])).T@RW[IX[k]][:3,:3] for k in ordine};rot={IX[k]:np.zeros((n,4)) for k in ordine};tr={IX['pelvis']:np.zeros((n,3))};prev={};sc=PJ[IX['pelvis']][1]/P0[2]
    # il corpo guarda avanti anche se la ripresa era girata
    for i in range(n):
        TW={'root':RW[IX['root']][:3,:3]}
        for k in ordine:TW[k]=Z2Y@nz(RR[i][inv[k]])@C[k]
        for k in ordine:
            pn=NOMI[PAR[IX[k]]];R=TW.get(pn,RW[IX[pn]][:3,:3] if pn=='root' else TW.get('pelvis')).T@TW[k];q=m2q(R)
            if k in prev and prev[k]@q<0:q=-q
            prev[k]=q;rot[IX[k]][i]=q
        d=PJ[IX['pelvis']]+Z2Y@(PP[i]-P0)*sc;tr[IX['pelvis']][i]=(np.linalg.inv(RW[IX['root']])@np.array([*d,1]))[:3]
    return (nome+('-loop' if ciclo else ''),t,rot,tr)
if __name__=='__main__':
    solo=sys.argv[1:];out=[]
    for n,(f,c) in CLIP.items():
        if solo and n not in solo:continue
        try:x=riporta(n,f,c);out.append(x);print(n,len(x[1]),round(float(x[1][-1]),2),flush=True)
        except Exception as e:print('!!',n,f,repr(e)[:120])
    b=corpo('cm')[0];v=b[5].reshape(-1,3)[:2].ravel();b=[b[0],b[1],b[2],b[3],b[4],b[5][:6],b[6],b[7]];scrivi('anim2',[b],out);print(os.path.getsize(O+'anim2.glb')//1024,'KB')
