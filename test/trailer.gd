extends Node
## Gira i pezzi del filmato di presentazione.  -- mappa=brumaria piani=arrivo:0=4;2=4,castello:1=5,ignis,…   (con --write-movie)
const G = preload("res://game/g.gd")
const Scene = preload("res://game/scene.gd")
const Scene3 = preload("res://game/scene3.gd")
var opz := {"mappa": "brumaria", "piani": "", "q": "2", "tappa": "", "ora": "10"}
var g: Node
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func segna(n: String, t: float) -> void: print("PIANO ", Engine.get_process_frames(), " ", t, " ", n)
var _tp := 0
func _process(_dt: float) -> void:
	var o := Time.get_ticks_msec(); if Engine.get_process_frames() % 10 == 0 and _tp > 0: print("ms ", (o - _tp) / 10)
	if Engine.get_process_frames() % 10 == 0: _tp = o
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); opz[a.left(i)] = a.substr(i + 1)
	var vp := get_viewport(); vp.disable_3d = true; G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = int(opz.q); G.opz.scala = float(opz.get("scala", "1")); G.opz.fluido = false; G.opz.difficolta = 0; AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), true)
	var tp: String = opz.tappa if opz.tappa != "" else {"isola": "tobia", "brumaria": "eudora", "arcipelago": "tre_isole"}[opz.mappa]
	G.dati = {"tappa": tp, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "bacchetta": 0 if opz.mappa == "isola" else 1, "nome": "Davide", "ora": float(opz.ora), "sigilli": ["a", "b", "c"], "casa": 1, "cavallo": true, "mana_max": 400.0, "vita_max": 400.0, "maestria": {"ignis": 260, "gelum": 200, "fulgur": 260, "vis": 200, "ventus": 200, "scutum": 260}, "mago": {"veste": 0, "legno": 0, "pelle": 1}}
	if opz.mappa == "arcipelago": G.dati.merge({"libro": 3, "polena": 1, "nomi3": ["ancora", "dondola", "promessa", "vetriola", "altomare", "ultima"], "nome_isola": "Casa Storta", "barca": [-440.0, -1060.0, 0.0], "sveglio2": true, "sveglio3": true}, true)
	await g._carica_mappa(opz.mappa); var p: Vector3 = G.luoghi.P[{"brumaria": "portolume", "arcipelago": "molo"}.get(opz.mappa, "inizio")]; G.dati.pos = [p.x, G.alt(p.x, p.z), p.z]; await g._entra(); g.applica_opzioni("qualita"); if opz.has("leggero"): G.cielo.qualita(2); vp.msaa_3d = Viewport.MSAA_2X; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = 0.75; G.flora.visible = false; G.mondo.visible = false; G.mare.visible = false      # negli interni il mondo fuori non serve, e pesa
	G.nemici.liberi = false; G.regia.forza = true; await fr(20); G.ui.visible = false; vp.disable_3d = false; await fr(6)
	for x in String(opz.piani).split(",", false):
		var n := x.get_slice(":", 0); G.regia.filtro = {}; if n.contains("@"): G.cielo.ora = float(n.get_slice("@", 1)); G.cielo.scorre = false; G.cielo._agg = 0.0; n = n.get_slice("@", 0)      # muta_arriva@18.1: a che ora si gira
		if x.contains(":"): for q in x.get_slice(":", 1).split(";"): G.regia.filtro[int(q.get_slice("=", 0))] = float(q.get_slice("=", 1)) if q.contains("=") else 0.0
		print("SCENA ", n); if has_method("p_" + n): await call("p_" + n)
		else: await scena(n)
		await fr(4)
	print("FINE"); OS.kill(OS.get_process_id())

func scena(n: String) -> void:
	match n:
		"drago": var c: Vector3 = G.luoghi.P.drago; G.pg.teletrasporta(c + Vector3(12, 1, 20)); var dr = G.nemici.crea("drago", c + Vector3(0, 0, -8), "tappa"); dr.fase = "attesa"; await Scene.drago(dr); dr.queue_free()
		"mattina": G.scuola.metti_dentro("comune" if not opz.has("leggero") else {0: "scale", 1: "biblioteca", 2: "pozioni", 3: "duelli"}[G.regia.filtro.keys()[0]], {0: Vector3(0, 0, 9), 1: Vector3(-20, 7, 0.6), 2: Vector3(-19, -4, 0), 3: Vector3(14, 0, 0)}[G.regia.filtro.keys()[0]] if opz.has("leggero") else Vector3(0, 7, 18), 0.0); await Scene.mattina()
		"prologo", "arrivo", "castello", "finale_primo", "finale_secondo", "visione": await Callable(Scene, n).call()
		_: await Callable(Scene3, n).call()

# ---------- in prima persona: la mano, la bacchetta, gli incantesimi veri
func _fp(n: String, T: float, pos: Vector3, mira: Callable, azioni: Array, ora: float, cammina := Vector2.ZERO) -> void:
	var vp := get_viewport(); vp.disable_3d = true; G.cielo.ora = ora; G.cielo.scorre = false; G.cielo._agg = 0.0; G.magia.t_scudo = 0.0; if G.magia.scudo: G.magia.scudo.visible = false
	G.pg.set_process(true); G.pg.fermo = false; if pos.y < -500.0: pos.y = G.alt(pos.x, pos.z) + 0.05
	g._posa(pos, 0.0); G.pg.mana = G.pg.mana_max; G.pg.vita = G.pg.vita_max; G.pg.cam.current = true; G.pg._abbassa = 0.0; G.pg.velocity = Vector3.ZERO; _guarda(mira.call(), 1.0); await fr(26); G.pg.mana = G.pg.mana_max; G.magia.attesa = 0.0; _guarda(mira.call(), 1.0); await fr(2); vp.disable_3d = false; await fr(3); segna(n, T); var t := 0.0; var l := azioni.duplicate()
	while t < T:
		_guarda(mira.call(), 0.22); G.pg.auto_mov = cammina
		while not l.is_empty() and t >= float(l[0][0]):
			var a: Array = l.pop_front()
			if a[1] is Callable: a[1].call()
			else: G.magia.attesa = 0.0; G.magia.scelto = a[1]; G.magia.premi()
		await get_tree().process_frame; t += get_process_delta_time()
	G.pg.auto_mov = Vector2.ZERO; G.nemici.svuota()
func _guarda(p: Vector3, k: float) -> void:
	var d: Vector3 = p - G.pg.cam.global_position; G.pg.yaw = lerp_angle(G.pg.yaw, atan2(-d.x, -d.z), k); G.pg.pitch = lerpf(G.pg.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)
func _schiera(tipi: Array, c: Vector3, verso: Vector3, d := 10.0) -> Array:
	var r := []; var la := verso.cross(Vector3.UP).normalized(); for i in tipi.size(): var q := c + verso.normalized() * (d + (i % 2) * 2.5) + la * (i - (tipi.size() - 1) * 0.5) * 3.2; q.y = G.alt(q.x, q.z); var e = G.nemici.crea(tipi[i], q, "tappa"); e.arrabbiato = true; r.append(e)
	return r
func _vivo(l: Array, k: int, su := 0.0) -> Vector3:
	for i in l.size(): var e = l[(k + i) % l.size()]; if is_instance_valid(e) and not e.morto: return e.pos_centro() + Vector3(0, su, 0)
	return G.pg.cam.global_position + G.pg.guarda() * 10.0

func p_lux() -> void:
	var m: Node3D = G.luoghi.nodi.menhir0; var c: Vector3 = G.luoghi.P.rune; var v := m.global_position - c; v.y = 0; var p := m.global_position - v.normalized() * 8.2 + v.cross(Vector3.UP).normalized() * 1.6; p.y = -999.0; G.magia.scelto = "lux"
	await _fp("lux", 3.8, p, func(): return m.global_position + Vector3(0, 1.75, 0), [[1.0, "lux"]], 6.9)
func p_ignis() -> void:
	var c: Vector3 = G.luoghi.P.cerchio; var p := c + Vector3(3, -999, 13); var l := _schiera(["silente", "silente", "silente"], Vector3(p.x, 0, p.z), Vector3(-0.2, 0, -1), 11.0); var b := {"k": 0}
	await _fp("ignis", 2.1, Vector3(p.x, -999, p.z), func(): return _vivo(l, b.k), [[0.45, "ignis"], [0.95, func(): b.k = 1], [1.25, "ignis"], [1.75, func(): b.k = 2], [2.05, "ignis"]], 19.6)
func p_gelum() -> void:
	var c: Vector3 = G.luoghi.P.campo; var p := Vector3(c.x + 10, -999, c.z + 22); var v := Vector3(-0.3, 0, -1).normalized(); var l := _schiera(["lupo", "lupo", "lupo"], Vector3(p.x, 0, p.z), v, 15.0); var b := {"p": Vector3.ZERO}
	var mezzo := func() -> Vector3:
		if b.p == Vector3.ZERO: b.p = Vector3(p.x, 0, p.z) + v * 11.0; b.p.y = G.alt(b.p.x, b.p.z) + 1.35
		return b.p
	await _fp("gelum", 2.1, p, mezzo, [[0.5, "gelum"], [1.5, "vis"]], 16.9)
func p_fulgur() -> void:
	var c: Vector3 = G.luoghi.P.strega; var p := Vector3(c.x - 24, -999, c.z + 30); G.cielo.tempesta = 0.8; G.cielo.tempesta_mira = 0.8; var l := _schiera(["affogato", "affogato", "affogato", "affogato"], Vector3(p.x, 0, p.z), Vector3(0.7, 0, -1), 13.0); var b := {"k": 1}
	await _fp("fulgur", 2.1, p, func(): return _vivo(l, b.k), [[0.5, "fulgur"], [1.2, func(): b.k = 2], [1.6, "fulgur"]], 21.0); G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0
func p_scudo() -> void:
	var c: Vector3 = G.luoghi.P.fonte; var p := Vector3(c.x + 6, -999, c.z + 20); var l := _schiera(["signore"], Vector3(p.x, 0, p.z), Vector3(-0.3, 0, -1), 14.0); var tira := func(): if is_instance_valid(l[0]): var o: Vector3 = l[0].pos_centro() + Vector3(0, 0.6, 0); G.magia.dardo_nemico(o, (G.pg.cam.global_position - o).normalized(), 1.0, 15.0)
	await _fp("scudo", 2.2, p, func(): return _vivo(l, 0), [[0.1, tira], [0.45, tira], [0.75, "scutum"], [0.8, tira], [1.9, "fulgur"]], 18.7)
func p_volo() -> void:
	var a: Vector3 = G.luoghi.P.astralba; var ca: Node3D = G.luoghi.nodi.castello; var L := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	G.pg.modo = "piedi"; var o: Vector3 = L.call(95, 62, 150); g._posa(o, 0.0); G.pg.sali_scopa(); var b := {"t": 0.0}; var pt := [L.call(20, 58, 40), L.call(-10, 62, -20), L.call(-80, 70, -90)]
	G.pg.auto_corri = true; await _fp("volo", 4.2, o, func(): b.t += 0.0; var k := clampf((G.pg.global_position - o).length() / 170.0, 0.0, 1.0); return (pt[0] as Vector3).lerp(pt[1], k).lerp((pt[1] as Vector3).lerp(pt[2], k), k), [], 18.25, Vector2(0, -1)); G.pg.auto_corri = false; G.pg.scendi_scopa()
func p_moda() -> void:
	## cambi d'abito a tempo di musica, davanti al castello
	var ca: Node3D = G.luoghi.nodi.castello; var p: Vector3 = ca.to_global(Vector3(11, 0, 104)); p.y = -999.0; var M = load("res://game/mago.gd"); var s := [[1, 5, 1], [4, 1, 5], [6, 3, 2], [7, 4, 4], [8, 6, 3]]; var az := []
	for i in s.size(): az.append([i * 0.8333, func(): M.metti("veste", s[i][0]); M.metti("legno", s[i][1]); M.metti("pelle", s[i][2]); G.pg.braccia.gesto(["scutum", "lux", "giro", "volatus", "scutum"][i], [Color(1, 0.8, 0.4), Color(1.0, 0.45, 0.2), Color(0.7, 0.85, 1), Color(0.3, 1, 0.9), Color(1, 0.8, 0.5)][i])])
	await _fp("moda", 3.5, p, func(): return ca.to_global(Vector3(-6, 30, 0)), az, 7.5); M.metti("veste", 0); M.metti("legno", 0); M.metti("pelle", 1)
func p_ruggito() -> void:
	## la dragonessa ruggisce in faccia a chi guarda
	var c: Vector3 = G.luoghi.P.drago; G.cielo.ora = 17.35; G.cielo.scorre = false; var fi := c + Vector3(0, 0, -8); fi.y = G.alt(fi.x, fi.z); G.pg.teletrasporta(c + Vector3(12, 1, 20)); var v := Vector3(12, 0, 28).normalized(); var la := v.cross(Vector3.UP)
	var m: Node3D = load("res://game/mats.gd").scena("creature/drago"); G.regia.palco().add_child(m); m.scale = Vector3.ONE * 3.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; m.global_position = fi; m.rotation.y = atan2(v.x, v.z); var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; an.play("fermo"); G.regia.filtro = {0: 2.3}
	await G.regia.gira([{"t": 2.3, "da": fi + v * 17 - la * 5.0 + Vector3(0, 1.3, 0), "a": fi + v * 14.0 - la * 3.0 + Vector3(0, 1.6, 0), "guarda": fi + v * 5.0 + Vector3(0, 3.1, 0), "fov": [50, 44], "ev": [[0.2, func(): an.play("ruggito", 0.15); G.pg.scossa = 0.8]]}], {})
func p_drago() -> void:
	## lo stesso drago, dal vero: soffia, lo scudo regge, risponde un fulmine
	var c: Vector3 = G.luoghi.P.drago; var q := c + Vector3(0, 0, -8); q.y = G.alt(q.x, q.z); var p := Vector3(c.x + 5, -999, c.z + 8); G.pg.teletrasporta(Vector3(p.x, G.alt(p.x, p.z) + 0.1, p.z)); var dr = G.nemici.crea("drago", q, "tappa"); dr.fase = "attesa"; dr._yaw = atan2(p.x - q.x, p.z - q.z); await fr(4); dr.process_mode = Node.PROCESS_MODE_DISABLED
	await _fp("drago", 2.5, p, func(): return dr.global_position + Vector3(0, 4.2, 0), [[0.05, func(): dr.process_mode = Node.PROCESS_MODE_INHERIT; dr._fase("soffio", 3.4)], [0.55, "scutum"], [2.5, "fulgur"]], 18.2); if is_instance_valid(dr): dr.queue_free()
func p_isola() -> void:
	## l'isola che alza la testa e nuota: la scena vera, dal momento in cui e' gia' sveglia
	var f := {"via": false}; G.regia.filtro = {3: 4.2}; var t: Node3D = G.isole.tart
	(func(): await Scene3.tartaruga(); f.via = true).call(); t.metti(0.3); t.svegliati(3.0); while not f.via: await get_tree().process_frame
func p_titolo() -> void:
	var P: Dictionary = G.luoghi.P; var f: Vector3 = P.faro; G.cielo.ora = 6.55; G.cielo.scorre = false; G.regia.filtro = {0: 8.0}
	await G.regia.gira([{"t": 8.0, "da": Vector3(f.x - 150, 9, f.z - 210), "a": Vector3(f.x - 118, 7, f.z - 176), "guarda": f + Vector3(60, 26, 60), "fov": [46, 42]}], {})
func p_mare() -> void:
	## in barca, a vela piena, verso le isole
	var P: Dictionary = G.luoghi.P; G.cielo.ora = 17.7; G.cielo.scorre = false; G.mare.forza = 1.1; G.mare.forza_mira = 1.1; var t: Vector3 = P.tartaruga; var b := Scene3._barca(Vector3(t.x - 420, 0, t.z + 250), 1.0, 9.0); var f := Scene3._con(b); G.regia.filtro = {0: 5.0}
	await G.regia.gira([{"t": 5.0, "da": f.call(-9, 3.2, -14), "a": f.call(8, 2.0, -8), "guarda": f.call(0, 2.0, 9), "fov": [58, 50], "mano": 0.04}], {})
