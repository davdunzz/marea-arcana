extends RefCounted
## La carta del mondo: si ingrandisce, si trascina, si interroga e ci si appunta sopra. I paesi si vedono casa per casa.
const G = preload("res://game/g.gd")
const Testi = preload("res://game/testi_vivo.gd")
const INK := Color(0.22, 0.13, 0.08)
const ROSSO := Color(0.78, 0.14, 0.09)
const NOMI := {
	"isola": {"tobia": "Capanna di Tobia", "tempio": "Tempio", "rovi": "Giardino di spine", "vento": "Rupe del vento", "faro": "Faro", "rune": "Cerchio di rune"},
	"brumaria": {"portolume": "Portolume", "colledoro": "Colledoro", "selva": "Selva Sussurrante", "madre": "Quercia Madre", "cerchio": "I Monoliti", "fangombra": "Fangombra", "ambra": "Valle d'Ambra", "rovine": "Vetusta", "monastero": "Monastero", "brinalba": "Brinalba", "borgosalice": "Borgosalice", "astralba": "Astralba", "lago": "Lago Specchio", "isola1": "Isola del Pescatore", "isola2": "Isola del Sonno", "isola3": "Isola Lunga", "fonte": "Fonte Gelata", "retequieta": "Retequieta", "ventolana": "Ventolana", "cenerbosco": "Cenerbosco", "ultimalba": "Ultimalba"}}
const GRANDI := ["portolume", "astralba", "colledoro", "borgosalice", "retequieta", "ventolana", "cenerbosco", "ultimalba"]
const TestiP = preload("res://game/testi_paesi.gd")
const ZONE := ["selva", "fangombra", "ambra", "lago"]
const FILTRI := [["missioni", "Missioni e incarichi"], ["pietre", "Pietre-guida"], ["paesi", "Botteghe, pozzi e pentole"], ["tesori", "Tesori già trovati"], ["segni", "I tuoi appunti"]]
const SIMBOLI := 5

static func segni() -> Array:
	var d: Dictionary = G.dati.get("segni", {}); if not d.has(G.mondo.nome): d[G.mondo.nome] = []
	G.dati.segni = d; return d[G.mondo.nome]
static func appunta(p: Vector3, k: int) -> bool:
	## un segno messo da fuori, senza aprire la carta: col cannocchiale, o per una soffiata
	var l := segni(); if l.size() >= 40: return false
	l.append([snappedf(p.x, 0.1), snappedf(p.z, 0.1), k]); return true
static func mostra(u) -> void: var t := Tela.new(); t.u = u; t.prepara()
static func passato(k: String) -> bool: return (G.dati.get("passati", []) as Array).has(k)
static func passa(o: Vector3) -> void:
	## si ricorda dove si e' stati
	var l: Array = G.dati.get("passati", []); var P: Dictionary = G.luoghi.P
	for k in P: if not l.has(k) and Vector2(P[k].x - o.x, P[k].z - o.z).length() < 85.0: l.append(k)
	G.dati.passati = l

class Tela extends Control:
	static var filtri := {"missioni": true, "pietre": true, "paesi": true, "tesori": true, "segni": true}
	var u; var r: Control; var foglio: TextureRect; var lato := 900.0; var me := 1.0; var zoom := 1.0; var zoom_mira := 1.0; var cen := Vector2(0.5, 0.5); var perno := Vector2.INF
	var giu := Vector2.INF; var mosso := false; var icone: Array = []; var scelta := {}; var scheda: VBoxContainer; var case_: ArrayMesh; var _t := 0.0; var fermi: Array = []; var S := Vector2.ZERO

	func prepara() -> void:
		r = u._sfondo(0.86); S = u.get_viewport().get_visible_rect().size; me = G.mondo.meta; lato = S.y - 70.0; clip_contents = true; position = Vector2(26, 35); size = Vector2(S.x - 26 - 340, lato); mouse_filter = Control.MOUSE_FILTER_STOP; process_mode = Node.PROCESS_MODE_ALWAYS; mouse_default_cursor_shape = Control.CURSOR_CROSS
		var sf := ColorRect.new(); sf.color = Color(0.43, 0.475, 0.44); sf.size = size; sf.mouse_filter = Control.MOUSE_FILTER_IGNORE; sf.show_behind_parent = true; add_child(sf); foglio = TextureRect.new(); foglio.texture = load("res://assets/ui/mappa_%s.webp" % G.mondo.nome); foglio.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; foglio.mouse_filter = Control.MOUSE_FILTER_IGNORE; foglio.show_behind_parent = true; foglio.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; add_child(foglio); r.add_child(self)
		if G.isole: foglio.size = Vector2(lato, lato); u._carta_isole(foglio, func(p: Vector3) -> Vector2: return Vector2((p.x + me) / (2 * me), (p.z + me) / (2 * me)) * foglio.size, me); for c in foglio.get_children(): c.queue_free()
		if G.mondo.nome == "brumaria": case_ = _disegna_case()
		var o: Vector3 = G.pg.global_position; cen = Vector2(0.5, 0.5); if G.mondo.nome == "brumaria": zoom = 1.0; zoom_mira = 1.0
		_colonna(); _raccogli(); _sistema(); _mostra_scheda({"t": "tu", "n": "Tu sei qui", "p": o, "d": _dove(o)}); u.apri("mappa", r)

	# ---------- la colonna a destra
	func _colonna() -> void:
		var v := VBoxContainer.new(); v.position = Vector2(S.x - 300, 40); v.custom_minimum_size.x = 274; v.add_theme_constant_override("separation", 9); r.add_child(v)
		v.add_child(u._lab({"brumaria": "Brumaria", "arcipelago": "Isole Senza Nome" if G.isole == null or not G.isole.ha("ultima") else "Le Isole di Marea"}.get(G.mondo.nome, "Scoglio di Nessuno"), 38, u.CARTA, u.f_tit)); if G.isole: v.add_child(u._lab("Nomi ritrovati: %d su 6" % G.isole.nomi().size(), 21, u.ORO, u.f_testo))
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", u._stile(Color(0.93, 0.87, 0.74, 0.97), Color(0.45, 0.31, 0.17, 0.9), 6, 16, 12)); p.custom_minimum_size.x = 274; v.add_child(p); scheda = VBoxContainer.new(); scheda.add_theme_constant_override("separation", 6); p.add_child(scheda)
		for f in FILTRI:
			if f[0] in ["pietre", "paesi"] and G.mondo.nome == "isola": continue
			var b := CheckBox.new(); b.text = G.tt(f[1]); b.button_pressed = filtri[f[0]]; b.add_theme_font_override("font", u.f_testo); b.add_theme_font_size_override("font_size", 19); b.add_theme_color_override("font_color", Color(1, 1, 1, 0.85)); b.toggled.connect(func(s): filtri[f[0]] = s; G.suono.fai("s_clic", -12); _raccogli(); queue_redraw()); v.add_child(b)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); for q in [["−", func(): _zooma(1.0 / 1.6, size * 0.5)], ["+", func(): _zooma(1.6, size * 0.5)], ["Dove sono", _centra]]: var b: Button = u._bott(q[0], q[1], 20); h.add_child(b)
		var l: Label = u._lab("Rotella: ingrandisci · Trascina: sposta\nClic: che cosa c'è qui" if not G.pad else "Levetta: sposta · Grilletti: ingrandisci\nX: che cosa c'è qui", 17, Color(1, 1, 1, 0.6), u.f_testo); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 270; v.add_child(l); v.add_child(u._bott("Chiudi", u.chiudi, 22))

	func _mostra_scheda(q: Dictionary) -> void:
		## che cosa c'e' nel punto toccato, e che cosa ci si puo' fare
		scelta = q; for c in scheda.get_children(): scheda.remove_child(c); c.queue_free()
		var t: Label = u._lab(q.n, 26, INK, u.f_tit); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 240; t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)); scheda.add_child(t)
		var o: Vector3 = G.pg.global_position; var m := Vector2(q.p.x - o.x, q.p.z - o.z).length(); var righe := []; if String(q.get("d", "")) != "": righe.append(G.tt(q.d))
		for x in q.get("altro", []): righe.append(G.tt(x))
		if m > 12.0: righe.append(G.t("A %d passi da te") % (int(m / 10.0) * 10))
		for x in righe: var l: Label = u._lab(G.Lingua.gia(x), 18, Color(INK, 0.92), u.f_testo); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 240; l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)); scheda.add_child(l)
		if q.has("g"): scheda.add_child(u._bott("Viaggia fin qui", func(): u.chiudi(); G.gioco.salta_a(q.g), 20))
		if q.t != "tu" and m > 12.0:
			var qui: bool = G.gioco.segnalino != Vector3.INF and Vector2(G.gioco.segnalino.x - q.p.x, G.gioco.segnalino.z - q.p.z).length() < 6.0
			scheda.add_child(u._bott("Togli il segnalino" if qui else "Segui questo punto", func(): G.gioco.segna(Vector3.INF if qui else Vector3(q.p.x, maxf(G.alt(q.p.x, q.p.z), 0) + 2, q.p.z)); _mostra_scheda(q); queue_redraw(), 20))
		if q.t == "segno": scheda.add_child(u._bott("Cancella l'appunto", func(): _segni().erase(q.s); _raccogli(); _mostra_scheda({"t": "punto", "n": "Un punto sulla carta", "p": q.p, "d": _dove(q.p)}); queue_redraw(), 20))
		elif q.t != "tu" and _segni().size() < 40:
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 5); scheda.add_child(h); var l: Label = u._lab("Appunta", 17, Color(INK, 0.8), u.f_testo); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)); h.add_child(l)
			for k in SIMBOLI: var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(32, 32); b.draw.connect(func(): simbolo(b, k, Vector2(16, 16), 1.0 if not b.is_hovered() else 1.25)); b.pressed.connect(func(): var s := [snappedf(q.p.x, 0.1), snappedf(q.p.z, 0.1), k]; _segni().append(s); G.suono.fai("s_pagina", -8, 1.2); _raccogli(); _mostra_scheda(_voce_segno(s)); queue_redraw()); h.add_child(b)

	func _segni() -> Array:
		var d: Dictionary = G.dati.get("segni", {}); if not d.has(G.mondo.nome): d[G.mondo.nome] = []
		G.dati.segni = d; return d[G.mondo.nome]
	func _voce_segno(s: Array) -> Dictionary: var p := Vector3(s[0], 0, s[1]); return {"t": "segno", "n": ["Bandierina", "Stella", "Croce", "Pericolo", "Cuore"][int(s[2]) % SIMBOLI], "p": p, "d": _dove(p), "s": s}
	func _dove(p: Vector3) -> String:
		## il posto con un nome piu' vicino
		var N: Dictionary = _nomi(); var b := ""; var m := 260.0; for k in N: var d := Vector2(G.luoghi.P[k].x - p.x, G.luoghi.P[k].z - p.z).length(); if d < m: m = d; b = k
		if b == "": return "In mare" if G.alt(p.x, p.z) < -0.5 else "In aperta campagna"
		return G.t("Vicino a: %s") % G.t(N[b])
	func _nomi() -> Dictionary: return NOMI.get(G.mondo.nome, {})

	# ---------- che cosa c'e' sulla carta
	func _raccogli() -> void:
		icone.clear(); var P: Dictionary = G.luoghi.P; var N := _nomi()
		for k in N:
			var altro := []; if G.mondo.nome == "brumaria":
				var l := []; for id in G.incarichi.INC: var da = G.incarichi._chi(id) if G.incarichi.aperto(id) and String(G.incarichi.INC[id].da) != "@bacheca" else null; if da != null and da.global_position.distance_to(P[k]) < 230.0: l.append(G.t(G.incarichi.INC[id].nome))
				if G.lavori and G.lavori.PAESI.has(k): var g: int = G.lavori.grado(G.lavori.fama(k)); altro.append(G.t("Il tuo nome qui: %s (lavori fatti: %d)") % [G.t(G.lavori.Testi.FAMA[g - 1][1] if g > 0 else "Gente di passaggio"), G.lavori.fama(k)])
				if not l.is_empty() and (Carta().passato(k) or k in GRANDI): altro.append(G.t("Qui c'è bisogno di te: %s") % ", ".join(l.slice(0, 3)))
			icone.append({"t": "luogo", "n": N[k], "p": P[k], "d": Testi.POSTI.get(k, TestiP.POSTI.get(k, "")) if Carta().passato(k) or G.mondo.nome == "isola" else "Qui non hai ancora messo piede. Il diario ha lasciato una riga bianca.", "k": k, "altro": altro})
		if G.isole: for q in G.isole.carta(): if q.vista: icone.append({"t": "luogo", "n": q.nome, "p": q.p, "d": "", "k": "", "vero": q.vero, "giu": float(q.r) * 0.62})
		if filtri.pietre: for g in G.gioco.guide: if (G.dati.get("guide", []) as Array).has(g.id): icone.append({"t": "pietra", "n": g.nome, "p": g.pos, "d": "Una pietra-guida sveglia. Basta toccarla da qui.", "g": g})
		if filtri.paesi and G.vivo:
			for e in G.vivo.cose:
				var c: String = {"acqua": "acque", "cucina": "fuochi", "campana": "campane"}.get(e.fare, ""); if c != "" and (c != "fuochi" or e.che == "calderone"): icone.append({"t": c, "n": Testi.NOTE[c][0], "p": e.p, "d": Testi.NOTE[c][1], "da": 3.4})
			for k in ["taverna", "bottega", "emporio"]: if G.luoghi.nodi.has(k) and G.mondo.nome == "brumaria": icone.append({"t": k, "n": Testi.NOTE[k][0], "p": G.luoghi.nodi[k].global_position, "d": Testi.NOTE[k][1], "da": 2.0})
		if filtri.tesori: for t in G.gioco.tesori: if t.preso: icone.append({"t": "tesoro", "n": {"stella": "Una stella caduta", "forziere": "Un forziere", "bottiglia": "Un messaggio in bottiglia", "figurina": "Una figurina"}.get(t.t, "Un tesoro"), "p": t.pos, "d": "Già tuo.", "da": 1.7})
		if filtri.segni: for s in _segni(): icone.append(_voce_segno(s))
		if filtri.missioni:
			for id in G.incarichi.INC: if G.incarichi.aperto(id):
				var da: Node3D = G.incarichi._chi(id) if String(G.incarichi.INC[id].da) != "@bacheca" else G.luoghi.nodi.get("bacheca"); if da and da.global_position.y > -300.0: icone.append({"t": "chiede", "n": G.incarichi.INC[id].nome, "p": da.global_position, "d": "Qualcuno, qui, ha un lavoro per te.", "da": 1.7})
			for id in G.incarichi.lav: for z in G.incarichi.punti(id): icone.append({"t": "incarico", "n": G.incarichi.INC[id].nome, "p": z, "d": "Un incarico che hai già preso.", "id": id})
			if G.lavori: for k in G.lavori.bacheche: icone.append({"t": "bacheca", "n": "Bacheca dei lavori", "p": G.lavori.bacheche[k].global_position, "d": "Tre avvisi nuovi ogni giorno.", "da": 1.7})
			if G.lavori: for m in G.lavori.mappe(): icone.append({"t": "ics", "n": "La X della mappa", "p": Vector3(m.p[0], G.alt(m.p[0], m.p[1]), m.p[1]), "d": "Qui, secondo Nonno Bussola, c'è qualcosa sotto terra."})
			if G.lavori and not G.lavori.cor.is_empty(): for z in G.lavori.cor.pp: icone.append({"t": "lavoro", "n": G.lavori.Testi.NOMI[G.lavori.cor.tipo], "p": z if z is Vector3 else z.global_position, "d": "Il lavoro che hai preso in bacheca."})
			var q: Vector3 = G.storia.meta_attuale(); if q != Vector3.INF: icone.append({"t": "missione", "n": "Il prossimo passo", "p": q, "d": "Il diario punta qui. Insiste, anzi."})
		if G.insieme and G.insieme.vivo(): for q in G.insieme.segnali(): icone.append({"t": "amico", "n": q.nome, "p": q.p, "d": "Un amico, in carne e mantello.", "c": q.c})
		if G.barca.pronta and G.pg.modo != "barca": icone.append({"t": "barca", "n": "La tua barca", "p": G.barca.global_position, "d": "Ti aspetta. Le barche sono pazienti."})
	func Carta() -> GDScript: return load("res://game/carta.gd")

	func _disegna_case() -> ArrayMesh:
		## strade, mura e tetti dei paesi, in metri: un disegno solo
		var v := PackedVector2Array(); var c := PackedColorArray(); var D: Dictionary = load("res://game/paesi.gd").leggi(); var Pa = load("res://game/paesi.gd")
		var quad := func(a: Vector2, b: Vector2, e: Vector2, f: Vector2, k: Color) -> void: v.append_array([a, b, e, a, e, f]); for i in 6: c.append(k)
		for k in D:
			for s in D[k].vie + ([[D[k].strada[0], D[k].strada[1], "terra"]] if D[k].has("strada") else []):
				var w: float = float(s[1]) * 0.5; var col := Color(0.80, 0.74, 0.62, 0.95) if s[2] == "lastre" else Color(0.70, 0.56, 0.38, 0.85)
				for i in range(s[0].size() - 1): var a := Vector2(s[0][i][0], s[0][i][1]); var b := Vector2(s[0][i + 1][0], s[0][i + 1][1]); var d := (b - a).normalized(); var n := Vector2(-d.y, d.x) * w; a -= d * w * 0.5; b += d * w * 0.5; quad.call(a - n, b - n, b + n, a + n, col)
			for q in D[k].mura: var x := Transform2D(-deg_to_rad(q[2]), Vector2(q[0], q[1])); quad.call(x * Vector2(-4, -1), x * Vector2(4, -1), x * Vector2(4, 1), x * Vector2(-4, 1), Color(0.36, 0.31, 0.27))
			for q in D[k].torri: var x := Vector2(q[0], q[1]); for i in 8: var a := i * TAU / 8; var b := a + TAU / 8; v.append_array([x, x + Vector2(cos(a), sin(a)) * 3.4, x + Vector2(cos(b), sin(b)) * 3.4]); for j in 3: c.append(Color(0.30, 0.25, 0.22))
		for n in G.luoghi.get_children():
			if not n is Node3D or not n.has_meta("casa"): continue
			var che := String(n.get_meta("che", n.scene_file_path.get_file().get_basename())); var q: Array = Pa.PIENI.get(che, [6.5, 12.0, 9, 12] if che == "chiesa" else ([5.5, 4.0, 9, 12] if che == "municipio" else [])); if q.is_empty(): continue
			var x := Transform2D(-n.global_rotation.y, Vector2(n.global_position.x, n.global_position.z)); var a: float = q[0] + 0.5; var b: float = q[1] + 0.4; var blu: bool = n.get_meta("paese", "") == "borgosalice" or n.global_position.distance_to(G.luoghi.P.borgosalice) < 130.0; var t := Color(0.36, 0.44, 0.52) if blu else Color(0.66, 0.36, 0.24); t = t.darkened(0.12 * absf(sin(n.global_position.x * 1.7)))
			var o := x.basis_xform_inv(Vector2(0, 0)); o = Vector2(0.9, 0.9); quad.call(x * Vector2(-a, -b) + o, x * Vector2(a, -b) + o, x * Vector2(a, b) + o, x * Vector2(-a, b) + o, Color(0.12, 0.08, 0.05, 0.45))
			var z := 0.28; quad.call(x * Vector2(-a - z, -b - z), x * Vector2(a + z, -b - z), x * Vector2(a + z, b + z), x * Vector2(-a - z, b + z), Color(0.20, 0.11, 0.07)); var sx := x.basis_xform(Vector2(-1, 0)).dot(Vector2(-0.7, -0.7)); quad.call(x * Vector2(-a, -b), x * Vector2(0, -b), x * Vector2(0, b), x * Vector2(-a, b), t.lightened(maxf(sx, 0) * 0.25).darkened(maxf(-sx, 0) * 0.30)); quad.call(x * Vector2(0, -b), x * Vector2(a, -b), x * Vector2(a, b), x * Vector2(0, b), t.lightened(maxf(-sx, 0) * 0.25).darkened(maxf(sx, 0) * 0.30))
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_COLOR] = c; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES); return m

	# ---------- muoversi sul foglio
	func scala() -> float: return lato * zoom / (2.0 * me)
	func px(p: Vector3) -> Vector2: return size * 0.5 + (Vector2((p.x + me) / (2 * me), (p.z + me) / (2 * me)) - cen) * lato * zoom
	func mondo(q: Vector2) -> Vector3: var a := (q - size * 0.5) / (lato * zoom) + cen; var x := a.x * 2 * me - me; var z := a.y * 2 * me - me; return Vector3(x, G.alt(x, z), z)
	func massimo() -> float: return clampf(me / 145.0, 3.0, 14.0)
	func _sistema() -> void:
		var m := size / (lato * zoom) * 0.5; for i in 2: cen[i] = 0.5 if m[i] >= 0.5 else clampf(cen[i], m[i], 1.0 - m[i])
		foglio.size = Vector2(lato, lato) * zoom; foglio.position = size * 0.5 - cen * lato * zoom; queue_redraw()
	func _zooma(k: float, q: Vector2) -> void: zoom_mira = clampf(zoom_mira * k, 1.0, massimo()); perno = q
	func _centra() -> void: var o: Vector3 = G.pg.global_position; cen = Vector2((o.x + me) / (2 * me), (o.z + me) / (2 * me)); zoom_mira = maxf(zoom_mira, minf(5.0, massimo())); perno = size * 0.5; _sistema()
	func _process(dt: float) -> void:
		_t += dt
		if G.pad:
			var j := Input.get_vector("sinistra", "destra", "avanti", "indietro"); var k := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if k.length() > 0.25: j = k
			if j.length() > 0.2: cen += j * dt * 0.75 / zoom; _sistema()
			var g := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT); if absf(g) > 0.1: _zooma(pow(3.0, g * dt), size * 0.5)
			if Input.is_joy_button_pressed(0, JOY_BUTTON_X) != mosso: mosso = not mosso; if mosso: tocca(size * 0.5)
		if absf(zoom - zoom_mira) > 0.002 * zoom:
			var z := zoom; zoom = lerpf(zoom, zoom_mira, 1.0 - exp(-dt * 14.0)); if perno != Vector2.INF: cen += (perno - size * 0.5) * (1.0 / z - 1.0 / zoom) / lato
			_sistema()
		else: queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			match e.button_index:
				MOUSE_BUTTON_WHEEL_UP: if e.pressed: _zooma(1.28, e.position)
				MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: _zooma(1.0 / 1.28, e.position)
				MOUSE_BUTTON_LEFT:
					if e.pressed:
						giu = e.position; mosso = false; if e.double_click: _zooma(2.0, e.position)
					else:
						if giu != Vector2.INF and not mosso: tocca(e.position)
						giu = Vector2.INF
				MOUSE_BUTTON_RIGHT: if e.pressed: G.gioco.segna(Vector3.INF); queue_redraw()
		elif e is InputEventMouseMotion and giu != Vector2.INF:
			if not mosso and e.position.distance_to(giu) > 6.0: mosso = true
			if mosso: cen -= e.relative / (lato * zoom); _sistema()
		elif e is InputEventMagnifyGesture: _zooma(e.factor, e.position)

	func tocca(q: Vector2) -> void:
		## la cosa piu' vicina al dito; se non c'e' niente, il punto nudo
		var b := {}; var m := 24.0
		for i in icone:
			if zoom < float(i.get("da", 0.0)): continue
			var d := px(i.p).distance_to(q) + (6.0 if i.t == "luogo" else 0.0); if d < m: m = d; b = i
		G.suono.fai("s_passa", -8)
		if b.is_empty(): var p := mondo(q); b = {"t": "punto", "n": "Un punto sulla carta", "p": p, "d": _dove(p)}
		_mostra_scheda(b); queue_redraw()

	# ---------- disegno
	static func simbolo(c: CanvasItem, k: int, p: Vector2, s := 1.0) -> void:
		var o := Color(0.12, 0.07, 0.04)
		match k:
			0: c.draw_line(p + Vector2(-6, 11) * s, p + Vector2(-6, -11) * s, o, 2.4 * s, true); c.draw_colored_polygon([p + Vector2(-5, -11) * s, p + Vector2(9, -6.5) * s, p + Vector2(-5, -1.5) * s], Color(0.75, 0.16, 0.10))
			1:
				var l := PackedVector2Array(); for i in 10: var a := -PI / 2 + i * TAU / 10; l.append(p + Vector2(cos(a), sin(a)) * (11.0 if i % 2 == 0 else 4.8) * s)
				c.draw_colored_polygon(l, Color(0.86, 0.60, 0.12)); l.append(l[0]); c.draw_polyline(l, o, 1.3 * s, true)
			2: for z in [1, -1]: c.draw_line(p + Vector2(-8, -8 * z) * s, p + Vector2(8, 8 * z) * s, o, 5.4 * s, true)
			3: c.draw_circle(p + Vector2(0, -2) * s, 8.5 * s, o, true, -1, true); c.draw_rect(Rect2(p + Vector2(-4.5, 4) * s, Vector2(9, 6) * s), o); for z in [-1, 1]: c.draw_circle(p + Vector2(3.4 * z, -2) * s, 2.5 * s, Color(0.95, 0.90, 0.78), true, -1, true)
			_: for z in [-1, 1]: c.draw_circle(p + Vector2(4.4 * z, -3) * s, 5.2 * s, Color(0.72, 0.13, 0.20), true, -1, true)
		if k == 2: for z in [1, -1]: c.draw_line(p + Vector2(-7, -7 * z) * s, p + Vector2(7, 7 * z) * s, Color(0.78, 0.14, 0.09), 2.8 * s, true)
		if k == 4: c.draw_colored_polygon([p + Vector2(-9.2, -1) * s, p + Vector2(9.2, -1) * s, p + Vector2(0, 11) * s], Color(0.72, 0.13, 0.20))
	func _rombo(p: Vector2, l: float, c: Color) -> void: draw_colored_polygon([p + Vector2(0, -l - 2), p + Vector2(l * 0.75 + 2, 0), p + Vector2(0, l + 2), p + Vector2(-l * 0.75 - 2, 0)], Color(0.97, 0.93, 0.82)); draw_colored_polygon([p + Vector2(0, -l), p + Vector2(l * 0.75, 0), p + Vector2(0, l), p + Vector2(-l * 0.75, 0)], c)
	func _tondo(p: Vector2, l: float) -> void: draw_circle(p, l + 1.5, Color(0.25, 0.15, 0.08, 0.9), true, -1, true); draw_circle(p, l, Color(0.95, 0.90, 0.78), true, -1, true)
	func _scritta(t: String, p: Vector2, g: int, c: Color, sotto := 0.0) -> void:
		var f: Font = u.f_tit; var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x; var q := Rect2(p + Vector2(-w * 0.5, sotto - g * 0.8), Vector2(w, g))
		for z in fermi: if z.intersects(q): return      # niente scritte una sopra l'altra
		fermi.append(q.grow(3)); draw_string_outline(f, p + Vector2(-w * 0.5, sotto), t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, 7, Color(0.96, 0.91, 0.79, 0.85)); draw_string(f, p + Vector2(-w * 0.5, sotto), t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, c)

	func _draw() -> void:
		if case_: var s := scala(); draw_mesh(case_, null, Transform2D(Vector2(s, 0), Vector2(0, s), px(Vector3.ZERO)))
		fermi.clear(); var area := Rect2(Vector2.ZERO, size).grow(60); var z := clampf(0.85 + zoom * 0.05, 0.9, 1.25)
		for i in icone:
			if i.t == "luogo" or zoom < float(i.get("da", 0.0)): continue
			var p := px(i.p); if not area.has_point(p): continue
			match i.t:
				"pietra": _tondo(p, 9.0 * z); for q in [6.0, 2.6]: draw_colored_polygon([p + Vector2(0, -q) * z, p + Vector2(q * 0.8, 0) * z, p + Vector2(0, q) * z, p + Vector2(-q * 0.8, 0) * z], Color(0.05, 0.42, 0.58) if q > 4 else Color(0.75, 0.95, 1.0))
				"acque": _tondo(p, 7.0 * z); draw_circle(p + Vector2(0, 1.6) * z, 3.4 * z, Color(0.16, 0.42, 0.66), true, -1, true); draw_colored_polygon([p + Vector2(-2.8, 0.2) * z, p + Vector2(2.8, 0.2) * z, p + Vector2(0, -5.2) * z], Color(0.16, 0.42, 0.66))
				"fuochi": _tondo(p, 7.0 * z); draw_circle(p + Vector2(0, 0.6) * z, 4.0 * z, INK, true, -1, true); draw_rect(Rect2(p + Vector2(-5, -3.6) * z, Vector2(10, 2.2) * z), INK)
				"campane": _tondo(p, 8.0 * z); draw_colored_polygon([p + Vector2(-2, -5) * z, p + Vector2(2, -5) * z, p + Vector2(4.6, 3) * z, p + Vector2(-4.6, 3) * z], Color(0.62, 0.42, 0.10)); draw_circle(p + Vector2(0, 4.4) * z, 1.5 * z, INK, true, -1, true)
				"taverna", "bottega", "emporio":
					_tondo(p, 9.0 * z)
					if i.t == "taverna": draw_rect(Rect2(p + Vector2(-4.5, -4) * z, Vector2(7, 9) * z), Color(0.72, 0.46, 0.14)); draw_arc(p + Vector2(3, 0.4) * z, 2.8 * z, -PI / 2, PI / 2, 10, Color(0.45, 0.27, 0.08), 1.8 * z, true)
					elif i.t == "bottega": draw_line(p + Vector2(-5, 5) * z, p + Vector2(4, -4) * z, INK, 2.2 * z, true); draw_circle(p + Vector2(4.6, -4.6) * z, 2.2 * z, Color(0.86, 0.60, 0.12), true, -1, true)
					else: draw_circle(p + Vector2(0, 1.4) * z, 4.6 * z, Color(0.50, 0.33, 0.16), true, -1, true); draw_line(p + Vector2(-2.4, -3.6) * z, p + Vector2(2.4, -3.6) * z, INK, 2.0 * z, true)
				"tesoro": draw_line(p + Vector2(-4, 0), p + Vector2(-1, 3.4), Color(0.10, 0.34, 0.16), 2.4, true); draw_line(p + Vector2(-1, 3.4), p + Vector2(5, -4), Color(0.10, 0.34, 0.16), 2.4, true)
				"segno": simbolo(self, int(i.s[2]), p, z)
				"chiede": _tondo(p, 9.0 * z); draw_rect(Rect2(p + Vector2(-1.5, -6) * z, Vector2(3, 7.4) * z), Color(0.72, 0.46, 0.04)); draw_circle(p + Vector2(0, 4.4) * z, 1.9 * z, Color(0.72, 0.46, 0.04), true, -1, true)
				"incarico": _rombo(p, 9.0, Color(0.05, 0.45, 0.62) if i.id == G.incarichi.scelto else Color(0.25, 0.42, 0.5, 0.8))
				"ics": simbolo(self, 2, p, 1.15 * z)
				"lavoro": _rombo(p, 9.0, Color(0.16, 0.50, 0.14))
				"bacheca": _tondo(p, 8.0 * z); draw_rect(Rect2(p + Vector2(-5, -4) * z, Vector2(10, 6.4) * z), Color(0.50, 0.33, 0.16)); draw_rect(Rect2(p + Vector2(-3.4, -2.8) * z, Vector2(2.8, 3.8) * z), Color(0.97, 0.93, 0.82)); draw_rect(Rect2(p + Vector2(0.8, -2.8) * z, Vector2(2.8, 3.2) * z), Color(0.97, 0.93, 0.82)); draw_line(p + Vector2(0, 2.4) * z, p + Vector2(0, 6) * z, INK, 1.8 * z, true)
				"missione": draw_circle(p, 15.0 + sin(_t * 3.0) * 3.0, Color(ROSSO, 0.22), true, -1, true); _rombo(p, 11.0, ROSSO)
				"amico": draw_circle(p, 9.0 * z, INK, true, -1, true); draw_circle(p, 7.4 * z, i.c, true, -1, true); draw_string(u.f_bold if "f_bold" in u else ThemeDB.fallback_font, p + Vector2(-20, 5.5 * z), String(i.n).substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 40, int(15 * z), INK)
				"barca": draw_colored_polygon([p + Vector2(-8, 1), p + Vector2(8, 1), p + Vector2(4, 6), p + Vector2(-4, 6)], INK); draw_line(p + Vector2(0, 1), p + Vector2(0, -9), INK, 1.6, true); draw_colored_polygon([p + Vector2(1, -9), p + Vector2(7, -1), p + Vector2(1, -1)], INK)
		if G.gioco.segnalino != Vector3.INF: var p := px(G.gioco.segnalino); draw_circle(p, 7, Color(0.1, 0.35, 0.65), true, -1, true); draw_arc(p, 12 + sin(_t * 3.0) * 2.0, 0, TAU, 24, Color(0.1, 0.35, 0.65), 2.0, true); _tratto(px(G.pg.global_position), p)
		if not scelta.is_empty() and scelta.t != "tu": var p := px(scelta.p); draw_arc(p, 17, _t, _t + TAU * 0.8, 28, Color(0.55, 0.12, 0.06, 0.9), 2.2, true)
		# i nomi: prima quelli importanti
		for gr in [true, false]:
			for i in icone:
				if i.t != "luogo" or (i.k in GRANDI or i.get("vero", false)) != gr or zoom > 7.0 and not gr: continue
				var p := px(i.p + Vector3(0, 0, i.get("giu", 0.0))); if not area.has_point(p): continue
				var noto: bool = i.k == "" or Carta().passato(i.k) or G.mondo.nome == "isola"; _scritta(G.t(i.n), p, int((21 if gr else 16) * minf(z, 1.15)), Color(INK, 1.0 if noto else 0.62), 0.0 if i.k in ZONE or i.k == "" else 24.0 * z)
				if i.k != "" and not i.k in ZONE and zoom < 3.0: draw_circle(p, 3.4, Color(INK, 0.9 if noto else 0.45), true, -1, true)
		if zoom >= 2.0: for i in icone: if i.t in ["taverna", "bottega", "emporio", "pietra"] and area.has_point(px(i.p)): _scritta(G.t(i.n), px(i.p), 15, INK, 24.0 * z)
		var a := px(G.pg.global_position); var R := Transform2D(-G.pg.yaw, a); draw_circle(a, 20, Color(0.10, 0.22, 0.55, 0.16), true, -1, true); draw_colored_polygon([R * Vector2(0, -14), R * Vector2(9, 9), R * Vector2(0, 4), R * Vector2(-9, 9)], Color(0.10, 0.22, 0.55)); draw_polyline([R * Vector2(0, -14), R * Vector2(9, 9), R * Vector2(0, 4), R * Vector2(-9, 9), R * Vector2(0, -14)], Color(1, 1, 1, 0.85), 1.5, true)
		_regolo(); if G.pad: var q := size * 0.5; for w in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]: draw_line(q + w * 5, q + w * 15, INK, 2.0, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.24, 0.13, 0.9), false, 3.0)
	func _tratto(a: Vector2, b: Vector2) -> void:
		var l := a.distance_to(b); if l < 30.0: return
		var d := (b - a) / l; var s := 14.0 + fposmod(_t * 14.0, 14.0); while s < l - 14.0: draw_line(a + d * s, a + d * minf(s + 7.0, l - 14.0), Color(0.1, 0.35, 0.65, 0.55), 2.0, true); s += 14.0
	func _regolo() -> void:
		var s := scala(); var m := 1000.0; for q in [20.0, 50.0, 100.0, 200.0, 500.0, 1000.0]: if q * s > 70.0: m = q; break
		var p := Vector2(18, size.y - 20); draw_line(p, p + Vector2(m * s, 0), INK, 2.5, true); for x in [0.0, m * s]: draw_line(p + Vector2(x, -5), p + Vector2(x, 5), INK, 2.5, true)
		draw_string_outline(u.f_testo, p + Vector2(6, -9), G.t("%d passi") % int(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0.96, 0.91, 0.79, 0.85)); draw_string(u.f_testo, p + Vector2(6, -9), G.t("%d passi") % int(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
