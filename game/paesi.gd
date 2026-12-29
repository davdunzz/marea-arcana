extends RefCounted
## I paesi grandi. Li disegna tools/hd/paesi.py (assets/dati/paesi.json); qui si costruiscono, si lastricano le strade, si sgombera il bosco
## e si mettono i volumi nascosti: quello che sta dietro una casa la scheda video non lo disegna.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const PORTE := {"casa1": [0.0, 4.0], "casa2": [0.0, 4.0], "casa3": [1.0, 3.0], "casa4": [0.0, 3.0], "casa5": [0.0, 5.0], "casa6": [1.0, 4.0], "casa7": [0.0, 4.0], "casa8": [1.0, 4.0], "casa9": [0.0, 6.0], "torre": [-1.0, 2.0], "torrione": [-1.0, 2.0], "chiesa": [0.0, 7.5], "municipio": [0.0, 4.5]}
# quanto e' pieno ogni edificio: mezza larghezza, mezza profondita', altezza dei muri, altezza del colmo (dentro i muri veri, mai fuori)
const PIENI := {"casa1": [2.6, 3.6, 2.8, 5.6], "casa2": [2.6, 3.6, 5.8, 8.6], "casa3": [1.6, 2.6, 5.8, 7.4], "casa4": [2.6, 2.6, 5.8, 8.6], "casa5": [2.6, 4.6, 5.8, 8.6], "casa6": [1.6, 3.6, 2.8, 4.6], "casa7": [2.6, 3.6, 8.8, 11.6], "casa8": [1.6, 3.6, 8.8, 10.6], "casa9": [2.6, 5.6, 2.8, 5.6], "magazzino": [3.6, 5.6, 5.8, 9.0], "fienile": [0, 0, 0, 0], "torre": [1.6, 1.6, 11.8, 0.0], "torrione": [1.6, 1.6, 17.8, 0.0], "chiesa": [3.5, 7.0, 6.0, 10.4], "municipio": [5.5, 4.0, 8.8, 13.0]}
static var _sag := {}
static func _sagoma(che: String) -> ArrayMesh:
	## una casa ridotta a scatola e tetto: basta per l'ombra che fa da lontano
	if _sag.has(che): return _sag[che]
	var q: Array = PIENI[che]; var x: float = q[0] + 0.4; var z: float = q[1] + 0.4; var v := PackedVector3Array(); for y in [-0.6, q[2]]: for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: v.append(Vector3(x * e[0], y, z * e[1]))
	var ix := PackedInt32Array([0, 1, 5, 0, 5, 4, 1, 2, 6, 1, 6, 5, 2, 3, 7, 2, 7, 6, 3, 0, 4, 3, 4, 7]); var su: float = maxf(q[3] + 0.3, q[2] + 2.5)
	v.append(Vector3(0, su, -z)); v.append(Vector3(0, su, z)); ix.append_array([4, 7, 9, 4, 9, 8, 5, 9, 6, 5, 8, 9, 4, 8, 5, 7, 6, 9])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mt := StandardMaterial3D.new(); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; m.surface_set_material(0, mt); _sag[che] = m; return m
static func ombra_lontana(n: Node3D, che: String) -> void:
	if not PIENI.has(che) or PIENI[che][0] <= 0.0: return
	var c := false
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if not m.has_meta("liv"): continue
		if int(m.get_meta("liv")) == 1: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c = true
		elif int(m.get_meta("liv")) == 2: m.set_meta("ombra_fino", 62.0); m.visibility_range_end = maxf(m.visibility_range_end, 62.0)
	if c: var o := MeshInstance3D.new(); o.mesh = _sagoma(che); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; o.visibility_range_begin = 62.0; o.visibility_range_end = 420.0; o.name = "sagoma"; n.add_child(o)

static var d := {}
static var porte: Array = []       # [posto, verso di chi esce, casa]: dove si bussa

static func leggi() -> Dictionary:
	if d.is_empty(): d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/paesi.json"))
	return d

## ogni paese ha i suoi colori: [intonaci, imposte (righe di TINTE), tetto o -1]
const TINTE := {
	"retequieta": [[Vector3(1.26, 1.24, 1.20), Vector3(1.20, 1.23, 1.30), Vector3(1.24, 1.18, 1.08), Vector3(0.86, 1.02, 1.22)], [9, 24, 9, 8], -1],
	"ventolana": [[Vector3(1.16, 0.96, 0.62), Vector3(1.18, 1.04, 0.76), Vector3(1.12, 0.84, 0.56), Vector3(1.20, 1.14, 0.96)], [10, 11, 12, 10], -1],
	"cenerbosco": [[Vector3(0.74, 0.66, 0.54), Vector3(0.82, 0.76, 0.62), Vector3(0.66, 0.62, 0.54), Vector3(0.78, 0.80, 0.66)], [2, 10, 2, 11], 26],
	"ultimalba": [[Vector3(1.24, 0.92, 0.80), Vector3(1.26, 1.04, 0.86), Vector3(1.16, 0.84, 0.78), Vector3(1.24, 1.14, 1.04)], [24, 8, 11, 9], 40]}
static func segna_posti(P: Dictionary) -> void:
	## i paesi aggiunti dopo hanno il loro posto nell'elenco dei luoghi, come gli altri
	for k in leggi(): if not P.has(k): var x: float = d[k].centro[0]; var z: float = d[k].centro[1]; P[k] = Vector3(x, G.alt(x, z), z)
static func costruisci(L: Node3D) -> void:
	leggi()
	for k in d:
		var p: Dictionary = d[k]; _speciali(L, k, p.get("speciali", []))
		for q in p.case:
			var n: Node3D = L.casa(q[0], q[1], q[2], q[3]); n.set_meta("che", q[0]); n.set_meta("paese", k)
			if k == "borgosalice" and q[0] not in ["torre", "torrione"]: L.maga(n)
			elif TINTE.has(k): var c: Array = TINTE[k]; var h := absi(int(q[1] * 3.0) + int(q[2] * 5.0)); Mats.vernicia(n, c[0][h % 4], c[1][(h / 7) % 4], c[2])
		for q in p.torri: L.casa("torre", q[0], q[1], q[2]).set_meta("che", "torre")
		for i in p.mura.size():      # i pezzi si accavallano di qualche centimetro: uno si' e uno no, un filo piu' in alto e piu' in fuori
			var q: Array = p.mura[i]; var a: float = deg_to_rad(q[2]); var u: Vector3 = Vector3(cos(a), 0, -sin(a)) * 3.9; var f: Vector3 = Vector3(sin(a), 0, cos(a)) * 0.012 * (i % 2)
			L.metti("edifici/mura", q[0] + f.x, q[1] + f.z, q[2], 0.014 * (i % 2), 1, 1500, "", maxf(G.alt(q[0] + u.x, q[1] + u.z), G.alt(q[0] - u.x, q[1] - u.z)) - 0.15).set_meta("che", "mura")
		for q in p.cose: L.metti(("" if String(q[0]).contains("/") else "oggetti/") + String(q[0]), q[1], q[2], q[3], q[5] if q.size() > 5 else 0.0, q[4] if q.size() > 4 else 1.0, q[6] if q.size() > 6 and q[6] > 0 else (130.0 if q[0] not in ["carretto", "pozzo", "stenditoio"] else 240.0))
		for q in p.alberi: L.metti("alberi/" + String(q[0]), q[1], q[2], q[3], -0.12, q[4], 200.0 if String(q[0]).begins_with("cesp") else 1000.0)
		for q in p.lampioni: L.lampione(q[0], q[1], q[2])
	if FileAccess.file_exists("res://assets/dati/calderoni.json"):      # uno per paese, vicino alla piazza: li' si cuociono le pozioni
		var ca: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/calderoni.json"))
		for k in ca: if ca[k].size() == 3: var n: Node3D = L.metti("oggetti/calderone", ca[k][0], ca[k][1], ca[k][2], 0.0, 1.3, 220); Fx.fuoco(n, Vector3(0, -0.12, 0), 0.55, true, Color(0.45, 1.0, 0.55)); for i in 2: L.metti("oggetti/" + ["cesta", "vaso"][i], ca[k][0] + [1.15, -1.05][i], ca[k][1] + [-0.35, 0.5][i], 40.0 * i, 0.0, 0.9, 90)
	load("res://game/cartelli.gd").costruisci(L); _porte(L); _pieni(L); G.mondo.lastrica(d)

static func _speciali(L: Node3D, k: String, l: Array) -> void:
	## quello che fa riconoscere un paese da lontano: mulini, cataste, la grande quercia, la meridiana
	var m := 0; var tronchi := []
	for q in l:
		if q[0] == "edifici/mulino":
			var n: Node3D = L.casa("mulino", q[1], q[2], q[3], "mulino_v%d" % m, float(q[5])); n.set_meta("che", "mulino"); m += 1
			for x in n.find_children("pale*", "MeshInstance3D", true, false): L.pale.append(x); x.set_meta("giri", 0.05); x.set_meta("meta", 0.05); x.set_meta("vento", true)
			if TINTE.has(k): Mats.vernicia(n, TINTE[k][0][m % 4], TINTE[k][1][m % 4], -1)
		elif q[0] == "natura/tronco": tronchi.append(q)
		else: L.metti(q[0], q[1], q[2], q[3], q[4], q[5], q[6]); if q[0] == "oggetti/falo": L.brace(L.get_child(-1))
	for i in range(0, tronchi.size(), 6): _catasta(L, tronchi.slice(i, i + 6))
static func _catasta(L: Node3D, l: Array) -> void:
	## sei tronchi impilati: un pezzo solo da disegnare e una scatola sola da urtare
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Mats.maglia("natura/tronco"); m.instance_count = l.size(); var c := Vector3.ZERO
	for q in l: c += Vector3(q[1], G.alt(q[1], q[2]), q[2]) / l.size()
	var box := AABB()
	for i in l.size():
		var q: Array = l[i]; var t := Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])).scaled(Vector3.ONE * float(q[5])), Vector3(q[1], G.alt(q[1], q[2]) + float(q[4]), q[2]) - c); m.set_instance_transform(i, t); box = (t * m.mesh.get_aabb()) if i == 0 else box.merge(t * m.mesh.get_aabb())
	var n := MultiMeshInstance3D.new(); n.multimesh = m; n.name = "catasta"; n.position = c; n.visibility_range_end = 170.0; n.set_meta("cosa", "catasta"); L.add_child(n)
	var g := deg_to_rad(float(l[0][3])); var gira := Basis(Vector3.UP, g); var u := AABB(); var primo := true      # la scatola nel verso dei tronchi
	for i in l.size():
		var t: Transform3D = Transform3D(gira.inverse(), Vector3.ZERO) * m.get_instance_transform(i); var b := t * m.mesh.get_aabb(); u = b if primo else u.merge(b); primo = false
	var k := StaticBody3D.new(); var f := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = u.size * Vector3(0.94, 1.0, 0.94); f.shape = s; f.transform = Transform3D(gira, gira * u.get_center()); k.add_child(f); n.add_child(k)
static func _porte(L: Node3D) -> void:
	porte.clear()
	for n in L.get_children():
		if not n is Node3D or not n.has_meta("casa"): continue
		var che := String(n.get_meta("che", n.scene_file_path.get_file().get_basename())); if not PORTE.has(che): continue
		var q: Array = PORTE[che]; porte.append([n.global_transform * Vector3(q[0], 1.25, q[1] + 0.25), n.global_basis.z.normalized(), n])

static func _pieni(L: Node3D) -> void:
	## una sola forma per paese: scatole e tetti appena dentro ai muri. Le case dove si entra restano fuori, se no da dentro sparirebbe il mondo
	var gruppi := {}
	for n in L.get_children():
		if not n is Node3D or not n.has_meta("casa"): continue
		var che := String(n.get_meta("che", n.scene_file_path.get_file().get_basename())); if not PIENI.has(che): continue
		var q: Array = PIENI[che]; if q[0] <= 0.0: continue
		var z := Vector2i(floori(n.position.x / 256.0), floori(n.position.z / 256.0)); if not gruppi.has(z): gruppi[z] = [PackedVector3Array(), PackedInt32Array()]
		var v: PackedVector3Array = gruppi[z][0]; var ix: PackedInt32Array = gruppi[z][1]; var b := v.size(); var t: Transform3D = n.transform
		for y in [-0.6, q[2]]: for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: v.append(t * Vector3(q[0] * e[0], y, q[1] * e[1]))
		ix.append_array([b, b + 1, b + 5, b, b + 5, b + 4, b + 1, b + 2, b + 6, b + 1, b + 6, b + 5, b + 2, b + 3, b + 7, b + 2, b + 7, b + 6, b + 3, b, b + 4, b + 3, b + 4, b + 7])
		if q[3] > q[2]: v.append(t * Vector3(0, q[3], -q[1])); v.append(t * Vector3(0, q[3], q[1])); ix.append_array([b + 4, b + 7, b + 9, b + 4, b + 9, b + 8, b + 5, b + 9, b + 6, b + 5, b + 8, b + 9, b + 4, b + 8, b + 5, b + 7, b + 6, b + 9])
		else: ix.append_array([b + 4, b + 5, b + 6, b + 4, b + 6, b + 7])
		gruppi[z] = [v, ix]
	for z in gruppi: var o := ArrayOccluder3D.new(); o.set_arrays(gruppi[z][0], gruppi[z][1]); var i := OccluderInstance3D.new(); i.occluder = o; i.name = "pieno_%d_%d" % [z.x, z.y]; L.add_child(i)

static func sgombera(buf: PackedFloat32Array, tab: Dictionary, meta: float) -> PackedFloat32Array:
	## dove ora ci sono case, strade e orti il bosco non c'e' piu'. Un foglio a quadretti di 2 m per tutto il mondo: si anneriscono quelli occupati
	leggi(); var via := 0; var w := int(meta); var g := PackedByteArray(); g.resize(w * w); var pieni := {}
	var segna := func(x: float, z: float, r: float) -> void:
		var c := int(ceil(r / 2.0)); var i0 := int((x + meta) / 2.0); var j0 := int((z + meta) / 2.0)
		for j in range(maxi(j0 - c, 0), mini(j0 + c, w - 1) + 1):
			for i in range(maxi(i0 - c, 0), mini(i0 + c, w - 1) + 1): if Vector2(i * 2.0 + 1.0 - meta - x, j * 2.0 + 1.0 - meta - z).length() < r + 0.8: g[j * w + i] = 1; pieni[Vector2i(i / 32, j / 32)] = true
	for k in d:
		var p: Dictionary = d[k]
		for q in p.case: segna.call(q[1], q[2], 9.5)
		for q in p.mura: segna.call(q[0], q[1], 5.5)
		for q in p.torri: segna.call(q[0], q[1], 6.5)
		for q in p.cose: segna.call(q[1], q[2], 2.6)
		for q in p.alberi: segna.call(q[1], q[2], 3.6)
		if p.has("speciali"):      # la piazza: niente bosco fino alle prime case
			var largo := 60.0
			for q in p.case: largo = minf(largo, Vector2(q[1] - p.centro[0], q[2] - p.centro[1]).length())
			segna.call(p.centro[0], p.centro[1], largo - 4.0)
		for q in p.get("speciali", []): segna.call(q[1], q[2], 14.0 if q[0] == "edifici/mulino" else (10.0 if q[0] == "alberi/quercia2" else 3.4))
		for v in p.vie + ([[p.strada[0], p.strada[1], "terra"]] if p.has("strada") else []):
			for i in range(v[0].size() - 1):
				var a := Vector2(v[0][i][0], v[0][i][1]); var b := Vector2(v[0][i + 1][0], v[0][i + 1][1]); var m := maxi(1, int(a.distance_to(b) / 2.0))
				for t in m: var c := a.lerp(b, float(t) / m); segna.call(c.x, c.y, float(v[1]) * 0.5 + 2.6)
	for s in tab:
		if String(s).begins_with("scoglia"): continue
		for v in tab[s].v:
			if not pieni.has(Vector2i(int(v[0]), int(v[1]))): continue
			for i in range(int(tab[s].o) + int(v[2]), int(tab[s].o) + int(v[2]) + int(v[3])):
				var u := i * 16; var a := int((buf[u + 3] + meta) / 2.0); var b := int((buf[u + 11] + meta) / 2.0)
				if a < 0 or b < 0 or a >= w or b >= w or g[b * w + a] == 0: continue
				if buf[u + 7] > -800.0: buf[u + 7] = -900.0; via += 1
	if G.prova: print("sgomberati ", via)
	# chi non c'e' piu' esce davvero dagli elenchi: niente piante invisibili da disegnare, niente corpi vuoti
	var fuori := PackedFloat32Array(); var o := 0
	for s in tab:
		var da := int(tab[s].o); var n := int(tab[s].n); var pre := PackedInt32Array(); pre.resize(n + 1); var c := 0; var i0 := da
		for i in n:
			pre[i] = c
			if buf[(da + i) * 16 + 7] > -800.0: c += 1; continue
			if da + i > i0: fuori.append_array(buf.slice(i0 * 16, (da + i) * 16))
			i0 = da + i + 1
		pre[n] = c; if da + n > i0: fuori.append_array(buf.slice(i0 * 16, (da + n) * 16))
		for l in ["v", "l"]:
			if not tab[s].has(l): continue
			for v in tab[s][l]: var a := int(v[2]); var b := a + int(v[3]); v[2] = pre[a]; v[3] = pre[b] - pre[a]
			tab[s][l] = tab[s][l].filter(func(v): return int(v[3]) > 0)
		tab[s].o = o; tab[s].n = c; o += c
	return fuori
