extends "res://game/scene.gd"
## Le scene filmate del Libro Terzo.
const Testi3 = preload("res://game/testi3.gd")

static func _barca(p: Vector3, giro: float, vel := 6.0) -> Node3D:
	## la barca di scena, con chi la guida
	var b := Galleggia.new(); b.base = p; b.fondo = 0.0; b.rull = 0.5; b.giro = giro; b.vel = Vector3(sin(giro), 0, cos(giro)) * vel; G.regia.palco().add_child(b); b.add_child(Mats.scena("oggetti/barca")); var ve := Mats.scena("oggetti/barca_vela"); b.add_child(ve); ve.position = Vector3(0, 0, 1.05); var k := int(G.dati.get("polena", -1))
	if k >= 0: var po := MeshInstance3D.new(); po.mesh = Mats.maglia("arcipelago/polene", ["volpe", "drago", "civetta"][k]); b.add_child(po); po.position = Vector3(0, 0.98, 3.34); var la := Mats.scena("oggetti/lanterna"); b.add_child(la); la.position = Vector3(0, 1.02, 2.55); Fx.fuoco(la, Vector3(0, 0.16, 0), 0.12, true, Color(0.6, 1.0, 0.75))
	var tu: Node3D = G.regia.attore("eroe", b.global_position, 0.0, "fermo2"); tu.reparent(b); tu.position = Vector3(0, 0.02, -1.35); tu.rotation = Vector3.ZERO; return b
static func _con(b: Node3D) -> Callable: return func(x: float, y: float, z: float) -> Callable: return func() -> Vector3: return b.global_position + Basis(Vector3.UP, b.giro) * Vector3(x, y, z)

# ---------- la rotta verso sud: il vento muore
static func rotta_sud() -> void:
	if not G.regia.si_puo(): return
	var P: Dictionary = G.luoghi.P; var a: Vector3 = P.arrivo; var ora: float = G.cielo.ora; var sc: bool = G.cielo.scorre; G.cielo.scorre = false; G.cielo.ora = 18.6; G.mare.forza = 0.8; G.mare.forza_mira = 0.02; var giro := atan2(P.molo.x - a.x, P.molo.z - a.z); var b := _barca(Vector3(a.x, 0, a.z), giro, 5.0); var f := _con(b); var era: bool = G.barca.visible; G.barca.visible = false; var fa: Vector3 = P.faro + Vector3(0, 24, 0)
	var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(3, 3.0, "", Color(1.0, 0.82, 0.5)), 16.0); G.regia.palco().add_child(q); q.global_position = fa
	await G.regia.gira([
		{"t": 6.0, "da": f.call(-10, 3.4, -13), "a": f.call(-6, 2.2, -9), "guarda": f.call(0, 1.8, 7), "fov": [58, 52], "nero": true, "apre": 1.8, "mano": 0.03, "detti": [[1.0, "Diario", "Senti?", 2.0], [3.4, "Diario", "…Appunto.", 2.4]]},
		{"t": 5.5, "da": f.call(5.5, 0.9, 6.0), "a": f.call(6.5, 1.3, 3.0), "guarda": f.call(0, 1.3, -1.2), "fov": [46, 40], "ev": [[0.0, func(): G.cielo.create_tween().tween_property(G.cielo, "ora", 20.4, 5.0)], [0.1, func(): b.vel *= 0.45]]},
		{"t": 6.0, "da": f.call(1.15, 1.75, 0.9), "a": f.call(0.75, 1.65, 2.7), "guarda": fa, "fov": [56, 38], "chiude": true, "detti": [[1.6, "Diario", "Una luce. Una sola.", 3.0]]}],
		{"nero": true, "resta_nero": true, "musica": "isole"})
	G.barca.visible = era; G.cielo.ora = maxf(ora, 0.0); G.cielo.scorre = sc

# ---------- Dondola apre un occhio
static func tartaruga() -> void:
	if not G.regia.si_puo(): return
	G.cielo.nebbia_extra = 0.0; G.cielo.nebbia_mira = 0.0; var t: Node3D = G.isole.tart; var c: Vector3 = G.luoghi.P.tartaruga; var a: Vector3 = t.ASSE; var la := a.cross(Vector3.UP); var riva := c + a * 120.0; riva.y = 0.0; t.fisso = c + a * 100.0 + Vector3(0, 12, 0); t.metti(0.0)
	var spr := func(): for k in 9: Fx.emetti(G.magia, {"pos": riva + a * randf_range(24, 52) + la * randf_range(-16, 16), "una": true, "n": 34, "vita": 2.6, "m": Fx.mat(0, 0.9), "dim": 3.4, "vel": 6.0, "vel2": 17.0, "dir": Vector3.UP, "spread": 30, "grav": Vector3(0, -11, 0), "forma": 3.0, "aabb": 60.0, "col": [Color(0.9, 0.97, 1, 0.7), Color(0.9, 0.97, 1, 0)], "scala": [0.5, 1.0, 1.7]})
	await G.regia.gira([
		{"t": 3.6, "da": c + Vector3(14, 9, 16), "a": c + Vector3(10, 6, 12), "guarda": c + Vector3(-8, 2, 8), "fov": [58, 52], "mano": 0.10, "ev": [[0.0, func(): G.pg.scossa = 0.9; G.suono.fai("s_golem", 4, 0.4)], [1.8, func(): G.pg.scossa = 0.9; t.svegliati(8.5)]], "detti": [[0.6, "Diario", "Perché si muove il pavimento?", 2.4]]},
		{"t": 6.4, "da": riva + a * 78 + la * 62 + Vector3(0, 9, 0), "a": riva + a * 70 + la * 50 + Vector3(0, 6, 0), "guarda": riva + a * 34 + Vector3(0, 2, 0), "guarda_a": riva + a * 40 + Vector3(0, 9, 0), "fov": [60, 52], "ev": [[0.8, func(): G.suono.fai("s_tuffo", 4, 0.35); G.pg.scossa = 0.8; spr.call()], [2.4, func(): spr.call(); G.suono.fai("s_tuffo", 2, 0.45)], [4.2, func(): spr.call()]]},
		{"t": 5.0, "da": func() -> Vector3: return t.testa.to_global(Vector3(19, 3.2, 11)), "a": func() -> Vector3: return t.testa.to_global(Vector3(15, 2.6, 7.5)), "guarda": func() -> Vector3: return t.testa.to_global(Vector3(5.0, 1.8, 3.7)), "fov": [40, 26], "terra": false, "ev": [[0.0, func(): t.occhi = 0.0; t.occhi_mira = 0.0], [1.6, func(): t.occhi_mira = 0.95; G.suono.fai("s_cigolio", 2, 0.4)]]},
		{"t": 6.2, "da": c + a * 170 + la * 170 + Vector3(0, 46, 0), "a": c + a * 235 + la * 128 + Vector3(0, 30, 0), "guarda": c + a * 92 + Vector3(0, 6, 0), "fov": [58, 52], "chiude": true, "ev": [[0.8, func(): G.ui.titolo("Dondola", "", 3.0)]]}],
		{"musica": "dondola", "resta_nero": true})
	t.fisso = Vector3.INF

# ---------- quarantuno lanterne in fila
static func lanterne() -> void:
	if not G.regia.si_puo(): return
	var r: Vector3 = G.luoghi.P.relitto; var ora: float = G.cielo.ora; var sc: bool = G.cielo.scorre; G.cielo.scorre = false; G.cielo.ora = 19.4; var dir: Vector3 = G.isole.VIA_LUMI; var la := dir.cross(Vector3.UP); var o := Vector3(r.x - 34.0, 0, r.z - 29.0); var n := G.regia.palco() as Node3D; var g := []
	for k in 41:
		var z := Galleggia.new(); z.base = o - dir * (k * 5.2 - 26.0) + la * sin(k * 1.7) * 1.6; if G.alt(z.base.x, z.base.z) > -0.4: z.base += dir * 60.0
		z.fondo = 0.12; z.rull = 0.3; z.vel = dir * 2.1; n.add_child(z); var l := Mats.scena("oggetti/lanterna"); z.add_child(l); l.scale = Vector3.ONE * 1.5; Fx.fuoco(z, Vector3(0, 0.34, 0), 0.22, k % 6 == 0, Color(1.0, 0.75, 0.42)); g.append(z); var al := MeshInstance3D.new(); al.mesh = Fx.quad(Fx.mat_acqua(1.3, Color(1.0, 0.70, 0.34), 0.52), 2.6); al.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; z.add_child(al); al.position.y = 0.45
		var ri := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(5.4, 5.4); pl.material = Fx.mat_acqua(0.55, Color(1.0, 0.62, 0.26), 0.0); ri.mesh = pl; ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; z.add_child(ri); ri.position.y = 0.16      # la luce posata sull'acqua
	var os: Node3D = G.regia.attore("ostro", G.luoghi.nodi.plancia.global_position, 0.0, "fermo2"); var ma := ShaderMaterial.new(); ma.shader = Mats.sh("spirito"); ma.set_shader_parameter("corpo", 0.5); for x in os.find_children("*", "MeshInstance3D", true, false): for i in x.mesh.get_surface_count(): x.set_surface_override_material(i, ma)
	if G.storia.npc.has("ostro") and is_instance_valid(G.storia.npc.ostro): G.storia.npc.ostro.visible = false
	var v := o - os.global_position; os.rotation.y = atan2(v.x, v.z)
	await G.regia.gira([
		{"t": 6.5, "da": o - la * 11 + dir * 2 + Vector3(0, 1.7, 0), "a": o - la * 6 + dir * 9 + Vector3(0, 1.0, 0), "guarda": o + dir * 22 + Vector3(0, 0.5, 0), "fov": [54, 48], "nero": true, "apre": 1.4},
		{"t": 5.0, "da": func() -> Vector3: return os.to_global(Vector3(1.5, 1.75, 2.6)), "a": func() -> Vector3: return os.to_global(Vector3(0.9, 1.72, 2.1)), "guarda": [os, Vector3(0, 1.62, 0)], "fov": [42, 36], "terra": false, "ev": [[1.4, func(): G.regia.anima(os, "saluta")]], "detti": [[1.8, "Comandante Ostro", "…Presenti. Tutti.", 2.8]]},
		{"t": 7.5, "da": o + dir * 4 - la * 3 + Vector3(0, 2.2, 0), "a": o - dir * 12 - la * 5 + Vector3(0, 11, 0), "guarda": o + dir * 70, "guarda_a": o + dir * 150 + Vector3(0, 3, 0), "fov": [50, 44], "chiude": true}],
		{"nero": true, "resta_nero": false, "musica": "dondola", "cielo": 0.12})
	G.cielo.ora = maxf(ora, 19.6) if ora < 24.0 and ora > 12.0 else ora; G.cielo.scorre = sc; G.isole.lumi_al_largo(0.05); if G.storia.npc.has("ostro") and is_instance_valid(G.storia.npc.ostro): G.storia.npc.ostro.visible = true

# ---------- il vulcano si sveglia
static func vulcano() -> void:
	if not G.regia.si_puo(): return
	var c: Vector3 = G.luoghi.P.cratere; var fo: Vector3 = G.luoghi.P.fornace
	# succede al tramonto: il fuoco, di giorno, non lo guarda nessuno
	var ora: float = G.cielo.ora; var sc: bool = G.cielo.scorre; G.cielo.scorre = false; G.cielo.ora = 18.34; G.cielo.nebbia_extra = 0.0; G.cielo.nebbia_mira = 0.0
	await G.regia.gira([
		{"t": 5.0, "da": c + Vector3(15, 50, -47), "a": c + Vector3(9, 35, -35), "guarda": c + Vector3(0, 0, 3), "guarda_a": c + Vector3(0, 4, 5), "fov": [62, 54], "mano": 0.05, "nero": true, "apre": 1.0, "ev": [[0.8, func(): G.isole.sveglia_vulcano(); G.pg.scossa = 0.8; G.suono.fai("s_pietra", 6, 0.4)], [3.0, func(): G.pg.scossa = 1.0; G.suono.fai("s_golem", 4, 0.4)], [4.2, func(): G.isole.erutta(1.0); G.suono.fai("s_scoppio", 4, 0.5)]]},
		{"t": 7.4, "da": fo + Vector3(-64, 9, 66), "a": fo + Vector3(-92, 14, 78), "guarda": c + Vector3(0, 58, 0), "guarda_a": c + Vector3(0, 92, 0), "fov": [58, 66], "ev": [[0.5, func(): G.isole.erutta(1.15); G.suono.fai("s_scoppio", 6, 0.45); G.pg.scossa = 0.8], [2.6, func(): G.isole.erutta(1.3); G.suono.fai("s_scoppio", 6, 0.38); G.pg.scossa = 0.7], [5.0, func(): G.isole.erutta(1.1); G.suono.fai("s_scoppio", 3, 0.55)]]},
		{"t": 4.6, "da": fo + Vector3(-13, 2.4, 13), "a": fo + Vector3(-11.5, 2.2, 11), "guarda": fo + Vector3(2, 2.6, -4), "guarda_a": c + Vector3(-60, 70, 0), "fov": [58, 62], "chiude": true, "ev": [[0.3, func(): G.isole.erutta(1.2); G.suono.fai("s_scoppio", 4, 0.5); G.pg.scossa = 0.5]]}],
		{"nero": true, "musica": "battaglia", "cielo": 0.34})
	G.cielo.ora = maxf(ora, 18.9) if ora > 5.0 and ora < 21.0 else ora; G.cielo.scorre = sc
	G.isole.sveglia_vulcano(true)

# ---------- la Muta viene a prendersi l'ultimo nome
static func muta_arriva() -> void:
	if not G.regia.si_puo(): return
	var u: Vector3 = G.luoghi.P.ultima; var a: Vector3 = G.storia._arena(); var v := (a - u); v.y = 0; v = v.normalized(); var la := v.cross(Vector3.UP); G.cielo.tempesta_mira = 0.6; var ma: Node3D = _barca(a - v * 110 + la * 14, atan2(-v.x, -v.z), 3.0); for x in ma.get_children(): if x.has_meta("anim"): x.queue_free()
	var me: Node3D = G.regia.attore("marea", ma.global_position, 0.0, "guardingo"); me.reparent(ma); me.position = Vector3(0, 0.02, -1.2); me.rotation = Vector3.ZERO; var f := _con(ma); var M = load("res://game/muta.gd").new(); G.regia.palco().add_child(M); M.centro = a - v * 40.0; M.global_position = M.centro; M.stato = "scena"; M.y = -44.0
	var te := []; for k in 5: var t = load("res://game/tentacolo.gd").new(); t.fermo = true; t.attivo = false; t.sc = 1.9; t.posa = 1.35 + k * 0.12; t.onda = 0.30; G.regia.palco().add_child(t); te.append(t); var an := k * TAU / 5.0 + 0.5; t.set_meta("p", M.centro + Vector3(cos(an), 0, sin(an)) * 30.0)
	await G.regia.gira([
		{"t": 5.0, "da": f.call(7, 2.6, 10), "a": f.call(4.4, 1.9, 6.4), "guarda": f.call(0, 1.7, -1.2), "fov": [50, 42], "mano": 0.06, "detti": [[0.8, "Marea", "EHI! TU! HO VISTO LA NEBBIA CHE SI—", 3.0], [3.9, "Marea", "…Perché guardi dietro di me?", 2.4]]},
		{"t": 5.6, "da": f.call(5.4, 1.7, 8.6), "a": f.call(6.4, 1.5, 11.5), "guarda": M.centro + Vector3(0, 6, 0), "guarda_a": M.centro + Vector3(0, 20, 0), "fov": [56, 66], "ev": [[0.2, func(): for t in te: t.emergi(t.get_meta("p"))], [0.8, func(): M.create_tween().tween_property(M, "y", 13.0, 3.6).set_trans(Tween.TRANS_SINE); G.suono.fai("s_tuffo", 6, 0.3); G.pg.scossa = 1.0; M._spruzzo()], [3.2, func(): M.create_tween().tween_property(M, "apre", 1.0, 0.7); G.suono.fai("s_ruggito", 6, 0.4); G.pg.scossa = 0.9]]},
		{"t": 3.4, "da": func() -> Vector3: return M.testa.to_global(Vector3(-9, -1.0, 21)), "a": func() -> Vector3: return M.testa.to_global(Vector3(-6.5, -2.4, 15)), "guarda": func() -> Vector3: return M.testa.to_global(Vector3(-4.6, -3.6, 7.2)), "fov": [50, 38], "terra": false, "ev": [[0.5, func(): G.ui.titolo("La Muta", "Il mare rimasto senza nome", 2.2)]]}],
		{"musica": "muta"})

# ---------- il grido: il mare riprende il suo nome
static func grido(m: Node3D) -> void:
	if not G.regia.si_puo(): return
	var u: Vector3 = G.luoghi.P.ultima; var me: Node3D = G.storia.npc.marea; var o: Vector3 = me.global_position; var a: Vector3 = m.centro; var v := (a - o); v.y = 0; v = v.normalized(); var la := v.cross(Vector3.UP); me.visible = false; var at: Node3D = G.regia.attore("marea", o, rad_to_deg(atan2(v.x, v.z)), "fermo2")
	var ora: float = G.cielo.ora; var sc: bool = G.cielo.scorre; G.cielo.scorre = false; G.cielo.ora = 18.26
	for q in [[o + v * 2.4 + la * 1.6 + Vector3(0, 2.0, 0), Color(1.0, 0.72, 0.46), 1.9, 6.0], [o - v * 1.6 - la * 1.8 + Vector3(0, 2.4, 0), Color(0.55, 0.62, 1.0), 1.2, 6.0]]: var lu := OmniLight3D.new(); lu.light_color = q[1]; lu.light_energy = q[2]; lu.omni_range = q[3]; lu.light_specular = 0.3; G.regia.palco().add_child(lu); lu.global_position = q[0]
	await G.regia.gira([
		{"t": 4.4, "da": o + v * 2.6 + la * 1.0 + Vector3(0, 1.62, 0), "a": o + v * 1.7 + la * 0.6 + Vector3(0, 1.62, 0), "guarda": o + Vector3(0, 1.60, 0), "fov": [40, 34], "terra": false, "detti": [[0.6, "Marea", "Tappati le orecchie.", 1.8]], "ev": [[2.9, func(): G.regia.anima(at, "urla" if G.pg.libreria().has_animation("urla") else "saluta", 1.0, 0.15)], [3.2, func(): G.suono.fai("s_marea", 6); G.pg.scossa = 0.8]]},
		{"t": 4.6, "da": o - v * 7 + la * 3 + Vector3(0, 2.6, 0), "a": o - v * 9 + la * 4 + Vector3(0, 4.2, 0), "guarda": a + Vector3(0, 9, 0), "fov": [58, 64], "taglio": true, "ev": [[0.0, func(): G.ui.titolo(Testi3.GRIDO, "", 2.2)], [0.1, func(): for k in 4: G.regia.get_tree().create_timer(k * 0.35).timeout.connect(func(): G.mare.urto(o, 90.0, 420.0, 0.7, Color(1.0, 0.72, 0.34), 5.0))], [1.0, func(): G.pg.scossa = 0.8; G.suono.fai("s_marea", 0, 0.8)]]},
		{"t": 5.6, "da": func() -> Vector3: return m.testa.to_global(Vector3(-8, 1, 24)), "a": func() -> Vector3: return m.testa.to_global(Vector3(-5, -1.5, 17)), "guarda": func() -> Vector3: return m.testa.to_global(Vector3(-1.5, -3.2, 7)), "fov": [48, 40], "terra": false, "detti": [[2.6, "La Muta", "…Marea.", 2.6]], "ev": [[0.8, func(): m.create_tween().tween_property(m, "apre", 0.9, 1.0)], [3.4, func(): m.create_tween().tween_property(m, "apre", 0.0, 1.8)]]},
		{"t": 6.0, "da": o + la * 26 - v * 20 + Vector3(0, 12, 0), "a": o + la * 34 - v * 34 + Vector3(0, 24, 0), "guarda": a + Vector3(0, 4, 0), "guarda_a": a + Vector3(0, 14, 0), "fov": [58, 62], "chiude": true, "ev": [[0.0, func(): var tw := m.create_tween(); tw.tween_property(m, "y", -46.0, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN); Fx.emetti(G.magia, {"pos": a + Vector3(0, 6, 0), "una": true, "espl": 0.1, "n": 260, "vita": 5.0, "m": Fx.mat(3, 3.2), "dim": 0.9, "vel": 3.0, "vel2": 12.0, "forma": 14.0, "grav": Vector3(0, 2.2, 0), "turb": 2.0, "aabb": 120.0, "col": [Color.WHITE, Color(0.5, 0.95, 1.0), Color(1.0, 0.85, 0.5, 0)]})], [1.2, func(): G.isole.risveglio(), true], [2.0, func(): G.suono.fai("s_ventus", 2, 0.5)]]}],
		{"musica": "finale3", "cielo": 0.32})
	G.cielo.ora = ora; G.cielo.scorre = sc; me.visible = true

# ---------- finale del Libro Terzo
static func finale_terzo() -> void:
	if not G.regia.si_puo(): return
	# comincia al tramonto in piazza e finisce sotto le stelle: il sole scende mentre le isole si accendono una dopo l'altra
	var P: Dictionary = G.luoghi.P; var f: Vector3 = P.faro; var c: Vector3 = P.piazza; var ora: float = G.cielo.ora; var sc: bool = G.cielo.scorre; G.cielo.scorre = false; G.cielo.ora = 18.12
	var gu := Vector3(-0.10, 0, 1).normalized(); var es := Vector3(1, 0, 0.10).normalized(); var ba := f + Vector3(0, 22.27, 0) + gu * 2.85 + es * 0.45; var pt := f + Vector3(0, 22.27, 0) + gu * 2.75 - es * 0.75
	var me: Node3D = G.regia.attore("marea", ba, rad_to_deg(atan2(gu.x, gu.z)), "fermo2"); var tu: Node3D = G.regia.attore("eroe", pt, rad_to_deg(atan2(gu.x, gu.z)), "fermo")
	for q in [[ba + gu * 1.5 + es * 0.9 + Vector3(0, 1.8, 0), Color(1.0, 0.70, 0.42), 1.7, 5.0], [ba - gu * 0.6 + es * 1.6 + Vector3(0, 2.2, 0), Color(0.55, 0.66, 1.0), 1.0, 6.0], [ba + gu * 1.7 - es * 1.9 + Vector3(0, 1.9, 0), Color(0.80, 0.80, 1.0), 0.8, 5.0]]: var lu := OmniLight3D.new(); lu.light_color = q[1]; lu.light_energy = q[2]; lu.omni_range = q[3]; lu.light_specular = 0.3; G.regia.palco().add_child(lu); lu.global_position = q[0]
	var isole := [[P.cimitero + Vector3(0, 10, 0), Color(0.45, 0.72, 1.0)], [P.ultima + Vector3(0, 14, 0), Color(1.0, 0.84, 0.50)], [P.campanile + Vector3(0, 20, 0), Color(0.40, 0.95, 1.0)], [P.cratere + Vector3(0, 30, 0), Color(1.0, 0.52, 0.22)], [P.tartaruga + Vector3(0, 40, 0), Color(0.45, 1.0, 0.55)]]
	var ac := func(k: int):
		var o: Vector3 = isole[k][0]; var d := o.distance_to(ba); var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(3, 3.4, "", isole[k][1]), d * 0.16); G.regia.palco().add_child(q); q.global_position = o; q.scale = Vector3.ONE * 0.02; q.create_tween().tween_property(q, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var co := Fx.colonna(G.regia.palco(), Color(isole[k][1], 1.0), d * 0.55, d * 0.0055, 1.8); co.global_position = o + Vector3(0, d * 0.275, 0); co.scale = Vector3(0.05, 1, 0.05); co.create_tween().tween_property(co, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); G.suono.fai("s_campana", -4, [0.7, 0.79, 0.89, 1.05, 1.19][k])
	var verso := func(gradi: float, giu: float) -> Vector3: var r := deg_to_rad(gradi); return ba + Vector3(sin(r) * 1500, giu, cos(r) * 1500)
	var te := me.create_tween(); te.tween_property(G.cielo, "ora", 18.42, 14.0); te.tween_property(G.cielo, "ora", 18.75, 8.0); te.tween_property(G.cielo, "ora", 20.6, 14.0)
	await G.regia.gira([
		{"t": 6.0, "da": Vector3(c.x + 16.5, c.y + 3.4, c.z + 18.5), "a": Vector3(c.x + 11.0, c.y + 2.6, c.z + 11.0), "guarda": Vector3(c.x - 2, c.y + 1.8, c.z - 3), "fov": [56, 50], "nero": true, "apre": 1.6},
		{"t": 6.6, "da": ba + es * 3.5 - gu * 0.5 + Vector3(0, 1.95, 0), "a": ba + es * 2.5 - gu * 0.7 + Vector3(0, 1.8, 0), "guarda": ba - es * 6.0 + gu * 5.4 + Vector3(0, 1.0, 0), "fov": [54, 48], "terra": false, "detti": [[1.0, "Marea", "Guarda. Si comincia.", 2.4]], "ev": [[3.8, func(): ac.call(0)]]},
		{"t": 9.0, "da": ba + gu * 5 + Vector3(0, 2, 0), "a": ba + gu * 24 + Vector3(0, 52, 0), "guarda": verso.call(-34.0, 60.0), "guarda_a": verso.call(40.0, -40.0), "fov": [62, 70], "terra": false, "ev": [[1.6, func(): ac.call(1)], [3.1, func(): ac.call(2)], [4.6, func(): ac.call(3)], [6.1, func(): ac.call(4)]], "detti": [[1.2, "", Testi3.FINALE[0], 6.4]]},
		{"t": 6.6, "da": ba - es * 2.6 + gu * 1.20 + Vector3(0, 1.74, 0), "a": ba - es * 2.15 + gu * 0.95 + Vector3(0, 1.70, 0), "guarda": ba - es * 0.20 + gu * 0.12 + Vector3(0, 1.50, 0), "fov": [44, 37], "terra": false, "detti": [[0.6, "Marea", "Marea!", 1.6], [3.0, "", Testi3.FINALE[1], 3.6]], "ev": [[0.0, func(): G.regia.anima(me, "fermo")], [0.6, func(): G.suono.fai("s_marea", -8, 1.1)], [2.8, func(): G.suono.fai("s_tuffo", -4, 0.6)]]},
		{"t": 8.4, "punti": [Vector3(c.x - 40, 20, c.z + 140), Vector3(c.x - 150, 48, c.z + 270), Vector3(c.x - 300, 120, c.z + 410)], "guarda": Vector3(c.x + 60, 18, c.z - 60), "guarda_a": Vector3(c.x + 130, 70, c.z - 150), "fov": [56, 62], "chiude": true}],
		{"nero": true, "resta_nero": true, "musica": "finale3", "cielo": 0.10})
	G.cielo.ora = ora; G.cielo.scorre = sc
