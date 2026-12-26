extends RefCounted
## Il bot del Libro Terzo: naviga, si tuffa, segue le sirene, soffia il vetro, affronta la Muta.
const G = preload("res://game/g.gd")
var b                              # partita.gd
var gm: AStarGrid2D
const CM := 16.0

func log_(s: String) -> void: b.log_("  " + s)
func P(n: String) -> Vector3: return G.luoghi.P[n]
func _carta() -> void:
	if gm != null and gm.get_meta("m") == G.mondo.nome: return
	var m: float = G.mondo.meta; var n := int(2 * m / CM); gm = AStarGrid2D.new(); gm.set_meta("m", G.mondo.nome); gm.region = Rect2i(0, 0, n, n); gm.cell_size = Vector2(CM, CM); gm.offset = Vector2(-m + CM / 2, -m + CM / 2); gm.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; gm.update()
	for i in n:
		for j in n:
			var c := gm.offset + Vector2(i, j) * CM; var h := -99.0; for d in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8), Vector2(8, 8), Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8)]: h = maxf(h, G.alt(c.x + d.x, c.y + d.y))
			if h > -1.7: gm.set_point_solid(Vector2i(i, j))
			elif h > -4.0: gm.set_point_weight_scale(Vector2i(i, j), 2.5)
	# scogli, faraglioni e relitti: la carta del terreno non li sa
	var sp: PhysicsDirectSpaceState3D = b.get_world_3d().direct_space_state if b is Node3D else G.pg.get_world_3d().direct_space_state; var qs := PhysicsShapeQueryParameters3D.new(); var bo := BoxShape3D.new(); bo.size = Vector3(15, 1.6, 15); qs.shape = bo; qs.collision_mask = 1; qs.exclude = [G.barca.corpo.get_rid()]
	for i in n:
		for j in n:
			var k := Vector2i(i, j); if gm.is_point_solid(k): continue
			var c := gm.offset + Vector2(k) * CM; qs.transform = Transform3D(Basis(), Vector3(c.x, 0.6, c.y)); if not sp.intersect_shape(qs, 1).is_empty(): gm.set_point_solid(k)
	# e le pozze chiuse non sono mare: resta solo l'acqua che si raggiunge davvero
	var viste := {}; var coda := [_cella(P("arrivo"))]; viste[coda[0]] = true
	while not coda.is_empty():
		var k: Vector2i = coda.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var z: Vector2i = k + d; if gm.is_in_boundsv(z) and not viste.has(z) and not gm.is_point_solid(z): viste[z] = true; coda.append(z)
	for i in n: for j in n: if not viste.has(Vector2i(i, j)): gm.set_point_solid(Vector2i(i, j))
func _cella(p: Vector3) -> Vector2i:
	var k := Vector2i(((Vector2(p.x, p.z) - gm.offset) / CM).round()).clamp(Vector2i.ZERO, gm.region.size - Vector2i.ONE)
	for r in 24:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1): var c := k + Vector2i(i, j); if maxi(absi(i), absi(j)) == r and gm.is_in_boundsv(c) and not gm.is_point_solid(c): return c
	return k

func in_barca() -> bool:
	if G.pg.modo == "barca": return true
	if G.mondo.nome == "brumaria": return await b.imbarca()
	if b.d2(G.barca.global_position) > 60.0: b.g._barca_vicina(G.pg.global_position); await b.aspetta(0.3)
	for giro in 6:
		var p: Vector3 = G.barca.global_position; var t0: float = b.t_sim
		if G.pg.modo == "acqua":
			while b.d2(p) > 4.0 and b.t_sim - t0 < 40.0: var v: Vector3 = p - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; G.pg.auto_mov = Vector2(0, -1); G.pg.auto_corri = true; await b.passo_()
		elif b.d2(p) > 5.2:
			# prima fino alla riva piu' vicina alla barca, con la strada giusta, poi dritti in acqua
			var ri := _riva(p); if ri != Vector3.INF and b.d2(ri) > 6.0: await b.vai(ri, 3.0)
			while b.d2(p) > 5.0 and b.t_sim - t0 < 25.0 and G.pg.modo != "acqua": var v: Vector3 = p - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; G.pg.auto_mov = Vector2(0, -1); G.pg.auto_corri = true; await b.passo_()
		G.pg.auto_mov = Vector2.ZERO; await b.aspetta(0.2); b._guarda_a(G.barca.global_position + Vector3(0, 0.8, 0)); await b.passo_(); b.g._cerca()
		if b.g.vicino.get("id", "") == "sali": b.g.usa(); await b.aspetta(0.3)
		if G.pg.modo == "barca": return true
	b.male("non riesco a salire in barca, dist %.1f modo %s, io %s, barca %s, pronta %s, vicino %s" % [b.d2(G.barca.global_position), G.pg.modo, G.pg.global_position, G.barca.global_position, G.barca.pronta, b.g.vicino.get("id", "")]); return false

func _riva(p: Vector3) -> Vector3:
	## il pezzo di terra piu' vicino a un punto in mare
	var r := 2.0
	while r < 110.0:
		for k in 32:
			var a := k * TAU / 32.0; var z := p + Vector3(cos(a) * r, 0, sin(a) * r); z.y = G.alt(z.x, z.z); if z.y > 0.35 and z.y < 3.0: return z
		r += 3.0
	return Vector3.INF
func rotta_a(p: Vector3, r := 14.0, vento := false, max_t := 420.0) -> bool:
	## in barca fino a r metri da p
	if not await in_barca(): return false
	_carta(); var via: Array = Array(gm.get_point_path(_cella(G.barca.global_position), _cella(p), true)); via.append(Vector2(p.x, p.z)); var k := 0; var t0: float = b.t_sim; var pr: Vector3 = G.barca.global_position; var tb := 0.0; var fermi := 0
	while b.t_sim - t0 < max_t:
		if G.pg.modo != "barca": return false
		if not b.g.in_gioco or G.pg.fermo: await b._chiudi_schermi(); continue
		var o: Vector3 = G.barca.global_position; var q := Vector2(o.x, o.z)
		if q.distance_to(Vector2(p.x, p.z)) < r: G.pg.auto_mov = Vector2.ZERO; return true
		while k < via.size() - 1 and q.distance_to(via[k]) < 11.0: k += 1
		var v: Vector2 = via[k] - q; var err := wrapf(atan2(v.x, v.y) - G.barca.rotta, -PI, PI); G.pg.auto_corri = true; G.pg.auto_mov = Vector2(clampf(-err * 2.5, -1, 1), -1.0 if absf(err) < 1.4 else -0.25); tb += 1.0 / 60.0
		if vento and G.magia.attesa <= 0.0 and G.pg.mana > 20.0 and G.barca.spinta < 0.35 and G.barca.presa <= 0.0: G.magia.scegli("ventus"); G.magia.premi()
		if G.barca.presa > 0.0: await _liberati()
		await b.passo_()
		if tb > 7.0:
			if o.distance_to(pr) < 2.5:
				fermi += 1; G.pg.auto_mov = Vector2(1 if fermi % 2 else -1, 1); for z in 150: await b.passo_()
				via = Array(gm.get_point_path(_cella(G.barca.global_position), _cella(p), true)); via.append(Vector2(p.x, p.z)); k = 0
				if fermi > 8: b.male("barca incagliata a %s" % o); return false
			tb = 0.0; pr = G.barca.global_position
	b.male("rotta non finita verso %s, sono a %s" % [p, G.barca.global_position]); return false
func _liberati() -> void:
	for e in G.nemici.vivi:
		if is_instance_valid(e) and not e.morto and e.tipo == "tentacolo" and e.pos_centro().distance_to(G.pg.global_position) < 40.0:
			await b.lancia("fulgur" if G.pg.mana > 40 else "ignis", e.pos_centro()); return

func fai_rotta(dove: String) -> bool:
	var r: Dictionary = G.storia.rotte(); if r.get("mappa", "") != dove: b.male("nessuna rotta per %s: %s" % [dove, r]); return false
	if G.mondo.nome == "brumaria":
		if not await in_barca(): return false
		if not await b.naviga(func(): return Vector3(r.p.x, 0, r.p.z), func(): return Vector2(G.barca.global_position.x - r.p.x, G.barca.global_position.z - r.p.z).length() < 120.0): return false
	elif not await rotta_a(r.p, 120.0): return false
	G.pg.auto_mov = Vector2.ZERO; b.g._cerca(); if b.g.vicino.get("id", "") != "rotta": b.male("la rotta per %s non si apre: %s" % [dove, b.g.vicino.get("id", "-")]); return false
	b.g.usa(); await b.finche(func(): return G.mondo != null and G.mondo.nome == dove and b.g.in_gioco and not G.pg.fermo, 60.0); return G.mondo.nome == dove
func sbarca(p: Vector3) -> bool:
	## dalla barca alla terra piu' vicina a p
	if G.pg.modo != "barca": return true
	_carta(); var c := gm.offset + Vector2(_cella(p)) * CM; if not await rotta_a(Vector3(c.x, 0, c.y), 9.0): return false
	# si punta la riva piano
	var t0: float = b.t_sim
	while b.t_sim - t0 < 25.0 and G.alt(G.barca.global_position.x, G.barca.global_position.z) < -1.0: var v: Vector3 = p - G.barca.global_position; var err := wrapf(atan2(v.x, v.z) - G.barca.rotta, -PI, PI); G.pg.auto_corri = false; G.pg.auto_mov = Vector2(clampf(-err * 2.5, -1, 1), -0.6); await b.passo_(); if absf(G.barca.vel) < 0.05 and b.t_sim - t0 > 3.0: break
	G.pg.auto_mov = Vector2.ZERO; for i in 60: if absf(G.barca.vel) > 2.0: await b.passo_()
	b.g._cerca(); if b.g.vicino.get("id", "") == "scendi": b.g.usa()
	await b.aspetta(0.5); t0 = b.t_sim
	while G.pg.modo == "acqua" and b.t_sim - t0 < 60.0: var v: Vector3 = p - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; log_("a terra a %s, %.0f m dalla meta" % [G.pg.global_position, b.d2(p)]); return G.pg.modo == "piedi"

func nuota_a(p: Vector3, r := 2.5, max_t := 60.0) -> bool:
	## sott'acqua, in tre dimensioni
	var t0: float = b.t_sim; var pf: Vector3 = G.pg.global_position; var tf := t0; var lato := 1.0
	while b.t_sim - t0 < max_t:
		if G.pg.fermo: await b._chiudi_schermi(); continue
		if b.t_sim - tf > 1.6:
			# un tetto davanti: ci si gira attorno, come farebbe chiunque
			if G.pg.global_position.distance_to(pf) < 1.0:
				var g0: Vector3 = p - G.pg.global_position; lato = -lato; G.pg.auto_scendi = false
				for z in 100: G.pg.yaw = atan2(-g0.x, -g0.z) + lato * 1.35; G.pg.pitch = 0.35; G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); await b.passo_()
			pf = G.pg.global_position; tf = b.t_sim
		var v: Vector3 = p - G.pg.cam.global_position; if v.length() < r: G.pg.auto_mov = Vector2.ZERO; G.pg.auto_scendi = false; return true
		G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.4, 1.4); G.pg.auto_scendi = not G.pg.immerso and v.y < -1.0; G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; G.pg.auto_scendi = false; b.male("nuoto non finito verso %s da %s immerso %s" % [p, G.pg.global_position, G.pg.immerso]); return false

func tappa(t: String) -> bool:
	match t:
		"brezza3":
			if G.in_scuola():      # si esce dal cortile e dal portone, a piedi
				if not await b.b2.fuori("cortile"): return false
				b.log_("  in cortile a %s" % b.b2.CL())
				for z in [-6, 4, 24, 34, 48, 80, 120, 160, 200, 262]: if not await b.b2.passo(b.b2.C(Vector3(6.4 if z == 34 else 0.0, 0, z)), 1.8, 40.0): return false      # a 34 c'e' la fontana del cortile: ci si gira attorno
				b.log_("  fuori dal castello a %s" % b.b2.CL())
			return await b.parla("brezza")
		"scafo3": return await b.parla("olmo")
		"salpa3":
			if not await in_barca(): return false
			var a := P("arrivo"); return await b.naviga(func(): return Vector3(a.x, 0, a.z + 60) if G.mondo and G.mondo.nome == "brumaria" else Vector3.INF, func(): return G.mondo != null and G.mondo.nome == "arcipelago" and b.g.in_gioco)
		"luce3": return await sbarca(P("molo") + Vector3(0, 0, -14))
		"marea3": return await b.parla("marea")
		"senzanome":
			for id in ["isolano1", "isolano2", "bimba"]:
				if not await b.prendi("npc_" + id): return false
				await b.aspetta(0.6); while not G.ui.dial.is_empty(): await b.passo_()
			return true
		"olio3": return await olio()
		"tre_isole": return await isole()
		"libero":
			# si torna a Brumaria, e poi di nuovo a sud: le due mappe devono riaprirsi com'erano
			var no: int = G.isole.nomi().size() if G.isole else 6
			if G.isole and not await fai_rotta("brumaria"): return false
			log_("a Brumaria, tappa %s, modo %s" % [G.storia.attuale(), G.pg.modo]); await b.aspetta(1.0)
			if not await fai_rotta("arcipelago"): return false
			if G.isole.nomi().size() != no: b.male("nomi persi nel viaggio: %d invece di %d" % [G.isole.nomi().size(), no]); return false
			log_("e di nuovo alle isole, %d nomi" % no); b.finito = true; return true
		"sirene3": return await sirene()
		"sotto3": return await sotto()
		"registro3": return await registro()
		"bonaccia3":
			var u := P("ultima"); if G.pg.modo != "barca" and not await in_barca(): return false
			await rotta_a(u, 116.0, true, 400.0); return true
		"ultima3":
			if not await sbarca(P("casa") + Vector3(0, 0, -30)): return false
			for k in ["amaca", "tacche", "disegno", "tazze"]: if not await b.prendi("ca_" + k): return false
			await b.finche(func(): return b.g.ha_interagibile("libro3"), 4.0); return await b.prendi("libro3")
		"muta3": return await la_muta()
		"nome3", "festa3": await b.finche(func(): return not G.pg.fermo and G.storia.npc.has("marea") and G.storia.npc.marea.has_meta("dialogo"), 8.0); return await b.parla("marea")
	return false

func sali_faro() -> bool:
	var f: Node3D = G.luoghi.nodi.faro; if not await b.vai(f.global_position + Vector3(9, 0, 0), 4.0): return false
	for pr in 4:
		if await b._scala(f): return true
		await b.vai(f.global_position + Vector3(9, 0, 0), 4.0)
	b.male("scala del faro non percorribile"); G.pg.teletrasporta(f.global_position + Vector3(2.9, 23.4, 1.0)); return true
func olio() -> bool:
	var f := P("faro"); if not await b.vai(f + Vector3(5, 0, 11), 6.0): return false
	var t0: float = b.t_sim
	while G.storia._f3 < 3 and b.t_sim - t0 < 240.0:
		if G.pg.fermo: await b._chiudi_schermi(); continue
		var e = null; var m := 60.0
		for q in G.nemici.vivi: if is_instance_valid(q) and not q.morto and q.global_position.distance_to(G.pg.global_position) < m: m = q.global_position.distance_to(G.pg.global_position); e = q
		if e == null:
			G.pg.auto_mov = Vector2.ZERO; await b.passo_(); if b.d2(f) > 30.0: await b.vai(f + Vector3(5, 0, 11), 6.0)
			continue
		if m > 24.0: await b.vai(e.global_position, 14.0); continue
		G.pg.auto_corri = true; G.pg.auto_mov = Vector2(1.0 if int(b.t_sim / 2.0) % 2 else -1.0, 0.6 if m < 6.0 else 0.0); await b._colpo(e)
	G.pg.auto_mov = Vector2.ZERO; if G.storia._f3 != 3: b.male("la difesa del faro non finisce"); return false
	log_("difesa finita in %.0f s" % (b.t_sim - t0)); if not await sali_faro(): return false
	if not await b.bersagli("lux", 6.0, true): return false
	await b.aspetta(0.5); G.pg.teletrasporta(f + Vector3(9, 0.6, 9)); await b.aspetta(0.4); return await b.parla("marea")

func isole() -> bool:
	for id in b.opz.get("isole", "dondola,promessa,vetriola").split(","):
		var t0: float = b.t_sim; log_("isola " + id)
		while not G.isole.ha(id):
			var k: int = G.incarichi.stato(id); if b.t_sim - t0 > 900.0: b.male("isola %s ferma al passo %d" % [id, k]); return false
			if not await passo_isola(id, k): b.male("isola %s, passo %d non riuscito" % [id, k]); return false
			await b.aspetta(0.3); while G.pg.fermo or not G.ui.dial.is_empty(): await b._chiudi_schermi()
		log_("isola %s fatta in %.0f s, vita %d" % [id, b.t_sim - t0, int(G.pg.vita)])
	await b.finche(func(): return G.storia.attuale() != "tre_isole", 20.0); return true
func passo_isola(id: String, k: int) -> bool:
	var I = G.incarichi; if not I.lav.has(id): await b.aspetta(0.2); return true
	var s: Dictionary = I.lav[id].s; var t0: float = b.t_sim; var pp: Array = I.punti(id)
	match s.k:
		"vai":
			var p: Vector3 = pp[0]; if not await rotta_a(p, float(s.r) - 6.0): return false
			await b.finche(func(): return I.stato(id) != k, 4.0); return I.stato(id) != k
		"parla":
			if G.pg.modo == "barca" and not await sbarca(pp[0]): return false
			if id == "vetriola" and k == 5: return await scendi_vulcano(id, k)
			if not await b.prendi("npc_" + s.id): return false
			await b.finche(func(): return I.stato(id) != k, 4.0); return I.stato(id) != k
		"raccogli":
			if G.pg.modo == "barca" and not await sbarca(pp[0]): return false
			for z in s.pp.size(): var ki := "inc_%s_%d" % [id, z]; if b.g.ha_interagibile(ki) and not await b.prendi(ki): return false
			await b.finche(func(): return I.stato(id) != k, 3.0); return I.stato(id) != k
		"usa":
			if G.pg.modo == "barca" and not await sbarca(pp[0]): return false
			if not await b.prendi("inc_" + id): return false
			await b.finche(func(): return I.stato(id) != k, 20.0); return I.stato(id) != k
		"caccia":
			if G.pg.modo == "barca" and not await sbarca(pp[0]): return false
			while I.stato(id) == k and b.t_sim - t0 < 200.0:
				if G.pg.fermo: await b._chiudi_schermi(); continue
				var e = null; var m := 70.0
				for q in G.nemici.vivi: if is_instance_valid(q) and not q.morto and q.global_position.distance_to(G.pg.global_position) < m: m = q.global_position.distance_to(G.pg.global_position); e = q
				if e == null:
					await b.passo_(); if b.d2(pp[0]) > 20.0: await b.vai(pp[0], 12.0)
					continue
				if m > 22.0: await b.vai(e.global_position, 13.0); continue
				G.pg.auto_corri = true; G.pg.auto_mov = Vector2(1.0 if int(b.t_sim / 2.0) % 2 else -1.0, 0.7 if m < 6.0 else 0.0); await b._colpo(e)
			G.pg.auto_mov = Vector2.ZERO; return I.stato(id) != k
		"magia":
			if s.get("fai", "") == "vetro": return await vetro(id, k)
			if s.get("fai", "") == "cuore":
				if not await b.vai(P("cratere") + Vector3(0, 0, -43), 4.0): return false
				if not await b.bersagli("ignis", 60.0): return false
				await b.finche(func(): return I.stato(id) != k, 6.0); return I.stato(id) != k
			if G.pg.modo == "barca" and not await sbarca(pp[0]): return false
			if not await b.bersagli(s.s, 22.0 if s.get("fai", "") == "lumini" else 8.0 if s.s != "ventus" else 9.0): return false
			await b.finche(func(): return I.stato(id) != k, 12.0); return I.stato(id) != k
	return false
func scendi_vulcano(id: String, k: int) -> bool:
	var v0: float = G.pg.vita; if not await b.prendi("npc_ampolla"): return false
	log_("discesa: vita da %d a %d" % [int(v0), int(G.pg.vita)]); await b.finche(func(): return G.incarichi.stato(id) != k, 4.0); return G.incarichi.stato(id) != k
func vetro(id: String, k: int) -> bool:
	var t0: float = b.t_sim; if not await b.vai(G.luoghi.nodi.bolla.global_position + Vector3(-3, 0, 3), 3.0): return false
	var sba := false
	while G.incarichi.stato(id) == k and b.t_sim - t0 < 120.0:
		var v: Dictionary = G.incarichi._vet
		if not v.is_empty() and v.k != "":
			var s: String = v.k; if not sba and v.n == 3: s = "gelum" if v.k != "gelum" else "ignis"; sba = true
			await b.aspetta(0.4); await b.lancia(s, G.luoghi.nodi.bolla.global_position + Vector3(0, 4, 0)); await b.aspetta(0.3)
		else: await b.passo_()
	log_("vetro in %.0f s" % (b.t_sim - t0)); return G.incarichi.stato(id) != k

var _td := -1
func sirene() -> bool:
	var c := P("sirene"); var sb := false; var t0: float = b.t_sim; if not await rotta_a(c, 258.0): return false
	while G.storia.attuale() == "sirene3" and b.t_sim - t0 < 400.0:
		if int(b.t_sim) % 15 == 0 and int(b.t_sim) != _td: _td = int(b.t_sim); log_("  f3 %d giro %s voci %d fermo %s dial %s barca %s modo %s" % [G.storia._f3, G.storia._sir.get("giro", "-"), G.storia._sir.voci.size(), G.pg.fermo, not G.ui.dial.is_empty(), Vector2i(G.barca.global_position.x, G.barca.global_position.z), G.pg.modo])
		if G.pg.fermo or not G.ui.dial.is_empty(): await b._chiudi_schermi(); continue
		if G.storia._f3 == 1:
			var v: Array = G.storia._sir.voci; if v.is_empty(): await b.passo_(); continue
			var q: Array = v.filter(func(x): return x[2])[0]; var giro: int = G.storia._sir.giro
			log_("  giro %d: %d voci, giusta a %s, io %s" % [giro, v.size(), Vector2i(q[0].global_position.x, q[0].global_position.z), Vector2i(G.barca.global_position.x, G.barca.global_position.z)])
			if giro == 1 and not sb and v.size() > 1: sb = true; q = v.filter(func(x): return not x[2])[0]; log_("provo la voce sbagliata")
			var p: Vector3 = q[0].global_position; var t1: float = b.t_sim
			var via: Array = [Vector2(p.x, p.z)]; var kk := 0      # la via e' libera per costruzione: si va dritti
			while G.storia._f3 == 1 and G.storia._sir.get("giro", 0) == giro and b.t_sim - t1 < 90.0 and is_instance_valid(q[0]) and not G.pg.fermo:
				var o: Vector3 = G.barca.global_position; while kk < via.size() - 1 and Vector2(o.x, o.z).distance_to(via[kk]) < 9.0: kk += 1
				var err := wrapf(atan2(via[kk].x - o.x, via[kk].y - o.z) - G.barca.rotta, -PI, PI); G.pg.auto_corri = false; G.pg.auto_mov = Vector2(clampf(-err * 2.5, -1, 1), -1.0 if absf(err) < 1.0 else -0.2); await b.passo_()
			if b.t_sim - t1 >= 90.0: b.male("voce del giro %d non raggiunta: %.0f m" % [giro, G.barca.global_position.distance_to(p)]); return false
		elif G.storia._f3 == 3:
			var z0: Vector3 = G.storia._punti[0].global_position if not G.storia._punti.is_empty() else c; log_("  le tre: a %s, io %s, distanza %.0f, cella %s" % [Vector2i(z0.x, z0.z), Vector2i(G.barca.global_position.x, G.barca.global_position.z), z0.distance_to(G.pg.global_position), gm.offset + Vector2(_cella(z0)) * CM])
			if not await rotta_a(G.storia._punti[0].global_position if not G.storia._punti.is_empty() else c, 33.0): return false
			await b.aspetta(0.5)
		else: await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; log_("sirene in %.0f s, scafo %d" % [b.t_sim - t0, int(G.barca.scafo)]); return G.storia.attuale() != "sirene3"

func sotto() -> bool:
	var c := P("sommersa"); if not await rotta_a(c, 40.0): return false
	b.g._cerca(); b.g.usa(); await b.aspetta(0.6); log_("in acqua: modo %s y %.1f" % [G.pg.modo, G.pg.global_position.y]); var t0: float = b.t_sim
	for giro in 12:
		if G.storia.attuale() != "sotto3": return true
		var l: Array = G.magia.bersagli.filter(func(q): return q.magia == "vis"); if l.is_empty(): await b.aspetta(1.0); continue
		var p: Vector3 = G.magia._pb(l[0]); var via := Vector3(p.x, -1.2, p.z) + Vector3(5, 0, 5); if b.d2(p) > 14.0 and not await nuota_a(via, 3.0): return false
		if not await nuota_a(p + Vector3(4.0, 1.4, 4.0), 2.0, 30.0): return false
		for z in G.nemici.vivi: if is_instance_valid(z) and not z.morto and z.tipo == "squalo" and z.global_position.distance_to(G.pg.global_position) < 14.0: await b.lancia("fulgur", z.global_position)
		await b.lancia("vis", p); await b.aspetta(1.2)
	log_("campane in %.0f s vita %d" % [b.t_sim - t0, int(G.pg.vita)]); return G.storia.attuale() != "sotto3"
func registro() -> bool:
	var w := P("campanile"); if not await nuota_a(Vector3(w.x + 1.2, -0.2, w.z + 16.0), 2.5, 90.0): return false
	var t0: float = b.t_sim
	while b.t_sim - t0 < 25.0 and G.pg.global_position.y < w.y + 7.0: var v := Vector3(w.x + 1.2, 0, w.z + 1.6) - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; G.pg.auto_corri = false; G.pg.auto_mov = Vector2(0, -1); await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; log_("sul campanile a quota %.1f" % (G.pg.global_position.y - w.y)); if G.pg.global_position.y < w.y + 7.0: b.male("la rampa del campanile non si sale: %s" % G.pg.global_position); G.pg.teletrasporta(Vector3(w.x + 1.2, w.y + 7.6, w.z + 1.2)); await b.aspetta(0.4)
	t0 = b.t_sim; var rg: Vector3 = G.luoghi.nodi.registro3.global_position
	while b.t_sim - t0 < 5.0 and b.d2(rg) > 1.7: var v := rg - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_mov = Vector2(0, -0.6); await b.passo_()
	G.pg.auto_mov = Vector2.ZERO
	b._guarda_a(G.luoghi.nodi.registro3.global_position + Vector3(0, 1, 0)); await b.aspetta(0.3); b.g._cerca(); if b.g.vicino.get("id", "") != "registro3": b.male("registro non raggiungibile: %s" % str(b.g.vicino.get("id", "-"))); return false
	b.g.usa(); await b.aspetta(0.5); return true

func la_muta() -> bool:
	var t0: float = b.t_sim; var giri := 0; await b.aspetta(0.5); while not G.ui.dial.is_empty(): await b.passo_()
	if not await in_barca(): return false
	var ult := 0.0; var naufragi := 0; var era := false
	while G.storia.attuale() == "muta3" and b.t_sim - t0 < 700.0 and (not b._ric or load("res://game/ricordi.gd").dentro()):
		if G.pg.fermo or not G.ui.dial.is_empty():
			if not era and G.storia._f3 == 9: naufragi += 1; era = true
			await b._chiudi_schermi(); continue
		era = false; if G.pg.modo != "barca": await in_barca(); continue
		var m = G.storia.muta; if not is_instance_valid(m): await b.passo_(); continue
		if m.giro != giri: giri = m.giro; log_("giro %d a %.0f s, scafo %d vita %d" % [giri, b.t_sim - t0, int(G.barca.scafo), int(G.pg.vita)])
		# si gira attorno, larghi, e si tira a chi c'e'
		var o: Vector3 = G.barca.global_position; var v := o - m.centro as Vector3; v.y = 0; var d := v.length(); var tan := v.cross(Vector3.UP).normalized(); var dir := tan + v.normalized() * clampf((64.0 - d) / 22.0, -1.0, 1.0); var err := wrapf(atan2(dir.x, dir.z) - G.barca.rotta, -PI, PI); G.pg.auto_corri = true; G.pg.auto_mov = Vector2(clampf(-err * 2.5, -1, 1), -1.0)
		if m.tira > 0.0 and G.barca.spinta < 0.3 and G.pg.mana > 14.0 and G.magia.attesa <= 0.0: G.magia.scegli("ventus"); G.magia.premi(); await b.passo_(); continue
		var on: bool = m.onde.any(func(q): return not q[1] and absf(d - q[0].r) < 24.0)
		if on and not G.magia.scudo_attivo() and G.pg.mana > 20.0 and G.magia.attesa <= 0.0: G.magia.scegli("scutum"); G.magia.premi(); await b.passo_(); continue
		if b.t_sim - ult > 0.5 and G.magia.attesa <= 0.0 and G.pg.mana > 16.0:
			ult = b.t_sim; var e = null; var md := 95.0
			for q in G.nemici.vivi: if is_instance_valid(q) and not q.morto and not q.invulnerabile and q.pos_centro().distance_to(o) < md and (q.tipo == "muta" or q.su > 0.5): md = q.pos_centro().distance_to(o); e = q
			if e != null: var s: String = "fulgur" if G.pg.mana > 60.0 and md < 40.0 else "ignis"; G.magia.scegli(s); b._guarda_a(e.pos_centro()); await b.passo_(); if is_instance_valid(e): b._guarda_a(e.pos_centro() + Vector3(0, md * 0.0, 0)); G.magia.premi()
		await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; log_("la Muta in %.0f s, naufragi %d" % [b.t_sim - t0, naufragi]); return G.storia.attuale() != "muta3"

func _dbg(t: String) -> void:
	if fmod(b.t_sim, 2.0) < 0.02: print('[dbg] ' + t)
