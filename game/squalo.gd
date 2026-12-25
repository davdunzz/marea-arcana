extends "res://game/avversario.gd"
## Gli squali della citta' sommersa: girano al largo, puntano chi nuota, mordono e se ne vanno.
var mod: Node3D
var anim: AnimationPlayer
var casa := Vector3.ZERO
var r_giro := 46.0
var _a := 0.0
var _v := Vector3.ZERO
var stato := "gira"
var _t := 0.0
var _morso := 0.0
var _an := ""

func _ready() -> void:
	tipo = "squalo"; raggio = 1.1; vita_max = 90.0 * G.rinforzo().x; vita = vita_max; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mod = Mats.scena("creature/squalo"); add_child(mod); mod.scale = Vector3.ONE * 1.15; anim = mod.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["nuota", "fermo"]: if anim.has_animation(n): anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_anima("nuota"); _a = randf() * TAU
func _anima(n: String) -> void: if n != _an and anim.has_animation(n): _an = n; anim.play(n, 0.2)
func pos_centro() -> Vector3: return global_position
func ferito(tot: float, magia: String, _da: Vector3) -> void:
	_anima("colpito"); _an = ""; if tot > 14.0 or magia == "lux": stato = "scappa"; _t = 0.0
func muori() -> void:
	super(); _anima("muore"); G.pg.bolle(global_position, 30, 0.14); var tw := create_tween(); tw.tween_interval(3.5); tw.tween_property(self, "scale", Vector3.ONE * 0.02, 0.8); tw.tween_callback(queue_free)

func _process(dt: float) -> void:
	if G.gioco == null or not G.gioco.in_gioco: return
	tempi(dt)
	if morto: global_position.y -= dt * 0.6; mod.rotation.z = G.segui(mod.rotation.z, PI, 0.8, dt); return
	_t += dt; _morso = maxf(_morso - dt, 0.0); var o: Vector3 = G.pg.global_position + Vector3(0, 0.9, 0); var d := o.distance_to(global_position); var lento := 0.2 if gelato > 0.0 else 1.0; var m := Vector3.ZERO; var ve := 4.0
	match stato:
		"gira":
			_a += dt * 0.085 * lento; m = casa + Vector3(cos(_a) * r_giro, sin(_t * 0.4) * 1.0, sin(_a) * r_giro)
			if G.pg.immerso and d < 26.0 and _morso <= 0.0 and not G.pg.fermo: stato = "punta"; _t = 0.0; Arte.incontra("squalo")
		"punta":
			m = o; ve = 6.4 if _t < 1.2 else 9.2
			if not G.pg.immerso and _t > 0.5 or d > 45.0 or _t > 9.0: stato = "scappa"; _t = 0.0
			elif d < 2.3: _mordi()
		"scappa":
			m = global_position + (global_position - o).normalized() * 20.0; m.y = casa.y + 0.5; ve = 8.0
			if _t > 3.0: stato = "gira"; _morso = 4.0; _a = atan2(global_position.z - casa.z, global_position.x - casa.x)
	var fondo: float = G.alt(m.x, m.z) + 1.3; m.y = clampf(m.y, fondo, maxf(-1.4, fondo)); var v := m - global_position
	_v = _v.lerp(v.limit_length(1.0) * ve * lento, 1.0 - exp(-dt * 2.0)); global_position += _v * dt; global_position.y = maxf(global_position.y, G.alt(global_position.x, global_position.z) + 1.0)
	if _v.length() > 0.2: var f := _v.normalized(); mod.rotation = Vector3(lerp_angle(mod.rotation.x, -asin(clampf(f.y, -0.8, 0.8)), 1.0 - exp(-dt * 4.0)), lerp_angle(mod.rotation.y, atan2(f.x, f.z), 1.0 - exp(-dt * 3.5)), 0)
	if _an != "morso" or not anim.is_playing(): _anima("nuota")
	anim.speed_scale = clampf(_v.length() / 4.0, 0.7, 2.2)

func _mordi() -> void:
	_anima("morso"); G.suono.qui("s_colpo", global_position, 4, 0.7); G.pg.colpisci(15.0, global_position); G.pg.bolle(global_position, 24, 0.12); stato = "scappa"; _t = 0.0; _morso = 5.0
