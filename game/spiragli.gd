extends MeshInstance3D
## I raggi che entrano dalle finestre della scuola e la luce che lasciano per terra: di giorno il sole, di notte la luna.
## Le finestre si leggono dal modello della stanza; ogni raggio finisce dove incontra un muro, una balconata o il pavimento. Un disegno solo per stanza.
const Mats = preload("res://game/mats.gd")
const VERSO := Vector3(0.46, 0, -0.88)      # da che parte va la luce, uguale in tutte le stanze
const GIU := 0.62                           # quanto scende: seno dell'angolo
const VERTICI := 16                         # ogni finestra del modello e' un arco di sedici punti

func prepara(stanza: Node3D, meshe: Array, centro: Vector3) -> void:
	var l := []
	for m in meshe:
		if not m is MeshInstance3D or not m.mesh is ArrayMesh: continue
		for s in m.mesh.get_surface_count():
			var nome: String = m.mesh.surface_get_name(s); if not (nome.begins_with("piombo") or nome.begins_with("vetrata")): continue
			var a: Array = m.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var t: Transform3D = m.transform
			for i in range(0, v.size() - VERTICI + 1, VERTICI):
				var b := AABB(t * v[i], Vector3.ZERO); for j in VERTICI: b = b.expand(t * v[i + j])
				var c := b.get_center(); var n := (t.basis * no[i]).normalized(); n.y = 0.0; if n.length() < 0.5: continue
				n = n.normalized(); if n.dot(centro - c) < 0.0: n = -n
				if n.dot(VERSO) < 0.25: continue
				var la := Vector3.UP.cross(n); l.append([c + n * 0.12, la, absf(b.size.dot(la.abs())), b.size.y, nome.begins_with("vetrata"), n])
	if l.is_empty(): queue_free(); return
	_disegna.call_deferred(stanza, l)

func _disegna(stanza: Node3D, l: Array) -> void:
	for i in 3: await get_tree().physics_frame      # i muri appena posati devono esserci anche per la fisica
	if not is_instance_valid(stanza) or not is_inside_tree(): return
	var e := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]; var sp := get_world_3d().direct_space_state; var d := (VERSO.normalized() * sqrt(1.0 - GIU * GIU) + Vector3.DOWN * GIU).normalized(); var k := 0
	for f in l:
		var c: Vector3 = f[0]; var la: Vector3 = f[1]; var w: float = f[2]; var h: float = f[3]; var n: Vector3 = f[5]; k += 1; var sorte := fmod(k * 0.377, 1.0)
		# il vetro sta in fondo allo spessore del muro: il raggio comincia dove il muro finisce
		var m := sp.intersect_ray(PhysicsRayQueryParameters3D.create(stanza.to_global(c + la * (w * 0.5 + 0.6) + n * 3.0), stanza.to_global(c + la * (w * 0.5 + 0.6) - n))); c += n * (clampf((stanza.to_local(m.position) - c).dot(n), 0.0, 2.0) + 0.06 if not m.is_empty() else 0.5)
		var q := PhysicsRayQueryParameters3D.create(stanza.to_global(c + d * 0.3), stanza.to_global(c + d * 26.0)); var r := sp.intersect_ray(q); var lungo := 14.0
		if not r.is_empty(): lungo = clampf(stanza.to_local(r.position).distance_to(c), 1.0, 20.0)
		var su := (Vector3.UP - d * d.y).normalized(); var fia := d.cross(su).normalized(); var alta := h * maxf(su.y, 0.4); var larga := w * maxf(absf(fia.dot(la)), 0.35); var fine := lungo + h * 0.35
		for z in 5:      # fette in piedi
			var o := c + fia * larga * (z / 4.0 - 0.5) * 0.8; _fetta(e, o - su * alta * 0.5, su * alta, d * fine, fia, sorte + z * 0.21)
		for z in 4: var o := c + su * alta * (z / 3.0 - 0.5) * 0.8; _fetta(e, o - fia * larga * 0.5, fia * larga, d * fine, su, sorte + z * 0.17 + 0.5)
		if not r.is_empty() and r.normal.y > 0.9:      # la macchia per terra: la finestra allungata dalla luce che cade di sbieco
			var p := stanza.to_local(r.position) + Vector3(0, 0.022, 0); var av := Vector3(d.x, 0, d.z).normalized() * h * sqrt(1.0 - GIU * GIU) / GIU * 0.5; var lt := (la - d * (la.y / d.y)) * w * 0.5; lt.y = 0.0; _quadro(e, [p - lt - av, p + lt - av, p + lt + av, p - lt + av], Vector3.UP, Vector2(2 if f[4] else 1, sorte))
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = e[0]; ar[Mesh.ARRAY_NORMAL] = e[1]; ar[Mesh.ARRAY_TEX_UV] = e[2]; ar[Mesh.ARRAY_TEX_UV2] = e[3]; ar[Mesh.ARRAY_INDEX] = e[4]
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); mesh = me; material_override = materiale(); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _fetta(e: Array, o: Vector3, a: Vector3, d: Vector3, n: Vector3, sorte: float) -> void: _quadro(e, [o, o + a, o + a + d, o + d], n, Vector2(0, sorte))
func _quadro(e: Array, p: Array, n: Vector3, w: Vector2) -> void:
	var b: int = e[0].size(); for i in 4: e[0].append(p[i]); e[1].append(n); e[2].append(Vector2(1 if i in [1, 2] else 0, 1 if i > 1 else 0)); e[3].append(w)
	e[4].append_array([b, b + 1, b + 2, b, b + 2, b + 3])
static var _m: ShaderMaterial
static func materiale() -> ShaderMaterial:
	if _m == null: _m = ShaderMaterial.new(); _m.shader = Mats.sh("spiraglio"); _m.set_shader_parameter("rumore", load("res://assets/tex/rumore.png")); _m.render_priority = 1
	return _m
