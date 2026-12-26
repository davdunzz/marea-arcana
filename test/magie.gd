extends Node
## Una foto per ogni incantesimo.  -- out=/tmp/m
const G = preload("res://game/g.gd")
var opz := {"out": "/tmp/m", "ora": "10", "cosa": ""}
var g: Node
func foto(n: String) -> void:
	get_viewport().disable_3d = false; await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.out, n], 0.9); get_viewport().disable_3d = true; print("foto ", n)
func fr(n: int) -> void:
	for i in n: await get_tree().physics_frame
func _ready() -> void:
	get_viewport().disable_3d = true
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	DirAccess.make_dir_recursive_absolute(opz.out); G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; G.opz.qualita = 2
	G.dati = {"tappa": "libero", "finito3": true, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": "brumaria", "pos": [560, 53, 45], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Davide", "casa": 1, "monete": 40, "ora": float(opz.ora), "cavallo": true}
	await g._carica_mappa("brumaria"); await g._entra(); G.nemici.liberi = false; g.applica_opzioni("*"); await fr(30); G.ui.pan_tit.visible = false; G.ui.coda_diario.clear()
	var l: Array = opz.cosa.split(",") if opz.cosa != "" else ["lux", "vis", "ignis", "ignis2", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus", "cavallo", "silente", "signore"]
	for s in l:
		var b: String = s.trim_suffix("2"); G.magia.svuota(); G.nemici.svuota(); G.pg.mana = 100; G.magia.attesa = 0; G.pg.pitch = 0.0
		if b in G.magia.ORDINE: G.magia.scelto = b
		match s:
			"cavallo": G.pg.monta(); G.pg.auto_mov = Vector2(0, -1); await fr(80); await foto(s); G.pg.auto_mov = Vector2.ZERO; G.pg.smonta(); continue
			"silente", "signore": var p: Vector3 = G.pg.global_position + G.pg.guarda() * 7.0; p.y = G.alt(p.x, p.z); var e = G.nemici.crea(s, p); e.arrabbiato = true; await fr(75); await foto(s); G.nemici.svuota(); continue
			"vis": var r := RigidBody3D.new(); r.mass = 40; r.collision_layer = 4; r.add_to_group("mobili"); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); r.add_child(c); r.add_child(load("res://game/mats.gd").scena("oggetti/cassa")); G.luoghi.add_child(r); r.global_position = G.pg.global_position + G.pg.guarda() * 5.0 + Vector3.UP
			"ignis2", "fulgur": var p: Vector3 = G.pg.global_position + G.pg.guarda() * 9.0; p.y = G.alt(p.x, p.z); G.nemici.crea("silente", p); await fr(70); G.pg._agg_cam(0.0, true)
		G.magia.auto_tieni = s == "vis"; G.magia.premi(); await fr({"ignis": 9, "ignis2": 22, "vis": 50, "gelum": 9, "fulgur": 6, "scutum": 30, "volatus": 90, "nexus": 12, "lux": 12}.get(s, 10)); await foto(s); G.magia.auto_tieni = false
		if s == "volatus": G.pg.scendi_scopa(); await fr(60)
		await fr(20)
	OS.kill(OS.get_process_id())
