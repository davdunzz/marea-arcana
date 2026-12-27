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
var celle := {}                   # quadro di 16 m -> {specie: [distanza, quali]}
var ricchi := {}                  # quadro di 16 m -> Array di nodi col modello ricco
var centro_r := Vector2i(9999, 9999)
var coda_r: Array = []
var indice := {}                  # Vector2i -> [[specie, inizio, quanti], ...]
var corpi := {}
var forme := {}
const OMBRA_ROCCE := 300.0         # fin dove le pareti di roccia fanno ombra, col modello piu' semplice
var d0 := 42.0                    # passaggio modello pieno -> semplificato
var d1 := 150.0                   # passaggio semplificato -> sagoma
var qualita_erba := 1.0
var fili := 12.0                  # fin dove ogni filo d'erba e' modellato per intero
var tappeti: Array = []
var centro := Vector2i(9999, 9999)
var coda: Array = []
var scala_dist := 1.0
var ombre := 95.0
var ricche := 80.0                # fin dove le pareti di roccia usano il modello ricco
var medie := 260.0                # e fin dove quello semplificato: piu' in la' bastano poche decine di triangoli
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
		for i in int(tab[s].n): var p := (int(tab[s].o) + i) * 16; scogli.append([buf[p + 3], buf[p + 11], Vector2(buf[p], buf[p + 8]).length() * {"scogliaA": 11.0, "scogliaB": 4.2, "scogliaC": 10.0}[s]])
	for q in m.dati.get("guglie", []): scogli.append([float(q[0]), float(q[1]), float(q[2]) * 5.4])
	_lontani()
	_erba()
	_prepara_forme()

func _mm(me: Mesh, da: int, qu: int, vis: Vector2, ombra := true, b := PackedFloat32Array()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = qu; mm.buffer = buf.slice(da * 16, (da + qu) * 16) if b.is_empty() else b
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if G.prova: i.set_meta("chi", me.surface_get_material(0).resource_name + " " + str(me.surface_get_array_index_len(0) / 3) if me is ArrayMesh else "sagoma")
	i.set_instance_shader_parameter("vista", vis); add_child(i); return i

func _lontani() -> void:
	for g in [[SAGOME, "sagome"], [SAGOME2, "sagome2"]]:
		if not (g[0] as Array).any(func(x): return tab.has(x)) or not ResourceLoader.exists("res://assets/hd/%s_d.webp" % g[1]): continue
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/alberi/%s.json" % g[1]))
		for r in g[0].size():
			var s: String = g[0][r]
			if not tab.has(s): continue
			var q := QuadMesh.new(); q.size = Vector2(info[s][0] * 2.0, info[s][1]); q.center_offset = Vector3(0, info[s][1] * 0.5, 0)
			var mat := ShaderMaterial.new(); mat.shader = Mats.sh("sagoma"); mat.set_shader_parameter("tex", load("res://assets/hd/%s_d.webp" % g[1])); mat.set_shader_parameter("nor", load("res://assets/hd/%s_n.webp" % g[1])); mat.set_shader_parameter("riga", r); mat.set_shader_parameter("righe", g[0].size()); mat.set_shader_parameter("raggio", info[s][0]); q.material = mat
			for v in tab[s].l:
				var i := _mm(q, int(tab[s].o) + int(v[2]), int(v[3]), Vector2(d1, 99999), false); i.extra_cull_margin = 12.0; i.set_meta("sagoma", true)
	for s in ["scogliaA", "scogliaB", "scogliaC"]:
		if tab.has(s):
			for v in tab[s].v:      # il modello di mezzo va a quadri di 64 m, cosi' quelli fuori portata non arrivano nemmeno alla scheda video
				var i := _mm(Mats.maglia(SPECIE[s][0], s + "_1"), int(tab[s].o) + int(v[2]), int(v[3]), Vector2(ricche, medie), false); i.visibility_range_end = medie + 60.0; i.set_meta("roccia", true)
				if ombre > 90.0: i = _mm(Mats.maglia("natura/scoglie_lontane", s + "_2"), int(tab[s].o) + int(v[2]), int(v[3]), Vector2(ricche, OMBRA_ROCCE)); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; i.visibility_range_end = OMBRA_ROCCE + 60.0; i.set_meta("roccia", true)
			for v in tab[s].l: _mm(Mats.maglia("natura/scoglie_lontane", s + "_2"), int(tab[s].o) + int(v[2]), int(v[3]), Vector2(medie, 1500), false).set_meta("roccia", true)

func _crea(k: Vector2i) -> void:
	var r := []
	for e in indice.get(k, []):
		var sp: Array = SPECIE[e[0]]
		if sp[2] == -2:           # pareti di roccia: qui il modello ricco, da vicino; l'ombra la fa quello semplificato
			var i := _mm(Mats.maglia(sp[0], String(e[0]) + "_0"), e[1], e[2], Vector2(0, ricche), false); i.visibility_range_end = ricche + 70.0; i.set_meta("roccia", true); r.append(i)
			if ombre > 0.0: i = _mm(Mats.maglia(sp[0], String(e[0]) + "_1"), e[1], e[2], Vector2(0, ricche)); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; i.visibility_range_end = ricche + 70.0; i.set_meta("roccia", true); r.append(i)
			continue
		var albero: bool = sp[1] == 0 and sp[2] > 0
		var fine: float = (d1 if albero else float(sp[1]) * scala_dist)
		var roccia: bool = String(e[0]).begins_with("roccia"); var due: bool = String(e[0]) not in ["fungo", "grano"]
		var primo: float = d0 if albero else (minf(d0 * 0.7, fine * 0.4) if not roccia else 45.0)
		if e[0] == "felce": primo = minf(d0 * 0.4, 18.0)
		elif e[0] == "tronco": primo = 26.0
		var base: String = String(sp[0]).get_file()
		if due:
			for x in range(e[1], e[1] + e[2]):      # il modello ricco si prepara a quadri di 16 m, e solo per quelli attorno a chi guarda
				var c := Vector2i(floori(buf[x * 16 + 3] / 16.0), floori(buf[x * 16 + 11] / 16.0)); if not celle.has(c): celle[c] = {}
				if not celle[c].has(e[0]): celle[c][e[0]] = [primo, PackedInt32Array()]
				celle[c][e[0]][1].append(x)
			var i := _mm(Mats.maglia(sp[0], base + "_1"), e[1], e[2], Vector2(primo, fine), roccia); i.visibility_range_end = fine + 46.0; r.append(i)
			if not roccia and ombre > 0.0 and e[0] != "felce": # le ombre usano sempre il modello semplificato
				var fo := ombre if albero else minf(ombre, 45.0); i = _mm(Mats.maglia(sp[0], base + "_1"), e[1], e[2], Vector2(0, fo)); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; i.visibility_range_end = fo + 46.0; r.append(i)
		else:
			var i := _mm(Mats.maglia(sp[0]), e[1], e[2], Vector2(0, fine), e[0] == "tronco"); i.visibility_range_end = fine + 46.0; r.append(i)
	vicini[k] = r; centro_r = Vector2i(9999, 9999)

func _ricca(c: Vector2i) -> void:
	var r := []
	for s in celle.get(c, {}):
		var e: Array = celle[c][s]; var b := PackedFloat32Array(); for x in e[1]: b.append_array(buf.slice(x * 16, x * 16 + 16))
		var i := _mm(Mats.maglia(SPECIE[s][0], String(SPECIE[s][0]).get_file() + "_0"), 0, e[1].size(), Vector2(0, e[0]), String(s).begins_with("roccia"), b); i.visibility_range_end = float(e[0]) + 21.0; r.append(i)
	ricchi[c] = r

func _ricchi(o: Vector3, subito: bool) -> void:
	var c := Vector2i(floori(o.x / 16.0), floori(o.z / 16.0))
	if c != centro_r:
		centro_r = c; coda_r.clear(); var r := int(ceil((maxf(d0, 45.0) + 18.0) / 16.0))
		for a in range(-r, r + 1):
			for b in range(-r, r + 1):
				var k := c + Vector2i(a, b); if Vector2(a, b).length() <= r + 0.3 and celle.has(k) and not ricchi.has(k): coda_r.append(k)
		coda_r.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
		for k in ricchi.keys(): if Vector2(k - c).length() > r + 2.0: _via_ricca(k)
	var quanti := 9999 if subito else 2
	while coda_r.size() > 0 and quanti > 0: _ricca(coda_r.pop_front()); quanti -= 1
func _via_ricca(k: Vector2i) -> void:
	for x in ricchi[k]: x.queue_free()
	ricchi.erase(k)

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
				var u := Vector2i(int(k.x * 64 - m.meta) / 16, int(k.y * 64 - m.meta) / 16)
				for i in 16: var q := u + Vector2i(i % 4, i / 4); celle.erase(q); if ricchi.has(q): _via_ricca(q)
		_corpi(c, subito)
	elif not coda_c.is_empty(): _corpo(coda_c.pop_front())
	var quanti := 9999 if subito else 1
	while coda.size() > 0 and quanti > 0: _crea(coda.pop_front()); quanti -= 1
	_ricchi(o, subito)
	for t in tappeti:
		var s: float = t.lato; var p := Vector2i(floori(o.x / s), floori(o.z / s))
		if t.ultimo == p and not subito: continue
		t.ultimo = p; var n: int = 2 * int(t.r) + 1
		for a in range(-t.r, t.r + 1):
			for b in range(-t.r, t.r + 1):      # ogni tessera del mondo ha il suo posto fisso: camminando cambiano solo quelle nuove
				var w := Vector2i(p.x + a, p.y + b); var i := posmod(w.x, n) * n + posmod(w.y, n)
				if t.chi[i] == w and not subito: continue
				t.chi[i] = w; var q: MultiMeshInstance3D = t.nodi[i]; q.position = Vector3(w.x * s, 0, w.y * s)
				var y: float = m.altezza(q.position.x + s * 0.5, q.position.z + s * 0.5); q.visible = y > -8 and (t.lido or _cresce(q.position.x, q.position.z, s, t.fiori))
				if t.lido:      # solo dove c'e' una riva
					q.visible = y > -5.5 and y < 3.8
					for e in [Vector2(0, 0), Vector2(s, 0), Vector2(0, s), Vector2(s, s)]: var z: float = m.altezza(q.position.x + e.x, q.position.z + e.y); if z > -5.5 and z < 3.8: q.visible = true
				if q.visible: q.multimesh = t.mm[posmod(w.x * 3 + w.y * 5 + w.x * w.y, t.mm.size())]; q.custom_aabb = AABB(Vector3(-1, y - 14, -1), Vector3(s + 2, 28, s + 2))

var _verde: PackedByteArray; var _verde_n := 0
func _semina() -> void:
	## quanta erba c'e' in ogni quadro di terreno (dalla mappa dei suoli rimpicciolita): dove non ce n'e' la scheda video non lavora
	_verde_n = 0; var im: Image = G.mondo.img_ctrl.duplicate(); if im.is_compressed() or im.get_format() != Image.FORMAT_RGBA8: return
	im.clear_mipmaps(); var n := im.get_width() / 2; im.crop(n * 2, n * 2); im.shrink_x2()
	_verde = im.get_data(); _verde_n = n
func _cresce(x: float, z: float, s: float, fiori: bool) -> bool:
	if _verde_n == 0: return true
	var k: float = _verde_n / (2.0 * G.mondo.meta); var x0: float = x + G.mondo.meta; var z0: float = z + G.mondo.meta
	for j in range(maxi(int((z0 - 1.5) * k), 0), mini(int((z0 + s + 1.5) * k) + 1, _verde_n)):
		for i in range(maxi(int((x0 - 1.5) * k), 0), mini(int((x0 + s + 1.5) * k) + 1, _verde_n)):
			var p := (j * _verde_n + i) * 4; if _verde[p + 3] > 3 or fiori and _verde[p + 2] > 40: return true
	return false

var mat_erba: Array = []
func pavimenti() -> void:
	## niente erba dentro le case dove si entra
	var l := []; if G.luoghi and G.mondo.nome == "brumaria": for k in G.luoghi.CASE: var n: Node3D = G.luoghi.nodi.get(k); if n: l.append(Vector4(n.global_position.x, n.global_position.z, cos(n.rotation.y), sin(n.rotation.y)))
	for m in mat_erba: m.set_shader_parameter("case_", l); m.set_shader_parameter("n_case", l.size())

func _erba() -> void:
	var m = G.mondo
	for t in tappeti:
		for x in t.nodi: x.queue_free()
	tappeti.clear(); mat_erba.clear(); _semina()
	if qualita_erba <= 0.0: return
	var q := qualita_erba
	# [maglia, lato, raggio in tessere, densita' al m2, distanza da, a, scala, shader]
	for d in [["erba_0", 4.0, 4, 13.0 * minf(q, 1.3), 0.0, fili, 1.3, "erba"], ["erba_1", 8.0, 5, 9.0 * q, fili - 2.0, 35.0, 1.35, "erba"], ["erba_2", 20.0, 5, 2.4 * q, 32.0, 100.0, 1.40, "erba"], ["fiori_0", 12.0, 3, 3.0 * q, 0.0, 36.0, 1.15, "piantine"],
			["lido_sasso", 8.0, 3, 2.2 * minf(q, 1.2), 0.0, 25.0, 1.0, "lido", 0], ["lido_conchiglia", 8.0, 3, 0.5 * minf(q, 1.2), 0.0, 21.0, 1.0, "lido", 1], ["lido_alga", 8.0, 3, 0.55 * minf(q, 1.2), 0.0, 25.0, 1.0, "lido", 2], ["lido_legno", 8.0, 3, 0.32 * minf(q, 1.2), 0.0, 25.0, 1.0, "lido", 3]]:
		if q < 0.4 and (d[0] == "erba_2" or d[7] == "lido"): continue
		var mat := ShaderMaterial.new(); mat.shader = Mats.sh(d[7]); mat_erba.append(mat)
		for x in [["altezze", m.tex_h], ["controllo", m.tex_ctrl], ["bioma", m.tex_bio], ["meta", m.meta], ["cella", m.cella], ["da", d[4]], ["a", d[5]], ["alto", d[6]]]: mat.set_shader_parameter(x[0], x[1])
		if d[7] == "erba": mat.set_shader_parameter("filo", Mats._tx("filo_d")); mat.set_shader_parameter("ombra_bosco", 1.0 if ombre <= 0.0 else 0.0)
		elif d[7] == "lido": mat.set_shader_parameter("tipo", d[8])
		else: mat.set_shader_parameter("tex", Mats._tx("piantine_d")); mat.set_shader_parameter("nor", Mats._tx("piantine_n"))
		if d[7] == "erba" and G.mondo.nome == "brumaria": mat.set_shader_parameter("prato", Vector4(-800, -1330, 74, 0.42))      # il prato di Astralba e' rasato
		var out: ArrayMesh = Mats.nuda("natura/lido" if d[7] == "lido" else "natura/erba", d[0]).duplicate(); for i in out.get_surface_count(): out.surface_set_material(i, mat)
		var s: float = d[1]; var nx := maxi(2, int(round(s * sqrt(float(d[3]))))); var cn := nx * nx; var rg := RandomNumberGenerator.new(); rg.seed = 7; var mms := []
		for v in 6:
			var b := PackedFloat32Array(); b.resize(cn * 16)
			for i in cn:
				var an := rg.randf() * TAU; var ca := cos(an); var sa := sin(an); var p := i * 16
				b[p] = ca; b[p + 2] = sa; b[p + 3] = (i % nx + rg.randf()) / nx * s; b[p + 5] = 1; b[p + 8] = -sa; b[p + 10] = ca; b[p + 11] = (i / nx + rg.randf()) / nx * s; b[p + 12] = rg.randf(); b[p + 13] = rg.randf()
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = out; mm.instance_count = cn; mm.buffer = b; mms.append(mm)
		var tp := {"lato": s, "r": d[2], "nodi": [], "chi": [], "mm": mms, "ultimo": Vector2i(1 << 30, 0), "lido": d[7] == "lido", "fiori": d[7] == "piantine"}; var mezza := s * 0.9
		for i in (2 * d[2] + 1) * (2 * d[2] + 1):
			var g := MultiMeshInstance3D.new(); g.multimesh = mms[0]; g.visible = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			g.visibility_range_end = float(d[5]) + mezza + 1.0; g.visibility_range_begin = maxf(float(d[4]) - 6.0 - mezza, 0.0) if d[4] > 0.0 else 0.0; add_child(g); tp.nodi.append(g); tp.chi.append(Vector2i(1 << 30, 0))
		tappeti.append(tp)
	pavimenti()

var basi := {}                    # specie -> punti della sua forma, in scala 1
func _forma(s: String, sc: float) -> Array:
	var sp: Array = SPECIE[s]; var q := maxf(snappedf(sc, 0.25 if sp[2] != -2 else 0.1), 0.25); var k := s + str(q)
	if forme.has(k): return forme[k]
	var f: Shape3D; var y := 0.0
	if sp[2] > 0:
		f = CylinderShape3D.new(); f.radius = sp[2] * q; f.height = 7.0; y = 3.0
	else:
		if not basi.has(s): var me := Mats.maglia(sp[0], String(sp[0]).get_file() + "_1"); basi[s] = me.get_faces() if sp[2] == -2 else (me.create_convex_shape(true, true) as ConvexPolygonShape3D).points
		var pt: PackedVector3Array = Transform3D(Basis.from_scale(Vector3.ONE * q), Vector3.ZERO) * (basi[s] as PackedVector3Array)
		if sp[2] == -2: f = ConcavePolygonShape3D.new(); f.set_faces(pt); f.backface_collision = true
		else: f = ConvexPolygonShape3D.new(); f.points = pt
	forme[k] = [f, y]; return forme[k]
func _prepara_forme() -> void:
	## le forme di rocce e scogliere si costruiscono tutte durante il caricamento: farlo camminando dava uno scatto a ogni quadro nuovo
	var prima := forme.size()
	for s in tab: if SPECIE.has(s) and SPECIE[s][2] < 0: for i in range(int(tab[s].o), int(tab[s].o) + int(tab[s].n)): _forma(s, Vector2(buf[i * 16], buf[i * 16 + 8]).length())
	if forme.size() == prima: return
	var sb := StaticBody3D.new(); sb.collision_layer = 0; sb.collision_mask = 0
	for k in forme: var o := sb.create_shape_owner(sb); sb.shape_owner_add_shape(o, forme[k][0])
	add_child(sb); sb.global_position = Vector3(0, -4000, 0); sb.queue_free()

var coda_c: Array = []
func _corpi(c: Vector2i, subito := false) -> void:
	for k in corpi.keys():
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > 1: corpi[k].queue_free(); corpi.erase(k)
	coda_c.clear()
	for a in range(-1, 2):
		for b in range(-1, 2):
			var k := c + Vector2i(a, b); if corpi.has(k) or not indice.has(k): continue
			if subito or k == c: _corpo(k)
			else: coda_c.append(k)      # gli altri uno per fotogramma: sono lontani almeno un quadro
func _corpo(k: Vector2i) -> void:
	if corpi.has(k): return
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.set_meta("legno", true)
	for e in indice[k]:
		if SPECIE[e[0]][2] == 0: continue
		for i in range(e[1], e[1] + e[2]):
			var p := i * 16; var ba := Basis(Vector3(buf[p], buf[p + 4], buf[p + 8]), Vector3(buf[p + 1], buf[p + 5], buf[p + 9]), Vector3(buf[p + 2], buf[p + 6], buf[p + 10])); var f := _forma(e[0], ba.x.length())
			var o := sb.create_shape_owner(sb); sb.shape_owner_add_shape(o, f[0]); sb.shape_owner_set_transform(o, Transform3D(ba.orthonormalized(), Vector3(buf[p + 3], buf[p + 7] + f[1], buf[p + 11])))
	add_child(sb); corpi[k] = sb

func svuota_corpi() -> void:
	for c in corpi.values(): c.queue_free()
	corpi.clear(); coda_c.clear()

func rifai() -> void:
	## dopo un cambio di qualita' grafica
	svuota(); await get_tree().process_frame; carica()

func svuota() -> void:
	for c in get_children(): c.queue_free()
	vicini.clear(); celle.clear(); ricchi.clear(); coda_r.clear(); corpi.clear(); coda_c.clear(); indice.clear(); tappeti.clear(); coda.clear(); centro = Vector2i(9999, 9999); centro_r = centro
