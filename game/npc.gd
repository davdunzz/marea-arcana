extends Node3D
## Un abitante: anima, si gira verso di te, borbotta, passeggia.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Pg = preload("res://game/pg.gd")
const Persone = preload("res://game/persone.gd")
const Volto = preload("res://game/volto.gd")
const RIPOSO := ["fermo3", "fermo2", "fermo3", "conserte", "fermo2"]      # chi non ha un mestiere cambia posa ogni tanto
# attrezzi in mano, per mestiere: modello, osso, dove, gradi, scala, suono a ogni giro
const ARNESI := {
	"martella": ["oggetti/martello", "hand_r", Vector3(-0.076, 0.08, 0.03), Vector3(0, 0, 90), 0.127, "s_campana"],
	"spacca": ["oggetti/ascia", "hand_r", Vector3(0, 0.08, 0.03), Vector3(0, 0, 90), 1.0, "p_legno1"],
	"scava": ["oggetti/pala", "hand_r", Vector3(0.165, 0.08, 0.03), Vector3(0, 0, 90), 0.33, "p_erba2"],
	"innaffia": ["oggetti/secchio", "hand_r", Vector3(0, 0.10, 0.02), Vector3(0, 0, 0), 0.7, ""],
	"lenza_presa": ["oggetti/canna_pesca", "hand_r", Vector3(-0.32, 0.08, 0.03), Vector3(0, 0, 90), 0.36, ""],
	"lanterna": ["oggetti/lanterna", "hand_r", Vector3(0, 0.12, 0.0), Vector3(180, 0, 0), 0.8, ""]}
var turni: Array = []              # [dalle, alle, posto, gradi, gesto, (y)]: dove sta a ogni ora. Fuori orario e' a casa
var _turno := -2
var _tt := 0.0
var _arn: Node3D
var _pa := 0.0
var id := ""
var nome := ""
var modello := ""
var gesto := "fermo"
var tono := 1.0
var frasi: Array = []:
	set(v): frasi = v; if G.voci and G.voci.raccolta: G.voci.segna_frasi(self)
var _taci := 0.0                   # non attacca discorso di nuovo prima di un po'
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
var volto: Volto
var umore := "sereno"              # come sta di solito
var pose: Array = []               # se non vuoto: alterna queste
var _g1 := ""                      # gesto singolo in corso
var _tg := 0.0
var _tp := 0.0
var _posa := ""
var _detto := ""                   # frase al volo: le labbra la seguono
var _dk := 0.0
var _salutato := false
var aperto := false                # cammina all'aperto: i piedi seguono il terreno
var passo := 1.3
var corre := false
var _om := true                    # da lontano una persona non fa ombra: non la vedrebbe nessuno
var _ombrosi: Array = []

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var chi := id if id.begins_with("passante") else Persone.trova(id, modello); mod = Persone.crea(chi) if chi != "" else Mats.scena("personaggi/" + modello); add_child(mod); mod.scale = Vector3.ONE * scala
	if mod.has_meta("mosse"): volto = Volto.new(mod); volto.umore = umore
	_donna = chi != "" and String(Persone.dati()[chi].testa.sesso) == "f"; _posa = gesto; if pose.is_empty() and gesto == "fermo": pose = RIPOSO
	anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria()); _a(gesto); anim.seek(randf() * 2.0)
	for m in mod.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 120 if m.name != "barba" and not String(m.get_parent().name).begins_with("occhi") else (70 if m.name == "barba" else 32)
	_ombrosi = mod.find_children("*", "GeometryInstance3D", true, false).filter(func(m): return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); c.shape = CapsuleShape3D.new(); c.shape.radius = 0.34; c.shape.height = 1.8 * scala; c.position.y = 0.9 * scala; b.add_child(c); add_child(b)
	if ombra: var o := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.25, 1.25) * scala; q.orientation = PlaneMesh.FACE_Y; q.material = _macchia(); o.mesh = q; o.position.y = 0.025; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	if ARNESI.has(gesto): _arn = arma(mod, gesto)
	_sguardo()
	segno = Label3D.new(); segno.layers = 1 << 19; segno.text = "!"; segno.font = load("res://assets/fonts/IMFell.ttf"); segno.font_size = 110; segno.pixel_size = 0.005; segno.modulate = Color(1.0, 0.82, 0.35); segno.outline_modulate = Color(0.15, 0.08, 0.0); segno.outline_size = 18; segno.billboard = BaseMaterial3D.BILLBOARD_ENABLED; segno.position.y = 2.45 * scala; segno.visible = false; segno.no_depth_test = true; add_child(segno)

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

static func arma(m: Node3D, g: String) -> Node3D:
	if not ARNESI.has(g): return null
	var q: Array = ARNESI[g]; var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]; var at := BoneAttachment3D.new(); at.bone_name = q[1]; sk.add_child(at); var o := Mats.scena(q[0]); at.add_child(o); o.position = q[2]; o.rotation_degrees = q[3]; o.scale = Vector3.ONE * (q[4] as float); return at
func mestiere(g: String) -> void:
	## cambia lavoro: gesto e attrezzo
	if _arn and is_instance_valid(_arn): _arn.queue_free()
	gesto = g; _posa = g; pose = RIPOSO if g == "fermo" else []; _arn = arma(mod, g); _an = ""; _a(g)

func _orario() -> void:
	## ogni tanto guarda che ore sono. Si sposta solo quando nessuno lo vede
	var h: float = G.cielo.ora; var k := -1
	for i in turni.size(): var a: float = turni[i][0]; var b: float = turni[i][1]; if (h >= a and h < b) if a < b else (h >= a or h < b): k = i
	if k == _turno: return
	var v: Vector3 = global_position - G.pg.cam.global_position; if _turno != -2 and visible and v.length() < 45.0 and v.normalized().dot(-G.pg.cam.global_basis.z) > 0.35: return
	_turno = k; visible = k >= 0; for c in get_children(): if c is StaticBody3D: c.collision_layer = 1 if k >= 0 else 0
	if k < 0: G.gioco.togli_interagibile("npc_" + id); return
	var t: Array = turni[k]; giro = t[6] if t.size() > 6 else []; piazza(t[2], t[3], t[5] if t.size() > 5 else INF); mestiere(t[4])
	if not G.gioco.ha_interagibile("npc_" + id) and not frasi.is_empty(): G.gioco.interagibile("npc_" + id, self, 2.8, "Parla con " + nome, func(): G.storia._chiacchiera(self), 1.3)

func piazza(p: Vector3, gradi: float, y := INF) -> void: _y_fisso = y; global_position = Vector3(p.x, G.alt(p.x, p.z) if y == INF else y, p.z); _yaw = deg_to_rad(gradi); _yaw0 = _yaw; mod.rotation.y = _yaw
func _a(n: String, v := 1.0) -> void:
	if n == "fermo": n = "fermo3"      # la posa in cui i vestiti sono stati drappeggiati
	if _an != n: _an = n; anim.play(n, 0.3, v)

func _process(dt: float) -> void:
	if G.pg == null: return
	if not turni.is_empty(): _tt -= dt; if _tt <= 0.0: _tt = randf_range(1.5, 3.0); _orario()
	var v: Vector3 = (G.pg.global_position if G.vista == Vector3.INF else G.vista) - global_position; var d := v.length(); anim.active = d < 90.0; if (d < 46.0) != _om: _om = d < 46.0; for m in _ombrosi: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _om else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if d > 90.0 or not is_visible_in_tree():
		if not rotta.is_empty(): _marcia(dt, 9e9)
		anim.active = false; return
	_taci -= dt; parla_t = maxf(parla_t - dt, 0.0); segno.position.y = 2.45 * scala + sin(int(Engine.get_process_frames() * 41.6667) * 0.003) * 0.06; var seduto := gesto.begins_with("seduto")
	var mira := _yaw0; var cammina := false
	if _occhi:
		if _occhi.target_node.is_empty(): _occhi.target_node = _occhi.get_path_to(G.pg.cam)
		_occhi.influence = G.segui(_occhi.influence, 0.85 if d < 6.5 and not occupato else 0.0, 4, dt)
	if volto and d < 16.0: _viso(dt, d, v)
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
	_tg -= dt
	if cammina: _g1 = ""; _a("corri" if corre else ("cammina_f" if _donna else "cammina"), 0.75 if corre else 0.9 * passo / 1.3)
	elif _g1 != "" and _tg > 0.0 and not seduto: _a(_g1)
	elif parla_t > 0.0: _a("seduto_parla" if seduto else "parla")
	else:
		_g1 = ""; _tp -= dt
		if _tp <= 0.0 and pose.size() > 1: _tp = randf_range(7.0, 16.0); _posa = pose[randi() % pose.size()]
		_a(_posa if pose.size() > 1 else gesto)
	# il rumore del mestiere, a ogni giro di gesto
	if _arn and d < 26.0 and _an == gesto:
		var pa := anim.current_animation_position; if pa < _pa and String(ARNESI[gesto][5]) != "": G.suono.qui(ARNESI[gesto][5], global_position + Vector3(0, 0.8, 0), -11, 2.6 if gesto == "martella" else 0.9, 7.0)
		_pa = pa
	# frasi al volo quando passi vicino
	if d < 4.5 and not _vic:
		_vic = true
		if not _salutato and not seduto and gesto in ["fermo", "conserte"] and rotta.is_empty() and randf() < 0.6: _salutato = true; gesticola("saluta")
		if not frasi.is_empty() and not G.pg.fermo and _taci <= 0.0 and not G.voci.parla() and randf() < 0.75: _taci = 40.0; borbotta()
	elif d > 9.0: _vic = false

func _marcia(dt: float, d: float) -> Vector3:
	## un passo lungo la rotta; si ferma se il giocatore e' davanti
	if d < 1.7 or parla_t > 0.0: return Vector3.ZERO
	var w: Vector3 = rotta[0] - global_position; if aperto: w.y = 0.0
	var l := w.length(); var p := passo * dt
	if l <= p + 0.02: global_position = rotta.pop_front(); return w if l > 0.001 else Vector3(sin(_yaw), 0, cos(_yaw))
	global_position += w / l * p; if aperto: global_position.y = G.alt(global_position.x, global_position.z)
	return w

func _cedi(dt: float, v: Vector3) -> void:
	## chi passeggia cede il passo: si scosta di lato rispetto a dove guarda il giocatore
	var g: Vector3 = G.pg.guarda(); g.y = 0; g = g.normalized(); var r := -v; r.y = 0
	if r.dot(g) < 0.1 or absf(v.y) > 1.2: return
	var l := Vector3(-g.z, 0, g.x); var s := r.dot(l)
	if absf(s) < 0.8: global_position += l * (1.0 if s >= 0.0 else -1.0) * 1.6 * dt

func guarda_qui(t: float) -> void: parla_t = maxf(parla_t, t)
func borbotta() -> void:
	var fr: Array = frasi.filter(func(f): return G.voci.quanto(nome, f, self) > 0.0); if fr.is_empty(): fr = frasi      # meglio quelle che sa dire a voce
	var i := randi() % fr.size(); if i == _ult: i = (i + 1) % fr.size()
	_ult = i; G.ui.fumetto(nome, fr[i], 4.5, self); var r: float = G.voci.resta(); parla_t = maxf(r, 2.4); if r <= 0.0: voce(5); _detto = fr[i]; _dk = 0.0
	if volto: var u: String = Volto.da_testo(fr[i]); volto.umore = u if u != "" else umore

var _donna := false
func gesticola(n: String) -> void:
	## un gesto solo, poi torna com'era
	if not anim.has_animation(n) or occupato: return
	_g1 = n; _an = ""; _a(n); _tg = anim.get_animation(n).length - 0.1

func battuta(t: String) -> void:
	## comincia una battuta di dialogo: umore dalla punteggiatura, qualche gesto
	if volto: var u: String = Volto.da_testo(t); volto.umore = u if u != "" else umore
	var l := t.to_lower()
	if l.begins_with("no") and l.length() > 2 and l[2] in [",", ".", "!", " "]: gesticola("nega")
	elif l.begins_with("sì") or l.begins_with("esatto") or l.begins_with("bravo") or l.begins_with("brava") or l.begins_with("bene"): gesticola("annuisce")

func umore_ascolta() -> void: if volto: volto.umore = "curioso"
func zitto() -> void: if volto: volto.umore = umore
func lettera(c: String) -> void: if volto: volto.lettera(c)

func _viso(dt: float, d: float, v: Vector3) -> void:
	if _detto != "":
		var k0 := int(_dk); _dk += dt * 15.0; if int(_dk) != k0 and int(_dk) < _detto.length(): volto.lettera(_detto[int(_dk)])
		if _dk > minf(_detto.length(), 40.0): _detto = ""; volto.umore = umore
	var guarda := d < 7.0 and not occupato and _an != "dorme"; if _an == "dorme": volto.umore = "dorme"
	volto.agg(dt, G.pg.cam.global_position if guarda else Vector3.INF, self)

func voce(n: int) -> void:
	for i in n: create_tween().tween_callback(func(): G.suono.voce(global_position + Vector3(0, 1.6, 0), tono)).set_delay(i * 0.13 + randf() * 0.03)
