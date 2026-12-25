extends Node3D
## Alberi, cespugli, rocce ed erba. Vicino: modelli veri a blocchi di 64 m. Lontano: sagome a blocchi di 256 m.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
# specie: [file, distanza massima, raggio del tronco, altezza collisione]
const SPECIE := {
	"quercia1": ["alberi/quercia1", 0, 0.42], "quercia2": ["alberi/quercia2", 0, 0.7], "quercia3": ["alberi/quercia3", 0, 0.4],
	"frassino1": ["alberi/frassino1", 0, 0.38], "frassino2": ["alberi/frassino2", 0, 0.5], "betulla1": ["alberi/betulla1", 0, 0.3], "betulla2": ["alberi/betulla2", 0, 0.3],
	"pino1": ["alberi/pino1", 0, 0.45], "pino2": ["alberi/pino2", 0, 0.4], "pino3": ["alberi/pino3", 0, 0.25], "salice1": ["alberi/salice1", 0, 0.6],
	"palma1": ["alberi/palma1", 0, 0.24], "palma2": ["alberi/palma2", 0, 0.24],
	"secco1": ["alberi/secco1", 0, 0.35], "secco2": ["alberi/secco2", 0, 0.35],
	"cespuglio1": ["alberi/cespuglio1", 150, 0], "cespuglio2": ["alberi/cespuglio2", 150, 0], "cespuglio3": ["alberi/cespuglio3", 110, 0],
	"felce": ["natura/felce", 62, 0], "fungo": ["natura/fungo", 80, 0], "tronco": ["natura/tronco", 130, -1], "grano": ["natura/grano", 105, 0],
	"rocciaA": ["natura/rocciaA", 230, -1], "rocciaB": ["natura/rocciaB", 230, -1], "rocciaC": ["natura/rocciaC", 230, -1], "rocciaD": ["natura/rocciaD", 230, -1], "rocciaE": ["natura/rocciaE", 230, -1],
	"scogliaA": ["natura/scogliaA", 1600, -2], "scogliaB": ["natura/scogliaB", 1600, -2], "scogliaC": ["natura/scogliaC", 1600, -2]}
const SAGOME := ["quercia1", "quercia2", "quercia3", "frassino1", "frassino2", "betulla1", "betulla2", "pino1", "pino2", "pino3", "salice1", "secco1", "secco2"]
const SAGOME2 := ["palma1", "palma2"]      # quelle arrivate dopo, in un atlante loro
var buf: PackedFloat32Array
var tab := {}
var vicini := {}                  # Vector2i -> Array di nodi
var indice := {}                  # Vector2i -> [[specie, inizio, quanti], ...]
var corpi := {}
var forme := {}
var d0 := 42.0                    # passaggio modello pieno -> semplificato
var d1 := 150.0                   # passaggio semplificato -> sagoma
var qualita_erba := 1.0
var tappeti: Array = []
var centro := Vector2i(9999, 9999)
var coda: Array = []
var scala_dist := 1.0
var ombre := 95.0
var scogli: Array = []             # [x, z, raggio] di ogni scoglio grande: serve a chi naviga

func carica() -> void:
	var m = G.mondo
	buf = FileAccess.get_file_as_bytes("res://assets/world/" + m.nome + "/flora.bin").to_float32_array()
	tab = m.dati.flora
	for s in tab:
		if not SPECIE.has(s): continue
		for v in tab[s].v:
			var k := Vector2i(int(v[0]), int(v[1]))
			if not indice.has(k): indice[k] = []
			indice[k].append([s, int(tab[s].o) + int(v[2]), int(v[3])])
	scogli.clear()
	for s in tab:
		if not s.begins_with("scoglia"): continue
		for i in int(tab[s].n): var p := (int(tab[s].o) + i) * 16; scogli.append([buf[p + 3], buf[p + 11], Vector2(buf[p], buf[p + 2]).length() * {"scogliaA": 11.0, "scogliaB": 4.2, "scogliaC": 10.0}[s]])
	for q in m.dati.get("guglie", []): scogli.append([float(q[0]), float(q[1]), float(q[2]) * 5.4])
	_lontani()
	_erba()

func _mm(me: Mesh, da: int, qu: int, vis: Vector2, ombra := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = qu; mm.buffer = buf.slice(da * 16, (da + qu) * 16)
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.set_instance_shader_parameter("vista", vis); add_child(i); return i

func _lontani() -> void:
	for g in [[SAGOME, "sagome"], [SAGOME2, "sagome2"]]:
		if not (g[0] as Array).any(func(x): return tab.has(x)) or not ResourceLoader.exists("res://assets/tex/%s_d.webp" % g[1]): continue
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/alberi/%s.json" % g[1]))
		for r in g[0].size():
			var s: String = g[0][r]
			if not tab.has(s): continue
			var q := QuadMesh.new(); q.size = Vector2(info[s][0] * 2.0, info[s][1]); q.center_offset = Vector3(0, info[s][1] * 0.5, 0)
			var mat := ShaderMaterial.new(); mat.shader = Mats.sh("sagoma"); mat.set_shader_parameter("tex", load("res://assets/tex/%s_d.webp" % g[1])); mat.set_shader_parameter("nor", load("res://assets/tex/%s_n.webp" % g[1])); mat.set_shader_parameter("riga", r); mat.set_shader_parameter("righe", g[0].size()); mat.set_shader_parameter("raggio", info[s][0]); q.material = mat
			for v in tab[s].l:
				var i := _mm(q, int(tab[s].o) + int(v[2]), int(v[3]), Vector2(d1, 99999), false); i.extra_cull_margin = 12.0; i.set_meta("sagoma", true)
	for s in ["scogliaA", "scogliaB", "scogliaC"]:
		if tab.has(s):
			for v in tab[s].l: _mm(Mats.maglia(SPECIE[s][0]), int(tab[s].o) + int(v[2]), int(v[3]), Vector2(0, 480))

func _crea(k: Vector2i) -> void:
	var r := []
	for e in indice.get(k, []):
		var sp: Array = SPECIE[e[0]]
		if sp[2] == -2: continue
		var albero: bool = sp[1] == 0 and sp[2] > 0
		var fine: float = (d1 if albero else float(sp[1]) * scala_dist)
		var roccia: bool = String(e[0]).begins_with("roccia"); var due: bool = String(e[0]) not in ["felce", "fungo", "tronco", "grano"]
		var primo: float = d0 if albero else (minf(d0 * 0.7, fine * 0.4) if not roccia else 45.0)
		var base: String = String(sp[0]).get_file()
		if due:
			var i := _mm(Mats.maglia(sp[0], base + "_0"), e[1], e[2], Vector2(0, primo), roccia); i.visibility_range_end = primo + 46.0; r.append(i)
			i = _mm(Mats.maglia(sp[0], base + "_1"), e[1], e[2], Vector2(primo, fine), roccia); i.visibility_range_end = fine + 46.0; r.append(i)
			if not roccia and ombre > 0.0: # le ombre usano sempre il modello semplificato
				i = _mm(Mats.maglia(sp[0], base + "_1"), e[1], e[2], Vector2(0, ombre)); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; i.visibility_range_end = ombre + 46.0; r.append(i)
		else:
			var i := _mm(Mats.maglia(sp[0]), e[1], e[2], Vector2(0, fine), e[0] == "tronco"); i.visibility_range_end = fine + 46.0; r.append(i)
	vicini[k] = r

func aggiorna(o: Vector3, subito := false) -> void:
	var m = G.mondo; var c := Vector2i(int(floor((o.x + m.meta) / 64)), int(floor((o.z + m.meta) / 64)))
	if c != centro:
		centro = c; var r := int(ceil((maxf(d1, 230 * scala_dist) + 32) / 64)); var tieni := {}; coda.clear()
		for a in range(-r, r + 1):
			for b in range(-r, r + 1):
				if Vector2(a, b).length() > r + 0.3: continue
				var k := c + Vector2i(a, b); tieni[k] = true
				if indice.has(k) and not vicini.has(k): coda.append(k)
		coda.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
		for k in vicini.keys():
			if not tieni.has(k):
				for x in vicini[k]: x.queue_free()
				vicini.erase(k)
		_corpi(c)
	var quanti := 9999 if subito else 1
	while coda.size() > 0 and quanti > 0: _crea(coda.pop_front()); quanti -= 1
	for t in tappeti:
		var s: float = t.lato; var p := Vector2(floor(o.x / s), floor(o.z / s))
		if t.ultimo != p or subito:
			t.ultimo = p; var i := 0
			for a in range(-t.r, t.r + 1):
				for b in range(-t.r, t.r + 1):
					var q: MultiMeshInstance3D = t.nodi[i]; i += 1; q.position = Vector3((p.x + a) * s, 0, (p.y + b) * s)
					var y: float = m.altezza(q.position.x + s * 0.5, q.position.z + s * 0.5); q.custom_aabb = AABB(Vector3(-1, y - 14, -1), Vector3(s + 2, 28, s + 2)); q.visible = y > -8

var mat_erba: Array = []
func pavimenti() -> void:
	## niente erba dentro le case dove si entra
	var l := []; if G.luoghi and G.mondo.nome == "brumaria": for k in G.luoghi.CASE: var n: Node3D = G.luoghi.nodi.get(k); if n: l.append(Vector4(n.global_position.x, n.global_position.z, cos(n.rotation.y), sin(n.rotation.y)))
	for m in mat_erba: m.set_shader_parameter("case_", l); m.set_shader_parameter("n_case", l.size())

func _erba() -> void:
	var m = G.mondo
	for t in tappeti:
		for x in t.nodi: x.queue_free()
	tappeti.clear(); mat_erba.clear()
	if qualita_erba <= 0.0: return
	var q := qualita_erba
	# [maglia, lato, raggio in tessere, densita' al m2, distanza da, a, altezza, fiori]
	for d in [["erba_0", 8.0, 3, 15.0 * minf(q, 1.2), 0.0, 25.0, 0.52, 0], ["erba_1", 16.0, 4, 3.2 * q, 22.0, 66.0, 0.55, 0], ["fiori_0", 16.0, 2, 2.0 * q, 0.0, 34.0, 0.62, 1]]:
		var mat := ShaderMaterial.new(); mat.shader = Mats.sh("erba"); mat_erba.append(mat)
		for x in [["altezze", m.tex_h], ["controllo", m.tex_ctrl], ["bioma", m.tex_bio], ["meta", m.meta], ["cella", m.cella], ["da", d[4]], ["a", d[5]], ["alto", d[6]], ["fiori", d[7]]]: mat.set_shader_parameter(x[0], x[1])
		var me: ArrayMesh = Mats.maglia("natura/erba", d[0]).duplicate(); var out := ArrayMesh.new()
		for i in me.get_surface_count():
			var a := me.surface_get_arrays(i); var nv: int = a[Mesh.ARRAY_VERTEX].size(); var cc := PackedColorArray(); cc.resize(nv); var nm: String = (me.surface_get_material(i) as Material).resource_name if me.surface_get_material(i) else ""
			cc.fill(Color(0, 0, 0) if i == 0 else (Color(1, 0, 0) if i == 1 else Color(1, 1, 0))); a[Mesh.ARRAY_COLOR] = cc; a[Mesh.ARRAY_TEX_UV] = null; a[Mesh.ARRAY_TANGENT] = null
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out.surface_set_material(i, mat)
		var s: float = d[1]; var cn := int(s * s * d[3]); var rg := RandomNumberGenerator.new(); rg.seed = 7; var mms := []
		for v in 2:
			var b := PackedFloat32Array(); b.resize(cn * 16)
			for i in cn:
				var an := rg.randf() * TAU; var ca := cos(an); var sa := sin(an); var p := i * 16
				b[p] = ca; b[p + 2] = sa; b[p + 3] = rg.randf() * s; b[p + 5] = 1; b[p + 8] = -sa; b[p + 10] = ca; b[p + 11] = rg.randf() * s; b[p + 12] = rg.randf(); b[p + 13] = rg.randf()
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = out; mm.instance_count = cn; mm.buffer = b; mms.append(mm)
		var tp := {"lato": s, "r": d[2], "nodi": [], "ultimo": Vector2(1e9, 0)}
		for i in (2 * d[2] + 1) * (2 * d[2] + 1):
			var g := MultiMeshInstance3D.new(); g.multimesh = mms[i % 2]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(g); tp.nodi.append(g)
		tappeti.append(tp)
	pavimenti()

func _forma(s: String, sc: float) -> Array:
	var sp: Array = SPECIE[s]; var q := maxf(snappedf(sc, 0.25), 0.25); var k := s + str(q)
	if forme.has(k): return forme[k]
	var f: Shape3D; var y := 0.0
	if sp[2] > 0:
		f = CylinderShape3D.new(); f.radius = sp[2] * q; f.height = 7.0; y = 3.0
	else:
		var me := Mats.maglia(sp[0], String(sp[0]).get_file() + ("_1" if s.begins_with("roccia") else "_0"))
		if sp[2] == -2:
			var fc := me.get_faces(); for i in fc.size(): fc[i] *= q
			f = ConcavePolygonShape3D.new(); f.set_faces(fc); f.backface_collision = true
		else:
			var c: ConvexPolygonShape3D = me.create_convex_shape(true, true); var pt := c.points; for i in pt.size(): pt[i] *= q
			f = ConvexPolygonShape3D.new(); f.points = pt
	forme[k] = [f, y]; return forme[k]

func _corpi(c: Vector2i) -> void:
	for k in corpi.keys():
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > 1: corpi[k].queue_free(); corpi.erase(k)
	for a in range(-1, 2):
		for b in range(-1, 2):
			var k := c + Vector2i(a, b)
			if corpi.has(k) or not indice.has(k): continue
			var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.set_meta("legno", true)
			for e in indice[k]:
				if SPECIE[e[0]][2] == 0: continue
				for i in range(e[1], e[1] + e[2]):
					var p := i * 16; var sc := Vector2(buf[p], buf[p + 2]).length(); var f := _forma(e[0], sc)
					var o := sb.create_shape_owner(sb); sb.shape_owner_add_shape(o, f[0]); sb.shape_owner_set_transform(o, Transform3D(Basis(Vector3.UP, atan2(buf[p + 2], buf[p])), Vector3(buf[p + 3], buf[p + 7] + f[1], buf[p + 11])))
			add_child(sb); corpi[k] = sb

func svuota_corpi() -> void:
	for c in corpi.values(): c.queue_free()
	corpi.clear()

func rifai() -> void:
	## dopo un cambio di qualita' grafica
	svuota(); await get_tree().process_frame; carica()

func svuota() -> void:
	for c in get_children(): c.queue_free()
	vicini.clear(); corpi.clear(); indice.clear(); tappeti.clear(); coda.clear(); centro = Vector2i(9999, 9999)
