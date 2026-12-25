extends Node3D
## Un abitante: anima, si gira verso di te, borbotta, passeggia.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Pg = preload("res://game/pg.gd")
var id := ""
var nome := ""
var modello := ""
var gesto := "fermo"
var tono := 1.0
var frasi: Array = []
var giro: Array = []               # punti di passeggiata
var scala := 1.0
var mod: Node3D
var anim: AnimationPlayer
var _yaw := 0.0
var _yaw0 := 0.0
var _an := ""
var _k := 0
var _att := 0.0
var _vic := false
var parla_t := 0.0
var segno: Label3D
var _ult := -1
var _y_fisso := INF
var rotta: Array = []              # passeggiata dentro la scuola: punti del mondo, scale comprese
var nodo := ""
var prec := ""
var stanza := ""
var ombra := false                 # chiazza scura sotto i piedi: negli interni le luci non proiettano ombre
var occupato := false

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mod = Mats.scena("personaggi/" + modello); add_child(mod); mod.scale = Vector3.ONE * scala
	anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria()); _a(gesto); anim.seek(randf() * 2.0)
	for m in mod.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 120
	var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); c.shape = CapsuleShape3D.new(); c.shape.radius = 0.34; c.shape.height = 1.8 * scala; c.position.y = 0.9 * scala; b.add_child(c); add_child(b)
	if ombra: var o := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.25, 1.25) * scala; q.orientation = PlaneMesh.FACE_Y; q.material = _macchia(); o.mesh = q; o.position.y = 0.025; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	_sguardo()
	segno = Label3D.new(); segno.text = "!"; segno.font = load("res://assets/fonts/IMFell.ttf"); segno.font_size = 110; segno.pixel_size = 0.005; segno.modulate = Color(1.0, 0.82, 0.35); segno.outline_modulate = Color(0.15, 0.08, 0.0); segno.outline_size = 18; segno.billboard = BaseMaterial3D.BILLBOARD_ENABLED; segno.position.y = 2.45 * scala; segno.visible = false; segno.no_depth_test = true; add_child(segno)

static var _mac: StandardMaterial3D
static func _macchia() -> StandardMaterial3D:
	if _mac == null:
		var g := Gradient.new(); g.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.36), Color(0, 0, 0, 0)]); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 64; t.height = 64
		_mac = StandardMaterial3D.new(); _mac.albedo_texture = t; _mac.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _mac.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mac.disable_fog = true
	return _mac

var _occhi: LookAtModifier3D
func _sguardo() -> void:
	## la testa segue chi passa, finche' il collo lo permette
	var sk: Array = mod.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty() or (sk[0] as Skeleton3D).find_bone("Head") < 0: return
	_occhi = LookAtModifier3D.new(); _occhi.bone_name = "Head"; _occhi.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z; _occhi.primary_rotation_axis = Vector3.AXIS_Y; _occhi.use_secondary_rotation = true; _occhi.use_angle_limitation = true; _occhi.symmetry_limitation = true; _occhi.primary_limit_angle = deg_to_rad(130); _occhi.primary_damp_threshold = 0.7; _occhi.secondary_limit_angle = deg_to_rad(50); _occhi.secondary_damp_threshold = 0.6; _occhi.duration = 0.35; _occhi.influence = 0.0; sk[0].add_child(_occhi)

func piazza(p: Vector3, gradi: float, y := INF) -> void: _y_fisso = y; global_position = Vector3(p.x, G.alt(p.x, p.z) if y == INF else y, p.z); _yaw = deg_to_rad(gradi); _yaw0 = _yaw; mod.rotation.y = _yaw
func _a(n: String, v := 1.0) -> void: if _an != n: _an = n; anim.play(n, 0.3, v)

func _process(dt: float) -> void:
	if G.pg == null: return
	var v: Vector3 = G.pg.global_position - global_position; var d := v.length(); anim.active = d < 90.0
	if d > 90.0 or not is_visible_in_tree():
		if not rotta.is_empty(): _marcia(dt, 9e9)
		anim.active = false; return
	parla_t = maxf(parla_t - dt, 0.0); segno.position.y = 2.45 * scala + sin(Time.get_ticks_msec() * 0.003) * 0.06; var seduto := gesto.begins_with("seduto")
	var mira := _yaw0; var cammina := false
	if _occhi:
		if _occhi.target_node.is_empty(): _occhi.target_node = _occhi.get_path_to(G.pg.cam)
		_occhi.influence = G.segui(_occhi.influence, 0.85 if d < 6.5 and not occupato else 0.0, 4, dt)
	if occupato: _a(gesto); return
	if nodo != "" and d < 1.05: _cedi(dt, v)
	if not rotta.is_empty():
		var w := _marcia(dt, d); cammina = w != Vector3.ZERO; mira = atan2(w.x, w.z) if cammina else atan2(v.x, v.z)
	elif parla_t > 0.0 or (d < 5.5 and not seduto): mira = atan2(v.x, v.z)
	elif not giro.is_empty():
		_att -= dt
		if _att <= 0.0:
			var w: Vector3 = giro[_k] - global_position; w.y = 0
			if w.length() < 0.5: _k = (_k + 1) % giro.size(); _att = randf_range(1.5, 6.0)
			else: cammina = true; mira = atan2(w.x, w.z); global_position += w.normalized() * 1.35 * dt; if _y_fisso == INF: global_position.y = G.alt(global_position.x, global_position.z)
	_yaw = lerp_angle(_yaw, mira, 1.0 - exp(-dt * 5.0)); if not seduto: mod.rotation.y = _yaw
	if parla_t > 0.0: _a("seduto_parla" if seduto else "parla")
	elif cammina: _a("cammina", 0.9)
	else: _a(gesto)
	# frasi al volo quando passi vicino
	if d < 4.5 and not _vic:
		_vic = true
		if not frasi.is_empty() and not G.pg.fermo and randf() < 0.75: borbotta()
	elif d > 9.0: _vic = false

func _marcia(dt: float, d: float) -> Vector3:
	## un passo lungo la rotta; si ferma se il giocatore e' davanti
	if d < 1.7 or parla_t > 0.0: return Vector3.ZERO
	var w: Vector3 = rotta[0] - global_position; var l := w.length(); var p := 1.3 * dt
	if l <= p + 0.02: global_position = rotta.pop_front(); return w if l > 0.001 else Vector3(sin(_yaw), 0, cos(_yaw))
	global_position += w / l * p; return w

func _cedi(dt: float, v: Vector3) -> void:
	## chi passeggia cede il passo: si scosta di lato rispetto a dove guarda il giocatore
	var g: Vector3 = G.pg.guarda(); g.y = 0; g = g.normalized(); var r := -v; r.y = 0
	if r.dot(g) < 0.1 or absf(v.y) > 1.2: return
	var l := Vector3(-g.z, 0, g.x); var s := r.dot(l)
	if absf(s) < 0.8: global_position += l * (1.0 if s >= 0.0 else -1.0) * 1.6 * dt

func borbotta() -> void:
	var i := randi() % frasi.size(); if i == _ult: i = (i + 1) % frasi.size()
	_ult = i; G.ui.fumetto(nome, frasi[i], 4.5); parla_t = 2.4; voce(5)

func voce(n: int) -> void:
	for i in n: create_tween().tween_callback(func(): G.suono.voce(global_position + Vector3(0, 1.6, 0), tono)).set_delay(i * 0.13 + randf() * 0.03)
