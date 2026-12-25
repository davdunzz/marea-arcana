extends RefCounted
## La pianta della scuola (tasto M quando sei dentro) e le pagine di scuola del diario.
const G = preload("res://game/g.gd")
const Testi = preload("res://game/testi.gd")
const Testi2 = preload("res://game/testi2.gd")
const INK := Color(0.22, 0.13, 0.08)
const K := 8.9                       # pixel per metro
const FOGLI := [["Secondo piano", Vector2(400, 196), 14.0], ["Pianterreno e sotterranei", Vector2(400, 506), 0.0], ["Primo piano", Vector2(1290, 290), 7.0]]
# stanza: foglio, angolo (x, z), lato, dove si arriva, verso
const POSTI := {
	"scale": [1, Vector2(-12, -12), Vector2(24, 24), Vector3(0, 0, 9), 0.0, "Salone"],
	"pozioni": [1, Vector2(-38.4, -9.8), Vector2(25.6, 19.6), Vector3(-21.6, -4, 0), PI / 2, "Aula di\nPozioni"],
	"duelli": [1, Vector2(13.2, -8.4), Vector2(37.2, 16.8), Vector3(16.6, 0, 0), -PI / 2, "Sala dei Duelli"],
	"biblioteca": [2, Vector2(-52.2, -9.4), Vector2(38.8, 18.8), Vector3(-17.2, 7, 2.4), PI / 2, "Biblioteca"],
	"comune": [2, Vector2(-10, 13.4), Vector2(20, 20.6), Vector3(0, 7, 17), PI, "Sala Comune"],
	"studio": [0, Vector2(13.2, -6.6), Vector2(13.8, 13.2), Vector3(15.6, 14, 0), -PI / 2, "Studio della\nPreside"]}
const FUORI := {"sala": [1, Vector2(0, 17.4), "↓ Sala Grande"], "cortile": [1, Vector2(0, -15.6), "↑ Cortile"], "torre": [0, Vector2(0, -15.6), "↑ Torre dell'Astronomia"]}

static func foglio(l: Vector3) -> int: return 0 if l.y > 12.8 else (2 if l.y > 5.2 else 1)
static func px(l: Vector3, f := -1) -> Vector2: var q: Array = FOGLI[f if f >= 0 else foglio(l)]; return q[1] + Vector2(l.x, l.z) * K
static func libero() -> bool: return G.lezioni.corso == "" and G.suono.combatti <= 0.0 and G.scuola.dentro not in ["cripta", "muto"] and G.nemici.vivi.is_empty()

static func mostra(u) -> void:
	var r: Control = u._sfondo(0.86); var S: Vector2 = u.get_viewport().get_visible_rect().size; var m := TextureRect.new(); m.texture = u._pergamena(); m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; m.size = Vector2(1520, 800); m.position = Vector2((S.x - 1520) * 0.5, (S.y - 800) * 0.5 - 24); r.add_child(m)
	var s: float = minf(1.0, minf((S.x - 40) / 1520.0, (S.y - 130) / 800.0)); m.pivot_offset = m.size * 0.5; m.scale = Vector2.ONE * s
	var sotto: bool = G.scuola.dentro in ["cripta", "muto"]; var d := Control.new(); d.size = m.size; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(d); var tit: Label = _t(u, m, "Astralba" if not sotto else "Sotto la scala", Vector2(1040, 60), 46); tit.size.x = 420; tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if sotto:
		_t(u, m, "Qui la carta è bianca. Ho provato a disegnarla tre volte:\nil mattino dopo, l'inchiostro non c'era più.\n\nVai avanti. Io tengo il conto dei passi.", Vector2(430, 330), 30); d.draw.connect(func(): _cripta(d))
	else:
		d.draw.connect(func(): _disegna(d, u))
		for f in FOGLI: var l := _t(u, m, f[0], f[1] + Vector2(-330 if f != FOGLI[2] else -480, -146 if f != FOGLI[2] else -170), 25); l.modulate.a = 0.75
		var visti: Array = G.dati.get("stanze", []); var lib := libero()
		for k in POSTI:
			var q: Array = POSTI[k]; var c: Vector2 = FOGLI[q[0]][1] + (q[1] + q[2] * 0.5) * K; var v: bool = k in visti
			if not v: var z := _t(u, m, "?", c - Vector2(40, 24), 34); z.size.x = 80; z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; z.modulate.a = 0.45; continue
			_bott(u, m, q[5], c + ({"scale": Vector2(0, 52), "biblioteca": Vector2(20, 0), "duelli": Vector2(0, 48), "comune": Vector2(-14, -34), "pozioni": Vector2(-34, 0)}.get(k, Vector2.ZERO) as Vector2), "Vai qui" if lib else "", func(): if lib: u.chiudi(); G.scuola.vai_a(k, q[3], q[4]))
		for k in FUORI: var q: Array = FUORI[k]; _bott(u, m, q[2], FOGLI[q[0]][1] + q[1] * K, "Esci di qui" if lib else "", func(): if lib: u.chiudi(); G.scuola.esci(k), 19)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.position = Vector2(0, m.position.y + 400 + 400 * s + 10); h.size.x = S.x; r.add_child(h); var a: Label = u._lab("Freccia blu: sei qui  ·  Rombo rosso: il prossimo passo" + ("  ·  Clic su una stanza che conosci: ci vai subito" if not sotto and libero() else ""), 19, Color(1, 1, 1, 0.75), u.f_testo); a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(a); h.add_child(u._bott("Mappa di Brumaria", func(): u.mostra_mappa(true), 20)); h.add_child(u._bott("Chiudi", u.chiudi, 20)); u.apri("mappa", r)

static func _t(u, m: Control, t: String, p: Vector2, s: int) -> Label:
	var l: Label = u._lab(t, s, INK, u.f_tit); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)); l.add_theme_constant_override("shadow_outline_size", 0); m.add_child(l); l.position = p; return l
static func _bott(u, m: Control, t: String, c: Vector2, aiuto: String, f: Callable, s := 23) -> void:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", u.f_tit); b.add_theme_font_size_override("font_size", s); b.tooltip_text = aiuto; b.add_theme_constant_override("line_spacing", -4)
	for q in [["font_color", INK], ["font_hover_color", Color(0.62, 0.20, 0.08) if aiuto != "" else INK], ["font_pressed_color", Color(0.62, 0.20, 0.08)]]: b.add_theme_color_override(q[0], q[1])
	for q in ["normal", "hover", "pressed", "focus"]: var x := StyleBoxFlat.new(); x.bg_color = Color(0.90, 0.80, 0.60, 0.72 if q == "normal" else 0.95); x.set_corner_radius_all(6); x.content_margin_left = 8; x.content_margin_right = 8; b.add_theme_stylebox_override(q, x)
	m.add_child(b); var z := b.get_combined_minimum_size(); b.position = c - z * 0.5; b.pressed.connect(func(): G.suono.fai("s_clic", -8); f.call())

static func _muro(d: Control, o: Vector2, a: Vector2, l: Vector2, pieno := true) -> void:
	var q := Rect2(o + a * K, l * K)
	if pieno: d.draw_rect(q, Color(0.55, 0.38, 0.20, 0.10))
	d.draw_rect(q, INK, false, 3.0); d.draw_rect(q.grow(4.0), Color(INK, 0.75), false, 1.2)
static func _porta(d: Control, o: Vector2, p: Vector2, oriz: bool) -> void:
	var v := Vector2(1.5, 0.75) if oriz else Vector2(0.75, 1.5); d.draw_rect(Rect2(o + (p - v) * K, v * 2 * K), Color(0.90, 0.80, 0.60)); for s in [-1.0, 1.0]: var w: Vector2 = Vector2(v.x * s, 0) if oriz else Vector2(0, v.y * s); var u: Vector2 = Vector2(0, v.y) if oriz else Vector2(v.x, 0); d.draw_line(o + (p + w - u) * K, o + (p + w + u) * K, INK, 2.4)
static func _scala(d: Control, o: Vector2, a: Vector2, b: Vector2, w: float, n: int, al := 0.8) -> void:
	var t := (b - a).normalized(); var s := Vector2(-t.y, t.x) * w * 0.5; for i in n + 1: var p := a.lerp(b, float(i) / n); d.draw_line(o + (p - s) * K, o + (p + s) * K, Color(INK, al * 0.8), 1.2)
	for x in [-1.0, 1.0]: d.draw_line(o + (a + s * x) * K, o + (b + s * x) * K, Color(INK, al), 1.6)
	var c := (a + b) * 0.5; d.draw_line(o + (c - t * 1.6) * K, o + (c + t * 1.6) * K, Color(0.62, 0.20, 0.08, al), 2.2); for x in [-1.0, 1.0]: d.draw_line(o + (c + t * 1.6) * K, o + (c + t * 0.6 + s.normalized() * 0.7 * x) * K, Color(0.62, 0.20, 0.08, al), 2.2)

static func _disegna(d: Control, u) -> void:
	var o: Vector2 = FOGLI[1][1]; var visti: Array = G.dati.get("stanze", []); var ha := func(k: String) -> bool: return k in visti
	# pianterreno
	_muro(d, o, Vector2(-12, -12), Vector2(24, 24)); _scala(d, o, Vector2(0, 3.6), Vector2(0, -9), 3.4, 20); d.draw_arc(o + Vector2(0, 7.6) * K, 2.1 * K, 0, TAU, 32, Color(INK, 0.5), 1.4, true)
	for k in ["pozioni", "duelli"]: _muro(d, o, POSTI[k][1], POSTI[k][2], ha.call(k))
	if ha.call("pozioni"):
		_scala(d, o, Vector2(-13, 0), Vector2(-20, 0), 3.0, 10); for i in 3: for s in [-1, 1]: d.draw_rect(Rect2(o + Vector2(-24.6 - i * 5.6 - 1.6, s * 5.6 - 1.0) * K, Vector2(3.2, 2.0) * K), Color(INK, 0.55), false, 1.4); d.draw_arc(o + Vector2(-24.6 - i * 5.6, s * 5.6) * K, 0.6 * K, 0, TAU, 16, Color(INK, 0.6), 1.4, true)
	if ha.call("duelli"): d.draw_rect(Rect2(o + Vector2(20, -1.9) * K, Vector2(24, 3.8) * K), Color(0.55, 0.12, 0.10, 0.16)); d.draw_rect(Rect2(o + Vector2(20, -1.9) * K, Vector2(24, 3.8) * K), Color(INK, 0.7), false, 1.6)
	for q in [[Vector2(0, 12), true], [Vector2(0, -12), true], [Vector2(-12.4, 0), false], [Vector2(12.6, 0), false]]: _porta(d, o, q[0], q[1])
	# primo piano
	o = FOGLI[2][1]; _muro(d, o, Vector2(-12, -12), Vector2(24, 24)); d.draw_rect(Rect2(o + Vector2(-9, -9) * K, Vector2(18, 18) * K), Color(INK, 0.55), false, 1.6); _scala(d, o, Vector2(0, -3.0), Vector2(0, -9), 3.4, 9, 0.5); _scala(d, o, Vector2(7.8, -9), Vector2(7.8, 9), 2.3, 24); _giro(d, o, 8.8)
	for k in ["biblioteca", "comune"]: _muro(d, o, POSTI[k][1], POSTI[k][2], ha.call(k))
	if ha.call("biblioteca"):
		for i in 4: for s in [-1, 1]: d.draw_rect(Rect2(o + Vector2(-22.6 - i * 6.0 - 0.7, s * 5.2 - 2.2) * K, Vector2(1.4, 4.4) * K), Color(INK, 0.6), false, 1.4); for z in 6: d.draw_line(o + Vector2(-22.6 - i * 6.0 - 0.7, s * 5.2 - 2.2 + z * 0.8) * K, o + Vector2(-22.6 - i * 6.0 + 0.7, s * 5.2 - 2.2 + z * 0.8) * K, Color(INK, 0.35), 1.0)
		d.draw_line(o + Vector2(-46.4, -9.4) * K, o + Vector2(-46.4, 9.4) * K, Color(INK, 0.9), 2.0); d.draw_string(u.f_cors, o + Vector2(-51.8, 7.6) * K, G.t("Muta"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, 0.8))
	if ha.call("comune"): d.draw_arc(o + Vector2(0, 33.2) * K, 2.0 * K, PI, TAU, 16, Color(0.62, 0.20, 0.08, 0.8), 2.0, true); _scala(d, o, Vector2(8.1, 20.4), Vector2(8.1, 27.4), 1.9, 10); d.draw_line(o + Vector2(-10, 27.4) * K, o + Vector2(7.0, 27.4) * K, Color(INK, 0.5), 1.4)
	_porta(d, o, Vector2(-12.6, 0), false); _porta(d, o, Vector2(0, 12.7), true)
	# secondo piano
	o = FOGLI[0][1]; _muro(d, o, Vector2(-12, -12), Vector2(24, 24)); d.draw_rect(Rect2(o + Vector2(-9, -9) * K, Vector2(18, 18) * K), Color(INK, 0.55), false, 1.6); _giro(d, o, 8.8); _muro(d, o, POSTI.studio[1], POSTI.studio[2], ha.call("studio")); _porta(d, o, Vector2(12.6, 0), false); _porta(d, o, Vector2(0, -12), true)
	if G.dati.get("muro142", false) or G.storia.attuale() == "scala142": _scala(d, o, Vector2(-11.0, 7.2), Vector2(-11.0, -5.2), 1.3, 18); d.draw_string(u.f_cors, o + Vector2(-19.0, 2.0) * K, "n. 142", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	# il prossimo passo, poi tu
	var q: Vector3 = G.storia.meta_attuale()
	if q != Vector3.INF: q = G.scuola.via(q); var l: Vector3 = G.scuola.to_local(q); var p := px(l); d.draw_circle(p, 12, Color(0.75, 0.12, 0.08, 0.25)); d.draw_colored_polygon([p + Vector2(0, -12), p + Vector2(9, 0), p + Vector2(0, 12), p + Vector2(-9, 0)], Color(0.80, 0.15, 0.10))
	var g: Vector3 = G.scuola.to_local(G.pg.global_position); var y: float = -(G.pg.yaw - G.scuola.global_rotation.y); var R := Transform2D(y, px(g)); d.draw_colored_polygon([R * Vector2(0, -15), R * Vector2(10, 10), R * Vector2(0, 4), R * Vector2(-10, 10)], Color(0.10, 0.22, 0.55)); d.draw_polyline([R * Vector2(0, -15), R * Vector2(10, 10), R * Vector2(0, 4), R * Vector2(-10, 10), R * Vector2(0, -15)], Color(1, 1, 1, 0.85), 1.6, true)

static func _giro(d: Control, o: Vector2, r: float) -> void:
	## la scala che gira, com'e' adesso
	var a: float = G.scuola._giro_a; var v := Vector2(0, r).rotated(-a); _scala(d, o, v, -v, 2.4, 24, 0.55); d.draw_arc(o, r * K, 0, TAU, 48, Color(INK, 0.18), 1.2, true)

static func _cripta(d: Control) -> void:
	for i in 9: var x := 460.0 + i * 74.0; d.draw_arc(Vector2(x, 610 + sin(i * 1.7) * 14.0), 5.0, 0, TAU, 12, Color(INK, 0.55 - i * 0.05), 1.6, true); d.draw_arc(Vector2(x + 26, 632 + sin(i * 1.7) * 14.0), 5.0, 0, TAU, 12, Color(INK, 0.55 - i * 0.05), 1.6, true)

# ---------- le pagine di scuola del diario
static func pagella(u, v: VBoxContainer, w: float) -> void:
	var p: Array = G.dati.get("punti", [0, 0, 0]); v.add_child(u._lab("Le Case", 27, u.ORO, u.f_tit)); var mx := maxf(1.0, maxf(p[0], maxf(p[1], p[2]))); var mia := int(G.dati.get("casa", 0))
	for k in 3:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); var n: Label = u._lab(Testi.CASE[k][0], 21, Color.WHITE if k == mia else Color(1, 1, 1, 0.65), u.f_bold if k == mia else u.f_testo); n.custom_minimum_size.x = 170; h.add_child(n); var b := ColorRect.new(); b.color = Testi.CASE[k][1]; b.custom_minimum_size = Vector2((w - 260) * float(p[k]) / mx, 14); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b); h.add_child(u._lab(str(int(p[k])), 21, Color(1, 1, 1, 0.85), u.f_testo)); v.add_child(h)
	v.add_child(u._lab("La pagella", 27, u.ORO, u.f_tit)); var vo: Dictionary = G.dati.get("voti", {})
	if vo.is_empty(): v.add_child(u._lab("Ancora bianca. Beata lei.", 21, Color(1, 1, 1, 0.7), u.f_cors))
	for k in vo: var h := HBoxContainer.new(); var n: Label = u._lab(k, 21, Color(1, 1, 1, 0.85), u.f_testo); n.custom_minimum_size.x = 260; h.add_child(n); h.add_child(u._lab(Testi2.VOTI[clampi(int(vo[k]), 0, 3)], 21, [Color(0.6, 0.8, 0.45), Color(0.85, 0.85, 0.8), Color(0.55, 0.85, 1.0), Color(1.0, 0.85, 0.45)][clampi(int(vo[k]), 0, 3)], u.f_bold)); v.add_child(h)
	var r := ["Figurine dei Presidi: %d su %d" % [(G.dati.get("figurine", []) as Array).size(), Testi2.FIGURINE.size()]]
	if int(G.dati.get("circolo", 0)) > 0: r.append("Circolo dei Duelli: %d avversari su %d" % [int(G.dati.circolo), Testi2.DUELLANTI.size()])
	if int(G.dati.get("rane", -1)) >= 0: r.append("Rane del professor Silvano: %d su 5" % mini(int(G.dati.rane), 5))
	if G.dati.has("volpe"): r.append("La volpe di carta si chiama %s" % G.dati.volpe)
	v.add_child(u._lab("Altre faccende", 27, u.ORO, u.f_tit)); for q in r: v.add_child(u._lab(q, 21, Color(1, 1, 1, 0.85), u.f_testo))
static func album(u, v: VBoxContainer, w: float) -> void:
	v.add_child(u._lab("Le figurine dei Presidi", 27, u.ORO, u.f_tit)); var l: Array = G.dati.get("figurine", []); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(w, 560); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var b := VBoxContainer.new(); b.custom_minimum_size.x = w - 20; b.add_theme_constant_override("separation", 6); sc.add_child(b)
	for k in Testi2.FIGURINE.size():
		var ha: bool = l.any(func(x): return int(x) == k); var f: Array = Testi2.FIGURINE[k]; b.add_child(u._lab("%d.  %s" % [k + 1, f[0] if ha else "· · ·"], 22, Color.WHITE if ha else Color(1, 1, 1, 0.35), u.f_bold))
		if ha: var t: Label = u._lab(f[1], 18, Color(u.CARTA, 0.8), u.f_cors); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = w - 30; b.add_child(t)
