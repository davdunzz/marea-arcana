extends Node3D
## I ritratti appesi nella scuola: persone vere del gioco in luce da candela, poi tools/hd/ritratti.py le dipinge.   ritratti.tscn -- cartella nome:giro:alto nome:… 
const Mats = preload("res://game/mats.gd"); const Persone = preload("res://game/persone.gd")
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.030, 0.020, 0.012); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.42, 0.30); e.ambient_light_energy = 0.16; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 6.0
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var l := SpotLight3D.new(); add_child(l); l.position = Vector3(-1.55, 1.92, 2.1); l.look_at(Vector3(0, 1.58, 0)); l.spot_range = 9.0; l.spot_angle = 34.0; l.light_energy = 11.0; l.light_color = Color(1.0, 0.80, 0.55); l.shadow_enabled = true; l.light_size = 0.18
	var b := OmniLight3D.new(); add_child(b); b.position = Vector3(1.6, 1.9, -1.1); b.light_energy = 0.55; b.light_color = Color(0.75, 0.62, 0.45); b.omni_range = 5.0
	var p := MeshInstance3D.new(); p.mesh = QuadMesh.new(); p.mesh.size = Vector2(7, 6); p.position = Vector3(0, 1.6, -1.5); add_child(p); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.105, 0.066, 0.034); m.roughness = 1.0; p.material_override = m
	var c := Camera3D.new(); c.fov = 14.5; add_child(c); c.current = true; var al: AnimationLibrary = load("res://game/pg.gd").libreria(); DirAccess.make_dir_recursive_absolute(a[0])
	for i in range(1, a.size()):
		var q := a[i].split(":"); var s: Node3D
		if q[0] == "natura":
			s = Node3D.new(); for o in [["teschio", 0.02, 0.0, 0.10, -20, 1.0], ["libro_ap", -0.27, 0.0, 0.10, 18, 1.0], ["candelabro", 0.26, 0.0, -0.06, 0, 1.0], ["pozione1", 0.15, 0.0, 0.20, 0, 1.0], ["pozione3", -0.10, 0.0, -0.12, 0, 1.0], ["mela", 0.32, 0.0, 0.22, 0, 1.0], ["chiave", -0.05, 0.0, 0.27, 40, 1.0]]:
				if ResourceLoader.exists("res://assets/models/oggetti/%s.glb" % o[0]): var x := Mats.scena("oggetti/" + o[0]); s.add_child(x); x.position = Vector3(o[1], o[2], o[3]); x.rotation_degrees.y = o[4]
			var t := MeshInstance3D.new(); t.mesh = BoxMesh.new(); t.mesh.size = Vector3(2.4, 0.06, 0.9); t.position.y = -0.03; t.material_override = Mats.prendi("legnoS"); s.add_child(t); add_child(s); s.position = Vector3(0, 1.40, 0)
		else:
			s = Persone.crea(q[0]); add_child(s); s.rotation_degrees.y = float(q[1]) if q.size() > 1 else 0.0; var pl := AnimationPlayer.new(); s.add_child(pl); pl.add_animation_library("", al); pl.play("fermo3"); pl.seek(0.6, true); pl.speed_scale = 0.0
		var h := float(q[2]) if q.size() > 2 else 1.56; c.position = Vector3(0, h + 0.05, 2.75); c.look_at(Vector3(0, h, 0))
		for k in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%d.png" % [a[0], i - 1]); print("foto ", q[0]); s.queue_free()
	for k in 5: await get_tree().process_frame
	OS.kill(OS.get_process_id())
