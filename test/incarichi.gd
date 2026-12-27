extends Node
## Gioca tutti gli incarichi e pesca ogni pesce.  -- [solo=cane,pacco] [foto=dir]
const G = preload("res://game/g.gd")
const T = preload("res://game/testi_inc.gd")
var opz := {"solo": "", "foto": "", "pesca": "1"}
var g: Node
var guai := 0
func guaio(t: String) -> void: guai += 1; print("PROBLEMA ", t)
func fr(n: int) -> void: for i in n: await get_tree().physics_frame
func foto(n: String) -> void:
	if opz.foto == "": return
	get_viewport().disable_3d = false; for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.foto, n], 0.9); get_viewport().disable_3d = true
func guarda_a(p: Vector3) -> void: var v: Vector3 = p - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.4, 1.4)
func vai(p: Vector3, d := 2.0) -> void:
	## arriva vicino a p, dal lato piu' libero
	var m := p + Vector3(d, 0, 0); var ok := false
	for k in 12:
		var a := k * TAU / 12.0; var q := p + Vector3(cos(a), 0, sin(a)) * d; q.y = p.y; var h: float = G.alt(q.x, q.z); if absf(h - p.y) < 1.6: q.y = h
		var s := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.34; c.height = 1.6; s.shape = c; s.transform = Transform3D(Basis(), q + Vector3(0, 1.0, 0)); s.collision_mask = 1
		if get_viewport().world_3d.direct_space_state.intersect_shape(s, 1).is_empty(): m = q; ok = true; break
	if not ok: m = p + Vector3(0, 0.3, 0)
	G.pg.modo = "piedi"; G.pg.teletrasporta(m + Vector3(0, 0.15, 0), 0.0); G.mondo.aggiorna(m, true); await fr(6); guarda_a(p + Vector3(0, 0.6, 0)); await fr(3)
func usa(k: String, attesa := 240) -> bool:
	for i in attesa:
		for x in G.gioco.inter: if x.id == k: x.f.call(); return true
		await fr(1)
	return false
func dialoghi() -> void:
	for i in 900:
		if G.ui.dial.is_empty() and not G.pg.fermo and G.ui.velo.color.a < 0.05: return
		await fr(1)
func una(id: String) -> void:
	var q: Dictionary = T.INC[id]; var I = G.incarichi; var t0 := Engine.get_physics_frames(); G.dati.inc.erase(id); I.allestisci(); await fr(30)
	if not I.aperto(id): guaio("%s non si apre" % id); return
	if String(q.da).begins_with("@"):
		var n: Node3D = G.luoghi.nodi.bacheca if q.da == "@bacheca" else I.arredi.rana[0]; await vai(n.global_position, 2.0); await foto(id + "_0")
		if q.da == "@bacheca": I._proponi(id)
		elif not await usa("rana_re"): guaio("la rana non parla"); return
	else:
		var n: Node3D = G.storia.npc.get(q.da); if n == null: guaio("%s: manca %s" % [id, q.da]); return
		if not n.turni.is_empty(): G.cielo.ora = 10.0; await fr(200)
		await vai(n.global_position, 1.9); await fr(20); await foto(id + "_0"); if not await usa("npc_" + q.da): guaio("%s: non si parla con %s" % [id, q.da]); return
	await dialoghi(); if I.stato(id) != 0: guaio("%s non accettato (%d)" % [id, I.stato(id)]); return
	for k in q.passi.size():
		var s: Dictionary = q.passi[k]; if I.stato(id) != k: guaio("%s: tappa %d invece di %d" % [id, I.stato(id), k]); return
		var w: Dictionary = I.lav[id]; if I.meta() == Vector3.INF and s.k not in ["pesca"]: guaio("%s %d: nessun segno sulla bussola" % [id, k])
		for p in I.punti(id): if s.k != "parla" and (p.y < -0.5 or not is_finite(p.x)): guaio("%s %d: posto sott'acqua %s" % [id, k, p])
		match s.k:
			"parla":
				var n: Node3D = G.storia.npc[s.id]; await vai(n.global_position, 1.9); await fr(12)
				if not await usa("npc_" + s.id): guaio("%s %d: %s non risponde" % [id, k, s.id]); return
				await dialoghi()
			"usa":
				await vai(w.pp[0], 1.8); await fr(10); await foto("%s_%d" % [id, k + 1])
				if G.gioco.inter.filter(func(x): return x.id == "inc_" + id).is_empty(): guaio("%s %d: niente da usare" % [id, k]); return
				await usa("inc_" + id); await fr(20); await dialoghi()
			"vai":
				var p: Vector3 = w.pp[0]; if G.alt(p.x, p.z) < 0.0 and not s.has("mare"): guaio("%s %d in acqua" % [id, k])
				await vai(p, 1.0); await fr(40); await foto("%s_%d" % [id, k + 1])
				if I.stato(id) == k: await usa("inc_att_" + id); await fr(80)
			"raccogli":
				for i in s.pp.size():
					var p: Vector3 = I.pos(s.pp[i].p); await vai(p, 1.5); if i == 0: await foto("%s_%d" % [id, k + 1])
					if not await usa("inc_%s_%d" % [id, i], 60): guaio("%s %d: oggetto %d irraggiungibile" % [id, k, i])
			"magia":
				if s.has("tempo"): G.magia._tocca(s.s, w.pp[0], 1.0); await fr(int(s.tempo) * 60 + 60); if w.n != 0: guaio("%s: il tempo non scade" % id)
				for z in 12:
					if I.stato(id) != k: break
					w = I.lav[id]; if w.pp.is_empty(): await fr(30); continue
					var p: Vector3 = I.punti(id)[0]; await vai(Vector3(p.x, p.y - float(s.get("alto", 0.0)), p.z), 6.0 if not s.has("fai") else 4.0)
					if s.has("fai"): G.pg.teletrasporta(I.pos(s.pp[0]) + Vector3(0, 0.2, 0)); await fr(90)
					guarda_a(I.punti(id)[0] + Vector3(0, 0.0, 0)); await fr(3); if z == 0: await foto("%s_%d" % [id, k + 1])
					G.magia.scelto = s.s; G.magia.attesa = 0.0; G.pg.mana = 100.0; if s.s == "ventus": G.magia._tocca("ventus", I.punti(id)[0], 1.0)
					else: G.magia.premi()
					if opz.has("dbg"): print("tiro ", z, " mira ", G.magia.mira().pos, " bersaglio ", I.punti(id)[0] if I.lav.has(id) and not I.punti(id).is_empty() else "-", " da ", G.pg.cam.global_position, " n ", w.n, " colpi ", G.magia.colpi.size())
					await fr(70); if s.has("fai"): await dialoghi(); await fr(60)
			"caccia":
				var p: Vector3 = w.pp[0]; if s.has("ora") and not I._ora_ok(s): G.cielo.ora = float(s.ora[0]) + 0.6
				await vai(p, 9.0); await fr(40); if w.vivi.is_empty(): guaio("%s %d: nessuno da affrontare" % [id, k]); return
				guarda_a(p + Vector3(0, 1, 0)); await fr(40); await foto("%s_%d" % [id, k + 1])
				for z in 80:
					if I.stato(id) != k: break
					for e in w.vivi: if is_instance_valid(e) and not e.morto: e.danno(120.0, "fulgur", G.pg.global_position); break
					G.pg.vita = G.pg.vita_max; await fr(12)
			"segui":
				if not I._ora_ok(s): G.cielo.ora = 22.0
				for z in 400:
					if I.stato(id) != k: break
					var n: Node3D = w.luce; G.pg.teletrasporta(Vector3(n.global_position.x + 5.0, G.alt(n.global_position.x + 5.0, n.global_position.z) + 0.1, n.global_position.z)); G.mondo.aggiorna(G.pg.global_position); await fr(12); if z == 3: guarda_a(n.global_position); await fr(3); await foto("%s_%d" % [id, k + 1])
			"gara":
				G.dati.cavallo = true; G.pg.sella = true
				for z in s.pp.size() + 2:
					if I.stato(id) != k: break
					G.pg.sella = true; var p: Vector3 = w.anelli[w.i].global_position; G.pg.teletrasporta(Vector3(p.x, G.alt(p.x, p.z) + 0.1, p.z)); G.mondo.aggiorna(p); await fr(5)
				G.pg.sella = false; if w.t <= 0.0: guaio("gara fuori tempo")
			"pesca": for z in int(s.n): G.dati.pescati = int(G.dati.get("pescati", 0)) + 1; await fr(4)
		await fr(30); await dialoghi()
		if I.stato(id) == k: guaio("%s: tappa %d (%s) non si chiude" % [id, k, s.k]); return
	print("%-12s %s  in %.0f s" % [id, "fatto" if I.fatto(id) else "NON FINITO", (Engine.get_physics_frames() - t0) / 60.0]); if not I.fatto(id): guaio(id + " non finito")
func _ready() -> void:
	if DisplayServer.get_name() != "headless": get_viewport().disable_3d = true
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	if opz.foto != "": DirAccess.make_dir_recursive_absolute(opz.foto)
	G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; G.opz.qualita = 2 if opz.foto != "" else 0
	G.dati = {"tappa": "eudora", "incantesimi": G.magia.ORDINE.duplicate(), "mappa": "brumaria", "pos": [-250, 6, 1110], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Davide", "casa": 1, "monete": 40, "ora": 10.0, "cavallo": true, "sveglio2": true}
	await g._carica_mappa("brumaria"); await g._entra(); G.nemici.liberi = false; g.applica_opzioni("*"); await fr(30)
	for id in (opz.solo.split(",") if opz.solo != "" else T.INC.keys()): await una(id)
	# salva e riprendi a meta'
	if opz.solo == "":
		G.dati.inc = {"cane": 2, "regina": 0, "fuochi": 3}; G.dati.inc_n = {"regina": [0, 2]}; var js: Dictionary = JSON.parse_string(JSON.stringify(G.dati)); G.dati = js; G.incarichi.allestisci(); await fr(20)
		if G.incarichi.lav.size() != 3: guaio("ripresa: %d incarichi" % G.incarichi.lav.size())
		if int(G.incarichi.lav.regina.n) != 2: guaio("ripresa: ambra %d" % G.incarichi.lav.regina.n)
	if opz.pesca == "1":
		G.dati.canna = 1; G.dati.pesci = {}; G.pesca.auto = true; var presi := {}; var dove := [["molo", 24, 40], ["lago", 70, -200], ["ninfee", 0, 0], ["arrivo", 0, 0]]
		for z in 60:
			var P: Dictionary = G.luoghi.P; var base: Vector3 = [P.molo + Vector3(-60, 0, 30), P.lago + Vector3(80, 0, -190), P.ninfee, P.portolume + Vector3(150, 0, 170)][z % 4]; var trov := false
			for k in 40:
				var a := randf() * TAU; var r := randf_range(0, 120); var p := base + Vector3(cos(a), 0, sin(a)) * r; p.y = G.alt(p.x, p.z); if p.y < 0.15 or p.y > 5.0: continue
				for q in 16:
					G.pg.teletrasporta(p + Vector3(0, 0.1, 0), q * TAU / 16.0); G.mondo.aggiorna(p); await fr(2); if G.pesca._acqua() != Vector3.INF: trov = true; break
				if trov: break
			if not trov: continue
			G.cielo.ora = [10.0, 23.0, 6.5][z % 3]; G.suono.combatti = 0.0; await fr(30); var n0 := int(G.dati.get("pescati", 0)); if not G.pesca.si_puo(): continue
			G.pesca.comincia(G.pesca._acqua()); if z == 3: await fr(60); await foto("pesca_1")
			for q in 2400:
				if G.pesca.stato == "": break
				if G.pesca.stato == "preso" and G.pesca._t > 0.5: await foto("pesca_%d" % (z + 10))
				await fr(4)
			if G.pesca.stato != "": guaio("pesca bloccata in " + G.pesca.stato); G.pesca.svuota(); G.pg.fermo = false
		print("pesci: ", G.dati.pesci.size(), " specie, ", G.dati.get("pescati", 0), " presi  ", G.dati.pesci.keys()); if G.dati.pesci.size() < 7: guaio("poche specie")
	print("INCARICHI problemi=%d" % guai); get_tree().quit(1 if guai else 0)
