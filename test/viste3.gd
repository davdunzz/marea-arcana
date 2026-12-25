extends Node
## Foto dal vivo del Libro Terzo, dagli occhi di chi gioca: nebbia e sirene, squali, la Muta nelle sue fasi, il villaggio.  -- dir=/tmp/v cosa=sirene,squali,muta,villaggio,polene
const G = preload("res://game/g.gd")
var g
var opz := {"dir": "/tmp/v", "cosa": "sirene,squali,muta,villaggio,polene"}
func fr(n: int) -> void: for i in n: await get_tree().physics_frame
func va(t: String, pos: Vector3, ora: float, extra := {}) -> void:
	get_viewport().disable_3d = true; var nm := {"tre_isole": 1, "sirene3": 4, "sotto3": 4, "registro3": 5, "bonaccia3": 5, "ultima3": 5, "muta3": 5, "nome3": 5, "festa3": 6, "libero": 6}
	G.dati = {"tappa": t, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": "arcipelago", "pos": [pos.x, pos.y, pos.z], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Davide", "casa": 1, "monete": 20, "ora": ora, "libro": 3, "ponte3": 1, "sveglio2": true, "sveglio3": true, "finito2": true, "polena": 1, "bimba": "Pulce", "nome_isola": "Casa Storta", "mana_max": 160.0, "vita_max": 120.0,
		"nomi3": ["ancora", "dondola", "promessa", "vetriola", "altomare", "ultima"].slice(0, nm.get(t, 0)), "bolla": nm.get(t, 0) >= 4 and t != "sirene3", "inc": {"dondola": 99, "promessa": 99, "vetriola": 99} if nm.get(t, 0) >= 4 else {}}
	G.dati.merge(extra, true); g.in_gioco = false; g._in = false; var f := FileAccess.open(g.SALVA, FileAccess.WRITE); f.store_string(JSON.stringify(G.dati)); f.close(); g.continua(); var k := 0
	while (not g.in_gioco or g._in or G.pg.fermo) and k < 1500: k += 1; await get_tree().physics_frame
	G.cielo.ora = ora; G.cielo.scorre = false; await fr(30)
func guarda(m: Vector3) -> void: var v: Vector3 = m - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.4, 1.4)
func foto(n: String, m = null) -> void:
	if m != null: guarda(m)
	get_viewport().disable_3d = false
	for i in 10: await get_tree().process_frame; if m != null: guarda(m)
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.dir, n], 0.9); get_viewport().disable_3d = true; print("foto ", n)
func ferma(n: String, da: Vector3, m: Vector3) -> void:
	## una foto col mondo fermo, dagli occhi di chi gioca (da = INF) o da un punto qualunque
	var c: Camera3D = null; get_tree().paused = true
	if da == Vector3.INF: guarda(m); G.pg._agg_cam(0.0, true)
	else: c = Camera3D.new(); add_child(c); c.far = 4000.0; c.fov = 60.0; c.look_at_from_position(da, m); c.make_current(); G.ui.hud.visible = false
	get_viewport().disable_3d = false
	for i in 9: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.dir, n], 0.9); get_viewport().disable_3d = true; print("foto ", n); get_tree().paused = false
	if c: G.pg.cam.make_current(); c.queue_free(); G.ui.hud.visible = true
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	DirAccess.make_dir_recursive_absolute(opz.dir); G.prova = true; get_viewport().disable_3d = true; g = load("res://game/gioco.tscn").instantiate(); process_mode = Node.PROCESS_MODE_ALWAYS; g.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(g); G.ui.auto_avanza = true; G.opz.qualita = 2
	await g._carica_mappa("arcipelago"); g.applica_opzioni("*"); var P: Dictionary = G.luoghi.P.duplicate(); var c: PackedStringArray = String(opz.cosa).split(",")
	if "villaggio" in c:
		await va("libero", P.piazza + Vector3(12, 1, 14), 20.4); await foto("villaggio_notte", P.piazza + Vector3(0, 3, -6)); G.gioco._posa(P.molo + Vector3(0, 1.5, 22), 0.0); await fr(20); await foto("molo_notte", P.piazza + Vector3(0, 8, 0)); await foto("faro_notte", P.faro + Vector3(0, 24, 0))
		await va("marea3", P.faro + Vector3(8, 1, 11), 16.5); await fr(30); await foto("marea", G.storia.npc.marea.global_position + Vector3(0, 1.45, 0)); G.gioco._posa(P.piazza + Vector3(6, 1, 10), 0.0); await fr(20); await foto("villaggio_giorno", P.piazza + Vector3(0, 2, -4))
	if "polene" in c:
		for k in 3:
			await va("tre_isole", P.molo + Vector3(0, 1.5, 20), 17.2, {"polena": k}); G.barca.appari(P.molo + Vector3(20, 0, 40), 0.7); var pr: Vector3 = G.barca.to_global(Vector3(1.9, 1.5, 6.4)); G.pg.set_physics_process(false); G.pg.global_position = pr - Vector3(0, 1.62, 0); G.pg._agg_cam(0.0, true); await foto("polena%d" % k, G.barca.to_global(Vector3(0, 1.0, 3.2))); G.pg.set_physics_process(true)
	if "sirene" in c:
		var s: Vector3 = P.sirene; await va("sirene3", Vector3(-560, 1, 700), 17.0); G.barca.appari(Vector3(-598, 0, 738), 0.0); G.pg.teletrasporta(G.barca.global_position + Vector3.UP, 0.0); G.barca.sali(); var k := 0
		while G.storia._f3 == 0 and k < 900: k += 1; var v := s - G.barca.global_position; G.barca.rotta = atan2(v.x, v.z); G.pg.auto_mov = Vector2(0, -1); await get_tree().physics_frame
		G.pg.auto_mov = Vector2.ZERO; await fr(200); var i := 0
		for q in G.storia._sir.voci: await foto("sirena%d" % i, q[0].global_position + Vector3(0, 1.5, 0)); i += 1
		G.storia._zitte(); G.storia._f3 = 3; G.storia._le_tre(); await fr(90); await foto("sirene_tre", G.storia._punti[0].global_position + Vector3(0, 1.2, 0))
	if "squali" in c:
		await va("sotto3", P.sommersa + Vector3(24, 1, 26), 12.5); G.pg.modo = "acqua"; G.pg.teletrasporta(P.sommersa + Vector3(24, -3.4, 26), 0.0); await fr(20); G.pg.immerso = true; await fr(20); await foto("citta", P.sommersa + Vector3(0, 2, 0))
		var sq: Array = G.nemici.vivi.filter(func(x): return is_instance_valid(x) and x.tipo == "squalo")
		if not sq.is_empty(): var z: Node3D = sq[0]; G.pg.set_physics_process(false); z.set_process(false); z.set_physics_process(false); G.pg.global_position = z.global_position + z.global_basis.x.normalized() * 7.0 + z.global_basis.z.normalized() * 3.0 - Vector3(0, 1.62, 0); G.pg._agg_cam(0.0, true); await foto("squalo", z.global_position); print("squalo: muso verso +z locale? velocita' ", z.get("_v"), " basis z ", z.global_basis.z); G.pg.set_physics_process(true)
	if "acqua" in c:
		await va("muta3", P.casa + Vector3(9, 1, 9), 17.6); var a: Vector3 = G.storia._arena(); G.barca.appari(a + Vector3(34, 0, 62), PI); G.pg.teletrasporta(G.barca.global_position + Vector3.UP, 0.0); G.barca.sali(); await fr(200); var m = G.storia.muta; var k := 0; var car := func() -> Array: return m.tent.filter(func(t): return is_instance_valid(t) and t.stato == "carica" and t._t > 0.75)
		while k < 2400 and car.call().is_empty(): k += 1; G.barca.scafo = 160.0; await get_tree().physics_frame
		if not car.call().is_empty(): var t: Node3D = car.call()[0]; var b: Vector3 = G.barca.global_position; await ferma("striscia_occhi", Vector3.INF, t.global_position + Vector3(0, 4, 0)); await ferma("striscia", b + Vector3(9, 13, 15), t.global_position.lerp(b, 0.6))
		for t in m.tent: if is_instance_valid(t): t.danno(9999.0, "ignis", t.global_position)
		k = 0
		while m.stato != "occhio" and k < 1500: k += 1; G.barca.scafo = 160.0; await get_tree().physics_frame
		m._att = 99.0; m._onda(); k = 0
		while k < 600 and not G.mare.urti.is_empty() and G.mare.urti[0].r < 52.0: k += 1; G.barca.scafo = 160.0; await get_tree().physics_frame
		await ferma("onda_occhi", Vector3.INF, m.testa.global_position); await ferma("onda", G.barca.global_position + Vector3(22, 17, 26), m.centro + Vector3(0, 3, 0))
		G.prova = false; m._tuffo(); k = 0
		while k < 1500 and G.mare.gorgo.w < 0.98: k += 1; G.barca.scafo = 160.0; await get_tree().physics_frame
		await fr(60); await ferma("vortice_occhi", Vector3.INF, m.centro - Vector3(0, 3, 0)); await ferma("vortice", m.centro + Vector3(52, 30, 58), m.centro); await ferma("vortice_basso", m.centro + Vector3(30, 5, 26), m.centro - Vector3(0, 3, 0)); print("barca a ", G.barca.global_position.distance_to(m.centro), " livello al centro ", G.mare.livello(m.centro.x, m.centro.z)); G.prova = true
	if "occhi" in c:
		await va("muta3", P.casa + Vector3(9, 1, 9), 18.26); var a: Vector3 = G.storia._arena(); G.barca.appari(a + Vector3(34, 0, 62), PI); G.pg.teletrasporta(G.barca.global_position + Vector3.UP, 0.0); G.barca.sali(); await fr(120); var m = G.storia.muta; var k := 0
		for t in m.tent: if is_instance_valid(t): t.danno(9999.0, "ignis", t.global_position)
		while m.stato != "occhio" and k < 1500: k += 1; G.barca.scafo = 160.0; await get_tree().physics_frame
		m._att = 99.0; G.cielo.cielo_scena = 0.32; await fr(200)
		for q in [1.0, 0.55, 0.2, 0.0]:
			for o in m.occhi: o.set_instance_shader_parameter("palpebra", q); o.scale.y = 0.86 + 0.14 * q
			await ferma("occhi_%d" % int(q * 100), m.testa.to_global(Vector3(-6, 0, 20)), m.testa.to_global(Vector3(-1.5, -3.2, 7)))
			if q > 0.5: await ferma("fronte_%d" % int(q * 100), m.testa.to_global(Vector3(2, 0, 34)), m.testa.to_global(Vector3(0, -1.5, 7)))
			for o in m.occhi: o.set_instance_shader_parameter("palpebra", q)
	if "muta" in c:
		await va("muta3", P.casa + Vector3(9, 1, 9), 17.6); var a: Vector3 = G.storia._arena(); G.barca.appari(a + Vector3(34, 0, 62), PI); G.pg.teletrasporta(G.barca.global_position + Vector3.UP, 0.0); G.barca.sali(); await fr(260); var m = G.storia.muta
		await foto("muta_tentacoli", m.centro + Vector3(0, 9, 0))
		for t in m.tent: if is_instance_valid(t): t.danno(9999.0, "ignis", t.global_position)
		var k := 0
		while m.stato != "occhio" and k < 1200: k += 1; G.barca.scafo = 160.0; await get_tree().physics_frame
		await fr(90); await foto("muta_occhio", m.testa.global_position + Vector3(0, -2, 0)); await fr(120); await foto("muta_attacca", m.testa.global_position + Vector3(0, -4, 0)); m._tuffo(); await fr(200); G.barca.scafo = 160.0; await foto("muta_vortice", m.centro + Vector3(0, 1, 0))
		k = 0
		while (m.stato != "occhio" or m.giro < 2) and k < 3600:
			k += 1; G.barca.scafo = 160.0
			if k % 60 == 0: for t in m.tent: if is_instance_valid(t) and not t.morto: t.danno(9999.0, "ignis", t.global_position)
			await get_tree().physics_frame
		await foto("muta_nave", (m._veliero.global_position + Vector3(0, 8, 0)) if m.get("_veliero") and is_instance_valid(m._veliero) else m.centro); print("fase ", m.stato, " giro ", m.giro)
	OS.kill(OS.get_process_id())
