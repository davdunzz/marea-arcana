extends RefCounted
## Menu principale, partite salvate, opzioni e comandi: tutto usabile con mouse, tastiera o controller.
const G = preload("res://game/g.gd")
const Comodi = preload("res://game/comodi.gd")
const LIBRI := ["", "Libro Primo — Il nome nel mare", "Libro Secondo — La notte che manca", "Libro Terzo — Le Isole Senza Nome"]

static func principale(u: CanvasLayer) -> void:
	var d := Comodi.leggi(); var ha := not d.is_empty(); var r := Control.new(); var gr := TextureRect.new(); var gd := Gradient.new(); gd.colors = PackedColorArray([Color(0.02, 0.04, 0.08, 0.86), Color(0.02, 0.04, 0.08, 0.35), Color(0.02, 0.04, 0.08, 0.0)]); gd.offsets = PackedFloat32Array([0, 0.35, 0.65]); var gt := GradientTexture2D.new(); gt.gradient = gd; gr.texture = gt; gr.set_anchors_preset(Control.PRESET_FULL_RECT); gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.add_child(gr)
	var v := VBoxContainer.new(); v.anchor_top = 0.5; v.anchor_bottom = 0.5; v.offset_left = 110; v.offset_top = -330; v.custom_minimum_size.x = 430; v.add_theme_constant_override("separation", 11); r.add_child(v); v.add_child(u._lab("Marea Arcana", 100, Color(1, 0.95, 0.84), u.f_tit)); v.add_child(u._lab(LIBRI[clampi(int(d.get("libro", 1)), 1, 3)], 27, u.ORO, u.f_cors)); var sp := Control.new(); sp.custom_minimum_size.y = 26; v.add_child(sp)
	var l := []; if ha: l.append(["Continua", func(): G.gioco.continua()])
	l.append(["Nuova partita", func(): nuova(u)]); if ha or Comodi.libero() != 1: l.append(["Partite", func(): partite(u, "menu")])
	if ha: l.append(["Gioca insieme", func(): G.dati = G.gioco._leggi(); await G.gioco._entra(); G.ferma(); G.insieme.ui.pannello(G.ui, "gioco")])
	l.append_array([["Opzioni", func(): opzioni(u, "menu")], ["Comandi", func(): comandi(u, "menu")], ["Crediti", u.crediti], ["Esci", func(): G.gioco.chiudi()]])
	for q in l:
		var b: Button = u._bott(q[0], q[1], 29); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.custom_minimum_size.x = 330; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(b)
		if q[0] == "Continua": v.add_child(u._lab("    " + _dove(d), 19, Color(1, 1, 1, 0.6), u.f_cors))
	# con scritte e menu ingranditi la colonna dev'essere tutta visibile, "Esci" compreso
	(func(): if is_instance_valid(v): var spazio: float = u.get_viewport().get_visible_rect().size.y - v.position.y - 62.0; if v.get_combined_minimum_size().y > spazio: v.scale = Vector2.ONE * (spazio / v.get_combined_minimum_size().y)).call_deferred()
	var ve: Label = u._lab("versione " + G.gioco.versione(), 16, Color(1, 1, 1, 0.45), u.f_testo); ve.anchor_top = 1; ve.anchor_bottom = 1; ve.offset_top = -44; ve.offset_left = 110; r.add_child(ve)
	var li: Button = u._bott("Italiano" if G.Lingua.en else "English", func(): G.opz.lingua = "it" if G.Lingua.en else "en"; G.gioco.applica_opzioni("lingua"); G.gioco.salva_opzioni(); G.gioco.mostra_menu(), 19); li.anchor_left = 1; li.anchor_right = 1; li.anchor_top = 1; li.anchor_bottom = 1; li.offset_left = -190; li.offset_right = -44; li.offset_top = -78; li.offset_bottom = -38; r.add_child(li)
	var ra: Button = u._bott("Rapporto di gioco", func(): G.rapporto.mostra(u, "menu"), 19); ra.anchor_left = 1; ra.anchor_right = 1; ra.anchor_top = 1; ra.anchor_bottom = 1; ra.offset_left = -400; ra.offset_right = -204; ra.offset_top = -78; ra.offset_bottom = -38; r.add_child(ra)
	if G.rapporto and not G.rapporto.caduto.is_empty(): var av: Label = u._lab("L'altra volta il gioco si è chiuso di colpo. Se ti va, qui c'è un rapporto già pronto da mandare.", 19, u.CARTA, u.f_cors); av.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; av.anchor_left = 1; av.anchor_right = 1; av.anchor_top = 1; av.anchor_bottom = 1; av.offset_left = -900; av.offset_right = -44; av.offset_top = -112; av.offset_bottom = -86; r.add_child(av)
	u.apri("menu", r)

static func _dove(d: Dictionary) -> String:
	## due parole su una partita: dove eri, da quanto giochi
	var luogo := "Scoglio di Nessuno" if d.get("mappa", "isola") == "isola" else ("Astralba" if String(d.get("dentro", "")) != "" else ("Isole Senza Nome" if d.get("mappa", "") == "arcipelago" else String((d.get("visti", ["Brumaria"]) as Array).back()) if not (d.get("visti", []) as Array).is_empty() else "Brumaria"))
	var t := luogo; if float(d.get("tempo", 0.0)) > 60.0: t += "  ·  " + Comodi.tempo(float(d.tempo))
	return t

static func nuova(u: CanvasLayer) -> void:
	## una partita nuova va nel primo posto libero; se sono tutti pieni, scegli quale lasciare
	var n := Comodi.libero()
	if n > 0: G.opz.posto = n; G.gioco.salva_opzioni(); G.gioco.nuova()
	else: partite(u, "menu", true)

static func partite(u: CanvasLayer, da: String, nuovo := false) -> void:
	var r: Control = u._sfondo(0.78); var v: VBoxContainer = u._centro(r, 900, 14); v.add_child(u._tit("Dove ricominciamo?" if nuovo else "Partite", 54))
	if nuovo: var x: Label = u._lab("I tre posti sono pieni. Scegli quale partita lasciare andare.", 22, u.CARTA, u.f_cors); x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(x)
	for n in [1, 2, 3]:
		var d := Comodi.leggi(n); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", u._stile(Color(0.05, 0.08, 0.13, 0.82), Color(u.ORO, 0.85 if n == int(G.opz.posto) and not d.is_empty() else 0.22), 8, 22, 12)); v.add_child(p); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); p.add_child(h); var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(c)
		if d.is_empty():
			c.add_child(u._lab("Posto libero", 25, Color(1, 1, 1, 0.45), u.f_testo)); var b: Button = u._bott("Comincia qui", func(): G.opz.posto = n; G.gioco.salva_opzioni(); G.gioco.nuova(), 22); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b); continue
		c.add_child(u._lab(String(d.get("nome", "Senza nome")), 27, Color.WHITE, u.f_bold)); c.add_child(u._lab(LIBRI[clampi(int(d.get("libro", 1)), 1, 3)] if d.get("mappa", "isola") != "isola" else "Prologo — Lo Scoglio di Nessuno", 20, u.ORO, u.f_cors)); c.add_child(u._lab(_dove(d) + ("  ·  " + String(d.quando).left(16) if d.has("quando") else ""), 18, Color(1, 1, 1, 0.6), u.f_testo))
		var g: Button = u._bott("Lasciala andare" if nuovo else "Gioca", (func(): u.conferma("Cominciare da capo qui? La partita che c'è andrà persa.", func(): Comodi.cancella(n); G.opz.posto = n; G.gioco.salva_opzioni(); G.gioco.nuova(), "partite")) if nuovo else (func(): G.opz.posto = n; G.gioco.salva_opzioni(); G.gioco.continua()), 22); g.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(g)
		if not nuovo: var k: Button = u._bott("Cancella", func(): u.conferma("Cancellare questa partita? Non si torna indietro.", func(): Comodi.cancella(n); partite(u, da), "partite", "Sì, cancella"), 22); k.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(k)
	v.add_child(u._bott("Indietro", func(): u._torna(da))); u.apri("partite", r)

static func opzioni(u: CanvasLayer, da: String, pag := 0) -> void:
	var r: Control = u._sfondo(0.8); var v: VBoxContainer = u._centro(r, 800, 10); v.add_child(u._tit("Opzioni", 54)); var h0 := HBoxContainer.new(); h0.alignment = BoxContainer.ALIGNMENT_CENTER; h0.add_theme_constant_override("separation", 12); v.add_child(h0); var sch := {0: "Grafica", 1: "Gioco", 3: "Leggibilità", 2: "Suono"}
	for i: int in sch: var b: Button = u._bott(sch[i], func(): opzioni(u, da, i), 24); b.disabled = i == pag; b.add_theme_color_override("font_disabled_color", u.ORO); h0.add_child(b)
	var sp := Control.new(); sp.custom_minimum_size.y = 6; v.add_child(sp); var corpo := VBoxContainer.new(); corpo.custom_minimum_size = Vector2(800, 470); corpo.add_theme_constant_override("separation", 10); v.add_child(corpo)
	var riga := func(n: String, c: Control):
		var h := HBoxContainer.new(); var l: Label = u._lab(n, 24, u.CARTA, u.f_testo); l.custom_minimum_size.x = 350; h.add_child(l); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(c); corpo.add_child(h)
	var scelta := func(k: String, voci: Array) -> Control:
		var o := OptionButton.new(); o.add_theme_font_override("font", u.f_testo); o.add_theme_font_size_override("font_size", 22); o.add_theme_stylebox_override("normal", u._stile(Color(0.06, 0.09, 0.15, 0.9), Color(1, 1, 1, 0.15), 6, 14, 5)); o.add_theme_stylebox_override("focus", u._stile(Color(0.12, 0.16, 0.25, 0.5), Color(u.ORO, 0.9), 6, 14, 5)); o.get_popup().add_theme_font_override("font", u.f_testo); o.get_popup().add_theme_font_size_override("font_size", 22)
		for x in voci: o.add_item(G.tt(x))
		o.selected = int(G.opz.get(k, 0)); o.item_selected.connect(func(i): G.opz[k] = i; G.gioco.applica_opzioni(k)); return o
	var cursore := func(k: String, a: float, b: float, st: float) -> Control:
		var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = st; s.value = float(G.opz.get(k, a)); s.custom_minimum_size.y = 34; s.add_theme_stylebox_override("grabber_area_highlight", u._stile(u.ORO, u.ORO, 3, 0, 3)); s.focus_entered.connect(func(): s.modulate = Color(1.4, 1.25, 0.8)); s.focus_exited.connect(func(): s.modulate = Color.WHITE); s.value_changed.connect(func(x): G.opz[k] = x; G.gioco.applica_opzioni(k)); return s
	var levetta := func(k: String) -> Control: var c := CheckButton.new(); c.button_pressed = bool(G.opz.get(k, false)); c.focus_entered.connect(func(): c.modulate = Color(1.4, 1.25, 0.8)); c.focus_exited.connect(func(): c.modulate = Color.WHITE); c.toggled.connect(func(x): G.opz[k] = x; G.gioco.applica_opzioni(k)); return c
	var percento := func(s: HSlider) -> Control:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(s); var l: Label = u._lab("%d%%" % roundi(s.value * 100.0), 20, Color(1, 1, 1, 0.75), u.f_testo); l.custom_minimum_size.x = 62; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(l); s.value_changed.connect(func(x): l.text = "%d%%" % roundi(x * 100.0)); return h
	match pag:
		0: riga.call("Qualità grafica", scelta.call("qualita", ["Bassa — portatili", "Media", "Alta", "Ultra — schede potenti"])); riga.call("Fluidità automatica", levetta.call("fluido")); riga.call("Nitidezza intelligente (FSR 2)", levetta.call("fsr2")); riga.call("Risoluzione interna", percento.call(cursore.call("scala", 0.5, 2.0, 0.05))); riga.call("Schermo", scelta.call("schermo", ["Finestra", "Schermo intero"])); riga.call("Limite di fotogrammi", scelta.call("fps", ["Sincronia verticale", "60", "120", "Nessuno"])); riga.call("Campo visivo", cursore.call("fov", 60, 95, 1)); riga.call("Tremolio della camera", cursore.call("scossa", 0, 1, 0.1)); riga.call("Mostra i fotogrammi al secondo", levetta.call("conta")); var n: Label = u._lab("La fluidità automatica abbassa un poco la risoluzione quando la scheda fatica, e la rialza quando può. La nitidezza intelligente disegna meno punti e ricostruisce gli altri: di solito il gioco corre di più e i bordi sono più puliti.", 18, Color(1, 1, 1, 0.55), u.f_cors); corpo.add_child(n); corpo.add_child(u._lab("Oltre il 100% il gioco disegna più punti dello schermo: immagine più nitida, per schede molto potenti.", 18, Color(1, 1, 1, 0.55), u.f_cors))
		1:
			var o: OptionButton = scelta.call("", ["Italiano", "English"]); o.selected = 1 if G.Lingua.en else 0; for c in o.item_selected.get_connections(): o.item_selected.disconnect(c.callable)
			o.item_selected.connect(func(i): G.opz.lingua = ["it", "en"][i]; G.gioco.applica_opzioni("lingua"); G.gioco.salva_opzioni(); opzioni(u, da, 1)); riga.call("Lingua · Language", o)
			riga.call("Difficoltà", scelta.call("difficolta", ["Racconto", "Avventura", "Tempesta"])); riga.call("Corsa", scelta.call("corsa", ["Tieni premuto", "Un tocco: si accende e si spegne"])); riga.call("Sensibilità del mouse", cursore.call("mouse", 0.2, 2.5, 0.05)); riga.call("Inverti asse verticale", levetta.call("inverti")); riga.call("Scene filmate", scelta.call("scene", ["Sì", "No, vai dritto al gioco"]))
		3:
			riga.call("Grandezza dei testi", scelta.call("testi", ["Normale", "Grandi", "Molto grandi"])); riga.call("Grandezza di menu e scritte", scelta.call("interfaccia", ["Normale", "Grande", "Molto grande"])); riga.call("Fondo scuro dietro alle scritte", levetta.call("contrasto")); riga.call("Colori", scelta.call("colori", ["Come sono", "Protanopia: il rosso si confonde", "Deuteranopia: il verde si confonde", "Tritanopia: il blu si confonde"]))
			riga.call("Meno lampi", levetta.call("lampi")); riga.call("Dondolio mentre cammini", cursore.call("dondolio", 0, 1, 0.1)); var vo: bool = load("res://game/agio.gd").voce() != ""; var le: CheckButton = levetta.call("leggi"); le.disabled = not vo; riga.call("Leggi i dialoghi ad alta voce", le)
			corpo.add_child(u._lab("La lettura usa la voce del computer." if vo else "Questo computer non ha una voce nella lingua del gioco: si aggiunge dalle impostazioni di Windows.", 18, Color(1, 1, 1, 0.55), u.f_cors))
		2: riga.call("Musica", cursore.call("v_mus", 0, 1, 0.05)); riga.call("Effetti", cursore.call("v_eff", 0, 1, 0.05)); riga.call("Ambiente", cursore.call("v_amb", 0, 1, 0.05)); riga.call("Voci", cursore.call("v_voc", 0, 1, 0.05)); riga.call("La tua voce", scelta.call("tu", ["Ragazzo", "Ragazza", "Nessuna: leggo io"])); riga.call("I dialoghi vanno avanti da soli", levetta.call("scorri"))
	v.add_child(u._bott("Indietro", func(): G.gioco.salva_opzioni(); u._torna(da))); u.apri("opzioni", r)

static func comandi(u: CanvasLayer, da: String) -> void:
	var r: Control = u._sfondo(0.8); var v: VBoxContainer = u._centro(r, 1180, 8); v.add_child(u._tit("Comandi", 48)); var n: Label = u._lab("Clicca su un comando, poi premi il tasto che vuoi. Esc per lasciar perdere.", 20, Color(1, 1, 1, 0.65), u.f_cors); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(n); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 34); g.add_theme_constant_override("v_separation", 6); v.add_child(g)
	for a in Comodi.NOMI:
		var h := HBoxContainer.new(); h.custom_minimum_size.x = 570; h.add_theme_constant_override("separation", 10); var l: Label = u._lab(Comodi.NOMI[a], 20, Color.WHITE, u.f_testo); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
		if G.pad and (Comodi.PULS.has(a) or Comodi.LEVE.has(a)): var c: Label = u._lab(Comodi.nome(a), 19, Color(0.6, 0.85, 1.0), u.f_testo); h.add_child(c)
		var b: Button = u._bott(Comodi.nome_di(Comodi.attuale(a)), Callable(), 20); b.custom_minimum_size.x = 176; b.pressed.connect(func(): u.cattura(a, b)); h.add_child(b); g.add_child(h)
	for q in [["1 – 9, rotella, o LB e RB", "Scegli l'incantesimo"], ["Mouse, o levetta destra", "Guarda"]]: var h := HBoxContainer.new(); var l: Label = u._lab(q[1], 20, Color.WHITE, u.f_testo); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(u._lab(q[0], 20, u.ORO, u.f_testo)); g.add_child(h)
	var h2 := HBoxContainer.new(); h2.alignment = BoxContainer.ALIGNMENT_CENTER; h2.add_theme_constant_override("separation", 16); v.add_child(h2); h2.add_child(u._bott("Rimetti quelli di prima", func(): Comodi.azzera(); G.gioco.salva_opzioni(); comandi(u, da), 24)); h2.add_child(u._bott("Indietro", func(): G.gioco.salva_opzioni(); u._torna(da), 24)); u._com_da = da; u.apri("comandi", r)
