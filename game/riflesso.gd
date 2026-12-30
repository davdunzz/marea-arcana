extends SubViewport
## Lo specchio dell'acqua calma: una seconda cinepresa, capovolta sotto il pelo dell'acqua, disegna quello che ci si riflette dentro.
## Costa, quindi lavora solo vicino a un porto, solo se l'acqua e' nell'inquadratura, e solo da qualita' alta in su.
const G = preload("res://game/g.gd")
const S_OCCHI := 1 << 17           # strato di cio' che lo specchio salta: il mare stesso, l'erba, le minuzie, le mani del giocatore
const S_SOLE := 1 << 18            # la luce vera, con le sue ombre: lo specchio ne usa una copia senza (rifare le ombre costerebbe quanto tutto il resto)
const S_SPECCHIO := 1 << 20        # la copia: nessun'altra cinepresa guarda questo strato
const VEDE := 0xFFFFF & ~(S_OCCHI | S_SOLE | 1 << 19) | S_SPECCHIO
const LONTANO := [220.0, 220.0, 260.0, 420.0]
var zone: Array[AABB] = []         # dove l'acqua fa da specchio
var viste: Array[AABB] = []        # il mare attorno: se non e' nell'inquadratura non si disegna niente
var forza := 0.0
var cam := Camera3D.new()
var luce := DirectionalLight3D.new()
var _env: Environment
var _mani := 0.0
var spento := false                # la prova della scheda lo ferma un attimo per misurare quanto pesa

func _ready() -> void:
	use_hdr_2d = true; msaa_3d = Viewport.MSAA_DISABLED; positional_shadow_atlas_size = 0; mesh_lod_threshold = 4.0; render_target_update_mode = SubViewport.UPDATE_DISABLED; size = Vector2i(64, 36); process_priority = 1000; process_mode = Node.PROCESS_MODE_ALWAYS
	cam.cull_mask = VEDE; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.make_current()
	luce.shadow_enabled = false; luce.layers = S_SPECCHIO; luce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; luce.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(luce)
	_env = G.cielo.env.duplicate(); _env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; _env.tonemap_exposure = 1.0; _env.adjustment_enabled = false; _env.adjustment_color_correction = null; _env.glow_enabled = false
	_env.ssao_enabled = false; _env.ssil_enabled = false; _env.ssr_enabled = false; _env.volumetric_fog_enabled = false; cam.environment = _env; RenderingServer.viewport_set_measure_render_time(get_viewport_rid(), true)

func ms() -> float: return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport_rid()) if render_target_update_mode == SubViewport.UPDATE_ALWAYS else 0.0

func _quanto(o: Vector3) -> float:
	## 1 vicino al porto, sfuma a zero prima di spegnersi
	var d := INF; for z in zone: d = minf(d, Vector3(maxf(maxf(z.position.x - o.x, o.x - z.end.x), 0.0), maxf(o.y - 60.0, 0.0), maxf(maxf(z.position.z - o.z, o.z - z.end.z), 0.0)).length())
	return 1.0 - smoothstep(70.0, 130.0, d)
func _si_vede(c: Camera3D) -> bool:
	var pi := c.get_frustum()
	for z in viste:
		var dentro := true
		for p in pi:
			var fuori := true; for i in 8: if not p.is_point_over(z.get_endpoint(i)): fuori = false; break
			if fuori: dentro = false; break
		if dentro: return true
	return false

func _process(dt: float) -> void:
	var occhio := get_tree().root.get_camera_3d(); var q := int(G.opz.get("qualita", 2)); var f := 0.0
	if occhio and q >= 2 and not spento and not zone.is_empty() and G.mondo and G.mondo.nome == "brumaria" and not G.cielo.sotto and not G.in_scuola(): f = _quanto(occhio.global_position) * smoothstep(0.10, 0.40, occhio.global_position.y)
	var va := f > 0.0 and _si_vede(occhio); if not va: f = 0.0
	if f != forza:
		forza = f; G.mare.mat.set_shader_parameter("specchio_f", f)
		if G.mondo: G.mondo.mat.set_shader_parameter("specchiato", 1.0 if f > 0.0 else 0.0)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if va else SubViewport.UPDATE_DISABLED
	if not va: return
	var vp := get_tree().root; var s := Vector2(vp.size) * minf(vp.scaling_3d_scale, 1.0); var k := (0.5 if q < 3 else minf(0.75, 810.0 / maxf(s.y, 1.0))); var g := Vector2i((s * k).round()).max(Vector2i(64, 36))
	if absi(g.y - size.y) > 60 or absf(float(g.x) / g.y - float(size.x) / size.y) > 0.003: size = g      # stessa forma della finestra, se no il riflesso scivola di lato
	var t := occhio.global_transform; var b := t.basis.orthonormalized(); var m := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	cam.fov = occhio.fov; cam.near = maxf(occhio.near, 0.1); cam.far = LONTANO[q]; cam.global_transform = Transform3D(Basis(m.call(b.x), -m.call(b.y), m.call(b.z)), Vector3(t.origin.x, -t.origin.y, t.origin.z))
	var l: DirectionalLight3D = G.cielo.luce; luce.global_transform = l.global_transform; luce.light_color = l.light_color; luce.light_energy = l.light_energy * 0.8
	var e: Environment = G.cielo.env; for n in ["ambient_light_energy", "ambient_light_color", "ambient_light_sky_contribution", "background_energy_multiplier", "fog_light_color", "fog_density", "fog_height", "fog_height_density", "fog_sky_affect", "fog_aerial_perspective", "fog_sun_scatter"]: _env.set(n, e.get(n))
	_mani -= dt
	if _mani <= 0.0: _mani = 1.0; for n in G.pg.braccia.find_children("*", "GeometryInstance3D", true, false): if n.layers == 1: n.layers = S_OCCHI      # niente mani senza corpo dentro l'acqua
