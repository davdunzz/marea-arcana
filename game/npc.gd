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

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mod = Mats.scena("personaggi/" + modello); add_child(mod); mod.scale = Vector3.ONE * scala
	anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria()); _a(gesto); anim.seek(randf() * 2.0)
	for m in mod.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 120
	var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); c.shape = CapsuleShape3D.new(); c.shape.radius = 0.34; c.shape.height = 1.8 * scala; c.position.y = 0.9 * scala; b.add_child(c); add_child(b)
	segno = Label3D.new(); segno.text = "!"; segno.font = load("res://assets/fonts/IMFell.ttf"); segno.font_size = 110; segno.pixel_size = 0.005; segno.modulate = Color(1.0, 0.82, 0.35); segno.outline_modulate = Color(0.15, 0.08, 0.0); segno.outline_size = 18; segno.billboard = BaseMaterial3D.BILLBOARD_ENABLED; segno.position.y = 2.45 * scala; segno.visible = false; segno.no_depth_test = true; add_child(segno)

func piazza(p: Vector3, gradi: float, y := INF) -> void: _y_fisso = y; global_position = Vector3(p.x, G.alt(p.x, p.z) if y == INF else y, p.z); _yaw = deg_to_rad(gradi); _yaw0 = _yaw; mod.rotation.y = _yaw
func _a(n: String, v := 1.0) -> void: if _an != n: _an = n; anim.play(n, 0.3, v)

func _process(dt: float) -> void:
	if G.pg == null: return
	var v: Vector3 = G.pg.global_position - global_position; var d := v.length(); anim.active = d < 90.0
	if d > 90.0: return
	parla_t = maxf(parla_t - dt, 0.0); segno.position.y = 2.45 * scala + sin(Time.get_ticks_msec() * 0.003) * 0.06; var seduto := gesto.begins_with("seduto")
	var mira := _yaw0; var cammina := false
	if parla_t > 0.0 or (d < 5.5 and not seduto): mira = atan2(v.x, v.z)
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

func borbotta() -> void:
	var i := randi() % frasi.size(); if i == _ult: i = (i + 1) % frasi.size()
	_ult = i; G.ui.fumetto(nome, frasi[i], 4.5); parla_t = 2.4; voce(5)

func voce(n: int) -> void:
	for i in n: create_tween().tween_callback(func(): G.suono.voce(global_position + Vector3(0, 1.6, 0), tono)).set_delay(i * 0.13 + randf() * 0.03)
