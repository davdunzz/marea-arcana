extends Node
## Il mondo da toccare e i passanti: si prova ogni cosa, una per tipo, e si guarda dove cammina la gente.
const G = preload("res://game/g.gd")
const Paesi = preload("res://game/paesi.gd")
var guai := 0
var g: Node
func no(t: String) -> void: guai += 1; print("GUAIO ", t)
func passa(n: int) -> void: for i in n: await get_tree().physics_frame
func davanti(e: Dictionary, d := 1.3) -> bool:
	## ci si mette davanti alla cosa, guardandola, e si aspetta che venga offerta
	for k in 12:
		var a := k * TAU / 12.0; var v := Vector3(sin(a), 0, cos(a)) if e.fare not in ["porta", "campana"] else ((e.verso as Vector3).rotated(Vector3.UP, (k - 5.5) * 0.12)); var p: Vector3 = e.p + v * d; p.y = G.alt(p.x, p.z) + 0.1; G.pg.teletrasporta(p); var w: Vector3 = e.p - (p + Vector3(0, 1.62, 0)); G.pg.yaw = atan2(-w.x, -w.z); G.pg.pitch = atan2(w.y, Vector2(w.x, w.z).length()); await passa(12)
		if not G.vivo.qui.is_empty() and G.vivo.qui.get("id", "") == e.id: return true
	return false
func trova(fare: String, che := "", salta := 0) -> Dictionary:
	var c: Vector3 = G.luoghi.P.colledoro if fare in ["cogli"] else G.luoghi.P.portolume; var l: Array = G.vivo.cose.filter(func(e): return e.fare == fare and (che == "" or e.che == che) and not e.has("rotto") and not e.has("rb")); l.sort_custom(func(a, b): return a.p.distance_squared_to(c) < b.p.distance_squared_to(c)); return l[mini(salta, l.size() - 1)] if not l.is_empty() else {}
func _ready() -> void:
	get_viewport().disable_3d = true; G.prova = true; seed(5); g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = 2
	G.dati = {"tappa": "eudora", "mappa": "brumaria", "pos": [0, 6, 1100], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 1, "monete": 20, "infusi": 1, "incantesimi": ["lux", "vis", "ignis", "ventus", "gelum", "scutum", "fulgur"], "visti": ["Portolume"]}
	await g._carica_mappa("brumaria"); g.applica_opzioni("*"); g.in_gioco = true; G.pg.fermo = false; G.cielo.ora = 11.0; await passa(20)
	var conto := {}; for e in G.vivo.cose: conto[e.fare] = conto.get(e.fare, 0) + 1
	print("cose da toccare: ", conto); var ids := {}; for e in G.vivo.cose: ids[e.id] = ids.get(e.id, 0) + 1
	print("doppioni: ", ids.values().filter(func(x): return x > 1).size())
	for s in G.flora.tab:
		var a := 0; var b := 0; for v in G.flora.tab[s].v: a += int(v[3])
		for v in G.flora.tab[s].get("l", []): b += int(v[3])
		if a != int(G.flora.tab[s].n) or G.flora.tab[s].has("l") and b != a: no("conti del bosco sbagliati: %s %d %d %d" % [s, a, b, int(G.flora.tab[s].n)])
	# ogni gesto
	for q in [["porta", ""], ["campana", ""], ["siedi", "panca"], ["siedi", "panca2"], ["acqua", "pozzo"], ["acqua", "fontana"], ["fruga", "cassa"], ["fruga", "sacchi"], ["fruga", "vaso"], ["cogli", "zucca"], ["cogli", "cavolo"], ["cogli", "mais"], ["cucina", "calderone"], ["luce", "braciere"]]:
		var ok := false; var e := {}; var dist: float = {"acqua": 1.9 if q[1] == "pozzo" else 3.2, "porta": 1.5, "campana": 1.6}.get(q[0], 1.2)
		for s in 6:
			e = trova(q[0], q[1], s); if e.is_empty(): break
			if await davanti(e, dist): ok = true; break
		if not ok: no("non si riesce a usare: %s %s (%s)" % [q[0], q[1], "manca" if e.is_empty() else str(e.p)]); continue
		if q[0] == "cucina": G.dati.dispensa = {"zucca": 2, "cavolo": 1, "mais": 1}; await passa(8)
		var prima: Dictionary = (G.dati.get("vivo", {}) as Dictionary).duplicate(true); var inf := int(G.dati.infusi); var t := String(G.vivo._testo); G.gioco._cerca(); if G.gioco.vicino.get("id", "") != "vivo": no("offerta ma non raggiungibile: %s %s" % [q[0], str(G.gioco.vicino.get("id", ""))]); continue
		G.gioco.usa(); await passa(4)
		if q[0] == "cucina":      # si apre il calderone: la zuppa e' un bottone
			var z: Array = G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return x.text == G.t("Zuppa di tre verdure")) if G.ui.schermo else []; if z.is_empty(): no("il calderone non offre la zuppa")
			else: z[0].pressed.emit(); await passa(4)
		var k: String = {"porta": "porte", "campana": "campane", "siedi": "panche", "acqua": "desideri", "fruga": "casse", "cogli": "raccolti", "cucina": "zuppe", "luce": ""}[q[0]]
		if k != "" and str(G.dati.vivo.get(k, 0)) == str(prima.get(k, 0)): no("%s %s non ha fatto niente" % q)
		if q[0] == "siedi":
			if G.pg.modo != "seduto": no("non si e' seduto"); continue
			var o0: float = G.cielo.ora; var c0: Vector3 = G.pg.cam.global_position; await passa(420); var alto: float = G.pg.cam.global_position.y - G.alt(c0.x, c0.z)
			if G.cielo.ora - o0 < 0.6: no("seduti il tempo non corre: %.2f ore" % (G.cielo.ora - o0))
			if alto < 0.9 or alto > 1.6: no("da seduti gli occhi stanno a %.2f m" % alto)
			G.pg.auto_salta = true; await passa(6); if G.pg.modo != "piedi": no("non si rialza"); 
			await passa(60); if absf(G.cielo.fretta - 1.0) > 0.3: no("il tempo corre ancora")
			if G.pg.cam.global_position.y - G.pg.global_position.y < 1.4: no("rialzato, ma gli occhi sono rimasti giu'")
			print("  panca: in 7 secondi %.1f ore, occhi a %.2f m" % [G.cielo.ora - o0, alto])
		if q[0] == "cucina" and int(G.dati.infusi) != inf + 1: no("la zuppa non da' l'infuso")
		if q[0] == "cogli" and q[1] != "mais" and e.n.visible: no("raccolto, ma si vede ancora")
		if q[0] == "luce":
			if not e.has("spento"): no("il braciere non si spegne")
			G.vivo.colpito("ignis", e.p + Vector3(0, 0.6, 0)); if e.has("spento"): no("Ignis non riaccende il braciere")
		if q[0] == "porta": await passa(150)
		print("  ok %-8s %-10s «%s»" % [q[0], q[1], t])
	# il lampione: spento, il vetro non fa piu' luce; riacceso, torna com'era
	var lp := trova("luce", "lampione", 0)
	if lp.is_empty(): no("nessun lampione")
	else:
		var arde := func() -> int:
			var k := 0; for m in lp.n.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): var x: Material = m.get_active_material(i); if (x is StandardMaterial3D and x.emission_enabled) or (x is ShaderMaterial and x.get_shader_parameter("luminoso") != null and float(x.get_shader_parameter("luminoso")) > 0.1): k += 1
			return k
		var a0: int = arde.call(); G.vivo.lume(lp, false); await passa(2); var a1: int = arde.call(); G.vivo.lume(lp, true); await passa(2); var a2: int = arde.call(); print("  lampione: vetri accesi %d, spento %d, riacceso %d" % [a0, a1, a2]); if a1 != 0 or a2 != a0: no("il lampione non si spegne per davvero")
	G.cielo.ora = 11.0; G.pg.vita = 40.0; var po := trova("acqua", "pozzo"); if await davanti(po, 1.9): if G.vivo._testo != "Bevi": no("con poca vita il pozzo dice " + G.vivo._testo)
	G.gioco._cerca(); G.gioco.usa(); await passa(3); if G.pg.vita < G.pg.vita_max - 1.0: no("bere non cura")
	# accarezzare
	var fatte := 0
	for b in g.get_node("fauna").bestie:
		if b.t not in ["cane", "mucca", "asino", "cavallo"] or (G.dati.vivo.get("bestie", []) as Array).has(b.t): continue
		var p: Vector3 = b.n.global_position; G.pg.teletrasporta(p + Vector3(1.8, 0.2, 0)); await passa(10); var w: Vector3 = b.n.global_position + Vector3(0, 0.9, 0) - G.pg.cam.global_position; G.pg.yaw = atan2(-w.x, -w.z); G.pg.pitch = atan2(w.y, Vector2(w.x, w.z).length()); await passa(10)
		if G.vivo.qui.get("id", "") != "bestia": print("  (", b.t, " non offerto: ", G.vivo.qui.get("fare", "-"), " ", G.gioco.vicino.get("id", ""), ")"); continue
		G.gioco._cerca(); G.gioco.usa(); fatte += 1; await passa(5)
	print("  carezze: ", G.dati.vivo.get("bestie", [])); if (G.dati.vivo.get("bestie", []) as Array).size() < 4: no("poche bestie si lasciano accarezzare")
	# staccare, scagliare, rompere, rimettere
	for che in G.vivo.CORPO:
		var l: Array = G.vivo.cose.filter(func(e): return e.che == che and not e.has("rotto") and not e.has("rb") and is_instance_valid(e.n) and e.n.visible); if l.is_empty(): print("  (nessun ", che, " in giro)"); continue
		var e: Dictionary = l[randi() % l.size()]; var casa: Vector3 = e.n.global_position; G.pg.teletrasporta(e.p + Vector3(6, 1, 0)); await passa(6); var rb: RigidBody3D = G.vivo.stacca(e); if rb == null: no("non si stacca: " + che); continue
		await passa(50); if not is_instance_valid(rb): no("%s sparito da fermo" % che); continue
		var giu: float = rb.global_position.y - G.alt(rb.global_position.x, rb.global_position.z); if giu < -0.1 or rb.linear_velocity.length() > 1.5: no("%s: a terra non sta fermo (alto %.2f, veloce %.1f)" % [che, giu, rb.linear_velocity.length()])
		rb.linear_velocity = Vector3(3, 16, 0); await passa(260)
		if G.vivo.CORPO[che][2] != "":
			if not e.has("rotto"): G.vivo.rompi(e, Vector3.UP); await passa(3)
			if e.n.visible: no("%s rotto ma visibile" % che)
		elif e.has("rotto"): no("%s non doveva rompersi" % che)
		G.vivo._rimetti(e); if e.n.global_position.distance_to(casa) > 0.05: no("%s non e' tornato al suo posto: %s" % [che, e.n.global_position - casa])
	await passa(700); print("  schegge ancora in giro: ", G.vivo._schegge); if G.vivo._schegge > 0: no("schegge che non spariscono")
	for k in 40:
		var e: Dictionary = G.vivo.cose.filter(func(x): return G.vivo.CORPO.has(x.che) and not x.has("rb") and not x.has("rotto") and x.n.visible)[randi() % 400]; G.vivo.stacca(e)
	if G.vivo.sciolti.size() > G.vivo.SCIOLTI: no("troppi corpi sciolti")
	# i passanti
	var muri := []; for n in G.luoghi.get_children(): if n is Node3D and n.has_meta("casa") and Paesi.PIENI.has(String(n.get_meta("che", ""))): muri.append([n.global_transform.affine_inverse(), Paesi.PIENI[n.get_meta("che")]])
	for k in G.folla.reti:
		var F = G.folla; var R: Dictionary = F.reti[k]; G.cielo.ora = 11.0; var i0: int = R.vivi[R.vivi.size() / 2]; var dentro := 0; var passi := 0; var tot := 0; var par := 0; var giri := 0; var alt := 0
		for giro in 6:
			var c: Array = R.p[R.vivi[(R.vivi.size() * giro) / 6]]; G.pg.teletrasporta(Vector3(c[0], G.alt(c[0], c[1]) + 0.2, c[1]), randf() * TAU); await passa(30)
			for s in 40:
				await passa(20); giri += 1
				for x in F.gente:
					if x.k < 0: continue
					tot += 1; var p: Vector3 = x.n.global_position; if absf(p.y - G.alt(p.x, p.z)) > 0.05: alt += 1
					if x.con: par += 1
					elif x.sosta <= 0.0: passi += 1
					for m in muri: var q: Vector3 = m[0] * p; if absf(q.x) < m[1][0] and absf(q.z) < m[1][1]: dentro += 1; if dentro < 4: print("   dentro un muro: ", k, " ", p.snapped(Vector3.ONE * 0.1), " tratto ", x.prima, "-", x.k)
		print("PASSANTI %-12s in media %.1f in giro, %d%% camminano, %d%% chiacchierano, dentro ai muri %d su %d, fuori quota %d" % [k, float(tot) / giri, 100 * passi / maxi(tot, 1), 100 * par / maxi(tot, 1), dentro, tot, alt])
		if float(tot) / giri < 4.0: no("poca gente a " + k)
		if dentro > tot * 0.004: no("gente nei muri a " + k)
		if alt > 0: no("gente che vola a " + k)
	G.cielo.ora = 1.0; await passa(400); var notte: int = G.folla.gente.filter(func(x): return x.k >= 0).size(); print("di notte in giro: ", notte)
	print("VIVO problemi: ", guai); get_tree().quit(mini(guai, 1))
