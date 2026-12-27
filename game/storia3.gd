extends "res://game/storia2.gd"
## Libro Terzo — Le Isole Senza Nome. Le tappe si aggiungono a quelle dei primi due libri.
const Testi3 = preload("res://game/testi3.gd")
const Ricordi = preload("res://game/ricordi.gd")
const Muta = preload("res://game/muta.gd")
const Tentacolo = preload("res://game/tentacolo.gd")
const Squalo = preload("res://game/squalo.gd")
const Persone = preload("res://game/persone.gd")
const Scene3 = preload("res://game/scene3.gd")
const NUOVE3 := [
	["brezza3", "brumaria", "Una pagina che gocciola: portala alla Capitana Brezza, al molo di Portolume", "molo"],
	["scafo3", "brumaria", "Serve una barca da mare aperto: parla con Mastro Olmo", "portolume"],
	["salpa3", "brumaria", "Sali in barca e fai rotta a sud, oltre gli scogli", "arrivo"],
	["luce3", "arcipelago", "C'è una luce sola, laggiù. Raggiungila", "molo"],
	["marea3", "arcipelago", "Sali al faro: qualcuno tiene accesa la luce", "faro"],
	["senzanome", "arcipelago", "Parla con la gente del villaggio", "piazza"],
	["olio3", "arcipelago", "Torna al faro prima che faccia buio", "faro"],
	["tre_isole", "arcipelago", "Ritrova i nomi delle tre isole, nell'ordine che vuoi", "faro"],
	["sirene3", "arcipelago", "A sud, nella nebbia: segui la voce che dice la verità", "sirene"],
	["sotto3", "arcipelago", "Immergiti nella città sommersa e suona le tre campane con Vis", "sommersa"],
	["registro3", "arcipelago", "Sali sul campanile e leggi il registro", "campanile"],
	["bonaccia3", "arcipelago", "Il mare si è fermato: soffia nella vela con Ventus", "ultima"],
	["ultima3", "arcipelago", "L'ultima isola. Guardati attorno, nella tua capanna", "casa"],
	["muta3", "arcipelago", "La Muta", "ultima"],
	["nome3", "arcipelago", "Parla con Marea", "casa"],
	["festa3", "arcipelago", "Le luci si riaccendono. Marea ti aspetta al faro", "faro"]]
var muta: Node3D
var _squali: Array = []
var _ost: Array = []               # tentacoli che sbarrano la bonaccia
var _sir := {}                     # le voci nella nebbia
var _f3 := 0                       # a che punto e' una tappa fatta di piu' parti
var _det := 0

func _elenco() -> void:
	super(); tappe.pop_back(); for t in NUOVE3: tappe.append(t.duplicate())
	tappe.append(["libero", "brumaria", "Il mare ha di nuovo un nome. Brumaria a nord, le isole a sud: è tutto tuo", ""])
func libro() -> int: return 3 if i > indice("festa") else super()
func scuola_aperta() -> bool: return libro() >= 2
func alle_isole() -> bool: return G.mondo != null and G.mondo.nome == "arcipelago"
func _sproni() -> Array:
	if libro() < 3: return super()
	if attuale() in ["muta3", "nome3", "festa3", "bonaccia3"] or G.lezioni.corso != "": return []
	if attuale() == "libero": return Testi3.LIBERO + (Testi2.LIBERO if not alle_isole() else [])
	return Testi3.SPRONI if alle_isole() else Testi2.LIBERO

func riprendi() -> void:
	if String(G.dati.get("tappa", "")) == "libero" and int(G.dati.get("libro", 1)) == 2: G.dati.tappa = "brezza3"
	_azzera3(); super()
func avanti() -> void:
	if G.dati.has("ricordo"): Ricordi.vinto(); return
	super()
	if libro() == 3 and Testi3.DIARIO.has(attuale()): var t := attuale(); get_tree().create_timer(1.6).timeout.connect(func(): if attuale() == t: G.ui.diario(Testi3.DIARIO[t]))
func _azzera3() -> void:
	_f3 = 0; _det = 0; _sir.clear(); _squali.clear(); _ost.clear(); muta = null
	if G.barca: G.barca.vento_c = 1.0; G.barca.presa = 0.0; G.barca.naufrago = Callable()
func _pulisci() -> void: super(); _azzera3(); G.suono.forzato = "" if alle_isole() else G.suono.forzato

func meta_attuale() -> Vector3:
	if not alle_isole(): return super()
	if attuale() == "tre_isole": return _isola_vicina()
	var m := Vector3.INF; var o: Vector3 = G.pg.global_position; var bd := 1e18
	for p in _punti:
		var w := Vector3.INF
		if typeof(p) == TYPE_VECTOR3: w = p
		elif typeof(p) == TYPE_OBJECT and is_instance_valid(p): w = p.global_position
		if w != Vector3.INF and w.distance_squared_to(o) < bd: bd = w.distance_squared_to(o); m = w
	return m if m != Vector3.INF else (P(tappe[i][3]) if tappe[i][3] != "" else Vector3.INF)

# ---------- allestimento
func _allestisci() -> void:
	if not alle_isole(): super(); _porto(); return
	npc.clear(); _gente = {}; _scena_isole(); G.incarichi.allestisci(); G.isole.stato()
func _popola(forza := false) -> void:
	if not alle_isole(): super(forza)
func _porto() -> void:
	## finche' non si parte, la Capitana aspetta al molo
	if libro() != 3 or fatta("salpa3") or alle_isole(): return
	var m := P("molo"); _togli("brezza"); persona("brezza", "Capitana Brezza", "brezza", Vector3(m.x + 3, 0, m.z + 12), 0, {"tono": 1.25, "frasi": Testi3.BREZZA}); npc.olmo.frasi = Testi3.OLMO

func _scena_isole() -> void:
	G.nemici.quieti = [[Vector2(0, 0), 9999.0]]; var f := P("faro"); var c := P("piazza"); var m := P("molo"); var fo := P("fornace"); var dopo := fatta("nome3")
	persona("marea", "Marea, guardiana del faro", "marea", Vector3(f.x + 6.2, 0, f.z + 7.2), 40, {"tono": 1.12, "frasi": Testi3.MAREA_DOPO if dopo else (Testi3.MAREA if fatta("olio3") else Testi3.MAREA_PRIMA)})
	persona("isolano1", "Gaspare" if dopo else "Un pescatore", "isolano1", Vector3(m.x - 3.0, 0, m.z - 9.0), 30, {"tono": 0.9, "frasi": Testi3.PESCATORE_DOPO if dopo else Testi3.PESCATORE, "gesto": "fermo2"})
	persona("isolano2", "Vecchio Libeccio" if dopo else "Un vecchio", "isolano2", Vector3(c.x + 5.0, 0, c.z + 8.3), 180, {"tono": 0.7, "frasi": Testi3.VECCHIO_DOPO if dopo else Testi3.VECCHIO})
	persona("bimba", _nome_bimba(), "bimba", Vector3(c.x - 3.5, 0, c.z + 4.0), 60, {"tono": 1.7, "scala": 0.66, "frasi": Testi3.BIMBA_DOPO.map(func(t): return t % G.dati.get("bimba", "Pulce") if t.contains("%s") else t) if dopo else Testi3.BIMBA})
	persona("ampolla", "Mastra Ampolla", "ampolla", Vector3(fo.x + 2.6, 0, fo.z + 0.6), 160, {"tono": 1.3, "frasi": Testi3.AMPOLLA})
	if G.incarichi.stato("promessa") >= 3 or G.isole.ha("promessa"): _ostro()
func _nome_bimba() -> String: return "Alba" if fatta("nome3") else (String(G.dati.bimba) if G.dati.has("bimba") else "Una bambina")
func _ostro() -> void:
	if npc.has("ostro") and is_instance_valid(npc.ostro): return
	var p: Vector3 = G.luoghi.nodi.plancia.global_position; var n := persona("ostro", "Comandante Ostro", "ostro", p, G.luoghi.nodi.poppa.rotation_degrees.y, {"tono": 0.68, "y": p.y, "frasi": Testi3.OSTRO, "gesto": "fermo2"}); G.luoghi.luce(n, Vector3(0, 1.6, 0.6), Color(0.45, 0.85, 1.0), 1.4, 7.0, true); Fx.magia_aria(n, Color(0.5, 0.85, 1.0), 0.6, 14)

# ==================== verso sud ====================
func _apri_casa2() -> void: _cripta_aperta(); _ogni = _mostra_ponte
func t_brezza3() -> void:
	G.dati.libro = 3; _apri_casa2(); _porto()
	if not G.dati.has("ponte3"):
		G.dati.ponte3 = 1; while G.gioco._in: await get_tree().process_frame
		if attuale() != "brezza3": return
		await _notte(Testi3.PONTE, 8.5, func(): G.ui.titolo("Libro Terzo", "Le Isole Senza Nome", 4.0)); G.ui.diario(Testi3.DIARIO.brezza3)
	incontro("brezza", Testi3.BREZZA_3, avanti)
func t_scafo3() -> void:
	_apri_casa2(); var k := [0]; incontro("olmo", Testi3.OLMO_3 + [{"scelte": range(3).map(func(j): return [Testi3.POLENE[j][0], func(): k[0] = j])}], func(): _polena.call_deferred(k[0]))
func _polena(k: int) -> void:
	G.dati.polena = k; G.barca.veste(); G.barca.ripara(); G.suono.fai("s_forziere", -3); G.ui.dialogo(npc.olmo, [Testi3.POLENE[k][1]] + Testi3.OLMO_4, func(): dono(Testi3.POLENE[k][2]); dono("Lanterna di prua — resta accesa anche nella nebbia"); avanti())
func t_salpa3() -> void:
	_cripta_aperta(); G.barca.veste(); var a := P("arrivo"); var m := P("molo")
	if G.pg.modo != "barca": G.barca.appari(Vector3(m.x + 4.8, 0, m.z + 38), 0.0)      # accostata al molo grande, prua a sud
	_ogni = func(d):
		_mostra_ponte(d); var su: bool = G.pg.modo == "barca"; _punti = [Vector3(a.x, 2, a.z + 60)] if su else [G.barca]
		if su and G.barca.global_position.z > P("molo").z + 170.0: _conchiglia("nico3", Testi3.NICO_C)
		if su and G.ui.dial.is_empty() and G.barca.global_position.z > a.z - 10.0: _ogni = Callable(); i = indice("luce3"); G.dati.tappa = "luce3"; G.gioco.viaggia("arcipelago", Testi3.TRAVERSATA)

# ==================== il capo ====================
func t_luce3() -> void:
	_punti = [Vector3(P("molo").x, 2.0, P("molo").z + 40)]; _ogni = func(_d): if G.pg.modo == "piedi" and G.pg.global_position.distance_to(P("molo")) < 75.0: avanti()
func t_marea3() -> void: incontro("marea", Testi3.MAREA_1, avanti)
func t_senzanome() -> void:
	tot = 3; G.ui.obiettivo(tappe[i][2] + _conta()); var fatto := func(id: String): _punti.erase(npc[id]); conta()
	var b := [0]; var l := {"isolano1": Testi3.PESCATORE_1, "isolano2": Testi3.VECCHIO_1, "bimba": Testi3.BIMBA_1 + [{"scelte": range(3).map(func(j): return [Testi3.PRESTITI[j], func(): b[0] = j])}]}
	for id in l:
		incontro(id, l[id], func():
			if id == "bimba": G.dati.bimba = Testi3.PRESTITI[b[0]]; npc.bimba.nome = G.dati.bimba; G.gioco.cambia_testo("npc_bimba", "Parla con " + G.dati.bimba); G.ui.dialogo.call_deferred(npc.bimba, Testi3.BIMBA_2.map(func(t): return t % [G.dati.bimba, G.dati.bimba] if t.contains("%s") else t), func(): fatto.call(id))
			else: fatto.call(id))
	_punti = [npc.isolano1, npc.isolano2, npc.bimba]

func t_olio3() -> void:
	## torna al faro, tienilo, riaccendi la lente
	_f3 = 0; _punti = [npc.marea]; _ogni = _olio
func _olio(_d: float) -> void:
	var f := P("faro")
	match _f3:
		0:
			if Vector2(G.pg.global_position.x - f.x, G.pg.global_position.z - f.z).length() < 24.0 and G.pg.global_position.y > f.y - 5.0 and G.pg.modo == "piedi":
				_f3 = 1; G.cielo.nebbia_mira = 0.7; if G.cielo.ora < 20.0 and G.cielo.ora > 5.0: G.cielo.create_tween().tween_property(G.cielo, "ora", 20.6, 4.0 if not G.prova else 0.1)
				G.ui.dialogo(npc.marea, Testi3.OLIO, func(): _f3 = 2; _t = 0.0; tot = 7; cont = 0; tappe[i][2] = "Difendi il faro"; G.ui.obiettivo("Difendi il faro" + _conta()))
		2:
			if G.nemici.di_scena("tappa") == 0 and _t > 1.0:
				if cont >= tot: _f3 = 3; _lente3(); return
				var n := 3 if cont == 0 else tot - cont; _t = 0.0; onda_nemici(["affogato"].slice(0, 1) if n < 2 else ["affogato", "affogato", "affogato", "affogato"].slice(0, mini(n, 4)), f + Vector3(4, 0, 9), 13.0)
func k_olio3() -> void: cont = mini(cont + 1, tot); G.ui.obiettivo("Difendi il faro" + _conta()); G.suono.fai("s_raccogli", -6)
func _lente3() -> void:
	var p := cima("faro", 24.0); _punti = [p]; G.ui.obiettivo("L'olio è finito! Sali in cima al faro e riaccendi la lente con Lux"); G.ui.fumetto("Marea", "L'OLIO! È FINITO! FAI QUELLA COSA CON LA LUCE!", 4.0)
	G.magia.bersaglio("lente3", "lux", p, 2.8, func():
		_punti = [npc.marea]; G.isole.accendi_faro(); G.suono.fai("s_nexus", -2, 0.8); G.pg.scossa = 0.4; G.magia.onda(p, Color(1, 0.85, 0.5), 40.0); G.cielo.nebbia_mira = 0.15; G.ui.obiettivo("Scendi da Marea"); await get_tree().create_timer(2.5 if not G.prova else 0.05).timeout
		if attuale() == "olio3": incontro("marea", Testi3.MAREA_2, avanti))

# ==================== le tre isole ====================
func t_tre_isole() -> void:
	tot = 3; cont = Testi3.ISOLE.keys().filter(func(k): return G.isole.ha(k)).size(); G.ui.obiettivo(tappe[i][2] + _conta())
	for k in Testi3.ISOLE: if not G.isole.ha(k): G.incarichi.inizia(k)
	npc.marea.frasi = Testi3.MAREA; _ogni = _segui_isole; if cont >= 3: _dopo(0.5)
func _isola_vicina() -> Vector3:
	var o: Vector3 = G.pg.global_position; var b := Vector3.INF; var bd := 1e18; var m := ""; var se: Vector3 = G.gioco.segnalino
	for k in Testi3.ISOLE:
		for p in G.incarichi.punti(k):
			# chi e' gia' a meta' di un'isola resta su quella
			var d: float = o.distance_to(p) - (500.0 if G.incarichi.stato(k) > 0 and o.distance_to(p) < 700.0 else 0.0); if d < bd: bd = d; b = p; m = k
	if se != Vector3.INF and bd > 420.0: return Vector3.INF
	_sir["isola"] = m; return b
func _segui_isole(_d: float) -> void:
	if fmod(_t, 0.5) > _d: return
	var k: String = _sir.get("isola", ""); G.ui.incarico(G.incarichi.riga(k) if k != "" else "")
	if G.incarichi.stato("promessa") >= 3: _ostro()
func isola_fatta(k: String) -> void:
	G.isole.ritrova(k); G.isole.stato(); var q: Dictionary = Testi3.ISOLE[k]; G.suono.fai("s_campana", 0, 0.7); G.suono.fai("m_j_incantesimo", -6, 0.8); G.ui.titolo(q.titolo[0], q.titolo[1], 4.0); G.magia.onda(G.pg.global_position + Vector3.UP, Color.html(q.col), 26.0); G.isole.fascio_nome(k, Color.html(q.col)); G.ui.incarico(""); _sir.erase("isola")
	G.pg.mana_max += 10.0; G.dati.mana_max = G.pg.mana_max; G.ui.notifica("Un nome ritrovato: +10 mana"); G.ui.diario(Testi3.ISOLA_FATTA[k]); cont = Testi3.ISOLE.keys().filter(func(x): return G.isole.ha(x)).size(); G.ui.obiettivo(tappe[i][2] + _conta()); G.gioco.salva()
	if cont < 3: return
	await get_tree().create_timer(7.0 if not G.prova else 0.1).timeout
	while not G.ui.dial.is_empty() or G.pg.fermo: await get_tree().process_frame
	if attuale() == "tre_isole": G.ui.dialogo(null, Testi3.TRE, avanti)

# ==================== la nebbia delle sirene ====================
func t_sirene3() -> void: _f3 = 0; _sir = {"giro": 0, "voci": []}; _ogni = _nebbia; var s := P("sirene"); _punti = [Vector3(s.x, 3, s.z)]
var _qv: PhysicsShapeQueryParameters3D
func _libera_via(a: Vector3, b: Vector3) -> bool:
	## ci passa una barca, dritta? fondale e scogli (anche i faraglioni, che sulla carta del terreno non ci sono)
	if _qv == null: _qv = PhysicsShapeQueryParameters3D.new(); var bo := BoxShape3D.new(); bo.size = Vector3(7.5, 1.6, 7.5); _qv.shape = bo; _qv.collision_mask = 1; _qv.exclude = [G.barca.corpo.get_rid()]
	var v := b - a; v.y = 0; var l := v.length(); var d := v / maxf(l, 0.1); var la := d.cross(Vector3.UP); var k := 6.0; var sp: PhysicsDirectSpaceState3D = G.barca.get_world_3d().direct_space_state
	# gli scogli grandi hanno un corpo solo quando sono vicini: da lontano vale il loro elenco
	for q in G.flora.scogli: var w := Vector3(q[0] - a.x, 0, q[1] - a.z); var z := clampf(w.dot(d), 0.0, l); if (w - d * z).length() < float(q[2]) + 3.0: return false
	while k < l + 3.0:
		var c: Vector3 = a + d * minf(k, l); for z in [-4.0, 0.0, 4.0]: var p: Vector3 = c + la * z; if G.alt(p.x, p.z) > -1.6: return false
		_qv.transform = Transform3D(Basis(), Vector3(c.x, 0.7, c.z)); if not sp.intersect_shape(_qv, 1).is_empty(): return false
		k += 5.0
	return true
func _nebbia(dt: float) -> void:
	var c := P("sirene"); var o: Vector3 = G.pg.global_position; var d := Vector2(o.x - c.x, o.z - c.z).length(); G.cielo.nebbia_mira = clampf((430.0 - d) / 190.0, 0.0, 1.0) * (3.0 if _f3 < 4 else 0.6)
	if _f3 == 0:
		if G.pg.modo == "barca" and d < 262.0: _f3 = 1; _sir.ini = [G.barca.global_position, G.barca.rotta]; G.ui.suggerisci("Guarda verso una voce per sentirla. Poi naviga da lei", 8.0); _canta(0)
		return
	if _f3 != 1 or G.pg.fermo: return
	if G.pg.modo != "barca" or d > 330.0: _zitte(); _f3 = 0; return
	# chi stai guardando?
	var g: Vector3 = G.pg.guarda(); var best = null; var bk := 0.955
	for q in _sir.voci:
		var v: Vector3 = q[0].global_position - G.pg.cam.global_position; var k := Vector3(v.x, 0, v.z).normalized().dot(Vector3(g.x, 0, g.z).normalized()); q[3].scale = Vector3.ONE * G.segui(q[3].scale.x, 1.0, 3.0, dt); if k > bk: bk = k; best = q
	if best != null:
		best[3].scale = Vector3.ONE * G.segui(best[3].scale.x, 1.9, 6.0, dt); if _sir.get("ora", "") != best[1]: _sir.ora = best[1]; G.suono.qui("s_sirena", best[0].global_position, 0, [1.0, 0.89, 1.12][_sir.voci.find(best)], 40); _sir.t = -1.0
		if not G.voci.parla(): _sir.t = float(_sir.get("t", 0.0)) - get_process_delta_time(); if _sir.t < 0.0: _sir.t = 5.0; G.voci.di("Una sirena", best[1], best[0], "canto")
		G.ui.suggerisci("«%s»" % best[1], 0.8)
	else: _sir.ora = ""
	for q in _sir.voci:
		if Vector2(o.x - q[0].global_position.x, o.z - q[0].global_position.z).length() < 15.0: _arrivato(q); return

func _zitte() -> void:
	for q in _sir.voci: if is_instance_valid(q[0]): q[0].queue_free()
	_sir.voci = []
func _sirena(p: Vector3, col: Color, alta := 1.0) -> Node3D:
	## una figura d'acqua, seduta sulla corrente
	var n := Node3D.new(); roba.add_child(n); n.global_position = p; var m: Node3D = Persone.crea("sirena"); n.add_child(m); m.scale = Vector3.ONE * 1.9 * alta; m.position.y = -1.1; var ma := ShaderMaterial.new(); ma.shader = Mats.sh("spirito"); ma.set_shader_parameter("colore", col); for x in m.find_children("*", "MeshInstance3D", true, false): for z in x.mesh.get_surface_count(): x.set_surface_override_material(z, ma)
	var ap := AnimationPlayer.new(); m.add_child(ap); ap.add_animation_library("", G.pg.libreria()); ap.play("fermo2"); ap.seek(randf() * 2.0, true); Fx.magia_aria(n, col, 1.6, 30); G.luoghi.luce(n, Vector3(0, 2.4, 0), col, 3.0, 22.0, true); return n
func _canta(r: int) -> void:
	_zitte(); _sir.giro = r; var c := P("sirene"); var o: Vector3 = G.barca.global_position; var rag: float = [165.0, 105.0, 52.0][r]; var cand := []; var rg := RandomNumberGenerator.new(); rg.seed = 40 + r
	# posti raggiungibili in linea retta: si preferiscono quelli che portano verso l'isolotto, ma mai dietro a uno scoglio
	for largo in [1.4, 2.2, PI]:
		var ac := atan2(c.z - o.z, c.x - o.x)
		for ra: float in [85.0, 72.0, 60.0, 48.0]:
			for k in 48:
				var a := k * TAU / 48.0; var p := o + Vector3(cos(a), 0, sin(a)) * ra
				if absf(wrapf(a - ac, -PI, PI)) < largo and G.alt(p.x, p.z) < -2.5 and p.distance_to(c) > 30.0 and _libera_via(o, p): cand.append([p, absf(p.distance_to(c) - rag)])
		if cand.size() >= 3: break
	if cand.is_empty(): var v := (c - o); v.y = 0; cand.append([o + v.normalized() * 48.0, 0.0]); if G.prova: print("[sirene] nessun posto libero al giro ", r, " da ", o)
	cand.sort_custom(func(a, b): return a[1] < b[1]); var giusta: Vector3 = cand[rg.randi() % maxi(mini(cand.size(), 6), 1)][0]; var pos := [giusta]; var dg := giusta - o; var b0 := atan2(dg.z, dg.x); var lu := clampf(dg.length(), 55.0, 85.0)
	for s in [1, -1, 1, -1, 1, -1]:
		if pos.size() >= 3: break
		for k in 14: var a: float = b0 + s * (0.62 + k * 0.11) + (0.3 if pos.size() == 2 else 0.0); var p := o + Vector3(cos(a), 0, sin(a)) * lu; if G.alt(p.x, p.z) < -2.0 and _libera_via(o, p) and pos.all(func(q): return (q - o).normalized().dot((p - o).normalized()) < 0.86): pos.append(p); break
	var col := [Color(0.45, 0.95, 1.0), Color(1.0, 0.72, 0.55), Color(0.78, 0.62, 1.0)]; var mi := [0, 1, 2]; for k in 3: var z := rg.randi_range(0, 2); var t: int = mi[k]; mi[k] = mi[z]; mi[z] = t
	for k in pos.size():
		var v: Array = Testi3.VOCI[r][k]; var n := _sirena(pos[k], col[mi[k]]); var ve: Vector3 = o - pos[k]; n.rotation.y = atan2(ve.x, ve.z); var al := MeshInstance3D.new(); al.mesh = Fx.quad(Fx.mat(0, 2.6, "", col[mi[k]]), 9.0); al.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(al); al.position.y = 3.0; _sir.voci.append([n, v[0], v[1], al])
	_punti = [] if not G.prova else [giusta]; _punti = _punti if G.prova else pos.map(func(p): return p + Vector3(0, 3, 0)).slice(0, 0); tappe[i][2] = "Segui la voce che dice la verità"; tot = 3; cont = r; G.ui.obiettivo(tappe[i][2] + _conta())
func _arrivato(q: Array) -> void:
	if q[2]:
		G.suono.fai("s_sigillo", -2, 1.2 + _sir.giro * 0.12); Fx.scoppio(G.magia, q[0].global_position + Vector3(0, 2, 0), Color(0.5, 1.0, 1.0), 3.0); _sir.ini = [G.barca.global_position, G.barca.rotta]
		if _sir.giro < 2: _canta(_sir.giro + 1)
		else: _zitte(); _f3 = 3; cont = 3; G.ui.obiettivo(tappe[i][2] + _conta()); _le_tre()
		return
	_f3 = 2; G.pg.fermo = true; G.suono.qui("s_sirena", q[0].global_position, 8, 0.6, 40); G.ui.diario(Testi3.VOCI_NO[_sir.giro % 3]); await G.ui.dissolvi(1.0, 0.7 if not G.prova else 0.02); if attuale() != "sirene3": return
	G.barca.appari(_sir.ini[0], _sir.ini[1]); G.pg.yaw = G.barca.rotta + PI; G.barca.scafo = maxf(G.barca.scafo - 12.0, 20.0); _canta(_sir.giro); await get_tree().create_timer(0.4 if not G.prova else 0.02).timeout; await G.ui.dissolvi(0.0, 0.9 if not G.prova else 0.02); G.pg.fermo = false; _f3 = 1
func _le_tre() -> void:
	## le tre sirene, senza trucchi
	var c := P("sirene"); G.cielo.nebbia_mira = 0.6; var col := [Color(0.45, 0.95, 1.0), Color(1.0, 0.72, 0.55), Color(0.78, 0.62, 1.0)]; var o: Vector3 = G.barca.global_position; var v: Vector3 = c - o; v.y = 0; var a0 := atan2(v.z, v.x); var l := []
	# escono dall'acqua davanti alla barca, dove non c'e' uno scoglio in mezzo
	for k in 24: var a := a0 + (k + 1) / 2 * 0.26 * (1 if k % 2 else -1); if _libera_via(o, o + Vector3(cos(a), 0, sin(a)) * 27.0): a0 = a; break
	for k in 3: var a := a0 + (k - 1) * 0.36; var p := o + Vector3(cos(a), 0, sin(a)) * (27.0 if k == 1 else 25.0); p.y = maxf(G.alt(p.x, p.z), 0.0) + 0.2; var n := _sirena(p, col[k], 0.75); n.rotation.y = atan2(-cos(a), -sin(a)); l.append(n)
	_punti = [l[1]]; _ogni = func(_d):
		if G.pg.modo in ["barca", "piedi"] and G.pg.global_position.distance_to(l[1].global_position) < 38.0 and G.ui.dial.is_empty(): _ogni = Callable(); G.barca.vel = 0.0; _pedaggio()
func _pedaggio() -> void:
	var k := [0]; G.ui.dialogo(null, Testi3.SIRENE_1 + [{"scelte": [["Vi do il mio nome", func(): k[0] = 1], ["Vi do «Nessuno»", func(): k[0] = 2]]}], func():
		G.ui.dialogo.call_deferred(null, (Testi3.SIRENE_MIO if k[0] == 1 else Testi3.SIRENE_NESSUNO) + Testi3.SIRENE_2, func(): G.dati.bolla = true; G.cielo.nebbia_mira = 0.0; dono("Respiro di sirena — sott'acqua non ti manca il fiato"); G.suono.fai("s_nexus", -3, 1.3); avanti()))

# ==================== la citta' sommersa ====================
func t_sotto3() -> void:
	G.dati.bolla = true; tot = 3; G.cielo.limpido = 1.0; var c := P("sommersa")
	for k in 3:
		var n: Node3D = G.luoghi.nodi["campana_a%d" % k]; _punti.append(n); G.magia.bersaglio("ca3%d" % k, "vis", n.global_position + Vector3(0, 0.5, 0), 1.9, func():
			_punti.erase(n); G.suono.qui("s_campana", n.global_position, 8, [0.62, 0.7, 0.8][k], 60); G.magia.onda(n.global_position, Color(0.6, 0.9, 1.0), 14.0); var tw := n.create_tween(); for z in 6: tw.tween_property(n, "rotation:x", 0.7 * pow(0.7, z) * (1 if z % 2 == 0 else -1), 0.45).set_trans(Tween.TRANS_SINE)
			tw.tween_property(n, "rotation:x", 0.0, 0.3); G.ui.diario(Testi3.CAMPANE[k]); conta())
	G.ui.obiettivo(tappe[i][2] + _conta())
	for k in 3: var s := Squalo.new(); G.nemici.add_child(s); G.nemici.vivi.append(s); s.tree_exiting.connect(func(): G.nemici.vivi.erase(s)); s.casa = Vector3(c.x, -4.2, c.z); s.r_giro = 40.0 + k * 15.0; s._a = k * 2.1; s.global_position = s.casa + Vector3(cos(s._a), 0, sin(s._a)) * s.r_giro; _squali.append(s)
	_ogni = func(_d): if G.pg.modo == "barca" and G.barca.global_position.distance_to(c) < 75.0 and absf(G.barca.vel) < 3.0 and G.ui.lab_sugg.modulate.a < 0.05: G.ui.suggerisci("{usa} per tuffarti, poi {scendi} per immergerti", 4.0)
func t_registro3() -> void:
	var n: Node3D = G.luoghi.nodi.registro3; var ca: Node3D = G.luoghi.nodi.campanone; _punti = [n]; G.cielo.limpido = 1.0
	if not _rip:
		G.pg.scossa = 0.5; for z in 3: get_tree().create_timer(0.8 + z * 2.4).timeout.connect(func(): G.suono.qui("s_campanile", ca.global_position, 10, 0.7, 120); G.suono.fai("s_campanile", -8, 0.7); ca.create_tween().tween_property(ca, "rotation:x", 0.35 * (1 if z % 2 == 0 else -1), 0.8).set_trans(Tween.TRANS_SINE))
		G.isole.ritrova("altomare"); G.isole.stato(); G.ui.titolo(Testi3.ALTOMARE[0], Testi3.ALTOMARE[1], 4.0)
	Fx.magia_aria(n, Color(1.0, 0.85, 0.5), 0.7, 14); G.gioco.interagibile("registro3", n, 3.0, "Leggi il registro della campanara", func(): G.gioco.togli_interagibile("registro3"); G.ui.dialogo(null, Testi3.REGISTRO, avanti), 1.0)

# ==================== la bonaccia ====================
func t_bonaccia3() -> void:
	var u := P("ultima"); _punti = [Vector3(u.x, 6, u.z)]; _f3 = 0; _ogni = _ferma
func _ferma(_d: float) -> void:
	var o: Vector3 = G.barca.global_position; var u := P("ultima"); var su: bool = G.pg.modo == "barca"; var du := Vector2(o.x - u.x, o.z - u.z).length(); G.barca.vento_c = 0.0
	if _f3 == 0:
		if not su: _punti = [G.barca]; return
		_f3 = 1; _punti = [Vector3(u.x, 6, u.z)]; if not _rip: G.ui.dialogo(null, Testi3.BONACCIA, Callable())
		# i tentacoli che sbarrano la rotta
		var a := o; a.y = 0; var b := Vector3(u.x, 0, u.z); var v := (b - a); var l := v.length(); var d := v / maxf(l, 1.0); var la := d.cross(Vector3.UP); var n := int(clampf((l - 190.0) / 75.0, 0.0, 7.0))
		for k in n:
			var p := a + d * (90.0 + k * 75.0) + la * (11.0 + (k % 3) * 3.0) * (1 if k % 2 == 0 else -1); if G.alt(p.x, p.z) > -4.0: continue
			var t := Tentacolo.new(); t.fermo = true; t.sc = 1.25; G.nemici.add_child(t); t.vita = 60.0; t.vita_max = 60.0; t.forza = 16.0; t.set_meta("p", p); G.nemici.vivi.append(t); t.tree_exiting.connect(func(): G.nemici.vivi.erase(t)); _ost.append(t)
	for t in _ost: if is_instance_valid(t) and not t.morto and t.stato == "sotto" and (t.get_meta("p") as Vector3).distance_to(Vector3(o.x, 0, o.z)) < 62.0: t.emergi(t.get_meta("p"))
	if not su and G.pg.global_position.distance_to(u) > 120.0: _punti = [G.barca]
	elif su: _punti = [Vector3(u.x, 6, u.z)]
	if du < 118.0 or (not su and G.pg.global_position.distance_to(u) < 95.0): avanti()

# ==================== l'ultima isola ====================
func t_ultima3() -> void:
	tot = 4; var L = G.luoghi.nodi
	for k in Testi3.CAPANNA:
		var n: Node3D = L[k]; _punti.append(n); var a := Fx.magia_aria(n, Color(1.0, 0.86, 0.55), 0.35, 10)
		G.gioco.interagibile("ca_" + k, n, 2.4 if k != "amaca" else 3.4, "Guarda: " + Testi3.CAPANNA[k][0].to_lower(), func():
			G.gioco.togli_interagibile("ca_" + k); _punti.erase(n); if is_instance_valid(a): a.queue_free()
			G.ui.dialogo(null, Testi3.CAPANNA[k][1], func(): cont += 1; G.ui.obiettivo(tappe[i][2] + _conta()); G.suono.fai("s_raccogli", -6); if cont >= 4: _libro_nomi()), 0.2)
	G.ui.obiettivo(tappe[i][2] + _conta())
	if not _rip: _ogni = func(_d): if G.pg.modo == "piedi" and G.pg.global_position.distance_to(P("casa")) < 26.0: _ogni = Callable(); G.ui.diario("La capanna. Pende. Pende tantissimo.")
func _libro_nomi() -> void:
	var n: Node3D = G.luoghi.nodi.libro3; var m := Mats.scena("oggetti/libro"); n.add_child(m); m.scale = Vector3.ONE * 1.3; _punti = [n]; Fx.magia_aria(n, Color(1.0, 0.8, 0.4), 0.5, 18); G.luoghi.luce(n, Vector3(0, 0.4, 0), Color(1, 0.8, 0.5), 1.4, 5.0, true); G.ui.obiettivo("C'è qualcosa sotto il letto"); G.ui.diario("Sotto il letto. Tu nascondi le cose sempre sotto il letto.")
	G.gioco.interagibile("libro3", n, 2.6, "Prendi il libro dei nomi", func(): G.gioco.togli_interagibile("libro3"); m.visible = false; G.ui.dialogo(null, Testi3.LIBRO, func():
		if G.regia.si_puo(): G.pg.fermo = true; await Scene3.muta_arriva(); G.pg.fermo = false
		avanti()), 0.3)

# ==================== la Muta ====================
func _arena() -> Vector3: var u := P("ultima"); return Vector3(u.x + 20.0, 0, u.z - 235.0)
func t_muta3() -> void:
	G.cielo.tempesta_mira = 0.62; G.mare.forza_mira = 1.25; G.suono.forzato = "muta"; G.barca.vento_c = 1.0; var a := _arena(); muta = Muta.new(); muta.scena = "tappa"; G.nemici.add_child(muta); G.nemici.vivi.append(muta); var mm := muta; muta.tree_exiting.connect(func(): G.nemici.vivi.erase(mm)); muta.finito = _domata; muta.centro = a; muta.global_position = a
	G.barca.ripara(); G.barca.naufrago = _ripescato; _f3 = 0; var u := P("ultima"); if G.barca.global_position.distance_to(u) > 190.0 or G.alt(G.barca.global_position.x, G.barca.global_position.z) > -0.3: G.barca.appari(_attracco(u, a), 0.0)
	if not _rip: G.ui.dialogo(null, Testi3.MUTA_INIZIO, Callable())
	_punti = [G.barca]; G.ui.obiettivo("In barca, presto!"); _ogni = _scontro
func _attracco(u: Vector3, verso: Vector3) -> Vector3:
	var d := (verso - u); d.y = 0; d = d.normalized(); var p := u
	for k in 70: p = u + d * (k * 2.0); if G.alt(p.x, p.z) < -1.6: break
	return p + d * 3.0
func _scontro(_d: float) -> void:
	G.cielo.tempesta_mira = 0.62; G.mare.forza_mira = 1.25; if _f3 == 0:
		if G.pg.modo == "barca": _f3 = 1; muta.inizia(_arena()); G.ui.obiettivo("La Muta"); G.ui.rivale = {"nome": "La Muta", "vita": func(): return muta.vita / muta.vita_max if is_instance_valid(muta) else 0.0, "col": Color(0.25, 0.75, 0.95), "sotto": "il mare rimasto senza nome"}
		return
	if not is_instance_valid(muta): return
	var t: Array = muta.tent.filter(func(x): return is_instance_valid(x) and not x.morto and x.su > 0.6); _punti = [G.barca] if G.pg.modo != "barca" else (t if muta.stato == "tentacoli" else [muta.testa])
func _ripescato() -> void:
	## la barca si e' spezzata: Marea ti tira su. Con la stessa canna.
	if _f3 == 9: return
	_f3 = 9; G.pg.fermo = true; G.suono.fai("s_tuffo", 0, 0.6); await G.ui.dissolvi(1.0, 0.8 if not G.prova else 0.02); if attuale() != "muta3": return
	muta.ricomincia(); G.barca.ripara(); G.barca.appari(_attracco(P("ultima"), _arena()), PI); G.pg.vita = G.pg.vita_max; G.pg.mana = G.pg.mana_max; G.pg.modo = "piedi"; G.barca.sali(); if not G.prova: await get_tree().create_timer(0.8).timeout
	G.ui.dissolvi(0.0, 1.0 if not G.prova else 0.02); G.pg.fermo = false; _f3 = 1; G.ui.fumetto("Marea", ["Due volte ti ho ripescato. DUE. Con la stessa canna!", "Ho rimesso insieme la barca con lo spago. Vedi di non farci caso.", "Ancora?! Va bene. ANCORA."][randi() % 3], 4.0)
func svenuto() -> void:
	if not alle_isole(): super(); return
	if attuale() == "muta3" and is_instance_valid(muta): _f3 = 1; _ripescato()
func riprova() -> void: if not alle_isole(): super()
func _domata() -> void:
	G.ui.rivale = {}; G.barca.naufrago = Callable(); G.suono.combatti = 0.0; G.suono.forzato = "isole"; G.cielo.tempesta_mira = 0.0; _ogni = Callable(); G.ui.diario(Testi3.DIARIO.nome3); await get_tree().create_timer(6.0 if not G.prova else 0.1).timeout
	if attuale() == "muta3": avanti()

func t_nome3() -> void:
	## sulla spiaggia, la Muta davanti, Marea accanto
	while G.gioco._in: await get_tree().process_frame
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 1.2 if not G.prova else 0.02); if attuale() != "nome3": return
	G.nemici.svuota("tappa"); var u := P("ultima"); var a := _arena(); var ri := _attracco(u, a); var v := (a - u); v.y = 0; v = v.normalized(); var s := ri - v * 9.0
	for z in 20:
		if G.alt(s.x, s.z) > 0.5: break
		s -= v * 1.5
	muta = Muta.new(); G.magia.add_child(muta); muta.centro = a; muta.global_position = a; muta.stato = "fine"; muta.y = 12.5; muta.calma = 1.0; roba.tree_exiting.connect(func(): if is_instance_valid(muta): muta.queue_free())
	if G.pg.modo == "barca": G.pg.modo = "piedi"
	G.barca.appari(ri + v.cross(Vector3.UP) * 12.0 + v * 3.0, atan2(v.x, v.z)); G.cielo.ora = 18.2; G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0; G.gioco._posa(Vector3(s.x, G.alt(s.x, s.z) + 0.1, s.z), atan2(-v.x, -v.z)); var la := v.cross(Vector3.UP); var pm := s + v * 1.4 + la * 2.1; _togli("marea"); persona("marea", "Marea", "marea", pm, rad_to_deg(atan2(v.x, v.z)), {"tono": 1.12, "frasi": Testi3.MAREA_DOPO})
	for q in 4: await get_tree().process_frame
	G.pg.fermo = false; G.ui.dissolvi(0.0, 1.8 if not G.prova else 0.02); var k := [0]
	incontro("marea", Testi3.MAREA_3 + [{"scelte": [["Glielo dico", func(): k[0] = 0], ["Non ci riesco", func(): k[0] = 1]]}], func(): G.ui.dialogo.call_deferred(npc.marea, (Testi3.NOME_DICO if k[0] == 0 else Testi3.NOME_TACCIO) + Testi3.MAREA_4, _grido))
func _grido() -> void:
	G.pg.fermo = true; G.suono.fai("s_marea", 4)
	if G.regia.si_puo(): await Scene3.grido(muta)
	else: G.ui.titolo(Testi3.GRIDO, "", 2.0); if is_instance_valid(muta): muta.create_tween().tween_property(muta, "position:y", -60.0, 4.0 if not G.prova else 0.1); await get_tree().create_timer(4.0 if not G.prova else 0.15).timeout
	if is_instance_valid(muta): muta.queue_free()
	G.isole.risveglio(); G.pg.fermo = false; G.ui.dialogo(npc.marea, Testi3.NOME_DOPO, func(): G.ui.chiedi_nome.call_deferred(_battezza, "L'erba si piega tutta insieme. Il vento, per la prima volta, aspetta.", Testi3.NOME_ISOLA, "Ecco il suo nome", "Scrivi il nome dell'isola", "Isola"))
func _battezza(n: String) -> void:
	G.dati.nome_isola = n; G.isole.ritrova("ultima"); G.isole.stato(); G.pg.fermo = false; G.suono.fai("s_campana", 0, 0.7); G.suono.fai("m_j_incantesimo", -5, 0.8); G.ui.titolo(n, "L'ultima isola", 4.0); G.magia.onda(G.pg.global_position + Vector3.UP, Color(1.0, 0.85, 0.5), 30.0)
	G.ui.dialogo(npc.marea, Testi3.NOME_BELLO.map(func(r): return [r[0], r[1] % n] if (r[1] as String).contains("%s") else r), avanti)

# ==================== la festa ====================
func t_festa3() -> void:
	while G.gioco._in: await get_tree().process_frame
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 1.4 if not G.prova else 0.02); if attuale() != "festa3": return
	G.isole.ritrova("ancora"); G.cielo.ora = 21.2; G.cielo.nebbia_mira = 0.0; G.isole.stato(); var c := P("piazza"); var f := P("faro"); G.barca.appari(Vector3(P("molo").x + 5.5, 0, P("molo").z + 14), PI); if G.pg.modo == "barca": G.pg.modo = "piedi"
	for id in npc.keys(): _togli(id)
	_scena_isole(); _invitati(c); G.isole.addobba(roba, c); G.gioco._posa(Vector3(c.x, G.alt(c.x, c.z + 22) + 0.1, c.z + 22), 0.0); G.suono.forzato = "festa3"; for q in 5: await get_tree().process_frame
	G.pg.fermo = false; G.ui.dissolvi(0.0, 2.0 if not G.prova else 0.02); G.ui.titolo("Ancora", "La festa dei nomi", 3.4); incontro("marea", Testi3.MAREA_5, _finale3)
func _invitati(c: Vector3) -> void:
	var l := [["aurelio", "Aurelio Altomare", "aurelio", 0.78, 1.04, -9.0, 1.0, 100, "fermo2"], ["tobia", "Tobia", "tobia", 0.82, 1.0, 8.5, 0.0, 250, "fermo"], ["nico", "Nico", "nico", 1.45, 0.80, -1.6, -7.4, 10, "balla"], ["viola", "Viola", "viola", 1.28, 0.94, 0.6, -7.8, -10, "applaude"], ["brezza", "Capitana Brezza", "brezza", 1.25, 1.0, 10.5, 8.0, 230, "fermo"], ["olmo", "Mastro Olmo", "olmo", 0.75, 1.0, 12.0, 6.4, 250, "fermo"], ["eudora", "Preside Eudora", "eudora", 1.08, 1.0, -9.6, -3.2, 80, "fermo"], ["gildo", "Gildo, suonatore", "gildo", 1.0, 1.0, 3.6, -9.8, -20, "suona"]]
	for q in l: persona(q[0], q[1], q[2], Vector3(c.x + q[5], 0, c.z + q[6]), q[7], {"tono": q[3], "scala": q[4], "frasi": ["…"], "gesto": q[8]})
	npc.ampolla.queue_free(); persona("ampolla", "Mastra Ampolla", "ampolla", Vector3(c.x + 9.6, 0, c.z - 5.0), 290, {"tono": 1.3, "frasi": ["…"]}); if npc.has("ostro"): npc.ostro.queue_free()
	persona("ostro", "Comandante Ostro", "ostro", Vector3(P("molo").x + 1.0, 0, P("molo").z - 1.0), 180, {"tono": 0.68, "frasi": ["…"], "gesto": "saluta"})
	npc.isolano1.piazza(Vector3(c.x + 3.0, 0, c.z + 3.4), 200, INF); npc.bimba.piazza(Vector3(c.x - 3.4, 0, c.z - 5.8), 40, INF); npc.isolano2.piazza(Vector3(c.x - 6.0, 0, c.z + 6.4), 130, INF)
	for id in Testi3.FESTA:
		if not npc.has(id): continue
		var n: Node3D = npc[id]; n.set_meta("dialogo", func():
			n.remove_meta("dialogo"); G.ui.dialogo(n, Testi3.FESTA[id], Callable()); n.frasi = (Testi3.FESTA[id] as Array).filter(func(t): return t is String))
func _finale3() -> void:
	G.pg.fermo = true; G.suono.forzato = "finale3"
	if G.regia.si_puo(): await Scene3.finale_terzo(); G.pg.fermo = true; G.ui.titolo(Testi3.FINALE[-1], "Il mare ha di nuovo un nome", 3.4); await get_tree().create_timer(5.0).timeout
	else: for r in (Testi3.FINALE if not G.prova else []):
		if r != Testi3.FINALE[-1]: await G.gioco._narra(r, 5.6)
		else: G.ui.titolo(r, "Il mare ha di nuovo un nome", 3.4); await get_tree().create_timer(5.6).timeout
	G.pg.fermo = false; G.dati.finito3 = true; if int(G.opz.get("difficolta", 1)) == 2: G.dati.duro = true
	G.suono.forzato = ""; G.ui.diario(Testi3.FINALE_DIARIO); avanti()

# ==================== dopo ====================
func t_libero() -> void:
	if not alle_isole(): super(); return
	for id in npc.keys(): _togli(id)
	_scena_isole(); npc.marea.set_meta("fisso", _bottiglie); G.isole.stato()
func _bottiglie() -> void:
	if (G.dati.get("bottiglie3", []) as Array).size() >= 10 and not G.dati.has("bott_fine"): G.dati.bott_fine = 1; G.ui.dialogo(npc.marea, Testi3.BOTTIGLIE_FINE, func(): G.pg.vita_max += 20.0; G.dati.vita_max = G.pg.vita_max; dono("Un caffè. Cattivissimo — +20 vita")); return
	npc.marea.borbotta()
func _chiacchiera(n: Node3D) -> void:
	if alle_isole() and G.incarichi.parla(n.id): return
	super(n)

func rotte() -> Dictionary:
	## dove finisce la mappa comincia un'altra rotta: {p, testo, mappa, righe} oppure vuoto
	if attuale() != "libero" or libro() < 3: return {}
	if alle_isole(): return {"p": Vector3(0, 2, -1905), "nome": "Brumaria", "mappa": "brumaria", "righe": Testi3.RITORNO}
	return {"p": P("arrivo") + Vector3(0, 2, 60), "nome": "le isole", "mappa": "arcipelago", "righe": Testi3.ANDATA}
