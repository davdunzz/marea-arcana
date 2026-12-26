extends Node3D
## La mano da sola: mano.tscn uscita.jpg [legno=n] [veste=n] [pelle=n] [luce=0..3] gesto:t1:t2:…  (una riga per gesto) ; nuda=1 per la mano senza bacchetta
const G := preload("res://game/g.gd")
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var o := {"legno": "1", "veste": "0", "pelle": "1", "luce": "0"}; var g := []
	for q in a.slice(1):
		if "=" in q: var z := q.split("="); o[z[0]] = z[1]
		else: g.append(q.split(":"))
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sk := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.ground_bottom_color = Color(0.30, 0.33, 0.22); sm.ground_horizon_color = Color(0.55, 0.58, 0.50); sk.sky_material = sm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.ambient_light_energy = 0.9; e.glow_enabled = true; var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var l := DirectionalLight3D.new(); add_child(l); l.light_energy = 1.4; l.light_color = Color(1, 0.95, 0.88); l.rotation_degrees = [Vector3(-42, 30, 0), Vector3(-30, -60, 0), Vector3(-20, 170, 0), Vector3(-75, 0, 0)][int(o.luce)]
	G.dati = {"mago": {"veste": int(o.veste), "pelle": int(o.pelle)}, "casa": 1}; var c := Camera3D.new(); add_child(c); c.fov = 72; c.near = 0.05; c.current = true
	var m = load("res://game/mano.gd").new(); c.add_child(m); m.bacchetta(0 if o.has("nuda") else int(o.legno)); m._abb = 0.0; var st := {"giro": Vector2.ZERO, "vel": Vector3.ZERO, "passo": 0.0, "corsa": 0.0, "abbassa": 0.0, "tiene": false, "vento": 0.0, "bagna": 0.0}
	if g.is_empty(): g = [["", "0"]]
	var W: int = get_viewport().size.x; var H: int = get_viewport().size.y; var nc := 0; for q in g: nc = maxi(nc, q.size() - 1)
	var f := Image.create_empty(W * nc, H * g.size(), false, Image.FORMAT_RGB8)
	for r in g.size():
		var q: PackedStringArray = PackedStringArray(g[r]); for i in 150: m.aggiorna(1.0 / 60.0, st)
		if q[0] == "corre": st.corsa = 1.0; st.vel = Vector3(0, 0, -8.6)
		elif q[0] == "tiene": st.tiene = true
		elif q[0] != "": m.gesto(q[0], load("res://game/magia.gd").INFO.get(q[0], {"col": Color(0, 0, 0, 0)}).col)
		var t := 0.0
		for k in range(1, q.size()):
			while t < float(q[k]) - 0.001: m.aggiorna(1.0 / 60.0, st); t += 1.0 / 60.0; if q[0] == "corre": st.passo += 0.19
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var h := get_viewport().get_texture().get_image(); h.convert(Image.FORMAT_RGB8); f.blit_rect(h, Rect2i(0, 0, W, H), Vector2i((k - 1) * W, r * H))
		st.corsa = 0.0; st.vel = Vector3.ZERO; st.tiene = false
	f.save_jpg(a[0], 0.9); OS.kill(OS.get_process_id())
