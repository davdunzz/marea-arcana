extends Node
## Bot che gioca la storia intera: cammina, lancia, combatte, naviga, parla.  -- da=<tappa> a=<tappa> tele=1
const G = preload("res://game/g.gd")
var g: Node
var opz := {"da": "risveglio", "a": "libero", "tele": "0", "seme": "1"}
var gr: AStarGrid2D
var cel := 4.0
var problemi := 0
var t_sim := 0.0
var giu := 0
var _foto := false
func log_(s: String) -> void: print("[%7.1f] %s" % [t_sim, s])
func male(s: String) -> void: problemi += 1; print("[%7.1f] PROBLEMA: %s" % [t_sim, s])
var _n := 0
var _pf := 0.0
func foto(n := "") -> void:
	if not opz.has("foto") or _foto: return
	_foto = true; get_viewport().disable_3d = false; var pa := get_tree().paused
	for z in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; _n += 1; var f: String = "%s/%03d_%s.jpg" % [opz.foto, _n, n if n != "" else G.storia.attuale()]; get_viewport().get_texture().get_image().save_jpg(f, 0.88); print("foto ", f, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); get_viewport().disable_3d = true; _foto = false
var _pr := 0
var _pm := 0
func _physics_process(dt: float) -> void:
	t_sim += dt; _pr += 1
	if opz.has("ritmo") and (_pr % 60 == 0 or Time.get_ticks_msec() - _pm > 1500): print("t %.0f ms %d proc %.1f fis %.1f" % [t_sim, Time.get_ticks_msec(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])
	_pm = Time.get_ticks_msec()
	if opz.has("traccia") and _pr % 300 == 0 and g and g.in_gioco: print("  . %.0f %s v %.1f %s" % [t_sim, G.pg.global_position, G.pg.velocity.length(), G.pg.modo])
	if opz.has("ogni") and t_sim > _pf and g and g.in_gioco: _pf = t_sim + float(opz.ogni); foto()
func finche(c: Callable, s: float) -> void:
	var t := t_sim + s
	while not c.call() and t_sim < t: await _chiudi_schermi()
func passo_() -> void: await get_tree().physics_frame
func aspetta(s: float) -> void:
	var t := t_sim + s
	while t_sim < t: await passo_()

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	get_viewport().disable_3d = opz.has("foto") or opz.has("lenti"); seed(int(opz.seme)); b2.b = self; b3.b = self; G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true
	var cro: Node = null; if opz.has("lenti"): cro = load("res://test/cronista.gd").new(); cro.soglia = float(opz.lenti); add_child(cro)      # lenti=12: segna i fotogrammi oltre 12 ms
	var k := -1; for i in G.storia.tappe.size(): if G.storia.tappe[i][0] == opz.da: k = i
	if opz.has("giro"):          # da capo dopo il finale, con quello che si sa gia'
		await g._carica_mappa("isola"); G.dati = {"tappa": "libero", "libro": 3, "finito": true, "finito2": true, "finito3": true, "giro": int(opz.giro) - 1, "incantesimi": G.magia.ORDINE.duplicate(), "maestria": {"ignis": 260, "gelum": 200, "fulgur": 200, "lux": 90, "vis": 90, "ventus": 120, "nexus": 60, "scutum": 90, "volatus": 60}, "mana_max": 260.0, "vita_max": 160.0, "potere": 3, "infusi": 4, "stelle": [1, 2, 3, 4], "inc": {"cane": 99, "dondola": 99}, "canna": 1, "monete": 200, "casa": 2, "nome": "Prova", "mago": {"veste": 3, "legno": 1, "magia": 2, "pelle": 4}, "bestie": {}, "ricordi": {"fonte": 80.0}}
		load("res://game/ricordi.gd").nuovo_giro(); if G.dati.has("casa") or G.dati.has("sigilli") or int(G.dati.giro) != int(opz.giro) or not G.magia.conosce("fulgur") or G.magia.conosce("volatus") or int((G.dati.inc as Dictionary).get("dondola", -1)) != -1: male("il nuovo giro porta con se' le cose sbagliate: %s" % G.dati)
	elif opz.da == "risveglio": await g._carica_mappa("isola"); g.nuova()
	else:
		var inc := []; for i in k: var n: String = G.storia.tappe[i][0]; if n.begins_with("pagina_"): inc.append(n.substr(7))
		if k > ind("pale"): inc.append("scutum")
		if k > ind("pozione"): inc.append("fulgur")
		if k > ind("finale"): inc = ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"]
		var mp: String = G.storia.tappe[k][1]; var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/%s/mappa.json" % mp)); var lu: String = G.storia.tappe[maxi(k - 1, 0)][3] if G.storia.tappe[maxi(k - 1, 0)][1] == mp else "molo"; if lu == "": lu = "borgosalice"
		var v: Array = d.luoghi[lu]; G.dati = {"tappa": opz.da, "incantesimi": inc, "mappa": mp, "pos": [v[0] + 5, v[2] + 1, v[1] + 9], "bacchetta": 1 if k > ind("bacchetta") else 0, "sigilli": [] if k < ind("elio") else ["a"], "nome": "Prova", "casa": 1, "monete": 20, "ora": 10.0, "cavallo": k > ind("spiga")}
		if k <= ind("specchio"): G.dati.erase("nome"); G.dati.erase("casa")
		if k > ind("finale") and opz.da != "libero":
			G.dati.merge({"libro": 2, "sveglio2": k > ind("risveglio2"), "sveglio3": k > ind("mattino2"), "punti": [150, 160, 155], "mana_max": 160.0, "vita_max": 120.0}, true); var ca: Array = d.luoghi.get("astralba", [0, 0, 0]); G.dati.pos = [ca[0], 92.6, ca[1]]
			if k > ind("pozioni"): G.dati.infusi = 3
			if k > ind("creature"): G.dati.volpe = "Biscotto"
			if k > ind("registro"): G.dati.sezione_muta = true
			if k > ind("scala142"): G.dati.muro142 = true
			if k > ind("salto"): G.dati.salto_fatto = true
		if k > ind("festa") and opz.da != "libero":
			G.dati.merge({"libro": 3, "ponte3": 1, "sveglio3": true, "infusi": 3, "volpe": "Biscotto", "sezione_muta": true, "muro142": true, "salto_fatto": true, "finito2": true, "maestria": {"ignis": 80, "fulgur": 60, "ventus": 60, "lux": 40, "vis": 30, "gelum": 40, "scutum": 40, "nexus": 20, "volatus": 20}}, true)
			var cn: Array = d.luoghi.get("cancello", [0, 0, 0]); G.dati.pos = [v[0] + 5, v[2] + 1, v[1] + 9] if opz.da != "brezza3" else [cn[0] + 6, cn[2] + 1, cn[1] + 14]
			if k > ind("scafo3"): G.dati.polena = 1
			if k > ind("senzanome"): G.dati.bimba = "Pulce"
			if k > ind("tre_isole"): G.dati.nomi3 = ["dondola", "promessa", "vetriola"]; G.dati.inc = {"dondola": 99, "promessa": 99, "vetriola": 99}
			if k > ind("sirene3"): G.dati.bolla = true
			if k > ind("sotto3"): G.dati.nomi3.append("altomare")
			if k > ind("nome3"): G.dati.nomi3.append("ultima"); G.dati.nome_isola = "Casa Storta"
			if opz.da == "luce3": var ar: Array = d.luoghi.arrivo; G.dati.barca = [ar[0], ar[1], 0.0]; G.dati.pos = [ar[0], 1.0, ar[1]]; G.dati.in_barca = true
			elif mp == "arcipelago" and opz.da in ["sirene3", "sotto3", "bonaccia3", "tre_isole"]: var ar: Array = {"sirene3": [-600, 700], "sotto3": [330, 1040], "bonaccia3": [330, 1190], "tre_isole": [-440, -1050]}[opz.da]; G.dati.barca = [ar[0], ar[1], 0.0]; G.dati.pos = [ar[0], 1.0, ar[1]]; G.dati.in_barca = true
		if opz.has("extra"): G.dati.merge({"libro": 3, "finito3": true, "nome_isola": "Casa Storta", "nomi3": ["ancora", "dondola", "promessa", "vetriola", "altomare", "ultima"], "sveglio2": true, "sveglio3": true, "punti": [150, 160, 155], "infusi": 3, "volpe": "Biscotto", "sezione_muta": true, "muro142": true, "salto_fatto": true, "finito2": true, "mana_max": 160.0, "vita_max": 120.0}, true); var ca: Array = d.luoghi.astralba; G.dati.pos = [ca[0], 92.6, ca[1]]
		if opz.has("duro"): G.dati.giro = int(opz.duro); G.dati.canna = 1;      # i nemici del nuovo giro, partendo da una tappa qualsiasi
		if opz.da == "varco": G.dati.barca = [d.luoghi.caletta[0] + 14, d.luoghi.caletta[1] + 8, 1.2]; G.dati.in_barca = true
		var f := FileAccess.open(g.SALVA, FileAccess.WRITE); f.store_string(JSON.stringify(G.dati)); f.close(); g.continua()
	while not g.in_gioco or G.pg.fermo: await passo_()
	if opz.has("foto"): get_viewport().disable_3d = true; G.opz.qualita = int(opz.get("q", "2")); g.applica_opzioni("qualita")
	log_("partenza: " + G.storia.attuale())
	while G.storia.attuale() != opz.a:
		var t: String = G.storia.attuale(); var t0 := t_sim; var ok: bool = await tappa(t)
		if not ok: male("tappa %s non completata" % t); break
		if finito: break
		var t1 := t_sim
		while G.storia.attuale() == t and t_sim - t1 < 25.0: await passo_()
		if G.storia.attuale() == t: male("tappa %s: nessun avanzamento" % t); break
		log_("ok %-16s in %5.0f s  vita %d  svenimenti %d" % [t, t_sim - t0, int(G.pg.vita), giu])
		while G.pg.fermo or not g.in_gioco or G.ui.schermo != null or not G.ui.dial.is_empty(): await _chiudi_schermi()
	if opz.has("ricordi"): await _ricordi()
	if opz.has("extra") and not opz.has("ricordi"): await b2.extra()
	if cro: cro.fine()
	log_("FINE tappa=%s problemi=%d svenimenti=%d" % [G.storia.attuale(), problemi, giu]); get_tree().quit(1 if problemi else 0)

var _ric := false
func _ricordi() -> void:
	## rivive gli scontri uno per uno, li vince davvero, e ogni volta torna dov'era
	var R = load("res://game/ricordi.gd"); G.dati.finito3 = true; var solo: PackedStringArray = String(opz.ricordi).split(",")
	for q in R.LISTA:
		if opz.ricordi != "1" and not q[0] in solo: continue
		var p: Vector3 = G.pg.global_position; var mp: String = G.mondo.nome; var mo := int(G.dati.get("monete", 0)); var t0 := t_sim; R.comincia(q[0]); await finche(func(): return R.dentro(), 20.0); await aspetta(0.5); await finche(func(): return g.in_gioco and not g._in and not G.pg.fermo, 60.0)
		if G.storia.attuale() != q[1] or G.mondo.nome != q[2]: male("ricordo %s: parte da %s su %s" % [q[0], G.storia.attuale(), G.mondo.nome]); return
		log_("ricordo %s: comincio" % q[0]); _ric = true; var ok: bool = await tappa(q[1]); _ric = false; if not ok and R.dentro(): male("ricordo %s non vinto" % q[0]); return
		await finche(func(): return not R.dentro() and g.in_gioco and not g._in and not G.pg.fermo, 60.0); await aspetta(1.0)
		if R.dentro() or G.storia.attuale() != "libero" or G.mondo.nome != mp or G.pg.global_position.distance_to(p) > 12.0: male("ricordo %s: il ritorno e' sbagliato (%s, %s, %.0f m)" % [q[0], G.storia.attuale(), G.mondo.nome, G.pg.global_position.distance_to(p)])
		if not (G.dati.get("ricordi", {}) as Dictionary).has(q[0]) or int(G.dati.monete) <= mo: male("ricordo %s: niente premio" % q[0])
		log_("ricordo %-8s vinto in %4.0f s, tempo segnato %s" % [q[0], t_sim - t0, R.tempo(float(G.dati.ricordi.get(q[0], 0)))])

func ind(n: String) -> int:
	for i in G.storia.tappe.size(): if G.storia.tappe[i][0] == n: return i
	return -1
func _chiudi_schermi() -> void:
	if G.ui.schermo != null and G.ui.nome_schermo in ["pagina"]:
		for b in G.ui.schermo.find_children("*", "Button", true, false): b.pressed.emit(); break
	await passo_()

func tappa(t: String) -> bool:
	if G.isole or (G.storia.i > ind("festa") and t != "libero"): return await b3.tappa(t)
	match t:
		"risveglio": return await prendi("diario")
		"rune", "funghi": return await bersagli("lux", 7.0)
		"tobia", "ritorno": return await parla("tobia")
		"blocchi": return await blocchi()
		"albero", "vela", "timone":
			if t == "vela" and G.luoghi.nodi.has("rovi"): if not await bersagli("ignis", 8.0): return false
			await finche(func(): return g.ha_interagibile(t), 8.0)
			return await prendi(t)
		"bracieri": return await bersagli("ignis", 8.0)
		"silenti", "difesa", "fonte": return await combatti(t)
		"campane": return await bersagli("ventus", 10.0)
		"pagina_nexus": return await faro()
		"lente":
			var r := await bersagli("lux", 6.0, true); G.pg.teletrasporta(G.luoghi.nodi.faro.global_position + Vector3(11, 0.6, 0)); return r
		"barca": return await bersagli("nexus", 9.0)
		"imbarco": return await imbarca()
		"varco": return await naviga(func(): return G.storia.meta_attuale(), func(): return G.mondo != null and G.mondo.nome == "brumaria" and g.in_gioco)
		"approdo": return await attracca()
		"eudora":
			var ca: Node3D = G.luoghi.nodi.castello; G.pg.smonta()
			for z in [222.0, 200.0, 165.0, 130.0, 105.0, 96.0, 70.0, 46.0, 22.0, 2.0, -12.0, -28.0]:
				var p := ca.to_global(Vector3(0, 0, z)); if ca.to_local(G.pg.global_position).z < z: continue
				if not await vai(p, 1.6): return false
				log_("  castello z=%.0f: %s" % [z, ca.to_local(G.pg.global_position)])
			return await parla(t)
		"brezza", "olmo", "berta", "spiga", "elio", "ortica", "monaco": return await parla(t)
		"bacchetta": return await prendi("bac1")
		"pale": return await bersagli("ventus", 17.0) and await prendi("pagina")
		"cervo": return await segui_cervo()
		"cerchio": return await bersagli("gelum", 11.0)
		"sigillo_radice": return await prendi("sig")
		"ingredienti": return await ingredienti()
		"pozione":
			if not await bersagli("ignis", 7.0): return false
			await finche(func(): return g.ha_interagibile("pagina"), 60.0)
			return await prendi("pagina")
		"drago": return await drago()
		"cura": return await bersagli("lux", 13.0)
		"cancello": return await prendi("canc")
		"ponte": return await ponte()
		"specchio": return await prendi("spec")
	if t.begins_with("pagina_") or t == "finale": return await prendi("pagina")
	return await b2.tappa(t)
var b2 = preload("res://test/scuola_bot.gd").new()
var finito := false
var b3 = preload("res://test/isole_bot.gd").new()

# ---------- cammino
func alt(x: float, z: float) -> float: return G.alt(x, z)
func _griglia() -> void:
	if gr != null and gr.has_meta("m") and gr.get_meta("m") == G.mondo.nome: return
	gr = AStarGrid2D.new(); gr.set_meta("m", G.mondo.nome); var m: float = G.mondo.meta; var n := int(2 * m / cel); gr.region = Rect2i(0, 0, n, n); gr.cell_size = Vector2(cel, cel); gr.offset = Vector2(-m + cel / 2, -m + cel / 2); gr.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; gr.update(); var sp: PhysicsDirectSpaceState3D = G.pg.get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); q.shape = CapsuleShape3D.new(); q.shape.radius = 1.3; q.shape.height = 2.8; q.collision_mask = 1; G.mondo.svuota_collisioni(); G.flora.svuota_corpi(); await passo_(); await passo_()
	for a in n:
		for b in n:
			var x := -m + (a + 0.5) * cel; var z := -m + (b + 0.5) * cel; var h := alt(x, z); var k := Vector2i(a, b)
			if h < -1.0: gr.set_point_solid(k); continue
			var s := maxf(absf(alt(x + 2, z) - alt(x - 2, z)), absf(alt(x, z + 2) - alt(x, z - 2))) / 4.0
			if s > 0.85: gr.set_point_solid(k); continue
			var c: Color = G.mondo.controllo(x, z); gr.set_point_weight_scale(k, (1.0 + s * 4.0 + (2.0 if h < 0.4 else 0.0)) * (1.0 if c.r > 0.5 else 1.7)); q.transform.origin = Vector3(x, h + 2.2, z)
			if not sp.intersect_shape(q, 1).is_empty(): gr.set_point_solid(k)
	if G.mondo.nome == "brumaria":      # le mura dei paesi sono sottili: in diagonale passerebbero fra una casella e l'altra
		var D: Dictionary = load("res://game/paesi.gd").leggi()
		for t in D: for w in D[t].mura: var u := Vector2(cos(deg_to_rad(w[2])), -sin(deg_to_rad(w[2]))); for i in range(-8, 9): gr.set_point_solid(_k(Vector2(w[0], w[1]) + u * i * 0.48))
	for p in G.mondo.dati.get("ponti", []):
		var a := Vector2(p[0], p[1]); var b := Vector2(p[2], p[3]); var l := a.distance_to(b); var d := (b - a) / l
		var i := -6.0
		while i < l + 6.0: var c := _k(a + d * i); gr.set_point_solid(c, false); gr.set_point_weight_scale(c, 0.6); i += 2.0
	G.mondo.collisioni(G.pg.global_position, true); G.flora._corpi(G.flora.centro, true); await passo_()
func _k(p: Vector2) -> Vector2i: return Vector2i(((p + Vector2(G.mondo.meta, G.mondo.meta)) / cel).floor()).clampi(0, gr.region.size.x - 1)
func _libero(k: Vector2i) -> Vector2i:
	for r in 14:
		for a in range(-r, r + 1):
			for b in range(-r, r + 1):
				if maxi(absi(a), absi(b)) != r: continue
				var c := k + Vector2i(a, b)
				if gr.is_in_boundsv(c) and not gr.is_point_solid(c): return c
	return k

class Fitta extends AStarGrid2D:
	## il costo dipende dal dislivello fra due caselle, non dalla casella: le rampe strette restano percorribili
	var ys := {}
	func _compute_cost(a: Vector2i, b: Vector2i) -> float:
		var d := 0.6 * Vector2(b - a).length(); var y: float = ys.get(b, 0.0) - ys.get(a, 0.0)
		if y > 0.85 * d / 0.6: return d + 260.0
		if y < -0.85 * d / 0.6: return d + 9.0 - y * 3.0
		if y > 0.46 * d / 0.6: return d + 14.0      # un letto, una cassa: ci si sale solo saltando, meglio girarci intorno
		return d * (14.0 if absf(y) > 1.05 * d else 1.0)
	func _estimate_cost(a: Vector2i, b: Vector2i) -> float: return 0.6 * Vector2(b - a).length()
func fine_(da: Vector3, a: Vector3) -> Array:
	## griglia fitta attorno, per porte, scale e interni
	var ce := 0.6; var mi := Vector2(minf(da.x, a.x), minf(da.z, a.z)) - Vector2(14, 14); var ma := Vector2(maxf(da.x, a.x), maxf(da.z, a.z)) + Vector2(14, 14); var nx := int((ma.x - mi.x) / ce); var nz := int((ma.y - mi.y) / ce); var q := Fitta.new(); q.region = Rect2i(0, 0, nx, nz); q.cell_size = Vector2(ce, ce); q.offset = mi; q.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; q.update(); var sp: PhysicsDirectSpaceState3D = G.pg.get_world_3d().direct_space_state; var cs := PhysicsShapeQueryParameters3D.new(); cs.shape = CapsuleShape3D.new(); cs.shape.radius = 0.36; cs.shape.height = 1.3; cs.collision_mask = 1; cs.exclude = [G.pg.get_rid()]; var ys := {}
	for i in nx:
		for j in nz:
			var x := mi.x + i * ce; var z := mi.y + j * ce; var su := maxf(da.y, a.y) + 1.4; var r := PhysicsRayQueryParameters3D.create(Vector3(x, su, z), Vector3(x, minf(da.y, a.y) - 8.0, z), 1); r.exclude = cs.exclude; var h := sp.intersect_ray(r); var y: float = maxf(h.position.y if h else -1e9, alt(x, z)); ys[Vector2i(i, j)] = y; cs.transform.origin = Vector3(x, y + 1.25, z)
			if y < -0.9 or not sp.intersect_shape(cs, 1).is_empty(): q.set_point_solid(Vector2i(i, j))
	q.ys = ys
	var s := _vic(q, Vector2i(((Vector2(da.x, da.z) - mi) / ce).round())); var e := _vic(q, Vector2i(((Vector2(a.x, a.z) - mi) / ce).round())); return Array(q.get_point_path(s, e, true))
func _vic(q: AStarGrid2D, k: Vector2i) -> Vector2i:
	for r in 7:
		for a in range(-r, r + 1):
			for b in range(-r, r + 1): var c := k + Vector2i(a, b); if maxi(absi(a), absi(b)) == r and q.is_in_boundsv(c) and not q.is_point_solid(c): return c
	return k

func _guarda_a(p: Vector3) -> void:
	var v: Vector3 = p - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.5, 1.5)
func d2(p: Vector3) -> float: return Vector2(p.x - G.pg.global_position.x, p.z - G.pg.global_position.z).length()

func vai(p: Vector3, r := 2.0, pre := true) -> bool:
	if _ric and not load("res://game/ricordi.gd").dentro(): return true      # il ricordo e' finito: niente piu' da raggiungere
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	if d2(p) < r: return true
	if opz.tele == "1" and d2(p) > 70.0: _tele(p, 45.0); await aspetta(0.4)
	for giro in 12:
		if _ric and not load("res://game/ricordi.gd").dentro(): G.pg.auto_mov = Vector2.ZERO; return true
		if G.pg.modo == "acqua":
			var t := t_sim; var qui: Vector3 = G.pg.global_position; var visto := t_sim; var lato := 1.0; var di_lato := 0.0
			while G.pg.modo == "acqua" and t_sim - t < 60.0:
				# sotto un pontile la banchina non si sale: si nuota un po' di fianco, una volta di qua e una di la', e si riprova
				if t_sim - visto > 2.5:
					if G.pg.global_position.distance_to(qui) < 1.0 and di_lato < t_sim: lato = -lato * 1.4; di_lato = t_sim + 1.6 * absf(lato)
					qui = G.pg.global_position; visto = t_sim
				var v: Vector3 = p - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z) + (signf(lato) * 1.4 if t_sim < di_lato else 0.0); G.pg.auto_mov = Vector2(0, -1); G.pg.auto_corri = true; await passo_()
			for z in 60: await passo_()
			if G.pg.modo == "acqua": log_("  ancora in acqua a %s" % G.pg.global_position)
		if G.mondo.nome == "brumaria" and d2(p) > 14.0:
			for q in ["taverna", "bottega", "emporio"]:
				var n: Node3D = G.luoghi.nodi[q]; var l: Vector3 = n.to_local(G.pg.global_position)
				if absf(l.x) < 4.2 and absf(l.z) < 6.0 and l.y < 4.0: var u: Vector3 = n.to_global(Vector3(0, 0, 9.0)); await _segui(fine_(G.pg.global_position, u), u, 1.2, 0.45, t_sim + 20.0)
		if d2(p) > 60.0:
			await _griglia(); var o: Vector3 = G.pg.global_position; var a := _libero(_k(Vector2(o.x, o.z))); var b := _libero(_k(Vector2(p.x, p.z))); var via := Array(gr.get_point_path(a, b, true)); var ul: Vector2 = via[-1] if via.size() else Vector2(1e9, 0)
			if ul.distance_to(Vector2(p.x, p.z)) > 60.0: male("nessuna strada a piedi verso %s (arrivo a %.0f m)" % [p, ul.distance_to(Vector2(p.x, p.z))]); _tele(p, 30.0); await aspetta(0.5); continue
			var lon := 0.0; for i in via.size() - 1: lon += via[i].distance_to(via[i + 1])
			if G.dati.get("cavallo", false) and d2(p) > 90.0 and not G.pg.sella: G.pg.monta()
			var es: int = await _segui(via, p, 28.0, 4.0 if G.pg.sella else 2.6, t_sim + lon / 5.0 + 40.0)
			if es == 0: continue
		else:
			G.pg.smonta(); await aspetta(0.3); var via := fine_(G.pg.global_position, p); var es: int = await _segui(via, p, r, 0.45, t_sim + 30.0 + via.size() * 0.3)
			if es == 1 or d2(p) < r: G.pg.auto_mov = Vector2.ZERO; return true
		await aspetta(0.1)
		if giro >= 3:
			# la stessa strada lo riporta sempre contro lo stesso spigolo: si allontana a caso, come farebbe chiunque, e ci riprova da li'
			G.pg.yaw = randf() * TAU; G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); G.pg.auto_salta = true; await aspetta(randf_range(0.7, 1.8)); G.pg.auto_mov = Vector2.ZERO
			if giro > 5: log_("  cambio strada verso %s, giro %d, da %s" % [p, giro, G.pg.global_position])
	G.pg.auto_mov = Vector2.ZERO; male("non raggiungo %s, fermo a %s (%.1f m)" % [p, G.pg.global_position, d2(p)]); return false
func _tele(p: Vector3, d: float) -> void:
	_te(p, d)
func _te(p: Vector3, d: float) -> void:
	var b := p; for i in 200: var a := i * 2.4; var q := p + Vector3(cos(a), 0, sin(a)) * (d + i * 0.1); var h := alt(q.x, q.z); if h > 0.5 and G.mondo.normale(q.x, q.z).y > 0.85: b = Vector3(q.x, h + 0.3, q.z); break
	g._posa(b, 0.0)

func _segui(via: Array, p: Vector3, r: float, tol: float, scad: float) -> int:
	## 1 arrivato, 0 da ricalcolare
	var k := 0; var bl := 0.0; var pr: Vector3 = G.pg.global_position; var prove := 0; var t := 0.0
	while k < via.size():
		if t_sim > scad: return 0
		if G.pg.fermo:
			if G.gioco.in_gioco and G.pg.vita <= 0.0: pass
			await _chiudi_schermi(); G.pg.auto_mov = Vector2.ZERO
			if G.pg.global_position.distance_to(pr) > 20.0: giu += 1; log_("  svenuto"); return 0
			continue
		if d2(p) < r: return 1
		var o := Vector2(G.pg.global_position.x, G.pg.global_position.z); while k < via.size() and o.distance_to(via[k]) < tol: k += 1
		if k >= via.size(): break
		var v: Vector2 = via[k] - o
		if v.length() > 20.0: return 0
		G.pg.yaw = atan2(-v.x, -v.y); G.pg.pitch = 0.0; G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1 if not G.pg.sella or absf(wrapf(atan2(-G.pg.velocity.x, -G.pg.velocity.z) - G.pg.yaw, -PI, PI)) < 0.7 or G.pg.velocity.length() < 7 else -0.3); await _difendi(); await passo_(); t += 1.0 / 60
		if t > 0.8:
			if G.pg.global_position.distance_to(pr) < 0.5:
				prove += 1; G.pg.auto_salta = true
				if prove > 2: G.pg.auto_mov = Vector2([1, -1][prove % 2], -0.3 if prove % 3 else 0.6); G.pg.auto_salta = true; for z in 30: await passo_()
				if prove > 9: return 0
			else: prove = 0
			t = 0.0; pr = G.pg.global_position
	G.pg.auto_mov = Vector2.ZERO; return 1 if d2(p) < r + 1.0 else 0

var _td := 0.0
func _difendi() -> void:
	## se un nemico arriva addosso mentre cammina
	if t_sim < _td: return
	_td = t_sim + 0.25
	for e in G.nemici.vivi: if is_instance_valid(e) and not e.morto and e.arrabbiato and e.global_position.distance_to(G.pg.global_position) < 13.0 and e.tipo != "drago": G.pg.auto_mov = Vector2.ZERO; await _colpo(e); return

# ---------- azioni
func prendi(id: String) -> bool:
	for giro in 5:
		if not g.ha_interagibile(id): await aspetta(1.0); if not g.ha_interagibile(id): male("manca l'interazione " + id); return false
		var x: Dictionary = g.inter.filter(func(q): return q.id == id)[0]; var p: Vector3 = g._pi(x)
		if absf(p.y - G.pg.global_position.y) < 6.0 or d2(p) > 6.0: if not await vai(p, x.r * 0.8 if x.r > 4.0 else minf(x.r * 0.8, 3.4)): return false
		G.pg.auto_mov = Vector2.ZERO; _guarda_a(p + Vector3(0, x.a, 0)); await aspetta(0.35); g._cerca()
		if not g.vicino.is_empty() and g.vicino.id == id: g.usa(); await aspetta(0.6); while G.pg.fermo: await _chiudi_schermi()
		if not g.ha_interagibile(id) or id.begins_with("npc_"): return true
		log_("  riprovo a prendere %s: vicino=%s dist=%.1f y=%.1f/%.1f" % [id, g.vicino.get("id", "-"), d2(p), G.pg.global_position.y, p.y]); await vai(p, x.r * 0.45)
	return false
func parla(id: String) -> bool:
	var t: String = G.storia.attuale(); var ok := await prendi("npc_" + id); await finche(func(): return G.storia.attuale() != t, 2.0); return ok

func lancia(s: String, p: Vector3) -> void:
	G.magia.scegli(s); while G.magia.attesa > 0.0 or G.pg.mana < G.magia.INFO[s].mana: await passo_()
	_guarda_a(p); await passo_(); await passo_(); _guarda_a(p); G.magia.premi(); await passo_(); G.magia.rilascia()
func bersagli(s: String, d: float, fermo_ := false) -> bool:
	for giro in 40:
		if G.magia.bersagli.filter(func(b): return b.magia == s).is_empty(): return true
		var b = null; var m := 1e9
		for q in G.magia.bersagli: if q.magia == s: var l: float = d2(G.magia._pb(q)); if l < m: m = l; b = q
		var p: Vector3 = G.magia._pb(b); if not fermo_ and not await vai(p, d + (giro % 4) * -1.2): return false
		G.pg.auto_mov = Vector2.ZERO; await aspetta(0.2); await lancia(s, p); await aspetta(1.3); await _difendi()
		if giro > 5: log_("  bersaglio %s ancora li' (dist %.1f)" % [b.id, d2(p)])
	return false

func blocchi() -> bool:
	for k in 3:
		if G.storia.attuale() != "blocchi": break
		var c: Vector3 = G.storia.meta_attuale(); var b: RigidBody3D; var m := 1e9
		for j in 3: var q: RigidBody3D = G.luoghi.nodi["blocco%d" % j]; if not q.freeze and q.global_position.distance_to(c) < m: m = q.global_position.distance_to(c); b = q
		if b == null: break
		for giro in 6:
			if not await vai(b.global_position, 5.0): return false
			G.magia.scegli("vis"); await aspetta(0.5); while G.pg.mana < 90: await passo_()
			_guarda_a(b.global_position + Vector3(0, 0.5, 0)); await passo_(); await passo_(); G.magia.auto_tieni = true; G.magia.premi(); G.magia.auto_tieni = true
			if G.magia.preso == null: log_("  vis non ha preso il blocco"); continue
			G.magia.dist_preso = 4.0; var t := 0.0
			while not b.freeze and t < 14.0 and G.magia.preso:
				var o: Vector3 = G.pg.global_position; var v := c - o; v.y = 0; var l := v.length(); G.pg.yaw = lerp_angle(G.pg.yaw, atan2(-v.x, -v.z), 0.08); var py := clampf(atan2(c.y + 0.5 - o.y - 1.6, 4.0), -0.6, 0.6); G.pg.pitch = py; G.pg.auto_corri = false; G.pg.auto_mov = Vector2(0, -0.7) if l > 4.1 else (Vector2(0, 0.7) if l < 3.7 else Vector2.ZERO); t += 1.0 / 60; await passo_()
			G.pg.auto_mov = Vector2.ZERO; G.magia.molla(); await aspetta(0.6)
			if b.freeze: break
			log_("  blocco %d non posato, riprovo (dist %.1f)" % [k, Vector2(b.global_position.x - c.x, b.global_position.z - c.z).length()])
	return true

func _colpo(e: Node3D) -> void:
	var c: Vector3 = e.global_position + Vector3(0, 1.2, 0); var d: float = c.distance_to(G.pg.global_position)
	var s := "ignis" if G.magia.conosce("ignis") else "lux"
	if G.magia.conosce("fulgur") and G.pg.mana > 55 and randf() < 0.3: s = "fulgur"
	elif G.magia.conosce("scutum") and d < 7 and not G.magia.scudo_attivo() and randf() < 0.4: s = "scutum"
	elif G.magia.conosce("ventus") and d < 5 and randf() < 0.5: s = "ventus"
	if G.pg.mana < G.magia.INFO[s].mana: await passo_(); return
	var v: Vector3 = e.get("velocity") if e.get("velocity") != null else Vector3.ZERO; await lancia(s, c + v * d / 38.0)
func combatti(t: String) -> bool:
	var p: Vector3 = G.storia.P(G.storia.tappe[G.storia.i][3]); if d2(p) > 26.0: if not await vai(p, 13.0): return false
	var t0 := t_sim
	while G.storia.attuale() == t and t_sim - t0 < 240.0:
		if G.pg.fermo:
			giu += 1; log_("  svenuto in combattimento")
			while G.pg.fermo: await passo_()
			if d2(p) > 26.0: await vai(p, 13.0)
		var e = null; var m := 60.0
		for q in G.nemici.vivi: if is_instance_valid(q) and not q.morto and q.global_position.distance_to(G.pg.global_position) < m: m = q.global_position.distance_to(G.pg.global_position); e = q
		if e == null: G.pg.auto_mov = Vector2.ZERO; await passo_(); continue
		if m > 22.0: await vai(e.global_position, 14.0); continue
		G.pg.auto_corri = true; G.pg.auto_mov = Vector2(1.0 if int(t_sim / 2.0) % 2 else -1.0, 0.8 if m < 7.0 else 0.0); await _colpo(e)
	G.pg.auto_mov = Vector2.ZERO; return G.storia.attuale() != t

func faro() -> bool:
	## sale davvero la scala a chiocciola
	var f: Node3D = G.luoghi.nodi.faro; if not await vai(f.global_position + Vector3(9, 0, 0), 4.0): return false
	var t0 := t_sim; var ok := false
	for pr in 4:
		ok = await _scala(f); if ok: break
		log_("  scala del faro: caduto a quota %.1f" % (G.pg.global_position.y - f.global_position.y)); await vai(f.global_position + Vector3(9, 0, 0), 4.0)
	if not ok: male("scala del faro non percorribile"); G.pg.teletrasporta(f.global_position + Vector3(2.9, 23.4, 1.0)); await aspetta(1.0)
	log_("  in cima al faro in %.0f s, quota %.1f" % [t_sim - t0, G.pg.global_position.y - f.global_position.y]); return await prendi("pagina")
var scala := {}
func _scala(f: Node3D) -> bool:
	# cerca i gradini con dei raggi: per ogni angolo e raggio la quota percorribile
	var sp: PhysicsDirectSpaceState3D = G.pg.get_world_3d().direct_space_state; var c: Vector3 = f.global_position; var rag := 5.0; var pts := []; var y := 0.0
	var an0 := 0.0; var best := 1e9
	for i in 64: var a := i * TAU / 64; for r in [3.6, 4.0, 4.4, 4.8, 5.2]: var q := PhysicsRayQueryParameters3D.create(c + Vector3(cos(a) * r, 1.4, sin(a) * r), c + Vector3(cos(a) * r, -2, sin(a) * r), 1); var h := sp.intersect_ray(q); if h and not h.collider.has_meta("suolo") and h.position.y - c.y > 0.15 and h.position.y - c.y < best: best = h.position.y - c.y; an0 = a; rag = r
	if best > 100.0: log_("  scala non trovata"); return false
	for verso in [1.0, -1.0]:
		pts.clear(); y = best; var a := an0; rag = 4.2; var cad := 0
		while y < 22.3 and pts.size() < 900:
			a += verso * 0.05; var buoni := []; var yy := 0.0
			for z in 24:
				var r := 2.6 + z * 0.15; var q := PhysicsRayQueryParameters3D.create(c + Vector3(cos(a) * r, y + 1.0, sin(a) * r), c + Vector3(cos(a) * r, y - 0.6, sin(a) * r), 1); var h := sp.intersect_ray(q)
				if h and not h.collider.has_meta("suolo") and h.normal.y > 0.8: buoni.append(r); yy = h.position.y - c.y
			if buoni.is_empty(): break
			y = yy; rag = (buoni[0] + buoni[-1]) * 0.5; pts.append(Vector2(c.x + cos(a) * rag, c.z + sin(a) * rag))
		log_("  scala: verso %+.0f punti %d quota %.1f raggio %.1f da %.2f" % [verso, pts.size(), y, rag, best])
		if pts.size() > 60 and y > 15.0: break
	if pts.size() < 60: return false
	var ind: Vector2 = pts[0] + (pts[0] - Vector2(c.x, c.z)).normalized() * 2.5; if not await vai(Vector3(ind.x, c.y, ind.y), 0.8): return false
	var k := 0; var t := t_sim
	while k < pts.size() and t_sim - t < 90.0:
		var o := Vector2(G.pg.global_position.x, G.pg.global_position.z); while k < pts.size() and o.distance_to(pts[k]) < 0.55: k += 1
		if k >= pts.size(): break
		var v: Vector2 = pts[k] - o; G.pg.yaw = atan2(-v.x, -v.y); G.pg.pitch = 0; G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); await passo_()
		if k > 60 and G.pg.global_position.y - c.y < 1.0: return false
	G.pg.auto_mov = Vector2.ZERO; return G.pg.global_position.y - c.y > 18.0

func imbarca() -> bool:
	# vicino al molo si va dritti alla barca, anche a nuoto: come farebbe chiunque
	var q: Vector3 = G.barca.global_position; if d2(q) > 34.0: await vai(q, 28.0)
	var t1 := t_sim
	while d2(q) > 4.8 and t_sim - t1 < 22.0: var v: Vector3 = q - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; G.pg.auto_mov = Vector2(0, -1); G.pg.auto_corri = true; await passo_()
	G.pg.auto_mov = Vector2.ZERO; if d2(q) > 5.4: if not await vai(q, 5.4): return false
	_guarda_a(G.barca.global_position); await aspetta(0.3); g._cerca(); if g.vicino.get("id", "") != "sali": male("non posso salire sulla barca"); return false
	g.usa(); return true
func naviga(meta: Callable, fine: Callable) -> bool:
	var t0 := t_sim; var pr: Vector3 = G.barca.global_position; var tb := 0.0; G.pg.auto_corri = true; var vmax := 0.0; var beccheggio := 0.0
	while not fine.call() and t_sim - t0 < 420.0:
		if not g.in_gioco or G.pg.fermo: await _chiudi_schermi(); continue
		var p: Vector3 = meta.call(); if p == Vector3.INF: await passo_(); continue
		var o: Vector3 = G.barca.global_position; var err := wrapf(atan2(p.x - o.x, p.z - o.z) - G.barca.rotta, -PI, PI)
		# evita la costa: sonda davanti
		for a in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6]:
			var ang: float = G.barca.rotta + err + a; var lib := true
			for d in [8.0, 16.0, 28.0, 45.0]: if d < Vector2(p.x - o.x, p.z - o.z).length() + 4.0 and alt(o.x + sin(ang) * d, o.z + cos(ang) * d) > -0.9: lib = false; break
			if lib: err = wrapf(err + a, -PI, PI); break
		G.pg.auto_mov = Vector2(clampf(-err * 2.5, -1, 1), -1.0); vmax = maxf(vmax, G.barca.vel); beccheggio = maxf(beccheggio, absf(G.barca.global_basis.y.angle_to(Vector3.UP))); tb += 1.0 / 60; await passo_()
		if tb > 6.0:
			if G.mondo.nome == "isola" or true: if o.distance_to(pr) < 3.0: log_("  barca ferma a %s, fondale %.1f" % [o, alt(o.x, o.z)]); G.pg.auto_mov = Vector2(1, 1); for i in 150: await passo_()
			tb = 0.0; pr = G.barca.global_position
	G.pg.auto_mov = Vector2.ZERO; log_("  navigazione: %.0f s, vel max %.1f, inclinazione max %.0f°" % [t_sim - t0, vmax, rad_to_deg(beccheggio)]); return fine.call()
func attracca() -> bool:
	var m: Vector3 = G.storia.P("molo"); if not await naviga(func(): return Vector3(m.x + 5, 0, m.z + 66), func(): return Vector2(G.barca.global_position.x - m.x - 5, G.barca.global_position.z - m.z - 66).length() < 9.0): return false
	await naviga(func(): return Vector3(m.x + 4, 0, m.z + 46), func(): return Vector2(G.barca.global_position.x - m.x - 4, G.barca.global_position.z - m.z - 46).length() < 5.0 or absf(G.barca.vel) < 0.02 and G.barca.global_position.z < m.z + 60)
	for i in 5:
		g._cerca(); g.usa(); await aspetta(0.6); log_("  sceso a %s modo %s" % [G.pg.global_position, G.pg.modo])
		if G.pg.modo == "piedi": return true
		return await vai(Vector3(m.x, 2, m.z + 5), 5.0)
	return false

func segui_cervo() -> bool:
	var t0 := t_sim; var ca: Vector3 = G.storia.P("caccia"); if d2(ca) < 13.0: await vai(ca + Vector3(9, 0, -3), 2.5); await vai(ca + Vector3(3, 0, 15), 3.0)      # prima si gira attorno alla capanna
	while G.storia.attuale() == "cervo" and t_sim - t0 < 300.0:
		var c: Node3D = G.storia._cervo; if d2(c.global_position) > 8.0: await vai(c.global_position, 7.5) if d2(c.global_position) < 58.0 else await vai(c.global_position, 25.0)
		else: await passo_()
	return G.storia.attuale() != "cervo"
func ingredienti() -> bool:
	for giro in 10:
		if G.storia.attuale() != "ingredienti": return true
		var l: Array = g.inter.filter(func(q): return q.id.begins_with("ninfa") or q.id.begins_with("luna")); if l.is_empty(): return true
		l.sort_custom(func(a, b): return d2(g._pi(a)) < d2(g._pi(b))); var p: Vector3 = g._pi(l[0])
		if l[0].id.begins_with("ninfa"):
			# arriva a riva, poi a nuoto
			var t := t_sim; if d2(p) > 25.0: await vai(p, 22.0)
			while d2(p) > 2.4 and t_sim - t < 90: var v: Vector3 = p - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_mov = Vector2(0, -1); await passo_()
			G.pg.auto_mov = Vector2.ZERO; _guarda_a(p); await aspetta(0.4); g._cerca(); if g.vicino.get("id", "") == l[0].id: g.usa(); await aspetta(0.3)
			else: male("ninfea non raccoglibile: vicino=%s d=%.1f modo=%s y=%.2f" % [g.vicino.get("id", "-"), d2(p), G.pg.modo, G.pg.global_position.y])
		elif not await prendi(l[0].id): return false
		await aspetta(0.8)
	return G.storia.attuale() != "ingredienti"

func drago() -> bool:
	var t0 := t_sim; if d2(G.storia.P("drago")) > 40.0: if not await vai(G.storia.P("drago"), 34.0): return false
	while G.storia.attuale() == "drago" and t_sim - t0 < 400.0:
		if G.pg.fermo:
			giu += 1; log_("  svenuto contro il drago")
			while G.pg.fermo: await passo_()
			await vai(G.storia.P("drago"), 34.0)
		var bs: Array = G.magia.bersagli.filter(func(b): return b.magia == "fulgur")
		if bs.is_empty(): await passo_(); continue
		bs.sort_custom(func(a, b): return d2(G.magia._pb(a)) < d2(G.magia._pb(b))); var p: Vector3 = G.magia._pb(bs[0]); await vai(p, 13.0)
		if not G.magia.scudo_attivo() and G.pg.mana > 60 and randf() < 0.5: await lancia("scutum", p)
		await lancia("fulgur", p); G.pg.auto_mov = Vector2(1 if randf() < 0.5 else -1, 0); await aspetta(1.0); G.pg.auto_mov = Vector2.ZERO
	return G.storia.attuale() != "drago"
func ponte() -> bool:
	var p: Vector3 = G.storia.meta_attuale(); await vai(p, 3.0); return await bersagli("nexus", 60.0, true)
