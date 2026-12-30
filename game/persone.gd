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
	if m is ShaderMaterial and m.shader == Mats.sh("chioma"):       # i capelli hanno un secondo passaggio, per le punte
		var p := ShaderMaterial.new(); p.shader = Mats.sh("chioma_m"); p.render_priority = 1; p.set_shader_parameter("tex", m.get_shader_parameter("tex"))
		for q in par: p.set_shader_parameter(q, par[q])
		m.set_meta("punte", p); _punta(m, 3 if Mats.rilievo > 0.5 else 0)
	_cm[k] = m; return m
static func _punta(m: ShaderMaterial, q: int) -> void: m.next_pass = m.get_meta("punte") if q >= 2 else null; m.set_shader_parameter("morbida", 1.0 if q >= 2 else 0.0)
static func qualita(q: int) -> void:
	for k in _cm: if _cm[k].has_meta("punte"): _punta(_cm[k], q)

static func eta(d: Dictionary) -> String:
	## quale pelle: giovane, matura, vecchia; uomo o donna
	var t: Dictionary = d.get("testa", {}); var e := float(t.get("eta", 1.0)); return ("g" if e < 1.30 else ("m" if e < 1.72 else "v")) + String(t.get("sesso", "m"))
static func tintura(c: Color, n := "") -> Color:
	## i colori delle erbe e delle terre: niente tinte da pennarello
	var s := c.s; var v := c.v
	if n == "lana3" or n == "lino3": return Color.from_hsv(c.h, s * (0.35 if n == "lana3" else 0.48), clampf(v * 0.42, 0.09, 0.30))          # calzoni e calze: bruni, grigi, blu spento
	if n.begins_with("lino"): return Color.from_hsv(c.h, s * 0.45, clampf(v * 0.35 + 0.42, 0.40, 0.80))
	if n == "oro": return Color.from_hsv(c.h, s * 0.80, clampf(v, 0.3, 0.80))
	return Color.from_hsv(c.h, s * (0.72 if n.begins_with("vell") else 0.58), clampf(v * 0.80, 0.175, 0.62))

static func _tinta(n: String, d: Dictionary, b: Material = null) -> Material:
	## ogni superficie ha un nome: qui prende il colore di questa persona
	var v: Array = d.v; var peli := Color.html(d.peli); var rame := smoothstep(0.35, 0.75, peli.s) * smoothstep(0.075, 0.045, peli.h)
	if peli.v > 0.70: peli = Color.from_hsv(peli.h, peli.s, 0.70 + (peli.v - 0.70) * 0.25)      # il bianco dei vecchi non e' una lampadina
	peli = Color.from_hsv(lerpf(peli.h, 0.070, rame * 0.6), peli.s * (1.0 - 0.30 * peli.s) * (1.0 - 0.20 * rame), peli.v * 0.94)      # i capelli veri sono piu' smorti di come li si scrive
	if n == "cute": return _mat("cute" + eta(d), {"tono": Color.html(d.pelle)})
	if Mats.e_panno(n) and not n.begins_with("cuoio") and n != "maglia" and n != "acciaioP": return _mat(n, {"colore": tintura(Color.html(v[int(n.trim_suffix("r").trim_suffix("o").right(1)) - 1]), n), "oro": tintura(Color.html(d.oro), "oro")})
	if n.begins_with("stoffa"): return _mat(n, {"colore": tintura(Color.html(v[clampi(int(n.right(1)) - 1, 0, 2) if n != "stoffaG" else 2]), "vell")})
	if n == "ricamo": return _mat(n, {"colore": tintura(Color.html(v[0]), "vell"), "oro": tintura(Color.html(d.oro), "oro")})
	if n == "barba": return _mat(n, {"colore": peli, "corta": {"corta": 1.0, "pizzetto": 0.8, "ispida": 0.45, "piena": 0.6}.get(String(d.get("testa", {}).get("barba", "")), 0.35)})
	if n.begins_with("cap_"): return _mat(n, {"colore": peli})
	if n.begins_with("sopra_"): return _mat(n, {"colore": peli.lerp(Color(0.10, 0.07, 0.05), 0.18).lerp(Color.html(d.pelle), 0.20), "lucido": 0.35, "corta": 0.5})
	if n.begins_with("ciglia"): return _mat(n, {"colore": Color(0.09, 0.06, 0.045) if n == "ciglia_f" else Color(0.16, 0.11, 0.085)})
	if n.begins_with("MI_"): return Mats.prendi(n + "#" + String(d.get("t", "808080")))
	return Mats.prendi(n, b)

static func _sup(me: ArrayMesh, p: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, c: Variant, i: PackedInt32Array, j: Variant, w: Variant, forme: Array, tinta: String, lod := {}, tg: Variant = null) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = i
	if c != null: a[Mesh.ARRAY_COLOR] = c
	if tg != null: a[Mesh.ARRAY_TANGENT] = tg
	if j == null:                     # tutto sull'osso della testa
		var bj := PackedInt32Array(); bj.resize(p.size() * 4); bj.fill(_capo); var bw := PackedFloat32Array(); bw.resize(p.size() * 4); bw.fill(0.25); a[Mesh.ARRAY_BONES] = bj; a[Mesh.ARRAY_WEIGHTS] = bw
	else: a[Mesh.ARRAY_BONES] = j; a[Mesh.ARRAY_WEIGHTS] = w
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, forme, lod); me.set_meta("tinte", me.get_meta("tinte", []) + [tinta])
static var _capo := 0

static var _mo := {}                # quali punti sposta un'espressione: gli altri restano dove sono
static func _mossi(d: PackedVector3Array) -> PackedInt32Array:
	var o := PackedInt32Array()
	for i in d.size(): if d[i].length_squared() > 1e-12: o.append(i)
	return o
static func _forme(k: String, quali: Array, v: PackedVector3Array, n: PackedVector3Array, tg: Variant = null) -> Array:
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
		if tg != null: a[Mesh.ARRAY_TANGENT] = tg
	return out
static func _vuota(quali: Array) -> ArrayMesh:
	var m := ArrayMesh.new(); m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for f in quali: m.add_blend_shape(f)
	return m

static func _testa(id: String) -> Dictionary:
	## id: la faccia. Le tinte le mette crea()
	if _mc.has(id): return _mc[id]
	var t := leggi(id); var tp: Dictionary = t.h.tipo; var vp: PackedVector3Array = pezzo(t, "viso_p"); var vn: PackedVector3Array = pezzo(t, "viso_n"); var np: PackedVector3Array = pezzo(t, "nuca_p"); var nn: PackedVector3Array = pezzo(t, "nuca_n")
	var viso := _vuota(FORME); _sup(viso, vp, vn, comune("viso/uv"), pezzo(t, "viso_c"), comune("viso/i"), comune("viso/j"), comune("viso/w"), _forme("viso", FORME, vp, vn), "cute", _lods("viso"))
	for q in [["denti", "denti"], ["sopra", tp.sopra], ["ciglia", tp.ciglia]]:
		var k: String = q[1]; var fili: bool = _com.h.has(k + "/tg"); var p: PackedVector3Array = pezzo(t, q[0] + "_p"); var pn: PackedVector3Array = comune(k + "/n0") if fili else pezzo(t, q[0] + "_n"); var tg: Variant = comune(k + "/tg") if fili else null
		_sup(viso, p, pn, comune(k + "/uv"), comune(k + "/c") if fili else null, comune(k + "/i"), null, null, _forme(k, FORME, p, pn, tg), k, _lods(k) if fili else {}, tg)
	var capo := ArrayMesh.new(); _sup(capo, np, nn, comune("nuca/uv"), pezzo(t, "nuca_c"), comune("nuca/i"), comune("nuca/j"), comune("nuca/w"), [], "cute", _lods("nuca"))
	if tp.has("cap"):
		var k: String = tp.cap; var fili: bool = _com.h.has(k + "/tg")      # a ciocche: verso e normale di ogni punto sono uguali per tutti
		_sup(capo, pezzo(t, "cap_p"), comune(k + "/n0") if fili else pezzo(t, "cap_n"), comune(k + "/uv"), comune(k + "/c") if fili else null, comune(k + "/i"), comune(k + "/j"), comune(k + "/w"), [], k.trim_suffix("_h").trim_suffix("_f"), _lods(k), comune(k + "/tg") if fili else null)
	for k in _com.h:
		if not String(k).ends_with("/uv") or not String(k).contains("#"): continue
		var q: PackedStringArray = String(k).trim_suffix("/uv").split("#"); var b: String = String(k).trim_suffix("/uv")
		if q[0] in tp.get("acc", []): _sup(capo, comune(b + "/p"), comune(b + "/n"), comune(k), comune(b + "/c"), comune(b + "/i"), null, null, [], q[2])
		elif q[0] == tp.get("suo", ""): _sup(capo, pezzo(t, "suo%s_p" % q[1]), pezzo(t, "suo%s_n" % q[1]), comune(k), comune(b + "/c"), comune(b + "/i"), null, null, [], q[2])
	var out := {"viso": viso, "capo": capo, "barba": null, "occhi": pezzo(t, "occhi")}
	if tp.has("barba"):
		var k: String = tp.barba; var ba := _vuota(["bocca", "o", "sorriso"]); var p: PackedVector3Array = pezzo(t, "barba_p"); var pn: PackedVector3Array = comune(k + "/n0"); var tg: PackedFloat32Array = comune(k + "/tg")
		_sup(ba, p, pn, comune(k + "/uv"), comune(k + "/c"), comune(k + "/i"), null, null, _forme(k, ["bocca", "o", "sorriso"], p, pn, tg), "barba", _lods(k), tg); out.barba = ba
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
	_capo = sk.find_bone("Head"); var t := _testa(d.get("come", id)); var mosse := []; var occhi := []
	for q in ["viso", "capo", "barba"]:
		if t[q] == null: continue
		var m := MeshInstance3D.new(); m.name = q; m.mesh = t[q]; var ti: Array = t[q].get_meta("tinte", []); for i in ti.size(): m.set_surface_override_material(i, _tinta(ti[i], d))
		m.skin = co.skin; co.get_parent().add_child(m); m.skeleton = co.skeleton; if q != "capo": mosse.append(m)
	var at := BoneAttachment3D.new(); at.bone_name = "Head"; at.name = "occhi"; sk.add_child(at); var hr := sk.get_bone_global_rest(_capo).affine_inverse(); var o: PackedFloat32Array = t.occhi
	for i in 2:
		var m := MeshInstance3D.new(); m.mesh = _occhio("lr"[i]); m.material_override = Mats.prendi("occhio_" + String(d.occhi)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; at.add_child(m); m.transform = hr * Transform3D(Basis.from_scale(Vector3.ONE * o[i * 4 + 3]), Vector3(o[i * 4], o[i * 4 + 1], o[i * 4 + 2])); m.set_meta("base", m.transform); occhi.append(m)
	c.set_meta("mosse", mosse); c.set_meta("occhi", occhi); return c
