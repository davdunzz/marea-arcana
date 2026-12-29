extends RefCounted
## Il diario, a pagine: cronaca, incantesimi, congiunzioni, bestiario, incarichi, scuola.
const G = preload("res://game/g.gd")
const Arte = preload("res://game/arte.gd")
const Pianta = preload("res://game/pianta.gd")
const Testi = preload("res://game/testi.gd")
const Traguardi = preload("res://game/traguardi.gd")
const Mago = preload("res://game/mago.gd")
const L := 1320.0

static func pagine() -> Array:
	var p := [["Cronaca", 0], ["Incantesimi", 1], ["Congiunzioni", 2], ["Bestiario", 3]]
	if G.storia.has_method("incarichi"): p.append(["Incarichi", 4])
	if G.dati.has("erbe_viste"): p.append(["Erbario", 10])
	if G.dati.has("canna"): p.append(["Pesca", 6])
	if G.storia.libro() >= 2 or G.dati.has("figurine"): p.append(["Scuola", 5])
	p.append_array([["Medaglie", 7], ["Il tuo mago", 8]]); if G.dati.get("finito3", false): p.append(["Ricordi", 9])
	return p

static func mostra(u, pag := 0) -> void:
	var r: Control = u._sfondo(0.88); var v: VBoxContainer = u._centro(r, L, 12); var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 7); v.add_child(th); var t: Label = u._lab("Il diario", 46, u.CARTA, u.f_tit); t.custom_minimum_size.x = 176; th.add_child(t); var scelto: Button = null
	for q in pagine():
		var b: Button = u._bott(q[0], func(): mostra(u, q[1]), 20); for z in ["normal", "hover", "focus", "pressed", "disabled"]: var sb: StyleBoxFlat = b.get_theme_stylebox(z).duplicate(); sb.content_margin_left = 13; sb.content_margin_right = 13; b.add_theme_stylebox_override(z, sb)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.disabled = pag == q[1]; b.add_theme_color_override("font_disabled_color", u.ORO); th.add_child(b); if pag != q[1] and scelto == null: scelto = b
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(L, minf(790.0, u.get_viewport().get_visible_rect().size.y - 210.0)); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; v.add_child(sc); var c := HBoxContainer.new(); c.add_theme_constant_override("separation", 34); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(c)
	match pag:
		0: _cronaca(u, c)
		1: _incantesimi(u, c)
		2: _congiunzioni(u, c)
		3: _bestiario(u, c)
		4: G.storia.incarichi().pagina(u, c)
		6: G.pesca.pagina(u, c)
		10: G.erbario.pagina(u, c)
		7: Traguardi.pagina(u, c)
		8: Mago.pagina(u, c)
		9: load("res://game/ricordi.gd").pagina(u, c)
		5: var a := _col(c, 620.0); Pianta.pagella(u, a, 620); var b := _col(c, 620.0); Pianta.album(u, b, 620)
	v.add_child(u._bott("Chiudi", u.chiudi, 22)); u.apri("diario", r)

static func _col(c: Container, w: float, sep := 8) -> VBoxContainer:
	var s := VBoxContainer.new(); s.custom_minimum_size.x = w; s.add_theme_constant_override("separation", sep); c.add_child(s); return s
static func testo(u, t: String, s: int, col: Color, f: Font, w: float) -> Label:
	var l: Label = u._lab(t, s, col, f); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; return l
static func icona(u, s: String, lato: float, col: Color) -> TextureRect:
	var ic := TextureRect.new(); ic.texture = u.icone[s]; ic.custom_minimum_size = Vector2(lato, lato); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ic.modulate = col; ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return ic
static func riquadro(u, padre: Container, w: float, acceso := true) -> VBoxContainer:
	var p := PanelContainer.new(); p.custom_minimum_size.x = w; p.add_theme_stylebox_override("panel", u._stile(Color(0.05, 0.075, 0.12, 0.80 if acceso else 0.45), Color(1, 1, 1, 0.10 if acceso else 0.05), 9, 18, 12)); padre.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); p.add_child(v); return v
static func _griglia(c: Container, n: int) -> GridContainer:
	var g := GridContainer.new(); g.columns = n; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 12); c.add_child(g); return g

static func _cronaca(u, c: Container) -> void:
	var s := _col(c, 640.0); s.add_child(u._lab("Adesso", 27, u.ORO, u.f_tit)); s.add_child(testo(u, u.lab_ob.text, 24, Color.WHITE, u.f_testo, 620)); s.add_child(u._lab("Finora", 27, u.ORO, u.f_tit))
	var righe := ["%s" % (G.dati.get("nome", "Nome: ancora un vuoto, dopo la virgola")), "Sigilli: %d su 3" % (G.dati.get("sigilli", []) as Array).size(), "Stelle cadute: %d su 24  (ogni 4: +10 mana)" % (G.dati.get("stelle", []) as Array).size(), "Forzieri: %d su 18" % (G.dati.get("forzieri", []) as Array).size(), "Messaggi in bottiglia: %d su 8" % (G.dati.get("bottiglie", []) as Array).size(), "Silenti restituiti alla pace: %d" % int(G.dati.get("sconfitti", 0))]
	if G.dati.has("casa"): righe.insert(1, Testi.CASE[int(G.dati.casa)][0])
	if G.dati.has("record"): righe.append("Miglior tempo della corsa: %.1f s" % float(G.dati.record))
	if int(G.dati.get("parate", 0)) > 0: righe.append("Parate riuscite: %d   ·   schivate riuscite: %d" % [int(G.dati.parate), int(G.dati.get("schivate_ok", 0))])
	for q in righe: s.add_child(u._lab(q, 22, Color(1, 1, 1, 0.85), u.f_testo))
	var s2 := _col(c, 620.0); s2.add_child(u._lab("Messaggi in bottiglia", 27, u.ORO, u.f_tit)); var l: Array = G.dati.get("bottiglie", [])
	if l.is_empty(): s2.add_child(testo(u, "Nessuno, per ora. Il mare consegna quando gli pare.", 20, Color(1, 1, 1, 0.6), u.f_cors, 600))
	for q in l: if int(q) < G.gioco.BOTTIGLIE.size(): s2.add_child(testo(u, "«%s»" % G.gioco.BOTTIGLIE[int(q)], 19, Color(u.CARTA, 0.8), u.f_cors, 600))

static func _incantesimi(u, c: Container) -> void:
	var g := _griglia(c, 3); var w := (L - 28.0) / 3.0 - 6.0
	for s in G.magia.ORDINE:
		var ok: bool = G.magia.conosce(s); var i: Dictionary = G.magia.INFO[s]; var b := riquadro(u, g, w, ok); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); b.add_child(h); h.add_child(icona(u, s, 46, i.col if ok else Color(1, 1, 1, 0.12)))
		if not ok: h.add_child(u._lab("Pagina mancante", 23, Color(1, 1, 1, 0.35), u.f_bold)); continue
		var gr := Arte.grado(s); var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 1); vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(vb); var ri := HBoxContainer.new(); vb.add_child(ri); var n: Label = u._lab(i.nome, 25, Color.WHITE, u.f_bold); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ri.add_child(n); ri.add_child(u._lab(Arte.GRADI[gr], 19, (i.col as Color).lightened(0.25), u.f_cors))
		var ba := ProgressBar.new(); ba.show_percentage = false; ba.custom_minimum_size.y = 7; ba.max_value = 1.0; ba.value = Arte.quanto(s); var f1 := StyleBoxFlat.new(); f1.bg_color = Color(1, 1, 1, 0.10); f1.set_corner_radius_all(3); var f2 := StyleBoxFlat.new(); f2.bg_color = (i.col as Color).lightened(0.1); f2.set_corner_radius_all(3); ba.add_theme_stylebox_override("background", f1); ba.add_theme_stylebox_override("fill", f2); vb.add_child(ba)
		b.add_child(testo(u, i.uso, 17, Color(1, 1, 1, 0.78), u.f_testo, w - 40)); for k in gr: b.add_child(testo(u, "✦ " + Arte.DONI[s][k], 17, (i.col as Color).lightened(0.35), u.f_testo, w - 40))
		if gr < 4: b.add_child(testo(u, "Prossimo: %s" % (Arte.DONI[s][gr] as String), 16, Color(1, 1, 1, 0.45), u.f_cors, w - 40))

static func _congiunzioni(u, c: Container) -> void:
	var s := _col(c, L - 20.0, 12); s.add_child(testo(u, "Due incantesimi, uno dopo l'altro, a volte ne fanno un terzo.", 21, Color(1, 1, 1, 0.75), u.f_cors, L - 40)); var g := _griglia(s, 2); var w := (L - 14.0) / 2.0 - 12.0
	for k in Arte.UNIONI:
		var d: Dictionary = Arte.UNIONI[k]; var n := int((G.dati.get("unioni", {}) as Dictionary).get(k, 0)); var b := riquadro(u, g, w, n > 0); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); b.add_child(h)
		if n > 0: h.add_child(icona(u, d.da, 44, G.magia.INFO[d.da].col)); h.add_child(u._lab("poi", 18, Color(1, 1, 1, 0.55), u.f_cors)); h.add_child(icona(u, d.poi, 44, G.magia.INFO[d.poi].col))
		var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 0); h.add_child(vb); vb.add_child(u._lab(d.nome if n > 0 else "· · ·", 24, Color.WHITE if n > 0 else Color(1, 1, 1, 0.35), u.f_bold)); vb.add_child(testo(u, d.descr if n > 0 else d.indizio, 18, Color(1, 1, 1, 0.80 if n > 0 else 0.50), u.f_testo if n > 0 else u.f_cors, w - (210 if n > 0 else 60)))

static func _bestiario(u, c: Container) -> void:
	var g := _griglia(c, 2); var w := (L - 14.0) / 2.0 - 12.0; var b: Dictionary = G.dati.get("bestie", {})
	for t in Arte.BESTIE:
		var d: Dictionary = Arte.BESTIE[t]; var ha: bool = b.has(t); var p := riquadro(u, g, w, ha); var h := HBoxContainer.new(); p.add_child(h); var n: Label = u._lab(d.nome if ha else "· · ·", 24, Color.WHITE if ha else Color(1, 1, 1, 0.3), u.f_bold); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(n)
		if not ha: continue
		var q := int(b[t].n); if q > 0: h.add_child(u._lab("× %d" % q, 20, Color(u.CARTA, 0.8), u.f_cors))
		p.add_child(testo(u, d.testo, 18, Color(1, 1, 1, 0.78), u.f_testo, w - 40)); var ri := HBoxContainer.new(); ri.add_theme_constant_override("separation", 7); p.add_child(ri); var sa: Array = b[t].s; var tutto := q >= 6
		for z in [["Teme", true], ["Regge", false]]:
			var l: Array = (d.m as Dictionary).keys().filter(func(m): return (float(d.m[m]) > 1.0) == z[1] and (tutto or m in sa)); if l.is_empty(): continue
			ri.add_child(u._lab(z[0], 17, Color(1, 1, 1, 0.55), u.f_cors)); for m in l: ri.add_child(icona(u, m, 26, G.magia.INFO[m].col))
			var sp := Control.new(); sp.custom_minimum_size.x = 14; ri.add_child(sp)
