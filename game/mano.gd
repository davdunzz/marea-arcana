extends Node3D
## La mano in prima persona: manica, polsino, anello, bacchetta e un gesto per ogni incantesimo.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Mago = preload("res://game/mago.gd")
const P := "res://assets/models/personaggi/"
const POLSO := Vector3(0.1765, -0.1099, -0.3132)      # dove si piega il polso
const GOMITO := Vector3(0.2752, -0.2243, -0.1026)
const ASSE := Vector3(-0.3404, 0.4205, -0.8410)       # direzione della bacchetta
const BACC := Vector3(0.1410, -0.1068, -0.3804)
const PALMO := Vector3(0.1310, -0.1260, -0.4140)
const LUNGA := 0.285
const OTTICA := 2.1445                                # la stessa di vista.gdshaderinc
const LUMI := [Color(1.0, 0.45, 0.12), Color(0.35, 1.0, 0.75), Color(0.68, 0.38, 1.0), Color(1.0, 0.48, 0.36), Color(0.55, 0.78, 1.0), Color(1.0, 0.84, 0.50), Color(1.0, 0.80, 0.35), Color(0.30, 1.0, 0.88)]
# ogni passo: secondi, braccio (gradi x y z), spostamento (centimetri), polso (gradi), dita (0 riposo, 1 strette, -1 aperte)
const GESTI := {
	"lux": [[0.10, 5, 0, 0, 0, 1.2, -0.5, 16, -4, 6, 0.1], [0.26, 7, 3, 0, 0, 2.0, -1.0, 24, 8, -8, -0.2], [0.75, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"vis": [[0.08, 2, 4, 0, -1.0, 0.8, -3.5, -8, 6, 0, 0.3], [0.30, 3, 3, 0, -0.6, 1.0, -3.0, -4, 2, 5, 0.0], [0.70, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"ignis": [[0.05, 7, -5, -4, 0.6, 1.2, 1.6, 18, -10, -10, 0.5], [0.13, 0, 9, 5, -2.2, 1.0, -5.0, -9, 14, 12, 0.7], [0.30, 0, 6, 3, -1.2, 0.5, -2.6, -5, 8, 6, 0.2], [0.62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"ventus": [[0.05, 2, -9, -6, 2.0, 0.6, 0.6, 4, -22, -14, 0.2], [0.20, 3, 16, 8, -4.5, 0.8, -2.6, 2, 30, 16, 0.0], [0.42, 1, 8, 4, -2.0, 0.2, -1.0, 0, 12, 6, -0.1], [0.80, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"nexus": [[0.06, 4, -3, 0, 0.4, 0.4, 2.4, 10, -4, -20, 0.6], [0.14, 1, 4, 0, -1.6, 1.3, -6.5, -6, 6, 34, 0.8], [0.34, 1, 3, 0, -1.0, 0.8, -3.6, -4, 3, 16, 0.3], [0.72, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"scutum": [[0.07, 4, 6, 0, -1.4, 1.0, -1.4, 8, 6, 8, 0.4], [0.18, 9, 10, 6, -3.2, 2.6, -1.8, 34, 6, 18, 0.6], [0.48, 8, 9, 5, -2.8, 2.3, -1.6, 30, 5, 15, 0.5], [0.95, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"gelum": [[0.05, 9, -6, -6, 1.2, 1.6, 0.8, 22, -14, -8, 0.3], [0.17, 0, 11, 8, -3.6, 0.4, -3.6, -12, 20, 12, 0.5], [0.38, 0, 6, 4, -1.8, 0.2, -2.0, -7, 10, 6, 0.2], [0.75, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"fulgur": [[0.09, 13, -2, 0, 0.4, 2.2, 0.4, 28, -4, 0, 0.5], [0.19, 0, 5, 2, -1.8, 0.6, -4.8, -13, 8, 8, 0.9], [0.27, 0, 4, 2, -1.4, 0.6, -3.8, -9, 5, 4, 0.8], [0.44, 0, 2, 1, -0.8, 0.3, -2.4, -7, 3, 3, 0.4], [0.90, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"volatus": [[0.10, 3, 6, 0, -1.0, 0.8, -1.4, -8, 18, 10, 0.1], [0.22, 9, 0, 0, 0, 2.4, -1.6, 24, 6, -6, 0.0], [0.34, 8, -7, -4, 1.4, 2.4, -0.6, 26, -16, -12, 0.0], [0.80, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"prendi": [[0.14, 0, 3, 0, -1.0, 0.6, -6.0, -10, 4, 0, -0.5], [0.30, 0, 2, 0, -0.4, 0.4, -4.0, -4, 2, 6, 0.6], [0.62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"giro": [[0.35, 1, 0, 0, 0, 0.6, 0, 14, 2, 26, -0.3], [0.80, 1, 2, 0, 0, 0.8, 0, 10, 12, -20, 0.2], [1.25, 0, 1, 0, 0, 0.4, 0, 16, -8, 8, -0.2], [1.9, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	"bevi": [[0.25, -10, 0, 0, 1.0, -5.0, 1.0, -10, 0, 0, 0.0], [0.9, -10, 0, 0, 1.0, -5.0, 1.0, -10, 0, 0, 0.0], [1.4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
}
var gomito: Node3D
var polso: Node3D
var piena: Node3D                  # la mano che stringe
var vuota: Node3D                  # la mano nuda
var legno: Node3D                  # la bacchetta
var anelli: Array = []
var gemello: Node3D
var n_bacc := -1
var _sk: Array = []                # scheletri delle due mani
var _rip: Array = []               # pose di riposo delle falangi
var m_pelle: ShaderMaterial
var m_veste: ShaderMaterial
var m_cord: ShaderMaterial
var m_lino: ShaderMaterial
var m_legno: ShaderMaterial
var m_anello: ShaderMaterial
var m_oro: ShaderMaterial
var _g: Array = []                 # gesto in corso
var _tg := 9.0
var _tn := 0.0                     # quanto sta reggendo qualcosa con Vis
var _da: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _pz: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _mol := Vector3.ZERO           # molla che da' peso al braccio: rotazione
var _molv := Vector3.ZERO
var _pos := Vector3.ZERO           # e posizione
var _posv := Vector3.ZERO
var _sto := Vector3.ZERO           # la stoffa resta indietro
var _stov := Vector3.ZERO
var _vp := Vector3.ZERO
var _luce := 0.0
var _col := Color(0.6, 0.8, 1.0)
var _fuoco := 9.0
var _alza := 0.0                   # la mano nuda sale solo per lanciare
var _fermo := 0.0
var _dita := 0.0
var bagnata := 0.0
var _abb := 1.0
var _t := 0.0

static func _m(s: String, par := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = Mats.sh(s)
	for k in par: m.set_shader_parameter(k, par[k])
	return m

static func _metti(p: String, sotto: Node3D, mat, o := Vector3.ZERO) -> Node3D:
	var n: Node3D = (load(p) as PackedScene).instantiate(); sotto.add_child(n); n.position = -o
	for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): q.material_override = mat[str(q.name)] if mat is Dictionary else mat; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.extra_cull_margin = 3.0; q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; q.lod_bias = 8.0
	return n

static func grezza(n: int) -> Node3D:
	## la bacchetta per gli altri maghi e per il banco di Mastro Olmo
	var b: Node3D = (load("res://assets/models/oggetti/bacchetta%d.glb" % n) as PackedScene).instantiate(); var m := _m("bacchetta", {"grana": Mats._tx("mano_grana_n"), "lume": LUMI[n - 1], "carica": 0.3})
	for q: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false): q.material_override = m
	return b

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m_pelle = _m("mano", {"tinta": Mats._tx("mano_d"), "rilievo": Mats._tx("mano_n")}); m_veste = _m("veste_mano", {"strati_d": Mats.arr(Mats.HD + "strati_d.webp"), "strati_n": Mats.arr(Mats.HD + "strati_n.webp"), "rumore": load(Mats.T + "rumore.png"), "ricamo": Mats._tx("mano_ricamo")}); m_cord = _m("cordone"); m_lino = _m("lino")
	var gr := {"grana": Mats._tx("mano_grana_n")}; m_legno = _m("bacchetta_v", gr); m_anello = _m("bacchetta_v", gr); m_oro = _m("bacchetta_v", gr)
	for m in [m_pelle, m_veste, m_cord, m_lino, m_legno, m_anello, m_oro]: (m as ShaderMaterial).render_priority = 100
	gomito = Node3D.new(); add_child(gomito); gomito.position = GOMITO; polso = Node3D.new(); gomito.add_child(polso); polso.position = POLSO - GOMITO
	_metti(P + "veste.glb", gomito, {"manica": m_veste, "cordone": m_cord, "polsino": m_lino}, GOMITO); gemello = _metti(P + "gemello.glb", gomito, m_oro, GOMITO)
	piena = _metti(P + "mano_presa.glb", polso, m_pelle, POLSO); vuota = _metti(P + "mano_aperta.glb", polso, m_pelle, POLSO)
	for h in [piena, vuota]:
		var s: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]; var r := []; for i in s.get_bone_count(): r.append(s.get_bone_rest(i).basis.get_rotation_quaternion()); _sk.append(s); _rip.append(r)
		var b := BoneAttachment3D.new(); b.bone_name = "f2-1"; s.add_child(b); anelli.append(_metti(P + "anello.glb", b, m_anello))
	vesti(); bacchetta(0)

func vesti() -> void:
	## colori scelti dal giocatore, anello della Casa
	var v: Dictionary = Mago.veste(); m_veste.set_shader_parameter("colore", (v.stoffa as Color) if v.luce > 0.0 else load("res://game/persone.gd").tintura(v.stoffa, "vell")); m_veste.set_shader_parameter("fodera", v.fodera); m_veste.set_shader_parameter("aurora", v.aurora); m_pelle.set_shader_parameter("tono", Mago.pelle())
	for m in [m_veste, m_cord, m_lino]: m.set_shader_parameter("filo", v.filo); m.set_shader_parameter("brilla", v.luce)
	var c: bool = G.dati.has("casa"); for a in anelli: (a as Node3D).visible = c
	if c: m_anello.set_shader_parameter("lume", [Color(1.0, 0.66, 0.16), Color(0.10, 0.80, 0.80), Color(0.60, 0.28, 1.0)][int(G.dati.casa) % 3])

func bacchetta(n: int) -> void:
	if n == n_bacc: return
	n_bacc = n; if legno: legno.queue_free(); legno = null
	piena.visible = n > 0; vuota.visible = n <= 0; if n <= 0: return
	legno = _metti("res://assets/models/oggetti/bacchetta%d.glb" % n, polso, m_legno); var x := ASSE.cross(Vector3.UP).normalized(); legno.transform = Transform3D(Basis(x, ASSE, x.cross(ASSE)), BACC - POLSO); m_legno.set_shader_parameter("lume", LUMI[n - 1])

func punta() -> Vector3:
	## la punta vista dalla mano sta nello stesso punto dello schermo anche per il mondo, che ha un altro campo visivo
	var cam := get_parent() as Camera3D; var p: Vector3 = legno.global_transform * Vector3(0, LUNGA, 0) if legno else polso.global_transform * (PALMO - POLSO); p = cam.global_transform.affine_inverse() * p
	var k := OTTICA * tan(deg_to_rad(cam.fov) * 0.5); return cam.global_transform * Vector3(p.x * k, p.y * k, p.z)

func gesto(s: String, c := Color(0, 0, 0, 0)) -> void:
	_g = GESTI.get(s, GESTI.vis); _da = _pz.duplicate(); _tg = 0.0; _fermo = 0.0
	if c.a > 0.0: _col = c; _luce = 1.0; _fuoco = 0.0; _alza = 1.4

func urto(v: Vector3) -> void: _posv += v; _molv += Vector3(v.y, -v.x, v.x) * 3.0

static func _curva(a: float, b: float, k: float) -> float: return lerpf(a, b, k * k * (3.0 - 2.0 * k))

func _agg_gesto(dt: float) -> void:
	_tg += dt; var prima: Array = _da; var t0 := 0.0
	for q: Array in _g:
		if _tg < float(q[0]):
			var k := (_tg - t0) / (float(q[0]) - t0); for i in 10: _pz[i] = _curva(float(prima[i]), float(q[i + 1]), k)
			return
		t0 = q[0]; prima = q.slice(1)
	if not _g.is_empty(): _g = []; _da = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; for i in 10: _pz[i] = 0.0

func aggiorna(dt: float, st: Dictionary) -> void:
	## st: giro (movimento dello sguardo), vel (velocita' nel riferimento della camera), passo, corsa 0-1, abbassa 0-1, tiene (sta reggendo qualcosa), bagna
	dt = minf(dt, 0.05); _t += dt; var v: Vector3 = st.vel; _abb = float(st.abbassa); visible = _abb < 0.97; if not visible: _g = []; _tg = 9.0; return
	_agg_gesto(dt); var cor: float = st.corsa; var pa: float = st.passo; var tiene: bool = st.tiene
	# peso: il braccio segue lo sguardo con una molla, si piega quando ci si sposta e sobbalza quando si atterra
	var acc := (v - _vp) / maxf(dt, 0.004); _vp = v; var giro: Vector2 = st.giro
	_molv += (-_mol * 130.0 - _molv * 17.0 + Vector3(giro.y * 46.0, giro.x * 46.0, giro.x * 26.0 - v.x * 0.55)) * dt; _mol = (_mol + _molv * dt).clampf(-0.32, 0.32)
	_posv += (-_pos * 150.0 - _posv * 15.0 + Vector3(-acc.x * 0.012, -clampf(acc.y, -60.0, 60.0) * 0.022 - v.y * 0.05, -acc.z * 0.010)) * dt; _pos = (_pos + _posv * dt).clampf(-0.06, 0.06)
	_fermo = 0.0 if v.length() > 0.4 or giro.length() > 0.0015 or tiene else _fermo + dt; if _fermo > 14.0 and _g.is_empty() and n_bacc > 0: gesto("giro"); _fermo = -randf_range(8.0, 20.0)
	var res := sin(_t * 1.35); var bx := cos(pa) * (0.0035 + cor * 0.012); var by := absf(sin(pa)) * -(0.004 + cor * 0.012); var fo := clampf(v.length() / 4.0, 0.0, 1.0); bx *= fo; by *= fo
	# a mani nude il braccio riposa e sale solo per la magia
	_alza = maxf(_alza - dt, 0.0) if not tiene else 1.0; var su := smoothstep(0.0, 0.55, _alza) if n_bacc <= 0 else 1.0; var giu := 1.0 - su
	_tn = G.segui(_tn, 1.0 if tiene else 0.0, 9, dt); if tiene: _luce = maxf(_luce, 0.45)
	var z := _pz; if _tn > 0.002: z = []; var re := [2.0, 3.0, 0.0, -0.4, 0.9, -2.8, -4.0 + sin(_t * 2.1) * 2.5, 2.0 + sin(_t * 1.3) * 2.0, 5.0 + sin(_t * 1.6) * 4.0, 0.15]; for i in 10: z.append(lerpf(_pz[i], re[i], _tn))
	var lat := cor * (1.0 - clampf(_luce * 2.0, 0.0, 1.0))
	position = _pos + Vector3(bx + lat * 0.012, by + res * 0.0011 - _abb * 0.20 - lat * 0.020 - giu * 0.030, lat * 0.015)
	rotation = Vector3(_mol.x - _abb * 0.55, _mol.y + lat * 0.10, _mol.z * 0.6)
	gomito.rotation_degrees = Vector3(z[0] + res * 0.25 - giu * 5.0, z[1], z[2]); gomito.position = GOMITO + Vector3(z[3], z[4], z[5]) * 0.01
	polso.rotation_degrees = Vector3(z[6] + res * 0.5 - giu * 26.0 - lat * 10.0, z[7] + sin(_t * 0.8) * 0.5, z[8] + bx * 200.0)
	_dita = G.segui(_dita, float(z[9]) - giu * 0.0, 22, dt); _muovi_dita(giu)
	# la stoffa resta indietro e poi raggiunge il braccio
	var tira := Vector3(-_molv.y * 0.010 - v.x * 0.0022, -absf(_molv.x) * 0.002 + v.y * 0.0015 + sin(pa * 2.0) * 0.004 * cor, v.z * 0.0030) - Vector3(z[7], -z[6], 0) * 0.0004
	_stov += (-(_sto - tira) * 90.0 - _stov * 9.0) * dt; _sto = (_sto + _stov * dt).limit_length(0.035)
	var ven := clampf(v.length() * 0.10 + float(st.vento), 0.12, 1.6); for m in [m_veste, m_cord]: m.set_shader_parameter("spinta", _sto); m.set_shader_parameter("vento_m", ven)
	# magia: la luce scorre nel legno, sulla pelle e nel ricamo
	_luce = maxf(_luce - dt * 1.7, 0.0); _fuoco += dt * 4.2; var li := _luce * _luce; var c := Vector3(_col.r, _col.g, _col.b); for m in [m_pelle, m_veste, m_cord, m_lino]: m.set_shader_parameter("magia", Color(c.x * li, c.y * li, c.z * li))
	m_legno.set_shader_parameter("carica", 0.16 + 0.05 * sin(_t * 1.9) + li * 0.9); m_legno.set_shader_parameter("fuoco", _fuoco if _fuoco < 1.15 else 0.0); m_anello.set_shader_parameter("carica", 0.10 + li * 0.6)
	var bg: float = st.bagna; bagnata = move_toward(bagnata, bg, dt * (3.0 if bg > bagnata else 0.025)); m_pelle.set_shader_parameter("bagnata", bagnata); m_veste.set_shader_parameter("bagnata", bagnata)

func _muovi_dita(giu: float) -> void:
	var i := 0 if n_bacc > 0 else 1; var s: Skeleton3D = _sk[i]; var r: Array = _rip[i]; var a := _dita * (5.0 if i == 0 else 16.0) + giu * 15.0
	for k in range(1, 16):
		var d := (k - 1) / 3; var f := (k - 1) % 3; var on := sin(_t * 1.1 + d * 0.9) * (0.5 if i == 0 else 1.6); var pe: float = [0.35, 0.55, 0.8, 1.0, 1.15][d] if i == 0 else [0.45, 0.8, 1.0, 1.1, 1.2][d]
		s.set_bone_pose_rotation(k, (r[k] as Quaternion) * Quaternion(Vector3.RIGHT, deg_to_rad((a + on) * pe * (0.7 if f == 0 else 1.0))))
