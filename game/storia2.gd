extends "res://game/storia.gd"
## Libro Secondo — La notte che manca. Le tappe si aggiungono a quelle del primo libro.
const Testi2 = preload("res://game/testi2.gd")
const Volpe = preload("res://game/volpe.gd")
const Aurelio = preload("res://game/aurelio.gd")
const NpcS = preload("res://game/npc.gd")
const NUOVE := [
	["risveglio2", "brumaria", "Parla con Tommaso, in sala comune", "astralba"],
	["colazione", "brumaria", "Scendi in Sala Grande: la preside ha qualcosa da dire", "astralba"],
	["pozioni", "brumaria", "Lezione di Pozioni, nei sotterranei", "astralba"],
	["nico", "brumaria", "Un bambino ti fissa da mezz'ora. Parlagli", "astralba"],
	["duelli", "brumaria", "Vai nella Sala dei Duelli, a est del Salone", "astralba"],
	["biblioteca", "brumaria", "Vai in biblioteca, al primo piano", "astralba"],
	["volo", "brumaria", "Lezione di Volo, in cortile", "astralba"],
	["creature", "brumaria", "Elio ti aspetta in fondo al cortile", "astralba"],
	["stelle", "brumaria", "Sali alla Torre dell'Astronomia", "astralba"],
	["mattino2", "brumaria", "Nico non c'è. Chiedi a Viola, in Sala Grande", "astralba"],
	["tracce", "brumaria", "Cerca le tracce di Nico", "astralba"],
	["vetusta", "brumaria", "Raggiungi le rovine di Vetusta, nella Valle d'Ambra", "rovine"],
	["viola2", "brumaria", "Porta il calco a Viola, in biblioteca", "astralba"],
	["registro", "brumaria", "Di notte: raggiungi il Registro dei Nomi", "astralba"],
	["eudora2", "brumaria", "Parla con la preside, nel suo studio al secondo piano", "astralba"],
	["scala142", "brumaria", "Sali la scala che non porta da nessuna parte", "astralba"],
	["nomi", "brumaria", "Leggi i nomi nella galleria, con Lux accesa", "astralba"],
	["statue", "brumaria", "Posa i blocchi sui dischi d'oro con Vis", "astralba"],
	["salto", "brumaria", "Attraversa l'abisso", "astralba"],
	["bracieri2", "brumaria", "Accendi i bracieri con Ignis, nell'ordine giusto", "astralba"],
	["porta", "brumaria", "L'Ultima Porta", "astralba"],
	["aurelio", "brumaria", "Raccogli le lettere del Primo Silente", "astralba"],
	["ritorno2", "brumaria", "Nico", "astralba"],
	["festa", "brumaria", "La Festa delle Lanterne, in Sala Grande", "astralba"]]
const BUI := ["registro"]          # tappe di notte
var volpe: Node3D
var boss: Node3D
var _armate: Array = []            # le armature di ronda
var _vis_t := 0.0
var _sal := {"tot": 0.0, "ind": 0.0, "z": 99.0, "giu": true, "no": 0}
var _lastre: Array = []
var _tess: Array = []
var _ultima: Array = []
var _fase := ""

func _elenco() -> void:
	super(); var l: Array = tappe.pop_back().duplicate(); l[2] = "Astralba e Brumaria sono tue: lezioni, duelli, figurine, stelle cadute"; tappe.append_array(NUOVE); tappe.append(l)

func _sproni() -> Array:
	if libro() == 1: return super()
	if attuale() in ["aurelio", "ritorno2", "festa"] or G.lezioni.corso != "": return []
	return Testi2.LIBERO + Testi.LIBERO if attuale() == "libero" else Testi2.SPRONI

func libro() -> int: return 2 if i > indice("finale") else 1
func scuola_aperta() -> bool: return libro() == 2
func C(l: Vector3) -> Vector3: return (G.luoghi.nodi.castello as Node3D).to_global(l)
func Cg(y: float) -> float: return y + (G.luoghi.nodi.castello as Node3D).rotation_degrees.y

func riprendi() -> void:
	if String(G.dati.get("tappa", "")) == "libero" and int(G.dati.get("libro", 1)) < 2: G.dati.tappa = "risveglio2"
	volpe = null; boss = null; _armate.clear(); _lastre.clear(); _tess.clear(); _ultima.clear(); _fase = ""; G.lezioni.corso = ""; super()

func avanti() -> void:
	super()
	if libro() == 2 and Testi2.DIARIO.has(attuale()): var t := attuale(); get_tree().create_timer(1.6).timeout.connect(func(): if attuale() == t: G.ui.diario(Testi2.DIARIO[t]))

func _pulisci() -> void:
	super(); _armate.clear(); _tess.clear(); boss = null
	if G.lezioni.corso != "": G.lezioni.pulisci()
	G.ui.rivale = {}

func meta_attuale() -> Vector3:
	if G.lezioni.corso == "volo": return Vector3.INF
	var m := super()
	if m == Vector3.INF or libro() == 1 or G.scuola == null: return m
	return G.scuola.via(m)

func _allestisci() -> void:
	super()
	if G.mondo.nome == "brumaria" and libro() >= 2: _popola(true)

# ==================== chi sta dove ====================
var _gente := {}
func _chi() -> Dictionary:
	if _gente.is_empty():
		_gente = {"tommaso": ["Tommaso, prefetto", "tommaso", 1.0, 1.0, Testi2.TOMMASO], "eudora": ["Preside Eudora", "eudora", 1.08, 1.0, Testi.EUDORA], "ortica": ["Ortica, Pozioni", "ortica", 1.1, 1.0, Testi2.ORTICA], "nives": ["Maestra Tramontana", "nives", 0.92, 1.03, Testi2.NIVES], "livio": ["Livio Corvara", "livio", 1.05, 1.0, Testi2.LIVIO], "quinto": ["Quinto Sottovoce", "quinto", 0.8, 0.97, Testi2.QUINTO], "brezza": ["Capitana Brezza", "brezza", 1.25, 1.0, Testi2.BREZZA], "elio": ["Elio, Creature", "elio", 0.95, 1.0, Testi2.ELIO], "monaco": ["Fratello Anselmo", "monaco", 0.7, 1.0, Testi2.ANSELMO], "silvano": ["Professor Silvano", "silvano", 0.9, 1.0, Testi2.SILVANO],
			"nico": ["Nico, primo anno", "nico", 1.45, 0.80, Testi2.NICO], "viola": ["Viola, terzo anno", "viola", 1.28, 0.94, Testi2.VIOLA_PRIMA], "fiammetta": ["Fiammetta, secondo anno", "fiammetta", 1.38, 0.88, Testi2.FIAMMETTA], "bianca": ["Bianca, secondo anno", "bianca", 1.32, 0.88, Testi2.BIANCA], "kofi": ["Kofi, quarto anno", "kofi", 1.0, 0.98, Testi2.KOFI], "orso": ["Orso, quinto anno", "orso", 0.75, 1.13, Testi2.ORSO], "aurelio": ["Aurelio Altomare", "aurelio", 0.78, 1.04, Testi2.AURELIO]}
	return _gente

func _togli(id: String) -> void:
	G.gioco.togli_interagibile("npc_" + id)
	if npc.has(id) and is_instance_valid(npc[id]): npc[id].queue_free()
	npc.erase(id)

func _metti(id: String, st: String, l: Vector3, gr: float, o := {}) -> Node3D:
	## st: nome della stanza, oppure "fuori" (coordinate del castello)
	var c: Array = _chi()[id]; var n: Node3D; var q := {"tono": c[2], "scala": c[3], "frasi": o.get("frasi", c[4]), "gesto": o.get("gesto", "fermo")}; _messi[id] = true
	if _resta(id, c[1], st, l, gr, q): return npc[id]
	_togli(id)
	if st == "fuori": var w := C(l); q["y"] = w.y; n = persona(id, c[0], c[1], w, Cg(gr), q)
	else:
		n = G.scuola.abita(id, c[0], c[1], st, l, gr, q); npc[id] = n; G.gioco.interagibile("npc_" + id, n, 2.8, "Parla con " + c[0], func(): _chiacchiera(n), 1.3)
	return n
var _messi := {}                    # chi ha un posto in questo momento della storia
var _folla := []                    # per quale momento sono state create le comparse
func _resta(id: String, modello: String, st: String, l: Vector3, gr: float, q: Dictionary) -> bool:
	## chi e' gia' al suo posto non si rifa' da capo: si rimette in ordine e basta (rifare tutti insieme fermava il gioco per un decimo di secondo)
	var n = npc.get(id)
	if n == null or not is_instance_valid(n) or n.is_queued_for_deletion() or n.modello != modello or n.gesto != q.gesto or n.scala != q.scala or n.stanza != ("" if st == "fuori" else st) or not n.rotta.is_empty() or not n.giro.is_empty() or n.umore != "sereno": return false
	var w: Vector3 = C(l) if st == "fuori" else G.scuola.to_global(l); if n.global_position.distance_to(w) > 0.15 or n.process_mode != Node.PROCESS_MODE_INHERIT: return false
	for k in n.get_meta_list(): n.remove_meta(k)
	n.frasi = q.frasi; n.tono = q.tono; n.segno.visible = false; n.occupato = false; n.piazza(w, Cg(gr) if st == "fuori" else G.scuola.gradi(gr), w.y); if st == "fuori": n.visible = true
	G.gioco.interagibile("npc_" + id, n, 2.8, "Parla con " + n.nome, func(): _chiacchiera(n), 1.3); return true

func _su(id: String, st: String, posto: String, o := {}) -> Node3D: var p: Array = G.scuola.posto(st, posto); return _metti(id, st, Vector3(p[0], p[1], p[2]), p[3], o)

func _chiacchiera(n: Node3D) -> void:
	if n.has_meta("dialogo") and n.id not in ["merc", "emp", "ghianda"]: (n.get_meta("dialogo") as Callable).call()
	elif n.has_meta("fisso") and G.lezioni.corso == "": (n.get_meta("fisso") as Callable).call()
	elif not G.in_scuola() and G.incarichi.parla(n.id): pass
	elif n.has_meta("dialogo"): (n.get_meta("dialogo") as Callable).call()
	else: n.borbotta()

func _fase_ora() -> String:
	if fatta("ritorno2"): return "dopo"
	if attuale() in BUI: return "notte"
	return "cerca" if fatta("stelle") else "giorno"

func _popola(forza := false) -> void:
	## tutti gli abitanti della scuola, secondo il momento della storia
	var f := _fase_ora(); G.scuola.buio = 0.72 if f == "notte" else 0.0; G.scuola.chiudi_porta("studio", not fatta("registro"))
	if f == _fase and not forza: return
	var prima := _fase; _fase = f; var no := f == "notte"; _messi = {}
	if f != prima: for id in _chi(): _togli(id)
	for id in ["st1", "st2", "st3", "st4", "st5", "st6", "st7"]: _togli(id)
	if prima == "":
		G.lezioni.arreda_pozioni(); _ritratti(); _figurine()
	var gen: Array = G.scuola.abitanti.filter(func(n): return is_instance_valid(n) and String(n.id).begins_with("gen")); var folla := [f, int(G.dati.get("casa", 0)), attuale() == "scala142"]; var rifai := folla != _folla or gen.is_empty(); _folla = folla
	if rifai:
		for n in gen: G.gioco.togli_interagibile("npc_" + n.id); n.queue_free()
		for k in 10: _togli("sala%d" % k)
	if no: _metti("fiammetta", "scale", Vector3(-10.2, 7, -2.7), 60); _via_gli_altri(); return
	_metti("eudora", "fuori", Vector3(0, 0.40, -47.3), 0, {"frasi": Testi2.EUDORA_DOPO if f == "dopo" else Testi.EUDORA.slice(0, 2)}); _su("ortica", "pozioni", "ortica"); _metti("nives", "duelli", Vector3(18.6, 0, -3.3), -75); _metti("livio", "duelli", Vector3(17.6, 0, 3.4), -110); _su("quinto", "biblioteca", "bibliotecario"); _metti("brezza", "fuori", Vector3(6.5, 0.05, 27), 200); _metti("elio", "fuori", Vector3(-13, 0.05, 48), 150); _metti("monaco", "fuori", Vector3(-18.4, 60.05, -69.6), 215); _metti("silvano", "scale", Vector3(-11.1, 7, 3.4), 90)
	_metti("tommaso", "scale", Vector3(-3.0, 0, 9.4), 180); _metti("fiammetta", "scale", Vector3(5.4, 0, -4.4), -60); _metti("bianca", "scale", Vector3(-9.9, 14, 9.9), 160); _su("kofi", "comune", "poltrona1", {"gesto": "seduto"}); _su("orso", "duelli", "spaltoa3", {"gesto": "seduto"}); _su("viola", "biblioteca", "lettura1", {"gesto": "seduto", "frasi": Testi2.VIOLA if f == "dopo" else Testi2.VIOLA_PRIMA})
	if f == "giorno": _metti("nico", "scale", Vector3(-6.4, 0, 2.6), 60)
	if f == "dopo":
		_metti("aurelio", "fuori", Vector3(2.0, 0.40, -47.4), 0); _metti("nico", "biblioteca", Vector3(-29.0, 7, 1.9), 200); _quadro_pieno()
	npc.silvano.set_meta("fisso", _silvano); npc.kofi.set_meta("fisso", _kofi); npc.nives.set_meta("fisso", _circolo); npc.brezza.set_meta("fisso", _rivolo); npc.monaco.set_meta("fisso", _ristelle)
	_via_gli_altri(); if rifai: _comparse()

func _via_gli_altri() -> void:
	for id in _chi(): if not _messi.has(id) and npc.has(id): _togli(id)

func _comparse() -> void:
	## studenti senza nome: chi legge, chi mangia, chi cammina per le scale
	var mo := ["st_f1", "st_a1", "st_t1", "st_f2", "st_a2", "st_t2"]; var no := ["Studentessa del Faro", "Studente dell'Abisso", "Studentessa di Tempesta", "Studente del Faro", "Studentessa dell'Abisso", "Studente di Tempesta"]; var k := 0
	var fr := func(j: int) -> Array: return Testi2.STUDENTI + [Testi2.STUDENTI_FARO, Testi2.STUDENTI_ABISSO, Testi2.STUDENTI_TEMPESTA][j % 3]
	var casa := int(G.dati.get("casa", 0)); var seduti := [["biblioteca", "lettura0"], ["biblioteca", "lettura2b"], ["biblioteca", "lettura3"], ["duelli", "spaltob2"], ["duelli", "spaltob5"], ["duelli", "spaltoa5"], ["comune", "studio1"], ["comune", "gioco"], ["comune", "poltrona2"]]
	for s in seduti:
		var j: int = k % 6 if s[0] != "comune" else (casa + 3 * (k % 2)); var p: Array = G.scuola.posto(s[0], s[1]); _generico(k, no[j], mo[j], s[0], Vector3(p[0], p[1], p[2]), p[3], {"gesto": "seduto", "frasi": fr.call(j)}); k += 1
	for q in [[Vector3(-10.85, 15.95, 3.1), 100.0], [Vector3(-10.85, 17.6, -0.4), 80.0]]:
		if attuale() != "scala142": _generico(k, no[k % 6], mo[k % 6], "scale", q[0], q[1], {"gesto": "seduto", "frasi": fr.call(k)})
		k += 1
	for d in ["so", "ne", "s1", "e2", "b3", "p3s", "d7"]:
		var j := k % 6; var n := _generico(k, no[j], mo[j], "scale", G.scuola.NODI[d], 0.0, {"frasi": fr.call(j)}); G.scuola.passante(n, d); k += 1
	# in Sala Grande
	var t := 0
	for q in [[-4.05, -17.4, 1], [-6.35, -18.6, 0], [-4.05, -24.0, 1], [-6.35, -27.2, 0], [4.05, -18.2, 0], [6.35, -20.2, 1], [4.05, -26.0, 0], [6.35, -31.0, 1], [4.05, -33.6, 0], [-6.35, -34.4, 0]]:
		var j := t % 6; var w := C(Vector3(q[0], 0.05, q[1])); persona("sala%d" % t, no[j], mo[j], w, Cg(-90.0 if q[0] in [-4.05, 6.35] else 90.0), {"tono": 1.0 + (t % 5) * 0.1, "y": w.y, "gesto": "seduto" if q[2] == 0 else "seduto_parla", "frasi": fr.call(j), "scala": 0.95}); t += 1

func _generico(k: int, nome: String, mod: String, st: String, l: Vector3, gr: float, o: Dictionary) -> Node3D:
	o["tono"] = 0.95 + (k % 7) * 0.08; o["scala"] = 0.90 + (k % 4) * 0.03; var n: Node3D = G.scuola.abita("gen%d" % k, nome, mod, st, l, gr, o); G.gioco.interagibile("npc_gen%d" % k, n, 2.4, "Parla", func(): _chiacchiera(n), 1.2); return n

# ==================== momenti ====================
func _ora(h: float) -> void: G.cielo.ora = h
func _notte(righe: Array, ora: float, dopo: Callable) -> void:
	## una notte passa: righe sul nero, risveglio nel tuo letto
	while G.gioco._in: await get_tree().process_frame
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 1.4 if not G.prova else 0.02); G.ui.hud.visible = false; G.suono.forzato = "cripta" if righe == Testi2.NOTTE else ""
	for r in (righe if not G.prova else []):
		if r.contains("tre colpi"): for q in 3: get_tree().create_timer(1.2 + q * 0.6).timeout.connect(func(): G.suono.fai("s_pietra", -4, 1.6))
		await G.gioco._narra(r, 4.0)
	_ora(ora); G.suono.forzato = ""; _popola(); var p: Array = G.scuola.posto("comune", "letto1"); G.scuola.metti_dentro("comune", Vector3(p[0] + 1.6, 10.5, p[2] - 0.6), PI * 0.9)
	for q in 4: await get_tree().process_frame
	G.ui.hud.visible = true; G.pg.pitch = 0.9 if not G.prova else 0.0; G.pg.create_tween().tween_property(G.pg, "pitch", 0.0, 2.4).set_trans(Tween.TRANS_SINE); G.pg.fermo = false; dopo.call(); G.ui.dissolvi(0.0, 1.8 if not G.prova else 0.02); G.gioco.salva()

func t_finale() -> void:
	_attiva_specchio(0.3); var s: Node3D = G.luoghi.nodi.specchio; pagina("volatus", s.to_global(Vector3(0, 1.4, 3.4)), func(): G.suono.forzato = ""; G.gioco.finale())

func t_risveglio2() -> void:
	G.dati.libro = 2
	if not G.dati.has("punti"): var p := [148, 155, 151]; p[int(G.dati.get("casa", 0))] = 96; G.dati.punti = p; G.scuola.agg_clessidre(true)
	var via := func():
		_metti("tommaso", "comune", Vector3(1.4, 7, 21.0), 20); incontro("tommaso", Testi2.TOMMASO_1, avanti)
	if G.dati.get("sveglio2", false): _popola(); via.call()
	else: _notte(Testi2.APERTURA, 8.2, func(): G.dati.sveglio2 = true; await Scene.mattina(); via.call(); G.ui.titolo("Libro Secondo", "La notte che manca", 4.0); G.ui.suggerisci("Scendi le scale del soppalco", 6.0))
func t_colazione() -> void: _popola(); _metti("tommaso", "scale", Vector3(-3.0, 0, 9.4), 180); incontro("eudora", Testi2.EUDORA_3, avanti)

func t_pozioni() -> void:
	incontro("ortica", Testi2.ORTICA_3, func(): G.lezioni.pozione("infuso", func(): G.ui.dialogo(npc.ortica, Testi2.ORTICA_4, avanti)); _ogni = _segui_pozione)
func _segui_pozione(_d: float) -> void:
	var m = G.lezioni.meta_pozione()
	if m != null: _punti = [m]
func t_nico() -> void: _metti("nico", "pozioni", Vector3(-24.6, -4, 1.6), -60); incontro("nico", Testi2.NICO_1, avanti)

func t_duelli() -> void:
	_su("nico", "duelli", "spaltob1", {"gesto": "seduto"}); _su("viola", "duelli", "spaltob0", {"gesto": "seduto"}); var f := int(G.dati.get("duelli_f", 0)); var fa := func(k: int): G.dati.duelli_f = k; G.gioco.salva()
	if f == 0: incontro("nives", Testi2.NIVES_1, func(): _punti.clear(); G.lezioni.addestra("schivata", func(): fa.call(1); t_duelli()))
	elif f == 1: incontro("nives", Testi2.NIVES_2, func(): _punti.clear(); G.lezioni.addestra("parata", func(): fa.call(2); t_duelli()))
	else: incontro("livio" if f == 3 else "nives", (Testi2.NIVES_3 + Testi2.LIVIO_1) if f == 2 else [["Livio", "Ancora? Mi piaci. Cioè: mi dai fastidio. In pedana."]], func(): fa.call(3); _duello_livio())
func _duello_livio() -> void:
	_punti.clear(); npc.livio.visible = false; _togli("livio"); G.lezioni.duello(1, "Livio Corvara", "livio", Testi.CASE[2][1], func(ok: bool):
		_metti("livio", "duelli", Vector3(17.6, 0, 3.4), -110)
		if ok: G.scuola.punti(30, "Duelli"); G.ui.dialogo(npc.nives, Testi2.LIVIO_2, avanti)
		else: t_duelli())

func t_biblioteca() -> void:
	_popola(true); incontro("quinto", Testi2.QUINTO_1, func(): G.lezioni.caccia_libri(func(): G.ui.dialogo(npc.quinto, Testi2.QUINTO_2, avanti)); _ogni = func(_d): var m = G.lezioni.meta_libro(); _punti = [m] if m != null else [])

func t_volo() -> void:
	if G.cielo.ora > 17.0 or G.cielo.ora < 8.0: _ora(10.5)
	incontro("brezza", Testi2.BREZZA_2 if int(G.dati.get("volo_persi", 0)) == 0 else ["Rifacciamolo. Il segreto è {corri}. L'altro segreto è non guardare il ciuffo."], func(): _punti.clear(); G.lezioni.volo(_dopo_volo))
func _dopo_volo(ok: bool) -> void:
	if ok: G.ui.dialogo(npc.brezza, Testi2.LIVIO_3, avanti)
	else: t_volo()

func t_creature() -> void:
	if G.cielo.ora < 8.0 or G.cielo.ora > 17.5: _ora(16.0)
	incontro("elio", Testi2.ELIO_2, _volpe_timida)
func _volpe_timida() -> void:
	var v := Volpe.new(); roba.add_child(v); v.tane = [C(Vector3(15, 0.05, 55)), C(Vector3(-16, 0.05, 20)), C(Vector3(17, 0.05, 16)), C(Vector3(-17, 0.05, 57)), C(Vector3(19, 0.05, 36))]; v.global_position = v.tane[0]; _punti = [v]; G.ui.mostra_pannello("La volpe-lanterna", ["Avvicinati quando ti dà la schiena", "Quando appare «!», fermati", "Mai di corsa"], -1, "")
	v.presa = func():
		_punti.clear(); G.ui.togli_pannello(); G.suono.fai("s_stella", -2, 1.2); Fx.scoppio(G.magia, v.global_position + Vector3.UP * 0.6, Color(1, 0.8, 0.45), 1.6); var e: int = v.errori
		G.ui.dialogo(npc.elio, Testi2.ELIO_3 + [{"scelte": Testi2.VOLPE_NOMI.map(func(n): return [n, func(): G.dati.volpe = n])}], func(): G.lezioni.voto("Creature", e, func(): _compagna(); G.ui.notifica("%s ti seguirà" % G.dati.get("volpe", "La volpe")); avanti()); v.queue_free())
func _compagna() -> void:
	if volpe and is_instance_valid(volpe) or not G.dati.has("volpe"): return
	volpe = Volpe.new(); volpe.amica = true; G.magia.add_child(volpe); volpe.global_position = G.pg.global_position + Vector3(1.5, 0, 1.5)

func t_stelle() -> void:
	_ora(21.8); _metti("nico", "fuori", Vector3(-23.6, 60.05, -68.8), 140); _metti("viola", "fuori", Vector3(-25.0, 60.05, -70.0), 120); incontro("monaco", Testi2.ANSELMO_2, func(): G.lezioni.astronomia(func(): G.ui.dialogo(npc.monaco, Testi2.ANSELMO_3, func(): incontro("nico", Testi2.NICO_2, avanti))); _ogni = func(_d): var m = G.lezioni.meta_stella(); _punti = [m] if m != null else _punti)

# ---------- atto secondo
func t_mattino2() -> void:
	var via := func(): _togli("nico"); _metti("viola", "fuori", Vector3(1.6, 0.05, -15.5), 0, {"frasi": []}); incontro("viola", Testi2.VIOLA_1, avanti)
	if G.dati.get("sveglio3", false): _popola(true); via.call()
	else: _notte(Testi2.NOTTE, 8.0, func(): G.dati.sveglio3 = true; via.call())
func t_tracce() -> void:
	_popola(true); tot = 3; var l: Array = G.dati.get("tracce", []); cont = l.size(); G.ui.obiettivo(tappe[i][2] + _conta()); var fatto := func(k: String): var q: Array = G.dati.get("tracce", []); if not q.has(k): q.append(k); G.dati.tracce = q; conta()
	if not l.has("letto"): var p: Vector3 = G.scuola.punto("comune", "letto3"); var n := _segno(p + Vector3(0, 0.4, 0)); G.gioco.interagibile("tr_letto", n, 2.6, "Guarda il letto vuoto", func(): G.gioco.togli_interagibile("tr_letto"); _punti.erase(n); n.queue_free(); G.ui.dialogo(null, Testi2.TRACCE.letto, func(): fatto.call("letto")))
	if not l.has("calderone"): var n := _segno(G.scuola.punto("pozioni", "banco4") + Vector3(0, 1.3, -1.0)); G.gioco.interagibile("tr_cald", n, 2.8, "Leggi l'etichetta", func(): G.gioco.togli_interagibile("tr_cald"); _punti.erase(n); n.queue_free(); G.ui.dialogo(null, Testi2.TRACCE.calderone, func(): fatto.call("calderone")))
	if not l.has("conto"): var t: Node3D = npc.tommaso; t.segno.visible = true; _punti.append(t); t.set_meta("dialogo", func(): t.segno.visible = false; t.remove_meta("dialogo"); _punti.erase(t); G.ui.dialogo(t, Testi2.TRACCE.conto, func(): fatto.call("conto")))
	if cont >= tot: _dopo(0.5)
func _segno(p: Vector3) -> Node3D: var n := Node3D.new(); roba.add_child(n); n.global_position = p; Fx.magia_aria(n, Color(0.75, 0.88, 1.0), 0.5, 18); G.luoghi.luce(n, Vector3.ZERO, Color(0.7, 0.85, 1.0), 0.9, 4.0, true); _punti.append(n); return n

func t_vetusta() -> void:
	_popola(true); tot = 0; G.ui.suggerisci("È lontano: in volo si fa prima. O dalla mappa, se hai svegliato la pietra-guida di Vetusta", 9.0)
	if G.dati.get("vet", false): _colonna()
	else: incontro("arch", Testi2.TULLIO, func(): tot = 4; onda_nemici(["cancellatore", "cancellatore", "cancellatore", "cancellatore"], P("rovine"), 9.0); G.ui.obiettivo("Scaccia i Cancellatori" + _conta()); _ogni = _controlla_nemici.bind(["cancellatore", "cancellatore", "cancellatore", "cancellatore"], "rovine", 9.0))
func k_vetusta() -> void:
	cont += 1; G.ui.obiettivo("Scaccia i Cancellatori" + _conta()); G.suono.fai("s_raccogli", -6)
	if cont >= tot: _ogni = Callable(); G.dati.vet = true; _colonna()
func _colonna() -> void:
	tot = 0; G.ui.obiettivo("Leggi l'incisione sulla colonna"); var r := P("rovine"); var p := Vector3(r.x + 18.0 * cos(TAU * 7 / 12.0), 0, r.z + 15.0 * sin(TAU * 7 / 12.0)); p.y = G.mondo.altezza(p.x, p.z) + 1.4; var n := _segno(p); Fx.colonna(n, Color(0.75, 0.88, 1.0, 0.4), 20.0, 0.4); G.gioco.interagibile("colonna", n, 3.6, "Leggi l'incisione", func(): G.gioco.togli_interagibile("colonna"); _punti.clear(); G.ui.dialogo(null, Testi2.COLONNA, func(): dono("Il calco dell'incisione"); avanti()))
func t_viola2() -> void: _popola(true); incontro("viola", Testi2.VIOLA_2, func(): G.dati.conchiglia = true; dono("La conchiglia di Casa Abisso"); avanti())

func t_registro() -> void:
	_ora(23.2); _popola(true); var dentro := func(): _ronda_via(); _leva()
	if G.dati.get("sezione_muta", false): dentro.call()
	else: incontro("fiammetta", Testi2.FIAMMETTA_1, func(): dentro.call())
func _leva() -> void:
	if not G.dati.get("sezione_muta", false):
		G.ui.obiettivo("Raggiungi la leva senza farti illuminare"); var n := _segno(G.scuola.mondo(Vector3(-44.9, 8.2, -7.6))); G.gioco.interagibile("leva", n, 2.6, "Tira la leva", func(): G.gioco.togli_interagibile("leva"); _punti.clear(); n.queue_free(); G.scuola.apri_griglia(); _leva())
	else:
		G.ui.obiettivo("Leggi il Registro dei Nomi"); var r := _segno(G.scuola.punto("biblioteca", "registro")); var b := Mats.scena("oggetti/libro_ap"); r.add_child(b); b.scale = Vector3.ONE * 2.0; b.rotation_degrees.y = 90 + G.scuola.global_rotation_degrees.y; G.gioco.interagibile("registro", r, 3.0, "Leggi il Registro", func(): G.gioco.togli_interagibile("registro"); _punti.clear(); _armate_via(); G.ui.dialogo(null, Testi2.REGISTRO, func(): G.scuola.buio = 0.0; _ora(8.3); avanti()))
const RONDE := [[Vector3(-20, 7, 2.5), Vector3(-42.5, 7, 2.5), Vector3(-42.5, 7, -2.5), Vector3(-20, 7, -2.5)], [Vector3(-42.5, 7, -6.3), Vector3(-24, 7, -6.3), Vector3(-24, 7, -2.5), Vector3(-42.5, 7, -2.5)]]
func _ronda_via() -> void:
	for k in 2:
		var n := Node3D.new(); roba.add_child(n); var m := Mats.scena("corpi/armatura"); n.add_child(m); m.scale = Vector3.ONE * 1.08
		var an := AnimationPlayer.new(); m.add_child(an); an.add_animation_library("", preload("res://game/pg.gd").libreria()); an.play("cammina", 0.0, 0.85); var l := SpotLight3D.new(); l.light_color = Color(1.0, 0.80, 0.48); l.light_energy = 5.0; l.spot_range = 13.0; l.spot_angle = 27.0; l.shadow_enabled = true; l.position = Vector3(0.35, 1.45, 0.3); l.rotation_degrees = Vector3(-9, 180, 0); m.add_child(l); var g := Mats.scena("oggetti/lanterna"); m.add_child(g); g.position = Vector3(0.38, 1.0, 0.42)
		n.global_position = G.scuola.mondo(RONDE[k][0]); _armate.append({"n": n, "m": m, "k": 0, "r": k, "yaw": 0.0, "p": 0.0, "f": 0.0})
	_ogni = _ronda
func _armate_via() -> void:
	_ogni = Callable()
	for a in _armate: if is_instance_valid(a.n): a.n.queue_free()
	_armate.clear()
func _ronda(dt: float) -> void:
	if not G.in_scuola(): return
	var visto := false; var occhi: Vector3 = G.pg.global_position + Vector3(0, 1.1, 0)
	for a in _armate:
		var n: Node3D = a.n; var pti: Array = RONDE[a.r]; var me: Vector3 = G.scuola.mondo(pti[(a.k + 1) % pti.size()]); var w := me - n.global_position; w.y = 0; a.p -= dt
		if w.length() < 0.3: a.k = (a.k + 1) % pti.size(); a.p = 1.2
		elif a.p <= 0.0: n.global_position += w.normalized() * minf(1.75 * dt, w.length()); a.yaw = lerp_angle(a.yaw, atan2(w.x, w.z), 1.0 - exp(-dt * 3.0)); a.f -= dt; if a.f <= 0.0: a.f = 0.62; G.suono.qui("s_pietra", n.global_position, -10, 2.1, 5)
		a.m.rotation.y = a.yaw; var o := n.global_position + Vector3(0, 1.6, 0); var v := occhi - o; var d := v.length(); var av := Vector3(sin(a.yaw), 0, cos(a.yaw)); n.visible = G.scuola.dentro == "biblioteca"
		if G.scuola.dentro == "biblioteca" and d < (11.0 if not G.magia.luce_on else 16.0) and (Vector3(v.x, 0, v.z).normalized().dot(av) > 0.86 or d < 1.7) and not G.pg.fermo:
			var q := PhysicsRayQueryParameters3D.create(o, occhi, 1); if G.pg.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): visto = true
	_vis_t = clampf(_vis_t + (dt if visto else -dt * 0.8), 0.0, 0.8)
	if visto and _vis_t > 0.1: G.ui.segnala("!", Color(1, 0.7, 0.3))
	if _vis_t >= 0.55: _vis_t = 0.0; _beccato()
func _beccato() -> void:
	G.pg.fermo = true; G.suono.fai("s_campana", -2, 0.7); G.ui.fumetto("Ferruccio", ["Chi va là? Io vado là.", "Orario: notte. Studente: sveglio. Conclusione: no.", "A letto. Con le scarpe tolte."][randi() % 3], 4.0); await G.ui.dissolvi(1.0, 0.6 if not G.prova else 0.02); G.scuola.punti(-5, "passeggiata notturna"); G.pg.teletrasporta(G.scuola.mondo(Vector3(-15.8, 7.05, 0)), G.scuola.global_rotation.y + PI / 2); await get_tree().process_frame; G.pg.fermo = false; G.ui.dissolvi(0.0, 0.6 if not G.prova else 0.02)

func t_eudora2() -> void:
	_popola(true); _su("eudora", "studio", "eudora_studio", {"frasi": Testi.EUDORA.slice(0, 2)}); incontro("eudora", Testi2.EUDORA_4, avanti)

func t_scala142() -> void:
	_popola(true); _sal = {"tot": 0.0, "ind": 0.0, "z": 99.0, "giu": true, "no": 0}; _punti = [G.scuola.mondo(Vector3(-11.2, 14.2, 7.6))]; npc.bianca.frasi = Testi2.BIANCA_1; _ogni = _scala_sale
func _scala_sale(_d: float) -> void:
	if not G.in_scuola() or G.pg.fermo: return
	var l: Vector3 = G.scuola.to_local(G.pg.global_position)
	if l.x > -10.2 or l.x < -12.1 or l.y < 13.8: _sal.z = 99.0; return
	if l.z > 6.4: _sal.tot = 0.0; _sal.ind = 0.0; _sal.giu = true; _sal.z = l.z; return
	if _sal.z < 90.0 and l.z < _sal.z: var dz: float = _sal.z - l.z; var g: Vector3 = G.scuola.global_basis.inverse() * (G.pg.guarda() as Vector3); _sal.tot += dz; if g.z > 0.25: _sal.ind += dz
	_sal.z = l.z
	if l.z < -5.7 and l.y > 19.2 and _sal.giu:
		_sal.giu = false
		if _sal.tot > 5.0 and _sal.ind / _sal.tot > 0.6: _ogni = Callable(); _bussa()
		else: G.ui.diario(Testi2.SCALA_NO[mini(_sal.no, 2)]); _sal.no += 1; G.suono.fai("s_pietra", -6, 0.8); if _sal.no >= 2: G.ui.suggerisci("Scendi, voltati di spalle alla cima e risali all'indietro (S)", 8.0)
func _bussa() -> void:
	for q in 3: get_tree().create_timer(q * 0.5).timeout.connect(func(): G.suono.fai("s_pietra", -2, 1.6); G.pg.scossa = 0.15)
	await get_tree().create_timer(1.8 if not G.prova else 0.1).timeout
	if attuale() == "scala142": _bussa_chiede()
func _bussa_chiede() -> void:
	var r := [0]; G.ui.dialogo(null, Testi2.BUSSA + [{"scelte": [["Nessuno.", func(): r[0] = 1], ["%s." % G.dati.get("nome", "Io"), func(): r[0] = 0], ["(Non rispondere)", func(): r[0] = 0]]}], func():
		if r[0] == 1: G.ui.dialogo(null, Testi2.BUSSA_SI, func(): G.scuola.apri_muro(); avanti())
		else: G.ui.dialogo(null, Testi2.BUSSA_NO, _bussa_chiede))

# ---------- atto terzo
const LASTRE_Z := [-58.5, -78.0, -116.0, -136.0]
func _prepara_cripta() -> void:
	## le lastre che chiudono le sale; quelle gia' superate restano aperte
	if not _lastre.is_empty() and is_instance_valid(_lastre[0]): return
	_lastre.clear(); G.scuola.chiedi("cripta"); var t := ["nomi", "statue", "salto", "bracieri2"]
	for k in 4: var n := Mats.scena("scuola/lastra"); G.scuola.arreda(n, "cripta", Vector3(0, -60, LASTRE_Z[k])); _lastre.append(n); if fatta(t[k]): n.position.y = -56.1; _solido(n, false)
	for s in [-1, 1]: var a := Mats.scena("scuola/ultima_anta"); G.scuola.arreda(a, "cripta", Vector3(-3.0 if s < 0 else 3.0, -59.46, -160.2), 0.0 if s < 0 else 180.0); _ultima.append(a)
	var l := OmniLight3D.new(); l.light_color = Color(0.45, 0.55, 1.0); l.light_energy = 2.0; l.omni_range = 14; G.scuola.arreda(l, "cripta", Vector3(0, -54, -156))
	for k in 4:
		var b := Mats.scena("oggetti/braciere"); var p: Array = G.scuola.posto("cripta", "bracq%d" % k); G.scuola.arreda(b, "cripta", Vector3(p[0], p[1], p[2])); b.name = "bracq%d" % k; if fatta("bracieri2"): _fuoco_casa(b, ORD_BR.find(k))
		if ORD_BR.find(k) < 3: var g: Node3D = G.scuola._gonfalone(ORD_BR.find(k), 0.62); G.scuola.arreda(g, "cripta", Vector3(p[0], -57.0, p[2] + (-0.9 if k != 3 else 0.9)))
const ORD_BR := [0, 1, 2, 3]       # bracq0 Faro, bracq1 Abisso, bracq2 Tempesta, bracq3 nessuna
func _solido(n: Node3D, si: bool) -> void: for b in n.find_children("*", "StaticBody3D", true, false): b.collision_layer = 1 if si else 0
func _apri_lastra(k: int) -> void:
	if k >= _lastre.size() or not is_instance_valid(_lastre[k]): return
	var n: Node3D = _lastre[k]; _solido(n, false); G.suono.qui("s_pietra", n.global_position, 6, 0.6, 30); G.pg.scossa = maxf(G.pg.scossa, 0.4); n.create_tween().tween_property(n, "position:y", -56.1, 2.6).set_trans(Tween.TRANS_SINE)
func _in_cripta(posto: String) -> void:
	## chi riprende da un salvataggio e non e' sotto, ci torna
	_prepara_cripta()
	if G.scuola.dentro not in ["cripta", "muto"] and posto != "": pass
func _conchiglia(chiave: String, righe: Array) -> void:
	if G.dati.get(chiave, false): return
	G.dati[chiave] = true; G.suono.fai("s_vis", -8, 1.6); G.ui.dialogo(null, righe, Callable())
func _loc() -> Vector3: return G.scuola.to_local(G.pg.global_position)

func t_nomi() -> void:
	_popola(true); _prepara_cripta(); tot = 3; var l: Array = G.dati.get("nomi_letti", []); cont = l.size(); G.ui.obiettivo(tappe[i][2] + _conta())
	for k in 3:
		if l.has(k): continue
		var p := Vector3(-2.55 if k % 2 == 0 else 2.55, -58.3, -29.5 - k * 9.0); var n := Node3D.new(); roba.add_child(n); n.global_position = G.scuola.mondo(p); _punti.append(n); var t := Label3D.new(); t.text = Testi2.NOMI_LETTI[k][0]; t.font = load("res://assets/fonts/IMFell.ttf"); t.font_size = 130; t.pixel_size = 0.006; t.modulate = Color(1, 0.82, 0.45, 0.0); t.outline_size = 0; t.no_depth_test = false; n.add_child(t); t.rotation.y = G.scuola.global_rotation.y + (PI / 2 if k % 2 == 0 else -PI / 2); t.name = "t"; Fx.magia_aria(n, Color(1, 0.8, 0.45), 0.35, 8); n.set_meta("k", k)
	if cont >= tot: _apri_lastra(0); _dopo(0.5); return
	_ogni = _leggi_nomi
func _leggi_nomi(_d: float) -> void:
	if G.scuola.dentro != "cripta": return
	_conchiglia("c_nomi", Testi2.CONCH_NOMI); var lu: bool = G.magia.luce_on
	for n in _punti.duplicate():
		if not is_instance_valid(n) or not n is Node3D: continue
		var k: int = n.get_meta("k"); var d: float = n.global_position.distance_to(G.pg.global_position); var t: Label3D = n.get_node("t"); t.modulate.a = G.segui(t.modulate.a, 1.0 if lu and d < 9.0 else 0.0, 3, _d); var id := "nome%d" % k
		if lu and d < 4.0 and not G.gioco.ha_interagibile(id): G.gioco.interagibile(id, n, 3.2, "Leggi ad alta voce", _letto.bind(n, k))
		elif not lu and G.gioco.ha_interagibile(id): G.gioco.togli_interagibile(id)
	if not lu and _t > 7.0: _t = 0.0; G.ui.suggerisci("Troppo buio per leggere: accendi Lux", 4.0)
func _letto(n: Node3D, k: int) -> void:
	G.gioco.togli_interagibile("nome%d" % k); _punti.erase(n); var q: Array = Testi2.NOMI_LETTI[k]; var p := n.global_position; n.queue_free(); Fx.scoppio(G.magia, p, Color(1, 0.82, 0.45), 1.2); G.suono.fai("s_campana", -4, 1.2 + k * 0.15); var l: Array = G.dati.get("nomi_letti", []); l.append(k); G.dati.nomi_letti = l
	G.ui.dialogo(null, [["Tu", "%s." % q[0]], ["Una voce lontana", "Presente. …%s" % q[1]]], func():
		conta(); if cont < tot + 1: onda_nemici(["silente"] if k == 0 else ["silente", "cancellatore"], G.pg.global_position + Vector3(0, 0, 0), 5.0)
		if cont >= tot: _apri_lastra(0))
func t_statue() -> void:
	_popola(); _prepara_cripta(); tot = 2; G.ui.obiettivo(tappe[i][2] + _conta()); var bl := []; var fatti := {}
	for k in 2:
		var b := RigidBody3D.new(); b.mass = 60; b.collision_layer = 1; b.collision_mask = 1 | 2; b.linear_damp = 0.2; b.angular_damp = 0.8; var m := Mats.scena("oggetti/blocco"); b.add_child(m); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(1.3, 1.3, 1.3); c.position.y = 0.0; b.add_child(c); m.position.y = -0.65; roba.add_child(b); b.global_position = G.scuola.mondo(Vector3(-2.6 + k * 5.2, -59.2, -64.5 - k * 2.0)); b.add_to_group("mobili"); bl.append(b); b.set_meta("casa", b.global_position); Fx.magia_aria(b, Color(0.7, 0.45, 1.0), 1.0, 10)
	for k in 2: var q := Fx.cerchio(roba, Color(1.0, 0.8, 0.4), 1.2); q.global_position = G.scuola.punto("cripta", "piastra%d" % k) + Vector3(0, 0.05, 0)
	_ogni = func(_d):
		if G.scuola.dentro != "cripta": return
		if _loc().z < -59.5: _conchiglia("c_statue", Testi2.CONCH_STATUE)
		_punti.clear()
		for k in 2:
			if fatti.has(k): continue
			var c: Vector3 = G.scuola.punto("cripta", "piastra%d" % k); _punti.append(c)
			for b in bl:
				if b.freeze: continue
				if b.global_position.y < c.y - 6.0: b.linear_velocity = Vector3.ZERO; b.global_position = b.get_meta("casa")
				if Vector2(b.global_position.x - c.x, b.global_position.z - c.z).length() < 1.25 and absf(b.global_position.y - c.y) < 2.2:
					fatti[k] = true; if G.magia.preso == b: G.magia.molla()
					b.freeze = true; b.remove_from_group("mobili"); b.create_tween().tween_property(b, "global_transform", Transform3D(G.scuola.global_basis.orthonormalized(), c + Vector3(0, 0.66, 0)), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); G.suono.qui("s_pietra", c, 3); Fx.scoppio(G.magia, c + Vector3.UP, Color(1, 0.8, 0.4), 1.0); conta()
					if fatti.size() == 1:
						G.suono.fai("s_cigolio", 0, 0.6); G.ui.diario("Le armature. LE ARMATURE SI SONO MOSSE.")
						for s in [-1, 1]: var e = G.nemici.crea("armatura", G.scuola.mondo(Vector3(6.6 * s, -59.9, -68)), "guardie"); e.arrabbiato = true
					else: _apri_lastra(1); _punti.clear()
					break

const TESS := [Vector2(0, -87.3), Vector2(1.3, -89.3), Vector2(2.9, -91.0), Vector2(3.6, -93.2), Vector2(2.4, -95.2), Vector2(0.4, -96.6), Vector2(-1.7, -97.8), Vector2(-3.4, -99.4), Vector2(-3.5, -101.6), Vector2(-2.0, -103.4), Vector2(-0.4, -105.2), Vector2(0, -107.2)]
func _ponte_invisibile() -> void:
	_tess.clear()
	for q in TESS:
		var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(2.5, 0.5, 2.5); c.position.y = -0.25; b.add_child(c); roba.add_child(b); b.global_transform = Transform3D(G.scuola.global_basis.orthonormalized(), G.scuola.mondo(Vector3(q.x, -60.0, q.y))); var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(2.35, 0.22, 2.35); m.mesh = x; m.position.y = -0.11; var s := StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_texture = load("res://assets/tex/maiolica_d.webp"); s.uv1_scale = Vector3(0.75, 0.5, 1); s.albedo_color = Color(0.8, 0.85, 1.0, 0.0); s.emission_enabled = true; s.emission = Color(0.55, 0.70, 1.0); s.emission_energy_multiplier = 0.35; m.material_override = Mats.tieni(s); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(m); _tess.append([b, s])
func _mostra_ponte(dt: float) -> void:
	for t in _tess: var d: float = t[0].global_position.distance_to(G.pg.global_position); t[1].albedo_color.a = G.segui(t[1].albedo_color.a, clampf((11.0 - d) / 5.0, 0.0, 0.92) if G.magia.luce_on or fatta("salto") else 0.0, 4, dt); t[1].emission_energy_multiplier = t[1].albedo_color.a * 0.5
func t_salto() -> void:
	_popola(); _prepara_cripta(); _ponte_invisibile(); _punti = [G.scuola.punto("cripta", "salto_b")]
	_ogni = func(dt):
		if G.scuola.dentro != "cripta": return
		_mostra_ponte(dt); var l := _loc()
		if l.z < -80.5: _conchiglia("c_salto", Testi2.CONCH_SALTO)
		if l.z < -108.4 and l.y > -61.0: _ogni = Callable(); G.dati.salto_fatto = true; _apri_lastra(2); avanti()
		elif not G.magia.luce_on and _t > 9.0 and l.z < -80.0: _t = 0.0; G.ui.suggerisci("Il ponte si vede solo alla luce di Lux", 4.0)
func caduto() -> void: G.ui.diario(["Allora il fondo c'è. Buono a sapersi. Non rifacciamolo.", "Lux accesa, passi piccoli. E non guardare me, guarda le mattonelle.", "Ho contato i secondi, mentre cadevamo. Sono sempre tre."][randi() % 3])
func _fuoco_casa(b: Node3D, k: int) -> void: Fx.fuoco(b, Vector3(0, 1.0, 0), 0.9, true, Testi.CASE[k][1] if k < 3 else Color(0.9, 0.95, 1.0)).name = "fuoco"
func t_bracieri2() -> void:
	_popola(); _prepara_cripta(); _ponte_invisibile(); tot = 4; cont = 0; G.ui.obiettivo(tappe[i][2] + _conta()); G.ui.mostra_pannello("Incisa sul pavimento", ["Prima chi resta acceso per gli altri.", "Poi chi ascolta ciò che sta sotto.", "Poi chi non aspetta che smetta.", "Per ultimo, chi una Casa non ce l'ha."], -1, ""); _bracieri_su()
	_ogni = func(dt): _mostra_ponte(dt); if G.ui.pannello and is_instance_valid(G.ui.pannello): G.ui.pannello.visible = G.scuola.dentro == "cripta" and _loc().z < -117.0
func _br(k: int) -> Node3D: return G.scuola.get_node("bracq%d" % k)
func _bracieri_su() -> void:
	_punti.clear()
	for k in 4: var b := _br(k); _punti.append(b); if not b.has_node("fuoco"): G.magia.bersaglio("br%d" % k, "ignis", b.global_position + Vector3(0, 0.9, 0), 1.5, _braciere_acceso.bind(k))
func _braciere_acceso(k: int) -> void:
	var b := _br(k); _fuoco_casa(b, ORD_BR.find(k)); G.suono.qui("s_ignis", b.global_position, 2); _punti.erase(b)
	if ORD_BR.find(k) == cont:
		G.suono.fai("s_campana", -4, 1.0 + cont * 0.15); conta()
		if cont >= tot: G.ui.togli_pannello(); _apri_lastra(3)
	else:
		G.ui.suggerisci("Non in quest'ordine", 3.0); G.suono.fai("s_vuoto", 0, 0.6); await get_tree().create_timer(0.9).timeout
		if attuale() != "bracieri2": return
		cont = 0; G.ui.obiettivo(tappe[i][2] + _conta())
		for q in 4: var x := _br(q).get_node_or_null("fuoco"); if x: x.name = "via"; x.queue_free()
		for q in 4: G.magia.togli_bersaglio("br%d" % q)
		onda_nemici(["silente"], G.scuola.punto("cripta", "bracieri"), 3.0); _bracieri_su()

func t_porta() -> void:
	_popola(); _prepara_cripta(); _ponte_invisibile(); var p: Vector3 = G.scuola.punto("cripta", "ultima_porta"); _punti = [p]; G.gioco.interagibile("ultima", p + Vector3(0, 1.0, 0), 5.0, "Avvicinati alla Porta", func(): G.gioco.togli_interagibile("ultima"); _punti.clear(); G.ui.dialogo(null, Testi2.PORTA_1, func(): G.ui.dialogo(null, Testi2.porta_2(G.dati.get("nome", "Nessuno")), _apri_ultima))); _ogni = _mostra_ponte
func _apri_ultima() -> void:
	G.pg.fermo = true; G.suono.fai("s_pietra", 4, 0.45); G.suono.fai("s_nexus", 0, 0.5); G.pg.scossa = 0.9; Fx.lampo_luce(G.magia, G.scuola.punto("cripta", "ultima_porta") + Vector3(0, 4, 0), Color(0.7, 0.8, 1.0), 12.0, 24.0, 3.0)
	for k in 2: if is_instance_valid(_ultima[k]): _ultima[k].create_tween().tween_property(_ultima[k], "rotation:y", _ultima[k].rotation.y + (1.3 if k == 0 else -1.3), 3.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.6 if not G.prova else 0.1).timeout
	await G.scuola.vai_a("muto", Vector3(0, -200, 22), 0.0, 1.2); avanti()

func _nel_muto() -> void:
	while G.gioco._in: await get_tree().process_frame
	if G.scuola.dentro != "muto": await G.scuola.vai_a("muto", Vector3(0, -200, 22), 0.0)
func t_aurelio() -> void:
	_popola(); _prepara_cripta(); await _nel_muto()
	if attuale() != "aurelio": return
	G.dati.lettere = []; G.magia.muti.clear(); G.suono.forzato = "aurelio"; G.pg.vita = G.pg.vita_max; G.pg.mana = G.pg.mana_max; if int(G.dati.get("infusi", 0)) < 3: G.dati.infusi = 3
	var b := Aurelio.new(); b.centro = G.scuola.mondo(Vector3(0, -200, 0)); G.nemici.add_child(b); b.metti(b.centro + Vector3(0, 0.35, 0)); var ko := int(G.dati.get("aur_ko", 0)); b.vita_max *= maxf(0.55, 1.0 - 0.12 * ko); b.vita = b.vita_max; G.nemici.vivi.append(b); b.tree_exiting.connect(func(): G.nemici.vivi.erase(b)); boss = b; _punti = [b]; b.chiamabile = _chiamalo
	G.ui.rivale = {"nome": "· · · · · · ·", "vita": func(): return b.vita / b.vita_max if is_instance_valid(b) else 0.0, "col": Color(0.52, 0.32, 1.0), "sotto": "Il Primo Silente"}; _ogni = _lettere
	if ko == 0 and G.regia.si_puo(): await Scene.primo_silente(b)
	elif ko == 0 and not G.prova: G.ui.titolo("Il Primo Silente", "", 2.4)
	get_tree().create_timer(2.6 if not G.prova else 0.2).timeout.connect(func(): if is_instance_valid(b): b.comincia())
func _lettere(_d: float) -> void:
	var l: Array = G.dati.get("lettere", []); var s := ""
	for k in 7: s += ("AURELIO"[k] if l.has(k) or l.has(float(k)) else "·") + ("  " if k < 6 else "")
	if not G.ui.rivale.is_empty(): G.ui.rivale.nome = s
	if is_instance_valid(boss): _punti = boss.cadute.map(func(c): return c.n) if not boss.cadute.is_empty() else [boss]
func svenuto() -> void:
	if attuale() == "aurelio": G.dati.aur_ko = int(G.dati.get("aur_ko", 0)) + 1; if is_instance_valid(boss): boss.queue_free()
	if attuale() == "aurelio": G.nemici.svuota("ombre"); _pulisci(); t_aurelio.call_deferred()
	elif libro() == 2 and G.in_scuola(): G.nemici.svuota("guardie")
func riprova() -> void:
	if libro() == 2 and has_method("t_" + attuale()): _pulisci(); call("t_" + attuale())
func _chiamalo() -> void:
	if not is_instance_valid(boss): return
	_punti = [boss]; G.suono.forzato = "cripta"; G.gioco.interagibile("chiama", boss, 5.0, "Chiamalo per nome", func():
		G.gioco.togli_interagibile("chiama"); var r := [false]; G.ui.dialogo(null, Testi2.CHIAMALO + [{"scelte": [["Aurelio.", func(): r[0] = true], ["Silenzio.", Callable()], ["Nessuno.", Callable()]]}], func():
			if r[0]: _nominato()
			else: G.ui.dialogo(null, Testi2.CHIAMALO_NO, func(): G.suono.forzato = "aurelio"; if is_instance_valid(boss): boss.rialzati())), 1.5)
func _nominato() -> void:
	G.pg.fermo = true; _ogni = Callable(); G.ui.rivale = {}; _punti.clear(); var p := boss.global_position; var y: float = boss._yaw; boss.via(); G.magia.onda(p + Vector3.UP * 1.5, Color(1.0, 0.85, 0.55), 30.0); G.suono.fai("s_campanile", 0); G.suono.fai("s_nexus", 0, 0.8); G.suono.forzato = ""; Fx.scoppio(G.magia, p + Vector3.UP * 1.5, Color(1, 0.85, 0.5), 4.0); boss.queue_free(); var l: Vector3 = G.scuola.to_local(p); _metti("aurelio", "muto", Vector3(l.x, -200, l.z), rad_to_deg(y) - G.scuola.global_rotation_degrees.y); await get_tree().create_timer(1.6 if not G.prova else 0.1).timeout
	G.pg.fermo = false; G.dati.aurelio_lib = true; G.ui.dialogo(npc.aurelio, Testi2.AURELIO_1, avanti)
func t_ritorno2() -> void:
	_popola(); await _nel_muto()
	if attuale() != "ritorno2": return
	if not npc.has("aurelio"): _metti("aurelio", "muto", Vector3(0, -200, 6), 0)
	var a: Vector3 = G.scuola.to_local(npc.aurelio.global_position); var g := _loc(); var v := Vector3(g.x - a.x, 0, g.z - a.z).normalized(); var p := a + v.rotated(Vector3.UP, 0.7) * 2.2; _metti("nico", "muto", Vector3(p.x, -200, p.z), rad_to_deg(atan2(v.x, v.z))); Fx.scoppio(G.magia, npc.nico.global_position + Vector3.UP, Color(0.6, 0.95, 0.95), 1.6); G.suono.fai("s_stella", 0); incontro("nico", Testi2.NICO_3, avanti)

# ---------- la festa
func t_festa() -> void:
	while G.gioco._in: await get_tree().process_frame
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 1.2 if not G.prova else 0.02); _ora(20.6); _popola(true); _metti("viola", "fuori", Vector3(-3.0, 0.05, -43.0), 30); _metti("nico", "fuori", Vector3(-1.9, 0.05, -42.2), -40); _metti("livio", "fuori", Vector3(3.3, 0.05, -43.2), -20); _metti("fiammetta", "fuori", Vector3(2.6, 0.05, -41.4), -60); _metti("nives", "fuori", Vector3(5.6, 0.40, -47.6), -10); _metti("quinto", "fuori", Vector3(-5.6, 0.40, -47.6), 10); _metti("ortica", "fuori", Vector3(-3.9, 0.40, -47.9), 5); _metti("elio", "fuori", Vector3(-7.2, 0.05, -36.0), 90); _metti("brezza", "fuori", Vector3(7.2, 0.05, -36.0), -90); _metti("aurelio", "fuori", Vector3(1.9, 0.40, -47.1), -35); _metti("tommaso", "fuori", Vector3(2.4, 0.05, -14.5), 200); _addobba()
	if G.in_scuola(): G.scuola.metti_fuori(C(Vector3(0, 0.3, -11.5)), Cg(0) * PI / 180.0)
	else: G.gioco._posa(C(Vector3(0, 0.3, -11.5)), Cg(0) * PI / 180.0)
	G.suono.forzato = "festa"; for q in 4: await get_tree().process_frame
	G.pg.fermo = false; G.ui.dissolvi(0.0, 2.0 if not G.prova else 0.02); G.ui.titolo("La Festa delle Lanterne", "", 3.0)
	incontro("eudora", Testi2.FESTA_1, func():
		var c := int(G.dati.get("casa", 0)); var p: Array = G.dati.get("punti", [100, 100, 100]); G.scuola.punti(100, "Viola e Nico", 1); G.scuola.punti(150, "«Nessuno»"); var mx := 0; for k in 3: if k != c: mx = maxi(mx, int(p[k]))
		if int(p[c]) <= mx: G.scuola.punti(mx - int(p[c]) + 10, "perché sì")
		G.ui.dialogo(npc.eudora, Testi2.festa_2(Testi.CASE[c][0], G.dati.get("nome", "Nessuno")), _finale2))
var _lant: Array = []
func _addobba() -> void:
	## lanterne di carta che salgono, neve che non bagna, fuochi
	var c: Node3D = G.luoghi.nodi.castello; var rg := RandomNumberGenerator.new(); rg.seed = 12; _lant.clear()
	for k in 46:
		var n := Node3D.new(); roba.add_child(n); var m := MeshInstance3D.new(); var x := CylinderMesh.new(); x.top_radius = 0.20; x.bottom_radius = 0.14; x.height = 0.42; x.radial_segments = 10; m.mesh = x; m.material_override = Mats.piatto([Color(1.0, 0.72, 0.36), Color(1.0, 0.60, 0.42), Color(1.0, 0.82, 0.50)][k % 3], "", 0.8, 0.0, 1.7); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m); var l := Label3D.new(); l.text = Testi2.NOMI[k % Testi2.NOMI.size()]; l.font = load("res://assets/fonts/IMFell.ttf"); l.font_size = 40; l.pixel_size = 0.0035; l.modulate = Color(0.35, 0.12, 0.02); l.outline_size = 0; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.visibility_range_end = 14; n.add_child(l); l.position.z = 0.0; l.no_depth_test = false; l.render_priority = 2; l.position.y = 0.02
		n.global_position = c.to_global(Vector3(rg.randf_range(-7.2, 7.2), rg.randf_range(2.2, 9.0), rg.randf_range(-50, -12))); _lant.append([n, rg.randf() * TAU, n.global_position.y]); if k % 8 == 0: G.luoghi.luce(n, Vector3.ZERO, Color(1.0, 0.70, 0.38), 1.3, 9.0, true, true)
	var p := Fx.emetti(roba, {"pos": Vector3.ZERO, "n": 420, "vita": 9.0, "prima": 9.0, "m": Fx.mat(0, 0.9), "dim": 0.05, "vel": 0.5, "vel2": 0.9, "dir": Vector3.DOWN, "spread": 25, "box": Vector3(8, 0.5, 22), "col": [Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)], "turb": 0.6, "aabb": 40.0}); p.global_transform = Transform3D(c.global_basis.orthonormalized(), c.to_global(Vector3(0, 11.0, -31)))
	_ogni = func(_d): for q in _lant: if is_instance_valid(q[0]): q[0].global_position.y = q[2] + sin(_t * 0.5 + q[1]) * 0.35; q[0].rotation.y = _t * 0.2 + q[1]
func _fuochi() -> void:
	for k in 14: get_tree().create_timer(0.2 + k * 0.55).timeout.connect(func(): var p := C(Vector3(randf_range(-6, 6), randf_range(7, 12), randf_range(-44, -18))); Fx.scoppio(G.magia, p, [Testi.CASE[0][1], Testi.CASE[1][1], Testi.CASE[2][1]][k % 3], 2.4); G.suono.qui("s_scoppio", p, 0, 1.4, 25))
func _finale2() -> void:
	_fuochi(); G.scuola.agg_clessidre(false); await get_tree().create_timer(6.0 if not G.prova else 0.1).timeout
	if attuale() != "festa": return
	G.pg.fermo = true
	if G.regia.si_puo(): await Scene.finale_secondo(); G.pg.fermo = true; G.ui.titolo(Testi2.FINALE[-1], "La notte che mancava è tornata", 3.4); await get_tree().create_timer(5.0).timeout
	else: for r in (Testi2.FINALE if not G.prova else []):
		if r != Testi2.FINALE[-1]: await G.gioco._narra(r, 5.6)
		else: G.ui.titolo(r, "La notte che mancava è tornata", 3.4); await get_tree().create_timer(5.6).timeout
	G.pg.fermo = false; G.dati.finito2 = true; if int(G.opz.get("difficolta", 1)) == 2: G.dati.duro = true
	G.ui.diario(Testi2.FINALE_DIARIO); avanti()

func t_libero() -> void:
	super(); if libro() == 1: return
	_cripta_aperta(); _ogni = _mostra_ponte
func _cripta_aperta() -> void:
	## a storia finita si puo' tornare giu' a leggere i nomi
	_popola(); _prepara_cripta(); _ponte_invisibile(); G.suono.forzato = ""
	for k in 2: if is_instance_valid(_ultima[k]): _ultima[k].rotation.y = (1.3 if k == 0 else PI - 1.3)
	var p: Vector3 = G.scuola.punto("cripta", "ultima_porta"); G.gioco.interagibile("scendi_muto", p + Vector3(0, 1, 0), 5.0, "Scendi a leggere i nomi", func(): _turno())
func _turno() -> void:
	await G.scuola.vai_a("muto", Vector3(0, -200, 12), 0.0, 0.8); G.ui.titolo("Il turno dei nomi", "Leggine uno. Ad alta voce", 2.6); var n := Node3D.new(); roba.add_child(n); n.global_position = G.scuola.mondo(Vector3(0, -200, 0)); var l := Mats.scena("oggetti/leggio"); n.add_child(l); var b := Mats.scena("oggetti/libro_ap"); n.add_child(b); b.position = Vector3(0, 1.2, 0); b.scale = Vector3.ONE * 1.8; Fx.magia_aria(n, Color(1, 0.82, 0.45), 0.8, 14); G.luoghi.luce(n, Vector3(0, 2, 0), Color(1, 0.8, 0.5), 1.8, 10.0, true)
	G.gioco.interagibile("turno", n, 3.0, "Leggi un nome", func():
		var k := int(G.dati.get("turni", 0)); G.dati.turni = k + 1; var q: String = Testi2.NOMI_SERA[k % Testi2.NOMI_SERA.size()]; G.suono.fai("s_campana", -4, 1.0 + (k % 5) * 0.12); G.ui.titolo(q.get_slice(". ", 0), q.substr(q.find(". ") + 2), maxf(3.2, G.voci.di("Narratore", q, null, "scena") - 1.4)); var x := Node3D.new(); G.magia.add_child(x); x.global_position = n.global_position + Vector3(0, 1.6, 0); var m := MeshInstance3D.new(); m.mesh = Fx.quad(Fx.mat(0, 3.0, "", Color(1, 0.8, 0.45)), 0.9); x.add_child(m); Fx.magia_aria(x, Color(1, 0.8, 0.45), 0.3, 12); var t := x.create_tween(); t.tween_property(x, "global_position", x.global_position + Vector3(randf_range(-20, 20), 34, -30), 9.0).set_trans(Tween.TRANS_SINE); t.tween_callback(x.queue_free); G.suono.voce(n.global_position + Vector3(0, 3, -9), 0.8); if k == 9: G.ui.notifica("Dieci nomi letti: il mare, sotto, è più calmo. +10 mana"); G.pg.mana_max += 10; G.dati.mana_max = G.pg.mana_max, 1.0)
	var e := Node3D.new(); roba.add_child(e); e.global_position = G.scuola.mondo(Vector3(0, -198.5, 20)); Fx.vortice(e, Color(0.6, 0.75, 1.0, 0.7), 2.2); G.gioco.interagibile("risali", e, 4.0, "Risali", func(): G.gioco.togli_interagibile("risali"); G.gioco.togli_interagibile("turno"); n.queue_free(); e.queue_free(); G.scuola.vai_a("cripta", Vector3(0, -60, -152), PI))

# ==================== vita di scuola ====================
func _ritratti() -> void:
	for k in 18: var q := "ritratto%d" % k; var p: Vector3 = G.scuola.punto("scale", q); G.gioco.interagibile("rit%d" % k, p - Vector3(0, 1.4, 0), 2.3, "Ascolta il ritratto", func(): G.ui.fumetto("Ritratto", (Testi2.RITRATTI[(k + int(_amb)) % Testi2.RITRATTI.size()] as String).trim_prefix("«").trim_suffix("»"), 4.5); if not G.voci.parla(): G.suono.voce(p, 0.7 + (k % 5) * 0.12))
	var v: Vector3 = G.scuola.mondo(Vector3(0, 7.6, -10.6)); G.gioco.interagibile("quadro", v, 2.6, "Guarda il grande quadro", func(): G.ui.dialogo(null, [["Il quadro", Testi2.QUADRO_PIENO if _fase == "dopo" else Testi2.QUADRO_VUOTO]], Callable()), 2.0)
func _quadro_pieno() -> void:
	if G.scuola.has_node("quadro_pieno"): return
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2.7, 3.4); m.mesh = q; var t := StandardMaterial3D.new(); t.albedo_texture = load("res://assets/tex/quadro_pieno.webp"); t.emission_enabled = true; t.emission_texture = t.albedo_texture; t.emission_energy_multiplier = 0.35; t.roughness = 0.5; m.material_override = t; m.name = "quadro_pieno"; G.scuola.arreda(m, "scale", Vector3(0, 11.0, -11.79))
	# le due tazze, sul tavolo della preside
	var c: Array = G.scuola.posto("studio", "scrivania"); for k in 2: var z := Mats.scena("oggetti/vaso"); z.scale = Vector3.ONE * 0.20; G.scuola.arreda(z, "studio", Vector3(c[0] - 0.25, c[1] + 0.01, c[2] - 0.45 + k * 0.28))

const POSTI_FIG := [["scale", Vector3(9.4, 0.5, 8.6)], ["scale", Vector3(-11.4, 7.6, -11.2)], ["scale", Vector3(11.2, 14.6, 11.2)], ["biblioteca", Vector3(-50.8, 13.0, 3.4)], ["biblioteca", Vector3(-24.2, 8.6, 5.2)], ["biblioteca", Vector3(-15.4, 13.0, -8.0)], ["pozioni", Vector3(-37.2, -3.2, 7.0)], ["pozioni", Vector3(-21.0, -3.4, -8.2)], ["duelli", Vector3(48.6, 0.6, 3.4)], ["duelli", Vector3(15.0, 0.6, -7.2)], ["comune", Vector3(6.6, 11.0, 32.4)], ["studio", Vector3(24.9, 14.8, -4.0)]]
func _figurine() -> void:
	## dodici figurine dei Presidi, nascoste nelle stanze
	for k in 12:
		if _ha_n("figurine", k): continue
		var n := Node3D.new(); G.scuola.arreda(n, POSTI_FIG[k][0], POSTI_FIG[k][1]); var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.26, 0.36); m.mesh = q; var t := StandardMaterial3D.new(); t.albedo_texture = load("res://assets/tex/quadri_d.webp"); t.uv1_scale = Vector3(0.25, 0.5, 1); t.uv1_offset = Vector3((k % 4) * 0.25, ((k / 4) % 2) * 0.5, 0); t.emission_enabled = true; t.emission = Color(0.35, 0.25, 0.10); t.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = t; n.add_child(m); m.create_tween().set_loops().tween_property(m, "rotation:y", TAU, 5.0).from(0.0); Fx.magia_aria(n, Color(1, 0.85, 0.5), 0.3, 8)
		G.gioco.interagibile("fig%d" % k, n, 2.0, "Raccogli la figurina", func():
			G.gioco.togli_interagibile("fig%d" % k); n.queue_free(); var l: Array = G.dati.get("figurine", []); l.append(k); G.dati.figurine = l; G.suono.fai("s_pagina", 0, 1.2); var f: Array = Testi2.FIGURINE[k]; G.ui.titolo(f[0], f[1], 3.4); G.ui.notifica("Figurine dei Presidi: %d su 12" % l.size()); G.scuola.punti(5, "figurina")
			if l.size() == 12: G.pg.mana_max += 20; G.dati.mana_max = G.pg.mana_max; G.ui.notifica("Collezione completa: +20 mana. Bianca non lo deve sapere")
			G.gioco.salva())
func _ha_n(k: String, v: int) -> bool: return (G.dati.get(k, []) as Array).any(func(x): return int(x) == v)

func _silvano() -> void:
	var r := int(G.dati.get("rane", -1)); var n: Node3D = npc.silvano
	if r < 0: G.ui.dialogo(n, Testi2.SILVANO_1, func(): G.dati.rane = 0; G.dati.rane_l = []; _rane(); G.ui.notifica("Le rane di Silvano: 0 su 5"))
	elif r == 5: G.ui.dialogo(n, Testi2.SILVANO_2, func(): G.dati.rane = 6; G.scuola.punti(30, "rane"); G.gioco.monete(25))
	else: G.ui.dialogo(n, [Testi2.SILVANO[randi() % 2], {"scelte": [["Mi interroghi, professore", func(): get_tree().create_timer(0.1).timeout.connect(func(): G.lezioni.interroga(n, Callable()))], ["Un'altra volta", Callable()]]}], Callable())
const POSTI_RANE := [["scale", Vector3(5.2, 0.1, 8.0)], ["biblioteca", Vector3(-38.0, 7.1, -2.7)], ["pozioni", Vector3(-32.0, -3.9, 1.4)], ["duelli", Vector3(47.0, 0.1, 0.0)], ["comune", Vector3(-1.0, 7.1, 25.4)]]
func _rane() -> void:
	if int(G.dati.get("rane", -1)) < 0 or int(G.dati.rane) >= 5: return
	for k in 5:
		if _ha_n("rane_l", k): continue
		var n := Mats.scena("creature/rana"); G.scuola.arreda(n, POSTI_RANE[k][0], POSTI_RANE[k][1], k * 70.0); n.scale = Vector3.ONE * 0.24; var an: Array = n.find_children("*", "AnimationPlayer", true, false); if not an.is_empty(): var a: AnimationPlayer = an[0]; for z in a.get_animation_list(): if String(z).contains("Idle"): a.get_animation(z).loop_mode = Animation.LOOP_LINEAR; a.play(z)
		G.gioco.interagibile("rana%d" % k, n, 2.4, "Prendi la rana (cioè il compito)", func(): G.gioco.togli_interagibile("rana%d" % k); n.queue_free(); var l: Array = G.dati.get("rane_l", []); l.append(k); G.dati.rane_l = l; G.dati.rane = l.size(); G.suono.fai("s_salto", -4, 1.8); G.ui.notifica("Rane di Silvano: %d su 5%s" % [l.size(), "  ·  riportale a lui" if l.size() == 5 else ""]))
func _kofi() -> void:
	var k := int(G.dati.get("lettere_k", -1)); var n: Node3D = npc.kofi
	if not fatta("biblioteca"): n.borbotta(); return
	if k < 0: G.ui.dialogo(n, Testi2.KOFI_1, func(): G.dati.lettere_k = 0; _kofi())
	elif k < 7: G.ui.dialogo(n, [["Tu", Testi2.KOFI_LETTERE[k]]], _kofi_letta.bind(k))
	elif k == 7: G.ui.dialogo(n, Testi2.KOFI_2, func(): G.dati.lettere_k = 8; G.pg.vita_max += 20; G.dati.vita_max = G.pg.vita_max; G.ui.notifica("I guanti rossi: +20 vita"); G.scuola.punti(15, "gentilezza"); G.gioco.salva())
	else: n.borbotta()
func _kofi_letta(k: int) -> void:
	G.dati.lettere_k = k + 1
	if k < 6: G.ui.fumetto("Kofi", ["…Un'altra. Per favore.", "La capra. Sicuro la capra.", "C'È UN CANE?!", "…Non smettere, mamma.", "Non ero grasso. Ero morbido.", "…Ancora una."][k], 3.0)
	get_tree().create_timer(1.6 if not G.prova else 0.1).timeout.connect(_kofi)
func _rivolo() -> void:
	## la gara di volo si puo' rifare: il voto migliora, il ciuffo no
	var n: Node3D = npc.brezza
	if not fatta("volo"): n.borbotta(); return
	G.ui.dialogo(n, ["Un altro giro? Il ragazzo col ciuffo giura che stavolta vola dritto. Il vento non giura niente.", {"scelte": [["In sella", func(): get_tree().create_timer(0.15).timeout.connect(_rivolo_via)], ["Un'altra volta", Callable()]]}], Callable())
func _rivolo_via() -> void:
	if G.cielo.ora > 18.5 or G.cielo.ora < 6.5: _ora(10.5)
	G.lezioni.volo(func(ok: bool): G.ui.fumetto("Capitana Brezza", "Meglio. Di poco. Ma il mare si riempie così, di poco in poco." if ok else "È arrivato prima il ciuffo. Al vento non importa, e nemmeno a me.", 4.5))
func _ristelle() -> void:
	var n: Node3D = npc.monaco
	if not fatta("stelle"): n.borbotta(); return
	G.ui.dialogo(n, ["…Le stelle sono sempre lì. Vuoi rileggerle?", {"scelte": [["Con calma", func(): get_tree().create_timer(0.15).timeout.connect(_ristelle_via)], ["Un'altra sera", Callable()]]}], Callable())
func _ristelle_via() -> void:
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 0.7 if not G.prova else 0.02); _ora(22.0); G.pg.fermo = false; G.ui.dissolvi(0.0, 1.2 if not G.prova else 0.02); G.lezioni.astronomia(Callable())
func _circolo() -> void:
	## il Circolo dei Duelli: sei avversari, uno piu' tosto dell'altro
	var n: Node3D = npc.nives
	if not fatta("duelli"): n.borbotta(); return
	var k := int(G.dati.get("circolo", 0)); var tutti: Array = Testi2.DUELLANTI; if k >= tutti.size(): k = tutti.size() - 1
	var d: Dictionary = tutti[k]; G.ui.dialogo(n, ["Circolo dei Duelli. Prossimo avversario: %s." % d.nome, {"scelte": [["In pedana", func(): get_tree().create_timer(0.15).timeout.connect(_sfida.bind(k))], ["Non oggi", Callable()]]}], Callable())
func _sfida(k: int) -> void:
	var d: Dictionary = Testi2.DUELLANTI[k]; var mod: String = {"st_f2": "bianca"}.get(d.mod, d.mod); G.ui.dialogo(null, [[d.nome, d.frase]], func():
		var in_sala: bool = d.id in ["livio", "nives", "orso"]; if in_sala: _togli(d.id)
		G.lezioni.duello(k + 1 if k > 0 else 0, d.nome, mod, [Testi.CASE[0][1], Testi.CASE[2][1], Testi.CASE[0][1], Testi.CASE[0][1], Testi.CASE[2][1], Color(0.75, 0.88, 1.0)][k], func(ok: bool):
			if in_sala: _popola(true)
			if ok:
				G.ui.dialogo(null, [[d.nome, d.fine]], Callable())
				if k >= int(G.dati.get("circolo", 0)): G.dati.circolo = k + 1; G.scuola.punti(20 if k < 5 else 50, "Circolo dei Duelli"); G.gioco.monete(12 + k * 6); G.gioco.salva()
			else: G.ui.fumetto(d.nome, "Capita. Bevi qualcosa e riprova.", 4.0)))

func _process(dt: float) -> void:
	super(dt)
	if G.gioco == null or not G.gioco.in_gioco or libro() == 1: return
	if attuale() in ["volo", "stelle", "creature", "festa", "colazione"]: G.cielo.tempesta_mira = 0.0; G.cielo.tempesta = minf(G.cielo.tempesta, 0.2); G.cielo.copertura = 0.16 if attuale() == "stelle" else 0.3
	if G.dati.has("volpe") and (volpe == null or not is_instance_valid(volpe)) and attuale() not in ["creature"]: _compagna()
	if G.scuola and not G.scuola.has_meta("rane") and int(G.dati.get("rane", -1)) >= 0: G.scuola.set_meta("rane", true); _rane()
