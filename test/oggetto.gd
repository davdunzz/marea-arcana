extends Node3D
# foto di un modello solo: oggetto.tscn -- modello out x y z tx ty tz [+ …] [attore=id,x,y,z,anim]
func _ready():
	var a:=OS.get_cmdline_user_args(); var att:=""; var pose:=[]; var cur:=[]
	for x in a.slice(2):
		if x.begins_with("attore="): att=x.substr(7)
		elif x=="+": pose.append(cur); cur=[]
		else: cur.append(float(x))
	if cur.size()>=6: pose.append(cur)
	var B=load("res://game/bestie.gd")
	for m in a[0].split(","):
		if m.contains("@"):          # modello@nodo:x
			var mi:=MeshInstance3D.new(); mi.mesh=load("res://game/mats.gd").maglia(m.get_slice("@",0),m.get_slice("@",1).get_slice(":",0)); add_child(mi); mi.position.x=float(m.get_slice(":",1)); continue
		if m.begins_with("mestiere:"):          # mestiere:gesto:tempo:x:chi
			var z:=m.split(":"); var b2: Node3D=load("res://game/persone.gd").crea(z[4] if z.size()>4 else "bruno"); add_child(b2); b2.position.x=float(z[3]); var a2:=AnimationPlayer.new(); b2.add_child(a2); a2.add_animation_library("",load("res://game/pg.gd").libreria()); load("res://game/npc.gd").arma(b2,z[1]); a2.play(z[1]); a2.seek(float(z[2]),true); a2.speed_scale=0.0; continue
		if m.begins_with("bestia:"):
			var q:=m.split(":"); var b: Node3D
			match q[1]:
				"granchio": b=B.Granchio.new(); b.vel=float(q[2]) if q.size()>2 else 0.0; b.sotto=float(q[3]) if q.size()>3 else 0.0
				"golem": b=B.golem()
				"spaventapasseri": b=B.spaventapasseri()
				"affogato": b=B.affogato()
			add_child(b); if q[1]!="granchio": var an:=AnimationPlayer.new(); b.add_child(an); an.add_animation_library("",load("res://game/pg.gd").libreria()); if q.size()>2: an.play(q[2]); an.seek(float(q[3]) if q.size()>3 else 0.5,true)
			if q.size()>4: b.position.x=float(q[4])
			continue
		var n: Node3D=load("res://game/mats.gd").scena(m) if not m.begins_with("/") else _fuori(m); add_child(n)
		for p in n.find_children("*","AnimationPlayer",true,false): print(m," anim ",p.get_animation_list())
	if att!="":
		var q:=att.split(","); var p: Node3D=load("res://game/persone.gd").crea(q[0]); add_child(p); p.position=Vector3(float(q[1]),float(q[2]),float(q[3])); var an:=AnimationPlayer.new(); p.add_child(an); an.add_animation_library("",load("res://game/pg.gd").libreria()); an.play(q[4] if q.size()>4 else "fermo")
	var w:=WorldEnvironment.new(); var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.45,.52,.6); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.7,.75,.85); e.ambient_light_energy=.7; w.environment=e; add_child(w)
	var l:=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-45,35,0); l.shadow_enabled=true; add_child(l)
	var c:=Camera3D.new(); c.fov=60; add_child(c); var k:=0
	for q in pose:
		c.look_at_from_position(Vector3(q[0],q[1],q[2]),Vector3(q[3],q[4],q[5]))
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%d.jpg"%[a[1],k],0.9); k+=1
	OS.kill(OS.get_process_id())
func _fuori(p: String) -> Node3D:
	var d:=GLTFDocument.new(); var s:=GLTFState.new(); d.append_from_file(p,s); return d.generate_scene(s)
