extends CharacterBody3D
## Il giocatore: movimento, nuoto, barca, scopa, camera e braccia.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Mano = preload("res://game/mano.gd")
const Mago = preload("res://game/mago.gd")
const VEL := 4.6
const CORSA := 8.6
const SALTO := 6.9
const OCCHI := 1.62
var cam: Camera3D
var forma: CollisionShape3D
var yaw := 0.0
var pitch := 0.0
var vita := 100.0
var vita_max := 100.0
var mana := 100.0
var mana_max := 100.0
var modo := "piedi"                # piedi, acqua, barca, scopa, seduto
var sede := Vector3.INF            # dove si e' seduti
var _sed := 0.0
var _t_sed := 0.0
var _y_sed := 0.0
var fermo := false                 # bloccato da dialoghi e scene
var _dolore := 0.0
var _coyote := 0.0
var _salto_buf := 0.0
var _passi := 0.0
var _bob := 0.0
var _cam_y := 0.0
var _vel_y_prima := 0.0
var braccia: Mano
var bacc: Node3D
var _giro := Vector2.ZERO           # quanto si e' mosso lo sguardo in questo fotogramma
var mostra_mano := false           # anche mentre si parla: serve quando si sceglie la bacchetta
var _lancio := 0.0
var _abbassa := 0.0
var sicuro := Vector3.ZERO
var taglia := 1.0                   # uno e' la misura giusta; meno, dopo una pozione
var _t_rete := 0.0
var _t_sic := 0.0
var scopa: Node3D
var v_scopa := Vector3.ZERO
var vento_volo := 0.0
var vicino_magia := 0.0
var scossa := 0.0
var _aria := 0.0
var planata := false
var _fuori := 0.0
var auto_mov := Vector2.ZERO       # usato dai test automatici
var auto_corri := false
var auto_salta := false
var _sciacquo := 0.0
var sella := false                  # in groppa a Nuvola
var cavallo: Node3D
var _cav_an: AnimationPlayer
var _cav_n := ""
var _cav_yaw := 0.0
var _cav_inc := 0.0
var _alto := 0.0
var _fov := 72.0
var _scatto := 0.0                 # schivata
var _dir_sc := Vector3.ZERO
var _att_sc := 0.0
var intoccabile := 0.0
var _incl := 0.0
var veleno := 0.0
var immerso := false               # nuota sott'acqua
var fiato := 100.0
var _t_fiato := 0.0
var _bolle_t := 0.0
var spinta_sub := Vector3.ZERO     # Ventus, sott'acqua, ti spinge
var auto_scendi := false
var _t_tetto := 0.0               # da quanto qualcosa sopra la testa impedisce di risalire
var _t_vel := 0.0

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 4; floor_max_angle = deg_to_rad(50); floor_snap_length = 0.45; safe_margin = 0.02; floor_stop_on_slope = true
	forma = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.34; c.height = 1.78; forma.shape = c; forma.position.y = 0.89; add_child(forma)
	cam = Camera3D.new(); cam.top_level = true; cam.fov = 72; cam.near = 0.05; cam.far = 9000; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam)
	_braccia()

func _braccia() -> void:
	braccia = Mano.new(); cam.add_child(braccia); bacchetta(int(G.dati.get("bacchetta", 0)))

static var _lib: AnimationLibrary
static func libreria() -> AnimationLibrary:
	if _lib == null:
		var s: Node = (load("res://assets/models/personaggi/anim.glb") as PackedScene).instantiate(); _lib = (s.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(""); s.free()
		for a in _lib.get_animation_list(): _lib.get_animation(a).loop_mode = Animation.LOOP_NONE if a in ["muore", "colpito", "interagisce", "prende", "inc_entra", "inc_lancia", "inc_esce", "attacca"] else Animation.LOOP_LINEAR
		# gesti, mestieri e malanni: seconda raccolta
		var s2: Node = (load("res://assets/models/personaggi/anim2.glb") as PackedScene).instantiate(); var l2: AnimationLibrary = (s2.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library("")
		for a in l2.get_animation_list(): if not _lib.has_animation(a): _lib.add_animation(a, l2.get_animation(a))
		s2.free()
	return _lib

func bacchetta(n: int) -> void:
	## quale legno si vede in mano: quello scelto dal giocatore, se ne ha gia' uno
	braccia.vesti(); braccia.bacchetta(Mago.legno(n)); bacc = braccia.legno

func punta() -> Vector3: return braccia.punta()

func guarda() -> Vector3: return -cam.global_basis.z

func gira(d: Vector2) -> void:
	yaw -= d.x; pitch = clampf(pitch - d.y, -1.5, 1.5); _giro -= d

func lancia_anim(s := "") -> void:
	_lancio = 1.0; if s != "": braccia.gesto(s, G.magia.colore(s)); G.magia._eco("lancia", [])

func schiva() -> void:
	## uno scatto breve: per un attimo i colpi ti attraversano
	if modo != "piedi" or sella or fermo or _att_sc > 0.0 or vita <= 0.0: return
	var i := input_mov(); if i.length() < 0.2: i = Vector2(0, 1)
	_dir_sc = (Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y)).normalized(); _scatto = 0.22; _att_sc = 0.85; intoccabile = 0.40; _incl = -signf(i.x) * 0.07 if absf(i.x) > 0.3 else 0.0; G.suono.fai("s_ventus", -13, 1.5); G.dati["schivate"] = int(G.dati.get("schivate", 0)) + 1
	Fx.emetti(G.magia, {"pos": global_position + Vector3(0, 0.6, 0), "una": true, "n": 16, "vita": 0.45, "m": Fx.mat(0, 0.8), "dim": 0.5, "vel": 1.0, "vel2": 3.0, "dir": -_dir_sc, "spread": 40, "damp": 4.0, "col": [Color(0.8, 0.9, 1.0, 0.35), Color(0.8, 0.9, 1.0, 0)]})

func bevi() -> void:
	## infuso di marea: cura
	var n := int(G.dati.get("infusi", 0))
	if fermo or vita <= 0.0 or not G.dati.has("infusi"): return
	if n <= 0: G.ui.suggerisci("Niente infusi. Se ne preparano altri nell'aula di Pozioni", 3.0); return
	if vita >= vita_max - 1.0: G.ui.suggerisci("Stai benissimo. Tienilo per dopo", 2.0); return
	veleno = 0.0; G.dati.infusi = n - 1; braccia.gesto("bevi"); vita = minf(vita + 60.0, vita_max); mana = minf(mana + 40.0, mana_max); G.suono.fai("s_bracciata", -4, 1.5); G.suono.fai("s_stella", -8, 1.2); Fx.scoppio(G.magia, global_position + Vector3.UP, Color(0.4, 1.0, 0.6), 1.0); G.ui.agg_incantesimi()

func siedi(p: Vector3, y: float) -> void:
	## su una panca: il corpo resta dov'e', si abbassano gli occhi e il tempo comincia a correre
	if modo != "piedi" or sella or fermo: return
	sede = p; modo = "seduto"; _t_sed = 0.0; _y_sed = y; velocity = Vector3.ZERO; G.suono.fai("p_legno2", -8, 0.8)
func alzati() -> void: if modo == "seduto": modo = "piedi"; G.cielo.fretta_mira = 1.0; G.cielo.fretta = minf(G.cielo.fretta, 4.0); G.suono.fai("p_legno1", -12, 0.9)
func _da_seduto(dt: float) -> void:
	_t_sed += dt; velocity = Vector3.ZERO; vita = minf(vita + dt * 5.0, vita_max)
	if _t_sed < 0.9: yaw = lerp_angle(yaw, _y_sed, 1.0 - exp(-dt * 6.0)); pitch = lerpf(pitch, 0.03, 1.0 - exp(-dt * 6.0))
	G.cielo.fretta_mira = 42.0 if _t_sed > 2.2 and not fermo else 1.0
	if _t_sed > 0.5 and (input_mov().length() > 0.4 or not fermo and (Input.is_action_just_pressed("salta") or Input.is_action_just_pressed("usa")) or auto_salta or _dolore > 5.0): alzati()

func trascina(perno: Vector3, da: float) -> void:
	## la scala che gira porta con se' chi ci sta sopra
	global_position = perno + (global_position - perno).rotated(Vector3.UP, da); yaw += da; reset_physics_interpolation()

func colpisci(d: float, da := Vector3.ZERO) -> void:
	if fermo or vita <= 0.0: return
	if intoccabile > 0.0:
		if intoccabile < 9.0: G.dati["schivate_ok"] = int(G.dati.get("schivate_ok", 0)) + 1; mana = minf(mana + 14.0, mana_max); G.ui.segnala("Schivata!", Color(0.7, 0.95, 1.0)); G.suono.fai("s_stella", -10, 1.5); intoccabile = 0.0
		return
	if G.magia and G.magia.scudo_attivo(): G.suono.fai("s_scutum", -8, 1.4); return
	if G.erbario.ha("scoglio"): d *= 0.5
	vita -= d * [0.6, 1.0, 1.5][int(G.opz.get("difficolta", 1))] * G.rinforzo().y; _dolore = 6.0; scossa = maxf(scossa, 0.35); braccia.urto(Vector3(randf_range(-0.35, 0.35), -0.35, 0.45)); G.suono.fai("s_ferito", -5); G.ui.lampo_danno(clampf(d / 30.0, 0.3, 1.0))
	if da != Vector3.ZERO: velocity += (global_position - da).normalized() * Vector3(4, 0, 4)
	if vita <= 0.0 and G.lezioni and G.lezioni.in_duello: vita = 1.0; G.lezioni.perso.call_deferred(); return
	if vita <= 0.0 and G.insieme and G.insieme.in_duello(): vita = 1.0; G.insieme.perso.call_deferred(); return
	if vita <= 0.0: vita = 0.0; G.gioco.svieni()

func teletrasporta(p: Vector3, y := INF) -> void:
	if immerso: _emergi()
	if modo == "bordo": modo = "piedi"
	global_position = p; velocity = Vector3.ZERO; sicuro = p; if modo == "seduto": alzati(); _sed = 0.0
	if y != INF: yaw = y; pitch = 0.0
	reset_physics_interpolation(); _cam_y = p.y + OCCHI + (1.12 if sella else 0.0); _agg_cam(0.0, true)

# ---------- Nuvola, la cavalla
func monta() -> void:
	if sella: smonta(); return
	if not G.dati.get("cavallo", false) or modo != "piedi" or fermo or G.mondo.nome != "brumaria": return
	if G.cielo.interno > 0.4: G.ui.suggerisci("Nuvola non entra: all'aperto, su", 3.0); return
	cavallo = Mats.scena("creature/nuvola"); get_parent().add_child(cavallo); cavallo.scale = Vector3.ONE * 0.47; cavallo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _cav_an = cavallo.find_children("*", "AnimationPlayer", true, false)[0]; _cav_n = ""; _cav_yaw = yaw; sella = true
	for q in ["Idle", "Walk", "Gallop"]: _cav_an.get_animation("AnimalArmature|" + q).loop_mode = Animation.LOOP_LINEAR
	Fx.scoppio(get_parent(), global_position + Vector3.UP, Color(0.75, 0.88, 1.0), 1.6); G.suono.fai("s_stella", -6, 0.8); G.ui.suggerisci("{corri} per galoppare · {salta} per saltare · {cavallo} per smontare", 5.0)

func smonta() -> void:
	if not sella: return
	sella = false
	if is_instance_valid(cavallo): Fx.scoppio(get_parent(), cavallo.global_position + Vector3.UP, Color(0.75, 0.88, 1.0), 1.3); cavallo.queue_free()
	cavallo = null

func _agg_cavallo(p: Vector3, dt: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	if v > 0.6: _cav_yaw = lerp_angle(_cav_yaw, atan2(-velocity.x, -velocity.z), 1.0 - exp(-dt * 7.0))
	else: _cav_yaw = lerp_angle(_cav_yaw, yaw, 1.0 - exp(-dt * 2.0))
	var f := Vector3(-sin(_cav_yaw), 0, -cos(_cav_yaw)); var t := 0.0
	if absf(p.y - G.alt(p.x, p.z)) < 0.7: t = atan2(G.alt(p.x + f.x * 1.2, p.z + f.z * 1.2) - G.alt(p.x - f.x * 1.2, p.z - f.z * 1.2), 2.4)
	if not is_on_floor() and _aria > 0.1: t = clampf(velocity.y * 0.04, -0.3, 0.3)
	_cav_inc = G.segui(_cav_inc, clampf(t, -0.6, 0.6), 8, dt); cavallo.global_transform = Transform3D(Basis(Vector3.UP, _cav_yaw + PI) * Basis(Vector3.RIGHT, -_cav_inc) * Basis.from_scale(Vector3.ONE * 0.47), p + f * 0.42)
	var n := "Gallop" if v > 7.0 else ("Walk" if v > 0.6 else "Idle")
	if n != _cav_n: _cav_n = n; _cav_an.play("AnimalArmature|" + n, 0.25)
	_cav_an.speed_scale = clampf(v / 13.0, 0.8, 1.5) if n == "Gallop" else (clampf(v / 3.0, 0.7, 2.0) if n == "Walk" else 1.0)

func input_mov() -> Vector2:
	if fermo: return Vector2.ZERO
	if auto_mov != Vector2.ZERO: return auto_mov
	return Input.get_vector("sinistra", "destra", "avanti", "indietro")

func _physics_process(dt: float) -> void:
	if G.mondo == null or not G.gioco.in_gioco: return
	_dolore = maxf(_dolore - dt, 0.0); _att_sc = maxf(_att_sc - dt, 0.0); intoccabile = maxf(intoccabile - dt, 0.0)
	if veleno > 0.0 and vita > 0.0:
		veleno -= dt; _t_vel -= dt; _dolore = maxf(_dolore, 1.0)
		if _t_vel <= 0.0: _t_vel = 0.8; vita = maxf(vita - 3.0, 1.0); G.ui.lampo_danno(0.18); G.ui.segnala("Veleno", Color(0.55, 0.95, 0.35))
	if vita > 0.0 and _dolore <= 0.0: vita = minf(vita + dt * 7.0, vita_max)
	mana = minf(mana + dt * ((9.0 if modo != "barca" or int(G.dati.get("polena", -1)) != 2 else 15.0) if not G.magia.trattiene() else -4.0), mana_max)
	if not immerso: fiato = minf(fiato + dt * 45.0, 100.0)
	match modo:
		"barca": _in_barca(dt)
		"bordo": _a_bordo(dt)
		"scopa": _in_scopa(dt)
		"seduto": _da_seduto(dt)
		_: _a_piedi(dt)
	if auto_salta: auto_salta = false
	# rete di sicurezza: mai sotto il terreno, mai fuori mappa
	var t: float = G.alt(global_position.x, global_position.z)
	if global_position.y < t - 1.6 and not modo in ["barca", "bordo"] and t > -59.0:
		global_position.y = t + 0.15; velocity.y = 0.0
		if _t_rete > 0.0 and sicuro != Vector3.ZERO and sicuro.distance_to(global_position) < 90.0: teletrasporta(sicuro); _t_rete = 0.0      # due volte di fila: li' sotto il pavimento non c'e' (dentro un muro). Si torna all'ultimo passo fatto
		else: _t_rete = 2.5
	_t_rete = maxf(_t_rete - dt, 0.0)
	var lim: float = G.mondo.meta - 25.0
	if absf(global_position.x) > lim or absf(global_position.z) > lim:
		global_position.x = clampf(global_position.x, -lim, lim); global_position.z = clampf(global_position.z, -lim, lim)
		_fuori -= dt
		if _fuori <= 0.0: _fuori = 12.0; G.ui.diario("La nebbia, qui, non ha un dietro. Meglio tornare verso terra.")

var _corsa := false
func _corre(i: Vector2) -> bool:
	## corsa a pressione continua, oppure un tocco per accenderla (si spegne quando ti fermi)
	if fermo: return false
	if int(G.opz.get("corsa", 0)) == 0 and not G.pad: return Input.is_action_pressed("corri")
	if Input.is_action_just_pressed("corri"): _corsa = not _corsa
	if i.length() < 0.15: _corsa = false
	return _corsa
func _acqua() -> float: return G.mare.livello(global_position.x, global_position.z) if G.mondo.altezza(global_position.x, global_position.z) < 1.4 else -100.0

func _a_piedi(dt: float) -> void:
	var i := input_mov(); var b := Basis(Vector3.UP, yaw); var d := b * Vector3(i.x, 0, i.y); var correre := _corre(i) or auto_corri
	var li := _acqua(); var prof := li - global_position.y; var nuota := prof > 1.15
	if nuota:
		if sella: smonta()
		if modo != "acqua": modo = "acqua"; if velocity.y < -3.0: G.suono.fai("s_tuffo", -4); Fx.spruzzo(get_parent(), Vector3(global_position.x, li, global_position.z), 0.6, Vector3.UP, 90.0)
		if (immerso or _t_tetto > 0.6 or ((Input.is_action_pressed("scendi") or auto_scendi) and not fermo and li - G.alt(global_position.x, global_position.z) > 2.6)) and prof > 1.0: _sotto(dt, i, li, correre); return
		var v := d * (4.6 if correre else 3.2); velocity.x = G.segui(velocity.x, v.x, 4, dt); velocity.z = G.segui(velocity.z, v.z, 4, dt); var su := (prof - 1.32) * 4.0
		var bordo := _sporgenza(d.normalized()) if d.length() > 0.2 and not fermo else -INF; _spinge = _spinge + dt if bordo > -INF and Vector2(get_real_velocity().x, get_real_velocity().z).length() < 1.2 else 0.0
		if (Input.is_action_pressed("salta") or auto_salta) and not fermo: su = maxf(su, 1.6); _spinge = maxf(_spinge, 1.0)
		if bordo > -INF and _spinge > 0.35: _spinge = 0.0; velocity = Vector3(d.x * 3.0, sqrt(36.0 * (bordo - global_position.y + 0.25)), d.z * 3.0); global_position.y += 0.12; modo = "piedi"; G.suono.fai("s_tuffo", -12, 1.4); move_and_slide(); return      # si tira su, anche solo spingendo contro la banchina
		velocity.y = G.segui(velocity.y, clampf(su, -2.5, 3.5), 5, dt); _sciacquo -= dt * d.length()
		if _sciacquo <= 0.0 and d.length() > 0.2: _sciacquo = 0.85; G.suono.fai("s_bracciata", -10)
		floor_snap_length = 0.0; move_and_slide(); floor_snap_length = 0.45; _t_tetto = _t_tetto + dt if prof > 2.2 and get_real_velocity().y < 0.25 else 0.0; return      # sotto uno scafo, o sotto la testa della tartaruga: da li' si esce nuotando
	if immerso: _emergi()
	if modo == "acqua": modo = "piedi"
	var a_terra := is_on_floor(); _coyote = 0.13 if a_terra else _coyote - dt; _salto_buf -= dt
	if ((Input.is_action_just_pressed("salta") and not fermo) or auto_salta): _salto_buf = 0.14
	var guado := clampf(prof / 1.1, 0.0, 1.0); var vm := ((19.0 if correre else 10.5) if sella else (VEL * 0.5 if G.occhio != null and G.occhio.attivo() else (CORSA if correre else VEL))) * lerpf(1.0, 0.45, guado) * (1.0 if G.dati.get("stivali", false) == false else 1.12) * (1.2 if G.lezioni and G.lezioni.effetti.has("vento") else 1.0)
	var acc := (2.6 if sella else 11.0) if a_terra else (1.0 if sella else 3.2)
	velocity.x = G.segui(velocity.x, d.x * vm, acc, dt); velocity.z = G.segui(velocity.z, d.z * vm, acc, dt)
	if _scatto > 0.0: _scatto -= dt; velocity.x = _dir_sc.x * 15.5; velocity.z = _dir_sc.z * 15.5; if _scatto <= 0.0: velocity.x *= 0.35; velocity.z *= 0.35
	if _salto_buf > 0.0 and _coyote > 0.0: velocity.y = SALTO * (1.32 if sella else (1.28 if G.erbario.ha("gatto") else 1.0)); _salto_buf = 0.0; _coyote = 0.0; G.suono.fai("s_salto", -12); a_terra = false; floor_snap_length = 0.0
	else: floor_snap_length = 0.45 if not sella else 0.9
	planata = false
	if not a_terra:
		velocity.y = maxf(velocity.y - 18.0 * dt, -46.0)
		if velocity.y < -2.6 and not sella and G.magia.conosce("ventus") and Input.is_action_pressed("salta") and not fermo: velocity.y = G.segui(velocity.y, -2.6, 9, dt); planata = true; var fd := b * Vector3(i.x, 0, i.y); velocity.x = G.segui(velocity.x, fd.x * 9.0, 1.4, dt); velocity.z = G.segui(velocity.z, fd.z * 9.0, 1.4, dt)
		_aria += dt
	else:
		if _aria > 0.32:
			G.suono.fai("s_atterra", clampf(-16 + absf(_vel_y_prima) * 0.7, -16, -2)); scossa = maxf(scossa, clampf(absf(_vel_y_prima) * 0.012, 0, 0.3))
			if _vel_y_prima < (-19.0 if not sella else -24.0) and prof < 0.3: colpisci((absf(_vel_y_prima) - 17.0) * 5.0)
		_aria = 0.0
	_vel_y_prima = velocity.y
	_gradino(dt, d)
	move_and_slide()
	var v2 := Vector2(velocity.x, velocity.z).length()
	if a_terra and v2 > 0.6:
		_passi += v2 * dt; _bob += v2 * dt * 1.35
		if _passi > ((3.1 if correre else 2.4) if sella else (2.35 if correre else 1.75)): _passi = 0.0; G.suono.passo("acqua" if guado > 0.12 else superficie())
	_t_sic -= dt
	if a_terra and _t_sic <= 0.0 and guado < 0.1 and G.alt(global_position.x, global_position.z) > 0.8 and not (G.in_scuola() and G.scuola.dentro in ["cripta", "muto"] and G.scuola.to_local(global_position).y < -63.0 and G.scuola.dentro == "cripta"): _t_sic = 1.5; sicuro = global_position

func _sotto(dt: float, i: Vector2, li: float, correre: bool) -> void:
	## immersione: si nuota dove si guarda
	if not immerso:
		immerso = true; G.suono.fai("s_tuffo", -9, 0.8); motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; floor_snap_length = 0.0; velocity.y = minf(velocity.y, -1.6)
		if not G.dati.has("tuffato"): G.dati.tuffato = 1; G.ui.suggerisci("{avanti} nuoti dove guardi · {salta} risali · {scendi} scendi", 8.0)
	var gu := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch); var su := (1.0 if Input.is_action_pressed("salta") and not fermo else 0.0) - (1.0 if (Input.is_action_pressed("scendi") or auto_scendi) and not fermo else 0.0)
	var mira := gu * Vector3(i.x * 0.75, 0, i.y) * (6.6 if correre else 4.3) + Vector3.UP * (su * 3.6 + 0.10) + spinta_sub; velocity = velocity.lerp(mira, 1.0 - exp(-dt * 2.6)); spinta_sub = spinta_sub.lerp(Vector3.ZERO, 1.0 - exp(-dt * 1.5))
	move_and_slide(); _sciacquo -= dt * (0.4 + velocity.length() * 0.2); _bolle_t -= dt
	if _sciacquo <= 0.0 and i.length() > 0.2: _sciacquo = 1.1; G.suono.fai("s_bracciata", -17, 0.6)
	if _bolle_t <= 0.0: _bolle_t = randf_range(1.6, 3.4); bolle(cam.global_position + guarda() * 0.5 - Vector3(0, 0.25, 0), 7)
	if G.dati.get("bolla", false): fiato = 100.0
	else:
		fiato = maxf(fiato - dt * 3.4, 0.0)
		if fiato <= 0.0: _t_fiato -= dt; if _t_fiato <= 0.0: _t_fiato = 0.9; colpisci(9.0)
	if global_position.y + OCCHI > li - 0.10 and su >= 0.0 and velocity.y > -0.6: _emergi()

func bolle(p: Vector3, n := 7, dim := 0.07) -> void:
	Fx.emetti(G.magia, {"pos": p, "una": true, "n": n, "vita": 2.6, "m": Fx.mat(1, 0.55), "dim": dim, "vel": 0.3, "vel2": 0.9, "dir": Vector3.UP, "spread": 40, "forma": 0.12, "grav": Vector3(0, 1.5, 0), "damp": 0.5, "col": [Color(0.75, 0.95, 1, 0.55), Color(0.8, 1, 1, 0.5), Color(0.8, 1, 1, 0)], "scala": [0.5, 1.0, 1.5]})

func _emergi() -> void:
	immerso = false; _t_tetto = 0.0; spinta_sub = Vector3.ZERO; motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED; floor_snap_length = 0.45; G.suono.fai("s_bracciata", -9, 0.8)

func _sporgenza(d: Vector3) -> float:
	## c'e' un bordo davanti (uno scoglio, una banchina) su cui tirarsi fuori dall'acqua? A che altezza
	var o := global_position + d * 0.95; var li := _acqua(); var sp := get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.create(Vector3(o.x, li + 2.3, o.z), Vector3(o.x, li - 1.2, o.z), 1); q.exclude = [get_rid()]; var h := sp.intersect_ray(q)
	if not h or h.normal.y < 0.55 or h.position.y < global_position.y + 0.35 or h.position.y > li + 1.95: return -INF
	q.from = h.position + Vector3(0, 0.1, 0); q.to = h.position + Vector3(0, 1.75, 0)
	return -INF if sp.intersect_ray(q) or test_move(global_transform, Vector3(0, h.position.y - global_position.y + 0.1, 0)) else h.position.y
var _spinge := 0.0                 # da quanto si nuota contro un bordo

func _gradino(dt: float, d: Vector3) -> void:
	## sale i gradini bassi senza saltare
	if not is_on_floor() or d.length() < 0.1: return
	var passo := d.normalized() * maxf(0.12, Vector2(velocity.x, velocity.z).length() * dt + 0.06); var t := global_transform
	if not test_move(t, passo): return
	var su := t.translated(Vector3(0, 0.46, 0))
	if test_move(t, Vector3(0, 0.46, 0)) or test_move(su, passo): return
	var k := KinematicCollision3D.new(); var av := su.translated(passo)
	if test_move(av, Vector3(0, -0.5, 0), k) and k.get_normal().y > 0.72: global_position.y += 0.46 + k.get_travel().y + 0.01

func superficie() -> String:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position - Vector3(0, 0.4, 0), 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r and not r.collider.has_meta("suolo"):
		if G.in_scuola(): return "legno" if G.scuola.dentro in ["biblioteca", "duelli", "comune", "studio"] or (G.scuola.dentro == "scale" and absf(G.scuola.to_local(global_position).y - 7.0) < 0.3) else ("acqua" if G.scuola.dentro == "muto" else "pietra")
		var n: String = String(r.collider.get_parent().name).to_lower()
		return "legno" if n.contains("molo") or n.contains("capanna") or n.contains("faro") or n.contains("passerella") or n.contains("taverna") or n.contains("bottega") else "pietra"
	var x := global_position.x; var z := global_position.z; var c: Color = G.mondo.controllo(x, z); var b: Color = G.mondo.bioma(x, z)
	if b.b > 0.4: return "neve"
	if c.g > 0.4 or G.mondo.normale(x, z).y < 0.78: return "pietra"
	if global_position.y < 2.4 and b.g < 0.4: return "sabbia"
	return "sabbia" if c.r > 0.55 else "erba"

func _in_barca(_dt: float) -> void: velocity = Vector3.ZERO; global_position = G.barca.posto(); reset_physics_interpolation()

func _a_bordo(dt: float) -> void:
	## seduto sulla barca di un amico
	velocity = Vector3.ZERO; var T = G.insieme.sedile(0) if G.insieme else null; if T == null: G.insieme.scendi(true) if G.insieme else null; return
	global_position = T.origin; reset_physics_interpolation(); _cig -= dt; if _cig <= 0.0: _cig = randf_range(3.0, 7.0); G.suono.fai("s_cigolio", -16, randf_range(0.7, 1.1))
var _cig := 3.0

func _in_scopa(dt: float) -> void:
	var i := input_mov(); var dir := -cam.global_basis.z; var lat := cam.global_basis.x; var gv: int = G.magia.grado("volatus"); var vm := (34.0 if (Input.is_action_pressed("corri") or auto_corri) else 17.0) * (1.0 + (0.14 if gv >= 1 else 0.0) + (0.16 if gv >= 3 else 0.0)); G.magia.Arte.usa("volatus", velocity.length() * dt / 55.0)
	var su := (1.0 if Input.is_action_pressed("salta") and not fermo else 0.0) - (1.0 if Input.is_action_pressed("scendi") and not fermo else 0.0)
	var mira := dir * -i.y * vm + lat * i.x * vm * 0.55 + Vector3.UP * su * 11.0; v_scopa = v_scopa.lerp(mira, 1.0 - exp(-dt * 1.9)); velocity = v_scopa; floor_snap_length = 0.0; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var y0 := maxf(G.alt(global_position.x, global_position.z), 0.0); if global_position.y > 520.0: velocity.y = minf(velocity.y, maxf((560.0 - global_position.y) * 0.4, -45.0))
	move_and_slide(); v_scopa = velocity
	if global_position.y < y0 + 0.7: global_position.y = G.segui(global_position.y, y0 + 0.7, 12, dt); v_scopa.y = maxf(v_scopa.y, 0.0)
	mana = minf(mana + dt * (2.0 if gv < 4 else 9.0), mana_max)

func sali_scopa() -> void:
	if modo == "barca" or modo == "scopa": return
	smonta()
	modo = "scopa"; v_scopa = velocity + Vector3.UP * 5.0; scopa = Mats.scena("oggetti/scopa"); cam.add_child(scopa); scopa.position = Vector3(0, -0.50, -0.35); scopa.scale = Vector3(1.7, 1.7, 1.0); scopa.rotation_degrees.x = 9.0; Fx.magia_aria(scopa, Color(0.7, 0.6, 1.0), 0.3, 18); if G.magia.grado("volatus") >= 4: Fx.emetti(scopa, {"n": 60, "vita": 1.8, "m": Fx.mat(3, 3.4), "dim": 0.11, "vel": 0.2, "vel2": 0.9, "forma": 0.35, "pos": Vector3(0, 0, 0.9), "col": [Color(1.0, 0.95, 0.7), Color(0.75, 0.65, 1.0), Color(0.6, 0.5, 1.0, 0)], "aabb": 40.0}); G.suono.fai("s_volatus", -3); G.ui.suggerisci("{avanti} per volare dove guardi · {salta} sali · {scendi} scendi · {corri} più veloce", 7.0)

func scendi_scopa() -> void:
	if modo != "scopa": return
	modo = "piedi"; motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED; velocity = v_scopa * 0.5; if scopa: scopa.queue_free(); scopa = null; _aria = 0.0; _vel_y_prima = 0.0

func _process(dt: float) -> void:
	if G.mondo == null: return
	_agg_cam(dt)

func _agg_cam(dt: float, subito := false) -> void:
	var p := global_position if subito else get_global_transform_interpolated().origin
	if p.distance_squared_to(global_position) > 36.0: p = global_position      # subito dopo un salto la posizione interpolata puo' essere ancora quella vecchia
	_alto = G.segui(_alto, 1.12 if sella else 0.0, 7, dt) if not subito else (1.12 if sella else 0.0); var my := p.y + (OCCHI + _alto) * (taglia if modo in ["piedi", "seduto"] else 1.0); _cam_y = my if subito or modo != "piedi" or absf(my - _cam_y) > 1.2 else G.segui(_cam_y, my, 22, dt)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch); var don := float(G.opz.get("dondolio", 1.0)); var bo := sin(_bob * 2.0) * 0.022 * don; var bx := cos(_bob) * 0.016 * don
	if modo == "barca": var q: Basis = G.barca.inclinazione(); b = q * b; p = G.barca.posto_vis(); _cam_y = p.y + 1.25
	elif modo == "bordo":
		var T = G.insieme.sedile(0); if T != null: yaw += G.insieme.gira(); b = Basis().slerp((T as Transform3D).basis * Basis(Vector3.UP, -G.insieme.verso()), 0.45) * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch); p = T.origin; _cam_y = p.y + 1.20
	scossa = maxf(scossa - dt * 1.4, 0.0); var s := scossa * scossa; var t := Time.get_ticks_msec() * 0.001; var sh := Vector3(sin(t * 47.0), sin(t * 53.0 + 1.0), 0) * s * 0.12 * float(G.opz.get("scossa", 1.0))
	if sella and is_instance_valid(cavallo): _agg_cavallo(p, dt)
	_sed = float(modo == "seduto") if subito else G.segui(_sed, float(modo == "seduto"), 5, dt); var oc := Vector3(p.x, _cam_y, p.z); if _sed > 0.002 and sede != Vector3.INF: oc = oc.lerp(sede + Vector3(0, 0.76, 0), _sed)
	cam.global_transform = Transform3D(b, oc + b * Vector3(bx, bo, 0) + b * sh)
	_incl = G.segui(_incl, 0.0, 5, dt); if absf(_incl) > 0.001: cam.rotate_object_local(Vector3.BACK, _incl)
	if modo == "scopa": var roll := clampf(-v_scopa.dot(cam.global_basis.x) * 0.012, -0.35, 0.35); cam.rotate_object_local(Vector3.BACK, roll)
	var corre := Vector2(velocity.x, velocity.z).length() > 6.2; var gal := clampf(Vector2(velocity.x, velocity.z).length() - 9.0, 0, 10) * 0.7 if sella else 0.0; var fv: float = float(G.opz.get("fov", 72.0)) + (5.0 + gal if corre and modo == "piedi" else 0.0) + (clampf(v_scopa.length() - 12.0, 0, 22) * 0.55 if modo == "scopa" else 0.0); _fov = G.segui(_fov, fv, 5, dt); cam.fov = _fov if G.occhio == null else G.occhio.campo(_fov)
	vento_volo = G.segui(vento_volo, clampf((v_scopa.length() if modo == "scopa" else (9.0 if planata else 0.0)) / 36.0, 0, 0.6), 3, dt)
	# la mano: segue lo sguardo con il suo peso, si abbassa quando non serve
	_lancio = maxf(_lancio - dt * 1.4, 0.0); var nas: bool = (fermo and not mostra_mano) or (G.occhio != null and G.occhio.attivo()) or (modo == "acqua" and not immerso) or (G.dati.get("incantesimi", []) as Array).is_empty(); _abbassa = G.segui(_abbassa, 1.0 if nas else 0.0, 7, dt)
	var vc: Vector3 = cam.global_basis.inverse() * (v_scopa if modo == "scopa" else velocity); var bg := 1.0 if modo == "acqua" or immerso else (0.6 if G.cielo and G.cielo.pioggia.emitting else 0.0)
	braccia.aggiorna(dt, {"giro": _giro, "vel": vc, "passo": _bob, "corsa": 1.0 if corre and modo == "piedi" and _lancio <= 0.0 else 0.0, "abbassa": _abbassa, "tiene": G.magia != null and G.magia.trattiene(), "vento": vento_volo * 2.0, "bagna": bg}); _giro = Vector2.ZERO
	if G.cielo: G.cielo.sotto = cam.global_position.y < (G.mare.livello(cam.global_position.x, cam.global_position.z) if G.alt(cam.global_position.x, cam.global_position.z) < 0.5 else -100.0) - 0.05
