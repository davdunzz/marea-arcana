extends Node3D
## Cielo, ora del giorno, tempo atmosferico, luce e nebbia.
const Saetta = preload("res://game/saetta.gd")
const G = preload("res://game/g.gd")
const Banco = preload("res://game/banco.gd")
const Mats = preload("res://game/mats.gd")
const Colore = preload("res://game/colore.gd")
const POTENZA := 2.5               # il sole prima di entrare nell'aria: la stessa cifra dello shader del cielo
# la stessa aria dello shader, per la luce del sole e il colore della foschia
const BR := Vector3(5.802e-6, 13.558e-6, 33.1e-6); const BO := Vector3(0.650e-6, 1.881e-6, 0.085e-6); const RT := 6371e3
static func _chap(x: float, c: float) -> float:
	var k := sqrt(1.5707963 * x); if c >= 0.0: return k / ((k - 1.0) * c + 1.0)
	var x0 := sqrt(maxf(1.0 - c * c, 0.0)) * x; return 2.0 * sqrt(1.5707963 * x0) * exp(minf(x - x0, 60.0)) - k / ((k - 1.0) * -c + 1.0)
static func _passa(h: float, c: float, q := 1.0) -> Vector3:
	var r := exp(-h / 8000.0) * 8000.0 * _chap((RT + h) / 8000.0, c); var m := exp(-h / 1200.0) * 1200.0 * _chap((RT + h) / 1200.0, c); var o := 15000.0 * minf(1.0 / maxf(c + 0.06, 0.05), 12.0)
	var v := (BR * r + Vector3.ONE * 8.25e-6 * m + BO * o) * q; return Vector3(exp(-v.x), exp(-v.y), exp(-v.z))
static func aria(d: Vector3, s: Vector3) -> Vector3:
	var b := RT * d.y; var tm := -b + sqrt(b * b + 2.0 * RT * 1e5 + 1e10); var mu := d.dot(s); var pr := 0.0596831 * (1.0 + mu * mu); var pm := 0.1193662 * (0.3916 * (1.0 + mu * mu)) / (2.6084 * pow(maxf(1.6084 - 1.56 * mu, 1e-4), 1.5))
	var l := Vector3.ZERO; var od := Vector3.ZERO; var t0 := 0.0
	for i in 8:
		var f := (i + 1) / 8.0; var t1 := tm * f * f * f; var dt := t1 - t0; var tt := (t0 + t1) * 0.5; t0 = t1; var h := maxf(sqrt(RT * RT + tt * tt + 2.0 * RT * tt * d.y) - RT, 0.0)
		var r := exp(-h / 8000.0) * dt; var m := exp(-h / 1200.0) * dt; var e := BR * r + Vector3.ONE * 8.25e-6 * m + BO * maxf(0.0, 1.0 - absf(h - 25000.0) / 15000.0) * dt; od += e * 0.5
		var cs := (RT * s.y + tt * mu) / (RT + h); var tv := Vector3(exp(-od.x), exp(-od.y), exp(-od.z)); var a := _passa(h, cs) * (BR * r * pr + Vector3.ONE * 7.5e-6 * m * pm) + _passa(h, maxf(cs, 0.02), 0.32) * smoothstep(-0.20, 0.10, cs) * (BR * r + Vector3.ONE * 7.5e-6 * m) * 0.0302
		l += tv * a; od += e * 0.5
	return l * POTENZA * PI
var ora := 7.0
var scorre := true
var fretta := 1.0                  # seduti su una panca il tempo corre
var fretta_mira := 1.0
var fretta_amici := 1.0            # un amico e' seduto ad aspettare: chi ospita fa correre il tempo per tutti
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
var colore: Colore                 # l'aspetto dell'immagine finita, che cambia con l'ora e col posto
var sky_m: ShaderMaterial
var pioggia: GPUParticles3D
var neve: GPUParticles3D
var _t := 0.0
var _agg := 0.0
var lampo := 0.0
var _prox := 6.0
var lumi := 0.0                    # quanti lampioni ci sono attorno: di notte in paese l'aria si vede
var gufo := 0.0                    # occhi di gufo: il buio si apre
var notte := 0.0
var dir := Vector3.UP
var vento := Vector2(0.8, 0.6)
var forza_vento := 1.0
var interno := 0.0
var scena: DirectionalLight3D      # negli interni: una luce morbida che tocca solo persone e oggetti, non i muri gia' cotti
var _scuola := {}                  # stanza della scuola: luce ambiente propria, niente cielo
var amb_scuola := Color(0, 0, 0, 0)   # la luce della stanza dove sta chi gioca, letta dalle sonde (a 0: non ci sono)
func scuola(si: bool, d: Dictionary) -> void:
	_scuola = d if si else {}; scena.visible = si; if si: scena.light_color = d.get("luce", Color(1.0, 0.86, 0.70)); scena.light_energy = d.get("le", 0.85)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if si else Environment.REFLECTION_SOURCE_SKY; env.background_mode = Environment.BG_COLOR if si else Environment.BG_SKY; env.background_color = Color(0.004, 0.004, 0.008)

func _ready() -> void:
	scena = DirectionalLight3D.new(); scena.shadow_enabled = false; scena.light_cull_mask = 0xFFBFF; scena.visible = false; scena.light_specular = 0.3; scena.rotation_degrees = Vector3(-52, 38, 0); scena.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(scena)
	luce = DirectionalLight3D.new(); luce.shadow_enabled = true; luce.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; luce.directional_shadow_max_distance = 260; luce.directional_shadow_split_1 = 0.045; luce.directional_shadow_split_2 = 0.14; luce.directional_shadow_split_3 = 0.38
	luce.directional_shadow_blend_splits = true; luce.directional_shadow_fade_start = 0.8; luce.shadow_normal_bias = 1.4; luce.shadow_bias = 0.05; luce.light_angular_distance = 0.6; luce.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; luce.layers = 1 << 18; add_child(luce)      # strato suo: lo specchio dell'acqua non la guarda (game/riflesso.gd)
	env = Environment.new(); amb = WorldEnvironment.new(); amb.environment = env; add_child(amb)
	if RenderingServer.get_rendering_device(): var co := Compositor.new(); co.compositor_effects = [load("res://game/igiene.gd").new()]; amb.compositor = co
	sky_m = ShaderMaterial.new(); sky_m.shader = Mats.sh("cielo"); sky_m.set_shader_parameter("rumore", load("res://assets/tex/rumore.png")); sky_m.set_shader_parameter("potenza", POTENZA); sky_m.set_shader_parameter("luna", load("res://assets/tex/luna.webp"))
	var s := Sky.new(); s.sky_material = sky_m; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.16; env.tonemap_agx_white = 12.0; env.tonemap_agx_contrast = 1.34
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.05; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 1.8; env.ssao_power = 1.6; env.ssao_light_affect = 0.12
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_aerial_perspective = 0.55; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.18
	env.adjustment_enabled = true; env.adjustment_saturation = 1.14; env.adjustment_contrast = 1.02; env.ambient_light_color = Color(0.62, 0.60, 0.55); env.ambient_light_sky_contribution = 0.72
	colore = Colore.new(env)
	pioggia = _gocce(3200, Vector3(22, 1, 22), 1.0, Vector3(0.012, 0.55, 1), Color(0.75, 0.85, 0.95, 0.30), 21.0, 0.0)
	neve = _gocce(1800, Vector3(20, 1, 20), 6.0, Vector3(0.035, 0.035, 1), Color(1, 1, 1, 0.85), 2.4, 1.2)

var _fo_s := Vector3.ZERO; var _fo := Color.BLACK
func _foschia(gi: float) -> Color:
	## la foschia lontana ha il colore dell'orizzonte: si ricalcola solo quando il sole si e' mosso
	if _fo_s.distance_squared_to(dir) > 1e-6:
		_fo_s = dir; var v := Vector3.ZERO; for a in 4: v += aria(Vector3(cos(a * PI * 0.5 + 0.7), 0.045, sin(a * PI * 0.5 + 0.7)).normalized(), dir) * 0.25
		_fo = Color(v.x, v.y, v.z)
	var n := Color(0.022, 0.034, 0.062); return (_fo * lerpf(0.92, 1.0, gi) + n * (1.0 - gi)).linear_to_srgb()

func _gocce(n: int, ex: Vector3, vita: float, dim: Vector3, c: Color, vel: float, turb: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = vita; p.preprocess = vita; p.local_coords = false; p.emitting = false; p.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = ex; m.direction = Vector3(0.12, -1, 0.08); m.spread = 2 if turb == 0 else 25; m.initial_velocity_min = vel; m.initial_velocity_max = vel * 1.25; m.gravity = Vector3.ZERO
	if turb > 0: m.turbulence_enabled = true; m.turbulence_noise_strength = turb; m.turbulence_noise_scale = 3.0
	p.process_material = m; var q := QuadMesh.new(); q.size = Vector2(dim.x, dim.y); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = c; mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if turb == 0 else BaseMaterial3D.BILLBOARD_ENABLED; mt.disable_receive_shadows = true; mt.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; mt.distance_fade_min_distance = 1.2; mt.distance_fade_max_distance = 5.0; q.material = mt; p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); return p

func _process(dt: float) -> void:
	_t += dt
	fretta = G.segui(fretta, fretta_mira, 1.4 if fretta_mira > fretta else 6.0, dt)
	if scorre: var prima := ora; ora = fposmod(ora + dt * maxf(fretta, fretta_amici) / (MIN_GIORNO * 60.0) * 24.0, 24.0); if ora < prima - 12.0: G.dati["giorni"] = int(G.dati.get("giorni", 0)) + 1
	if cielo_scena >= 0.0: copertura = cielo_scena; tempesta = 0.0; tempesta_mira = 0.0
	tempesta = G.segui(tempesta, tempesta_mira, 0.4, dt); nebbia_extra = G.segui(nebbia_extra, nebbia_mira, 0.5, dt)
	var a := (ora - 6.0) / 12.0 * PI; dir = Vector3(cos(a) * 0.86, sin(a), 0.38 + 0.12 * cos(a)).normalized(); var s := dir.y
	var luna := Vector3(-dir.x, maxf(-dir.y, 0.0) * 0.8 + 0.28, -dir.z * 0.8).normalized()
	notte = 1.0 - smoothstep(-0.12, 0.12, s)
	var giorno := s > -0.02; var d := dir if giorno else luna
	d.y = maxf(d.y, 0.09); d = d.normalized(); luce.look_at_from_position(Vector3.ZERO, -d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)
	var tr := exp(-pow(s * 5.2 - 0.12, 2.0)) * (1.0 - fosco); var fi := _passa(60.0, maxf(s, -0.012)) * POTENZA * smoothstep(-0.035, 0.03, s); fi = fi.lerp(Vector3.ONE * (fi.x + fi.y + fi.z) / 3.0, fosco * 0.7)
	var e := maxf(fi.x, maxf(fi.y, fi.z)); var cs := Color(fi.x / maxf(e, 1e-4), fi.y / maxf(e, 1e-4), fi.z / maxf(e, 1e-4)).linear_to_srgb()
	if not giorno: cs = Color(0.50, 0.63, 0.95); e = smoothstep(0.02, 0.2, -s) * 0.62
	e *= lerpf(1.0, 0.16, tempesta) * lerpf(1.0, 0.72, smoothstep(0.55, 0.85, copertura))
	lampo = maxf(lampo - dt * 5.0, 0.0); if bool(G.opz.get("lampi", false)): lampo = minf(lampo, 0.12)
	if tempesta > 0.55:
		_prox -= dt
		if _prox <= 0.0:
			_prox = randf_range(5.0, 15.0); fulmine()
	luce.light_color = cs.lerp(Color(0.8, 0.88, 1.0), clampf(lampo, 0, 1)); luce.light_energy = e + lampo * 2.2; luce.light_specular = lerpf(1.0, 0.25, notte); env.glow_hdr_luminance_cap = lerpf(12.0, 4.5, notte)      # la luna sulle onde: un luccichio, non una macchia
	var cre := exp(-pow((s + 0.03) / 0.10, 2.0)); env.ambient_light_energy = lerpf(0.72, 1.35, notte) * (1.0 + 1.1 * cre) * lerpf(1.0, 0.92, tempesta) * lerpf(1.0, 0.95, interno) + lampo * 0.8 + gufo * notte * 2.6; env.ambient_light_color = Color.WHITE.lerp(Color(0.20, 0.27, 0.46).lerp(Color(0.50, 0.56, 0.44), gufo), notte).lerp(Color(1.0, 0.80, 0.58), interno); env.ambient_light_sky_contribution = lerpf(1.0, 0.45, notte) * (1.0 - interno * 0.75); env.background_energy_multiplier = 1.0 + lampo * 0.6
	_agg -= dt
	if _agg <= 0.0:
		_agg = 0.12
		for q in [["dir_sole", dir], ["dir_luna", luna], ["copertura", copertura], ["tempesta", tempesta], ["t", _t + 900.0], ["aurora", aurora], ["fosco", fosco]]: sky_m.set_shader_parameter(q[0], q[1])
	_nubi_passo(luna)
	var gi := smoothstep(-0.12, 0.22, s); var fc := _foschia(gi).lerp(Color(0.02, 0.026, 0.034).lerp(Color(0.33, 0.38, 0.42), gi), tempesta * 0.9)
	var fd := lerpf(0.00020, 0.0026, tempesta) + nebbia_extra * 0.014
	if sotto: fc = Color(0.012, 0.15, 0.19).lerp(Color(0.020, 0.25, 0.31), limpido) * lerpf(1.0, 0.12 + limpido * 0.16, notte); fd = lerpf(0.075, 0.018, limpido)
	env.fog_light_color = fc; env.fog_light_energy = 1.0; env.fog_density = fd; env.fog_aerial_perspective = 0.0 if sotto else 0.55; env.fog_sun_scatter = 0.0 if sotto else 0.18; _acqua_viva(sotto); env.fog_sky_affect = 1.0 if sotto else clampf(nebbia_extra * 0.6 + tempesta * 0.25, 0.0, 0.8)
	if not _scuola.is_empty():
		var cu: bool = _scuola.y < -50.0; env.ambient_light_color = _scuola.amb; env.ambient_light_energy = _scuola.e; if amb_scuola.a > 0.5: env.ambient_light_color = Color(minf(amb_scuola.r, 1.0), minf(amb_scuola.g, 1.0), minf(amb_scuola.b, 1.0)).linear_to_srgb(); env.ambient_light_energy = 1.0
		env.ambient_light_sky_contribution = 0.0; env.fog_density = 0.012 if cu else 0.0; env.fog_light_color = Color(0.03, 0.05, 0.13) if cu else Color.BLACK; env.fog_sky_affect = 0.0; env.volumetric_fog_density = 0.0
	env.fog_height = 6.0; env.fog_height_density = 0.0 if sotto or not _scuola.is_empty() else 0.0035 * (0.4 + tr + nebbia_extra * 3.0)
	if _volume:      # in pieno giorno non si vedrebbe: si accende all'alba, al tramonto, col brutto tempo e in palude
		var den := 0.0 if sotto or not _scuola.is_empty() else 0.0006 + 0.0042 * tr + tempesta * 0.005 + nebbia_extra * 0.02 + lumi * notte * (1.0 - interno) * 0.0046 * (1.0 - tempesta * 0.7)
		var br := _bruma_passo(s, fc) if den > 0.0 else 0.0; if not Banco.in_corso: env.volumetric_fog_enabled = br > 0.03 or den > (0.0009 if env.volumetric_fog_enabled else 0.0012)
		env.volumetric_fog_density = den; env.volumetric_fog_albedo = fc.lightened(0.3); luce.light_volumetric_fog_energy = lerpf(1.0, 0.35, notte)
	colore.passo(s, ora < 12.0, notte, tempesta, interno, gufo, "scuola" if not _scuola.is_empty() else "sotto" if sotto else "mondo", dt == 0.0)
	var bagn := smoothstep(0.35, 0.8, tempesta); if not Banco.in_corso: env.ssr_enabled = _specchi and not sotto and (not _scuola.is_empty() or bagn > (0.10 if env.ssr_enabled else 0.16))      # selciato e pietre bagnate quando piove, e i pavimenti lucidi della scuola: solo li' costa
	var fv := forza_vento * lerpf(1.0, 2.3, tempesta)
	RenderingServer.global_shader_parameter_set("vento", Vector4(vento.x, vento.y, fv, clampf(1.0 - Colore.LUCE / env.tonemap_exposure, 0.0, 0.6))); RenderingServer.global_shader_parameter_set("notte", notte); RenderingServer.global_shader_parameter_set("bagnato", bagn); RenderingServer.global_shader_parameter_set("sole", d); RenderingServer.global_shader_parameter_set("colore_sole", cs)

# --- il pittore di nuvole: tre fasce di panorama (vecchia, nuova, in lavorazione), un riquadro per fotogramma
const NUBI := [[1024, 256, 44, 3, 32], [1536, 384, 60, 4, 48], [2560, 640, 84, 5, 80], [4096, 1024, 108, 6, 128]]   # larghezza, altezza, passi, passi verso il sole, riquadri
static var nubi_q := -1            # le prove senza scheda video usano un panorama piccolo
var _nv: SubViewport; var _nr: ColorRect; var _nm: ShaderMaterial; var _nd: Array = []
var _nf := [0, 0, 1]; var _nt := [0.0, 0.0, 0.0]; var _nk := 0; var _n_tutto := true; var _n_ora := 0.0
func _nubi_prepara(q: int) -> void:
	var d: Array = NUBI[q if nubi_q < 0 else nubi_q]; if d == _nd: return
	_nd = d; if _nv: _nv.queue_free()
	_nv = SubViewport.new(); _nv.size = Vector2i(d[0], int(d[1]) * 3); _nv.disable_3d = true; _nv.use_hdr_2d = true; _nv.transparent_bg = true; _nv.gui_disable_input = true
	_nv.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE; _nv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_nv)
	_nm = ShaderMaterial.new(); _nm.shader = Mats.sh("nubi"); _nm.set_shader_parameter("cumuli", load("res://assets/tex/cumuli.png")); _nm.set_shader_parameter("nuvole3d", load("res://assets/tex/nuvole3d.png")); _nm.set_shader_parameter("potenza", POTENZA); _nm.set_shader_parameter("passi", d[2]); _nm.set_shader_parameter("luci", d[3])
	_nr = ColorRect.new(); _nr.material = _nm; _nv.add_child(_nr); sky_m.set_shader_parameter("nubi", _nv.get_texture()); _nf = [0, 0, 1]; _nk = 0; _n_tutto = true

var _cop_u := 0.42; var _tem_u := 0.0; var _ora_u := 0.0; var _balzo := false; var _n_ult := -9.0; var _svelto := false
func _nubi_passo(luna: Vector3) -> void:
	if _nv == null: return
	# il panorama si ridipinge un riquadro alla volta; a mezze strisce quando il tempo corre; tutto insieme solo se il cielo cambia di colpo (uno stacco, una notte passata)
	if absf(copertura - _cop_u) > 0.25 or absf(tempesta - _tem_u) > 0.25: _balzo = _balzo or _t - _n_ult > 2.5
	if absf(wrapf(ora - _ora_u, -12.0, 12.0)) > 0.25: _balzo = true
	_cop_u = copertura; _tem_u = tempesta; _ora_u = ora
	if not _scuola.is_empty(): _nv.render_target_update_mode = SubViewport.UPDATE_DISABLED; _n_tutto = true; _nk = 0; return
	_nv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var n: int = _nd[4]; var tt := _t + 900.0
	if _nk > (0 if _n_tutto else n - 1):         # la fascia e' finita (nel fotogramma scorso): diventa quella nuova
		_nf = [_nf[2], _nf[2], (int(_nf[2]) + 1) % 3] if _n_tutto else [_nf[1], _nf[2], 3 - int(_nf[1]) - int(_nf[2])]
		_n_tutto = false; _nk = 0
	if _nk == 0 or _n_tutto:
		if _balzo: _n_tutto = true
		if _n_tutto: _n_ult = _t; _balzo = false
		_svelto = absf(wrapf(ora - _n_ora, -12.0, 12.0)) > 0.12
		_n_ora = ora; _nt[_nf[2]] = tt
		for q in [["dir_sole", dir], ["dir_luna", luna], ["copertura", copertura], ["tempesta", tempesta], ["t", tt], ["fosco", fosco]]: _nm.set_shader_parameter(q[0], q[1])
	elif _balzo: _nk = 0; _n_tutto = true; _nubi_passo(luna); return
	elif not _svelto and _nk % 16 == 0 and absf(wrapf(ora - _n_ora, -12.0, 12.0)) > 0.25: _svelto = true
	var p := Vector4(0, 0, 1, 1); if not _n_tutto: var c := 16; var r := n / c; p = Vector4(0.5 * float(_nk / 8 % 2), float(_nk / c) / r, 0.5, 1.0 / r) if _svelto else Vector4(float(_nk % c) / c, float(_nk / c) / r, 1.0 / c, 1.0 / r)
	_nm.set_shader_parameter("pezzo", p); _nr.position = Vector2(p.x * float(_nd[0]), (float(_nf[2]) + p.y) * float(_nd[1])); _nr.size = Vector2(p.z * float(_nd[0]), p.w * float(_nd[1]))
	sky_m.set_shader_parameter("nubi_ab", Vector4(_nf[0], _nf[1], tt - float(_nt[_nf[0]]), tt - float(_nt[_nf[1]]))); sky_m.set_shader_parameter("nubi_f", 1.0 if _n_tutto else float(_nk) / n); _nk += 8 if _svelto and not _n_tutto else 1

var _sub: Node3D
func _acqua_viva(v: bool) -> void:
	## i raggi e il pulviscolo: esistono solo finche' si e' sotto
	if _sub == null:
		if not v: return
		_sub = Node3D.new(); add_child(_sub)
		for q in [["raggi", 40], ["pulviscolo", 460]]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); mm.instance_count = q[1]
			for k in int(q[1]): mm.set_instance_transform(k, Transform3D.IDENTITY); mm.set_instance_custom_data(k, Color(randf(), randf(), randf(), randf()))
			var m := ShaderMaterial.new(); m.shader = Mats.sh(q[0]); m.render_priority = 9; var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-6000, -300, -6000), Vector3(12000, 600, 12000)); i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _sub.add_child(i)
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

var _bruma: FogVolume; var _bruma_m = null
func _bruma_passo(s: float, fc: Color) -> float:
	## la bruma sull'acqua calma e in palude: piena all'alba, meno la sera e di notte, niente a mezzogiorno
	if G.mondo == null or G.mare == null or G.mare.specchio == null: return 0.0
	if _bruma == null: _bruma = FogVolume.new(); _bruma.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX; _bruma.size = Vector3(200, 22, 200); var m := ShaderMaterial.new(); m.shader = Mats.sh("bruma"); _bruma.material = m; add_child(_bruma)
	var m: ShaderMaterial = _bruma.material; if _bruma_m != G.mondo: _bruma_m = G.mondo; for q in [["altezze", G.mondo.tex_h], ["campi", G.mondo.tex_campi], ["bioma", G.mondo.tex_bio], ["meta", G.mondo.meta], ["cella", G.mondo.cella]]: m.set_shader_parameter(q[0], q[1])
	var c := get_viewport().get_camera_3d(); if c == null: return 0.0
	var o := c.global_position; var alba := exp(-pow((s - 0.06) / 0.15, 2.0)); var ora_f := maxf(alba * (1.0 if ora < 12.0 else 0.45), notte * 0.30) + tempesta * 0.12
	var f: float = ora_f * maxf(G.mare.specchio._f, smoothstep(0.25, 0.6, G.mondo.bioma(o.x, o.z).g)) * (1.0 - smoothstep(26.0, 60.0, o.y)); _bruma.visible = f > 0.02
	if _bruma.visible: _bruma.global_position = Vector3(o.x, 7.0, o.z); m.set_shader_parameter("forza", f * 0.034); m.set_shader_parameter("tinta", fc.lightened(0.45))
	return f
var _volume := false                # nebbia nell'aria: solo in ultra
var _specchi := false               # riflessi sulle superfici bagnate: da alta in su
func qualita(q: int) -> void:
	_nubi_prepara(q)
	env.ssao_enabled = q >= 1; _volume = q >= 3; _specchi = q >= 2; env.ssr_max_steps = 48 if q < 3 else 64; env.ssr_fade_in = 0.12; env.ssr_fade_out = 2.0; env.ssr_depth_tolerance = 0.6; env.volumetric_fog_enabled = _volume; env.volumetric_fog_length = 90; env.volumetric_fog_gi_inject = 0.0; env.volumetric_fog_ambient_inject = 0.35; env.volumetric_fog_sky_affect = 0.0; env.volumetric_fog_anisotropy = 0.5
	env.ssil_enabled = q >= 3; env.ssil_intensity = 0.7
	luce.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luce.directional_shadow_max_distance = [90, 150, 230, 320][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][q], q < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([0, 1, 2, 3][q])
