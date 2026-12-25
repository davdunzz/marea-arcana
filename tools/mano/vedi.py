"""Anteprima veloce con Blender: vedi(uscita, [(V, quads, colore, liscio, rugosita')], occhio, mira, fov)"""
import bpy,numpy as np,math
from mathutils import Vector,Matrix
def pulisci():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def oggetto(n,V,F,col=(.8,.6,.5),liscio=True,ru=.5,sub=0,cols=None,metal=0,sss=0.):
    me=bpy.data.meshes.new(n);me.from_pydata([tuple(v) for v in V],[],[tuple(int(i) for i in f) for f in F]);me.update();o=bpy.data.objects.new(n,me);bpy.context.scene.collection.objects.link(o)
    if liscio:me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    m=bpy.data.materials.new(n);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*col,1);p.inputs['Roughness'].default_value=ru;p.inputs['Metallic'].default_value=metal
    if sss:p.inputs['Subsurface Weight'].default_value=sss;p.inputs['Subsurface Radius'].default_value=(.6,.2,.1);p.inputs['Subsurface Scale'].default_value=.02
    if cols is not None:
        a=me.color_attributes.new('Col','FLOAT_COLOR','POINT');a.data.foreach_set('color',np.concatenate([cols,np.ones((len(cols),1))],1).ravel().astype('f4'));t=m.node_tree.nodes.new('ShaderNodeVertexColor');t.layer_name='Col';m.node_tree.links.new(t.outputs[0],p.inputs['Base Color'])
    me.materials.append(m)
    if sub:s=o.modifiers.new('s','SUBSURF');s.levels=sub;s.render_levels=sub
    return o
def scatta(out,occhio,mira,fov=40,w=960,h=720,camp=24,su=(0,1,0),luce=(-.5,1,.6),forza=3.2):
    sc=bpy.context.scene;cam=bpy.data.cameras.new('c');cam.angle=math.radians(fov);cam.clip_start=.001;co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co)
    e,t,u=Vector(occhio),Vector(mira),Vector(su);z=(e-t).normalized();x=u.cross(z).normalized();y=z.cross(x);M=Matrix((x,y,z)).transposed().to_4x4();M.translation=e;co.matrix_world=M;sc.camera=co
    l=bpy.data.lights.new('l','SUN');l.energy=forza;l.angle=.15;lo=bpy.data.objects.new('l',l);sc.collection.objects.link(lo);d=Vector(luce).normalized();lo.rotation_mode='QUATERNION';lo.rotation_quaternion=d.to_track_quat('Z','Y')
    wo=bpy.data.worlds.new('w');sc.world=wo;wo.use_nodes=True;wo.node_tree.nodes['Background'].inputs[0].default_value=(.55,.65,.8,1);wo.node_tree.nodes['Background'].inputs[1].default_value=.75
    sc.render.engine='CYCLES';sc.cycles.samples=camp;sc.cycles.use_denoising=False;sc.cycles.max_bounces=3;sc.render.resolution_x=w;sc.render.resolution_y=h;sc.render.filepath=out;sc.render.image_settings.file_format='JPEG';sc.view_settings.view_transform='Standard';bpy.ops.render.render(write_still=True)
    for q in(co,lo):bpy.data.objects.remove(q)
