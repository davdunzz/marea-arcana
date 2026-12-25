extends Node3D
## Un singolo nemico: cerca, insegue, colpisce, svanisce.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Pg = preload("res://game/pg.gd")
const DATI := {
	"silente": {"vita": 70.0, "vel": 3.6, "danno": 12.0, "vista": 30.0, "tiro": 17.0, "raggio": 0.65, "alto": 1.15, "scala": 1.08},
	"signore": {"vita": 260.0, "vel": 3.2, "danno": 18.0, "vista": 45.0, "tiro": 24.0, "raggio": 1.1, "alto": 2.0, "scala": 1.85},
	"cancellatore": {"vita": 55.0, "vel": 4.5, "danno": 10.0, "vista": 40.0, "tiro": 19.0, "raggio": 0.6, "alto": 1.15, "scala": 1.0},
	"armatura": {"vita": 150.0, "vel": 2.7, "danno": 17.0, "vista": 60.0, "tiro": 0.0, "raggio": 0.75, "alto": 1.15, "scala": 1.12, "persona": "guardia", "anim": ["fermo", "cammina", "corri", "attacca", "muore", "colpito"]},
	"lupo": {"vita": 45.0, "vel": 7.4, "danno": 10.0, "vista": 26.0, "tiro": 0.0, "raggio": 0.6, "alto": 0.6, "scala": 0.30, "file": "lupo", "anim": ["AnimalArmature|Idle", "AnimalArmature|Walk", "AnimalArmature|Gallop", "AnimalArmature|Attack", "AnimalArmature|Death", "AnimalArmature|Idle_HitReact_Left"]},
	"ragno": {"vita": 55.0, "vel": 5.0, "danno": 11.0, "vista": 22.0, "tiro": 0.0, "raggio": 0.8, "alto": 0.5, "scala": 0.34, "file": "ragno", "anim": ["SpiderArmature|Spider_Idle", "SpiderArmature|Spider_Walk", "SpiderArmature|Spider_Walk", "SpiderArmature|Spider_Attack", "SpiderArmature|Spider_Death", "SpiderArmature|Spider_Idle"]},
	"drago": {"vita": 900.0, "vel": 5.0, "danno": 24.0, "vista": 200.0, "tiro": 46.0, "raggio": 3.4, "alto": 2.6, "scala": 3.0, "file": "drago", "anim": ["fermo", "cammina", "cammina", "attacca", "muore", "colpito"]}}
var tipo := "silente"
var scena := ""
var d: Dictionary
var vita := 70.0
var raggio := 0.6
var morto := false
var arrabbiato := false
var stordito := 0.0
var gelato := 0.0
var _v := Vector3.ZERO
var _spinta := Vector3.ZERO
var _att := 0.0
var _casa := Vector3.ZERO
var _meta := Vector3.ZERO
var _tm := 0.0
var mod: Node3D
var anim: AnimationPlayer
var an := ""
var mat_ombra: ShaderMaterial
var _lam := 0.0
var _colp := 0.0
var fase := ""
var _tf := 0.0
var alt_volo := 0.0
var invulnerabile := false
var _blocca := 0.0
var _yaw := 0.0
var quando_muore := Callable()

func _ready() -> void:
	d = DATI[tipo]; vita = d.vita * [0.8, 1.0, 1.3][int(G.opz.get("difficolta", 1))]; raggio = d.raggio; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if d.has("file"):
		mod = Mats.scena("creature/" + d.file); anim = mod.find_children("*", "AnimationPlayer", true, false)[0]
		for a in anim.get_animation_list(): anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in [d.anim[0], d.anim[1], d.anim[2], "vola", "plana"] else Animation.LOOP_NONE
	elif d.has("persona"):
		mod = Mats.scena("personaggi/" + d.persona); var ac := Mats.prendi("acciaio"); for m in mod.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, ac)
		anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria())
	else:
		mod = Mats.scena("personaggi/silente"); mat_ombra = Mats.prendi("ombra").duplicate()
		for m in mod.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count(): if m.get_surface_override_material(i) is ShaderMaterial: m.set_surface_override_material(i, mat_ombra)
		anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria())
		Fx.emetti(self, {"n": 16, "vita": 1.7, "m": Fx.mat_fumo(), "dim": 1.0 * d.scala, "vel": 0.25, "vel2": 0.7, "forma": 0.35, "pos": Vector3(0, 0.45, 0), "col": [Color(0.03, 0.02, 0.06, 0), Color(0.05, 0.03, 0.10, 0.5), Color(0.05, 0.03, 0.10, 0)], "scala": [0.6, 1.0, 1.5], "anim": true, "vis": 70}); Fx.magia_aria(self, Color(0.5, 0.25, 1.0), 0.8, 10)
	mod.scale = Vector3.ONE * d.scala; add_child(mod); _anim(0); _att = randf_range(0.5, 1.5)
	if tipo != "drago" and mat_ombra: mat_ombra.set_shader_parameter("dissolvi", 1.0); create_tween().tween_method(func(v): mat_ombra.set_shader_parameter("dissolvi", v), 1.0, 0.0, 1.1)

func metti(p: Vector3) -> void: global_position = p; _casa = p; _meta = p
func pos_centro() -> Vector3: return global_position + Vector3(0, d.alto, 0)

func _anim(i: int, vel := 1.0, forza := false) -> void:
	var n: String = (d.anim[i] if d.has("anim") else ["fermo", "cammina", "corri", "inc_lancia", "muore", "colpito"][i])
	anima(n, vel, forza)
func anima(n: String, vel := 1.0, forza := false) -> void:
	if (an == n and not forza) or not anim.has_animation(n): return
	an = n; anim.play(n, 0.18, vel); if forza: anim.seek(0.0)

func danno(q: float, magia := "", da := Vector3.ZERO) -> void:
	if morto or invulnerabile: return
	var m := 1.0
	if tipo in ["silente", "signore", "cancellatore"]: m = {"lux": 1.6, "ignis": 1.25, "fulgur": 1.2}.get(magia, 1.0)
	elif tipo == "armatura": m = {"vis": 3.0, "ventus": 3.0, "fulgur": 1.4, "ignis": 0.7, "gelum": 0.8}.get(magia, 1.0)
	elif tipo == "ragno" and magia == "ignis": m = 1.5
	elif tipo == "drago": m = {"ignis": 0.4, "gelum": 1.6, "fulgur": 1.2}.get(magia, 1.0)
	vita -= q * m; arrabbiato = true; _lam = 1.0; G.suono.combatti = 9.0; G.suono.qui("s_colpo", pos_centro(), -3)
	if magia == "gelum": gelato = 3.6 if tipo != "drago" else 1.0
	if tipo != "drago" and _colp <= 0.0 and q > 9: _colp = 0.55; _anim(5, 1.0, true)
	G.ui.segno_colpo(vita <= 0.0)
	if vita <= 0.0: muori()
	elif tipo == "cancellatore" and gelato <= 0.0 and randf() < 0.5: _salta_via()

func _salta_via() -> void:
	## i Cancellatori si cancellano da qui e si riscrivono la'
	var v := (G.pg.global_position - global_position); v.y = 0; var p := global_position + v.normalized().rotated(Vector3.UP, PI / 2 * [1, -1][randi() % 2]) * randf_range(4.0, 6.5); var o := global_position + Vector3.UP; var q := PhysicsRayQueryParameters3D.create(o, Vector3(p.x, o.y, p.z), 1)
	if get_world_3d().direct_space_state.intersect_ray(q): return
	Fx.scoppio(get_parent(), pos_centro(), Color(0.92, 0.92, 1.0), 0.9); p.y = G.alt(p.x, p.z) if not G.in_scuola() else global_position.y; global_position = p; Fx.scoppio(get_parent(), pos_centro(), Color(0.92, 0.92, 1.0), 0.9); G.suono.qui("s_dissolvi", p, -4, 1.7)

func spingi(f: Vector3) -> void: if tipo != "drago": _spinta += f + Vector3(0, 0, 0); arrabbiato = true

func svanisci() -> void:
	if morto: return
	morto = true
	if mat_ombra: var t := create_tween(); t.tween_method(func(v): mat_ombra.set_shader_parameter("dissolvi", v), 0.0, 1.0, 1.0); t.tween_callback(queue_free)
	else: queue_free()

func muori() -> void:
	if morto: return
	morto = true; vita = 0.0; G.dati["sconfitti"] = int(G.dati.get("sconfitti", 0)) + 1
	if quando_muore.is_valid(): quando_muore.call()
	if tipo == "drago": return
	if mat_ombra:
		G.suono.qui("s_dissolvi", pos_centro(), 1); G.suono.qui("s_lamento", pos_centro(), -4, randf_range(0.8, 1.2)); Fx.emetti(get_parent(), {"pos": pos_centro(), "una": true, "espl": 0.5, "n": 60, "vita": 1.7, "m": Fx.mat(3, 3.0), "dim": 0.10, "vel": 0.6, "vel2": 2.2, "forma": 0.6 * d.scala, "grav": Vector3(0, 1.4, 0), "turb": 1.6, "col": [Color(0.8, 0.6, 1, 1), Color(0.5, 0.25, 1, 1), Color(0.3, 0.1, 0.8, 0)]})
		var t := create_tween(); t.tween_method(func(v): mat_ombra.set_shader_parameter("dissolvi", v), 0.0, 1.0, 0.9); t.tween_callback(queue_free)
	else: _anim(4, 1.0, true); var t := create_tween(); t.tween_interval(3.0); t.tween_property(mod, "position:y", -1.2, 1.5); t.tween_callback(queue_free)
	G.pg.mana = minf(G.pg.mana + 18.0, G.pg.mana_max); G.pg.vita = minf(G.pg.vita + 6.0, G.pg.vita_max); G.storia.sconfitto(tipo, scena)
	if randf() < 0.45 and scena == "": G.gioco.monete(randi_range(1, 4))

func _process(dt: float) -> void:
	if _lam > 0.0: _lam = maxf(_lam - dt * 5.0, 0.0); if mat_ombra: mat_ombra.set_shader_parameter("colpo", _lam * 0.6)
	if morto or not G.gioco.in_gioco: return
	stordito = maxf(stordito - dt, 0.0); gelato = maxf(gelato - dt, 0.0); _colp = maxf(_colp - dt, 0.0); _att -= dt; anim.speed_scale = 0.12 if gelato > 0.0 else 1.0
	if tipo == "drago": _drago(dt); return
	var g: Vector3 = G.pg.global_position; var v := g - global_position; var dist := v.length(); var pf: bool = G.pg.fermo or G.pg.vita <= 0.0; var vede: bool = dist < d.vista * (1.6 if arrabbiato else 1.0) and not pf and G.pg.modo != "barca"
	if vede and scena == "" and G.nemici.sicuro(g) and not arrabbiato: vede = false
	var vel := 0.0; var dir := Vector3.ZERO; var frena := 0.22 if gelato > 0.0 else (0.0 if stordito > 0.0 or _colp > 0.2 else 1.0)
	if vede:
		G.suono.combatti = maxf(G.suono.combatti, 5.0); dir = Vector3(v.x, 0, v.z).normalized(); var att := 2.1 * maxf(d.scala, 1.0) if d.tiro > 0.0 else 1.7
		if _blocca > 0.0: _blocca -= dt
		elif dist < att:
			if _att <= 0.0 and frena > 0.0: _att = 1.5; _blocca = 0.7; _anim(3, 1.4, true); get_tree().create_timer(0.34).timeout.connect(_morsi)
		elif d.tiro > 0.0 and dist < d.tiro and dist > att * 1.6 and _att <= 0.0 and frena > 0.5:
			_att = randf_range(2.0, 3.4); _blocca = 0.9; _anim(3, 1.2, true); get_tree().create_timer(0.45).timeout.connect(_tira)
		else: vel = d.vel if dist > att * 0.85 else 0.0
		if d.tiro > 0.0 and dist < d.tiro * 0.55 and dist > att * 1.3: dir = (dir + dir.cross(Vector3.UP) * sin(_casa.x + Time.get_ticks_msec() * 0.0006) * 0.9).normalized(); vel *= 0.75
	else:
		_tm -= dt
		if _tm <= 0.0: _tm = randf_range(3, 8); var a := randf() * TAU; _meta = _casa + Vector3(cos(a), 0, sin(a)) * randf_range(2, 9)
		var w := _meta - global_position; w.y = 0; if w.length() > 1.0: dir = w.normalized(); vel = d.vel * 0.35
	# evita di ammucchiarsi
	for e in G.nemici.vivi: if is_instance_valid(e) and e != self and not e.morto: var s: Vector3 = global_position - e.global_position; s.y = 0; if s.length() < 1.6 and s.length() > 0.01: dir += s.normalized() * 0.6
	_v = _v.lerp(dir * vel * frena, 1.0 - exp(-dt * 5.0)); _spinta = _spinta.lerp(Vector3.ZERO, 1.0 - exp(-dt * 4.0)); var np := global_position + (_v + _spinta) * dt; var y: float = G.alt(np.x, np.z)
	if y < 0.05 and G.mondo.bioma(np.x, np.z).g < 0.3: np = global_position; y = G.alt(np.x, np.z)
	if G.in_scuola(): np = _muri(np); y = np.y
	np.y = G.segui(global_position.y, maxf(y, -0.1) + (0.12 + sin(Time.get_ticks_msec() * 0.002 + _casa.x) * 0.10 if mat_ombra else 0.0), 12, dt); global_position = np
	var gira := Vector3(v.x, 0, v.z) if vede else _v
	if gira.length() > 0.3: _yaw = lerp_angle(_yaw, atan2(gira.x, gira.z), 1.0 - exp(-dt * 7.0)); mod.rotation.y = _yaw
	if _blocca <= 0.0 and _colp <= 0.0: var s := _v.length(); _anim(0 if s < 0.4 else (1 if s < 3.4 or mat_ombra else 2), 1.0 if s < 3.4 else 1.3)

func _muri(np: Vector3) -> Vector3:
	## dentro la scuola: non si attraversano pareti e colonne, e si segue il pavimento vero
	var sp := get_world_3d().direct_space_state; var o := global_position + Vector3.UP * 0.9; var m := Vector3(np.x - global_position.x, 0, np.z - global_position.z); var l := m.length()
	if l > 0.0001:
		var q := PhysicsRayQueryParameters3D.create(o, o + m / l * (l + 0.55), 1); var r := sp.intersect_ray(q)
		if r: var n := Vector3(r.normal.x, 0, r.normal.z).normalized(); m = m.slide(n) + n * 0.02; q = PhysicsRayQueryParameters3D.create(o, o + m.normalized() * (m.length() + 0.5), 1); if sp.intersect_ray(q): m = Vector3.ZERO
	var p := global_position + m; var g := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 4.0, 1); var s := sp.intersect_ray(g)
	return Vector3(p.x, s.position.y if s else global_position.y, p.z) if s else global_position

func _morsi() -> void:
	if morto or not is_inside_tree(): return
	if G.pg.global_position.distance_to(global_position) < 2.7 * maxf(d.scala, 1.0) if d.tiro > 0 else G.pg.global_position.distance_to(global_position) < 2.4: G.pg.colpisci(d.danno, global_position)

func _tira() -> void:
	if morto or not is_inside_tree() or gelato > 0.0 or stordito > 0.0: return
	var o := pos_centro() + Vector3(0, 0.3, 0); var g: Vector3 = G.pg.global_position + Vector3(0, 1.0, 0) + G.pg.velocity * 0.25; G.suono.qui("s_vis_lancio", o, -3, 0.7); G.magia.dardo_nemico(o, (g - o).normalized(), d.danno * 0.8); if tipo == "signore": for a in [-0.2, 0.2]: G.magia.dardo_nemico(o, (g - o).normalized().rotated(Vector3.UP, a), d.danno * 0.6)

# ---------- la dragonessa: vola in cerchio, atterra, soffia fuoco, carica
func _drago(dt: float) -> void:
	_tf -= dt; var g: Vector3 = G.pg.global_position; var v := g - global_position; v.y = 0; var dist := v.length(); var y: float = G.alt(global_position.x, global_position.z)
	if fase == "": fase = "attesa"; _tf = 1.0
	G.suono.combatti = 6.0
	match fase:
		"attesa":
			anima("fermo"); _verso(v, dt, 2.5)
			if _tf <= 0.0:
				var r := randf()
				if dist < 11.0 and r < 0.6: _fase("morso", 1.3)
				elif r < 0.72: _fase("soffio", 3.4)
				elif r < 0.86: _fase("carica", 2.2)
				else: _fase("decolla", 1.4)
		"resa":
			alt_volo = G.segui(alt_volo, 0.0, 1.8, dt); anima("atterra" if alt_volo > 0.9 else "fermo", 0.6); _verso(v, dt, 1.4); G.suono.combatti = 0.0
		"morso":
			if _att <= 0.0: _att = 2.0; anima("attacca", 1.2, true); get_tree().create_timer(0.5).timeout.connect(func(): if not morto and G.pg.global_position.distance_to(bocca()) < 5.2: G.pg.colpisci(d.danno, global_position))
			if _tf <= 0.0: _fase("attesa", randf_range(0.7, 1.5))
		"soffio":
			_verso(v, dt, 1.3)
			if an != "fuoco": anima("fuoco", 0.9, true); G.suono.qui("s_ruggito", bocca(), 4, 1.15, 25); get_tree().create_timer(0.7).timeout.connect(_fiato)
			if _tf < 2.6 and _tf > 0.6 and _att <= 0.0: _att = 0.28; var fd := Vector3(sin(_yaw), 0, cos(_yaw)); var w: Vector3 = G.pg.global_position - bocca(); w.y = 0; if w.length() < 21.0 and w.normalized().dot(fd) > 0.88: G.pg.colpisci(6.5, bocca())
			if _tf <= 0.0: _fase("attesa", randf_range(1.2, 2.2))
		"carica":
			anima("cammina", 2.4); _verso(v, dt, 1.6); global_position += Vector3(sin(_yaw), 0, cos(_yaw)) * 11.0 * dt * (0.3 if gelato > 0 else 1.0)
			if dist < 5.0 and _att <= 0.0: _att = 1.5; G.pg.colpisci(d.danno * 0.9, global_position)
			if _tf <= 0.0 or global_position.distance_to(_casa) > 34.0: _fase("attesa", 1.4)
		"decolla":
			anima("vola", 1.2); alt_volo = G.segui(alt_volo, 13.0, 1.3, dt); if _tf <= 0.0: _fase("giro", randf_range(6.0, 9.0)); _meta = global_position
		"giro":
			anima("vola"); alt_volo = G.segui(alt_volo, 13.0, 1.3, dt); var a := atan2(global_position.x - _casa.x, global_position.z - _casa.z) + dt * 0.55; var p := _casa + Vector3(sin(a), 0, cos(a)) * 27.0; var w := p - global_position; w.y = 0; global_position += w.limit_length(13.0 * dt) ; _verso(Vector3(cos(a), 0, -sin(a)), dt, 3.0)
			if _att <= 0.0: _att = 1.5; var o := bocca(); G.suono.qui("s_ignis", o, 2, 0.7, 20); G.magia.dardo_nemico(o, (g + Vector3(0, 0.6, 0) + G.pg.velocity * 0.5 - o).normalized(), 15.0, 20.0); G.suono.qui("s_ali", global_position, 0, 0.8, 25)
			if _tf <= 0.0: _fase("scende", 2.0)
		"scende":
			anima("atterra", 0.8); alt_volo = G.segui(alt_volo, 0.0, 2.4, dt); var w := _casa + (g - _casa).limit_length(12.0) - global_position; w.y = 0; if dist > 8.0: global_position += w.limit_length(6.0 * dt)
			if _tf <= 0.0: alt_volo = 0.0; G.pg.scossa = 0.6; G.suono.qui("s_scoppio", global_position, 3, 0.6, 25); Fx.emetti(get_parent(), {"pos": global_position, "una": true, "n": 26, "vita": 1.6, "m": Fx.mat_fumo(), "dim": 3.2, "vel": 5.0, "vel2": 9.0, "anello": 2.0, "damp": 6.0, "spread": 90, "col": [Color(0.7, 0.72, 0.76, 0), Color(0.7, 0.72, 0.76, 0.5), Color(0.7, 0.72, 0.76, 0)], "anim": true}); _fase("attesa", 2.6)
	global_position.y = G.segui(global_position.y, y + alt_volo, 8, dt); var fd := Vector3(sin(_yaw), 0, cos(_yaw)); mod.rotation.y = _yaw
	var co := global_position - _casa; co.y = 0; if co.length() > 40.0: var k := _casa + co.normalized() * 40.0; global_position.x = k.x; global_position.z = k.z

func _fase(f: String, t: float) -> void: fase = f; _tf = t; _att = 0.0
func _verso(v: Vector3, dt: float, k: float) -> void: if v.length() > 0.1: _yaw = lerp_angle(_yaw, atan2(v.x, v.z), 1.0 - exp(-dt * k * (0.3 if gelato > 0 else 1.0)))
func bocca() -> Vector3: return global_position + Vector3(sin(_yaw), 0, cos(_yaw)) * 6.4 + Vector3(0, 2.6, 0)
func _fiato() -> void:
	if morto or fase != "soffio": return
	G.suono.qui("s_soffio", bocca(), 5, 1.0, 25); var dd := Vector3(sin(_yaw), -0.14, cos(_yaw)); var n := Node3D.new(); add_child(n); n.global_position = bocca()
	var p := Fx.emetti(n, {"n": 90, "vita": 0.95, "m": Fx.mat(4, 3.6, "fire.webp"), "dim": 2.4, "vel": 16.0, "vel2": 22.0, "dir": dd, "spread": 9, "col": [Color(1, 0.9, 0.6, 0.9), Color(1, 0.45, 0.12, 0.9), Color(0.6, 0.1, 0.05, 0)], "scala": [0.3, 1.0, 1.7], "anim": true, "aabb": 30.0}); G.luoghi.luce(n, dd * 6, Color(1, 0.5, 0.2), 5.0, 22.0, true, true)
	n.create_tween().tween_callback(n.queue_free).set_delay(3.2); p.create_tween().tween_property(p, "emitting", false, 0.0).set_delay(1.9)
