extends CanvasLayer
## Interfaccia: HUD, dialoghi, diario, mappa, menu, opzioni.
const G = preload("res://game/g.gd")
const Testi = preload("res://game/testi.gd")
const Pianta = preload("res://game/pianta.gd")
const ORO := Color(0.93, 0.76, 0.42)
const CARTA := Color(0.93, 0.87, 0.74)
const NOTTE_ := Color(0.035, 0.055, 0.095)
var f_testo: Font
var f_cors: Font
var f_bold: Font
var f_tit: Font
var f_sans: Font
var hud: Control
var disegno: Control
var velo: ColorRect
var bordo: ColorRect
var lab_ob: Label
var lab_cap: Label
var pan_ob: Control
var lab_prompt: Label
var lab_sugg: Label
var pan_diario: Control
var lab_diario: Label
var coda_diario: Array = []
var t_diario := 0.0
var pan_note: VBoxContainer
var pan_dial: Control
var lab_chi: Label
var lab_dice: RichTextLabel
var box_scelte: VBoxContainer
var lab_cont: Label
var dial := {}                      # dialogo in corso
var pan_tit: Control
var lab_t1: Label
var lab_t2: Label
var schermo: Control                # menu aperto
var nome_schermo := ""
var icone := {}
var _dol := 0.0
var _mana_l := 0.0
var _colpo := 0.0
var _colpo_m := false
var _t := 0.0
var _t_sugg := 0.0
var _foto_mappa := {}
var fumetti: Array = []
var auto_avanza := false            # usato dai test

func _ready() -> void:
	layer = 10; process_mode = Node.PROCESS_MODE_ALWAYS
	f_testo = load("res://assets/fonts/Alegreya.ttf"); f_cors = load("res://assets/fonts/Alegreya-Italic.ttf"); f_bold = load("res://assets/fonts/Alegreya-Bold.ttf"); f_tit = load("res://assets/fonts/IMFell.ttf"); f_sans = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	for s in G.magia.ORDINE if G.magia else ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"]: icone[s] = load("res://assets/ui/i_%s.png" % s)
	bordo = ColorRect.new(); bordo.set_anchors_preset(Control.PRESET_FULL_RECT); bordo.mouse_filter = Control.MOUSE_FILTER_IGNORE; var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type canvas_item;uniform float dolore=0.;uniform float acqua=0.;uniform float vig=.32;void fragment(){vec2 p=UV*2.-1.;float r=dot(p*vec2(.85,.95),p*vec2(.85,.95));float v=smoothstep(.45,1.7,r);vec3 c=mix(vec3(0.),vec3(.55,.02,.02),dolore);float a=v*vig+smoothstep(.15,1.3,r)*dolore*.75;c=mix(c,vec3(0.,.16,.2),acqua);a=max(a,acqua*(.18+.05*sin(TIME*1.5+UV.x*8.+UV.y*5.)));COLOR=vec4(c,a);}"; sm.shader = sh; bordo.material = sm; add_child(bordo)
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hud); hud.visible = false
	disegno = Control.new(); disegno.set_anchors_preset(Control.PRESET_FULL_RECT); disegno.mouse_filter = Control.MOUSE_FILTER_IGNORE; disegno.draw.connect(_disegna); hud.add_child(disegno)
	pan_ob = VBoxContainer.new(); pan_ob.position = Vector2(38, 34); pan_ob.custom_minimum_size.x = 470; hud.add_child(pan_ob); lab_cap = _lab("", 17, ORO, f_tit); pan_ob.add_child(lab_cap); lab_ob = _lab("", 23, Color.WHITE, f_testo); lab_ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lab_ob.custom_minimum_size.x = 470; pan_ob.add_child(lab_ob)
	for l in [lab_cap, lab_ob]: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72)); l.add_theme_constant_override("shadow_outline_size", 7)
	lab_prompt = _lab("", 24, Color.WHITE, f_testo); hud.add_child(lab_prompt); _ancora(lab_prompt, 0.5, 0.60, 700); lab_sugg = _lab("", 21, Color(0.86, 0.92, 1.0), f_cors); hud.add_child(lab_sugg); _ancora(lab_sugg, 0.5, 0.80, 1100)
	for l in [lab_prompt, lab_sugg]: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72)); l.add_theme_constant_override("shadow_outline_size", 7)
	pan_diario = PanelContainer.new(); pan_diario.add_theme_stylebox_override("panel", _stile(Color(0.045, 0.06, 0.10, 0.80), Color(0.93, 0.76, 0.42, 0.45), 8, 20, 10)); hud.add_child(pan_diario); lab_diario = _lab("", 23, CARTA, f_cors); lab_diario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lab_diario.custom_minimum_size.x = 720; pan_diario.add_child(lab_diario); pan_diario.anchor_left = 0.5; pan_diario.anchor_right = 0.5; pan_diario.anchor_top = 0.0; pan_diario.offset_left = -385; pan_diario.offset_right = 385; pan_diario.offset_top = 96; pan_diario.modulate.a = 0.0; pan_diario.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan_note = VBoxContainer.new(); pan_note.anchor_left = 1; pan_note.anchor_right = 1; pan_note.offset_left = -480; pan_note.offset_right = -36; pan_note.offset_top = 200; pan_note.add_theme_constant_override("separation", 10); pan_note.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pan_note)
	_crea_dialogo(); _crea_titolo()
	velo = ColorRect.new(); velo.set_anchors_preset(Control.PRESET_FULL_RECT); velo.color = Color(0, 0, 0, 1); velo.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(velo)

func _lab(t: String, s: int, c: Color, f: Font) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.42)); l.add_theme_constant_override("shadow_offset_x", 1); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 4); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

func _ancora(c: Label, x: float, y: float, w: float) -> void:
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.anchor_left = x; c.anchor_right = x; c.anchor_top = y; c.anchor_bottom = y; c.offset_left = -w / 2; c.offset_right = w / 2

func _stile(bg: Color, br: Color, r := 8, mx := 18, my := 12, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = br; s.set_border_width_all(bw); s.set_corner_radius_all(r); s.content_margin_left = mx; s.content_margin_right = mx; s.content_margin_top = my; s.content_margin_bottom = my; s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 8; return s

func _bott(t: String, f: Callable, s := 26) -> Button:
	var b := Button.new(); b.text = t; b.add_theme_font_override("font", f_testo); b.add_theme_font_size_override("font_size", s); b.add_theme_color_override("font_color", Color(0.90, 0.90, 0.88)); b.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.52)); b.add_theme_color_override("font_focus_color", Color(1.0, 0.86, 0.52)); b.add_theme_color_override("font_pressed_color", ORO)
	b.add_theme_stylebox_override("normal", _stile(Color(0.06, 0.09, 0.15, 0.72), Color(1, 1, 1, 0.10), 6, 22, 7)); b.add_theme_stylebox_override("hover", _stile(Color(0.12, 0.16, 0.25, 0.88), Color(0.93, 0.76, 0.42, 0.8), 6, 22, 7)); b.add_theme_stylebox_override("focus", _stile(Color(0.12, 0.16, 0.25, 0.6), Color(0.93, 0.76, 0.42, 0.8), 6, 22, 7)); b.add_theme_stylebox_override("pressed", _stile(Color(0.18, 0.16, 0.12, 0.9), ORO, 6, 22, 7)); b.add_theme_stylebox_override("disabled", _stile(Color(0.05, 0.06, 0.09, 0.5), Color(1, 1, 1, 0.05), 6, 22, 7))
	b.pressed.connect(func(): G.suono.fai("s_clic", -8); f.call()); b.mouse_entered.connect(func(): if not b.disabled: G.suono.fai("s_passa", -16)); return b

# ---------- dialoghi
func _crea_dialogo() -> void:
	pan_dial = PanelContainer.new(); pan_dial.add_theme_stylebox_override("panel", _stile(Color(0.035, 0.05, 0.085, 0.92), Color(0.93, 0.76, 0.42, 0.55), 12, 34, 22)); pan_dial.anchor_left = 0.5; pan_dial.anchor_right = 0.5; pan_dial.anchor_top = 1; pan_dial.anchor_bottom = 1; pan_dial.offset_left = -520; pan_dial.offset_right = 520; pan_dial.offset_top = -270; pan_dial.offset_bottom = -44; pan_dial.grow_vertical = Control.GROW_DIRECTION_BEGIN; add_child(pan_dial); pan_dial.visible = false
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); pan_dial.add_child(v); lab_chi = _lab("", 25, ORO, f_tit); v.add_child(lab_chi)
	lab_dice = RichTextLabel.new(); lab_dice.bbcode_enabled = false; lab_dice.fit_content = true; lab_dice.scroll_active = false; lab_dice.custom_minimum_size = Vector2(960, 76); lab_dice.add_theme_font_override("normal_font", f_testo); lab_dice.add_theme_font_size_override("normal_font_size", 27); lab_dice.add_theme_color_override("default_color", Color(0.95, 0.94, 0.90)); lab_dice.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(lab_dice)
	box_scelte = VBoxContainer.new(); box_scelte.add_theme_constant_override("separation", 6); v.add_child(box_scelte); lab_cont = _lab("Clic o E per continuare", 17, Color(1, 1, 1, 0.45), f_cors); lab_cont.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.add_child(lab_cont)

func dialogo(n: Node3D, righe: Array, fine: Callable) -> void:
	dial = {"npc": n, "righe": righe.duplicate(), "fine": fine, "k": -1, "car": 0.0, "lun": 0, "scelta": false, "voce": 0.0}; G.pg.fermo = true; pan_dial.visible = true; pan_dial.modulate.a = 0.0; create_tween().tween_property(pan_dial, "modulate:a", 1.0, 0.2); coda_diario.clear(); t_diario = 0.0
	if n: var v: Vector3 = n.global_position + Vector3(0, 1.45 * n.scala, 0) - G.pg.cam.global_position; var y := atan2(-v.x, -v.z); var p := atan2(v.y, Vector2(v.x, v.z).length()); var tw := create_tween().set_parallel(); tw.tween_method(func(a): G.pg.yaw = a, G.pg.yaw, G.pg.yaw + wrapf(y - G.pg.yaw, -PI, PI), 0.5).set_trans(Tween.TRANS_SINE); tw.tween_property(G.pg, "pitch", p, 0.5).set_trans(Tween.TRANS_SINE)
	_prossima()

func _prossima() -> void:
	for c in box_scelte.get_children(): c.queue_free()
	dial.k += 1; dial.scelta = false
	if dial.k >= dial.righe.size():
		var f: Callable = dial.fine; var n = dial.npc; dial = {}; pan_dial.visible = false; G.pg.fermo = false; G.gioco.mouse(); if n and is_instance_valid(n): n.parla_t = 0.0
		if f.is_valid(): f.call()
		return
	var r = dial.righe[dial.k]
	if r is Dictionary:
		dial.scelta = true; lab_cont.visible = false; lab_dice.visible_characters = -1; var i := 1
		for s in r.scelte: var b := _bott("%d.  %s" % [i, s[0]], _scegli.bind(i - 1), 24); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; box_scelte.add_child(b); i += 1
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; return
	var chi: String = dial.npc.nome if dial.npc else ""; var t: String
	if r is Array: chi = r[0]; t = r[1]
	else: t = r
	if chi == "Tu" and G.dati.has("nome"): chi = G.dati.nome
	lab_chi.text = chi; lab_chi.add_theme_color_override("font_color", Color(0.62, 0.85, 1.0) if r is Array and r[0] == "Tu" else ORO); lab_dice.text = t; lab_dice.visible_characters = 0; dial.car = 0.0; dial.lun = t.length(); lab_cont.visible = true; dial.tu = r is Array and r[0] == "Tu"

func _scegli(k: int) -> void:
	if dial.is_empty() or not dial.scelta: return
	var s: Array = dial.righe[dial.k].scelte[k]; if not auto_avanza: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if s.size() > 1 and s[1] is Callable and s[1].is_valid(): s[1].call()
	if not dial.is_empty(): _prossima()

func avanza() -> void:
	if dial.is_empty() or dial.scelta: return
	if dial.car < dial.lun: dial.car = dial.lun; lab_dice.visible_characters = -1
	else: G.suono.fai("s_passa", -14); _prossima()

# ---------- messaggi
func obiettivo(t: String) -> void:
	lab_ob.text = t; lab_cap.text = "PROLOGO · SCOGLIO DI NESSUNO" if G.mondo and G.mondo.nome == "isola" else ("BRUMARIA" if G.storia.attuale() == "libero" else ("LIBRO SECONDO · LA NOTTE CHE MANCA" if G.storia.libro() == 2 else "LIBRO PRIMO · BRUMARIA")); pan_ob.modulate = Color(1.6, 1.4, 0.9); create_tween().tween_property(pan_ob, "modulate", Color.WHITE, 1.2)
func diario(t: String) -> void: if not t in coda_diario and lab_diario.text != t: coda_diario.append(t)
func suggerisci(t: String, d := 6.0) -> void: lab_sugg.text = t; _t_sugg = d
func fumetto(chi: String, t: String, d := 4.0) -> void: suggerisci("%s: «%s»" % [chi, t], d)
func notifica(t: String, ic := "") -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _stile(Color(0.045, 0.06, 0.10, 0.88), Color(0.93, 0.76, 0.42, 0.6), 8, 18, 10)); var h := HBoxContainer.new(); p.add_child(h); if ic != "" and icone.has(ic): var x := TextureRect.new(); x.texture = icone[ic]; x.custom_minimum_size = Vector2(40, 40); x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; h.add_child(x)
	var l := _lab(t, 22, CARTA, f_testo); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 380; h.add_child(l); pan_note.add_child(p); p.modulate.a = 0; var tw := p.create_tween(); tw.tween_property(p, "modulate:a", 1.0, 0.3); tw.tween_interval(4.2); tw.tween_property(p, "modulate:a", 0.0, 0.8); tw.tween_callback(p.queue_free)
	while pan_note.get_child_count() > 4: var c := pan_note.get_child(0); pan_note.remove_child(c); c.queue_free()
func _crea_titolo() -> void:
	pan_tit = VBoxContainer.new(); pan_tit.set_anchors_preset(Control.PRESET_FULL_RECT); pan_tit.alignment = BoxContainer.ALIGNMENT_CENTER; pan_tit.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(pan_tit); lab_t1 = _lab("", 82, Color(1, 0.95, 0.84), f_tit); lab_t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lab_t2 = _lab("", 28, ORO, f_cors); lab_t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; pan_tit.add_child(lab_t1); pan_tit.add_child(lab_t2); pan_tit.modulate.a = 0
func titolo(a: String, b := "", d := 3.6) -> void: lab_t1.text = a; lab_t2.text = b; var tw := pan_tit.create_tween(); tw.tween_property(pan_tit, "modulate:a", 1.0, 1.0); tw.tween_interval(d); tw.tween_property(pan_tit, "modulate:a", 0.0, 1.2)
func dissolvi(a: float, t: float) -> void:
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE; var tw := velo.create_tween(); tw.tween_property(velo, "color:a", a, t); await tw.finished
func lampo_danno(k: float) -> void: _dol = maxf(_dol, k)
func lampo_mana() -> void: _mana_l = 1.0
func segno_colpo(m: bool) -> void: _colpo = 1.0; _colpo_m = m
func agg_incantesimi() -> void: disegno.queue_redraw()
var _segn := {}
func segnala(t: String, c: Color) -> void: _segn = {"t": t, "c": c, "k": 1.0}
var rivale := {}                    # duello o scontro: {"nome", "vita": Callable, "col", "sotto"}
var pannello: Control               # ricetta, istruzioni della lezione
var quadrante := {}                 # gioco a tempo: {a, z, l, n, tot}
func togli_pannello() -> void: if pannello and is_instance_valid(pannello): pannello.queue_free(); pannello = null
func mostra_pannello(tit: String, righe: Array, k := -1, piede := "") -> void:
	togli_pannello(); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _stile(Color(0.045, 0.06, 0.10, 0.84), Color(0.93, 0.76, 0.42, 0.5), 8, 22, 14)); p.position = Vector2(38, 150); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 5); p.add_child(v); v.add_child(_lab(tit, 27, ORO, f_tit))
	for i in righe.size(): var l := _lab(("›  " if i == k else "    ") + righe[i], 21, Color(1, 1, 1, 0.35) if k >= 0 and i < k else (Color(1.0, 0.88, 0.58) if i == k else Color(1, 1, 1, 0.88)), f_bold if i == k else f_testo); v.add_child(l)
	if piede != "": var l := _lab(piede, 17, Color(1, 1, 1, 0.6), f_cors); v.add_child(l)
	hud.add_child(p); pannello = p

func _process(dt: float) -> void:
	_t += dt
	# dialogo che si scrive
	if not dial.is_empty() and not dial.scelta:
		if dial.car < dial.lun:
			dial.car += dt * (46.0 if not auto_avanza else 4000.0); lab_dice.visible_characters = int(dial.car); dial.voce -= dt
			if dial.voce <= 0.0 and not dial.tu: dial.voce = 0.085; var n = dial.npc; if n: n.parla_t = 0.4; G.suono.voce(n.global_position + Vector3(0, 1.5, 0), n.tono) ; 
		elif auto_avanza: _prossima()
	elif not dial.is_empty() and auto_avanza: _scegli(0)
	# diario
	var ag := 196.0 if not rivale.is_empty() else 96.0; if pan_diario.offset_top != ag: pan_diario.offset_top = ag; pan_diario.offset_bottom = ag
	if t_diario > 0.0: t_diario -= dt; pan_diario.modulate.a = G.segui(pan_diario.modulate.a, 1.0 if t_diario > 0.5 else 0.0, 7, dt)
	else:
		pan_diario.modulate.a = G.segui(pan_diario.modulate.a, 0.0, 7, dt)
		if not coda_diario.is_empty() and dial.is_empty() and schermo == null and G.gioco and G.gioco.in_gioco: var t: String = coda_diario.pop_front(); lab_diario.text = t; pan_diario.size.y = 0; t_diario = 2.6 + t.length() * 0.055; G.suono.fai("s_pagina", -14, 1.2)
	_t_sugg -= dt; lab_sugg.modulate.a = clampf(_t_sugg * 1.5, 0, 1); _dol = maxf(_dol - dt * 0.9, 0); _mana_l = maxf(_mana_l - dt * 2.0, 0); _colpo = maxf(_colpo - dt * 4.0, 0)
	if G.pg and G.cielo: var b: ShaderMaterial = bordo.material; b.set_shader_parameter("dolore", clampf(_dol + (1.0 - G.pg.vita / G.pg.vita_max) * 0.45 if G.gioco and G.gioco.in_gioco else 0.0, 0, 1)); b.set_shader_parameter("acqua", 1.0 if G.cielo.sotto else 0.0)
	if hud.visible: disegno.queue_redraw()

func _disegna() -> void:
	if G.pg == null or G.mondo == null: return
	var S := disegno.size; var c := S * 0.5; var dg: bool = not dial.is_empty()
	# mirino
	if not dg and schermo == null:
		var h: bool = not (G.dati.get("incantesimi", []) as Array).is_empty(); var col: Color = G.magia.colore(G.magia.scelto) if h else Color.WHITE
		disegno.draw_circle(c, 2.6, Color(0, 0, 0, 0.4)); disegno.draw_circle(c, 1.9, Color(1, 1, 1, 0.92)); if h: disegno.draw_arc(c, 11 + G.magia.attesa * 9.0, 0, TAU, 40, Color(col, 0.55), 1.6, true)
		if _colpo > 0.0: var k := 9.0 + (1.0 - _colpo) * 8.0; var cc := Color(1.0, 0.35, 0.25, _colpo) if _colpo_m else Color(1, 1, 1, _colpo); for a in 4: var d := Vector2.from_angle(PI / 4 + a * PI / 2); disegno.draw_line(c + d * k, c + d * (k + 9), cc, 2.4, true)
	_bussola(S)
	if dg: return
	if not _segn.is_empty(): _segn.k -= get_process_delta_time() * 1.4; if _segn.k > 0.0: disegno.draw_string(f_tit, Vector2(c.x - 300, c.y - 70 - (1.0 - _segn.k) * 34), _segn.t, HORIZONTAL_ALIGNMENT_CENTER, 600, 34, Color(_segn.c, clampf(_segn.k * 2.0, 0, 1)))
	if not quadrante.is_empty():
		var q := Vector2(c.x, S.y * 0.70); var R := 66.0; disegno.draw_circle(q, R + 14, Color(0.03, 0.05, 0.09, 0.72)); disegno.draw_arc(q, R, 0, TAU, 64, Color(1, 1, 1, 0.22), 9.0, true); var z: float = -float(quadrante.z) - PI / 2; disegno.draw_arc(q, R, z - quadrante.l * 0.5, z + quadrante.l * 0.5, 24, Color(0.45, 1.0, 0.6, 0.95), 11.0, true); var a: float = -float(quadrante.a) - PI / 2; disegno.draw_line(q + Vector2.from_angle(a) * 22, q + Vector2.from_angle(a) * (R + 9), Color(1, 0.9, 0.55), 4.5, true); disegno.draw_string(f_tit, q + Vector2(-40, 10), "%d/%d" % [quadrante.n, quadrante.tot], HORIZONTAL_ALIGNMENT_CENTER, 80, 26, Color(1, 0.95, 0.84)); disegno.draw_string(f_bold, q + Vector2(-90, R + 42), "E quando passa sul verde", HORIZONTAL_ALIGNMENT_CENTER, 180, 17, Color(1, 1, 1, 0.8))
	if not rivale.is_empty():
		var v: float = rivale.vita.call(); var w := 460.0; _barra(Vector2(c.x - w / 2, 128), w, 12, v, rivale.col, (rivale.col as Color).lightened(0.35)); disegno.draw_string(f_tit, Vector2(c.x - 300, 118), rivale.nome, HORIZONTAL_ALIGNMENT_CENTER, 600, 26, Color(1, 0.95, 0.84)); if rivale.get("sotto", "") != "": disegno.draw_string(f_cors, Vector2(c.x - 300, 162), rivale.sotto, HORIZONTAL_ALIGNMENT_CENTER, 600, 19, Color(1, 1, 1, 0.75))
	# vita e mana
	var x := 40.0; var y := S.y - 62.0; _barra(Vector2(x, y), 270, 13, G.pg.vita / G.pg.vita_max, Color(0.80, 0.22, 0.22), Color(1.0, 0.45, 0.38)); _barra(Vector2(x, y + 22), 270 * clampf(G.pg.mana_max / 100.0, 1.0, 1.7), 9, G.pg.mana / G.pg.mana_max, Color(0.22, 0.42, 0.85).lerp(Color(1, 0.3, 0.3), _mana_l), Color(0.50, 0.78, 1.0))
	var inf: String = "    Infusi %d (R)" % int(G.dati.infusi) if G.dati.has("infusi") else ""
	disegno.draw_string(f_sans, Vector2(x, y - 12), "Stelle %d/24    Monete %d%s" % [(G.dati.get("stelle", []) as Array).size(), int(G.dati.get("monete", 0)), inf] if G.mondo.nome == "brumaria" else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.92, 0.7, 0.8))
	# incantesimi
	var l: Array = G.magia.ORDINE.filter(G.magia.conosce); var w := 58.0; var x0 := S.x - 40.0 - l.size() * (w + 9) + 9
	for i in l.size():
		var s: String = l[i]; var se: bool = s == G.magia.scelto; var r := Rect2(x0 + i * (w + 9), S.y - 40 - w - (8 if se else 0), w, w); var col: Color = G.magia.colore(s)
		disegno.draw_style_box(_box_inc(se, col), r); disegno.draw_texture_rect(icone[s], r.grow(-11), false, (Color(0.5, 0.35, 0.8, 0.25) if G.magia.muti.has(s) else (Color(col.r, col.g, col.b, 1.0) if se else Color(1, 1, 1, 0.62)))); disegno.draw_string(f_sans, r.position + Vector2(5, 15), str(G.magia.ORDINE.find(s) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.75))
	if l.size() > 0: var n: Dictionary = G.magia.INFO[G.magia.scelto]; disegno.draw_string(f_tit, Vector2(S.x - 440, S.y - 40 - w - 20), n.nome, HORIZONTAL_ALIGNMENT_RIGHT, 400, 25, G.magia.colore(G.magia.scelto).lightened(0.25))

var _sb := {}
func _box_inc(se: bool, c: Color) -> StyleBoxFlat:
	var k := str(se) + c.to_html()
	if not _sb.has(k): _sb[k] = _stile(Color(0.04, 0.06, 0.10, 0.78), Color(c, 0.95) if se else Color(1, 1, 1, 0.14), 9, 0, 0, 2 if se else 1)
	return _sb[k]

func _barra(p: Vector2, w: float, h: float, v: float, c1: Color, c2: Color) -> void:
	disegno.draw_style_box(_box_barra(Color(0.02, 0.03, 0.05, 0.72), h), Rect2(p - Vector2(2, 2), Vector2(w + 4, h + 4))); var q := maxf(w * clampf(v, 0, 1), h)
	if v > 0.0: disegno.draw_style_box(_box_barra(c1, h), Rect2(p, Vector2(q, h))); disegno.draw_style_box(_box_barra(Color(c2, 0.55), h), Rect2(p, Vector2(q, h * 0.45)))
func _box_barra(c: Color, h: float) -> StyleBoxFlat:
	var k := "b" + c.to_html() + str(h)
	if not _sb.has(k): var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(h / 2)); _sb[k] = s
	return _sb[k]

func _bussola(S: Vector2) -> void:
	var w := 520.0; var cx := S.x * 0.5; var y := 44.0; var yaw: float = G.pg.yaw; disegno.draw_line(Vector2(cx - w / 2, y + 12), Vector2(cx + w / 2, y + 12), Color(1, 1, 1, 0.22), 1.0, true)
	var pos := func(a: float) -> float: return wrapf(a - yaw, -PI, PI) * -1.0
	for i in 24:
		var a := i * TAU / 24; var d: float = pos.call(a); if absf(d) > 1.15: continue
		var px := cx + d / 1.15 * w / 2; var al := 1.0 - pow(absf(d) / 1.15, 3.0); var t: String = {0: "N", 3: "NO", 6: "O", 9: "SO", 12: "S", 15: "SE", 18: "E", 21: "NE"}.get(i, "")
		if t != "": disegno.draw_string(f_bold, Vector2(px - 20, y + 4), t, HORIZONTAL_ALIGNMENT_CENTER, 40, 22 if t.length() == 1 else 16, Color(1, 0.95, 0.85, al * 0.95))
		else: disegno.draw_line(Vector2(px, y + 5), Vector2(px, y + 12), Color(1, 1, 1, al * 0.4), 1.0, true)
	var m: Vector3 = G.storia.meta_attuale(); var se: Vector3 = G.gioco.segnalino; var lista := [[m, ORO, true]]; if se != Vector3.INF: lista.append([se, Color(0.5, 0.85, 1.0), false])
	for q in lista:
		if q[0] == Vector3.INF: continue
		var v: Vector3 = q[0] - G.pg.global_position; var d := clampf(pos.call(atan2(-v.x, -v.z)), -1.13, 1.13); var px := cx + d / 1.15 * w / 2; var p := Vector2(px, y + 24); disegno.draw_colored_polygon([p + Vector2(0, -8), p + Vector2(6.5, 0), p + Vector2(0, 8), p + Vector2(-6.5, 0)], q[1])
		disegno.draw_string(f_sans, p + Vector2(-60, 26), "%d m" % int(Vector2(v.x, v.z).length()), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(q[1], 0.95))
		# segnalino nel mondo
		if dial.is_empty() and not G.pg.cam.is_position_behind(q[0]):
			var sp: Vector2 = G.pg.cam.unproject_position(q[0] + Vector3(0, 0.6, 0)); var dist := v.length()
			if dist > 9.0 and Rect2(Vector2.ZERO, S).has_point(sp): var al := clampf((dist - 9.0) / 12.0, 0, 0.9); disegno.draw_colored_polygon([sp + Vector2(0, -9), sp + Vector2(6, -1), sp + Vector2(0, 7), sp + Vector2(-6, -1)], Color(q[1], al)); disegno.draw_arc(sp + Vector2(0, -1), 13, 0, TAU, 24, Color(q[1], al * 0.5), 1.2, true)

# ---------- schermate
func apri(n: String, c: Control) -> void:
	chiudi(false); nome_schermo = n; schermo = c; c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c); move_child(velo, -1); c.modulate.a = 0; c.create_tween().tween_property(c, "modulate:a", 1.0, 0.18); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func chiudi(m := true) -> void:
	if schermo and is_instance_valid(schermo): schermo.queue_free()
	schermo = null; nome_schermo = ""
	if m: G.gioco.schermo_chiuso()

func _sfondo(a := 0.72) -> Control:
	var r := Control.new(); var c := ColorRect.new(); c.color = Color(NOTTE_, a); c.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(c); return r
func _centro(p: Control, w: float, sep := 12) -> VBoxContainer:
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); p.add_child(cc); var v := VBoxContainer.new(); v.custom_minimum_size.x = w; v.add_theme_constant_override("separation", sep); cc.add_child(v); return v

func pagina(inc: String, fine: Callable) -> void:
	var i: Dictionary = G.magia.INFO[inc]; var r := _sfondo(0.55); var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(cc); var p := PanelContainer.new(); var sb := StyleBoxTexture.new(); sb.texture = _pergamena(); sb.set_texture_margin_all(24); sb.content_margin_left = 60; sb.content_margin_right = 60; sb.content_margin_top = 44; sb.content_margin_bottom = 38; p.add_theme_stylebox_override("panel", sb); p.custom_minimum_size = Vector2(620, 0); cc.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	var ink := Color(0.20, 0.13, 0.09); var l := _lab("Una pagina del tuo diario", 21, Color(ink, 0.75), f_cors); var ic := TextureRect.new(); ic.texture = icone[inc]; ic.modulate = i.col.darkened(0.45); ic.custom_minimum_size = Vector2(150, 150); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; var n := _lab(i.nome, 66, ink, f_tit); var d := _lab(i.descr, 27, ink, f_testo); var u := _lab(i.uso, 21, Color(ink, 0.85), f_cors)
	for x in [l, ic, n, d, u]:
		if x is Label: x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; x.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)); x.add_theme_constant_override("shadow_outline_size", 0)
		v.add_child(x)
	var b := _bott("Lo ricordo", func(): chiudi(); fine.call(), 25); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(b); G.pg.fermo = true; apri("pagina", r); b.grab_focus(); p.pivot_offset = Vector2(310, 280); p.scale = Vector2(0.85, 0.85); p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static var _perg: Texture2D
func _pergamena() -> Texture2D:
	if _perg == null:
		var im: Image = (load("res://assets/ui/mappa_isola.webp") as Texture2D).get_image(); im.decompress(); im = im.get_region(Rect2i(20, 20, 200, 200)); im.convert(Image.FORMAT_RGB8)
		var o := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8); var ns := FastNoiseLite.new(); ns.frequency = 0.035; ns.seed = 4
		for y in 256:
			for x in 256: var e := minf(minf(x, 255 - x), minf(y, 255 - y)); var q := ns.get_noise_2d(x, y); var a := clampf((e - 3.0 - q * 5.0) * 0.6, 0, 1); var s := 0.60 + 0.40 * clampf(e / 26.0 + q * 0.35, 0, 1); var g := 0.97 + q * 0.09; o.set_pixel(x, y, Color(0.90 * s * g, 0.80 * s * g, 0.60 * s * g, a))
		_perg = ImageTexture.create_from_image(o)
	return _perg

func chiedi_nome(f: Callable) -> void:
	var r := _sfondo(0.5); var v := _centro(r, 640, 18); var a := _lab("Lo Specchio si increspa. Le tue labbra si muovono da sole.", 26, CARTA, f_cors); var b := _lab("Qual è il tuo nome?", 58, Color.WHITE, f_tit)
	for x in [a, b]: x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(x)
	var e := LineEdit.new(); e.max_length = 18; e.placeholder_text = "Scrivi il tuo nome"; e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_theme_font_override("font", f_testo); e.add_theme_font_size_override("font_size", 36); e.add_theme_stylebox_override("normal", _stile(Color(0.05, 0.08, 0.13, 0.9), ORO, 8, 20, 10)); e.add_theme_stylebox_override("focus", _stile(Color(0.08, 0.12, 0.18, 0.95), ORO, 8, 20, 10, 2)); v.add_child(e)
	var ok := func(_t := ""):
		var n := e.text.strip_edges()
		if n.length() < 1: n = "Nessuno"
		chiudi(); f.call(n)
	e.text_submitted.connect(ok); var bt := _bott("È il mio nome", ok); bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(bt); G.pg.fermo = true; apri("nome", r); e.grab_focus()
	if auto_avanza: e.text = "Davide"; ok.call_deferred()

func mostra_diario(pag := 0) -> void:
	var r := _sfondo(0.8); var v := _centro(r, 1180, 10); var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 16); v.add_child(th); var t := _lab("Il diario", 50, CARTA, f_tit); th.add_child(t); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 34); v.add_child(h)
	if G.storia.libro() == 2:
		var sp := Control.new(); sp.custom_minimum_size.x = 30; th.add_child(sp); for q in [["Magia e cronaca", 0], ["Scuola", 1]]: var b := _bott(q[0], func(): mostra_diario(q[1]), 21); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.disabled = pag == q[1]; b.add_theme_color_override("font_disabled_color", ORO); th.add_child(b)
	if pag == 1:
		var a := VBoxContainer.new(); a.custom_minimum_size.x = 560; a.add_theme_constant_override("separation", 7); h.add_child(a); Pianta.pagella(self, a, 560); var b := VBoxContainer.new(); b.custom_minimum_size.x = 560; b.add_theme_constant_override("separation", 7); h.add_child(b); Pianta.album(self, b, 560); v.add_child(_bott("Chiudi", chiudi, 22)); apri("diario", r); return
	var s1 := VBoxContainer.new(); s1.custom_minimum_size.x = 560; s1.add_theme_constant_override("separation", 7); h.add_child(s1); s1.add_child(_lab("Incantesimi", 27, ORO, f_tit))
	for s in G.magia.ORDINE:
		var ok: bool = G.magia.conosce(s); var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 14); var ic := TextureRect.new(); ic.texture = icone[s]; ic.custom_minimum_size = Vector2(44, 44); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.modulate = G.magia.INFO[s].col if ok else Color(1, 1, 1, 0.12); hb.add_child(ic); var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", -2); vb.add_child(_lab(G.magia.INFO[s].nome if ok else "Pagina mancante", 22, Color.WHITE if ok else Color(1, 1, 1, 0.35), f_bold))
		if ok: var d := _lab(G.magia.INFO[s].uso, 17, Color(1, 1, 1, 0.7), f_testo); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size.x = 480; vb.add_child(d)
		hb.add_child(vb); s1.add_child(hb)
	var s2 := VBoxContainer.new(); s2.custom_minimum_size.x = 560; s2.add_theme_constant_override("separation", 8); h.add_child(s2); s2.add_child(_lab("Adesso", 27, ORO, f_tit)); var o := _lab(lab_ob.text, 24, Color.WHITE, f_testo); o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; o.custom_minimum_size.x = 540; s2.add_child(o); s2.add_child(_lab("Finora", 27, ORO, f_tit))
	var righe := ["%s" % (G.dati.get("nome", "Nome: ancora un vuoto, dopo la virgola")), "Sigilli: %d su 3" % (G.dati.get("sigilli", []) as Array).size(), "Stelle cadute: %d su 24  (ogni 4: +10 mana)" % (G.dati.get("stelle", []) as Array).size(), "Forzieri: %d su 18" % (G.dati.get("forzieri", []) as Array).size(), "Messaggi in bottiglia: %d su 8" % (G.dati.get("bottiglie", []) as Array).size(), "Silenti restituiti alla pace: %d" % int(G.dati.get("sconfitti", 0))]
	if G.dati.has("casa"): righe.insert(1, Testi.CASE[int(G.dati.casa)][0])
	if G.dati.has("record"): righe.append("Miglior tempo della corsa: %.1f s" % float(G.dati.record))
	for q in righe: s2.add_child(_lab(q, 22, Color(1, 1, 1, 0.85), f_testo))
	for q in G.dati.get("bottiglie", []): if int(q) < G.gioco.BOTTIGLIE.size(): var bl := _lab("«%s»" % G.gioco.BOTTIGLIE[int(q)], 17, Color(CARTA, 0.75), f_cors); bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bl.custom_minimum_size.x = 540; s2.add_child(bl)
	v.add_child(_bott("Chiudi", chiudi, 22)); apri("diario", r)

func mostra_mappa(mondo := false) -> void:
	if G.in_scuola() and not mondo: Pianta.mostra(self); return
	var r := _sfondo(0.85); var S := get_viewport().get_visible_rect().size; var L := S.y - 70.0; var m := TextureRect.new(); m.texture = load("res://assets/ui/mappa_%s.webp" % G.mondo.nome); m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; m.size = Vector2(L, L); m.position = Vector2((S.x - L) / 2 - 140, 35); r.add_child(m); var me: float = G.mondo.meta; var P := func(p: Vector3) -> Vector2: return Vector2((p.x + me) / (2 * me), (p.z + me) / (2 * me)) * L
	var ink := Color(0.22, 0.13, 0.08); var nomi := {"tobia": "Capanna di Tobia", "tempio": "Tempio", "rovi": "Giardino di spine", "vento": "Rupe del vento", "faro": "Faro", "rune": "Cerchio di rune"} if G.mondo.nome == "isola" else {"portolume": "Portolume", "colledoro": "Colledoro", "selva": "Selva Sussurrante", "madre": "Quercia Madre", "cerchio": "I Monoliti", "fangombra": "Fangombra", "ambra": "Valle d'Ambra", "rovine": "Vetusta", "monastero": "Monastero", "brinalba": "Brinalba", "borgosalice": "Borgosalice", "astralba": "Astralba", "lago": "Lago Specchio", "isola1": "Isola del Pescatore", "isola2": "Isola del Sonno", "isola3": "Isola Lunga", "fonte": "Fonte Gelata"}
	for k in nomi: var gr: bool = k in ["portolume", "astralba", "colledoro", "borgosalice"]; var l := _lab(nomi[k], 21 if gr else 16, ink, f_tit); l.add_theme_color_override("font_shadow_color", Color(0.95, 0.9, 0.78, 0.8)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 0); l.add_theme_constant_override("shadow_outline_size", 7); m.add_child(l); var p: Vector2 = P.call(G.luoghi.P[k]); l.position = p - Vector2(l.get_minimum_size().x / 2, 8 if k in ["selva", "fangombra", "ambra", "brinalba", "lago"] else -7)
	var d := Control.new(); d.size = m.size; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(d)
	d.draw.connect(func():
		var q: Vector3 = G.storia.meta_attuale(); if q != Vector3.INF: var p: Vector2 = P.call(q); d.draw_circle(p, 11, Color(0.75, 0.12, 0.08, 0.25)); d.draw_colored_polygon([p + Vector2(0, -11), p + Vector2(8, 0), p + Vector2(0, 11), p + Vector2(-8, 0)], Color(0.80, 0.15, 0.10))
		if G.gioco.segnalino != Vector3.INF: var p: Vector2 = P.call(G.gioco.segnalino); d.draw_circle(p, 7, Color(0.1, 0.35, 0.65)); d.draw_arc(p, 12, 0, TAU, 24, Color(0.1, 0.35, 0.65), 2.0, true)
		if G.barca.pronta and G.pg.modo != "barca": var p: Vector2 = P.call(G.barca.global_position); d.draw_colored_polygon([p + Vector2(-8, 1), p + Vector2(8, 1), p + Vector2(4, 6), p + Vector2(-4, 6)], ink); d.draw_line(p + Vector2(0, 1), p + Vector2(0, -9), ink, 1.6); d.draw_colored_polygon([p + Vector2(1, -9), p + Vector2(7, -1), p + Vector2(1, -1)], ink)
		var a: Vector2 = P.call(G.pg.global_position); var y: float = -G.pg.yaw; var R := Transform2D(y, a); d.draw_colored_polygon([R * Vector2(0, -14), R * Vector2(9, 9), R * Vector2(0, 4), R * Vector2(-9, 9)], Color(0.10, 0.22, 0.55)); d.draw_polyline([R * Vector2(0, -14), R * Vector2(9, 9), R * Vector2(0, 4), R * Vector2(-9, 9), R * Vector2(0, -14)], Color(1, 1, 1, 0.85), 1.5, true))
	for g in G.gioco.guide:
		if not (G.dati.get("guide", []) as Array).has(g.id): continue
		var b := Button.new(); b.text = "◈"; b.flat = true; b.add_theme_font_size_override("font_size", 26); b.add_theme_color_override("font_color", Color(0.05, 0.35, 0.50)); b.add_theme_color_override("font_hover_color", Color(0.0, 0.65, 0.85)); m.add_child(b); b.size = Vector2(36, 36); b.position = P.call(g.pos) - Vector2(18, 22); b.tooltip_text = "Viaggia: " + g.nome; b.pressed.connect(func(): chiudi(); G.gioco.salta_a(g))
	m.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index in [1, 2]: var p: Vector2 = e.position / L * 2 * me - Vector2(me, me); G.gioco.segna(Vector3(p.x, maxf(G.alt(p.x, p.y), 0) + 2, p.y) if e.button_index == 1 else Vector3.INF); d.queue_redraw())
	m.mouse_filter = Control.MOUSE_FILTER_STOP; var v := VBoxContainer.new(); v.position = Vector2(m.position.x + L + 26, 60); v.custom_minimum_size.x = 250; v.add_theme_constant_override("separation", 12); r.add_child(v); v.add_child(_lab("Brumaria" if G.mondo.nome == "brumaria" else "Scoglio di Nessuno", 38, CARTA, f_tit))
	for t in ["Freccia blu: sei qui", "Rombo rosso: il prossimo passo", "Clic: metti un segnalino", "Clic destro: toglilo"] + (["◈ Pietre-guida: clic per viaggiare. Si svegliano passandoci accanto"] if G.mondo.nome == "brumaria" else []): var l := _lab(t, 19, Color(1, 1, 1, 0.75), f_testo); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 250; v.add_child(l)
	v.add_child(_bott("Chiudi", chiudi, 22)); apri("mappa", r)

func menu_pausa() -> void:
	var r := _sfondo(0.62); var v := _centro(r, 420); v.add_child(_tit("Pausa", 60)); for q in [["Riprendi", chiudi], ["Diario", mostra_diario], ["Mappa", mostra_mappa], ["Opzioni", func(): opzioni("pausa")], ["Comandi", func(): comandi("pausa")], ["Sono incastrato", func(): chiudi(); G.gioco.sblocca()], ["Salva e torna al menu", func(): G.gioco.al_menu()]]: v.add_child(_bott(q[0], q[1]))
	apri("pausa", r)
func _tit(t: String, s: int) -> Label: var l := _lab(t, s, Color(1, 0.95, 0.84), f_tit); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l

func menu_principale(ha: bool) -> void:
	var r := Control.new(); var gr := TextureRect.new(); var gd := Gradient.new(); gd.colors = PackedColorArray([Color(0.02, 0.04, 0.08, 0.86), Color(0.02, 0.04, 0.08, 0.35), Color(0.02, 0.04, 0.08, 0.0)]); gd.offsets = PackedFloat32Array([0, 0.35, 0.65]); var gt := GradientTexture2D.new(); gt.gradient = gd; gr.texture = gt; gr.set_anchors_preset(Control.PRESET_FULL_RECT); gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.add_child(gr)
	var v := VBoxContainer.new(); v.anchor_top = 0.5; v.anchor_bottom = 0.5; v.offset_left = 110; v.offset_top = -300; v.custom_minimum_size.x = 430; v.add_theme_constant_override("separation", 12); r.add_child(v); var t := _lab("Marea Arcana", 100, Color(1, 0.95, 0.84), f_tit); v.add_child(t); var s := _lab("Libro Secondo — La notte che manca" if ha and G.gioco.libro_salvato() == 2 else "Libro Primo — Il nome nel mare", 27, ORO, f_cors); v.add_child(s); var sp := Control.new(); sp.custom_minimum_size.y = 34; v.add_child(sp)
	var l := []; if ha: l.append(["Continua", func(): G.gioco.continua()])
	l.append(["Nuova partita", func(): (conferma("Cominciare da capo? Il salvataggio attuale andrà perso.", func(): G.gioco.nuova(), "menu") if ha else G.gioco.nuova())]); l.append(["Opzioni", func(): opzioni("menu")]); l.append(["Comandi", func(): comandi("menu")]); l.append(["Crediti", crediti]); l.append(["Esci", func(): G.gioco.get_tree().quit()])
	for q in l: var b := _bott(q[0], q[1], 29); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.custom_minimum_size.x = 330; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(b)
	var ve := _lab("versione " + G.gioco.versione(), 16, Color(1, 1, 1, 0.45), f_testo); ve.anchor_top = 1; ve.anchor_bottom = 1; ve.offset_top = -44; ve.offset_left = 110; r.add_child(ve); apri("menu", r)

func _torna(da: String) -> void:
	match da:
		"menu": G.gioco.mostra_menu()
		"pausa": menu_pausa()
		_: chiudi()
func conferma(t: String, f: Callable, da: String) -> void:
	var r := _sfondo(0.7); var v := _centro(r, 560, 16); var l := _lab(t, 28, CARTA, f_testo); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 560; v.add_child(l); v.add_child(_bott("Sì, da capo", f)); v.add_child(_bott("Annulla", func(): _torna(da))); apri("conferma", r)
func comandi(da: String) -> void:
	var r := _sfondo(0.78); var v := _centro(r, 720, 8); v.add_child(_tit("Comandi", 50)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 50); g.add_theme_constant_override("v_separation", 5); v.add_child(g)
	for q in [["W A S D", "Muoviti · in barca: vela e timone"], ["Mouse", "Guarda"], ["Shift", "Corri"], ["Spazio", "Salta · tieni premuto in aria per planare"], ["Clic sinistro", "Lancia l'incantesimo scelto"], ["Clic destro", "Scaglia ciò che sollevi con Vis"], ["1 – 9 o rotella", "Scegli l'incantesimo"], ["E", "Parla, raccogli, sali e scendi"], ["Q", "Schiva"], ["R", "Bevi un infuso (dalla lezione di Pozioni)"], ["F", "Chiama Nuvola, la cavalla (da Colledoro in poi)"], ["C", "Scendi di quota sulla scopa"], ["J", "Diario"], ["M", "Mappa · dentro la scuola: la pianta"], ["F11", "Schermo intero"], ["Esc", "Pausa"]]: g.add_child(_lab(q[0], 23, ORO, f_bold)); g.add_child(_lab(q[1], 23, Color.WHITE, f_testo))
	v.add_child(_bott("Indietro", func(): _torna(da))); apri("comandi", r)
func crediti() -> void:
	var r := _sfondo(0.85); var v := _centro(r, 900, 7); v.add_child(_tit("Marea Arcana", 54))
	for t in ["Un gioco di Davide La Bianca, costruito con Godot Engine (MIT)", "Modelli medievali, personaggi, animali e animazioni: Quaternius (CC0)", "Dragonessa: Mesh2Motion (CC0) · Alberi: EZ-Tree di Daniel Greenheck (MIT)", "Rocce, terreni e rovine: Poly Haven e ambientCG (CC0)", "«Nemetona_NatureBeauty» di JOJObrush e «Portal Frame» di soidev (CC BY 4.0, modificati)", "Effetti di fuoco: Babylon.js Assets (CC BY 4.0) · Fumo e rune: PlayCanvas (MIT)", "Vetrate: The Metropolitan Museum of Art, Open Access", "Suoni strumentali: FluidR3 GM (MIT) · Passi: Fantozzi's Footsteps (CC0)", "Caratteri: Alegreya, IM Fell English (OFL)", "Storia, musica, castello, interni della scuola, mappe ed effetti sonori: originali"]: var l := _lab(t, 21, Color(1, 1, 1, 0.85), f_testo); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	v.add_child(_bott("Indietro", func(): _torna("menu"))); apri("crediti", r)

func opzioni(da: String) -> void:
	var r := _sfondo(0.8); var v := _centro(r, 760, 9); v.add_child(_tit("Opzioni", 54))
	var riga := func(n: String, c: Control):
		var h := HBoxContainer.new(); var l := _lab(n, 24, CARTA, f_testo); l.custom_minimum_size.x = 330; h.add_child(l); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(c); v.add_child(h)
	var scelta := func(k: String, voci: Array):
		var o := OptionButton.new(); o.add_theme_font_override("font", f_testo); o.add_theme_font_size_override("font_size", 22); o.add_theme_stylebox_override("normal", _stile(Color(0.06, 0.09, 0.15, 0.9), Color(1, 1, 1, 0.15), 6, 14, 5)); o.get_popup().add_theme_font_override("font", f_testo); o.get_popup().add_theme_font_size_override("font_size", 22)
		for x in voci: o.add_item(x)
		o.selected = int(G.opz.get(k, 0)); o.item_selected.connect(func(i): G.opz[k] = i; G.gioco.applica_opzioni(k)); return o
	var cursore := func(k: String, a: float, b: float, st: float):
		var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = st; s.value = float(G.opz.get(k, a)); s.custom_minimum_size.y = 34; s.value_changed.connect(func(x): G.opz[k] = x; G.gioco.applica_opzioni(k)); return s
	riga.call("Qualità grafica", scelta.call("qualita", ["Bassa — portatili", "Media", "Alta", "Ultra — schede potenti"])); riga.call("Schermo", scelta.call("schermo", ["Finestra", "Schermo intero"])); riga.call("Limite di fotogrammi", scelta.call("fps", ["Sincronia verticale", "60", "120", "Nessuno"])); riga.call("Difficoltà", scelta.call("difficolta", ["Racconto", "Avventura", "Tempesta"])); riga.call("Risoluzione interna", cursore.call("scala", 0.5, 1.0, 0.05)); riga.call("Campo visivo", cursore.call("fov", 60, 95, 1)); riga.call("Sensibilità del mouse", cursore.call("mouse", 0.2, 2.5, 0.05)); riga.call("Tremolio della camera", cursore.call("scossa", 0, 1, 0.1)); riga.call("Musica", cursore.call("v_mus", 0, 1, 0.05)); riga.call("Effetti", cursore.call("v_eff", 0, 1, 0.05)); riga.call("Ambiente", cursore.call("v_amb", 0, 1, 0.05))
	var ck := CheckButton.new(); ck.button_pressed = bool(G.opz.get("inverti", false)); ck.toggled.connect(func(x): G.opz["inverti"] = x); riga.call("Inverti asse verticale", ck); v.add_child(_bott("Indietro", func(): G.gioco.salva_opzioni(); _torna(da))); apri("opzioni", r)

func negozio(tit: String, voci: Array) -> void:
	var r := _sfondo(0.7); var v := _centro(r, 720, 10); v.add_child(_tit(tit, 46)); var m := _lab("Hai %d monete" % int(G.dati.get("monete", 0)), 24, ORO, f_testo); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(m)
	for q in voci: var b := _bott("%s  —  %s" % [q[0], ("%d monete" % q[1]) if q[1] >= 0 else "già tuo"], q[2], 23); b.disabled = q[1] < 0 or q[1] > int(G.dati.get("monete", 0)); v.add_child(b); var d := _lab(q[3], 18, Color(1, 1, 1, 0.65), f_cors); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(d)
	v.add_child(_bott("A presto", chiudi)); apri("negozio", r)

var _car: Control
var _car_b: ColorRect
var _car_l: Label
func caricamento(t: String) -> void:
	if _car == null or not is_instance_valid(_car):
		_car = Control.new(); _car.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(_car); var b := ColorRect.new(); b.set_anchors_preset(Control.PRESET_FULL_RECT); var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type canvas_item;void fragment(){vec2 u=UV;vec3 c=mix(vec3(.035,.06,.13),vec3(.10,.13,.26),u.y);c=mix(c,vec3(.55,.33,.27),smoothstep(.35,.72,u.y)*.45);for(int i=0;i<5;i++){float f=float(i);float y=.62+f*.075+sin(u.x*(7.+f*2.3)+TIME*(.55+f*.12)+f*1.7)*.014+sin(u.x*(17.-f)+TIME*.8+f)*.006;c=mix(c,mix(vec3(.10,.40,.48),vec3(.02,.10,.18),f/4.)*(1.+.25*smoothstep(.02,.0,u.y-y)),smoothstep(y,y+.002,u.y));}vec2 m=(u-vec2(.74,.27))*vec2(1.78,1.);float d=length(m);c=mix(c,vec3(1.,.93,.78),smoothstep(.092,.089,d)*(1.-smoothstep(.085,.082,length(m-vec2(.038,-.02)))));c+=vec3(1.,.85,.6)*.10*exp(-d*5.);COLOR=vec4(c,1.);}"; sm.shader = sh; b.material = sm; _car.add_child(b)
		_car_l = _lab("", 26, CARTA, f_cors); _car.add_child(_car_l); _ancora(_car_l, 0.5, 0.90, 1200); var q := ColorRect.new(); q.color = Color(1, 1, 1, 0.12); q.anchor_left = 0.3; q.anchor_right = 0.7; q.anchor_top = 0.955; q.anchor_bottom = 0.955; q.offset_bottom = 4; _car.add_child(q); _car_b = ColorRect.new(); _car_b.color = ORO; _car_b.anchor_left = 0.3; _car_b.anchor_right = 0.3; _car_b.anchor_top = 0.955; _car_b.anchor_bottom = 0.955; _car_b.offset_bottom = 4; _car.add_child(_car_b); move_child(velo, -1)
	_car_l.text = t
func progresso(k: float) -> void: if _car and is_instance_valid(_car): _car_b.anchor_right = lerpf(0.3, 0.7, k)
func fine_caricamento() -> void: if _car and is_instance_valid(_car): _car.queue_free(); _car = null
