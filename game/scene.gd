extends RefCounted
## Le scene filmate, una per una. Ogni funzione prepara gli attori e poi chiama G.regia.gira(…).
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Testi = preload("res://game/testi.gd")

class Galleggia extends Node3D:
	## qualcosa che sta sul mare: sale, scende e s'inclina con le onde vere
	const G = preload("res://game/g.gd")
	var base := Vector3.ZERO
	var fondo := 0.0
	var vel := Vector3.ZERO
	var rull := 1.0
	var giro := 0.0
	func _process(dt: float) -> void:
		base += vel * dt; var h: float = G.mare.livello(base.x, base.z); var n: Vector3 = G.mare.normale(base.x, base.z, 7.0); var t := int(Engine.get_process_frames() * 41.6667) * 0.001
		global_position = Vector3(base.x, h + fondo, base.z); var b := Basis(Vector3.UP, giro); global_basis = (Basis(Quaternion(Vector3.UP, n)) * b * Basis(Vector3.BACK, sin(t * 0.8) * 0.10 * rull) * Basis(Vector3.RIGHT, sin(t * 1.05 + 1.0) * 0.06 * rull)).orthonormalized().scaled(scale)

static var _foglio: ArrayMesh
static func foglio() -> ArrayMesh:
	## un foglio vero: alto, un po' arricciato, non un quadrato piatto
	if _foglio: return _foglio
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const A := 5; const B := 7
	for j in B + 1:
		for i in A + 1:
			var u := float(i) / A; var v := float(j) / B; st.set_uv(Vector2(u, v)); st.add_vertex(Vector3((u - 0.5) * 0.25, (0.5 - v) * 0.34, 0.045 * sin(u * 2.6 + v * 1.7) + 0.05 * (v - 0.5) * (v - 0.5) * 4.0 * (0.4 + u)))
	for j in B:
		for i in A: var k := j * (A + 1) + i; for q in [k, k + 1, k + A + 1, k + 1, k + A + 2, k + A + 1]: st.add_index(q)
	st.generate_normals(); st.generate_tangents(); _foglio = st.commit(); _foglio.surface_set_material(0, Mats.prendi("pagina_volo")); return _foglio
static func _pagine(n: Node3D, p: Vector3, quante := 60, vel := 4.0, vita := 5.0, dir := Vector3(1, 0.4, 0.3)) -> GPUParticles3D:
	## fogli che volano
	var q := Fx.emetti(n, {"n": quante, "vita": vita, "m": Mats.prendi("pagina"), "dim": 0.34, "vel": vel * 0.6, "vel2": vel * 1.4, "dir": dir.normalized(), "spread": 34, "turb": 2.6, "forma": 0.5, "grav": Vector3(0, -0.25, 0), "col": [Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)], "aabb": 60.0}); q.global_position = p
	q.draw_pass_1 = foglio(); var m: ParticleProcessMaterial = q.process_material; m.angle_min = -180.0; m.angle_max = 180.0; m.angular_velocity_min = -160.0; m.angular_velocity_max = 160.0; q.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY; return q

static func _nave(p: Vector3, gr: float, sc := 1.0) -> Node3D:
	var n := Galleggia.new(); n.base = p; n.fondo = -2.3; n.giro = deg_to_rad(gr); G.regia.palco().add_child(n); var m := Mats.scena("oggetti/veliero"); n.add_child(m); m.scale = Vector3.ONE * sc; return n

# ---------- la notte della tempesta
static func prologo() -> void:
	if not G.regia.si_puo(): return
	var c := Vector3(-60, 0, 880); var ora: float = G.cielo.ora; G.cielo.ora = 5.95; G.cielo.fosco = 1.0; G.cielo.scorre = false; G.cielo.tempesta = 1.0; G.cielo.tempesta_mira = 1.0; G.mare.forza = 2.3; G.mare.forza_mira = 2.3; var n: Node3D = _nave(c, 40.0, 1.0); n.vel = Vector3(sin(0.7), 0, cos(0.7)) * 2.2; var tu: Node3D = G.regia.attore("eroe", c, 0.0, "guardingo"); tu.reparent(n); tu.position = Vector3(-1.15, 7.92, -11.35); tu.rotation = Vector3(0, 0.45, 0)
	G.luoghi.luce(n, Vector3(1.6, 9.7, -11.2), Color(1.0, 0.62, 0.30), 4.0, 13.0, true, true); G.luoghi.luce(n, Vector3(-34, 30, -26), Color(0.42, 0.58, 1.0), 9.0, 80.0, true)
	# la luna dietro la nave: vele in controluce, riflessi sulle onde, e l'eroe col bordo di luce
	var lu := DirectionalLight3D.new(); lu.light_color = Color(0.62, 0.76, 1.0); lu.light_energy = 1.15; lu.light_specular = 0.65; lu.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; G.regia.palco().add_child(lu); lu.look_at_from_position(Vector3.ZERO, Basis(Vector3.UP, n.giro) * Vector3(0.56, -0.46, 0.72)); G.cielo.limpido = 1.0
	var ff := func(x: float, y: float, z: float) -> Callable: return func() -> Vector3: return n.global_position + Basis(Vector3.UP, n.giro) * Vector3(x, y, z)
	await G.regia.gira([
		{"t": 6.5, "da": ff.call(70, 46, 95), "a": ff.call(38, 15, 52), "guarda": ff.call(0, 8, 0), "fov": [50, 46], "nero": true, "apre": 2.0, "detti": [[1.6, "", "Acqua.", 2.6]], "ev": [[1.2, func(): G.cielo.fulmine()], [1.45, func(): G.cielo.lampo = 1.1], [3.0, func(): G.cielo.lampo = 0.8], [4.6, func(): G.cielo.fulmine()], [4.8, func(): G.cielo.lampo = 1.2]]},
		{"t": 5.0, "da": ff.call(-17, 1.6, 26), "a": ff.call(-13, 2.6, 14), "guarda": ff.call(0, 9, 0), "guarda_a": ff.call(0, 13, -4), "fov": [62, 58], "mano": 0.12, "ev": [[0.8, func(): G.cielo.fulmine()], [1.0, func(): G.cielo.lampo = 1.2], [2.1, func(): G.cielo.lampo = 0.7], [3.2, func(): G.cielo.fulmine()], [3.45, func(): G.cielo.lampo = 1.0]]},
		{"t": 5.0, "da": ff.call(2.9, 9.8, -6.3), "a": ff.call(1.6, 9.35, -8.0), "guarda": ff.call(-1.1, 9.25, -11.35), "fov": [56, 48], "mano": 0.06, "detti": [[0.5, "", "Poi un nome, gridato da qualcuno. Il tuo, forse.", 4.0]], "ev": [[0.0, func(): var q := _pagine(n, n.to_global(Vector3(-0.8, 9.2, -11.0)), 70, 7.0, 4.0, Vector3(-1, 0.5, -0.4)); q.reparent(n)], [0.6, func(): G.cielo.lampo = 0.9], [1.9, func(): G.cielo.fulmine()], [2.15, func(): G.cielo.lampo = 1.2], [3.1, func(): G.cielo.lampo = 0.7], [3.9, func(): G.magia.fulmine(n.global_position + Vector3(0, 12, 0)); G.pg.scossa = 1.0]]},
		{"t": 1.4, "da": ff.call(52, 10, 60), "a": ff.call(52, 10, 60), "guarda": ff.call(0, 8, 0), "fov": [40, 38], "taglio": true, "ev": [[0.15, func(): G.magia.fulmine(n.global_position + Vector3(0, 16, 0)); Fx.scoppio(n, n.global_position + Vector3(0, 8, 0), Color(1.0, 0.6, 0.3), 5.0); G.suono.fai("s_scoppio", 2, 0.6)]]},
		{"t": 6.0, "da": c + Vector3(24, -1.2, 30), "a": c + Vector3(24, -13.0, 30), "guarda": c + Vector3(20, 3, 20), "guarda_a": c + Vector3(20, -4, 20), "fov": [70, 60], "terra": false, "chiude": true, "detti": [[1.4, "", "Poi più niente.", 3.2]], "ev": [[0.0, func(): _pagine(G.regia.palco(), c + Vector3(21, -3, 23), 40, 0.5, 9.0, Vector3(0, -1, 0)); n.visible = false]]}],
		{"nero": true, "resta_nero": true, "musica": "tema"})
	G.cielo.ora = ora; G.cielo.scorre = true; G.cielo.tempesta = 0.8; G.mare.forza = 1.2; G.mare.forza_mira = 1.0; G.cielo.sotto = false; G.cielo.limpido = 0.0; G.cielo.fosco = 0.0

# ---------- l'arrivo a Brumaria
static func arrivo() -> void:
	if not G.regia.si_puo(): return
	var P: Dictionary = G.luoghi.P; var a: Vector3 = P.arrivo; var po: Vector3 = P.portolume; var mo: Vector3 = P.molo; var b := Galleggia.new(); b.base = Vector3(a.x + 30, 0, a.z + 90); b.fondo = 0.0; b.rull = 0.5; b.giro = PI + 0.1; b.vel = Vector3(sin(PI + 0.1), 0, cos(PI + 0.1)) * 9.0; G.regia.palco().add_child(b); b.add_child(Mats.scena("oggetti/barca")); var ve := Mats.scena("oggetti/barca_vela"); b.add_child(ve); ve.position = Vector3(0, 0, 1.05); var tu: Node3D = G.regia.attore("eroe", b.global_position, 0.0, "fermo2"); tu.reparent(b); tu.position = Vector3(0, 0.02, -1.35); tu.rotation = Vector3.ZERO; var era: bool = G.barca.visible; G.barca.visible = false
	var f := func(x: float, y: float, z: float) -> Callable: return func() -> Vector3: return b.global_position + Basis(Vector3.UP, b.giro) * Vector3(x, y, z)
	await G.regia.gira([
		{"t": 6.5, "da": f.call(-9, 5.0, -15), "a": f.call(7, 2.4, -9), "guarda": f.call(0, 1.6, 8), "fov": [58, 50], "nero": true, "apre": 1.6, "mano": 0.05},
		{"t": 6.0, "punti": [Vector3(mo.x + 34, 5.5, mo.z + 46), Vector3(mo.x + 12, 4.4, mo.z + 14), Vector3(mo.x + 6, 6.5, mo.z - 24)], "guarda": Vector3(po.x, 9, po.z + 30), "guarda_a": Vector3(po.x + 2, 10, po.z - 30), "fov": [60, 52]},
		{"t": 6.5, "da": Vector3(po.x + 6, 26, po.z + 60), "a": Vector3(po.x - 30, 135, po.z - 150), "guarda": Vector3(po.x, 14, po.z - 60), "guarda_a": P.astralba + Vector3(0, 60, 0), "fov": [58, 34], "chiude": true}],
		{"nero": true, "resta_nero": true, "musica": "astralba"})
	G.barca.visible = era

# ---------- Cenerina
static func drago(dr: Node3D) -> void:
	if not G.regia.si_puo(): return
	var c: Vector3 = G.luoghi.P.drago; dr.visible = false; dr.process_mode = Node.PROCESS_MODE_DISABLED; var m: Node3D = Mats.scena("creature/drago"); G.regia.palco().add_child(m); m.scale = Vector3.ONE * 3.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; for q in ["vola", "fermo"]: an.get_animation(q).loop_mode = Animation.LOOP_LINEAR
	var fi := dr.global_position; var su := fi + Vector3(-70, 74, -95); m.global_position = su; var verso := fi - su; m.rotation.y = atan2(verso.x, verso.z); an.play("vola"); var tw := m.create_tween(); tw.tween_property(m, "global_position", fi + Vector3(0, 9, 0), 5.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); tw.tween_callback(func(): an.play("atterra", 0.3, 1.1)); tw.tween_property(m, "global_position", fi, 1.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func(): G.pg.scossa = 0.9; G.suono.fai("s_scoppio", 2, 0.5); an.play("fermo", 0.4))
	var g: Vector3 = G.pg.global_position; var v := (g - fi); v.y = 0; v = v.normalized(); var la := v.cross(Vector3.UP); m.set_meta("yf", atan2(v.x, v.z)); var t2 := m.create_tween(); t2.tween_interval(5.4); t2.tween_property(m, "rotation:y", atan2(v.x, v.z), 1.2)
	await G.regia.gira([
		{"t": 4.6, "da": c + Vector3(34, 9, 40), "a": c + Vector3(24, 5, 30), "guarda": m, "fov": [58, 50], "ev": [[0.4, func(): G.suono.fai("s_ali", 0, 0.8)], [2.2, func(): G.suono.fai("s_ali", 2, 0.75)]]},
		{"t": 3.2, "da": fi + v * 21 + la * 7 + Vector3(0, 2.2, 0), "a": fi + v * 19 + la * 5 + Vector3(0, 1.8, 0), "guarda": [m, Vector3(0, 4, 0)], "fov": [60, 54]},
		{"t": 4.0, "da": fi + v * 16 - la * 4.5 + Vector3(0, 1.4, 0), "a": fi + v * 13.5 - la * 2.8 + Vector3(0, 1.7, 0), "guarda": fi + v * 5.5 + Vector3(0, 2.9, 0), "fov": [48, 42], "ev": [[0.4, func(): an.play("ruggito", 0.2); G.suono.fai("s_ruggito", 3); G.pg.scossa = 0.8], [0.9, func(): G.ui.titolo("Cenerina", "La dragonessa di Brinalba", 1.6)]]}],
		{"musica": "battaglia"})
	if is_instance_valid(dr): dr.visible = true; dr.process_mode = Node.PROCESS_MODE_INHERIT; dr._yaw = atan2(v.x, v.z)

static func volo_cenerina(da: Vector3) -> void:
	if not G.regia.si_puo(): return
	var P: Dictionary = G.luoghi.P; var m: Node3D = Mats.scena("creature/drago"); G.regia.palco().add_child(m); m.scale = Vector3.ONE * 3.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; an.get_animation("vola").loop_mode = Animation.LOOP_LINEAR; an.get_animation("plana").loop_mode = Animation.LOOP_LINEAR; m.global_position = da
	var cu := Curve3D.new(); var pt := [da + Vector3(0, 4, 0), da + Vector3(-70, 60, 30), da + Vector3(-230, 120, 140), P.monastero + Vector3(-60, 110, 60), P.borgosalice + Vector3(260, 170, 160)]
	for k in pt.size(): var q: Vector3 = (pt[mini(k + 1, pt.size() - 1)] - pt[maxi(k - 1, 0)]) / 6.0; cu.add_point(pt[k], -q, q)
	var L := cu.get_baked_length(); var st := {"k": 0.0}
	var muovi := func(k: float): st.k = k; var p := cu.sample_baked(L * k); var d := cu.sample_baked(minf(L * k + 6.0, L)) - cu.sample_baked(maxf(L * k - 6.0, 0.0)); m.global_position = p; if d.length() > 0.1: m.rotation = Vector3(-asin(clampf(d.normalized().y, -1, 1)) * 0.6, atan2(d.x, d.z), sin(k * 14.0) * 0.14)
	var die := func(x: float, y: float, z: float) -> Callable: return func() -> Vector3: return m.global_position + Basis(Vector3.UP, m.rotation.y) * Vector3(x, y, z)
	await G.regia.gira([
		{"t": 3.4, "da": da + Vector3(16, 3.0, 20), "a": da + Vector3(17, 2.4, 22), "guarda": [m, Vector3(0, 4, 0)], "fov": [58, 58], "ev": [[0.1, func(): an.play("decolla", 0.2); G.suono.fai("s_ali", 2, 0.8)], [1.3, func(): an.play("vola", 0.4); var tw := m.create_tween(); tw.tween_method(muovi, 0.0, 1.0, 13.0).set_trans(Tween.TRANS_SINE)]]},
		{"t": 5.0, "da": die.call(13, 7, -24), "a": die.call(-9, 5, -19), "guarda": die.call(0, 1, 14), "fov": [66, 60], "ev": [[0.0, func(): G.suono.fai("s_ruggito", -4, 1.2)], [3.0, func(): an.play("plana", 0.6)]]},
		{"t": 4.6, "da": die.call(-30, 9, 34), "a": die.call(-20, 6, 30), "guarda": m, "fov": [48, 44], "chiude": true, "ev": [[1.0, func(): an.play("vola", 0.5)]]}],
		{"musica": "montagna"})

# ---------- la torre, quella notte
static func visione() -> void:
	if not G.regia.si_puo(): return
	var ca: Node3D = G.luoghi.nodi.castello; var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	var gr: float = ca.rotation_degrees.y; var ora: float = G.cielo.ora; G.cielo.ora = 0.4; G.cielo.scorre = false; G.cielo.aurora = 0.5; G.cielo.tempesta = 0.35; G.cielo.tempesta_mira = 0.35; var r: Node = G.regia
	# il balcone in cima alla torre grande, dalla parte del mare
	var tu: Node3D = r.attore("eroe", L.call(0, 58.0, -85.6), gr + 180.0, "fermo2"); G.luoghi.luce(tu, Vector3(1.2, 2.4, 1.6), Color(0.55, 0.70, 1.0), 1.6, 6.0, true)
	var om := []; var mo := Mats.prendi("ombra").duplicate()
	for k in 14:
		var z := 66.0 - k * 4.4; var n := Node3D.new(); r.palco().add_child(n); n.global_position = L.call((k % 3 - 1) * 1.7, 0.1, 96.0 + k * 4.2); n.rotation_degrees.y = gr + 180.0; var s := Mats.scena("corpi/silente"); n.add_child(s); s.scale = Vector3.ONE * (1.05 + 0.18 * (k % 2))
		for x in s.find_children("*", "MeshInstance3D", true, false): for i in x.mesh.get_surface_count(): if x.get_surface_override_material(i) is ShaderMaterial: x.set_surface_override_material(i, mo)
		var a := AnimationPlayer.new(); s.add_child(a); a.add_animation_library("", load("res://game/pg.gd").libreria()); a.play("cammina", -1, 0.7); a.seek(k * 0.17); om.append(n); var tw := n.create_tween(); tw.tween_interval(0.01); tw.tween_property(n, "global_position", L.call((k % 3 - 1) * 1.7, 0.1, z), 34.0)
	await r.gira([
		{"t": 6.5, "da": L.call(95, 62, 150), "a": L.call(62, 48, 104), "guarda": L.call(0, 34, -20), "guarda_a": L.call(0, 52, -60), "fov": [48, 40], "nero": true, "apre": 1.6, "detti": [[0.8, "", Testi.VISIONE[0], 5.0]], "ev": [[0.3, func(): G.suono.fai("s_campanile", -2, 0.8)], [2.2, func(): G.suono.fai("s_campanile", -3, 0.72)], [4.3, func(): G.suono.fai("s_campanile", -3, 0.8)]]},
		{"t": 6.5, "da": L.call(4.4, 1.3, 78), "a": L.call(3.6, 2.2, 70), "guarda": L.call(0, 1.4, 104), "fov": [54, 48], "detti": [[0.4, "", Testi.VISIONE[1], 5.8]], "ev": [[0.2, func(): G.suono.fai("s_lamento", -2, 0.8)], [3.0, func(): G.suono.fai("s_lamento", 0, 0.7)]]},
		{"t": 5.6, "da": L.call(10.5, 61.2, -94.5), "a": L.call(5.8, 60.3, -91.6), "guarda": L.call(0, 58.9, -85.0), "fov": [46, 42], "detti": [[0.4, "", Testi.VISIONE[2], 4.6]], "ev": [[0.0, func(): r.anima(tu, "ascolta")]]},
		{"t": 6.6, "da": L.call(-3.9, 60.2, -88.9), "a": L.call(-2.7, 60.0, -88.3), "guarda": L.call(0, 59.5, -85.6), "fov": [38, 33], "detti": [[0.3, "", Testi.VISIONE[3], 6.0]]},
		{"t": 5.6, "da": L.call(11, 64, -98), "a": L.call(17, 69, -106), "guarda": L.call(0, 59.2, -86), "fov": [52, 58], "detti": [[0.3, "", Testi.VISIONE[4], 5.0]], "ev": [[0.0, func(): r.anima(tu, "vittoria", 0.5); _pagine(r.palco(), L.call(0, 59.8, -86.4), 130, 7.0, 6.0, ca.global_basis * Vector3(0.3, 0.5, -1)); G.suono.fai("s_ventus", 0, 0.8)], [3.4, func(): r.anima(tu, "aria", 1.0); var tw := tu.create_tween(); tw.tween_property(tu, "global_position", L.call(0, 59.5, -87.4), 0.45); tw.tween_property(tu, "global_position", L.call(0, 58.9, -90.0), 0.4); tw.tween_property(tu, "global_position", L.call(0, -20.0, -98.0), 3.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)]]},
		{"t": 4.4, "da": L.call(0.4, 66.5, -87.6), "a": L.call(0.4, 63.8, -89.6), "guarda": L.call(0, 20, -97), "fov": [50, 64], "taglio": true, "chiude": true, "detti": [[0.6, "", Testi.VISIONE[5], 5.0]], "ev": [[0.0, func(): _pagine(r.palco(), L.call(0, 54, -93), 60, 3.0, 6.0, Vector3(0, 1, 0))], [2.8, func(): G.suono.fai("s_tuffo", -6, 0.6)]]}],
		{"nero": true, "resta_nero": true, "musica": "cripta"})
	G.cielo.ora = ora; G.cielo.scorre = true; G.cielo.aurora = 0.0; G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0

# ---------- si riapre
static func castello() -> void:
	if not G.regia.si_puo(): return
	var ca: Node3D = G.luoghi.nodi.castello; var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	await G.regia.gira([
		{"t": 6.0, "punti": [L.call(3, 8, 170), L.call(1, 6, 120), L.call(0, 10, 84)], "guarda": L.call(0, 14, 40), "guarda_a": L.call(0, 24, 0), "fov": [60, 54]},
		{"t": 7.0, "punti": [L.call(66, 20, 66), L.call(84, 58, 4), L.call(52, 92, -70)], "guarda": L.call(0, 22, -10), "guarda_a": L.call(0, 46, -40), "fov": [56, 48], "chiude": true, "ev": [[0.8, func(): G.suono.fai("s_campanile", -4, 0.9)], [1.2, func(): G.ui.titolo("Astralba", "Scuola di Magia, dall'Anno della Prima Marea", 3.0)], [3.6, func(): G.suono.fai("s_campanile", -6, 1.0)]]}],
		{"musica": "astralba"})

static func finale_primo() -> void:
	if not G.regia.si_puo(): return
	var ca: Node3D = G.luoghi.nodi.castello; var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	var ora: float = G.cielo.ora; var F: Array = Testi.FINALE; G.cielo.ora = 21.4; G.cielo.scorre = false; G.cielo.aurora = 0.9; var m: Node3D = Mats.scena("creature/drago"); G.regia.palco().add_child(m); m.scale = Vector3.ONE * 2.6; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; an.get_animation("vola").loop_mode = Animation.LOOP_LINEAR; an.play("vola"); var tw := m.create_tween(); tw.tween_method(func(t: float): var a := 2.4 - t * 2.6; m.global_position = L.call(cos(a) * 120.0, 84.0 + sin(t * 5.0) * 6.0, -20.0 + sin(a) * 120.0); m.rotation = Vector3(0, ca.rotation.y - a + PI, -0.2), 0.0, 1.0, 26.0)
	await G.regia.gira([
		{"t": 6.4, "da": L.call(0, 2.0, -49), "a": L.call(0, 4.6, -22), "guarda": L.call(0, 6, -10), "guarda_a": L.call(0, 9.5, -12), "fov": [62, 56], "detti": [[0.5, "", F[0], 5.0]]},
		{"t": 6.4, "da": L.call(10, 3.4, 62), "a": L.call(6, 9, 40), "guarda": L.call(0, 12, -4), "guarda_a": L.call(0, 24, -30), "fov": [60, 52], "detti": [[0.4, "", F[1] if F.size() > 2 else "", 5.4]]},
		{"t": 9.0, "punti": [L.call(80, 40, 110), L.call(130, 74, 20), L.call(100, 104, -100)], "guarda": L.call(0, 40, -20), "guarda_a": L.call(0, 54, -40), "fov": [50, 46], "chiude": true, "detti": [[0.4, "", F[2] if F.size() > 3 else "", 5.0]], "ev": [[4.6, func(): G.ui.titolo(F[-1], "La notte è ancora lunga", 3.4)]]}],
		{"musica": "astralba"})
	G.cielo.ora = ora; G.cielo.scorre = true; G.cielo.aurora = 0.0

# ---------- il primo mattino di scuola
static func mattina() -> void:
	if not G.regia.si_puo() or not G.in_scuola(): return
	var s: Node3D = G.scuola; var st: String = s.dentro; var pos: Vector3 = s.to_local(G.pg.global_position); var yaw: float = G.pg.yaw - s.global_rotation.y
	var L := func(x: float, y: float, z: float) -> Vector3: return s.to_global(Vector3(x, y, z))
	var in_ := func(stanza: String, p: Vector3) -> Callable: return func(): s.metti_dentro(stanza, p, 0.0)
	await G.regia.gira([
		{"t": 5.4, "da": L.call(0, 1.5, 10.8), "a": L.call(0, 3.4, 7.4), "guarda": L.call(0, 5, 0), "guarda_a": L.call(0, 12, -4), "fov": [66, 60], "ev": [[0.0, in_.call("scale", Vector3(0, 0, 9))]], "nero": true, "apre": 1.2, "chiude": true},
		{"t": 4.6, "da": L.call(-16.0, 9.4, 0.6), "a": L.call(-23.0, 9.0, 0.6), "guarda": L.call(-30, 9.6, 0.6), "fov": [62, 58], "ev": [[0.0, in_.call("biblioteca", Vector3(-20, 7, 0.6))]], "nero": true, "chiude": true},
		{"t": 4.2, "da": L.call(-17.4, -2.0, 0.2), "a": L.call(-20.4, -2.3, 0.0), "guarda": L.call(-27, -3.2, -0.6), "fov": [62, 56], "ev": [[0.0, in_.call("pozioni", Vector3(-19, -4, 0))]], "nero": true, "chiude": true},
		{"t": 4.2, "da": L.call(13.4, 2.4, 0), "a": L.call(16.4, 3.4, 0.0), "guarda": L.call(26, 2.0, 0), "fov": [64, 58], "ev": [[0.0, in_.call("duelli", Vector3(14, 0, 0))]], "nero": true, "chiude": true}],
		{"nero": true, "resta_nero": true, "musica": "scuola"})
	s.metti_dentro(st, pos, yaw); await G.ui.dissolvi(0.0, 1.2)

static func primo_silente(b: Node3D) -> void:
	if not G.regia.si_puo(): return
	var o := b.global_position; var v: Vector3 = G.pg.global_position - o; v.y = 0; v = v.normalized(); var la := v.cross(Vector3.UP)
	await G.regia.gira([
		{"t": 4.6, "da": o + v * 19 + la * 4 + Vector3(0, 0.8, 0), "a": o + v * 12 + la * 2 + Vector3(0, 1.0, 0), "guarda": o + Vector3(0, 2.2, 0), "fov": [52, 46], "ev": [[0.3, func(): G.suono.fai("s_lamento", 2, 0.45)]], "detti": [[1.4, "", "In fondo al Silenzio c'è qualcuno.", 3.0]]},
		{"t": 4.2, "da": o + v * 4.2 - la * 2.0 + Vector3(0, 1.1, 0), "a": o + v * 3.4 - la * 1.2 + Vector3(0, 2.4, 0), "guarda": o + Vector3(0, 2.6, 0), "fov": [44, 38], "ev": [[0.8, func(): G.ui.titolo("Il Primo Silente", "Aveva un nome. Nessuno lo ricorda.", 2.0)], [1.2, func(): G.suono.fai("s_lamento", 3, 0.6); G.pg.scossa = 0.5]]}],
		{"musica": "aurelio"})

static func finale_secondo() -> void:
	if not G.regia.si_puo(): return
	var ca: Node3D = G.luoghi.nodi.castello; var ora: float = G.cielo.ora; G.cielo.ora = 21.8; G.cielo.scorre = false; G.cielo.aurora = 0.7; var P: Dictionary = G.luoghi.P
	var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	var lan := Fx.emetti(G.regia.palco(), {"n": 260, "vita": 26.0, "m": Fx.mat(0, 2.6, "", Color(1.0, 0.66, 0.32)), "dim": 1.5, "vel": 2.4, "vel2": 4.6, "dir": Vector3.UP, "spread": 9, "turb": 0.5, "box": Vector3(38, 3, 38), "col": [Color(1, 0.75, 0.45, 0), Color(1, 0.75, 0.45, 1), Color(1, 0.6, 0.3, 0.9), Color(1, 0.6, 0.3, 0)], "aabb": 160.0}); lan.preprocess = 9.0; lan.global_position = L.call(0, 8, -5)
	# tre lumi lontani, sulle isole a sud, che si spengono uno per volta
	var lumi := []; var ml := StandardMaterial3D.new(); ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ml.disable_fog = true; ml.albedo_color = Color(5.0, 3.6, 1.9); Mats.tieni(ml); var sl := SphereMesh.new(); sl.radius = 9.0; sl.height = 18.0; sl.radial_segments = 12; sl.rings = 6; sl.material = ml
	for k in 3: var q := MeshInstance3D.new(); q.mesh = sl; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.regia.palco().add_child(q); q.global_position = Vector3(-420 + k * 440, 30, 2350 + (k % 2) * 260); lumi.append(q); var al := Fx.quad(Fx.mat(0, 2.2, "", Color(1.0, 0.75, 0.45)), 90.0); var aq := MeshInstance3D.new(); aq.mesh = al; aq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.add_child(aq)
	var F: Array = load("res://game/testi2.gd").FINALE; var f: Vector3 = P.faro
	await G.regia.gira([
		{"t": 7.5, "punti": [L.call(20, 5, 58), L.call(44, 26, 66), L.call(74, 60, 60)], "guarda": L.call(0, 10, 0), "guarda_a": L.call(0, 52, -10), "fov": [58, 52], "detti": [[0.6, "", F[0], 6.0]]},
		{"t": 7.0, "punti": [L.call(90, 96, 40), L.call(120, 130, 30), L.call(150, 150, 60)], "guarda": L.call(0, 90, -10), "guarda_a": L.call(-30, 60, -30), "fov": [52, 48], "detti": [[0.6, "", F[1], 6.0]], "chiude": true},
		{"t": 13.0, "da": f + Vector3(-46, 30, -70), "a": f + Vector3(-20, 44, -10), "guarda": Vector3(0, 34, 2400), "fov": [44, 36], "nero": true, "apre": 1.6, "chiude": true, "detti": [[8.4, "", "A sud, oltre le carte, qualcuno sta spegnendo le luci.", 4.4]], "ev": [[2.6, func(): lumi[0].visible = false; G.suono.fai("s_dissolvi", -4, 0.6)], [4.4, func(): lumi[2].visible = false; G.suono.fai("s_dissolvi", -4, 0.55)], [6.4, func(): lumi[1].visible = false; G.suono.fai("s_dissolvi", -2, 0.45)]]}],
		{"musica": "astralba"})
	G.cielo.ora = ora; G.cielo.scorre = true; G.cielo.aurora = 0.0
