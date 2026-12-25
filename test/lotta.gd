extends Node
## Prova del combattimento: ogni creatura, ogni incantesimo a ogni livello, ogni congiunzione.  -- [foto=/tmp/l] [solo=granchio,vespa] [cosa=creature,livelli,unioni]
const G = preload("res://game/g.gd")
const Arte = preload("res://game/arte.gd")
var opz := {"foto": "", "solo": "", "cosa": "creature,livelli,unioni", "ora": "11"}
var g: Node
var guai := 0
var subiti := 0.0
func guaio(t: String) -> void: guai += 1; print("PROBLEMA ", t)
func fr(n: int) -> void: for i in n: await get_tree().physics_frame
func foto(n: String) -> void:
	if opz.foto == "": return
	get_viewport().disable_3d = false; for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.foto, n], 0.9); get_viewport().disable_3d = true
func guarda_a(p: Vector3) -> void:
	var v: Vector3 = p - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.4, 1.4)
func davanti(d: float, a := 0.0) -> Vector3:
	var v := Vector3(-sin(G.pg.yaw + a), 0, -cos(G.pg.yaw + a)); var p: Vector3 = G.pg.global_position + v * d; p.y = G.alt(p.x, p.z); return p
func lancia(s: String) -> void: G.magia.scelto = s; G.magia.attesa = 0.0; G.pg.mana = G.pg.mana_max; G.magia.premi(); G.magia.rilascia()
func _ready() -> void:
	if DisplayServer.get_name() != "headless": get_viewport().disable_3d = true
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	if opz.foto != "": DirAccess.make_dir_recursive_absolute(opz.foto)
	G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; G.opz.qualita = 2 if opz.foto != "" else 0
	G.dati = {"tappa": "pozione", "incantesimi": G.magia.ORDINE.duplicate(), "mappa": "brumaria", "pos": [560, 53, 45], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Davide", "casa": 1, "monete": 40, "ora": float(opz.ora), "cavallo": true}
	await g._carica_mappa("brumaria"); await g._entra(); G.nemici.liberi = false; g.applica_opzioni("*"); await fr(30); G.ui.pan_tit.visible = false; G.ui.coda_diario.clear(); var casa: Vector3 = G.pg.global_position
	if "sfilata" in opz.cosa:
		for t in (opz.solo.split(",") if opz.solo != "" else ["affogato", "spaventapasseri", "granchio", "vespa", "serpente", "golem"]):
			G.nemici.svuota(); await fr(2); var l := []
			for i in 3: var e = G.nemici.crea(t, davanti(float(opz.get("dist", "6")), (i - 1) * 0.42)); l.append(e)
			guarda_a(davanti(6.0) + Vector3(0, 0.8, 0)); await fr(int(opz.get("dopo", "50"))); G.pg._agg_cam(0.0, true); G.pg.vita = 100; await foto("sf_" + t)
	if "creature" in opz.cosa:
		for t in (opz.solo.split(",") if opz.solo != "" else ["silente", "cancellatore", "armatura", "lupo", "ragno", "affogato", "spaventapasseri", "granchio", "vespa", "serpente", "golem", "signore"]):
			G.nemici.svuota(); G.magia.svuota(); G.pg.teletrasporta(casa, 0.0); G.pg.vita = G.pg.vita_max; G.dati.maestria = {}; await fr(5); var n := 1 if t in ["golem", "signore"] else 3; var l := []
			for i in n: var e = G.nemici.crea(t, davanti(9.0, (i - (n - 1) * 0.5) * 0.45)); l.append(e)
			guarda_a(davanti(9.0) + Vector3(0, 0.8, 0)); await fr(90); await foto(t + "_1"); subiti = 0.0; var colpi := 0
			for i in 420:
				var pv: float = G.pg.vita; await fr(1)
				if G.pg.vita < pv - 0.5: subiti += pv - G.pg.vita; colpi += 1
				if G.pg.vita < 40: G.pg.vita = G.pg.vita_max
				var vi := l.filter(func(e): return is_instance_valid(e) and not e.morto); if not vi.is_empty() and t != "spaventapasseri": vi.sort_custom(func(a, b): return a.global_position.distance_to(G.pg.global_position) < b.global_position.distance_to(G.pg.global_position)); guarda_a(vi[0].pos_centro())
				if t == "spaventapasseri" and i % 60 == 30: G.pg.yaw += PI
				if i in [60, 130, 210]: await foto("%s_%d" % [t, i])
			if colpi == 0: guaio("%s non mi ha mai colpito in 7 secondi" % t)
			for e in l: if is_instance_valid(e) and (not is_finite(e.global_position.x) or e.global_position.distance_to(casa) > 60.0): guaio("%s e' finito lontano %s" % [t, e.global_position])
			var k := 0; var ord := ["gelum", "vis", "ignis", "ventus", "fulgur", "lux", "ignis", "ignis", "scutum", "ventus", "gelum", "fulgur"]; var fine := false; var t0 := Engine.get_physics_frames()
			while Engine.get_physics_frames() - t0 < 60 * 70:
				var vi := l.filter(func(e): return is_instance_valid(e) and not e.morto)
				if vi.is_empty(): fine = true; break
				vi.sort_custom(func(a, b): return a.global_position.distance_to(G.pg.global_position) < b.global_position.distance_to(G.pg.global_position)); guarda_a(vi[0].pos_centro()); await fr(2); lancia(ord[k % ord.size()]); k += 1
				for i in 28: await fr(1); G.pg.vita = maxf(G.pg.vita, 45.0)
				if k == 2: await foto(t + "_colpi")
			print("%-16s colpi subiti %d (%.0f danni)  abbattuti in %.1f s con %d incantesimi" % [t, colpi, subiti, (Engine.get_physics_frames() - t0) / 60.0, k])
			if not fine: guaio("%s: ancora vivo dopo 70 secondi" % t)
			await fr(20); await foto(t + "_fine")
	if "livelli" in opz.cosa:
		for s in G.magia.ORDINE:
			for gr in 5:
				G.nemici.svuota(); G.magia.svuota(); G.pg.teletrasporta(casa, 0.0); G.pg.vita = 60.0; G.dati.maestria = {s: Arte.SOGLIE[gr]}; G.magia.t_scudo = 0.0; await fr(3); if Arte.grado(s) != gr: guaio("grado %s %d" % [s, gr])
				var l := []; for i in 4: var e = G.nemici.crea(["lupo", "silente", "ragno", "armatura"][i], davanti(6.5 + (i % 2) * 1.5, (i - 1.5) * 0.28)); e.vita = 1000.0; e.stordito = 3.0; l.append(e)
				guarda_a(l[1].pos_centro()); await fr(8); lancia(s); await fr(14); await foto("liv_%s_%d" % [s, gr]); await fr(100)
				var q := 0.0; for e in l: if is_instance_valid(e): q += 1000.0 - e.vita
				print("%-8s grado %d  danni %.0f" % [s, gr, q]); if s in ["ignis", "gelum", "fulgur", "vis", "ventus"] and q <= 0.0: guaio("%s grado %d non fa danni" % [s, gr])
				if s == "volatus": G.pg.scendi_scopa(); await fr(60)
	if "unioni" in opz.cosa:
		for u in (opz.solo.split(",") if opz.solo != "" else Arte.UNIONI.keys()):
			G.nemici.svuota(); G.magia.svuota(); G.pg.teletrasporta(casa, 0.0); G.pg.vita = 60.0; G.dati.unioni = {}; await fr(3); var l := []; for i in 4: var e = G.nemici.crea(["lupo", "ragno", "silente", "lupo"][i], davanti(6.0 + (i % 2) * 1.2, (i - 1.5) * 0.25)); e.vita = 1000.0; e.stordito = 6.0; l.append(e)
			guarda_a(l[1].pos_centro()); await fr(8); lancia(Arte.UNIONI[u].da); await fr(26); guarda_a(l[1].pos_centro()); await fr(3); var v0 := 0.0; for e in l: if is_instance_valid(e): v0 += e.vita
			lancia(Arte.UNIONI[u].poi); await fr(12); await foto("uni_" + u); await fr(30); var v1 := 0.0; for e in l: if is_instance_valid(e): v1 += e.vita
			print("%-10s scattata %s  danni %.0f" % [u, G.dati.unioni, v0 - v1]); if not G.dati.unioni.has(u): guaio("la congiunzione %s non scatta" % u)
	print("LOTTA problemi=%d" % guai); get_tree().quit(1 if guai else 0)
