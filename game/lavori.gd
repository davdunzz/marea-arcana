extends Node3D
## I lavori: ogni paese ha la sua bacheca, e ogni giorno ci sono tre avvisi nuovi. Non finiscono mai. Chi li fa si fa un nome, paese per paese.
## In G.dati.lavori: "fatti" {paese: [giorno, [quali]]}, "fama" {paese: quanti}, "rec" {paese: secondi del giro dei tetti}, "n" quanti in tutto.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Npc = preload("res://game/npc.gd")
const Testi = preload("res://game/testi_lavori.gd")
const TestiV = preload("res://game/testi_vivo.gd")
const PAESI := {"portolume": "Portolume", "colledoro": "Colledoro", "borgosalice": "Borgosalice", "brinalba": "Brinalba", "retequieta": "Retequieta", "ventolana": "Ventolana", "cenerbosco": "Cenerbosco", "ultimalba": "Ultimalba"}
const COL := Color(0.62, 1.0, 0.55)
var cor := {}                      # il lavoro in corso: {paese, tipo, seme, fase, t, pp (dove andare), n, tot, …}
var bacheche := {}                 # paese -> nodo
var roba: Node3D
var _t := 0.0
var _assalto := {}
var _t_ass := 40.0
var _salutati := 0.0
var _pronto := false

func dati() -> Dictionary:
	var d: Dictionary = G.dati.get("lavori", {}); for k in [["fatti", {}], ["fama", {}], ["rec", {}], ["n", 0]]: if not d.has(k[0]): d[k[0]] = k[1]
	G.dati.lavori = d; return d
func giorno() -> int: return int(G.dati.get("giorni", 0))
func fama(p: String) -> int: return int(dati().fama.get(p, 0))
static func grado(n: int) -> int: return Testi.FAMA.filter(func(q): return n >= q[0]).size()
func amico(p: Vector3) -> int:
	## quanto si e' conosciuti nel paese piu' vicino
	var k := paese_di(p); return grado(fama(k)) if k != "" else 0
func paese_di(p: Vector3, oltre := 40.0) -> String:
	if G.folla: for k in G.folla.reti: if Vector2(p.x, p.z).distance_to(G.folla.reti[k].c) < G.folla.reti[k].r + oltre: return k
	return ""

# ---------- le bacheche
func carica() -> void:
	svuota(); _pronto = true; if G.mondo.nome != "brumaria" or G.folla == null or G.folla.reti.is_empty(): return
	for k in PAESI:
		var n: Node3D
		if k == "portolume" and G.luoghi.nodi.has("bacheca") and is_instance_valid(G.luoghi.nodi.bacheca): n = G.luoghi.nodi.bacheca
		else:
			var q := _posto(k); if q.is_empty(): continue
			n = G.incarichi.bacheca(q[0], q[1]); G.gioco.interagibile("bacheca_" + k, n, 3.2, "Leggi la bacheca", leggi.bind(k), 1.4)
		bacheche[k] = n

func _posto(k: String) -> Array:
	## un angolo libero vicino al centro, con la bacheca che guarda la piazza
	var c: Vector2 = G.folla.reti[k].c; var casa := []; for n in G.luoghi.get_children(): if n is Node3D and (n.has_meta("casa") or n.has_meta("cosa")) and Vector2(n.position.x, n.position.z).distance_to(c) < 60.0: casa.append([Vector2(n.position.x, n.position.z), 8.5 if n.has_meta("casa") else 2.6])
	for r in [9.0, 11.0, 13.0, 15.0, 18.0, 21.0, 25.0, 30.0]:
		for i in 24:
			var a := i * TAU / 24.0; var p: Vector2 = c + Vector2(cos(a), sin(a)) * r; if casa.any(func(q): return q[0].distance_to(p) < q[1]): continue
			var y: float = G.alt(p.x, p.y); if y < 1.0 or absf(G.alt(p.x + 1.2, p.y) - G.alt(p.x - 1.2, p.y)) > 0.35: continue
			return [Vector3(p.x, y, p.y), rad_to_deg(atan2(c.x - p.x, c.y - p.y))]
	return []

func svuota() -> void: _fine_lavoro(); cor = {}; _assalto = {}; bacheche.clear(); _pronto = false; _buche.clear()

func offerte(k: String) -> Array:
	## tre avvisi al giorno, sempre gli stessi per tutto il giorno
	var r := RandomNumberGenerator.new(); r.seed = hash("%s %d %s" % [k, giorno(), String(G.dati.get("nome", ""))]); var l := ["pacco", "bestia", "orto", "erbe", "nascondino", "pacco"]
	if G.magia.conosce("ignis"): l.append_array(["lumi", "botti"])
	if G.dati.get("scopa", false) or G.magia.conosce("volatus"): l.append("tetti")
	var out := []; var gia: Array = dati().fatti.get(k, [-1, []])[1] if int(dati().fatti.get(k, [-1, []])[0]) == giorno() else []
	gia = gia.map(func(x): return int(x))
	while out.size() < 3 and not l.is_empty(): var i := r.randi() % l.size(); var t: String = l[i]; l = l.filter(func(x): return x != t); out.append({"k": k, "tipo": t, "seme": r.randi() % 100000, "i": out.size(), "fatto": out.size() in gia})
	return out

func leggi(k: String) -> void:
	if not cor.is_empty():
		if cor.tipo == "orto" and cor.paese == k: _consegna_orto(); return
		if cor.tipo == "erbe" and cor.paese == k: _consegna_erbe(); return
		G.ui.dialogo(null, [["Avviso", "Hai già un lavoro in corso."], {"scelte": [["Lo finisco", Callable()], ["Lascio perdere", func(): _molla()]]}], Callable()); return
	var l := offerte(k).filter(func(q): return not q.fatto); var g := grado(fama(k)); var intesta: String = "Lavori del giorno." if g == 0 else G.Lingua.gia(G.t("Lavori del giorno. A %s il tuo nome vale: %s.") % [PAESI[k], G.t(Testi.FAMA[g - 1][1])])
	if l.is_empty(): G.ui.dialogo(null, [["Avviso", "Per oggi è tutto fatto. Avvisi nuovi a mezzanotte, o dopo un buon riposo su una panca."]], Callable()); return
	var sc := l.map(func(q): return [Testi.NOMI[q.tipo], func(): _proponi.call_deferred(q)]); sc.append(["Un'altra volta", Callable()]); G.ui.dialogo(null, [["Avviso", intesta], {"scelte": sc}], Callable())

func _nome(q: Dictionary) -> String:
	match q.tipo:
		"pacco": return Testi.GENTE[q.seme % Testi.GENTE.size()]
		"bestia": return Testi.BESTIE[Testi.BESTIE.keys()[q.seme % 4]]
		"orto": return Testi.VERDURE[Testi.VERDURE.keys()[q.seme % 3]]
		"erbe": return G.erbario.T.ERBE[ERBE[q.seme % ERBE.size()]].n
	return ""
func _con(t: String, q: Dictionary) -> String: var n := _nome(q); return G.Lingua.gia(G.t(t) % G.t(n)) if t.contains("%s") else t
func _proponi(q: Dictionary) -> void:
	var a: Array = Testi.AVVISI[q.tipo]; var si := [false]
	G.ui.dialogo(null, [["Avviso", _con(a[q.seme / 7 % a.size()], q)], {"scelte": [["Ci penso io", func(): si[0] = true], ["Adesso non posso", Callable()]]}], func(): if si[0]: comincia(q))

# ---------- cominciare, finire
func comincia(q: Dictionary) -> void:
	_fine_lavoro(); roba = Node3D.new(); add_child(roba); cor = {"paese": q.k, "tipo": q.tipo, "seme": q.seme, "i": q.i, "t": 0.0, "pp": [], "n": 0, "tot": 0, "q": q}; var r := RandomNumberGenerator.new(); r.seed = q.seme
	call("_via_" + q.tipo, r); if cor.is_empty(): G.ui.suggerisci("Qualcuno ci ha già pensato", 3.0); return
	G.suono.fai("m_j_missione", -14, 1.3); G.ui.notifica(G.Lingua.gia(G.t("Lavoro: %s") % G.t(Testi.NOMI[q.tipo]))); G.ui.suggerisci(_con(Testi.VIA[q.tipo], q), 6.0)

func _fine_lavoro() -> void:
	for k in ["lavoro", "lavoro1", "lavoro2", "lavoro3"]: G.gioco.togli_interagibile(k)
	if cor.has("lumi"): for e in cor.lumi: G.vivo.lume(e, true)
	if cor.has("bestia") and cor.bestia.has("n") and is_instance_valid(cor.bestia.n): cor.bestia.erase("segue"); cor.bestia.erase("mia"); G.gioco.get_node("fauna").bestie.erase(cor.bestia); cor.bestia.n.queue_free()
	if is_instance_valid(roba): roba.queue_free()
	roba = null
func _molla() -> void: _fine_lavoro(); cor = {}; G.ui.suggerisci("Lavoro lasciato. L'avviso torna in bacheca", 3.0)
func _scaduto() -> void: var t: String = Testi.TARDI.get(cor.tipo, ""); _fine_lavoro(); cor = {}; G.suono.fai("s_soffio", -4, 0.8); if t != "": G.ui.diario(t)

func fatto(extra := 0) -> void:
	## pagamento e buon nome
	var k: String = cor.paese; var q: Dictionary = cor.q; var d := dati(); var l: Array = d.fatti.get(k, [-1, []]); if int(l[0]) != giorno(): l = [giorno(), []]
	l[1].append(int(cor.i)); d.fatti[k] = l; var g0 := grado(fama(k)); d.fama[k] = fama(k) + 1; d.n = int(d.n) + 1; var g1 := grado(fama(k)); _fine_lavoro(); cor = {}
	G.suono.fai("m_j_missione", -8, 1.05); G.ui.titolo(Testi.NOMI[q.tipo], "Lavoro finito", 2.4); G.gioco.monete(int({"pacco": 8, "lumi": 9, "bestia": 10, "orto": 7, "erbe": 12, "botti": 8, "tetti": 10, "nascondino": 9}[q.tipo] * (1.0 + 0.15 * g0)) + extra)
	if g1 > g0: var f: Array = Testi.FAMA[g1 - 1]; await get_tree().create_timer(2.6 if not G.prova else 0.05).timeout; G.ui.titolo(f[1], PAESI[k], 3.0); G.ui.diario(f[2]); G.gioco.monete(15 * g1)
	G.gioco.salva()

func meta() -> Vector3:
	## il punto da seguire: il piu' vicino fra quelli che restano
	if not _assalto.is_empty() and _assalto.get("vivi", []).size() > 0: return _assalto.vivi[0].global_position if is_instance_valid(_assalto.vivi[0]) else Vector3.INF
	if cor.is_empty() or G.pg == null: return Vector3.INF
	var o: Vector3 = G.pg.global_position; var b := Vector3.INF; var m := 1e18
	for p in cor.pp: var v: Vector3 = p if p is Vector3 else (p.global_position if is_instance_valid(p) else Vector3.INF); var d := v.distance_squared_to(o); if d < m: m = d; b = v
	return b

func _centro(k: String) -> Vector3: var c: Vector2 = G.folla.reti[k].c; return Vector3(c.x, G.alt(c.x, c.y), c.y)
func _davanti_bacheca() -> Vector3: var n: Node3D = bacheche[cor.paese]; return n.global_position + n.global_basis.z * 1.5

# ---------- il pacco
func _via_pacco(r: RandomNumberGenerator) -> void:
	var o: Vector3 = _davanti_bacheca(); var lontano := r.randf() < 0.35; var l: Array = G.vivo.cose.filter(func(e): return e.fare == "porta" and (e.p.distance_to(o) > 85.0 and paese_di(e.p, 10.0) == cor.paese if not lontano else e.p.distance_to(o) > 300.0 and paese_di(e.p, 10.0) not in ["", cor.paese] and e.p.distance_to(o) < 900.0))
	if l.is_empty(): l = G.vivo.cose.filter(func(e): return e.fare == "porta" and e.p.distance_to(o) > 45.0 and e.p.distance_to(o) < 260.0)
	if l.is_empty(): cor = {}; return
	var e: Dictionary = l[r.randi() % l.size()]; var d: float = e.p.distance_to(o); cor.pp = [e.p]; cor.tempo = 16.0 + d * 1.45 / (5.0 if d < 300.0 else 6.6); cor.t = cor.tempo; cor.porta = e
	var m := Mats.scena("oggetti/pacco"); G.pg.cam.add_child(m); m.position = Vector3(-0.36, -0.36, -0.62); m.rotation_degrees = Vector3(12, 24, 6); m.scale = Vector3.ONE * 0.42; for x in m.find_children("*", "GeometryInstance3D", true, false): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roba.tree_exiting.connect(func(): if is_instance_valid(m): m.queue_free())
	G.gioco.interagibile("lavoro", e.p, 2.6, "Consegna il pacco", func():
		G.gioco.togli_interagibile("lavoro"); var avanzo := int(cor.t); var chi: String = TestiV.VOCI[absi(hash(e.id)) % TestiV.VOCI.size()]; for k in 3: G.suono.qui("p_legno%d" % (1 + k), e.p, 5, 0.62, 14)
		cor.t = 0.0; cor.pp = []; m.visible = false; await get_tree().create_timer(0.9 if not G.prova else 0.05).timeout
		if cor.is_empty(): return
		G.vivo.dice(chi, Testi.GRAZIE[chi], e.p - Vector3(0, 0.3, 0), "Da dietro la porta", "porta"); fatto(clampi(avanzo / 6, 0, 8)))

# ---------- i lampioni
func _via_lumi(r: RandomNumberGenerator) -> void:
	var c := _centro(cor.paese); var l: Array = G.vivo.cose.filter(func(e): return e.che == "lampione" and not e.has("spento") and paese_di(e.p, 5.0) == cor.paese); if l.size() < 5: cor = {}; return
	var p0: Vector3 = l[r.randi() % l.size()].p; l.sort_custom(func(a, b): return a.p.distance_squared_to(p0) < b.p.distance_squared_to(p0)); l = l.slice(0, 8); for e in l: G.vivo.lume(e, false)
	var giro := 0.0; for i in l.size() - 1: giro += l[i].p.distance_to(l[i + 1].p)
	cor.lumi = l; cor.pp = l.map(func(e): return e.p + Vector3(0, 1.2, 0)); cor.tot = l.size(); cor.tempo = 14.0 + giro / 4.6; cor.n = 0; c = c      # il tempo parte dal primo acceso

# ---------- la bestia scappata
func _via_bestia(r: RandomNumberGenerator) -> void:
	var c := _centro(cor.paese); var R: float = G.folla.reti[cor.paese].r; var t: String = Testi.BESTIE.keys()[int(cor.seme) % 4]; var p := Vector3.INF
	for k in 60:
		var a := r.randf() * TAU; var d := R + r.randf_range(45.0, 135.0); var q := c + Vector3(cos(a), 0, sin(a)) * d; q.y = G.alt(q.x, q.z)
		if q.y > 1.5 and absf(q.y - c.y) < 45.0 and G.mondo.normale(q.x, q.z).y > 0.93 and G.vivo.vicine(q, 6.0).is_empty() and paese_di(q, 8.0) == "": p = q; break
	if p == Vector3.INF: cor = {}; return
	var f = G.gioco.get_node("fauna"); f.bestia(t, p); var b: Dictionary = f.bestie[-1]; b.mia = true; b.att = 2.0; cor.bestia = b; cor.fase = 0; cor.err = Vector3(r.randf_range(-38, 38), 0, r.randf_range(-38, 38)); cor.pp = [p + cor.err]

# ---------- le verdure
func _via_orto(_r: RandomNumberGenerator) -> void: cor.che = Testi.VERDURE.keys()[int(cor.seme) % 3]; cor.tot = 6; cor.pp = []
func _consegna_orto() -> void:
	var d: Dictionary = G.dati.get("dispensa", {}); var n := int(d.get(cor.che, 0))
	if n < 6: G.ui.dialogo(null, [["Avviso", G.Lingua.gia(G.t("Ne hai %d. Ne servono 6.") % n)], {"scelte": [["Torno presto", Callable()], ["Lascio perdere", func(): _molla()]]}], Callable()); return
	d[cor.che] = n - 6; fatto()

# ---------- le erbe
const ERBE := ["soffione", "acetosella", "pervinca", "gazania", "muschio", "conchiglia"]
func _via_erbe(_r: RandomNumberGenerator) -> void: cor.che = ERBE[int(cor.seme) % ERBE.size()]; cor.tot = 3; cor.pp = []
func _consegna_erbe() -> void:
	var n: int = G.erbario.quante(cor.che)
	if n < 3: G.ui.dialogo(null, [["Avviso", G.Lingua.gia(G.t("Ne hai %d. Ne servono 3.") % n)], {"scelte": [["Torno presto", Callable()], ["Lascio perdere", func(): _molla()]]}], Callable()); return
	G.dati.erbe[cor.che] = n - 3; fatto()

# ---------- le botti stregate
func _via_botti(r: RandomNumberGenerator) -> void:
	var l: Array = G.vivo.cose.filter(func(e): return G.vivo.CORPO.has(e.che) and G.vivo.CORPO[e.che][2] == "legno" and e.che.begins_with("bar") or e.che.begins_with("cassa")).filter(func(e): return not e.has("rotto") and not e.has("rb") and e.n.visible and paese_di(e.p, 5.0) == cor.paese); if l.size() < 6: cor = {}; return
	var p0: Vector3 = l[r.randi() % l.size()].p; l.sort_custom(func(a, b): return a.p.distance_squared_to(p0) < b.p.distance_squared_to(p0)); l = l.slice(0, 10); cor.botti = l; cor.tot = l.size(); cor.pp = l.map(func(e): return e.p)
	var giro := 0.0; for i in l.size() - 1: giro += l[i].p.distance_to(l[i + 1].p)
	cor.tempo = 18.0 + giro / 4.2
	for e in l: var n := Node3D.new(); roba.add_child(n); n.global_position = e.p; Fx.magia_aria(n, Color(0.45, 1.0, 0.35), 0.55, 16); G.luoghi.luce(n, Vector3(0, 0.5, 0), Color(0.45, 1.0, 0.35), 1.2, 4.0, true); e.strega = n

# ---------- il giro dei tetti
func _via_tetti(_r: RandomNumberGenerator) -> void:
	var c := _centro(cor.paese); var R: float = G.folla.reti[cor.paese].r; var l := []; var lungo := 0.0
	for i in 10: var a := i * TAU / 10.0 + 0.3; var d := R * (0.62 if i % 2 == 0 else 0.34); var p := c + Vector3(cos(a), 0, sin(a)) * d; p.y = maxf(G.alt(p.x, p.z), 0.0) + (17.0 if i % 3 != 1 else 24.0); l.append(p)
	for i in 9: lungo += l[i].distance_to(l[i + 1])
	cor.anelli = l; cor.k = -1; cor.par = lungo / 15.0; cor.tempo = lungo / 7.0 + 20.0; _anello()
func _anello() -> void:
	cor.k += 1; for n in roba.get_children(): n.queue_free()
	if cor.k >= cor.anelli.size():
		var t: float = cor.get("corsa", 0.0); var d := dati(); var k: String = cor.paese; var rec := float(d.rec.get(k, 9999.0)); var ex := 0
		ex = 10 if t < cor.par else (5 if t < cor.par * 1.35 else 0)
		if t < rec: d.rec[k] = t
		G.ui.notifica(G.Lingua.gia(G.t("%.1f secondi · record %.1f") % [t, minf(t, rec)])); fatto(ex); return
	var n := Fx.vortice(roba, Color(0.62, 1.0, 0.55, 0.9), 6.5); n.global_position = cor.anelli[cor.k]; if cor.k + 1 < cor.anelli.size(): n.look_at(cor.anelli[cor.k + 1]); var m := Fx.vortice(roba, Color(0.62, 1.0, 0.55, 0.35), 4.0); m.global_position = cor.anelli[cor.k + 1]; m.look_at(cor.anelli[mini(cor.k + 2, cor.anelli.size() - 1)] + Vector3(0.1, 0, 0))
	cor.pp = [cor.anelli[cor.k]]

# ---------- nascondino
func _via_nascondino(r: RandomNumberGenerator) -> void:
	var c := _davanti_bacheca(); var l: Array = G.vivo.cose.filter(func(e): return e.che in ["barile", "barile2", "cassa", "sacchi", "fieno", "pozzo", "cassa3"] and e.p.distance_to(c) > 14.0 and e.p.distance_to(c) < 95.0 and paese_di(e.p, 5.0) == cor.paese); if l.size() < 6: cor = {}; return
	cor.bimbi = []; var scelti := []
	for t in 60:
		var e: Dictionary = l[r.randi() % l.size()]; if scelti.any(func(x): return x.distance_to(e.p) < 16.0): continue
		var v: Vector3 = e.p - c; v.y = 0; v = v.normalized(); var p: Vector3 = Vector3(e.p.x, 0, e.p.z) + v * 0.95; if _murato(p): p = Vector3(e.p.x, 0, e.p.z) + v.rotated(Vector3.UP, PI / 2) * 0.95
		if _murato(p): continue
		p.y = G.alt(p.x, p.z); scelti.append(e.p); var i: int = cor.bimbi.size(); var f := i % 2 == 1; var n := Npc.new(); n.id = "passante%d" % [16, 5, 20, 11][i]; n.nome = "Bambina" if f else "Bambino"; n.modello = "bimba" if f else "teo"; n.gesto = "accucciato"; n.scala = 0.70; n.tono = 1.5; roba.add_child(n); n.piazza(p, rad_to_deg(atan2(v.x, v.z)) + 180.0); cor.bimbi.append({"n": n, "t": r.randf_range(2.0, 9.0), "i": i})
		if cor.bimbi.size() == 4: break
	if cor.bimbi.size() < 4: cor = {}; return
	cor.tot = 4; cor.tempo = 130.0; cor.t = 130.0; cor.pp = []
	for b in cor.bimbi: G.gioco.interagibile("lavoro%s" % (str(b.i) if b.i > 0 else ""), b.n, 2.3, "Trovato!", _preso.bind(b), 0.6)
func _murato(p: Vector3) -> bool:
	for n in G.luoghi.get_children(): if n is Node3D and n.has_meta("casa") and n.position.distance_squared_to(p) < 160.0: var q: Vector3 = n.global_transform.affine_inverse() * p; if absf(q.x) < 3.6 and absf(q.z) < 5.0: return true
	return false
func _preso(b: Dictionary) -> void:
	G.gioco.togli_interagibile("lavoro%s" % (str(b.i) if b.i > 0 else "")); if cor.is_empty() or b.has("preso"): return
	b.preso = true; cor.n += 1; b.n.mestiere("fermo"); b.n.gesticola("esulta"); G.suono.fai("s_raccogli", -4, 1.0 + 0.1 * cor.n); G.ui.fumetto(b.n.nome, Testi.BIMBI_PRESO[b.i], 3.0, b.n); Fx.scoppio(roba, b.n.global_position + Vector3.UP, COL, 0.7)
	if cor.n >= 4: var a := int(cor.t); await get_tree().create_timer(1.6 if not G.prova else 0.05).timeout; if not cor.is_empty(): fatto(clampi(a / 15, 0, 6))

# ---------- mentre si lavora
func _process(dt: float) -> void:
	if G.pg == null or not G.gioco.in_gioco: return
	if not _pronto: carica()
	if bacheche.is_empty(): return
	_t -= dt; var ogni := _t <= 0.0; if ogni: _t = 0.25
	if ogni: _saluti(); _pericolo(0.25); _scavi()
	if cor.is_empty() or G.in_scuola() or G.regia.attiva: return
	var o: Vector3 = G.pg.global_position
	if cor.t > 0.0 and not G.pg.fermo:
		cor.t -= dt; if cor.t <= 0.0: _scaduto(); return
	match cor.tipo:
		"orto":
			cor.giri = cor.get("giri", 0.0) - dt; if cor.giri > 0.0: return
			cor.giri = 1.0
			if int(G.dati.get("dispensa", {}).get(cor.che, 0)) >= 6: cor.pp = [_davanti_bacheca()]
			else: var m := 1e18; for e in G.vivo.cose: if e.che == cor.che and e.fare == "cogli" and e.n.visible and not G.vivo._oggi("colti").has(e.id): var d: float = e.p.distance_squared_to(o); if d < m: m = d; cor.pp = [e.p]
		"erbe":
			cor.giri = cor.get("giri", 0.0) - dt; if cor.giri > 0.0: return
			cor.giri = 1.0; cor.pp = [_davanti_bacheca()]
			if G.erbario.quante(cor.che) < 3: var p: Vector3 = G.erbario.piu_vicina(cor.che, o); if p != Vector3.INF: cor.pp = [p]
		"pacco": if ogni and cor.t > 0.0: G.ui.suggerisci(G.Lingua.gia(G.t("Pacco per %s · %d secondi") % [G.t(_nome(cor.q)), int(ceil(cor.t))]), 0.6)
		"lumi":
			if not ogni: return
			var spenti: Array = cor.lumi.filter(func(e): return e.has("spento")); var acc: int = cor.tot - spenti.size(); cor.pp = spenti.map(func(e): return e.p + Vector3(0, 1.2, 0))
			if acc > cor.n: G.suono.fai("s_stella", -10, 0.9 + acc * 0.06); if cor.n == 0: cor.t = cor.tempo
			cor.n = acc; if acc > 0: G.ui.suggerisci(G.Lingua.gia(G.t("Lampioni accesi: %d su %d · %d secondi") % [acc, cor.tot, int(ceil(cor.t))]), 0.6)
			if acc >= cor.tot: fatto(clampi(int(cor.t) / 6, 0, 6))
		"botti":
			if not ogni: return
			var rotte := 0; cor.pp = []
			for e in cor.botti:
				if not e.has("rotto"): cor.pp.append(G.vivo._dove(e)); continue
				rotte += 1
				if is_instance_valid(e.get("strega")): e.strega.queue_free(); e.erase("strega")
			if rotte > cor.n and cor.n == 0: cor.t = cor.tempo
			cor.n = rotte; if rotte > 0: G.ui.suggerisci(G.Lingua.gia(G.t("Botti stregate: %d su %d · %d secondi") % [rotte, cor.tot, int(ceil(cor.t))]), 0.6)
			if rotte >= cor.tot: fatto(clampi(int(cor.t) / 6, 0, 6))
		"tetti":
			if cor.k == 1 and not cor.has("corsa"): cor.corsa = 0.0; cor.t = cor.tempo
			if cor.k > 0: cor.corsa += dt; if ogni: G.ui.suggerisci(G.Lingua.gia(G.t("Cerchio %d di %d · %.1f s") % [cor.k, cor.anelli.size(), cor.corsa]), 0.6)
			if o.distance_to(cor.anelli[cor.k]) < 7.5 and G.pg.modo == "scopa": G.suono.fai("s_raccogli", -2, 1.0 + cor.k * 0.04); G.pg.v_scopa += G.pg.guarda() * 5.0; Fx.scoppio(G.luoghi, cor.anelli[cor.k], COL, 1.8); _anello()
			elif ogni and cor.k == 0 and G.pg.modo != "scopa": G.ui.suggerisci("Sali sulla scopa e attraversa il primo cerchio", 1.0)
		"nascondino":
			if ogni: G.ui.suggerisci(G.Lingua.gia(G.t("Bambini trovati: %d su 4 · %d secondi") % [cor.n, int(ceil(cor.t))]), 0.6)
			for b in cor.bimbi:
				if b.has("preso") or not is_instance_valid(b.n): continue
				b.t -= dt; if b.t > 0.0: continue
				b.t = randf_range(6.0, 12.0); var d: float = b.n.global_position.distance_to(o); if d < 32.0: G.suono.qui("s_passa", b.n.global_position + Vector3.UP, 2, 1.7, 12); if d < 22.0 and not G.voci.parla(): G.voci.di(b.n.nome, Testi.BIMBI_RIDE[b.i], b.n, "fumetto")
		"bestia":
			if not ogni: return
			var b: Dictionary = cor.bestia; if not is_instance_valid(b.n): _molla(); return
			var d: float = b.n.global_position.distance_to(o)
			if cor.fase == 0:
				cor.pp = [b.n] if d < 45.0 else [Vector3(b.casa.x, 0, b.casa.z) + cor.err + Vector3(0, G.alt(b.casa.x, b.casa.z), 0)]; if b.get("segue", 0.0) > 0.0: cor.fase = 1; b.segue = 9e9; G.suono.fai("s_stella", -6); G.ui.suggerisci("Ti segue! Riportala alla bacheca, senza correre troppo", 5.0)
			else:
				if d > 42.0 and not G.pg.cam.is_position_in_frustum(b.n.global_position + Vector3.UP):      # rimasta indietro, oltre un fosso o un braccio di mare: ritrova la strada da sola
					var g: Vector3 = G.pg.guarda(); g.y = 0; var z := o - g.normalized() * 9.0; z.y = G.alt(z.x, z.z); if z.y > 0.7: b.n.position = z; b.casa = z; b.meta = z
				b.segue = 9e9; cor.pp = [_davanti_bacheca()] if d < 40.0 else [b.n]; if b.n.global_position.distance_to(_davanti_bacheca()) < 13.0: fatto()

# ---------- le mappe del tesoro
const TestiP = preload("res://game/testi_paesi.gd")
var _buche := {}                   # mappa -> nodo della X
func mappe() -> Array: return G.dati.get("mappe", [])
func nuova_mappa() -> void:
	## un punto vero del mondo, lontano dalle case e dall'acqua
	var o: Vector3 = G.pg.global_position; var l: Array = mappe()
	for k in 400:
		var a := randf() * TAU; var d := randf_range(230.0, 760.0); var p := o + Vector3(cos(a), 0, sin(a)) * d; p.y = G.alt(p.x, p.z)
		if absf(p.x) > 1800.0 or absf(p.z) > 1800.0 or p.y < 2.5 or p.y > 130.0 or G.mondo.normale(p.x, p.z).y < 0.94 or paese_di(p, 25.0) != "" or not G.vivo.vicine(p, 9.0).is_empty() or l.any(func(m): return Vector2(m.p[0] - p.x, m.p[1] - p.z).length() < 120.0): continue
		if G.luoghi.P.values().any(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < 45.0): continue
		l.append({"p": [snappedf(p.x, 0.1), snappedf(p.z, 0.1)], "k": randi() % 1000, "n": 0}); G.dati.mappe = l; G.ui.diario(TestiP.MAPPA[randi() % 3]); G.ui.suggerisci("Una X nuova sulla carta. Aprila e segui il punto", 5.0); return
func _scavi() -> void:
	## da vicino la X si vede davvero: quattro sassi e un paletto
	var o: Vector3 = G.pg.global_position; var l := mappe()
	for m in l:
		var c := "%s %s" % [m.p[0], m.p[1]]; var p := Vector3(m.p[0], G.alt(m.p[0], m.p[1]), m.p[1]); var v: bool = p.distance_to(o) < 120.0
		if v and not _buche.has(c):
			var n := Node3D.new(); add_child(n); n.global_position = p; _buche[c] = n
			for i in 2: var b := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(2.1, 0.07, 0.24); b.mesh = x; b.material_override = Mats.prendi("legnoS"); b.rotation.y = PI / 4 + i * PI / 2; b.position.y = 0.05 + 0.03 * i; n.add_child(b)
			G.gioco.interagibile("scavo_" + c, n, 3.0, "Scava", _scava.bind(c), 0.1)
		elif not v and _buche.has(c): _chiudi_buca(c)
	for c in _buche.keys(): if not l.any(func(m): return "%s %s" % [m.p[0], m.p[1]] == c): _chiudi_buca(c)
func _chiudi_buca(c: String) -> void:
	G.gioco.togli_interagibile("scavo_" + c); if is_instance_valid(_buche[c]): _buche[c].queue_free()
	_buche.erase(c)
func _scava(c: String) -> void:
	var l := mappe(); var i := -1
	for j in l.size(): if "%s %s" % [l[j].p[0], l[j].p[1]] == c: i = j
	if i < 0: return
	var m: Dictionary = l[i]; var p := Vector3(m.p[0], G.alt(m.p[0], m.p[1]), m.p[1]); m.n = int(m.n) + 1; G.pg.braccia.gesto("prendi"); G.suono.qui("p_erba2", p, 6, 0.6, 14); G.pg.scossa = maxf(G.pg.scossa, 0.12)
	Fx.emetti(self, {"pos": p + Vector3(0, 0.2, 0), "una": true, "n": 22, "vita": 1.0, "m": Fx.mat_fumo(), "dim": 0.5, "vel": 1.6, "vel2": 3.6, "dir": Vector3.UP, "spread": 50, "grav": Vector3(0, -7, 0), "col": [Color(0.20, 0.14, 0.09, 0), Color(0.24, 0.17, 0.10, 0.8), Color(0.24, 0.17, 0.10, 0)], "anim": true})
	if int(m.n) < 4: G.gioco.cambia_testo("scavo_" + c, "Scava ancora"); if int(m.n) == 3: G.ui.diario(TestiP.SCAVO[int(m.k) % 3])
	if int(m.n) < 4: return
	l.remove_at(i); G.dati.mappe = l; var n: Node3D = _buche.get(c); _buche.erase(c); G.gioco.togli_interagibile("scavo_" + c); if is_instance_valid(n): n.queue_free()
	var f := Mats.scena("oggetti/forziere_ap"); add_child(f); f.global_position = p - Vector3(0, 0.9, 0); f.rotation.y = randf() * TAU; f.create_tween().tween_property(f, "global_position:y", p.y - 0.05, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); G.suono.qui("s_forziere", p, 2, 1.0, 14); Fx.scoppio(self, p + Vector3.UP * 0.5, Color(1.0, 0.8, 0.4), 1.4); get_tree().create_timer(60.0).timeout.connect(func(): if is_instance_valid(f): f.queue_free())
	var k := int(m.k); G.gioco.monete(20 + k % 26); if G.dati.has("infusi") and k % 3 == 0: G.dati.infusi = int(G.dati.infusi) + 2; G.ui.notifica("+%d infusi" % 2)
	if k % 10 == 0: G.pg.vita_max += 5.0; G.dati.vita_max = G.pg.vita_max; G.ui.notifica("+%d vita" % 5)
	var d := dati(); d.scavi = int(d.get("scavi", 0)) + 1; G.gioco.salva()
	if k % 4 == 1: G.ui.diario(TestiP.GUARDIE); for j in 3: var a := j * TAU / 3.0; var q := p + Vector3(cos(a), 0, sin(a)) * 9.0; q.y = G.alt(q.x, q.z); G.nemici.crea("silente", q, "scavo", 1.0)

# ---------- farsi un nome: chi ti conosce ti saluta
func _saluti() -> void:
	_salutati -= 0.25; if _salutati > 0.0 or G.folla == null or G.pg.modo != "piedi" or G.voci.parla() or not G.ui.dial.is_empty(): return
	var k: String = G.folla.paese; if k == "": return
	var g := grado(fama(k)); if g == 0: return
	for x in G.folla.gente: if x.k >= 0 and not x.bimbo and x.sosta <= 0.0 and x.n.global_position.distance_to(G.pg.global_position) < 5.0: _salutati = randf_range(50.0, 110.0); x.n.guarda_qui(3.0); x.n.gesticola("saluta"); x.n._taci = 30.0; G.ui.fumetto(x.n.nome, Testi.SALUTI[g - 1], 4.0, x.n); return

# ---------- l'allarme: certe notti i Silenti arrivano fino alle case
func _pericolo(dt: float) -> void:
	if not _assalto.is_empty(): _difesa(); return
	_t_ass -= dt; if _t_ass > 0.0: return
	_t_ass = 30.0; var k: String = G.folla.paese if G.folla else ""; var h: float = G.cielo.ora
	if k == "" or not cor.is_empty() or G.prova or G.in_scuola() or not (h > 21.5 or h < 3.5) or int(G.dati.get("assalto", -9)) >= giorno() - 2 or G.pg.fermo or G.suono.combatti > 0.0 or not G.nemici.liberi or G.pg.vita_max < 110.0 or randf() > 0.22: return
	allarme(k)
func allarme(k: String) -> void:
	G.dati.assalto = giorno(); var c := _centro(k); var o: Vector3 = G.pg.global_position; _assalto = {"k": k, "onda": 0, "vivi": [], "t": 6.0}; G.ui.diario(Testi.ASSALTO[0])
	for e in G.vivo.cose: if e.fare == "campana" and e.p.distance_to(o) < 300.0: for i in 7: get_tree().create_timer(0.2 + i * 0.75).timeout.connect(G.vivo.rintocco.bind(e, 6.0))
	if not G.vivo.cose.any(func(e): return e.fare == "campana" and e.p.distance_to(o) < 300.0): for i in 6: get_tree().create_timer(0.2 + i * 0.6).timeout.connect(func(): G.suono.fai("s_campana", -2, 0.8))
	c = c
func _difesa() -> void:
	var A := _assalto; A.vivi = A.vivi.filter(func(e): return is_instance_valid(e) and not e.morto); A.t -= 0.25; var o: Vector3 = G.pg.global_position
	if o.distance_to(_centro(A.k)) > 330.0: for e in A.vivi: e.svanisci()
	if o.distance_to(_centro(A.k)) > 330.0: _assalto = {}; return
	if A.vivi.is_empty() and A.t <= 0.0:
		if A.onda >= 3: var k: String = A.k; _assalto = {}; G.ui.diario(Testi.ASSALTO[1]); G.ui.titolo("Il paese è salvo", PAESI[k], 3.0); var d := dati(); d.fama[k] = fama(k) + 3; d.difese = int(d.get("difese", 0)) + 1; G.gioco.monete(25); G.gioco.salva(); return
		A.onda += 1; A.t = 5.0; var f: Vector3 = G.pg.guarda(); f.y = 0; f = f.normalized(); var forte := 1.0 + 0.12 * float(A.onda)
		for i in 2 + A.onda:
			var a: float = (i - (1 + int(A.onda)) * 0.5) * 0.35; var p := o + f.rotated(Vector3.UP, a) * randf_range(24.0, 32.0); p.y = G.alt(p.x, p.z); if _murato(p): p = o + f.rotated(Vector3.UP, a + 0.5) * 17.0; p.y = G.alt(p.x, p.z)
			var e: Node3D = G.nemici.crea("silente" if i < 2 or A.onda < 2 else "cancellatore", p, "assalto", forte); if e: A.vivi.append(e)
		G.ui.suggerisci(G.Lingua.gia(G.t("Difendi il paese · ondata %d di 3") % A.onda), 4.0)
