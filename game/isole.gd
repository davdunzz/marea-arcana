extends Node3D
## Le Isole Senza Nome: costruisce la terza mappa e la fa cambiare, un nome alla volta.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Testi3 = preload("res://game/testi3.gd")
const Tartaruga = preload("res://game/tartaruga.gd")
const VIA_LUMI := Vector3(0.17, 0, -0.985)      # da che parte se ne vanno le lanterne
const TITOLI := {"capo": ["Un'isola", "Nessuno si ricorda più come si chiama"], "tartaruga": ["Un'altra isola", "Tonda. Molto tonda"], "cimitero": ["Il cimitero delle navi", "Più relitti che scogli"], "vetro": ["L'isola che fuma", "Sabbia nera e un vulcano a metà sbadiglio"], "sirene": ["Le guglie", "Nella nebbia, qualcuno canta"], "sommersa": ["Una torre in mezzo al mare", "Sotto, una città"], "ultima": ["L'ultima isola", "Hai già camminato su questa sabbia"]}
const DI := {"capo": "ancora", "tartaruga": "dondola", "cimitero": "promessa", "vetro": "vetriola", "sommersa": "altomare", "ultima": "ultima"}
const RAGGI := {"capo": 215.0, "tartaruga": 165.0, "cimitero": 260.0, "vetro": 262.0, "sirene": 250.0, "sommersa": 150.0, "ultima": 125.0}
const NOMI := {"ancora": "Ancora", "dondola": "Dondola", "promessa": "Cala Promessa", "vetriola": "Vetriola", "altomare": "Altomare"}
var L: Node3D                       # luoghi.gd: chi sa posare le cose
var P := {}
var tart: Node3D
var fascio: Node3D
var lava: MeshInstance3D
var luce_lava: OmniLight3D
var fumo: GPUParticles3D
var _t := 0.0
var _bocche := {}
var _lumi := {}
var _gabbiani: Array = []
var _zona := ""

# ---------- che cosa e' gia' successo
func nomi() -> Array: return G.dati.get("nomi3", [])
func ha(n: String) -> bool: return nomi().has(n)
func ritrova(n: String) -> void:
	if not G.dati.has("nomi3"): G.dati.nomi3 = []
	if not ha(n): G.dati.nomi3.append(n)
func nome_di(k: String) -> String: return String(G.dati.get("nome_isola", "Ultima")) if k == "ultima" else NOMI.get(k, "")
func vita() -> float:
	## quanto e' sveglio il mare: 0 bonaccia, 1 mare vero
	return 1.0 if ha("ultima") else clampf(nomi().size() * 0.19, 0.0, 0.76)

# ---------- costruzione
func costruisci(l: Node3D) -> void:
	L = l; P = l.P; _capo(); _tartaruga(); _cimitero(); _vulcano(); _sirene(); _sommersa(); _ultima(); _isolette(); gabbiani(); stato()

func _casa(p: String, x: float, z: float, ry: float, nome := "", dy := 0.05) -> Node3D:
	var a := deg_to_rad(ry); var y := -1e9
	for o in [Vector2(0, 0), Vector2(3, 4), Vector2(-3, 4), Vector2(3, -4), Vector2(-3, -4)]: y = maxf(y, G.alt(x + o.x * cos(a) + o.y * sin(a), z - o.x * sin(a) + o.y * cos(a)))
	var n: Node3D = L.metti("edifici/" + p, x, z, ry, dy, 1.0, 1800.0, nome, y); Mats.tinteggia(n, int(absf(x) * 3.0 + absf(z) * 5.0), 8); n.set_meta("che", p); n.set_meta("muri", true); return n

func _asse(a: Vector3, b: Vector3, larga := 1.3) -> Node3D:
	## una passerella: tavola inclinata fra due punti, ci si cammina
	var n := Node3D.new(); L.add_child(n); n.global_position = (a + b) * 0.5; n.look_at(b + Vector3(0.001, 0, 0), Vector3.UP); var l := a.distance_to(b); var c := maxi(int(larga / 0.34), 2)
	for k in c: var bo := BoxMesh.new(); bo.size = Vector3(0.30, 0.07, l); bo.material = Mats.prendi("legnoC" if k % 2 else "legnoS"); var m := MeshInstance3D.new(); m.mesh = bo; m.position = Vector3((k - (c - 1) * 0.5) * 0.34, -0.035, 0); n.add_child(m); m.visibility_range_end = 260.0
	var s := StaticBody3D.new(); var cs := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(larga, 0.12, l); cs.shape = x; cs.position.y = -0.06; s.add_child(cs); n.add_child(s); return n

func _nodo(nome: String, p: Vector3) -> Node3D: var n := Node3D.new(); L.add_child(n); n.global_position = p; L.nodi[nome] = n; return n
func _suolo(x: float, z: float, dy := 0.0) -> Vector3: return Vector3(x, G.alt(x, z) + dy, z)

func _capo() -> void:
	var p: Vector3 = P.piazza; var x := p.x; var z := p.z
	for q in [["casa6", -26, -8, 80], ["casa3", -19, -27, 125], ["casa1", 25, -21, -55], ["casa5", 30, 3, -92], ["casa6", 3, -33, 8], ["casa2", -46, -18, 60]]: _casa(q[0], x + q[1], z + q[2], q[3])
	L.metti("oggetti/pozzo", x, z - 2, 20, 0, 1, 300, "pozzo3")
	for q in [["banco2", -9, 6, 130], ["carretto", 10, -9, 200], ["panca", -4, 9, 180], ["panca", 5, 9, 180], ["barchetta", 15, 13, 60], ["tavolone", 9, 4, 20]]: L.metti("oggetti/" + q[0], x + q[1], z + q[2], q[3], 0, 1, 260)
	L.spargi(["barile", "cassa", "sacchi", "pesce", "secchio", "barile"], x - 9, z + 8, 3.0, 8); L.spargi(["barile", "cassa", "pacco", "sacco"], x + 17, z - 12, 3.0, 7)
	for q in [[-8, 13], [8, 14], [-13, -14], [15, -4]]: L.lampione(x + q[0], z + q[1], rad_to_deg(atan2(-q[0], -q[1])) - 90)
	# il molo e le palafitte dei pescatori
	L.metti("edifici/molo", P.molo.x, P.molo.z + 9, 0, 0, 1, 1200, "molo0", 1.3); L.metti("edifici/molo", P.molo.x, P.molo.z + 31, 0, 0, 1, 1200, "molo1", 1.3); L.lampione(P.molo.x - 1.2, P.molo.z + 2); for q in [[1.3, 14.0, 180], [-1.3, 27.0, 0], [1.3, 41.4, 180]]: L.lampione(P.molo.x + q[0], P.molo.z + q[1], q[2], 1.3)
	var k := 0
	for q in [[-492.0, -1094.0, 176.0], [-518.0, -1092.0, 188.0], [-404.0, -1100.0, 192.0]]:
		var n: Node3D = L.metti("arcipelago/palafitta", q[0], q[1], q[2], 0, 1, 1200, "palafitta%d" % k, 2.0); var c: Node3D = L._modello("edifici/capanna"); n.add_child(c); c.position = Vector3(0, 0.02, -1.4); c.scale = Vector3(0.86, 0.86, 0.80); c.rotation_degrees.y = 0
		Mats.portata(c, 1200.0)
		L.luce(n, n.basis * Vector3(0, 2.1, 3.2), Color(1.0, 0.66, 0.34), 1.6, 8.0); L.a_galla(L.metti("oggetti/barchetta", q[0] + 7.5, q[1] + 2.0, 20 + k * 40, 0, 1, 500, "", -0.16), -0.16); k += 1
	for q in [["pesce", -1.3, 5.0], ["canna", 1.2, 6.0], ["cassa", 1.1, -4.0], ["barile", 1.2, -5.2]]: L.metti("oggetti/" + q[0], P.molo.x + q[1], P.molo.z + 9 + q[2], k * 50, 0, 1, 140, "", 1.33)
	# il faro
	var f: Vector3 = P.faro; L.metti("edifici/faro", f.x, f.z, 0, -0.1, 1, 0, "faro"); L.metti("oggetti/panca2", f.x + 7.5, f.z + 6.5, 40, 0, 1, 160); L.metti("oggetti/tavolo_t", f.x + 8.6, f.z + 4.2, 10, 0, 1, 160, "tavolo_marea"); L.metti("oggetti/barile", f.x - 5.6, f.z + 5.2, 0, 0, 1, 160); L.metti("oggetti/barile", f.x - 6.6, f.z + 4.4, 40, 0, 1, 160)
	L.lampione(f.x + 5.2, f.z + 8.0, 120); L.lampione(f.x + 34, f.z + 46, 40)
	var st: Array = G.mondo.dati.strade[1]; for i in range(3, st.size() - 1, 2): L.lampione(st[i][0] + 2.2, st[i][1] + 0.6, i * 50)

func _tartaruga() -> void:
	var c: Vector3 = P.tartaruga; tart = Tartaruga.new(); tart.name = "tartaruga"; L.add_child(tart); tart.monta(P)
	for q in [[0, -58.0, 26.0], [1, 44.0, 30.0], [2, 22.0, -46.0]]:
		var p := _suolo(c.x + q[1], c.z + q[2]); var n: Node3D = L.metti("oggetti/menhir", p.x, p.z, rad_to_deg(atan2(-q[1], -q[2])), -0.2, 1.15, 700, "pietra%d" % q[0])
		var g := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.72; s.height = 2.3; s.radial_segments = 14; s.rings = 8; g.mesh = s; g.material_override = _muschio(); g.position = Vector3(0, 1.0, 0.05); g.name = "muschio"; n.add_child(g)
	var g: Vector3 = _suolo(c.x - 8, c.z + 8); _nodo("cerchio3", g)
	for i in 7: var a := i * TAU / 7 + 0.25; L.metti("oggetti/menhir" + ("2" if i % 3 == 0 else ""), g.x + cos(a) * 6.2, g.z + sin(a) * 6.2, -rad_to_deg(a) + 90, -0.35, 0.62, 500)

static func _muschio() -> Material:
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/tex/rumore.png"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 1.4; m.albedo_color = Color(0.20, 0.34, 0.10); m.roughness = 1.0; return m

func _cimitero() -> void:
	var r: Vector3 = P.relitto; var c: Vector3 = P.cimitero
	var po: Node3D = L.metti("arcipelago/relitto_poppa", r.x, r.z, 24, 0, 1, 2600, "poppa", r.y - 2.7); po.rotation_degrees = Vector3(3.5, 24, -4.0)
	var pr: Node3D = L.metti("arcipelago/relitto_prua", r.x + 26, r.z + 21, 62, 0, 1, 2600, "prua", -4.6); pr.rotation_degrees = Vector3(-11, 62, 17)
	var q_ponte := func(z: float) -> float: return 4.88 + (-5.0 - z) * 0.111
	var ponte := po.transform * Vector3(-3.2, 4.92, -5.0); var via := po.transform * Vector3(-11.5, 0, -5.4); _asse(Vector3(via.x, G.alt(via.x, via.z) + 0.02, via.z), ponte, 1.7)
	_nodo("giornale", po.transform * Vector3(1.3, q_ponte.call(-9.6) + 0.10, -9.6)); L.metti("oggetti/leggio", 0, 0, 24, 0, 0.9, 120, "leggio3", 0).position = po.transform * Vector3(1.3, q_ponte.call(-9.6), -9.6); _nodo("plancia", po.transform * Vector3(-1.7, q_ponte.call(-9.2), -9.2)); var cass := StaticBody3D.new(); cass.collision_layer = 1; po.add_child(cass); var cst := CollisionShape3D.new(); var cbx := BoxShape3D.new(); cbx.size = Vector3(8.4, 5.0, 6.0); cst.shape = cbx; cst.position = Vector3(0, 6.2, -15.1); cass.add_child(cst)      # il cassero e' pieno
	for q in [["barile", 2.9, -4.1], ["cassa", 2.6, -7.0], ["barile", -2.6, -11.0], ["ossa", -1.0, -4.4]]: var n: Node3D = L._modello("oggetti/" + q[0]); po.add_child(n); n.position = Vector3(q[1], q_ponte.call(q[2]), q[2]); n.rotation_degrees.y = q[2] * 40; for m in n.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 110.0
	# gli altri: velieri inclinati, alberi che spuntano dall'acqua
	for q in [[c.x - 62, c.z + 34, 150, -7.0, Vector3(8, 0, 31)], [c.x - 40, c.z - 92, 40, -8.2, Vector3(-14, 0, -20)], [c.x + 96, c.z - 58, 290, -6.2, Vector3(5, 0, -38)], [c.x + 18, c.z + 118, 210, -8.6, Vector3(20, 0, 12)], [c.x + 160, c.z - 150, 120, -9.5, Vector3(-9, 0, 24)]]:
		var n: Node3D = L.metti("oggetti/veliero", q[0], q[1], q[2], 0, 0.95, 2600, "", q[3]); n.rotation_degrees = Vector3(q[4].x, q[2], q[4].z)
		for m in n.find_children("*Sail*", "MeshInstance3D", true, false): m.visible = false
	for q in [[-30, 22, 40], [34, 30, 200], [6, -34, 110], [70, 8, 310], [-74, -10, 70], [44, 78, 20]]: var a := Vector2(c.x + q[0], c.z + q[1]); var h: float = G.alt(a.x, a.y); L.metti("oggetti/barchetta", a.x, a.y, q[2], 0, 1.1, 500, "", maxf(h, -0.5) - 0.1).rotation_degrees.z = 14 if h > 0.2 else 3
	L.spargi(["ossa", "cranio", "cassa", "barile", "spada"], c.x, c.z, 16, 10); L.spargi(["barile", "cassa", "ossa"], r.x - 6, r.z + 6, 9, 9)
	L.metti("oggetti/altare", c.x, c.z, 0, 0, 0.9, 300)
	# le cinque lanterne, in fila nella rada
	for i in 5:
		var n := Node3D.new(); L.add_child(n); var p := Vector3(r.x - 20.0 - i * 7.0, 0.05, r.z - 27.0 - (i % 2) * 5.0); n.global_position = p; L.nodi["lume%d" % i] = n; var z := CylinderMesh.new(); z.top_radius = 0.42; z.bottom_radius = 0.36; z.height = 0.16; z.radial_segments = 10; z.material = Mats.prendi("legnoS"); var m := MeshInstance3D.new(); m.mesh = z; n.add_child(m); var la := Mats.scena("oggetti/lanterna"); n.add_child(la); la.scale = Vector3.ONE * 1.5; la.position.y = 0.06

func _vulcano() -> void:
	var f: Vector3 = P.fornace; var c: Vector3 = P.cratere
	L.metti("arcipelago/fornace", f.x + 6, f.z - 5, 215, 0, 1, 1500, "fornace"); var ca := _casa("capanna", f.x - 9, f.z - 8, 70, "casa_ampolla", 0.35); ca.scale = Vector3.ONE * 1.05
	for q in [["tavolone", 0, 3, 100], ["scaffale_poz", -4.6, -2.6, 70], ["banco1", -2, 9, 190], ["secchio", 3.4, -1.2, 0], ["barile", 9.6, -6.4, 0], ["barile", 10.4, -5.2, 30]]: L.metti("oggetti/" + q[0], f.x + q[1], f.z + q[2], q[3], 0, 1, 240)
	# vetri: bottiglie, sfere e una fila di gnomi (cristalli) da giardino
	var cv := [Color(0.35, 0.85, 1.0), Color(1.0, 0.62, 0.25), Color(0.55, 1.0, 0.55), Color(1.0, 0.45, 0.62), Color(0.7, 0.6, 1.0)]
	for i in 11: var s := SphereMesh.new(); s.radius = 0.10 + (i % 3) * 0.05; s.height = s.radius * 2.0; s.radial_segments = 16; s.rings = 8; s.material = vetro(cv[i % 5]); var m := MeshInstance3D.new(); m.mesh = s; L.add_child(m); m.global_position = _suolo(f.x - 0.8 + (i % 6) * 0.34, f.z + 2.5 + (i / 6) * 0.7, 0.92 + s.radius); m.visibility_range_end = 70.0
	L.luce(L.nodi.fornace, L.nodi.fornace.basis * Vector3(0, 1.1, 3.6), Color(1.0, 0.45, 0.14), 2.6, 11.0, true, true); _nodo("bolla", L.nodi.fornace.to_global(Vector3(1.9, 1.45, 4.3)))
	# il cratere: la lava dorme sotto la crosta
	var d := CylinderMesh.new(); d.top_radius = 34.0; d.bottom_radius = 34.0; d.height = 0.5; d.radial_segments = 48; d.material = Mats.prendi("lava"); lava = MeshInstance3D.new(); lava.mesh = d; L.add_child(lava); lava.global_position = Vector3(c.x, c.y + 0.35, c.z); lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lava.set_instance_shader_parameter("viva", 0.0)
	luce_lava = OmniLight3D.new(); luce_lava.light_color = Color(1.0, 0.42, 0.12); luce_lava.omni_range = 80.0; luce_lava.light_energy = 0.6; L.add_child(luce_lava); luce_lava.global_position = c + Vector3(0, 12, 0); _nodo("cuore", c + Vector3(0, 0.6, 0))
	for i in 9: var a := i * TAU / 9 + 0.3; L.metti("natura/rocciaD", c.x + cos(a) * (20 + (i % 3) * 5), c.z + sin(a) * (20 + (i % 3) * 5), i * 70, -0.4, 1.4 + (i % 3) * 0.5, 600)
	fumo = Fx.emetti(L, {"n": 26, "vita": 16.0, "m": Fx.mat_fumo(0.0), "dim": 26.0, "vel": 3.0, "vel2": 6.0, "dir": Vector3(0.25, 1, 0.1), "spread": 9, "forma": 8.0, "pos": Vector3.ZERO, "col": [Color(0.30, 0.28, 0.30, 0.0), Color(0.42, 0.40, 0.42, 0.42), Color(0.6, 0.6, 0.62, 0.0)], "aabb": 220.0, "vis": 3600.0}); fumo.global_position = c + Vector3(0, 6, 0)
	var via: Array = G.mondo.dati.strade[5]
	for i in 3: var q: Array = via[int(via.size() * [0.30, 0.55, 0.80][i])]; var n: Node3D = L.metti("natura/rocciaB", q[0], q[1], i * 90, -0.55, 1.5, 500, "bocca%d" % i)

static func vetro(c: Color) -> Material:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c, 0.42); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.2; m.metallic_specular = 0.9; m.rim_enabled = true; m.rim = 0.8; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 0.18; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m

func _sirene() -> void:
	var c: Vector3 = P.sirene
	for i in 3: var a := i * TAU / 3 + 0.5; for g in 2: L.metti("natura/scogliaB", c.x + cos(a) * 16, c.z + sin(a) * 16, i * 120 + g * 180, -1.2, 0.75, 1200)
	for i in 5: var a := i * TAU / 5; L.metti("natura/rocciaC", c.x + cos(a) * 7, c.z + sin(a) * 7, i * 70, -0.5, 1.9, 500)
	# i faraglioni: cinque sagome, ognuna girata e scalata a modo suo, con del verde dove c'e' un ripiano
	var ci: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/arcipelago/guglie.json")); var corpo := StaticBody3D.new(); corpo.collision_layer = 1; L.add_child(corpo); var forme := {}; var celle := {}; var verde := {}
	for q in G.mondo.dati.get("guglie", []):
		var h := absi(int(q[0] * 7.0) + int(q[1] * 13.0)); var r: float = q[2]; var k: String = ["guglia2", "guglia1", "guglia4", "guglia0"][h % 4] if r > 0.95 else (["guglia0", "guglia1", "guglia4", "guglia3"][h % 4] if r > 0.6 else ["guglia3", "guglia0", "guglia4"][h % 3]); var s: float = r * 20.0 * {"guglia0": 1.0, "guglia1": 0.86, "guglia2": 0.80, "guglia3": 1.25, "guglia4": 0.80}[k]
		var T := Transform3D((Basis(Vector3.UP, deg_to_rad(float(q[3]))) * Basis(Vector3.RIGHT, deg_to_rad(float(h % 9) - 4.0))).scaled(Vector3.ONE * s), Vector3(q[0], -0.02 * s, q[1])); var ce := Vector2i(floori(T.origin.x / 96.0), floori(T.origin.z / 96.0)); if not celle.has([k, ce]): celle[[k, ce]] = []
		celle[[k, ce]].append(T); if not forme.has(k): forme[k] = Mats.maglia("arcipelago/" + k, k).create_trimesh_shape()
		var cs := CollisionShape3D.new(); cs.shape = forme[k]; cs.transform = T; corpo.add_child(cs); var n := 0
		for p in ci[k]:
			if n >= 1 + int(s / 6.0): break
			n += 1; var pa: bool = k == "guglia4" and n == 1 and r > 0.7; var sp: String = "palma1" if pa else ["cespuglio1", "cespuglio3"][(h + n) % 2]; var w: Vector3 = T * Vector3(p[0], p[1], p[2]); var z: float = 0.8 if pa else (0.5 + 0.12 * float((h + n * 5) % 5)); if not verde.has([sp, ce]): verde[[sp, ce]] = []
			verde[[sp, ce]].append(Transform3D(Basis(Vector3.UP, float(h + n * 40)).scaled(Vector3.ONE * z), w - Vector3(0, 0.25, 0)))
	for c2 in celle: _gruppo(Mats.maglia("arcipelago/" + c2[0], c2[0]), celle[c2], 1800.0)
	for c2 in verde: _gruppo(Mats.maglia("alberi/" + c2[0], c2[0] + "_1"), verde[c2], 420.0)

func _gruppo(me: Mesh, l: Array, vis: float) -> void:
	var m := Vector3.ZERO; for T in l: m += T.origin
	m /= l.size(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = l.size()
	for j in l.size(): var T: Transform3D = l[j]; T.origin -= m; mm.set_instance_transform(j, T); mm.set_instance_custom_data(j, Color(fposmod(T.origin.x * 0.37 + j * 0.31, 1.0), 0.5, 0.0, 1.0))
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.visibility_range_end = vis; i.visibility_range_end_margin = 10.0; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; L.add_child(i); i.global_position = m

func _sommersa() -> void:
	var c: Vector3 = P.sommersa; var x := c.x; var z := c.z; var rg := RandomNumberGenerator.new(); rg.seed = 31
	var tipi := ["casa6", "casa1", "casa3", "casa6", "casa1", "casa4"]
	for i in 11:
		var a := i * TAU / 11 + 0.25; var r := 52.0 + (i % 3) * 13.0; if absf(wrapf(a + PI / 2, -PI, PI)) < 0.34: continue
		var n := _casa(tipi[i % 6], x + cos(a) * r, z + sin(a) * r, -rad_to_deg(a) - 90 + rg.randf_range(-12, 12), "", -1.7 - (i % 2) * 0.8); n.rotation_degrees.x = rg.randf_range(-7, 7); n.rotation_degrees.z = rg.randf_range(-6, 6)
	L.metti("edifici/fontana", x, z, 0, -0.1, 1, 500); L.metti("oggetti/statua", x, z - 0.2, 0, 0.4, 1.3, 600)
	for i in 14: var a := i * TAU / 14; L.metti("oggetti/" + ["colonna", "colonna_r", "colonna", "colonna_t"][i % 4], x + cos(a) * 24, z + sin(a) * 24, i * 44, -0.2, 1.2, 500)
	for q in [[0, 24, 0], [24, 0, 90], [-24, 0, 90]]: L.metti("oggetti/arco", x + q[0], z + q[1], q[2], -0.2, 1.3, 600)
	for i in 10: var a := i * TAU / 10 + 0.3; L.metti("oggetti/lampione", x + cos(a) * 33, z + sin(a) * 33, i * 70, -0.1, 1, 300).rotation_degrees.z = rg.randf_range(-14, 14)
	L.spargi(["vaso", "barile", "cassa", "vaso", "sedia", "calderone", "ossa"], x, z, 60, 34); L.metti("oggetti/barchetta", x - 16, z + 40, 70, 0, 1, 300).rotation_degrees.x = 24
	# le tre campane piccole e la torre
	for i in 3: var q: Array = [[-37.0, 14.0, 40], [34.0, 27.0, -50], [30.0, -30.0, 130]][i]; var t: Node3D = L.metti("oggetti/trespolo", x + q[0], z + q[1], q[2], 0.9, 1, 600); var k: Node3D = L._modello("oggetti/campana"); k.position = t.position + Vector3(0, 1.72, 0); k.rotation_degrees.y = q[2]; L.add_child(k); L.nodi["campana_a%d" % i] = k
	var w: Vector3 = P.campanile; var to: Node3D = L.metti("arcipelago/campanile", w.x, w.z, 0, 0, 1, 4500, "campanile", w.y); var ca: Node3D = L._modello("oggetti/campana"); to.add_child(ca); ca.scale = Vector3.ONE * 2.0; ca.position = Vector3(0, 9.05, 0); L.nodi["campanone"] = ca
	for m in ca.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 900.0
	_asse(Vector3(w.x + 1.2, -1.6, w.z + 11.5), Vector3(w.x + 1.2, w.y + 7.50, w.z + 2.4), 1.7); _nodo("registro3", to.to_global(Vector3(-1.4, 7.47, 0.4))); L.metti("oggetti/leggio", 0, 0, 100, 0, 0.8, 160, "", 0).position = to.to_global(Vector3(-1.4, 7.47, 0.4))
	_alghe(c)

func _alghe(c: Vector3) -> void:
	## praterie di alghe che ondeggiano e coralli
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# un ciuffo: otto nastri sottili, ondulati, alti ognuno a modo suo. UV: di traverso, altezza; colore: caso
	var r0 := RandomNumberGenerator.new(); r0.seed = 5
	for r in 8:
		var an := r * 2.39996 + r0.randf_range(-0.3, 0.3); var fuori := Vector3(cos(an), 0, sin(an)); var lato := Vector3(-sin(an + 0.6), 0, cos(an + 0.6)); var h := r0.randf_range(0.42, 1.0); var larga := r0.randf_range(0.014, 0.030); var pie := fuori * r0.randf_range(0.02, 0.13); var pende := r0.randf_range(0.05, 0.30); var f := r0.randf() * TAU; var q := r0.randf()
		var punto := func(k: float, s: float) -> Vector3: return pie + fuori * pende * k * k * h + Vector3(0, k * h, 0) + (lato + fuori * sin(k * 15.0 + f + s) * 0.35) * s * larga * (0.35 + 1.1 * sin(PI * minf(k * 0.93 + 0.07, 1.0))) + lato * sin(k * 6.0 + f) * 0.018
		for k in 6:
			var a := k / 6.0; var b := (k + 1) / 6.0
			for v in [[a, -1.0], [b, -1.0], [a, 1.0], [a, 1.0], [b, -1.0], [b, 1.0]]: st.set_normal((fuori * 0.6 + Vector3(0, 0.5, 0) + lato * v[1] * 0.35).normalized()); st.set_uv(Vector2(v[1] * 0.5 + 0.5, v[0])); st.set_color(Color(q, h, 0)); st.add_vertex(punto.call(v[0], v[1]))
	var me := st.commit(); var ma := ShaderMaterial.new(); ma.shader = Mats.sh("alga"); me.surface_set_material(0, ma); var rg := RandomNumberGenerator.new(); rg.seed = 8; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; var tr := []
	for i in 2600:
		var a := rg.randf() * TAU; var r := sqrt(rg.randf()) * 135.0; var x := c.x + cos(a) * r; var z := c.z + sin(a) * r; if sin(x * 0.11) + cos(z * 0.13 + x * 0.05) < 0.25: continue
		tr.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(1.6, 1, 1.6) * rg.randf_range(0.9, 2.9)), _suolo(x, z, -0.1)))
	mm.instance_count = tr.size(); for i in tr.size(): mm.set_instance_transform(i, tr[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = 330.0; L.add_child(n)
	if ResourceLoader.exists("res://assets/models/arcipelago/corallo0.glb"):
		for i in 60: var a := rg.randf() * TAU; var r := rg.randf_range(14, 140); L.metti("arcipelago/corallo%d" % (i % 4), c.x + cos(a) * r, c.z + sin(a) * r, rg.randf() * 360, -0.1, rg.randf_range(0.8, 2.4), 190)

func _ultima() -> void:
	var c: Vector3 = P.casa; var x := c.x; var z := c.z; var ca := _casa("capanna", x, z, 165, "capanna3", 0.45); ca.rotation_degrees = Vector3(1.5, 165, 5.0)
	L.campo_fuoco(x - 7, z + 8); for q in [["panca2", -9.2, 9.4, 40], ["barile", 4.4, 3.4, 0], ["cassa", 4.9, 2.0, 25], ["secchio", 3.4, 4.8, 0], ["canna", -4.0, 3.4, 0]]: L.metti("oggetti/" + q[0], x + q[1], z + q[2], q[3], 0, 1, 200)
	L.metti("oggetti/barchetta", x - 24, z + 52, 130, 0, 1, 500).rotation_degrees.z = 160
	# dentro casa, e fuori: quello che si guarda
	var w := ca.transform; _nodo("tazze", w * Vector3(1.6, 0.92, -1.9)); _nodo("tacche", w * Vector3(-2.35, 1.5, 0.4)); _nodo("disegno", w * Vector3(0.3, 1.7, -3.1)); _nodo("libro3", w * Vector3(-1.5, 0.62, -2.3)); _nodo("amaca", _suolo(x + 13, z - 7, 0.9))
	for q in [["tavolo", 1.6, -2.0, 0, 0.06], ["letto", -1.7, -2.0, 0, 0.06], ["sgabello", 0.5, -1.4, 0, 0.06], ["candela", 2.2, -2.1, 0, 0.88]]: var n: Node3D = L._modello("oggetti/" + q[0]); ca.add_child(n); n.position = Vector3(q[1], q[4], q[2]); n.rotation_degrees.y = q[3]; for m in n.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 60.0
	for i in 2: var cy := CylinderMesh.new(); cy.top_radius = 0.055; cy.bottom_radius = 0.045; cy.height = 0.11; cy.radial_segments = 14; cy.material = Mats.piatto([Color(0.75, 0.30, 0.20), Color(0.25, 0.42, 0.60)][i], "", 0.3); var m := MeshInstance3D.new(); m.mesh = cy; ca.add_child(m); m.position = Vector3(1.45 + i * 0.28, 0.92, -1.85); m.visibility_range_end = 40.0
	_tacche(ca); _amaca(L.nodi.amaca.global_position)

func _tacche(ca: Node3D) -> void:
	## duemilacinquecentocinquantaquattro segni di coltello, a gruppi di cinque
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var b := BoxMesh.new(); b.size = Vector3(0.006, 0.055, 0.006); var ma := StandardMaterial3D.new(); ma.albedo_color = Color(0.83, 0.70, 0.50); ma.roughness = 1.0; b.material = ma; mm.mesh = b; mm.instance_count = 2554; var rg := RandomNumberGenerator.new(); rg.seed = 5
	for i in 2554:
		var riga := i / 90; var col := i % 90; var g := i % 5; var x := -1.75 + col * 0.026 + (col / 5) * 0.014; var y := 2.15 - riga * 0.068; var ba := Basis(Vector3.BACK, rg.randf_range(-0.08, 0.08) + (1.05 if g == 4 else 0.0)); if g == 4: x -= 0.052; ba = ba.scaled(Vector3(1, 1.7, 1))
		if i == 2553: ba = Basis().scaled(Vector3(1.6, 4.0, 1.6)); y -= 0.05
		mm.set_instance_transform(i, Transform3D(ba, Vector3(x, y, 0)))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = 30.0; ca.add_child(n); n.position = Vector3(-2.52, 0.0, 0.2); n.rotation_degrees.y = 90

func _amaca(p: Vector3) -> void:
	## una rete fra due palme, con due cuscini
	for s in [-1, 1]: L.metti("alberi/palma%d" % (1 if s < 0 else 2), p.x + s * 1.9, p.z, 90 * s, -0.1, 0.9, 900)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		for k in 6:
			var f := func(u: float, v: float) -> Vector3: var c := sin(u * PI); return Vector3((u - 0.5) * 3.4, -0.62 * c + 0.62 - 0.16 * cos((v - 0.5) * PI) * c, (v - 0.5) * 1.15 * (0.22 + 0.78 * c))
			for q in [[0, 0], [1, 0], [0, 1], [0, 1], [1, 0], [1, 1]]: st.set_uv(Vector2((i + q[0]) / 4.0, (k + q[1]) / 3.0)); st.add_vertex(f.call((i + q[0]) / 16.0, (k + q[1]) / 6.0))
	st.generate_normals(); var ma := StandardMaterial3D.new(); ma.albedo_color = Color(0.78, 0.68, 0.48); ma.cull_mode = BaseMaterial3D.CULL_DISABLED; ma.roughness = 1.0; var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = ma; L.nodi.amaca.add_child(m); m.position.y = -0.1; m.visibility_range_end = 160.0
	for s in [-1, 1]: var sa: Node3D = L._modello("oggetti/sacco"); L.nodi.amaca.add_child(sa); sa.scale = Vector3(0.55, 0.32, 0.55); sa.position = Vector3(s * 0.75, 0.02, 0); sa.rotation_degrees = Vector3(0, s * 80, 0)

func _isolette() -> void:
	for i in 10:
		var c: Vector3 = P["isoletta%d" % i]
		match i % 5:
			0: L.metti("oggetti/rovinaB", c.x + 5, c.z - 4, i * 40, -0.4, 0.8, 1200); L.metti("oggetti/colonna_r", c.x - 4, c.z + 3, 0, -0.1, 1, 500)
			1: L.metti("oggetti/menhir2", c.x, c.z, i * 30, -0.3, 1.2, 900)
			2: L.metti("oggetti/tenda", c.x + 3, c.z, i * 50, 0, 1, 500); L.campo_fuoco(c.x - 2, c.z + 3); L.metti("oggetti/cassa", c.x - 4, c.z - 1, 20, 0, 1, 160)
			3: L.metti("oggetti/arco", c.x, c.z, i * 25, -0.1, 1.2, 900); L.metti("oggetti/statua", c.x, c.z - 5, i * 25, 0, 1.0, 900)
			4: L.metti("oggetti/barchetta", c.x + 2, c.z + 2, i * 60, 0, 1.1, 500).rotation_degrees.z = 20; L.spargi(["ossa", "barile", "cassa"], c.x, c.z, 5, 5)

# ---------- quello che cambia con la storia
func stato() -> void:
	var st = G.storia; if st == null or not st.has_method("fatta"): return
	tart.metti(1.0 if ha("dondola") else 0.0)
	for i in 3:
		var n: Node3D = L.nodi.get("pietra%d" % i); if n and ha("dondola") and n.has_node("muschio"): n.get_node("muschio").queue_free()
	if ha("promessa"): for i in 5: accendi_lume(i, true)
	if ha("vetriola"): sveglia_vulcano(true)
	if st.fatta("olio3"): accendi_faro(true)

func accendi_faro(subito := false) -> void:
	if fascio: return
	fascio = Node3D.new(); L.add_child(fascio); fascio.global_position = L.nodi.faro.global_position + Vector3(0, 24.0, 0)
	for s in 2:
		var c := Fx.colonna(fascio, Color(1.0, 0.86, 0.55, 0.40), 1100.0, 7.0, 1.0); c.rotation = Vector3(PI / 2, s * PI, 0); c.position = Vector3(0, 0, 550.0 * (-1 if s else 1)); (c.mesh as CylinderMesh).top_radius = 34.0; (c.mesh as CylinderMesh).bottom_radius = 1.0
	var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(3, 2.6, "", Color(1.0, 0.82, 0.5)), 5.0); fascio.add_child(q)
	if not subito: fascio.scale = Vector3(1, 1, 0.01); fascio.create_tween().tween_property(fascio, "scale", Vector3.ONE, 2.4).set_trans(Tween.TRANS_CUBIC)

func accendi_lume(i: int, subito := false) -> void:
	if _lumi.has(i): return
	var n: Node3D = L.nodi["lume%d" % i]; _lumi[i] = n; Fx.fuoco(n, Vector3(0, 0.42, 0), 0.22, false, Color(1.0, 0.75, 0.42)); L.luce(n, Vector3(0, 0.6, 0), Color(1.0, 0.68, 0.36), 1.5, 9.0, true, true)
	if not subito: Fx.colonna(n, Color(1.0, 0.8, 0.5, 0.5), 60.0, 0.6, 1.0)

func sveglia_vulcano(subito := false) -> void:
	var tw := lava.create_tween().set_parallel(); var d := 0.01 if subito else 3.0
	tw.tween_method(func(v: float): lava.set_instance_shader_parameter("viva", v); luce_lava.light_energy = 0.6 + v * 5.0, 0.0, 1.0, d); fumo.amount_ratio = 1.0

func erutta(k := 1.0) -> void:
	## una fontana di fuoco, i lapilli, e il fumo che si porta via la luce
	var c: Vector3 = P.cratere + Vector3(0, 4, 0)
	# la fontana: centinaia di getti di lava che si allungano salendo, un alone attorno, le fiamme alla bocca, i lapilli che ricadono
	Fx.emetti(G.magia, {"pos": c, "una": true, "espl": 0.16, "n": int(560 * k), "vita": 4.4, "m": Fx.mat_scintilla(2.2, 3.4), "lungo": true, "dim": 3.6, "smin": 0.35, "smax": 1.5, "vel": 20.0, "vel2": 60.0 * k, "dir": Vector3.UP, "spread": 11, "grav": Vector3(1.0, -13, 0.4), "forma": 4.0, "aabb": 200.0, "vis": 3200.0, "col": [Color(1.0, 0.78, 0.38, 0.9), Color(1.0, 0.36, 0.06, 0.85), Color(0.55, 0.05, 0.0, 0)], "scala": [0.7, 1.0, 0.45]})
	Fx.emetti(G.magia, {"pos": c, "una": true, "espl": 0.3, "n": int(34 * k), "vita": 3.2, "m": Fx.mat(0, 1.0), "dim": 30.0, "vel": 10.0, "vel2": 34.0 * k, "dir": Vector3.UP, "spread": 9, "grav": Vector3(1.0, -9, 0.4), "forma": 4.0, "aabb": 200.0, "vis": 3200.0, "col": [Color(1.0, 0.46, 0.12, 0.30), Color(1.0, 0.22, 0.03, 0.22), Color(0.45, 0.03, 0.0, 0)], "scala": [0.5, 1.0, 1.2]})
	Fx.emetti(G.magia, {"pos": c + Vector3(0, 3, 0), "una": true, "espl": 0.5, "n": int(26 * k), "vita": 2.6, "m": Fx.mat(4, 1.2, "fire.webp"), "dim": 30.0, "vel": 8.0, "vel2": 26.0, "dir": Vector3.UP, "spread": 14, "forma": 8.0, "aabb": 160.0, "vis": 3200.0, "col": [Color(1, 0.72, 0.32, 1), Color(1, 0.34, 0.07, 0.95), Color(0.35, 0.05, 0.02, 0)], "anim": true, "scala": [0.7, 1.0, 1.3]})
	Fx.emetti(G.magia, {"pos": c, "una": true, "espl": 0.5, "n": int(420 * k), "vita": 5.6, "m": Fx.mat_scintilla(5.0, 5.0), "lungo": true, "dim": 0.95, "smin": 0.4, "smax": 1.6, "vel": 26.0, "vel2": 72.0 * k, "dir": Vector3.UP, "spread": 32, "grav": Vector3(0, -13, 0), "forma": 6.0, "aabb": 240.0, "vis": 3200.0, "col": [Color(1, 0.85, 0.5), Color(1, 0.42, 0.10), Color(0.6, 0.08, 0.02, 0)]})
	# il fumo: rosso dove nasce, nero dove arriva
	Fx.emetti(G.magia, {"pos": c + Vector3(0, 10, 0), "una": true, "espl": 0.05, "n": int(46 * k), "vita": 15.0, "m": Fx.mat_fumo(0.35), "dim": 44.0, "vel": 11.0, "vel2": 24.0, "dir": Vector3(0.20, 1, 0.08), "spread": 9, "forma": 10.0, "aabb": 420.0, "vis": 3600.0, "col": [Color(0.85, 0.28, 0.07, 0.0), Color(0.20, 0.13, 0.12, 0.92), Color(0.10, 0.09, 0.10, 0.0)], "scala": [0.45, 1.3, 2.6]})
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.45, 0.14); l.omni_range = 300.0; l.light_energy = 30.0 * k; l.light_specular = 0.2; L.add_child(l); l.global_position = c + Vector3(0, 50, 0); var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, 4.2).set_trans(Tween.TRANS_QUAD); tw.tween_callback(l.queue_free)
func spegni_bocca(i: int) -> void: if _bocche.has(i): (_bocche[i] as GPUParticles3D).emitting = false

func _process(dt: float) -> void:
	if G.mondo == null or L == null: return
	_t += dt
	if fascio: fascio.rotation.y = _t * 0.32
	for i in 5: var n: Node3D = L.nodi.get("lume%d" % i); if n and is_instance_valid(n): n.position.y = G.mare.livello(n.position.x, n.position.z) + 0.05; n.rotation = Vector3(sin(_t * 0.9 + i) * 0.05, 0, cos(_t * 0.8 + i) * 0.05)
	if L.nodi.has("campanone"): L.nodi.campanone.rotation.x = sin(_t * 1.1) * 0.03 * vita()
	if L.nodi.has("amaca"): L.nodi.amaca.rotation.x = sin(_t * 0.7) * 0.05
	for q in _gabbiani: _vola(q, dt)

# ---------- dove sei: titoli, tempo, musica, vento
func dove(o: Vector3) -> String:
	for k in RAGGI: var p: Vector3 = P["piazza" if k == "capo" else k]; if Vector2(o.x - p.x, o.z - p.z).length() < RAGGI[k]: return k
	return ""
func titolo_di(k: String) -> Array:
	if DI.has(k) and ha(DI[k]): return [nome_di(DI[k]), {"ancora": "Àncora, o ancóra: dipende se arrivi o riparti", "dondola": "L'isola che dorme", "promessa": "Da qui si partiva giurando di tornare", "vetriola": "Dove la sabbia impara a cantare", "altomare": "La città di chi risponde", "ultima": "Casa, per sette anni"}[DI[k]]]
	return TITOLI[k]
func carta() -> Array:
	## che cosa sa gia' la carta: [{p, r, nome, vero, vista}]
	var l := []; var vi: Array = G.dati.get("viste3", [])
	for k in RAGGI: var su: bool = DI.has(k) and ha(DI[k]); l.append({"p": P[k], "r": float(RAGGI[k]) * 1.45, "nome": nome_di(DI[k]) if su else TITOLI[k][0], "vero": su, "vista": su or vi.has(k)})
	return l
func zona(o: Vector3) -> void:
	## chiamata due volte al secondo da gioco.gd
	var t: String = G.storia.attuale(); var z := dove(o); var v := vita(); var b := {"capo": "ancora"}.get(z, "") as String
	if z != _zona:
		_zona = z; if z != "": var ke: Array = G.dati.get("viste3", []); if not ke.has(z): ke.append(z); G.dati.viste3 = ke
		if z != "" and not (z == "sirene" and t == "sirene3"):
			var q := titolo_di(z); var vi: Array = G.dati.get("visti3", []); if not vi.has(q[0]): vi.append(q[0]); G.dati.visti3 = vi; if G.ui.dial.is_empty(): G.ui.titolo(q[0], q[1], 2.8)
	if t in ["bonaccia3", "ultima3"]: v = 0.0
	if t not in ["muta3"]: G.mare.forza_mira = lerpf(0.05, 1.0, v); G.cielo.tempesta_mira = 0.0 if v < 1.0 else smoothstep(0.7, 0.95, sin(Time.get_ticks_msec() * 0.0000061 + 1.3)) * 0.5
	G.cielo.forza_vento = lerpf(0.10, 1.0, v); G.cielo.copertura = lerpf(0.60, 0.42, v)
	if t not in ["bonaccia3"]: G.barca.vento_c = lerpf(0.72, 1.0, v)
	if t not in ["sirene3", "olio3"]: G.cielo.nebbia_mira = 0.10 * (1.0 - v) if z != "sirene" else (0.34 if v < 1.0 else 0.0)
	G.cielo.limpido = G.segui(G.cielo.limpido, 1.0 if z == "sommersa" else 0.35, 0.5, 0.5)
	for q in _gabbiani: q.n.visible = v > 0.3 and G.cielo.notte < 0.7
func brano() -> String:
	var t: String = G.storia.attuale()
	if t == "bonaccia3" or t == "sirene3": return "bonaccia"
	if _zona == "sommersa" and G.pg.immerso: return "altomare"
	return "isole" if vita() < 1.0 else ("mare" if G.pg.modo == "barca" else "isole")

# ---------- bottiglie, forzieri e pietre-guida
func tesori() -> void:
	var bo := [["capo", 118, 92], ["capo", -152, 24], ["tartaruga", 96, 84], ["cimitero", 118, -146], ["vetro", -224, 150], ["isoletta1", 0, 30], ["isoletta3", -38, 20], ["isoletta2", 10, 42], ["isoletta8", 40, -20], ["ultima", 60, 26]]
	for k in bo.size():
		var b: Vector3 = P["piazza" if bo[k][0] == "capo" else bo[k][0]]; var c := Vector3(b.x + bo[k][1], 0, b.z + bo[k][2]); var best := c; var bd := 1e9
		for i in 500: var a := i * 2.4; var r := sqrt(i) * 5.0; var q := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r); var h: float = G.alt(q.x, q.z); if h > 0.30 and h < 1.5 and r < bd: bd = r; best = Vector3(q.x, h, q.z)
		G.gioco._tesoro("bott3", k, best)
	var f := [["faro", -9, -6], ["isoletta0", 4, 4], ["isoletta4", 3, 2], ["isoletta5", 5, -4], ["isoletta6", -4, 5], ["isoletta7", 2, 4], ["isoletta9", 2, 2], ["sommersa", 6, 34], ["sommersa", -52, -20], ["sirene", 4, 9]]
	for k in f.size(): var b: Vector3 = P[f[k][0]]; G.gioco._tesoro("forz3", k, _suolo(b.x + f[k][1], b.z + f[k][2]))
	for q in [["piazza", "", "ancora", 9, 15], ["tartaruga", "", "dondola", 30, 12], ["cimitero", "", "promessa", 8, 8], ["fornace", "", "vetriola", -12, 10], ["casa", "", "ultima", 11, 12]]:
		var p := _suolo(P[q[0]].x + q[3], P[q[0]].z + q[4]); var m: Node3D = L.metti("oggetti/menhir", p.x, p.z, 30, -0.2, 0.8, 500); var g := {"id": "3" + q[0], "nome": nome_di(q[2]) if ha(q[2]) else {"piazza": "Il villaggio del faro", "tartaruga": "L'isola tonda", "cimitero": "Il cimitero delle navi", "fornace": "L'isola che fuma", "casa": "L'ultima isola"}[q[0]], "pos": p, "nodo": m, "accesa": false}; G.gioco.guide.append(g); if (G.dati.get("guide", []) as Array).has(g.id): G.gioco._accendi_guida(g)

# ---------- quando un nome torna
func fascio_nome(k: String, c: Color) -> void:
	## una colonna di luce sull'isola che si e' ricordata di se'
	var p: Vector3 = P[{"dondola": "tartaruga", "promessa": "cimitero", "vetriola": "cratere", "altomare": "campanile", "ultima": "casa"}.get(k, "faro")]; var n := Node3D.new(); L.add_child(n); n.global_position = p; var co := Fx.colonna(n, Color(c, 0.7), 420.0, 5.0, 1.4); co.scale = Vector3(0.05, 1, 0.05); var tw := co.create_tween(); tw.tween_property(co, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_BACK); tw.tween_interval(26.0); tw.tween_property(co, "scale", Vector3(0.02, 1, 0.02), 3.0); tw.tween_callback(n.queue_free)
func lumi_al_largo(t: float) -> void:
	for i in 5: var n: Node3D = L.nodi.get("lume%d" % i); if n and is_instance_valid(n): var p := n.position + VIA_LUMI * (36.0 + i * 9.0); n.create_tween().tween_property(n, "position", Vector3(p.x, 0, p.z), t)
func risveglio() -> void:
	## il vento torna tutto insieme
	G.mare.forza_mira = 1.15; G.cielo.forza_vento = 1.6; G.cielo.nebbia_mira = 0.0; G.suono.fai("s_ventus", 2, 0.5); if not ha("ultima"): ritrova("ultima")
	for q in _gabbiani: q.n.visible = true

func addobba(roba: Node3D, c: Vector3) -> void:
	## la festa: lanterne appese fra le case, tavole apparecchiate, luci sull'acqua
	var rg := RandomNumberGenerator.new(); rg.seed = 21
	for k in 7:
		var a := Vector3(c.x + cos(k * TAU / 7) * 15.0, 0, c.z + sin(k * TAU / 7) * 13.0); var b := Vector3(c.x + cos((k + 2) * TAU / 7) * 15.0, 0, c.z + sin((k + 2) * TAU / 7) * 13.0); a.y = G.alt(a.x, a.z) + 4.4; b.y = G.alt(b.x, b.z) + 4.4
		for i in 7: var t := (i + 0.5) / 7.0; var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 1.0, 0); var n := Node3D.new(); roba.add_child(n); n.global_position = p; var m := MeshInstance3D.new(); var x := SphereMesh.new(); x.radius = 0.17; x.height = 0.40; x.radial_segments = 12; x.rings = 6; m.mesh = x; m.material_override = Mats.piatto([Color(1.0, 0.72, 0.36), Color(0.45, 0.85, 1.0), Color(1.0, 0.55, 0.42), Color(0.75, 1.0, 0.6)][(i + k) % 4], "", 0.8, 0.0, 1.8); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m); if i == 3: L.luce(n, Vector3.ZERO, Color(1.0, 0.72, 0.42), 1.8, 12.0, true, true)
	for q in [["tavolone", -3, 1.5, 90], ["tavolone", 0, 1.8, 90], ["panca", -4.6, 1.5, 90], ["panca", 1.6, 1.8, 270]]: var n: Node3D = Mats.scena("oggetti/" + q[0]); roba.add_child(n); n.global_position = _suolo(c.x + q[1], c.z + q[2]); n.rotation_degrees.y = q[3]
	for q in ["pesce", "mela", "zucca", "candela", "mela", "candela", "vaso", "pesce"]: var n: Node3D = Mats.scena("oggetti/" + q); roba.add_child(n); n.global_position = _suolo(c.x + rg.randf_range(-3.3, 0.3), c.z + rg.randf_range(0.4, 2.8), 0.84); n.rotation_degrees.y = rg.randf() * 360
	for k in 34:
		var p := Vector3(P.molo.x + rg.randf_range(-70, 70), 0, P.molo.z + rg.randf_range(16, 110))
		if G.alt(p.x, p.z) > -0.8: continue
		var n := Node3D.new(); roba.add_child(n); n.global_position = p; var la := Mats.scena("oggetti/lanterna"); n.add_child(la); la.scale = Vector3.ONE * 1.5; Fx.fuoco(n, Vector3(0, 0.32, 0), 0.2, false, Color(1.0, 0.75, 0.42)); if k % 7 == 0: L.luce(n, Vector3(0, 0.6, 0), Color(1.0, 0.7, 0.38), 1.6, 12.0, true, true)

# ---------- i gabbiani tornano col vento
func gabbiani() -> void:
	var l := [P.molo + Vector3(1.4, 0, 14), P.molo + Vector3(-1.4, 0, 27), P.faro + Vector3(-3, 0, 9), P.piazza + Vector3(-9, 0, 9), P.molo + Vector3(9, 0, -8), P.casa + Vector3(-14, 0, 20), P.fornace + Vector3(-16, 0, 12)]
	for k in l.size():
		var n: Node3D = Mats.scena("creature/uccello"); L.add_child(n); n.scale = Vector3.ONE * 0.42; var p: Vector3 = l[k]; p.y = 1.34 if k < 2 else G.alt(p.x, p.z); n.global_position = p; n.rotation.y = k * 1.3; n.visible = false; var a: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		for x in ["vola", "plana", "fermo", "cammina"]: a.get_animation(x).loop_mode = Animation.LOOP_LINEAR
		a.play("fermo"); a.seek(k * 0.3, true); _gabbiani.append({"n": n, "a": a, "casa": p, "st": "posa", "t": 0.0, "v": Vector3.ZERO, "k": k})
func _vola(q: Dictionary, dt: float) -> void:
	var n: Node3D = q.n
	if not n.visible or G.pg == null: return
	var o: Vector3 = G.pg.global_position; var d := n.global_position.distance_to(o); q.t += dt
	if d > 260.0: return
	if q.st == "posa":
		if d < 6.5 or q.t > 25.0 + q.k * 7.0: q.st = "su"; q.t = 0.0; q.v = (n.global_position - o).normalized() * 3.0 + Vector3(0, 4.0, 0); q.a.play("vola", 0.1, 1.5); G.suono.qui("s_gabbiano", n.global_position, -2, 1.0, 12)
		return
	var pl: bool = fmod(q.t, 5.0) < 2.6 and q.t > 3.0 and q.st == "su"; var an := "plana" if pl else "vola"
	if q.a.current_animation != an: q.a.play(an, 0.45)
	if q.st == "su":
		var c: Vector3 = q.casa + Vector3(cos(q.t * 0.5 + q.k) * 26.0, 13.0 + sin(q.t * 0.7) * 3.0, sin(q.t * 0.5 + q.k) * 26.0); q.v = (q.v as Vector3).lerp((c - n.global_position).limit_length(9.0), 1.0 - exp(-dt * 1.6))
		if q.t > 18.0 and o.distance_to(q.casa) > 12.0: q.st = "giu"; q.t = 0.0
	else:
		var v: Vector3 = q.casa - n.global_position; q.v = (q.v as Vector3).lerp(v.limit_length(6.0), 1.0 - exp(-dt * 2.2))
		if v.length() < 0.35: q.st = "posa"; q.t = 0.0; q.v = Vector3.ZERO; n.global_position = q.casa; n.rotation.x = 0.0; q.a.play("fermo", 0.3); return
		if o.distance_to(q.casa) < 8.0: q.st = "su"; q.t = 0.0
	n.global_position += q.v * dt; var h := Vector3(q.v.x, 0, q.v.z); if h.length() > 0.3: n.rotation.y = lerp_angle(n.rotation.y, atan2(h.x, h.z), 1.0 - exp(-dt * 4.0))
