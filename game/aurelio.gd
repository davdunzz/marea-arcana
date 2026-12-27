extends Node3D
## Il Primo Silente. Ogni ferita gli strappa una lettera del suo nome.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Pg = preload("res://game/pg.gd")
const Duellante = preload("res://game/duellante.gd")
const Testi2 = preload("res://game/testi2.gd")
const NOME := "AURELIO"
const VIOLA_ := Color(0.50, 0.30, 1.0)
var tipo := "aurelio"
var scena := "tappa"
var vita := 2100.0
var vita_max := 2100.0
var raggio := 1.0
var morto := false
var arrabbiato := true
var stordito := 0.0
var gelato := 0.0
# cio' che le congiunzioni si aspettano da ogni avversario: qui quasi tutto scivola via
var brucia := 0.0
var tempra := 0.0
var legato := 0.0
var travolto := 0.0
var abbagliato := 0.0
func gela(t: float) -> void: gelato = maxf(gelato, minf(t, 0.8))
func accendi(_t: float) -> void: pass
func lega(_t: float) -> void: pass
func solleva(_t: float) -> void: pass
func risucchia(_p: Vector3, _dt: float, _r: float) -> void: pass
var invulnerabile := true
var centro := Vector3.ZERO
var perse := 0                     # lettere gia' cadute
var prese := 0
var lettere: Array = []            # Label3D in orbita
var cadute: Array = []             # {n, k}
var in_ginocchio := false
var finito := Callable()
var chiamabile := Callable()
var mod: Node3D
var anim: AnimationPlayer
var an := ""
var mat_ombra: ShaderMaterial
var _yaw := 0.0
var _att := 3.0
var _occ := 0.0
var _lam := 0.0
var _t := 0.0
var _v := Vector3.ZERO
var _onde: Array = []
var _car := {}
var _int := 0.0                    # appena persa una lettera, per un attimo e' solo fumo
var _ult := ""
var ombre := 0

func _ready() -> void:
	vita_max = 2100.0 * [0.75, 1.0, 1.25][int(G.opz.get("difficolta", 1))] * lerpf(1.0, G.rinforzo().x, 0.7); vita = vita_max; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mod = Mats.scena("corpi/silente"); mat_ombra = Mats.prendi("ombra").duplicate()
	for m in mod.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): if m.get_surface_override_material(i) is ShaderMaterial: m.set_surface_override_material(i, mat_ombra)
	add_child(mod); mod.scale = Vector3.ONE * 2.0; anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria()); _a("fermo")
	Fx.emetti(self, {"n": 34, "vita": 2.2, "m": Fx.mat_fumo(), "dim": 2.4, "vel": 0.3, "vel2": 1.0, "forma": 0.8, "pos": Vector3(0, 0.7, 0), "col": [Color(0.03, 0.02, 0.06, 0), Color(0.05, 0.03, 0.10, 0.55), Color(0.05, 0.03, 0.10, 0)], "scala": [0.6, 1.0, 1.6], "anim": true}); Fx.magia_aria(self, VIOLA_, 1.6, 26)
	var or_ := [3, 0, 5, 2, 6, 1, 4]                # le lettere girano in disordine
	for i in 7:
		var l := Label3D.new(); l.text = NOME[or_[i]]; l.font = load("res://assets/fonts/IMFell.ttf"); l.font_size = 150; l.pixel_size = 0.0052; l.modulate = Color(0.62, 0.42, 1.0); l.outline_size = 14; l.outline_modulate = Color(0.05, 0.0, 0.12); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; add_child(l); l.set_meta("k", or_[i]); lettere.append(l)
	mat_ombra.set_shader_parameter("dissolvi", 1.0); create_tween().tween_method(func(v): mat_ombra.set_shader_parameter("dissolvi", v), 1.0, 0.0, 2.2)

func metti(p: Vector3) -> void: global_position = p
func pos_centro() -> Vector3: return global_position + Vector3(0, 2.0, 0)
func fase() -> int: return 0 if perse < 3 else (1 if perse < 5 else 2)
func _a(n: String, v := 1.0, forza := false) -> void:
	if (an == n and not forza) or not anim.has_animation(n): return
	an = n; anim.play(n, 0.2, v); if forza: anim.seek(0.0)

func comincia() -> void: invulnerabile = false; _att = 1.2

func danno(q: float, magia := "", da := Vector3.ZERO) -> void:
	if G.magia: G.magia.Arte.usa(magia, 0.8)
	if morto or invulnerabile or in_ginocchio: return
	if _int > 0.0: G.suono.qui("s_vuoto", pos_centro(), -8, 1.2); return
	vita -= minf(q, 90.0) * {"lux": 1.5, "ignis": 1.1, "fulgur": 1.1}.get(magia, 1.0); _lam = 1.0; G.suono.combatti = 9.0; G.suono.qui("s_colpo", pos_centro(), -2, 0.8); G.ui.segno_colpo(false)
	if magia == "gelum": gelato = 0.8
	var soglia := vita_max * (1.0 - float(perse + 1) / 7.0)
	while perse < 7 and vita <= soglia + 0.01: _perde(); soglia = vita_max * (1.0 - float(perse + 1) / 7.0)
	vita = maxf(vita, vita_max * (1.0 - float(perse + 1) / 7.0) if perse < 7 else 0.0)
	if perse >= 7: vita = 0.0; invulnerabile = true; _a("colpito", 1.0, true)

func spingi(f: Vector3) -> void: if not in_ginocchio: _v += f * 0.12
func svanisci() -> void: queue_free()
func muori() -> void: danno(9999.0)

func _perde() -> void:
	## una lettera si stacca e cade: va raccolta
	perse += 1; _int = 1.6; _occ = maxf(_occ, 0.9); if _car.is_empty(): _a("colpito", 1.0, true)
	var l: Label3D = null
	for x in lettere: if is_instance_valid(x): l = x; break
	if l == null: return
	lettere.erase(l); var o: Vector3 = l.global_position; var k: int = l.get_meta("k"); l.queue_free(); G.suono.qui("s_campana", o, 2, 1.0 + k * 0.08, 20); G.suono.fai("s_lamento", -4, 0.6); Fx.scoppio(G.magia, o, Color(1, 0.85, 0.5), 1.8); onda_urto()
	var g: Vector3 = G.pg.global_position; var a := randf() * TAU; var p := g + Vector3(cos(a), 0, sin(a)) * randf_range(5.0, 8.0); var w := p - centro; w.y = 0; if w.length() > 27.0: p = centro + w.normalized() * 26.0
	p.y = centro.y + 0.9; var n := Node3D.new(); G.magia.add_child(n); n.global_position = o; var t := Label3D.new(); t.text = NOME[k]; t.font = load("res://assets/fonts/IMFell.ttf"); t.font_size = 170; t.pixel_size = 0.0052; t.modulate = Color(1.0, 0.86, 0.5); t.outline_size = 16; t.outline_modulate = Color(0.25, 0.12, 0.0); t.billboard = BaseMaterial3D.BILLBOARD_ENABLED; n.add_child(t); Fx.magia_aria(n, Color(1, 0.82, 0.45), 0.6, 22); Fx.colonna(n, Color(1, 0.82, 0.45, 0.4), 18.0, 0.35); var li := OmniLight3D.new(); li.light_color = Color(1, 0.8, 0.45); li.light_energy = 1.6; li.omni_range = 7.0; n.add_child(li)
	n.create_tween().tween_property(n, "global_position", p, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); cadute.append({"n": n, "k": k})
	if perse == 1: G.ui.diario(Testi2.AURELIO_LETTERE)
	if perse in [2, 4, 6]: G.ui.fumetto("Primo Silente", Testi2.AURELIO_FASI[perse / 2 - 1], 4.5); G.suono.voce(pos_centro(), 0.45)

func onda_urto() -> void: G.magia.onda(pos_centro(), Color(1, 0.85, 0.55), 9.0); G.pg.scossa = maxf(G.pg.scossa, 0.35)

func _process(dt: float) -> void:
	_t += dt; _lam = maxf(_lam - dt * 5.0, 0.0); mat_ombra.set_shader_parameter("colpo", _lam * 0.6); gelato = maxf(gelato - dt, 0.0); _occ = maxf(_occ - dt, 0.0); anim.speed_scale = 0.3 if gelato > 0.0 else 1.0
	if _int > 0.0: _int -= dt; if _car.is_empty(): mat_ombra.set_shader_parameter("dissolvi", 0.45 * clampf(_int / 0.4, 0.0, 1.0) * (0.75 + 0.25 * sin(_t * 22.0)))
	for i in lettere.size(): var a := _t * 0.9 + i * TAU / 7.0; if is_instance_valid(lettere[i]): lettere[i].position = Vector3(cos(a) * 1.7, 3.55 + sin(_t * 1.7 + i) * 0.22, sin(a) * 1.7)
	_raccolta(); _agg_onde(dt)
	if G.pg == null or morto: return
	var g: Vector3 = G.pg.global_position; var v := g - global_position; v.y = 0; var dist := v.length(); if _car.is_empty(): _yaw = lerp_angle(_yaw, atan2(v.x, v.z), 1.0 - exp(-dt * 5.0))
	mod.rotation.y = _yaw
	if in_ginocchio: return
	if not invulnerabile or perse >= 7: G.suono.combatti = maxf(G.suono.combatti, 5.0)
	if perse >= 7 and prese >= 7: _ginocchio(); return
	if invulnerabile and perse < 7: return
	if not _car.is_empty(): _carica_agg(dt); return
	# fluttua: si tiene a distanza, gira attorno
	var dir := Vector3.ZERO; var vn := v.normalized()
	if dist < 9.0: dir = -vn * 1.2
	elif dist > 15.0: dir = vn
	dir += vn.cross(Vector3.UP) * sin(_t * 0.33) * 0.9; _v = _v.lerp(dir * (3.2 + fase() * 0.8) * (0.3 if gelato > 0.0 else 1.0) * (0.35 if _occ > 0.0 else 1.0), 1.0 - exp(-dt * 2.5)); var np := global_position + _v * dt; var w := np - centro; w.y = 0; if w.length() > 28.0: np = centro + w.normalized() * 28.0
	np.y = centro.y + 0.35 + sin(_t * 1.4) * 0.18; global_position = np
	if _occ <= 0.0: _a("cammina" if _v.length() > 1.0 else "fermo", 0.7)
	_att -= dt * (0.5 if gelato > 0.0 else 1.0)
	if _att <= 0.0 and not G.pg.fermo and G.pg.vita > 0.0:
		var m: Array = [["raffica", "onda", "pioggia"], ["raffica", "onda", "pioggia", "ruba", "evoca"], ["raffica", "onda", "pioggia", "ruba", "carica", "carica"]][fase()]; m = m.filter(func(x): return x != _ult); _ult = m[randi() % m.size()]
		if perse >= 7: _ult = "onda"
		_att = [3.1, 2.6, 2.1][fase()] * randf_range(0.8, 1.15); call("m_" + _ult)

func _gesto(t: float, n := "inc_lancia") -> void: _occ = t; _a(n, 1.0, true)
func _dopo(t: float, f: Callable) -> void: create_tween().tween_callback(f).set_delay(t)
func m_raffica() -> void:
	_gesto(1.0); var giri := 1 + fase()
	for q in giri:
		_dopo(0.45 + q * 0.5, func():
			if in_ginocchio or morto: return
			var o := pos_centro() + Vector3(0, 0.6, 0); var v: Vector3 = (G.pg.global_position + Vector3(0, 1.0, 0) + G.pg.velocity * 0.3 - o).normalized(); G.suono.qui("s_vis_lancio", o, 0, 0.6, 15)
			for a in [-0.30, -0.15, 0.0, 0.15, 0.30]: G.magia.dardo_nemico(o, v.rotated(Vector3.UP, a + (0.075 if q % 2 else 0.0)), 11.0, 15.0))
func m_onda() -> void:
	## un anello di silenzio rasoterra: si salta
	_gesto(0.9, "attacca"); G.suono.qui("s_nexus", global_position, 0, 0.5, 20)
	for q in (1 if fase() == 0 else 2): _dopo(0.6 + q * 0.75, _nuova_onda)
func _nuova_onda() -> void:
	if in_ginocchio or morto: return
	var m := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.93; t.outer_radius = 1.0; t.rings = 64; t.ring_segments = 8; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(0.55, 0.42, 1.0, 0.9); s.disable_fog = true; t.material = Mats.tieni(s); m.mesh = t; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.magia.add_child(m); m.global_position = Vector3(global_position.x, centro.y + 0.35, global_position.z); m.scale = Vector3(0.5, 5.0, 0.5); _onde.append({"n": m, "r": 0.5, "fatto": false, "m": s}); G.suono.qui("s_pietra", global_position, 3, 0.5, 25); G.pg.scossa = maxf(G.pg.scossa, 0.25)
func _agg_onde(dt: float) -> void:
	for o in _onde.duplicate():
		var n: MeshInstance3D = o.n; var r0: float = o.r; o.r += dt * 12.0; n.scale = Vector3(o.r, 5.0 + o.r * 0.12, o.r); o.m.albedo_color.a = clampf(1.0 - o.r / 42.0, 0, 0.9); var g: Vector3 = G.pg.global_position; var di := Vector2(g.x - n.global_position.x, g.z - n.global_position.z).length()
		if not o.fatto and di > r0 - 0.5 and di < o.r + 0.5: if g.y - centro.y < 0.65: o.fatto = true; if G.pg.colpisci(15.0, n.global_position) == null: pass
		if o.r > 42.0: n.queue_free(); _onde.erase(o)
func m_pioggia() -> void:
	_gesto(1.1, "inc_fermo"); var g: Vector3 = G.pg.global_position; var n := 4 + fase() * 2
	for k in n:
		var a := k * TAU / n + randf(); var r := 0.0 if k == 0 else randf_range(2.5, 6.0); var p := g + Vector3(cos(a), 0, sin(a)) * r; p.y = centro.y + 0.05; _dopo(k * 0.14, func(): Duellante.segno_a_terra(p, 1.7, 1.15, VIOLA_, 16.0))
func m_ruba() -> void:
	## ti toglie una parola: l'incantesimo che stai usando
	var s: String = G.magia.scelto; _gesto(0.9, "inc_fermo"); G.suono.qui("s_lamento", pos_centro(), 2, 0.7, 20)
	if s == "scutum" or not G.magia.conosce(s): m_raffica(); return
	G.magia.muti[s] = 9.0; Fx.magia_aria(self, G.magia.INFO[s].col, 1.4, 30).create_tween().tween_callback(func(): pass); G.ui.suggerisci(Testi2.AURELIO_RUBA % G.magia.INFO[s].nome.to_upper(), 3.5); G.suono.fai("s_vuoto", -2, 0.7); G.ui.agg_incantesimi()
func m_evoca() -> void:
	if G.nemici.di_scena("ombre") > 0: m_raffica(); return
	_gesto(1.0, "inc_fermo"); var g: Vector3 = G.pg.global_position
	for k in 2: var a := randf() * TAU; var p := g + Vector3(cos(a), 0, sin(a)) * 10.0; var w := p - centro; w.y = 0; p = centro + w.limit_length(26.0); var e = G.nemici.crea("silente", p, "ombre"); e.arrabbiato = true
func m_carica() -> void:
	## scompare, poi ti attraversa di corsa
	_occ = 2.0; var g: Vector3 = G.pg.global_position; var v := (g - global_position); v.y = 0; _car = {"t": 0.0, "v": v.normalized(), "colpito": false, "via": false}; _a("inc_fermo", 1.0, true); G.suono.qui("s_dissolvi", pos_centro(), 2, 0.7, 20)
func _carica_agg(dt: float) -> void:
	_car.t += dt; var g: Vector3 = G.pg.global_position
	if _car.t < 0.8: var v := g - global_position; v.y = 0; _car.v = (_car.v as Vector3).slerp(v.normalized(), 1.0 - exp(-dt * 6.0)) if v.length() > 0.1 else _car.v; _yaw = atan2(_car.v.x, _car.v.z); mat_ombra.set_shader_parameter("dissolvi", _car.t * 0.7)
	else:
		if not _car.via: _car.via = true; _a("scatta", 1.4, true); G.suono.qui("s_ventus", pos_centro(), 4, 0.6, 25)
		mat_ombra.set_shader_parameter("dissolvi", 0.25); var np: Vector3 = global_position + _car.v * 30.0 * dt; global_position = np; Fx.emetti(G.magia, {"pos": pos_centro(), "una": true, "n": 5, "vita": 0.8, "m": Fx.mat_fumo(), "dim": 2.0, "vel": 0.4, "col": [Color(0.1, 0.05, 0.25, 0.6), Color(0.1, 0.05, 0.25, 0)], "anim": true})
		if not _car.colpito and Vector2(g.x - np.x, g.z - np.z).length() < 1.9: _car.colpito = true; G.pg.colpisci(20.0, np)
		var w := np - centro; w.y = 0
		if _car.t > 1.65 or w.length() > 28.5: global_position = centro + w.limit_length(27.5) + Vector3(0, 0.35, 0); _car = {}; mat_ombra.set_shader_parameter("dissolvi", 0.0); _att = 1.4; _occ = 0.0

func _raccolta() -> void:
	for c in cadute.duplicate():
		var n: Node3D = c.n
		if not is_instance_valid(n): cadute.erase(c); continue
		n.rotation.y = _t
		if Vector2(n.global_position.x - G.pg.global_position.x, n.global_position.z - G.pg.global_position.z).length() < 1.7 and not G.pg.fermo:
			cadute.erase(c); prese += 1; var l: Array = G.dati.get("lettere", []); l.append(c.k); G.dati.lettere = l; G.suono.fai("s_stella", -1, 0.8 + prese * 0.08); Fx.scoppio(G.magia, n.global_position, Color(1, 0.85, 0.5), 1.3); G.pg.vita = minf(G.pg.vita + 12.0, G.pg.vita_max); G.pg.mana = minf(G.pg.mana + 25.0, G.pg.mana_max); n.queue_free()

func _ginocchio() -> void:
	in_ginocchio = true; _a("accucciato"); G.suono.combatti = 0.0; G.nemici.svuota("ombre"); G.magia.muti.clear(); _car = {}; mat_ombra.set_shader_parameter("dissolvi", 0.0); global_position.y = centro.y; for o in _onde: o.n.queue_free()
	_onde.clear(); G.suono.fai("s_lamento", 0, 0.5)
	if chiamabile.is_valid(): chiamabile.call()
func rialzati() -> void:
	in_ginocchio = false; _a("fermo"); G.suono.fai("s_ruggito", -6, 1.4); m_raffica(); m_onda(); _dopo(4.0, func(): if not morto: _ginocchio())
func via() -> void:
	morto = true; for c in cadute: if is_instance_valid(c.n): c.n.queue_free()
	cadute.clear(); for o in _onde: o.n.queue_free()
	_onde.clear()
func _exit_tree() -> void:
	for c in cadute: if is_instance_valid(c.n): c.n.queue_free()
	for o in _onde: if is_instance_valid(o.n): o.n.queue_free()
