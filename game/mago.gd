extends RefCounted
## L'aspetto del mago: veste, legno, colore della magia e della pelle. Quasi tutto si guadagna con le medaglie.
const G = preload("res://game/g.gd")
const Testi = preload("res://game/testi.gd")
# chiave, nome, stoffa, fodera, filo, medaglia che la sblocca, filo che brilla
const VESTI := [
	["mare", "Blu marea", Color(0.16, 0.24, 0.47), Color(0.62, 0.22, 0.26), Color(0.93, 0.80, 0.53), "", 0.0],
	["casa", "I colori della tua Casa", Color.WHITE, Color.WHITE, Color.WHITE, "casa", 0.0],
	["sabbia", "Tela di naufrago", Color(0.62, 0.53, 0.40), Color(0.36, 0.30, 0.24), Color(0.45, 0.26, 0.16), "isola", 0.0],
	["fondale", "Verde fondale", Color(0.13, 0.38, 0.32), Color(0.70, 0.62, 0.42), Color(0.78, 0.86, 0.82), "pesci", 0.0],
	["brace", "Rosso brace", Color(0.43, 0.075, 0.07), Color(0.16, 0.09, 0.09), Color(0.97, 0.76, 0.40), "parate", 0.0],
	["notte", "Mezzanotte in punto", Color(0.115, 0.115, 0.16), Color(0.40, 0.26, 0.62), Color(0.85, 0.88, 0.95), "libro2", 0.0],
	["schiuma", "Bianco schiuma", Color(0.86, 0.87, 0.86), Color(0.24, 0.42, 0.60), Color(0.90, 0.72, 0.38), "libro3", 0.0],
	["abisso", "Pelle d'abisso", Color(0.05, 0.15, 0.19), Color(0.03, 0.08, 0.10), Color(0.45, 0.98, 0.92), "ricordi", 1.0],
	["aurora", "Seta d'aurora", Color(0.30, 0.28, 0.52), Color(0.22, 0.52, 0.52), Color(0.98, 0.86, 0.96), "tutto", 1.0],
	["paese", "Giubba del buon vicino", Color(0.30, 0.34, 0.16), Color(0.52, 0.26, 0.12), Color(0.95, 0.78, 0.36), "chiavi", 0.0]]
const LEGNI := [
	[0, "Quella che ti ha scelto", ""],
	[4, "Corallo del re granchio", "incarichi"],
	[5, "Corno di narvalo", "barca"],
	[6, "Vetro di faro", "stelle"],
	[8, "Tentacolo della Muta", "libro3"],
	[7, "Oro di marea", "maestro"]]
const MAGIE := [
	["", "La sua", Color.WHITE, ""],
	["miele", "Miele", Color(1.0, 0.72, 0.28), "bottiglie"],
	["alga", "Luce d'alga", Color(0.36, 1.0, 0.62), "bestie"],
	["corallo", "Corallo", Color(1.0, 0.42, 0.44), "circolo"],
	["luna", "Luna piena", Color(0.80, 0.88, 1.0), "scopa"],
	["viola", "Temporale", Color(0.66, 0.36, 1.0), "unioni"],
	["aurora", "Aurora", Color(0.5, 1.0, 0.8), "ancora"],
	["lucciola", "Lucciola", Color(0.80, 1.0, 0.32), "lavori"]]
const PELLI := [["Conchiglia", Color(0.87, 0.70, 0.61)], ["Pesca", Color(0.82, 0.61, 0.50)], ["Sabbia", Color(0.76, 0.56, 0.43)], ["Miele", Color(0.67, 0.47, 0.34)], ["Ambra", Color(0.55, 0.37, 0.26)], ["Castagna", Color(0.42, 0.27, 0.19)], ["Ebano", Color(0.28, 0.18, 0.13)]]

static func ha(k: String, d := 0) -> Variant:
	var m: Dictionary = G.dati.get("mago", {}) if G.dati else {}; return m.get(k, d)
static func metti(k: String, v: Variant) -> void:
	if not G.dati.has("mago"): G.dati.mago = {}
	G.dati.mago[k] = v; applica()

static func libera(med: String) -> bool: return med == "" or load("res://game/traguardi.gd").ha(med)

static func veste() -> Dictionary:
	var i := clampi(int(ha("veste")), 0, VESTI.size() - 1); var v: Array = VESTI[i]
	if v[0] == "casa":
		var c := int(G.dati.get("casa", 0)) % 3; return {"stoffa": [Color(0.70, 0.46, 0.13), Color(0.07, 0.34, 0.36), Color(0.30, 0.17, 0.47)][c], "fodera": [Color(0.34, 0.14, 0.10), Color(0.60, 0.66, 0.60), Color(0.12, 0.12, 0.18)][c], "filo": [Color(1.0, 0.90, 0.62), Color(0.86, 0.80, 0.56), Color(0.86, 0.84, 0.95)][c], "luce": 0.0, "aurora": 0.0}
	return {"stoffa": v[2], "fodera": v[3], "filo": v[4], "luce": v[6], "aurora": 1.0 if v[0] == "aurora" else 0.0}

static func legno(n: int) -> int:
	var i := clampi(int(ha("legno")), 0, LEGNI.size() - 1); return int(LEGNI[i][0]) if n > 0 and i > 0 else n

static func tinta(c: Color) -> Color:
	## la magia prende un poco del colore scelto, ma resta riconoscibile
	var i := clampi(int(ha("magia")), 0, MAGIE.size() - 1)
	if i == 0: return c
	var t: Color = MAGIE[i][2]; if MAGIE[i][0] == "aurora": t = Color.from_hsv(fmod(int(Engine.get_process_frames() * 41.6667) * 0.00012, 1.0), 0.55, 1.0)
	return c.lerp(t, 0.62)

static func pelle() -> Color: return PELLI[clampi(int(ha("pelle", 1)), 0, PELLI.size() - 1)][1]

static func applica() -> void:
	if G.pg and G.pg.braccia: G.pg.braccia.vesti(); G.pg.bacchetta(int(G.dati.get("bacchetta", 0)))
	if G.ui: G.ui.agg_incantesimi()
	if G.insieme and is_instance_valid(G.insieme): G.insieme.mi_vesto()

static func attore(d: Dictionary) -> Dictionary:
	## il protagonista delle scene filmate porta gli stessi colori
	var v := veste(); var o := d.duplicate(true); var c: Color = v.stoffa; o.v = [c.to_html(false), d.v[1], c.darkened(0.28).to_html(false)]; o.oro = (v.filo as Color).darkened(0.12).to_html(false); o.pelle = pelle().to_html(false); return o

# ---------- la pagina del diario
class Vetrina extends SubViewportContainer:
	## la mano vera, in una stanza sua, che si muove mentre si sceglie
	var mano: Node3D
	var t := 0.0
	func _init(l: Vector2) -> void:
		custom_minimum_size = l; stretch = true; var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; add_child(v)
		var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.70, 0.86); e.ambient_light_energy = 0.75; e.tonemap_mode = Environment.TONE_MAPPER_ACES; var sk := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.35, 0.45, 0.65); sm.sky_horizon_color = Color(0.95, 0.78, 0.58); sm.ground_bottom_color = Color(0.10, 0.09, 0.10); sm.ground_horizon_color = Color(0.42, 0.33, 0.28); sk.sky_material = sm; e.sky = sk; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; var w := WorldEnvironment.new(); w.environment = e; v.add_child(w)
		for q in [[Vector3(-38, -48, 0), Color(1.0, 0.90, 0.76), 1.7], [Vector3(-12, 150, 0), Color(0.55, 0.70, 1.0), 0.9]]: var s := DirectionalLight3D.new(); s.rotation_degrees = q[0]; s.light_color = q[1]; s.light_energy = q[2]; v.add_child(s)
		var c := Camera3D.new(); c.fov = 50; c.near = 0.05; v.add_child(c); mano = load("res://game/mano.gd").new(); c.add_child(mano)
	func _ready() -> void:
		for m in [mano.m_pelle, mano.m_veste, mano.m_cord, mano.m_lino, mano.m_legno, mano.m_anello, mano.m_oro]: (m as ShaderMaterial).set_shader_parameter("ottica", 2.85)
		rinfresca("")
	func rinfresca(gesto: String) -> void:
		mano.vesti(); mano.bacchetta(load("res://game/mago.gd").legno(int(G.dati.get("bacchetta", 0))))
		if gesto != "": mano.gesto(gesto, G.magia.colore(G.magia.scelto) if gesto != "giro" else Color(0, 0, 0, 0))
	func _process(dt: float) -> void:
		t += dt; mano.aggiorna(dt, {"giro": Vector2.ZERO, "vel": Vector3(sin(t * 0.7) * 0.3, 0, 0), "passo": 0.0, "corsa": 0.0, "abbassa": 0.0, "tiene": mano.n_bacc <= 0, "vento": 0.1, "bagna": 0.0}); mano.position += Vector3(-0.150, 0.075, -0.01)

static func _lucchetto(b: Control, c: Vector2) -> void:
	b.draw_arc(c + Vector2(0, -4), 6.0, PI, TAU, 14, Color(1, 1, 1, 0.55), 2.2, true); b.draw_rect(Rect2(c + Vector2(-8, -4), Vector2(16, 12)), Color(1, 1, 1, 0.55))

static func pagina(u, c: Container) -> void:
	var Di = load("res://game/diario.gd"); var T = load("res://game/traguardi.gd"); var sx: VBoxContainer = Di._col(c, 610.0, 10); var dx: VBoxContainer = Di._col(c, 660.0, 12)
	sx.add_child(u._lab("Il tuo mago", 27, u.ORO, u.f_tit)); var cor := PanelContainer.new(); cor.add_theme_stylebox_override("panel", u._stile(Color(0.03, 0.05, 0.09, 0.92), Color(u.ORO, 0.45), 12, 4, 4)); sx.add_child(cor); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(0.26, 0.31, 0.42), Color(0.10, 0.14, 0.23), Color(0.03, 0.05, 0.09)]); gr.offsets = PackedFloat32Array([0.0, 0.5, 1.0]); var gt := GradientTexture2D.new(); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.45, 0.45); gt.fill_to = Vector2(1.05, 0.95); var tr := TextureRect.new(); tr.texture = gt; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; cor.add_child(tr); var ve := Vetrina.new(Vector2(598, 500)); cor.add_child(ve)
	var nota: Label = Di.testo(u, "Quasi tutto si guadagna con le medaglie. Quello che scegli si vede anche nelle scene filmate.", 19, Color(1, 1, 1, 0.70), u.f_cors, 600); sx.add_child(nota); var bott := {}
	var sez := func(tit: String, k: String, n: int, nome: Callable, med: Callable, pittura: Callable, gesto: String, base: int):
		var att: Label = u._lab("", 20, Color(1, 1, 1, 0.85), u.f_testo); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.add_child(u._lab(tit, 25, u.ORO, u.f_tit)); att.size_flags_vertical = Control.SIZE_SHRINK_END; h.add_child(att); dx.add_child(h); var f := HFlowContainer.new(); f.custom_minimum_size.x = 650; f.add_theme_constant_override("h_separation", 7); f.add_theme_constant_override("v_separation", 9); dx.add_child(f); bott[k] = []
		var scrivi := func(i: int) -> void:
			var m: String = med.call(i); att.text = G.tt(nome.call(i)) if libera(m) else G.Lingua.gia("%s  ·  %s" % [G.tt(nome.call(i)), G.tt("Medaglia «%s»: %s") % [G.tt(T.riga(m)[2]), G.tt(T.riga(m)[3])]]); att.modulate = Color.WHITE if libera(m) else Color(1.0, 0.85, 0.7, 0.8)
		for i in n:
			var b := Button.new(); b.custom_minimum_size = Vector2(64, 64); var ap := libera(med.call(i)); for z in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(z, StyleBoxEmpty.new())
			b.draw.connect(func():
				var si: bool = int(ha(k, base)) == i; var ce := Vector2(32, 32)
				if si or b.has_focus() or b.is_hovered(): b.draw_arc(ce, 29.5, 0, TAU, 48, Color(u.ORO, 1.0 if si else 0.55), 3.0 if si else 2.0, true)
				pittura.call(b, i, ce, ap)
				if not ap: b.draw_circle(ce, 25.0, Color(0.02, 0.03, 0.06, 0.66)); _lucchetto(b, ce))
			b.mouse_entered.connect(func(): scrivi.call(i); b.queue_redraw()); b.mouse_exited.connect(func(): scrivi.call(int(ha(k, base))); b.queue_redraw()); b.focus_entered.connect(func(): scrivi.call(i))
			b.pressed.connect(func():
				if not ap: G.suono.fai("s_vuoto", -10); scrivi.call(i); return
				G.suono.fai("s_clic", -8); metti(k, i); ve.rinfresca(gesto); for x in bott[k]: x.queue_redraw())
			f.add_child(b); bott[k].append(b)
		scrivi.call(int(ha(k, base)))
	var stoffe := func(b: Control, i: int, ce: Vector2, _ap: bool) -> void:
		var v: Array = VESTI[i]; var co: Color = v[2]; var fo: Color = v[3]; var fi: Color = v[4]
		if v[0] == "casa": var q := int(G.dati.get("casa", 0)) % 3; co = [Color(0.70, 0.46, 0.13), Color(0.07, 0.34, 0.36), Color(0.30, 0.17, 0.47)][q]; fo = Color(0.6, 0.6, 0.6); fi = Color(1.0, 0.90, 0.62)
		b.draw_circle(ce, 24.5, co); b.draw_colored_polygon(PackedVector2Array([ce + Vector2(-24, 5), ce + Vector2(24, 5), ce + Vector2(21, 13), ce + Vector2(-21, 13)]), fi); for x in 5: b.draw_circle(ce + Vector2(-16 + x * 8, 9), 1.7, co)
		b.draw_arc(ce, 24.5, 0.62, PI - 0.62, 24, fo, 5.0, true); if v[6] > 0.0: b.draw_arc(ce, 20.0, PI, TAU, 24, Color(fi, 0.8), 2.0, true)
	var legni := func(b: Control, i: int, ce: Vector2, _ap: bool) -> void:
		var n := int(LEGNI[i][0]); if n == 0: n = maxi(1, int(G.dati.get("bacchetta", 1)))
		var le: Color = [Color(0.55, 0.33, 0.16), Color(0.62, 0.60, 0.50), Color(0.22, 0.17, 0.26), Color(0.80, 0.20, 0.15), Color(0.88, 0.83, 0.70), Color(0.35, 0.78, 0.72), Color(0.95, 0.72, 0.25), Color(0.10, 0.28, 0.32)][n - 1]; var lu: Color = load("res://game/mano.gd").LUMI[n - 1]
		b.draw_circle(ce, 24.5, Color(0.07, 0.10, 0.16)); b.draw_line(ce + Vector2(-13, 13), ce + Vector2(15, -15), le.darkened(0.25), 6.5, true); b.draw_line(ce + Vector2(-13, 13), ce + Vector2(-1, 1), le, 7.5, true); b.draw_circle(ce + Vector2(-14, 14), 5.0, lu); b.draw_circle(ce + Vector2(16, -16), 2.6, Color(lu, 0.9)); b.draw_circle(ce + Vector2(16, -16), 6.0, Color(lu, 0.25))
	var luci := func(b: Control, i: int, ce: Vector2, _ap: bool) -> void:
		b.draw_circle(ce, 24.5, Color(0.07, 0.10, 0.16))
		if i == 0: for x in 5: var s: String = ["lux", "ignis", "gelum", "nexus", "scutum"][x]; b.draw_circle(ce + Vector2.from_angle(x * TAU / 5.0 - PI / 2) * 11.0, 5.5, G.magia.INFO[s].col)
		else:
			var co: Color = MAGIE[i][2]; for x in 5: b.draw_circle(ce, 20.0 - x * 3.6, Color(co if MAGIE[i][0] != "aurora" else Color.from_hsv(x * 0.17, 0.55, 1.0), 0.20 + x * 0.17))
			b.draw_circle(ce, 3.4, Color.WHITE)
	var pelli := func(b: Control, i: int, ce: Vector2, _ap: bool) -> void: b.draw_circle(ce, 24.5, PELLI[i][1])
	sez.call("Veste", "veste", VESTI.size(), func(i): return VESTI[i][1], func(i): return VESTI[i][5], stoffe, "giro", 0)
	sez.call("Bacchetta", "legno", LEGNI.size(), func(i): return LEGNI[i][1], func(i): return LEGNI[i][2], legni, "giro", 0)
	sez.call("Colore della magia", "magia", MAGIE.size(), func(i): return MAGIE[i][1], func(i): return MAGIE[i][3], luci, "lux", 0)
	sez.call("Pelle", "pelle", PELLI.size(), func(i): return PELLI[i][0], func(_i): return "", pelli, "", 1)
