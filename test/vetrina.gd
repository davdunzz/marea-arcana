extends Node3D
## Vetrina: modelli del gioco sotto il cielo vero, senza caricare il mondo.   -- dir=/tmp/v ora=10 q=3 "m=edifici/casa1:x:z:giro" "nome=x,y,z,tx,ty,tz" …
const G = preload("res://game/g.gd"); const Mats = preload("res://game/mats.gd"); const Cielo = preload("res://game/cielo.gd")
func _ready() -> void:
	var o := {"dir": "/tmp/v", "ora": "10", "q": "2", "notte": "", "suolo": "1", "fov": "60"}; var cam := []; get_viewport().disable_3d = true
	for a in OS.get_cmdline_user_args(): if a.begins_with("nubi="): Cielo.nubi_q = int(a.substr(5))
	if Cielo.nubi_q < 0: Cielo.nubi_q = 0
	var c := Cielo.new(); add_child(c); G.cielo = c; c.scorre = false
	for a in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0); var v := a.substr(k.length() + 1)
		if k == "m":
			var q := v.split(":"); var n: Node3D
			if q[0].begins_with("/"):
				var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(q[0], s, 8); n = d.generate_scene(s); Mats.applica(n, {}); var lo: String = o.get("lod", "0"); for x in n.find_children("*", "MeshInstance3D", true, false): x.visible = not (String(x.name).contains("colonly") or String(x.name).ends_with("_1" if lo == "0" else "_0"))
			elif q[0].begins_with("@"): var B = load("res://game/bestie.gd"); n = B.Granchio.new() if q[0] == "@granchio" else B.call(q[0].substr(1))
			elif load("res://game/persone.gd").esiste(q[0]): n = load("res://game/persone.gd").crea(q[0])
			else: n = Mats.scena(q[0])
			add_child(n); n.position = Vector3(float(q[1]) if q.size() > 1 else 0.0, float(q[4]) if q.size() > 4 else 0.0, float(q[2]) if q.size() > 2 else 0.0); n.rotation_degrees.y = float(q[3]) if q.size() > 3 else 0.0; if q.size() > 5: n.scale = Vector3.ONE * float(q[5])
			for x in n.find_children("*", "AnimationPlayer", true, false): for y in x.get_animation_list(): if y.ends_with(o.get("anim", "Idle")): x.play(y); x.advance(0.4)
			if q[0] != "@granchio" and not q[0].contains("creature/") and not n.find_children("*", "Skeleton3D", true, false).is_empty():
				var ap := AnimationPlayer.new(); n.add_child(ap); ap.add_animation_library("", load("res://game/pg.gd").libreria()); ap.play(o.get("posa", "fermo3")); ap.advance(0.6)
			var tr := 0; for x in n.find_children("*", "MeshInstance3D", true, false): if x.visible and x.mesh is ArrayMesh: for i in x.mesh.get_surface_count(): tr += x.mesh.surface_get_array_index_len(i) / 3
			print("modello ", q[0], " tri ", tr)
		elif v.count(",") >= 5: cam.append([k, v.split(",")])
		else: o[k] = v
	c.ora = float(o.ora); if o.has("cop"): c.copertura = float(o.cop)
	c.qualita(int(o.q)); if o.has("piove"): c.tempesta = float(o.piove); c.tempesta_mira = c.tempesta
	if o.suolo == "1": var p := MeshInstance3D.new(); p.mesh = PlaneMesh.new(); p.mesh.size = Vector2(300, 300); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.36, 0.33, 0.27); m.roughness = 1.0; p.material_override = m; add_child(p)
	var k := Camera3D.new(); k.fov = float(o.fov); k.far = 4000; add_child(k); DirAccess.make_dir_recursive_absolute(o.dir)
	for i in 3: await get_tree().process_frame
	get_viewport().disable_3d = false; k.current = true; var primo := true
	for q in cam:
		var v: PackedStringArray = q[1]; k.look_at_from_position(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])))
		for i in (12 if primo else 4): await get_tree().process_frame
		primo = false; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [o.dir, q[0]], 0.92); print("foto ", q[0], " ", Time.get_ticks_msec())
	OS.kill(OS.get_process_id())
