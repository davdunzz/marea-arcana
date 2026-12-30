extends Node3D
## Costruisce paesi, rovine, castello e tutto quello che non e' natura.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Isole = preload("res://game/isole.gd")
const Aloni = preload("res://game/aloni.gd")
const Minuzie = preload("res://game/minuzie.gd")
const Banco = preload("res://game/banco.gd")
var P := {}                        # luoghi della mappa: nome -> Vector3
var nodi := {}                     # nodi con nome, usati dalle missioni
var luci: Array = []               # [nodo, scarto, colore, energia, raggio, sempre, fiamma]
var attive: Array[OmniLight3D] = []
var faro_l: Node3D                  # la lampada del faro di Portolume: di notte gira sul mare
const S_LUMI := 1 << 16            # strato di lampioni e lanterne: non fanno ombra alla propria luce
var lavate: Array = []              # le luci larghe sulle mura della scuola
var stella: MeshInstance3D          # e la stella in cima
var minuzie: Minuzie                # erbacce, panni tesi, fumo dei comignoli
var aloni: Aloni                    # il velo di luce attorno ai lumi
const VERE := [[8, 60.0], [12, 80.0], [20, 110.0], [28, 120.0]]      # luci vere accese insieme e fin dove, per livello di qualita'
var base_luci: Node3D              # fuori da qui: restano accese anche quando il mondo e' nascosto (dentro la scuola)
var _scene := {}
var pale: Array = []
var _t := 0.0
var rng := RandomNumberGenerator.new()

func _modello(p: String, mappa := {}) -> Node3D:
	var k := p + str(mappa)
	if not _scene.has(k):
		_scene[k] = Mats.scena(p, mappa)
		if p == "edifici/capanna": _rampa(_scene[k])
	return _scene[k].duplicate()

func _rampa(n: Node3D) -> void:
	## i gradini della capanna si vedevano soltanto: una rampa sotto i piedi li fa salire senza saltare
	var c := StaticBody3D.new(); c.name = "capanna_gradini"; var f := CollisionShape3D.new(); var s := ConvexPolygonShape3D.new(); var l := PackedVector3Array()
	for x in [-1.64, -0.36]: l.append_array([Vector3(x, 0.30, 3.30), Vector3(x, 0.30, 3.56), Vector3(x, -1.90, 6.20), Vector3(x, -2.20, 6.20), Vector3(x, -0.40, 3.30)])
	s.points = l; f.shape = s; c.add_child(f); n.add_child(c)

func metti(p: String, x: float, z: float, ry := 0.0, dy := 0.0, s := 1.0, vis := 0.0, nome := "", y := INF, mappa := {}) -> Node3D:
	var n := _modello(p, mappa); n.position = Vector3(x, (G.alt(x, z) if y == INF else y) + dy, z); n.rotation_degrees.y = ry
	if s != 1.0: n.scale = Vector3.ONE * s
	if vis <= 0.0: vis = 95.0 if p.begins_with("oggetti/") else 2200.0
	Mats.portata(n, vis)
	if p.begins_with("oggetti/") or p == "edifici/fontana": n.set_meta("cosa", p.get_file())
	if p in ["oggetti/lampione", "oggetti/lanterna"]: _lume(n)
	if p.begins_with("alberi/") and p != "alberi/madre": _due_modelli(n, vis)
	elif p.begins_with("oggetti/"):
		_ombre_corte(n, vis)
		if vis <= 130.0: for m in n.find_children("*", "GeometryInstance3D", true, false): if m.layers == 1: m.layers = 1 << 17      # le minuzie nello specchio d'acqua non si vedrebbero (game/riflesso.gd)
	add_child(n)
	if nome != "": nodi[nome] = n
	return n

func _ombre_corte(n: Node3D, vis: float) -> void:
	## l'ombra di una cesta si nota da vicino, non da cento metri: fa ombra solo fin dove serve, secondo quanto e' grande
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("liv") or m.mesh == null or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
		var fin := clampf(m.get_aabb().size.length() * 0.5 * n.scale.x * 42.0, 16.0, 120.0); if fin > vis * 0.8: continue
		var o: MeshInstance3D = m.duplicate(); o.name = String(m.name) + "_om"; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; o.visibility_range_end = fin; o.visibility_range_end_margin = 0.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.get_parent().add_child(o)

var galla: Array = []              # cose ormeggiate: [nodo, quanto pesca, quanto segue l'onda, verso]
func a_galla(n: Node3D, pesca: float, segue := 1.0) -> Node3D: galla.append([n, pesca, segue, n.rotation.y]); return n
func _dondola(o: Vector3) -> void:
	var t: float = G.mare.tempo
	for q in galla:
		if not is_instance_valid(q[0]): continue
		var n: Node3D = q[0]; if absf(n.position.x - o.x) > 170.0 or absf(n.position.z - o.z) > 170.0: continue
		var nn: Vector3 = Vector3.UP.lerp(G.mare.normale(n.position.x, n.position.z, 2.0), q[2]).normalized(); n.position.y = q[1] + G.mare.livello(n.position.x, n.position.z) * q[2]
		n.basis = (Basis(Quaternion(Vector3.UP, nn)) * Basis(Vector3.UP, q[3] + sin(t * 0.21 + q[3]) * 0.05 * q[2]) * Basis(Vector3.BACK, sin(t * 0.9 + q[3] * 3.0) * 0.022 * q[2])).scaled(n.scale)

func _due_modelli(n: Node3D, vis: float) -> void:
	## da vicino l'albero intero, da lontano quello semplice; l'ombra la fa sempre il semplice
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).ends_with("_0"): m.visibility_range_end = 38.0; m.visibility_range_end_margin = 0.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif String(m.name).ends_with("_1"):
			var o: MeshInstance3D = m.duplicate(); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; o.visibility_range_end = 38.0; m.get_parent().add_child(o); m.visibility_range_begin = 38.0; m.visibility_range_begin_margin = 0.0

func casa(p: String, x: float, z: float, ry: float, nome := "", s := 1.0) -> Node3D:
	var a := deg_to_rad(ry); var y := -1e9
	for o in [Vector2(0, 0), Vector2(3, 4), Vector2(-3, 4), Vector2(3, -4), Vector2(-3, -4)]: y = maxf(y, G.alt(x + o.x * cos(a) + o.y * sin(a), z - o.x * sin(a) + o.y * cos(a)))
	var n := metti("edifici/" + p, x, z, ry, 0.04, s, 1500.0, nome, y); n.set_meta("casa", true); load("res://game/paesi.gd").ombra_lontana(n, p); Mats.tinteggia(n, int(absf(x) * 3.0 + absf(z) * 5.0)); return n

## Borgosalice, il paese dei maghi: tetti d'ardesia azzurra e legni scuri
func maga(n: Node3D) -> void: Mats.tinteggia(n, int(absf(n.position.x) * 3.0 + absf(n.position.z) * 5.0) + 2, 40)

func luce(n: Node3D, sc: Vector3, c: Color, e: float, r: float, sempre := false, fiamma := false) -> void: luci.append([n, sc, c, e, r, sempre, fiamma])

func lampione(x: float, z: float, ry := 0.0, y := INF) -> void:
	var n := metti("oggetti/lampione", x, z, ry, 0, 1, 160, "", y); luce(n, n.basis * Vector3(0.55, 2.75, 0), Color(1.0, 0.66, 0.34), 4.6, 15.0)

func _lavata(n: Node3D, p: Vector3, e: float, r: float, c := Color(1.0, 0.64, 0.34)) -> void:
	## una luce larga e senza ombre: di notte scalda un muro grande, anche visto da lontano
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.omni_range = r; l.omni_attenuation = 0.9; l.light_specular = 0.2; l.light_volumetric_fog_energy = 0.3; l.visible = false; l.set_meta("e", e); l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; n.add_child(l); lavate.append(l)
func _lume(n: Node3D) -> void: for m in n.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).layers = S_LUMI
func _lampada_faro() -> void:
	faro_l = Node3D.new(); add_child(faro_l); faro_l.position = nodi.faro.position + Vector3(0, 30.0, 0)
	for s in 2: var c := Fx.colonna(faro_l, Color(1.0, 0.89, 0.68, 0.28), 720.0, 5.0, 1.0); c.rotation = Vector3(PI / 2, s * PI, 0); c.position = Vector3(0, 0, 360.0 * (-1 if s else 1)); (c.mesh as CylinderMesh).top_radius = 24.0; (c.mesh as CylinderMesh).bottom_radius = 0.9; ((c.mesh as CylinderMesh).material as ShaderMaterial).set_shader_parameter("liscio", 0.8)
	var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(3, 2.6, "", Color(1.0, 0.82, 0.5)), 7.0); faro_l.add_child(q)

func _fanale(n: Node3D, p: Vector3, s: float) -> void:
	## un lume a bordo: una lanterna appesa, o (s = 0) la fiamma dentro un fanale che lo scafo ha gia'
	var f: Node3D
	if s > 0.0: f = _modello("oggetti/lanterna"); f.scale = Vector3.ONE * s; Mats.portata(f, 160); _lume(f)
	else: var m := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 0.30; q.height = 0.78; q.radial_segments = 10; q.rings = 5; q.material = Mats.prendi("lampada"); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 220; f = m
	f.position = p; n.add_child(f); luce(f, Vector3(0, 0.22 * maxf(s, 0.4), 0), Color(1.0, 0.66, 0.34), 1.5 + 0.4 * s, 9.0 + 2.0 * s)

func braciere(x: float, z: float, acceso := true, nome := "", dy := 0.0) -> Node3D:
	var n := metti("oggetti/braciere", x, z, 0, dy, 1, 160, nome)
	if acceso: Fx.fuoco(n, Vector3(0, 1.0, 0), 0.8).set_meta("fuoco", true)
	return n

func brace(n: Node3D) -> void: Fx.fuoco(n, Vector3(0, 0.1, 0), 0.9).set_meta("fuoco", true)
func campo_fuoco(x: float, z: float) -> void: var n := metti("oggetti/falo", x, z, rng.randf() * 360); Fx.fuoco(n, Vector3(0, 0.1, 0), 1.0).set_meta("fuoco", true)

func spargi(lista: Array, cx: float, cz: float, r: float, n: int) -> void:
	for i in n:
		var a := rng.randf() * TAU; var d := sqrt(rng.randf()) * r; metti("oggetti/" + lista[rng.randi() % lista.size()], cx + cos(a) * d, cz + sin(a) * d, rng.randf() * 360)

func recinto(x0: float, z0: float, x1: float, z1: float) -> void:
	var d := Vector2(x1 - x0, z1 - z0); var n := int(d.length() / 2.0); var a := -rad_to_deg(atan2(d.y, d.x))
	for i in n: var t := (i + 0.5) / n; metti("oggetti/recinto", x0 + d.x * t, z0 + d.y * t, a, 0, 1, 130)

func costruisci(nome: String) -> void:
	rng.seed = 77; P.clear()
	for k in G.mondo.dati.luoghi: var v: Array = G.mondo.dati.luoghi[k]; P[k] = Vector3(v[0], v[2], v[1])
	if nome == "brumaria": load("res://game/paesi.gd").segna_posti(P)
	base_luci = Node3D.new(); base_luci.name = "luci"; (G.gioco if G.gioco else get_parent()).add_child(base_luci)
	for i in VERE[3][0]:
		var l := OmniLight3D.new(); l.visible = false; l.shadow_enabled = i < 2; l.omni_attenuation = 1.4; l.shadow_caster_mask = 0xFFFFF & ~S_LUMI; l.light_specular = 0.4; l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; base_luci.add_child(l); attive.append(l)
	if nome == "isola": _isola()
	elif nome == "arcipelago": var i := Isole.new(); i.name = "isole"; add_child(i); G.isole = i; i.costruisci(self)
	else:
		_brumaria()
		for n in _verdi: remove_child(n); n.queue_free()
		_verdi.clear(); load("res://game/paesi.gd").costruisci(self)
	var l := []; for n in find_children("*", "Node3D", true, false): if n.has_meta("casa"): var b := _ingombro(n); var c: Vector3 = n.global_transform * b.get_center(); l.append([c.x, c.z, b.size.x * 0.5 - 0.3, b.size.z * 0.5 - 0.3, n.global_rotation.y])
	aloni = Aloni.new(); add_child(aloni); aloni.prepara(luci, galla)
	minuzie = Minuzie.new(); minuzie.prepara(self); add_child(minuzie)
	G.mondo.radure(load("res://game/erbario.gd").radure(G.mondo.nome))
	if not l.is_empty(): G.mondo.calpesta(l)

func _ingombro(n: Node3D) -> AABB:
	var b := AABB(); var primo := true; var inv := n.global_transform.affine_inverse()
	for m in n.find_children("*", "MeshInstance3D", true, false): var q: AABB = (inv * m.global_transform) * m.get_aabb(); b = q if primo else b.merge(q); primo = false
	return b

func _isola() -> void:
	var r: Vector3 = P.relitto
	# relitto: il veliero spezzato e i suoi resti
	var v := metti("oggetti/veliero", r.x - 22, r.z + 27, 205, 0, 1.0, 1200, "veliero", -3.3); v.rotation_degrees = Vector3(-4, 205, 19)
	# lo scafo e' solido: ci si nuota attorno, non attraverso
	var sb := StaticBody3D.new(); sb.collision_layer = 1; v.add_child(sb)
	for q in [[Vector3(5.6, 4.6, 19), Vector3(0, 2.3, -3.0)], [Vector3(3.2, 4.4, 6), Vector3(0, 2.6, 8.6)], [Vector3(5.6, 3.2, 5.4), Vector3(0, 6.2, -13.6)]]: var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = q[0]; cs.shape = bx; cs.position = q[1]; sb.add_child(cs)
	for c in v.find_children("*Sail*", "MeshInstance3D", true, false): c.visible = false
	for q in [["barile", 3, 2], ["barile", 4.2, 3.1], ["cassa", -3, 1.5], ["cassa", -3.8, 2.6], ["sacchi", 5.5, -2], ["barile", -7, 5], ["cassa", 9, 4], ["barchetta", 13, 1], ["ossa", -5, -3]]: metti("oggetti/" + q[0], r.x + q[1], r.z + q[2], rng.randf() * 360, -0.06, 1, 140)
	metti("natura/tronco", r.x + 7, r.z - 3, 40); metti("natura/lastra", P.inizio.x - 9, P.inizio.z - 7, 20, -0.35, 0.5, 300)
	metti("oggetti/altare", r.x, r.z, 0, -0.1, 0.55, 160, "altare_diario")
	# cerchio delle rune
	var u: Vector3 = P.rune
	for i in 7:
		var a := i * TAU / 7 + 0.3; metti("oggetti/menhir" + ("2" if i % 3 == 0 else ""), u.x + cos(a) * 9.5, u.z + sin(a) * 9.5, -rad_to_deg(a) + 90, -0.2, 1, 500, "menhir%d" % i)
	metti("oggetti/altare", u.x, u.z, 0, 0, 1, 200, "altare_rune")
	# capanna di Tobia
	var t: Vector3 = P.tobia; metti("edifici/capanna", t.x, t.z - 6, 0, 0.35, 1, 700, "capanna"); campo_fuoco(P.falo.x, P.falo.z); luce(metti("oggetti/lanterna", t.x - 3.6, t.z - 2.0, 30, 0.93, 1.2), Vector3(0, 0.26, 0), Color(1.0, 0.66, 0.34), 2.6, 11.0)      # una lanterna sul barile, davanti alla porta
	for q in [["barile", -3.6, -2], ["barile", -3.9, -3.2], ["cassa", 3.8, -3], ["canna", 2.9, -2.4], ["panca2", -8, 14.4], ["secchio", 2, 0], ["sacco", 4, -5], ["pesce", 3.8, -3]]: metti("oggetti/" + q[0], t.x + q[1], t.z + q[2], rng.randf() * 90, 0.9 if q[0] == "pesce" else 0.0)
	var ca: Node3D = nodi.capanna      # dentro: il letto, la tavola, gli attrezzi
	for q in [["letto", -1.22, -1.72, 0, 0], ["tavolo", 1.22, -1.62, 0, 0], ["sgabello", 0.32, -1.25, 20, 0], ["candela", 1.02, -1.05, 0, 0.8], ["pesce", 1.28, -1.95, 70, 0.8], ["barile", 1.36, 2.28, 0, 0], ["lanterna", 1.36, 2.28, 0, 1.03], ["nassa", 1.18, 1.25, 40, 0], ["cima", -0.95, 0.35, 100, 0], ["secchio", 0.5, 2.5, 0, 0]]:
		var l := metti("oggetti/" + q[0], ca.position.x + q[1], ca.position.z + q[2], q[3], q[4], 1.0, 60, "", ca.position.y + 0.3); if q[0] == "lanterna": luce(l, Vector3(0, 0.45, 0), Color(1.0, 0.62, 0.30), 0.9, 5.5)
	var c: Vector3 = P.caletta; metti("edifici/molo", c.x - 1, c.z + 1, 118, 0, 1, 700, "molo", 0.95); _fanale(nodi.molo, Vector3(1.38, 0.05, 10.6), 1.4); _fanale(nodi.molo, Vector3(-1.38, 0.05, -3.4), 1.4)
	# tempio
	var m: Vector3 = P.tempio
	for i in 10:
		var a := i * TAU / 10; var s: String = ["colonna", "colonna_r", "colonna", "colonna", "colonna_r"][i % 5]
		if i != 2 and i != 3: metti("oggetti/" + s, m.x + cos(a) * 15, m.z + sin(a) * 15, i * 36, -0.1, 1, 700)
	metti("oggetti/rovinaB", m.x - 3, m.z - 21, 20, -0.15, 0.9, 900); metti("oggetti/statua", m.x, m.z - 9.5, 0, 0.0, 1.25, 700, "statua"); metti("oggetti/altare", m.x, m.z + 1, 0, 0, 1, 250, "altare_tempio")
	metti("oggetti/arco", m.x + 5, m.z + 17, 18, -0.1, 1.1, 500); metti("oggetti/colonna_t", m.x + 9, m.z + 8, 50); metti("oggetti/colonna_t", m.x - 11, m.z + 5, 140)
	for i in 3: metti("oggetti/piedistallo2", m.x + (i - 1) * 5.0, m.z + 9, 0, 0, 1, 250, "piastra%d" % i)
	# giardino di spine
	var b: Vector3 = P.rovi; metti("oggetti/rovinaA", b.x - 5, b.z - 17, 20, -0.1, 0.8, 900); metti("oggetti/portale", b.x + 17, b.z + 4, -78, -0.1, 1, 600); metti("oggetti/altare", b.x, b.z, 0, 0, 1, 250, "altare_rovi")
	for i in 3: var a := i * TAU / 3 + 0.5; braciere(b.x + cos(a) * 9, b.z + sin(a) * 9, false, "braciere%d" % i)
	# rupe del vento
	var w: Vector3 = P.vento; metti("oggetti/altare", w.x, w.z, 0, 0, 1, 300, "altare_vento")
	for i in 3:
		var a := i * TAU / 3 + 1.1; var tr := metti("oggetti/trespolo", w.x + cos(a) * 11, w.z + sin(a) * 11, i * 120 + 40, 0, 1, 500); var k := _modello("oggetti/campana"); k.position = tr.position + Vector3(0, 1.72, 0); add_child(k); nodi["campana%d" % i] = k
	# faro
	var f: Vector3 = P.faro; metti("edifici/faro", f.x, f.z, 0, -0.1, 1, 0, "faro"); braciere(f.x + 5, f.z + 8); braciere(f.x - 5, f.z + 8)

func _strada_di_case(x: float, z0: float, z1: float, lato: float, tipi: Array, passo := 13.0) -> void:
	var z := z0; var i := 0
	while (z1 - z0) * (z1 - z) > 0: casa(tipi[i % tipi.size()], x + lato * rng.randf_range(0.0, 1.6), z, -90 * lato + rng.randf_range(-5, 5)); i += 1; z += passo * signf(z1 - z0) + rng.randf_range(-0.8, 1.2)

func _piazza(x: float, z: float, r: float, alb: Array) -> void:
	## alberi con la panca attorno, stendardi, vasi di fiori
	for i in 4:
		var a := i * TAU / 4 + PI / 4; var ax := x + cos(a) * r * 1.42; var az := z + sin(a) * r * 1.42; metti("alberi/" + alb[i % alb.size()], ax, az, i * 77, -0.1, 0.62 + (i % 2) * 0.1, 900)
		for k in 4: var b := k * TAU / 4; metti("oggetti/panca2", ax + cos(b) * 1.35, az + sin(b) * 1.35, -rad_to_deg(b) + 90, 0, 0.8, 120)
	for i in 6: var a := i * TAU / 6; metti("oggetti/stendardo" + ("_m" if i % 2 else ""), x + cos(a) * r * 1.12, z + sin(a) * r * 1.12, -rad_to_deg(a) + 90, 0, 1, 260)
	for i in 12: var a := i * TAU / 12 + 0.26; metti("oggetti/vaso", x + cos(a) * 5.4, z + sin(a) * 5.4, i * 40, 0, 1.1, 90); metti("alberi/cespuglio%d" % (i % 3 + 1), x + cos(a) * 5.4, z + sin(a) * 5.4, i * 60, 0.42, 0.22, 90)

func _libero(x: float, z: float, r: float) -> bool:
	for n in get_children():
		if n is Node3D and n.position.y > -50 and Vector2(n.position.x - x, n.position.z - z).length() < r + (6.0 if String(n.scene_file_path).contains("edifici") or n.has_meta("casa") else 0.0): return false
	return true

var _verdi: Array = []              # gli alberi dei paesi piccoli di una volta: adesso li mette paesi.gd, ma i numeri a caso devono restare gli stessi
func _verde(x: float, z: float, r0: float, r1: float, alb: Array, n: int) -> void:
	var k := 0
	for t in n * 6:
		if k >= n: return
		var a := rng.randf() * TAU; var r := rng.randf_range(r0, r1); var px := x + cos(a) * r; var pz := z + sin(a) * r
		if absf(px - x) < 12.0 or G.mondo.controllo(px, pz).r > 0.3 or not _libero(px, pz, 3.4): continue
		k += 1
		if k % 3 != 0: _verdi.append(metti("alberi/" + alb[k % alb.size()], px, pz, rng.randf() * 360, -0.15, rng.randf_range(0.55, 0.85), 1100))
		else: _verdi.append(metti("alberi/cespuglio%d" % (k % 3 + 1), px, pz, rng.randf() * 360, 0, rng.randf_range(0.8, 1.2), 200))

func _brumaria() -> void:
	# ---------- Portolume, il porto
	var p: Vector3 = P.portolume; var x := p.x; var z := p.z
	_strada_di_case(x - 17, z + 74, z + 24, -1, ["casa2", "casa1", "casa3", "casa4"]); _strada_di_case(x + 17, z + 74, z + 24, 1, ["casa3", "casa5", "casa6", "casa2"])
	_strada_di_case(x - 16, z - 24, z - 76, -1, ["casa5", "casa1", "casa2"], 14); _strada_di_case(x + 16, z - 24, z - 76, 1, ["casa4", "casa2", "casa1"], 14)
	for q in [["casa2", -44, -34, 80], ["casa4", 48, 30, -80], ["casa5", 50, -30, -95], ["torre", 44, 2, -90], ["casa3", -42, 58, 60], ["fienile", 46, -62, -60]]: casa(q[0], x + q[1], z + q[2], q[3])
	casa("casa1b", x - 48, z + 34, 70, "casa_zita"); casa("casa1a", x - 50, z - 8, 95, "casa_ettore"); casa("casa6a", x + 36, z + 66, -95, "casa_pino"); casa("taverna", x - 26, z + 2, 90, "taverna"); casa("bottega", x + 23, z + 3, -90, "bottega")
	metti("edifici/fontana", x, z, 0, 0.02, 1, 500); casa("porta", x + 1, z - 88, 0)
	for q in [["banco1", -9, 11, 150], ["banco2", 9, 11, 215], ["banco1", 10, -10, 320], ["banco2", -10, -11, 40], ["carretto", 13, 1, 90], ["pozzo", -40, 14, 0]]: metti("oggetti/" + q[0], x + q[1], z + q[2], q[3], 0, 1, 260)
	for q in [[-9, 9], [9, 9], [9, -9], [-9, -9]]: spargi(["barile", "cassa", "sacchi", "pacco", "zucca", "cavolo", "sacco"], x + q[0] * 1.3, z + q[1] * 1.35, 2.4, 4)
	for i in 7: lampione(x + (9.0 if i % 2 else -9.0), z - 74 + i * 25.0, 180 if i % 2 else 0)
	for q in [[-14, -6], [14, -6], [-14, 8], [14, 8]]: metti("oggetti/panca", x + q[0], z + q[1], -90 if q[0] > 0 else 90, 0, 1, 140)
	for q in [["casa4", -34, 44, 86], ["casa6", -36, 64, 95], ["casa3", 34, 46, -84], ["casa1", -34, -52, 92], ["casa5", -36, -72, 88], ["casa6", 35, -54, -92], ["casa3", 36, -74, -86], ["casa6", -30, 22, 78], ["casa3", 30, 21, -100], ["casa4", -30, -20, 98], ["casa1", 31, -19, -78]]: casa(q[0], x + q[1], z + q[2], q[3])
	_piazza(x, z, 14.5, ["quercia1", "frassino1", "betulla1"])
	for q in [["banco2", 0, 15, 180], ["banco1", -5, 14.5, 170], ["banco1", 5, -15, 10], ["banco2", -4, -15.5, 350], ["carretto", -14, 14, 220], ["gazebo", 0, -24, 0]]: metti("oggetti/" + q[0], x + q[1], z + q[2], q[3], 0, 1, 260)
	_verde(x, z, 30, 84, ["quercia1", "quercia2", "frassino2", "betulla2"], 34)
	var o: Vector3 = P.molo
	_porto(o); _porto_fitto(o)
	_interno_taverna(); _interno_bottega()
	metti("edifici/faro", P.faro.x, P.faro.z, 160, -0.2, 1.25, 4000, "faro"); _lampada_faro()
	for q in G.mondo.dati.ponti:
		var a := Vector3(q[0], 0, q[1]); var b := Vector3(q[2], 0, q[3]); var c := (a + b) * 0.5; var l := a.distance_to(b); var an := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
		var ya := maxf(G.alt(a.x, a.z), 1.2); var yb := maxf(G.alt(b.x, b.z), 1.2)
		var n := metti("edifici/passerella" if l > 60 else "edifici/ponte", c.x, c.z, an, 0, 1, 2000, "ponte_" + String(q[4]), (ya + yb) * 0.5 + 0.1); n.scale.z = (l + 4) / (90.0 if l > 60 else 52.0); n.rotation.x = -atan2(yb - ya, l)
	# ---------- Colledoro, i campi
	p = P.colledoro; x = p.x; z = p.z
	casa("casa1a", x - 20, z + 18, 100, "casa_spiga")
	for q in [["casa6", 20, 24, -80], ["casa2", -22, -14, 80], ["casa3", 22, -12, -100], ["fienile", 44, 4, -70], ["casa4", -46, 6, 95], ["fienile", -40, -44, 40], ["casa6", 8, -40, 10], ["casa1", 30, 48, -130]]: casa(q[0], x + q[1], z + q[2], q[3])
	metti("oggetti/pozzo", x + 3, z + 2, 20, 0, 1, 260); metti("oggetti/gazebo", x - 8, z - 6, 30, 0, 1, 300); metti("oggetti/carretto", x + 13, z + 8, 200, 0, 1, 260); metti("oggetti/banco2", x - 9, z + 10, 130, 0, 1, 260)
	spargi(["fieno", "fieno", "zucca", "sacchi", "barile", "zucca"], x + 36, z - 14, 9, 14); spargi(["fieno", "zucca", "cassa", "cavolo"], x - 34, z - 30, 9, 12)
	for i in 4: lampione(x + [-9, 10, -8, 9][i], z + [22, 16, -16, -22][i], i * 90)
	for q in [["casa3", -36, 26, 110], ["casa2", 38, 26, -96], ["casa5", -24, -32, 60], ["casa4", 26, -34, -60], ["fienile", 58, 24, -80]]: casa(q[0], x + q[1], z + q[2], q[3])
	_piazza(x, z, 13.0, ["frassino2", "quercia2"]); _verde(x, z, 26, 66, ["quercia3", "frassino1", "betulla1"], 22)
	for q in [["banco1", 9, -8, 300], ["banco2", -2, 13, 175], ["carretto", -13, -4, 60], ["tavolone", 5, 12, 80], ["panca", 6.4, 12, 80], ["panca", 3.6, 12, 260]]: metti("oggetti/" + q[0], x + q[1], z + q[2], q[3], 0, 1, 240)
	spargi(["zucca", "cavolo", "sacchi", "fieno", "cassa"], x - 2, z + 15, 3, 9); spargi(["zucca", "zucca", "cavolo", "fieno"], x + 10, z - 9, 2.4, 7)
	for c in G.mondo.dati.campi:
		var g := deg_to_rad(c[4]); var u: Vector2 = Vector2(cos(g), sin(g)) * (c[2] / 2 + 2.0); var v: Vector2 = Vector2(-sin(g), cos(g)) * (c[3] / 2 + 2.0); var k := Vector2(c[0], c[1])
		recinto(k.x - u.x - v.x, k.y - u.y - v.y, k.x + u.x - v.x, k.y + u.y - v.y); recinto(k.x - u.x + v.x, k.y - u.y + v.y, k.x + u.x + v.x, k.y + u.y + v.y)
	var mu := casa("mulino", P.mulino.x, P.mulino.z, 205, "mulino"); for q in mu.find_children("pale*", "MeshInstance3D", true, false): pale.append(q); nodi["pale"] = q
	spargi(["sacchi", "sacco", "fieno", "barile"], P.mulino.x - 9, P.mulino.z + 4, 4, 9)
	# ---------- Selva Sussurrante
	p = P.caccia; metti("edifici/capanna", p.x, p.z, 200, 0.3, 1, 700); campo_fuoco(p.x + 4, p.z - 9); metti("oggetti/tenda", p.x - 9, p.z - 6, 60); metti("oggetti/panca2", p.x + 6.5, p.z - 9, 90); spargi(["barile", "cassa", "fieno"], p.x - 6, p.z + 5, 3, 5)
	p = P.madre; var qm := metti("alberi/madre", p.x, p.z, 0, -2.5, 0.62, 0, "madre"); (qm.get_node("madre_1") as Node3D).visible = false
	for m in qm.find_children("*", "MeshInstance3D", true, false): m.set_instance_shader_parameter("vista", Vector2(0, 99999)); m.extra_cull_margin = 20
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = CylinderShape3D.new(); cs.shape.radius = 3.6; cs.shape.height = 30; sb.add_child(cs); sb.position = p + Vector3(0, 10, 0); add_child(sb)
	metti("oggetti/altare", p.x + 9, p.z + 9, 0, 0, 1, 300, "altare_madre")
	for i in 16:
		var a := i * TAU / 16; var l := metti("oggetti/lanterna", p.x + cos(a) * (13 + (i % 3) * 5), p.z + sin(a) * (13 + (i % 3) * 5), 0, 5.0 + (i % 4) * 1.8, 1.7, 220); luce(l, Vector3.ZERO, Color(1.0, 0.72, 0.38), 1.6, 10.0)
	for i in 5: var a := i * TAU / 5 + 0.4; metti("natura/fungo", p.x + cos(a) * 24, p.z + sin(a) * 24, i * 50, -0.1, 9.0, 260, "fungone%d" % i)
	p = P.cerchio
	for i in 12: var a := i * TAU / 12; metti("oggetti/menhir" + ("2" if i % 2 == 0 else ""), p.x + cos(a) * 16, p.z + sin(a) * 16, -rad_to_deg(a) + 90, -0.3, 1.15, 700, "monolito%d" % i)
	metti("oggetti/altare", p.x, p.z, 0, 0, 1.3, 300, "altare_cerchio")
	p = P.fonte
	for i in 9: var a := i * TAU / 9; metti("natura/roccia" + "ABCDE"[i % 5], p.x + cos(a) * 7.5, p.z + sin(a) * 7.5, i * 70, -0.4, 2.6, 260)
	metti("oggetti/altare", p.x, p.z - 4, 0, 0, 1, 260, "altare_fonte")
	# ---------- Fangombra
	p = P.strega; metti("edifici/capanna", p.x, p.z, 25, 1.3, 1.1, 800, "casa_strega"); var ca := metti("oggetti/calderone", p.x + 5, p.z + 8, 0, 0, 1.25, 260, "calderone"); Fx.fuoco(ca, Vector3(0, -0.15, 0), 0.6, true, Color(0.3, 1.0, 0.45))
	for i in 9: var a := i * 0.7; metti("natura/fungo", p.x + cos(a) * (6 + i), p.z + sin(a) * (6 + i), i * 60, -0.05, 4.0 + (i % 3) * 1.6, 200)
	metti("oggetti/scaffale_poz", p.x + 9, p.z + 5, -60); spargi(["cranio", "ossa", "barile", "candela", "vaso"], p.x + 5, p.z + 7, 5, 9)
	# ---------- Valle d'Ambra e rovine di Vetusta
	p = P.rovine; metti("oggetti/rovinaA", p.x - 24, p.z - 10, 50, -0.1, 1, 1500); metti("oggetti/rovinaB", p.x + 22, p.z - 16, -40, -0.1, 1.1, 1500); metti("oggetti/rovinaC", p.x + 2, p.z - 36, 0, -0.1, 1.1, 1500); metti("oggetti/statua", p.x, p.z - 14, 0, 0, 1.7, 900); metti("oggetti/portale", p.x, p.z + 24, 0, -0.1, 1.3, 900)
	for i in 12: var a := i * TAU / 12; metti("oggetti/" + ["colonna", "colonna_r", "colonna_t", "colonna"][i % 4], p.x + cos(a) * 18, p.z + sin(a) * 15, i * 40, -0.1, 1.15, 700)
	metti("oggetti/altare", p.x, p.z, 0, 0, 1, 300, "altare_rovine"); braciere(p.x + 5, p.z + 5); braciere(p.x - 5, p.z + 5)
	p = P.campo; for q in [["tenda", -7, 0, 30], ["tenda", 6, 4, -60], ["tenda", 1, -8, 170], ["carretto", 10, -6, 40], ["banco1", -9, 9, 100]]: metti("oggetti/" + q[0], p.x + q[1], p.z + q[2], q[3], 0, 1, 260)
	campo_fuoco(p.x, p.z); spargi(["barile", "cassa", "sacchi", "pacco"], p.x + 6, p.z - 4, 5, 8)
	# ---------- Brinalba: monastero e tana del drago
	p = P.monastero; metti("oggetti/rovinaC", p.x - 14, p.z - 14, 40, -0.1, 1.25, 2500); metti("oggetti/rovinaA", p.x + 20, p.z - 12, -20, -0.1, 1, 2500); casa("torrione", p.x + 2, p.z - 26, 0); metti("oggetti/statua", p.x, p.z - 6, 0, 0, 1.6, 900)
	for i in 8: metti("oggetti/" + ["colonna", "colonna_r"][i % 2], p.x + (7 if i % 2 else -7), p.z + 4 + (i / 2) * 6, 0, -0.1, 1, 700)
	for i in 4: braciere(p.x + (4.5 if i % 2 else -4.5), p.z + 6 + (i / 2) * 12)
	p = P.drago
	for i in 9: var a := i * TAU / 9 + 0.2; for g in 2: metti("natura/scogliaC", p.x + cos(a) * (56.6 - g * 1.2), p.z + sin(a) * (56.6 - g * 1.2), -rad_to_deg(a) + 90 + g * 180, -3.6, 1.1, 1500)      # due facce, spalla a spalla: da dentro la tana si vedevano i rovesci
	for i in 8: var a := i * TAU / 8; metti("oggetti/" + ["colonna", "colonna_r", "colonna_t"][i % 3], p.x + cos(a) * 34, p.z + sin(a) * 34, i * 45, -0.2, 1.5, 700)
	spargi(["ossa", "cranio", "ossa", "spada"], p.x, p.z, 30, 26)
	# ---------- Borgosalice, il paese dei maghi
	p = P.borgosalice; x = p.x; z = p.z
	for q in [["casa2", -19, 40, 90], ["casa5", -19, 24, 88], ["casa3", -18, -22, 92], ["casa4", -19, -38, 90], ["casa5", 19, 42, -92], ["casa3", 18, 26, -88], ["casa2", 19, -24, -90], ["casa1", 19, -40, -86], ["casa4", 48, 12, -80], ["casa6", -46, -20, 100], ["casa2", 46, -26, -100], ["casa5", -30, 62, 130], ["casa3", 34, 64, -120]]:
		maga(casa(q[0], x + q[1], z + q[2], q[3]))
	maga(casa("casa1b", x - 48, z + 18, 70, "casa_studenti")); maga(casa("bottega", x - 23, z, 90, "emporio")); maga(casa("taverna", x + 26, z, -90)); maga(metti("edifici/torrione", x + 1, z - 62, 0, 0, 1, 2500))
	metti("oggetti/statua", x, z, 0, 0.0, 1.5, 700); metti("edifici/fontana", x, z + 1, 0, -0.25, 1, 500)
	for i in 8: lampione(x + (8.5 if i % 2 else -8.5), z - 48 + i * 14.0, 180 if i % 2 else 0)
	for q in [["banco2", -9, 12, 140], ["banco1", 10, -11, 320], ["panca", 13, 8, 90], ["panca", -13, -8, -90], ["carretto", -10, -14, 30]]: metti("oggetti/" + q[0], x + q[1], z + q[2], q[3], 0, 1, 260)
	for q in [[-9, 12], [10, -11]]: spargi(["calderone", "zucca", "libro", "cassa", "barile", "vaso"], x + q[0] * 1.35, z + q[1] * 1.3, 2.5, 6)
	_piazza(x, z, 14.0, ["betulla2", "salice1"]); _verde(x, z, 26, 74, ["salice1", "betulla1", "betulla2", "quercia1"], 30)
	for q in [["banco1", -5, 15, 170], ["banco2", 5, 15, 190], ["gazebo", 12, -20, 0], ["banco2", -11, -16, 20], ["trespolo", 6, 6, 40], ["libreria", 9, 15.5, 190]]: metti("oggetti/" + q[0], x + q[1], z + q[2], q[3], 0, 1, 240)
	for i in 10: var a := i * TAU / 10; var l := metti("oggetti/candela_vol", x + cos(a) * 11.0, z + sin(a) * 11.0, 0, 3.4 + (i % 3) * 0.7, 2.2, 160); luce(l, Vector3(0, 0.3, 0), Color(1.0, 0.76, 0.42), 1.0, 6.0)
	_interno_emporio()
	for k in CASE: _interno_casa(k)
	if G.flora: G.flora.pavimenti()
	# ---------- Astralba
	p = P.astralba; var g: Vector3 = P.cancello; var dir := Vector3(g.x - p.x, 0, g.z - p.z).normalized(); var ry := rad_to_deg(atan2(dir.x, dir.z))
	var cast := metti("castello/castello", p.x, p.z, ry, 0.05, 1, 6000, "castello", 92.0)
	for m in cast.find_children("interno*", "GeometryInstance3D", true, false): m.visibility_range_end = 190
	var sp := metti("castello/specchio", 0, 0, ry, 0, 1, 260, "specchio", 0); sp.position = cast.transform * Vector3(0, 0.35, -52.2)
	var bl := metti("castello/balcone", 0, 0, ry + 180.0, 0, 1, 900, "balcone", 0); bl.position = cast.transform * Vector3(0, 58, -83.2); luce(bl, Vector3(0, 1.9, -0.2), Color(1.0, 0.62, 0.28), 1.1, 5.0)
	nodi["ponte"] = Node3D.new(); add_child(nodi.ponte)
	for i in 10: var s := _modello("castello/ponte_seg"); var c := g + Vector3(0, 0, 0) - dir * (41 + i * 11.0); s.position = Vector3(c.x, lerpf(g.y, 92.0, (i + 0.5) / 10.0) + 0.02, c.z); s.rotation_degrees.y = ry; nodi.ponte.add_child(s)
	var ga := g - dir * 32.0; metti("castello/cancello", ga.x, ga.z, ry, 0, 1, 2500, "cancello"); metti("castello/grata", ga.x, ga.z, ry, 0, 1, 1500, "grata")
	for q in [[-9, 6], [9, 6], [-9, 16], [9, 16]]: var w: Vector3 = ga + dir * q[1] + dir.cross(Vector3.UP) * q[0]; braciere(w.x, w.z)
	_interno_sala(cast)
	metti("oggetti/statua", 0, 0, ry, 0, 1.35, 900, "", 0).position = cast.transform * Vector3(0, 1.9, 34)
	for q in [[-14, 20], [14, 20], [-14, 50], [14, 50], [-6, 60], [6, 60], [-9, 4], [9, 4]]: var w: Vector3 = cast.transform * Vector3(q[0], 0, q[1]); var l := metti("oggetti/lampione", w.x, w.z, rng.randf() * 360, 0, 1, 200, "", 92.0); luce(l, l.basis * Vector3(0.55, 2.75, 0), Color(1.0, 0.68, 0.36), 2.4, 13.0)
	# di notte la scuola si vede da lontano: lampioni lungo il ponte, bracieri sotto le mura, luci larghe che scaldano le torri e una stella sulla guglia piu' alta
	for i in 10: var w: Vector3 = g - dir * (41 + i * 11.0) + dir.cross(Vector3.UP) * (1.82 if i % 2 else -1.82); lampione(w.x, w.z, ry if i % 2 else ry + 180.0, lerpf(g.y, 92.0, (i + 0.5) / 10.0) + 0.02)
	for q in [[-16, 79], [16, 79], [-35, 68], [35, 68]]: var w: Vector3 = cast.transform * Vector3(q[0], 0, q[1]); braciere(w.x, w.z)
	for q in [[-15, 5, 85, 3.4, 27], [15, 5, 85, 3.4, 27], [-42, 5, 77, 3.0, 28], [42, 5, 77, 3.0, 28], [-24, 6, 4, 5.0, 46], [24, 6, 4, 5.0, 46], [0, 46, -30, 5.0, 44]]: _lavata(cast, Vector3(q[0], q[1], q[2]), q[3], q[4])
	luce(cast, cast.basis * Vector3(0.05, 109.6, -72.0), Color(0.62, 0.82, 1.0), 3.0, 34.0); stella = MeshInstance3D.new(); stella.mesh = Fx.quad(Fx.mat(3, 2.4, "", Color(0.62, 0.82, 1.0)), 5.0); cast.add_child(stella); stella.position = Vector3(0.05, 109.6, -72.0)
	for i in 4: var w: Vector3 = cast.transform * Vector3([-17, 17, -17, 17][i], 0, [28, 28, 42, 42][i]); metti("alberi/" + ["betulla1", "quercia3"][i % 2], w.x, w.z, i * 80, 0, 0.6, 700, "", 92.0)
	# ---------- isole e relitto
	p = P.naufragio; metti("oggetti/veliero", p.x - 70, p.z + 90, 130, -2.5, 1, 2000, "", 0.0).rotation_degrees = Vector3(6, 130, -28); metti("oggetti/tenda", p.x, p.z, 20); campo_fuoco(p.x + 4, p.z + 3)
	for k in ["isola1", "isola2", "isola3", "isolotto"]: metti("oggetti/menhir2", P[k].x, P[k].z, 0, -0.3, 1.2, 900); metti("oggetti/rovinaB", P[k].x + 12, P[k].z - 8, -50, -0.4, 0.85, 900)
	metti("oggetti/portale", P.ambra.x, P.ambra.z, 80, -0.1, 1.1, 900)

func _porto_fitto(o: Vector3) -> void:
	## il piazzale del porto si chiude: fila di case a nord con la porta verso il paese, mercato, alberi, monumento; e il vicolo dietro la via grande
	var r := RandomNumberGenerator.new(); r.seed = 1186
	for q in [["casa3", -19.6, -36.6, 1], ["casa5", -13.0, -37.4, -1], ["casa1", -5.2, -36.9, 1], ["porta", 10.0, -37.0, 0], ["casa4", 21.0, -36.6, -1], ["casa2", 28.5, -37.2, 1], ["casa6", 35.3, -36.4, -1], ["casa3", 27.8, -90.0, -90], ["casa6", 25.2, -64.0, -90]]: casa(q[0], o.x + q[1], o.z + q[2], q[3])
	metti("oggetti/piedistallo2", o.x - 4.0, o.z - 14.0, 12, 0, 2.6, 400); var an := metti("oggetti/ancora", o.x - 4.0, o.z - 14.0, 40, 2.95, 1.7, 400); an.rotation_degrees.x = 62
	for q in [[-13.5, -24.5, "quercia1", 0.80], [-23.5, -9.5, "frassino2", 0.85], [25.5, -9.0, "frassino2", 0.82]]:
		metti("alberi/" + q[2], o.x + q[0], o.z + q[1], r.randf() * 360, -0.12, q[3], 900)
		for k in 4: var b := k * TAU / 4 + 0.4; metti("oggetti/panca2", o.x + q[0] + cos(b) * 1.35, o.z + q[1] + sin(b) * 1.35, -rad_to_deg(b) + 90, 0, 0.8, 120)
	for q in [["banco1", -15.6, -29.6, -92], ["banco4", -8.4, -29.4, -88], ["banco2", 20.6, -29.4, -86], ["banco1", 28.0, -29.6, -95], ["banco4", -10.6, -18.6, 20], ["banco2", 4.4, -19.4, 170], ["tenda", -19.5, -19.0, 70], ["carretto", 17.6, -22.0, 130], ["panca", -4.0, -10.6, 180], ["panca", -7.6, -14.0, 90], ["balla", -23.0, -20.6, 20], ["balla", -23.9, -19.7, 80], ["fieno", -22.2, -22.4, 0], ["stendardo", 1.8, -31.0, 0], ["stendardo_m", 18.0, -31.0, 0]]: metti("oggetti/" + q[0], o.x + q[1], o.z + q[2], q[3], 0, 1, 260)
	# vasi fioriti lungo i muri e ceste davanti ai banchi
	for q in [[-20.6, -31.4], [-14.6, -30.6], [-0.6, -31.3], [24.6, -31.6], [32.0, -31.4], [37.6, -31.0], [22.4, -87.4], [22.5, -92.6], [19.9, -61.6], [19.8, -66.6], [6.2, -52.0], [6.0, -66.5], [6.4, -86.0], [6.3, -78.0]]:
		metti("oggetti/vaso" + ("2" if int(absf(q[1]) * 10.0) % 2 else ""), o.x + q[0], o.z + q[1], r.randf() * 360, 0, 1.1, 90); metti("alberi/cespuglio%d" % r.randi_range(1, 3), o.x + q[0], o.z + q[1], r.randf() * 360, 0.42, 0.24, 90)
	for q in [[-15.0, -27.4], [-8.6, -27.2], [21.0, -27.2], [28.4, -27.3], [-12.6, -17.4], [2.2, -18.6], [-27.5, -14.0], [40.0, -12.5], [-24.5, -27.0]]:
		for k in 3: var a := r.randf() * TAU; var d := 0.35 + k * 0.42; metti("oggetti/" + ["cesta", "sacchi", "barile3", "cavolo", "cassa2", "zucca", "sacco", "cesta2"][r.randi_range(0, 7)], o.x + q[0] + cos(a) * d, o.z + q[1] + sin(a) * d * 0.5, r.randf() * 360, 0, 1, 130)

const BANCHINA := [[-316.0, 1192.5, -72.9, 1.1335], [-312.0, 1205.5, -72.9, 1.1335], [-307.0, 1217.65, -62.03, 1.0662], [-301.0, 1228.95, -62.03, 1.0662], [-292.0, 1234.6, 0.0, 1.0], [-280.0, 1234.6, 0.0, 1.0], [-268.0, 1234.6, 0.0, 1.0], [-256.0, 1234.6, 0.0, 1.0], [-244.0, 1234.6, 0.0, 1.0], [-234.0, 1230.83, 43.28, 0.9157], [-226.0, 1223.3, 43.28, 0.9157], [-218.0, 1215.77, 43.28, 0.9157], [-211.25, 1207.5, 58.57, 0.879], [-205.75, 1198.5, 58.57, 0.879]]
func _porto(o: Vector3) -> void:
	## il porto di Portolume: banchina di pietra, pontili, navi, gru, loggia del pesce, magazzini, reti e merci
	for i in BANCHINA.size(): var q: Array = BANCHINA[i]; var n := metti("edifici/banchina", q[0], q[1], q[2], 0.004 * (i % 2), 1.0, 900, "banchina%d" % i, 1.55); n.scale.x = q[3]
	for q in [[-310, 1212], [-298, 1234.6], [-238, 1234.6], [-214, 1212]]: metti("oggetti/bastione", q[0], q[1], 0, 0, 1.0, 700, "", 1.55); lampione(q[0], q[1], rad_to_deg(atan2(-(o.x - 6.0 - q[0]), -(o.z - 20.0 - q[1]))) - 90, 2.5)
	for i in 3: metti("edifici/molo", o.x - 24 + i * 24, o.z + 31.6, 0, 0, 1, 900, "molo%d" % i, 1.55)
	a_galla(metti("oggetti/veliero", o.x + 12, o.z + 43, 4, 0, 0.9, 2000, "nave_porto", -2.0), -2.0, 0.45); a_galla(metti("oggetti/veliero2", o.x + 74, o.z + 52, -58, 0, 0.92, 2400, "nave_rada", -2.0), -2.0, 0.45)
	for q in [[-14, 34, 20], [-33, 36, -30], [31, 31, 8], [-20.6, 41, 4], [45, 20, 48], [57, 4, 66]]: var b := a_galla(metti("oggetti/barchetta", o.x + q[0], o.z + q[1], q[2], 0, 1, 420, "", -0.16), -0.16); if q[0] in [-14, 31]: _fanale(b, Vector3(0.0, 0.52, 1.1), 1.0)
	# edifici attorno al piazzale
	casa("magazzino", o.x - 32, o.z - 26, 90); casa("magazzino", o.x - 29, o.z - 40, 84); casa("casa7", o.x + 49, o.z - 34, -88); casa("casa3", o.x + 50, o.z - 21, -80); metti("oggetti/loggia", o.x + 33, o.z - 19, 90, 0.02, 1, 900, "loggia")
	for q in [["banco3", 35.4, -19.6, 180], ["banco3", 30.6, -18.4, 0]]: metti("oggetti/" + q[0], o.x + q[1], o.z + q[2], q[3], 0.07, 1, 200)
	metti("oggetti/gru", o.x + 25.5, o.z + 14.6, 6, 0, 1, 700, "", 1.55); metti("oggetti/gru", o.x - 40.4, o.z + 1.5, -70, 0, 0.92, 700, "", 1.55)
	# mestieri del mare
	for q in [["rete", -22, 9.5, 8], ["rete", -17.4, 8.6, -6], ["rete_mucchio", -11.5, 13.2, 30], ["stenditoio", 41, -4, 40], ["stenditoio", 38.2, -0.6, 44], ["ancora", 6.6, 15.4, 40], ["ancora", -28.4, 14.2, 130], ["cima", -3.0, 16.0, 10], ["cima", 10.0, 16.6, 200], ["cima", -26.8, 16.4, 80], ["nassa", 15.4, 15.8, 0], ["nassa", 16.1, 15.2, 60], ["nassa", 15.8, 15.5, 120, 0.5], ["nassa", 14.7, 15.1, 200], ["cannone", -44.6, -8, -72], ["cannone", -41.0, 6.4, -66], ["carretto", 18, 2, 200], ["carretto", -16, -10, 70], ["pozzo", 14, -14, 20], ["panca", -6, 8, 180], ["panca", 5, 8, 180]]:
		metti("oggetti/" + q[0], o.x + q[1], o.z + q[2], q[3], q[4] if q.size() > 4 else 0.0, 1, 240 if q[0] != "rete" else 320, "", 1.55 if q[2] > 11.0 else INF)
	# cataste di merci: file ordinate, una sull'altra
	for c in [[19.5, 9.4, 8], [22.8, 6.2, 40], [-24.5, 3.0, -20], [-34.0, 9.0, 60], [27.5, -8.0, 12], [1.6, 13.4, 0]]:
		var a := deg_to_rad(c[2])
		for i in 7:
			var k: String = ["cassa", "cassa", "barile", "barile2", "cassa3", "cassa", "barile"][(i + int(c[0] * 7.0) % 5 + 7) % 7]; var u := (i % 3 - 1) * 1.02; var w := (i / 3) * 1.0; var su := 0.0
			if i == 6: u = 0.45; w = 0.05; su = 0.88; k = "cassa2"
			metti("oggetti/" + k, o.x + c[0] + u * cos(a) + w * sin(a), o.z + c[1] - u * sin(a) + w * cos(a), c[2] + rng.randf_range(-7, 7), su, 1, 200, "", 1.55 if c[1] > 11.0 else INF)
	spargi(["sacchi", "sacco", "cesta", "cesta2", "barile3", "sacco_grano", "secchio", "cassa2"], o.x - 12, o.z + 1, 9, 13); spargi(["cesta", "sacchi", "barile2", "cassa3", "secchio", "vaso2"], o.x + 16, o.z - 4, 9, 11)
	for i in 4: lampione(o.x - 26 + i * 17, o.z + 9.4, 90)
	for q in [[5.0, -33.0, 0], [15.0, -33.0, 180], [-4.0, -18.6, -90], [22.5, -17.0, 180], [-27.0, 0.0, 0]]: lampione(o.x + q[0], o.z + q[1], q[2])
	braciere(o.x - 16.8, o.z - 16.4)
	# di notte il porto vive di lumi: lampioni sui pontili, fanali e lanterne sulle navi, una lanterna in barca
	for i in 3: var x: float = o.x - 24 + i * 24; lampione(x + 1.32, o.z + 42.4, 180, 1.55); lampione(x - 1.32, o.z + 30.6, 0, 1.55)
	for s in [-1.0, 1.0]: _fanale(nodi.nave_porto, Vector3(1.75 * s, 11.72, -17.45), 0.0); _fanale(nodi.nave_porto, Vector3(4.2 * s, 7.75, 0.2), 1.6); _fanale(nodi.nave_rada, Vector3(3.9 * s, 7.35, -0.6), 1.6)
	_fanale(nodi.nave_rada, Vector3(0, 11.7, -12.7), 2.4)

func _dentro(base: Node3D, lista: Array) -> void:
	for q in lista: var n := _modello("oggetti/" + q[0]); n.position = Vector3(q[1], q[4] if q.size() > 4 else 0.06, q[2]); n.rotation_degrees.y = q[3]; base.add_child(n); Mats.portata(n, 45.0, 0.0)

## case dove si puo' entrare: [mezza larghezza, mezza profondita', mobili]
const CASE := {
	"casa_ettore": [2.8, 3.8, [["letto", 0.35, -2.55, 0], ["cassettone", -1.75, -3.3, 0], ["tavolo", 1.95, 0.3, 0], ["sedia", 1.05, 0.3, 90], ["libreria", -2.6, 0.2, 90], ["tappeto", -0.3, 0.8, 0], ["candela", 2.0, -0.3, 0, 0.86], ["libro_ap", -2.0, -3.3, 15, 1.01], ["vaso", 2.35, 3.2, 0], ["sgabello", -2.2, 2.6, 20], ["lanterna", 0, 0.4, 0, 2.5], ["secchio", -2.4, 3.3, 0], ["libro", 2.25, 0.75, 70, 0.86]]],
	"casa_zita": [2.8, 3.8, [["tavolo_t", 0.6, -0.7, 0], ["cavolo", 0.1, -0.7, 0, 0.86], ["mela", 0.6, -0.5, 0, 0.86], ["mela", 0.72, -0.66, 40, 0.86], ["zucca", 1.3, -0.8, 0, 0.86], ["scaffale_poz", -2.6, -1.4, 90], ["barile", 2.3, -3.2, 0], ["barile", 1.45, -3.35, 30], ["sacchi", -1.9, -3.2, 20], ["sacco", -1.0, -3.3, 80], ["calderone", 2.0, 2.5, 0], ["letto", -2.15, 2.3, 180], ["candela", 1.0, -0.95, 0, 0.86], ["lanterna", 0, 0.6, 0, 2.5]]],
	"casa_pino": [1.85, 3.8, [["letto", -1.15, -2.6, 0], ["cassa", 1.3, -3.3, 10], ["cassa", 1.25, -2.3, 30], ["lanterna", 1.3, -3.3, 0, 0.98], ["barile", -1.35, 0.6, 0], ["pesce", -1.35, 0.6, 40, 1.08], ["canna", -1.7, 1.6, 0], ["tavolo", 1.2, 0.0, 0], ["sgabello", 0.35, 0.0, 0], ["candela", 1.2, 0.3, 0, 0.86], ["secchio", -1.5, 2.9, 0]]],
	"casa_spiga": [2.8, 3.8, [["letto", -2.15, -2.5, 0], ["libreria", 0.4, -3.6, 0], ["cassettone", 2.35, -2.3, -90], ["tavolo", 1.3, 0.9, 90], ["sedia", 0.2, 0.9, 90], ["sedia", 2.35, 0.9, -90], ["tappeto", -0.7, 0.3, 0], ["vaso", -2.4, 0.6, 0], ["vaso", -2.4, 1.3, 40], ["vaso", 2.4, 3.3, 0], ["candela", 1.3, 0.9, 0, 0.86], ["zucca", 1.7, 1.05, 20, 0.86], ["lanterna", -0.3, 0.3, 0, 2.5]]],
	"casa_studenti": [2.8, 3.8, [["letto", -2.15, -2.5, 0], ["letto", 2.15, -2.5, 0], ["libreria", 0, -3.6, 0], ["tavolo_t", -1.2, 1.2, 90], ["sedia", -0.1, 0.7, -90], ["sedia", -0.1, 1.7, -90], ["libro_ap", -1.2, 1.5, 100, 0.86], ["libro_ap", -1.1, 0.7, 70, 0.86], ["pozione2", -1.5, 1.1, 0, 0.86], ["pozione4", -0.9, 1.9, 0, 0.86], ["calderone", 2.1, 0.6, 0], ["leggio", 2.3, 2.6, -70], ["scopa", 2.7, 1.8, 0, 1.2], ["tappeto", 0.7, 1.0, 0], ["candela_vol", -1.2, 1.2, 0, 2.0], ["candela_vol", 0.9, 0.2, 0, 2.2], ["cavolo", 2.0, -1.0, 0]]]}
func _interno_casa(k: String) -> void:
	var b: Node3D = nodi[k]; _dentro(b, (CASE[k][2] as Array).filter(func(q): return ResourceLoader.exists("res://assets/models/oggetti/%s.glb" % q[0]))); luce(b, b.basis * Vector3(0, 2.2, 0.4), Color(1.0, 0.66, 0.34), 2.0, 8.0, true, true); luce(b, b.basis * Vector3(0, 2.0, -2.6), Color(1.0, 0.60, 0.30), 1.2, 6.0, true, true)

func _interno_taverna() -> void:
	var b: Node3D = nodi.taverna
	_dentro(b, [["bancone", -1.2, -4.2, 0], ["scaffale_poz", -2.4, -5.5, 0], ["scaffale_poz", 0.0, -5.5, 0], ["barile", 2.6, -5.2, 0], ["barile", 3.4, -4.4, 0], ["barile", 3.3, -5.3, 20, 1.1], ["tavolo", -2.4, 0.5, 90], ["tavolo", 2.3, 1.2, 90], ["tavolo", -2.4, 3.6, 90], ["sedia", -2.4, -0.9, 0], ["sedia", -2.4, 1.9, 180], ["sedia", 2.3, -0.2, 0], ["sedia", 2.3, 2.6, 180], ["sgabello", -1.0, 3.6, 90], ["candela", -2.4, 0.5, 0, 0.87], ["candela", 2.3, 1.2, 0, 0.87], ["candela", -2.4, 3.6, 0, 0.87], ["pozione1", -0.6, -4.2, 0, 1.08], ["pozione3", -1.9, -4.2, 0, 1.08], ["lampadario", 0, 0.2, 0, 2.25], ["cassettone", 3.4, 4.4, -90], ["tappeto", 0, 2.2, 0]])
	(b.get_child(b.get_child_count() - 3) as Node3D).scale = Vector3.ONE * 0.6
	luce(b, b.basis * Vector3(0, 2.3, 0.5), Color(1.0, 0.62, 0.30), 2.2, 9.0, true, true); luce(b, b.basis * Vector3(-1, 2.2, -4), Color(1.0, 0.62, 0.30), 1.6, 7.0, true, true)

func _interno_bottega() -> void:
	var b: Node3D = nodi.bottega
	_dentro(b, [["bancone", 0.4, -1.0, 0], ["libreria", -2.6, -0.6, 90], ["scaffale_poz", 2.65, 0.8, -90], ["libreria", -1.2, -3.6, 0], ["scaffale_poz", 1.0, -3.6, 0], ["candelabro", 2.3, -2.8, 0], ["sgabello", 1.6, 1.4, 0], ["tappeto", 0.6, 1.2, 90], ["libro_ap", -0.6, -1.0, 20, 1.09], ["candela", 1.6, -1.0, 0, 1.09], ["lanterna", 0, 0.8, 0, 2.5]])
	luce(b, b.basis * Vector3(0, 2.4, 0.6), Color(1.0, 0.66, 0.34), 2.0, 8.0, true, true); luce(b, b.basis * Vector3(0.5, 2.1, -2.6), Color(1.0, 0.60, 0.30), 1.3, 6.0, true, true)

func _interno_emporio() -> void:
	var b: Node3D = nodi.emporio
	_dentro(b, [["bancone", 0.4, -1.0, 0], ["scaffale_poz", -2.6, -0.6, 90], ["scaffale_poz", 2.65, 0.8, -90], ["scaffale_poz", -1.2, -3.6, 0], ["libreria", 1.0, -3.6, 0], ["calderone", 2.1, -2.7, 0], ["cristallo1", -2.3, 2.8, 0], ["cristallo2", -1.8, 3.1, 0], ["scopa", 2.7, 2.9, 0, 1.2], ["pozione2", 0.0, -1.0, 0, 1.09], ["pozione4", 0.9, -1.0, 0, 1.09], ["lanterna", 0, 0.8, 0, 2.5]])
	luce(b, b.basis * Vector3(0, 2.4, 0.6), Color(0.75, 0.62, 1.0), 2.0, 8.0, true, true)

func _interno_sala(c: Node3D) -> void:
	# candele sospese: un solo MultiMesh
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Mats.maglia("oggetti/candela_vol"); mm.instance_count = 260
	for i in 260: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-7.4, 7.4), rng.randf_range(5.6, 10.5), rng.randf_range(-53, -11))))
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.visibility_range_end = 170; c.add_child(i); nodi["candele"] = i
	for z in [-14.0, -23.0, -32.0, -41.0]: luce(c, c.basis * Vector3(0, 8.0, z), Color(1.0, 0.77, 0.54), 1.9, 17.0, true, true)
	luce(c, c.basis * Vector3(0, 5.0, -49), Color(0.55, 0.85, 1.0), 1.8, 11.0, true)
	for q in [["stendardo", -7.4, -50.5, 0, 0.35], ["stendardo", 7.4, -50.5, 0, 0.35], ["candelabro", -4.2, -46.3, 0, 0.36], ["candelabro", 4.2, -46.3, 0, 0.36], ["leggio", 0, -47.5, 0, 0.36], ["libreria_alta", -7.7, -12.5, 90, 0.05], ["sedia", -3, -52.3, 0, 0.36], ["sedia", 3, -52.3, 0, 0.36]]:
		var n := _modello("oggetti/" + q[0]); n.position = Vector3(q[1], q[4], q[2]); n.rotation_degrees.y = q[3]; c.add_child(n)

func _process(dt: float) -> void:
	_t += dt
	for q in pale:
		var gi := 0.45
		if q.has_meta("vento"):      # i mulini di Ventolana aspettano una spinta
			var me: float = 0.55 if int((G.dati.get("inc", {}) as Dictionary).get("pale", -1)) >= 1 else 0.05; gi = q.get_meta("giri"); gi = move_toward(gi, me, dt * (0.10 if gi > me else 0.35)); q.set_meta("giri", gi)
		q.rotate_object_local(Vector3.BACK, dt * gi)
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	if nodi.has("candele"): nodi.candele.position.y = sin(_t * 0.6) * 0.12
	# accendi solo le luci piu' vicine
	var o := cam.global_position; var buio: float = G.cielo.notte if G.cielo else 0.0; var c := []
	if G.mare and not galla.is_empty(): _dondola(o)
	if faro_l: faro_l.visible = buio > 0.2 and not G.in_scuola(); faro_l.rotation.y = _t * 0.30; for q in 2: ((faro_l.get_child(q) as MeshInstance3D).mesh as CylinderMesh).material.set_shader_parameter("forza", smoothstep(0.2, 0.7, buio))
	if not Banco.in_corso: for l in lavate: l.visible = buio > 0.25 and not G.in_scuola(); l.light_energy = l.get_meta("e") * smoothstep(0.25, 0.7, buio)
	if stella: stella.visible = buio > 0.35
	if minuzie and not Banco.in_corso: minuzie.visible = not G.in_scuola() and int(G.opz.get("qualita", 2)) >= 1; minuzie.passo(G.cielo.ora if G.cielo else 12.0)
	var dentro: bool = G.in_scuola(); var ve: Array = VERE[0 if dentro else clampi(int(G.opz.get("qualita", 2)), 0, 3)]; var lucido: float = 0.4 - 0.22 * (G.mare.specchio.forza if G.mare and G.mare.specchio else 0.0); var quante: int = ve[0]; var fin: float = ve[1] * ve[1]
	if G.cielo: Mats.sera(1.0 if dentro else maxf(smoothstep(0.15, 0.6, buio), G.cielo.interno)); if aloni and not Banco.in_corso: aloni.passo(0.0 if dentro else buio, G.cielo.env.fog_density, G.cielo.lumi if G.cielo.env.volumetric_fog_enabled else 0.0)
	for l in luci:
		if not is_instance_valid(l[0]): continue
		if not l[5] and buio < 0.25 or not l[0].is_visible_in_tree(): continue
		var w: Vector3 = l[0].global_position + l[1]; var d := w.distance_squared_to(o)
		if d < fin and not l[0].has_meta("spento"): c.append([d, w, l])
	if G.cielo: G.cielo.lumi = G.segui(G.cielo.lumi, 0.0 if dentro else clampf(c.size() / 9.0, 0.0, 1.0), 0.8, dt)
	c.sort_custom(func(a, b): return a[0] < b[0]); var oltre: float = c[quante][0] if c.size() > quante else INF      # la prima che resta fuori: chi le si avvicina si spegne piano, senza scatti
	for i in attive.size():
		var L := attive[i]
		if i < mini(c.size(), quante):
			var l: Array = c[i][2]; L.visible = true; L.global_position = c[i][1]; L.light_color = l[2]; var ap: bool = l[6] and l[0].has_meta("all_aperto"); L.omni_range = l[4] * (1.0 + 0.55 * buio if ap else 1.0); L.omni_attenuation = 1.4 if l[5] else 1.0; L.light_specular = lucido; L.light_volumetric_fog_energy = 1.0 if l[5] else 1.5; L.light_cull_mask = 0xFFBFF if l.size() > 7 else 0xFFFFF
			if i < 2: var om: bool = int(G.opz.get("qualita", 2)) >= 1 and not (l.size() > 7 and G.scuola.dentro == "cripta"); if L.shadow_enabled != om: L.shadow_enabled = om
			var f := 1.0 + (sin(_t * 11.0 + i * 3.0) * 0.07 + sin(_t * 17.3 + i) * 0.05 if l[6] else 0.0); L.light_energy = l[3] * f * (G.scuola.mezza if l.size() > 7 else 1.0) * (1.0 + 0.8 * buio if ap else 1.0) * (1.0 if l[5] else smoothstep(0.25, 0.7, buio)) * clampf((fin - c[i][0]) / (fin * 0.25), 0, 1) * (clampf((oltre - c[i][0]) / (oltre * 0.2), 0, 1) if oltre < INF else 1.0)
		else: L.visible = false

func svuota() -> void:
	for c in get_children(): c.queue_free()
	if is_instance_valid(base_luci): base_luci.queue_free()
	nodi.clear(); luci.clear(); attive.clear(); pale.clear(); faro_l = null; aloni = null; minuzie = null; stella = null; lavate.clear()

func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE:
		if is_instance_valid(base_luci): base_luci.queue_free()
		for k in _scene: if is_instance_valid(_scene[k]): _scene[k].free()
