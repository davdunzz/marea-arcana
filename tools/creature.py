"""Creature: animali Quaternius (gia' animati) e drago di Mesh2Motion (CC0) con le sue animazioni unite."""
import shutil,os,sys
O='/home/claude/marea-arcana/assets/models/creature/';os.makedirs(O,exist_ok=True)
S='/home/claude/trebeljahr/quaternius-showcase/public/glb/'
for a,b in {'animals_pack/Wolf':'lupo','animals_pack/Stag':'cervo','animals_pack/Deer':'cerva','animals_pack/Fox':'volpe','animals_pack/Horse':'cavallo','animals_pack/Horse_White':'nuvola','animals_pack/Cow':'mucca','animals_pack/Donkey':'asino','animals_pack/ShibaInu':'cane','fish_pack/Whale':'balena','fish_pack/Dolphin':'delfino','fish_pack/Manta_ray':'manta','fish_pack/Fish1':'pesce1','fish_pack/Fish3':'pesce3','easy_enemies_pack/Spider':'ragno','easy_enemies_pack/Frog':'rana'}.items():shutil.copy(S+a+'.glb',O+b+'.glb')
import bpy
A='/home/claude/mesh2motion/mesh2motion-assets/'
def unisci(base,prefix,clips,out,arm='Armature',scala=1.0):
    bpy.ops.wm.open_mainfile(filepath=A+base)
    vl=bpy.context.view_layer.objects;ar=[o for o in vl if o.type=='ARMATURE'][0];print('ARM',ar.name,ar.library,ar.override_library is not None,len(ar.data.bones));me=[o for o in vl if o.type=='MESH' and any(m.type=='ARMATURE' and m.object==ar for m in o.modifiers)]
    tieni={}
    for n,f in clips.items():
        if A+prefix+f+'.blend'==A+base:
            a=[a for a in bpy.data.actions if not a.name.startswith(('RIG','X_'))][0];a.name='X_'+n;tieni[n]=a;continue
        prima=set(bpy.data.actions)
        with bpy.data.libraries.load(A+prefix+f+'.blend') as (src,dst):dst.actions=[a for a in src.actions if not a.startswith('RIG')][:1]
        for a in set(bpy.data.actions)-prima:a.name='X_'+n;tieni[n]=a
    for a in list(bpy.data.actions):
        if a not in tieni.values():bpy.data.actions.remove(a)
    if ar.animation_data is None:ar.animation_data_create()
    ar.animation_data.action=None
    for t in list(ar.animation_data.nla_tracks):ar.animation_data.nla_tracks.remove(t)
    for n,a in tieni.items():
        a.name=n;t=ar.animation_data.nla_tracks.new();t.name=n;st=t.strips.new(n,int(a.frame_range[0]),a)
        try:
            if hasattr(a,'slots') and len(a.slots):st.action_slot=a.slots[0]
        except Exception as e:print('slot',e)
    for i in bpy.data.images:
        if i.packed_file is None and i.name not in('Render Result','Viewer Node'):
            p=A+'3d-models/'+os.path.basename(i.filepath);print('img',i.name,os.path.exists(p));i.filepath=p if os.path.exists(p) else i.filepath
    try:
        vl.active=ar;bpy.ops.object.mode_set(mode='OBJECT')
    except Exception as e:print('modo',str(e)[:80])
    for o in vl:o.select_set(False)
    for o in [ar]+me:o.hide_set(False);o.hide_viewport=False;o.select_set(True)
    bpy.context.view_layer.objects.active=ar
    bpy.ops.export_scene.gltf(filepath=O+out,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_def_bones=False,export_optimize_animation_size=True,export_yup=True,export_frame_step=2)
    print(out,os.path.getsize(O+out)//1024,'KB',list(tieni))
unisci('rigs/dragon/animation-dragon-idle.blend','rigs/dragon/animation-dragon-',{'fermo':'idle','cammina':'walk','ruggito':'roar','attacca':'attack','fuoco':'fire-breath','vola':'fly-flap','plana':'fly-glide','decolla':'take-off','atterra':'land','colpito':'hurt','muore':'death'},'drago.glb')
