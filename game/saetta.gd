extends RefCounted
## Fulmini e scariche: percorsi spezzati a ogni scala, rami che si assottigliano, due disegni che si alternano mentre il colpo trema.
const G = preload("res://game/g.gd")
static var _r := RandomNumberGenerator.new()

static func _via(a: Vector3, b: Vector3, livelli: int, ampiezza: float) -> PackedVector3Array:
	var l := PackedVector3Array([a, b]); var d := a.distance_to(b) * ampiezza; var asse := (b - a).normalized(); var u := asse.cross(Vector3.RIGHT if absf(asse.x) < 0.8 else Vector3.FORWARD).normalized(); var w := asse.cross(u)
	for k in livelli:
		var n := PackedVector3Array()
		for i in l.size() - 1: var g := _r.randf() * TAU; n.append(l[i]); n.append((l[i] + l[i + 1]) * 0.5 + (u * cos(g) + w * sin(g)) * d * _r.randf_range(0.25, 1.0))
		n.append(l[-1]); l = n; d *= 0.61
	return l

static func _nastro(q: Dictionary, l: PackedVector3Array, larga: float, f0: float, f1: float, nasce := 0.0) -> void:
	## aggiunge un tratto alla rete: f0 e f1 sono la forza all'inizio e in fondo
	var n := l.size(); var b: int = q.v.size()
	for i in n:
		var k := float(i) / (n - 1); var d := (l[mini(i + 1, n - 1)] - l[maxi(i - 1, 0)]).normalized(); var f := lerpf(f0, f1, k); var w := larga * lerpf(1.0, 0.35 + 0.65 * f1 / maxf(f0, 0.01), k)
		if nasce > 0.0: f *= smoothstep(0.0, nasce, k)      # in alto esce dalla nuvola
		for s in 2: q.v.append(l[i]); q.n.append(d); q.u.append(Vector2(s, w)); q.c.append(Color(f, 0, 0))
		if i < n - 1: var z := b + i * 2; q.i.append_array([z, z + 1, z + 2, z + 1, z + 3, z + 2])

static func _rete(a: Vector3, b: Vector3, larga: float, rami: int, livelli: int, ampiezza: float, terra: bool, nasce: float) -> ArrayMesh:
	var q := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var l := _via(a, b, livelli, ampiezza); _nastro(q, l, larga, 1.0, 1.0, nasce); var lu := a.distance_to(b); var asse := (b - a) / maxf(lu, 0.01)
	for z in rami:
		var k := lerpf(0.10, 0.93, sqrt(_r.randf())); var p := l[int(k * (l.size() - 1))]; var fuori := Vector3(_r.randf_range(-1, 1), _r.randf_range(-0.35, 0.25), _r.randf_range(-1, 1)).normalized(); var lr := lu * (1.0 - k * 0.72) * _r.randf_range(0.14, 0.42)
		var r := _via(p, p + (asse * 0.55 + fuori).normalized() * lr, maxi(livelli - 2, 3), ampiezza * 1.2); var fo := _r.randf_range(0.34, 0.70); _nastro(q, r, larga * (0.35 + fo * 0.5), fo, 0.0)
		if _r.randf() < 0.45: var p2 := r[int(r.size() * 0.45)]; _nastro(q, _via(p2, p2 + (asse * 0.6 - fuori + Vector3(_r.randf_range(-0.5, 0.5), 0, _r.randf_range(-0.5, 0.5))).normalized() * lr * 0.45, 2, ampiezza * 1.3), larga * fo * 0.45, fo * 0.6, 0.0)
	if terra:
		# in terra la scarica corre via come radici
		for z in 6:
			var g := (z + _r.randf()) * TAU / 6.0; var v := _via(b, b + Vector3(cos(g), 0, sin(g)) * _r.randf_range(1.6, 4.2), 3, 0.16); for i in range(1, v.size()): v[i].y = maxf(G.alt(v[i].x, v[i].z), 0.0) + 0.07 + 0.10 * _r.randf()
			_nastro(q, v, larga * 0.6, 0.8, 0.0)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = q.v; ar[Mesh.ARRAY_NORMAL] = q.n; ar[Mesh.ARRAY_TEX_UV] = q.u; ar[Mesh.ARRAY_COLOR] = q.c; ar[Mesh.ARRAY_INDEX] = q.i; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m

static func colpo(dove: Node, a: Vector3, b: Vector3, col: Color, opz := {}) -> Node3D:
	## opz: larga, rami, livelli, amp, terra, nasce, dura, energia, minimo
	if not a.is_finite() or not b.is_finite() or a.distance_to(b) < 0.05: return null
	_r.seed = hash(b) ^ Time.get_ticks_usec() if not G.prova else hash(b); var larga: float = opz.get("larga", 0.34); var rami: int = opz.get("rami", 14); var li: int = opz.get("livelli", 7); var am: float = opz.get("amp", 0.085); var dura: float = opz.get("dura", 0.42)
	var n := Node3D.new(); n.top_level = true; dove.add_child(n); n.global_transform = Transform3D.IDENTITY; var mat := ShaderMaterial.new(); mat.shader = load("res://game/mats.gd").sh("saetta"); mat.set_shader_parameter("tinta", col); mat.set_shader_parameter("energia", opz.get("energia", 3.6)); mat.set_shader_parameter("minimo", opz.get("minimo", 0.0022)); var due := []
	for k in 2:
		var m := MeshInstance3D.new(); m.mesh = _rete(a, b, larga, rami if k == 0 else rami / 3, li, am, opz.get("terra", false) and k == 0, opz.get("nasce", 0.0)); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 4.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; m.visible = k == 0; n.add_child(m); due.append(m)
	var tw := n.create_tween(); var vita := func(x: float): mat.set_shader_parameter("vita", x)
	if not bool(G.opz.get("lampi", false)):      # chi ha chiesto meno lampi vede il colpo spegnersi piano, senza tremolio
		tw.tween_method(vita, 1.0, 0.75, dura * 0.14); tw.tween_callback(func(): vita.call(0.12)); tw.tween_interval(dura * 0.07); tw.tween_callback(func(): due[0].visible = false; due[1].visible = true; vita.call(1.0)); tw.tween_interval(dura * 0.13); tw.tween_callback(func(): due[0].visible = true; due[1].visible = false)
	tw.tween_method(func(x: float): vita.call(x * x), 1.0, 0.0, dura * 0.66); tw.tween_callback(n.queue_free); return n
