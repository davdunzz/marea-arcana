extends Node
## Due giochi veri che si parlano sulla stessa macchina.   -- fa=ospita|entra codice=/percorso/del/codice.txt      (li lancia tools/insieme.py)
const G = preload("res://game/g.gd")
var guai := 0
var chi := ""
var file := ""
var letti := 0
var breve := false
var solo := ""
var io := 0; var quanti := 0         # la prova in gruppo: chi sono e in quanti siamo
var rete := false                   # due case diverse, ognuna col suo router: tools/due_case.py
func no(t: String) -> void: guai += 1; print("INSIEME ", chi, " PROBLEMA ", t)
func ok(t: String) -> void: print("INSIEME ", chi, " ok ", t)
func s(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
func fino(f: Callable, t := 12.0) -> bool:
	var d := Time.get_ticks_msec() + int(t * 1000)
	while Time.get_ticks_msec() < d:
		if f.call(): return true
		await get_tree().process_frame
	return f.call()
func segnale(t: String) -> void: G.insieme.di("#" + t)
func attendi(t: String, quanto := 40.0) -> String:
	## la parola d'intesa dell'altro; il resto della riga sono numeri
	var trovata := [""]
	var cerca := func() -> bool:
		for i in range(letti, G.insieme.sentite.size()):
			if String(G.insieme.sentite[i][1]).begins_with("#" + t): trovata[0] = G.insieme.sentite[i][1]; letti = i + 1; return true
		return false
	if not await fino(cerca, quanto): no("non arriva «%s»" % t)
	return trovata[0]
func lui() -> Dictionary: return G.insieme.amici.values()[0] if not G.insieme.amici.is_empty() else {}
func lui_id() -> int: return G.insieme.amici.keys()[0] if not G.insieme.amici.is_empty() else 0
func a(p: Vector3, yaw := 0.0) -> void: G.pg.teletrasporta(Vector3(p.x, maxf(G.alt(p.x, p.z), 0.0) + 0.3, p.z), yaw); G.mondo.collisioni(G.pg.global_position, true)

func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		var q := x.split("=")
		if q[0] == "fa": chi = q[1]
		elif q[0] == "codice": file = q[1]
		elif q[0] == "solo": solo = q[1]
		elif q[0] == "gruppo": io = int(q[1]); quanti = int(q[2])
		elif q[0] == "rete": rete = true; breve = q[1] == "breve"
	Engine.max_fps = 60; get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = 0; G.opz.difficolta = 1
	G.dati = {"tappa": "eudora", "mappa": "brumaria", "pos": [-250, 6, 1110], "bacchetta": 2 if chi == "entra" else 1, "nome": "Bea [b]" if chi == "entra" else "Aldo", "casa": 1, "monete": 20, "ora": 10.0, "cavallo": true, "sveglio2": true, "visti": ["Portolume"], "inc": {}, "incantesimi": G.magia.ORDINE.duplicate(), "mago": {"veste": 4 if chi == "entra" else 1}}
	await g._carica_mappa("brumaria"); await g._entra(); G.nemici.liberi = false; G.ui.velo.color.a = 0.0; G.pg.vita_max = 100.0; G.pg.vita = 100.0; var prato: Vector3 = G.luoghi.P.portolume + Vector3(420, 0, -330); await s(0.3)
	if rete: G.insieme.rete_vera = true; await due_case(prato); print("INSIEME ", chi, " problemi: ", guai); get_tree().quit(mini(guai, 1)); return
	if quanti > 0: G.dati.nome = "Mago %d" % io; await gruppo(prato); print("INSIEME ", chi, " problemi: ", guai); get_tree().quit(mini(guai, 1)); return
	if chi == "ospita": await ospita(prato)
	else: await entra(prato)
	print("INSIEME ", chi, " problemi: ", guai); get_tree().quit(mini(guai, 1))

func due_case(P: Vector3) -> void:
	## chi ospita e chi entra stanno dietro due router: da soli non si trovano, col codice di ritorno si'
	var I = G.insieme; a(P + (Vector3.ZERO if chi == "ospita" else Vector3(8, 0, 8))); var t0 := Time.get_ticks_msec()
	if chi == "ospita":
		I.ospita(); await fino(func(): return I.stato == "ospito", 25.0); if I.stato != "ospito": no("non ospito: " + I.avviso); return
		ok("ospito dopo %.1f s, da fuori %s:%d, difficile %s" % [(Time.get_ticks_msec() - t0) / 1000.0, I._dove.ip, I._dove.porta, I.difficile]); scrivi_codice(I.codice)
		if await fino(func(): return FileAccess.file_exists(file + ".ritorno") or not I.amici.is_empty(), 60.0) and I.amici.is_empty(): I.aiuta(FileAccess.get_file_as_string(file + ".ritorno")); ok("aiuto: " + I.avviso)
		if not await fino(func(): return not I.amici.is_empty(), 60.0): no("non entra nessuno"); return
		await attendi("pronta"); ok("collegati: " + I.rapporto()); if breve: await s(2.0); I.esci(); return
		var tg := Time.get_ticks_msec()
		while Time.get_ticks_msec() - tg < 6500: var w := (Time.get_ticks_msec() - tg) * 0.0008; a(P + Vector3(sin(w) * 9.0, 0, cos(w) * 9.0)); await get_tree().process_frame
		segnale("caos"); await caos(P, 20.0); segnale("calma"); await attendi("calma", 40.0); await s(1.0); ok("alla fine: " + I.rapporto())
	else:
		var c: String = await codice(); I.entra(c); await fino(func(): return I.stato == "dentro" or I.ritorno != "", 40.0)
		if I.stato == "dentro": ok("entro da solo in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
		else:
			ok("codice di ritorno %s, difficile %s" % [I.ritorno, I.difficile]); var f := FileAccess.open(file + ".tmp2", FileAccess.WRITE); f.store_string(I.ritorno); f.close(); DirAccess.rename_absolute(file + ".tmp2", file + ".ritorno"); var t1 := Time.get_ticks_msec(); await fino(func(): return I.stato == "dentro", 60.0)
			if I.stato != "dentro": no("non entro nemmeno col ritorno"); return
			ok("entro %.1f s dopo il codice di ritorno" % ((Time.get_ticks_msec() - t1) / 1000.0))
		await fino(func(): return not I.amici.is_empty() and is_instance_valid(lui().nodo), 15.0); if I.amici.is_empty(): no("dentro, ma lui non si presenta"); return
		segnale("pronta"); if breve: await fino(func(): return I.stato == "solo", 8.0); return
		# quanto e' liscio il passo: nessun salto fra un fotogramma e l'altro
		var prima := Vector3.INF; await s(1.0); var fine := Time.get_ticks_msec() + 4500; var ve := []; var u := Time.get_ticks_usec()
		while Time.get_ticks_msec() < fine:
			await get_tree().process_frame; var ora := Time.get_ticks_usec(); var dt := (ora - u) / 1000000.0; u = ora; if not is_instance_valid(lui().get("nodo")) or dt < 0.004: continue
			var p: Vector3 = lui().nodo.global_position; p.y = 0.0; if prima != Vector3.INF: ve.append(p.distance_to(prima) / dt)
			prima = p
		ve.sort(); var m: float = ve[ve.size() / 2]; ok("passo: va a %.1f m/s, il 5%% piu' lento %.1f, il 5%% piu' svelto %.1f, il peggiore %.1f (%d misure)" % [m, ve[int(ve.size() * 0.05)], ve[int(ve.size() * 0.95)], ve[-1], ve.size()]); if ve[int(ve.size() * 0.95)] > m * 1.7 or ve[int(ve.size() * 0.05)] < m * 0.45: no("il passo dell'amico va a scatti")
		await attendi("caos", 40.0); await caos(P, 20.0); segnale("calma"); await attendi("calma", 40.0); await s(1.5)
	I.esci()

func caos(P: Vector3, t: float) -> void:
	## tutto quello che capita quando due amici fanno gli scemi
	var fine := Time.get_ticks_msec() + int(t * 1000); var I = G.insieme; var tipi: Array = load("res://game/nemico.gd").DATI.keys().filter(func(k): return k not in ["drago", "golem"]); var n := 0
	while Time.get_ticks_msec() < fine:
		n += 1; G.pg.vita = 100.0; G.pg.mana = 100.0; G.magia.attesa = 0.0; G.pg.yaw = randf() * TAU; G.pg.pitch = randf_range(-0.8, 0.5)
		match randi() % 12:
			0, 1, 2, 3, 4: G.magia.scelto = G.magia.ORDINE[randi() % G.magia.ORDINE.size()]; G.magia.premi()
			5: if G.nemici.vivi.size() < 12: G.nemici.crea(tipi[randi() % tipi.size()], Vector3(P.x + randf_range(-14, 14), G.alt(P.x, P.z), P.z + randf_range(-14, 14)))
			6: I.gesto(randi() % I.GESTI.size())
			7: if G.pg.sella: G.pg.smonta()
			8: if G.pg.modo == "piedi" and not G.pg.sella: G.pg.monta()
			9: if G.pg.modo == "scopa": G.pg.scendi_scopa()
			10: if G.pg.modo == "piedi" and not G.pg.sella: G.pg.sali_scopa()
			11: G.ui.mostra_mappa(); await get_tree().process_frame; G.ui.chiudi()
		if G.pg.global_position.distance_to(P) > 70.0: a(P)
		await s(randf_range(0.03, 0.16)); if not I.vivo(): no("caduta la linea"); break
	if G.pg.sella: G.pg.smonta()
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	for e in G.nemici.vivi: if is_instance_valid(e) and e.padrone == 0: e.queue_free()
	G.pg.modo = "piedi"; G.pg.vita = 100.0; ok("caos: %d cose, colpi %d" % [n, G.magia.colpi.size()]); await s(1.6)

func ospita(P: Vector3) -> void:
	var I = G.insieme; a(P); I.ospita(); await fino(func(): return I.stato == "ospito"); if I.stato != "ospito": no("non riesco a ospitare: " + I.avviso); return
	scrivi_codice(I.codice); if not await fino(func(): return not I.amici.is_empty(), 90.0): no("non entra nessuno"); return
	if lui().nome != "Bea b": no("nome: " + lui().nome)
	if not await fino(func(): return is_instance_valid(lui().nodo), 10.0): no("l'amico non compare"); return
	ok("e' entrata " + lui().nome); await attendi("pronta"); if solo == "barca": await barca_ospita(P); await s(1.0); I.esci(); return
	# si muove, e dice dov'e'
	for i in 4:
		for k in 40: a(P + Vector3(i * 6.0 + k * 0.15, 0, i * 4.0)); await get_tree().physics_frame
		await s(0.5); segnale("sono %.2f %.2f %.2f" % [G.pg.global_position.x, G.pg.global_position.y, G.pg.global_position.z]); await attendi("visto")
	# i modi di andare in giro
	G.pg.monta(); await s(0.6); segnale("modo 5"); await attendi("visto"); G.pg.smonta(); G.pg.sali_scopa(); await s(0.6); segnale("modo 3"); await attendi("visto"); G.pg.scendi_scopa(); await s(1.2)
	var q: Vector3 = G.barca.global_position; G.barca.appari(G.luoghi.P.molo + Vector3(0, 0, 40), 1.0); G.barca.sali(); await s(0.8); segnale("modo 2"); await attendi("visto"); G.barca.scendi() if G.barca.has_method("scendi") else null; G.pg.modo = "piedi"; a(P); await s(0.5)
	G.lezioni.effetti["piccolo"] = 60.0; await s(1.4); segnale("piccolo"); await attendi("visto"); G.lezioni.effetti.erase("piccolo"); await s(0.4)
	G.magia.fai_lux(); G.magia.fai_scutum(); await s(0.5); segnale("luci"); await attendi("visto"); G.magia.spegni_lux(); G.magia.t_scudo = 0.01
	# un nemico mio: l'amica lo finisce
	var prima := int(G.dati.get("sconfitti", 0)); var e = G.nemici.crea("lupo", P + Vector3(0, G.alt(P.x, P.z - 14) - P.y, -14)); e.stordito = 30.0; await s(0.8); segnale("lupo"); if not await fino(func(): return not is_instance_valid(e) or e.morto, 20.0): no("il lupo non cade")
	await s(0.6); if int(G.dati.get("sconfitti", 0)) != prima + 1: no("la sconfitta non si conta")
	else: ok("un mio nemico battuto da lei")
	# un nemico suo: lo finisco io, con un dardo vero
	await attendi("silente"); await fino(func(): return G.nemici.vivi.any(func(x): return is_instance_valid(x) and x.padrone != 0)); var l: Array = G.nemici.vivi.filter(func(x): return is_instance_valid(x) and x.padrone != 0)
	if l.is_empty(): no("non vedo il suo nemico")
	else:
		var r: Node3D = l[0]; if r.tipo != "silente": no("tipo " + r.tipo)
		for i in 8:
			if not is_instance_valid(r) or r.morto: break
			var o: Vector3 = r.pos_centro() + Vector3(0, 0.4, 6); G.magia._dardo("ignis", 38.0, 60.0, o, (r.pos_centro() - o).normalized()); await s(0.4)
		if is_instance_valid(r) and not r.morto: no("il suo nemico non cade")
		else: ok("un suo nemico battuto da me")
	segnale("fatto silente"); await s(0.5)
	# il mio nemico insegue lei, se lei e' piu' vicina
	a(P + Vector3(60, 0, 0)); await attendi("esca"); var z: Vector3 = lui().posto; var w = G.nemici.crea("lupo", Vector3(z.x + 5, G.alt(z.x + 5, z.z), z.z)); w.arrabbiato = true; await attendi("morsa", 25.0); if w._preda != lui_id(): no("il lupo non insegue lei")
	else: ok("il lupo insegue chi e' piu' vicino")
	w.queue_free(); await s(0.4); a(P); await s(0.5)
	# l'ora e' la mia
	G.cielo.ora = 20.0; await s(3.4); segnale("ora %.2f" % G.cielo.ora); await attendi("visto")
	# duello: lo vinco io
	await attendi("davanti"); var v: Vector3 = lui().nodo.centro() - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = 0.0; await s(0.2); I.sfida(); if I._sfida.is_empty(): no("la sfida non parte"); return
	if not await fino(func(): return I.in_duello(), 12.0): no("il duello non comincia"); return
	for i in 60:
		if I.duello.is_empty(): break
		var n = lui().nodo; if is_instance_valid(n): var o: Vector3 = n.centro() + Vector3(3.0, 0.2, 0); G.magia._dardo("ignis", 30.0, 34.0, o, (n.centro() - o).normalized())
		await s(0.25)
	if int(G.dati.get("duelli_amici", 0)) != 1: no("il duello non finisce")
	else: ok("duello vinto")
	await attendi("lontana"); await attendi("arrivata", 30.0); if lui().posto.distance_to(G.pg.global_position) > 8.0: no("non mi ha raggiunto")
	await barca_ospita(P)
	segnale("caos"); await caos(P, 22.0); segnale("calma"); await attendi("calma")
	# chiudo, poi riapro: il codice vecchio non vale piu'
	segnale("chiudo"); await s(0.4); I.esci(); await s(0.5); if I.stato != "solo" or not I.amici.is_empty() or get_tree().get_nodes_in_group("x").size() > 0: no("non mi sono staccato")
	await s(7.0); I.ospita(); await fino(func(): return I.stato == "ospito"); scrivi_codice(I.codice); if not await fino(func(): return not I.amici.is_empty(), 60.0): no("non rientra")
	else: ok("rientrata"); await s(1.0); await attendi("ciao", 20.0)
	if not await fino(func(): return I.amici.is_empty(), 15.0): no("se ne va e non me ne accorgo")
	else: ok("se n'e' andata")

func gruppo(P: Vector3) -> void:
	## in quattro: ognuno vede gli altri tre, anche quelli che non ospitano; un nemico solo per tutti; chi esce esce per tutti
	var I = G.insieme; var mio := func(k: int) -> Vector3: return P + Vector3(k * 5.0, 0, 3.0 * (k % 2))
	a(mio.call(io))
	if io == 1: I.ospita(); await fino(func(): return I.stato == "ospito"); scrivi_codice(I.codice)
	else: I.entra(await codice()); await fino(func(): return I.stato == "dentro", 30.0)
	if not I.vivo(): no("non ci sono: " + I.avviso); return
	if not await fino(func(): return I.amici.size() == quanti - 1 and I.amici.values().all(func(x): return is_instance_valid(x.nodo)), 90.0): no("vedo %d amici su %d" % [I.amici.size(), quanti - 1]); return
	await s(3.0); var giusti := 0
	for x in I.amici.values():
		var k := int(String(x.nome).get_slice(" ", 1)); var q: Vector3 = mio.call(k); var d := Vector2(x.nodo.global_position.x - q.x, x.nodo.global_position.z - q.z).length(); if d > 1.0: no("%s e' a %.1f m da dove dovrebbe" % [x.nome, d])
		else: giusti += 1
	ok("vedo %d amici, ognuno al suo posto" % giusti); segnale("a%d" % io); await tutti("a")
	# il lupo del secondo: tutti lo vedono, il terzo lo batte, sparisce per tutti
	var e: Node3D = null; if io == 2: e = G.nemici.crea("lupo", P + Vector3(8, G.alt(P.x + 8, P.z - 12) - P.y, -12)); e.stordito = 60.0; e.gelato = 60.0
	else:
		if not await fino(func(): return G.nemici.vivi.any(func(x): return is_instance_valid(x) and x.padrone != 0), 12.0): no("non vedo il lupo di Mago 2")
		else: e = G.nemici.vivi.filter(func(x): return is_instance_valid(x) and x.padrone != 0)[0]
	segnale("b%d" % io); await tutti("b"); if io == 3 and e: for i in 14: if is_instance_valid(e) and not e.morto: G.nemici.area(e.pos_centro(), 2.0, 40.0, "ignis"); await s(0.3)
	if not await fino(func(): return not is_instance_valid(e) or e.morto, 20.0): no("il lupo e' ancora in piedi")
	else: ok("un lupo solo per tutti")
	segnale("c%d" % io); await tutti("c"); await caos(P, 18.0); segnale("d%d" % io); await tutti("d")
	if I.amici.size() != quanti - 1: no("dopo il caos vedo %d amici" % I.amici.size())
	if io == quanti: await s(3.0); I.esci(); await s(1.0); ok("esco"); return      # prima di andarsene lascia agli altri il tempo di contarlo
	if not await fino(func(): return I.amici.size() == quanti - 2, 15.0): no("l'ultimo e' uscito e non me ne accorgo")
	else: ok("uno se n'e' andato, restano %d" % I.amici.size())
	segnale("e%d" % io); await tutti("e"); await s(0.6); if io == 1: I.esci()
	if not await fino(func(): return I.stato == "solo", 15.0): no("chi ospita ha chiuso e non me ne accorgo")
	else: ok("tutto chiuso")
func tutti(t: String) -> void:
	## aspetta la stessa parola da ognuno degli altri
	var I = G.insieme; if not await fino(func(): return I.sentite.filter(func(x): return String(x[1]).begins_with("#" + t) and String(x[1]).length() == 3).size() >= I.amici.size(), 60.0): no("non tutti arrivano a «%s»: %s" % [t, I.sentite.map(func(x): return x[1])])

func guarda(p: Vector3) -> void: var v: Vector3 = p - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.pitch = clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.2, 1.2)
func largo() -> Vector3: return G.luoghi.P.molo + Vector3(0, 0, 150)
func barca_ospita(P: Vector3) -> void:
	## tutti e due sulla mia barca: lei sale, soffia nella vela, scende in acqua, risale; poi scendo io
	var I = G.insieme; var q := largo(); G.barca.appari(Vector3(q.x, 0, q.z), 0.3); G.barca.sali(); await s(1.2); segnale("imbarco"); await attendi("seduta")
	if int(lui().bordo) != 1 or not is_instance_valid(lui().nodo) or lui().nodo.modo != 6: no("non la vedo a bordo (%s)" % [lui().get("ultimo")])
	elif lui().nodo.global_position.distance_to(G.barca.global_position) > 2.0: no("e' seduta a %.1f m dalla barca" % lui().nodo.global_position.distance_to(G.barca.global_position))
	segnale("salpo"); G.pg.auto_mov = Vector2(0, -1); await s(4.0); G.pg.auto_mov = Vector2(0.5, -1); await s(5.0); G.pg.auto_mov = Vector2(0, -1); G.barca.spinta = 0.0; segnale("soffia"); if not await fino(func(): return G.barca.spinta > 0.3, 8.0): no("il suo vento non arriva")
	await s(1.0); if lui().nodo.global_position.distance_to(G.barca.global_position) > 2.0: no("in corsa e' seduta a %.1f m" % lui().nodo.global_position.distance_to(G.barca.global_position))
	G.pg.auto_mov = Vector2.ZERO; segnale("ferma"); await attendi("risalita", 30.0); G.barca.scendi(); segnale("lascio"); await attendi("a terra")
	# un po' di confusione in mare: salgo, scendo, giro; lei fa lo stesso
	G.barca.appari(Vector3(q.x, 0, q.z), 1.0); segnale("mare"); var t := Time.get_ticks_msec() + 14000
	while Time.get_ticks_msec() < t:
		if G.pg.modo != "barca": G.barca.sali()
		G.pg.auto_mov = Vector2(randf_range(-1, 1), -1); await s(randf_range(0.8, 2.4)); if randf() < 0.45: G.barca.scendi(); await s(0.7)
	G.pg.auto_mov = Vector2.ZERO; if G.pg.modo == "barca": G.barca.scendi()
	segnale("terra"); await attendi("a riva", 30.0); a(P); await s(0.5)
func imbarcati() -> bool:
	var I = G.insieme; var b = lui().nodo.barca if is_instance_valid(lui().get("nodo")) else null; if not is_instance_valid(b): return false
	var p: Vector3 = b.to_global(Vector3(2.4, 0, 0)); G.pg.teletrasporta(Vector3(p.x, -0.6, p.z)); await s(0.5); if not is_instance_valid(b): return false
	guarda(b.global_position + Vector3(0, 0.6, 0)); await s(0.15); var q: Dictionary = I.invito(); if q.is_empty(): return false
	q.f.call(); await s(0.3); return G.pg.modo == "bordo"
func barca_entra() -> void:
	var I = G.insieme; await attendi("imbarco"); var o: Vector3 = lui().posto; G.pg.teletrasporta(Vector3(o.x + 3, -0.6, o.z)); await s(1.5); if not I.puo_raggiungere(1): no("non posso raggiungerlo in barca")
	if not await imbarcati(): no("non salgo: %s %s" % [G.pg.modo, I.invito()]); segnale("seduta"); return
	await s(0.8); segnale("seduta"); await attendi("salpo"); var t := Time.get_ticks_msec() + 8000; var prima := Vector3.INF; var ve := []; var y0: float = G.pg.yaw; var u := Time.get_ticks_usec(); var secco := 0.0; var gir := 0.0
	while Time.get_ticks_msec() < t:
		await get_tree().process_frame; var ora := Time.get_ticks_usec(); var dt := (ora - u) / 1000000.0; u = ora; var p: Vector3 = G.pg.cam.global_position; if prima != Vector3.INF and dt > 0.004: ve.append(Vector2(p.x - prima.x, p.z - prima.z).length() / dt)
		prima = p; gir += absf(wrapf(G.pg.yaw - y0, -PI, PI)); y0 = G.pg.yaw; if G.pg.modo != "bordo": no("sono caduta dalla barca"); break
		var b: Node3D = I.scafo(1); if b: secco = maxf(secco, (b.global_transform.affine_inverse() * p - Vector3(0.48, 1.08, 0.2)).length())
	ve.sort(); ok("in barca: %.1f m/s, il 5%% piu' lento %.1f, il 5%% piu' svelto %.1f, virata %.2f, occhio a %.2f m dal posto" % [ve[ve.size() / 2], ve[int(ve.size() * 0.05)], ve[int(ve.size() * 0.95)], gir, secco]); if secco > 0.6: no("l'occhio non sta sulla panca")
	if gir < 0.3: no("non giro con la barca")
	await attendi("soffia"); G.magia.scelto = "ventus"; G.magia.fai_ventus() if G.magia.has_method("fai_ventus") else I.soffia(); await attendi("ferma"); await s(2.5); I.scendi(); await s(1.0); if G.pg.modo == "bordo" or I.bordo != 0: no("non scendo")
	if not await imbarcati(): no("non risalgo")
	await s(0.6); segnale("risalita"); await attendi("lascio"); if not await fino(func(): return G.pg.modo != "bordo", 6.0): no("la barca non c'e' piu' e io ci sto seduta")
	else: ok("scesa: %s" % G.pg.modo)
	await s(0.5); segnale("a terra"); await attendi("mare"); t = Time.get_ticks_msec() + 14000; var n := 0
	while Time.get_ticks_msec() < t:
		if G.pg.modo == "bordo":
			match randi() % 5:
				0: I.scendi()
				1: G.magia.attesa = 0.0; G.pg.mana = 100.0; G.magia.scelto = G.magia.ORDINE[randi() % G.magia.ORDINE.size()]; G.magia.premi(); await s(0.2); G.magia.rilascia()
				2: G.pg.sali_scopa(); await s(0.5); G.pg.scendi_scopa()
				3: I.soffia()
				4: G.ui.mostra_mappa(); await get_tree().process_frame; G.ui.chiudi()
		elif await imbarcati(): n += 1
		await s(randf_range(0.1, 0.6))
	if G.pg.modo == "bordo": I.scendi()
	ok("confusione in mare: salita %d volte" % n); segnale("a riva"); await attendi("terra", 30.0); await s(0.5)

func scrivi_codice(t: String) -> void: var f := FileAccess.open(file + ".tmp", FileAccess.WRITE); f.store_string(t); f.close(); DirAccess.rename_absolute(file + ".tmp", file)
func codice(prima := "") -> String:
	if not await fino(func(): return FileAccess.file_exists(file) and FileAccess.get_file_as_string(file) != prima, 90.0): no("nessun codice"); return ""
	return FileAccess.get_file_as_string(file)

func entra(P: Vector3) -> void:
	var I = G.insieme; a(P + Vector3(8, 0, 8)); var c: String = await codice(); I.entra("ZZZZ"); if I.stato != "solo" or I.avviso == "": no("un codice storto passa")
	var L = load("res://game/codice.gd"); var falso: Dictionary = L.leggi(c); falso.segreto = (int(falso.segreto) + 1) & 4095; I.entra(L.scrivi(falso)); await fino(func(): return I.stato == "solo", 20.0); if I.stato != "solo" or not I.amici.is_empty(): no("entra col segreto sbagliato")
	else: ok("segreto sbagliato: " + I.avviso)
	await s(0.5); I.entra(c); if not await fino(func(): return I.stato == "dentro" and not I.amici.is_empty(), 20.0): no("non entro: %s %s" % [I.stato, I.avviso]); return
	if lui().nome != "Aldo": no("nome " + lui().nome)
	if not await fino(func(): return is_instance_valid(lui().nodo), 10.0): no("non lo vedo"); return
	ok("dentro"); segnale("pronta"); if solo == "barca": await barca_entra(); await s(2.0); return
	for i in 4:
		var t: PackedStringArray = (await attendi("sono")).split(" "); if t.size() < 4: return
		var p := Vector3(float(t[1]), float(t[2]), float(t[3])); await s(0.35); var d: float = lui().nodo.global_position.distance_to(p); if d > 0.5: no("lo vedo a %.2f m da dov'e'" % d)
		segnale("visto")
	ok("si muove dove si muove lui")
	for m in [5, 3, 2]:
		await attendi("modo"); await s(0.4); var n = lui().nodo; if not is_instance_valid(n) or n.modo != m: no("modo %d, vedo %s" % [m, n.modo if is_instance_valid(n) else "niente"])
		elif (m == 5 and n.cavallo == null) or (m == 3 and n.scopa == null) or (m == 2 and n.barca == null): no("manca quello che ha sotto")
		segnale("visto")
	await attendi("piccolo"); await s(1.6); if lui().nodo._piccolo > 0.6: no("ha bevuto la Taglia Tascabile ma lo vedo grande (%.2f)" % lui().nodo._piccolo)
	segnale("visto")
	await attendi("luci"); await s(0.4); if lui().nodo.globo == null or lui().nodo.scudo == null: no("non vedo globo o scudo")
	else: ok("cavallo, scopa, barca, luce e scudo")
	segnale("visto"); await attendi("lupo"); await fino(func(): return G.nemici.vivi.any(func(x): return is_instance_valid(x) and x.padrone == 1)); var l: Array = G.nemici.vivi.filter(func(x): return is_instance_valid(x) and x.padrone == 1); var prima := int(G.dati.get("sconfitti", 0))
	if l.is_empty(): no("non vedo il lupo")
	else:
		var w: Node3D = l[0]; for i in 12: if is_instance_valid(w) and not w.morto: G.nemici.area(w.pos_centro(), 2.0, 40.0, "ignis"); await s(0.3)
		await s(0.6); if int(G.dati.get("sconfitti", 0)) != prima + 1: no("il merito non e' mio")
		else: ok("un suo nemico battuto da me")
	var e = G.nemici.crea("silente", Vector3(P.x + 8, G.alt(P.x + 8, P.z - 10), P.z - 10)); e.stordito = 60.0; e.gelato = 60.0; await s(0.8); segnale("silente"); await attendi("fatto silente", 30.0); await s(0.5); if is_instance_valid(e) and not e.morto: no("il mio silente e' ancora in piedi (%.0f)" % e.vita)
	else: ok("un mio nemico battuto da lui")
	a(P + Vector3(-40, 0, 0)); await s(0.8); G.pg.vita = 100.0; segnale("esca"); if not await fino(func(): return G.pg.vita < 99.0, 20.0): no("il suo lupo non mi morde")
	else: ok("morsa dal suo lupo: %.0f" % G.pg.vita)
	segnale("morsa"); G.pg.vita = 100.0; var o: PackedStringArray = (await attendi("ora")).split(" "); if absf(wrapf(G.cielo.ora - float(o[1]), -12.0, 12.0)) > 0.3: no("ore diverse: %.2f e %s" % [G.cielo.ora, o[1]])
	else: ok("stessa ora")
	segnale("visto"); a(P + Vector3(0, 0, -7)); await s(0.8); segnale("davanti"); if not await fino(func(): return int(I._sfida.get("da", 0)) == 1, 12.0): no("la sfida non arriva")
	else:
		I.accetta(); await fino(func(): return I.in_duello(), 8.0); var v0: float = G.pg.vita; if not await fino(func(): return I.duello.is_empty(), 40.0): no("il duello non finisce")
		elif G.pg.vita < v0 - 1.0: no("la vita non torna")
		else: ok("duello perso, in piedi")
	await s(0.5); I.gesto(0); a(P + Vector3(300, 0, -200)); await s(1.0); segnale("lontana"); if not I.puo_raggiungere(1): no("non posso raggiungerlo")
	await I.raggiungi(1); await s(0.8); segnale("arrivata"); await barca_entra(); await attendi("caos"); await caos(P, 22.0); segnale("calma"); await attendi("calma"); await attendi("chiudo"); if not await fino(func(): return I.stato == "solo", 12.0): no("non mi accorgo che ha chiuso")
	else: ok("ha chiuso: " + I.avviso)
	await s(0.3); if G.gioco.get_children().any(func(x): return String(x.name).begins_with("amico") and not x.is_queued_for_deletion()): no("resta un fantasma")
	I.entra(c); await fino(func(): return I.stato == "solo", 30.0); if I.stato != "solo": no("entra in una partita chiusa")
	var c2: String = await codice(c); I.entra(c2); if not await fino(func(): return I.stato == "dentro" and not I.amici.is_empty(), 20.0): no("non rientro"); return
	await s(1.0); segnale("ciao"); await s(1.0); I.esci(); ok("fine")
