extends Node
## Le erbe: stanno all'aperto e coi piedi per terra? si raccolgono? le dieci pozioni riescono e fanno quello che dicono?     -- pulisci: toglie da erbe.json quelle messe male
const G = preload("res://game/g.gd")
var guai := 0
func no(t: String) -> void: guai += 1; print("GUAIO ", t)
func fr(n := 1) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	var pulisci := "pulisci" in OS.get_cmdline_user_args(); get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = 0; G.opz.difficolta = 1; G.ui.auto_avanza = true
	G.dati = {"tappa": "eudora", "mappa": "brumaria", "pos": [-250, 6, 1110], "bacchetta": 1, "nome": "Prova", "casa": 1, "monete": 50, "ora": 10.0, "cavallo": true, "sveglio2": true, "infusi": 1, "incantesimi": G.magia.ORDINE.duplicate(), "visti": ["Portolume"], "inc": {}}
	await g._carica_mappa("brumaria"); await g._entra(); G.nemici.liberi = false; G.cielo.scorre = false; await fr(10); var B = G.erbario; var T = B.T; print("erbe piantate: ", B.punti.size()); if B.punti.size() < 500: no("troppo poche erbe")
	if "calderoni" in OS.get_cmdline_user_args(): await cerca_calderoni(); get_tree().quit(); return
	# 1. ognuna al suo posto
	var sp := G.pg.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D; var q := PhysicsShapeQueryParameters3D.new(); q.shape = CylinderShape3D.new(); q.shape.radius = 0.42; q.shape.height = 1.2; q.collision_mask = 1; q.exclude = [G.pg.get_rid()]; var male := {}; var chi := {}
	G.pg.set_physics_process(false); G.erbario.set_process(false)
	for i in B.punti.size():
		var p: Vector3 = B.punti[i][1]; G.pg.global_position = p + Vector3(0, 0.2, 0); G.mondo.collisioni(p, true); await fr(2); q.transform.origin = p + Vector3(0, 0.95, 0); var h := sp.intersect_shape(q, 1)
		if not h.is_empty(): male[i] = true; var n: Node = h[0].collider; var k := String(n.get_parent().name) + "/" + String(n.name); chi[k] = chi.get(k, 0) + 1; continue
		var y: float = G.alt(p.x, p.z); if y < 0.12: male[i] = true; chi["acqua"] = chi.get("acqua", 0) + 1
	print("messe male: ", male.size(), " ", chi)
	if pulisci:
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/erbe.json")); var o := {}
		for i in B.punti.size():
			if male.has(i): continue
			var id: String = B.punti[i][0]; if not o.has(id): o[id] = []
			o[id].append([snappedf(B.punti[i][1].x, 0.1), snappedf(B.punti[i][1].z, 0.1)])
		j.brumaria = o; var f := FileAccess.open("res://assets/dati/erbe.json", FileAccess.WRITE); f.store_string(JSON.stringify(j)); f.close(); print("ripulito: ", o.keys().map(func(k): return [k, o[k].size()])); get_tree().quit(); return
	if male.size() > 0: no("%d erbe finite dentro qualcosa" % male.size())
	G.pg.set_physics_process(true); G.erbario.set_process(true)
	# il diario promette un calderone in ogni paese
	var senza := []; for k in G.lavori.PAESI: if not G.vivo.cose.any(func(e): return e.che == "calderone" and G.lavori.paese_di(e.p, 30.0) == k): senza.append(k)
	if not senza.is_empty(): no("paesi senza calderone: %s" % [senza])
	# 2. si raccolgono, ognuna alla sua ora
	for id in T.ORDINE:
		var i := -1; for k in B.punti.size(): if B.punti[k][0] == id and not B._colta(k): i = k; break
		var p: Vector3 = B.punti[i][1]; G.cielo.ora = 13.0; await vai(p); if B._vicina != i: no("%s: non si offre (%d, vive %d)" % [id, B._vicina, B.vive.size()]); continue
		g._cerca(); if g.vicino.get("id", "") != "erba": no("%s: a portata di mano ma E prende %s" % [id, g.vicino.get("id", "niente")])
		if id == "fungo": B._cogli(i); if B.quante(id) > 0: no("il fungo si coglie di giorno")
		if id in ["fungo", "gazania"]: G.cielo.ora = 0.5; G.cielo._agg = 0.0; await fr(30)
		if id == "gazania": B._cogli(i); if B.quante(id) > 0: no("la gazania si coglie di notte"); G.cielo.ora = 13.0; await fr(30)
		if id == "gazania": G.cielo.ora = 13.0; await fr(30)
		g._cerca(); g.usa(); await fr(40); if B.quante(id) < 1: no("%s non si raccoglie" % id)
		if B.vive.has(i): no("%s raccolta ma e' ancora li'" % id)
		await calma()
	print("raccolte: ", G.dati.erbe, "  viste ", G.dati.erbe_viste.size())
	if G.dati.erbe_viste.size() != 12: no("viste %d" % G.dati.erbe_viste.size())
	G.dati.giorni = int(G.dati.get("giorni", 0)) + 3; if B._colta(0) or G.dati.erbe_colte.is_empty(): no("dopo tre giorni non e' ricresciuta")
	# 3. le pozioni
	G.cielo.ora = 13.0; for id in T.ORDINE: G.dati.erbe[id] = 40
	for p in T.POZIONI:
		var r: Array = T.POZIONI[p].r.duplicate(); if r != T.POZIONI[p].r or not is_sorted(T.POZIONI[p].r): no("ricetta non in ordine: " + p)
		r.shuffle(); var fuori: String = B.cuoci(r); if fuori != p: no("%s diventa %s" % [p, fuori])
		if not G.dati.ricette.has(p): no("%s: ricetta non imparata" % p)
		await calma()
	if B.cuoci(["soffione", "soffione", "soffione"]) != "?": no("tre soffioni non sono una brodaglia")
	var uniche := {}; for p in T.POZIONI: uniche[str(T.POZIONI[p].r)] = p
	if uniche.size() != T.POZIONI.size(): no("due pozioni con la stessa ricetta")
	if int(G.dati.infusi) != 4: no("infusi %d" % int(G.dati.infusi))
	# 4. fanno quello che dicono
	await vai(G.luoghi.P.portolume + Vector3(420, 0, -330)); G.lezioni.effetti.clear(); var salto := func() -> float:
		var y0: float = G.pg.global_position.y; var m := 0.0; G.pg.auto_salta = true
		for k in 60: await fr(1); m = maxf(m, G.pg.global_position.y - y0)
		return m
	var s0: float = await salto.call(); B.bevi("gatto"); await fr(5); var s1: float = await salto.call(); if s1 < s0 * 1.3: no("il gatto salta %.2f contro %.2f" % [s1, s0])
	G.pg.vita = 100.0; G.pg.intoccabile = 0.0; G.pg.colpisci(20.0); var d0: float = 100.0 - G.pg.vita; B.bevi("scoglio"); G.pg.vita = 100.0; G.pg.intoccabile = 0.0; G.pg.colpisci(20.0); var d1: float = 100.0 - G.pg.vita; if absf(d1 - d0 * 0.5) > 1.0: no("scoglio: %.1f contro %.1f" % [d1, d0])
	var m0 := int(G.dati.monete); g.monete(10); if int(G.dati.monete) != m0 + 10: no("monete normali"); 
	B.bevi("fortuna"); m0 = int(G.dati.monete); g.monete(10); if int(G.dati.monete) != m0 + 20: no("la fortuna non raddoppia")
	B.bevi("piccolo"); await fr(150); var occhi: float = G.pg.cam.global_position.y - G.pg.global_position.y; if occhi > 0.95: no("piccolo, ma gli occhi stanno a %.2f m" % occhi)
	B.bevi("respiro"); G.pg.fiato = 30.0; await fr(4); if G.pg.fiato < 99.0: no("il fiato non torna")
	G.cielo.ora = 0.5; await fr(30); var a0: float = G.cielo.env.ambient_light_energy; B.bevi("gufo"); await fr(150); var a1: float = G.cielo.env.ambient_light_energy; if a1 < a0 + 1.0: no("gufo: luce %.2f contro %.2f" % [a1, a0])
	await fr(30); if not B.vive.values().any(func(n): return is_instance_valid(n) and n.has_meta("polvere")): print("  (nessuna erba in vista per gli occhi di gufo)")
	print("salto %.2f -> %.2f, danno %.1f -> %.1f, occhi %.2f m, luce %.2f -> %.2f, attive %s" % [s0, s1, d0, d1, occhi, a0, a1, G.lezioni.effetti.keys()])
	for k in G.lezioni.effetti: G.lezioni.effetti[k] = 0.05
	await fr(200); if not G.lezioni.effetti.is_empty() or G.pg.taglia < 0.95 or G.cielo.gufo > 0.05: no("gli effetti non finiscono: %s %.2f %.2f" % [G.lezioni.effetti, G.pg.taglia, G.cielo.gufo])
	# 5. le schermate: mille clic a caso
	G.dati.dispensa = {"zucca": 2, "cavolo": 1, "mais": 1}; var n := 0
	for giro in 60:
		match giro % 3:
			0: B.calderone({}, func(): pass)
			1: B.borsa()
			2: G.ui.mostra_diario(10)
		await fr(1); if G.ui.schermo == null: continue
		for k in randi_range(1, 7):
			if G.ui.schermo == null: break
			var b: Array = G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return not x.disabled); if b.is_empty(): break
			b[randi() % b.size()].pressed.emit(); n += 1; await fr(1)
		if G.ui.schermo != null: G.ui.chiudi()
		G.pg.fermo = false; await fr(2); await calma()
	for k in G.dati.erbe: if int(G.dati.erbe[k]) < 0: no("erbe sotto zero: " + k)
	for k in G.dati.boccette: if int(G.dati.boccette[k]) < 0 or int(G.dati.boccette[k]) > B.SPAZIO: no("boccette: %s %d" % [k, int(G.dati.boccette[k])])
	print("schermate: %d clic, schermo aperto %s" % [n, G.ui.schermo != null]); print("ERBE problemi: ", guai); get_tree().quit(mini(guai, 1))
func cerca_calderoni() -> void:
	## un posto libero per il calderone, il piu' vicino possibile alla piazza: niente muri, niente passanti, niente porte
	var sp := G.pg.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D; var q := PhysicsShapeQueryParameters3D.new(); q.shape = CylinderShape3D.new(); q.shape.radius = 1.9; q.shape.height = 2.2; q.collision_mask = 1; q.exclude = [G.pg.get_rid()]; var out := {}
	for k in G.lavori.PAESI:
		if k == "borgosalice": continue
		var R: Dictionary = G.folla.reti[k]; var c: Vector2 = R.c; var tr := []; G.pg.set_physics_process(false); G.pg.global_position = Vector3(c.x, G.alt(c.x, c.y) + 1.0, c.y); G.mondo.collisioni(G.pg.global_position, true); await fr(4)
		for r in range(7, 40):
			for i in 40:
				var a := i * TAU / 40.0; var p := c + Vector2(cos(a), sin(a)) * float(r); var y: float = G.alt(p.x, p.y); if y < 1.0 or absf(G.alt(p.x + 1.4, p.y) - G.alt(p.x - 1.4, p.y)) > 0.4 or absf(G.alt(p.x, p.y + 1.4) - G.alt(p.x, p.y - 1.4)) > 0.4: continue
				q.transform.origin = Vector3(p.x, y + 1.35, p.y); if not sp.intersect_shape(q, 1).is_empty(): continue
				var via := 1e9
				for x in R.v: for z in R.v[x]: if z > x: var u: Array = R.p[x]; var w: Array = R.p[z]; via = minf(via, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(u[0], u[1]), Vector2(w[0], w[1]))))
				if via < 2.7: continue
				if G.vivo.cose.any(func(e): return Vector2(e.p.x, e.p.z).distance_to(p) < (4.5 if e.fare == "porta" else 3.0)): continue
				if G.lavori.bacheche.has(k) and Vector2(G.lavori.bacheche[k].global_position.x, G.lavori.bacheche[k].global_position.z).distance_to(p) < 5.0: continue
				if G.storia.npc.values().any(func(n): return is_instance_valid(n) and Vector2(n.global_position.x, n.global_position.z).distance_to(p) < 4.0): continue
				var pi := 1e9; for id in G.incarichi.INC: for z in G.incarichi.punti(id) if G.incarichi.has_method("punti") and G.incarichi.lav.has(id) else []: pi = minf(pi, Vector2(z.x, z.z).distance_to(p))
				if pi < 4.0: continue
				tr = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(rad_to_deg(atan2(c.x - p.x, c.y - p.y)), 0.1)]; break
			if not tr.is_empty(): break
		out[k] = tr; print(k, " ", tr, " a ", snappedf(Vector2(tr[0], tr[1]).distance_to(c), 0.1) if not tr.is_empty() else -1)
	var f := FileAccess.open("res://assets/dati/calderoni.json", FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close()
func is_sorted(a: Array) -> bool: var b := a.duplicate(); b.sort(); return a == b
func vai(p: Vector3) -> void: G.pg.teletrasporta(p + Vector3(0.9, 0.3, 0.4), 0.0); G.mondo.collisioni(p, true); await fr(6); var v: Vector3 = p + Vector3(0, 0.15, 0) - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = atan2(v.y, Vector2(v.x, v.z).length()); await fr(30)
func calma() -> void:
	var t := 0
	while (not G.ui.dial.is_empty() or G.pg.fermo) and t < 900:
		t += 1; if G.ui.schermo != null: G.ui.chiudi()
		await fr(1)
