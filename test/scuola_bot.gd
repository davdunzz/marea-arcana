extends RefCounted
## Il robot che frequenta la scuola: cammina per le scale, segue le lezioni, duella, risolve la cripta.
const G = preload("res://game/g.gd")
var b                                # partita.gd
func L() -> Vector3: return G.scuola.to_local(G.pg.global_position)
func C(l: Vector3) -> Vector3: return G.luoghi.nodi.castello.to_global(l)
func CL() -> Vector3: return G.luoghi.nodi.castello.to_local(G.pg.global_position)
func calmo() -> void: while G.pg.fermo or not G.ui.dial.is_empty() or G.ui.schermo != null or G.scuola._transito: G.pg.auto_mov = Vector2.ZERO; await b._chiudi_schermi()

func passo(q: Vector3, r := 0.5, s := 16.0, corri := false, _ri := false) -> bool:
	## verso un punto del mondo, in linea retta
	var t: float = b.t_sim + s; var pr: Vector3 = G.pg.global_position; var tp: float = b.t_sim
	var era: bool = G.in_scuola()
	while true:
		if G.pg.fermo: await calmo(); t += 0.05
		if G.in_scuola() != era: G.pg.auto_mov = Vector2.ZERO; return true
		var v: Vector3 = q - G.pg.global_position; v.y = 0
		if v.length() < r: G.pg.auto_mov = Vector2.ZERO; return true
		if b.t_sim > t and not _ri and G.in_scuola() and G.scuola.dentro == "cripta":
			# un combattimento puo' averlo spinto nella sala di prima, di fianco al varco: si torna al centro del corridoio e si riprova
			var o := L(); var w: Vector3 = G.scuola.to_local(q)
			for z in [Vector3(0, o.y, o.z), Vector3(0, w.y, w.z)]: await passo(G.scuola.mondo(z), 0.9, 14.0, corri, true)
			return await passo(q, r, s, corri, true)
		if b.t_sim > t: G.pg.auto_mov = Vector2.ZERO; b.male("bloccato a %s (stanza '%s') verso %s, mancano %.1f m" % [L() if G.in_scuola() else CL(), G.scuola.dentro, G.scuola.to_local(q) if G.in_scuola() else G.luoghi.nodi.castello.to_local(q), v.length()]); return false
		G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; G.pg.auto_corri = corri; G.pg.auto_mov = Vector2(0, -1 if v.length() > 0.9 else -0.55)
		if b.t_sim - tp > 1.6:
			if G.pg.global_position.distance_to(pr) < 0.25: G.pg.auto_salta = true
			pr = G.pg.global_position; tp = b.t_sim
		await b.passo_()
	return false

func vai(l: Vector3, r := 0.6) -> bool:
	## dentro la scuola, per le scale e le porte vere
	if b.opz.tele == "1": G.scuola.metti_dentro(G.scuola.stanza_di(l + Vector3.UP * 0.5), l, 0.0); await b.aspetta(0.3); return true
	var via: Array = G.scuola.percorso(L(), l); var k := 0
	while k < via.size() - 1 and via.size() > 1 and Vector2(via[1].x - L().x, via[1].z - L().z).length() < Vector2(via[1].x - via[0].x, via[1].z - via[0].z).length() and absf(via[0].y - L().y) < 0.6 and absf(via[1].y - via[0].y) < 0.1: via.pop_front()
	if b.opz.has("traccia"): b.log_("  strada %s -> %s: %s" % [L(), l, via])
	for p in via:
		var w: Vector3 = G.scuola.to_global(p); var piede: bool = G.scuola.abitanti.any(func(n): return is_instance_valid(n) and n.global_position.distance_to(w) < 0.9)      # se proprio li' c'e' qualcuno fermo, basta passargli accanto
		if not await passo(w, r if p == via[-1] else (1.35 if piede else 0.55), 24.0): return false
	return true

func dentro() -> bool:
	if G.in_scuola(): return true
	var l := CL()
	if l.z > -5.0 or l.y > 40.0 or absf(l.x) > 9.0 or l.y > 5.0 or l.z < -48: G.gioco._posa(C(Vector3(0, 0.4, -4.0)), 0.0); await b.aspetta(0.4)
	for p in [Vector3(0, 0, -11.4), Vector3(6.6, 0, -12.0), Vector3(7.25, 0, -14.6), Vector3(7.2, 0, -23.5)]:
		if CL().z < p.z - 0.5 and p.z > -23.0: continue
		if G.in_scuola(): break
		if not await passo(C(p), 0.6): return false
	var t: float = b.t_sim + 6.0
	while not G.in_scuola() and b.t_sim < t: var v: Vector3 = C(Vector3(9.0, 0, -23.5)) - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_mov = Vector2(0, -1); await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; await calmo()
	if not G.in_scuola(): b.male("la porta della Sala Grande non fa entrare"); return false
	return true
func fuori(id: String) -> bool:
	if not G.in_scuola(): return true
	var u: Dictionary = G.scuola.USCITE[id]; var y := deg_to_rad(u.y); if not await vai(u.p - Vector3(sin(y), 0, cos(y)) * 1.9): return false
	var t: float = b.t_sim + 8.0; var q: Vector3 = G.scuola.to_global(u.p + Vector3(sin(y), 0, cos(y)) * 3.0)
	while G.in_scuola() and b.t_sim < t: var v: Vector3 = q - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_mov = Vector2(0, -1); await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; await calmo()
	if G.in_scuola(): b.male("dalla porta %s non si esce: %s v %s" % [id, L(), G.pg.velocity]); return false
	return true

func usa(id: String, r := 1.7) -> bool:
	## si avvicina a un oggetto o a una persona e preme E
	for giro in 4:
		if not G.gioco.ha_interagibile(id): await b.aspetta(1.0)
		if not G.gioco.ha_interagibile(id): b.male("manca l'interazione " + id); return false
		var x: Dictionary = G.gioco.inter.filter(func(q): return q.id == id)[0]; var p: Vector3 = G.gioco._pi(x)
		if G.in_scuola() and G.scuola.dentro not in ["cripta", "muto"]:
			var l: Vector3 = G.scuola.to_local(p); if absf(l.y - L().y) > 2.0 or Vector2(l.x - L().x, l.z - L().z).length() > 3.0: if not await vai(l, r): return false
		if not await passo(p, minf(r, x.r * 0.85), 14.0): return false
		b._guarda_a(p + Vector3(0, x.a, 0)); await b.aspetta(0.35); G.gioco._cerca()
		if not G.gioco.vicino.is_empty() and G.gioco.vicino.id == id: G.gioco.usa(); await b.aspetta(0.4); await calmo(); return true
		b.log_("  %s: vicino invece '%s'" % [id, G.gioco.vicino.get("id", "-")]); r *= 0.75
	b.male("non riesco a usare " + id); return false
func parla(id: String) -> bool: return await usa("npc_" + id, 1.7)

func tappa(t: String) -> bool:
	await calmo()
	if t in ["statue", "salto", "bracieri2", "porta", "aurelio"] and G.scuola.dentro not in ["cripta", "muto"]:
		await G.scuola.vai("cripta", "cripta_in"); await b.aspetta(0.5); var dz: float = {"salto": -74.0, "bracieri2": -111.0, "porta": -139.0}.get(t, 0.0)
		if dz != 0.0: G.pg.teletrasporta(G.scuola.mondo(Vector3(0, -59.9, dz)), 0.0); await b.aspetta(0.4)
	match t:
		"risveglio2": await b.finche(func(): return G.in_scuola() and not G.pg.fermo, 20.0); await b.aspetta(0.5); return await parla("tommaso")
		"colazione": return await fuori("sala") and await sala_a(Vector3(0.4, 0, -45.6)) and await usa("npc_eudora", 2.2)
		"pozioni": return await dentro() and await parla("ortica") and await pozione()
		"nico": return await dentro() and await parla("nico")
		"duelli": return await duelli()
		"biblioteca": return await dentro() and await parla("quinto") and await libri()
		"volo": return await fuori("cortile") and await volo()
		"creature": return await usa("npc_elio", 1.8) and await volpe()
		"stelle":
			if not (await dentro_cortile() and await fuori("torre")): return false
			await b.aspetta(0.5); return await usa("npc_monaco", 1.8) and await stelle() and await usa("npc_nico", 1.7)
		"mattino2": await b.finche(func(): return G.in_scuola() and not G.pg.fermo, 20.0); await b.aspetta(0.5); return await fuori("sala") and await sala_a(Vector3(1.6, 0, -13.6)) and await usa("npc_viola", 1.8)
		"tracce": return await dentro() and await parla("tommaso") and await usa("tr_cald", 1.9) and await usa("tr_letto", 1.9)
		"vetusta":
			if G.in_scuola(): if not await fuori("cortile"): return false
			b._te(G.storia.P("rovine"), 16.0); await b.aspetta(1.0); if not await b.parla("arch"): return false
			await b.aspetta(0.5); await combatti(func(): return G.gioco.ha_interagibile("colonna"), 200.0); return await b.prendi("colonna")
		"viola2": G.gioco._posa(C(Vector3(0, 0.4, 0)), 0.0); await b.aspetta(0.5); return await dentro() and await parla("viola")
		"registro": return await registro()
		"eudora2": return await dentro() and await parla("eudora")
		"scala142": return await scala142()
		"nomi": return await nomi()
		"statue": return await statue()
		"salto": return await salto()
		"bracieri2": return await bracieri()
		"porta": return await passo(G.scuola.punto("cripta", "vestibolo"), 1.0, 30.0) and await usa("ultima", 3.0)
		"aurelio": return await aurelio()
		"ritorno2": await b.aspetta(0.6); return await usa("npc_nico", 1.7)
		"festa": await b.finche(func(): return not G.in_scuola() and not G.pg.fermo and G.storia.npc.has("eudora"), 20.0); await b.aspetta(0.6); return await sala_a(Vector3(0.3, 0, -44.8)) and await usa("npc_eudora", 2.4)
	return false

func sala_a(l: Vector3) -> bool:
	## dentro la Sala Grande, per la corsia centrale
	var o := CL()
	if o.x > 6.0: if not (await passo(C(Vector3(7.25, 0, -14.4)), 0.6) and await passo(C(Vector3(6.4, 0, -12.2)), 0.6)): return false
	if absf(o.x) > 2.0 or o.z > -13.0: if not await passo(C(Vector3(0, 0, -13.0)), 0.7): return false
	return await passo(C(l), 0.7, 20.0)
func dentro_cortile() -> bool:
	if G.in_scuola(): return true
	for p in [Vector3(20, 0, 28.15), Vector3(30.0, 0, 28.15), Vector3(32.4, 0, 25.4)]: if not await passo(C(p), 0.8, 24.0): return false
	var t: float = b.t_sim + 8.0
	while not G.in_scuola() and b.t_sim < t: var v: Vector3 = C(Vector3(36.0, 0, 25.6)) - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_mov = Vector2(0, -1); await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; await calmo(); if not G.in_scuola(): b.male("la porta del cortile non fa entrare, sono a %s" % CL()); return false
	return true

func pozione() -> bool:
	await calmo(); var t: float = b.t_sim + 150.0; var Z = G.lezioni; var sba := false
	while Z.corso == "pozioni" and b.t_sim < t:
		var p: Array = Z.RICETTE[Z.ric].passi[Z.passo]
		match p[0]:
			"ing":
				if not sba and Z.passo == 1: sba = true; if not await usa("ing_cenere", 1.3) or not await usa("calderone", 2.0): return false
				if not await usa("ing_" + p[1], 1.3) or not await usa("calderone", 2.0): return false
			"fuoco": await b.lancia("ignis", Z.cald.global_position + Vector3(0, 0.6, 0)); await b.aspetta(1.2)
			"mescola":
				var q: Dictionary = G.ui.quadrante
				if not q.is_empty() and absf(wrapf(q.a - q.z, -PI, PI)) < 0.15: G.gioco._cerca(); G.gioco.usa()
				await b.passo_()
	await b.aspetta(2.0); await calmo(); if int(G.dati.get("infusi", 0)) != 3: b.male("niente infusi dopo la lezione"); return false
	G.pg.vita = 50.0; G.pg.bevi(); if G.pg.vita < 100.0 or int(G.dati.infusi) != 2: b.male("l'infuso non cura"); return false
	return true

func _pericolo(r: float):
	for c in G.magia.colpi: if not c.mio and is_instance_valid(c.nodo): var v: Vector3 = G.pg.global_position + Vector3(0, 1.1, 0) - c.nodo.global_position; if v.length() < r and v.normalized().dot((c.v as Vector3).normalized()) > 0.8: return c
	return null
func duelli() -> bool:
	if not await dentro(): return false
	if not await vai(Vector3(17.2, 0, 0)): return false
	for f in 9:
		if G.storia.attuale() != "duelli": return true
		await calmo(); var chi := "livio" if int(G.dati.get("duelli_f", 0)) >= 3 else "nives"
		if G.lezioni.corso == "": if not await usa("npc_" + chi, 1.7): return false
		await b.aspetta(0.6); var t: float = b.t_sim + 130.0; var base := G.dati.duplicate(true)
		while G.lezioni.corso in ["schivata", "parata"] and b.t_sim < t:
			G.pg.auto_mov = Vector2.ZERO
			if G.lezioni.corso == "schivata" and _pericolo(3.0): G.pg.auto_mov = Vector2(1 if randf() < 0.5 else -1, 0); await b.passo_(); G.pg.schiva()
			elif G.lezioni.corso != "schivata" and _pericolo(3.6) and G.magia.attesa <= 0.0: G.magia.scegli("scutum"); G.magia.premi()
			await b.passo_()
		if G.lezioni.corso == "duello": await duella()
		if G.lezioni.corso in ["schivata", "parata"]: b.male("addestramento %s senza fine" % G.lezioni.corso); return false
		await b.aspetta(1.8); await calmo()
	b.male("duelli: troppi giri"); return false
func duella() -> void:
	await b.finche(func(): return G.lezioni.in_duello or G.lezioni.corso == "", 12.0); var t: float = b.t_sim + 160.0; var lato := 1.0; var tl: float = b.t_sim
	while G.lezioni.in_duello and b.t_sim < t:
		var e = G.lezioni.rivale
		if not is_instance_valid(e): break
		if b.t_sim - tl > 1.2: tl = b.t_sim; lato = -lato
		G.pg.auto_mov = Vector2(lato, 0); b._guarda_a(e.pos_centro())
		if _pericolo(2.8): G.pg.schiva()
		if G.magia.attesa <= 0.0: G.magia.scegli("ignis" if G.pg.mana > 30.0 else "gelum"); G.magia.premi(); await b.passo_(); G.magia.rilascia()
		await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; if G.lezioni.in_duello: b.male("duello senza fine")
	else: b.log_("  duello finito, vita %d" % int(G.pg.vita))
	await b.aspetta(1.0)

func libri() -> bool:
	await calmo(); var t: float = b.t_sim + 150.0; await vai(Vector3(-30.6, 7, 2.7))
	while G.lezioni.corso == "libri" and b.t_sim < t:
		var m = G.lezioni.meta_libro()
		if m: var d: float = (m as Node3D).global_position.distance_to(G.pg.global_position); if d < 14.0 and G.magia.attesa <= 0.0: b._guarda_a(m.global_position); G.magia.scegli("vis"); G.magia.premi(); await b.passo_(); G.magia.rilascia()
		await b.passo_()
	await b.aspetta(1.5); await calmo(); return true

func volo() -> bool:
	for giro in 4:
		if G.storia.attuale() != "volo": return true
		if not await usa("npc_brezza", 1.8): return false
		await b.aspetta(0.5); var t: float = b.t_sim + 170.0
		while G.lezioni.corso == "volo" and not G.lezioni.gara.is_empty() and b.t_sim < t:
			var q: Vector3 = G.lezioni.gara.pt[G.lezioni.gara.k]; var v: Vector3 = (q - G.pg.cam.global_position).normalized(); G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = asin(clampf(v.y, -0.95, 0.95)); G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); await b.passo_()
		G.pg.auto_mov = Vector2.ZERO; await b.aspetta(2.0); await calmo(); b.log_("  gara: %s, castello %s" % [G.storia.attuale(), CL()])
	return G.storia.attuale() != "volo"

func volpe() -> bool:
	await calmo(); await b.aspetta(0.3); var v: Node3D = null; for n in G.storia.roba.get_children(): if n.has_method("_timida"): v = n
	if v == null: b.male("la volpe non c'e'"); return false
	var t: float = b.t_sim + 200.0
	while is_instance_valid(v) and v.stato != "seduta" and b.t_sim < t:
		var w: Vector3 = v.global_position - G.pg.global_position; w.y = 0; G.pg.yaw = atan2(-w.x, -w.z); G.pg.auto_corri = false
		G.pg.auto_mov = Vector2(0, -1) if v.stato == "schiena" or v.stato == "scappa" and w.length() > 16.0 else Vector2.ZERO; await b.passo_()
	G.pg.auto_mov = Vector2.ZERO; await b.aspetta(2.5); await calmo(); if not G.dati.has("volpe"): b.male("volpe non conquistata"); return false
	return true

func stelle() -> bool:
	await calmo(); var t: float = b.t_sim + 120.0
	while G.lezioni.corso == "stelle" and b.t_sim < t:
		var n = G.lezioni.meta_stella()
		if n and G.magia.attesa <= 0.0 and G.pg.mana > 8.0: b._guarda_a(n.global_position); await b.passo_(); b._guarda_a(n.global_position); await b.passo_(); G.magia.scegli("lux"); G.magia.premi()
		await b.passo_()
	await b.aspetta(2.0); await calmo(); return true

func combatti(fine: Callable, s: float) -> void:
	var t: float = b.t_sim + s; var u: float = b.t_sim
	while not fine.call() and b.t_sim < t:
		if G.pg.fermo: await calmo()
		var e = null; var m := 45.0
		for q in G.nemici.vivi: if is_instance_valid(q) and not q.morto and q.scena != "": var d: float = q.global_position.distance_to(G.pg.global_position); if d < m: m = d; e = q
		if e == null: G.pg.auto_mov = Vector2.ZERO; await b.passo_(); continue
		G.pg.auto_corri = true; G.pg.auto_mov = Vector2(1.0 if int(b.t_sim / 1.6) % 2 else -1.0, 0.7 if m < 5.0 else 0.0); if _pericolo(2.6): G.pg.schiva()
		await b._colpo(e)
	G.pg.auto_mov = Vector2.ZERO

func registro() -> bool:
	if not await dentro(): return false
	if not await parla("fiammetta"): return false
	await b.aspetta(0.3)
	# prima si fa beccare apposta, poi passa
	if not await vai(Vector3(-17.2, 7, 2.5)): return false
	var pt := int(G.dati.punti[int(G.dati.casa)]); var t: float = b.t_sim + 60.0; G.pg.teletrasporta(G.scuola.mondo(Vector3(-24.6, 7.05, 2.5)), 0.0)
	while int(G.dati.punti[int(G.dati.casa)]) == pt and b.t_sim < t: await b.passo_()
	if int(G.dati.punti[int(G.dati.casa)]) != pt - 5: b.male("le armature non vedono nessuno")
	await b.aspetta(0.6); await calmo(); if L().distance_to(Vector3(-15.8, 7, 0)) > 3.0: b.male("beccato, ma non riportato alla porta: %s" % L())
	G.pg.teletrasporta(G.scuola.mondo(Vector3(-44.9, 7.05, -6.9)), 0.0); await b.aspetta(0.2); if not await usa("leva", 1.8): return false
	await b.aspetta(2.6)
	# se una guardia lo vede proprio li' torna alla porta: si riprova, come farebbe chiunque
	for giro in 5:
		G.pg.teletrasporta(G.scuola.mondo(Vector3(-44.8, 7.05, 0)), 0.0); await b.aspetta(0.1); var fino: float = b.t_sim + 6.0
		while b.t_sim < fino and L().x < -40.0 and L().distance_to(Vector3(-48.6, 7, 0)) > 0.6:
			if G.pg.fermo: await calmo(); continue
			var v: Vector3 = G.scuola.mondo(Vector3(-48.6, 7, 0)) - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); await b.passo_()
		G.pg.auto_mov = Vector2.ZERO; await calmo()
		if L().distance_to(Vector3(-48.6, 7, 0)) < 1.2: break
		b.log_("  visto dalle guardie vicino al Registro, giro %d" % giro); await b.aspetta(1.5)
	return await usa("registro", 1.6)

func scala142() -> bool:
	if not await dentro(): return false
	if not await vai(Vector3(-11.2, 14, 7.9), 0.4): return false
	# prima di faccia (deve rifiutare), poi di spalle
	for giro in 2:
		var t: float = b.t_sim + 26.0
		while L().z > -6.2 and b.t_sim < t:
			var q: Vector3 = G.scuola.mondo(Vector3(-11.42 if L().z < 6.0 else -11.2, 0, L().z - 2.0)); var v: Vector3 = q - G.pg.global_position; v.y = 0; var y := atan2(-v.x, -v.z); G.pg.yaw = y if giro == 0 else y + PI; G.pg.auto_corri = false; G.pg.auto_mov = Vector2(0, -1 if giro == 0 else 1); await b.passo_()
		G.pg.auto_mov = Vector2.ZERO
		if L().z > -5.6: b.male("la scala 142 non si sale: %s" % L()); return false
		if giro == 0:
			await b.aspetta(1.0); if G.storia.attuale() != "scala142" or G.dati.get("muro142", false): b.male("la scala 142 si apre anche di faccia"); return false
			if not await passo(G.scuola.mondo(Vector3(-11.35, 14, 7.8)), 0.5, 26.0): return false
	await b.aspetta(3.0); await calmo(); return true

func nomi() -> bool:
	if G.scuola.dentro != "cripta":
		if not await dentro(): return false
		if L().y < 19.0: if not await vai(Vector3(-11.2, 19.9, -6.8), 0.5): return false
		await b.aspetta(4.2); var t: float = b.t_sim + 8.0
		while G.scuola.dentro == "scale" and b.t_sim < t: var v: Vector3 = G.scuola.mondo(Vector3(-16, 0, -6.8)) - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_mov = Vector2(0, -1); await b.passo_()
		G.pg.auto_mov = Vector2.ZERO; await b.aspetta(0.8); await calmo()
		if G.scuola.dentro != "cripta": b.male("il muro non fa passare: %s" % L()); return false
	if not G.magia.luce_on: G.magia.scegli("lux"); G.pg.pitch = 0.6; G.magia.premi(); await b.aspetta(0.7)
	if not G.magia.luce_on: b.male("Lux non si accende")
	for k in 3:
		if G.storia.attuale() != "nomi": return true
		var p := Vector3(-1.0 if k % 2 == 0 else 1.0, -60, -29.5 - k * 9.0); if not await passo(G.scuola.mondo(p), 0.6, 24.0): return false
		await b.aspetta(0.6); if not await usa("nome%d" % k, 1.9): return false
		await b.aspetta(0.6); await combatti(func(): return G.nemici.di_scena("tappa") == 0, 90.0)
	return true
func statue() -> bool:
	if not await passo(G.scuola.mondo(Vector3(0, -60, -56)), 0.8, 30.0) or not await passo(G.scuola.mondo(Vector3(0, -60, -62)), 0.8, 20.0): return false
	await b.aspetta(0.5); await calmo()
	for k in 2:
		var bl = null; for q in G.pg.get_tree().get_nodes_in_group("mobili"): if G.scuola.to_local(q.global_position).y < -50.0 and q.global_position.distance_to(G.pg.global_position) < 60.0: bl = q; break
		if bl == null: b.male("mancano i blocchi"); return false
		var pi: Vector3 = G.scuola.punto("cripta", "piastra%d" % k); if G.storia._punti.size() == 1 and G.storia._punti[0] is Vector3: pi = G.storia._punti[0]
		var pl: Vector3 = G.scuola.to_local(pi); if not await passo(G.scuola.mondo(Vector3(pl.x * 0.55, -60, -66.0)), 2.6): return false
		for z in 6:
			if not is_instance_valid(bl) or bl.freeze: break
			b._guarda_a(bl.global_position); await b.passo_(); await b.passo_(); G.magia.scegli("vis"); G.magia.auto_tieni = true; while G.magia.attesa > 0.0: await b.passo_()
			G.magia.premi(); await b.passo_(); G.magia.auto_tieni = true; var t: float = b.t_sim + 6.0
			while G.magia.preso and is_instance_valid(bl) and not bl.freeze and b.t_sim < t: G.magia.dist_preso = clampf(G.pg.cam.global_position.distance_to(pi + Vector3(0, 0.9, 0)), 3.0, 11.0); b._guarda_a(pi + Vector3(0, 0.9, 0)); G.pg.mana = maxf(G.pg.mana, 30.0); await b.passo_()
			G.magia.rilascia(); await b.aspetta(0.8)
		if is_instance_valid(bl) and not bl.freeze: b.male("blocco %d non posato" % k); return false
		await b.aspetta(0.6); await combatti(func(): return G.nemici.di_scena("guardie") == 0, 90.0)
	return true
func salto() -> bool:
	if not await passo(G.scuola.mondo(Vector3(0, -60, -76)), 0.8, 30.0): return false
	await b.aspetta(2.8); if not await passo(G.scuola.mondo(Vector3(0, -60, -83)), 0.8, 20.0): return false
	await b.aspetta(0.6); await calmo(); if not G.magia.luce_on: G.magia.scegli("lux"); G.pg.pitch = 0.5; G.magia.premi(); await b.aspetta(0.5)
	# un salto nel vuoto: deve riportarci sul bordo
	G.pg.teletrasporta(G.scuola.mondo(Vector3(5, -60, -95)), 0.0); await b.aspetta(3.5); await calmo(); if L().z < -88.0 or L().y < -61.0: b.male("caduta non recuperata: %s" % L())
	if not await passo(G.scuola.mondo(Vector3(0, -60, -85)), 0.5): return false
	for q in G.storia.TESS: if not await passo(G.scuola.mondo(Vector3(q.x, -60, q.y)), 0.55, 8.0): return false
	return await passo(G.scuola.mondo(Vector3(0, -60, -110)), 0.8)
func bracieri() -> bool:
	if not await passo(G.scuola.mondo(Vector3(0, -60, -114)), 0.8, 20.0): return false
	await b.aspetta(3.0); if not await passo(G.scuola.mondo(Vector3(0, -60, -125)), 0.8, 24.0): return false
	for giro in [[2], [0, 1, 2, 3]]:
		for k in giro:
			var n: Node3D = G.scuola.get_node("bracq%d" % G.storia.ORD_BR[k]); var l: Vector3 = G.scuola.to_local(n.global_position); var w := Vector3(l.x, 0, l.z + 126.0); if not await passo(G.scuola.mondo(Vector3(0, -60, -126) + w * 0.25), 0.6): return false
			for z in 5:
				await b.lancia("ignis", n.global_position + Vector3(0, 0.9, 0)); await b.aspetta(0.7)
				if G.storia.attuale() != "bracieri2" or n.has_node("fuoco"): break
				b.log_("  braciere %d mancato da %s, bersagli %s" % [k, L().snapped(Vector3.ONE * 0.1), G.magia.bersagli.map(func(q): return q.id)])
			await b.aspetta(0.6)
		await b.aspetta(1.2); await combatti(func(): return G.nemici.di_scena("tappa") == 0, 60.0)
	if G.storia.attuale() == "bracieri2" and G.storia.cont < 4: b.male("bracieri: ordine giusto non riconosciuto (%d)" % G.storia.cont); return false
	return true

func aurelio() -> bool:
	await b.finche(func(): return G.scuola.dentro == "muto" and G.storia.boss != null and not G.pg.fermo, 20.0); var t: float = b.t_sim + 420.0; var ko := int(G.dati.get("aur_ko", 0))
	while G.storia.attuale() == "aurelio" and b.t_sim < t:
		if G.pg.fermo: await calmo(); continue
		if int(G.dati.get("aur_ko", 0)) != ko: ko = int(G.dati.aur_ko); b.giu += 1; b.log_("  svenuto contro Aurelio")
		var e = G.storia.boss
		if not is_instance_valid(e): await b.passo_(); continue
		if G.gioco.ha_interagibile("chiama"):
			G.pg.auto_mov = Vector2.ZERO
			if not await usa("chiama", 3.0): return false
			await b.aspetta(1.0); continue
		if not e.cadute.is_empty(): var q: Vector3 = e.cadute[0].n.global_position; var v: Vector3 = q - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1)
		else:
			b._guarda_a(e.pos_centro()); G.pg.auto_corri = true; G.pg.auto_mov = Vector2(1.0 if int(b.t_sim / 2.2) % 2 else -1.0, 0.0)
			if G.magia.attesa <= 0.0 and G.pg.mana > 16.0:
				var s := "ignis" if not G.magia.muti.has("ignis") else "gelum"
				if G.pg.mana > 60.0 and not G.magia.muti.has("fulgur"): s = "fulgur"
				G.magia.scegli(s); G.magia.premi(); await b.passo_(); G.magia.rilascia()
		if _pericolo(2.8): G.pg.schiva()
		for o in e._onde: var di := Vector2(G.pg.global_position.x - o.n.global_position.x, G.pg.global_position.z - o.n.global_position.z).length(); if di - o.r < 2.4 and di - o.r > 0.0: G.pg.auto_salta = true
		if G.pg.vita < 45.0: G.pg.bevi()
		await b.passo_()
	return G.storia.attuale() != "aurelio"

# ---------- tutto quello che si puo' fare a storia finita
func extra() -> void:
	var a: Vector3 = C(Vector3(0, 0.4, -4)); G.gioco._posa(a, 0.0); await b.aspetta(0.5); if not await dentro(): return
	for k in 12:
		var f: Array = G.storia.POSTI_FIG[k]; if not await vicino_a("fig%d" % k): b.male("figurina %d (%s %s) irraggiungibile" % [k, f[0], f[1]])
	await calmo(); if (G.dati.get("figurine", []) as Array).size() != 12: b.male("figurine: %s" % [G.dati.get("figurine", [])])
	else: b.log_("ok figurine")
	await parla("silvano"); await b.aspetta(0.6)
	for k in 5: if not await vicino_a("rana%d" % k): b.male("rana %d irraggiungibile, a %s" % [k, G.storia.POSTI_RANE[k]])
	await parla("silvano"); await b.aspetta(0.5); await calmo(); if int(G.dati.get("rane", 0)) != 6: b.male("rane: %s" % G.dati.get("rane", 0))
	else: b.log_("ok rane")
	await parla("silvano"); await b.aspetta(1.5); await calmo(); if not G.dati.get("voti", {}).has("Storia della Magia"): b.male("interrogazione senza voto")
	else: b.log_("ok interrogazione, voto %s" % G.dati.voti["Storia della Magia"])
	await parla("kofi"); await b.finche(func(): return int(G.dati.get("lettere_k", 0)) >= 8, 30.0); await calmo(); if int(G.dati.get("lettere_k", 0)) != 8: b.male("lettere di Kofi: %s" % G.dati.get("lettere_k", 0))
	else: b.log_("ok lettere di Kofi")
	for t in 14:
		if int(G.dati.get("circolo", 0)) >= 6: break
		if not await vai(Vector3(17.2, 0, 0)): break
		var pr := int(G.dati.get("circolo", 0)); if not await parla("nives"): break
		await b.finche(func(): return G.lezioni.corso == "duello", 8.0); await calmo(); await duella(); await b.aspetta(2.0); await calmo(); b.log_("  circolo %d -> %d, vita %d" % [pr, int(G.dati.get("circolo", 0)), int(G.pg.vita)]); G.pg.vita = G.pg.vita_max
	if int(G.dati.get("circolo", 0)) < 6: b.male("circolo dei duelli fermo a %d" % int(G.dati.get("circolo", 0)))
	# di nuovo pozioni, volo e stelle
	if await vai(Vector3(-24, -4, 0)): await usa("calderone", 2.0); await b.aspetta(0.6); await calmo(); if G.lezioni.corso == "pozioni": await pozione_libera()
	await fuori("cortile"); await usa("npc_brezza", 1.8); await b.aspetta(0.6); if G.lezioni.corso != "volo": b.male("la gara di volo non si rifa'")
	else:
		var t: float = b.t_sim + 170.0
		while G.lezioni.corso == "volo" and not G.lezioni.gara.is_empty() and b.t_sim < t: var q: Vector3 = G.lezioni.gara.pt[G.lezioni.gara.k]; var v: Vector3 = (q - G.pg.cam.global_position).normalized(); G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = asin(clampf(v.y, -0.95, 0.95)); G.pg.auto_corri = true; G.pg.auto_mov = Vector2(0, -1); await b.passo_()
		G.pg.auto_mov = Vector2.ZERO; await b.aspetta(2.0); await calmo(); b.log_("ok gara rifatta, voti %s" % G.dati.get("voti", {}))
	if not (await dentro_cortile() and await fuori("torre")): b.male("alla torre non si arriva"); return
	await usa("npc_monaco", 1.8); await b.aspetta(1.0); await stelle()
	if G.lezioni.corso != "": b.male("stelle senza fine")
	b.log_("ok stelle rifatte, voti %s" % G.dati.get("voti", {}))
	# il turno dei nomi
	await G.scuola.vai("cripta", "cripta_in"); await b.aspetta(0.4); G.pg.teletrasporta(G.scuola.mondo(Vector3(0, -59.9, -148)), 0.0); await b.aspetta(0.4); await usa("scendi_muto", 3.0); await b.finche(func(): return G.scuola.dentro == "muto" and not G.pg.fermo, 8.0); var tu := int(G.dati.get("turni", 0))
	for z in 3: await usa("turno", 1.8); await b.aspetta(0.5)
	if int(G.dati.get("turni", 0)) != tu + 3: b.male("turno dei nomi: %s" % G.dati.get("turni", 0))
	await usa("risali", 2.5); await b.aspetta(1.5); if G.scuola.dentro != "cripta": b.male("dal mare muto non si risale")
	else: b.log_("ok turno dei nomi")

func pozione_libera() -> void:
	var t: float = b.t_sim + 120.0; var Z = G.lezioni
	while Z.corso == "pozioni" and b.t_sim < t:
		var p: Array = Z.RICETTE[Z.ric].passi[Z.passo]
		match p[0]:
			"ing": if not await usa("ing_" + p[1], 1.3) or not await usa("calderone", 2.0): return
			"fuoco": await b.lancia("ignis", Z.cald.global_position + Vector3(0, 0.6, 0)); await b.aspetta(1.2)
			"mescola":
				var q: Dictionary = G.ui.quadrante
				if not q.is_empty() and absf(wrapf(q.a - q.z, -PI, PI)) < 0.15: G.gioco._cerca(); G.gioco.usa()
				await b.passo_()
	await b.aspetta(1.5); await calmo(); b.log_("ok pozione rifatta, infusi %s" % G.dati.get("infusi", 0)) if Z.corso == "" else b.male("pozione rifatta senza fine")

func vicino_a(id: String) -> bool:
	## arriva a piedi fino a un oggetto e lo prende, provando da piu' lati
	if not G.gioco.ha_interagibile(id): return false
	var x: Dictionary = G.gioco.inter.filter(func(q): return q.id == id)[0]; var p: Vector3 = G.gioco._pi(x); var l: Vector3 = G.scuola.to_local(p); var err: int = b.problemi
	if not await vai(l, 1.6): b.problemi = err
	for g in 6:
		b._guarda_a(p); await b.aspetta(0.3); G.gioco._cerca()
		if G.gioco.vicino.get("id", "") == id: G.gioco.usa(); await b.aspetta(0.3); await calmo(); return true
		var an := g * TAU / 6.0; var q: Vector3 = p + Vector3(cos(an), 0, sin(an)) * 1.4; await passo(q, 0.5, 2.5); b.problemi = err
	b.log_("  %s: arrivato a %s, l'oggetto e' a %s, vicino '%s'" % [id, L().snapped(Vector3.ONE * 0.01), l.snapped(Vector3.ONE * 0.01), G.gioco.vicino.get("id", "-")]); return false
