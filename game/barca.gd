extends Node3D
## La barca: galleggia sulle onde, si guida con vela e timone.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
var mod: Node3D
var vela: Node3D
var rotta := 0.0
var vel := 0.0
var spinta := 0.0
var timone := 0.0
var pronta := false
var lume: OmniLight3D
var _gon := 1.0
var _y := 0.0
var _rn := Basis()
var _cig := 3.0
var _urto := 0.0
var corpo: AnimatableBody3D
var spruzzi: GPUParticles3D
var velocita_max := 10.5

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mod = Mats.scena("oggetti/barca"); add_child(mod); visible = false; vela = Mats.scena("oggetti/barca_vela"); add_child(vela); vela.position = Vector3(0, 0, 1.05)
	lume = OmniLight3D.new(); lume.light_color = Color(1.0, 0.66, 0.34); lume.omni_range = 9.0; lume.light_energy = 0.0; lume.omni_attenuation = 1.3; lume.position = Vector3(0, 1.25, 3.4); add_child(lume)
	corpo = AnimatableBody3D.new(); corpo.sync_to_physics = false; corpo.collision_layer = 1; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(2.0, 0.5, 5.6); c.shape = b; c.position.y = -0.05; corpo.add_child(c); corpo.name = "molo_barca"; add_child(corpo)
	spruzzi = Fx.emetti(self, {"n": 40, "vita": 0.8, "m": Fx.mat(0, 0.9), "dim": 0.22, "vel": 1.6, "vel2": 3.6, "dir": Vector3(0, 1, -0.4), "spread": 48, "grav": Vector3(0, -8, 0), "box": Vector3(0.7, 0.1, 0.3), "pos": Vector3(0, 0.1, 2.9), "col": [Color(0.85, 0.96, 1, 0.75), Color(0.85, 0.96, 1, 0)], "vis": 120}); spruzzi.emitting = false

func appari(p: Vector3, r: float) -> void: pronta = true; visible = true; global_position = Vector3(p.x, 0, p.z); rotta = r; vel = 0.0; _y = 0.0; corpo.collision_layer = 1
func avanti() -> Vector3: return Vector3(sin(rotta), 0, cos(rotta))
func posto() -> Vector3: return to_global(Vector3(0, 0.02, -1.35))
func posto_vis() -> Vector3: return to_global(Vector3(0, 0.02, -1.35))
func inclinazione() -> Basis: return Basis().slerp(_rn, 0.45)
func raffica() -> void: spinta = 1.0; G.pg.scossa = 0.2

func sali() -> void:
	G.pg.smonta()
	G.pg.modo = "barca"; G.pg.yaw = rotta + PI; G.pg.pitch = -0.05; G.suono.fai("s_cigolio", -4); corpo.collision_layer = 0; G.ui.suggerisci("{avanti} vela · {indietro} frena · {sinistra} {destra} timone · {usa} scendi", 7.0)

func scendi() -> void:
	# cerca terra o molo vicino, altrimenti in acqua accanto alla barca
	var best := Vector3.INF; var bd := 1e9; var sp := get_world_3d().direct_space_state
	for r in [2.4, 3.4, 4.6, 6.0, 7.5, 9.0]:
		for i in 16:
			var a := i * TAU / 16; var p := global_position + Vector3(cos(a) * r, 0, sin(a) * r); var y: float = G.alt(p.x, p.z); var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 4.5, 0), p - Vector3(0, 1, 0), 1); q.exclude = [corpo.get_rid()]; var h := sp.intersect_ray(q)
			if h: y = maxf(y, h.position.y)
			if y > 0.25 and y < 3.4 and r < bd: bd = r; best = Vector3(p.x, y + 0.15, p.z)
		if best != Vector3.INF: break
	G.pg.modo = "piedi"; corpo.collision_layer = 1; vel *= 0.2
	var yw: float = G.pg.yaw
	if best == Vector3.INF: best = to_global(Vector3(2.2, 0.0, 0)); best.y = -0.6
	G.pg.teletrasporta(best, yw); G.pg._cam_y = best.y + 1.6

var _qs: PhysicsShapeQueryParameters3D
func _tocca_a(p: Vector3) -> bool:
	_qs.transform = Transform3D(Basis(Vector3.UP, rotta), Vector3(p.x, 0.75, p.z)); return not get_world_3d().direct_space_state.intersect_shape(_qs, 1).is_empty()
func _ostacolo(np: Vector3) -> bool:
	if _qs == null: _qs = PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.7, 0.7, 5.0); _qs.shape = b; _qs.collision_mask = 1; _qs.exclude = [corpo.get_rid()]
	# se per qualche motivo e' gia' incastrata, si lascia uscire
	return _tocca_a(np) and not _tocca_a(global_position)

func _physics_process(dt: float) -> void:
	if not pronta or G.mare == null or not G.gioco.in_gioco: return
	var su: bool = G.pg.modo == "barca"; var i: Vector2 = G.pg.input_mov() if su else Vector2.ZERO; var bolina: float = lerpf(1.0, 1.18, avanti().dot(Vector3(G.cielo.vento.x, 0, G.cielo.vento.y)) * 0.5 + 0.5)
	spinta = maxf(spinta - dt * 0.22, 0.0); var mira := 0.0
	if su: mira = maxf(-i.y, 0.0) * velocita_max * bolina * (1.35 if Input.is_action_pressed("corri") or G.pg.auto_corri else 1.0) + spinta * 9.0 - maxf(i.y, 0.0) * 3.0
	vel = G.segui(vel, mira, 0.55 if mira > vel else 0.9, dt); timone = G.segui(timone, -i.x, 3.0, dt); var gir := timone * dt * clampf(absf(vel) / 4.0, 0.22, 1.0) * 0.62 * (1.0 if vel >= -0.1 else -1.0); rotta += gir
	if su: G.pg.yaw += gir
	var a := avanti(); var np := global_position + a * vel * dt; _urto -= dt
	# fondale basso davanti: si rallenta e si scivola lungo la costa
	var fondo: float = G.alt(np.x + a.x * 2.6 * signf(vel), np.z + a.z * 2.6 * signf(vel))
	if fondo > -0.55:
		var n: Vector3 = G.mondo.normale(np.x, np.z, 4.0); var via := Vector3(n.x, 0, n.z)
		if via.length() > 0.001: np += via.normalized() * dt * 2.4
		vel = G.segui(vel, minf(vel, 0.8 if fondo > -0.2 else 2.2), 5, dt)
		if fondo > 0.05: np = global_position + (via.normalized() * dt * 1.6 if via.length() > 0.001 else Vector3.ZERO); vel = minf(vel, 0.0) if vel > 0 else vel; if _urto <= 0.0 and su: _urto = 3.0; G.suono.fai("s_cigolio", -6)
	if G.alt(np.x, np.z) > -0.15: np = global_position
	# moli, navi e scogli costruiti
	if absf(vel) > 0.05 and _ostacolo(np):
		vel = 0.0; np = global_position
		if _urto <= 0.0 and su: _urto = 2.0; G.suono.fai("s_cigolio", -4); G.pg.scossa = 0.25
	var lim: float = G.mondo.meta - 30.0
	if absf(np.x) > lim or absf(np.z) > lim: np.x = clampf(np.x, -lim, lim); np.z = clampf(np.z, -lim, lim); vel *= 0.97
	var h: float = G.mare.livello(np.x, np.z); _y = G.segui(_y, h, 4.5, dt); np.y = _y
	var nn: Vector3 = G.mare.normale(np.x, np.z, 2.6); var fw := a; var r := nn.cross(fw).normalized(); fw = r.cross(nn).normalized(); var b := Basis(r, nn, fw) * Basis(Vector3.BACK, timone * vel * 0.011) * Basis(Vector3.RIGHT, -vel * 0.004); _rn = Basis(Vector3.UP, rotta).inverse() * b; _rn = Basis(Vector3.UP, rotta) * _rn * Basis(Vector3.UP, -rotta)
	global_transform = Transform3D(global_basis.orthonormalized().slerp(b.orthonormalized(), 1.0 - exp(-dt * 6.0)), np)
	_gon = G.segui(_gon, 1.0 + sin(Time.get_ticks_msec() * 0.0017) * 0.06 + spinta * 0.5 if mira > 0.5 else 0.28, 1.6, dt); vela.rotation.y = G.segui(vela.rotation.y, timone * 0.22 + 0.10, 2, dt); vela.scale.z = _gon; lume.light_energy = G.cielo.notte * 1.8
	G.mare.mat.set_shader_parameter("barca", global_transform.affine_inverse()); G.mare.mat.set_shader_parameter("barca_on", 1.0)
	spruzzi.emitting = vel > 3.5; spruzzi.amount_ratio = clampf(vel / 14.0, 0.05, 1.0)
	if absf(vel) > 1.0: G.mare.scia(global_position - a * 2.6, absf(vel) / 11.0)
	_cig -= dt * (0.4 + absf(vel) * 0.1)
	if _cig <= 0.0 and su: _cig = randf_range(3, 7); G.suono.fai("s_cigolio", -16, randf_range(0.7, 1.1))
