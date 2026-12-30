extends Node3D
## Dentro la scuola: due lampade invisibili stanno dove stanno i lampadari e il fuoco piu' vicini e servono solo a fare l'ombra di chi passa sulla luce gia' cotta (shaders/luce_cotta.gdshaderinc).
## In piu' da' a ogni persona la luce del punto in cui si trova (game/sonde.gd).
const G = preload("res://game/g.gd")
const Sonde = preload("res://game/sonde.gd")
const STRATO := 1 << 10
var lam: Array[OmniLight3D] = []; var _chi: Array = [null, null]; var _w := PackedFloat32Array([0.0, 0.0]); var _t := 0.0; var _mira: Array = [null, null]
var sonde: RefCounted; var stanza := ""; var posti: Array = []; var maglie: Array = []; var ombre := true; var qui := Color(0, 0, 0, 0)

func _init() -> void:
	for i in 2:
		var x := OmniLight3D.new(); x.light_color = Color(1, 0, 0) if i == 0 else Color(0, 1, 0); x.omni_range = 40.0; x.omni_attenuation = 0.0; x.light_specular = 0.0; x.light_cull_mask = STRATO; x.shadow_enabled = true; x.shadow_caster_mask = 0xFFFFF & ~STRATO & ~(1 << 16) & ~(1 << 17) & ~(1 << 20)
		x.shadow_blur = 1.6; x.shadow_bias = 0.04; x.shadow_normal_bias = 1.0; x.light_volumetric_fog_energy = 0.0; x.visible = false; x.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(x); lam.append(x)
func entra(nome: String, dati: Dictionary, m: Array) -> void:
	## si cambia stanza: posti = [[x, y, z, forza]…], m = le maglie della stanza
	if nome == stanza and m == maglie: return
	for x in maglie: if is_instance_valid(x): x.set_instance_shader_parameter("ombra_a", Vector4.ZERO); x.set_instance_shader_parameter("ombra_b", Vector4.ZERO)
	stanza = nome; posti = dati.get("ombre", []); maglie = m; sonde = Sonde.di(nome); _chi = [null, null]; _mira = [null, null]; _w = PackedFloat32Array([0.0, 0.0]); _t = 0.0; for x in lam: x.visible = false
func passo(dt: float, io: Vector3) -> void:
	## io: chi gioca, nelle misure della stanza
	_t -= dt
	if _t <= 0.0:
		_t = 0.25; var c := []
		if ombre: for q in posti: var d := io.distance_squared_to(Vector3(q[0], q[1], q[2])); if d < 400.0: c.append([-float(q[3]) / (d + 6.0) * (1.35 if q in _chi else 1.0), q])
		c.sort_custom(func(a, b): return a[0] < b[0]); var v := c.slice(0, 2).map(func(x): return x[1])
		for i in 2: _mira[i] = _chi[i] if _chi[i] != null and _chi[i] in v else null
		for q in v: if not q in _mira: _mira[0 if _mira[0] == null else 1] = q
	for i in 2:
		if _chi[i] != _mira[i]:
			_w[i] = move_toward(_w[i], 0.0, dt * 2.5) if _chi[i] != null else 0.0
			if _w[i] <= 0.0: _chi[i] = _mira[i]; if _chi[i] != null: lam[i].position = Vector3(_chi[i][0], _chi[i][1], _chi[i][2])
		elif _chi[i] != null: _w[i] = move_toward(_w[i], 1.0, dt * 2.5)
		lam[i].visible = _chi[i] != null and _w[i] > 0.0
		var v := Vector4(lam[i].position.x, lam[i].position.y, lam[i].position.z, _w[i] * 0.92 if lam[i].visible else 0.0)
		for x in maglie: if is_instance_valid(x): x.set_instance_shader_parameter("ombra_a" if i == 0 else "ombra_b", v)
func illumina(gente: Array, candele: float, fin: Color, k := 0.35) -> void:
	## gente: nodi con la posizione del mondo. Lo spazio della stanza e' quello di questo nodo
	if sonde == null: return
	for p in gente:
		if not is_instance_valid(p) or not p.is_visible_in_tree(): continue
		var l: Array = sonde.qui(to_local(p.global_position + Vector3.UP * 1.1), candele, fin); l[1] = global_basis * (l[1] as Vector3); Sonde.dai(p, l, k)
func ambiente(io: Vector3, candele: float, fin: Color) -> Color:
	if sonde == null: return Color(0, 0, 0, 0)
	var c: Color = sonde.qui(io, candele, fin)[0]; c.a = 1.0; qui = c if qui.a < 0.5 else qui.lerp(c, 0.25); return qui
static func finestre(notte: float) -> Color:
	var t := smoothstep(0.1, 0.8, notte); return Color(lerpf(1.12, 0.10, t), lerpf(1.05, 0.16, t), lerpf(0.95, 0.34, t))
