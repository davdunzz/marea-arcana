extends RefCounted
## Il volto di una persona: ciglia che battono, occhi che seguono, labbra che dicono le lettere, umore.
const F := {"bocca": 0, "o": 1, "sorriso": 2, "triste": 3, "palpebre": 4, "sopra": 5, "cipiglio": 6}
const UMORI := {"sereno": {"sorriso": 0.34, "sopra": 0.22}, "lieto": {"sorriso": 0.80, "sopra": 0.35}, "triste": {"triste": 0.85, "palpebre": 0.12}, "arrabbiato": {"cipiglio": 0.95, "triste": 0.25}, "sorpreso": {"sopra": 1.0, "bocca": 0.22}, "paura": {"sopra": 0.85, "triste": 0.6, "bocca": 0.12}, "serio": {"cipiglio": 0.32}, "curioso": {"sopra": 0.62, "sorriso": 0.18}, "dorme": {"palpebre": 1.0}}
const LETTERE := {"a": [0.80, 0.0, 0.05], "à": [0.85, 0.0, 0.05], "e": [0.52, 0.0, 0.22], "è": [0.62, 0.0, 0.18], "é": [0.50, 0.0, 0.22], "i": [0.26, 0.0, 0.36], "ì": [0.28, 0.0, 0.36], "o": [0.36, 0.75, 0.0], "ò": [0.46, 0.70, 0.0], "u": [0.14, 1.0, 0.0], "ù": [0.16, 1.0, 0.0], "m": [0.0, 0.0, 0.0], "b": [0.0, 0.0, 0.0], "p": [0.0, 0.0, 0.0], " ": [0.04, 0.0, 0.0], ",": [0.0, 0.0, 0.0], ".": [0.0, 0.0, 0.0]}
const BOCCHE := {"a": [0.80, 0.0, 0.05], "e": [0.54, 0.0, 0.22], "i": [0.28, 0.0, 0.36], "o": [0.42, 0.72, 0.0], "u": [0.18, 1.0, 0.0], "m": [0.0, 0.10, 0.04], "f": [0.09, 0.0, 0.12], "n": [0.24, 0.04, 0.08]}
var viso: MeshInstance3D
var barba: MeshInstance3D
var occhi: Array = []
var umore := "sereno"
var base := "sereno"
var _v := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var _lab := [0.0, 0.0, 0.0]
var _tl := 0.0
var _batti := randf_range(0.5, 4.0)
var _palp := 0.0
var _sg := Vector2.ZERO            # sguardo attuale (orizzontale, verticale)
var _sm := Vector2.ZERO
var _ts := 0.0

func _init(mod: Node3D) -> void:
	for m in mod.get_meta("mosse", []):
		if m.name == "viso": viso = m
		else: barba = m
	occhi = mod.get_meta("occhi", [])

static func da_testo(t: String) -> String:
	## l'umore di una battuta, letto dalla punteggiatura
	if t.contains("?!") or t.contains("!?"): return "sorpreso"
	if t.ends_with("?"): return "curioso"
	if t.contains("!"): return "lieto"
	if t.ends_with("…"): return "triste"
	return ""

func lettera(c: String) -> void:
	c = c.to_lower(); _lab = LETTERE.get(c, [0.20, 0.05, 0.05]); _tl = 0.13

func suona(c: String, f: float) -> void:
	## la bocca segue la registrazione: che forma, e quanto forte
	if c == "": _tl = minf(_tl, 0.03); return
	var q: Array = BOCCHE[c]; _lab = [minf(q[0] * lerpf(0.42, 0.95, f), 1.0 if barba == null else 0.55), q[1] * lerpf(0.7, 1.0, f), q[2]]; _tl = 0.11

func agg(dt: float, guarda: Vector3, nodo: Node3D) -> void:
	if viso == null: return
	_tl -= dt; if _tl <= 0.0: _lab = [0.0, 0.0, 0.0]
	_batti -= dt
	if _batti <= 0.0: _palp = 1.0; _batti = randf_range(2.2, 6.5) if randf() > 0.15 else 0.28
	_palp = maxf(_palp - dt * 7.5, 0.0); var u: Dictionary = UMORI.get(umore, {}); var k := 1.0 - exp(-dt * 6.0); var kl := 1.0 - exp(-dt * 22.0)
	for n in F:
		var i: int = F[n]; var m: float = u.get(n, 0.0)
		if i < 3 and _tl > 0.0: m = maxf(_lab[i], m * 0.5) if i == 2 else _lab[i]
		_v[i] = lerpf(_v[i], m, kl if i < 2 else k); var w := _v[i]
		if i == 4: w = maxf(w, 1.0 - absf(_palp * 2.0 - 1.0))
		viso.set_blend_shape_value(i, w); if barba and i < 3: barba.set_blend_shape_value(i, w)
	# occhi: guardano te, oppure vagano a piccoli scatti
	_ts -= dt; if _ts <= 0.0: _ts = randf_range(0.6, 2.8); _sm = Vector2(randf_range(-0.30, 0.30), randf_range(-0.10, 0.08)) if guarda == Vector3.INF else Vector2(randf_range(-0.05, 0.05), randf_range(-0.03, 0.03))
	if occhi.is_empty(): return
	var at: Node3D = occhi[0].get_parent(); var mira := _sm
	if guarda != Vector3.INF:
		var b: Transform3D = at.global_transform * (occhi[0].get_meta("base") as Transform3D); var l := (b.basis.orthonormalized().inverse() * (guarda - b.origin)).normalized()
		if l.z > 0.25: mira = Vector2(clampf(atan2(l.x, l.z), -0.48, 0.48), clampf(asin(clampf(l.y, -1, 1)), -0.30, 0.30)) + _sm
	_sg = _sg.lerp(mira, 1.0 - exp(-dt * 16.0)); var r := Basis(Vector3.UP, _sg.x) * Basis(Vector3.RIGHT, -_sg.y)
	for o in occhi: var b0: Transform3D = o.get_meta("base"); o.transform = Transform3D(b0.basis * r, b0.origin)
