extends RefCounted
## Monta un personaggio: corpo comune, testa sua, colori suoi. Tutto sullo stesso scheletro.
## Le teste stanno in assets/teste: _comune.bin ha cio' che e' uguale per tutti (triangoli, espressioni, pesi), ogni persona solo le sue posizioni.
const Mats = preload("res://game/mats.gd")
const FORME := ["bocca", "o", "sorriso", "triste", "palpebre", "sopra", "cipiglio"]
const LUNGO := 0.064
const CHI := {"arch": "tullio", "avv1": "nando", "bb1": "costanza", "emp": "zolfanella", "g1": "guardia1", "g2": "guardia2", "mar1": "marinaio", "merc": "mercante", "pc1": "contadino", "pc2": "contadina", "pp1": "lucilla", "pp2": "bruno", "pp3": "amina", "pp4": "teo", "pp5": "zita", "pp6": "ettore", "pp7": "rosalba", "pp8": "pino", "zingaro": "mira", "st1": "nico", "st2": "viola", "st3": "kofi", "st4": "fiammetta", "st5": "orso", "st6": "bianca", "st7": "tommaso", "guardia": "guardia1", "studente1": "tommaso", "studente2": "viola", "studente3": "kofi", "studente4": "fiammetta"}
static var _dati := {}
static var _cm := {}               # materiali
static var _com := {}              # dati comuni
static var _lod := {}
static var _mc := {}               # maglie gia' montate, per persona
static var _pz := {}               # pezzi comuni gia' letti

static func dati() -> Dictionary:
	if _dati.is_empty(): _dati = JSON.parse_string(FileAccess.get_file_as_string("res://assets/persone.json"))
	return _dati
static func variante(id: String, base: String, stoffa: String, veste: String, chioma := "") -> void:
	## la stessa faccia con altri vestiti e altri capelli: serve a riempire le strade
	if dati().has(id): return
	var d: Dictionary = dati()[base].duplicate(true); d["come"] = d.get("come", base); d.t = stoffa; d.v[0] = veste; if chioma != "": d.peli = chioma
	_dati[id] = d
static func esiste(id: String) -> bool: return dati().has(id)
static func trova(id: String, modello: String) -> String:
	## chi e' davvero questa persona: per nome, per ruolo, o per il vecchio modello
	for k in [CHI.get(id, id), CHI.get(modello, modello)]: if esiste(k): return k
	return ""

static func leggi(n: String) -> Dictionary:
	var f := FileAccess.open("res://assets/teste/%s.bin" % n, FileAccess.READ)
	if f == null: return {}
	var l := f.get_32(); var h: Dictionary = JSON.parse_string(f.get_buffer(l).get_string_from_utf8()); return {"h": h.h, "b": f.get_buffer(f.get_length() - f.get_position()).decompress(int(h.n), FileAccess.COMPRESSION_DEFLATE)}
static func pezzo(d: Dictionary, k: String) -> Variant:
	if not d.h.has(k): return null
	var q: Array = d.h[k]; var s: PackedByteArray = (d.b as PackedByteArray).slice(int(q[0]), int(q[0]) + int(q[1]))
	match q[2]:
		"i": return s.to_int32_array()
		"f": return s.to_float32_array()
		"v2": return s.to_vector2_array()
		"v3": return s.to_vector3_array()
	return s.to_color_array()
static func comune(k: String) -> Variant:
	if _com.is_empty(): _com = leggi("_comune"); _lod = leggi("_lod")
	if not _pz.has(k): _pz[k] = pezzo(_com, k)
	return _pz[k]
static func _lods(k: String) -> Dictionary:
	var out := {}; if _lod.is_empty() or not _lod.h.has(k): return out
	for z in _lod.h[k]: out[float(z[0])] = pezzo(_lod, k + "/" + str(int(z[1])))
	return out

static func _mat(nome: String, par: Dictionary) -> Material:
	var k := nome + str(par)
	if _cm.has(k): return _cm[k]
	var m: Material = Mats.prendi(nome).duplicate()
	for q in par: m.set_shader_parameter(q, par[q])
	_cm[k] = m; return m

static func eta(d: Dictionary) -> String:
	## quale pelle: giovane, matura, vecchia; uomo o donna
	var t: Dictionary = d.get("testa", {}); var e := float(t.get("eta", 1.0)); return ("g" if e < 1.30 else ("m" if e < 1.72 else "v")) + String(t.get("sesso", "m"))
static func tintura(c: Color, n := "") -> Color:
	## i colori delle erbe e delle terre: niente tinte da pennarello
	var s := c.s; var v := c.v
	if n == "lana3" or n == "lino3": return Color.from_hsv(c.h, s * (0.35 if n == "lana3" else 0.48), clampf(v * 0.42, 0.09, 0.30))          # calzoni e calze: bruni, grigi, blu spento
	if n.begins_with("lino"): return Color.from_hsv(c.h, s * 0.45, clampf(v * 0.35 + 0.42, 0.40, 0.80))
	if n == "oro": return Color.from_hsv(c.h, s * 0.80, clampf(v, 0.3, 0.80))
	return Color.from_hsv(c.h, s * (0.72 if n.begins_with("vell") else 0.58), clampf(v * 0.80, 0.12, 0.62))

static func _tinta(n: String, d: Dictionary, b: Material = null) -> Material:
	## ogni superficie ha un nome: qui prende il colore di questa persona
	var v: Array = d.v; var peli := Color.html(d.peli); if peli.v > 0.70: peli = Color.from_hsv(peli.h, peli.s, 0.70 + (peli.v - 0.70) * 0.25)      # il bianco dei vecchi non e' una lampadina
	if n == "cute": return _mat("cute" + eta(d), {"tono": Color.html(d.pelle)})
	if Mats.e_panno(n) and not n.begins_with("cuoio") and n != "maglia" and n != "acciaioP": return _mat(n, {"colore": tintura(Color.html(v[int(n.trim_suffix("r").trim_suffix("o").right(1)) - 1]), n), "oro": tintura(Color.html(d.oro), "oro")})
	if n.begins_with("stoffa"): return _mat(n, {"colore": tintura(Color.html(v[clampi(int(n.right(1)) - 1, 0, 2) if n != "stoffaG" else 2]), "vell")})
	if n == "ricamo": return _mat(n, {"colore": tintura(Color.html(v[0]), "vell"), "oro": tintura(Color.html(d.oro), "oro")})
	if n.begins_with("cap_") or n == "pelo" or n.begins_with("barba"): return _mat(n, {"colore": peli})
	if n.begins_with("sopracciglia"): return _mat(n, {"colore": peli.lerp(Color(0.05, 0.035, 0.025), 0.22)})
	if n.begins_with("ciglia"): return _mat(n, {"colore": Color(0.09, 0.06, 0.045) if n == "ciglia_f" else Color(0.16, 0.11, 0.085)})
	if n.begins_with("MI_"): return Mats.prendi(n + "#" + String(d.get("t", "808080")))
	return Mats.prendi(n, b)

static func _sup(me: ArrayMesh, p: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, c: Variant, i: PackedInt32Array, j: Variant, w: Variant, forme: Array, mt: Material, lod := {}) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = i
	if c != null: a[Mesh.ARRAY_COLOR] = c
	if j == null:                     # tutto sull'osso della testa
		var bj := PackedInt32Array(); bj.resize(p.size() * 4); bj.fill(_capo); var bw := PackedFloat32Array(); bw.resize(p.size() * 4); bw.fill(0.25); a[Mesh.ARRAY_BONES] = bj; a[Mesh.ARRAY_WEIGHTS] = bw
	else: a[Mesh.ARRAY_BONES] = j; a[Mesh.ARRAY_WEIGHTS] = w
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, forme, lod); me.surface_set_material(me.get_surface_count() - 1, mt)
static var _capo := 0

static var _mo := {}                # quali punti sposta un'espressione: gli altri restano dove sono
static func _mossi(d: PackedVector3Array) -> PackedInt32Array:
	var o := PackedInt32Array()
	for i in d.size(): if d[i].length_squared() > 1e-12: o.append(i)
	return o
static func _forme(k: String, quali: Array, v: PackedVector3Array, n: PackedVector3Array) -> Array:
	## le espressioni, intere: posizione e normale di ogni punto a espressione piena. Le sole differenze non vanno bene:
	## la scheda conserva ogni normale come direzione, una differenza nulla diventava una direzione qualunque e il volto si scuriva
	var out := []
	for f in quali:
		var p := v.duplicate(); var m := n.duplicate(); var c: String = k + "/" + f
		if not _mo.has(c): var d0: PackedVector3Array = comune(k + "/d_" + f); var q0 = comune(k + "/n_" + f); _mo[c] = [_mossi(d0), d0, _mossi(q0) if q0 != null else PackedInt32Array(), q0]
		var o: Array = _mo[c]; var d: PackedVector3Array = o[1]
		for i in (o[0] as PackedInt32Array): p[i] += d[i]
		if o[3] != null: var e: PackedVector3Array = o[3]; for i in (o[2] as PackedInt32Array): m[i] = (m[i] + e[i]).normalized()
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = m; out.append(a)
	return out
static func _vuota(quali: Array) -> ArrayMesh:
	var m := ArrayMesh.new(); m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for f in quali: m.add_blend_shape(f)
	return m

static var _pl := {}
static func _pelo(me: ArrayMesh, k: String, v: PackedVector3Array, n: PackedVector3Array, mt: Material) -> void:
	## la barba: lo stesso pezzo di viso ripetuto a strati, lo shader li allontana dalla pelle
	var da: PackedInt32Array = comune(k + "/da"); var st: int = comune(k + "/s")[0]; var N := da.size(); var FB := ["bocca", "o", "sorriso"]
	if not _pl.has(k):
		var u0: PackedVector2Array = comune(k + "/uv"); var m: PackedFloat32Array = comune(k + "/m"); var l: PackedFloat32Array = comune(k + "/l"); var i0: PackedInt32Array = comune(k + "/i"); var u := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
		for s in st:
			var t: float = (s + 0.15) / st; u.append_array(u0)
			for q in N: c.append(Color(t, m[q], l[q] / LUNGO))
			for q in i0: ix.append(q + s * N)
		var fo := []; var nv := (comune("viso/id") as PackedInt32Array).size()
		for f in FB:
			var d0: PackedVector3Array = comune("viso/d_" + f); var d := PackedVector3Array()
			for q in da: d.append(d0[q] if q < nv else Vector3.ZERO)
			fo.append([_mossi(d), d])
		_pl[k] = [u, c, ix, fo]
	var p0 := PackedVector3Array(); var n0 := PackedVector3Array(); var p := PackedVector3Array(); var nn := PackedVector3Array()
	for q in da: p0.append(v[q]); n0.append(n[q])
	for s in st: p.append_array(p0); nn.append_array(n0)
	var fo := []
	for q in _pl[k][3]:
		var p1 := p0.duplicate(); var d: PackedVector3Array = q[1]; var e := PackedVector3Array()
		for i in (q[0] as PackedInt32Array): p1[i] += d[i]
		for s in st: e.append_array(p1)
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = e; a[Mesh.ARRAY_NORMAL] = nn; fo.append(a)
	(mt as ShaderMaterial).set_shader_parameter("giu", comune(k + "/g")[0]); _sup(me, p, nn, _pl[k][0], _pl[k][1], _pl[k][2], null, null, fo, mt)

static func _testa(id: String) -> Dictionary:
	if _mc.has(id): return _mc[id]
	var d: Dictionary = dati()[id]; var t := leggi(d.get("come", id)); var tp: Dictionary = t.h.tipo; var vp: PackedVector3Array = pezzo(t, "viso_p"); var vn: PackedVector3Array = pezzo(t, "viso_n"); var np: PackedVector3Array = pezzo(t, "nuca_p"); var nn: PackedVector3Array = pezzo(t, "nuca_n")
	var viso := _vuota(FORME); _sup(viso, vp, vn, comune("viso/uv"), pezzo(t, "viso_c"), comune("viso/i"), comune("viso/j"), comune("viso/w"), _forme("viso", FORME, vp, vn), _tinta("cute", d), _lods("viso"))
	for q in [["denti", "denti"], ["sopra", tp.sopra], ["ciglia", tp.ciglia]]: var p: PackedVector3Array = pezzo(t, q[0] + "_p"); var pn: PackedVector3Array = pezzo(t, q[0] + "_n"); _sup(viso, p, pn, comune(q[1] + "/uv"), null, comune(q[1] + "/i"), null, null, _forme(q[1], FORME, p, pn), _tinta(q[1], d))
	var capo := ArrayMesh.new(); _sup(capo, np, nn, comune("nuca/uv"), pezzo(t, "nuca_c"), comune("nuca/i"), comune("nuca/j"), comune("nuca/w"), [], _tinta("cute", d), _lods("nuca"))
	if tp.has("cap"): _sup(capo, pezzo(t, "cap_p"), pezzo(t, "cap_n"), comune(tp.cap + "/uv"), comune(tp.cap + "/c") if _com.h.has(tp.cap + "/c") else null, comune(tp.cap + "/i"), comune(tp.cap + "/j"), comune(tp.cap + "/w"), [], _tinta(String(tp.cap).trim_suffix("_h").trim_suffix("_f"), d), _lods(tp.cap))
	for k in _com.h:
		if not String(k).ends_with("/uv") or not String(k).contains("#"): continue
		var q: PackedStringArray = String(k).trim_suffix("/uv").split("#"); var b: String = String(k).trim_suffix("/uv")
		if q[0] in tp.get("acc", []): _sup(capo, comune(b + "/p"), comune(b + "/n"), comune(k), comune(b + "/c"), comune(b + "/i"), null, null, [], _tinta(q[2], d))
		elif q[0] == tp.get("suo", ""): _sup(capo, pezzo(t, "suo%s_p" % q[1]), pezzo(t, "suo%s_n" % q[1]), comune(k), comune(b + "/c"), comune(b + "/i"), null, null, [], _tinta(q[2], d))
	var out := {"viso": viso, "capo": capo, "barba": null, "occhi": pezzo(t, "occhi")}
	if tp.has("pelo"):
		var ba := _vuota(["bocca", "o", "sorriso"]); var av := vp.duplicate(); av.append_array(np); var an := vn.duplicate(); an.append_array(nn); _pelo(ba, tp.pelo, av, an, _tinta("pelo", d))
		if tp.has("ciocche"): var p: PackedVector3Array = pezzo(t, "ciocche_p"); var pn: PackedVector3Array = pezzo(t, "ciocche_n"); _sup(ba, p, pn, comune(tp.ciocche + "/uv"), null, comune(tp.ciocche + "/i"), null, null, _forme(tp.ciocche, ["bocca", "o", "sorriso"], p, pn), _tinta("barba_ciocche", d))
		out.barba = ba
	_mc[id] = out; return out

static func _occhio(b: String) -> ArrayMesh:
	var k := "occhio_" + b
	if not _mc.has(k): var me := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = comune(k + "/p"); a[Mesh.ARRAY_NORMAL] = comune(k + "/n"); a[Mesh.ARRAY_TEX_UV] = comune(k + "/uv"); a[Mesh.ARRAY_INDEX] = comune(k + "/i"); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _mc[k] = me
	return _mc[k]

static var _corpi := {}
static func _scena_corpo(n: String) -> PackedScene:
	## i corpi restano pronti finche' si resta sulla stessa mappa: rileggerli dal disco ogni volta fa scattare il gioco
	if not _corpi.has(n): _corpi[n] = load("res://assets/models/corpi/" + n + ".glb")
	return _corpi[n]
static func scorda() -> void: _corpi.clear()

static func crea(id: String) -> Node3D:
	## la persona intera. Metadati: mosse (maglie con le espressioni) e occhi (i due nodi)
	var d: Dictionary = dati()[id]; if id == "eroe": d = load("res://game/mago.gd").attore(d)
	var c: Node3D = _scena_corpo(String(d.c)).instantiate(); var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]; var co: MeshInstance3D = c.find_children("*", "MeshInstance3D", true, false)[0]
	for i in co.mesh.get_surface_count(): var b: Material = co.mesh.surface_get_material(i); co.set_surface_override_material(i, _tinta(b.resource_name, d, b))
	if not d.has("testa"): return c
	_capo = sk.find_bone("Head"); var t := _testa(id); var mosse := []; var occhi := []
	for q in ["viso", "capo", "barba"]:
		if t[q] == null: continue
		var m := MeshInstance3D.new(); m.name = q; m.mesh = t[q]; m.skin = co.skin; co.get_parent().add_child(m); m.skeleton = co.skeleton; if q != "capo": mosse.append(m)
	var at := BoneAttachment3D.new(); at.bone_name = "Head"; at.name = "occhi"; sk.add_child(at); var hr := sk.get_bone_global_rest(_capo).affine_inverse(); var o: PackedFloat32Array = t.occhi
	for i in 2:
		var m := MeshInstance3D.new(); m.mesh = _occhio("lr"[i]); m.material_override = Mats.prendi("occhio_" + String(d.occhi)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; at.add_child(m); m.transform = hr * Transform3D(Basis.from_scale(Vector3.ONE * o[i * 4 + 3]), Vector3(o[i * 4], o[i * 4 + 1], o[i * 4 + 2])); m.set_meta("base", m.transform); occhi.append(m)
	c.set_meta("mosse", mosse); c.set_meta("occhi", occhi); return c
