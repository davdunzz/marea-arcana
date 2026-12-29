extends Node3D
## La volpe-lanterna: prima timida, poi compagna di viaggio.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
var amica := false
var stato := "schiena"             # schiena, avviso, guarda, scappa, seduta
var errori := 0
var presa := Callable()
var meta := Vector3.ZERO
var tane: Array = []
var mod: Node3D
var anim: AnimationPlayer
var an := ""
var luce: OmniLight3D
var _t := 3.0
var _yaw := 0.0
var _segno: Label3D
var _v := 0.0
var _y := 0.0
var _saluto := 0.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mod = Mats.scena("creature/volpe"); add_child(mod); mod.scale = Vector3.ONE * 0.26
	for m in mod.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 140
	anim = mod.find_children("*", "AnimationPlayer", true, false)[0]
	for a in anim.get_animation_list(): if a.contains("Idle") or a.contains("Walk") or a.contains("Gallop") or a.contains("Eating"): anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	luce = OmniLight3D.new(); luce.light_color = Color(1.0, 0.72, 0.35); luce.light_energy = 0.0; luce.omni_range = 7.0; luce.position = Vector3(0, 0.6, -0.5); add_child(luce); Fx.magia_aria(self, Color(1.0, 0.75, 0.4), 0.35, 8)
	_segno = Label3D.new(); _segno.text = "!"; _segno.font = load("res://assets/fonts/IMFell.ttf"); _segno.font_size = 90; _segno.pixel_size = 0.005; _segno.modulate = Color(1, 0.8, 0.4); _segno.outline_size = 14; _segno.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _segno.position.y = 1.5; _segno.visible = false; _segno.no_depth_test = true; add_child(_segno); _a("Idle")

func _a(n: String, v := 1.0) -> void:
	if an == n: return
	an = n; for a in anim.get_animation_list(): if a.ends_with("|" + n) or a == n: anim.play(a, 0.25, v); return

func _suolo(p: Vector3) -> float:
	if not G.in_scuola(): return G.alt(p.x, p.z) if not _castello(p) else _raggio(p)
	return _raggio(p)
func _castello(p: Vector3) -> bool: var c: Node3D = G.luoghi.nodi.get("castello"); return c != null and Vector2(p.x - c.global_position.x, p.z - c.global_position.z).length() < 95.0
func _raggio(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.3, p + Vector3.DOWN * 5.0, 1); q.exclude = [G.pg.get_rid()]; var r := get_world_3d().direct_space_state.intersect_ray(q); return r.position.y if r else _y

func _process(dt: float) -> void:
	if G.pg == null or G.mondo == null or not G.gioco.in_gioco: return
	if amica: _segui(dt); return
	_timida(dt)

func _timida(dt: float) -> void:
	var o: Vector3 = G.pg.global_position; var v := o - global_position; v.y = 0; var d := v.length(); var vel := Vector2(G.pg.velocity.x, G.pg.velocity.z).length(); _t -= dt; luce.light_energy = G.segui(luce.light_energy, clampf((14.0 - d) / 12.0, 0.0, 1.0) * 1.6 if stato != "scappa" else 0.0, 3, dt); var mira := _yaw
	match stato:
		"schiena":
			_a("Eating" if _ha("Eating") else "Idle"); mira = atan2(-v.x, -v.z)
			if _t <= 0.0: stato = "avviso"; _t = 0.75; _segno.visible = true; G.suono.qui("s_passa", global_position, 6, 0.7, 12)
		"avviso": _a("Idle"); if _t <= 0.0: stato = "guarda"; _t = randf_range(1.5, 2.6)
		"guarda":
			_a("Idle"); mira = atan2(v.x, v.z)
			if d < 26.0 and vel > 0.7 and _t < 2.2: _scappa()
			elif _t <= 0.0: stato = "schiena"; _t = randf_range(2.6, 4.6); _segno.visible = false
		"scappa":
			_a("Gallop", 1.2); var w := meta - global_position; w.y = 0; mira = atan2(w.x, w.z); global_position += w.limit_length(11.0 * dt)
			if w.length() < 0.6: stato = "schiena"; _t = 3.0
		"seduta": _a("Idle"); mira = atan2(v.x, v.z)
	_yaw = lerp_angle(_yaw, mira, 1.0 - exp(-dt * (9.0 if stato in ["guarda", "scappa"] else 5.0))); mod.rotation.y = _yaw; _y = _suolo(global_position); global_position.y = G.segui(global_position.y, _y, 12, dt)
	if stato in ["schiena", "avviso", "guarda"]:
		if d < 13.0 and vel > 5.6: _scappa()
		elif d < 2.6 and stato != "guarda": stato = "seduta"; _segno.visible = false; if presa.is_valid(): presa.call()
func _ha(n: String) -> bool: return Array(anim.get_animation_list()).any(func(a): return String(a).ends_with(n))
func _scappa() -> void:
	errori += 1; stato = "scappa"; _segno.visible = false; G.suono.qui("s_salto", global_position, 4, 1.5, 12); G.ui.segnala("Troppo in fretta!", Color(1, 0.8, 0.5)); var b := tane[0] as Vector3; var bd := -1.0
	for t in tane: var d: float = t.distance_to(G.pg.global_position); if d > bd and t.distance_to(global_position) > 5.0: bd = d; b = t
	meta = b

func _segui(dt: float) -> void:
	var v_: bool = not G.pg.modo in ["barca", "bordo", "scopa", "acqua"] and not (G.in_scuola() and G.scuola.dentro in ["cripta", "muto"]) and G.lezioni.corso in ["", "libri", "pozioni"]; visible = v_
	if not v_: global_position = G.pg.global_position; return
	var b := Basis(Vector3.UP, G.pg.yaw); var t: Vector3 = G.pg.global_position + b * Vector3(1.5, 0, 1.4); var w := t - global_position; var dy := absf(w.y); w.y = 0; var d := w.length()
	if d > 24.0 or dy > 6.0: _y = G.pg.global_position.y; global_position = G.pg.global_position + b * Vector3(0.8, 0, 1.8); return
	var mv := 0.0
	if d > 2.4 or (_v > 0.5 and d > 0.9): mv = clampf(d * 2.0, 2.0, 11.0 if not G.pg.sella else 20.0)
	_v = G.segui(_v, mv, 6, dt)
	if _v > 0.3: global_position += w.normalized() * minf(_v * dt, d); _yaw = lerp_angle(_yaw, atan2(w.x, w.z), 1.0 - exp(-dt * 8.0))
	_a("Gallop" if _v > 5.0 else ("Walk" if _v > 0.5 else "Idle")); mod.rotation.y = _yaw; _y = _suolo(Vector3(global_position.x, maxf(global_position.y, G.pg.global_position.y - 1.0), global_position.z)); global_position.y = G.segui(global_position.y, _y, 14, dt)
	luce.light_energy = G.segui(luce.light_energy, 1.5 if G.cielo.notte > 0.4 or G.in_scuola() and G.scuola.buio > 0.5 else 0.35, 2, dt)
