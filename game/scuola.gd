extends Node3D
## L'interno di Astralba: stanze con la luce gia' cotta nei vertici, porte, scala che gira, abitanti, punti delle Case.
## Le stanze stanno in una "tasca" molto sopra il castello: si entra dalle porte, con una dissolvenza.
const G = preload("res://game/g.gd")
const Spiragli = preload("res://game/spiragli.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Npc = preload("res://game/npc.gd")
const Testi = preload("res://game/testi.gd")
const Testi2 = preload("res://game/testi2.gd")
const Lampade = preload("res://game/lampade.gd"); const Sonde = preload("res://game/sonde.gd")
const STRATO := 1 << 10            # le superfici con la luce cotta: le luci "di scena" non le toccano
const ALTO := 700.0
const LUCE := 0.76                 # quanto pesa la luce cotta
const STANZE := {
	"scale": {"t": "Salone delle Scale", "s": "Centoquarantadue, e una che non conta", "a": Vector3(-13.3, -1.5, -14.6), "b": Vector3(13.2, 29, 14.6), "y": 0.0, "v": ["biblioteca", "pozioni", "duelli", "comune", "studio"], "amb": Color(0.95, 0.80, 0.66), "e": 0.52, "k": 1.30},
	"biblioteca": {"t": "Biblioteca", "s": "Si prega di non svegliare i libri", "a": Vector3(-52.6, 6.0, -9.8), "b": Vector3(-13.3, 21.5, 9.8), "y": 7.0, "v": ["scale"], "amb": Color(0.95, 0.79, 0.62), "e": 0.46},
	"pozioni": {"t": "Aula di Pozioni", "s": "Lavarsi le mani. Contarle", "a": Vector3(-38.8, -5.0, -10.2), "b": Vector3(-12.6, 4.4, 10.2), "y": -4.0, "v": ["scale"], "amb": Color(0.72, 0.86, 0.66), "e": 0.34, "k": 0.70, "luce": Color(0.92, 1.0, 0.80), "le": 0.7},
	"duelli": {"t": "Sala dei Duelli", "s": "Prima l'inchino, poi il resto", "a": Vector3(13.2, -1.0, -8.8), "b": Vector3(50.8, 12.6, 8.8), "y": 0.0, "v": ["scale"], "amb": Color(0.95, 0.82, 0.68), "e": 0.48},
	"comune": {"t": "Sala Comune", "s": "", "a": Vector3(-10.4, 6.0, 13.2), "b": Vector3(10.4, 14.4, 34.2), "y": 7.0, "v": ["scale"], "amb": Color(1.0, 0.80, 0.60), "e": 0.48, "k": 1.16, "kf": 3.2},
	"studio": {"t": "Studio della Preside", "s": "Bussare. Anche se è aperto", "a": Vector3(13.2, 13.0, -7.0), "b": Vector3(27.2, 22.5, 7.0), "y": 14.0, "v": ["scale"], "amb": Color(0.95, 0.82, 0.68), "e": 0.46},
	"cripta": {"t": "Sotto la scala", "s": "Dove non porta nessuno", "a": Vector3(-10.5, -92, -164), "b": Vector3(10.5, -38, -18), "y": -60.0, "v": [], "amb": Color(0.50, 0.60, 0.95), "e": 0.12, "luce": Color(0.55, 0.66, 1.0), "le": 0.22},
	"muto": {"t": "Il Mare Muto", "s": "", "a": Vector3(-80, -260, -80), "b": Vector3(80, -140, 80), "y": -200.0, "v": [], "amb": Color(0.35, 0.45, 0.95), "e": 0.30, "luce": Color(0.62, 0.70, 1.0), "le": 0.55}}
# porte interne: fra quali stanze, dove, verso
const PORTE := {
	"biblioteca": {"st": ["scale", "biblioteca"], "p": Vector3(-13.25, 7, 0), "y": 90.0, "t": "Biblioteca"},
	"pozioni": {"st": ["scale", "pozioni"], "p": Vector3(-12.72, 0, 0), "y": 90.0, "t": "Sotterranei · Pozioni"},
	"duelli": {"st": ["scale", "duelli"], "p": Vector3(13.0, 0, 0), "y": 90.0, "t": "Sala dei Duelli"},
	"comune": {"st": ["scale", "comune"], "p": Vector3(0, 7, 13.25), "y": 0.0, "t": "Sala Comune"},
	"studio": {"st": ["scale", "studio"], "p": Vector3(13.0, 14, 0), "y": 90.0, "t": "Studio della Preside"}}
# porte verso l'esterno: posto dentro (e verso di marcia uscendo), posto nel castello
const USCITE := {
	"sala": {"t": "Sala Grande", "st": "scale", "p": Vector3(0, 0, 12.75), "y": 0.0},
	"cortile": {"t": "Cortile", "st": "scale", "p": Vector3(0, 0, -12.75), "y": 180.0},
	"torre": {"t": "Torre dell'Astronomia", "st": "scale", "p": Vector3(0, 14, -12.75), "y": 180.0}}
const NODI := {
	"sala": Vector3(0, 0, 11.0), "cortile": Vector3(0, 0, -11.0), "poz": Vector3(-11.0, 0, 0), "due": Vector3(11.0, 0, 0), "sc0": Vector3(0, 0, 4.9), "so": Vector3(-6, 0, 5.6), "se": Vector3(6, 0, 5.6), "no": Vector3(-6, 0, -7), "ne": Vector3(6, 0, -7),
	"n1": Vector3(0, 7, -10.4), "nw1": Vector3(-10.4, 7, -10.4), "w1": Vector3(-10.4, 7, 0), "sw1": Vector3(-10.4, 7, 10.4), "s1": Vector3(0, 7, 10.4), "se1": Vector3(10.4, 7, 10.4), "e1": Vector3(10.4, 7, 0), "ne1": Vector3(7.8, 7, -10.4), "ne1b": Vector3(10.4, 7, -10.4),
	"s2b": Vector3(7.8, 14, 10.2), "se2": Vector3(10.4, 14, 10.4), "e2": Vector3(10.4, 14, 0), "ne2": Vector3(10.4, 14, -10.4), "n2": Vector3(0, 14, -10.4), "nw2": Vector3(-9.75, 14, -10.2), "w2": Vector3(-9.75, 14, 0), "sw2": Vector3(-10.4, 14, 10.4), "s2": Vector3(0, 14, 10.4), "k0": Vector3(-11.2, 14, 8.3), "k1": Vector3(-11.2, 19.9, -5.9), "k2": Vector3(-11.2, 19.9, -6.9),
	"b0": Vector3(-14.6, 7, 0), "b1": Vector3(-17.2, 7, 2.5), "b2": Vector3(-24.6, 7, 2.7), "b3": Vector3(-30.6, 7, 2.7), "b4": Vector3(-36.6, 7, 2.7), "b5": Vector3(-44.2, 7, 0), "b2n": Vector3(-24.6, 7, -2.7), "b3n": Vector3(-30.6, 7, -2.7), "b4n": Vector3(-36.6, 7, -2.7), "bs": Vector3(-16.4, 7, 6.4), "bs0": Vector3(-15.8, 7, 8.25), "bs1": Vector3(-26.7, 12.4, 8.25), "bg1": Vector3(-36, 12.4, 7.4), "bg2": Vector3(-50.6, 12.4, 7.3), "bg3": Vector3(-50.6, 12.4, -7.3), "bg4": Vector3(-34, 12.4, -7.4), "bg5": Vector3(-17, 12.4, -7.4), "bm": Vector3(-48.6, 7, 0),
	"p0": Vector3(-12.9, 0, 0), "p1": Vector3(-20.4, -4, 0), "p2": Vector3(-23.4, -4, -2.6), "p3": Vector3(-29.2, -4, -3.4), "p4": Vector3(-35, -4, -2.4), "p2s": Vector3(-23.4, -4, 2.6), "p3s": Vector3(-29.2, -4, 3.4), "p4s": Vector3(-35, -4, 2.4),
	"d0": Vector3(14.6, 0, 0), "d1": Vector3(17.2, 0, 0), "d2": Vector3(18.6, 0, -3.7), "d3": Vector3(32, 0, -3.7), "d4": Vector3(46, 0, -3.7), "d5": Vector3(46.8, 0, 0), "d6": Vector3(46, 0, 3.7), "d7": Vector3(32, 0, 3.7), "d8": Vector3(18.6, 0, 3.7),
	"c0": Vector3(0, 7, 15.0), "c1": Vector3(0, 7, 17.4), "c2": Vector3(-1.3, 7, 23.5), "c3": Vector3(-2.4, 7, 27.6), "c4": Vector3(8.1, 7, 18.6), "c5": Vector3(8.1, 10.5, 28.0), "c6": Vector3(5.6, 10.5, 28.4), "c7": Vector3(-6, 10.5, 28.6), "c8": Vector3(-2.2, 7, 17.6),
	"u0": Vector3(14.6, 14, 0), "u1": Vector3(17.6, 14, 0), "u2": Vector3(20.6, 14, 0)}
const ARCHI := [["sala", "sc0"], ["sala", "so"], ["sala", "se"], ["so", "sc0"], ["se", "sc0"], ["so", "poz"], ["so", "no"], ["no", "poz"], ["no", "cortile"], ["ne", "cortile"], ["se", "due"], ["se", "ne"], ["ne", "due"], ["sc0", "n1"], ["n1", "nw1"], ["nw1", "w1"], ["w1", "sw1"], ["sw1", "s1"], ["s1", "se1"], ["se1", "e1"], ["e1", "ne1b"], ["ne1b", "ne1"], ["ne1", "n1"], ["ne1", "s2b"], ["s2b", "se2"], ["se2", "e2"], ["e2", "ne2"], ["ne2", "n2"], ["n2", "nw2"], ["nw2", "w2"], ["w2", "sw2"], ["sw2", "s2"], ["s2", "s2b"], ["sw2", "k0"], ["k0", "k1"], ["k1", "k2"],
	["w1", "b0"], ["b0", "b1"], ["b1", "b2"], ["b2", "b3"], ["b3", "b4"], ["b4", "b5"], ["b2n", "b3n"], ["b3n", "b4n"], ["b4n", "b5"], ["b2", "b2n"], ["b3", "b3n"], ["b4", "b4n"], ["b1", "bs"], ["bs", "bs0"], ["bs0", "bs1"], ["bs1", "bg1"], ["bg1", "bg2"], ["bg2", "bg3"], ["bg3", "bg4"], ["bg4", "bg5"], ["b5", "bm"],
	["poz", "p0"], ["p0", "p1"], ["p1", "p2"], ["p2", "p3"], ["p3", "p4"], ["p1", "p2s"], ["p2s", "p3s"], ["p3s", "p4s"], ["p4", "p4s"], ["due", "d0"], ["d0", "d1"], ["d1", "d2"], ["d2", "d3"], ["d3", "d4"], ["d4", "d5"], ["d5", "d6"], ["d6", "d7"], ["d7", "d8"], ["d8", "d1"],
	["s1", "c0"], ["c0", "c1"], ["c1", "c2"], ["c2", "c3"], ["c1", "c4"], ["c4", "c5"], ["c5", "c6"], ["c6", "c7"], ["c1", "c8"], ["e2", "u0"], ["u0", "u1"], ["u1", "u2"]]
var dentro := ""                   # stanza in cui sei; vuoto = fuori
var dati := {}
var stanze := {}                   # nome -> nodo
var porte := {}
var uscite := {}
var luoghi_c := {}                 # porte esterne: nome -> nodo nel castello
var abitanti: Array = []
var passanti: Array = []
var giro: Node3D
var _giro_t := 0.0
var _giro_a := 0.0
var _giro_da := 0.0
var _giro_mira := 0.0
var _giro_muove := false
var giro_fermo := false
var cancelli: Array = []
var muro: Node3D
var griglia: Node3D
var _chieste := {}
var _uscito_t := 0.0
var _lume := 0.0
var _uscito := ""                 # la porta da cui si e' appena usciti
var _transito := false
var _agg := 0.0
var _vis := {}
var clessidre: Array = []
var buio := 0.0                    # 1 = candele spente
var _buio := 0.0
var _vicini := {}
var lumi: Array = []               # candele e lampi: [nodo stanza]
var _tit := {}
var lampade: Node3D                 # ombre delle persone sulla luce cotta, e luce dell'aria addosso alle persone
var mezza := 1.0                   # quanto contano le luci vere: dove la luce e' cotta davvero bastano a meta'

func _ready() -> void:
	G.scuola = self; dati = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/scuola.json"))
	for a in ARCHI:
		for q in [[a[0], a[1]], [a[1], a[0]]]:
			if not _vicini.has(q[0]): _vicini[q[0]] = []
			_vicini[q[0]].append(q[1])

func costruisci() -> void:
	## le parti che si vedono da fuori, attaccate al castello
	var c: Node3D = G.luoghi.nodi.castello; global_transform = Transform3D(c.global_basis.orthonormalized(), c.global_position + Vector3(0, ALTO, 0)); visible = false
	for q in [["sala", Vector3(7.98, 0.0, -23.5), -90.0, 1.0], ["cortile", Vector3(35.02, -0.02, 25.6), -82.0, 0.72], ["torre", Vector3(-21.0, 60.0, -72.0) + Vector3(0, 0, 0), 0.0, 1.0]]: _porta_esterna(q[0], c, q[1], q[2], q[3])
	var t := Mats.scena("scuola/torre"); c.add_child(t); t.position = Vector3(-21, 0, -72); G.luoghi.nodi["torre_astro"] = t
	for m in t.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 6000
	for a in [20, 100, 160, 200, 260, 340]: G.luoghi.luce(t, c.basis * Vector3(6.75 * sin(deg_to_rad(a)), 61.8, 6.75 * cos(deg_to_rad(a))), Color(1.0, 0.68, 0.36), 1.6, 8.0)
	# le clessidre delle Case, ai lati della pedana
	clessidre.clear()
	for k in 3:
		var n := Mats.scena("scuola/clessidra"); c.add_child(n); n.position = Vector3(-7.35, 0.05, -40.6 + k * 4.55); var s := Mats.scena("scuola/sabbia"); n.add_child(s); s.position.y = 0.42; var s2 := Mats.scena("scuola/sabbia"); n.add_child(s2); s2.position.y = 2.42
		var m := Mats.piatto((Testi.CASE[k][1] as Color).darkened(0.1), "", 0.4, 0.0, 0.85)
		for w in [s, s2]: for x in w.find_children("*", "MeshInstance3D", true, false): x.material_override = m
		for x in n.find_children("*", "GeometryInstance3D", true, false): x.visibility_range_end = 120
		var g := _gonfalone(k, 1.15); c.add_child(g); g.position = Vector3(-7.92, 5.9, -40.6 + k * 4.55); g.rotation_degrees.y = 90; clessidre.append([s, s2, 0.0]); G.luoghi.luce(n, c.basis * Vector3(1.0, 2.2, 0), Testi.CASE[k][1], 0.9, 4.0, true)
	agg_clessidre(true)

static func _gonfalone(k: int, s := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.9, 1.8) * s * 1.6; q.center_offset = Vector3(0, -q.size.y / 2, 0); var t := StandardMaterial3D.new(); t.albedo_texture = load("res://assets/tex/gonfaloni_d.webp"); t.uv1_scale = Vector3(1.0 / 3.0, 1, 1); t.uv1_offset = Vector3(k / 3.0, 0, 0); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; t.alpha_scissor_threshold = 0.5; t.cull_mode = BaseMaterial3D.CULL_DISABLED; t.roughness = 0.9; q.material = t; m.mesh = q; return m

func _porta_esterna(id: String, c: Node3D, p: Vector3, gradi: float, s: float) -> void:
	var n: Node3D = Node3D.new() if id == "torre" else Mats.scena("scuola/porta_fuori"); c.add_child(n); n.position = p; n.rotation_degrees.y = gradi; n.scale = Vector3.ONE * s; n.name = "porta_" + id
	var d := {"n": n, "ap": 0.0, "id": id, "s": s, "z": -4.9 if id == "torre" else 0.0, "r": 1.0 if id != "torre" else 0.81}; var l := Mats.scena("scuola/anta"); var r := Mats.scena("scuola/anta"); n.add_child(l); n.add_child(r)
	for q in [l, r]: q.scale = Vector3(d.r, d.r, 1.0); for x in q.find_children("*", "GeometryInstance3D", true, false): x.visibility_range_end = 160
	var w: float = 1.3 * d.r; l.position = Vector3(-w, 0.02, 0.20 + d.z - (0.2 if id == "torre" else 0.0)); r.position = Vector3(w, 0.02, l.position.z); r.rotation.y = PI; d.l = l; d.rr = r; luoghi_c[id] = d
	if id != "torre":
		for x in [-1.0, 1.0]: G.luoghi.luce(n, n.global_basis.orthonormalized() * Vector3(x * 2.05 * s, 2.8 * s, 0.5), Color(1.0, 0.68, 0.36), 1.5, 6.0, true, true)

# ---------- stanze
static var PARALLELO: bool = DisplayServer.get_name() != "headless"      # senza scheda grafica il motore non regge due caricamenti insieme
func chiedi(nome: String) -> void:
	if stanze.has(nome) or _chieste.has(nome) or nome == "muto" or not PARALLELO: return
	_chieste[nome] = true; ResourceLoader.load_threaded_request("res://assets/models/scuola/%s.glb" % nome)

func pronta(nome: String) -> bool:
	if stanze.has(nome): return true
	if _prep == nome: return false      # la si sta gia' montando
	if nome == "muto": monta(nome); return true
	if not PARALLELO: monta(nome); return true
	if not _chieste.has(nome): chiedi(nome); return false
	if ResourceLoader.load_threaded_get_status("res://assets/models/scuola/%s.glb" % nome) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
	monta(nome); return true

var _prep := ""                     # la stanza che si sta montando in anticipo
var _pacchi := {}
func _pacco(nome: String) -> PackedScene:
	## una richiesta in parallelo si ritira una volta sola: poi la stanza letta resta qui
	if not _pacchi.has(nome): var p := "res://assets/models/scuola/%s.glb" % nome; _pacchi[nome] = ResourceLoader.load_threaded_get(p) if _chieste.has(nome) else load(p)
	return _pacchi[nome]
func _anticipa(l: Array) -> void:
	## le stanze accanto si montano prima di arrivare alla porta: nascoste, un pezzetto a fotogramma. Quando la porta si apre e' tutto pronto, anche per la scheda video
	if _prep != "" or not PARALLELO or _transito: return
	for k: String in l:
		var p := "res://assets/models/scuola/%s.glb" % k
		if stanze.has(k) or k == "muto" or not (_pacchi.has(k) or _chieste.has(k) and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED): continue
		_prep = k; var s: Node3D = _pacco(k).instantiate(); var t := Time.get_ticks_usec()
		for m in s.find_children("*", "MeshInstance3D", true, false):
			Mats.applica_interno(m, false, k)
			if Time.get_ticks_usec() - t > 2500: await get_tree().process_frame; t = Time.get_ticks_usec()
		await get_tree().process_frame
		if _prep != k or stanze.has(k):      # nel frattempo si e' usciti, o ci si e' entrati per un'altra via
			s.free(); _prep = "" if _prep == k else _prep; return
		monta(k, s); _prep = ""; stanze[k].visible = false; _vis[k] = false
		if dentro == "": for id in porte: porte[id].n.visible = false
		return

func monta(nome: String, s: Node3D = null) -> void:
	if stanze.has(nome): return
	var d: Dictionary = STANZE[nome]; var n := Node3D.new(); n.name = nome; add_child(n); stanze[nome] = n
	if nome == "muto": _mare_muto(n)
	else:
		if s == null: s = _pacco(nome).instantiate(); Mats.applica_interno(s, true, nome)
		n.add_child(s)
		for m in s.find_children("*", "MeshInstance3D", true, false): m.layers = STRATO; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nome == "cripta" and int(G.opz.get("qualita", 2)) >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # la luce cotta ha gia' le sue ombre: qui servono solo a Lux nella cripta
		n.set_meta("mesh", s.find_children("*", "MeshInstance3D", true, false))
	var o := global_basis
	for q in dati.get(nome, {}).get("luci", []): G.luoghi.luci.append([n, o * Vector3(q[0], q[1], q[2]), Color(q[3], q[4], q[5]).lerp(Color(q[3] * 0.32 + q[4] * 0.52 + q[5] * 0.16, q[3] * 0.32 + q[4] * 0.52 + q[5] * 0.16, q[3] * 0.32 + q[4] * 0.52 + q[5] * 0.16), 0.22), q[6] * 1.6, q[7] * 1.25, true, q[8] > 0, true])
	for q in dati.get(nome, {}).get("fuochi", []): Fx.fuoco(n, Vector3(q[0], q[1], q[2]), q[3], false)
	if int(G.opz.get("qualita", 1)) >= 1 and nome != "muto" and nome != "cripta":
		var r := ReflectionProbe.new(); var a: Vector3 = d.a; var b: Vector3 = d.b; r.size = b - a; r.position = (a + b) * 0.5; r.origin_offset = Vector3(0, a.y + 3.2 - r.position.y, 0) if nome != "scale" else Vector3(0, -3.0, 5.0); r.interior = true; r.box_projection = true; r.enable_shadows = false; r.update_mode = ReflectionProbe.UPDATE_ONCE; r.cull_mask = STRATO; r.max_distance = 60; r.intensity = 0.75; r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; n.add_child(r)
	if int(G.opz.get("qualita", 1)) >= 1 and nome in ["scale", "duelli", "biblioteca", "comune", "studio"]: var sp := Spiragli.new(); n.add_child(sp); sp.prepara(n, n.get_meta("mesh"), (d.a + d.b) * 0.5)
	if nome == "scale": _monta_scale(n)
	elif nome == "biblioteca": griglia = _anta_griglia(n)
	elif nome == "comune": tingi_casa()
	for id in PORTE: if PORTE[id].st[0] == nome: _porta(id)
	_aria(nome, n)
	_luci_stanza(nome, true)

func _aria(nome: String, n: Node3D) -> void:
	## pulviscolo nella luce, uccelli di carta, libri che hanno voglia di prendere aria
	var pol := func(c: Vector3, b: Vector3, k: int, col: Color): Fx.emetti(n, {"n": k, "vita": 9.0, "prima": 9.0, "m": Fx.mat(3, 1.4), "dim": 0.022, "vel": 0.02, "vel2": 0.10, "box": b, "pos": c, "col": [Color(col, 0.0), Color(col, 0.55), Color(col, 0.0)], "scala": [0.6, 1.0, 0.6], "turb": 0.35, "aabb": b.length() + 1.0, "vis": 60.0})
	match nome:
		"scale": pol.call(Vector3(0, 11, 0), Vector3(9, 9, 9), 90, Color(1.0, 0.86, 0.62)); _stormo(n, Vector3(0, 18.6, 0), Vector2(1, 1), 11, false)
		"biblioteca": pol.call(Vector3(-32, 11, 0), Vector3(17, 4, 6), 90, Color(1.0, 0.86, 0.62)); _stormo(n, Vector3(-32, 17.3, 0), Vector2(3.4, 0.62), 9, true)
		"duelli": pol.call(Vector3(32, 4, 0), Vector3(16, 3.5, 6), 60, Color(1.0, 0.90, 0.72))
		"comune": pol.call(Vector3(0, 10, 22), Vector3(8, 2.5, 6), 40, Color(1.0, 0.78, 0.50))
		"pozioni": pol.call(Vector3(-29, -1.8, 0), Vector3(8, 1.6, 8), 60, Color(0.55, 1.0, 0.62))
		"studio": pol.call(Vector3(20, 17, 0), Vector3(4, 2, 4), 30, Color(0.8, 0.86, 1.0))
		"cripta": pol.call(Vector3(0, -57, -38), Vector3(3, 2, 18), 50, Color(0.55, 0.65, 1.0))

func _stormo(n: Node3D, c: Vector3, giro_: Vector2, k: int, libro: bool) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if libro:
		for x in [-1.0, 1.0]:
			var q := [Vector3(0, 0, -0.15), Vector3(0.20 * x, 0, -0.15), Vector3(0.20 * x, 0, 0.15), Vector3(0, 0, 0.15)]; var o := [0, 1, 2, 0, 2, 3] if x > 0 else [0, 2, 1, 0, 3, 2]
			for i in o: st.set_uv(Vector2(absf(q[i].x) * 5.0, q[i].z * 3.3 + 0.5)); st.add_vertex(q[i])
	else:
		for t in [[Vector3(0, 0, 0.09), Vector3(0.34, 0, -0.05), Vector3(0, 0, -0.11)], [Vector3(0, 0, 0.09), Vector3(-0.34, 0, -0.05), Vector3(0, 0, -0.11)], [Vector3(0, 0, 0.09), Vector3(0.0, 0.07, 0.24), Vector3(0, -0.03, -0.02)], [Vector3(0, 0, -0.08), Vector3(0, 0.10, -0.24), Vector3(0, -0.03, -0.02)]]: for v in t: st.set_uv(Vector2.ZERO); st.add_vertex(v)
	var m := ShaderMaterial.new(); m.shader = Mats.sh("vola"); m.set_shader_parameter("giro", giro_); m.set_shader_parameter("libro", 1.0 if libro else 0.0); var me := st.commit(); me.surface_set_material(0, m)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = me; mm.instance_count = k; var rg := RandomNumberGenerator.new(); rg.seed = 11 + k
	for i in k:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, rg.randf_range(-1.4, 1.8) if not libro else rg.randf_range(-0.5, 0.7), 0))); mm.set_instance_custom_data(i, Color(float(i) / k, rg.randf_range(3.2, 7.4) if not libro else rg.randf_range(2.6, 3.9), rg.randf_range(0.3, 1.1) if not libro else 0.35, rg.randf_range(0.22, 0.42) * (1.0 if i % 3 else -1.0) * (1.0 if not libro else 0.7)))
		mm.set_instance_color(i, [Color(0.95, 0.92, 0.84), Color(0.93, 0.82, 0.62), Color(0.75, 0.86, 0.95)][i % 3] if not libro else [Color(0.36, 0.07, 0.05), Color(0.06, 0.12, 0.28), Color(0.07, 0.20, 0.09), Color(0.42, 0.28, 0.09)][i % 4])
	var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.position = c; x.custom_aabb = AABB(Vector3(-16, -4, -9), Vector3(32, 8, 18)); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(x)

static func finestre(st: String, notte: float) -> float:
	## quanta luce entra dalle finestre: di giorno tanta, di notte un filo di luna
	var k: float = STANZE[st].get("kf", 0.9); return lerpf(k, 0.9 + (k - 0.9) * 0.22, smoothstep(0.1, 0.8, notte))
func _luci_stanza(nome: String, _subito := false) -> void:
	var n: Node3D = stanze.get(nome)
	if n == null or not n.has_meta("mesh"): return
	var k := 1.0 - _buio * 0.92; var f: float = LUCE * float(STANZE[nome].get("k", 1.0)) * k
	for m in n.get_meta("mesh"): (m as MeshInstance3D).set_instance_shader_parameter("luci", Vector4(f, f, f, finestre(nome, G.cielo.notte)))

func tingi_casa() -> void:
	## i colori della sala comune seguono la tua Casa
	if not stanze.has("comune"): return
	var k := int(G.dati.get("casa", 0)); var c: Color = [Color(0.62, 0.36, 0.06), Color(0.04, 0.36, 0.38), Color(0.27, 0.10, 0.52)][k]; var c2: Color = [Color(0.86, 0.66, 0.30), Color(0.42, 0.74, 0.72), Color(0.62, 0.48, 0.86)][k]
	for m in stanze.comune.get_meta("mesh"):
		for i in m.mesh.get_surface_count():
			var b: Material = m.mesh.surface_get_material(i); var nn: String = b.resource_name if b else ""
			if nn in ["casaS", "casaC", "tappetoC"]: var t: ShaderMaterial = m.get_surface_override_material(i); t.set_shader_parameter("tinta", c * 1.5 if nn == "casaS" else (c2 if nn == "casaC" else c))
	for q in stanze.comune.get_children(): if q.has_meta("gonf"): q.queue_free()
	for z in 3:
		var p: Array = dati.comune.posti["gonf%d" % z]; var g := _gonfalone(k, 1.15); stanze.comune.add_child(g); g.set_meta("gonf", true); g.position = Vector3(p[0], p[1], p[2]); g.rotation_degrees.y = p[3]

func _porta(id: String) -> void:
	var d: Dictionary = PORTE[id]; var n := Node3D.new(); n.name = "porta_" + id; add_child(n); n.position = d.p; n.rotation_degrees.y = d.y; var l := Mats.scena("scuola/anta"); var r := Mats.scena("scuola/anta"); n.add_child(l); n.add_child(r); l.position = Vector3(-1.3, 0.02, 0); r.position = Vector3(1.3, 0.02, 0); r.rotation.y = PI
	porte[id] = {"n": n, "l": l, "rr": r, "ap": 0.0, "verso": 1.0, "chiusa": false, "blocco": _blocco(n, Vector3(2.6, 4.2, 0.3)), "st": d.st}

func _blocco(n: Node3D, dim: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 0; var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = dim; c.position.y = dim.y / 2; b.add_child(c); n.add_child(b); return b

func chiudi_porta(id: String, si := true) -> void:
	_chiuse[id] = si
	if porte.has(id): porte[id].chiusa = si; porte[id].blocco.collision_layer = 1 if si else 0
var _chiuse := {}

func _monta_scale(n: Node3D) -> void:
	for id in USCITE:
		var d: Dictionary = USCITE[id]; var p := Node3D.new(); n.add_child(p); p.position = d.p; p.rotation_degrees.y = d.y; _stipiti(p); var l := Mats.scena("scuola/anta"); var r := Mats.scena("scuola/anta"); p.add_child(l); p.add_child(r); l.position = Vector3(-1.3, 0.02, 0); r.position = Vector3(1.3, 0.02, 0); r.rotation.y = PI; uscite[id] = {"n": p, "l": l, "rr": r, "ap": 0.0}
	giro = (load("res://assets/models/scuola/giro.glb") as PackedScene).instantiate(); Mats.applica_interno(giro); n.add_child(giro)
	for m in giro.find_children("*", "MeshInstance3D", true, false): m.layers = STRATO; n.set_meta("mesh", n.get_meta("mesh") + [m]); giro.position = Vector3(0, 10.5, 0)
	for q in [[Vector3(-1.28, 7, 9.12), 0.0, 0], [Vector3(-9.12, 7, 1.28), 90.0, 1], [Vector3(1.28, 14, -9.12), 180.0, 0], [Vector3(9.12, 14, -1.28), 270.0, 1]]:
		var c := Node3D.new(); n.add_child(c); c.position = q[0]; c.rotation_degrees.y = q[1]; var u := Mats.scena("scuola/cancelletto"); var w := Mats.scena("scuola/cancelletto"); c.add_child(u); c.add_child(w); u.position.x = -0.02; w.position.x = 2.58; w.rotation.y = PI; var b := StaticBody3D.new(); b.collision_layer = 1; var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = Vector3(2.56, 1.2, 0.16); s.position = Vector3(1.28, 0.6, 0); b.add_child(s); n.add_child(b); b.transform = c.transform; cancelli.append({"u": u, "w": w, "b": b, "lato": q[2], "ap": 0.0})
	muro = Mats.scena("scuola/muro142"); n.add_child(muro); muro.position = Vector3(-12.0, 19.9, -6.8); muro.rotation_degrees.y = 90
	if G.dati.get("muro142", false): apri_muro(true)

func apri_muro(subito := false) -> void:
	G.dati.muro142 = true
	if muro == null: return
	for b in muro.find_children("*", "StaticBody3D", true, false): b.collision_layer = 0
	if subito: muro.visible = false; return
	G.suono.qui("s_pietra", muro.global_position, 6, 0.6, 30); G.pg.scossa = 0.5; Fx.magia_aria(muro, Color(1.0, 0.8, 0.4), 1.6, 50); var tw := muro.create_tween(); tw.tween_property(muro, "position:y", 19.9 - 3.4, 4.0).set_trans(Tween.TRANS_SINE); tw.tween_property(muro, "visible", false, 0.0)

func _anta_griglia(n: Node3D) -> Node3D:
	var g := Node3D.new(); n.add_child(g); var p: Array = dati.biblioteca.posti.cancello_muto; g.position = Vector3(p[0], p[1], p[2]); g.rotation_degrees.y = p[3]; var l := Mats.scena("scuola/griglia"); var r := Mats.scena("scuola/griglia"); g.add_child(l); g.add_child(r); l.position.x = -1.28; r.position.x = 1.28; r.rotation.y = PI; var b := _blocco(g, Vector3(2.6, 4.6, 0.2)); b.collision_layer = 1; g.set_meta("l", l); g.set_meta("r", r); g.set_meta("b", b)
	if G.dati.get("sezione_muta", false): _apri_griglia(g, true)
	return g

func apri_griglia() -> void:
	G.dati.sezione_muta = true
	if griglia: _apri_griglia(griglia, false)

func _apri_griglia(g: Node3D, subito: bool) -> void:
	(g.get_meta("b") as StaticBody3D).collision_layer = 0; var l: Node3D = g.get_meta("l"); var r: Node3D = g.get_meta("r")
	if subito: l.rotation.y = 1.7; r.rotation.y = PI - 1.7; return
	G.suono.qui("s_cigolio", g.global_position + Vector3.UP * 2, 4, 0.8, 20); var t := g.create_tween().set_parallel(); t.tween_property(l, "rotation:y", 1.7, 2.2).set_trans(Tween.TRANS_SINE); t.tween_property(r, "rotation:y", PI - 1.7, 2.2).set_trans(Tween.TRANS_SINE)

func _mare_muto(n: Node3D) -> void:
	## un disco d'acqua nera sotto un cielo di nomi
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(320, 320); m.mesh = q; m.material_override = Mats.prendi("muto"); n.add_child(m); m.position.y = -200.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 150; s.height = 300; c.mesh = s; c.material_override = Mats.prendi("soffitto"); n.add_child(c); c.position.y = -200.0; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = BoxShape3D.new(); cs.shape.size = Vector3(160, 2, 160); b.add_child(cs); n.add_child(b); b.position.y = -201.0
	for i in 24:
		var a := i * TAU / 24; var w := CollisionShape3D.new(); w.shape = BoxShape3D.new(); w.shape.size = Vector3(9, 40, 1); w.position = Vector3(sin(a) * 33.5, 18, cos(a) * 33.5); w.rotation.y = a; b.add_child(w)
	# i nomi, sospesi come lanterne, e il loro riflesso
	var rg := RandomNumberGenerator.new(); rg.seed = 5; var nomi: Array = Testi2.NOMI; var f: Font = load("res://assets/fonts/IMFell.ttf")
	for i in 90:
		var a := rg.randf() * TAU; var r := rg.randf_range(38, 95); var y := rg.randf_range(3, 46); var col := Color(1.0, 0.80, 0.48).lerp(Color(0.6, 0.75, 1.0), rg.randf())
		for v in 2:
			var l := Label3D.new(); l.text = nomi[i % nomi.size()]; l.font = f; l.font_size = 96; l.pixel_size = rg.randf_range(0.012, 0.022) if v == 0 else l.pixel_size; l.modulate = Color(col, 0.85 if v == 0 else 0.22); l.outline_size = 0; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.shaded = false; n.add_child(l); l.position = Vector3(sin(a) * r, -200.0 + (y if v == 0 else -y), cos(a) * r)
			if v == 1: l.scale.y = -1.0

func stanza_di(l: Vector3) -> String:
	for k in STANZE:
		var d: Dictionary = STANZE[k]
		if k == "biblioteca" and l.y > 19.0 and l.x > -14.7: continue      # il corridoio della scala 142 passa sopra la biblioteca
		if k != "scale" and l.x >= d.a.x and l.y >= d.a.y and l.z >= d.a.z and l.x <= d.b.x and l.y <= d.b.y and l.z <= d.b.z: return k
	return "scale"

func pavimento(x: float, z: float) -> float:
	## l'altezza del pavimento piu' basso della stanza, in coordinate del mondo
	var l := to_local(Vector3(x, global_position.y, z)); var y: float = STANZE[dentro].y
	match dentro:
		"cripta": if l.z < -86.0 and l.z > -108.0: y = -82.0
		"pozioni": if l.x > -20.0: y = -4.0 * clampf((-12.8 - l.x) / 7.2, 0.0, 1.0)
	return global_position.y + y

func uscita_vicina() -> Vector3:
	## un punto all'aperto da cui ripartire se la stanza non si potesse ricaricare
	var c: Node3D = G.luoghi.nodi.castello; return c.to_global(Vector3(0, 0.4, 6.0))
func mondo(l: Vector3) -> Vector3: return to_global(l)
func gradi(y: float) -> float: return y + global_rotation_degrees.y
func posto(st: String, n: String) -> Array: return dati[st].posti[n]
func punto(st: String, n: String) -> Vector3: var p: Array = dati[st].posti[n]; return to_global(Vector3(p[0], p[1], p[2]))

# ---------- entrare e uscire
func _mondo_visibile(v: bool) -> void:
	for n in [G.mondo, G.flora, G.mare, G.luoghi]: if n: n.visible = v
	var f: Node = G.gioco.get_node_or_null("fauna"); if f: f.visible = v; f.set_process(v)
	G.cielo.luce.visible = v; visible = not v

func metti_dentro(st: String, l: Vector3, yaw: float) -> void:
	## senza dissolvenza: usata da salvataggi, missioni e prove
	if not stanze.has("scale") and not st in ["cripta", "muto"]: monta("scale")     # le porte stanno nel salone
	if not stanze.has(st): monta(st)
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	G.pg.smonta(); G.magia.svuota_effetti(); dentro = st; _mondo_visibile(false); G.cielo.scuola(true, STANZE[st]); G.cielo.interno = 1.0; G.pg.modo = "piedi"; G.pg.teletrasporta(to_global(l) + Vector3.UP * 0.05, yaw + global_rotation.y); _aggiorna_stanza(true); _giro_agg()

func metti_fuori(p: Vector3, yaw: float) -> void:
	dentro = ""; _spira(); _mondo_visibile(true); G.cielo.scuola(false, {}); G.magia.svuota_effetti(); G.gioco._posa(p, yaw); G.cielo.interno = 0.0

func vai(st: String, posto_: String, dy := 0.0) -> void:
	## spostamento con dissolvenza verso un punto della scuola
	var p: Array = dati[st].posti[posto_]; await vai_a(st, Vector3(p[0], p[1] + dy, p[2]), deg_to_rad(p[3] + 180.0))

func vai_a(st: String, l: Vector3, yaw: float, t := 0.45) -> void:
	if _transito: return
	_transito = true; G.pg.fermo = true; await G.ui.dissolvi(1.0, t if not G.prova else 0.02); metti_dentro(st, l, yaw)
	for k in STANZE[st].v: chiedi(k)
	for i in 3: await get_tree().process_frame
	await G.gioco.calma(); G.pg.fermo = false; _transito = false; await G.ui.dissolvi(0.0, t * 1.4 if not G.prova else 0.02)

func esci(id: String) -> void:
	if _transito: return
	_transito = true; G.pg.fermo = true; G.suono.fai("s_porta", -6); await G.ui.dissolvi(1.0, 0.35 if not G.prova else 0.02); var d: Dictionary = luoghi_c[id]; var n: Node3D = d.n; var o := n.global_basis.orthonormalized(); _uscito = id; _uscito_t = 0.7; metti_fuori(n.global_position + o * Vector3(0, 0.15, d.z + (1.05 if id == "sala" else 2.0)), atan2(-o.z.x, -o.z.z))
	for i in 3: await get_tree().process_frame
	await G.gioco.calma(); G.pg.fermo = false; _transito = false; await G.ui.dissolvi(0.0, 0.5 if not G.prova else 0.02)

func entra(id: String) -> void:
	if _transito: return
	var d: Dictionary = USCITE[id]; var y := deg_to_rad(d.y); var v := Vector3(sin(y), 0, cos(y)); G.suono.fai("s_porta", -6); await vai_a("scale", d.p - v * 2.1, y, 0.35)

func puo_entrare() -> bool: return G.storia.has_method("scuola_aperta") and G.storia.scuola_aperta()

# ---------- vita
func _process(dt: float) -> void:
	if G.pg == null or G.mondo == null or not G.gioco.in_gioco or G.mondo.nome != "brumaria": return
	_agg -= dt; var ag := _agg <= 0.0
	if ag: _agg = 0.12
	if dentro == "":
		if ag: _fuori_vicino()
		_ante(dt, luoghi_c); return
	_buio = move_toward(_buio, buio, dt * 0.8)
	if ag: _aggiorna_stanza(false)
	_porte(dt); _ante(dt, uscite); _lume = G.segui(_lume, 1.0 if G.magia.luce_on else 0.12, 3.0, dt); Mats.lume_nomi(_lume)
	if ag and not _transito: _soglie()
	_respira(dt, ag)
	if giro: _cancelli(dt)
	for p in passanti: if is_instance_valid(p) and p.rotta.is_empty(): _nuova_rotta(p)

func _respira(dt: float, ag: bool) -> void:
	## la luce della stanza addosso a chi c'e' dentro, e la loro ombra sulla luce cotta
	if not is_instance_valid(lampade): lampade = Lampade.new(); add_child(lampade)
	var st: Node3D = stanze.get(dentro); if st == null: return
	var io: Vector3 = to_local(G.pg.global_position + Vector3.UP * 1.2); lampade.ombre = int(G.opz.get("qualita", 1)) >= 1; lampade.entra(dentro, dati.get(dentro, {}), st.get_meta("mesh", [])); lampade.passo(dt, io)
	if not ag: return
	var c: float = LUCE * float(STANZE[dentro].get("k", 1.0)) * (1.0 - _buio * 0.92); var f: Color = Lampade.finestre(G.cielo.notte); var kf := finestre(dentro, G.cielo.notte); f = Color(f.r * kf, f.g * kf, f.b * kf); var am: Color = lampade.ambiente(io, c, f); G.cielo.amb_scuola = am
	var si := am.a > 0.5; mezza = 0.5 if si else 1.0; G.cielo.scena.light_energy = 0.0 if si else float(STANZE[dentro].get("le", 0.85)); var gente := []
	for a in abitanti: if is_instance_valid(a) and a.visible: gente.append(a)
	for a in passanti: if is_instance_valid(a) and a.visible: gente.append(a)
	if G.insieme: for q in G.insieme.amici.values(): if is_instance_valid(q.nodo) and q.nodo.visible: gente.append(q.nodo)
	if si: lampade.illumina(gente, c, f)
	else: for x in gente: Sonde.togli(x)
func _spira() -> void:
	## fuori dalla scuola: ognuno riprende la luce del mondo
	G.cielo.amb_scuola = Color(0, 0, 0, 0); if G.insieme: for q in G.insieme.amici.values(): if is_instance_valid(q.nodo): Sonde.togli(q.nodo)

func _physics_process(dt: float) -> void:
	if dentro != "" and giro and is_instance_valid(giro): _gira(dt)

func _fuori_vicino() -> void:
	var o: Vector3 = G.pg.global_position; var c: Vector3 = G.luoghi.nodi.castello.global_position
	if o.distance_to(c) > 420.0 or not puo_entrare(): return
	if o.distance_to(c) < 160.0: chiedi("scale"); if o.distance_to(c) < 90.0: _anticipa(["scale"])
	for id in luoghi_c:
		var d: Dictionary = luoghi_c[id]; var l: Vector3 = (d.n as Node3D).to_local(o); l.z -= d.z; d.vic = absf(l.x) < 2.6 and absf(l.y) < 3.0 and l.z < 4.2 and l.z > -0.8
		if d.vic and not _tit.get(id, false): _tit[id] = true; G.ui.suggerisci("Salone delle Scale", 2.5)
		var vz: float = ((d.n as Node3D).global_basis.inverse() * G.pg.velocity).z
		if id == _uscito: _uscito_t -= 0.12; if absf(l.x) > 1.5 or l.z > 1.9 or (_uscito_t < 0.0 and vz > -0.3): _uscito = ""      # si e' allontanato o voltato: la porta torna a funzionare
		if d.vic and id != _uscito and absf(l.x) < 1.15 * d.r and l.z < 1.25 and (l.z < 0.7 or vz < -0.6) and not _transito and not G.pg.fermo and G.pg.modo == "piedi" and not G.pg.sella: entra(id); return

func _ante(dt: float, l: Dictionary) -> void:
	for id in l:
		var d: Dictionary = l[id]; var mira := 1.0 if d.get("vic", false) else 0.0
		if d.ap == 0.0 and mira == 1.0: G.suono.qui("s_cigolio", d.n.global_position + Vector3.UP, -8, 1.1, 6)
		if d.ap != mira: d.ap = move_toward(d.ap, mira, dt * 1.5); var a := smoothstep(0.0, 1.0, d.ap) * 1.65; var s := -1.0 if d.has("z") else 1.0; d.l.rotation.y = -a * s if not d.has("z") else a; d.rr.rotation.y = PI + a * s if not d.has("z") else PI - a

func _porte(dt: float) -> void:
	var o: Vector3 = G.pg.global_position
	for id in porte:
		var d: Dictionary = porte[id]; var l: Vector3 = d.n.to_local(o); var vic := absf(l.x) < 2.6 and l.y > -1.5 and l.y < 3.0 and absf(l.z) < 4.6; var ap := vic; var oltre: String = d.st[1] if dentro == d.st[0] else d.st[0]; var bl := 1 if d.chiusa or not stanze.has(oltre) else 0; if d.blocco.collision_layer != bl: d.blocco.collision_layer = bl
		if d.chiusa != _chiuse.get(id, false): chiudi_porta(id, _chiuse.get(id, false))
		if d.chiusa: ap = false
		else:
			for p in passanti:
				if not ap and is_instance_valid(p): var w: Vector3 = d.n.to_local(p.global_position); if absf(w.x) < 1.6 and absf(w.y) < 2.0 and absf(w.z) < 1.9: ap = true
		if ap:
			var altra: String = d.st[1] if dentro == d.st[0] else d.st[0]
			if not pronta(altra): ap = false
			elif d.ap == 0.0: d.verso = signf(l.z) if absf(l.z) > 0.05 else 1.0; if vic: G.suono.qui("s_cigolio", d.n.global_position + Vector3.UP, -9, 1.15, 6); if not _tit.get(id, false) and dentro == d.st[0]: _tit[id] = true; G.ui.suggerisci(PORTE[id].t, 2.5)
		var mira := 1.0 if ap else 0.0
		if d.ap != mira: d.ap = move_toward(d.ap, mira, dt * 2.3); var a: float = smoothstep(0.0, 1.0, d.ap) * 1.6 * d.verso; d.l.rotation.y = a; d.rr.rotation.y = PI - a
		if vic and d.chiusa and not _tit.get(id + "x", false): _tit[id + "x"] = true; G.ui.suggerisci(PORTE[id].t + ": chiusa, per ora", 2.5)

func _soglie() -> void:
	var l: Vector3 = to_local(G.pg.global_position)
	for id in uscite:
		var d: Dictionary = uscite[id]; var w: Vector3 = d.n.to_local(G.pg.global_position); d.vic = absf(w.x) < 2.6 and absf(w.y) < 3.0 and w.z > -3.4
		if d.vic and not _tit.get("u" + id, false): _tit["u" + id] = true; G.ui.suggerisci(USCITE[id].t, 2.5)
		if d.vic and w.z > 0.75 and not G.pg.fermo: esci(id); return
	if dentro == "scale" and l.x < -13.0 and l.y > 19.0 and l.z < -3.0 and G.dati.get("muro142", false) and not G.pg.fermo: vai("cripta", "cripta_in"); return
	if dentro == "cripta":
		if l.z > -19.3 and not G.pg.fermo: vai_a("scale", Vector3(-11.2, 19.9, -6.8), -PI / 2); return
		if l.y < -66.0 and not G.pg.fermo: _caduto(l)

func _caduto(l: Vector3) -> void:
	## l'abisso della cripta: si torna sul bordo
	_transito = true; G.pg.fermo = true; G.suono.fai("s_dissolvi", -4, 0.7); await G.ui.dissolvi(1.0, 0.35 if not G.prova else 0.02); var b := -83.0 if l.z > -98.0 or not G.dati.get("salto_fatto", false) else -111.0; G.pg.teletrasporta(to_global(Vector3(0, -59.95, b)), global_rotation.y); await get_tree().process_frame; G.pg.fermo = false; _transito = false; G.ui.dissolvi(0.0, 0.5 if not G.prova else 0.02); if G.storia.has_method("caduto"): G.storia.caduto()

func rinascita() -> Vector3:
	var l := to_local(G.pg.global_position); var p := Vector3(0, 0, 9)
	match dentro:
		"biblioteca": p = Vector3(-17.2, 7, 2.4)
		"pozioni": p = Vector3(-21.6, -4, 0)
		"duelli": p = Vector3(16.6, 0, 0)
		"comune": p = Vector3(0, 7, 17)
		"studio": p = Vector3(15.6, 14, 0)
		"muto": p = Vector3(0, -200, 24)
		"cripta":
			p = Vector3(0, -60, -23)
			for z in [-60.5, -80.6, -111.0, -118.6, -139.0]: if l.z < z + 1.0: p.z = z
	return to_global(p + Vector3.UP * 0.1)

func _stipiti(p: Node3D) -> void:
	## il vano dietro le ante: senza questi due blocchi ci si infilava di lato, fra un muro e l'altro
	var sb := StaticBody3D.new(); sb.collision_layer = 1; p.add_child(sb)
	for k in [-1, 1]: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(5.2, 5.4, 3.14); c.shape = x; c.position = Vector3(k * 4.02, 2.1, 1.33); sb.add_child(c)

func _aggiorna_stanza(subito: bool) -> void:
	var l := to_local(G.pg.global_position + Vector3.UP * 0.5); var s := stanza_di(l)
	if s == "scale" and (absf(l.x) > 16.0 or absf(l.z) > 17.5 or l.y > 34.0 or l.y < -0.5) and not _transito: G.pg.teletrasporta(rinascita(), G.pg.yaw); return      # finito oltre i muri: si torna dentro
	if s != dentro and stanze.has(s): dentro = s; subito = true; G.cielo.scuola(true, STANZE[s])
	if subito and G.gioco.in_gioco: _nome_stanza(s)
	for k in stanze:
		var v: bool = k == dentro
		if not v: for id in porte: var d: Dictionary = porte[id]; if d.ap > 0.01 and k in d.st and (dentro in d.st): v = true
		if _vis.get(k) != v or subito: _vis[k] = v; stanze[k].visible = v
	for id in porte: porte[id].n.visible = dentro in porte[id].st      # le ante si vedono da tutt'e due le stanze
	for a in abitanti: if is_instance_valid(a): var st := stanza_di(to_local(a.global_position + Vector3.UP * 0.5)); a.visible = _vis.get(st, false); a.stanza = st
	for q in arredi.duplicate():
		if not is_instance_valid(q[0]): arredi.erase(q)
		else: q[0].visible = _vis.get(q[1], false)
	for k in STANZE[dentro].v: chiedi(k)
	if not subito and _prep == "":
		var vic := []; var fin := 99.0 if int(G.opz.get("qualita", 1)) >= 2 else 14.0      # con poca memoria video, solo quella a cui ci si avvicina
		for id in PORTE: var q: Dictionary = PORTE[id]; if dentro in q.st: var di: float = l.distance_to(q.p); if di < fin: vic.append([di, q.st[1] if q.st[0] == dentro else q.st[0]])
		vic.sort(); _anticipa(vic.map(func(x): return x[1]))
	if absf(_buio - buio) > 0.001 or subito: for k in stanze: _luci_stanza(k)
	elif buio < 0.5 and stanze[dentro].has_meta("mesh"):
		var t := Time.get_ticks_msec() * 0.001; var f: float = LUCE * float(STANZE[dentro].get("k", 1.0)) * (1.0 - _buio * 0.92) * (1.0 + 0.018 * sin(t * 7.0) + 0.014 * sin(t * 11.3))
		for m in stanze[dentro].get_meta("mesh"): (m as MeshInstance3D).set_instance_shader_parameter("luci", Vector4(f, f, f, finestre(dentro, G.cielo.notte) + G.cielo.lampo * 2.0))

func _nome_stanza(s: String) -> void:
	var v: Array = G.dati.get("stanze", []); G.dati["stanza"] = s
	if v.has(s): return
	v.append(s); G.dati.stanze = v; var t: String = STANZE[s].t; var q: String = STANZE[s].s
	if s == "comune": var c: Array = Testi.CASE[int(G.dati.get("casa", 0))]; t = c[0]; q = c[2]
	if s != "muto": G.ui.titolo(t, q, 2.4)

# ---------- la scala che gira
func _giro_agg() -> void:
	if giro == null: return
	giro.rotation.y = _giro_a
func scala_a(lato: int) -> void: _giro_mira = -PI / 2 * lato
func _gira(dt: float) -> void:
	_giro_t += dt
	if not _giro_muove:
		if giro_fermo or _giro_t < 13.0 or _sul_ciglio(): return
		_giro_t = 0.0; _giro_da = _giro_a; _giro_mira = -PI / 2 if absf(_giro_a) < 0.1 else 0.0; _giro_muove = true; G.suono.qui("s_pietra", giro.global_position, 0, 0.55, 14)
	else:
		var k := clampf(_giro_t / 7.0, 0.0, 1.0); var a := lerp_angle(_giro_da, _giro_mira, smoothstep(0.0, 1.0, k)); var da := wrapf(a - _giro_a, -PI, PI); var l: Vector3 = giro.to_local(G.pg.global_position); _giro_a = a
		if absf(l.x) < 1.5 and absf(l.z) < 9.1: var y := -l.z * 7.0 / 17.7; if l.y > y - 0.6 and l.y < y + 1.6: G.pg.trascina(global_transform * Vector3(0, 0, 0), da)
		_giro_agg()
		if k >= 1.0: _giro_muove = false; _giro_t = 0.0; G.suono.qui("s_pietra", giro.global_position, -2, 0.9, 14)

func _sul_ciglio() -> bool:
	## qualcuno sta per salire o scendere: la scala, per educazione, aspetta
	var l: Vector3 = giro.to_local(G.pg.global_position); return absf(l.x) < 1.9 and absf(absf(l.z) - 8.9) < 1.7 and absf(l.y + signf(l.z) * 3.5) < 1.6

func _cancelli(dt: float) -> void:
	for c in cancelli:
		var ap: bool = not _giro_muove and (absf(_giro_a) < 0.02 if c.lato == 0 else absf(_giro_a + PI / 2) < 0.02); var m := 1.0 if ap else 0.0
		if c.ap != m: c.ap = move_toward(c.ap, m, dt * 1.6); var a := (1.62 if c.lato == 0 else -1.62) * smoothstep(0.0, 1.0, c.ap); c.u.rotation.y = a; c.w.rotation.y = PI - a; c.b.collision_layer = 0 if ap else 1

# ---------- abitanti
func abita(id: String, nome: String, modello: String, st: String, l: Vector3, gr: float, o := {}) -> Node3D:
	var n := Npc.new(); n.id = id; n.nome = nome; n.modello = modello; n.gesto = o.get("gesto", "fermo"); n.tono = o.get("tono", 1.0); n.frasi = o.get("frasi", []); n.scala = o.get("scala", 1.0); n.umore = o.get("umore", "sereno"); n.pose = o.get("pose", []); n.stanza = st; n.ombra = true; add_child(n); var p := to_global(l); n.piazza(p, gradi(gr), p.y); abitanti.append(n); n.visible = false; n.tree_exiting.connect(func(): abitanti.erase(n); passanti.erase(n)); return n

var arredi: Array = []              # oggetti mobili di una stanza: [nodo, stanza]
func arreda(n: Node3D, st: String, l: Vector3, gr := 0.0) -> Node3D: add_child(n); n.position = l; n.rotation_degrees.y = gr; n.visible = false; arredi.append([n, st]); return n

func passante(n: Node3D, da: String) -> void: n.nodo = da; n.global_position = to_global(NODI[da]); passanti.append(n)
func _nuova_rotta(n: Node3D) -> void:
	var v: Array = (_vicini[n.nodo] as Array).filter(func(k): return k != n.prec and not k in ["k1", "k2", "bm", "bg5", "c5", "u1", "u0"])
	if v.is_empty(): v = [n.prec]
	var k: String = v[randi() % v.size()]; n.prec = n.nodo; n.nodo = k; n.rotta = [to_global(NODI[k] + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)) * (0.0 if absf(NODI[k].y - NODI[n.prec].y) > 0.1 else 1.0))]

func percorso(da: Vector3, a: Vector3) -> Array:
	## strada fra due punti interni (coordinate locali), per segnaletica e prove
	var s := _nodo_vicino(da); var e := _nodo_vicino(a); var dist := {s: 0.0}; var prec := {}; var q := [s]
	while not q.is_empty():
		q.sort_custom(func(x, y): return dist[x] < dist[y]); var u: String = q.pop_front()
		if u == e: break
		for v in _vicini.get(u, []): var c: float = dist[u] + NODI[u].distance_to(NODI[v]); if c < dist.get(v, 1e9): dist[v] = c; prec[v] = u; if not q.has(v): q.append(v)
	var r := [a]; var k := e
	while true:
		r.push_front(NODI[k])
		if not prec.has(k): break
		k = prec[k]
	return r
func _nodo_vicino(l: Vector3) -> String:
	var b := "sc0"; var bd := 1e9; var st := stanza_di(l + Vector3.UP * 0.5)
	for k in NODI: var d: Vector3 = NODI[k] - l; var q := Vector2(d.x, d.z).length() + absf(d.y) * 6.0 + (0.0 if stanza_di(NODI[k] + Vector3.UP * 0.5) == st else 12.0); if q < bd: bd = q; b = k
	return b

func via(meta: Vector3) -> Vector3:
	## dove indirizzare il giocatore: la porta giusta, se la meta e' in un'altra stanza
	var lm := to_local(meta); var meta_dentro := meta.y > global_position.y - 300.0 and lm.y > -270.0 and Vector2(lm.x, lm.z).length() < 170.0 and meta.y > 400.0
	if dentro == "":
		if not meta_dentro: return meta
		return (luoghi_c.sala.n as Node3D).global_position + Vector3.UP * 1.5
	var qui := to_local(G.pg.global_position)
	if not meta_dentro:
		var id := "sala"; var cst: Node3D = G.luoghi.nodi.castello; var lc := cst.to_local(meta)
		if lc.y > 40.0: id = "torre"
		elif lc.z > -5.0 or Vector2(lc.x, lc.z).length() > 90.0: id = "cortile"
		lm = USCITE[id].p
	if dentro in ["cripta", "muto"]: return meta if meta_dentro else to_global(Vector3(0, -58, -19))
	var sm := stanza_di(lm + Vector3.UP * 0.5)
	if sm == "cripta": lm = Vector3(-11.6, 19.9, -6.8); sm = "scale"
	if sm == dentro and absf(lm.y - qui.y) < 3.0: return to_global(lm) + Vector3.UP * (1.2 if not meta_dentro else 0.0)
	var r := percorso(qui, lm); var k := 0
	# il primo punto della strada che cambia piano o stanza
	while k < r.size() - 1 and Vector2(r[k].x - qui.x, r[k].z - qui.z).length() < 3.2 and absf(r[k].y - qui.y) < 1.5: k += 1
	while k < r.size() - 1 and absf(r[k + 1].y - r[k].y) < 0.3 and stanza_di(r[k + 1] + Vector3.UP * 0.5) == stanza_di(r[k] + Vector3.UP * 0.5) and r[k].distance_to(qui) < 9.0: k += 1
	return to_global(r[k]) + Vector3.UP * 1.3

# ---------- punti delle Case
func punti(n: int, perche := "", casa := -1) -> void:
	if casa < 0: casa = int(G.dati.get("casa", 0))
	var p: Array = G.dati.get("punti", [120, 135, 128]); p[casa] = maxi(int(p[casa]) + n, 0); G.dati.punti = p; agg_clessidre(false)
	if casa == int(G.dati.get("casa", 0)) or perche != "": G.ui.notifica("%s%d punti a %s%s" % ["+" if n >= 0 else "−", absi(n), Testi.CASE[casa][0], (" · " + perche) if perche != "" else ""]); G.suono.fai("s_stella" if n > 0 else "s_vuoto", -7, 1.0)
func classifica() -> Array:
	var p: Array = G.dati.get("punti", [120, 135, 128]); var r := [0, 1, 2]; r.sort_custom(func(a, b): return int(p[a]) > int(p[b])); return r
func agg_clessidre(subito: bool) -> void:
	var p: Array = G.dati.get("punti", [120, 135, 128])
	for k in clessidre.size():
		var v := clampf(float(p[k]) / 700.0, 0.04, 1.0); var s: Node3D = clessidre[k][0]; var s2: Node3D = clessidre[k][1]
		if not is_instance_valid(s): continue
		if subito: s.scale = Vector3(1, 1.75 * v, 1); s2.scale = Vector3(1, 1.70 * (1.0 - v) + 0.05, 1)
		else: var t := create_tween().set_parallel(); t.tween_property(s, "scale:y", 1.75 * v, 1.5); t.tween_property(s2, "scale:y", 1.70 * (1.0 - v) + 0.05, 1.5)

func svuota() -> void:
	for n in stanze.values(): n.queue_free()
	for d in porte.values(): if is_instance_valid(d.n): d.n.queue_free()
	for a in abitanti.duplicate(): if is_instance_valid(a): a.queue_free()
	for c in get_children(): if c.name != "": c.queue_free()
	_prep = ""; _pacchi.clear(); stanze.clear(); porte.clear(); uscite.clear(); luoghi_c.clear(); abitanti.clear(); passanti.clear(); arredi.clear(); cancelli.clear(); clessidre.clear(); _vis.clear(); _chiuse.clear(); giro = null; muro = null; griglia = null; _chieste.clear(); buio = 0.0; _buio = 0.0; _transito = false; _giro_muove = false; _giro_t = 0.0; _giro_a = 0.0; giro_fermo = false
	if dentro != "":
		dentro = ""; for n in [G.mondo, G.flora, G.mare, G.luoghi]: if n and is_instance_valid(n): n.visible = true
		if G.cielo: _spira(); G.cielo.scuola(false, {}); G.cielo.luce.visible = true
