extends Node3D
## Le erbe da pozione. Crescono ognuna a casa sua, si raccolgono, si cuociono a tre per volta nei calderoni, si bevono quando serve.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const T = preload("res://game/testi_erbe.gd")
const Boccetta = preload("res://game/boccetta.gd")
const CELLA := 64.0
const RICRESCE := 2                 # giorni di gioco
const SPAZIO := 6                   # boccette per ogni pozione
var punti: Array = []               # [erba, posto]
var _celle := {}
var vive := {}                      # numero -> nodo
var _t := 0.0
var _vicina := -1
var _modelli := {}
var _bronto := 3.0
var _sing := 0.0
var pentola: Array = []
var _dopo := ""                     # che cosa e' venuto fuori l'ultima volta
var _dove := {}                     # il calderone aperto

func _ready() -> void: G.erbario = self
func _exit_tree() -> void:
	for n in _modelli.values(): if is_instance_valid(n): n.free()
	_modelli.clear()
static func dati() -> Dictionary:
	if not G.dati.has("erbe"): G.dati.erbe = {}
	for k in ["erbe_viste", "ricette"]: if not G.dati.has(k): G.dati[k] = [] if k == "erbe_viste" else T.NOTE.duplicate()
	if not G.dati.has("boccette"): G.dati.boccette = {}
	if not G.dati.has("erbe_colte"): G.dati.erbe_colte = {}
	return G.dati
static func quante(id: String) -> int: return int((G.dati.get("erbe", {}) as Dictionary).get(id, 0))
static func ha(p: String) -> bool: return G.lezioni != null and G.lezioni.effetti.has(p)

static func leggi(mappa: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/erbe.json")); return d.get(mappa, {}) if d is Dictionary else {}
static func radure(mappa: String) -> Array:
	var l := []; var d := leggi(mappa); for id in d: if id != "conchiglia": l.append_array(d[id])
	return l
func carica(mappa: String) -> void:
	_sgombra(); punti.clear(); _celle.clear(); var d := leggi(mappa)
	for id in T.ORDINE:
		for q in d.get(id, []):
			var p := Vector3(q[0], 0, q[1]); p.y = G.alt(p.x, p.z); var c := Vector2i(floori(p.x / CELLA), floori(p.z / CELLA)); if not _celle.has(c): _celle[c] = []
			_celle[c].append(punti.size()); punti.append([id, p])
func _sgombra() -> void:
	for n in vive.values(): if is_instance_valid(n): n.queue_free()
	vive.clear(); _lascia()
func _lascia() -> void: _vicina = -1; if G.gioco and G.gioco.ha_interagibile("erba"): G.gioco.togli_interagibile("erba")
func _colta(i: int) -> bool: var c: Dictionary = G.dati.get("erbe_colte", {}); return c.has(str(i)) and int(G.dati.get("giorni", 0)) - int(c[str(i)]) < RICRESCE
func piu_vicina(id: String, o: Vector3) -> Vector3:
	var m := 1e18; var b := Vector3.INF; for i in punti.size(): if punti[i][0] == id and not _colta(i): var d := (punti[i][1] as Vector3).distance_squared_to(o); if d < m: m = d; b = punti[i][1]
	return b
static func buio() -> bool: return G.cielo.notte > 0.45

func _process(dt: float) -> void:
	if not G.gioco.in_gioco or G.pg == null or G.mondo == null: return
	_effetti(dt); _t -= dt; if _t > 0.0: return
	for q in [["e_luna", 0.08, 0.42], ["e_cappello", 0.04, 0.50], ["e_lamelle", 0.1, 2.2]]: Mats.prendi(q[0]).emission_energy_multiplier = lerpf(q[1], q[2], G.cielo.notte)      # al buio si accendono
	_t = 0.3; if G.in_scuola() or punti.is_empty(): if not vive.is_empty(): _sgombra()
	if G.in_scuola() or punti.is_empty(): return
	var o: Vector3 = G.pg.global_position; var gufo := ha("gufo"); var lungo := 110.0 if gufo else 58.0; var c := Vector2i(floori(o.x / CELLA), floori(o.z / CELLA)); var r := 2 if gufo else 1; var m := -1; var md := 2.5
	for i in vive.keys():
		var q: Vector3 = punti[i][1]; if q.distance_to(o) > lungo + 12.0 or _colta(i): if is_instance_valid(vive[i]) and not vive[i].has_meta("via"): vive[i].queue_free()
		if q.distance_to(o) > lungo + 12.0 or _colta(i): vive.erase(i)
	for a in range(-r, r + 1): for b in range(-r, r + 1): for i in _celle.get(c + Vector2i(a, b), []):
		var d: float = (punti[i][1] as Vector3).distance_to(o); if d > lungo or _colta(i): continue
		if not vive.has(i): vive[i] = _pianta(i)
		if d < md: md = d; m = i
	_brilla(gufo, o)
	if m != _vicina or m >= 0 and not G.gioco.ha_interagibile("erba"):
		_lascia(); _vicina = m
		if m >= 0: G.gioco.interagibile("erba", punti[m][1] + Vector3(0, 0.15, 0), 2.1, G.Lingua.gia(G.t("Raccogli: %s") % G.t(T.ERBE[punti[m][0]].n)), _cogli.bind(m))
	_bronto -= 0.3
	if _bronto <= 0.0:
		_bronto = randf_range(3.0, 7.0)
		for i in vive: var id: String = punti[i][0]; if id in ["radice", "conchiglia"] and (punti[i][1] as Vector3).distance_to(o) < 17.0: _voce(id, punti[i][1]); break
func _voce(id: String, p: Vector3) -> void:
	if id == "conchiglia": G.suono.qui("s_marea", p, -16, randf_range(1.7, 2.2), 6.0); return
	G.suono.qui("s_golem", p, -13, randf_range(2.3, 3.0), 7.0)
	for i in vive: if punti[i][1] == p and is_instance_valid(vive[i]): var t := create_tween(); t.tween_property(vive[i], "rotation:z", 0.16, 0.09); t.tween_property(vive[i], "rotation:z", -0.12, 0.1); t.tween_property(vive[i], "rotation:z", 0.0, 0.12)

func _pianta(i: int) -> Node3D:
	var id: String = punti[i][0]; var p: Vector3 = punti[i][1]; if not _modelli.has(id): _modelli[id] = Mats.scena("erbe/" + id)
	var n: Node3D = _modelli[id].duplicate(); add_child(n); var s: float = {"soffione": 1.75, "acetosella": 2.5, "pervinca": 1.9, "gazania": 1.7, "eliofila": 1.6, "ortica": 1.8, "muschio": 1.7, "radice": 1.8, "brina": 1.35, "luna": 1.35, "conchiglia": 2.4, "fungo": 1.9}[id] * (0.9 + fposmod(i * 0.377, 0.25)); var su: Vector3 = Vector3.UP.lerp(G.mondo.normale(p.x, p.z), 0.8 if id in ["conchiglia", "luna", "muschio", "brina", "radice"] else 0.35).normalized()
	n.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, su)) * Basis(Vector3.UP, fposmod(i * 2.399, TAU)) * Basis.from_scale(Vector3.ONE * s), p + Vector3(0, {"radice": -0.20, "luna": -0.05}.get(id, -0.02), 0))
	for m in n.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 125.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if id in ["fungo", "luna"]: var l := OmniLight3D.new(); l.name = "lume"; l.light_color = T.ERBE[id].col; l.omni_range = 3.2; l.omni_attenuation = 1.4; l.light_energy = 0.0; l.distance_fade_enabled = true; l.distance_fade_begin = 22.0; l.distance_fade_length = 10.0; l.position = Vector3(0, 0.28, 0); n.add_child(l)
	return n
func _brilla(gufo: bool, o: Vector3) -> void:
	## da vicino un po' di pulviscolo; con gli occhi di gufo si vede da lontano
	for i in vive:
		var n: Node3D = vive[i]; if not is_instance_valid(n) or n.has_meta("via"): continue
		if n.has_node("lume"): var lu: OmniLight3D = n.get_node("lume"); lu.light_energy = G.cielo.notte * 0.9; lu.visible = G.cielo.notte > 0.05
		var d := n.global_position.distance_to(o); var si := d < (110.0 if gufo else 15.0); var c: Color = T.ERBE[punti[i][0]].col
		if si and not n.has_meta("polvere"): n.set_meta("polvere", Fx.emetti(n, {"n": 14 if gufo else 6, "vita": 2.4, "m": Fx.mat(3, 3.2 if gufo else 2.2), "dim": 0.10 if gufo else 0.045, "vel": 0.08, "vel2": 0.25, "grav": Vector3(0, 0.18, 0), "forma": 0.28, "pos": Vector3(0, 0.25, 0), "turb": 0.5, "col": [Color(c, 0), Color(c, 0.9), Color(c, 0)], "prima": 1.5, "vis": 120 if gufo else 30}))
		elif not si and n.has_meta("polvere"): if is_instance_valid(n.get_meta("polvere")): n.get_meta("polvere").queue_free()
		if not si and n.has_meta("polvere"): n.remove_meta("polvere")

func _cogli(i: int) -> void:
	var id: String = punti[i][0]; if not vive.has(i) or not is_instance_valid(vive[i]): return
	if id == "gazania" and buio(): G.ui.suggerisci("Di notte dorme. Si riapre col sole", 3.0); return
	if id == "fungo" and not buio(): G.ui.suggerisci("Di giorno fa finta di niente. Si coglie quando si accende", 3.5); return
	var n: Node3D = vive[i]; var d := dati(); d.erbe_colte[str(i)] = int(G.dati.get("giorni", 0)); vive.erase(i); _lascia(); n.set_meta("via", true); var q := 2 if randf() < 0.3 else 1
	var c: Color = T.ERBE[id].col; Fx.emetti(self, {"pos": n.global_position + Vector3(0, 0.2, 0), "una": true, "n": 18, "vita": 1.0, "m": Fx.mat(3, 2.4), "dim": 0.07, "vel": 0.6, "vel2": 1.8, "grav": Vector3(0, 0.6, 0), "damp": 1.5, "col": [c, Color(c, 0)], "scala": [1.0, 0.0]})
	var t := n.create_tween(); t.tween_property(n, "scale", Vector3.ONE * 0.02, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); t.parallel().tween_property(n, "global_position", G.pg.global_position + Vector3(0, 0.9, 0), 0.35); t.tween_callback(n.queue_free)
	G.pg.braccia.gesto("prendi"); G.suono.fai("s_raccogli", -8, {"luna": 0.7, "conchiglia": 0.85, "radice": 0.6}.get(id, 1.25)); if id not in ["luna", "conchiglia"]: G.suono.fai("s_paglia", -12, 1.3)
	if id == "radice": _voce(id, n.global_position)
	if id == "soffione": Fx.emetti(self, {"pos": n.global_position + Vector3(0, 0.5, 0), "una": true, "espl": 0.7, "n": 30, "vita": 3.4, "m": Fx.mat(0, 0.7), "dim": 0.05, "vel": 0.3, "vel2": 1.1, "grav": Vector3(G.cielo.vento.x * 0.6, 0.12, G.cielo.vento.y * 0.6), "turb": 0.8, "forma": 0.08, "col": [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)]})
	metti(id, q); if not d.erbe_viste.has(id): d.erbe_viste.append(id); G.ui.diario(T.ERBE[id].primo); G.ui.suggerisci("Tre erbe in un calderone fanno una pozione. Le trovi nel diario, alla pagina Erbario", 6.0)
func metti(id: String, q: int) -> void:
	var d := dati(); d.erbe[id] = quante(id) + q; G.dati["erbe_tot"] = int(G.dati.get("erbe_tot", 0)) + q; G.ui.notifica(G.Lingua.gia("+%d %s (%d)" % [q, G.t(T.ERBE[id].n), int(d.erbe[id])]))

# ---------- cuocere
static func chi_e(tre: Array) -> String:
	var a := tre.duplicate(); a.sort()
	for p in T.POZIONI: if T.POZIONI[p].r == a: return p
	return ""
func cuoci(tre: Array) -> String:
	## tre erbe nella pentola: una pozione, oppure una brodaglia
	var d := dati(); if tre.size() != 3: return ""
	var servono := {}; for k in tre: servono[k] = int(servono.get(k, 0)) + 1
	for k in servono: if quante(k) < servono[k]: return ""
	for k in servono: d.erbe[k] = quante(k) - int(servono[k])
	var p := chi_e(tre); var o: Vector3 = _dove.get("p", G.pg.global_position + G.pg.guarda() * 1.4); G.suono.qui("s_bracciata", o, -2, 0.8, 9)
	if p == "":
		var b: Array = T.BRODAGLIE[randi() % T.BRODAGLIE.size()]; _dopo = b[0]; G.dati["brodaglie"] = int(G.dati.get("brodaglie", 0)) + 1; Fx.emetti(self, {"pos": o + Vector3(0, 0.7, 0), "una": true, "espl": 0.4, "n": 18, "vita": 2.2, "m": Fx.mat_fumo(0.1), "dim": 0.9, "vel": 0.6, "vel2": 1.2, "grav": Vector3(0, 0.5, 0), "forma": 0.3, "col": [Color(0.35, 0.5, 0.25, 0), Color(0.35, 0.5, 0.25, 0.5), Color(0.35, 0.5, 0.25, 0)], "scala": [0.5, 1.0, 1.6], "anim": true})
		match b[1]:
			"scoppio": G.suono.qui("s_scoppio", o, -4, 1.4, 12); Fx.scoppio(self, o + Vector3(0, 0.9, 0), Color(0.6, 1.0, 0.4), 1.2); G.pg.scossa = 0.5
			"singhiozzo": _sing = 14.0
			"bolle": G.suono.fai("s_rana", -4, 0.7)
		return "?"
	var q: Dictionary = T.POZIONI[p]; var nuova: bool = not d.ricette.has(p); if nuova: d.ricette.append(p)
	Fx.scoppio(self, o + Vector3(0, 0.9, 0), q.col, 1.3); G.suono.qui("s_stella", o, 0, 0.9, 10); G.dati["pozioni_fatte"] = int(G.dati.get("pozioni_fatte", 0)) + 1; var f: Array = G.dati.get("pozioni_sapute", []); var mai: bool = not f.has(p); if mai: f.append(p); G.dati.pozioni_sapute = f
	if p == "infuso": G.dati.infusi = int(G.dati.get("infusi", 0)) + 3; _dopo = "Tre Infusi di Marea"
	else: d.boccette[p] = mini(int(d.boccette.get(p, 0)) + 2, SPAZIO); _dopo = G.Lingua.gia(G.t("Due boccette: %s") % G.t(q.n))
	if mai: G.ui.diario(q.primo)
	return p
func calderone(e := {}, zuppa := Callable()) -> void:
	dati(); _dove = e; pentola.clear(); _dopo = ""; _pannello(zuppa)
func _pannello(zuppa: Callable) -> void:
	var u = G.ui; var d := dati(); var r: Control = u._sfondo(0.72); var v: VBoxContainer = u._centro(r, 1240, 10); v.add_child(u._tit("Calderone", 50)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 34); v.add_child(h)
	var s := VBoxContainer.new(); s.custom_minimum_size.x = 600; s.add_theme_constant_override("separation", 8); h.add_child(s); s.add_child(u._lab("Le tue erbe", 25, u.ORO, u.f_tit)); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); s.add_child(g)
	for id in T.ORDINE:
		var q := quante(id) - pentola.count(id); var b: Button = u._bott("", func(): _metti_dentro(id, zuppa), 16); b.custom_minimum_size = Vector2(143, 118); b.disabled = q <= 0 or pentola.size() >= 3; g.add_child(b); var vista: bool = d.erbe_viste.has(id); var i := icona(id, 84.0, vista); i.position = Vector2(29, 4); i.modulate.a = 1.0 if q > 0 else 0.35; b.add_child(i)
		var l: Label = u._lab(T.ERBE[id].n if vista else "?", 14, Color(1, 1, 1, 0.9 if q > 0 else 0.45), u.f_sans); l.position = Vector2(4, 90); l.size = Vector2(135, 24); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.clip_text = true; b.add_child(l); b.tooltip_text = G.t(T.ERBE[id].dove) if vista else ""; _stringi(l, 131.0)
		if q > 0: var k: Label = u._lab("", 19, u.ORO, u.f_bold); k.text = str(q); k.position = Vector2(116, 2); b.add_child(k)
	var pe := HBoxContainer.new(); pe.add_theme_constant_override("separation", 10); s.add_child(pe)
	for k in 3:
		var b: Button = u._bott("", func(): if k < pentola.size(): pentola.remove_at(k); _pannello(zuppa), 16); b.custom_minimum_size = Vector2(96, 92); pe.add_child(b); if k < pentola.size(): var i := icona(pentola[k], 80.0, true); i.position = Vector2(8, 5); b.add_child(i)
	var me: Button = u._bott("Mescola", func(): cuoci(pentola.duplicate()); pentola.clear(); _pannello(zuppa), 25); me.disabled = pentola.size() < 3; me.size_flags_vertical = Control.SIZE_SHRINK_CENTER; me.custom_minimum_size = Vector2(260, 64); pe.add_child(me)
	var es: Label = u._lab(_dopo if _dopo != "" else "Scegli tre erbe e mescola: se vanno d'accordo, impari la ricetta.", 19, u.ORO if _dopo != "" else Color(1, 1, 1, 0.65), u.f_cors); es.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; es.custom_minimum_size = Vector2(590, 50); s.add_child(es)
	var w := VBoxContainer.new(); w.custom_minimum_size.x = 600; w.add_theme_constant_override("separation", 7); h.add_child(w); w.add_child(u._lab("Ricette", 25, u.ORO, u.f_tit)); for p in T.POZIONI: _riga(u, w, p, zuppa)
	var fo := HBoxContainer.new(); fo.alignment = BoxContainer.ALIGNMENT_CENTER; fo.add_theme_constant_override("separation", 16); v.add_child(fo); if zuppa.is_valid(): fo.add_child(u._bott("Zuppa di tre verdure", func(): u.chiudi(); zuppa.call(), 21))
	fo.add_child(u._bott("Chiudi", u.chiudi, 21)); G.pg.fermo = true; u.apri("calderone", r)
static func _stringi(l: Label, largo: float) -> void:
	## un nome lungo si scrive un po' piu' piccolo, invece di finire tagliato
	var g := l.get_theme_font_size("font_size"); var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x; if w > largo: l.add_theme_font_size_override("font_size", maxi(int(g * largo / w), 9))
func _metti_dentro(id: String, zuppa: Callable) -> void:
	if pentola.size() < 3 and quante(id) > pentola.count(id): pentola.append(id); G.suono.fai("s_tuffo", -18, 1.9)
	_pannello(zuppa)
func _riga(u, w: Container, p: String, zuppa: Callable) -> void:
	## una ricetta: chi la sa la prepara, chi non la sa ha un indovinello
	var d := dati(); var q: Dictionary = T.POZIONI[p]; var sa: bool = d.ricette.has(p); var pa := PanelContainer.new(); pa.add_theme_stylebox_override("panel", u._stile(Color(0.05, 0.075, 0.12, 0.8 if sa else 0.45), Color(1, 1, 1, 0.10), 8, 12, 5)); w.add_child(pa); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); pa.add_child(h)
	var b := Boccetta.new(); b.col = q.col if sa else Color(0.3, 0.32, 0.38); b.custom_minimum_size = Vector2(26, 44); h.add_child(b); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	var ha_ := int(d.boccette.get(p, 0)) if p != "infuso" else int(G.dati.get("infusi", 0)); var t: Label = u._lab("", 18, Color.WHITE if sa else Color(1, 1, 1, 0.55), u.f_bold); t.text = (G.t(q.n) + ("   ×%d" % ha_ if ha_ > 0 else "")) if sa else "???"; v.add_child(t); var f: Label = u._lab(q.fa if sa else q.ind, 15, Color(1, 1, 1, 0.72 if sa else 0.6), u.f_testo if sa else u.f_cors); f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; f.custom_minimum_size.x = 300; v.add_child(f)
	if sa:
		var puo := true; for k in q.r: h.add_child(icona(k, 36.0, d.erbe_viste.has(k))); if quante(k) < q.r.count(k): puo = false
		var x: Button = u._bott("Prepara", func(): cuoci(q.r); pentola.clear(); _pannello(zuppa), 17); x.disabled = not puo or (p != "infuso" and ha_ >= SPAZIO); x.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(x)
static var _sagoma: ShaderMaterial
static func icona(id: String, lato: float, vista := true) -> TextureRect:
	var a := AtlasTexture.new(); a.atlas = load("res://assets/tex/erbe_icone.webp"); var k: int = T.ORDINE.find(id); a.region = Rect2((k % 4) * 200, (k / 4) * 200, 200, 200); var t := TextureRect.new(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.texture = a; t.custom_minimum_size = Vector2(lato, lato); t.size = Vector2(lato, lato); t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not vista:      # solo la sagoma
		if _sagoma == null: _sagoma = ShaderMaterial.new(); _sagoma.shader = Shader.new(); _sagoma.shader.code = "shader_type canvas_item;void fragment(){COLOR=vec4(.27,.31,.40,texture(TEXTURE,UV).a*.8);}"
		t.material = _sagoma
	return t

# ---------- bere
func borsa() -> void:
	## le boccette a portata di mano: un numero e si beve
	var d := dati(); var l: Array = T.POZIONI.keys().filter(func(p): return int(d.boccette.get(p, 0)) > 0); if G.pg.fermo or G.pg.vita <= 0.0: return
	if l.is_empty(): G.ui.suggerisci("Nessuna boccetta. Tre erbe in un calderone fanno una pozione", 3.5); return
	var u = G.ui; var r: Control = u._sfondo(0.0); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", u._stile(Color(0.03, 0.05, 0.09, 0.86), Color(u.ORO, 0.4), 10, 20, 14)); p.anchor_left = 1.0; p.anchor_right = 1.0; p.anchor_top = 0.5; p.anchor_bottom = 0.5; p.offset_left = -470; p.offset_right = -40; p.grow_vertical = Control.GROW_DIRECTION_BOTH; r.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v)
	var k := 1
	for id in l:
		var q: Dictionary = T.POZIONI[id]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); var bo := Boccetta.new(); bo.col = q.col; bo.custom_minimum_size = Vector2(24, 40); h.add_child(bo)
		var b: Button = u._bott("", func(): u.chiudi(); bevi(id), 20); b.text = "%d   %s  ×%d" % [k % 10, G.t(q.n), int(d.boccette[id])]; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = 350; b.tooltip_text = G.t(q.fa); h.add_child(b)
		if k <= 10: var s := Shortcut.new(); var e := InputEventKey.new(); e.keycode = (KEY_0 + k % 10) as Key; s.events = [e]; b.shortcut = s; b.shortcut_in_tooltip = false
		k += 1
	G.pg.fermo = true; u.apri("borsa", r)
func bevi(id: String) -> void:
	var d := dati(); if int(d.boccette.get(id, 0)) <= 0 or G.pg.vita <= 0.0: return
	d.boccette[id] = int(d.boccette[id]) - 1; var q: Dictionary = T.POZIONI[id]; G.lezioni.effetti[id] = float(q.t); G.pg.braccia.gesto("bevi"); G.suono.fai("s_bracciata", -4, 1.5); G.suono.fai("s_stella", -8, 1.2); G.dati["bevute"] = int(G.dati.get("bevute", 0)) + 1
	Fx.emetti(G.magia, {"pos": G.pg.global_position + Vector3(0, 0.9, 0), "una": true, "espl": 0.5, "n": 26, "vita": 1.3, "m": Fx.mat(3, 2.6), "dim": 0.08, "vel": 0.6, "vel2": 1.7, "grav": Vector3(0, 0.9, 0), "forma": 0.5, "col": [q.col, Color(q.col, 0)], "scala": [1.0, 0.0]}); G.ui.notifica(G.Lingua.gia("%s: %s" % [G.t(q.n), G.t(q.fa)]))
func _effetti(dt: float) -> void:
	## quello che le pozioni fanno di continuo
	G.cielo.gufo = G.segui(G.cielo.gufo, 1.0 if ha("gufo") and not G.in_scuola() else 0.0, 1.6, dt); G.pg.taglia = G.segui(G.pg.taglia, 0.42 if ha("piccolo") else 1.0, 2.2, dt)
	if ha("respiro"): G.pg.fiato = 100.0
	if _sing > 0.0:
		var p := _sing; _sing -= dt; if int(p / 2.3) != int(_sing / 2.3) and G.pg.modo == "piedi" and G.pg.is_on_floor() and not G.pg.fermo: G.pg.velocity.y = 3.4; G.suono.fai("s_rana", -8, 1.8)

# ---------- la pagina del diario
static func pagina(u, c: Container) -> void:
	var D = load("res://game/diario.gd"); var d := dati(); var a: VBoxContainer = D._col(c, 790.0, 10); var viste: int = d.erbe_viste.size(); a.add_child(u._lab(G.Lingua.gia(G.t("Erbe trovate: %d su %d") % [viste, T.ORDINE.size()]), 24, u.ORO, u.f_tit)); var g: GridContainer = D._griglia(a, 2)
	for id in T.ORDINE:
		var si: bool = d.erbe_viste.has(id); var q: Dictionary = T.ERBE[id]; var r: VBoxContainer = D.riquadro(u, g, 385.0, si); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); r.add_child(h); h.add_child(icona(id, 88.0, si)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 1); h.add_child(v)
		var t: Label = u._lab("", 19, Color.WHITE if si else Color(1, 1, 1, 0.5), u.f_bold); t.text = (G.t(q.n) + ("   ×%d" % quante(id) if quante(id) > 0 else "")) if si else "???"; v.add_child(t); if si: v.add_child(D.testo(u, q.d, 15, Color(1, 1, 1, 0.8), u.f_testo, 245))
		v.add_child(D.testo(u, q.dove, 15, Color(u.CARTA, 0.75 if si else 0.6), u.f_cors, 245))
	var b: VBoxContainer = D._col(c, 500.0, 8); b.add_child(u._lab("Pozioni", 24, u.ORO, u.f_tit)); b.add_child(D.testo(u, G.tt("Tre erbe, un calderone: ce n'è uno in ogni paese, e uno a scuola. {pozioni} per bere."), 16, Color(1, 1, 1, 0.65), u.f_cors, 490))
	for p in T.POZIONI:
		var sa: bool = d.ricette.has(p); var q: Dictionary = T.POZIONI[p]; var r: VBoxContainer = D.riquadro(u, b, 490.0, sa); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); r.add_child(h); var bo := Boccetta.new(); bo.col = q.col if sa else Color(0.3, 0.32, 0.38); bo.custom_minimum_size = Vector2(26, 44); h.add_child(bo); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
		var t: Label = u._lab("", 18, Color.WHITE if sa else Color(1, 1, 1, 0.5), u.f_bold); t.text = G.t(q.n) if sa else "???"; v.add_child(t); v.add_child(D.testo(u, q.fa if sa else q.ind, 15, Color(1, 1, 1, 0.75 if sa else 0.6), u.f_testo if sa else u.f_cors, 260)); if sa: for k in q.r: h.add_child(icona(k, 38.0, d.erbe_viste.has(k)))
