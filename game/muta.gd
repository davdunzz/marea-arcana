extends "res://game/avversario.gd"
## La Muta: il mare rimasto senza nome. Prima i tentacoli, poi l'occhio, poi si rituffa. Tre volte. E ogni volta arriva qualcuno.
const Tentacolo = preload("res://game/tentacolo.gd")
const Testi3 = preload("res://game/testi3.gd")
const SC := 2.1
var centro := Vector3.ZERO
var giro := 0                     # quante volte si e' rituffata
var stato := "sotto"
var testa: Node3D
var mi: MeshInstance3D
var occhi: Array = []
var tent: Array = []
var y := -46.0
var apre := 0.0                   # l'occhio: 0 chiuso, 1 aperto
var calma := 0.0
var fuori := false                # la testa e' visibile
var finito := Callable()
var onde: Array = []              # onde d'urto: [onda nel mare, colpito]
var tira := 0.0
var _t := 0.0
var _att := 0.0
var _lam := 0.0
var _yaw := 0.0
var _sg := Vector2.ZERO
var _veliero: Node3D
var _drago: Node3D

func _ready() -> void:
	tipo = "muta"; nome = "La Muta"; raggio = 6.0; invulnerabile = true; vita_max = 1500.0 * [0.7, 1.0, 1.25][int(G.opz.get("difficolta", 1))] * lerpf(1.0, G.rinforzo().x, 0.7); vita = vita_max; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	testa = Node3D.new(); add_child(testa); testa.scale = Vector3.ONE * SC; mi = MeshInstance3D.new(); mi.mesh = Mats.maglia("arcipelago/muta", "testa"); testa.add_child(mi); mi.extra_cull_margin = 20.0
	for s in [-1, 1]: var o := MeshInstance3D.new(); o.mesh = Mats.maglia("arcipelago/muta", "occhio_r" if s < 0 else "occhio_l"); testa.add_child(o); o.position = Vector3(4.35 * s, -3.6, 6.55); o.rotation.y = deg_to_rad(18.0 * s); occhi.append(o)

func pos_centro() -> Vector3: return testa.to_global(Vector3(0, -3.0, 7.5)) if fuori else global_position - Vector3(0, 60, 0)
func parte() -> float: return vita_max / 3.0
func ferito(_tot: float, _m: String, _da: Vector3) -> void: _lam = 1.0
func gela(t: float) -> void: gelato = maxf(gelato, minf(t, 0.8))
func muori() -> void: vita = 1.0; if stato == "occhio": _tuffo()

func inizia(c: Vector3) -> void: centro = Vector3(c.x, 0, c.z); global_position = centro; _cambia("tentacoli"); _nascono(4)
func _cambia(s: String) -> void: stato = s; _t = 0.0; _att = 2.5
func _posto() -> Vector3:
	## un tentacolo riemerge di lato alla barca, un po' avanti
	var b: Vector3 = G.barca.global_position; var f: Vector3 = G.barca.avanti(); var p := b
	for k in 12:
		var a := randf_range(0.5, 1.5) * (1.0 if randf() < 0.5 else -1.0); p = b + f.rotated(Vector3.UP, a) * randf_range(17.0, 24.0) + f * G.barca.vel * 1.6
		if G.alt(p.x, p.z) < -3.0: break
	return p
func _nascono(n: int, f := 20.0) -> void:
	for i in n: var t := Tentacolo.new(); t.scena = scena; G.nemici.add_child(t); t.vita = 95.0 * vita_max / 1500.0; t.vita_max = t.vita; t.dove = _posto; t.forza = f; t.riposo = 0.8 + i * 1.5; t.quando_muore = _tent_giu; G.nemici.vivi.append(t); t.tree_exiting.connect(func(): G.nemici.vivi.erase(t)); tent.append(t)
func vivi() -> int: tent = tent.filter(func(t): return is_instance_valid(t)); return tent.filter(func(t): return not t.morto).size()
func _tent_giu() -> void: if stato == "tentacoli" and vivi() == 0: _cambia("emerge"); G.ui.diario(Testi3.MUTA_FASI[1])
func via_tentacoli() -> void: for t in tent: if is_instance_valid(t): t.queue_free()

func ricomincia() -> void:
	## la barca si e' spezzata: si riparte da questo giro
	via_tentacoli(); tent.clear(); _via_onde(); tira = 0.0; G.mare.gorgo_mira = 0.0
	vita = vita_max - parte() * giro; invulnerabile = true; _cambia("tentacoli"); _nascono(4 if giro < 2 else 5)
func _via_onde() -> void: onde.clear(); G.mare.urti.clear()
func _exit_tree() -> void: if G.mare and is_instance_valid(G.mare): G.mare.gorgo_mira = 0.0; G.mare.urti.clear()

func _tuffo() -> void:
	if stato == "tuffo" or stato == "fine": return
	giro += 1; vita = maxf(vita_max - parte() * giro, 1.0); invulnerabile = true; G.suono.qui("s_ruggito", pos_centro(), 8, 0.5, 60); G.pg.scossa = 0.8; Fx.scoppio(G.magia, pos_centro(), Color(0.3, 0.9, 1.0), 6.0)
	if giro < 3: _cambia("tuffo"); G.ui.diario(Testi3.MUTA_FASI[2]); return
	_cambia("fine"); via_tentacoli(); if finito.is_valid(): finito.call()

func _process(dt: float) -> void:
	if G.gioco == null or not G.gioco.in_gioco: return
	tempi(dt); _t += dt; _lam = maxf(_lam - dt * 3.0, 0.0); var b: Vector3 = G.barca.global_position; var ba := Vector2(b.x - centro.x, b.z - centro.z)
	match stato:
		"tentacoli":
			y = G.segui(y, -30.0, 0.8, dt); apre = 0.0; invulnerabile = true
			if _t > 6.0 and vivi() == 0: _tent_giu()
		"emerge":
			y = G.segui(y, 12.5, 1.5, dt); if _t > 0.2 and _t - dt <= 0.2: G.suono.qui("s_tuffo", centro, 10, 0.4, 60); G.pg.scossa = 0.6; _spruzzo()
			if _t > 2.2: _cambia("occhio"); invulnerabile = false
		"occhio":
			y = G.segui(y, 12.5 + sin(_t * 1.1) * 1.2, 2.0, dt); apre = G.segui(apre, 1.0, 4.0, dt); invulnerabile = apre < 0.5; _attacca(dt, b)
			if vita <= vita_max - parte() * (giro + 1): _tuffo()
			elif _t > 24.0: _cambia("tentacoli"); _nascono(2)
		"tuffo":
			y = G.segui(y, -40.0, 1.2, dt); apre = 0.0
			if _t > 2.5 and _t - dt <= 2.5: _intermezzo()
		"fine":
			y = G.segui(y, 12.0, 0.7, dt); apre = G.segui(apre, 0.55, 1.0, dt); calma = G.segui(calma, 1.0, 0.5, dt)
	fuori = y > -14.0; testa.visible = y > -34.0; testa.position.y = y; _yaw = lerp_angle(_yaw, atan2(ba.x, ba.y), 1.0 - exp(-dt * 0.8)); testa.rotation = Vector3(sin(G.mare.tempo * 0.7) * 0.03 + 0.10, _yaw, sin(G.mare.tempo * 0.53) * 0.05)
	mi.set_instance_shader_parameter("colpo", _lam); mi.set_instance_shader_parameter("calma", calma); _sg = _sg.lerp(Vector2(sin(_t * 0.6) * 0.10, sin(_t * 0.43) * 0.08), 1.0 - exp(-dt * 2.0))
	for o in occhi: o.set_instance_shader_parameter("dilata", 0.5 + sin(_t * 1.7) * 0.3 + _lam); o.set_instance_shader_parameter("sguardo", _sg); o.set_instance_shader_parameter("palpebra", clampf(apre, 0.0, 1.0)); o.scale = Vector3(1.0, 0.86 + 0.14 * apre, 1.0)
	_muovi_onde(); _succhia(dt, ba); _amici(dt)

func _spruzzo() -> void:
	for i in 12: var a := i * TAU / 12; Fx.emetti(G.magia, {"pos": centro + Vector3(cos(a), 0, sin(a)) * 15.0, "una": true, "n": 30, "vita": 2.4, "m": Fx.mat(0, 0.9), "dim": 3.0, "vel": 9.0, "vel2": 22.0, "dir": Vector3(cos(a) * 0.3, 1, sin(a) * 0.3), "spread": 22, "grav": Vector3(0, -13, 0), "forma": 3.0, "aabb": 60.0, "col": [Color(0.85, 0.96, 1, 0.7), Color(0.85, 0.96, 1, 0)], "scala": [0.5, 1.0, 1.8]})

func _attacca(dt: float, b: Vector3) -> void:
	_att -= dt
	if _att > 0.0: return
	_att = randf_range(3.4, 4.6) - giro * 0.4
	if randf() < 0.55: _onda(); return
	G.suono.qui("s_vuoto", pos_centro(), 4, 0.6, 40)
	for i in 3 + giro: get_tree().create_timer(i * 0.22).timeout.connect(func(): if stato == "occhio": var o := pos_centro(); var m: Vector3 = G.pg.global_position + Vector3(0, 0.9, 0) + G.barca.avanti() * G.barca.vel * (o.distance_to(b) / 34.0) * randf_range(0.5, 1.1) + Vector3(randf_range(-2, 2), randf_range(-0.5, 0.8), randf_range(-2, 2)); G.magia.dardo_nemico(o, (m - o).normalized(), 11.0, 34.0, Color(0.2, 0.75, 1.0)))

func _onda() -> void:
	## un anello che si allarga sull'acqua: lo scudo lo ferma
	onde.append([G.mare.urto(centro, 27.0, 165.0, 1.3, Color(0.24, 0.80, 1.0), 14.0), false]); G.suono.qui("s_ruggito", pos_centro(), 6, 0.8, 60); G.pg.scossa = maxf(G.pg.scossa, 0.3); if giro == 0 and not G.dati.has("onda3"): G.dati.onda3 = 1; G.ui.diario("Quando arriva l'onda, alza Scutum!")
func _muovi_onde() -> void:
	for q in onde.duplicate():
		var d := Vector2(G.barca.global_position.x - centro.x, G.barca.global_position.z - centro.z).length()
		if not q[1] and q[0].r > d: q[1] = true; if G.pg.modo == "barca" and d < 150.0: G.barca.colpisci(17.0, centro)
		if q[0].r >= q[0].fino: onde.erase(q)

func _succhia(dt: float, ba: Vector2) -> void:
	## il vortice: tira la barca verso il centro
	if tira <= 0.0: return
	var d := ba.length(); if d > 4.0 and d < 170.0 and G.pg.modo == "barca":
		var v := -Vector3(ba.x, 0, ba.y) / d; var g := v.cross(Vector3.UP); var p: Vector3 = G.barca.global_position + (v * tira * clampf(70.0 / d, 0.5, 1.5) + g * tira * 0.6) * dt; if G.alt(p.x, p.z) < -1.0: G.barca.global_position = p
		if d < 17.0: G.barca.colpisci(dt * 30.0)

# ---------- chi arriva ad aiutare
func _intermezzo() -> void:
	var R: float = 0.05 if G.prova else 1.0
	if giro == 1:
		G.mare.gorgo = Vector4(centro.x, centro.z, 62.0, G.mare.gorgo.w); G.mare.gorgo_mira = 1.0; G.suono.fai("s_gorgo", 0, 0.9); tira = 7.5; G.suono.qui("s_tuffo", centro, 10, 0.3, 80); G.ui.segnala("Il vortice!", Color(0.5, 0.9, 1.0)); G.ui.diario("Un vortice! Via da lì! Ventus in poppa, e non voltarti!")
		await get_tree().create_timer(9.0 * R).timeout
		if stato != "tuffo": return
		await _dici(Testi3.AIUTI.dondola); G.pg.scossa = 0.9; G.suono.fai("s_golem", 2, 0.5); _onda_lunga(); await get_tree().create_timer(2.2 * R).timeout
		tira = 0.0; G.mare.gorgo_mira = 0.0
		if stato == "tuffo": _cambia("tentacoli"); _nascono(4, 22.0); G.ui.diario(Testi3.MUTA_FASI[0])
	else:
		_cambia("tentacoli"); _nascono(6, 22.0); await get_tree().create_timer(5.0 * R).timeout
		if stato != "tentacoli" or giro != 2: return
		await _dici(Testi3.AIUTI.promessa); _nave()

func _dici(r: Array) -> void: for q in r: G.ui.suggerisci("%s: «%s»" % [q[0], q[1]], 3.4); G.suono.fai("s_vis", -10, 1.4); await get_tree().create_timer(2.6 if not G.prova else 0.05).timeout

func _onda_lunga() -> void:
	## Dondola, lontana, ha mosso una pinna
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 2.2; c.bottom_radius = 6.0; c.height = 420.0; c.radial_segments = 10; var s := StandardMaterial3D.new(); s.albedo_color = Color(0.55, 0.85, 0.88, 0.75); s.roughness = 0.15; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.emission_enabled = true; s.emission = Color(0.05, 0.18, 0.2); c.material = s; m.mesh = c; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.magia.add_child(m); m.rotation = Vector3(0, 0, PI / 2); m.global_position = centro + Vector3(0, -1.0, -260)
	var tw := m.create_tween(); tw.tween_property(m, "global_position", centro + Vector3(0, -0.4, 200), 5.0); tw.parallel().tween_property(s, "albedo_color:a", 0.0, 5.0).set_ease(Tween.EASE_IN); tw.tween_callback(m.queue_free); if G.pg.modo == "barca": get_tree().create_timer(2.6).timeout.connect(func(): G.pg.scossa = 0.7; G.suono.fai("s_tuffo", 2, 0.5))

func _nave() -> void:
	## la Promessa: intera, per una sera, e piena di lanterne
	_veliero = Mats.scena("oggetti/veliero"); G.magia.add_child(_veliero); var ma := ShaderMaterial.new(); ma.shader = Mats.sh("spirito"); for m in _veliero.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, ma)
	for i in 5: Fx.fuoco(_veliero, Vector3(0, 5.6, -13 + i * 6.0), 0.5, i % 2 == 0, Color(1.0, 0.75, 0.42))
	_veliero.set_meta("t", 0.0); _veliero.set_meta("sparo", 1.5)

func _amici(dt: float) -> void:
	if is_instance_valid(_veliero):
		var t: float = _veliero.get_meta("t") + dt; _veliero.set_meta("t", t); var a := -2.2 + t * 0.085; var r := 105.0; var p := centro + Vector3(cos(a) * r, -2.2 + sin(t * 0.8) * 0.3, sin(a) * r); _veliero.global_position = p; _veliero.rotation = Vector3(sin(t * 0.7) * 0.03, -a, sin(t * 0.9) * 0.04)
		var sp: float = _veliero.get_meta("sparo") - dt
		if sp <= 0.0:
			sp = 2.6; var l := tent.filter(func(x): return is_instance_valid(x) and not x.morto and x.su > 0.5)
			if not l.is_empty(): var x = l[randi() % l.size()]; var o := p + Vector3(0, 4, 0); G.suono.qui("s_scoppio", o, 8, 0.6, 60); Fx.scoppio(G.magia, o, Color(1.0, 0.8, 0.45), 2.4); _palla(o, x)
		_veliero.set_meta("sparo", sp); if t > 46.0 or stato == "fine": var v := _veliero; _veliero = null; var tw := v.create_tween(); tw.tween_property(v, "global_position:y", -26.0, 6.0); tw.tween_callback(v.queue_free)

func _palla(o: Vector3, x: Node3D) -> void:
	var n := Node3D.new(); G.magia.add_child(n); n.global_position = o; var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(0, 3.0, "", Color(1.0, 0.75, 0.4)), 2.2); n.add_child(q); var tw := n.create_tween(); var f: Vector3 = x.pos_centro(); tw.tween_method(func(v: float): n.global_position = o.lerp(f, v) + Vector3(0, sin(v * PI) * 9.0, 0), 0.0, 1.0, 0.8); tw.tween_callback(_arrivata.bind(n, x, f, o))
func _arrivata(n: Node3D, x: Variant, f: Vector3, o: Vector3) -> void:
	Fx.scoppio(G.magia, f, Color(1.0, 0.7, 0.35), 3.0); G.suono.qui("s_scoppio", f, 6, 0.8, 50); n.queue_free()
	if is_instance_valid(x) and not x.morto: x.danno(48.0, "eco", o)
