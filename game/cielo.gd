extends Node3D
## Cielo, ora del giorno, tempo atmosferico, luce e nebbia.
const Saetta = preload("res://game/saetta.gd")
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
var ora := 7.0
var scorre := true
const MIN_GIORNO := 26.0           # minuti reali per un giorno
var tempesta := 0.0
var tempesta_mira := 0.0
var copertura := 0.42
var cielo_scena := -1.0            # una scena filmata puo' volere il suo cielo: quante nuvole (-1: quelle che ci sono)
var aurora := 0.0
var nebbia_extra := 0.0
var nebbia_mira := 0.0
var sotto := false                # camera sott'acqua
var limpido := 0.0                # quanto si vede lontano sott'acqua
var fosco := 0.0                  # 1: l'alba non colora niente (la notte della tempesta)
var luce: DirectionalLight3D
var amb: WorldEnvironment
var env: Environment
var sky_m: ShaderMaterial
var pioggia: GPUParticles3D
var neve: GPUParticles3D
var _t := 0.0
var _agg := 0.0
var lampo := 0.0
var _prox := 6.0
var notte := 0.0
var dir := Vector3.UP
var vento := Vector2(0.8, 0.6)
var forza_vento := 1.0
var interno := 0.0
var scena: DirectionalLight3D      # negli interni: una luce morbida che tocca solo persone e oggetti, non i muri gia' cotti
var _scuola := {}                  # stanza della scuola: luce ambiente propria, niente cielo
func scuola(si: bool, d: Dictionary) -> void:
	_scuola = d if si else {}; scena.visible = si; if si: scena.light_color = d.get("luce", Color(1.0, 0.86, 0.70)); scena.light_energy = d.get("le", 0.85)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if si else Environment.REFLECTION_SOURCE_SKY; env.background_mode = Environment.BG_COLOR if si else Environment.BG_SKY; env.background_color = Color(0.004, 0.004, 0.008)

func _ready() -> void:
	scena = DirectionalLight3D.new(); scena.shadow_enabled = false; scena.light_cull_mask = 0xFFBFF; scena.visible = false; scena.light_specular = 0.3; scena.rotation_degrees = Vector3(-52, 38, 0); scena.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(scena)
	luce = DirectionalLight3D.new(); luce.shadow_enabled = true; luce.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; luce.directional_shadow_max_distance = 260; luce.directional_shadow_split_1 = 0.045; luce.directional_shadow_split_2 = 0.14; luce.directional_shadow_split_3 = 0.38
	luce.directional_shadow_blend_splits = true; luce.directional_shadow_fade_start = 0.8; luce.shadow_normal_bias = 1.4; luce.shadow_bias = 0.05; luce.light_angular_distance = 0.6; luce.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(luce)
	env = Environment.new(); amb = WorldEnvironment.new(); amb.environment = env; add_child(amb)
	if RenderingServer.get_rendering_device(): var co := Compositor.new(); co.compositor_effects = [load("res://game/igiene.gd").new()]; amb.compositor = co
	sky_m = ShaderMaterial.new(); sky_m.shader = Mats.sh("cielo"); sky_m.set_shader_parameter("rumore", load("res://assets/tex/rumore.png"))
	var s := Sky.new(); s.sky_material = sky_m; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.0; env.tonemap_white = 6.0
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.05; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 1.8; env.ssao_power = 1.6; env.ssao_light_affect = 0.12
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_aerial_perspective = 0.55; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.18
	env.adjustment_enabled = true; env.adjustment_saturation = 1.10; env.adjustment_contrast = 1.03; env.ambient_light_color = Color(0.62, 0.60, 0.55); env.ambient_light_sky_contribution = 0.72
	pioggia = _gocce(3200, Vector3(22, 1, 22), 1.0, Vector3(0.012, 0.55, 1), Color(0.75, 0.85, 0.95, 0.30), 21.0, 0.0)
	neve = _gocce(1800, Vector3(20, 1, 20), 6.0, Vector3(0.035, 0.035, 1), Color(1, 1, 1, 0.85), 2.4, 1.2)

func _gocce(n: int, ex: Vector3, vita: float, dim: Vector3, c: Color, vel: float, turb: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = vita; p.preprocess = vita; p.local_coords = false; p.emitting = false; p.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = ex; m.direction = Vector3(0.12, -1, 0.08); m.spread = 2 if turb == 0 else 25; m.initial_velocity_min = vel; m.initial_velocity_max = vel * 1.25; m.gravity = Vector3.ZERO
	if turb > 0: m.turbulence_enabled = true; m.turbulence_noise_strength = turb; m.turbulence_noise_scale = 3.0
	p.process_material = m; var q := QuadMesh.new(); q.size = Vector2(dim.x, dim.y); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = c; mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if turb == 0 else BaseMaterial3D.BILLBOARD_ENABLED; mt.disable_receive_shadows = true; mt.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; mt.distance_fade_min_distance = 1.2; mt.distance_fade_max_distance = 5.0; q.material = mt; p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); return p

func _process(dt: float) -> void:
	_t += dt
	if scorre: ora = fposmod(ora + dt / (MIN_GIORNO * 60.0) * 24.0, 24.0)
	if cielo_scena >= 0.0: copertura = cielo_scena; tempesta = 0.0; tempesta_mira = 0.0
	tempesta = G.segui(tempesta, tempesta_mira, 0.4, dt); nebbia_extra = G.segui(nebbia_extra, nebbia_mira, 0.5, dt)
	var a := (ora - 6.0) / 12.0 * PI; dir = Vector3(cos(a) * 0.86, sin(a), 0.38 + 0.12 * cos(a)).normalized(); var s := dir.y
	var luna := Vector3(-dir.x, maxf(-dir.y, 0.0) * 0.8 + 0.28, -dir.z * 0.8).normalized()
	notte = 1.0 - smoothstep(-0.12, 0.12, s)
	var giorno := s > -0.02; var d := dir if giorno else luna
	d.y = maxf(d.y, 0.09); d = d.normalized(); luce.look_at_from_position(Vector3.ZERO, -d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)
	var tr := exp(-pow(s * 5.2 - 0.12, 2.0)) * (1.0 - fosco); var cs := Color(1.0, 0.94, 0.84).lerp(Color(1.0, 0.56, 0.27), tr)
	var e := smoothstep(-0.02, 0.24, s) * 1.9
	if not giorno: cs = Color(0.50, 0.63, 0.95); e = smoothstep(0.02, 0.2, -s) * 0.46
	e *= lerpf(1.0, 0.16, tempesta)
	lampo = maxf(lampo - dt * 5.0, 0.0); if bool(G.opz.get("lampi", false)): lampo = minf(lampo, 0.12)
	if tempesta > 0.55:
		_prox -= dt
		if _prox <= 0.0:
			_prox = randf_range(5.0, 15.0); fulmine()
	luce.light_color = cs.lerp(Color(0.8, 0.88, 1.0), clampf(lampo, 0, 1)); luce.light_energy = e + lampo * 2.2
	env.ambient_light_energy = lerpf(0.72, 1.35, notte) * lerpf(1.0, 0.92, tempesta) * lerpf(1.0, 0.95, interno) + lampo * 0.8; env.ambient_light_color = Color.WHITE.lerp(Color(0.17, 0.23, 0.40), notte).lerp(Color(1.0, 0.80, 0.58), interno); env.ambient_light_sky_contribution = lerpf(1.0, 0.45, notte) * (1.0 - interno * 0.75); env.background_energy_multiplier = 1.0 + lampo * 0.6
	_agg -= dt
	if _agg <= 0.0:
		_agg = 0.12
		for q in [["dir_sole", dir], ["dir_luna", luna], ["copertura", copertura], ["tempesta", tempesta], ["t", _t], ["aurora", aurora], ["fosco", fosco]]: sky_m.set_shader_parameter(q[0], q[1])
	var gi := smoothstep(-0.12, 0.22, s); var fc := Color(0.022, 0.034, 0.062).lerp(Color(0.56, 0.71, 0.84), gi).lerp(Color(0.88, 0.55, 0.40), tr * 0.6).lerp(Color(0.02, 0.026, 0.034).lerp(Color(0.33, 0.38, 0.42), gi), tempesta * 0.9)
	var fd := lerpf(0.00020, 0.0026, tempesta) + nebbia_extra * 0.014
	if sotto: fc = Color(0.012, 0.15, 0.19).lerp(Color(0.020, 0.25, 0.31), limpido) * lerpf(1.0, 0.12 + limpido * 0.16, notte); fd = lerpf(0.075, 0.018, limpido)
	env.fog_light_color = fc; env.fog_light_energy = 1.0; env.fog_density = fd; env.fog_aerial_perspective = 0.0 if sotto else 0.55; env.fog_sun_scatter = 0.0 if sotto else 0.18; _acqua_viva(sotto); env.fog_sky_affect = 1.0 if sotto else clampf(nebbia_extra * 0.6 + tempesta * 0.25, 0.0, 0.8)
	if not _scuola.is_empty():
		var cu: bool = _scuola.y < -50.0; env.ambient_light_color = _scuola.amb; env.ambient_light_energy = _scuola.e; env.ambient_light_sky_contribution = 0.0; env.fog_density = 0.012 if cu else 0.0; env.fog_light_color = Color(0.03, 0.05, 0.13) if cu else Color.BLACK; env.fog_sky_affect = 0.0; env.volumetric_fog_density = 0.0
	env.fog_height = 6.0; env.fog_height_density = 0.0 if sotto or not _scuola.is_empty() else 0.0035 * (0.4 + tr + nebbia_extra * 3.0)
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = 0.0 if sotto or not _scuola.is_empty() else 0.0035 + 0.006 * tr + tempesta * 0.006 + nebbia_extra * 0.02; env.volumetric_fog_albedo = fc.lightened(0.3)
	var bagn := smoothstep(0.35, 0.8, tempesta)
	var fv := forza_vento * lerpf(1.0, 2.3, tempesta)
	RenderingServer.global_shader_parameter_set("vento", Vector4(vento.x, vento.y, fv, 0)); RenderingServer.global_shader_parameter_set("notte", notte); RenderingServer.global_shader_parameter_set("bagnato", bagn); RenderingServer.global_shader_parameter_set("sole", d); RenderingServer.global_shader_parameter_set("colore_sole", cs)

var _sub: Node3D
func _acqua_viva(v: bool) -> void:
	## i raggi e il pulviscolo: esistono solo finche' si e' sotto
	if _sub == null:
		if not v: return
		_sub = Node3D.new(); add_child(_sub)
		for q in [["raggi", 40], ["pulviscolo", 460]]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); mm.instance_count = q[1]
			for k in int(q[1]): mm.set_instance_transform(k, Transform3D.IDENTITY); mm.set_instance_custom_data(k, Color(randf(), randf(), randf(), randf()))
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % q[0]); m.render_priority = 9; var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-6000, -300, -6000), Vector3(12000, 600, 12000)); i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _sub.add_child(i)
	_sub.visible = v; if v: for i in _sub.get_children(): i.material_override.set_shader_parameter("forza", 0.55 + 0.45 * limpido)

func meteo(o: Vector3, freddo: float) -> void:
	pioggia.position = o + Vector3(-1, 11, -1); neve.position = o + Vector3(0, 9, 0)
	pioggia.emitting = tempesta > 0.46 and freddo < 0.4 and interno < 0.5 and not sotto; pioggia.amount_ratio = clampf((tempesta - 0.42) * 1.9, 0.04, 1.0)
	neve.emitting = freddo > 0.35 and interno < 0.5; neve.amount_ratio = clampf(freddo, 0.1, 1.0)

func fulmine() -> void:
	lampo = randf_range(0.7, 1.3); var rit := randf_range(0.3, 2.2)
	if interno < 0.5 and not sotto and G.mondo and G.pg and randf() < 0.55:
		# una volta su due si vede anche la saetta, lontana: il tuono arriva dopo, quanto la distanza vuole
		var o: Vector3 = G.pg.cam.global_position if G.vista == Vector3.INF else G.vista; var g := randf() * TAU; var d := randf_range(420.0, 800.0); var b := Vector3(o.x + cos(g) * d, 0, o.z + sin(g) * d); b.y = maxf(G.alt(b.x, b.z), 0.0); rit = d / 340.0
		Saetta.colpo(self, b + Vector3(randf_range(-70, 70), randf_range(250, 340), randf_range(-70, 70)), b, Color(0.56, 0.66, 1.0), {"larga": 1.5, "rami": 12, "amp": 0.085, "nasce": 0.2, "dura": 0.5, "energia": 4.6, "minimo": 0.0062})
	if G.suono: G.suono.tuono(rit)

func qualita(q: int) -> void:
	env.ssao_enabled = q >= 1; env.volumetric_fog_enabled = q >= 3; env.volumetric_fog_length = 90; env.volumetric_fog_gi_inject = 0.0; env.volumetric_fog_ambient_inject = 0.35; env.volumetric_fog_sky_affect = 0.0; env.volumetric_fog_anisotropy = 0.5
	env.ssil_enabled = q >= 3; env.ssil_intensity = 0.7
	luce.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luce.directional_shadow_max_distance = [90, 150, 230, 320][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][q], q < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([0, 1, 2, 3][q])
