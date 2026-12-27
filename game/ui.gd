extends CanvasLayer
## Interfaccia: HUD, dialoghi, diario, mappa, menu, opzioni.
const G = preload("res://game/g.gd")
const Testi = preload("res://game/testi.gd")
const Pianta = preload("res://game/pianta.gd")
const Menu = preload("res://game/menu.gd")
const Comodi = preload("res://game/comodi.gd")
const Agio = preload("res://game/agio.gd")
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
var lab_inc: Label                 # incarico seguito, sotto l'obiettivo
var lab_cap: Label
var pan_ob: Control
var lab_prompt: Label
var lab_sugg: Label
var pan_diario: Control
var lab_diario: Label
var coda_diario: Array = []
var _it_diario := {}                # la frase del diario com'e' in italiano: serve a trovarne la voce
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
	# un'ombra leggera dietro all'obiettivo: contro un cielo di nuvole bianche le lettere si perdevano
	var om := TextureRect.new(); var og := GradientTexture2D.new(); var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); gr.colors = PackedColorArray([Color(0.01, 0.02, 0.05, 0.62), Color(0.01, 0.02, 0.05, 0.30), Color(0.01, 0.02, 0.05, 0.0)]); og.gradient = gr; og.fill = GradientTexture2D.FILL_RADIAL; og.fill_from = Vector2(0.16, 0.22); og.fill_to = Vector2(1.0, 0.22); og.width = 128; og.height = 64
	om.texture = og; om.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; om.size = Vector2(720, 230); om.position = Vector2(-30, -20); om.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(om)
	pan_ob = VBoxContainer.new(); pan_ob.position = Vector2(38, 34); pan_ob.custom_minimum_size.x = 470; hud.add_child(pan_ob); lab_cap = _lab("", 17, ORO, f_tit); pan_ob.add_child(lab_cap); lab_ob = _lab("", 23, Color.WHITE, f_testo); lab_ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lab_ob.custom_minimum_size.x = 470; pan_ob.add_child(lab_ob); lab_inc = _lab("", 19, Color(0.62, 0.90, 1.0), f_testo); lab_inc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lab_inc.custom_minimum_size.x = 470; pan_ob.add_child(lab_inc)
	for l in [lab_cap, lab_ob, lab_inc]: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72)); l.add_theme_constant_override("shadow_outline_size", 7)
	lab_prompt = _lab("", 24, Color.WHITE, f_testo); hud.add_child(lab_prompt); _ancora(lab_prompt, 0.5, 0.60, 700); lab_sugg = _lab("", 21, Color(0.86, 0.92, 1.0), f_cors); hud.add_child(lab_sugg); _ancora(lab_sugg, 0.5, 0.78, 1100)
	for l in [lab_prompt, lab_sugg]: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72)); l.add_theme_constant_override("shadow_outline_size", 7)
	pan_diario = PanelContainer.new(); pan_diario.add_theme_stylebox_override("panel", _stile(Color(0.045, 0.06, 0.10, 0.80), Color(0.93, 0.76, 0.42, 0.45), 8, 20, 10)); hud.add_child(pan_diario); lab_diario = _lab("", 23, CARTA, f_cors); lab_diario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lab_diario.custom_minimum_size.x = 720; pan_diario.add_child(lab_diario); pan_diario.anchor_left = 0.5; pan_diario.anchor_right = 0.5; pan_diario.anchor_top = 0.0; pan_diario.offset_left = -385; pan_diario.offset_right = 385; pan_diario.offset_top = 96; pan_diario.modulate.a = 0.0; pan_diario.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan_note = VBoxContainer.new(); pan_note.anchor_left = 1; pan_note.anchor_right = 1; pan_note.offset_left = -480; pan_note.offset_right = -36; pan_note.offset_top = 200; pan_note.add_theme_constant_override("separation", 10); pan_note.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pan_note)
	_crea_dialogo(); _crea_titolo()
	velo = ColorRect.new(); velo.set_anchors_preset(Control.PRESET_FULL_RECT); velo.color = Color(0, 0, 0, 1); velo.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(velo)

func _lab(t: String, s: int, c: Color, f: Font) -> Label:
	var l := Label.new(); l.text = G.tt(t); l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.42)); l.add_theme_constant_override("shadow_offset_x", 1); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 4); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

func _ancora(c: Label, x: float, y: float, w: float) -> void:
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.anchor_left = x; c.anchor_right = x; c.anchor_top = y; c.anchor_bottom = y; c.offset_left = -w / 2; c.offset_right = w / 2

func _stile(bg: Color, br: Color, r := 8, mx := 18, my := 12, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = br; s.set_border_width_all(bw); s.set_corner_radius_all(r); s.content_margin_left = mx; s.content_margin_right = mx; s.content_margin_top = my; s.content_margin_bottom = my; s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 8; return s

func _bott(t: String, f: Callable, s := 26) -> Button:
	var b := Button.new(); b.text = G.tt(t); b.add_theme_font_override("font", f_testo); b.add_theme_font_size_override("font_size", s); b.add_theme_color_override("font_color", Color(0.90, 0.90, 0.88)); b.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.52)); b.add_theme_color_override("font_focus_color", Color(1.0, 0.86, 0.52)); b.add_theme_color_override("font_pressed_color", ORO)
	b.add_theme_stylebox_override("normal", _stile(Color(0.06, 0.09, 0.15, 0.72), Color(1, 1, 1, 0.10), 6, 22, 7)); b.add_theme_stylebox_override("hover", _stile(Color(0.12, 0.16, 0.25, 0.88), Color(0.93, 0.76, 0.42, 0.8), 6, 22, 7)); b.add_theme_stylebox_override("focus", _stile(Color(0.12, 0.16, 0.25, 0.6), Color(0.93, 0.76, 0.42, 0.8), 6, 22, 7)); b.add_theme_stylebox_override("pressed", _stile(Color(0.18, 0.16, 0.12, 0.9), ORO, 6, 22, 7)); b.add_theme_stylebox_override("disabled", _stile(Color(0.05, 0.06, 0.09, 0.5), Color(1, 1, 1, 0.05), 6, 22, 7))
	b.pressed.connect(func(): G.suono.fai("s_clic", -8); if f.is_valid(): f.call()); b.mouse_entered.connect(func(): if not b.disabled: G.suono.fai("s_passa", -16)); return b

# ---------- dialoghi
func _crea_dialogo() -> void:
	pan_dial = PanelContainer.new(); pan_dial.add_theme_stylebox_override("panel", _stile(Color(0.035, 0.05, 0.085, 0.92), Color(0.93, 0.76, 0.42, 0.55), 12, 34, 22)); pan_dial.anchor_left = 0.5; pan_dial.anchor_right = 0.5; pan_dial.anchor_top = 1; pan_dial.anchor_bottom = 1; pan_dial.offset_left = -520; pan_dial.offset_right = 520; pan_dial.offset_top = -270; pan_dial.offset_bottom = -44; pan_dial.grow_vertical = Control.GROW_DIRECTION_BEGIN; add_child(pan_dial); pan_dial.visible = false
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); pan_dial.add_child(v); lab_chi = _lab("", 25, ORO, f_tit); v.add_child(lab_chi)
	lab_dice = RichTextLabel.new(); lab_dice.bbcode_enabled = false; lab_dice.fit_content = true; lab_dice.scroll_active = false; lab_dice.custom_minimum_size = Vector2(960, 76); lab_dice.add_theme_font_override("normal_font", f_testo); lab_dice.add_theme_font_size_override("normal_font_size", 27); lab_dice.add_theme_color_override("default_color", Color(0.95, 0.94, 0.90)); lab_dice.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(lab_dice)
	box_scelte = VBoxContainer.new(); box_scelte.add_theme_constant_override("separation", 6); v.add_child(box_scelte); lab_cont = _lab(G.tt("{lancia} o {usa} per continuare"), 17, Color(1, 1, 1, 0.45), f_cors); lab_cont.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.add_child(lab_cont)

func dialogo(n: Node3D, righe: Array, fine: Callable) -> void:
	dial = {"npc": n, "righe": righe.duplicate(), "fine": fine, "k": -1, "car": 0.0, "lun": 0, "scelta": false, "voce": 0.0}; G.pg.fermo = true; pan_dial.visible = true; pan_dial.modulate.a = 0.0; create_tween().tween_property(pan_dial, "modulate:a", 1.0, 0.2); coda_diario.clear(); t_diario = 0.0
	if n: _guarda(n)
	_prossima()

func _guarda(n: Node3D) -> void:
	var v: Vector3 = n.global_position + Vector3(0, 1.45 * n.scala, 0) - G.pg.cam.global_position; var y := atan2(-v.x, -v.z); var p := atan2(v.y, Vector2(v.x, v.z).length()); var tw := create_tween().set_parallel(); tw.tween_method(func(a): G.pg.yaw = a, G.pg.yaw, G.pg.yaw + wrapf(y - G.pg.yaw, -PI, PI), 0.5).set_trans(Tween.TRANS_SINE); tw.tween_property(G.pg, "pitch", p, 0.5).set_trans(Tween.TRANS_SINE)

func _persona(nome: String) -> Node3D:
	## chi parla, se e' qui davanti
	if G.storia == null or G.pg == null: return null
	for q in G.storia.npc.values(): if is_instance_valid(q) and "nome" in q and (q.nome == nome or String(q.nome).begins_with(nome + ",") or String(q.nome).begins_with(nome + " ")) and q.is_visible_in_tree() and q.global_position.distance_to(G.pg.global_position) < 14.0: return q
	return null

func _prossima() -> void:
	for c in box_scelte.get_children(): c.queue_free()
	dial.k += 1; dial.scelta = false
	if dial.k >= dial.righe.size():
		var f: Callable = dial.fine; var n = dial.npc; dial = {}; pan_dial.visible = false; G.pg.fermo = false; Agio.leggi(""); G.voci.zitte(); G.gioco.mouse(); if n and is_instance_valid(n): n.parla_t = 0.0; if n.has_method("zitto"): n.zitto()
		if f.is_valid(): f.call()
		return
	var r = dial.righe[dial.k]
	if r is Dictionary:
		dial.scelta = true; lab_cont.visible = false; lab_dice.visible_characters = -1; var i := 1
		for s in r.scelte: var b := _bott(G.Lingua.gia("%d.  %s" % [i, G.tt(s[0])]), _scegli.bind(i - 1), 24); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; box_scelte.add_child(b); i += 1
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; if G.pad: _fuoco.call_deferred(box_scelte)
		return
	var chi: String = dial.npc.nome if dial.npc else ""; var t: String
	if r is Array: chi = r[0]; t = r[1]
	else: t = r
	var tu: bool = r is Array and r[0] == "Tu"; var par: Node3D = null if tu else (dial.npc if dial.npc and chi == dial.npc.nome else _persona(chi)); if par and par != dial.get("par", dial.npc) and "scala" in par: _guarda(par)
	if par: dial.par = par
	dial.chi = par; dial.v = G.voci.di(chi, t, par); dial.poi = 0.0
	if tu and G.dati.has("nome"): chi = G.dati.nome
	t = G.tt(t)
	lab_chi.text = chi; lab_chi.add_theme_color_override("font_color", Color(0.62, 0.85, 1.0) if r is Array and r[0] == "Tu" else ORO); lab_dice.text = t; lab_dice.visible_characters = 0; dial.car = 0.0; dial.lun = t.length(); lab_cont.visible = true; dial.tu = r is Array and r[0] == "Tu"; dial.testo = t; if dial.v <= 0.0: Agio.leggi(t, 1.0 if dial.npc == null or dial.tu else float(dial.npc.get("tono") if dial.npc.get("tono") != null else 1.0))
	var ch = dial.chi if dial.chi else (dial.npc if tu or not (r is Array) else null)
	if ch and ch.has_method("battuta"):
		if dial.tu: ch.umore_ascolta()
		else: ch.battuta(t)

func _scegli(k: int) -> void:
	if dial.is_empty() or not dial.scelta: return
	var s: Array = dial.righe[dial.k].scelte[k]; if not auto_avanza: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if s.size() > 1 and s[1] is Callable and s[1].is_valid(): s[1].call()
	if not dial.is_empty(): _prossima()

func avanza() -> void:
	if dial.is_empty() or dial.scelta: return
	if dial.car < dial.lun: dial.car = dial.lun; lab_dice.visible_characters = -1
	else: G.suono.fai("s_passa", -14); G.voci.zitte(); _prossima()

# ---------- messaggi
var _ob := ""
var _inc := ""
func rinfresca() -> void:
	## la lingua e' cambiata: si riscrive quello che era gia' a schermo
	if _ob != "": obiettivo(_ob)
	incarico(_inc); lab_cont.text = G.tt("{lancia} o {usa} per continuare"); lab_sugg.text = ""
func obiettivo(t: String) -> void:
	_ob = t; lab_ob.text = G.tt(t); lab_cap.text = "RICORDO" if G.dati.has("ricordo") else "PROLOGO · SCOGLIO DI NESSUNO" if G.mondo and G.mondo.nome == "isola" else ("LIBRO TERZO · LE ISOLE SENZA NOME" if G.storia.libro() == 3 and G.storia.attuale() != "libero" else ("LE ISOLE" if G.isole and G.storia.attuale() == "libero" else ("BRUMARIA" if G.storia.attuale() == "libero" else ("LIBRO SECONDO · LA NOTTE CHE MANCA" if G.storia.libro() == 2 else "LIBRO PRIMO · BRUMARIA")))); pan_ob.modulate = Color(1.6, 1.4, 0.9); create_tween().tween_property(pan_ob, "modulate", Color.WHITE, 1.2)
func incarico(t: String) -> void: _inc = t; lab_inc.text = G.Lingua.gia("✦ " + G.tt(t)) if t != "" else ""
func diario(t: String) -> void: var o := t; t = G.tt(t); if not t in coda_diario and lab_diario.text != t: coda_diario.append(t); _it_diario[t] = o
func suggerisci(t: String, d := 6.0) -> void: lab_sugg.text = G.tt(t); _t_sugg = d
func fumetto(chi: String, t: String, d := 4.0, n: Node3D = null) -> void: var v: float = G.voci.di(chi, t, n if n else _persona(chi), "fumetto"); suggerisci(G.Lingua.gia(G.t("%s: «%s»") % [G.t(chi), G.tt(t)]), maxf(d, v + 0.7))
func notifica(t: String, ic := "") -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _stile(Color(0.045, 0.06, 0.10, 0.88), Color(0.93, 0.76, 0.42, 0.6), 8, 18, 10)); var h := HBoxContainer.new(); p.add_child(h); if ic != "" and icone.has(ic): var x := TextureRect.new(); x.texture = icone[ic]; x.custom_minimum_size = Vector2(40, 40); x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; h.add_child(x)
	var l := _lab(t, 22, CARTA, f_testo); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 380; h.add_child(l); pan_note.add_child(p); p.modulate.a = 0; var tw := p.create_tween(); tw.tween_property(p, "modulate:a", 1.0, 0.3); tw.tween_interval(4.2); tw.tween_property(p, "modulate:a", 0.0, 0.8); tw.tween_callback(p.queue_free)
	while pan_note.get_child_count() > 4: var c := pan_note.get_child(0); pan_note.remove_child(c); c.queue_free()
var _med: Control
var _med_id := ""
func medaglia(id: String) -> void:
	## una medaglia appena guadagnata: scende dall'alto, luccica, dice che cosa apre
	if is_instance_valid(_med): _med.queue_free()
	var T = load("res://game/traguardi.gd"); var q: Array = T.riga(id); var p := PanelContainer.new(); _med = p; _med_id = id; p.add_theme_stylebox_override("panel", _stile(Color(0.045, 0.06, 0.10, 0.93), Color(ORO, 0.8), 14, 22, 12, 2)); p.anchor_left = 0.5; p.anchor_right = 0.5; p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.offset_top = -160; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(p); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 18); p.add_child(h); var d: ColorRect = T.disco(id, 92); h.add_child(d)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 0); h.add_child(v); v.add_child(_lab(["Medaglia di bronzo", "Medaglia d'argento", "Medaglia d'oro", "Medaglia di madreperla"][q[1]], 18, ORO, f_tit)); v.add_child(_lab(q[2], 29, Color.WHITE, f_bold)); v.add_child(_lab(q[3], 19, Color(1, 1, 1, 0.78), f_testo)); for z in T.premi(id): v.add_child(_lab("%s: %s" % [z[0], z[1]], 19, Color(0.62, 0.90, 1.0), f_cors))
	G.suono.fai("s_sigillo", -3, 1.15); G.suono.fai("s_stella", -8, 0.8); var tw := p.create_tween(); tw.tween_property(p, "offset_top", 92.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_method(func(x): (d.material as ShaderMaterial).set_shader_parameter("lampo", x), 0.0, 1.0, 1.1); tw.tween_interval(3.6); tw.tween_property(p, "modulate:a", 0.0, 0.7); tw.tween_callback(func(): _med_id = ""; p.queue_free())
func _crea_titolo() -> void:
	pan_tit = VBoxContainer.new(); pan_tit.set_anchors_preset(Control.PRESET_FULL_RECT); pan_tit.alignment = BoxContainer.ALIGNMENT_CENTER; pan_tit.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(pan_tit); lab_t1 = _lab("", 82, Color(1, 0.95, 0.84), f_tit); lab_t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lab_t2 = _lab("", 28, ORO, f_cors); lab_t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; pan_tit.add_child(lab_t1); pan_tit.add_child(lab_t2); pan_tit.modulate.a = 0
var _tw_tit: Tween
func togli_titolo() -> void:
	if _tw_tit and _tw_tit.is_valid(): _tw_tit.kill()
	pan_tit.modulate.a = 0.0
func titolo(a: String, b := "", d := 3.6) -> void: lab_t1.text = G.tt(a); lab_t2.text = G.tt(b); togli_titolo(); var tw := pan_tit.create_tween(); _tw_tit = tw; tw.tween_property(pan_tit, "modulate:a", 1.0, 1.0); tw.tween_interval(d); tw.tween_property(pan_tit, "modulate:a", 0.0, 1.2)
func dissolvi(a: float, t: float) -> void:
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE; var tw := velo.create_tween(); tw.tween_property(velo, "color:a", a, t); await tw.finished
func grandezza() -> void:
	## testi piu' grandi per chi gioca dal divano
	var k: float = [1.0, 1.22, 1.45][clampi(int(G.opz.get("testi", 0)), 0, 2)]
	for q in [[lab_dice, 27], [lab_sugg, 21], [lab_ob, 23], [lab_inc, 19], [lab_cap, 17], [lab_prompt, 24], [lab_diario, 23], [lab_chi, 25], [lab_cont, 17]]: q[0].add_theme_font_size_override("normal_font_size" if q[0] is RichTextLabel else "font_size", int(q[1] * k))
	pan_dial.offset_left = -520 * lerpf(1.0, k, 0.6); pan_dial.offset_right = 520 * lerpf(1.0, k, 0.6); lab_dice.custom_minimum_size.x = 960 * lerpf(1.0, k, 0.6)
func grandezza_su(l: Label, n: int) -> void: l.add_theme_font_size_override("font_size", int(n * ([1.0, 1.22, 1.45][clampi(int(G.opz.get("testi", 0)), 0, 2)] as float)))
func lampo_danno(k: float) -> void: _dol = maxf(_dol, k)
func lampo_mana() -> void: _mana_l = 1.0
var _colpo_q := 1.0
func segno_colpo(m: bool, q := 1.0) -> void: _colpo = 1.0; _colpo_m = m; _colpo_q = q
func agg_incantesimi() -> void: disegno.queue_redraw()
var lab_fps: Label
func conta(fps: float, gpu: float, picco: float, sc: float) -> void:
	if not bool(G.opz.get("conta", false)):
		if lab_fps: lab_fps.queue_free(); lab_fps = null
		return
	if lab_fps == null: lab_fps = _lab("", 16, Color(0.7, 1.0, 0.75), f_sans); lab_fps.position = Vector2(38, 8); add_child(lab_fps)
	lab_fps.text = "%d fps  ·  scheda %.1f ms  ·  picco %.0f ms  ·  risoluzione %d%%  ·  %s" % [int(round(fps)), gpu, picco, int(sc * 100), RenderingServer.get_video_adapter_name()]
var _segn := {}
func segnala(t: String, c: Color) -> void: _segn = {"t": G.tt(t), "c": c, "k": 1.0}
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
			dial.car += dt * (46.0 if not auto_avanza else 4000.0); lab_dice.visible_characters = int(dial.car); dial.voce -= dt; if dial.v <= 0.0 and dial.npc and not dial.tu and int(dial.car) < dial.lun and dial.npc.has_method("lettera"): dial.npc.lettera(dial.testo[int(dial.car)])
			if dial.voce <= 0.0 and dial.v <= 0.0 and not dial.tu: dial.voce = 0.085; var n = dial.npc; if n: n.parla_t = 0.4; G.suono.voce(n.global_position + Vector3(0, 1.5, 0), n.tono) ; 
		elif auto_avanza: _prossima()
		elif dial.v > 0.0 and not G.voci.parla() and bool(G.opz.get("scorri", true)):      # finita la voce, si va avanti da soli
			dial.poi += dt; if dial.poi > 0.4: _prossima()
	elif not dial.is_empty() and auto_avanza: _scegli(0)
	# diario
	var ag := (196.0 if not rivale.is_empty() else 96.0) + (172.0 if is_instance_valid(_med) else 0.0); if pan_diario.offset_top != ag: pan_diario.offset_top = ag; pan_diario.offset_bottom = ag
	if t_diario > 0.0: t_diario -= dt; pan_diario.modulate.a = G.segui(pan_diario.modulate.a, 1.0 if t_diario > 0.5 else 0.0, 7, dt)
	else:
		pan_diario.modulate.a = G.segui(pan_diario.modulate.a, 0.0, 7, dt)
		if not coda_diario.is_empty() and dial.is_empty() and schermo == null and G.gioco and G.gioco.in_gioco and not G.voci.parla(): var t: String = coda_diario.pop_front(); lab_diario.text = t; pan_diario.size.y = 0; t_diario = maxf(2.6 + t.length() * 0.055, G.voci.di("Diario", _it_diario.get(t, t), null, "diario") + 0.9); _it_diario.erase(t); G.suono.fai("s_pagina", -14, 1.2)
	_t_sugg -= dt; lab_sugg.modulate.a = clampf(_t_sugg * 1.5, 0, 1); _dol = maxf(_dol - dt * 0.9, 0); _mana_l = maxf(_mana_l - dt * 2.0, 0); _colpo = maxf(_colpo - dt * 4.0, 0)
	if G.pg and G.cielo: var b: ShaderMaterial = bordo.material; b.set_shader_parameter("dolore", clampf(_dol + (1.0 - G.pg.vita / G.pg.vita_max) * 0.45 if G.gioco and G.gioco.in_gioco else 0.0, 0, 1)); b.set_shader_parameter("acqua", 1.0 if G.cielo.sotto else 0.0)
	for l: Label in [lab_cap, lab_ob, lab_inc, lab_sugg, lab_prompt]: l.visible = l.text != ""
	if hud.visible: disegno.queue_redraw()

func _disegna() -> void:
	if G.pg == null or G.mondo == null: return
	var S := disegno.size; var c := S * 0.5; var dg: bool = not dial.is_empty()
	# mirino
	if not dg and schermo == null:
		var h: bool = not (G.dati.get("incantesimi", []) as Array).is_empty(); var col: Color = G.magia.colore(G.magia.scelto) if h else Color.WHITE
		disegno.draw_circle(c, 2.6, Color(0, 0, 0, 0.4)); disegno.draw_circle(c, 1.9, Color(1, 1, 1, 0.92)); if h: disegno.draw_arc(c, 11 + G.magia.attesa * 9.0, 0, TAU, 40, Color(col, 0.55), 1.6, true)
		if _colpo > 0.0:
			var k := 9.0 + (1.0 - _colpo) * 8.0 + (2.0 if _colpo_q > 1.12 else 0.0); var cc := Color(1, 1, 1, _colpo)
			if _colpo_m: cc = Color(1.0, 0.35, 0.25, _colpo)
			elif _colpo_q > 1.12: cc = Color(1.0, 0.82, 0.30, _colpo)
			elif _colpo_q < 0.9: cc = Color(0.55, 0.62, 0.72, _colpo)
			var lu := 15.0 if _colpo_q > 1.12 or _colpo_m else (5.0 if _colpo_q < 0.9 else 9.0)      # anche la forma dice com'e' andata: lungo forte, corto debole
			for a in 4: var d := Vector2.from_angle(PI / 4 + a * PI / 2); disegno.draw_line(c + d * k, c + d * (k + lu), cc, 2.4, true)
			if _colpo_m: disegno.draw_arc(c, k + 4.0, 0, TAU, 32, cc, 2.0, true)
	_bussola(S)
	if dg: return
	if not _segn.is_empty(): _segn.k -= get_process_delta_time() * 1.4; if _segn.k > 0.0: disegno.draw_string(f_tit, Vector2(c.x - 300, c.y - 70 - (1.0 - _segn.k) * 34), _segn.t, HORIZONTAL_ALIGNMENT_CENTER, 600, 34, Color(_segn.c, clampf(_segn.k * 2.0, 0, 1)))
	if not quadrante.is_empty():
		var q := Vector2(c.x, S.y * 0.70); var R := 66.0; disegno.draw_circle(q, R + 14, Color(0.03, 0.05, 0.09, 0.72)); disegno.draw_arc(q, R, 0, TAU, 64, Color(1, 1, 1, 0.22), 9.0, true); var z: float = -float(quadrante.z) - PI / 2; disegno.draw_arc(q, R, z - quadrante.l * 0.5, z + quadrante.l * 0.5, 24, Color(0.45, 1.0, 0.6, 0.95), 11.0, true); var a: float = -float(quadrante.a) - PI / 2; disegno.draw_line(q + Vector2.from_angle(a) * 22, q + Vector2.from_angle(a) * (R + 9), Color(1, 0.9, 0.55), 4.5, true); disegno.draw_string(f_tit, q + Vector2(-40, 10), "%d/%d" % [quadrante.n, quadrante.tot], HORIZONTAL_ALIGNMENT_CENTER, 80, 26, Color(1, 0.95, 0.84)); disegno.draw_string(f_bold, q + Vector2(-90, R + 42), G.tt("{usa} quando passa sul verde"), HORIZONTAL_ALIGNMENT_CENTER, 180, 17, Color(1, 1, 1, 0.8))
	if not rivale.is_empty() and not (rivale.vita as Callable).is_valid(): rivale = {}      # chi lo comandava non c'e' piu'
	if not rivale.is_empty():
		var v: float = rivale.vita.call(); var w := 460.0; _barra(Vector2(c.x - w / 2, 128), w, 12, v, rivale.col, (rivale.col as Color).lightened(0.35)); disegno.draw_string(f_tit, Vector2(c.x - 300, 118), G.t(rivale.nome), HORIZONTAL_ALIGNMENT_CENTER, 600, 26, Color(1, 0.95, 0.84)); if rivale.get("sotto", "") != "": disegno.draw_string(f_cors, Vector2(c.x - 300, 162), G.t(rivale.sotto), HORIZONTAL_ALIGNMENT_CENTER, 600, 19, Color(1, 1, 1, 0.75))
	# vita e mana
	var x := 40.0; var y := S.y - 62.0; _barra(Vector2(x, y), 270, 13, G.pg.vita / G.pg.vita_max, Color(0.80, 0.22, 0.22), Color(1.0, 0.45, 0.38)); _barra(Vector2(x, y + 22), 270 * clampf(G.pg.mana_max / 100.0, 1.0, 1.7), 9, G.pg.mana / G.pg.mana_max, Color(0.22, 0.42, 0.85).lerp(Color(1, 0.3, 0.3), _mana_l), Color(0.50, 0.78, 1.0))
	var inf: String = G.tt("    Infusi %d ({infuso})") % int(G.dati.infusi) if G.dati.has("infusi") else ""
	disegno.draw_string(f_sans, Vector2(x, y - 12), G.t("Stelle %d/24    Monete %d%s" % [(G.dati.get("stelle", []) as Array).size(), int(G.dati.get("monete", 0)), inf] if G.mondo.nome == "brumaria" else (("Bottiglie %d/10    Monete %d%s" % [(G.dati.get("bottiglie3", []) as Array).size(), int(G.dati.get("monete", 0)), inf]) if G.isole else "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.92, 0.7, 0.8))
	# scafo e fiato: solo quando contano
	var yb := y - 44.0
	if G.isole and G.pg.modo == "barca" and (G.barca.scafo < G.barca.scafo_max() - 0.5 or G.storia.attuale() == "muta3"): _barra(Vector2(x, yb), 270, 9, G.barca.scafo / G.barca.scafo_max(), Color(0.72, 0.48, 0.24), Color(1.0, 0.78, 0.48)); disegno.draw_string(f_sans, Vector2(x + 280, yb + 10), G.t("Barca"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.92, 0.7, 0.8)); yb -= 22.0
	if G.pg.immerso and not G.dati.get("bolla", false): _barra(Vector2(x, yb), 270, 9, G.pg.fiato / 100.0, Color(0.30, 0.75, 0.80), Color(0.65, 1.0, 1.0)); disegno.draw_string(f_sans, Vector2(x + 280, yb + 10), G.t("Fiato"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.8, 1, 1, 0.8))
	# incantesimi
	var l: Array = G.magia.ORDINE.filter(G.magia.conosce); var w := 58.0; var x0 := c.x - (l.size() * (w + 9) - 9) * 0.5      # al centro: a destra c'e' la mano
	for i in l.size():
		var s: String = l[i]; var se: bool = s == G.magia.scelto; var r := Rect2(x0 + i * (w + 9), S.y - 40 - w - (8 if se else 0), w, w); var col: Color = G.magia.colore(s)
		disegno.draw_style_box(_box_inc(se, col), r); disegno.draw_texture_rect(icone[s], r.grow(-11), false, (Color(0.5, 0.35, 0.8, 0.25) if G.magia.muti.has(s) else (Color(col.r, col.g, col.b, 1.0) if se else Color(1, 1, 1, 0.62)))); disegno.draw_string(f_sans, r.position + Vector2(5, 15), str(G.magia.ORDINE.find(s) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.75))
	if l.size() > 0: var n: Dictionary = G.magia.INFO[G.magia.scelto]; disegno.draw_string_outline(f_tit, Vector2(c.x - 200, S.y - 40 - w - 19), G.t(n.nome), HORIZONTAL_ALIGNMENT_CENTER, 400, 25, 6, Color(0, 0, 0, 0.45)); disegno.draw_string(f_tit, Vector2(c.x - 200, S.y - 40 - w - 19), G.t(n.nome), HORIZONTAL_ALIGNMENT_CENTER, 400, 25, G.magia.colore(G.magia.scelto).lightened(0.35))

var _sb := {}
func _box_inc(se: bool, c: Color) -> StyleBoxFlat:
	var k := str(se)
	if not _sb.has(k): _sb[k] = _stile(Color(0.04, 0.06, 0.10, 0.78), Color(1, 1, 1, 0.14), 9, 0, 0, 2 if se else 1)
	if se: (_sb[k] as StyleBoxFlat).border_color = Color(c, 0.95)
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
		if G.Lingua.en: t = "W" if t == "O" else G.t(t)
		if t != "": disegno.draw_string(f_bold, Vector2(px - 20, y + 4), t, HORIZONTAL_ALIGNMENT_CENTER, 40, 22 if t.length() == 1 else 16, Color(1, 0.95, 0.85, al * 0.95))
		else: disegno.draw_line(Vector2(px, y + 5), Vector2(px, y + 12), Color(1, 1, 1, al * 0.4), 1.0, true)
	var m: Vector3 = G.storia.meta_attuale(); var se: Vector3 = G.gioco.segnalino; var lista := [[m, ORO, true]]; if se != Vector3.INF: lista.append([se, Color(0.5, 0.85, 1.0), false])
	var mi: Vector3 = G.incarichi.meta(); if mi != Vector3.INF: lista.append([mi, Color(0.62, 0.92, 1.0), false])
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
	if is_instance_valid(_med) and _med_id != "": _med.queue_free(); load("res://game/traguardi.gd")._coda.push_front(_med_id); _med_id = ""
	chiudi(false); nome_schermo = n; schermo = c; c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c); move_child(velo, -1); c.modulate.a = 0; c.create_tween().tween_property(c, "modulate:a", 1.0, 0.18); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; if G.pad: _fuoco.call_deferred(c)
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

func chiedi_nome(f: Callable, sopra := "Lo Specchio si increspa. Le tue labbra si muovono da sole.", titolo_ := "Qual è il tuo nome?", bot := "È il mio nome", vuoto := "Scrivi il tuo nome", se_no := "Nessuno") -> void:
	var r := _sfondo(0.5); var v := _centro(r, 640, 18); var a := _lab(sopra, 26, CARTA, f_cors); var b := _lab(titolo_, 58, Color.WHITE, f_tit)
	for x in [a, b]: x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(x)
	var e := LineEdit.new(); e.max_length = 18; e.placeholder_text = vuoto; e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_theme_font_override("font", f_testo); e.add_theme_font_size_override("font_size", 36); e.add_theme_stylebox_override("normal", _stile(Color(0.05, 0.08, 0.13, 0.9), ORO, 8, 20, 10)); e.add_theme_stylebox_override("focus", _stile(Color(0.08, 0.12, 0.18, 0.95), ORO, 8, 20, 10, 2)); v.add_child(e)
	var ok := func(_t := ""):
		var n := e.text.strip_edges()
		if n.length() < 1: n = se_no
		chiudi(); f.call(n)
	e.text_submitted.connect(ok); var bt := _bott(bot, ok); bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(bt); G.pg.fermo = true; apri("nome", r); e.grab_focus()
	if auto_avanza: e.text = "Davide" if se_no == "Nessuno" else "Casa Storta"; ok.call_deferred()

const Diario = preload("res://game/diario.gd")
func mostra_diario(pag := 0) -> void: Diario.mostra(self, pag)

func mostra_mappa(mondo := false) -> void:
	if G.in_scuola() and not mondo: Pianta.mostra(self); return
	var r := _sfondo(0.85); var S := get_viewport().get_visible_rect().size; var L := S.y - 70.0; var m := TextureRect.new(); m.texture = load("res://assets/ui/mappa_%s.webp" % G.mondo.nome); m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; m.size = Vector2(L, L); m.position = Vector2((S.x - L) / 2 - 140, 35); r.add_child(m); var me: float = G.mondo.meta; var P := func(p: Vector3) -> Vector2: return Vector2((p.x + me) / (2 * me), (p.z + me) / (2 * me)) * L
	var ink := Color(0.22, 0.13, 0.08); var nomi := {}
	match G.mondo.nome:
		"isola": nomi = {"tobia": "Capanna di Tobia", "tempio": "Tempio", "rovi": "Giardino di spine", "vento": "Rupe del vento", "faro": "Faro", "rune": "Cerchio di rune"}
		"brumaria": nomi = {"portolume": "Portolume", "colledoro": "Colledoro", "selva": "Selva Sussurrante", "madre": "Quercia Madre", "cerchio": "I Monoliti", "fangombra": "Fangombra", "ambra": "Valle d'Ambra", "rovine": "Vetusta", "monastero": "Monastero", "brinalba": "Brinalba", "borgosalice": "Borgosalice", "astralba": "Astralba", "lago": "Lago Specchio", "isola1": "Isola del Pescatore", "isola2": "Isola del Sonno", "isola3": "Isola Lunga", "fonte": "Fonte Gelata"}
		_: _carta_isole(m, P, me)
	for k in nomi: _scritta(m, nomi[k], P.call(G.luoghi.P[k]), k in ["portolume", "astralba", "colledoro", "borgosalice"], ink, k in ["selva", "fangombra", "ambra", "brinalba", "lago"])
	var d := Control.new(); d.size = m.size; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(d)
	d.draw.connect(func():
		var q: Vector3 = G.storia.meta_attuale(); if q != Vector3.INF: var p: Vector2 = P.call(q); d.draw_circle(p, 11, Color(0.75, 0.12, 0.08, 0.25)); d.draw_colored_polygon([p + Vector2(0, -11), p + Vector2(8, 0), p + Vector2(0, 11), p + Vector2(-8, 0)], Color(0.80, 0.15, 0.10))
		for id in G.incarichi.lav: for z in G.incarichi.punti(id): var p: Vector2 = P.call(z); d.draw_colored_polygon([p + Vector2(0, -9), p + Vector2(7, 0), p + Vector2(0, 9), p + Vector2(-7, 0)], Color(0.05, 0.45, 0.62) if id == G.incarichi.scelto else Color(0.25, 0.42, 0.5, 0.7))
		if G.gioco.segnalino != Vector3.INF: var p: Vector2 = P.call(G.gioco.segnalino); d.draw_circle(p, 7, Color(0.1, 0.35, 0.65)); d.draw_arc(p, 12, 0, TAU, 24, Color(0.1, 0.35, 0.65), 2.0, true)
		if G.barca.pronta and G.pg.modo != "barca": var p: Vector2 = P.call(G.barca.global_position); d.draw_colored_polygon([p + Vector2(-8, 1), p + Vector2(8, 1), p + Vector2(4, 6), p + Vector2(-4, 6)], ink); d.draw_line(p + Vector2(0, 1), p + Vector2(0, -9), ink, 1.6); d.draw_colored_polygon([p + Vector2(1, -9), p + Vector2(7, -1), p + Vector2(1, -1)], ink)
		var a: Vector2 = P.call(G.pg.global_position); var y: float = -G.pg.yaw; var R := Transform2D(y, a); d.draw_colored_polygon([R * Vector2(0, -14), R * Vector2(9, 9), R * Vector2(0, 4), R * Vector2(-9, 9)], Color(0.10, 0.22, 0.55)); d.draw_polyline([R * Vector2(0, -14), R * Vector2(9, 9), R * Vector2(0, 4), R * Vector2(-9, 9), R * Vector2(0, -14)], Color(1, 1, 1, 0.85), 1.5, true))
	for g in G.gioco.guide:
		if not (G.dati.get("guide", []) as Array).has(g.id): continue
		var b := Button.new(); b.text = "◈"; b.flat = true; b.add_theme_font_size_override("font_size", 26); b.add_theme_color_override("font_color", Color(0.05, 0.35, 0.50)); b.add_theme_color_override("font_hover_color", Color(0.0, 0.65, 0.85)); m.add_child(b); b.size = Vector2(36, 36); b.position = P.call(g.pos) - Vector2(18, 22); b.tooltip_text = "Viaggia: " + g.nome; b.pressed.connect(func(): chiudi(); G.gioco.salta_a(g))
	m.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index in [1, 2]: var p: Vector2 = e.position / L * 2 * me - Vector2(me, me); G.gioco.segna(Vector3(p.x, maxf(G.alt(p.x, p.y), 0) + 2, p.y) if e.button_index == 1 else Vector3.INF); d.queue_redraw())
	m.mouse_filter = Control.MOUSE_FILTER_STOP; var v := VBoxContainer.new(); v.position = Vector2(m.position.x + L + 26, 60); v.custom_minimum_size.x = 250; v.add_theme_constant_override("separation", 12); r.add_child(v); v.add_child(_lab({"brumaria": "Brumaria", "arcipelago": "Isole Senza Nome" if G.isole == null or not G.isole.ha("ultima") else "Le Isole di Marea"}.get(G.mondo.nome, "Scoglio di Nessuno"), 38, CARTA, f_tit)); if G.isole: v.add_child(_lab("Nomi ritrovati: %d su 6" % G.isole.nomi().size(), 21, ORO, f_cors))
	for t in ["Freccia blu: sei qui", "Rombo rosso: il prossimo passo", "Clic: metti un segnalino", "Clic destro: toglilo"] + (["◈ Pietre-guida: clic per viaggiare. Si svegliano passandoci accanto"] if G.mondo.nome != "isola" else []): var l := _lab(t, 19, Color(1, 1, 1, 0.75), f_testo); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 250; v.add_child(l)
	v.add_child(_bott("Chiudi", chiudi, 22)); apri("mappa", r)

func _scritta(m: Control, t: String, p: Vector2, gr: bool, col: Color, su := false) -> Label:
	var l := _lab(t, 21 if gr else 16, col, f_tit); l.add_theme_color_override("font_shadow_color", Color(0.95, 0.9, 0.78, 0.8)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 0); l.add_theme_constant_override("shadow_outline_size", 7); m.add_child(l); l.position = p - Vector2(l.get_minimum_size().x / 2, 8 if su else -7); return l
func _carta_isole(m: TextureRect, P: Callable, me: float) -> void:
	## la carta comincia bianca: l'inchiostro arriva dove sei stato, i nomi quando li ritrovi
	var ma := ShaderMaterial.new(); ma.shader = load("res://game/mats.gd").sh("carta"); ma.set_shader_parameter("piena", m.texture); m.texture = load("res://assets/ui/mappa_vuota.webp"); m.material = ma; var c := PackedVector3Array(); var v := PackedFloat32Array()
	for q in G.isole.carta():
		var a: Vector2 = P.call(q.p) / m.size.x; c.append(Vector3(a.x, a.y, float(q.r) / (2.0 * me))); v.append(1.0 if q.vista else 0.0); if not q.vista: continue
		_scritta(m, q.nome, P.call(q.p + Vector3(0, 0, float(q.r) * 0.62)), q.vero, Color(0.22, 0.13, 0.08) if q.vero else Color(0.35, 0.27, 0.22, 0.85))
	while c.size() < 8: c.append(Vector3(-9, -9, 0.0)); v.append(0.0)
	ma.set_shader_parameter("isole", c); ma.set_shader_parameter("viste", v)

func _esci() -> void:
	var Ri = load("res://game/ricordi.gd")
	if Ri.dentro(): Ri.lascia()
	else: G.gioco.al_menu()
func menu_pausa() -> void:
	var Ri = load("res://game/ricordi.gd"); var in_r: bool = Ri.dentro()
	if nome_schermo == "" and G.rapporto: G.rapporto.scatta()
	var r := _sfondo(0.62); var v := _centro(r, 420, 10); v.add_child(_tit("Pausa", 60)); for q in [["Riprendi", chiudi], ["Diario", mostra_diario], ["Mappa", mostra_mappa], ["Modalità foto", func(): chiudi(); G.gioco.foto()], ["Opzioni", func(): opzioni("pausa")], ["Comandi", func(): comandi("pausa")], ["Rapporto di gioco", func(): G.rapporto.mostra(self, "pausa")], ["Sono incastrato", func(): chiudi(); G.gioco.sblocca()], ["Lascia il ricordo" if in_r else "Salva e torna al menu", _esci]]: v.add_child(_bott(q[0], q[1]))
	apri("pausa", r)
func _tit(t: String, s: int) -> Label: var l := _lab(t, s, Color(1, 0.95, 0.84), f_tit); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l

func menu_principale(_ha := false) -> void: Menu.principale(self)

func _torna(da: String) -> void:
	match da:
		"menu": G.gioco.mostra_menu()
		"pausa": menu_pausa()
		"partite": Menu.partite(self, "menu")
		_: chiudi()
func conferma(t: String, f: Callable, da: String, si := "Sì, da capo") -> void:
	var r := _sfondo(0.7); var v := _centro(r, 560, 16); var l := _lab(t, 28, CARTA, f_testo); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 560; v.add_child(l); v.add_child(_bott(si, f)); v.add_child(_bott("Annulla", func(): _torna(da))); apri("conferma", r)
func comandi(da: String) -> void: Menu.comandi(self, da)
var _com_da := "menu"
var _catt := ""                     # comando che aspetta un tasto nuovo
var _catt_b: Button
var _catt_t := 0
func cattura(a: String, b: Button) -> void:
	if _catt != "" and is_instance_valid(_catt_b): _catt_b.text = Comodi.nome_di(Comodi.attuale(_catt))
	_catt = a; _catt_b = b; _catt_t = Engine.get_process_frames(); b.text = G.tt("Premi un tasto…"); b.release_focus()
func _input(e: InputEvent) -> void:
	# tastiera o controller? i nomi dei tasti cambiano da soli
	var era: bool = G.pad
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5): G.pad = true
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 6.0): G.pad = false
	if era != G.pad: lab_cont.text = G.tt("{lancia} o {usa} per continuare")
	if _catt != "":
		if Engine.get_process_frames() <= _catt_t + 1: return
		var q := {}
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode != KEY_ESCAPE: q = {"k": e.physical_keycode}
			else: _catt = ""; get_viewport().set_input_as_handled(); Menu.comandi(self, _com_da)
		elif e is InputEventMouseButton and e.pressed and e.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: q = {"m": e.button_index}
		if not q.is_empty(): var a := _catt; _catt = ""; get_viewport().set_input_as_handled(); Comodi.riassegna(a, q); G.suono.fai("s_clic", -8); G.gioco.salva_opzioni(); Menu.comandi(self, _com_da)
		return
	# col controller, senza niente di scelto: si parte dalla prima voce
	if G.pad and e.is_pressed() and get_viewport().gui_get_focus_owner() == null:
		if schermo and is_instance_valid(schermo): _fuoco(schermo)
		elif not dial.is_empty() and dial.scelta: _fuoco(box_scelte)
func _fuoco(c: Node) -> void:
	for b in c.find_children("*", "Button", true, false): if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE: b.grab_focus(); return
func crediti() -> void:
	var r := _sfondo(0.85); var v := _centro(r, 900, 7); v.add_child(_tit("Marea Arcana", 54))
	for t in ["Un gioco di Davide La Bianca, costruito con Godot Engine (MIT)", "Animazioni e sagome degli animali: Quaternius (CC0)", "Volti, corpi, capelli e mani: MakeHuman (CC0) · Dragonessa, serpenti, gabbiani e gesti: Mesh2Motion (CC0)", "Alberi: EZ-Tree di Daniel Greenheck (MIT) · Corteccia di betulla: Jakob Holmelund (MIT)", "Terreni, pietre, legni, stoffe, piante, navi e oggetti scansionati dal vero: Poly Haven e ambientCG (CC0)", "«Nemetona_NatureBeauty» di JOJObrush e «Portal Frame» di soidev (CC BY 4.0, modificati)", "Effetti di fuoco: Babylon.js Assets (CC BY 4.0) · Fumo e rune: PlayCanvas (MIT)", "Vetrate: The Metropolitan Museum of Art, Open Access · Icone delle medaglie: game-icons.net (CC BY 3.0)", "Suoni strumentali: FluidR3 GM (MIT) · Passi: Fantozzi's Footsteps (CC0)", "Caratteri: Alegreya, IM Fell English (OFL)", "Voci sintetiche: Supertonic 3 di Supertone (OpenRAIL-M)", "Storia, musica, castello, scuola, isole, la tartaruga, la Muta, abiti, mappe ed effetti sonori: originali"]: var l := _lab(t, 21, Color(1, 1, 1, 0.85), f_testo); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	v.add_child(_bott("Indietro", func(): _torna("menu"))); apri("crediti", r)

func opzioni(da: String) -> void: Menu.opzioni(self, da)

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
