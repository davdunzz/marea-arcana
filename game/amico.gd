extends Node3D
## Un amico nel mondo: il suo mago, i colori che ha scelto lui, dov'era un decimo di secondo fa. Chi e' dentro il cappuccio lo sa solo lui.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Pg = preload("res://game/pg.gd")
const Persone = preload("res://game/persone.gd")
const BACC := Vector3(8, 0, 34)      # in mano, puntata avanti e un poco in su
const POSTI := [Vector3(0.48, -0.12, 0.26), Vector3(-0.48, -0.12, 0.26), Vector3(0.35, -0.12, -1.86), Vector3(-0.32, -0.12, 1.36)]      # le panche della barca
const RITARDO := 130.0              # millesimi: il tempo che serve perche' il passo resti liscio anche se un messaggio tarda
var id := 0
var nome := ""
var asp := {}
var arrivi: Array = []              # [tempo suo, posto, sguardo, alto/basso, modo, velocita', segni]
var modo := 0
var vel := Vector3.ZERO
var segni := 0                      # 1 a terra, 2 globo di luce, 4 scudo, 8 sott'acqua, 32 rimpicciolito
var vita := 1.0
var mod: Node3D
var anim: AnimationPlayer
var targa: Label3D
var fumetto: Label3D
var cavallo: Node3D
var scopa: Node3D
var barca: Node3D
var globo: Node3D
var scudo: MeshInstance3D
var _an := ""
var _vero := Vector3.INF; var _passo := Vector3.ZERO; var _resto := Vector3.ZERO      # dove sarebbe, quanto corre, quanto manca per arrivarci senza strappi
var _scarto := INF                  # dal suo orologio al mio
var _gesto := ""
var _tg := 0.0
var _tf := 0.0
var _yaw := 0.0
var _su := 0.0
var _yb := INF
var _piccolo := 1.0
var _sede = null                    # il posto in barca, quando e' passeggero
var _spruzzi: Node3D
var _bacc: Node3D
var _cav_an: AnimationPlayer

func _ready() -> void:
	process_priority = -5; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var k := "amico_%d" % id; var d: Dictionary = (Persone.dati().eroe as Dictionary).duplicate(true); var c: Color = asp.stoffa
	d.v = [c.to_html(false), d.v[1], c.darkened(0.28).to_html(false)]; d.oro = (asp.filo as Color).darkened(0.12).to_html(false); d.pelle = (asp.pelle as Color).to_html(false); Persone.dati()[k] = d
	mod = Persone.crea(k); add_child(mod); anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria()); _a("fermo3")
	for m in mod.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 260.0
	if int(asp.bacchetta) > 0:
		var sk: Skeleton3D = mod.find_children("*", "Skeleton3D", true, false)[0]; var at := BoneAttachment3D.new(); at.bone_name = "hand_l"; sk.add_child(at); _bacc = Mats.scena("oggetti/bacchetta%d" % clampi(int(asp.bacchetta), 1, 8)); at.add_child(_bacc); _bacc.position = Vector3(0.0, 0.085, 0.02); _bacc.rotation_degrees = BACC; _bacc.scale = Vector3.ONE * 1.35; for b in _bacc.find_children("*", "MeshInstance3D", true, false): b.material_override = Mats.piatto(Color(0.33, 0.20, 0.11), "legno", 0.5)
	targa = _scritta(nome, 64, Color(1.0, 0.90, 0.66)); targa.position.y = 2.18; fumetto = _scritta("", 52, Color(1, 1, 1)); fumetto.width = 900; fumetto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; fumetto.position.y = 2.46; fumetto.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; fumetto.visible = false

func _scritta(t: String, s: int, c: Color) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = load("res://assets/fonts/IMFell.ttf"); l.font_size = s; l.pixel_size = 0.0036; l.modulate = c; l.outline_size = 14; l.outline_modulate = Color(0.05, 0.04, 0.08, 0.85); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.shaded = false; l.visibility_range_end = 70.0; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.layers = 1 << 19; add_child(l); return l

func ricevi(s: Array) -> void:
	## un messaggio con la sua posizione: si mette in fila, si mostra fra un attimo
	var q := float(int(Engine.get_process_frames() * 41.6667)) - float(s[0]); _scarto = q if _scarto == INF or absf(q - _scarto) > 3000.0 else minf(q, _scarto + 0.25)
	if not arrivi.is_empty():
		if s[0] <= arrivi[-1][0]: return
		if (s[1] as Vector3).distance_to(arrivi[-1][1]) > 26.0 or s[4] != arrivi[-1][4]: arrivi.clear()
	arrivi.append(s); if arrivi.size() > 14: arrivi.pop_front()

func _a(n: String, v := 1.0, mix := 0.22) -> void:
	if _an != n and anim.has_animation(n): _an = n; anim.play(n, mix)
	anim.speed_scale = v
func gesto(n: String) -> void:
	if not anim.has_animation(n): return
	var a := anim.get_animation(n); _gesto = n; _tg = 6.0 if a.loop_mode != Animation.LOOP_NONE else a.length - 0.15; _an = ""; _a(n)
func lancia() -> void:
	if modo in [0, 4]: _gesto = "inc_lancia"; _tg = 0.45; _an = ""; _a("inc_lancia", 1.0, 0.08)
func dice(t: String) -> void: fumetto.text = t; fumetto.visible = true; _tf = clampf(2.5 + t.length() * 0.07, 3.0, 9.0)
func punta() -> Vector3: return global_position + Vector3(0, 1.35, 0) + Vector3(sin(_yaw), 0, cos(_yaw)) * 0.55
func centro() -> Vector3: return global_position + Vector3(0, 1.0, 0)

func _process(dt: float) -> void:
	if arrivi.is_empty(): return
	var ora := float(int(Engine.get_process_frames() * 41.6667)) - _scarto - RITARDO
	while arrivi.size() > 2 and float(arrivi[1][0]) <= ora: arrivi.pop_front()
	var a: Array = arrivi[0]; var p: Vector3 = a[1]; var y: float = a[2]; var u: Array = a
	if arrivi.size() > 1:
		var b: Array = arrivi[1]; var k := clampf((ora - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1.0), 0.0, 2.2); p = (a[1] as Vector3).lerp(b[1], k); y = lerp_angle(a[2], b[2], minf(k, 1.0)); u = b if k > 0.5 else a; vel = (a[5] as Vector3).lerp(b[5], minf(k, 1.0))
	else: vel = vel.lerp(Vector3.ZERO, 1.0 - exp(-dt * 6.0))
	segni = u[6]; _piccolo = G.segui(_piccolo, 0.42 if segni & 32 and int(u[4]) in [0, 4] else 1.0, 5.0, dt); if modo != int(u[4]): modo = int(u[4]); _cambia()
	# se la strada cambia di colpo (un messaggio perso, un salto in sella) la differenza si riassorbe in un paio di decimi
	if _vero != Vector3.INF and dt > 0.0:
		var salto := p - (_vero + _passo * dt); var q := salto.length(); if q > 0.05 + _passo.length() * dt * 0.5: _resto = _resto - salto if q < 14.0 else Vector3.ZERO
		var pa := (p - _vero) / dt; _passo = _passo.lerp(pa, 0.35) if pa.length() < 60.0 else vel
	_vero = p; _resto = _resto.limit_length(14.0) * exp(-dt * 7.0); p += _resto; var T = null
	if modo == 6:
		T = G.insieme.sedile(id); if T != null: p = T.origin; _resto = Vector3.ZERO
	elif modo == 2: _yb = G.segui(_yb, G.mare.livello(p.x, p.z), 4.5, dt) if _yb != INF else G.mare.livello(p.x, p.z); p.y = _yb      # le onde sono le mie
	global_position = p; var o: Vector3 = G.pg.cam.global_position if G.vista == Vector3.INF else G.vista; var d := o.distance_to(p); visible = d < 420.0; if not visible: return
	anim.active = d < 140.0; _tg -= dt; if _tg <= 0.0: _gesto = ""
	_tf -= dt; if _tf <= 0.0: fumetto.visible = false
	targa.visible = d > (3.4 if modo in [2, 6] else 1.2); _sede = T; _aspetto(dt, y); _luci(dt)

static var _corti := {}
static func _accorcia(m: Mesh) -> Mesh:
	## a cavallo la veste si apre: la parte che penderebbe dentro e sotto l'animale non c'e'
	if _corti.has(m): return _corti[m]
	var n := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var y := PackedInt32Array(); var stoffa: bool = m.surface_get_material(i) != null and String(m.surface_get_material(i).resource_name).begins_with("vell")
		for k in range(0, x.size(), 3):
			var c := (v[x[k]] + v[x[k + 1]] + v[x[k + 2]]) / 3.0
			if not stoffa or c.y > 0.86 or c.z > 0.015 and c.y > 0.56: y.append(x[k]); y.append(x[k + 1]); y.append(x[k + 2])
		if y.is_empty(): y.append_array([0, 0, 0])
		a[Mesh.ARRAY_INDEX] = y; n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(i) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)); n.surface_set_material(i, m.surface_get_material(i))
	_corti[m] = n; return n
class Sella extends SkeletonModifier3D:
	## in sella le gambe si aprono attorno all'animale; seduti in barca no, ma la testa sta su lo stesso
	var gambe := true
	func _process_modification_with_delta(_dt: float) -> void:
		var sk := get_skeleton(); if sk == null: return
		for q in ([["thigh_l", 1.0], ["thigh_r", -1.0]] if gambe else []):
			var b := sk.find_bone(q[0]); if b < 0: continue
			var g := sk.get_bone_global_pose(b); g.basis = Basis(Vector3(0, 0, 1), 0.62 * q[1]) * Basis(Vector3(1, 0, 0), 0.30) * g.basis; sk.set_bone_global_pose(b, g)
		for q in [["spine_03", 0.10], ["neck_01", 0.20], ["Head", 0.30]]:      # e si guarda avanti, non le redini
			var b := sk.find_bone(q[0]); if b < 0: continue
			var g := sk.get_bone_global_pose(b); g.basis = Basis(Vector3(1, 0, 0), -q[1]) * g.basis; sk.set_bone_global_pose(b, g)
var _lunga: Mesh
var _sella: Node
func _veste(corta: bool) -> void:
	if corta and _sella == null: _sella = Sella.new(); mod.find_children("*", "Skeleton3D", true, false)[0].add_child(_sella)
	if _sella: _sella.active = corta; _sella.gambe = modo == 5
	var co: MeshInstance3D = mod.find_children("*", "MeshInstance3D", true, false)[0]; if _lunga == null: _lunga = co.mesh
	var ma := []; for i in co.mesh.get_surface_count(): ma.append(co.get_surface_override_material(i))
	co.mesh = _accorcia(_lunga) if corta else _lunga
	for i in ma.size(): co.set_surface_override_material(i, ma[i])

func _cambia() -> void:
	## sale in sella, in barca, sulla scopa: quello che ha sotto
	for n in [cavallo, scopa, barca]: if is_instance_valid(n): n.queue_free()
	cavallo = null; scopa = null; barca = null; _spruzzi = null; _yb = INF; process_priority = -4 if modo == 6 else -5; mod.transform = Transform3D(); _gesto = ""; _an = ""
	_veste(modo in [2, 5, 6])      # in barca la veste lunga passerebbe attraverso la panca e lo scafo
	match modo:
		5: cavallo = Mats.scena("creature/nuvola"); add_child(cavallo); cavallo.scale = Vector3.ONE * 0.47; _cav_an = cavallo.find_children("*", "AnimationPlayer", true, false)[0]
		3: scopa = Mats.scena("oggetti/scopa"); add_child(scopa); Fx.magia_aria(scopa, Color(0.7, 0.6, 1.0), 0.3, 18)
		2:
			barca = Node3D.new(); add_child(barca); barca.add_child(Mats.scena("oggetti/barca")); var v := Mats.scena("oggetti/barca_vela"); barca.add_child(v); v.position = Vector3(0, 0, 1.05); v.scale.z = 0.9
			_spruzzi = Fx.emetti(barca, {"n": 30, "vita": 0.8, "m": Fx.mat(0, 0.9), "dim": 0.22, "vel": 1.6, "vel2": 3.6, "dir": Vector3(0, 1, -0.4), "spread": 48, "grav": Vector3(0, -8, 0), "box": Vector3(0.7, 0.1, 0.3), "pos": Vector3(0, 0.1, 2.9), "col": [Color(0.85, 0.96, 1, 0.75), Color(0.85, 0.96, 1, 0)], "vis": 90}); _spruzzi.emitting = false

func _aspetto(dt: float, y: float) -> void:
	var v := Vector2(vel.x, vel.z).length(); var f := y + PI; var alza := 0.0      # le persone guardano verso +Z, il giocatore verso -Z
	match modo:
		0:
			if v > 0.5: f = atan2(vel.x, vel.z) if absf(wrapf(atan2(vel.x, vel.z) - f, -PI, PI)) < 1.9 else f
			_su = 0.0 if segni & 1 else _su + dt
			if _gesto != "" and v < 0.6: _a(_gesto)
			elif _su > 0.18: _a("aria", 1.0, 0.15)
			elif v < 0.35: _a("fermo3")
			elif v < 2.3: _a("cammina", clampf(v / 1.45, 0.6, 1.7))
			else: _a("corri", clampf(v / 5.4, 0.72, 1.7))
		1:
			alza = -1.12 if not segni & 8 else -0.6; if v > 0.7: f = atan2(vel.x, vel.z)
			_a("nuota" if v > 0.7 else "galleggia", clampf(v / 2.6, 0.7, 1.6) if v > 0.7 else 1.0)
		4: _a(_gesto if _gesto != "" else "seduto"); alza = -0.02
		5:
			if v > 0.6: f = atan2(vel.x, vel.z)
			var n := "Gallop" if v > 7.0 else ("Walk" if v > 0.6 else "Idle"); if _cav_an.current_animation != "AnimalArmature|" + n: _cav_an.play("AnimalArmature|" + n, 0.25)
			_cav_an.speed_scale = clampf(v / 13.0, 0.8, 1.5) if n == "Gallop" else (clampf(v / 3.0, 0.7, 2.0) if n == "Walk" else 1.0); alza = 1.00 + (sin(int(Engine.get_process_frames() * 41.6667) * 0.018) * 0.05 if n == "Gallop" else 0.0); _a("guida")
		3: if v > 1.0: f = atan2(vel.x, vel.z); _a("seduto"); alza = sin(int(Engine.get_process_frames() * 41.6667) * 0.0016) * 0.07
		2: f = y; _a(_gesto if _gesto != "" else "seduto")
		6: _a(_gesto if _gesto != "" else "seduto")
	_yaw = lerp_angle(_yaw, f, 1.0 - exp(-dt * 10.0)); var b := Basis(Vector3.UP, _yaw); mod.transform = Transform3D(b, Vector3(0, alza, 0))
	if cavallo:
		var av := Vector3(sin(_yaw), 0, cos(_yaw)); var g := global_position; var t := atan2(G.alt(g.x + av.x * 1.2, g.z + av.z * 1.2) - G.alt(g.x - av.x * 1.2, g.z - av.z * 1.2), 2.4) if absf(g.y - G.alt(g.x, g.z)) < 0.8 else 0.0
		cavallo.transform = Transform3D(b * Basis(Vector3.RIGHT, -clampf(t, -0.6, 0.6)) * Basis.from_scale(Vector3.ONE * 0.47), av * 0.42); mod.position += av * 0.56
	if scopa:
		var inc := clampf(-vel.y * 0.05, -0.5, 0.5); var bb := b * Basis(Vector3.RIGHT, inc); scopa.transform = Transform3D(bb * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.7, 1.7, 1.25)), Vector3(0, 0.40 + alza, 0)); mod.basis = bb
	if barca:
		var nn: Vector3 = G.mare.normale(global_position.x, global_position.z, 2.0); barca.transform = Transform3D(Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(nn, 0.45).normalized())) * b, Vector3.ZERO); mod.transform = barca.transform * Transform3D(Basis(), Vector3(-0.36, -0.12, -1.86))
		_spruzzi.emitting = v > 3.5; _spruzzi.amount_ratio = clampf(v / 14.0, 0.05, 1.0); if v > 1.0: G.mare.scia(global_position - b * Vector3(0, 0, 2.6), v / 11.0)
	if _sede != null: var sb: Basis = (_sede as Transform3D).basis.orthonormalized(); var ya := atan2(sb.z.x, sb.z.z); mod.transform = Transform3D(sb * Basis(Vector3.UP, clampf(wrapf(y + PI - ya, -PI, PI), -1.0, 1.0)), Vector3.ZERO)
	if _piccolo < 0.99: mod.transform = mod.transform * Transform3D(Basis.from_scale(Vector3.ONE * _piccolo), Vector3.ZERO)
	targa.position.y = 2.18 * lerpf(0.25, 1.0, clampf((_piccolo - 0.25) / 0.75, 0.0, 1.0)) + alza + (0.1 if modo == 5 else 0.0) - (0.35 if modo in [2, 3, 4, 6] else 0.0) + (0.20 * (1 + int(G.insieme.amici.get(id, {}).get("sedia", 0))) if modo == 6 else 0.0); fumetto.position.y = targa.position.y + 0.26

func _luci(dt: float) -> void:
	if segni & 2 and globo == null:
		globo = Node3D.new(); add_child(globo); var c: Color = asp.magia; var l := OmniLight3D.new(); l.light_color = c.lerp(Color(1.0, 0.86, 0.62), 0.6); l.light_energy = 2.0; l.omni_range = 15.0; l.omni_attenuation = 1.1; globo.add_child(l); var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(0, 3.2, "", l.light_color), 0.45); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; globo.add_child(q)
	elif not segni & 2 and globo != null: globo.queue_free(); globo = null
	if globo: var t := int(Engine.get_process_frames() * 41.6667) * 0.001; globo.position = Vector3(cos(t * 0.9) * 0.75, 1.95 + sin(t * 1.7) * 0.08, sin(t * 0.9) * 0.75)
	if segni & 4 and scudo == null:
		scudo = MeshInstance3D.new(); var m := SphereMesh.new(); m.radius = 1.35; m.height = 2.7; m.radial_segments = 32; m.rings = 16; var t := ShaderMaterial.new(); t.shader = Mats.sh("energia"); t.set_shader_parameter("tipo", 1); t.set_shader_parameter("sfuma", 0.12); t.set_shader_parameter("rumore", load("res://assets/tex/rumore.png")); t.set_shader_parameter("colore", Color(0.45, 0.8, 1.0)); t.set_shader_parameter("vita", 0.5); m.material = t; scudo.mesh = m; scudo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(scudo); scudo.position.y = 1.0
	elif not segni & 4 and scudo != null: scudo.queue_free(); scudo = null
