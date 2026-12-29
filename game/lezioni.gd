extends Node
## Le lezioni di Astralba e i giochi della scuola: pozioni, duelli, volo, libri, stelle, interrogazioni.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Persone = preload("res://game/persone.gd")
const Pg = preload("res://game/pg.gd")
const Testi2 = preload("res://game/testi2.gd")
const Duellante = preload("res://game/duellante.gd")
const ING := {"petali": ["Petali di ninfea", Color(1.0, 0.55, 0.75)], "sale": ["Sale di luna", Color(0.92, 0.95, 1.0)], "radice": ["Radice brontolona", Color(0.62, 0.42, 0.22)], "squame": ["Squame d'aringa volante", Color(0.25, 0.80, 0.85)], "cenere": ["Cenere di camino felice", Color(0.45, 0.42, 0.48)], "miele": ["Miele di vespa pentita", Color(1.0, 0.62, 0.12)]}
const RICETTE := {
	"infuso": {"nome": "Infuso di Marea", "passi": [["ing", "petali"], ["ing", "sale"], ["fuoco", ""], ["ing", "radice"], ["mescola", ""]], "col": Color(0.25, 1.0, 0.60)},
	"vento": {"nome": "Filo di Vento", "passi": [["ing", "squame"], ["ing", "cenere"], ["fuoco", ""], ["ing", "petali"], ["mescola", ""]], "col": Color(0.55, 0.90, 1.0)},
	"brace": {"nome": "Inchiostro di Brace", "passi": [["fuoco", ""], ["ing", "miele"], ["ing", "radice"], ["ing", "cenere"], ["mescola", ""]], "col": Color(1.0, 0.45, 0.20)}}
var corso := ""                    # lezione in corso
var fine_ := Callable()
var err := 0.0
var _t := 0.0
var _tmp: Array = []               # nodi da togliere alla fine
var passo := 0
var ric := ""
var in_mano := ""
var _oggetto: Node3D
var cald: Node3D
var _liquido: MeshInstance3D
var _mestolo: Node3D
var in_duello := false
var rivale: Node3D
var _muri: Array = []
var _k := 0
var _base := 0
var gara := {}
var stelle := {}
var libri: Array = []
var effetti := {}                  # pozioni attive: nome -> secondi

func _ready() -> void: G.lezioni = self
func _pos(st: String, n: String) -> Vector3: return G.scuola.punto(st, n)

func pulisci() -> void:
	corso = ""; in_duello = false; in_mano = ""; if is_instance_valid(_oggetto): _oggetto.queue_free()
	for n in _tmp: if is_instance_valid(n): n.queue_free()
	for n in _muri: if is_instance_valid(n): n.queue_free()
	if is_instance_valid(rivale): rivale.queue_free()
	_tmp.clear(); _muri.clear(); rivale = null; gara = {}; stelle = {}; libri.clear(); G.ui.rivale = {}; G.ui.quadrante = {}; G.ui.togli_pannello(); G.gioco.segnalino = Vector3.INF; G.magia.togli_bersaglio("cald_fuoco"); if G.magia: G.magia.muti.clear()

func voto(nome: String, e: float, f: Callable) -> void:
	## il giudizio: conta solo se migliora
	var v := 3 if e <= 0.5 else (2 if e <= 2.0 else (1 if e <= 4.5 else 0)); var p: Dictionary = G.dati.get("voti", {}); var prima := int(p.get(nome, -1)); var pt: Array = [5, 10, 20, 30]
	G.suono.fai("m_j_incantesimo", -6); G.ui.titolo(Testi2.VOTI[v], nome, 2.2)
	if v > prima: p[nome] = v; G.dati.voti = p; G.scuola.punti(pt[v] - (pt[prima] if prima >= 0 else 0), nome)
	else: G.ui.notifica("%s: resta il voto migliore, %s" % [nome, Testi2.VOTI[prima]])
	pulisci(); G.gioco.salva()
	if f.is_valid(): get_tree().create_timer(1.0).timeout.connect(f)

# ==================== POZIONI ====================
func arreda_pozioni() -> void:
	## il calderone grande e i barattoli della dispensa
	cald = Mats.scena("scuola/calderone_g"); G.scuola.arreda(cald, "pozioni", G.scuola.to_local(_pos("pozioni", "calderone"))); _liquido = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.80; c.bottom_radius = 0.80; c.height = 0.02; _liquido.mesh = c; _liquido.material_override = Mats.piatto(Color(0.16, 0.36, 0.42), "", 0.12, 0.0, 0.5); cald.add_child(_liquido); _liquido.position.y = 1.52
	_mestolo = Mats.scena("scuola/mestolo"); cald.add_child(_mestolo); _mestolo.position = Vector3(0.35, 1.35, 0); _mestolo.rotation_degrees = Vector3(0, 0, -14)
	Fx.emetti(cald, {"n": 10, "vita": 2.4, "m": Fx.mat_fumo(), "dim": 0.9, "vel": 0.3, "vel2": 0.8, "forma": 0.4, "pos": Vector3(0, 1.7, 0), "dir": Vector3.UP, "spread": 25, "col": [Color(0.5, 0.7, 0.6, 0), Color(0.5, 0.7, 0.6, 0.16), Color(0.5, 0.7, 0.6, 0)], "scala": [0.5, 1.0, 1.8], "anim": true}); G.luoghi.luce(cald, Vector3(0, 2.0, 0), Color(0.4, 1.0, 0.7), 1.2, 6.0, true)
	G.gioco.interagibile("calderone", cald, 2.6, "Calderone", _calderone, 1.2); var d: Array = G.scuola.posto("pozioni", "dispensa"); var k := 0
	for i in ING:
		var n := Mats.scena("scuola/ing_" + i); G.scuola.arreda(n, "pozioni", Vector3(d[0] - 1.65 + k * 0.66, d[1], d[2] + 0.05)); var l := Label3D.new(); l.text = ING[i][0]; l.font = load("res://assets/fonts/IMFell.ttf"); l.font_size = 40; l.pixel_size = 0.0021; l.modulate = Color(1, 0.93, 0.75); l.outline_size = 8; l.outline_modulate = Color(0.1, 0.06, 0.02); l.position = Vector3(0, 0.52, 0); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.visibility_range_end = 5.0; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.width = 260; n.add_child(l)
		G.gioco.interagibile("ing_" + i, n, 1.7, "Prendi: " + ING[i][0], _prendi_ing.bind(i), 0.2); k += 1

func pozione(r: String, f: Callable) -> void:
	pulisci(); corso = "pozioni"; ric = r; passo = 0; err = 0.0; fine_ = f; _colore(Color(0.16, 0.36, 0.42), 0.5); _pan_ric(); _prepara_passo()

func _pan_ric() -> void:
	var righe := []
	for p in RICETTE[ric].passi: righe.append(ING[p[1]][0] if p[0] == "ing" else ("Accendi il fuoco con Ignis" if p[0] == "fuoco" else "Mescola tre volte, a tempo"))
	G.ui.mostra_pannello(RICETTE[ric].nome, righe, passo, "Dispensa: contro il muro, vicino all'ingresso")

func _prepara_passo() -> void:
	var p: Array = RICETTE[ric].passi[passo]; G.ui.quadrante = {}; G.gioco.cambia_testo("calderone", {"ing": "Versa nel calderone", "fuoco": "Calderone", "mescola": "Mescola!"}[p[0]])
	if p[0] == "fuoco": G.magia.bersaglio("cald_fuoco", "ignis", cald.global_position + Vector3(0, 0.6, 0), 1.7, _acceso)
	elif p[0] == "mescola": _k = 0; G.ui.quadrante = {"a": 0.0, "z": 1.2, "l": 0.85, "v": 2.6, "n": 0, "tot": 3}

func meta_pozione() -> Variant:
	if corso != "pozioni": return null
	var p: Array = RICETTE[ric].passi[passo]
	if p[0] == "ing" and in_mano == "": return _pos("pozioni", "dispensa")
	return cald

func _prendi_ing(k: String) -> void:
	if corso != "pozioni": G.ui.suggerisci(ING[k][0] + ". Meglio non assaggiare.", 3.0); return
	in_mano = k; if is_instance_valid(_oggetto): _oggetto.queue_free()
	_oggetto = Mats.scena("scuola/ing_" + k); G.pg.cam.add_child(_oggetto); _oggetto.position = Vector3(-0.30, -0.42, -0.62); _oggetto.scale = Vector3.ONE * 0.62; for m in _oggetto.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.suono.fai("s_raccogli", -8); G.ui.suggerisci(ING[k][0] + ": portalo al calderone", 3.0)

func _calderone() -> void:
	if corso == "": _menu_calderone(); return
	if corso != "pozioni": return
	var p: Array = RICETTE[ric].passi[passo]
	if p[0] == "mescola": _mescola(); return
	if in_mano == "": G.ui.suggerisci("Prima un ingrediente, dalla dispensa" if p[0] == "ing" else "Serve il fuoco: Ignis, sotto il calderone", 3.0); return
	var k := in_mano; in_mano = ""; if is_instance_valid(_oggetto): _oggetto.queue_free()
	G.suono.fai("s_bracciata", -5, 1.3)
	if p[0] == "ing" and p[1] == k: _ok(ING[k][1])
	else: err += 1.0; _puf(ING[k][1])

func _puf(c: Color) -> void:
	G.suono.fai("s_scoppio", -8, 1.5); Fx.scoppio(G.magia, cald.global_position + Vector3.UP * 1.9, c, 1.2); Fx.emetti(G.magia, {"pos": cald.global_position + Vector3.UP * 1.8, "una": true, "n": 14, "vita": 2.2, "m": Fx.mat_fumo(), "dim": 1.6, "vel": 0.8, "vel2": 2.0, "col": [Color(c, 0), Color(c.darkened(0.3), 0.6), Color(c.darkened(0.4), 0)], "scala": [0.5, 1.2, 2.0], "anim": true}); G.pg.scossa = 0.3
	G.ui.suggerisci(["Puf. Non era quello.", "Puf! Il calderone è deluso.", "Puf. Ortica non ha visto. Ha visto."][randi() % 3], 3.0)

func _ok(c: Color) -> void:
	passo += 1; G.suono.fai("s_nexus", -8, 1.2 + passo * 0.1); Fx.scoppio(G.magia, cald.global_position + Vector3.UP * 1.8, c, 0.8); _colore(c.lerp(RICETTE[ric].col, float(passo) / RICETTE[ric].passi.size()), 0.9)
	if passo >= RICETTE[ric].passi.size(): _pozione_fatta(); return
	_pan_ric(); _prepara_passo()

func _colore(c: Color, l: float) -> void:
	var m: ShaderMaterial = _liquido.material_override; var a: Color = m.get_shader_parameter("colore"); var t := create_tween().set_parallel(); t.tween_method(func(q): m.set_shader_parameter("colore", q), a, c, 0.9); t.tween_method(func(q): m.set_shader_parameter("luminoso", q), float(m.get_shader_parameter("luminoso")), l, 0.9)

func _acceso() -> void:
	if corso != "pozioni": return
	var f := Fx.fuoco(cald, Vector3(0, 0.42, 0), 0.7, false); _tmp.append(f); _ok(Color(1.0, 0.6, 0.25))

func _mescola() -> void:
	var q: Dictionary = G.ui.quadrante
	if q.is_empty(): return
	if absf(wrapf(q.a - q.z, -PI, PI)) < q.l * 0.5 + 0.06:
		q.n += 1; G.suono.fai("s_bracciata", -4, 1.0 + q.n * 0.1); G.ui.segnala("Così!", Color(0.6, 1.0, 0.7)); var t := create_tween(); t.tween_property(cald, "rotation:y", cald.rotation.y, 0.0); t.tween_method(func(a): _mestolo.position = Vector3(cos(a) * 0.35, 1.35, sin(a) * 0.35), (q.n - 1) * TAU, q.n * TAU, 0.8); q.z = wrapf(q.z + randf_range(1.8, 4.2), -PI, PI); q.v += 0.7
		if q.n >= q.tot: G.ui.quadrante = {}; _ok(RICETTE[ric].col)
	else: err += 0.5; G.suono.fai("s_vuoto", -6); G.ui.segnala("Troppo presto" if wrapf(q.z - q.a, -PI, PI) > 0 else "Troppo tardi", Color(1.0, 0.7, 0.5))

func _pozione_fatta() -> void:
	Fx.colonna(cald, RICETTE[ric].col, 5.0, 0.7); Fx.scoppio(G.magia, cald.global_position + Vector3.UP * 2.0, RICETTE[ric].col, 2.0); G.gioco.cambia_testo("calderone", "Calderone")
	match ric:
		"infuso": G.dati.infusi = 3; G.ui.notifica("Tre infusi di marea: {infuso} per bere")
		"vento": effetti.vento = 300.0; G.ui.notifica("Filo di Vento: più veloce, per cinque minuti")
		"brace": effetti.brace = 300.0; G.ui.notifica("Inchiostro di Brace: incantesimi più forti, per cinque minuti")
	if fine_.is_valid(): voto("Pozioni", err, fine_)
	else: pulisci(); G.gioco.salva()

func _menu_calderone() -> void:
	if not G.dati.has("infusi"): G.ui.suggerisci("Il calderone grande. Borbotta tra sé.", 3.0); return
	G.ui.dialogo(null, [["Calderone", "Blub?"], {"scelte": [["Infuso di Marea (cura, tre boccette)", func(): _rifai("infuso")], ["Filo di Vento (velocità)", func(): _rifai("vento")], ["Inchiostro di Brace (potenza)", func(): _rifai("brace")], ["Con le erbe che ho raccolto", func(): get_tree().create_timer(0.1).timeout.connect(func(): G.erbario.calderone({"p": cald.global_position}))]]}], Callable())
func _rifai(r: String) -> void: get_tree().create_timer(0.1).timeout.connect(func(): pozione(r, Callable()))

# ==================== PEDANA: schivata, parata, duelli ====================
func _arena() -> Dictionary:
	var a := _pos("duelli", "pedana_a"); var b := _pos("duelli", "pedana_b"); var ax := (b - a).normalized(); return {"c": _pos("duelli", "pedana_c"), "ax": ax, "lx": 9.6, "lz": 1.15, "y": a.y}
func _recinta() -> void:
	## durante gli scontri non si cade dalla pedana
	var a := _arena(); var la: Vector3 = a.ax.cross(Vector3.UP); var b := Basis(a.ax, Vector3.UP, la)
	for q in [[la * 1.85, Vector3(22.8, 5, 0.2)], [-la * 1.85, Vector3(22.8, 5, 0.2)], [a.ax * 11.5, Vector3(0.2, 5, 4)], [-a.ax * 11.5, Vector3(0.2, 5, 4)]]:
		var s := StaticBody3D.new(); s.collision_layer = 1; var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = q[1]; c.position.y = 2.5; s.add_child(c); G.scuola.add_child(s); s.global_transform = Transform3D(b.orthonormalized(), a.c + q[0]); _muri.append(s)

func in_pedana(yaw := 0.0) -> void:
	var a := _pos("duelli", "pedana_a"); var v: Vector3 = _arena().ax; G.pg.teletrasporta(a + Vector3.UP * 0.05, atan2(-v.x, -v.z) + yaw)

func addestra(tipo: String, f: Callable) -> void:
	pulisci(); corso = tipo; fine_ = f; err = 0.0; _t = -2.2; _k = 0; _recinta(); in_pedana(); var m := Mats.scena("scuola/manichino"); G.scuola.add_child(m); m.global_position = _pos("duelli", "pedana_b") - _arena().ax * 3.0; m.rotation_degrees.y = -90; _tmp.append(m); _base = int(G.dati.get("schivate_ok" if tipo == "schivata" else "parate", 0))
	if tipo == "schivata": G.ui.mostra_pannello("La schivata", ["Aspetta il colpo", "{schiva} (con una direzione) un attimo prima che arrivi", "Tre volte"], -1, "")
	else: G.magia.impara("scutum"); G.magia.scegli("scutum"); G.ui.mostra_pannello("La parata", ["Scegli Scutum (tasto 6)", "{lancia} all'ultimo istante: il colpo torna indietro", "Tre volte"], -1, "")

func _addestra(dt: float) -> void:
	_t += dt; var chiave := "schivate_ok" if corso == "schivata" else "parate"; var fatte := int(G.dati.get(chiave, 0)) - _base; G.pg.mana = maxf(G.pg.mana, 60.0); G.pg.vita = maxf(G.pg.vita, 40.0)
	if fatte >= 3 or _k > 16: voto("Schivata" if corso == "schivata" else "Parata", maxf(0.0, (_k - fatte) * 0.6), fine_); return
	if _t > 0.0:
		_t = -2.3 + minf(fatte, 3) * 0.25; _k += 1; var m: Node3D = _tmp[0]; var o := m.global_position + Vector3(0, 1.25, 0) - (_arena().ax as Vector3) * 0.5; G.suono.qui("s_vis_lancio", o, 0, 1.2, 12); Fx.scoppio(G.magia, o, Color(1.0, 0.72, 0.30), 0.4); G.magia.dardo_nemico(o, (G.pg.global_position + Vector3(0, 1.0, 0) - o).normalized(), 6.0, 12.5, Color(1.0, 0.72, 0.30))

func duello(liv: int, nome: String, modello: String, col: Color, f: Callable) -> void:
	pulisci(); corso = "duello"; fine_ = f; await G.ui.dissolvi(1.0, 0.3 if not G.prova else 0.02); if corso != "duello": return
	_recinta(); in_pedana(); var e := Duellante.new(); e.livello = liv; e.modello = modello; e.tinta = col; G.nemici.add_child(e); var a := _arena(); e.arena = a; e.metti(_pos("duelli", "pedana_b") - a.ax * 2.0); G.nemici.vivi.append(e); e.tree_exiting.connect(func(): G.nemici.vivi.erase(e)); rivale = e; e.finito = _vinto; G.pg.vita = G.pg.vita_max; G.pg.mana = G.pg.mana_max; G.pg.fermo = true; G.ui.rivale = {"nome": nome, "vita": func(): return e.vita / e.vita_max if is_instance_valid(e) else 0.0, "col": col}
	await G.ui.dissolvi(0.0, 0.4 if not G.prova else 0.02)
	for s in ["Inchino…", "Pronti…", "Via!"]:
		if corso != "duello": return
		G.ui.segnala(s, Color(1, 0.9, 0.7)); G.suono.fai("s_campana", -10, 1.0 if s != "Via!" else 1.5); await get_tree().create_timer(0.75 if not G.prova else 0.1).timeout
	if corso != "duello" or not is_instance_valid(e): return
	G.pg.fermo = false; in_duello = true; e.comincia(); G.suono.forzato = "battaglia"

func _vinto() -> void: _esito(true)
func perso() -> void: if in_duello: _esito(false)
func _esito(ok: bool) -> void:
	if not in_duello: return
	in_duello = false; G.suono.forzato = ""; G.suono.combatti = 0.0
	for c in G.magia.colpi.duplicate(): if not c.mio: c.vita = 0.0
	if is_instance_valid(rivale): rivale.attivo = false; rivale.invulnerabile = true
	G.ui.titolo("Vittoria" if ok else "A terra", "" if ok else "Capita ai migliori. E anche a te", 1.8); G.suono.fai("m_j_missione" if ok else "s_vuoto", -4); G.pg.fermo = true; await get_tree().create_timer(2.2 if not G.prova else 0.2).timeout
	G.pg.fermo = false; G.pg.vita = G.pg.vita_max; G.pg.mana = G.pg.mana_max; var f := fine_; pulisci()
	if f.is_valid(): f.call(ok)

# ==================== LIBRI IN FUGA ====================
func caccia_libri(f: Callable) -> void:
	pulisci(); corso = "libri"; fine_ = f; err = 0.0; _t = 0.0; _k = 0
	for k in 3:
		var n := Node3D.new(); G.scuola.add_child(n); var m := Mats.scena("oggetti/libro_ap"); n.add_child(m); m.scale = Vector3.ONE * 2.6; m.name = "m"; for x in m.find_children("*", "MeshInstance3D", true, false): x.material_overlay = _bagliore(); Fx.magia_aria(n, Color(1.0, 0.85, 0.55), 0.5, 14); G.luoghi.luce(n, Vector3.ZERO, Color(1.0, 0.82, 0.5), 1.0, 5.0, true); n.set_meta("f", k * 2.1); _tmp.append(n); libri.append(n)
		G.magia.bersaglio("libro%d" % k, "vis", n, 1.5, _preso.bind(n, k), false)
	G.ui.mostra_pannello("Libri in fuga", ["Vis: mira a un libro e tira a te"], 0, "Presi: 0 su 3"); G.magia.impara("vis"); G.magia.scegli("vis")
static var _bag: StandardMaterial3D
static func _bagliore() -> StandardMaterial3D:
	if _bag == null: _bag = StandardMaterial3D.new(); _bag.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _bag.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _bag.albedo_color = Color(0.30, 0.20, 0.08); _bag.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _bag
func _agg_libri(dt: float) -> void:
	_t += dt
	for n in libri:
		var f: float = n.get_meta("f"); var a := _t * 0.42 + f * 1.7; var p := Vector3(-31.0 + sin(a) * 13.0, 11.4 + sin(a * 1.9 + f) * 1.6, sin(a * 2.0 + f) * 3.4); var q := G.scuola.to_global(p); var d: Vector3 = q - n.global_position; n.global_position = q; if d.length() > 0.001: n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z) - 0.0, dt * 6.0)
		var m: Node3D = n.get_node("m"); m.rotation_degrees = Vector3(-18 + sin(_t * 9.0 + f) * 12.0, 0, sin(_t * 13.0 + f) * 16.0); m.position.y = absf(sin(_t * 9.0 + f)) * 0.25
func _preso(n: Node3D, _i: int) -> void:
	libri.erase(n); _k += 1; G.suono.qui("s_pagina", n.global_position, 6, 1.2, 15); G.suono.fai("s_vis", -8); G.ui.mostra_pannello("Libri in fuga", ["Vis: mira a un libro e tira a te"], 0, "Presi: %d su 3" % _k); var a := G.scuola.to_global(Vector3(-18.6 + _k * 0.3, 8.12, -4.85)); var t := n.create_tween(); t.tween_property(n, "global_position", G.pg.cam.global_position + G.pg.guarda() * 1.6 - Vector3(0, 0.3, 0), 0.7).set_trans(Tween.TRANS_BACK); t.tween_interval(0.35); t.tween_property(n, "global_position", a, 1.3).set_trans(Tween.TRANS_SINE)
	if _k >= 3: err = maxf(0.0, (_t - 60.0) / 30.0); get_tree().create_timer(2.4).timeout.connect(func(): if corso == "libri": voto("Biblioteca", err, fine_))
func meta_libro() -> Variant: return libri[0] if corso == "libri" and not libri.is_empty() else null

# ==================== VOLO ====================
const ANELLI := [Vector3(0, 18, 56), Vector3(0, 36, 104), Vector3(72, 46, 94), Vector3(116, 52, 30), Vector3(112, 40, -42), Vector3(72, 62, -112), Vector3(0, 86, -132), Vector3(-72, 68, -114), Vector3(-116, 46, -42), Vector3(-112, 32, 30), Vector3(-62, 46, 96), Vector3(0, 24, 70)]
func volo(f: Callable) -> void:
	pulisci(); corso = "volo"; fine_ = f; var c: Node3D = G.luoghi.nodi.castello; var pt := []
	for a in ANELLI: var p := c.to_global(a); p.y = maxf(p.y, G.mondo.altezza(p.x, p.z) + 14.0); pt.append(p)
	var r := Node3D.new(); G.luoghi.add_child(r); var s := Mats.scena("oggetti/scopa"); r.add_child(s); s.scale = Vector3.ONE * 1.25; var m := Persone.crea("livio"); r.add_child(m); m.position = Vector3(0, -0.72, 0.05); var an := AnimationPlayer.new(); m.add_child(an); an.add_animation_library("", Pg.libreria()); an.play("guida"); Fx.magia_aria(r, Color(0.72, 0.42, 1.0), 0.6, 18); _tmp.append(r)
	var via := c.to_global(Vector3(3.2, 1.4, 34)); r.global_position = via; var lin: Array = [via] + pt; var lung := 0.0; for i in lin.size() - 1: lung += (lin[i] as Vector3).distance_to(lin[i + 1])
	gara = {"k": -1, "pt": pt, "lin": lin, "s": 0.0, "lung": lung, "r": r, "t": -3.2, "n": null, "fuori": 0.0}; G.pg.teletrasporta(c.to_global(Vector3(-2.0, 0.6, 34)), c.global_rotation.y + PI); G.pg.sali_scopa(); G.pg.v_scopa = Vector3.ZERO; _anello(); G.ui.suggerisci("Pronti… {corri} per andare a tutta velocità", 3.0)
func _anello() -> void:
	gara.k += 1; if is_instance_valid(gara.n): gara.n.queue_free()
	if gara.k >= gara.pt.size(): _fine_volo(true); return
	var n := Fx.vortice(G.luoghi, Color(1.0, 0.8, 0.4, 0.9), 8.5); n.global_position = gara.pt[gara.k]; var pr: Vector3 = gara.pt[mini(gara.k + 1, gara.pt.size() - 1)]
	if gara.k + 1 >= gara.pt.size(): pr = gara.pt[gara.k] * 2.0 - gara.pt[gara.k - 1]
	n.look_at(pr); gara.n = n; G.gioco.segnalino = gara.pt[gara.k]; _tmp.append(n)
func _curva(s: float) -> Vector3:
	var l: Array = gara.lin; var i := 0
	while i < l.size() - 2:
		var d: float = (l[i] as Vector3).distance_to(l[i + 1])
		if s <= d: break
		s -= d; i += 1
	var d2: float = maxf((l[i] as Vector3).distance_to(l[i + 1]), 0.01); return (l[i] as Vector3).cubic_interpolate(l[i + 1], l[maxi(i - 1, 0)], l[mini(i + 2, l.size() - 1)], clampf(s / d2, 0.0, 1.0))
func _agg_volo(dt: float) -> void:
	gara.t += dt; var r: Node3D = gara.r
	if gara.t < 0.0: G.pg.v_scopa = Vector3.ZERO; if G.ui._segn.is_empty() or G.ui._segn.k <= 0.0: G.ui.segnala(str(int(ceil(-gara.t))), Color(1, 0.9, 0.6)); return
	# quanto sei avanti: anelli passati piu' il pezzo che manca al prossimo
	var mio := 0.0; for i in int(gara.k): mio += (gara.lin[i] as Vector3).distance_to(gara.lin[i + 1])
	mio += maxf(0.0, (gara.lin[gara.k] as Vector3).distance_to(gara.pt[gara.k]) - G.pg.global_position.distance_to(gara.pt[gara.k])); var dif := mio - float(gara.s); var pers := int(G.dati.get("volo_persi", 0)); var v := (25.0 - pers * 2.0) * (0.72 if dif < -30.0 else (1.22 if dif > 45.0 else 1.0)); gara.s += v * dt * clampf(gara.t * 0.5, 0.2, 1.0); var p := _curva(gara.s) + Vector3(0, sin(gara.t * 2.0) * 0.5, 0); var q := _curva(gara.s + 2.0) - p; r.global_position = p; if q.length() > 0.01: r.rotation = Vector3(-asin(clampf(q.normalized().y, -0.9, 0.9)), atan2(q.x, q.z), 0)
	G.ui.suggerisci("Anello %d di %d   ·   Livio è %s di %d metri" % [gara.k + 1, gara.pt.size(), "indietro" if dif > 0.0 else "avanti", absi(int(dif))], 0.4)
	if G.pg.global_position.distance_to(gara.pt[gara.k]) < 9.5: G.suono.fai("s_raccogli", -2, 1.0 + gara.k * 0.04); G.pg.v_scopa += G.pg.guarda() * 9.0; Fx.scoppio(G.luoghi, gara.pt[gara.k], Color(1, 0.8, 0.4), 2.2); _anello(); if gara.is_empty(): return
	if gara.s >= gara.lung: _fine_volo(false); return
	gara.fuori = gara.fuori + dt if G.pg.modo != "scopa" else 0.0
	if gara.fuori > 4.0: _fine_volo(false)
func _fine_volo(ok: bool) -> void:
	var f := fine_; var dif: float = gara.lung - gara.s; var c: Node3D = G.luoghi.nodi.castello; gara = {}; corso = ""
	if ok: G.dati.volo_persi = 0
	else: G.dati.volo_persi = int(G.dati.get("volo_persi", 0)) + 1; G.ui.titolo("Secondo su due", "Che, a dirla così, suona quasi bene", 2.2)
	if ok: voto("Volo", 0.0 if dif > 60.0 else (1.5 if dif > 15.0 else 3.0), Callable())
	else: pulisci()
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 0.5 if not G.prova else 0.02); if G.pg.modo == "scopa": G.pg.scendi_scopa()
	G.gioco._posa(c.to_global(Vector3(2.0, 0.6, 40)), c.global_rotation.y); await get_tree().process_frame; await G.gioco.calma(); G.pg.fermo = false; G.ui.dissolvi(0.0, 0.6 if not G.prova else 0.02)
	if f.is_valid(): f.call(ok)

# ==================== STELLE ====================
# figure in gradi (destra, alto) attorno al centro della costellazione
const FIGURE := [[Vector2(-13, -2), Vector2(-7, -7), Vector2(7, -7), Vector2(13, -1), Vector2(0, 11)], [Vector2(-5, -10), Vector2(-3, 3), Vector2(0, 10), Vector2(3, 3), Vector2(5, -10)], [Vector2(-16, -3), Vector2(-8, 4), Vector2(0, -1), Vector2(6, 6), Vector2(13, 10), Vector2(17, 3)]]
const CENTRI := [Vector2(-42, 34), Vector2(0, 40), Vector2(44, 34)]
func astronomia(f: Callable) -> void:
	pulisci(); corso = "stelle"; fine_ = f; err = 0.0; _t = 0.0; stelle = {"f": 0, "k": 0, "n": [], "linee": []}; G.magia.impara("lux"); G.magia.scegli("lux"); _figura()
func _dir(a: Vector2) -> Vector3:
	var y: float = G.luoghi.nodi.castello.global_rotation.y + PI + deg_to_rad(a.x) * -1.0; var p := deg_to_rad(a.y); return Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))
func _centro_st() -> Vector3: return (G.luoghi.nodi.torre_astro as Node3D).to_global(Vector3(0, 61.6, 0))
func _figura() -> void:
	stelle.n = []; stelle.k = 0; var c: Vector2 = CENTRI[stelle.f]
	for a in FIGURE[stelle.f]:
		var n := MeshInstance3D.new(); n.mesh = Fx.quad(Fx.mat(0, 4.0, "", Color(0.75, 0.85, 1.0)), 5.0); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.luoghi.add_child(n); n.global_position = _centro_st() + _dir(c + a) * 150.0; n.set_meta("d", _dir(c + a)); _tmp.append(n); stelle.n.append(n)
	G.ui.mostra_pannello("Le frasi del cielo", Testi2.STELLE_NOMI, stelle.f, "Mira alla stella che pulsa e lancia Lux")
func lux_stella() -> bool:
	## vero se Lux e' servito a una stella
	if corso != "stelle" or stelle.k >= stelle.n.size(): return false
	var n: MeshInstance3D = stelle.n[stelle.k]; var a: float = (G.pg.guarda() as Vector3).angle_to((n.global_position - G.pg.cam.global_position).normalized()); G.suono.fai("s_lux", -5)
	if a > deg_to_rad(4.0): err += 0.4; G.ui.segnala("Un po' più in là", Color(0.8, 0.88, 1.0)); return true
	_filo_luce(G.pg.punta(), n.global_position, Color(1.0, 0.9, 0.65), 0.5); G.suono.fai("s_stella", -3, 0.9 + stelle.k * 0.09); (n.mesh as QuadMesh).size = Vector2.ONE * 8.0
	if stelle.k > 0: var l := _linea((stelle.n[stelle.k - 1] as Node3D).global_position, n.global_position, Color(0.70, 0.82, 1.0)); _tmp.append(l); stelle.linee.append(l)
	stelle.k += 1
	if stelle.k >= stelle.n.size():
		G.suono.fai("s_nexus", -5, 1.1); G.ui.titolo(Testi2.STELLE_NOMI[stelle.f], "", 2.0); G.ui.fumetto("Fratello Anselmo", Testi2.STELLE_FRASI[stelle.f], 6.0); var q: int = stelle.f
		get_tree().create_timer(3.6 if not G.prova else 0.2).timeout.connect(func():
			if corso != "stelle" or stelle.f != q: return
			stelle.f += 1
			if stelle.f >= 3: _spegni()
			else: _figura())
	return true
func _spegni() -> void:
	## una stella della Nave si spegne
	stelle.k = 99
	if G.storia.attuale() != "stelle": voto("Astronomia", err, fine_); return      # le altre volte il cielo resta al suo posto
	var n = null; for x in _tmp: if is_instance_valid(x) and x is MeshInstance3D and x.has_meta("d") and (x.get_meta("d") as Vector3).angle_to(_dir(CENTRI[0] + FIGURE[0][3])) < 0.01: n = x
	if n: var t := create_tween(); t.tween_property(n, "scale", Vector3.ONE * 1.8, 0.5); t.tween_property(n, "scale", Vector3.ONE * 0.01, 1.2)
	G.suono.fai("s_vuoto", 0, 0.5); G.suono.fai("s_dissolvi", -4, 0.6); G.pg.scossa = 0.2; await get_tree().create_timer(2.4 if not G.prova else 0.2).timeout
	if corso == "stelle": voto("Astronomia", err, fine_)
func _linea(a: Vector3, b: Vector3, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(0.35, 0.35, a.distance_to(b)); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(c, 0.55); s.disable_fog = true; q.material = Mats.tieni(s); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.luoghi.add_child(m); m.look_at_from_position((a + b) * 0.5, b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT); return m
func _filo_luce(a: Vector3, b: Vector3, c: Color, t: float) -> void:
	var m := _linea(a, b, c); (m.mesh as BoxMesh).size = Vector3(0.12, 0.12, a.distance_to(b)); var s: StandardMaterial3D = (m.mesh as BoxMesh).material; var w := m.create_tween(); w.tween_property(s, "albedo_color:a", 0.0, t); w.tween_callback(m.queue_free)
func meta_stella() -> Variant: return stelle.n[stelle.k] if corso == "stelle" and stelle.k < stelle.n.size() else null

# ==================== INTERROGAZIONE ====================
func interroga(n: Node3D, f: Callable) -> void:
	pulisci(); corso = "quiz"; var q: Array = Testi2.QUIZ.duplicate(); q.shuffle(); var giuste := [0]; var r := ["Quattro domande. Risposte brevi. Niente scuse lunghe."]
	for k in 4:
		var d: Array = q[k]; var v := [[d[1][0], func(): giuste[0] += 1], [d[1][1], Callable()], [d[1][2], Callable()]]; v.shuffle(); r.append(d[0]); r.append({"scelte": v})
	G.ui.dialogo(n, r, func(): corso = ""; var g: int = giuste[0]; G.ui.dialogo(n, [["Zero. È quasi un talento.", "Una su quattro. Come me con le ciambelle.", "Due su quattro. Mezzo bravo.", "Tre su quattro! E una era difficile.", "Quattro su quattro. Mi commuovo. No, è polvere."][g]], func(): voto("Storia della Magia", [6.0, 4.0, 2.5, 1.5, 0.0][g], f)))

# ==================== tempo ====================
func _process(dt: float) -> void:
	if G.gioco == null or not G.gioco.in_gioco or get_tree().paused: return
	for k in effetti.keys(): effetti[k] -= dt; if effetti[k] <= 0.0: effetti.erase(k); G.ui.notifica(G.Lingua.gia(G.t("Finito l'effetto: %s") % G.t(G.erbario.T.POZIONI[k].n)))
	match corso:
		"pozioni":
			var q: Dictionary = G.ui.quadrante; if not q.is_empty(): q.a = wrapf(q.a + q.v * dt, -PI, PI)
			if G.scuola and G.scuola.dentro != "pozioni" and G.scuola.dentro != "scale": _abbandona()
		"schivata", "parata":
			if not G.pg.fermo: _addestra(dt)
		"libri": _agg_libri(dt)
		"volo": if not gara.is_empty(): _agg_volo(dt)
		"stelle":
			_t += dt; var n = meta_stella(); if n: (n.mesh as QuadMesh).size = Vector2.ONE * (8.0 + sin(_t * 5.0) * 3.0)
func _abbandona() -> void: var s := G.storia; pulisci(); G.ui.suggerisci("Lezione interrotta", 2.5); if s.has_method("riprova"): s.riprova()
