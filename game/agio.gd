extends RefCounted
## Leggibilita': grandezza dell'interfaccia, contrasto dei testi, colori per chi li confonde, meno lampi, voce che legge.
const G = preload("res://game/g.gd")
static var _velo: CanvasLayer
static var _foglio: StyleBoxFlat

static func applica(k: String) -> void:
	if k in ["*", "interfaccia"] and G.gioco: G.gioco.get_window().content_scale_factor = [1.0, 1.1, 1.2][clampi(int(G.opz.get("interfaccia", 0)), 0, 2)]
	if k in ["*", "colori"]: _colori(int(G.opz.get("colori", 0)))
	if k in ["*", "contrasto"]: _contrasto(bool(G.opz.get("contrasto", false)))
	if k == "leggi" and not bool(G.opz.get("leggi", false)): zitto()

static func _colori(t: int) -> void:
	if t <= 0:
		if is_instance_valid(_velo): _velo.queue_free()
		_velo = null; return
	if not is_instance_valid(_velo):
		_velo = CanvasLayer.new(); _velo.layer = 90; G.gioco.add_child(_velo); var r := ColorRect.new(); r.name = "r"; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://game/mats.gd").sh("colori"); r.material = m; _velo.add_child(r)
	((_velo.get_node("r") as ColorRect).material as ShaderMaterial).set_shader_parameter("tipo", t)

static func _contrasto(si: bool) -> void:
	## un fondo scuro dietro alle scritte che stanno sopra al mondo
	if G.ui == null: return
	if _foglio == null: _foglio = StyleBoxFlat.new(); _foglio.bg_color = Color(0.0, 0.01, 0.03, 0.80); _foglio.set_corner_radius_all(6); _foglio.content_margin_left = 12; _foglio.content_margin_right = 12; _foglio.content_margin_top = 4; _foglio.content_margin_bottom = 5
	for l: Label in [G.ui.lab_cap, G.ui.lab_ob, G.ui.lab_inc, G.ui.lab_sugg, G.ui.lab_prompt]:
		if si: l.add_theme_stylebox_override("normal", _foglio)
		else: l.remove_theme_stylebox_override("normal")

static func lampi() -> float: return 0.3 if bool(G.opz.get("lampi", false)) else 1.0
static func dondolio() -> float: return float(G.opz.get("dondolio", 1.0))

# ---------- la voce del computer
static func voce() -> String:
	## una voce nella lingua del gioco, se il sistema ne ha una
	if DisplayServer.get_name() == "headless" or OS.get_name() == "Linux" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return ""
	var v := DisplayServer.tts_get_voices_for_language("en" if G.Lingua.en else "it"); return v[0] if v.size() > 0 else ""
static func leggi(t: String, tono := 1.0) -> void:
	if not bool(G.opz.get("leggi", false)): return
	var v := voce(); if v == "": return
	DisplayServer.tts_stop(); DisplayServer.tts_speak(t, v, int(85.0 * float(G.opz.get("v_eff", 0.9))), clampf(tono, 0.6, 1.6), 1.05)
static func zitto() -> void: if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): DisplayServer.tts_stop()
