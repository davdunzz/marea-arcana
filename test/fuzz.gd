extends Node
## Migliaia di prove casuali: input a caso in punti a caso, su entrambe le mappe.  -- mappa=isola prove=500 seme=1
const G = preload("res://game/g.gd")
const Testi = preload("res://game/testi.gd")
var opz := {"mappa": "brumaria", "prove": "400", "seme": "1"}
var g: Node
var err := {}
var fatte := 0
func male(s: String) -> void:
	err[s.get_slice("|", 0)] = int(err.get(s.get_slice("|", 0), 0)) + 1
	if err[s.get_slice("|", 0)] <= 4: print("PROBLEMA ", s)
func fr(n: int) -> void:
	for i in n: await get_tree().physics_frame

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	seed(int(opz.seme)); G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; statici()
	if opz.mappa == "scuola": await _scuola(); return
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/%s/mappa.json" % opz.mappa)); var v: Array = d.luoghi[{"isola": "tobia", "brumaria": "portolume", "arcipelago": "piazza"}[opz.mappa]]
	G.dati = {"tappa": "ritorno" if opz.mappa == "isola" else "libero", "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "pos": [v[0] + 5, v[2] + 1, v[1] + 9], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 1, "monete": 20, "ora": 10.0, "cavallo": true}
	if opz.mappa == "brumaria": G.dati.merge({"libro": 2, "sveglio2": true, "sveglio3": true, "punti": [150, 160, 155], "infusi": 3, "volpe": "Brace", "sezione_muta": true, "muro142": true, "salto_fatto": true})
	if opz.mappa == "arcipelago":
		# ogni seme parte da un punto diverso del Libro Terzo
		var tp: String = opz.get("tappa", T3[int(opz.seme) % T3.size()]); var k := T3.find(tp); G.dati.merge({"tappa": tp, "libro": 3, "ponte3": 1, "polena": int(opz.seme) % 3, "infusi": 3, "volpe": "Brace", "canna": 1, "finito2": true, "nomi3": ["ancora", "dondola", "promessa", "vetriola", "altomare", "ultima"].slice(0, [0, 0, 0, 0, 1, 4, 4, 4, 5, 5, 5, 6][k]), "bolla": k >= 6, "inc": {}}, true); if k >= 11: G.dati.nome_isola = "Prova"
	await g._carica_mappa(opz.mappa); g._entra()
	while not g.in_gioco or G.pg.fermo: await fr(1)
	G.barca.appari(_mare(), 0.0)
	var nome_t: String = opz.mappa + (" " + String(G.dati.tappa) if opz.mappa == "arcipelago" else "")
	for k in int(opz.prove): await prova(k)
	print("FUZZ %s: %d prove, %d problemi %s" % [nome_t, fatte, err.size(), err]); get_tree().quit(1 if err.size() else 0)

const T3 := ["luce3", "marea3", "senzanome", "olio3", "tre_isole", "tre_isole", "sirene3", "sotto3", "registro3", "bonaccia3", "ultima3", "libero"]
func statici() -> void:
	## ogni suono, modello e testo citato negli script esiste davvero
	var re := RegEx.new(); re.compile("\"(s_[a-z0-9_]+|m_[a-z_]+|a_[a-z]+|(?:oggetti|creature|personaggi|edifici|natura|alberi|castello)/[A-Za-z0-9_]+)\"(?! *[+%])")
	for f in DirAccess.get_files_at("res://game"):
		if not f.ends_with(".gd"): continue
		for m in re.search_all(FileAccess.get_file_as_string("res://game/" + f)):
			var n := m.get_string(1); fatte += 1
			if n.contains("/"):
				if not ResourceLoader.exists("res://assets/models/" + n + ".glb"): male("modello mancante|" + n + " in " + f)
			elif not ResourceLoader.exists("res://assets/audio/" + n + ".ogg") and not ResourceLoader.exists("res://assets/audio/" + n + ".wav") and not ResourceLoader.exists("res://assets/audio/" + n + ".mp3"): male("suono mancante|" + n + " in " + f)
	for t in G.storia.tappe:
		fatte += 1
		if not G.storia.has_method("t_" + t[0]): male("tappa senza funzione|" + t[0])

func _terra() -> Vector3:
	var m: float = G.mondo.meta * 0.9
	for i in 4000: var p := Vector3(randf_range(-m, m), 0, randf_range(-m, m)); p.y = G.alt(p.x, p.z); if p.y > 0.6 and G.mondo.normale(p.x, p.z).y > 0.6: return p
	return G.luoghi.P.portolume
func _mare() -> Vector3:
	var m: float = G.mondo.meta * 0.9
	for i in 4000: var p := Vector3(randf_range(-m, m), 0, randf_range(-m, m)); if G.alt(p.x, p.z) < -4.0: return p
	return Vector3.ZERO

var _giu := 0
func _controlla(che: String) -> void:
	fatte += 1; var p: Vector3 = G.pg.global_position
	if not p.is_finite(): male("posizione non valida|" + che); G.pg.teletrasporta(_terra(), 0.0); return
	if G.in_scuola(): fatte -= 1; _ctrl_s(che); return      # e' entrato nel castello: valgono le misure di dentro (gradini compresi)
	if G.pg.modo in ["piedi", "scopa"] and p.y < G.alt(p.x, p.z) - 1.0: male("sotto terra|%s %s terreno %.2f" % [che, p, G.alt(p.x, p.z)])
	# chi cade da cinquanta metri va sotto, e poi torna su: e' un guaio solo se ci resta
	_giu = _giu + 1 if G.pg.modo == "acqua" and p.y < -4.0 and not G.pg.immerso else 0; if _giu > 6: male("affonda|%s %s" % [che, p])
	if G.pg.modo == "acqua" and p.y < G.alt(p.x, p.z) - 1.2: male("sotto il fondale|%s %s fondo %.2f" % [che, p, G.alt(p.x, p.z)])
	if G.pg.velocity.length() > 70.0: male("velocita' folle|%s %s" % [che, G.pg.velocity])
	if not G.pg.cam.global_transform.is_finite(): male("camera non valida|" + che)
	var b: Vector3 = G.barca.global_position
	if not b.is_finite() or absf(b.y) > 6.0: male("barca a quota strana|%s %s" % [che, b])
	if G.alt(b.x, b.z) > 0.3: male("barca a terra|%s %s fondale %.2f" % [che, b, G.alt(b.x, b.z)])
	if G.barca.global_basis.y.dot(Vector3.UP) < 0.6: male("barca rovesciata|" + che)
	if G.pg.vita < 0.0 and not G.pg.fermo: male("vita negativa|" + che)
	if G.magia.colpi.size() > 60: male("proiettili che si accumulano|%d" % G.magia.colpi.size())
	if G.nemici.vivi.size() > 25: male("nemici che si accumulano|%d" % G.nemici.vivi.size())

func _calma() -> void:
	var t := 0
	while (G.pg.fermo or not g.in_gioco or not G.ui.dial.is_empty() or G.ui.schermo != null) and t < 1500:
		t += 1
		if G.ui.schermo != null: G.ui.chiudi()
		await fr(1)
	if t >= 1500: male("bloccato|fermo=%s dial=%s schermo=%s" % [G.pg.fermo, G.ui.dial.size(), G.ui.nome_schermo]); G.pg.fermo = false

func prova(k: int) -> void:
	await _calma(); var tipo: String = ["piedi", "piedi", "piedi", "luogo", "luogo", "barca", "scopa", "cavallo", "acqua", "menu", "paese", "paese"][randi() % 12]; if opz.mappa != "brumaria" and tipo == "paese": tipo = "luogo"
	if opz.mappa == "arcipelago" and tipo in ["scopa", "cavallo"]: tipo = ["barca", "sotto"][randi() % 2] if tipo == "cavallo" or not G.isole.ha("ultima") else tipo
	if opz.mappa == "isola" and tipo in ["cavallo"]: tipo = "piedi"
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	G.pg.smonta(); G.pg.modo = "piedi"; G.pg.vita = G.pg.vita_max; var che := "prova %d %s" % [k, tipo]
	if G.in_scuola(): G.scuola.metti_fuori(G.luoghi.P.cancello + Vector3.UP, 0.0); await fr(2)      # la prova di prima e' finita dentro il castello: si esce come fa il gioco
	match tipo:
		"piedi", "scopa", "cavallo": g._posa(_terra() + Vector3(0, 0.3, 0), randf() * TAU)
		"luogo": var P: Array = G.luoghi.P.values(); var p: Vector3 = P[randi() % P.size()] + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30)); p.y = maxf(G.alt(p.x, p.z), 0.0) + 0.5; g._posa(p, randf() * TAU)
		"paese":      # il mondo da toccare e i lavori delle bacheche
			var e: Dictionary = G.vivo.cose[randi() % G.vivo.cose.size()]; var p: Vector3 = e.p + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)); p.y = maxf(G.alt(p.x, p.z), 0.0) + 0.4; g._posa(p, randf() * TAU); G.dati.dispensa = {"zucca": randi() % 5, "mais": randi() % 3}; G.dati.monete = randi() % 9; await fr(8)
			if not G.lavori.bacheche.is_empty() and randf() < 0.5:
				var b: String = G.lavori.bacheche.keys()[randi() % G.lavori.bacheche.size()]; var l: Array = G.lavori.offerte(b)
				if randf() < 0.3: G.lavori._molla()
				elif G.lavori.cor.is_empty(): G.lavori.comincia(l[randi() % l.size()])
			if randf() < 0.25:      # una mappa del tesoro: si va, si scava, si scappa
				G.lavori.nuova_mappa(); var l: Array = G.lavori.mappe()
				if l.size() > 4: G.dati.mappe = l.slice(0, 2); l = G.dati.mappe
				if not l.is_empty():
					var m: Dictionary = l[randi() % l.size()]; g._posa(Vector3(m.p[0], G.alt(m.p[0], m.p[1]) + 0.4, float(m.p[1]) + 1.5), randf() * TAU); await fr(40); var c := "%s %s" % [m.p[0], m.p[1]]
					for z in randi() % 6: if G.lavori._buche.has(c): G.lavori._scava(c); await fr(4)
			for z in 5:
				await fr(6); if G.vivo.qui.is_empty() and not e.has("rb") and e.fare not in ["", "via"] and G.pg.modo == "piedi" and not G.pg.fermo: G.vivo.qui = e; G.vivo._usa()
				if randf() < 0.3: G.vivo.colpito(["ignis", "fulgur", "gelum", "vis"][randi() % 4], e.p)
				if randf() < 0.3: G.vivo.raffica(G.pg.global_position + Vector3.UP, G.pg.guarda(), 11.0, 9.0)
				if randf() < 0.1 and G.lavori._assalto.is_empty() and G.folla.paese != "": G.cielo.ora = 23.0; G.lavori.allarme(G.folla.paese)
		"acqua": g._posa(_mare(), randf() * TAU)
		"sotto":
			G.dati.bolla = randf() < 0.7; var c: Vector3 = [G.luoghi.P.sommersa, G.luoghi.P.campanile, G.luoghi.P.relitto, G.luoghi.P.sirene, G.luoghi.P.tartaruga][randi() % 5]; var p := c + Vector3(randf_range(-110, 110), 0, randf_range(-110, 110)); 
			for z in 60:
				if G.alt(p.x, p.z) < -3.0: break
				p = c + Vector3(randf_range(-160, 160), 0, randf_range(-160, 160))
			var fo: float = G.alt(p.x, p.z); if fo > -3.0: return
			g._posa(Vector3(p.x, randf_range(maxf(fo, -9.0) + 0.6, -1.8), p.z), randf() * TAU)
		"barca": var p := _mare(); g._posa(p + Vector3.UP, 0.0); G.barca.appari(p, randf() * TAU); G.barca.sali()
		"menu":
			for z in 6:
				var w: int = randi() % 11
				match w:
					0: G.ui.mostra_mappa()
					1: G.ui.mostra_diario()
					2: G.ui.menu_pausa()
					3: G.ui.opzioni("pausa")
					4: G.ui.comandi("pausa")
					5: g.negozio("merc"); await fr(2); for b in G.ui.schermo.find_children("*", "Button", true, false): if not b.disabled and randf() < 0.3: b.pressed.emit(); break
					6: g.negozio("emp")
					7: G.ui.mostra_diario(7)
					8: G.ui.mostra_diario(8); await fr(2); for z2 in 3: _premi_a_caso(); await fr(2)
					9: G.rapporto.mostra(G.ui, "pausa")
					10: load("res://game/menu.gd").opzioni(G.ui, "pausa", 3); await fr(2); for c in G.ui.schermo.find_children("*", "CheckButton", true, false): if not c.disabled: c.button_pressed = randf() < 0.5
				await fr(4)
				if G.ui.nome_schermo == "mappa" and randf() < 0.5 and not g.guide.is_empty(): G.dati.guide = [g.guide[randi() % g.guide.size()].id]; G.ui.chiudi(); await g.salta_a(g.guide.filter(func(q): return q.id == G.dati.guide[0])[0])
				if G.ui.schermo: G.ui.chiudi()
			_controlla(che); return
	await fr(3)
	if tipo == "scopa": G.pg.sali_scopa()
	if tipo == "cavallo": G.pg.monta()
	for s in randi_range(4, 9):
		G.pg.auto_mov = Vector2(randf_range(-1, 1), randf_range(-1, 0.4)).normalized(); G.pg.auto_corri = randf() < 0.6; G.pg.yaw += randf_range(-1.2, 1.2); G.pg.pitch = randf_range(-1.0, 0.8); if "auto_scendi" in G.pg: G.pg.auto_scendi = tipo == "sotto" and randf() < 0.5
		if randf() < 0.4: G.pg.auto_salta = true
		if randf() < 0.65: G.pg.mana = 100; G.magia.attesa = 0.0; G.magia.scegli(G.magia.ORDINE[randi() % (8 if tipo != "scopa" else 9)]); G.magia.auto_tieni = randf() < 0.5; G.magia.premi()
		if randf() < 0.15: G.nemici.crea(["silente", "lupo", "ragno", "signore"][randi() % 4], G.pg.global_position + Vector3(randf_range(-9, 9), 1, randf_range(-9, 9)))
		if randf() < 0.05 and not G.pg.fermo and G.ui.dial.is_empty() and G.ui.schermo == null: _pozione()
		if randf() < 0.3: g._cerca(); if not g.vicino.is_empty(): g.usa()
		await fr(randi_range(15, 60)); _controlla(che)
		if randf() < 0.3: G.magia.rilascia()
		if G.pg.fermo: await _calma()
	G.pg.auto_mov = Vector2.ZERO
	if tipo == "barca" and G.pg.modo == "barca": G.barca.scendi(); await fr(20); _controlla(che + " scendi")
	if randf() < 0.05: G.opz["_prova_salva"] = true; g.salva(); var l: Dictionary = g._leggi(); if l.get("tappa", "") != G.dati.tappa: male("salvataggio diverso|")
	G.nemici.svuota()

# ---------- dentro la scuola
const B2 := ["libero", "colazione", "pozioni", "duelli", "biblioteca", "creature", "tracce", "registro", "scala142", "nomi", "statue", "salto", "bracieri2", "libero"]
func _scuola() -> void:
	var tp: String = opz.get("tappa", B2[int(opz.seme) % B2.size()]); var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/brumaria/mappa.json")); var v: Array = d.luoghi.astralba; var k := -1; for i in G.storia.tappe.size(): if G.storia.tappe[i][0] == tp: k = i
	G.dati = {"tappa": tp, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": "brumaria", "pos": [v[0], 92.6, v[1]], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": randi() % 3, "monete": 20, "ora": 10.0, "cavallo": true, "libro": 2, "sveglio2": true, "sveglio3": k > _ind("mattino2"), "punti": [150, 160, 155], "infusi": 3}
	if k > _ind("creature"): G.dati.volpe = "Brace"
	if k > _ind("registro"): G.dati.sezione_muta = true
	if k > _ind("scala142"): G.dati.muro142 = true
	if k > _ind("salto"): G.dati.salto_fatto = true
	await g._carica_mappa("brumaria"); g._entra(); while not g.in_gioco or G.pg.fermo: await fr(1)
	var S = G.scuola; var cripta: bool = k > _ind("scala142"); var st0 := ["scale", "scale", "biblioteca", "pozioni", "duelli", "comune", "studio"] + (["cripta", "cripta"] if cripta else [])
	for q in int(opz.prove):
		await _calma_s(); var st: String = st0[randi() % st0.size()]; var che := "scuola %s %d %s" % [tp, q, st]; if G.pg.modo == "scopa": G.pg.scendi_scopa()
		var l: Vector3
		if st == "cripta": var z: float = [-23.0, -40.0, -61.0, -81.0, -111.0, -125.0, -140.0][randi() % 7]; l = Vector3(randf_range(-1, 1), -60, z)
		else: var nn: Array = S.NODI.keys().filter(func(n): return S.stanza_di(S.NODI[n] + Vector3.UP * 0.5) == st); l = S.NODI[nn[randi() % nn.size()]]
		if S._transito: await fr(60)
		S.metti_dentro(st, l, randf() * TAU); G.pg.vita = G.pg.vita_max; await fr(4)
		for s in randi_range(4, 10):
			G.pg.auto_mov = Vector2(randf_range(-1, 1), randf_range(-1, 0.4)).normalized(); G.pg.auto_corri = randf() < 0.6; G.pg.yaw += randf_range(-1.2, 1.2); G.pg.pitch = randf_range(-1.0, 0.8)
			if randf() < 0.4: G.pg.auto_salta = true
			if randf() < 0.3: G.pg.schiva()
			if randf() < 0.1: G.pg.bevi()
			if randf() < 0.05 and not G.pg.fermo and G.ui.dial.is_empty(): _pozione()
			if randf() < 0.65: G.pg.mana = 100; G.magia.attesa = 0.0; G.magia.scegli(G.magia.ORDINE[randi() % 9]); G.magia.auto_tieni = randf() < 0.5; G.magia.premi()
			if randf() < 0.08: G.nemici.crea(["silente", "cancellatore", "armatura"][randi() % 3], G.pg.global_position + Vector3(randf_range(-4, 4), 0.2, randf_range(-4, 4)))
			if randf() < 0.35: g._cerca(); if not g.vicino.is_empty(): g.usa()
			if randf() < 0.05 and not G.pg.fermo and G.ui.dial.is_empty(): G.ui.mostra_mappa(randf() < 0.3); await fr(3); _premi_a_caso()
			if randf() < 0.05 and not G.pg.fermo and G.ui.dial.is_empty(): G.ui.mostra_diario(G.ui.Diario.pagine().filter(func(q): return q[1] != 9).pick_random()[1]); await fr(3); _premi_a_caso()
			await fr(randi_range(15, 60)); await _ctrl_s(che)
			if randf() < 0.3: G.magia.rilascia()
			if G.pg.fermo: await _calma_s()
		G.pg.auto_mov = Vector2.ZERO
		if randf() < 0.05 and G.in_scuola() and not G.pg.fermo: G.opz["_prova_salva"] = true; g.salva(); var sv: Dictionary = g._leggi(); if sv.get("dentro", "") != S.dentro: male("salvataggio interno diverso|%s %s" % [sv.get("dentro", ""), S.dentro])
		if randf() < 0.02 and not G.pg.fermo: G.pg.colpisci(900.0); await fr(10); await _calma_s(); await _ctrl_s(che + " svenuto")
		if randf() < 0.02 and not G.pg.fermo: g.sblocca(); await fr(80); await _ctrl_s(che + " sbloccato")
		G.nemici.svuota("")
	print("FUZZ scuola %s: %d prove, %d problemi %s" % [tp, fatte, err.size(), err]); get_tree().quit(1 if err.size() else 0)
func _pozione() -> void:
	## una boccetta a caso, o un calderone dove si preme a caso
	var B = G.erbario; var d: Dictionary = B.dati(); for id in B.T.ORDINE: d.erbe[id] = 9
	for p in B.T.POZIONI: d.boccette[p] = 2
	if randf() < 0.6: B.bevi(["vento", "brace", "respiro", "gufo", "scoglio", "gatto", "mare", "fortuna", "piccolo"].pick_random()); return
	if randf() < 0.5: B.calderone()
	else: B.borsa()
	await fr(2); for i in 5: _premi_a_caso(); await fr(2)
func _ind(n: String) -> int:
	for i in G.storia.tappe.size(): if G.storia.tappe[i][0] == n: return i
	return -1
func _premi_a_caso() -> void:
	if G.ui.schermo == null: return
	var b: Array = G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return not x.disabled); if b.is_empty() or randf() < 0.3: G.ui.chiudi(); return
	b[randi() % b.size()].pressed.emit()
func _calma_s() -> void:
	var t := 0
	while (G.pg.fermo or not g.in_gioco or not G.ui.dial.is_empty() or G.ui.schermo != null or G.scuola._transito) and t < 2400:
		t += 1
		if G.ui.schermo != null: G.ui.chiudi()
		await fr(1)
	if t >= 2400: male("bloccato|fermo=%s dial=%s schermo=%s transito=%s dentro=%s" % [G.pg.fermo, G.ui.dial.size(), G.ui.nome_schermo, G.scuola._transito, G.scuola.dentro]); G.pg.fermo = false
func _ctrl_s(che: String) -> void:
	fatte += 1; var S = G.scuola; var p: Vector3 = G.pg.global_position
	if not p.is_finite(): male("posizione non valida|" + che); return
	if G.pg.vita < 0.0 and not G.pg.fermo: male("vita negativa|" + che)
	if G.magia.colpi.size() > 60: male("proiettili che si accumulano|%d" % G.magia.colpi.size())
	if not G.in_scuola():
		if G.pg.modo in ["piedi", "scopa"] and p.y < G.alt(p.x, p.z) - 1.0: male("sotto terra|%s %s" % [che, p])
		return
	var l: Vector3 = S.to_local(p); var pav: float = S.pavimento(p.x, p.z) - S.global_position.y
	if l.y < pav - 1.2 and not (S.dentro == "cripta" and l.z < -84.0 and l.z > -110.0):
		# puo' succedere per un attimo: la rete di sicurezza deve riportarlo su da sola
		var dov := l; await fr(150); if not G.in_scuola() or S._transito or G.pg.fermo: return
		p = G.pg.global_position; l = S.to_local(p); pav = S.pavimento(p.x, p.z) - S.global_position.y; if l.y < pav - 0.6: male("sotto il pavimento|%s %s" % [che, dov.snapped(Vector3.ONE * 0.01)])
	var q: Dictionary = S.STANZE[S.dentro]; if l.x < q.a.x - 3 or l.x > q.b.x + 3 or l.z < q.a.z - 3 or l.z > q.b.z + 3: male("fuori dalla stanza|%s %s %s" % [che, S.dentro, l.snapped(Vector3.ONE * 0.01)])
	if G.pg.modo != "piedi": male("modo strano dentro|%s %s" % [che, G.pg.modo])
	if G.mondo.visible: male("mondo visibile da dentro|" + che)
