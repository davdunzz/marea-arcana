extends Node
## Le scene filmate: inquadrature in fila, bande nere, sottotitoli, e chi vuole le salta.
const G = preload("res://game/g.gd")
const NOMI := {"marea": "Marea", "ostro": "Comandante Ostro"}
var attiva := false
var forza := false                 # le prove visive la accendono: durante i test automatici le scene non partono
var filtro := {}                   # solo per il filmato di presentazione: quali piani girare, e quanto lunghi
var cam: Camera3D
var scena: Node3D                  # oggetti di scena, tolti alla fine
var _salta := false
var _tenuto := 0.0
var _ui: Control
var _su: ColorRect
var _giu: ColorRect
var _chi: Label
var _dice: Label
var _hint: Label
var _tdice := 0.0
var _t := 0.0
var _attori := {}                  # chi e' in scena, per nome: la voce esce da li' e le labbra la seguono

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS
func si_puo() -> bool: return forza or (not G.prova and int(G.opz.get("scene", 0)) == 0)

func _crea_ui() -> void:
	_ui = Control.new(); _ui.set_anchors_preset(Control.PRESET_FULL_RECT); _ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; G.ui.add_child(_ui); G.ui.move_child(G.ui.velo, -1)
	for k in 2:
		var b := ColorRect.new(); b.color = Color.BLACK; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.anchor_right = 1.0; b.anchor_top = 0.0 if k == 0 else 1.0; b.anchor_bottom = b.anchor_top; _ui.add_child(b)
		if k == 0: _su = b
		else: _giu = b
	_chi = G.ui._lab("", 22, G.ui.ORO, G.ui.f_tit); _dice = G.ui._lab("", 27, Color(0.96, 0.95, 0.91), G.ui.f_testo)
	for l in [_chi, _dice]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.anchor_left = 0.12; l.anchor_right = 0.88; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _ui.add_child(l)
	_chi.anchor_top = 0.842; _chi.anchor_bottom = 0.842; _dice.anchor_top = 0.878; _dice.anchor_bottom = 0.878; G.ui.grandezza_su(_dice, 27)
	_hint = G.ui._lab("Tieni premuto {usa} per saltare la scena", 16, Color(1, 1, 1, 0.0), G.ui.f_cors); _hint.anchor_left = 1.0; _hint.anchor_right = 1.0; _hint.offset_left = -430; _hint.offset_right = -36; _hint.offset_top = 26; _hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _ui.add_child(_hint)

func _bande(k: float) -> void: var h: float = G.ui.get_viewport().get_visible_rect().size.y * 0.115 * k; _su.offset_bottom = h; _giu.offset_top = -h

func _input(e: InputEvent) -> void:
	if not attiva: return
	if e.is_action_pressed("ui_cancel") and not (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B): _salta = true
	if e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton: _hint.modulate.a = 1.0; _hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.75)); get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not attiva: return
	_tenuto = _tenuto + dt if Input.is_action_pressed("usa") or Input.is_action_pressed("salta") else 0.0
	if _tenuto > 0.65: _salta = true
	_hint.modulate.a = maxf(_hint.modulate.a - dt * 0.25, 0.0) if _tenuto <= 0.0 else 1.0
	for n in _attori.values(): if is_instance_valid(n) and n.has_meta("volto"): n.get_meta("volto").agg(dt, Vector3.INF, n)
	_tdice -= dt; var a := clampf(_tdice * 3.0, 0.0, 1.0); _chi.modulate.a = a; _dice.modulate.a = a

func parla(chi: String, t: String, d := 0.0) -> void:
	var v: float = G.voci.di(chi if chi != "" else "Narratore", t, _attori.get(chi) if is_instance_valid(_attori.get(chi)) else null, "scena"); if v > 0.0: d = maxf(maxf(d, 1.6 + t.length() * 0.055) if d <= 0.0 else d, v + 0.4)
	_chi.text = G.tt(chi if chi != "Tu" else String(G.dati.get("nome", "Tu"))); _dice.text = G.tt(t); _tdice = d if d > 0.0 else 1.6 + t.length() * 0.055

static func _v(x: Variant) -> Vector3:
	if x is Vector3: return x
	if x is Callable: return x.call()
	if x is Array: return _v(x[0]) + (x[1] as Vector3)          # [nodo, scarto]
	return (x as Node3D).global_position if is_instance_valid(x) else Vector3.ZERO

func gira(piani: Array, opz := {}) -> void:
	## un piano: {t, da, a, guarda, guarda_a, fov:[..], punti:[…], detti:[[quando, chi, frase, durata]], ev:[[quando, funzione]], nero:true, dolce:false, segui:nodo, mano:0.0}
	if not si_puo():
		for p in piani: for e in p.get("ev", []): if e.size() > 2 and e[2]: (e[1] as Callable).call()
		if is_instance_valid(scena): scena.queue_free()
		scena = null; return
	if not filtro.is_empty():
		var l := []
		for k in filtro: var p: Dictionary = piani[k]; p.erase("detti"); p.erase("chiude"); p.apre = 0.04; l.append(p); if float(filtro[k]) > 0.0: p.t = filtro[k]
		piani = l
	attiva = true; _salta = false; _tenuto = 0.0; G.cielo.cielo_scena = float(opz.get("cielo", -1.0)); var g = G.gioco; var era_hud: bool = G.ui.hud.visible; var era_fermo: bool = G.pg.fermo; var era_sotto: bool = G.cielo.sotto; G.pg.fermo = true; G.ui.hud.visible = false; G.pg.braccia.visible = false; G.pg.set_process(false); G.pg.intoccabile = 99.0; _crea_ui(); _bande(1.0 if opz.get("nero", false) else 0.0)
	cam = Camera3D.new(); add_child(cam); cam.cull_mask = 0x7FFFF; cam.far = 9000; cam.near = 0.08; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.global_transform = G.pg.cam.global_transform; cam.fov = G.pg.cam.fov; var ult: Vector3 = G.pg.cam.global_position; var primo := true; var era_mus: String = G.suono.forzato; if opz.has("musica"): G.suono.forzato = opz.musica
	if not opz.get("nero", false): await G.ui.dissolvi(1.0, 0.35)
	_bande(1.0); cam.current = true; G.ui.togli_titolo()
	for p in piani:
		if _salta: break
		var T: float = p.t; var ev: Array = (p.get("ev", []) as Array).duplicate(); var de: Array = (p.get("detti", []) as Array).duplicate(); T = _tempi(T, ev, de); var cur: Curve3D = null
		if p.has("punti"): cur = Curve3D.new(); var pt: Array = p.punti; for k in pt.size(): var q0 := _v(pt[maxi(k - 1, 0)]); var q1 := _v(pt[mini(k + 1, pt.size() - 1)]); var m := (q1 - q0) / 6.0; cur.add_point(_v(pt[k]), -m, m)
		var o0 := cur.sample_baked(0.0) if cur else _v(p.da)
		if ult.distance_to(o0) > 50.0 and not G.in_scuola() and not p.get("fermo", false): G.mondo.aggiorna(o0, true); G.flora.aggiorna(o0, true); G.mare.segui(o0)
		if (p.get("nero", false) or primo) and not p.get("taglio", false):
			G.ui.velo.color = Color(0, 0, 0, 1)
			if primo:
				# la luce del cielo si aggiorna un pezzo alla volta: si aspetta al buio, cosi' nessuno vede il cambio
				var m0 := _v(p.guarda); if o0.distance_to(m0) > 0.05: cam.look_at_from_position(o0, m0, Vector3.UP if absf((m0 - o0).normalized().y) < 0.99 else Vector3.RIGHT)
				G.vista = o0; G.cielo._agg = 0.0; for z in 14: await get_tree().process_frame
			G.ui.dissolvi(0.0, float(p.get("apre", 0.7)))
		primo = false; _t = 0.0; if not filtro.is_empty(): print("PIANO ", Engine.get_process_frames(), " ", T)
		while _t < T and not _salta:
			var k := clampf(_t / T, 0.0, 1.0); if p.get("dolce", true): k = k * k * (3.0 - 2.0 * k)
			var o := cur.sample_baked(cur.get_baked_length() * k) if cur else (_v(p.da).lerp(_v(p.a), k) if p.has("a") else _v(p.da)); var m := _v(p.guarda); if p.has("guarda_a"): m = m.lerp(_v(p.guarda_a), k)
			var ms := int(Engine.get_process_frames() * 41.6667) * 0.001; var mano: float = p.get("mano", 0.012); o += Vector3(sin(ms * 0.9), sin(ms * 1.3 + 1.0), sin(ms * 0.7 + 2.0)) * mano
			if not G.in_scuola() and p.get("terra", true): o.y = maxf(o.y, maxf(G.alt(o.x, o.z), G.mare.livello(o.x, o.z) if G.alt(o.x, o.z) < 0.0 else -99.0) + 0.35)
			if o.distance_to(m) > 0.05: cam.look_at_from_position(o, m, Vector3.UP if absf((m - o).normalized().y) < 0.99 else Vector3.RIGHT)
			if p.has("rollio"): cam.rotate_object_local(Vector3.BACK, lerpf(p.rollio[0], p.rollio[1], k))
			var sc: float = G.pg.scossa; if sc > 0.0: G.pg.scossa = maxf(sc - get_process_delta_time() * 1.2, 0.0); cam.position += Vector3(sin(ms * 47.0), sin(ms * 53.0), 0) * sc * sc * 0.12
			var f: Array = p.get("fov", [55.0, 55.0]); cam.fov = lerpf(f[0], f[-1], k); G.vista = o; g._segui_cam(o); ult = o; G.ui.hud.visible = false; G.cielo.sotto = not G.in_scuola() and G.alt(o.x, o.z) < 0.5 and o.y < G.mare.livello(o.x, o.z) - 0.05
			while not ev.is_empty() and _t >= float(ev[0][0]): var e: Array = ev.pop_front(); (e[1] as Callable).call()
			while not de.is_empty() and _t >= float(de[0][0]): var d: Array = de.pop_front(); parla(d[1], d[2], d[3] if d.size() > 3 else 0.0)
			if _t > T - 0.45 and p.get("chiude", false) and G.ui.velo.color.a < 0.02: G.ui.dissolvi(1.0, 0.42)
			await get_tree().process_frame; _t += get_process_delta_time()
		p["_ev"] = ev
	# chi salta non perde i fatti: gli eventi segnati come importanti accadono lo stesso
	for p in piani: for e in p.get("_ev", p.get("ev", [])): if e.size() > 2 and e[2]: (e[1] as Callable).call()
	if _salta: G.voci.zitte()
	await G.ui.dissolvi(1.0, 0.3); _attori.clear(); G.cielo.cielo_scena = -1.0; G.pg.cam.current = true; cam.queue_free(); G.vista = Vector3.INF; _ui.queue_free(); if is_instance_valid(scena): scena.queue_free()
	scena = null; G.ui.hud.visible = era_hud; G.pg.set_process(true); G.pg.intoccabile = 0.0; G.pg.scossa = 0.0; if opz.has("musica"): G.suono.forzato = era_mus
	var gp: Vector3 = G.pg.global_position
	if not G.in_scuola(): G.mondo.aggiorna(gp, true); G.flora.aggiorna(gp, true); G.mare.segui(gp); g._segui_cam(G.pg.cam.global_position)
	attiva = false; if not opz.get("resta_nero", false): await G.ui.dissolvi(0.0, 0.6)
	G.pg.fermo = era_fermo

func attore(id: String, p: Vector3, gradi: float, an := "fermo", scala := 1.0) -> Node3D:
	## una persona in scena: cammina, parla, muove il volto
	var Per = load("res://game/persone.gd"); var Pg = load("res://game/pg.gd"); var n := Node3D.new(); palco().add_child(n); n.global_position = p; n.rotation.y = deg_to_rad(gradi); n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var m: Node3D = Per.crea(id); n.add_child(m); m.scale = Vector3.ONE * scala; var a := AnimationPlayer.new(); a.name = "anim"; m.add_child(a); a.add_animation_library("", Pg.libreria()); a.play(an); a.seek(randf()); n.set_meta("anim", a); n.set_meta("mod", m); if m.has_meta("mosse"): var vo = load("res://game/volto.gd").new(m); n.set_meta("volto", vo)
	_attori[NOMI.get(id, id)] = n; return n
func anima(n: Node3D, an: String, v := 1.0, mix := 0.35) -> void: if is_instance_valid(n): (n.get_meta("anim") as AnimationPlayer).play("fermo3" if an == "fermo" else an, mix, v)
func va(n: Node3D, p: Vector3, t: float, an := "cammina") -> void:
	if not is_instance_valid(n): return
	var v := p - n.global_position; n.rotation.y = atan2(v.x, v.z); anima(n, an); var tw := n.create_tween(); tw.tween_property(n, "global_position", p, t); tw.tween_callback(func(): if an != "corri": anima(n, "fermo"))
func _tempi(T: float, ev: Array, de: Array) -> float:
	## una battuta recitata puo' durare piu' del previsto: chi viene dopo aspetta, e l'inquadratura si allunga
	for i in de.size():
		var d: Array = de[i]; var v: float = G.voci.quanto(d[1] if d[1] != "" else "Narratore", d[2]); if v <= 0.0: continue
		var fine: float = float(d[0]) + v + 0.35; var poi: float = float(de[i + 1][0]) if i + 1 < de.size() else T; var x := fine - poi
		if x <= 0.0: continue
		for q in [de, ev]: for k in q.size(): if float(q[k][0]) >= poi - 0.01: q[k] = (q[k] as Array).duplicate(); q[k][0] = float(q[k][0]) + x
		T += x
	return T
func palco() -> Node3D:
	if not is_instance_valid(scena): scena = Node3D.new(); G.gioco.add_child(scena)
	return scena
