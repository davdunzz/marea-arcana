extends Node
## guarda una scena: regia.tscn -- scena=visione mappa=brumaria dir=/tmp/x ogni=1.5
const G = preload("res://game/g.gd")
const Scene = preload("res://game/scene.gd")
var opz := {"dir": "/tmp/r", "mappa": "brumaria", "ogni": "1.5", "scena": "visione", "q": "1", "tappa": "pozione", "libro": "0"}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): opz[a.get_slice("=", 0)] = a.get_slice("=", 1)
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = int(opz.q)
	G.dati = {"tappa": opz.tappa, "incantesimi": ["lux", "vis", "ignis"], "mappa": opz.mappa, "bacchetta": 1, "nome": "Davide", "ora": 11.0, "sigilli": ["a", "b", "c"], "casa": 1}
	if int(opz.libro) > 0: G.dati.libro = int(opz.libro)
	await g._carica_mappa(opz.mappa); var p: Vector3 = G.luoghi.P["portolume" if opz.mappa == "brumaria" else "inizio"]; if opz.scena in ["drago"]: p = G.luoghi.P.drago + Vector3(12, 0, 20)
	G.dati.pos = [p.x, G.alt(p.x, p.z), p.z]; await g._entra(); g.applica_opzioni("qualita"); G.nemici.liberi = false; G.regia.forza = true; get_viewport().disable_3d = false
	var fine := [false]; var via := func():
		match opz.scena:
			"drago": var dr = G.nemici.crea("drago", G.luoghi.P.drago + Vector3(0, 0, -8), "tappa"); dr.fase = "attesa"; await Scene.drago(dr)
			"volo": await Scene.volo_cenerina(G.luoghi.P.drago + Vector3(0, 0, -8))
			"mattina": G.scuola.metti_dentro("comune", Vector3(0, 7, 18), 0.0); await Scene.mattina()
			"primo_silente": G.scuola.metti_dentro("muto", Vector3(0, -200, 22), 0.0); var b = load("res://game/aurelio.gd").new(); b.centro = G.scuola.mondo(Vector3(0, -200, 0)); G.nemici.add_child(b); b.metti(b.centro + Vector3(0, 0.35, 0)); await Scene.primo_silente(b)
			_: await Callable(Scene, opz.scena).call()
		fine[0] = true
	via.call(); var k := 0; var t := 0.0; var pros := 0.3
	while not fine[0] and k < 60:
		await get_tree().process_frame; t += get_process_delta_time()
		if t >= pros and G.regia.attiva: pros = t + float(opz.ogni); await RenderingServer.frame_post_draw; k += 1; get_viewport().get_texture().get_image().save_jpg("%s/%02d.jpg" % [opz.dir, k], 0.9)
	print("scena finita: ", k, " foto, ", snappedf(t, 0.1), " s"); OS.kill(OS.get_process_id())
