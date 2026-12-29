extends RefCounted
## Effetti riutilizzabili: particelle, fuochi, luci, colonne di luce.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const T := "res://assets/tex/"
static var _c := {}

static func mat(forma: int, energia := 2.0, tex := "", tinta := Color.WHITE) -> ShaderMaterial:
	var k := "e%d_%.1f_%s_%s" % [forma, energia, tex, tinta.to_html()]
	if not _c.has(k):
		var m := ShaderMaterial.new(); m.shader = Mats.sh("effetto"); m.set_shader_parameter("forma", forma); m.set_shader_parameter("energia", energia); m.set_shader_parameter("tinta", tinta)
		if tex != "": m.set_shader_parameter("tex", load(T + tex))
		_c[k] = m
	return _c[k]

static func mat_scintilla(energia := 3.0, stira := 4.0) -> ShaderMaterial:
	## lapilli e faville: si allungano lungo la strada che fanno
	var k := "s%.1f_%.1f" % [energia, stira]
	if not _c.has(k):
		var m := ShaderMaterial.new(); m.shader = Mats.sh("effetto"); m.set_shader_parameter("forma", 0); m.set_shader_parameter("energia", energia); m.set_shader_parameter("stira", stira); _c[k] = m
	return _c[k]

static func mat_fiamma(energia := 1.15, copre := 0.72, vicino := 0.0) -> ShaderMaterial:
	var k := "f%.2f_%.2f_%.1f" % [energia, copre, vicino]
	if not _c.has(k):
		var m := ShaderMaterial.new(); m.shader = Mats.sh("fiamma"); m.set_shader_parameter("energia", energia); m.set_shader_parameter("copre", copre); m.set_shader_parameter("vicino", vicino); m.set_shader_parameter("tex", load(T + "fire.webp")); _c[k] = m
	return _c[k]

static func mat_acqua(energia: float, tinta: Color, taglio: float) -> ShaderMaterial:
	## aloni a pelo d'acqua: taglio > 0 svaniscono prima di toccarla, taglio 0 ci si posano sopra come un riflesso
	var k := "a%.2f_%.2f_%s" % [energia, taglio, tinta.to_html()]
	if not _c.has(k):
		var m := ShaderMaterial.new(); m.shader = Mats.sh("effetto"); m.set_shader_parameter("forma", 0); m.set_shader_parameter("energia", energia); m.set_shader_parameter("tinta", tinta); m.set_shader_parameter("taglio", taglio); m.set_shader_parameter("cartello", taglio > 0.0); _c[k] = m
	return _c[k]

static func mat_fumo(luce := 0.0) -> ShaderMaterial:
	var k := "f%.1f" % luce
	if not _c.has(k):
		var m := ShaderMaterial.new(); m.shader = Mats.sh("fumo"); m.set_shader_parameter("tex", load(T + "smoke.webp")); m.set_shader_parameter("luminoso", luce); _c[k] = m
	return _c[k]

static func quad(m: Material, l := 1.0) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(l, l); q.material = m; return q

static func rampa(cols: Array) -> GradientTexture1D:
	var g := Gradient.new(); var o := PackedFloat32Array(); var c := PackedColorArray()
	for i in cols.size(): o.append(float(i) / maxf(cols.size() - 1, 1)); c.append(cols[i])
	g.offsets = o; g.colors = c; var t := GradientTexture1D.new(); t.gradient = g; t.use_hdr = true; return t

static func curva(p: Array) -> CurveTexture:
	var c := Curve.new(); c.max_value = 4.0
	for i in p.size(): c.add_point(Vector2(float(i) / maxf(p.size() - 1, 1), p[i]))
	var t := CurveTexture.new(); t.curve = c; return t

## Il motore butta il programma di un tipo di particelle appena nessuno lo usa piu', e rifarlo ferma il gioco: di ogni tipo se ne tiene sempre uno da parte
static var _vive := {}
static func prepara(padre: Node) -> void:
	for q in [{}, {"forma": 0.5}, {"box": Vector3.ONE}, {"anello": 0.5}, {"forma": 0.5, "orbita": 0.5}]: for t in [{}, {"turb": 1.0}]: emetti(padre, {"una": true, "n": 2, "vita": 0.3, "dim": 0.02}.merged(q).merged(t))

## Emettitore generico. d: n, vita, m (materiale), dim, vel, vel2, spread, dir, grav, col[], scala[], forma (raggio sfera), box, una (colpo singolo), damp, turb, orbita, loc
static func emetti(padre: Node, d: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = maxi(1, int(d.get("n", 20) * G.opz.get("particelle", 1.0))); p.lifetime = d.get("vita", 1.0); p.one_shot = d.get("una", false); p.explosiveness = d.get("espl", 1.0 if p.one_shot else 0.0); p.local_coords = d.get("loc", false); p.randomness = 0.4; p.fixed_fps = 0; p.interpolate = false
	var m := ParticleProcessMaterial.new(); m.direction = d.get("dir", Vector3.UP); m.spread = d.get("spread", 180.0); m.initial_velocity_min = d.get("vel", 1.0); m.initial_velocity_max = d.get("vel2", m.initial_velocity_min * 1.5); m.gravity = d.get("grav", Vector3.ZERO)
	if d.has("box"): m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = d.box
	elif d.has("anello"): m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING; m.emission_ring_axis = Vector3.UP; m.emission_ring_radius = d.anello; m.emission_ring_inner_radius = d.anello * 0.9; m.emission_ring_height = 0.05
	elif d.get("forma", 0.0) > 0.0: m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = d.forma
	m.color_ramp = rampa(d.get("col", [Color.WHITE, Color(1, 1, 1, 0)])); m.scale_curve = curva(d.get("scala", [0.3, 1.0, 0.6])); m.scale_min = d.get("smin", 0.6); m.scale_max = d.get("smax", 1.25)
	m.angle_min = 0; m.angle_max = 360 if d.get("ruota", true) else 0; m.damping_min = d.get("damp", 0.0); m.damping_max = d.get("damp", 0.0) * 1.4
	if d.get("anim", false): m.anim_speed_min = 1.0; m.anim_speed_max = 1.0
	if d.has("turb"): m.turbulence_enabled = true; m.turbulence_noise_strength = d.turb; m.turbulence_noise_scale = 2.2; m.turbulence_influence_min = 0.1; m.turbulence_influence_max = 0.3
	if d.has("orbita"): m.orbit_velocity_min = d.orbita; m.orbit_velocity_max = d.orbita * 1.4
	if d.has("radiale"): m.radial_accel_min = d.radiale; m.radial_accel_max = d.radiale
	var tipo := "%d %s %s" % [m.emission_shape, m.turbulence_enabled, d.has("orbita")]; if not _vive.has(tipo): _vive[tipo] = m
	p.process_material = m; p.draw_pass_1 = quad(d.get("m", mat(0)), d.get("dim", 0.2)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if d.get("lungo", false): p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY; m.angle_min = 0.0; m.angle_max = 0.0
	var r: float = d.get("aabb", 6.0); p.visibility_aabb = AABB(Vector3(-r, -r, -r), Vector3(r, r, r) * 2); p.visibility_range_end = d.get("vis", 160.0)
	if d.has("pos"): p.position = d.pos
	if d.get("prima", 0.0) > 0: p.preprocess = d.prima
	padre.add_child(p); p.emitting = true
	if p.one_shot: p.finished.connect(p.queue_free); p.create_tween().tween_callback(p.queue_free).set_delay(p.lifetime * 2.2 + 0.5)
	return p

static func fuoco(padre: Node3D, pos: Vector3, s := 1.0, luce := true, col := Color(1.0, 0.55, 0.2)) -> Node3D:
	var n := Node3D.new(); n.position = pos; padre.add_child(n)
	var w := clampf(col.r - col.b, 0.0, 1.0); var cf := Color(col.r, col.g * lerpf(1.0, 0.62, w), col.b * lerpf(1.0, 0.25, w))      # la fiamma e' piu' carica della luce che fa
	emetti(n, {"n": 18, "vita": 0.9, "m": mat_fiamma(1.2, 0.66), "dim": 1.32 * s, "vel": 0.35 * s, "spread": 12, "grav": Vector3(0, 0.6 * s, 0), "col": [Color(cf, 0.0), Color(cf, 0.95), Color(cf.r * 0.7, cf.g * 0.4, cf.b * 0.5, 0.0)], "scala": [0.6, 1.0, 0.7], "forma": 0.12 * s, "anim": true, "ruota": false, "loc": true, "prima": 1.0, "vis": 130, "pos": Vector3(0, 0.35 * s, 0)})
	emetti(n, {"n": 9, "vita": 1.8, "m": mat(3, 4.0), "dim": 0.05, "vel": 0.7 * s, "vel2": 1.6 * s, "spread": 22, "grav": Vector3(0, 0.5, 0), "col": [Color(1, 0.7, 0.3, 1), Color(1, 0.35, 0.1, 0)], "forma": 0.18 * s, "turb": 1.2, "vis": 45, "pos": Vector3(0, 0.3 * s, 0)})
	if s > 0.75: emetti(n, {"n": 7, "vita": 3.4, "m": mat_fumo(), "dim": 1.5 * s, "vel": 0.7, "spread": 10, "grav": Vector3(0.25, 0.25, 0), "col": [Color(0.16, 0.15, 0.15, 0), Color(0.2, 0.19, 0.19, 0.20), Color(0.3, 0.3, 0.3, 0)], "scala": [0.5, 1.0, 1.7], "anim": true, "prima": 3.0, "vis": 90, "pos": Vector3(0, 1.0 * s, 0)})
	if luce and G.luoghi: G.luoghi.luce(n, Vector3(0, 0.8 * s, 0), Color(1.0, 0.58, 0.26), 2.6 * s, 9.0 * s, true, true)
	return n

static func lampo_luce(padre: Node, pos: Vector3, c: Color, e: float, r: float, t: float) -> void:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e * (0.35 if bool(G.opz.get("lampi", false)) else 1.0); l.omni_range = r; l.position = pos; l.shadow_enabled = false; padre.add_child(l)
	var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, t).set_ease(Tween.EASE_OUT); tw.tween_callback(l.queue_free)

static func colonna(padre: Node3D, c: Color, h := 60.0, r := 0.9, forza := 1.0) -> MeshInstance3D:
	var m := CylinderMesh.new(); m.top_radius = r; m.bottom_radius = r; m.height = h; m.cap_top = false; m.cap_bottom = false; m.radial_segments = 20; m.rings = 1
	var t := ShaderMaterial.new(); t.shader = Mats.sh("energia"); t.set_shader_parameter("colore", c); t.set_shader_parameter("rumore", load(T + "rumore.png")); t.set_shader_parameter("tipo", 0); t.set_shader_parameter("forza", forza); m.material = t
	var i := MeshInstance3D.new(); i.mesh = m; i.position.y = h * 0.5; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; padre.add_child(i); return i

static func cerchio(padre: Node3D, c: Color, r := 1.5) -> MeshInstance3D:
	var q := PlaneMesh.new(); q.size = Vector2(r * 2, r * 2); var t := ShaderMaterial.new(); t.shader = Mats.sh("energia"); t.set_shader_parameter("colore", c); t.set_shader_parameter("rumore", load(T + "rumore.png")); t.set_shader_parameter("tipo", 2); t.set_shader_parameter("runa", load(T + "rune.webp")); t.set_shader_parameter("forza", 1.6); q.material = t
	var i := MeshInstance3D.new(); i.mesh = q; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; padre.add_child(i); return i

static func vortice(padre: Node3D, c: Color, r := 6.0) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(r * 2, r * 2); var t := ShaderMaterial.new(); t.shader = Mats.sh("energia"); t.set_shader_parameter("colore", c); t.set_shader_parameter("rumore", load(T + "rumore.png")); t.set_shader_parameter("tipo", 3); t.set_shader_parameter("forza", 1.5); q.material = t
	var i := MeshInstance3D.new(); i.mesh = q; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; padre.add_child(i); return i

static func spruzzo(padre: Node, p: Vector3, s := 1.0, dir := Vector3.UP, vis := 260.0) -> void:
	## acqua sollevata: sbuffi che si aprono e ricadono, gocce, e la schiuma che corre via alla base
	var c := Color(0.86, 0.94, 1.0); var g := Vector3(0, -4.4 * s, 0)
	emetti(padre, {"pos": p, "una": true, "espl": 0.8, "n": 16, "vita": 1.15 + 0.32 * s, "m": mat_fumo(0.10), "dim": 1.55 * s, "vel": 2.8 * s, "vel2": 7.2 * s, "dir": dir, "spread": 19, "grav": g, "forma": 0.9 * s, "aabb": 14.0 * s, "vis": vis, "col": [Color(c, 0.0), Color(c, 0.85), Color(c, 0.0)], "scala": [0.35, 1.0, 1.9], "anim": true})
	emetti(padre, {"pos": p, "una": true, "espl": 0.9, "n": 44, "vita": 1.05 + 0.30 * s, "m": mat(0, 1.0), "dim": 0.13 + 0.07 * s, "vel": 3.6 * s, "vel2": 9.0 * s, "dir": dir, "spread": 32, "grav": g * 1.35, "forma": 0.7 * s, "aabb": 16.0 * s, "vis": vis * 0.5, "col": [Color(c, 0.9), Color(c, 0.55), Color(c, 0)]})
	emetti(padre, {"pos": p + Vector3(0, 0.15 * s, 0), "una": true, "espl": 0.9, "n": 12, "vita": 1.3 + 0.25 * s, "m": mat_fumo(0.08), "dim": 1.25 * s, "vel": 1.6 * s, "vel2": 3.2 * s, "dir": Vector3(0, 0.12, 0), "spread": 180, "damp": 1.4 * s, "grav": Vector3(0, -0.5 * s, 0), "forma": 0.8 * s, "aabb": 12.0 * s, "vis": vis, "col": [Color(c, 0.0), Color(c, 0.55), Color(c, 0.0)], "scala": [0.5, 1.0, 1.6], "anim": true})

static func scoppio(padre: Node, pos: Vector3, c: Color, s := 1.0) -> void:
	emetti(padre, {"pos": pos, "una": true, "n": 40, "vita": 0.8, "m": mat(3, 2.6), "dim": 0.14 * s, "vel": 2.5 * s, "vel2": 6.5 * s, "damp": 5.0, "col": [c.lightened(0.5), c, Color(c.r, c.g, c.b, 0)], "scala": [1.0, 0.7, 0.0]})
	emetti(padre, {"pos": pos, "una": true, "n": 1, "vita": 0.45, "m": mat(1, 1.5), "dim": 3.4 * s, "vel": 0.0, "vel2": 0.01, "col": [c, Color(c.r, c.g, c.b, 0)], "scala": [0.1, 0.9, 1.3], "smin": 1.0, "smax": 1.0})
	lampo_luce(padre, pos, c, 5.0 * s, 9.0 * s, 0.5)

static func magia_aria(padre: Node3D, c: Color, r := 0.8, n := 22) -> GPUParticles3D:
	return emetti(padre, {"n": n, "vita": 2.6, "m": mat(3, 3.0), "dim": 0.07, "vel": 0.15, "vel2": 0.45, "grav": Vector3(0, 0.25, 0), "forma": r, "turb": 0.7, "col": [Color(c.r, c.g, c.b, 0), Color(c.r, c.g, c.b, 1), Color(c.r, c.g, c.b, 0)], "prima": 2.0, "vis": 80})
