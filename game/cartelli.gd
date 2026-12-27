extends RefCounted
## I cartelli agli incroci e alle porte dei paesi: un palo, un'asse per ogni posto, la punta verso la strada giusta. I metri sono quelli della strada, non del volo.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Occhio = preload("res://game/occhio.gd")
const PX := 0.0021                 # metri per punto di carattere
const INCHIOSTRO := Color(0.10, 0.050, 0.022)

static func costruisci(L: Node3D) -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/cartelli.json")); if not j is Array: return
	var nomi: Dictionary = load("res://game/carta.gd").NOMI.brumaria; var f: Font = G.ui.f_testo; var k := 0
	for q in j:
		var n := Node3D.new(); L.add_child(n); n.name = "cartello%d" % k; k += 1; n.set_meta("cosa", "cartello"); n.position = Vector3(q.p[0], G.alt(q.p[0], q.p[1]), q.p[1]); n.rotation = Vector3(sin(k * 2.3) * 0.022, 0, cos(k * 1.7) * 0.022)
		var palo := SurfaceTool.new(); palo.begin(Mesh.PRIMITIVE_TRIANGLES); var assi := SurfaceTool.new(); assi.begin(Mesh.PRIMITIVE_TRIANGLES); var v: Array = q.v; var alto := 1.72 + 0.29 * v.size(); _palo(palo, alto)
		for i in v.size():
			var t := "%s   %s" % [G.t(nomi[v[i][1]]), Occhio.lontano(float(v[i][2]))]; var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * PX; var y := alto - 0.20 - 0.29 * i; var b := Basis(Vector3.UP, deg_to_rad(float(v[i][0]))) * Basis(Vector3.BACK, sin(k * 3.1 + i * 2.0) * 0.022); var tr := Transform3D(b, Vector3(0, y, 0)); _asse(assi, tr, w + 0.24, float(i + k))
			for l in [1.0, -1.0]:
				var e := Label3D.new(); e.text = t; e.font = f; e.font_size = 64; e.pixel_size = PX; e.modulate = INCHIOSTRO; e.outline_size = 0; e.shaded = true; e.double_sided = false; e.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; e.visibility_range_end = 48.0; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(e)
				e.transform = tr * Transform3D(Basis(Vector3.UP, 0.0 if l > 0.0 else PI), Vector3(0.15 + w * 0.5, 0.004, l * 0.0262))
		var m := MeshInstance3D.new(); palo.generate_tangents(); assi.generate_tangents(); var a := palo.commit(); assi.commit(a); m.mesh = a; m.set_surface_override_material(0, Mats.prendi("legnoS")); m.set_surface_override_material(1, Mats.prendi("legnoC")); m.visibility_range_end = 230.0; n.add_child(m)
		var c := StaticBody3D.new(); var s := CollisionShape3D.new(); var z := CylinderShape3D.new(); z.radius = 0.12; z.height = alto; s.shape = z; s.position.y = alto * 0.5; c.add_child(s); n.add_child(c)

static func _faccia(st: SurfaceTool, p: Array, n: Vector3, uv: Array) -> void:
	## un poligono convesso, a ventaglio, visto dal lato della normale
	var giro: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0
	for i in range(1, p.size() - 1):
		for k in ([0, i + 1, i] if giro else [0, i, i + 1]): st.set_normal(n); st.set_uv(uv[k]); st.add_vertex(p[k])
static func _palo(st: SurfaceTool, h: float) -> void:
	var r := 0.068; var c := [Vector2(-r, r), Vector2(r, r), Vector2(r, -r), Vector2(-r, -r)]
	for i in 4:
		var a: Vector2 = c[i]; var b: Vector2 = c[(i + 1) % 4]; var n := Vector3((a.x + b.x), 0, (a.y + b.y)).normalized(); var u := i * 0.14
		_faccia(st, [Vector3(a.x * 1.12, -0.4, a.y * 1.12), Vector3(b.x * 1.12, -0.4, b.y * 1.12), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y)], n, [Vector2(u, 0), Vector2(u + 0.14, 0), Vector2(u + 0.14, h * 0.5), Vector2(u, h * 0.5)])
		_faccia(st, [Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(0, h + 0.10, 0)], (n + Vector3.UP * 0.8).normalized(), [Vector2(u, 0), Vector2(u + 0.14, 0), Vector2(u + 0.07, 0.1)])
static func _asse(st: SurfaceTool, tr: Transform3D, l: float, seme: float) -> void:
	var h := 0.112; var s := 0.024; var p := [Vector2(-0.17, -h), Vector2(l, -h), Vector2(l + 0.13, 0.0), Vector2(l, h), Vector2(-0.17, h)]; var o := fposmod(seme * 0.37, 1.0)
	for z in [s, -s]:
		_faccia(st, p.map(func(q): return tr * Vector3(q.x, q.y, z)), (tr.basis * Vector3(0, 0, signf(z))).normalized(), p.map(func(q): return Vector2(o + q.y * 0.9, q.x * 0.55 + o)))
	for i in 5:
		var a: Vector2 = p[i]; var b: Vector2 = p[(i + 1) % 5]; var d := b - a; _faccia(st, [tr * Vector3(a.x, a.y, s), tr * Vector3(b.x, b.y, s), tr * Vector3(b.x, b.y, -s), tr * Vector3(a.x, a.y, -s)], (tr.basis * Vector3(d.y, -d.x, 0)).normalized(), [Vector2(o, 0), Vector2(o, d.length() * 0.55), Vector2(o + 0.045, d.length() * 0.55), Vector2(o + 0.045, 0)])
