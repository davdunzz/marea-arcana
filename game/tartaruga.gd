extends Node3D
## Dondola. La schiena e' il terreno dell'isola; testa, collo, pinne e coda stanno qui e si muovono piano, molto piano.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const ASSE := Vector3(-0.743, 0, 0.669)      # da che parte guarda
const SC := 1.7
var perno: Node3D                 # l'attaccatura del collo
var testa: Node3D
var palpebre: Array = []
var pinne: Array = []
var coda: Node3D
var corpo: AnimatableBody3D
var su := 0.0                     # 0 dorme sott'acqua, 1 testa fuori
var su_mira := 0.0
var occhi := 0.0                  # 0 chiusi, 1 spalancati
var occhi_mira := 0.0
var bocca := 0.0
var fisso := Vector3.INF          # chi sta guardando
var _t := 0.0
var _batti := 4.0
var _yaw := 0.0
var _ps := 0.0

func _pezzo(n: String, dove: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = Mats.maglia("arcipelago/tartaruga", n); dove.add_child(m); m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; m.extra_cull_margin = 10.0; return m

func monta(P: Dictionary) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c: Vector3 = P.tartaruga; global_position = Vector3(c.x, 0, c.z); rotation.y = atan2(ASSE.x, ASSE.z)
	perno = Node3D.new(); add_child(perno); perno.position = Vector3(0, -10, 108); perno.scale = Vector3.ONE * SC; var col := _pezzo("collo", perno); col.position = Vector3(0, 9, 30)
	testa = Node3D.new(); perno.add_child(testa); testa.position = Vector3(0, 9, 30); _pezzo("testa", testa)
	for s in [-1, 1]: var p := _pezzo("palpebra_r" if s < 0 else "palpebra_l", testa); p.position = Vector3(5.32 * s, 1.75, 3.7); palpebre.append(p)
	for q in [[1, 66.0, 74.0, 62.0, "pinna_a", 1.45], [-1, 66.0, 74.0, 62.0, "pinna_a", 1.45], [1, -84.0, 60.0, 138.0, "pinna_p", 1.5], [-1, -84.0, 60.0, 138.0, "pinna_p", 1.5]]:
		var n := Node3D.new(); add_child(n); n.position = Vector3(q[2] * q[0], -9.0, q[1]); n.rotation_degrees.y = q[3] * q[0]; var m := _pezzo(q[4], n); m.scale = Vector3.ONE * q[5]; if q[0] < 0: m.rotation.z = PI
		pinne.append([n, q[0], n.rotation.y, q[4] == "pinna_a"])
	coda = Node3D.new(); add_child(coda); coda.position = Vector3(0, -4.5, -122); coda.rotation.y = PI; _pezzo("coda", coda).scale = Vector3.ONE * 1.6
	corpo = AnimatableBody3D.new(); corpo.sync_to_physics = false; corpo.collision_layer = 1; add_child(corpo); var cs := CollisionShape3D.new(); var sh := CapsuleShape3D.new(); sh.radius = 11.0; sh.height = 46.0; cs.shape = sh; cs.rotation.x = PI / 2; corpo.add_child(cs); _posa()

func metti(v: float) -> void: su = v; su_mira = v; occhi = 0.55 * v; occhi_mira = occhi; _posa()
func svegliati(durata := 7.0) -> void:
	su_mira = 1.0; var tw := create_tween(); tw.tween_property(self, "su", 1.0, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); tw.parallel().tween_property(self, "occhi_mira", 0.9, 1.5).set_delay(durata * 0.8)
func bocca_su() -> Vector3: return testa.to_global(Vector3(0, -2.4, 13))
func occhio(s := 1) -> Vector3: return testa.to_global(Vector3(6.6 * s, 1.75, 3.7))

func _posa() -> void:
	perno.rotation.x = lerpf(0.62, -0.02, su) + sin(_t * 0.42) * 0.014 * su; perno.position.y = lerpf(-15.0, -9.0, su) + sin(_t * 0.31) * 0.5 * su
	testa.rotation = Vector3(-0.10 * su + sin(_t * 0.27) * 0.02 + _ps, _yaw, sin(_t * 0.19) * 0.03); perno.visible = su > 0.02
	for i in 2: var s := -1.0 if i == 0 else 1.0; palpebre[i].rotation.z = s * lerpf(-1.25, 1.05, occhi)
	corpo.global_transform = Transform3D(testa.global_basis.orthonormalized(), testa.global_position); corpo.collision_layer = 1 if su > 0.5 else 0

func _process(dt: float) -> void:
	if G.mondo == null: return
	var o: Vector3 = G.vista if G.regia and G.regia.attiva else (G.pg.global_position if G.pg else get_viewport().get_camera_3d().global_position); var lontano := Vector2(o.x - global_position.x, o.z - global_position.z).length() > 1300.0; visible = not lontano; if lontano: return
	_t += dt; var f := fisso if fisso != Vector3.INF else o; var l := perno.to_local(f) - testa.position; var d := Vector2(l.x, l.z).length()
	_yaw = G.segui(_yaw, clampf(atan2(l.x, l.z), -0.75, 0.75) * su if d < 420.0 else 0.0, 0.5, dt); _ps = G.segui(_ps, clampf(-atan2(l.y, maxf(d, 1.0)), -0.12, 0.25) * su, 0.5, dt)
	_batti -= dt
	if _batti < 0.0: _batti = randf_range(5.0, 11.0) if _batti < -0.5 else _batti
	occhi = G.segui(occhi, 0.02 if _batti < 0.0 and su > 0.5 else occhi_mira, 5.0 if _batti < 0.0 else 1.6, dt)
	for q in pinne: var a: float = sin(_t * 0.33 + (0.0 if q[3] else 1.3)); (q[0] as Node3D).rotation = Vector3(a * (0.10 if q[3] else 0.07), q[2] + cos(_t * 0.33) * 0.07 * q[1], 0)
	coda.rotation.y = PI + sin(_t * 0.4) * 0.12; _posa()
