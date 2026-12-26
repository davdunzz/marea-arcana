extends Node
## guarda una scena: regia.tscn -- scena=visione mappa=brumaria dir=/tmp/x ogni=1.5
const G = preload("res://game/g.gd")
const Scene = preload("res://game/scene.gd")
const Scene3 = preload("res://game/scene3.gd")
var opz := {"dir": "/tmp/r", "mappa": "brumaria", "ogni": "1.5", "scena": "visione", "q": "1", "tappa": "pozione", "libro": "0"}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): opz[a.get_slice("=", 0)] = a.get_slice("=", 1)
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = int(opz.q)
	G.dati = {"tappa": opz.tappa, "incantesimi": ["lux", "vis", "ignis"], "mappa": opz.mappa, "bacchetta": 1, "nome": "Davide", "ora": 11.0, "sigilli": ["a", "b", "c"], "casa": 1}
	if opz.mappa == "arcipelago": opz.libro = "3"; if opz.tappa == "pozione": opz.tappa = "luce3"
	G.dati.tappa = opz.tappa; if int(opz.libro) > 0: G.dati.libro = int(opz.libro)
	if opz.mappa == "arcipelago": G.dati.polena = int(opz.get("polena", "1")); G.dati.nomi3 = Array(String(opz.get("nomi", "")).split(",", false)); G.dati.barca = [-440.0, -1060.0, 0.0]; if opz.scena == "finale_terzo": G.dati.nome_isola = "Casa Storta"
	await g._carica_mappa(opz.mappa); var p: Vector3 = G.luoghi.P[{"brumaria": "portolume", "arcipelago": "molo"}.get(opz.mappa, "inizio")]; if opz.scena in ["drago"]: p = G.luoghi.P.drago + Vector3(12, 0, 20)
	G.dati.pos = [p.x, G.alt(p.x, p.z), p.z]; await g._entra(); g.applica_opzioni("qualita"); G.nemici.liberi = false; G.regia.forza = true; get_viewport().disable_3d = false
	var fine := [false]; var via := func():
		match opz.scena:
			"drago": var dr = G.nemici.crea("drago", G.luoghi.P.drago + Vector3(0, 0, -8), "tappa"); dr.fase = "attesa"; await Scene.drago(dr)
			"volo": await Scene.volo_cenerina(G.luoghi.P.drago + Vector3(0, 0, -8))
			"mattina": G.scuola.metti_dentro("comune", Vector3(0, 7, 18), 0.0); await Scene.mattina()
			"primo_silente": G.scuola.metti_dentro("muto", Vector3(0, -200, 22), 0.0); var b = load("res://game/aurelio.gd").new(); b.centro = G.scuola.mondo(Vector3(0, -200, 0)); G.nemici.add_child(b); b.metti(b.centro + Vector3(0, 0.35, 0)); await Scene.primo_silente(b)
			"grido":
				for z in 600:
					if is_instance_valid(G.storia.muta) and G.storia.npc.has("marea"): break
					await get_tree().process_frame
				for z in 20: await get_tree().process_frame
				await Scene3.grido(G.storia.muta)
			_: await Callable(Scene3, opz.scena).call()
		fine[0] = true
	via.call(); var k := 0; var t := 0.0; var pros := 0.3
	while not fine[0] and k < 60:
		if opz.has("svelta"):     # con --fixed-fps: si disegna solo poco prima di ogni foto, con le nuvole ridipinte tutte insieme
			var si: bool = t > pros - 0.22 or not G.regia.attiva and t < 1.0
			if si and not RenderingServer.render_loop_enabled: G.cielo._n_tutto = true; G.cielo._nk = 0
			RenderingServer.render_loop_enabled = si
		await get_tree().process_frame; t += get_process_delta_time()
		if t >= pros and G.regia.attiva: pros = t + float(opz.ogni); await RenderingServer.frame_post_draw; k += 1; _nan(k); get_viewport().get_texture().get_image().save_jpg("%s/%02d.jpg" % [opz.dir, k], 0.9)
	print("scena finita: ", k, " foto, ", snappedf(t, 0.1), " s"); OS.kill(OS.get_process_id())

func _nan(k: int) -> void:
	## cerca i pixel impazziti (infinito o non-numero): il bagliore li trasforma in macchie bianche
	if not opz.has("nan"): return
	if not get_viewport().use_hdr_2d: get_viewport().use_hdr_2d = true; G.cielo.env.glow_enabled = false; return
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGBAF); var f := im.get_data().to_float32_array(); var w := im.get_width(); var n := 0
	for i in range(0, f.size(), 4):
		if is_nan(f[i]) or is_inf(f[i]) or f[i] > 60.0 or is_nan(f[i + 1]) or is_nan(f[i + 2]):
			n += 1; if n > 4: continue
			var p := Vector2((i / 4) % w, (i / 4) / w); var c: Camera3D = get_viewport().get_camera_3d(); var o := c.project_ray_origin(p); var d := c.project_ray_normal(p); var t := 0.5; while t < 3000.0 and o.y + d.y * t > maxf(G.alt(o.x + d.x * t, o.z + d.z * t), 0.0): t *= 1.02
			print("NAN foto ", k, " pixel ", p, " val ", f[i], ",", f[i + 1], ",", f[i + 2], " mondo ", (o + d * t).snapped(Vector3.ONE * 0.1), " a ", snappedf(t, 0.1), " cam ", o.snapped(Vector3.ONE * 0.1), " dir ", d.snapped(Vector3.ONE * 0.01))
	if n: print("NAN foto ", k, " totale ", n)
