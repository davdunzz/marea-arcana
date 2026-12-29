extends Node
## Ogni lavoro, in ogni paese, con semi diversi: si comincia, si fa per davvero, si controlla che paghi. E poi l'allarme di notte.
const G = preload("res://game/g.gd")
var guai := 0
var g: Node
var L: Node
func no(t: String) -> void: guai += 1; print("GUAIO ", t)
func passa(n: int) -> void: for i in n: await get_tree().physics_frame
func a(p: Vector3, d := 1.3, verso := Vector3.ZERO) -> void:
	var v := verso if verso != Vector3.ZERO else Vector3(0.7, 0, 0.7); var q := p + v * d; q.y = maxf(G.alt(q.x, q.z), -0.5) + 0.15; G.pg.teletrasporta(q); var w: Vector3 = p - (q + Vector3(0, 1.62, 0)); G.pg.yaw = atan2(-w.x, -w.z); G.pg.pitch = clampf(atan2(w.y, Vector2(w.x, w.z).length()), -1.2, 1.2)
func usa(id: String) -> bool:
	for k in 40: await passa(1); G.gioco._cerca(); if G.gioco.vicino.get("id", "") == id: G.gioco.usa(); return true
	return false
func _ready() -> void:
	get_viewport().disable_3d = true; G.prova = true; seed(11); g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = 1
	G.dati = {"tappa": "eudora", "mappa": "brumaria", "pos": [0, 6, 1100], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 1, "monete": 0, "infusi": 1, "scopa": true, "vita_max": 150.0, "incantesimi": ["lux", "vis", "ignis", "ventus", "gelum", "scutum", "fulgur", "volatus"], "visti": ["Portolume"], "inc": {}}
	await g._carica_mappa("brumaria"); g.applica_opzioni("*"); g.in_gioco = true; G.incarichi.allestisci(); G.pg.fermo = false; G.cielo.ora = 11.0; G.cielo.scorre = false; await passa(30); L = G.lavori
	print("bacheche: ", L.bacheche.keys()); if L.bacheche.size() < 4: no("manca qualche bacheca")
	for k in L.bacheche:      # si leggono?
		var n: Node3D = L.bacheche[k]; a(n.global_position + Vector3(0, 1.3, 0), 1.7, n.global_basis.z); await passa(6); var id: String = "bacheca" if k == "portolume" else "bacheca_" + k
		if not await usa(id): no("la bacheca di %s non si legge (%s)" % [k, G.gioco.vicino.get("id", "-")]); continue
		await passa(4); if G.ui.dial.is_empty(): no("bacheca muta: " + k)
		G.ui.dial = {}; G.pg.fermo = false; if L.offerte(k).size() != 3: no("avvisi a %s: %d" % [k, L.offerte(k).size()])
	var visti := {}; for gi in 40: G.dati.giorni = gi; for k in L.bacheche: for q in L.offerte(k): visti[q.tipo] = visti.get(q.tipo, 0) + 1
	G.dati.giorni = 0; print("avvisi in quaranta giorni: ", visti)
	for k in L.bacheche:
		for tipo in ["pacco", "lumi", "bestia", "orto", "erbe", "botti", "tetti", "nascondino"]:
			for s in 2:
				var mon := int(G.dati.monete); var fa: int = L.fama(k); a(L._centro(k), 2.0); await passa(10); G.pg.vita = G.pg.vita_max; G.pg.fermo = false
				L.comincia({"k": k, "tipo": tipo, "seme": 137 * (s + 1) + hash(k + tipo) % 1000, "i": s}); if L.cor.is_empty(): no("%s a %s non comincia" % [tipo, k]); continue
				await passa(3); var t0: float = L.cor.t; var nota := ""
				match tipo:
					"pacco":
						var e: Dictionary = L.cor.porta; nota = "%d m in %d s" % [e.p.distance_to(L.bacheche[k].global_position), t0]; a(e.p, 1.2, e.verso); if not await usa("lavoro"): no("pacco: porta irraggiungibile %s (%s)" % [e.p, G.gioco.vicino.get("id", "-")])
						await passa(90)
					"lumi":
						nota = "%d s" % L.cor.tempo; for e in L.cor.lumi.duplicate(): a(e.p, 1.2); await passa(4); G.vivo.colpito("ignis", e.p + Vector3(0, 1.7, 0)); await passa(20)
						await passa(30)
					"botti":
						nota = "%d s" % L.cor.tempo; for e in L.cor.botti.duplicate(): a(e.p, 2.0); await passa(3); G.vivo.colpito("ignis", G.vivo._dove(e)); await passa(18)
						await passa(30)
					"erbe":
						G.erbario.dati().erbe = {}; await passa(70); if L.meta() == Vector3.INF or L.meta().distance_to(L._davanti_bacheca()) < 1.0: no("erbe: la bussola tace")
						G.dati.erbe = {L.cor.che: 4}; await passa(70); if L.meta().distance_to(L._davanti_bacheca()) > 1.0: no("erbe: la bussola non riporta alla bacheca")
					"orto":
						G.dati.dispensa = {}; await passa(70); if L.meta() == Vector3.INF or L.meta().distance_to(L._davanti_bacheca()) < 1.0: no("orto: la bussola tace")
						G.dati.dispensa = {L.cor.che: 7}; await passa(70); if L.meta().distance_to(L._davanti_bacheca()) > 1.0: no("orto: la bussola non riporta alla bacheca")
					"tetti":
						nota = "%.0f s" % L.cor.tempo; G.pg.teletrasporta(L.cor.anelli[0] + Vector3(0, 3, 20)); G.pg.sali_scopa(); await passa(5)
						for i in 10: if not L.cor.is_empty(): G.pg.global_position = L.cor.anelli[L.cor.k]; await passa(12)
						if G.pg.modo == "scopa": G.pg.scendi_scopa()
						await passa(20)
					"nascondino":
						nota = "%d s" % t0
						for b in L.cor.bimbi.duplicate():
							var ok := false
							for i in 12: a(b.n.global_position + Vector3(0, 0.6, 0), 1.5, Vector3(sin(i * TAU / 12), 0, cos(i * TAU / 12))); await passa(8); G.gioco._cerca(); if String(G.gioco.vicino.get("id", "")).begins_with("lavoro"): G.gioco.usa(); ok = true; break
							if not ok: no("bambino irraggiungibile a %s %s" % [k, b.n.global_position])
							await passa(20)
						await passa(130)
					"bestia":
						var b: Dictionary = L.cor.bestia; nota = "%s a %d m" % [b.t, b.n.global_position.distance_to(L.bacheche[k].global_position)]; var pr := false
						for i in 6: a(b.n.global_position + Vector3(0, 0.9, 0), 1.9, Vector3(sin(i), 0, cos(i))); await passa(14); G.gioco._cerca(); if G.vivo.qui.get("id", "") == "bestia": G.gioco.usa(); pr = true; break
						if not pr: no("bestia non accarezzabile: %s a %s" % [b.t, k])
						await passa(500); var via: Vector3 = L._davanti_bacheca(); var o: Vector3 = G.pg.global_position; var n := int(o.distance_to(via) / 4.0)
						for i in n + 40: var q := o.lerp(via, clampf(float(i) / n, 0, 1)); q.y = G.alt(q.x, q.z) + 0.1; G.pg.global_position = q; G.pg.velocity = Vector3.ZERO; await passa(60); if L.cor.is_empty(): break
				if tipo in ["orto", "erbe"]: L.leggi(k); await passa(5)
				if not L.cor.is_empty(): no("%s a %s non finisce (%s) fase %s" % [tipo, k, nota, L.cor.get("fase", L.cor.get("n", "-"))]); L._molla()
				elif L.fama(k) != fa + 1 or int(G.dati.monete) <= mon: no("%s a %s non paga" % [tipo, k])
				else: print("  ok %-10s %-12s %s  +%d monete" % [tipo, k, nota, int(G.dati.monete) - mon])
				await passa(10); if L.roba != null: no("resta roba in giro dopo " + tipo)
				for e in G.vivo.rotti.duplicate(): G.vivo.rotti.erase(e); e.erase("rotto"); G.vivo._nascondi(e, false)
	# un lavoro che scade
	L.comincia({"k": "portolume", "tipo": "nascondino", "seme": 5, "i": 0}); if not L.cor.is_empty(): L.cor.t = 0.05; await passa(20); if not L.cor.is_empty() or L.roba != null: no("lavoro scaduto ma ancora li'")
	# l'allarme di notte
	a(L._centro("portolume"), 2.0); G.cielo.ora = 23.0; await passa(20); var f0: int = L.fama("portolume"); L.allarme("portolume"); var on := 0
	for i in 900:
		await passa(4); G.pg.vita = G.pg.vita_max; if L._assalto.is_empty(): break
		for e in L._assalto.vivi: if is_instance_valid(e) and not e.morto: on += 1; e.danno(9999.0, "ignis", G.pg.global_position)
	if not L._assalto.is_empty() or L.fama("portolume") != f0 + 3: no("l'allarme non finisce")
	print("allarme: battuti ", on, ", passanti in giro ", G.folla.gente.filter(func(x): return x.k >= 0).size())
	# le mappe del tesoro: tre X, si arriva, si scava, si incassa
	G.dati.mappe = []; G.dati.visti = G.dati.get("visti", [])
	for t in 3: a(L._centro(["ultimalba", "portolume", "cenerbosco"][t]), 2.0); await passa(12); L.nuova_mappa()
	if L.mappe().size() != 3: no("mappe del tesoro: %d invece di 3" % L.mappe().size())
	for t in 3:
		if L.mappe().is_empty(): break
		var m: Dictionary = L.mappe()[0]; if t == 1: m.k = 1      # col secondo arrivano anche gli altri cercatori
		var c := "%s %s" % [m.p[0], m.p[1]]; var p := Vector3(m.p[0], G.alt(m.p[0], m.p[1]), m.p[1]); var mo := int(G.dati.monete); var scavi := 0
		if p.y < 2.0 or L.paese_di(p, 20.0) != "": no("X in un brutto posto %s" % p)
		a(p + Vector3(0, 0.6, 0), 1.6); await passa(70); if not L._buche.has(c): no("la X non si vede da vicino"); continue
		for i in 9:
			if L.mappe().size() < 3 - t: break
			for u in 6: a(p + Vector3(0, 0.6, 0), 1.6, Vector3(sin(u), 0, cos(u))); await passa(10); G.gioco._cerca(); if String(G.gioco.vicino.get("id", "")).begins_with("scavo_"): break
			G.gioco.usa(); scavi += 1; await passa(16); G.pg.vita = G.pg.vita_max
		if L.mappe().size() != 2 - t: no("il tesoro non viene fuori (%d colpi)" % scavi)
		elif int(G.dati.monete) < mo + 20: no("il tesoro non paga")
		else: print("  ok tesoro in %d colpi a %.0f m, +%d monete" % [scavi, p.distance_to(L._centro("portolume")), int(G.dati.monete) - mo])
		await passa(60); if L._buche.has(c): no("la buca resta aperta")
	# il cannocchiale: avvicina, dice che cosa si guarda, segna sulla carta; e le due bancarelle che lo vendono
	var Carta = load("res://game/carta.gd"); G.dati.erase("cannocchiale"); Input.action_press("cannocchiale"); await passa(40); if G.occhio.attivo(): no("il cannocchiale si apre senza averlo")
	Input.action_release("cannocchiale"); G.dati.cannocchiale = true; var quante := 0; var nomi := {}
	for k in ["ventolana", "ultimalba", "portolume"]:
		var c: Vector3 = L._centro(k); G.pg.teletrasporta(c + Vector3(0, 0.4, 0), 0.0); await passa(20); Input.action_press("cannocchiale"); await passa(50)
		if G.occhio.aperto < 1.0 or G.pg.cam.fov > 24.0: no("il cannocchiale non avvicina (%.2f, %.0f gradi)" % [G.occhio.aperto, G.pg.cam.fov])
		for i in 12:
			G.pg.yaw = i * TAU / 12.0; G.pg.pitch = [-0.02, 0.03, -0.25][i % 3]; await passa(12); if G.occhio.punto == Vector3.INF: continue
			quante += 1; nomi[G.occhio._lab.text] = true; var n0: int = Carta.segni().size(); G.occhio.segna(); if Carta.segni().size() != n0 + 1 or G.gioco.segnalino.distance_to(G.occhio.punto) > 0.1: no("il cannocchiale non segna")
		G.occhio.rotella(1); G.occhio.rotella(1); await passa(4); if G.pg.cam.fov > 17.5: no("la rotella non avvicina: %.1f" % G.pg.cam.fov)
		G.occhio.rotella(-1); G.occhio.rotella(-1); Input.action_release("cannocchiale"); await passa(60); if G.occhio.attivo() or G.pg.cam.fov < 60.0: no("il cannocchiale non si chiude"); Carta.segni().clear()
	if quante < 12: no("col cannocchiale si vede poco: %d" % quante)
	print("  ok cannocchiale: %d punti, %s" % [quante, nomi.keys().slice(0, 7)])
	G.dati.erase("cannocchiale"); G.dati.monete = 200; G.dati.mappe = []
	for b in ["merc", "mappe", "erbe"]:
		for j in 6:
			G.gioco.negozio(b); await passa(3); var bb: Array = G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return not x.disabled and x.text != "A presto" and x.text != G.t("A presto")); if j >= bb.size(): G.ui.chiudi(); await passa(2); continue
			var m0 := int(G.dati.monete); bb[j].pressed.emit(); await passa(6); if int(G.dati.monete) >= m0: no("%s vende gratis: %s" % [b, bb[j].text if is_instance_valid(bb[j]) else j])
			if G.ui.schermo != null: G.ui.chiudi(); await passa(2)
	if not G.dati.get("cannocchiale", false): no("nessuno vende il cannocchiale")
	if L.mappe().is_empty() or Carta.segni().is_empty(): no("mappe o soffiate che non arrivano: %d %d" % [L.mappe().size(), Carta.segni().size()])
	print("  ok bancarelle: restano %d monete, mappe %d, croci %d" % [int(G.dati.monete), L.mappe().size(), Carta.segni().size()])
	print("LAVORI problemi: ", guai); get_tree().quit(mini(guai, 1))
