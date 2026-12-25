extends "res://game/avversario.gd"
## Un tentacolo della Muta: sale dall'acqua, si carica all'indietro e si abbatte dove passera' la barca.
const LU := 18.0                  # lunghezza del modello
var mi: MeshInstance3D
var sc := 1.6
var piega := 0.35
var onda := 0.20
var posa := 0.85                 # quanto si arriccia quando ondeggia
var fase := 0.0
var su := 0.0                     # 0 sotto, 1 fuori
var stato := "sotto"
var _t := 0.0
var _lam := 0.0
var riposo := 2.0                 # quanto aspetta prima di riemergere
var attivo := true                # false: resta sotto
var fermo := false                # ostacolo: emerge e afferra, non si abbatte
var forza := 20.0
var dove := Callable()            # chi dice da dove riemergere
var _preso := false
var _schi: GPUParticles3D
var _linea: Dictionary = {}

func _ready() -> void:
	tipo = "tentacolo"; raggio = 2.2 * sc / 1.6; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; fase = randf() * TAU
	mi = MeshInstance3D.new(); mi.mesh = Mats.maglia("arcipelago/tentacolo"); add_child(mi); mi.scale = Vector3.ONE * sc; mi.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); visible = false
	_schi = Fx.emetti(self, {"n": 50, "vita": 1.1, "m": Fx.mat(0, 0.8), "dim": 0.8, "vel": 2.0, "vel2": 5.0, "dir": Vector3.UP, "spread": 55, "grav": Vector3(0, -8, 0), "anello": 2.6, "col": [Color(0.8, 0.95, 1, 0.6), Color(0.8, 0.95, 1, 0)], "vis": 260.0}); _schi.emitting = false

func punto(t: float) -> Vector3:
	## lo stesso conto dello shader: dove sta il tentacolo a un certo tratto della sua lunghezza
	var c := Vector3.ZERO; var ds := t * LU / 8.0; var o: float = G.mare.tempo
	for i in 8: var s := (i + 0.5) / 8.0 * t; var a := piega * pow(s, 1.25) + onda * sin(o * 1.7 + fase + s * 4.2) * s; var b := onda * 0.8 * cos(o * 1.1 + fase * 1.7 + s * 3.1) * s; c += Vector3(sin(b), cos(a) * cos(b), sin(a) * cos(b)) * ds
	return mi.to_global(c)
func pos_centro() -> Vector3: return punto(0.5) if su > 0.3 else global_position - Vector3(0, 30, 0)
func ferito(tot: float, _m: String, _da: Vector3) -> void:
	_lam = 1.0; if _preso and tot > 6.0: _molla()
func muori() -> void:
	super(); _molla(); _togli_linea(); stato = "muore"; _t = 0.0; G.suono.qui("s_ruggito", punto(0.7), 0, 0.6, 30); Fx.scoppio(G.magia, punto(0.6), Color(0.3, 0.85, 1.0), 2.6)
func _molla() -> void: _preso = false; G.barca.presa = 0.0

func emergi(p: Vector3) -> void:
	global_position = Vector3(p.x, 0, p.z); var b: Vector3 = G.barca.global_position; rotation.y = atan2(b.x - p.x, b.z - p.z); stato = "emerge"; _t = 0.0; visible = true; piega = 0.2; G.suono.qui("s_tuffo", global_position, 4, 0.6, 30); _schi.emitting = true

func _togli_linea() -> void: if not _linea.is_empty(): _linea.via = true; _linea = {}
func _exit_tree() -> void: _togli_linea()
func _mostra_linea() -> void:
	## dove cadra': una striscia che ribolle sull'acqua
	_togli_linea(); _linea = G.mare.linea(global_position, global_basis.z, LU * sc * 0.96)

func _process(dt: float) -> void:
	if G.gioco == null or not G.gioco.in_gioco: return
	tempi(dt); _lam = maxf(_lam - dt * 3.0, 0.0); var lento := 0.25 if gelato > 0.0 else (0.5 if stordito > 0.0 else 1.0); var d := dt * lento; _t += d; var b: Vector3 = G.barca.global_position; var ba := Vector2(b.x - global_position.x, b.z - global_position.z)
	match stato:
		"sotto":
			visible = false; _schi.emitting = false
			if attivo and not morto and not fermo:
				riposo -= dt
				if riposo <= 0.0 and dove.is_valid(): emergi(dove.call())
		"emerge":
			su = minf(_t / 1.1, 1.0); rotation.y = lerp_angle(rotation.y, atan2(ba.x, ba.y), 1.0 - exp(-d * 2.5))
			if _t > 1.3: _schi.emitting = false; stato = "ondeggia"; _t = 0.0
		"ondeggia":
			piega = G.segui(piega, posa, 1.4, d); rotation.y = lerp_angle(rotation.y, atan2(ba.x, ba.y), 1.0 - exp(-d * 2.0))
			if fermo:
				_afferra(ba)
			elif _t > 0.8 and ba.length() > LU * sc * 1.25:
				stato = "giu"; _t = 0.0
			elif _t > 0.8:
				stato = "carica"; _t = 0.0; _mostra_linea(); G.suono.qui("s_ruggito", punto(0.8), -4, 0.8, 26)
		"carica":
			piega = G.segui(piega, -0.75, 3.2, d); onda = 0.05
			if _t < 0.55: var v: Vector3 = G.barca.avanti() * G.barca.vel * 0.9; rotation.y = lerp_angle(rotation.y, atan2(ba.x + v.x, ba.y + v.z), 1.0 - exp(-d * 5.0))
			if _t > 1.25: stato = "schianta"; _t = 0.0
		"schianta":
			piega = lerpf(-0.75, 2.05, clampf(_t / 0.26, 0.0, 1.0))
			if _t > 0.26: _botta(); stato = "steso"; _t = 0.0
		"steso":
			onda = 0.05; if _t > 1.5: stato = "giu"; _t = 0.0; onda = 0.20
		"giu":
			su = maxf(1.0 - _t / 1.0, 0.0); piega = G.segui(piega, 0.9, 2.0, d)
			if su <= 0.0: stato = "sotto"; riposo = randf_range(1.6, 3.6)
		"muore":
			su = maxf(1.0 - _t / 2.4, 0.0); piega = G.segui(piega, 2.4, 1.2, dt); onda = 0.3
			if su <= 0.0: queue_free(); return
	mi.position.y = lerpf(-LU * sc * 1.05, -1.2, smoothstep(0.0, 1.0, su))
	if not _linea.is_empty(): _linea.da = global_position; _linea.verso = Vector3(sin(rotation.y), 0, cos(rotation.y))
	for q in [["piega", piega], ["onda", onda], ["fase", fase], ["colpo", _lam], ["calma", 0.6 if gelato > 0.0 else 0.0]]: mi.set_instance_shader_parameter(q[0], q[1])

func _botta() -> void:
	_togli_linea(); G.suono.qui("s_tuffo", punto(0.5), 8, 0.5, 40); G.suono.qui("s_pietra", punto(0.5), 4, 0.6, 30); var f := global_basis.z; var b: Vector3 = G.barca.global_position - global_position; var lu := clampf(b.dot(f), 0.0, LU * sc); var lat := (Vector3(b.x, 0, b.z) - f * lu).length()
	for i in 6: Fx.emetti(G.magia, {"pos": global_position + f * (4.0 + i * 4.4), "una": true, "n": 26, "vita": 1.5, "m": Fx.mat(0, 0.9), "dim": 1.3, "vel": 5.0, "vel2": 13.0, "dir": Vector3.UP, "spread": 38, "grav": Vector3(0, -14, 0), "forma": 1.2, "col": [Color(0.85, 0.96, 1, 0.75), Color(0.85, 0.96, 1, 0)], "scala": [0.5, 1.0, 1.6]})
	if G.pg.modo == "barca" and lat < 3.7: G.barca.colpisci(forza, global_position + f * lu - global_basis.x * signf(global_basis.x.dot(b)) * 3.0)
	elif lat < 12.0: G.pg.scossa = maxf(G.pg.scossa, 0.35)

func _afferra(ba: Vector2) -> void:
	## gli ostacoli della bonaccia: se passi troppo vicino ti tengono, finche' non li colpisci
	if not _preso and ba.length() < 7.5 and G.pg.modo == "barca" and _t > 1.0: _preso = true; _t = 0.0; G.barca.colpisci(forza * 0.5, global_position); G.ui.segnala("Ti ha preso!", Color(0.6, 0.9, 1.0)); G.ui.suggerisci("Colpiscilo, o non ti lascia", 3.0)
	if _preso: G.barca.presa = 0.5; piega = 1.0; if _t > 3.5: _t = 0.0; G.barca.colpisci(forza * 0.4, global_position)
	if ba.length() > 95.0 and not _preso: stato = "giu"; _t = 0.0
