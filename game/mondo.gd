extends Node3D
## Terreno: mappa delle altezze, livelli di dettaglio e collisioni attorno al giocatore.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const N := 32
var nome := ""
var dati := {}
var h: PackedFloat32Array
var n := 0
var cella := 2.0
var meta := 1024.0
var foglia := 64.0
var limiti: PackedFloat32Array
var nl := 0
var piramide: Array = []          # min/max per livello
var tex_h: ImageTexture
var tex_ctrl: Texture2D
var tex_bio: Texture2D
var tex_campi: Texture2D
var img_ctrl: Image
var img_bio: Image
var img_campi: Image
var mat: ShaderMaterial
var griglia: ArrayMesh
var pezzi: Array[MeshInstance3D] = []
var ultimo := Vector3(1e9, 0, 0)
var livelli := 0
var col := {}                      # blocchi di collisione
var coda: Array = []
var fattore := 3.0

func carica(nome_: String) -> void:
	nome = nome_
	var d := "res://assets/world/" + nome + "/"
	dati = JSON.parse_string(FileAccess.get_file_as_string(d + "mappa.json"))
	n = int(dati.n); cella = dati.cella; meta = (n - 1) / 2.0 * cella; foglia = dati.foglia
	var z := d + "altezza_z.bin"; h = (FileAccess.get_file_as_bytes(z).decompress(n * n * 4, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(z) else FileAccess.get_file_as_bytes(d + "altezza.bin")).to_float32_array()
	limiti = FileAccess.get_file_as_bytes(d + "limiti.bin").to_float32_array()
	tex_h = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, h.to_byte_array()))
	tex_ctrl = load(d + "controllo.png"); tex_bio = load(d + "bioma.png"); tex_campi = load(d + "campi.png")
	img_ctrl = tex_ctrl.get_image(); img_bio = tex_bio.get_image(); img_campi = tex_campi.get_image()
	nl = int(2 * meta / foglia); livelli = int(round(log(nl) / log(2)))
	var a := limiti; piramide = [a]; var k := nl
	while k > 1:
		var q := k / 2; var b := PackedFloat32Array(); b.resize(q * q * 2)
		for j in q:
			for i in q:
				var mi := 1e9; var ma := -1e9
				for o in [[0, 0], [1, 0], [0, 1], [1, 1]]:
					var p: int = ((j * 2 + o[1]) * k + i * 2 + o[0]) * 2; mi = minf(mi, a[p]); ma = maxf(ma, a[p + 1])
				b[(j * q + i) * 2] = mi; b[(j * q + i) * 2 + 1] = ma
		piramide.append(b); a = b; k = q
	mat = ShaderMaterial.new(); mat.shader = Mats.sh("terreno")
	for x in [["altezze", tex_h], ["controllo", tex_ctrl], ["bioma", tex_bio], ["campi", tex_campi], ["strati_d", Mats.arr("res://assets/tex/terreno_d.webp")], ["strati_n", Mats.arr("res://assets/tex/terreno_n.webp")], ["meta", meta], ["cella", cella], ["foglia", foglia], ["lod_base", foglia * fattore], ["rilievo", [0, 0, 10, 16][clampi(int(G.opz.get("qualita", 2)), 0, 3)]], ["chiara", 1.0 if nome == "arcipelago" else 0.0]]: mat.set_shader_parameter(x[0], x[1])
	if dati.has("vulcano"): var v: Array = dati.vulcano; mat.set_shader_parameter("vulcano", Vector4(v[0], v[1], v[2], v[3]))
	_griglia()

func _griglia() -> void:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var m := N + 1
	for j in m:
		for i in m: v.append(Vector3(float(i) / N, 0, float(j) / N))
	for j in N:
		for i in N:
			var a := j * m + i
			if (i + j) % 2 == 0: ix.append_array([a, a + 1, a + m, a + 1, a + m + 1, a + m])
			else: ix.append_array([a, a + 1, a + m + 1, a, a + m + 1, a + m])
	# gonna
	for l in 4:
		var b := v.size()
		for i in m:
			var t := float(i) / N; var p: Vector3 = [Vector3(t, 1, 0), Vector3(1, 1, t), Vector3(1 - t, 1, 1), Vector3(0, 1, 1 - t)][l]; v.append(p)
		for i in N:
			var a0: int = [i, i * m + N, N * m + N - i, (N - i) * m][l]; var a1: int = [i + 1, (i + 1) * m + N, N * m + N - i - 1, (N - i - 1) * m][l]
			ix.append_array([a0, b + i, a1, a1, b + i, b + i + 1])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_INDEX] = ix
	griglia = ArrayMesh.new(); griglia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES * 0); griglia.surface_set_material(0, mat)

func altezza(x: float, z: float) -> float:
	var fx := (x + meta) / cella; var fz := (z + meta) / cella
	if fx < 0.0 or fz < 0.0 or fx >= n - 1 or fz >= n - 1: return -60.0
	var i := int(fx); var j := int(fz); fx -= i; fz -= j; var p := j * n + i
	return lerpf(lerpf(h[p], h[p + 1], fx), lerpf(h[p + n], h[p + n + 1], fx), fz)

func normale(x: float, z: float, e := 1.0) -> Vector3:
	return Vector3(altezza(x - e, z) - altezza(x + e, z), 2 * e, altezza(x, z - e) - altezza(x, z + e)).normalized()

func _px(im: Image, x: float, z: float) -> Color:
	var w := im.get_width(); return im.get_pixel(clampi(int((x + meta) / (2 * meta) * w), 0, w - 1), clampi(int((z + meta) / (2 * meta) * w), 0, w - 1))
func calpesta(l: Array) -> void:
	## terra battuta attorno alle case: [x, z, mezza larghezza, mezza profondita', giro]. L'erba si ferma prima dei muri
	var n := img_ctrl.get_width(); var px := 2.0 * meta / n; if img_ctrl.has_mipmaps(): img_ctrl.clear_mipmaps()
	for q in l:
		var r: float = Vector2(q[2], q[3]).length() + 4.5; var c := cos(q[4]); var s := sin(q[4])
		for j in range(maxi(0, int((q[1] - r + meta) / px)), mini(n - 1, int((q[1] + r + meta) / px)) + 1):
			for i in range(maxi(0, int((q[0] - r + meta) / px)), mini(n - 1, int((q[0] + r + meta) / px)) + 1):
				var x: float = (i + 0.5) * px - meta - q[0]; var z: float = (j + 0.5) * px - meta - q[1]; var u := maxf(absf(x * c - z * s) - q[2], 0.0); var v := maxf(absf(x * s + z * c) - q[3], 0.0)
				var w := 1.0 - smoothstep(0.4, 4.2, sqrt(u * u + v * v) + sin(i * 1.7 + j * 0.9) * 0.45); if w <= 0.01: continue
				var p := img_ctrl.get_pixel(i, j); w *= 1.0 - p.g * 0.9; p.r = maxf(p.r, w * 0.92); p.a *= 1.0 - w; p.b *= 1.0 - w; img_ctrl.set_pixel(i, j, p)
	var im: Image = img_ctrl.duplicate(); im.generate_mipmaps(); tex_ctrl = ImageTexture.create_from_image(im); mat.set_shader_parameter("controllo", tex_ctrl)

func radure(l: Array) -> void:
	## attorno alle erbe da raccogliere l'erba alta si fa da parte: [x, z]
	var n := img_ctrl.get_width(); var px := 2.0 * meta / n; if img_ctrl.has_mipmaps(): img_ctrl.clear_mipmaps()
	for q in l:
		for j in range(maxi(0, int((q[1] - 3.2 + meta) / px)), mini(n - 1, int((q[1] + 3.2 + meta) / px)) + 1):
			for i in range(maxi(0, int((q[0] - 3.2 + meta) / px)), mini(n - 1, int((q[0] + 3.2 + meta) / px)) + 1):
				var w := 1.0 - smoothstep(1.3, 3.0, Vector2((i + 0.5) * px - meta - q[0], (j + 0.5) * px - meta - q[1]).length()); if w <= 0.01: continue
				var p := img_ctrl.get_pixel(i, j); p.a *= 1.0 - w * 0.96; p.r = maxf(p.r, w * 0.38); img_ctrl.set_pixel(i, j, p)
func solchi(linee: Array) -> void:
	## quanto si e' lontani dal centro della strada, col segno: sta nel blu della mappa dei campi, da -8 a 8 metri. Serve ai solchi dei carri e all'erba in mezzo
	var w := img_campi.get_width(); var px := 2.0 * meta / w; if img_campi.has_mipmaps(): img_campi.clear_mipmaps()
	var vic := {}
	for l in linee:
		for s in l.size() - 1:
			var a := Vector2(l[s][0], l[s][1]); var b := Vector2(l[s + 1][0], l[s + 1][1]); var u := (b - a).normalized(); if u == Vector2.ZERO: continue
			for j in range(maxi(0, int((minf(a.y, b.y) - 11.0 + meta) / px)), mini(w - 1, int((maxf(a.y, b.y) + 11.0 + meta) / px)) + 1):
				for i in range(maxi(0, int((minf(a.x, b.x) - 11.0 + meta) / px)), mini(w - 1, int((maxf(a.x, b.x) + 11.0 + meta) / px)) + 1):
					var q := Vector2((i + 0.5) * px - meta, (j + 0.5) * px - meta); var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)); if d > 11.0 or vic.get(j * w + i, 99.0) <= d: continue
					vic[j * w + i] = d; var p := img_campi.get_pixel(i, j); p.b = clampf(0.5 + (d if u.cross(q - a) > 0.0 else -d) / 16.0, 0.0, 1.0); img_campi.set_pixel(i, j, p)
	var im: Image = img_campi.duplicate(); im.generate_mipmaps(); tex_campi = ImageTexture.create_from_image(im); mat.set_shader_parameter("campi", tex_campi)
func lastrica(paesi: Dictionary) -> void:
	## le strade nuove dei paesi: selciato (verde) o terra battuta (rosso), coi bordi irregolari
	var n := img_ctrl.get_width(); var px := 2.0 * meta / n; if img_ctrl.has_mipmaps(): img_ctrl.clear_mipmaps()
	for k in paesi:
		if paesi[k].has("piazza"):      # la piazza: un tondo pieno
			var c0 := Vector2(paesi[k].centro[0], paesi[k].centro[1]); var r0: float = paesi[k].piazza[0]; var pietra: bool = paesi[k].piazza[1] == "lastre"
			for j in range(int((c0.y - r0 - 3.0 + meta) / px), int((c0.y + r0 + 3.0 + meta) / px) + 1):
				for i in range(int((c0.x - r0 - 3.0 + meta) / px), int((c0.x + r0 + 3.0 + meta) / px) + 1):
					var w := 1.0 - smoothstep(r0 - 0.9, r0 + 1.7, Vector2((i + 0.5) * px - meta, (j + 0.5) * px - meta).distance_to(c0) + sin(i * 1.9 + j * 1.1) * 0.35); if w <= 0.01: continue
					var p := img_ctrl.get_pixel(i, j); p.r = maxf(p.r, w * (0.5 if pietra else 0.95)); p.a *= 1.0 - w; p.b *= 1.0 - w
					if pietra: p.g = maxf(p.g, w)
					img_ctrl.set_pixel(i, j, p)
		for v in paesi[k].vie + ([[paesi[k].strada[0], paesi[k].strada[1], "terra"]] if paesi[k].has("strada") else []):
			var la: float = float(v[1]) * 0.5; var sasso: bool = v[2] == "lastre"; var l: Array = v[0]
			for s in range(l.size() - 1):
				var a := Vector2(l[s][0], l[s][1]); var b := Vector2(l[s + 1][0], l[s + 1][1]); var m := la + 3.0
				for j in range(int((minf(a.y, b.y) - m + meta) / px), int((maxf(a.y, b.y) + m + meta) / px) + 1):
					for i in range(int((minf(a.x, b.x) - m + meta) / px), int((maxf(a.x, b.x) + m + meta) / px) + 1):
						var q := Vector2((i + 0.5) * px - meta, (j + 0.5) * px - meta); var c := Geometry2D.get_closest_point_to_segment(q, a, b)
						var w := 1.0 - smoothstep(la - 0.9, la + 1.7, q.distance_to(c) + sin(i * 1.9 + j * 1.1) * 0.35); if w <= 0.01: continue
						var p := img_ctrl.get_pixel(i, j)
						if sasso: p.g = maxf(p.g, w); p.r = maxf(p.r, w * 0.5)
						else: p.r = maxf(p.r, w * 0.95)
						p.a *= 1.0 - w; p.b *= 1.0 - w; img_ctrl.set_pixel(i, j, p)

func controllo(x: float, z: float) -> Color: return _px(img_ctrl, x, z)
func bioma(x: float, z: float) -> Color: return _px(img_bio, x, z)
func aperto(x: float, z: float) -> float:
	if absf(x) > meta or absf(z) > meta: return 1.0
	return _px(img_campi, x, z).g

func _scegli(l: int, i: int, j: int, o: Vector3, out: Array) -> void:
	var s := foglia * (1 << l); var k: int = nl >> l; var x := -meta + i * s; var z := -meta + j * s
	var p := (j * k + i) * 2; var mi: float = piramide[l][p]; var ma: float = piramide[l][p + 1]
	var q := Vector3(clampf(o.x, x, x + s), clampf(o.y, mi, ma), clampf(o.z, z, z + s))
	if l == 0 or o.distance_to(q) > foglia * fattore * (1 << (l - 1)): out.append([x, z, s, mi, ma]); return
	for a in 2:
		for b in 2: _scegli(l - 1, i * 2 + a, j * 2 + b, o, out)

func aggiorna(o: Vector3, forza := false) -> void:
	if forza or o.distance_to(ultimo) > foglia * 0.045:
		ultimo = o; var r := []; _scegli(livelli, 0, 0, o, r)
		for i in r.size():
			if i >= pezzi.size():
				var m := MeshInstance3D.new(); m.mesh = griglia; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(m); pezzi.append(m)
			var p: MeshInstance3D = pezzi[i]; var d: Array = r[i]
			p.visible = true; p.transform = Transform3D(Basis.from_scale(Vector3(d[2], 1, d[2])), Vector3(d[0], 0, d[1]))
			p.custom_aabb = AABB(Vector3(0, d[3] - d[2] * 0.07, 0), Vector3(1, d[4] - d[3] + d[2] * 0.08, 1))
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d[2] <= foglia * 4 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(r.size(), pezzi.size()): pezzi[i].visible = false

func collisioni(o: Vector3, subito := false) -> void:
	var ci := int(floor((o.x + meta) / 64)); var cj := int(floor((o.z + meta) / 64)); var tieni := {}
	for a in range(-1, 2):
		for b in range(-1, 2):
			var k := Vector2i(ci + a, cj + b); tieni[k] = true
			if not col.has(k) and not coda.has(k): coda.append(k)
	for k in col.keys():
		if not tieni.has(k) and maxi(absi(k.x - ci), absi(k.y - cj)) > 2: col[k].queue_free(); col.erase(k)
	coda.sort_custom(func(a, b): return Vector2(a.x - ci, a.y - cj).length_squared() < Vector2(b.x - ci, b.y - cj).length_squared())
	while coda.size() > 0:
		var k: Vector2i = coda.pop_front()
		if tieni.has(k): _blocco(k)
		if not subito: break

func _blocco(k: Vector2i) -> void:
	var x0 := -meta + k.x * 64.0; var z0 := -meta + k.y * 64.0; var d := PackedFloat32Array(); d.resize(65 * 65); var p := 0
	for j in 65:
		for i in 65: d[p] = altezza(x0 + i, z0 + j); p += 1
	var s := HeightMapShape3D.new(); s.map_width = 65; s.map_depth = 65; s.map_data = d
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); b.position = Vector3(x0 + 32, 0, z0 + 32); b.collision_layer = 1; b.set_meta("suolo", true); add_child(b); col[k] = b

func svuota_collisioni() -> void:
	for k in col: col[k].queue_free()
	col.clear(); coda.clear()
