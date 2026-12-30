extends SubViewport
## Lo specchio dell'acqua calma: una seconda cinepresa, capovolta sotto il pelo dell'acqua, disegna quello che ci si riflette dentro.
## Costa, quindi lavora solo dove l'acqua e' calma (porti, laghi, fiumi, baie: lo dice la mappa), solo se e' nell'inquadratura, e solo da qualita' alta in su.
const G = preload("res://game/g.gd")
const S_OCCHI := 1 << 17           # strato di cio' che lo specchio salta: il mare stesso, l'erba, le minuzie, le mani del giocatore
const S_SOLE := 1 << 18            # la luce vera, con le sue ombre: lo specchio ne usa una copia senza (rifare le ombre costerebbe quanto tutto il resto)
const S_SPECCHIO := 1 << 20        # la copia: nessun'altra cinepresa guarda questo strato
const VEDE := 0xFFFFF & ~(S_OCCHI | S_SOLE | 1 << 19) | S_SPECCHIO
const LONTANO := [900.0, 900.0, 900.0, 2600.0]
const GIRI := 20; const RAGGI := [4.0, 9.0, 16.0, 26.0, 40.0, 60.0, 86.0]      # dove si va a guardare se l'acqua c'e': sette cerchi attorno agli occhi
var _acque: Array[PackedVector2Array] = []; var _giro := 0; var _dove := Vector3.INF; var _mappa = null
var forza := -1.0; var _f := 0.0
var cam := Camera3D.new()
var luce := DirectionalLight3D.new()
var _env: Environment
var _mani := 0.0
var spento := false                # la prova della scheda lo ferma un attimo per misurare quanto pesa

func _ready() -> void:
	for j in RAGGI.size(): _acque.append(PackedVector2Array())
	use_hdr_2d = true; msaa_3d = Viewport.MSAA_DISABLED; positional_shadow_atlas_size = 0; mesh_lod_threshold = 4.0; render_target_update_mode = SubViewport.UPDATE_DISABLED; size = Vector2i(64, 36); process_priority = 1000; process_mode = Node.PROCESS_MODE_ALWAYS
	cam.cull_mask = VEDE; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.make_current()
	luce.shadow_enabled = false; luce.layers = S_SPECCHIO; luce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; luce.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(luce)
	_env = G.cielo.env.duplicate(); _env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; _env.tonemap_exposure = 1.0; _env.adjustment_enabled = false; _env.adjustment_color_correction = null; _env.glow_enabled = false
	_env.ssao_enabled = false; _env.ssil_enabled = false; _env.ssr_enabled = false; _env.volumetric_fog_enabled = false; cam.environment = _env; RenderingServer.viewport_set_measure_render_time(get_viewport_rid(), true)

func ms() -> float: return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport_rid()) if render_target_update_mode == SubViewport.UPDATE_ALWAYS else 0.0

func _cerca(o: Vector3, j: int) -> void:
	## un cerchio di punti: tiene quelli dove l'acqua e' calma e nessuna collina la copre
	var l := PackedVector2Array(); var r: float = RAGGI[j]
	for i in GIRI:
		var a := (i + 0.5 * (j % 2)) * TAU / GIRI; var x := o.x + cos(a) * r; var z := o.z + sin(a) * r; if G.alt(x, z) > -0.3 or G.mondo.aperto(x, z) > 0.5: continue
		var libero := true
		if j > 2: for t in [0.35, 0.6, 0.82]: if G.alt(lerpf(o.x, x, t), lerpf(o.z, z, t)) > o.y * (1.0 - t) + 0.6: libero = false; break
		if libero: l.append(Vector2(x, z))
	_acque[j] = l
func _quanto(o: Vector3) -> float:
	## 1 vicino all'acqua calma, sfuma a zero prima di spegnersi
	var d := INF; var p := Vector2(o.x, o.z); for l in _acque: for q in l: d = minf(d, p.distance_squared_to(q))
	return (1.0 - smoothstep(50.0, 84.0, sqrt(d))) * (1.0 - smoothstep(45.0, 80.0, o.y))
func _si_vede(c: Camera3D) -> bool:
	## c'e' almeno uno di quei punti dentro l'inquadratura?
	var v := -c.global_basis.z; var mezzo := deg_to_rad(c.fov) * 0.5; var su := asin(clampf(v.y, -1.0, 1.0)); if su - mezzo * 1.1 > 0.02: return false
	var s := Vector2(get_tree().root.size); var largo := atan(tan(mezzo) * s.x / maxf(s.y, 1.0)) + 0.24 + maxf(-su - 0.5, 0.0) * 1.4; var f := Vector2(v.x, v.z); if largo > PI * 0.95 or f.length_squared() < 0.02: return true
	f = f.normalized(); var k := cos(largo); var o := Vector2(c.global_position.x, c.global_position.z)
	for l in _acque: for q in l: var d := q - o; if d.length_squared() < 12.0 or d.normalized().dot(f) > k: return true
	return false

func _process(dt: float) -> void:
	var occhio := get_tree().root.get_camera_3d(); var q := int(G.opz.get("qualita", 2)); var f := 0.0
	if occhio and q >= 2 and not spento and G.mondo and G.cielo and not G.cielo.sotto and not G.in_scuola():
		var o := occhio.global_position; var salto: bool = _mappa != G.mondo or _dove.distance_squared_to(o) > 900.0; _dove = o
		if salto: _mappa = G.mondo; for j in RAGGI.size(): _cerca(o, j)
		else: _giro = (_giro + 1) % RAGGI.size(); _cerca(o, _giro)
		var m := _quanto(o); _f = m if salto else move_toward(_f, m, dt * 1.8); f = _f * smoothstep(0.10, 0.40, o.y)
	else: _f = 0.0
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
