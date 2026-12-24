extends Node3D
## Il mare: una griglia che segue la camera, le stesse onde dello shader per galleggiare.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const W := [[0.86, 0.51, 0.062, 0.52], [-0.35, 0.94, 0.095, 0.33], [0.98, -0.17, 0.151, 0.20], [-0.77, -0.64, 0.235, 0.115], [0.29, -0.96, 0.37, 0.066], [0.62, 0.78, 0.58, 0.038]]
var mat: ShaderMaterial
var nodo: MeshInstance3D
var forza := 1.0
var forza_mira := 1.0
var tempo := 0.0
var scie: Array = []
var _sc_t := 0.0

func carica() -> void:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var A := 168; var r := [0.0]; var x := 0.0; var p := 0.42
	while x < 7600.0: x += p; r.append(x); p = maxf(0.42, x * 0.037)
	v.append(Vector3.ZERO)
	for i in range(1, r.size()):
		for k in A: var a := TAU * k / A + (i % 2) * PI / A; v.append(Vector3(cos(a) * r[i], 0, sin(a) * r[i]))
	for k in A: ix.append_array([0, 1 + k, 1 + (k + 1) % A])
	for i in range(r.size() - 2):
		for k in A:
			var a := 1 + i * A + k; var b := 1 + i * A + (k + 1) % A; var c := a + A; var d := b + A
			if i % 2 == 0: ix.append_array([a, c, b, b, c, d])
			else: ix.append_array([a, c, d, a, d, b])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); mat = ShaderMaterial.new(); mat.shader = Mats.sh("mare"); me.surface_set_material(0, mat)
	nodo = MeshInstance3D.new(); nodo.mesh = me; nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; nodo.custom_aabb = AABB(Vector3(-7600, -8, -7600), Vector3(15200, 16, 15200)); nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(nodo)
	for i in 16: scie.append(Vector4.ZERO)

func collega() -> void:
	var m = G.mondo
	for q in [["altezze", m.tex_h], ["campi", m.tex_campi], ["increspa", load("res://assets/tex/increspa.png")], ["meta", m.meta], ["cella", m.cella]]: mat.set_shader_parameter(q[0], q[1])

func _process(dt: float) -> void:
	tempo += dt; forza = G.segui(forza, forza_mira, 0.35, dt)
	RenderingServer.global_shader_parameter_set("orologio", tempo); RenderingServer.global_shader_parameter_set("onde", forza)
	_sc_t -= dt
	for i in 16: scie[i].w = maxf(scie[i].w - dt * 0.16, 0.0); scie[i].z += dt * 0.55 * float(scie[i].w > 0.0)
	mat.set_shader_parameter("scia", scie)

func segui(o: Vector3) -> void: nodo.position = Vector3(snappedf(o.x, 2.0), 0, snappedf(o.z, 2.0))

func scia(p: Vector3, f: float) -> void:
	if _sc_t > 0.0: return
	_sc_t = 0.33; scie.pop_back(); scie.push_front(Vector4(p.x, p.z, 1.5, clampf(f, 0, 1)))

func ampiezza(x: float, z: float) -> float:
	var d := -G.alt(x, z); var a: float = G.mondo.aperto(x, z); return lerpf(0.10, 1.0, a) * smoothstep(0.15, 5.0, d) * forza

func livello(x: float, z: float) -> float:
	var h := 0.0
	for i in 6:
		var w: Array = W[i]; var k: float = w[2]; var f: float = (w[0] * x + w[1] * z) * k - tempo * sqrt(9.8 * k) * 0.82 + i * 1.7
		h += w[3] * (exp(1.35 * (sin(f) - 1.0)) * 2.0 - 0.62)
	return h * ampiezza(x, z)

func normale(x: float, z: float, e := 1.2) -> Vector3:
	return Vector3(livello(x - e, z) - livello(x + e, z), 2 * e, livello(x, z - e) - livello(x, z + e)).normalized()
