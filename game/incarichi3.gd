extends "res://game/incarichi.gd"
## Le tre isole del Libro Terzo: gli stessi passi degli incarichi, piu' quelli fatti a mano.
const Testi3 = preload("res://game/testi3.gd")
var _bombe := 0.0
var _vet := {}                    # il vetro: {n, k, t}
var _fuochi: Array = []           # le bocche del vulcano

func _miei() -> Dictionary: return Testi3.ISOLE if G.mondo.nome == "arcipelago" else super()
func svuota() -> void: super(); _fuochi.clear(); _vet = {}; if G.ui: G.ui.togli_pannello()
func inizia(id: String) -> void:
	## la storia apre le tre isole tutte insieme
	if not G.dati.has("inc"): G.dati.inc = {}
	if stato(id) == -1: G.dati.inc[id] = 0
	if stato(id) < 99 and not lav.has(id): _tappa(id)
func _fine(id: String) -> void:
	if not Testi3.ISOLE.has(id): super(id); return
	G.dati.inc[id] = 99; if scelto == id: scelto = ""
	G.storia.isola_fatta(id)
func _agg_testo() -> void:
	if not INC.has("dondola"): super(); return
func riga(id: String) -> String: return testo(id)

# ---------- Dondola
func _fai_muschio(id: String, w: Dictionary, s: Dictionary) -> void:
	w["tot"] = 3
	for i in 3:
		var n: Node3D = G.luoghi.nodi["pietra%d" % i]; if not n.has_node("muschio"): w.n += 1; continue
		var p := pos(s.pp[i]); w.pp.append(p); var k := "inc_%s_%d" % [id, i]; w.bers.append(k)
		G.magia.bersaglio(k, "ventus", p, 2.8, func():
			if not lav.has(id) or lav[id] != w: return
			w.pp.erase(p); G.ui.diario(s.det[w.n]); w.n += 1; var m: Node3D = n.get_node("muschio"); m.name = "via"; G.suono.qui("s_raccogli", p, 4, 0.6, 20); G.suono.qui("s_campana", p, -4, [0.8, 1.0, 1.2][mini(w.n - 1, 2)], 26)
			Fx.emetti(G.magia, {"pos": p, "una": true, "n": 60, "vita": 1.8, "m": Fx.mat_fumo(), "dim": 0.4, "vel": 2.0, "vel2": 6.0, "dir": G.pg.guarda(), "spread": 40, "forma": 0.8, "grav": Vector3(0, -3, 0), "col": [Color(0.16, 0.28, 0.07, 1), Color(0.22, 0.34, 0.10, 0.8), Color(0.2, 0.3, 0.1, 0)]}); m.queue_free()
			var r := MeshInstance3D.new(); r.mesh = Fx.quad(Fx.mat(2, 3.0, "rune.webp", Color(0.55, 1.0, 0.65)), 0.8); n.add_child(r); r.position = Vector3(0, 1.7, 0)
			if w.n >= 3: await get_tree().create_timer(1.5 if not G.prova else 0.05).timeout; avanza(id))
	if w.n >= 3: avanza.call_deferred(id)

func _fai_sveglia(id: String, _w: Dictionary, _s: Dictionary) -> void:
	G.pg.fermo = true; G.suono.fai("s_golem", 4, 0.45); G.pg.scossa = 1.0; await get_tree().create_timer(1.6 if not G.prova else 0.05).timeout
	if G.regia.si_puo(): await load("res://game/scene3.gd").tartaruga()
	else: G.isole.tart.svegliati(6.0 if not G.prova else 0.1); await get_tree().create_timer(6.0 if not G.prova else 0.2).timeout
	# davanti all'occhio
	await G.ui.dissolvi(1.0, 0.6 if not G.prova else 0.02); var c: Vector3 = G.luoghi.P.tartaruga; var a: Vector3 = G.isole.Tartaruga.ASSE; var p := c + a * 119.0; p.y = G.alt(p.x, p.z) + 0.2; G.isole.tart.metti(1.0); G.isole.tart.occhi_mira = 0.85; G.isole.tart.fisso = p
	var t: Vector3 = G.isole.tart.testa.global_position; G.gioco._posa(p, atan2(-(t.x - p.x), -(t.z - p.z))); G.pg.pitch = 0.05; await get_tree().create_timer(0.5 if not G.prova else 0.05).timeout; await G.ui.dissolvi(0.0, 1.2 if not G.prova else 0.02)
	G.ui.dialogo(null, Testi3.TARTARUGA, func(): G.pg.fermo = false; G.isole.tart.fisso = Vector3.INF; G.isole.tart.occhi_mira = 0.55; avanza(id))

# ---------- Cala Promessa
func _fai_lumini(id: String, w: Dictionary, s: Dictionary) -> void:
	w["tot"] = 5; var an := []
	for i in 5:
		var n: Node3D = G.luoghi.nodi["lume%d" % i]; w.pp.append(n); var k := "inc_%s_%d" % [id, i]; w.bers.append(k)
		# chi aspetta, in piedi nell'acqua bassa
		var z := Node3D.new(); w.nodo.add_child(z); z.global_position = n.global_position + Vector3(2.4, 0, 1.6); z.global_position.y = maxf(G.alt(z.global_position.x, z.global_position.z), -1.1); var c := Bestie.affogato(); z.add_child(c); var ap := AnimationPlayer.new(); c.add_child(ap); ap.add_animation_library("", Pg.libreria()); ap.play("morto_fermo"); ap.seek(i * 0.7, true); var v: Vector3 = n.global_position - z.global_position; z.rotation.y = atan2(v.x, v.z); an.append([z, c, ap])
		G.magia.bersaglio(k, "ignis", n, 1.7, func():
			if not lav.has(id) or lav[id] != w: return
			w.pp.erase(n); G.isole.accendi_lume(i); G.ui.diario(s.det[w.n]); w.n += 1; G.suono.qui("s_campana", n.global_position, 2, 0.8 + w.n * 0.08, 30); var q: Array = an[i]; (q[2] as AnimationPlayer).play("saluta", 0.5)
			var tw := (q[0] as Node3D).create_tween(); tw.tween_interval(1.8 if not G.prova else 0.02); tw.tween_callback(func(): Fx.emetti(G.magia, {"pos": q[0].global_position + Vector3(0, 1.0, 0), "una": true, "espl": 0.2, "n": 80, "vita": 3.4, "m": Fx.mat(3, 3.2), "dim": 0.11, "vel": 0.4, "vel2": 1.6, "forma": 0.6, "grav": Vector3(0, 1.0, 0), "turb": 1.0, "col": [Color.WHITE, Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4, 0)]}); G.suono.qui("s_dissolvi", q[0].global_position, -4, 0.8)); tw.tween_property(q[1], "scale", Vector3.ONE * 0.02, 0.9 if not G.prova else 0.02)
			if w.n >= 5: _via_lumi(id), true)

func _via_lumi(id: String) -> void:
	await get_tree().create_timer(3.4 if not G.prova else 0.1).timeout
	if G.regia.si_puo(): await load("res://game/scene3.gd").lanterne()
	else: G.isole.lumi_al_largo(0.1 if G.prova else 6.0)
	avanza(id)

# ---------- Vetriola
func _fai_bocche(id: String, w: Dictionary, s: Dictionary) -> void:
	w["tot"] = 3; _fuochi.clear()
	for i in 3:
		var n: Node3D = G.luoghi.nodi["bocca%d" % i]; var p := n.global_position; w.pp.append(p + Vector3(0, 1.2, 0)); var f := Node3D.new(); w.nodo.add_child(f); f.global_position = p; Fx.fuoco(f, Vector3(0, 0.4, 0), 2.2, true, Color(1.0, 0.45, 0.12))
		var g := Fx.emetti(f, {"n": 70, "vita": 0.9, "m": Fx.mat(4, 1.6, "fire.webp"), "dim": 2.6, "vel": 7.0, "vel2": 12.0, "dir": Vector3.UP, "spread": 9, "forma": 0.4, "col": [Color(1, 0.55, 0.18, 0.8), Color(1, 0.26, 0.05, 0.6), Color(0.5, 0.07, 0.02, 0)], "scala": [0.6, 1.0, 0.5], "anim": true}); _fuochi.append([p, f, true, g, randf() * 3.0]); var k := "inc_%s_%d" % [id, i]; w.bers.append(k)
		G.magia.bersaglio(k, "gelum", p + Vector3(0, 1.2, 0), 2.8, func():
			if not lav.has(id) or lav[id] != w: return
			w.pp.erase(p + Vector3(0, 1.2, 0)); G.ui.diario(s.det[w.n]); w.n += 1; _fuochi[i][2] = false; f.visible = false; g.emitting = false; G.suono.qui("s_soffio", p, 6, 0.7, 30); Fx.emetti(G.magia, {"pos": p + Vector3(0, 0.6, 0), "una": true, "n": 22, "vita": 3.0, "m": Fx.mat_fumo(0.2), "dim": 2.4, "vel": 1.5, "vel2": 4.0, "dir": Vector3.UP, "spread": 26, "col": [Color(0.85, 0.9, 0.95, 0), Color(0.85, 0.9, 0.95, 0.6), Color(0.9, 0.9, 0.95, 0)], "scala": [0.5, 1.2, 2.0], "anim": true}); G.luoghi.metti("oggetti/cristallo2", p.x, p.z, 40, 0.2, 1.5, 200)
			if w.n >= 3: await get_tree().create_timer(1.0 if not G.prova else 0.05).timeout; avanza(id), true)

func _fai_cuore(id: String, w: Dictionary, s: Dictionary) -> void:
	var p := pos(s.pp[0]); w.pp = [p]; w["tot"] = 1; var k := "inc_%s_0" % id; w.bers.append(k)
	G.magia.bersaglio(k, "ignis", p, 6.0, func():
		if not lav.has(id) or lav[id] != w: return
		G.suono.fai("s_golem", 4, 0.4); G.suono.fai("s_scoppio", 4, 0.5); G.pg.scossa = 1.0
		if G.regia.si_puo(): await load("res://game/scene3.gd").vulcano()
		else: G.isole.sveglia_vulcano(G.prova); await get_tree().create_timer(0.1 if G.prova else 2.5).timeout
		G.ui.diario("Si è svegliato! Di cattivo umore! Giù, giù, GIÙ! E guarda in alto!"); avanza(id))

func _pioggia(dt: float) -> void:
	## finche' torni alla fornace, il vulcano si sfoga
	_bombe -= dt; if _bombe > 0.0 or G.pg.fermo or G.pg.modo != "piedi": return
	var o: Vector3 = G.pg.global_position; if o.y < 9.0 or Vector2(o.x - G.luoghi.P.cratere.x, o.z - G.luoghi.P.cratere.z).length() > 250.0: return
	_bombe = randf_range(1.3, 2.3); var p: Vector3 = o + G.pg.velocity * 1.1 + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)); p.y = G.alt(p.x, p.z); var c := Fx.cerchio(G.magia, Color(1.0, 0.4, 0.12), 2.6); c.global_position = p + Vector3(0, 0.15, 0); var b := Node3D.new(); G.magia.add_child(b); var da: Vector3 = p + Vector3(randf_range(-8, 8), 34, randf_range(-8, 8)); b.global_position = da; var r := Mats.scena("natura/rocciaD"); b.add_child(r); r.scale = Vector3.ONE * 0.7; Fx.fuoco(b, Vector3.ZERO, 1.2, true, Color(1.0, 0.45, 0.12))
	var tw := b.create_tween(); tw.tween_property(b, "global_position", p, 1.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func():
		G.suono.qui("s_scoppio", p, 4, 0.8, 24); Fx.scoppio(G.magia, p + Vector3.UP * 0.4, Color(1.0, 0.45, 0.15), 1.8); if G.pg.global_position.distance_to(p) < 2.9: G.pg.colpisci(11.0, p)
		c.queue_free(); b.queue_free())

# il vetro: chi grida comanda
const PASSI_VETRO := 7
func _fai_vetro(id: String, w: Dictionary, _s: Dictionary) -> void:
	var b: Node3D = G.luoghi.nodi.bolla; w.pp = [b]; var n := Node3D.new(); w.nodo.add_child(n); n.global_position = b.global_position; var m := MeshInstance3D.new(); var sf := SphereMesh.new(); sf.radius = 0.5; sf.height = 1.0; sf.radial_segments = 32; sf.rings = 16; var ma := StandardMaterial3D.new(); ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ma.roughness = 0.2; ma.metallic_specular = 0.9; ma.emission_enabled = true; ma.rim_enabled = true; ma.rim = 0.9; sf.material = ma; m.mesh = sf; n.add_child(m); m.scale = Vector3.ONE * 0.24
	var ca := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.018; cy.bottom_radius = 0.018; cy.height = 1.5; cy.material = Mats.prendi("acciaio"); ca.mesh = cy; n.add_child(ca); ca.rotation.x = PI / 2; ca.position = Vector3(0, 0, 0.85)
	_vet = {"id": id, "n": 0, "k": "", "t": 1.6, "m": m, "ma": ma, "prima": {}, "col": 1.0, "col_m": 1.0, "gr": 0.24, "att": true}; _tinta_vetro(); G.ui.mostra_pannello("Il vetro non aspetta", ["FUOCO — Ignis", "SOFFIA — Ventus", "FREDDO — Gelum"], -1, "Lancia quello che grida Ampolla, in fretta"); w["tot"] = 1
func _tinta_vetro() -> void:
	var c := Color(0.55, 0.85, 1.0).lerp(Color(1.0, 0.42, 0.10), _vet.col); _vet.ma.albedo_color = Color(c, lerpf(0.45, 0.9, _vet.col)); _vet.ma.emission = c; _vet.ma.emission_energy_multiplier = lerpf(0.25, 2.6, _vet.col); _vet.m.scale = Vector3(1.0, 1.06, 1.0) * _vet.gr
func _vetro(dt: float) -> void:
	var v: Dictionary = _vet; v.col = G.segui(v.col, v.col_m, 2.0, dt); v.gr = G.segui(v.gr, 0.24 + 0.055 * v.n, 3.0, dt); _tinta_vetro(); if not G.ui.dial.is_empty() or G.pg.fermo: return
	if G.pg.global_position.distance_to(v.m.global_position) > 14.0: return
	v.t -= dt; var am: Node3D = G.storia.npc.get("ampolla")
	if v.k == "":
		if v.t > 0.0: return
		var l := ["ignis", "ventus", "gelum"]; if v.n == 0: v.k = "ignis"
		else: l.erase(v.get("ult", "")); v.k = l[randi() % l.size()]
		v.t = lerpf(4.6, 3.0, v.n / float(PASSI_VETRO)) + (1.2 if G.pad else 0.0); v.prima = (G.storia._lanciati as Dictionary).duplicate(); G.ui.segnala(Testi3.VETRO[v.k], G.magia.colore(v.k)); G.ui.fumetto("Mastra Ampolla", Testi3.VETRO[v.k], v.t); if am: am.parla_t = 0.8; G.suono.voce(am.global_position + Vector3(0, 1.5, 0), 1.3)
		return
	for s in G.storia._lanciati:
		if int(G.storia._lanciati[s]) > int(v.prima.get(s, 0)) and s in ["ignis", "ventus", "gelum", "fulgur", "vis"]:
			if s == v.k: _vetro_ok(am); return
			_vetro_no(am); return
	if v.t <= 0.0: _vetro_no(am)
func _vetro_ok(_am: Node3D) -> void:
	var v: Dictionary = _vet; v.n += 1; v["ult"] = v.k; v.col_m = {"ignis": 1.0, "ventus": 0.7, "gelum": 0.15}[v.k]; v.k = ""; v.t = 0.9; G.suono.fai("s_stella", -6, 0.8 + v.n * 0.09); G.ui.mostra_pannello("Il vetro non aspetta", ["FUOCO — Ignis", "SOFFIA — Ventus", "FREDDO — Gelum"], -1, "%d su %d" % [v.n, PASSI_VETRO]); Fx.scoppio(G.magia, v.m.global_position, Color(1.0, 0.75, 0.4), 0.7)
	if v.n >= PASSI_VETRO: var id: String = v.id; _vet = {}; G.ui.togli_pannello(); G.suono.fai("s_forziere", 0, 1.2); G.magia.onda(G.luoghi.nodi.bolla.global_position, Color(1.0, 0.8, 0.5), 7.0); avanza(id); return
	G.ui.fumetto("Mastra Ampolla", Testi3.VETRO_SI[(v.n - 1) % Testi3.VETRO_SI.size()], 1.2)
func _vetro_no(_am: Node3D) -> void:
	var v: Dictionary = _vet; v.n = 0; v.k = ""; v.t = 2.6; v.col_m = 1.0; v.gr = 0.1; v["err"] = int(v.get("err", -1)) + 1; G.suono.qui("s_vetro", v.m.global_position, 6, 1.0, 14); G.ui.fumetto("Mastra Ampolla", Testi3.VETRO_NO[v.err % 3], 2.4); G.ui.mostra_pannello("Il vetro non aspetta", ["FUOCO — Ignis", "SOFFIA — Ventus", "FREDDO — Gelum"], -1, "Da capo")

func _process(dt: float) -> void:
	super(dt)
	if G.gioco == null or not G.gioco.in_gioco or not INC.has("dondola"): return
	if not _vet.is_empty() and is_instance_valid(_vet.m): _vetro(dt)
	elif not _vet.is_empty(): _vet = {}
	if stato("vetriola") == 5: _pioggia(dt)
	for f in _fuochi:
		if not f[2] or not is_instance_valid(f[1]): continue
		f[4] += dt; var su: bool = fposmod(f[4], 3.2) < 2.1; f[3].emitting = su; f[1].visible = true
		if su and Vector2(G.pg.global_position.x - f[0].x, G.pg.global_position.z - f[0].z).length() < 2.6 and G.pg.global_position.y < f[0].y + 9.0: G.pg.colpisci(9.0, f[0]); f[4] = 2.1
