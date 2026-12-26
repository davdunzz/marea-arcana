extends Node3D
## primi piani dei volti: volti.tscn -- out.jpg anim tempo [bocca= palpebre= sopra= giro=] nomi...   (testa:file:pelle:peli:occhi = solo testa)
const Mats=preload("res://game/mats.gd")
const Persone=preload("res://game/persone.gd")
func _ready():
	var o:={"giro":"0","dist":"1","passo":".62","alto":"1.68","fig":""}; var nomi:=[]; var a:=OS.get_cmdline_user_args()
	for x in a.slice(3):
		if x.contains("="): o[x.get_slice("=",0)]=x.get_slice("=",1)
		else: nomi.append(x)
	var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.32,.38,.46); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.75,.82,.95); e.ambient_light_energy=.55; e.tonemap_mode=Environment.TONE_MAPPER_ACES; e.tonemap_white=6.0; var w:=WorldEnvironment.new(); w.environment=e; add_child(w)
	var l:=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-32,34,0); l.light_energy=1.7; l.shadow_enabled=true; l.shadow_bias=.02; l.directional_shadow_max_distance=12; l.light_color=Color(1,.95,.88); add_child(l)
	var al=load("res://game/pg.gd").libreria(); var cols:int=mini(int(o.get("cols","6")),nomi.size()); var i:=0; var ps:=float(o.passo)
	for n in nomi:
		var s:Node3D
		s=Persone.crea(n) if Persone.esiste(n) else Mats.scena(n if n.contains("/") else "personaggi/"+n)
		add_child(s); s.position=Vector3((i%cols)*ps,0,-(i/cols)*4.0); s.rotation_degrees.y=float(o.giro); s.position.y=-(i/cols)*ps
		if n.begins_with("testa:") or true:
			var p:=AnimationPlayer.new(); s.add_child(p); p.add_animation_library("",al); var an:PackedStringArray=a[1].split(","); p.play(an[i%an.size()]); p.seek(float(a[2]),true); p.speed_scale=0
		for m in s.find_children("*","MeshInstance3D",true,false):
			for q in o:
				var k:int=m.find_blend_shape_by_name(q)
				if k>=0: m.set_blend_shape_value(k,float(o[q]))
		i+=1
	var rows:=(nomi.size()-1)/cols+1; var c:=Camera3D.new(); c.projection=Camera3D.PROJECTION_ORTHOGONAL; c.size=maxf(rows*ps,cols*ps*get_viewport().get_visible_rect().size.y/get_viewport().get_visible_rect().size.x)*float(o.dist); add_child(c); c.position=Vector3((cols-1)*ps*.5,float(o.alto)-(rows-1)*ps*.5,4); c.current=true
	for k in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a[0],.92); for k in int(o.get("attesa","1")): await get_tree().process_frame
	OS.kill(OS.get_process_id())
