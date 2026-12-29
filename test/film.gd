extends Node
## Le riprese del filmato, girate dentro il gioco vero.
##   -- scene=alba,vela [q=3] [foto=3] [dove=/tmp/film]      (le riprese: con --write-movie dove/f.png, 24 al secondo)
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Scene = preload("res://game/scene.gd")
const Scene3 = preload("res://game/scene3.gd")
const Amico = preload("res://game/amico.gd")
const Scia = preload("res://test/scia.gd")
const FPS := 24.0
const CODA := 0.42
const ISOLA := ["nave1", "nave2", "affonda", "spiaggia", "lux"]
const ARCI := ["tarta1", "tarta3", "vulcano", "muta1", "muta2", "sfida", "lanterne", "insieme", "sommersa", "fari"]
const CASA := ["scale", "pozioni", "biblioteca", "duello"]
var opz := {"scene": "", "q": "3", "foto": "0", "dove": "/tmp/film"}
var g: Node; var r: Node; var cam: Camera3D; var att := CameraAttributesPractical.new(); var scia: CompositorEffect
var t := 0.0; var scelta := {}; var _mano := 0.0
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func adesso() -> int: return int(Engine.get_process_frames() * 41.6667)

class Cine extends "res://game/regia.gd":
	var film: Node
	func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; attiva = true
	func _input(_e: InputEvent) -> void: pass
	func _process(dt: float) -> void: for n in _attori.values(): if is_instance_valid(n) and n.has_meta("volto"): n.get_meta("volto").agg(dt, Vector3.INF, n)
	func si_puo() -> bool: return true
	func parla(_c: String, _t: String, _d := 0.0) -> void: pass
	func gira(piani: Array, opz := {}) -> void: await film.da_scena(piani, opz)

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); opz[a.left(i)] = a.substr(i + 1)
	seed(7); var vp := get_viewport(); vp.disable_3d = true; G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g)
	for k in [["qualita", int(opz.q)], ["scala", 1.0], ["fluido", false], ["difficolta", 0], ["scene", 0], ["lampi", false]]: G.opz[k[0]] = k[1]
	for b in ["Musica", "Voci"]: AudioServer.set_bus_mute(AudioServer.get_bus_index(b), true)
	if opz.has("solosuono"): AudioServer.set_bus_volume_db(0, float(opz.solosuono))
	r = Cine.new(); r.film = self; add_child(r); G.regia = r
	cam = Camera3D.new(); add_child(cam); cam.cull_mask = 0x7FFFF; cam.far = 9000; cam.near = 0.06; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.attributes = att; scia = Scia.new(); var co := Compositor.new(); co.compositor_effects = [load("res://game/igiene.gd").new(), scia]; cam.compositor = co
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, true); RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	var mappa := ""; DirAccess.make_dir_recursive_absolute(opz.dove)
	for n in String(opz.scene).split(",", false):
		var m: String = "isola" if n in ISOLA else ("arcipelago" if n in ARCI else "brumaria")
		if m != mappa: mappa = m; await _apri(m)
		var ms := Time.get_ticks_msec(); print("SCENA ", n); G.cielo.cielo_scena = -1.0; G.cielo.aurora = 0.0; G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0; G.cielo.nebbia_mira = 0.0; G.cielo.nebbia_extra = 0.0; G.cielo.sotto = false; G.cielo.limpido = 0.0; G.cielo.fosco = 0.0; G.pg.scossa = 0.0; scelta = {}
		if G.in_scuola() and not n in CASA: G.scuola.dentro = ""; G.scuola._mondo_visibile(true); G.cielo.scuola(false, {}); G.cielo.interno = 0.0
		_n = n; var d = await call("s_" + n); if d is Dictionary and not d.is_empty(): await gira(d)
		vp.disable_3d = true; G.vista = Vector3.INF; if is_instance_valid(r.scena): r.scena.queue_free()
		r.scena = null; r._attori.clear(); G.nemici.svuota(); G.magia.svuota_effetti(); await fr(4); print("FATTA ", n, " in ", (Time.get_ticks_msec() - ms) / 1000, " s")
	print("FINE"); OS.kill(OS.get_process_id())

func _apri(m: String) -> void:
	G.dati = {"tappa": {"isola": "tobia", "brumaria": "libero", "arcipelago": "libero"}[m], "incantesimi": G.magia.ORDINE.duplicate(), "mappa": m, "bacchetta": 0 if m == "isola" else 1, "nome": "Davide", "ora": 9.0, "sigilli": ["a", "b", "c"], "casa": 1, "cavallo": true, "mana_max": 400.0, "vita_max": 400.0, "maestria": {"ignis": 260, "gelum": 200, "fulgur": 260, "vis": 200, "ventus": 200, "scutum": 260}, "mago": {"veste": 0, "legno": 0, "pelle": 1}, "libro": 3, "nomi3": ["ancora", "dondola", "promessa", "vetriola", "altomare", "ultima"], "nome_isola": "Casa Storta", "sveglio2": true, "sveglio3": true, "visti": [], "inc": {}}
	await g._carica_mappa(m); var p: Vector3 = G.luoghi.P[{"brumaria": "portolume", "arcipelago": "molo"}.get(m, "inizio")]; G.dati.pos = [p.x, G.alt(p.x, p.z), p.z]; await g._entra(); g.applica_opzioni("*")
	var vp := get_viewport(); vp.msaa_3d = Viewport.MSAA_DISABLED;      # con quella accesa la profondita' non arriva alla scia e al fuoco: i bordi li leviga la risoluzione piu' alta
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300); vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; vp.use_debanding = true; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0
	G.nemici.liberi = false; G.cielo.scorre = false; G.ui.visible = false; G.pg.fermo = true; G.pg.intoccabile = 1e9; G.pg.braccia.visible = false; await fr(10); print("APERTA ", m, " memoria ", OS.get_static_memory_usage() / 1048576)

# ---------- la cinepresa
func dolce(k: float, q := 1.0) -> float: return lerpf(k, k * k * (3.0 - 2.0 * k), q)
func curva(p: Array) -> Callable:
	var c := Curve3D.new(); for i in p.size(): var m: Vector3 = ((p[mini(i + 1, p.size() - 1)] as Vector3) - p[maxi(i - 1, 0)]) / 6.0; c.add_point(p[i], -m, m)
	var l := c.get_baked_length(); return func(k: float) -> Vector3: return c.sample_baked(l * clampf(k, 0.0, 1.0), true)
func S(x: float, y: float, z: float) -> Vector3: return Vector3(x, maxf(G.alt(x, z), 0.0) + y, z)      # tanto sopra il terreno, o sopra il mare
func sole(ora: float) -> Vector3: var a := (ora - 6.0) / 12.0 * PI; var v := Vector3(cos(a) * 0.86, 0, 0.38 + 0.12 * cos(a)); return v.normalized()
func ore(o: float, nubi := -1.0, mare := -1.0) -> void:
	G.cielo.ora = o; G.cielo.scorre = false; G.cielo._agg = 0.0; if nubi >= 0.0: G.cielo.cielo_scena = nubi
	if mare >= 0.0: G.mare.forza = mare; G.mare.forza_mira = mare

func _inquadra(d: Dictionary) -> void:
	var T: float = d.T; var k := clampf(t / T, 0.0, (T + CODA) / T); var kk: float = dolce(minf(k, 1.0), d.get("dolce", 0.0)) if k <= 1.0 else k; var q: Array = (d.cam as Callable).call(kk, t); var o: Vector3 = q[0]; var m: Vector3 = q[1]; var c := cam
	if d.get("fp", false): c = G.pg.cam
	else:
		var a: float = d.get("mano", 0.4); var s := t + float(d.get("seme", 3.0)) * 17.0; var v := (m - o).normalized(); var la := v.cross(Vector3.UP).normalized() if absf(v.y) < 0.99 else Vector3.RIGHT; var di := (m - o).length()
		if not d.get("libera", false) and not G.in_scuola(): o.y = maxf(o.y, maxf(G.alt(o.x, o.z), G.mare.livello(o.x, o.z) if G.alt(o.x, o.z) < 0.0 else -99.0) + 0.3)
		o += (la * (sin(s * 1.9) + 0.6 * sin(s * 3.3 + 1.0)) + Vector3.UP * (sin(s * 2.3 + 2.0) + 0.5 * sin(s * 4.1))) * 0.010 * a
		m += (la * (sin(s * 1.3 + 0.5) + 0.5 * sin(s * 2.9)) + Vector3.UP * (sin(s * 1.7) + 0.45 * sin(s * 3.7 + 0.7))) * 0.0022 * a * di
		var sc: float = G.pg.scossa; if sc > 0.0: G.pg.scossa = maxf(sc - 1.1 / FPS, 0.0); m += (la * sin(s * 41.0) + Vector3.UP * sin(s * 53.0)) * sc * sc * 0.016 * di
		cam.look_at_from_position(o, m, Vector3.UP if absf(v.y) < 0.995 else Vector3.RIGHT); if q.size() > 3: cam.rotate_object_local(Vector3.BACK, deg_to_rad(q[3]))
		cam.fov = q[2]; G.vista = o; g._segui_cam(o); if not d.has("sotto"): G.cielo.sotto = not G.in_scuola() and G.alt(o.x, o.z) < 0.5 and o.y < G.mare.livello(o.x, o.z) - 0.05
	var f = d.get("fuoco", null); if f is Callable: f = f.call(t)
	if f is Vector3: f = c.global_position.distance_to(f)
	scia.fuoco = float(f) if f != null else 0.0; scia.diaf = d.get("diaf", 0.01)

func gira(d: Dictionary) -> void:
	var vp := get_viewport(); var T: float = d.T; var prima: float = d.get("prima", 1.6); var fp: bool = d.get("fp", false); var ev: Array = (d.get("ev", []) as Array).duplicate(); ev.sort_custom(func(a, b): return a[0] < b[0]); var nf := int(opz.foto); var ist := []
	for i in nf: ist.append(snappedf(T * (0.04 + 0.92 * i / maxf(nf - 1, 1)), 1.0 / FPS))
	if fp: G.pg.cam.attributes = att; G.pg.cam.compositor = cam.compositor; G.pg.cam.current = true
	else: G.pg.set_process(false); G.pg.fermo = true; G.pg.braccia.visible = false; cam.current = true
	scia.forza = d.get("scia", 0.5); scia.vicino = 1.5 if fp else 0.0; _sog.clear(); t = 0.0; _inquadra(d); var o: Vector3 = (G.pg.cam if fp else cam).global_position; if not fp and d.get("io", true) and not G.in_scuola(): G.pg.global_position = o + Vector3(0, -40.0, 0)
	if not G.in_scuola(): G.mondo.aggiorna(o, true); G.flora.aggiorna(o, true); G.mare.segui(o)
	await fr(3); t = -prima; var caldo: float = float(d.get("caldo", 13)) / FPS; var pronto := false; var pz := String(opz.get("pezzo", "0/1")).split("/"); var tot := int(round((T + CODA) * FPS)); var da := float(tot * int(pz[0]) / int(pz[1])) / FPS; var fi := float(tot * (int(pz[0]) + 1) / int(pz[1])) / FPS
	if opz.has("banco"): await _banco(d); return
	if opz.has("varianti"): await _varianti(d); return
	var tg := String(opz.get("tagli", "")).split(";"); for q in tg: if q.get_slice("=", 0) == _nome() and q.contains("="): da = snappedf(float(q.get_slice("=", 1).get_slice("-", 0)), 1.0 / FPS); fi = snappedf(float(q.get_slice("=", 1).get_slice("-", 1)), 1.0 / FPS)
	while t < (fi - 0.25 / FPS if nf == 0 else ist[-1] + 1.5 / FPS):
		var gi := t >= da - caldo - 0.25 / FPS if nf == 0 else false; for i in ist: if t >= i - 8.0 / FPS and t <= i + 0.5 / FPS: gi = true
		if vp.disable_3d == gi: vp.disable_3d = not gi; scia.salta()
		var pieno: bool = (t >= da - 2.5 / FPS if nf == 0 else ist.any(func(i): return t >= i - 1.6 / FPS and t <= i + 0.5 / FPS)); vp.scaling_3d_scale = float(opz.get("punti", "1.5" if int(opz.q) >= 2 else "1.0")) if pieno else 0.25; G.cielo.luce.shadow_enabled = pieno
		while not ev.is_empty() and t >= float(ev[0][0]) - 0.5 / FPS: var e: Array = ev.pop_front(); (e[1] as Callable).call()
		if d.has("ogni"): (d.ogni as Callable).call(t)
		_inquadra(d); _segui_soggetti(d)
		if not pronto and t > da - 0.5 / FPS: pronto = true; print("PIANO ", _scritti(), " ", T, " ", Time.get_ticks_msec(), " ", da)
		if nf > 0: for i in nf: if absf(t - float(ist[i])) < 0.5 / FPS: await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [opz.dove, d.get("nome", _nome()), i], 0.93)
		await get_tree().process_frame; t += 1.0 / FPS
	if nf == 0: print("FINO ", _scritti(), " ", Time.get_ticks_msec())
	print("MEMORIA ", OS.get_static_memory_usage() / 1048576, " video ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)); G.pg.set_process(true)
func _varianti(d: Dictionary) -> void:
	## la stessa foto senza una cosa per volta: da dove viene la sfocatura?
	var vp := get_viewport(); vp.disable_3d = false; vp.scaling_3d_scale = 1.5; var t0 := float(opz.varianti)
	for q in [["tutto", func(): pass], ["senza_scia", func(): scia.forza = 0.0], ["senza_fuoco", func(): d.erase("fuoco"); scia.forza = 0.5], ["scala1", func(): vp.scaling_3d_scale = 1.0], ["senza_smaa", func(): vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED]]:
		(q[1] as Callable).call(); t = t0 - 3.0 / FPS
		for i in 4: _inquadra(d); _segui_soggetti(d); await get_tree().process_frame; t += 1.0 / FPS
		_inquadra(d); await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("%s/%s_%s.png" % [opz.dove, _nome(), q[0]])
func _banco(d: Dictionary) -> void:
	## quanto costa ogni cosa, un fotogramma per volta
	var vp := get_viewport(); t = 1.0; vp.disable_3d = false; vp.scaling_3d_scale = 1.0; for i in 6: _inquadra(d); await get_tree().process_frame
	var e: Environment = G.cielo.env; var prove := [["pieno", func(): pass], ["ombre4096", func(): RenderingServer.directional_shadow_atlas_set_size(4096, true)], ["ombre4096+msaa2", func(): vp.msaa_3d = Viewport.MSAA_2X], ["ombre4096+msaa0", func(): vp.msaa_3d = Viewport.MSAA_DISABLED], ["+senza_ssil", func(): e.ssil_enabled = false], ["+senza_nebbia", func(): e.volumetric_fog_enabled = false; G.cielo._volume = false], ["+senza_ombre", func(): G.cielo.luce.shadow_enabled = false], ["+senza_flora", func(): G.flora.visible = false], ["+senza_mare", func(): G.mare.visible = false], ["+senza_ssao", func(): e.ssao_enabled = false], ["+scia0", func(): scia.forza = 0.0]]
	for q in prove:
		(q[1] as Callable).call(); for i in 2: _inquadra(d); await get_tree().process_frame
		var a := Time.get_ticks_msec(); for i in 2: _inquadra(d); await get_tree().process_frame
		print("BANCO ", d.get("nome", _nome()), " ", q[0], " ", (Time.get_ticks_msec() - a) / 2000.0, " s   oggetti ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), " triangoli ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
var _sog := {}
func _segui_soggetti(d: Dictionary) -> void:
	## chi si muove insieme alla cinepresa resta nitido: la scia lo sa da qui
	var l := []; for i in (d.get("soggetti", []) as Array).size(): var q: Array = d.soggetti[i]; var p: Vector3 = (q[0] as Node3D).global_position; l.append([p + Vector3(0, q[2] if q.size() > 2 else 0.0, 0), q[1], p - (_sog.get(i, p) as Vector3), -1e6 if q.size() < 4 else (p.y + 0.2 if q[3] == "terra" else G.mare.livello(p.x, p.z) + 0.15)]); _sog[i] = p
	scia.soggetti = l
var _n := ""
func _nome() -> String: return _n
func _scritti() -> int: return Array(DirAccess.get_files_at(opz.dove)).filter(func(f): return f.begins_with("f0")).size()

func da_scena(piani: Array, op: Dictionary) -> void:
	## una scena filmata che il gioco ha gia', rifatta con un'altra cinepresa
	var p: Dictionary = (piani[int(scelta.i)] as Dictionary).duplicate(); for k in scelta: p[k] = scelta[k]
	G.cielo.cielo_scena = float(scelta.get("cielo", op.get("cielo", -1.0))); var cur = null; if p.has("punti"): cur = curva((p.punti as Array).map(func(x): return r._v(x)))
	var v := func(x) -> Vector3: return r._v(x)
	p.cam = func(k: float, _t: float) -> Array:
		var o: Vector3 = cur.call(k) if cur != null else ((v.call(p.da) as Vector3).lerp(v.call(p.a), k) if p.has("a") else v.call(p.da)); var m: Vector3 = v.call(p.guarda); if p.has("guarda_a"): m = m.lerp(v.call(p.guarda_a), k)
		var f: Array = p.get("fov", [50.0, 50.0]); return [o, m, lerpf(f[0], f[-1], k)]
	p.T = scelta.get("T", 2.9); p.dolce = scelta.get("dolce", 0.35); if p.get("terra", true) == false: p.libera = true
	p.mano = scelta.get("mano", 0.5); await gira(p)

# ---------- chi recita
const STOFFE := [[Color(0.10, 0.16, 0.36), Color(0.86, 0.70, 0.36)], [Color(0.42, 0.09, 0.11), Color(0.85, 0.66, 0.30)], [Color(0.09, 0.27, 0.17), Color(0.80, 0.72, 0.42)], [Color(0.28, 0.14, 0.40), Color(0.82, 0.74, 0.55)]]
func mago(k: int, padre: Node3D = null) -> Node3D:
	var a = Amico.new(); a.id = 70 + k + randi() % 20 * 10; a.nome = ""; a.asp = {"stoffa": STOFFE[k][0], "filo": STOFFE[k][1], "pelle": Color(0.86, 0.68, 0.56), "magia": Color(1, 0.86, 0.62), "bacchetta": 1 + k}; (padre if padre else r.palco()).add_child(a); return a
func lume(p: Node3D, o: Vector3, c: Color, e: float, rr: float, ombra := false) -> OmniLight3D:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = rr; l.shadow_enabled = ombra; l.light_specular = 0.4; p.add_child(l); l.position = o; return l
func punta(a: Node3D, c: Color, e := 2.2, rr := 7.0) -> Node3D:
	## la bacchetta accesa
	var b: Node3D = a._bacc; var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(3, 3.4, "", c), 0.5); b.add_child(q); q.position = Vector3(0, 0, 0.0); var ab: AABB = Mats.scena("oggetti/bacchetta1").find_children("*", "MeshInstance3D", true, false)[0].get_aabb(); q.position = ab.position + ab.size * Vector3(0.5, 1.0, 0.5); lume(q, Vector3.ZERO, c, e, rr); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return q
func equipaggio(b: Node3D, posa := "seduto") -> Array:
	## quattro amici sulla stessa barca
	var l := []; var po := [Vector3(-0.36, -0.12, -1.86), Vector3(0.48, -0.12, 0.26), Vector3(-0.48, -0.12, 0.26), Vector3(0.0, -0.12, 1.45)] if posa == "seduto" else [Vector3(-0.30, 0.02, -1.7), Vector3(0.52, 0.02, 0.0), Vector3(-0.50, 0.02, 0.35), Vector3(0.05, 0.02, 1.7)]
	for k in 4: var a := mago(k, b); a.position = po[k]; a._a(posa if posa == "seduto" else ["inc_fermo", "guardingo", "inc_fermo", "inc_fermo"][k]); a.anim.seek(k * 0.7); l.append(a)
	if posa == "seduto":
		for q in l: q.modo = 6; q._veste(true)

	return l
func scafo(p: Vector3, giro: float, vel: float, vela := true) -> Node3D:
	var b := Scene.Galleggia.new(); b.base = p; b.fondo = 0.0; b.rull = 0.45; b.giro = giro; b.vel = Vector3(sin(giro), 0, cos(giro)) * vel; r.palco().add_child(b); b.add_child(Mats.scena("oggetti/barca")); if vela: var ve := Mats.scena("oggetti/barca_vela"); b.add_child(ve); ve.position = Vector3(0, 0, 1.05)
	return b
func con(b: Node3D) -> Callable: return func(x: float, y: float, z: float) -> Vector3: return Vector3(b.global_position.x, 0, b.global_position.z) + Basis(Vector3.UP, b.giro) * Vector3(x, y, z) + Vector3(0, b.global_position.y * 0.6, 0)
func guida(a: Node3D, modo: int, pos: Callable, tt: float) -> void:
	## muove un amico lungo una strada: a cavallo (5), sulla scopa (3), a piedi (0)
	var p: Vector3 = pos.call(tt); var q: Vector3 = pos.call(tt + 0.05); var v := (q - p) / 0.05; a.ricevi([adesso(), p, atan2(-v.x, -v.z), 0.0, modo, v, 1])
func spruzzi(n: Node3D, p: Vector3, quanti := 40, s := 1.0) -> GPUParticles3D:
	return Fx.emetti(n, {"n": quanti * 4, "vita": 0.75, "m": Fx.mat(0, 0.9), "dim": 0.075 * s, "vel": 2.0 * s, "vel2": 4.6 * s, "dir": Vector3(0, 1, -0.3), "spread": 50, "grav": Vector3(0, -9, 0), "box": Vector3(0.4, 0.05, 0.7), "pos": p, "col": [Color(0.95, 0.97, 1, 0.8), Color(0.9, 0.96, 1, 0)], "vis": 200, "aabb": 30.0})

# ---------- l'inizio: il mare, la notte, la spiaggia
func s_alba() -> Dictionary:
	ore(6.36, 0.46, 0.55); var f: Vector3 = G.luoghi.P.faro; var s := sole(6.36); var a := Vector3(-214, 0, 1196); var v := (Vector3(f.x, 0, f.z) - a).normalized()
	for k in 5:
		var u := Mats.scena("creature/uccello"); r.palco().add_child(u); u.scale = Vector3.ONE * 0.55; var an: AnimationPlayer = u.find_children("*", "AnimationPlayer", true, false)[0]; an.get_animation("vola").loop_mode = Animation.LOOP_LINEAR; an.play("vola", -1, 1.0 + k * 0.07); an.seek(k * 0.21); var la := v.cross(Vector3.UP); var p0 := a + v * (62 + k * 5.0) - la * (26 - k * 4.0 + (k % 2) * 5.0) + Vector3(0, 9.0 + (k % 3) * 1.6, 0); var ve := (la * 0.92 + v * 0.38).normalized() * 6.4; u.look_at_from_position(p0, p0 - ve); u.create_tween().tween_property(u, "global_position", p0 + ve * 9.0, 9.0)
	return {"T": 5.2, "mano": 0.5, "cam": func(k: float, _t: float) -> Array: return [a + v * lerpf(10.0, 34.0, k) + Vector3(0, lerpf(0.62, 1.35, k), 0), Vector3(f.x, 14.0, f.z) + s * 60.0, 33.0]}
func _pioggia_fitta() -> void:
	## sulla pellicola la pioggia e' un velo di fili sottili, non bastoncini
	var p: GPUParticles3D = G.cielo.pioggia; p.amount = 26000; var q: QuadMesh = p.draw_pass_1; q.size = Vector2(0.0095, 0.62); var m: StandardMaterial3D = q.material; m.albedo_color = Color(0.70, 0.80, 0.92, 0.125); m.distance_fade_min_distance = 1.0; m.distance_fade_max_distance = 3.5
func _tempesta() -> Array:
	_pioggia_fitta()
	var c := Vector3(-60, 0, 880); G.cielo.fosco = 1.0; G.cielo.tempesta = 1.0; G.cielo.tempesta_mira = 1.0; G.cielo.limpido = 1.0; ore(5.95, -1.0, 2.3); G.cielo._prox = 99.0; var n: Node3D = Scene._nave(c, 40.0, 1.0); n.vel = Vector3(sin(0.7), 0, cos(0.7)) * 2.2; var tu: Node3D = r.attore("eroe", c, 0.0, "guardingo"); tu.reparent(n); tu.position = Vector3(-1.15, 7.92, -11.35); tu.rotation = Vector3(0, 0.45, 0)
	G.luoghi.luce(n, Vector3(1.6, 9.7, -11.2), Color(1.0, 0.62, 0.30), 4.0, 13.0, true, true); G.luoghi.luce(n, Vector3(-34, 30, -26), Color(0.42, 0.58, 1.0), 9.0, 80.0, true)
	var lu := DirectionalLight3D.new(); lu.light_color = Color(0.62, 0.76, 1.0); lu.light_energy = 1.15; lu.light_specular = 0.65; lu.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; r.palco().add_child(lu); lu.look_at_from_position(Vector3.ZERO, Basis(Vector3.UP, n.giro) * Vector3(0.56, -0.46, 0.72))
	return [n, func(x: float, y: float, z: float) -> Vector3: return Vector3(n.global_position.x, 0, n.global_position.z) + Basis(Vector3.UP, n.giro) * Vector3(x, y, z), tu]
func s_nave1() -> Dictionary:
	var q := _tempesta(); var f: Callable = q[1]; var n: Node3D = q[0]; var la := Basis(Vector3.UP, n.giro)
	return {"T": 5.0, "mano": 1.6, "prima": 3.0, "cam": func(k: float, tt: float) -> Array: return [f.call(lerpf(-40, -29, k), lerpf(5.6, 3.6, k) + G.mare.livello(f.call(-34, 0, 48).x, f.call(-34, 0, 48).z) * 0.55, lerpf(58, 40, k)), f.call(0, 12, 0), lerpf(37, 33, k), sin(tt * 1.3) * 2.2], "ev": [[0.55, func(): G.cielo.lampo = 1.3; _saetta(n.global_position - la * Vector3(-60, 0, 420))], [0.75, func(): G.cielo.lampo = 0.9], [2.35, func(): G.cielo.lampo = 1.1], [2.5, func(): G.cielo.lampo = 1.4; _saetta(n.global_position - la * Vector3(150, 0, 360))], [4.0, func(): G.cielo.lampo = 0.8]]}
func _saetta(b: Vector3) -> void: load("res://game/saetta.gd").colpo(G.cielo, b + Vector3(randf_range(-50, 50), 300, randf_range(-50, 50)), b, Color(0.56, 0.66, 1.0), {"larga": 1.6, "rami": 14, "amp": 0.085, "nasce": 0.12, "dura": 0.5, "energia": 5.0, "minimo": 0.0062})
func s_nave2() -> Dictionary:
	var q := _tempesta(); var n: Node3D = q[0]; var f := func(x: float, y: float, z: float) -> Vector3: return n.to_global(Vector3(x, y, z))
	var pa := Scene._pagine(n, n.to_global(Vector3(0.4, 9.0, -12.2)), 60, 6.5, 3.2, n.global_basis * Vector3(-0.7, 0.45, 0.5)); pa.reparent(n)
	return {"soggetti": [[n, 34.0, 8.0, "mare"]], "T": 3.0, "mano": 1.8, "prima": 3.0, "libera": true, "campo": 0.5, "diaf": 0.010, "fuoco": func(_t: float): return f.call(-1.15, 9.4, -11.35), "cam": func(k: float, tt: float) -> Array: return [f.call(lerpf(0.55, -0.15, k), 9.72, lerpf(-7.5, -8.8, k)), f.call(-1.12, 9.42, -11.35), lerpf(42, 38, k), sin(tt * 1.6) * 1.6], "ev": [[0.35, func(): G.cielo.lampo = 1.2], [0.5, func(): G.cielo.lampo = 0.8], [1.9, func(): G.cielo.lampo = 1.3], [2.1, func(): G.pg.scossa = 0.7]]}
func s_affonda() -> Dictionary:
	var c := Vector3(-40, 0, 900); ore(5.95, -1.0, 0.5); G.cielo.fosco = 1.0; G.cielo.limpido = 1.0; G.cielo.sotto = true; var tu: Node3D = r.attore("eroe", c + Vector3(0, -4.4, 0), 200.0, "aria"); r.anima(tu, "aria", 0.45); tu.rotation = Vector3(-1.05, 2.4, 0.25)
	var lu := SpotLight3D.new(); r.palco().add_child(lu); lu.position = c + Vector3(1.5, 3.0, -2.0); lu.look_at(c + Vector3(0, -8, 0), Vector3.RIGHT); lu.light_color = Color(0.60, 0.86, 1.0); lu.light_energy = 14.0; lu.spot_range = 26.0; lu.spot_angle = 32.0; Scene._pagine(r.palco(), c + Vector3(0.3, -3.6, 0.2), 34, 0.5, 8.0, Vector3(0, 1, 0))
	var bo := Fx.emetti(tu, {"n": 60, "vita": 3.2, "m": Fx.mat(0, 1.2), "dim": 0.07, "vel": 0.5, "vel2": 1.4, "dir": Vector3(0, 1, 0), "spread": 25, "grav": Vector3(0, 0.8, 0), "box": Vector3(0.3, 0.3, 0.3), "pos": Vector3(0, 1.4, 0), "col": [Color(0.8, 0.95, 1, 0.0), Color(0.8, 0.95, 1, 0.7), Color(0.8, 0.95, 1, 0)], "vis": 60}); bo.preprocess = 2.0
	return {"T": 4.0, "mano": 0.7, "sotto": true, "libera": true, "prima": 2.0, "scia": 0.3, "cam": func(k: float, _t: float) -> Array: return [c + Vector3(lerpf(2.4, 1.7, k), lerpf(-9.4, -10.6, k), lerpf(2.6, 2.1, k)), tu.global_position + Vector3(0, 0.3, 0), 41.0, lerpf(-6.0, 5.0, k)], "ogni": func(tt: float): tu.position.y = c.y - 4.4 - (tt + 2.0) * 0.42; tu.rotation.y = 2.4 + tt * 0.10}
func s_spiaggia() -> Dictionary:
	ore(6.55, 0.38, 0.35); var i: Vector3 = G.luoghi.P.inizio; var s := sole(6.55); var p := S(i.x - 4, 0, i.z + 3); while G.alt(p.x, p.z) > 0.42: p += Vector3(0, 0, 0.5)
	p = S(p.x, 0, p.z - 1.0); var tu: Node3D = r.attore("eroe", p, rad_to_deg(atan2(s.x, s.z)), "inginocchia"); r.anima(tu, "inginocchia", 0.6); var la := s.cross(Vector3.UP); Scene._pagine(r.palco(), p + la * 1.4 + s * 2.0 + Vector3(0, 0.3, 0), 9, 0.7, 6.0, -la + Vector3(0, 0.25, 0))
	return {"T": 4.0, "mano": 0.5, "prima": 2.5, "campo": 0.6, "diaf": 0.009, "fuoco": func(_t: float): return p + Vector3(0, 0.8, 0), "cam": func(k: float, _t: float) -> Array: return [S(p.x - s.x * lerpf(5.0, 3.9, k) - la.x * 1.5, 0, p.z - s.z * lerpf(5.0, 3.9, k) - la.z * 1.5) * Vector3(1, 1, 1) + Vector3(0, lerpf(0.55, 1.0, k), 0), p + s * 4.0 + la * 0.6 + Vector3(0, 1.15, 0), 36.0]}
func s_lux() -> Dictionary:
	## fra le pietre, al buio: le mani si ricordano
	ore(4.3, 0.12); var c: Vector3 = G.luoghi.P.rune; var m: Node3D = G.luoghi.nodi.menhir0; var v := m.global_position - c; v.y = 0; v = v.normalized(); var la := v.cross(Vector3.UP); var p := S(c.x + v.x * 3.3 + la.x * 0.4, 0, c.z + v.z * 3.3 + la.z * 0.4); var tu: Node3D = r.attore("eroe", p, rad_to_deg(atan2(v.x, v.z)), "fermo3"); r.anima(tu, "fermo3", 0.6)
	var ce := p + v * 0.42 + Vector3(0, 1.52, 0); var lu := lume(r.palco(), Vector3.ZERO, Color(1.0, 0.80, 0.52), 0.0, 13.0, true); lu.global_position = ce + v * 0.12; lu.omni_attenuation = 0.9; var gl := MeshInstance3D.new(); gl.mesh = Fx.quad(Fx.mat(3, 3.6, "", Color(1.0, 0.86, 0.62)), 1.0); gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.palco().add_child(gl); gl.global_position = ce; gl.scale = Vector3.ONE * 0.001
	var fi := Fx.emetti(r.palco(), {"n": 70, "vita": 1.8, "m": Fx.mat(3, 3.0), "dim": 0.045, "vel": 0.2, "vel2": 0.9, "dir": Vector3(0, 1, 0), "spread": 180, "grav": Vector3(0, 0.35, 0), "turb": 1.1, "forma": 0.18, "col": [Color(1, 0.9, 0.7, 0), Color(1, 0.84, 0.5, 1), Color(1, 0.6, 0.3, 0)], "vis": 60, "aabb": 20.0}); fi.global_position = ce; fi.emitting = false
	var og := func(tt: float):
		var k := clampf((tt - 1.55) / 0.5, 0.0, 1.0); var s := k * k * (3.0 - 2.0 * k); var vi := 0.92 + 0.08 * sin(tt * 23.0) + 0.05 * sin(tt * 41.0); var su := clampf((tt - 2.4) / 2.4, 0.0, 1.0); var o := ce + Vector3(0, su * su * 0.55, 0); lu.light_energy = (s * 3.4 + maxf(0.0, 1.0 - absf(tt - 1.95) * 3.0) * 5.0) * vi; gl.scale = Vector3.ONE * maxf(s * 0.42 + maxf(0.0, 1.0 - absf(tt - 1.9) * 3.5) * 0.9, 0.001); gl.global_position = o; lu.global_position = o + v * 0.12; fi.global_position = o; fi.emitting = tt > 1.5
	return {"T": 5.2, "mano": 0.5, "prima": 1.5, "libera": true, "caldo": 46, "campo": 0.55, "diaf": 0.012, "fuoco": func(_t: float): return p + Vector3(0, 1.3, 0), "ogni": og, "ev": [[0.55, func(): r.anima(tu, "levita", 0.75, 0.5)], [1.55, func(): G.suono.fai("s_lux", 0, 0.8)], [2.0, func(): var ci := Fx.cerchio(r.palco(), Color(1.0, 0.82, 0.5), 2.6); ci.global_position = p + Vector3(0, 0.05, 0); G.suono.fai("s_sigillo", -6, 0.7)]], "cam": func(k: float, tt: float) -> Array: var z := dolce(clampf((tt - 1.9) / 3.2, 0.0, 1.0)); var an := lerpf(0.62, 0.95, k) + z * 0.25; var d := lerpf(1.75, 1.6, k) + z * 3.1; var o: Vector3 = p + (v * cos(an) + la * sin(an)) * d; var su := dolce(clampf((tt - 0.40) / 1.0, 0.0, 1.0)) * 0.40; return [Vector3(o.x, p.y + lerpf(1.28, 1.25, k) - z * 0.02 + su * 0.75, o.z), p + Vector3(0, lerpf(1.30, 1.36, k) - z * 0.26 + su, 0), lerpf(36.0, 40.0, z)]}
# ---------- in prima persona: la mano, la bacchetta, gli incantesimi veri
var _az := []; var _cam_v := Vector2.ZERO
func _fp(T: float, pos: Vector3, mira: Callable, azioni: Array, cammina := Vector2.ZERO, piu := {}) -> Dictionary:
	G.magia.t_scudo = 0.0; if G.magia.scudo: G.magia.scudo.visible = false
	G.pg.braccia.visible = true; G.pg.set_process(true); G.pg.fermo = false; pos.y = G.alt(pos.x, pos.z) + 0.05; g._posa(pos, 0.0); G.pg.mana = G.pg.mana_max; G.pg.vita = G.pg.vita_max; G.pg._abbassa = 0.0; G.pg.velocity = Vector3.ZERO; _az = azioni.duplicate(); var pr := {"k": true}
	var og := func(tt: float):
		_guarda(mira.call(), 1.0 if tt < -0.6 else 0.2); G.pg.auto_mov = cammina if tt > -0.5 else Vector2.ZERO; if tt < 0.0: G.pg.mana = G.pg.mana_max; G.magia.attesa = 0.0
		while not _az.is_empty() and tt >= float(_az[0][0]):
			var a: Array = _az.pop_front()
			if a[1] is Callable: a[1].call()
			else: G.magia.attesa = 0.0; G.magia.scelto = a[1]; G.magia.premi()
	var d := {"T": T, "fp": true, "prima": 1.6, "scia": 0.35, "ogni": og, "cam": func(_k: float, _t: float) -> Array: return [Vector3.ZERO, Vector3.ZERO, 0.0]}; d.merge(piu, true); return d
func _guarda(p: Vector3, k: float) -> void:
	var d: Vector3 = p - G.pg.cam.global_position; G.pg.yaw = lerp_angle(G.pg.yaw, atan2(-d.x, -d.z), k); G.pg.pitch = lerpf(G.pg.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)
func _schiera(tipi: Array, c: Vector3, verso: Vector3, d := 10.0) -> Array:
	var l := []; var la := verso.cross(Vector3.UP).normalized(); for i in tipi.size(): var q := c + verso.normalized() * (d + (i % 2) * 2.5) + la * (i - (tipi.size() - 1) * 0.5) * 3.2; q.y = G.alt(q.x, q.z); var e = G.nemici.crea(tipi[i], q, "tappa"); e.arrabbiato = true; l.append(e)
	return l
func _vivo(l: Array, k: int, su := 0.0) -> Vector3:
	for i in l.size(): var e = l[(k + i) % l.size()]; if is_instance_valid(e) and not e.morto: return e.pos_centro() + Vector3(0, su, 0)
	return G.pg.cam.global_position + G.pg.guarda() * 10.0

# ---------- l'avventura: vela, porto, mulini, cavallo, castello, scopa
func s_vela() -> Dictionary:
	ore(17.62, 0.44, 0.95); var s := sole(17.62); var gi := atan2(s.x, s.z) + 0.55; var b := scafo(Vector3(-420, 0, 1520), gi, 8.0); var a := mago(0, b); a.position = Vector3(-0.30, 0.02, -1.5); a._a("fermo3"); var f := con(b); spruzzi(b, Vector3(0, 0.1, 2.9), 60, 1.2)
	return {"soggetti": [[b, 5.4, 1.6, "mare"]], "T": 5.2, "mano": 1.2, "prima": 2.0, "cam": func(k: float, tt: float) -> Array: return [f.call(lerpf(5.2, -4.6, k), lerpf(0.75, 2.1, k), lerpf(8.6, -7.4, k)), f.call(0, lerpf(1.7, 2.3, k), lerpf(0.6, 3.0, k)), lerpf(46, 40, k), sin(tt * 1.1) * 1.4], "ogni": func(_t: float): G.mare.scia(b.global_position - Basis(Vector3.UP, b.giro) * Vector3(0, 0, 2.6), 0.75)}
func s_porto() -> Dictionary:
	ore(7.35, 0.40, 0.5); var mo: Vector3 = G.luoghi.P.molo; var po: Vector3 = G.luoghi.P.portolume; var c := curva([Vector3(mo.x + 46, 3.0, mo.z + 62), Vector3(mo.x + 26, 5.5, mo.z + 30), Vector3(mo.x + 12, 13.0, mo.z - 8)])
	return {"T": 3.0, "mano": 0.6, "dolce": 0.2, "cam": func(k: float, _t: float) -> Array: return [c.call(lerpf(0.12, 1.0, k)), Vector3(po.x, lerpf(9, 12, k), po.z + 24), lerpf(48, 44, k)]}
func s_mulini() -> Dictionary:
	## dall'alto, sui campi: due mulini davanti, il paese dietro, il sole in fondo
	ore(17.52, 0.42); var a := S(598, 15, 549); var b := S(562, 11, 544)
	return {"T": 2.8, "mano": 0.4, "cam": func(k: float, _t: float) -> Array: return [a.lerp(b, k), Vector3(440, G.alt(440, 535) + 9.0, 537), 37.0]}
func s_cavallo() -> Dictionary:
	ore(17.72, 0.40, 0.4); var a := Vector2(-100, 1330); var v := Vector2(cos(deg_to_rad(75)), sin(deg_to_rad(75))); var p := func(tt: float) -> Vector3: var q := a + v * (12.5 * (tt + 1.4)); return S(q.x, 0, q.y)
	var u := mago(1); var sp := spruzzi(u, Vector3(0, 0.1, 0), 150, 0.55); var la := Vector3(v.y, 0, -v.x)
	return {"soggetti": [[u, 3.3, 1.2, "terra"]], "T": 3.4, "mano": 1.3, "prima": 1.4, "scia": 0.6, "ogni": func(tt: float): guida(u, 5, p, tt); sp.emitting = tt > -1.2, "cam": func(k: float, tt: float) -> Array: var q: Vector3 = p.call(tt - 0.13); var w := Vector3(v.x, 0, v.y); var o := q + la * lerpf(7.6, 6.4, k) + w * lerpf(3.4, 0.6, k); return [S(o.x, 0, o.z) + Vector3(0, 0.85, 0), q + Vector3(0, 1.35, 0) + w * 0.6, 33.0]}
func s_astralba() -> Dictionary:
	ore(17.55, 0.42); var ca: Node3D = G.luoghi.nodi.castello; var s := sole(17.55); var c := ca.global_position; var la := s.cross(Vector3.UP); var q := c - s * 330.0 + la * 40.0; var cu := curva([S(q.x, 3.0, q.z), S(q.x, 0, q.z) + s * 26 + Vector3(0, 22, 0), S(q.x, 0, q.z) + s * 60 + Vector3(0, 58, 0)])
	return {"T": 5.2, "mano": 0.4, "dolce": 0.4, "cam": func(k: float, _t: float) -> Array: return [cu.call(k), c + Vector3(0, 38, 0), lerpf(38, 34, k)]}
func s_astralba2() -> Dictionary:
	ore(17.75, 0.42); var ca: Node3D = G.luoghi.nodi.castello; var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	var cu := curva([L.call(16, 4, 236), L.call(8, 16, 190), L.call(-6, 44, 140)])
	return {"T": 5.2, "mano": 0.4, "dolce": 0.4, "cam": func(k: float, _t: float) -> Array: return [cu.call(k), L.call(0, lerpf(26, 40, k), -20), lerpf(48, 42, k)]}
func s_scope() -> Dictionary:
	ore(18.02, 0.40); var ca: Node3D = G.luoghi.nodi.castello; var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	var cu := curva([L.call(130, 60, 190), L.call(95, 60, 140), L.call(30, 56, 60), L.call(-10, 60, -10), L.call(-60, 68, -70), L.call(-150, 84, -140)]); var l := [mago(1), mago(2), mago(3)]; var of := [Vector3(0, 0, 0), Vector3(2.7, 0.9, -3.4), Vector3(-2.5, -0.5, -5.2)]
	var via := func(tt: float) -> Vector3: return cu.call(clampf((tt + 1.8) * 0.088, 0.0, 1.0))
	var asse := func(tt: float) -> Basis: var v: Vector3 = ((via.call(tt + 0.1) as Vector3) - via.call(tt - 0.1)).normalized(); return Basis.looking_at(-v, Vector3.UP)
	return {"soggetti": [[l[0], 2.4, 0.8], [l[1], 2.4, 0.8], [l[2], 2.4, 0.8]], "T": 4.4, "mano": 1.4, "prima": 1.6, "scia": 0.6, "libera": true, "ogni": func(tt: float): for i in 3: guida(l[i], 3, func(z: float) -> Vector3: return (via.call(z) as Vector3) + (asse.call(z) as Basis) * (of[i] + Vector3(sin(z * 1.3 + i * 2.0) * 0.5, sin(z * 1.7 + i) * 0.35, 0)), tt), "cam": func(k: float, tt: float) -> Array: var b: Basis = asse.call(tt - 0.13); var p: Vector3 = via.call(tt - 0.13); return [p + b * Vector3(lerpf(3.4, -2.2, k), lerpf(1.9, 2.6, k), lerpf(-11.5, -10.0, k)), p + b * Vector3(0, 0.6, 6), 58.0, lerpf(-5, 6, k)]}

# ---------- dentro la scuola
func _aula(st: String, p: Vector3) -> Callable: G.scuola.metti_dentro(st, p, 0.0); G.pg.global_position = G.scuola.to_global(p + Vector3(0, -30, 0)); return func(x: float, y: float, z: float) -> Vector3: return G.scuola.to_global(Vector3(x, y, z))
func s_scale() -> Dictionary:
	var L := _aula("scale", Vector3(0, 0, 9)); var u := mago(0); u.global_position = L.call(0.9, 0, 6.6); u._a("fermo3"); u.mod.rotation.y = G.scuola.global_rotation.y + PI
	return {"T": 3.8, "mano": 0.4, "dolce": 0.3, "prima": 2.0, "libera": true, "cam": func(k: float, _t: float) -> Array: return [L.call(-0.4, lerpf(1.1, 2.6, k), lerpf(11.6, 9.8, k)), L.call(0, lerpf(6.0, 10.5, k), -4), 62.0]}
func s_biblioteca() -> Dictionary:
	var L := _aula("biblioteca", Vector3(-20, 7, 0.6))
	return {"T": 2.6, "mano": 0.4, "libera": true, "cam": func(k: float, _t: float) -> Array: return [L.call(lerpf(-16.0, -21.0, k), 9.2, 0.6), L.call(-32, 9.7, 0.6), 56.0]}
func s_pozioni() -> Dictionary:
	var L := _aula("pozioni", Vector3(-19, -4, 0))
	return {"T": 1.9, "mano": 0.4, "libera": true, "cam": func(k: float, _t: float) -> Array: return [L.call(lerpf(-19.4, -21.6, k), -2.6, 0.5), L.call(-27, -3.0, -0.5), 48.0]}
func s_duello() -> Dictionary:
	_aula("duelli", Vector3(17, 0, 0)); var pa: Vector3 = G.lezioni._pos("duelli", "pedana_a"); var pb: Vector3 = G.lezioni._pos("duelli", "pedana_b"); var ax := (pb - pa).normalized(); var la := ax.cross(Vector3.UP); var pc := (pa + pb) * 0.5; var a := mago(0); var b := mago(1); a.global_position = pc - ax * 3.7; b.global_position = pc + ax * 3.7
	a.mod.rotation.y = atan2(ax.x, ax.z); b.mod.rotation.y = atan2(-ax.x, -ax.z); a._a("inc_fermo"); b._a("inc_fermo"); var p1 := punta(a, Color(0.35, 0.65, 1.0), 2.0, 6.0); var p2 := punta(b, Color(1.0, 0.42, 0.18), 2.0, 6.0); var ce := lume(r.palco(), Vector3.ZERO, Color(1, 0.9, 0.8), 4.0, 8.0); var gl := MeshInstance3D.new(); gl.mesh = Fx.quad(Fx.mat(3, 2.6, "", Color(1.0, 0.86, 0.72)), 1.1); r.palco().add_child(gl); var Sa = load("res://game/saetta.gd")
	var og := func(tt: float):
		var m: Vector3 = pc + ax * sin(tt * 2.4) * 0.7 + Vector3(0, 1.42 + sin(tt * 5.0) * 0.05, 0); ce.global_position = m; gl.global_position = m; ce.light_energy = randf_range(2.5, 5.0); gl.scale = Vector3.ONE * randf_range(0.7, 1.1)
		if int(round(tt * FPS)) % 3 == 0 and tt > -0.6:
			for q in [[p1, Color(0.35, 0.65, 1.0)], [p2, Color(1.0, 0.42, 0.18)]]: Sa.colpo(G.magia, q[0].global_position, m, q[1], {"larga": 0.12, "rami": 4, "livelli": 5, "amp": 0.10, "dura": 0.22, "energia": 2.2})
			Fx.emetti(r.palco(), {"pos": m, "una": true, "n": 14, "vita": 0.5, "m": Fx.mat(3, 2.4), "dim": 0.05, "vel": 1.5, "vel2": 4.0, "grav": Vector3(0, -5, 0), "col": [Color(1, 0.9, 0.75), Color(1, 0.6, 0.35), Color(1, 0.4, 0.2, 0)]})
		if int(round(tt * FPS)) % 12 == 0: G.suono.fai("s_scarica", -4, randf_range(0.9, 1.1))
	return {"T": 1.9, "mano": 1.2, "libera": true, "prima": 1.0, "ogni": og, "cam": func(k: float, _t: float) -> Array: return [pc + la * lerpf(6.0, 5.2, k) - ax * lerpf(1.6, 0.4, k) + Vector3(0, 0.75, 0), pc + Vector3(0, 1.22, 0), 36.0]}

# ---------- la notte che brilla
func s_erbe() -> Dictionary:
	ore(22.4, 0.1); var c := Vector3(-794.4, 0, 298.4); c = S(c.x, 0, c.z); G.cielo.aurora = 0.25; Fx.emetti(r.palco(), {"n": 70, "vita": 6.0, "m": Fx.mat(3, 2.6), "dim": 0.07, "vel": 0.1, "vel2": 0.4, "dir": Vector3(0, 1, 0), "spread": 180, "grav": Vector3(0, 0.05, 0), "turb": 0.6, "box": Vector3(5, 1.0, 5), "pos": Vector3(0, 0, 0), "col": [Color(0.5, 1, 0.8, 0), Color(0.6, 1, 0.75, 1), Color(0.5, 1, 0.8, 0)], "vis": 80, "aabb": 30.0}).global_position = c + Vector3(0, 1.0, 0)
	return {"T": 3.4, "mano": 0.5, "prima": 3.0, "campo": 0.35, "diaf": 0.018, "fuoco": func(_t: float): return c + Vector3(0, 0.15, 0), "cam": func(k: float, _t: float) -> Array: return [S(c.x + lerpf(1.5, 0.7, k), 0.42, c.z + 1.5), c + Vector3(0, 0.16, 0), 40.0]}
func s_calderone() -> Dictionary:
	ore(20.6, 0.2); var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/calderoni.json")); var q: Array = j.cenerbosco; var c := S(q[0], 0, q[1]); var gr := deg_to_rad(q[2]); var av := Vector3(sin(gr), 0, cos(gr)); var la := av.cross(Vector3.UP); var u := mago(3); u.global_position = c - av * 1.05; u.global_position.y = G.alt(u.global_position.x, u.global_position.z); u.mod.rotation.y = atan2(av.x, av.z); u._a("interagisce"); u.anim.get_animation("interagisce").loop_mode = Animation.LOOP_LINEAR
	lume(r.palco(), Vector3.ZERO, Color(0.35, 1.0, 0.62), 5.0, 5.0, true).global_position = c + Vector3(0, 1.0, 0); Fx.emetti(r.palco(), {"n": 40, "vita": 2.4, "m": Fx.mat(3, 2.0), "dim": 0.10, "vel": 0.4, "vel2": 1.1, "dir": Vector3(0, 1, 0), "spread": 20, "grav": Vector3(0, 0.2, 0), "turb": 0.8, "box": Vector3(0.25, 0.02, 0.25), "col": [Color(0.4, 1, 0.65, 0), Color(0.4, 1, 0.65, 1), Color(0.8, 1, 0.6, 0)], "vis": 60}).global_position = c + Vector3(0, 0.85, 0)
	return {"T": 1.9, "mano": 0.5, "prima": 2.4, "caldo": 40, "campo": 0.3, "diaf": 0.014, "fuoco": func(_t: float): return c + Vector3(0, 1.1, 0) - av * 0.7, "cam": func(k: float, _t: float) -> Array: var o: Vector3 = c + av * lerpf(2.7, 2.2, k) + la * lerpf(1.5, 0.8, k); return [S(o.x, lerpf(1.95, 1.80, k), o.z), c + Vector3(0, 1.22, 0) - av * 0.9, 34.0]}
func s_insieme() -> Dictionary:
	ore(18.06, 0.30, 0.30); G.cielo.aurora = 0.9; G.cielo.env.ssr_enabled = false; var b := scafo(Vector3(-200, 0, 700), 1.123, 2.2)      # il sole e' appena sceso dietro di loro, si accendono la lanterna e le prime stelle
	var l := equipaggio(b); var la := Mats.scena("oggetti/lanterna"); b.add_child(la); la.position = Vector3(0.0, 0.16, -0.75); la.scale = Vector3.ONE * 0.9; Fx.fuoco(la, Vector3(0, 0.16, 0), 0.12, false, Color(1.0, 0.75, 0.42)); lume(b, Vector3(0.05, 0.95, -0.7), Color(1.0, 0.64, 0.32), 3.4, 5.5, true); lume(b, Vector3(0.0, 1.9, 1.2), Color(1.0, 0.70, 0.42), 2.1, 5.0, true); var f := con(b)
	for q in [[1, "seduto_parla"], [3, "seduto_parla"]]: l[q[0]]._a(q[1]); l[q[0]].anim.seek(q[0] * 0.8)
	return {"soggetti": [[b, 5.4, 1.6, "mare"]], "T": 4.4, "mano": 0.8, "prima": 2.0, "cam": func(k: float, _t: float) -> Array: return [f.call(lerpf(4.9, 3.3, k), lerpf(1.62, 1.42, k), lerpf(5.0, 3.7, k)), f.call(0, lerpf(1.36, 1.22, k), -0.35), 40.0], "ogni": func(_t: float): G.mare.scia(b.global_position - Basis(Vector3.UP, b.giro) * Vector3(0, 0, 2.6), 0.25)}
func s_lanterne() -> void: scelta = {"i": 2, "T": 4.0, "prima": 3.0}; await Scene3.lanterne()
func s_fari() -> void: scelta = {"i": 2, "T": 6.0, "prima": 1.0, "dolce": 0.2}; await Scene3.finale_terzo()
func s_sommersa() -> Dictionary:
	ore(11.0, 0.3, 0.4); var c: Vector3 = G.luoghi.P.campanile; G.cielo.sotto = true; G.cielo.limpido = 1.0
	return {"T": 4.0, "mano": 0.6, "libera": true, "sotto": true, "scia": 0.3, "cam": func(k: float, _t: float) -> Array: return [Vector3(c.x + lerpf(34, 24, k), lerpf(-9, -11, k), c.z + lerpf(44, 30, k)), Vector3(c.x, -12, c.z + 6), 52.0]}

# ---------- la battaglia
func s_silenti() -> Dictionary:
	## escono dal mare, in fila, senza un rumore
	ore(18.08, 0.40, 0.35); G.cielo.nebbia_extra = 0.22; G.cielo.nebbia_mira = 0.22; var c := Vector3(-90, 0, 1366); var ma := Vector3(-0.966, 0, 0.259); var la := ma.cross(Vector3.UP); var mo := Mats.prendi("ombra").duplicate(); var l := []
	for k in 13:
		var fila := k / 4; var n := Node3D.new(); r.palco().add_child(n); var s := Mats.scena("corpi/silente"); n.add_child(s); s.scale = Vector3.ONE * (1.08 + 0.14 * ((k * 7) % 3) * 0.5); var q := c + ma * (9.5 + fila * 6.0 + (k % 3) * 1.7) + la * ((k % 4 - 1.5) * 4.6 + sin(k * 2.3) * 1.2); n.set_meta("p", q); n.rotation.y = atan2(-ma.x, -ma.z)
		for x in s.find_children("*", "MeshInstance3D", true, false): for i in x.mesh.get_surface_count(): if x.get_surface_override_material(i) is ShaderMaterial or x.mesh.surface_get_material(i) != null: x.set_surface_override_material(i, mo)
		var a := AnimationPlayer.new(); s.add_child(a); a.add_animation_library("", load("res://game/pg.gd").libreria()); a.play("cammina", -1, 0.62); a.seek(k * 0.37); l.append(n)
		var gl := MeshInstance3D.new(); gl.mesh = Fx.quad(Fx.mat(3, 2.6, "", Color(0.62, 0.30, 1.0)), 0.22); n.add_child(gl); gl.position = Vector3(0, 1.66 * s.scale.y, 0.14); if k < 4: lume(n, Vector3(0, 1.5, 0.5), Color(0.55, 0.28, 1.0), 0.9, 3.5)
	return {"T": 3.2, "mano": 0.8, "prima": 2.4, "libera": true, "ogni": func(tt: float): for n in l: var q: Vector3 = (n.get_meta("p") as Vector3) - ma * (0.82 * (tt + 2.4)); n.global_position = Vector3(q.x, G.alt(q.x, q.z), q.z), "cam": func(k: float, _t: float) -> Array: return [S(c.x - ma.x * lerpf(5.4, 6.6, k), 0, c.z - ma.z * lerpf(5.4, 6.6, k)) + Vector3(0, 0.62, 0) + la * lerpf(1.6, 0.4, k), c + ma * 16.0 + Vector3(0, 1.9, 0), 31.0]}
func s_dragoatt() -> void: await _drago(0, {"T": 4.0, "prima": 1.2, "mano": 1.2})
func s_ruggito() -> void: await _drago(2, {"T": 2.8, "prima": 7.0, "mano": 1.0})
func _drago(i: int, piu: Dictionary) -> void:
	G.cielo.neve.visible = false
	ore(17.7, 0.45); var c: Vector3 = G.luoghi.P.drago; G.pg.teletrasporta(c + Vector3(12, 1, 20)); var dr = G.nemici.crea("drago", c + Vector3(0, 0, -8), "tappa"); dr.fase = "attesa"; scelta = {"i": i}; scelta.merge(piu, true); await Scene.drago(dr); dr.queue_free()
func s_soffio() -> Dictionary:
	ore(18.1, 0.45); var c: Vector3 = G.luoghi.P.drago; var q := c + Vector3(0, 0, -8); q.y = G.alt(q.x, q.z); var p := Vector3(c.x + 5, 0, c.z + 8); G.pg.teletrasporta(Vector3(p.x, G.alt(p.x, p.z) + 0.1, p.z)); var dr = G.nemici.crea("drago", q, "tappa"); dr.fase = "attesa"; dr._yaw = atan2(p.x - q.x, p.z - q.z); await fr(4); dr.process_mode = Node.PROCESS_MODE_DISABLED
	return _fp(3.2, p, func(): return dr.global_position + Vector3(0, 4.2, 0), [[0.05, func(): dr.process_mode = Node.PROCESS_MODE_INHERIT; dr._fase("soffio", 3.4)], [0.55, "scutum"], [2.7, "fulgur"]])
func s_ignis() -> Dictionary:
	ore(19.55, 0.35); var c: Vector3 = G.luoghi.P.cerchio; var p := c + Vector3(3, 0, 13); var l := _schiera(["silente", "silente", "silente"], Vector3(p.x, 0, p.z), Vector3(-0.2, 0, -1), 11.0); var b := {"k": 0}
	return _fp(2.4, p, func(): return _vivo(l, b.k), [[0.35, "ignis"], [0.85, func(): b.k = 1], [1.15, "ignis"], [1.65, func(): b.k = 2], [1.95, "ignis"]])
func s_gelum() -> Dictionary:
	ore(17.0, 0.4); var c: Vector3 = G.luoghi.P.campo; var p := Vector3(c.x + 10, 0, c.z + 22); var v := Vector3(-0.3, 0, -1).normalized(); _schiera(["lupo", "lupo", "lupo"], Vector3(p.x, 0, p.z), v, 15.0); var m := Vector3(p.x, 0, p.z) + v * 11.0; m.y = G.alt(m.x, m.z) + 1.35
	return _fp(2.4, p, func(): return m, [[0.5, "gelum"], [1.5, "vis"]])
func s_fulgur() -> Dictionary:
	_pioggia_fitta(); G.cielo.tempesta = 0.8; G.cielo.tempesta_mira = 0.8; ore(20.6); var c: Vector3 = G.luoghi.P.strega; var p := Vector3(c.x - 24, 0, c.z + 30); var l := _schiera(["affogato", "affogato", "affogato", "affogato"], Vector3(p.x, 0, p.z), Vector3(0.7, 0, -1), 13.0); var b := {"k": 1}
	return _fp(2.4, p, func(): return _vivo(l, b.k), [[0.45, "fulgur"], [1.15, func(): b.k = 2], [1.55, "fulgur"]])
func s_tarta1() -> void: scelta = {"i": 1, "T": 4.0, "prima": 1.0, "mano": 0.9}; ore(17.3, 0.4); await Scene3.tartaruga()
func s_tarta3() -> void:
	ore(17.65, 0.4); G.regia.scena = null; var tt: Node3D = G.isole.tart; var c: Vector3 = G.luoghi.P.tartaruga; var c0 := Vector3(c.x, 0, c.z); var a: Vector3 = tt.ASSE; var la := a.cross(Vector3.UP)
	scelta = {"i": 3, "T": 2.0, "prima": 0.8, "mano": 0.9, "dolce": 0.0, "caldo": 24, "da": c0 + a * 234 + la * 100 + Vector3(0, 11, 0), "a": c0 + a * 229 + la * 88 + Vector3(0, 8.5, 0), "guarda": c0 + a * 137 + Vector3(0, 15, 0), "fov": [35, 32], "ev": [[-0.75, func(): tt.metti(0.45); tt.svegliati(1.7); for k in 9: Fx.spruzzo(G.magia, Vector3(c.x, 0, c.z) + a * (120 + randf_range(20, 50)) + la * randf_range(-16, 16), randf_range(1.8, 2.6), Vector3.UP, 700.0)], [0.2, func(): G.suono.fai("s_golem", 4, 0.4); G.pg.scossa = 0.5]]}; await Scene3.tartaruga()
func s_vulcano() -> Dictionary:
	ore(18.75, 0.34); var c: Vector3 = G.luoghi.P.cratere; var fo: Vector3 = G.luoghi.P.fornace; G.isole.sveglia_vulcano(true); var o := fo + Vector3(-92, 12, 78)
	return {"T": 1.9, "mano": 1.8, "prima": 3.6, "caldo": 62, "ev": [[-2.5, func(): G.isole.erutta(1.25)], [-1.4, func(): G.isole.erutta(1.2)], [-0.5, func(): G.isole.erutta(1.3)], [0.25, func(): G.isole.erutta(1.3); G.suono.fai("s_scoppio", 6, 0.4); G.pg.scossa = 0.8], [1.0, func(): G.isole.erutta(1.2); G.suono.fai("s_scoppio", 4, 0.5)]], "cam": func(k: float, _t: float) -> Array: return [o + (c - o).normalized() * 14.0 * k + Vector3(0, 2.0 * k, 0), c + Vector3(0, lerpf(22, 30, k), 0), 40.0]}
func s_sorvolo() -> Dictionary:
	## la dragonessa passa bassa sopra la cinepresa
	G.cielo.neve.visible = false
	ore(17.65, 0.45); var c: Vector3 = G.luoghi.P.drago; var d := Vector3(-0.35, 0, -1).normalized(); var o := S(c.x + 6, 1.2, c.z + 24); var m: Node3D = Mats.scena("creature/drago"); r.palco().add_child(m); m.scale = Vector3.ONE * 3.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; an.get_animation("vola").loop_mode = Animation.LOOP_LINEAR; an.play("vola", -1, 1.15); m.rotation.y = atan2(-d.x, -d.z)
	var p := func(tt: float) -> Vector3: return o + d * (62.0 - 30.0 * tt) + Vector3(sin(tt * 0.8) * 2.0, lerpf(17.0, 8.2, clampf(tt / 1.9, 0, 1)) + maxf(tt - 1.9, 0.0) * 4.0, 0)
	return {"soggetti": [[m, 15.0]], "T": 2.3, "mano": 1.5, "prima": 1.5, "scia": 0.6, "ev": [[0.2, func(): G.suono.fai("s_ali", 4, 0.7)], [0.9, func(): G.suono.fai("s_ruggito", 2, 0.9)], [1.5, func(): G.pg.scossa = 0.8; G.suono.fai("s_ali", 6, 0.6)]], "ogni": func(tt: float): m.global_position = p.call(tt); m.rotation.x = -0.10, "cam": func(_k: float, tt: float) -> Array: var q: Vector3 = p.call(minf(tt, 1.75)); return [o, q + Vector3(0, 0.6, 0), 50.0, sin(tt * 2.0) * 1.5]}
func s_muta1() -> Dictionary:
	## qualcosa di enorme si alza dietro la barca
	G.cielo.tempesta = 0.42; G.cielo.tempesta_mira = 0.42; ore(17.98, -1.0, 1.3); G.cielo._prox = 99.0; var u: Vector3 = G.luoghi.P.ultima; var M := _muta(-46.0); var v: Vector3 = M.centro - u; v.y = 0; v = v.normalized(); var la := v.cross(Vector3.UP); var b := scafo(M.centro - v * 75.0 + la * 5.2, atan2(-v.x, -v.z) + 0.25, 1.6); equipaggio(b, "piedi"); var lt := Mats.scena("oggetti/lanterna"); b.add_child(lt); lt.position = Vector3(0, 1.02, 2.55); Fx.fuoco(lt, Vector3(0, 0.16, 0), 0.14, true, Color(1.0, 0.72, 0.4)); var te := _tentacoli(M.centro, 27.0); var o: Vector3 = M.centro - v * 87.5 - la * 1.5; G.pg.global_position = o + Vector3(0, -40, 0)
	return {"soggetti": [[b, 5.4, 1.6, "mare"]], "T": 3.0, "mano": 1.5, "prima": 0.7, "io": false, "caldo": 16, "ogni": func(_t: float): M._yaw = M.get_meta("giro"), "ev": [[-0.65, func(): for q in te: q.emergi(q.get_meta("p"))], [-0.4, func(): M.create_tween().tween_property(M, "y", 16.0, 2.6).set_trans(Tween.TRANS_SINE); G.suono.fai("s_tuffo", 6, 0.3); M._spruzzo()], [0.5, func(): G.pg.scossa = 0.8; M._spruzzo()], [1.2, func(): G.suono.fai("s_ruggito", 6, 0.38); M.create_tween().tween_property(M, "apre", 1.0, 0.7)], [1.45, func(): G.cielo.lampo = 1.0; G.pg.scossa = 0.9]], "cam": func(k: float, tt: float) -> Array: return [o + la * 1.6 * k + Vector3(0, lerpf(1.7, 1.35, k), 0), M.centro + la * 9.0 + Vector3(0, lerpf(9.5, 13.0, k), 0), lerpf(37, 41, k), sin(tt * 1.4) * 2.0]}
func s_muta2() -> Dictionary:
	## l'occhio
	G.cielo.tempesta = 0.45; G.cielo.tempesta_mira = 0.45; ore(17.95, -1.0, 1.0); G.cielo._prox = 99.0; var u: Vector3 = G.luoghi.P.ultima; var M := _muta(13.0); var v: Vector3 = u - M.centro; v.y = 0; v = v.normalized(); M._yaw = atan2(v.x, v.z); G.pg.global_position = M.centro + v * 60.0; var oc := Vector3(-4.35, -3.6, 6.55)
	return {"T": 3.0, "mano": 0.35, "prima": 1.6, "io": false, "libera": true, "scia": 0.3, "campo": 0.8, "diaf": 0.007, "fuoco": func(_t: float): return M.testa.to_global(oc), "ev": [[0.65, func(): M.create_tween().tween_property(M, "apre", 1.0, 0.55).set_trans(Tween.TRANS_QUAD); G.suono.fai("s_cigolio", -2, 0.4)]], "cam": func(k: float, _t: float) -> Array: return [M.testa.to_global(Vector3(-8.2, -2.0, 19.0).lerp(Vector3(-6.3, -2.9, 13.6), k)), M.testa.to_global(oc), lerpf(40, 34, k)]}
func s_sfida() -> Dictionary:
	## quattro bacchette accese davanti al mare senza nome
	G.cielo.tempesta = 0.42; G.cielo.tempesta_mira = 0.42; ore(18.02, -1.0, 1.2); G.cielo._prox = 99.0; var u: Vector3 = G.luoghi.P.ultima; var M := _muta(17.5); var v: Vector3 = M.centro - u; v.y = 0; v = v.normalized(); var b := scafo(M.centro - v * 60.0, atan2(v.x, v.z), 1.6, false); var l := equipaggio(b, "piedi"); var co := [Color(0.45, 0.7, 1.0), Color(1.0, 0.5, 0.25), Color(0.4, 1.0, 0.6), Color(0.8, 0.55, 1.0)]; var te := _tentacoli(M.centro, 27.0, 6, 0.2); M.apre = 1.0
	for k in 4: l[k]._a("inc_fermo"); l[k].anim.seek(k * 0.5); punta(l[k], co[k], 1.8, 6.0)
	G.pg.global_position = M.centro - v * 70.0 + Vector3(0, -40, 0)
	var f := con(b); return {"soggetti": [[b, 5.4, 1.6, "mare"]], "T": 3.4, "mano": 1.4, "prima": 2.5, "io": false, "ogni": func(_t: float): M._yaw = M.get_meta("giro"), "ev": [[-2.4, func(): for q in te: q.emergi(q.get_meta("p"))], [0.3, func(): G.suono.fai("s_ruggito", 6, 0.4); G.pg.scossa = 0.6], [0.9, func(): G.cielo.lampo = 1.2; _saetta(M.centro + v * 160.0 + v.cross(Vector3.UP) * 90.0)], [2.2, func(): G.cielo.lampo = 1.0; _saetta(M.centro + v * 200.0 - v.cross(Vector3.UP) * 70.0)]], "cam": func(k: float, tt: float) -> Array: return [f.call(lerpf(2.7, 1.9, k), lerpf(1.5, 1.35, k), lerpf(-7.8, -6.8, k)), f.call(-3.0, lerpf(10.5, 12.0, k), 60), lerpf(48, 44, k), sin(tt * 1.2) * 1.8]}
# ---------- il finale
func s_volo1() -> Dictionary:
	## in groppa al vento: si scavalca la cresta e sotto si apre tutta la valle, fino al mare
	ore(6.82, 0.46); var cu := curva([Vector3(846, 366, -730), Vector3(832, 362, -660), Vector3(816, 352, -590), Vector3(796, 326, -500), Vector3(768, 280, -380), Vector3(740, 226, -250)]); var m: Node3D = Mats.scena("creature/drago"); r.palco().add_child(m); m.scale = Vector3.ONE * 3.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	for q in ["vola", "plana"]: an.get_animation(q).loop_mode = Animation.LOOP_LINEAR
	an.play("vola"); var p := func(tt: float) -> Vector3: return cu.call(clampf(0.155 + tt * 0.078, 0.0, 1.0))
	var asse := func(tt: float) -> Basis: var v: Vector3 = ((p.call(tt + 0.15) as Vector3) - p.call(tt - 0.15)).normalized(); return Basis.looking_at(-v, Vector3.UP)
	var og := func(tt: float): var v: Vector3 = (p.call(tt + 0.15) as Vector3) - p.call(tt - 0.15); m.global_position = p.call(tt); m.rotation = Vector3(-asin(clampf(v.normalized().y, -1, 1)) * 0.75, atan2(v.x, v.z), sin(tt * 0.9) * 0.16)
	return {"soggetti": [[m, 15.0]], "T": 4.2, "mano": 1.0, "prima": 1.4, "libera": true, "ev": [[0.2, func(): G.suono.fai("s_ali", 0, 0.7)], [1.5, func(): an.play("plana", 0.5); G.suono.fai("s_ruggito", -2, 1.15)], [3.2, func(): an.play("vola", 0.5)]], "ogni": og, "cam": func(k: float, tt: float) -> Array: var b: Basis = asse.call(tt); var q: Vector3 = p.call(tt); return [q + b * Vector3(lerpf(9.0, -6.0, k), lerpf(6.5, 9.0, k), lerpf(-25.0, -21.0, k)), q + b * Vector3(0, lerpf(2.6, 1.4, k), 22.0), 56.0, lerpf(-4.0, 5.0, k)]}
func s_volo2() -> void: ore(6.75, 0.55); scelta = {"i": 2, "T": 4.2, "prima": 8.0, "mano": 0.9, "dolce": 0.2, "cielo": 0.5}; await Scene.volo_cenerina(G.luoghi.P.drago + Vector3(0, 2, 0))
func s_aurora() -> Dictionary:
	## la notte, la scuola accesa, l'aurora, e lei che le gira attorno
	ore(21.6, 0.16); G.cielo.aurora = 1.0; var ca: Node3D = G.luoghi.nodi.castello
	var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	var m: Node3D = Mats.scena("creature/drago"); r.palco().add_child(m); m.scale = Vector3.ONE * 3.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; an.get_animation("vola").loop_mode = Animation.LOOP_LINEAR; an.play("vola")
	var p := func(tt: float) -> Vector3: var a := 1.95 - tt * 0.30; return L.call(cos(a) * 78.0, 72.0 + sin(tt * 0.9) * 5.0, 8.0 + sin(a) * 78.0)
	return {"soggetti": [[m, 15.0]], "T": 4.4, "mano": 0.5, "dolce": 0.1, "prima": 1.4, "ev": [[0.8, func(): G.suono.fai("s_ali", -2, 0.7)], [2.4, func(): G.suono.fai("s_ruggito", -8, 1.1)]], "ogni": func(tt: float): var q: Vector3 = p.call(tt); var v: Vector3 = (p.call(tt + 0.1) as Vector3) - q; m.global_position = q; m.rotation = Vector3(-asin(clampf(v.normalized().y, -1, 1)) * 0.6, atan2(v.x, v.z), 0.32), "cam": func(k: float, _t: float) -> Array: return [L.call(lerpf(34, 10, k), lerpf(30, 44, k), lerpf(196, 176, k)), L.call(0, lerpf(60, 66, k), -20), 50.0]}
func s_titolo() -> Dictionary:
	ore(6.20, 0.36, 0.5); var s := sole(6.20); var o := Vector3(300, 0, 1560); var la := s.cross(Vector3.UP); var b := scafo(o + s * 44.0 - la * 13.5, atan2(s.x, s.z) + 0.30, 2.0); var a := mago(0, b); a.position = Vector3(-0.30, 0.02, -1.5); a._a("fermo3")
	return {"soggetti": [[b, 5.4, 1.6, "mare"]], "T": 10.2, "mano": 0.5, "prima": 2.0, "cam": func(k: float, _t: float) -> Array: return [o + s * 7.0 * k + Vector3(0, lerpf(1.5, 3.2, k), 0), o + s * 100.0 + Vector3(0, lerpf(11.0, 14.5, k), 0), 38.0]}
func _muta(su: float) -> Node3D:
	var a: Vector3 = G.storia._arena(); var M = load("res://game/muta.gd").new(); r.palco().add_child(M); M.centro = Vector3(a.x, 0, a.z); M.global_position = M.centro; M.stato = "scena"; M.y = su; M.apre = 0.0; var d: Vector3 = G.luoghi.P.ultima - M.centro; M._yaw = atan2(d.x, d.z); M.set_meta("giro", M._yaw); return M
func _tentacoli(o: Vector3, d: float, n := 5, giro := 0.5) -> Array:
	var l := []
	for k in n: var te = load("res://game/tentacolo.gd").new(); te.fermo = true; te.attivo = false; te.sc = 1.9; te.posa = 1.35 + k * 0.12; te.onda = 0.30; r.palco().add_child(te); var an := k * TAU / n + giro; te.set_meta("p", Vector3(o.x + cos(an) * d, 0, o.z + sin(an) * d)); l.append(te)
	return l
