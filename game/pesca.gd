extends Node3D
## La pesca: si lancia, si aspetta, si ferra al momento giusto e poi si discute col pesce.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Testi = preload("res://game/testi_inc.gd")
const Testi3 = preload("res://game/testi3.gd")
const Diario = preload("res://game/diario.gd")
const TIRO := 0.42                 # scala della canna
var stato := ""                    # lancio, attesa, abbocca, lotta, preso
var canna: Node3D
var filo: MeshInstance3D
var _im: ImmediateMesh
var gall: Node3D
var meta := Vector3.ZERO           # dove sta il galleggiante
var _t := 0.0
var _tc := 0.0
var _finte := 0.0
var _giu := 0.0                    # quanto e' sotto il galleggiante
var chi := ""
var peso := 0.0
var errori := 0
var _pesce: Node3D
var _flette := 0.0
var PESCI: Dictionary = Testi.PESCI.merged(Testi3.PESCI3)
var auto := false                  # le prove automatiche tirano su da sole

func svuota() -> void: _riponi(); stato = ""
func si_puo() -> bool: return G.dati.has("canna") and G.pg.modo == "piedi" and not G.pg.sella and not G.pg.fermo and G.suono.combatti <= 0.0 and not G.in_scuola() and G.mondo.nome != "isola" and G.cielo.interno < 0.5 and not (G.barca.pronta and G.barca.global_position.distance_to(G.pg.global_position) < 7.0)      # accanto alla barca il tasto serve per salire

func _acqua() -> Vector3:
	## un punto d'acqua davanti a chi guarda, abbastanza fondo
	var o: Vector3 = G.pg.global_position; var d: Vector3 = G.pg.guarda(); d.y = 0; d = d.normalized()
	if o.y > 6.5: return Vector3.INF
	for r in [5.0, 7.0, 9.5, 12.0]: var p: Vector3 = o + d * (r as float); if G.alt(p.x, p.z) < -0.55: return Vector3(p.x, 0.0, p.z)
	return Vector3.INF

func _process(dt: float) -> void:
	if G.gioco == null or not G.gioco.in_gioco: return
	if stato == "":
		_tc -= dt; if _tc > 0.0: return
		_tc = 0.35; var p := _acqua() if si_puo() else Vector3.INF
		if p != Vector3.INF: G.gioco.interagibile("pesca", p, 14.0, "Pesca", func(): comincia(_acqua()))
		elif G.gioco.ha_interagibile("pesca"): G.gioco.togli_interagibile("pesca")
		return
	_t -= dt; _flette = G.segui(_flette, 0.0, 3, dt)
	match stato:
		"lancio":
			var k := clampf(1.0 - _t / 0.85, 0.0, 1.0); gall.global_position = _punta().lerp(meta, k) + Vector3(0, sin(k * PI) * 2.6, 0)
			if _t <= 0.0: stato = "attesa"; _t = randf_range(3.0, 9.0) if not auto else 0.3; _finte = randf_range(0.8, 2.5); G.suono.qui("s_tuffo", meta, -8, 1.7, 12); _cerchi(meta)
		"attesa":
			_finte -= dt; if _finte <= 0.0 and _t > 0.9: _finte = randf_range(1.2, 3.0); _giu = 0.45; G.suono.qui("s_bracciata", meta, -22, 2.0, 10)
			if _t <= 0.0: stato = "abbocca"; _t = 1.15 if not auto else 0.4; _giu = 1.0; G.suono.qui("s_tuffo", meta, 0, 1.3, 14); G.ui.segnala("Adesso!", Color(1.0, 0.88, 0.5)); _cerchi(meta); G.ui.suggerisci("{lancia} per ferrare", 1.2)
		"abbocca":
			_giu = 1.0; if auto and _t < 0.3: _ferra()
			elif _t <= 0.0: _via("Se n'è andato. Con l'esca, il che è scortese.")
		"lotta":
			var q: Dictionary = G.ui.quadrante; if q.is_empty(): return
			q.a = wrapf(q.a + q.v * dt, -PI, PI); _giu = 0.8 + sin(int(Engine.get_process_frames() * 41.6667) * 0.012) * 0.4; meta += Vector3(sin(int(Engine.get_process_frames() * 41.6667) * 0.0031), 0, cos(int(Engine.get_process_frames() * 41.6667) * 0.0023)) * dt * 0.9; _flette = 0.7 + 0.2 * sin(int(Engine.get_process_frames() * 41.6667) * 0.009)
			if auto and absf(wrapf(q.a - q.z, -PI, PI)) < q.l * 0.3: _tira()
			if randf() < dt * 2.0: _cerchi(meta)
		"preso": if _pesce: _pesce.rotation.y += dt * 0.7; if auto and _t < 0.0: _posa_pesce()
	if gall and stato != "lancio" and stato != "preso": _giu = G.segui(_giu, 0.0, 5, dt) if stato == "attesa" else _giu; gall.global_position = Vector3(meta.x, G.mare.livello(meta.x, meta.z) + 0.05 - _giu * 0.22, meta.z)
	if canna: canna.rotation.x = -0.95 - _flette * 0.45; _disegna_filo()

func tasto(e: InputEvent) -> void:
	## arriva da gioco.gd finche' si pesca
	if e is InputEventMouseMotion: return
	if e.is_action_pressed("lancia") or (stato == "preso" and (e.is_action_pressed("usa") or e.is_action_pressed("salta"))):
		match stato:
			"attesa": _via("Troppo presto. I pesci sentono l'impazienza.")
			"abbocca": _ferra()
			"lotta": _tira()
			"preso": if _t < 0.0: _posa_pesce()
	elif (e.is_action_pressed("usa") or e.is_action_pressed("ui_cancel")) and stato in ["attesa", "abbocca", "lotta"]: _via("")

# ---------- le mosse
func comincia(p: Vector3) -> void:
	if p == Vector3.INF or stato != "" or not si_puo(): return
	G.gioco.togli_interagibile("pesca"); G.pg.fermo = true; stato = "lancio"; _t = 0.85; meta = p; errori = 0; G.suono.fai("s_vis_lancio", -12, 1.6)
	canna = Mats.scena("oggetti/canna_pesca"); G.pg.cam.add_child(canna); canna.scale = Vector3.ONE * TIRO; canna.position = Vector3(0.30, -0.34, -0.62); canna.rotation = Vector3(-0.95, 0.10, 0.05); for m in canna.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gall = Node3D.new(); add_child(gall); var s := SphereMesh.new(); s.radius = 0.085; s.height = 0.17; s.material = Mats.piatto(Color(0.85, 0.10, 0.06), "", 0.35); var g := MeshInstance3D.new(); g.mesh = s; gall.add_child(g); var c := CylinderMesh.new(); c.top_radius = 0.012; c.bottom_radius = 0.02; c.height = 0.22; c.material = Mats.piatto(Color(0.95, 0.93, 0.88), "", 0.5); var h := MeshInstance3D.new(); h.mesh = c; h.position.y = 0.14; gall.add_child(h); gall.global_position = _punta()
	_im = ImmediateMesh.new(); filo = MeshInstance3D.new(); filo.mesh = _im; filo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.9, 0.93, 0.95, 0.65); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; filo.material_override = m; add_child(filo)
	G.ui.suggerisci("Aspetta che il galleggiante vada giù, poi {lancia}. {usa} per smettere", 5.0)

func _punta() -> Vector3: return canna.to_global(Vector3(0, 4.9, 0)) if canna else G.pg.cam.global_position
func _disegna_filo() -> void:
	_im.clear_surfaces(); if gall == null: return
	var a := _punta(); var b := gall.global_position + Vector3(0, 0.2, 0); var cam: Vector3 = G.pg.cam.global_position; var cala := 0.9 if stato in ["attesa", "lancio"] else 0.08; _im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 21: var k := i / 20.0; var v := a.lerp(b, k) - Vector3(0, sin(k * PI) * cala, 0); var l := (b - a).cross(cam - v).normalized() * (0.0025 + 0.0012 * v.distance_to(cam) * 0.6); _im.surface_add_vertex(v + l); _im.surface_add_vertex(v - l)
	_im.surface_end()
func _cerchi(p: Vector3) -> void: Fx.emetti(self, {"pos": Vector3(p.x, G.mare.livello(p.x, p.z) + 0.05, p.z), "una": true, "n": 14, "vita": 0.8, "m": Fx.mat(0, 0.9), "dim": 0.10, "vel": 0.8, "vel2": 2.0, "dir": Vector3.UP, "spread": 50, "grav": Vector3(0, -6, 0), "col": [Color(0.85, 0.95, 1.0, 0.8), Color(0.85, 0.95, 1.0, 0)]})

static func acque(p: Vector3) -> String:
	if G.mondo.nome == "arcipelago": return "isole"
	if Vector2(p.x - G.luoghi.P.lago.x, p.z - G.luoghi.P.lago.z).length() < 420.0: return "lago"
	return "palude" if G.mondo.bioma(p.x, p.z).g > 0.35 else "mare"
func _scegli() -> String:
	var dove := acque(meta); var h: float = G.cielo.ora; var l := []; var tot := 0.0
	for k in Testi.PESCI:
		var q: Array = PESCI[k]; if not (dove in q[1] or (dove == "isole" and "mare" in q[1] and k != "vecchio")): continue
		var a: float = q[2][0]; var b: float = q[2][1]; if not ((h >= a and h <= b) if a < b else (h >= a or h <= b)): continue
		if k == "vecchio" and (Vector2(meta.x - G.luoghi.P.molo.x, meta.z - G.luoghi.P.molo.z).length() > 120.0 or (G.dati.get("pesci", {}) as Dictionary).size() < 7): continue
		l.append([k, float(q[3])]); tot += float(q[3])
	var r := randf() * tot
	for q in l: r -= q[1]; if r <= 0.0: return q[0]
	return "triglia" if dove == "mare" else ("carpa" if dove == "lago" else "blob")

func _ferra() -> void:
	chi = _scegli(); var q: Array = PESCI[chi]; var k := pow(randf(), 1.8); peso = snappedf(lerpf(q[4][0], q[4][1], k), 0.1); peso = maxf(peso, 0.1); var dur := 1.0 - float(q[3]); stato = "lotta"; errori = 0; _flette = 1.0; G.suono.qui("s_bracciata", meta, 0, 1.4, 14)
	G.ui.quadrante = {"a": 0.0, "z": 1.4, "l": lerpf(1.05, 0.55, dur), "v": lerpf(2.2, 3.9, dur) + k * 0.5, "n": 0, "tot": 2 + int(round(dur * 3.5 + k))}; G.ui.suggerisci("{lancia} quando la lancetta è sul verde", 5.0)
func _tira() -> void:
	var q: Dictionary = G.ui.quadrante; if q.is_empty(): return
	if absf(wrapf(q.a - q.z, -PI, PI)) < q.l * 0.5 + 0.06:
		q.n += 1; q.z = wrapf(q.z + randf_range(1.8, 4.2), -PI, PI); q.v = absf(q.v) * 1.06 * (-1.0 if randf() < 0.35 else 1.0); G.suono.fai("s_mulinello", -7, 0.9 + q.n * 0.07); _flette = 1.0; var v: Vector3 = G.pg.global_position - meta; v.y = 0; meta += v.normalized() * minf(1.1, maxf(v.length() - 3.4, 0.0))
		if q.n >= q.tot: _preso()
	else:
		errori += 1; G.suono.fai("s_vuoto", -6); G.ui.segnala(["Tira più di te", "Il filo canta…"][mini(errori - 1, 1)], Color(1.0, 0.7, 0.5)); if errori >= 3: _via("Il filo si è spezzato. Era grosso. Sono sempre grossi, quelli che scappano.")

func _preso() -> void:
	G.ui.quadrante = {}; stato = "preso"; _t = 0.8; G.suono.fai("s_tuffo", -4, 1.4); G.suono.fai("s_forziere", -6, 1.2); var q: Array = PESCI[chi]; if not G.dati.has("pesci"): G.dati.pesci = {}
	var r: Dictionary = G.dati.pesci.get(chi, {"n": 0, "p": 0.0}); var nuovo := int(r.n) == 0; var rec := peso > float(r.p) and not nuovo; r.n = int(r.n) + 1; r.p = maxf(float(r.p), peso); G.dati.pesci[chi] = r; G.dati.pescati = int(G.dati.get("pescati", 0)) + 1
	gall.visible = false; filo.visible = false; _pesce = Node3D.new(); G.pg.cam.add_child(_pesce); _pesce.position = Vector3(-0.40, 0.34, -1.5); var m := Mats.scena("pesci/" + String(q[5])); _pesce.add_child(m); m.scale = Vector3.ONE * clampf(0.075 + 0.030 * log(1.0 + peso), 0.075, 0.20); var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; ap.get_animation("Fish_Armature|Out_Of_Water").loop_mode = Animation.LOOP_LINEAR; ap.play("Fish_Armature|Out_Of_Water"); _pesce.rotation.y = 0.9
	var lu := OmniLight3D.new(); lu.light_energy = 1.3; lu.omni_range = 3.0; lu.light_color = Color(1.0, 0.94, 0.82); _pesce.add_child(lu); lu.position = Vector3(0.5, 0.8, 0.9); Fx.emetti(_pesce, {"n": 30, "vita": 0.8, "una": true, "m": Fx.mat(0, 1.2), "dim": 0.03, "vel": 0.4, "vel2": 1.4, "grav": Vector3(0, -3, 0), "col": [Color(0.8, 0.95, 1.0), Color(0.8, 0.95, 1.0, 0)]})
	G.ui.titolo(q[0], "%s kg%s" % [str(peso).replace(".", ","), "  ·  nuova specie" if nuovo else ("  ·  il più grande finora" if rec else "")], 3.4); G.ui.suggerisci("«%s»" % q[6], 6.0); var mo := maxi(1, int(round((2.0 + peso * 0.35) * (1.0 + (1.0 - float(q[3])) * 2.0)))) + (10 if nuovo else 0); G.gioco.monete(mini(mo, 80))
	var pr := 0; for k in Testi.PESCI: pr += int(G.dati.pesci.has(k))
	if Testi3.PESCI3.keys().all(func(k): return G.dati.pesci.has(k)) and not G.dati.get("pescatore3", false): G.dati.pescatore3 = true; G.pg.vita_max += 10; G.dati.vita_max = G.pg.vita_max; G.ui.notifica("Tutti i pesci delle Isole: +10 vita"); G.ui.diario("Quattro pesci che non stanno in nessun libro. Adesso stanno in questo.")
	if pr == Testi.PESCI.size() and not G.dati.get("pescatore", false): G.dati.pescatore = true; G.pg.mana_max += 20; G.dati.mana_max = G.pg.mana_max; G.ui.notifica("Tutte e quattordici le specie: +20 mana"); G.ui.diario("Quattordici su quattordici. Nando dice che adesso il mare sa come ti chiami.")
func _posa_pesce() -> void: _riponi(); stato = ""; _tc = 0.8; G.pg.fermo = false; G.gioco.salva()
func _via(t: String) -> void: G.ui.quadrante = {}; _riponi(); stato = ""; _tc = 0.8; G.pg.fermo = false; if t != "": G.ui.diario(t)
func _riponi() -> void:
	for n in [canna, gall, filo, _pesce]: if n and is_instance_valid(n): n.queue_free()
	canna = null; gall = null; filo = null; _pesce = null

# ---------- la pagina del diario
func pagina(u, c: Container) -> void:
	var g: GridContainer = Diario._griglia(c, 2); var w := (Diario.L - 14.0) / 2.0 - 12.0; var pe: Dictionary = G.dati.get("pesci", {}); var dove := {"mare": "mare", "lago": "Lago Specchio", "palude": "Fangombra", "isole": "Isole Senza Nome"}
	for k in PESCI:
		var q: Array = PESCI[k]; var ha: bool = pe.has(k); if not ha and "isole" in q[1] and not G.dati.has("visti3"): continue
		var b: VBoxContainer = Diario.riquadro(u, g, w, ha); var h := HBoxContainer.new(); b.add_child(h); var n: Label = u._lab(q[0] if ha else "· · ·", 23, Color.WHITE if ha else Color(1, 1, 1, 0.3), u.f_bold); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(n)
		if ha: h.add_child(u._lab("%s kg   × %d" % [str(snappedf(float(pe[k].p), 0.1)).replace(".", ","), int(pe[k].n)], 19, u.ORO, u.f_cors)); b.add_child(Diario.testo(u, q[6], 18, Color(1, 1, 1, 0.75), u.f_testo, w - 40))
		b.add_child(u._lab(", ".join((q[1] as Array).map(func(z): return dove[z])) + ("" if q[2][0] == 0 else "  ·  dalle %d alle %d" % [q[2][0], q[2][1]]), 16, Color(1, 1, 1, 0.45), u.f_cors))
