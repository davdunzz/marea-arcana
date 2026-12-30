extends Node3D
## La vita piccola dei paesi: erbacce ai piedi di muri e recinti, panni, bandierine e lumini tesi da una casa all'altra, fumo dai comignoli.
## Pochi disegni a blocchi di 48 metri e un seme fisso: e' uguale per tutti e non si paga quello che non si vede.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Paesi = preload("res://game/paesi.gd")
const LATO := 48.0
const MURO := 0.47                 # dal pieno di una casa alla faccia di fuori dei suoi muri
# la bocca del comignolo di ogni casa
const CAMINI := {"casa1": Vector3(1.03, 7.95, 1.76), "casa1a": Vector3(-1.01, 7.95, 1.76), "casa1b": Vector3(1.03, 7.95, 1.76), "casa2": Vector3(1.03, 10.95, -1.76), "casa3": Vector3(-0.67, 9.75, -1.32), "casa4": Vector3(1.03, 10.95, -1.32), "casa5": Vector3(-1.01, 10.95, -2.2), "casa6": Vector3(0.69, 6.95, -1.76), "casa7": Vector3(1.03, 13.95, 1.76), "casa8": Vector3(-0.67, 13.1, -1.76), "casa9": Vector3(1.03, 7.95, 2.64), "taverna": Vector3(-1.35, 9.15, 2.64), "bottega": Vector3(1.03, 7.95, 1.76)}
const PANNI := [Color(0.86, 0.84, 0.78), Color(0.80, 0.78, 0.72), Color(0.42, 0.50, 0.62), Color(0.62, 0.30, 0.22), Color(0.72, 0.62, 0.40), Color(0.36, 0.44, 0.34), Color(0.88, 0.86, 0.82)]
const FESTE := {"portolume": [Color(0.70, 0.12, 0.10), Color(0.90, 0.88, 0.80), Color(0.10, 0.22, 0.46)], "colledoro": [Color(0.84, 0.56, 0.10), Color(0.56, 0.14, 0.10), Color(0.88, 0.82, 0.62)], "borgosalice": [Color(0.36, 0.20, 0.52), Color(0.16, 0.42, 0.44), Color(0.84, 0.74, 0.44)], "retequieta": [Color(0.12, 0.34, 0.52), Color(0.90, 0.88, 0.82), Color(0.76, 0.40, 0.16)], "ventolana": [Color(0.86, 0.62, 0.16), Color(0.90, 0.88, 0.80), Color(0.22, 0.44, 0.52)], "cenerbosco": [Color(0.20, 0.36, 0.18), Color(0.60, 0.36, 0.14), Color(0.82, 0.76, 0.56)], "ultimalba": [Color(0.78, 0.30, 0.20), Color(0.92, 0.74, 0.40), Color(0.26, 0.30, 0.50)]}
const LUMINI := [Color(1.0, 0.62, 0.26), Color(1.0, 0.56, 0.20), Color(1.0, 0.70, 0.34)]
const LUMINI_MAGHI := [Color(1.0, 0.62, 0.26), Color(0.36, 0.72, 1.0), Color(0.66, 0.42, 1.0), Color(0.36, 0.92, 0.66)]
var rng := RandomNumberGenerator.new()
var fumo_m: ShaderMaterial
var quote := {}                    # il terreno piu' basso e piu' alto di ogni blocco di erbacce
var erbacce := 0; var fili := 0; var fumi := 0; var dove := []      # quanti ce ne sono, e i fili uno per uno (per le prove)

func prepara(L: Node3D) -> void:
	rng.seed = 4177; var case_ := []; var ciuffi := [{}, {}, {}]      # fili d'erba, piantine con le foglie, sassi
	for n in L.get_children():
		if not n is Node3D: continue
		if n.has_meta("casa") or n.has_meta("muri"):
			var che := String(n.get_meta("che", n.scene_file_path.get_file().get_basename())); var q: Array = Paesi.PIENI.get(che, Paesi.PIENI.get(che.trim_suffix("a").trim_suffix("b"), []))
			if not q.is_empty() and q[0] > 0.0: case_.append([n, che, q]); _ai_muri(ciuffi, n, che, q)
		elif n.has_meta("cosa"): _accanto(ciuffi, n, String(n.get_meta("cosa")))
	_strade(ciuffi); _erbacce(ciuffi); _tesi(L, case_); _fumi(case_)

func _blocco(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / LATO), floori(p.z / LATO))
func _ciuffo(dd: Array, p: Vector3, s: float, che := -1) -> void:
	var y := G.alt(p.x, p.z); if y < 0.4 or G.mondo.bioma(p.x, p.z).b > 0.35: return      # ne' in acqua ne' sulla neve
	var k := _blocco(p); var d: Dictionary = dd[che if che >= 0 else 1 if rng.randf() < 0.30 else 0]; if not d.has(k): d[k] = PackedFloat32Array()
	if not quote.has(k): quote[k] = Vector2(y, y)
	quote[k] = Vector2(minf(quote[k].x, y), maxf(quote[k].y, y))
	var a := rng.randf() * TAU; var c := cos(a) * s; var e := sin(a) * s; var o := Vector3((k.x + 0.5) * LATO, 0, (k.y + 0.5) * LATO); d[k].append_array([c, 0.0, e, p.x - o.x, 0.0, s, 0.0, 0.0, -e, 0.0, c, p.z - o.z, rng.randf(), rng.randf(), 0.0, 0.0]); erbacce += 1
func _ai_muri(d: Array, n: Node3D, che: String, q: Array) -> void:
	var x: float = q[0] + MURO; var z: float = q[1] + MURO; var po: float = Paesi.PORTE.get(che, [0.0, 0.0])[0]
	for l in [[Vector3(-x, 0, z), Vector3(x, 0, z), Vector3.BACK], [Vector3(x, 0, z), Vector3(x, 0, -z), Vector3.RIGHT], [Vector3(x, 0, -z), Vector3(-x, 0, -z), Vector3.FORWARD], [Vector3(-x, 0, -z), Vector3(-x, 0, z), Vector3.LEFT]]:
		var lungo: float = l[0].distance_to(l[1]); var t := rng.randf_range(0.0, 0.8)
		while t < lungo:
			var p: Vector3 = l[0].lerp(l[1], t / lungo) + l[2] * (0.08 + rng.randf() * rng.randf() * 0.42); t += rng.randf_range(0.10, 0.34) if rng.randf() < 0.90 else rng.randf_range(0.8, 2.2)
			if l[2] == Vector3.BACK and absf(p.x - po) < 1.05: continue
			_ciuffo(d, n.transform * p, rng.randf_range(0.62, 1.15) * (1.0 if rng.randf() < 0.82 else 1.5))
func _accanto(d: Array, n: Node3D, cosa: String) -> void:
	if cosa == "recinto":
		for i in 4: if rng.randf() < 0.75: _ciuffo(d, n.transform * Vector3(rng.randf_range(-1.15, 1.15), 0, rng.randf_range(-0.12, 0.12)), rng.randf_range(0.7, 1.35))
	elif cosa in ["barile", "barile2", "barile3", "cassa", "cassa2", "cassa3", "panca", "vaso2", "sacchi", "carretto", "stenditoio", "lampione", "pozzo", "fieno"]:
		var r: float = {"carretto": 0.8, "pozzo": 1.15, "stenditoio": 1.2, "panca": 0.6, "lampione": 0.2}.get(cosa, 0.42)
		for g in 3: if rng.randf() < 0.42: var a := rng.randf() * TAU; _ciuffo(d, n.position + Vector3(cos(a), 0, sin(a)) * r * n.scale.x, rng.randf_range(0.4, 0.85))

func _strade(d: Array) -> void:
	## le strade di terra: sassi sui bordi, erba in mezzo ai solchi. E la mappa di quanto si e' lontani dal centro, per i solchi veri e propri
	var l := []; for s in G.mondo.dati.get("strade", []): l.append([s, 2.3])
	if G.mondo.nome == "brumaria":
		var D: Dictionary = Paesi.leggi(); for k in D: for v in D[k].vie + ([[D[k].strada[0], D[k].strada[1], "terra"]] if D[k].has("strada") else []): if v[2] == "terra": l.append([v[0], float(v[1]) * 0.5])
	G.mondo.solchi(l.map(func(e): return e[0])); var ru := FastNoiseLite.new(); ru.seed = 9; ru.frequency = 0.05; var n := 0
	for e in l:
		n += 1; var fatto := 0.0
		for i in e[0].size() - 1:
			var a := Vector2(e[0][i][0], e[0][i][1]); var b := Vector2(e[0][i + 1][0], e[0][i + 1][1]); var lungo := a.distance_to(b); if lungo < 0.01: continue
			var u := (b - a) / lungo; var la := Vector2(-u.y, u.x); var t := 0.0
			while t < lungo:
				var x := rng.randf(); var q := a + u * t; t += rng.randf_range(0.18, 0.55); var c: Color = G.mondo._px(G.mondo.img_ctrl, q.x, q.y); if c.g > 0.3 or c.r < 0.4: continue
				if x < 0.34 and ru.get_noise_2d(fatto + t, n * 37.0) > -0.08: q += la * rng.randf_range(-0.24, 0.24); _ciuffo(d, Vector3(q.x, 0, q.y), rng.randf_range(0.5, 1.0), 0 if rng.randf() < 0.86 else 1)
				elif x < 0.78: q += la * (e[1] + rng.randf_range(-0.7, 0.5)) * (1.0 if rng.randf() < 0.5 else -1.0); _ciuffo(d, Vector3(q.x, 0, q.y), rng.randf_range(0.9, 2.3), 2)
				elif x < 0.86: q += la * rng.randf_range(-1.6, 1.6); _ciuffo(d, Vector3(q.x, 0, q.y), rng.randf_range(0.6, 1.2), 2)
			fatto += lungo
func _erbacce(dd: Array) -> void:
	var m = G.mondo; if not Mats.nuda("natura/erba", "erba_1"): return
	for t in 3:
		var mat := ShaderMaterial.new(); mat.shader = Mats.sh(["erba", "piantine", "lido"][t]); for x in [["altezze", m.tex_h], ["controllo", m.tex_ctrl], ["bioma", m.tex_bio], ["meta", m.meta], ["cella", m.cella], ["da", 0.0], ["a", 46.0], ["alto", 1.0], ["fissa", 1.0]]: mat.set_shader_parameter(x[0], x[1])
		if t == 0: mat.set_shader_parameter("filo", Mats._tx("filo_d"))
		elif t == 1: mat.set_shader_parameter("tex", Mats._tx("piantine_d")); mat.set_shader_parameter("nor", Mats._tx("piantine_n"))
		var me: ArrayMesh = Mats.nuda("natura/lido" if t == 2 else "natura/erba", ["erba_1", "fiori_0", "lido_sasso"][t]).duplicate(); me.surface_set_material(0, mat); var d: Dictionary = dd[t]
		for k in d:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.custom_aabb = AABB(Vector3(-LATO * 0.5, quote[k].x - 0.5, -LATO * 0.5), Vector3(LATO, quote[k].y - quote[k].x + 2.0, LATO)); mm.instance_count = d[k].size() / 16; mm.buffer = d[k]
			_metti(mm, k, 46.0 + LATO * 0.72).layers = 1 << 17
func _metti(me: Resource, k: Vector2i, fino: float) -> GeometryInstance3D:
	var i: GeometryInstance3D
	if me is MultiMesh: i = MultiMeshInstance3D.new(); i.multimesh = me
	else: i = MeshInstance3D.new(); i.mesh = me
	i.position = Vector3((k.x + 0.5) * LATO, 0, (k.y + 0.5) * LATO); i.visibility_range_end = fino; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(i); return i

# --- tesi da una casa all'altra, e da un lampione all'altro attorno alle piazze
func _tesi(L: Node3D, case_: Array) -> void:
	var D: Dictionary = Paesi.leggi() if G.mondo.nome == "brumaria" else {}; var pezzi := {}; var ap := []      # dove si lega una corda: [nodo, alto da terra (0: in alto sul muro), mezza x, mezza z, quante ne regge]
	for c in case_: if c[2][2] >= 5.5 and c[2][2] < 10.0 and c[1] != "chiesa": ap.append([c[0], 0.0, c[2][0] + MURO, c[2][1] + MURO, 2])
	for n in L.get_children(): if n is Node3D and String(n.get_meta("cosa", "")) == "lampione": ap.append([n, 3.02, 0.06, 0.06, 3])
	for k in D:
		var ce := Vector2(D[k].centro[0], D[k].centro[1]); var qui := ap.filter(func(e): return Vector2(e[0].position.x - ce.x, e[0].position.z - ce.y).length() < 190.0); var muri := case_.filter(func(e): return Vector2(e[0].position.x - ce.x, e[0].position.z - ce.y).length() < 200.0)
		var coppie := []; var fatti := []; var regge := {}; for e in qui: regge[e[0]] = e[4]
		for i in qui.size(): for j in range(i + 1, qui.size()):
			var a: Node3D = qui[i][0]; var b: Node3D = qui[j][0]; var v := Vector3(b.position.x - a.position.x, 0, b.position.z - a.position.z); var dist := v.length(); if dist < 6.0 or dist > 23.0 or absf(a.position.y - b.position.y) > 2.2: continue
			v /= dist; var ea := _fin(a, v, qui[i]); var vuoto := dist - ea - _fin(b, -v, qui[j]); if vuoto < 4.4 or vuoto > 14.5: continue
			var m := a.position + v * (ea + vuoto * 0.5); var r := Vector2(m.x - ce.x, m.z - ce.y).length(); if r > 46.0 and (qui[i][1] > 0.0 or qui[j][1] > 0.0): continue      # coi lampioni solo in piazza
			coppie.append([r * 0.5 + rng.randf() * 40.0, qui[i], qui[j], v, ea, vuoto, m, r])
		coppie.sort_custom(func(x, y): return x[0] < y[0]); var in_piazza := 0; var in_via := 0
		for c in coppie:
			var piazza: bool = c[7] < 46.0; if regge[c[1][0]] <= 0 or regge[c[2][0]] <= 0 or (in_piazza >= 15 if piazza else in_via >= 22) or rng.randf() > (0.85 if piazza else 0.5): continue
			var a: Node3D = c[1][0]; var b: Node3D = c[2][0]; var v: Vector3 = c[3]; var m: Vector3 = c[6]; var ct: Color = G.mondo._px(G.mondo.img_ctrl, m.x, m.z); if ct.r < 0.30 and ct.g < 0.30: continue      # solo sopra una strada o una piazza
			var p: Vector3 = a.position + v * (c[4] - 0.05); var q: Vector3 = p + v * (c[5] + 0.1); var p2 := Vector2(p.x, p.z); var q2 := Vector2(q.x, q.z)
			if fatti.any(func(f): return f[2].distance_to(m) < 3.4 or Geometry2D.segment_intersects_segment(p2, q2, f[0], f[1]) != null) or muri.any(func(w): return w[0] != a and w[0] != b and _taglia(w, p, q)): continue
			fatti.append([p2, q2, m]); regge[a] -= 1; regge[b] -= 1; if piazza: in_piazza += 1
			else: in_via += 1
			p.y = a.position.y + (c[1][1] if c[1][1] > 0.0 else rng.randf_range(4.7, 5.35)); q.y = b.position.y + (c[2][1] if c[2][1] > 0.0 else rng.randf_range(4.7, 5.35)); var z := _blocco(m); if not pezzi.has(z): pezzi[z] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
			var u := rng.randf(); _filo(pezzi[z], p, q, Vector3((z.x + 0.5) * LATO, 0, (z.y + 0.5) * LATO), ("lumi" if u < 0.64 else "feste") if piazza else ("lumi" if u < 0.34 else "feste" if u < 0.50 else "panni"), k); fili += 1; dove.append([k, (p + q) * 0.5, v, c[7]])
	var mat := ShaderMaterial.new(); mat.shader = Mats.sh("teso")
	for k in pezzi:
		var e: Array = pezzi[k]; var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = e[0]; ar[Mesh.ARRAY_NORMAL] = e[1]; ar[Mesh.ARRAY_COLOR] = e[2]; ar[Mesh.ARRAY_TEX_UV2] = e[3]; ar[Mesh.ARRAY_INDEX] = e[4]
		var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); me.surface_set_material(0, mat); _metti(me, k, 150.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
func _fin(n: Node3D, v: Vector3, e: Array) -> float:
	## dal centro della casa al suo muro, andando verso v
	var l := n.global_basis.orthonormalized().inverse() * v; return minf(e[2] / maxf(absf(l.x), 0.001), e[3] / maxf(absf(l.z), 0.001))
func _taglia(w: Array, p: Vector3, q: Vector3) -> bool:
	## la corda passerebbe dentro questa casa?
	if Vector2(w[0].position.x - (p.x + q.x) * 0.5, w[0].position.z - (p.z + q.z) * 0.5).length() > 18.0: return false
	var t: Transform3D = w[0].transform.affine_inverse(); var a := t * p; var b := t * q; for i in 9: var c := a.lerp(b, i / 8.0); if absf(c.x) < w[2][0] + MURO + 0.35 and absf(c.z) < w[2][1] + MURO + 0.35: return true
	return false
func _filo(e: Array, p: Vector3, q: Vector3, o: Vector3, che: String, paese: String) -> void:
	var lungo := p.distance_to(q); var v := (q - p) / lungo; var la := v.cross(Vector3.UP).normalized(); var cala := lungo * 0.045 + 0.12; p -= o; q -= o
	var su := func(t: float) -> Vector3: return p.lerp(q, t) - Vector3(0, 4.0 * t * (1.0 - t) * cala, 0)
	var libera := func(t: float) -> float: return 4.0 * t * (1.0 - t)
	for i in 13:      # la corda: tre facce, e i segmenti seguono la pancia
		var t := i / 12.0; var c: Vector3 = su.call(t); var b0: int = e[0].size()
		for f in 3: var g := f * TAU / 3.0; var n := la * cos(g) + Vector3.UP * sin(g); e[0].append(c + n * 0.013); e[1].append(n); e[2].append(Color(0.30, 0.25, 0.18, 0.0)); e[3].append(Vector2(0, libera.call(t)))
		if i > 0: for f in 3: var g := (f + 1) % 3; e[4].append_array([b0 - 3 + f, b0 + f, b0 + g, b0 - 3 + f, b0 + g, b0 - 3 + g])
	if che == "lumi":
		var pal: Array = LUMINI_MAGHI if paese == "borgosalice" else LUMINI; var n := int(lungo / 0.62)
		for i in range(1, n): var t := float(i) / n; _lumino(e, su.call(t) - Vector3(0, 0.10, 0), pal[rng.randi() % pal.size()], libera.call(t))
	elif che == "feste":
		var pal: Array = FESTE.get(paese, FESTE.colledoro); var n := int(lungo / 0.46)
		for i in range(1, n):
			var t := float(i) / n; var c: Vector3 = su.call(t); var b0: int = e[0].size(); var col: Color = pal[i % pal.size()]
			for w in [c - v * 0.17, c + v * 0.17, c - Vector3(0, 0.40, 0)]: e[0].append(w); e[1].append(la); e[2].append(Color(col, 0.85 if w.y < c.y - 0.2 else 0.0)); e[3].append(Vector2(0, libera.call(t)))
			e[4].append_array([b0, b0 + 1, b0 + 2])
	else:
		var x := rng.randf_range(0.5, 1.1)
		while x < lungo - 1.0:
			var lar := rng.randf_range(0.42, 0.98); var alto := rng.randf_range(0.55, 1.15); var col: Color = PANNI[rng.randi() % PANNI.size()] * rng.randf_range(0.86, 1.06); var b0: int = e[0].size()
			for r in 4: for s in 3: var t := (x + lar * s / 2.0) / lungo; e[0].append(su.call(t) - Vector3(0, alto * r / 3.0, 0) + la * sin(s * 2.4 + x) * 0.03 * r); e[1].append(la); e[2].append(Color(col, r / 3.0)); e[3].append(Vector2(0, libera.call(t)))
			for r in 3: for s in 2: var a := b0 + r * 3 + s; e[4].append_array([a, a + 1, a + 4, a, a + 4, a + 3])
			x += lar + rng.randf_range(0.10, 0.55)
func _lumino(e: Array, c: Vector3, col: Color, li: float) -> void:
	var b0: int = e[0].size(); for n in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]: e[0].append(c + n * (0.075 if n.y != 0.0 else 0.055)); e[1].append(n); e[2].append(Color(col, 0.0)); e[3].append(Vector2(1, li))
	for f in [[0, 2, 5], [0, 5, 3], [0, 3, 4], [0, 4, 2], [1, 5, 2], [1, 3, 5], [1, 4, 3], [1, 2, 4]]: e[4].append_array([b0 + f[0], b0 + f[1], b0 + f[2]])

func _fumi(case_: Array) -> void:
	var l := []; for c in case_: if CAMINI.has(c[1]) and (c[1] == "taverna" or rng.randf() < 0.5): l.append(c)
	if l.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); mm.instance_count = l.size(); fumi = l.size()
	(mm.mesh as QuadMesh).subdivide_depth = 7
	for i in l.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, l[i][0].transform * CAMINI[l[i][1]])); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 0))
	fumo_m = ShaderMaterial.new(); fumo_m.shader = Mats.sh("comignolo"); fumo_m.set_shader_parameter("rumore", load("res://assets/tex/rumore.png")); fumo_m.render_priority = 1
	var nodo := MultiMeshInstance3D.new(); nodo.multimesh = mm; nodo.material_override = fumo_m; nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; nodo.custom_aabb = AABB(Vector3(-4000, -200, -4000), Vector3(8000, 900, 8000)); nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(nodo)
func passo(ora: float) -> void:
	## si cucina la mattina e la sera: a mezzogiorno i camini fumano meno, di notte covano
	if fumo_m: fumo_m.set_shader_parameter("forza", 0.55 + 0.45 * maxf(exp(-pow((ora - 7.5) / 1.8, 2.0)), exp(-pow((ora - 19.0) / 2.2, 2.0))))
