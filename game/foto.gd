extends Node
## Modalita' foto: il mondo si ferma, la camera e' libera, lo scatto finisce nelle tue Immagini.
const G = preload("res://game/g.gd")
const FILTRI := [["Naturale", 1.10, 1.03, 1.0, null], ["Vivido", 1.38, 1.12, 1.02, null], ["Antico", 0.42, 1.06, 1.02, [Color(0.10, 0.06, 0.03), Color(0.62, 0.48, 0.32), Color(1.0, 0.94, 0.80)]], ["Inchiostro", 0.0, 1.28, 1.02, null], ["Notte di luna", 0.55, 1.10, 0.92, [Color(0.01, 0.03, 0.09), Color(0.36, 0.48, 0.66), Color(0.92, 0.97, 1.0)]]]
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var rollio := 0.0
var fov := 60.0
var filtro := 0
var sfoca := false
var _perno := Vector3.ZERO
var _lab: Label
var _hud := true
var _env0 := {}
var _scorre := true
var _ora0 := 0.0
var _att := CameraAttributesPractical.new()
var _occupato := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_tree().paused = true; cam = Camera3D.new(); add_child(cam); var c: Camera3D = G.pg.cam; cam.global_transform = c.global_transform; cam.far = c.far; cam.near = 0.05; fov = c.fov; cam.current = true; cam.attributes = _att; yaw = G.pg.yaw; pitch = G.pg.pitch; _perno = c.global_position; G.pg.braccia.visible = false; _hud = G.ui.hud.visible; G.ui.hud.visible = false; _scorre = G.cielo.scorre; _ora0 = G.cielo.ora; var e: Environment = G.cielo.env
	for k in ["adjustment_saturation", "adjustment_contrast", "adjustment_brightness", "adjustment_color_correction"]: _env0[k] = e.get(k)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not G.prova else Input.mouse_mode; _lab = G.ui._lab("", 19, Color(1, 1, 1, 0.85), G.ui.f_testo); G.ui.add_child(_lab); G.ui._ancora(_lab, 0.5, 0.945, 1500); _testo()
func _testo() -> void: _lab.text = G.tt("{lancia} scatta   ·   rotella: zoom   ·   {salta} {scendi} su e giù   ·   {schiva} {usa} inclina   ·   1–5 filtro: ") + G.tt(FILTRI[filtro][0]) + G.tt("   ·   {infuso} sfondo sfocato   ·   {mappa} ora del giorno   ·   Esc esci")

func _input(e: InputEvent) -> void:
	if _occupato: return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("foto"): esci()
	elif e is InputEventMouseMotion: var m: float = 0.0022 * float(G.opz.mouse) * fov / 72.0; yaw -= e.relative.x * m; pitch = clampf(pitch - e.relative.y * m, -1.5, 1.5)
	elif e.is_action_pressed("lancia") or e.is_action_pressed("salta") and e is InputEventJoypadButton: scatta()
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: fov = clampf(fov * (0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.087), 12.0, 100.0)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_5: filtro = e.physical_keycode - KEY_1; _filtra(); _testo()
	elif e.is_action_pressed("infuso"): sfoca = not sfoca
	elif e.is_action_pressed("mappa"): G.cielo.ora = fposmod(G.cielo.ora + 1.0, 24.0); G.cielo.scorre = false; G.cielo._agg = 0.0; G.cielo._process(0.0)
	else: return
	get_viewport().set_input_as_handled()

func _filtra() -> void:
	var f: Array = FILTRI[filtro]; var e: Environment = G.cielo.env; e.adjustment_saturation = f[1]; e.adjustment_contrast = f[2]; e.adjustment_brightness = f[3]
	if f[4] == null: e.adjustment_color_correction = G.cielo.colore.tavola()      # senza filtro resta il colore dell'ora
	else: var g := Gradient.new(); g.colors = PackedColorArray(f[4]); g.offsets = PackedFloat32Array([0, 0.5, 1]); var t := GradientTexture1D.new(); t.gradient = g; t.width = 256; e.adjustment_color_correction = t

func _process(dt: float) -> void:
	var i := Input.get_vector("sinistra", "destra", "avanti", "indietro"); var su := (1.0 if Input.is_action_pressed("salta") else 0.0) - (1.0 if Input.is_action_pressed("scendi") else 0.0); rollio += ((1.0 if Input.is_action_pressed("schiva") else 0.0) - (1.0 if Input.is_action_pressed("usa") else 0.0)) * dt * 0.7
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if j.length() > 0.18: yaw -= j.x * dt * 1.8; pitch = clampf(pitch - j.y * dt * 1.8, -1.5, 1.5)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch); var p := cam.global_position + (b * Vector3(i.x, 0, i.y) + Vector3.UP * su) * dt * (11.0 if Input.is_action_pressed("corri") else 3.2); var via := p - _perno; if via.length() > 45.0: p = _perno + via.normalized() * 45.0
	if not G.in_scuola(): p.y = maxf(p.y, maxf(G.alt(p.x, p.z), 0.0) + 0.25)
	cam.global_transform = Transform3D(b * Basis(Vector3.BACK, rollio), p); cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 10.0)); G.gioco._segui_cam(p)
	_att.dof_blur_far_enabled = sfoca; _att.dof_blur_near_enabled = false
	if sfoca:
		var q := PhysicsRayQueryParameters3D.create(p, p - b.z * 60.0, 1); var r := cam.get_world_3d().direct_space_state.intersect_ray(q); var d := p.distance_to(r.position) if r else 12.0; _att.dof_blur_far_distance = lerpf(_att.dof_blur_far_distance, d * 1.25 + 0.5, 0.2); _att.dof_blur_far_transition = d * 0.9 + 1.0; _att.dof_blur_amount = 0.09

func scatta() -> void:
	_occupato = true; _lab.visible = false; for i in 3: await get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Marea Arcana"); if DirAccess.make_dir_recursive_absolute(dir) != OK: dir = ProjectSettings.globalize_path("user://foto"); DirAccess.make_dir_recursive_absolute(dir)
	var f := dir.path_join("marea_%s.png" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")); var ok := im != null and im.save_png(f) == OK; G.suono.fai("s_clic", -2, 0.7); var v: ColorRect = G.ui.velo; v.color = Color(1, 1, 1, 0.85); var tw := v.create_tween(); tw.tween_property(v, "color", Color(1, 1, 1, 0), 0.35); await tw.finished; v.color = Color(0, 0, 0, 0)
	_lab.visible = true; _lab.text = (G.tt("Salvata in ") + f) if ok else G.tt("Non riesco a salvare la foto"); _occupato = false; get_tree().create_timer(2.6, true).timeout.connect(func(): if is_instance_valid(self) and is_instance_valid(_lab): _testo())

func esci() -> void:
	var e: Environment = G.cielo.env; for k in _env0: e.set(k, _env0[k])
	G.cielo.ora = _ora0; G.cielo.scorre = _scorre; G.cielo._agg = 0.0; _lab.queue_free(); G.pg.cam.current = true; G.ui.hud.visible = _hud; get_tree().paused = false; G.gioco.mouse(); queue_free()
