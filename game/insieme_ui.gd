extends CanvasLayer
## Le parole fra amici: il pannello per collegarsi, la riga per scrivere, i gesti, il conto alla rovescia dei duelli.
const G = preload("res://game/g.gd")
var righe: VBoxContainer
var campo: LineEdit
var _lista: Label
var _alto: Label
var _barra: Control
var _t := 0.0
var _chi := ""
var _conto := 0.0
var _contro := ""
var _scritto := ""                  # quello che si stava scrivendo nel pannello quando e' stato ridisegnato
var _da := ""
var _f_testo: Font = load("res://assets/fonts/IMFell.ttf")

func _ready() -> void:
	layer = 9; process_mode = Node.PROCESS_MODE_ALWAYS
	righe = VBoxContainer.new(); righe.anchor_top = 1.0; righe.anchor_bottom = 1.0; righe.offset_left = 40; righe.offset_right = 640; righe.offset_top = -420; righe.offset_bottom = -190; righe.alignment = BoxContainer.ALIGNMENT_END; righe.mouse_filter = Control.MOUSE_FILTER_IGNORE; righe.add_theme_constant_override("separation", 3); add_child(righe)
	campo = LineEdit.new(); campo.max_length = 160; campo.anchor_top = 1.0; campo.anchor_bottom = 1.0; campo.offset_left = 40; campo.offset_right = 640; campo.offset_top = -182; campo.offset_bottom = -142; campo.visible = false; campo.add_theme_font_size_override("font_size", 22); var s := StyleBoxFlat.new(); s.bg_color = Color(0.04, 0.06, 0.10, 0.86); s.border_color = Color(0.93, 0.80, 0.53, 0.5); s.set_border_width_all(1); s.set_corner_radius_all(6); s.set_content_margin_all(8); campo.add_theme_stylebox_override("normal", s); campo.add_theme_stylebox_override("focus", s); add_child(campo)
	campo.text_submitted.connect(func(t): _chiudi_campo(); G.insieme.di(t)); campo.focus_exited.connect(func(): if campo.visible: _chiudi_campo())
	_lista = _testo(18, Color(1, 1, 1, 0.85)); _lista.anchor_left = 1.0; _lista.anchor_right = 1.0; _lista.offset_left = -360; _lista.offset_right = -30; _lista.offset_top = 96; _lista.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; add_child(_lista)
	_alto = _testo(26, Color(1.0, 0.92, 0.72)); _alto.anchor_right = 1.0; _alto.anchor_top = 0.24; _alto.anchor_bottom = 0.24; _alto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(_alto)
	_barra = Control.new(); _barra.set_anchors_preset(Control.PRESET_FULL_RECT); _barra.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_barra); _barra.draw.connect(_disegna); (func(): G.insieme.cambiato.connect(_rifai)).call_deferred()

func _testo(n: int, c: Color) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", _f_testo); l.add_theme_font_size_override("font_size", n); l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.75)); l.add_theme_constant_override("outline_size", 6); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

func _gioca() -> bool: return G.gioco != null and is_instance_valid(G.gioco) and G.gioco.in_gioco
func _process(dt: float) -> void:
	var si: bool = _gioca() and G.insieme.vivo() and G.ui.hud.visible; _lista.visible = si and G.ui.schermo == null; righe.visible = _gioca(); _alto.visible = si; _barra.visible = si
	for l in righe.get_children(): var q: float = l.get_meta("t") - dt; l.set_meta("t", q); l.modulate.a = clampf(q, 0.0, 1.0); if q <= 0.0: l.queue_free()
	if _conto > 0.0:
		var p := ceili(_conto); _conto -= dt; if ceili(_conto) != p: G.suono.fai("s_clic" if _conto > 0.0 else "s_campana", -4, 1.0)
		_alto.text = (_contro + "\n" + str(ceili(_conto))) if _conto > 0.0 else ""; if _conto <= 0.0: G.ui.segnala("Via!", Color(1.0, 0.85, 0.5))
	_t -= dt; if _t > 0.0 or not si: return
	_t = 0.25; var o := PackedStringArray()
	for id in G.insieme.amici: var a: Dictionary = G.insieme.amici[id]; o.append(a.nome + "  ·  " + _dove(a))
	_lista.text = "\n".join(o); _barra.queue_redraw()
func _dove(a: Dictionary) -> String:
	if a.luogo == 0: return G.t("nel menu")
	if a.luogo != G.insieme._luogo(): return G.t("altrove")
	return "%d m" % int((a.posto as Vector3).distance_to(G.pg.global_position))
func _disegna() -> void:
	## in duello: quanto resta all'altro
	if not G.insieme.in_duello(): return
	var a: Dictionary = G.insieme.amici.get(G.insieme.duello.con, {}); if a.is_empty(): return
	var w := 360.0; var x := (_barra.size.x - w) * 0.5; var y := 112.0; _barra.draw_rect(Rect2(x - 2, y - 2, w + 4, 14), Color(0, 0, 0, 0.55)); _barra.draw_rect(Rect2(x, y, w * a.vita, 10), Color(0.92, 0.30, 0.25)); _barra.draw_string(_f_testo, Vector2(x, y - 8), a.nome, HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color(1.0, 0.93, 0.8))

# ---------- parlare
func riga(chi: String, t: String, c: Color) -> void:
	var l := _testo(20, c); l.text = (chi + ":  " + t) if chi != "" else t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 600; l.set_meta("t", 11.0); righe.add_child(l); while righe.get_child_count() > 7: var v := righe.get_child(0); righe.remove_child(v); v.queue_free()
func scrivi() -> void: campo.text = ""; campo.placeholder_text = G.t("Scrivi agli amici…"); campo.visible = true; G.pg.fermo = true; campo.grab_focus()
func _chiudi_campo() -> void:
	campo.visible = false; campo.release_focus(); if _gioca() and G.ui.schermo == null: G.pg.fermo = not G.ui.dial.is_empty()
func _input(e: InputEvent) -> void: if campo.visible and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: _chiudi_campo(); get_viewport().set_input_as_handled()

# ---------- gesti e duelli
func chiede(n: String) -> void: _chi = n; _alto.text = G.Lingua.gia(G.t("%s ti sfida a duello") % n) + "\n" + G.tt("{gesti}: accetta") if n != "" else ""; if n != "": G.suono.fai("s_campana", -6, 1.2)
func conto(n: String) -> void: _contro = G.Lingua.gia(G.t("Duello con %s") % n); _conto = 3.2
func gesti() -> void:
	var u = G.ui; var I = G.insieme; var r: Control = u._sfondo(0.0); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", u._stile(Color(0.03, 0.05, 0.09, 0.86), Color(u.ORO, 0.4), 10, 22, 16)); p.anchor_left = 1.0; p.anchor_right = 1.0; p.anchor_top = 0.5; p.anchor_bottom = 0.5; p.offset_left = -420; p.offset_right = -40; p.grow_vertical = Control.GROW_DIRECTION_BOTH; r.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v)
	var l := []
	if _chi != "": l.append(["Accetta il duello", func(): u.chiudi(); I.accetta()])
	for i in I.GESTI.size(): l.append([I.GESTI[i][0], func(): u.chiudi(); I.gesto(i)])
	if _chi == "": l.append(["Sfida a duello chi hai davanti", func(): u.chiudi(); I.sfida()])
	var k := 1
	for q in l:
		var b: Button = u._bott("%d   %s" % [k % 10, G.t(q[0])] if k <= 10 else q[0], q[1], 21); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = 330; v.add_child(b)
		if k <= 10: var s := Shortcut.new(); var e := InputEventKey.new(); e.keycode = (KEY_0 + k % 10) as Key; s.events = [e]; b.shortcut = s; b.shortcut_in_tooltip = false
		k += 1
	G.pg.fermo = true; u.apri("gesti", r)

# ---------- il pannello
func _rifai() -> void: if G.ui != null and is_instance_valid(G.ui) and G.ui.nome_schermo == "insieme": pannello(G.ui, _da)
func pannello(u, da: String) -> void:
	_da = da; var I = G.insieme; if u.nome_schermo == "insieme" and u.schermo: for c in u.schermo.find_children("*", "LineEdit", true, false): _scritto = c.text
	var r: Control = u._sfondo(0.8); var v: VBoxContainer = u._centro(r, 860, 13); v.add_child(u._tit("Gioca insieme", 54))
	var testo := func(t: String, n := 22, c: Color = u.CARTA) -> Label: var l: Label = u._lab(t, n, c, u.f_cors); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 860; v.add_child(l); return l
	var campo_di := func(segna: String, fare: String, f: Callable) -> void:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); var e := LineEdit.new(); e.placeholder_text = G.t(segna); e.text = _scritto; e.max_length = 60; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.custom_minimum_size.y = 46; e.add_theme_font_override("font", u.f_testo); e.add_theme_font_size_override("font_size", 22); e.add_theme_stylebox_override("normal", u._stile(Color(0.06, 0.09, 0.15, 0.9), Color(1, 1, 1, 0.2), 6, 14, 6)); e.add_theme_stylebox_override("focus", u._stile(Color(0.06, 0.09, 0.15, 0.9), Color(u.ORO, 0.7), 6, 14, 6)); h.add_child(e)
		var va := func(_x = null): var t := e.text; _scritto = ""; e.text = ""; f.call(t)
		e.text_submitted.connect(va); h.add_child(u._bott("Incolla", func(): e.text = DisplayServer.clipboard_get().strip_edges().substr(0, 60), 21)); h.add_child(u._bott(fare, va, 21))
	var mostra := func(t: String) -> void:
		var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 18); v.add_child(h); var l: Label = u._lab("", 38, u.ORO, u.f_sans); l.text = t; h.add_child(l); var b: Button = u._bott("Copia", func(): DisplayServer.clipboard_set(t); u.notifica("Codice copiato"), 22); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
	match I.stato:
		"solo":
			testo.call("Ognuno nella sua storia, tutti nello stesso mondo: vi vedete, vi scrivete, combattete fianco a fianco."); v.add_child(u._bott("Apri la mia partita agli amici", func(): I.ospita(), 26)); testo.call("oppure", 20, Color(1, 1, 1, 0.5)); campo_di.call("Il codice del tuo amico", "Entra", func(t): I.entra(t))
			testo.call("Il codice contiene l'indirizzo della tua connessione: dallo solo a chi conosci. Se Windows chiede il permesso di usare la rete, rispondi di sì.", 18, Color(1, 1, 1, 0.55))
		"apro", "entro":
			testo.call(I.avviso)
			if I.ritorno != "": mostra.call(I.ritorno)
			v.add_child(u._bott("Annulla", func(): I.esci()))
		"ospito":
			testo.call("Manda questo codice ai tuoi amici: vale finché tieni aperta la partita."); mostra.call(I.codice); _elenco(u, v)
			testo.call("Un amico non riesce a entrare? Scrivi qui il codice che vede lui.", 20, Color(1, 1, 1, 0.65)); campo_di.call("Il codice di ritorno", "Apri la porta", func(t): I.aiuta(t))
			if I.avviso != "": testo.call(I.avviso, 21, u.ORO)
			v.add_child(u._bott("Chiudi la partita agli amici", func(): I.esci()))
		"dentro": testo.call("Sei nella partita del tuo amico."); _elenco(u, v); v.add_child(u._bott("Esci dalla partita", func(): I.esci()))
	if I.stato == "solo" and I.avviso != "": testo.call(I.avviso, 22, u.ORO)
	if I.difficile: testo.call("La rete di casa non lascia passare i collegamenti diretti. Provate a far aprire la partita a un altro di voi; se non basta, accendi UPnP nel router, oppure installate tutti una rete privata gratuita, come Tailscale, e usate al posto del codice l'indirizzo che vi dà.", 19, Color(1.0, 0.86, 0.66))
	v.add_child(u._bott("Indietro", func(): u._torna(da))); u.apri("insieme", r)
func _elenco(u, v: VBoxContainer) -> void:
	var I = G.insieme; if I.amici.is_empty(): return
	for id in I.amici:
		var a: Dictionary = I.amici[id]; var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 16); v.add_child(h); var l: Label = u._lab("", 25, a.colore, u.f_bold); l.text = a.nome; l.custom_minimum_size.x = 260; h.add_child(l); var m: Label = u._lab("", 20, Color(1, 1, 1, 0.7), u.f_cors); m.text = _dove(a) if _gioca() else ""; m.custom_minimum_size.x = 160; h.add_child(m)
		var b: Button = u._bott("Raggiungi", func(): I.raggiungi(id), 21); b.disabled = not _gioca() or not I.puo_raggiungere(id); h.add_child(b)
