extends Node3D
## Gli incarichi: piccole storie nei villaggi, una tappa alla volta. Le parole stanno in testi_inc.gd.
## Stato in G.dati.inc: assente = da prendere, 0… = tappa, 99 = finito.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Bestie = preload("res://game/bestie.gd")
const Testi = preload("res://game/testi_inc.gd")
const Pg = preload("res://game/pg.gd")
const Diario = preload("res://game/diario.gd")
const COL := Color(0.55, 0.88, 1.0)
var INC: Dictionary = Testi.INC     # gli incarichi di questa mappa
var lav := {}                      # incarico -> {k, s, nodo, pp, n, t, …}: la tappa in corso
var voci := {}                     # abitante -> [[incarico, Callable]]
var arredi := {}                   # incarico -> [Node3D]
var scelto := ""                   # quello che segue la bussola
var _t := 0.0
var _segni := {}
var _mus: Node3D

func stato(id: String) -> int: return int((G.dati.get("inc", {}) as Dictionary).get(id, -1))
func fatto(id: String) -> bool: return stato(id) >= 99
func attivi() -> Array: return INC.keys().filter(func(i): return stato(i) >= 0 and stato(i) < 99)
func aperto(id: String) -> bool:
	if not INC.has(id) or not INC[id].has("dopo"): return false
	var q: Dictionary = INC[id]; if q.has("se") and not G.dati.get(q.se, false): return false
	return stato(id) == -1 and (G.storia.libro() >= 2 or q.dopo == "" or G.storia.fatta(q.dopo))
func pos(a: Array) -> Vector3:
	if String(a[0]).begins_with("@"): var n: Node3D = G.luoghi.nodi.get(String(a[0]).substr(1)); return n.to_global(Vector3(a[1], a[2], a[3])) if n else Vector3.ZERO
	if not G.luoghi.P.has(a[0]): return Vector3.ZERO      # un posto di un'altra mappa
	var q: Vector3 = G.luoghi.P[a[0]]; var x: float = q.x + a[1]; var z: float = q.z + a[2]; return Vector3(x, maxf(G.alt(x, z), -0.2) + (a[3] if a.size() > 3 else 0.0), z)

func _miei() -> Dictionary: return Testi.INC if G.mondo.nome == "brumaria" else {}
func svuota() -> void:
	for id in lav.keys(): _via(id)
	for id in arredi: for n in arredi[id]: if is_instance_valid(n): n.queue_free()
	for n in _segni.values(): if is_instance_valid(n): n.queue_free()
	lav.clear(); arredi.clear(); voci.clear(); _segni.clear(); _t = 0.0

func allestisci() -> void:
	svuota(); INC = _miei(); if INC.is_empty(): return
	if not G.dati.has("inc"): G.dati.inc = {}
	if INC.has("cane"): _bacheca()
	for id in INC: _arreda(id); if stato(id) >= 0 and stato(id) < 99: _tappa(id)
	scelto = G.dati.get("inc_scelto", ""); if scelto != "" and not lav.has(scelto): scelto = ""
	_agg_testo()

# ---------- oggetti che restano: il cane sul molo, la rana sulla fontana
func _modello(n: String) -> Node3D:
	if n.contains("#"): var q := n.split("#"); var m := MeshInstance3D.new(); m.mesh = Mats.maglia(q[0], q[1]); return m
	return Mats.scena(n)
func _arreda(id: String) -> void:
	for n in arredi.get(id, []): if is_instance_valid(n): n.queue_free()
	arredi[id] = []; var st := stato(id)
	for c in INC[id].get("cose", []):
		if st < int(c.da) or st >= int(c.a) + (1 if int(c.a) >= 99 else 0) or (st == -1 and not aperto(id) and int(c.da) == -1): continue
		var n := _modello(c.m); add_child(n); n.global_position = pos(c.p); n.rotation_degrees.y = c.g; n.scale = Vector3.ONE * float(c.s); arredi[id].append(n)
		var l: Array = n.find_children("*", "AnimationPlayer", true, false)
		if not l.is_empty(): var ap: AnimationPlayer = l[0]; var a: String = c.an if ap.has_animation(c.an) else _riposo(ap); if a != "": ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR; ap.play(a)
static func _riposo(ap: AnimationPlayer) -> String:
	for a in ap.get_animation_list(): if a.to_lower().contains("idle") or a == "fermo": return a
	return ap.get_animation_list()[0] if ap.get_animation_list().size() > 0 else ""

func _bacheca() -> void: var n := bacheca(pos(["portolume", 9.4, 25.5]), 270.0); G.luoghi.nodi["bacheca"] = n; G.gioco.interagibile("bacheca", n, 3.2, "Leggi la bacheca", _leggi, 1.4)
func bacheca(p: Vector3, giro: float) -> Node3D:
	var n := Node3D.new(); G.luoghi.add_child(n); n.global_position = p; n.rotation_degrees.y = giro; var le := Mats.prendi("legnoS")
	for q in [[Vector3(0.14, 2.3, 0.14), Vector3(-0.95, 1.15, 0)], [Vector3(0.14, 2.3, 0.14), Vector3(0.95, 1.15, 0)], [Vector3(2.1, 1.25, 0.08), Vector3(0, 1.45, 0)], [Vector3(2.4, 0.1, 0.5), Vector3(0, 2.32, 0.05)]]: var b := BoxMesh.new(); b.size = q[0]; b.material = le; var m := MeshInstance3D.new(); m.mesh = b; m.position = q[1]; n.add_child(m); m.visibility_range_end = 120.0
	for q in [[-0.62, 1.62, 4], [0.05, 1.42, -3], [0.60, 1.66, 6], [-0.28, 1.12, -8], [0.66, 1.15, 3]]:
		var m := MeshInstance3D.new(); var b := QuadMesh.new(); b.size = Vector2(0.42, 0.52); var ma := StandardMaterial3D.new(); ma.albedo_color = Color(0.88, 0.80, 0.62); ma.roughness = 0.95; b.material = ma; m.mesh = b; m.position = Vector3(q[0], q[1], 0.052); m.rotation_degrees.z = q[2]; n.add_child(m); m.visibility_range_end = 60.0
		for k in 5: var r := MeshInstance3D.new(); var bb := QuadMesh.new(); bb.size = Vector2(0.30 - (k % 3) * 0.05, 0.022 if k > 0 else 0.05); var mi := StandardMaterial3D.new(); mi.albedo_color = Color(0.20, 0.13, 0.08); bb.material = mi; r.mesh = bb; r.position = Vector3(0, 0.16 - k * 0.08, 0.004); m.add_child(r); r.visibility_range_end = 14.0
	var s := StaticBody3D.new(); s.collision_layer = 1; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(2.1, 2.3, 0.25); c.shape = x; c.position.y = 1.15; s.add_child(c); n.add_child(s)
	return n
func _leggi() -> void:
	if G.lavori == null or not G.lavori.bacheche.has("portolume"): _cacce(); return
	if not G.lavori.cor.is_empty(): G.lavori.leggi("portolume"); return
	G.ui.dialogo(null, [["Avviso", "Due file di fogli. A sinistra le cacce, a destra i lavori."], {"scelte": [["Lavori del giorno", func(): G.lavori.leggi.call_deferred("portolume")], ["Cacce aperte", func(): _cacce.call_deferred()], ["Un'altra volta", Callable()]]}], Callable())
func _cacce() -> void:
	var l: Array = INC.keys().filter(func(i): return INC[i].da == "@bacheca" and aperto(i))
	if l.is_empty(): G.ui.dialogo(null, [["Avviso", "Cercasi gatto. Risponde al nome di «Gatto»."], ["Avviso", "La Capitana Brezza ricorda che le lanterne del molo NON sono in regalo."]] if attivi().filter(func(i): return INC[i].has("caccia")).is_empty() else [["Avviso", "Nessun altro avviso. Uno, strappato da poco, l'hai preso tu."]], Callable()); return
	var sc := []; for i in l.slice(0, 4): sc.append([INC[i].nome.trim_prefix("Caccia: "), func(): _proponi.call_deferred(i)])
	sc.append(["Un'altra volta", Callable()]); G.ui.dialogo(null, [["Avviso", "Cacce aperte. Chi torna intero passa a riscuotere."], {"scelte": sc}], Callable())

# ---------- prendere un incarico
func _chi(id: String) -> Node3D: return G.storia.npc.get(INC[id].da)
func _proponi(id: String) -> void:
	var q: Dictionary = INC[id]; var n: Node3D = _chi(id); var si := [false]
	G.ui.dialogo(n, q.inizio + [{"scelte": [["Ci penso io", func(): si[0] = true], ["Adesso non posso", Callable()]]}], func(): if si[0]: accetta(id))
func accetta(id: String) -> void:
	if stato(id) != -1: return
	G.dati.inc[id] = 0; scelto = id; G.dati.inc_scelto = id; G.suono.fai("m_j_missione", -12, 1.15); G.ui.notifica("Nuovo incarico: %s" % INC[id].nome); if INC[id].get("dono", "") == "canna": G.dati.canna = 1; G.ui.notifica("Una canna da pesca. Usala da qualunque riva")
	_arreda(id); _tappa(id); G.gioco.salva()

func parla(npc: String) -> bool:
	## chiamato quando il giocatore parla con qualcuno: vero se c'era qualcosa da dire
	var l: Array = voci.get(npc, []); if not l.is_empty(): (l[0][1] as Callable).call(); return true
	for id in INC: if aperto(id) and INC[id].da == npc: _proponi(id); return true
	return false

# ---------- le tappe
func _via(id: String) -> void:
	var w: Dictionary = lav.get(id, {}); if w.is_empty(): return
	for k in w.get("inter", []): G.gioco.togli_interagibile(k)
	for k in w.get("bers", []): G.magia.togli_bersaglio(k)
	for e in w.get("vivi", []): if is_instance_valid(e): if not e.morto: e.queue_free()
	if is_instance_valid(w.nodo): w.nodo.queue_free()
	for n in voci: voci[n] = voci[n].filter(func(v): return v[0] != id)
	lav.erase(id)

func avanza(id: String) -> void:
	if not lav.has(id): return
	_via(id); var k := stato(id) + 1; (G.dati.get("inc_n", {}) as Dictionary).erase(id); G.suono.fai("s_sigillo", -10, 1.2)
	if k >= (INC[id].passi as Array).size(): _fine(id); return
	G.dati.inc[id] = k; _arreda(id); _tappa(id); G.gioco.salva()

func _fine(id: String) -> void:
	var q: Dictionary = INC[id]; G.dati.inc[id] = 99; _arreda(id); G.suono.fai("m_j_missione", -9, 1.0); G.ui.titolo(q.nome, "Incarico concluso", 2.8); var p: Dictionary = q.premio
	if p.has("monete"): G.gioco.monete(int(p.monete))
	if p.has("infusi"): G.dati.infusi = int(G.dati.get("infusi", 0)) + int(p.infusi); G.ui.notifica("+%d infusi" % int(p.infusi))
	if p.has("vita"): G.pg.vita_max += float(p.vita); G.dati.vita_max = G.pg.vita_max; G.pg.vita = G.pg.vita_max; G.ui.notifica("+%d vita" % int(p.vita))
	if p.has("mana"): G.pg.mana_max += float(p.mana); G.dati.mana_max = G.pg.mana_max; G.ui.notifica("+%d mana" % int(p.mana))
	if p.has("potere"): G.dati.potere = int(G.dati.get("potere", 0)) + 1; G.ui.notifica("Incantesimi più potenti: +10%")
	G.ui.diario(q.fine); if scelto == id: var l := attivi(); scelto = l[0] if not l.is_empty() else ""; G.dati.inc_scelto = scelto
	_agg_testo(); G.gioco.salva()

func _tappa(id: String) -> void:
	var s: Dictionary = INC[id].passi[stato(id)]; var n := Node3D.new(); add_child(n); var w := {"k": stato(id), "s": s, "nodo": n, "pp": [], "n": 0, "t": 0.0, "inter": [], "bers": [], "vivi": []}; lav[id] = w
	match s.k:
		"parla": _voce(id, s)
		"usa": _usa(id, w, s)
		"raccogli": _raccogli(id, w, s)
		"magia": _magia(id, w, s)
		"vai", "caccia": w.pp = [pos(s.p)]
		"segui": _segui(id, w, s)
		"gara": _gara(id, w, s)
		"pesca": w.base = int(G.dati.get("pescati", 0)) - int((G.dati.get("inc_n", {}) as Dictionary).get(id, 0))
	_agg_testo()

func _voce(id: String, s: Dictionary) -> void:
	if not voci.has(s.id): voci[s.id] = []
	voci[s.id].append([id, func():
		var n: Node3D = G.storia.npc.get(s.id); var d := []
		for r in s.d:
			if r is Dictionary: d.append({"scelte": (r.scelte as Array).map(func(x): return [x[0], func(): G.ui.dial.righe = (G.ui.dial.righe as Array).slice(0, G.ui.dial.k + 1) + INC[id].rami[x[1]] + (G.ui.dial.righe as Array).slice(G.ui.dial.k + 1)])})
			else: d.append(r)
		G.ui.dialogo(n, d, func(): avanza(id))])

func _alone(n: Node3D, col := COL, r := 0.6) -> void: Fx.magia_aria(n, col, r, 14)
func _posa(w: Dictionary, s: Dictionary, p: Vector3) -> Node3D:
	var n := Node3D.new(); w.nodo.add_child(n); n.global_position = p
	if s.has("m"):
		var m := _modello(s.m); n.add_child(m); m.scale = Vector3.ONE * float(s.get("gr", 1.0) if s.get("s", 1.0) is String else s.get("s", 1.0)); if s.has("col"): for x in m.find_children("*", "MeshInstance3D", true, false): var c := StandardMaterial3D.new(); c.albedo_color = Color.html(s.col); c.emission_enabled = true; c.emission = Color.html(s.col); c.emission_energy_multiplier = 0.9; c.roughness = 0.2; x.material_override = c
		var l: Array = m.find_children("*", "AnimationPlayer", true, false); if not l.is_empty(): var a := _riposo(l[0]); if a != "": (l[0] as AnimationPlayer).play(a)
	return n

func _usa(id: String, w: Dictionary, s: Dictionary) -> void:
	var p := pos(s.p); var n := _posa(w, s, p); if s.has("m"): _alone(n)
	w.pp = [p]; var k := "inc_" + id; w.inter.append(k)
	G.gioco.interagibile(k, n, float(s.get("r", 2.8)), s.et, func():
		G.gioco.togli_interagibile(k); if s.has("m") and not (s.m as String).begins_with("creature/rana") and not (s.m as String).contains("lastra") and not (s.m as String).contains("lanterna"): n.visible = false
		if s.has("aspetta"): await aspetta(float(s.aspetta))
		if not lav.has(id): return
		G.ui.dialogo(null, s.d, func():
			if s.has("fai"): call("_fai_" + s.fai, id, w, s)
			else: avanza(id)), 0.3)

func aspetta(ora: float) -> void:
	## ti siedi, e il tempo passa
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 1.2 if not G.prova else 0.02); G.cielo.ora = fposmod(ora, 24.0); G.cielo._agg = 0; await get_tree().create_timer(0.8 if not G.prova else 0.02).timeout; await G.ui.dissolvi(0.0, 1.6 if not G.prova else 0.02); G.pg.fermo = false

func _presi(id: String) -> Array:
	if not G.dati.has("inc_n"): G.dati.inc_n = {}
	if not G.dati.inc_n.has(id) or not G.dati.inc_n[id] is Array: G.dati.inc_n[id] = []
	return G.dati.inc_n[id]
func _raccogli(id: String, w: Dictionary, s: Dictionary) -> void:
	var gia := _presi(id).map(func(x): return int(x)); w.n = gia.size()
	for i in s.pp.size():
		if i in gia: continue
		var o: Dictionary = s.pp[i]; var p := pos(o.p); var n := _posa(w, o, p); _alone(n, COL, 0.5); w.pp.append(p); var k := "inc_%s_%d" % [id, i]; w.inter.append(k)
		G.gioco.interagibile(k, n, 2.8, o.et, func():
			G.gioco.togli_interagibile(k); n.queue_free(); w.pp.erase(p); w.n += 1; _presi(id).append(i); G.suono.fai("s_raccogli", -3); G.magia.onda(p + Vector3.UP * 0.4, COL, 3.0); if o.has("det"): G.ui.diario(o.det)
			_agg_testo(); if w.n >= s.pp.size(): avanza(id), 0.2)

func _magia(id: String, w: Dictionary, s: Dictionary) -> void:
	if s.has("fai"): call("_fai_" + s.fai, id, w, s); return
	var volte := int(s.get("volte", 1)); w["tot"] = s.pp.size() * volte; w["acc"] = []
	for i in s.pp.size():
		var p := pos(s.pp[i]); var n := _posa(w, s, p); var b := p + Vector3(0, float(s.get("alto", 0.0)), 0); w.pp.append(b); _bersaglio(id, w, s, i, n, b)
func _bersaglio(id: String, w: Dictionary, s: Dictionary, i: int, n: Node3D, b: Vector3) -> void:
	var k := "inc_%s_%d" % [id, i]; if not k in w.bers: w.bers.append(k)
	G.magia.bersaglio(k, s.s, b, float(s.get("r", 1.6)), func():
		if not lav.has(id) or lav[id] != w: return
		w.n += 1; if s.s == "ignis": var f := Fx.fuoco(n, n.to_local(b), 0.55); w.acc.append([i, n, b, f]); if w.n == 1 and s.has("tempo"): w.t = float(s.tempo)
		if s.has("det"): G.ui.diario(s.det[mini(w.n - 1, s.det.size() - 1)])
		if s.s == "ventus": G.suono.qui("s_cigolio", b, 4, 0.7, 30)
		_agg_testo()
		if w.n >= int(w.tot): w.pp.erase(b); await get_tree().create_timer(0.6 if not G.prova else 0.05).timeout; avanza(id)
		elif int(s.get("volte", 1)) > 1:
			await get_tree().create_timer(1.2 if not G.prova else 0.05).timeout
			if lav.has(id) and lav[id] == w: _bersaglio(id, w, s, i, n, b)
		else: w.pp.erase(b))

func _segui(id: String, w: Dictionary, s: Dictionary) -> void:
	var pp: Array = (s.pp as Array).map(func(a): return pos(a) + Vector3(0, 1.3, 0)); w["via"] = pp; w["i"] = 1; var n := Node3D.new(); w.nodo.add_child(n); n.global_position = pp[0]; w["luce"] = n; w.pp = [n]
	var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(0, 3.6, "", Color(0.45, 0.95, 1.0)), 0.7); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(q); Fx.magia_aria(n, Color(0.5, 0.95, 1.0), 0.35, 24); G.luoghi.luce(n, Vector3.ZERO, Color(0.45, 0.9, 1.0), 2.0, 9.0, true, true)

func _gara(id: String, w: Dictionary, s: Dictionary) -> void:
	w["anelli"] = []; w["i"] = 0
	for a in s.pp: var p := pos(a) + Vector3(0, 2.0, 0); var n := Node3D.new(); w.nodo.add_child(n); n.global_position = p; var m := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 2.5; t.outer_radius = 2.75; t.rings = 40; t.ring_segments = 8; t.material = Fx_oro(); m.mesh = t; m.rotation.x = PI / 2; n.add_child(m); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.anelli.append(n)
	for i in w.anelli.size(): var q: Vector3 = w.anelli[(i + 1) % w.anelli.size()].global_position; w.anelli[i].look_at(Vector3(q.x, w.anelli[i].global_position.y, q.z))
	w.pp = [w.anelli[0].global_position]; _anelli(w)
static var _oro: StandardMaterial3D
static func Fx_oro() -> StandardMaterial3D:
	if _oro == null: _oro = StandardMaterial3D.new(); _oro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _oro.albedo_color = Color(2.4, 1.7, 0.7)
	return _oro
func _anelli(w: Dictionary) -> void: for i in w.anelli.size(): w.anelli[i].visible = i >= w.i and i < w.i + 3; w.anelli[i].scale = Vector3.ONE * (1.0 if i == w.i else 0.7)

# ---------- la scena di Briciola e Bastone
func _fai_bastone(id: String, w: Dictionary, s: Dictionary) -> void:
	var a: Vector3 = pos(["@molo1", 0.0, -3.4, 17.0]); var m0: Vector3 = pos(["@molo1", 0.0, 0.02, 8.6]); var n := Node3D.new(); w.nodo.add_child(n); n.global_position = a; var c := Bestie.affogato(); n.add_child(c); var ap := AnimationPlayer.new(); c.add_child(ap); ap.add_animation_library("", Pg.libreria()); ap.play("morto_cammina"); var dv := pos(["@molo1", 0.0, 0.02, 2.0]) - m0; n.rotation.y = atan2(dv.x, dv.z); G.luoghi.luce(n, Vector3(0, 1.2, 0), Color(0.4, 0.95, 0.9), 1.6, 8.0, true); w.pp = [n]
	var tw := n.create_tween(); tw.tween_property(n, "global_position", m0, 7.0 if not G.prova else 0.2).set_trans(Tween.TRANS_SINE); tw.tween_callback(func(): ap.play("morto_fermo", 0.5)); var k := "inc_" + id; w.bers.append(k)
	var pe := Node3D.new(); n.add_child(pe); pe.position.y = 1.2; w.pp = [pe]
	G.magia.bersaglio(k, "lux", pe, 1.8, func():
		if not lav.has(id): return
		ap.play("fermo2", 0.8); G.suono.fai("s_stella", -4, 0.8); Fx.scoppio(G.magia, n.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.9, 0.6), 1.4)
		G.ui.dialogo(null, [["Bastone", "…Briciola?"], ["Bastone", "Ti avevo detto: aspetta qui. Sei stata brava. Sei stata bravissima."], ["Bastone", "Adesso basta aspettare."], ["Bastone", "Tu, con la luce. C'è un ragazzo che le porta il pane di nascosto e pensa che io non lo veda. Diglielo, che va bene."]], func():
			ap.play("saluta", 0.4); G.suono.fai("s_dissolvi", -4, 0.7); Fx.emetti(G.magia, {"pos": n.global_position + Vector3(0, 1.0, 0), "una": true, "espl": 0.2, "n": 90, "vita": 3.2, "m": Fx.mat(3, 3.2), "dim": 0.10, "vel": 0.4, "vel2": 1.6, "forma": 0.6, "grav": Vector3(0, 0.9, 0), "turb": 1.0, "col": [Color.WHITE, Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4, 0)]}); var t2 := n.create_tween(); t2.tween_interval(1.6 if not G.prova else 0.05); t2.tween_property(c, "scale", Vector3.ONE * 0.02, 0.9 if not G.prova else 0.05); t2.tween_callback(func(): avanza(id))))

# ---------- cosa succede mentre si gioca
func _ora_ok(s: Dictionary) -> bool:
	if not s.has("ora"): return true
	var h: float = G.cielo.ora; var a: float = s.ora[0]; var b: float = s.ora[1]; return (h >= a and h <= b) if a < b else (h >= a or h <= b)
func _attesa(id: String, w: Dictionary, s: Dictionary, p: Vector3, vicino: bool) -> void:
	## sei nel posto giusto all'ora sbagliata: ci si puo' sedere
	var k := "inc_att_" + id; var serve: bool = vicino and not _ora_ok(s)
	if serve and not G.gioco.ha_interagibile(k): w.inter.append(k); G.gioco.interagibile(k, p, 9.0, "Siediti ad aspettare " + ("la notte" if s.ora[0] >= 19.0 else ("l'alba" if s.ora[0] < 7.0 else ("il tramonto" if s.ora[0] > 16.0 else "mezzogiorno"))), func(): G.gioco.togli_interagibile(k); await aspetta(float(s.ora[0]) + 0.4))
	elif not serve: G.gioco.togli_interagibile(k)

func _process(dt: float) -> void:
	if G.gioco == null or not G.gioco.in_gioco or INC.is_empty(): return
	_t -= dt; var ogni := _t <= 0.0; if ogni: _t = 0.4; _agg_segni()
	if G.in_scuola(): return
	var o: Vector3 = G.pg.global_position
	for id in lav.keys():
		if not lav.has(id): continue
		var w: Dictionary = lav[id]; var s: Dictionary = w.s
		match s.k:
			"vai":
				if s.has("tasca") and ogni: w.t += 0.4; if w.t > 22.0 and G.suono.combatti <= 0.0 and w.n < s.tasca.size(): w.t = 0.0; G.ui.suggerisci(s.tasca[w.n], 5.0); w.n += 1
				if ogni:
					var d := Vector2(o.x - w.pp[0].x, o.z - w.pp[0].z).length()
					if s.has("ora"): _attesa(id, w, s, w.pp[0], d < float(s.r))
					if d < float(s.r) and _ora_ok(s) and not G.pg.fermo and G.pg.modo != "scopa":
						if s.has("det"): G.ui.diario(s.det)
						avanza(id)
			"caccia": if ogni: _caccia(id, w, s, o)
			"pesca":
				var q := int(G.dati.get("pescati", 0)) - int(w.base)
				if q != w.n:
					w.n = q; if not G.dati.has("inc_n"): G.dati.inc_n = {}
					G.dati.inc_n[id] = q; _agg_testo()
					if q >= int(s.n): avanza(id)
			"magia":
				if ogni and not s.has("fai") and w.n == 0 and G.magia.bersagli.is_empty(): _via(id); _tappa(id); continue      # qualcuno ha svuotato i bersagli: si rimettono
				if w.t > 0.0 and lav.has(id):
					w.t -= dt; if ogni: G.ui.suggerisci("Restano %d secondi" % int(ceil(w.t)), 0.6)
					if w.t <= 0.0 and w.n < int(w.tot): _rispegni(id, w, s)
			"segui": _guida(id, w, s, o, dt)
			"gara": _corri(id, w, s, o, dt)

func _rispegni(id: String, w: Dictionary, s: Dictionary) -> void:
	G.suono.fai("s_soffio", -2, 0.8); G.ui.diario("Si sono riaddormentate. Più in fretta: una dietro l'altra."); for a in w.acc: a[3].queue_free(); w.pp.append(a[2]); _bersaglio(id, w, s, a[0], a[1], a[2])
	w.acc.clear(); w.n = 0; w.t = 0.0; _agg_testo()

func _caccia(id: String, w: Dictionary, s: Dictionary, o: Vector3) -> void:
	var p: Vector3 = w.pp[0]; var d := Vector2(o.x - p.x, o.z - p.z).length()
	if not w.has("nati"):
		if s.has("ora"): _attesa(id, w, s, p, d < 26.0)
		if d < 62.0 and _ora_ok(s) and G.pg.modo != "scopa" and not G.pg.fermo:
			w["nati"] = true; var uc: int = w.get("uccisi", 0)
			for i in range(uc, s.chi.size()):
				var c: Array = s.chi[i]; var a := i * TAU / maxf(s.chi.size(), 1) + 0.4; var z := p + (Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 5.5)); z.y = G.alt(z.x, z.z); var e: Node3D = G.nemici.crea(c[0], z, "inc", float(c[1]), c[2] if c.size() > 2 else ""); w.vivi.append(e); e.quando_muore = func(): w["uccisi"] = int(w.get("uccisi", 0)) + 1; _agg_testo()
		return
	w.vivi = w.vivi.filter(func(e): return is_instance_valid(e) and not e.morto)
	if int(w.get("uccisi", 0)) >= s.chi.size(): avanza(id); return
	if w.vivi.is_empty() or d > 190.0:          # te ne sei andato, o sono spariti: si ricomincia da chi manca
		for e in w.vivi: e.queue_free()
		w.vivi.clear(); w.erase("nati")

func _guida(id: String, w: Dictionary, s: Dictionary, o: Vector3, dt: float) -> void:
	var n: Node3D = w.luce; var via: Array = w.via; var d := Vector2(o.x - n.global_position.x, o.z - n.global_position.z).length(); var ok := _ora_ok(s); n.visible = ok
	if _t >= 0.39: _attesa(id, w, s, n.global_position, d < 30.0)
	if not ok or d > 13.0: return
	var m: Vector3 = via[w.i]; var v := m - n.global_position; v.y = 0; var ve := 3.0 * float(s.get("vel", 1.0)) * (1.0 if d > 3.0 else 2.4)
	if v.length() < 0.6:
		w.i += 1; if w.i >= via.size(): G.suono.fai("s_stella", -6, 1.3); avanza(id)
		return
	var p := n.global_position + v.normalized() * ve * dt; p.y = G.segui(n.global_position.y, maxf(G.alt(p.x, p.z), 0.0) + 1.3 + sin(int(Engine.get_process_frames() * 41.6667) * 0.0021) * 0.3, 4, dt); n.global_position = p

func _corri(id: String, w: Dictionary, s: Dictionary, o: Vector3, dt: float) -> void:
	var n: Node3D = w.anelli[w.i]
	if w.t > 0.0:
		w.t -= dt; if _t >= 0.39: G.ui.suggerisci("%d secondi  ·  cerchio %d di %d" % [int(ceil(w.t)), w.i, w.anelli.size()], 0.6)
		if w.t <= 0.0: w.i = 0; w.pp = [w.anelli[0].global_position]; _anelli(w); G.ui.diario("Fuori tempo. Il fratello, da qualche parte, sta ridendo. Si riparte dal primo cerchio."); return
	if Vector2(o.x - n.global_position.x, o.z - n.global_position.z).length() < 3.4 and absf(o.y - n.global_position.y) < 5.0:
		if not G.pg.sella:
			if _t >= 0.39: G.ui.suggerisci("In sella: {cavallo} per chiamare Nuvola", 2.0)
			return
		if w.i == 0: w.t = float(s.tempo)
		w.i += 1; G.suono.fai("s_raccogli", -2, 0.9 + w.i * 0.05); Fx.scoppio(G.magia, n.global_position, Color(1.0, 0.8, 0.4), 1.6)
		if w.i >= w.anelli.size(): G.ui.suggerisci("Finito, con %d secondi d'avanzo" % int(w.t), 4.0); avanza(id); return
		w.pp = [w.anelli[w.i].global_position]; _anelli(w)

# ---------- cosa si vede: segni sulle teste, bussola, riga sotto l'obiettivo
func _agg_segni() -> void:
	var l := {}
	for n in voci: if not voci[n].is_empty(): l[n] = true
	for id in INC: if aperto(id) and not String(INC[id].da).begins_with("@"): l[INC[id].da] = true
	for n in _segni.keys():
		if l.has(n) and is_instance_valid(_segni[n]): continue
		if is_instance_valid(_segni[n]): _segni[n].queue_free()
		_segni.erase(n)
	for n in l:
		var g: Node3D = G.storia.npc.get(n); if g == null or not is_instance_valid(g): continue
		if not _segni.has(n):
			var z := Label3D.new(); z.layers = 1 << 19; z.text = "✦"; z.font = load("res://assets/fonts/IMFell.ttf"); z.font_size = 84; z.pixel_size = 0.005; z.modulate = COL; z.outline_modulate = Color(0.03, 0.10, 0.18); z.outline_size = 16; z.billboard = BaseMaterial3D.BILLBOARD_ENABLED; z.no_depth_test = true; z.position.y = 2.42 * g.scala; g.add_child(z); z.visibility_range_end = 60.0; _segni[n] = z
		_segni[n].visible = not g.segno.visible
	if INC.has("rana") and aperto("rana") and not G.gioco.ha_interagibile("rana_re") and not arredi.get("rana", []).is_empty(): G.gioco.interagibile("rana_re", arredi.rana[0], 2.8, "Ascolta la rana", func(): _proponi("rana"), 0.2)
	elif not aperto("rana"): G.gioco.togli_interagibile("rana_re")
	# chi si e' appena sbloccato porta con se' le sue cose
	for id in INC: if aperto(id) and INC[id].has("cose") and arredi.get(id, []).is_empty(): _arreda(id)

func punti(id: String) -> Array:
	var w: Dictionary = lav.get(id, {}); if w.is_empty(): return []
	if w.s.k == "parla": var n = G.storia.npc.get(w.s.id); return [n.global_position] if n and is_instance_valid(n) else []
	var out := []
	for p in w.pp:
		if typeof(p) == TYPE_VECTOR3: out.append(p)
		elif is_instance_valid(p): out.append(p.global_position)
	return out
func meta() -> Vector3:
	if scelto == "" or not lav.has(scelto) or G.in_scuola(): return Vector3.INF
	var b := Vector3.INF; var bd := 1e18; var o: Vector3 = G.pg.global_position
	for p in punti(scelto): var d: float = o.distance_squared_to(p); if d < bd: bd = d; b = p
	return b
func testo(id: String) -> String:
	var w: Dictionary = lav.get(id, {}); if w.is_empty(): return ""
	var t: String = w.s.t; var tot := 0
	match w.s.k:
		"raccogli": tot = w.s.pp.size()
		"magia": tot = int(w.get("tot", 0))
		"pesca": tot = int(w.s.n)
		"caccia": return t + ("  (%d/%d)" % [int(w.get("uccisi", 0)), w.s.chi.size()] if w.s.chi.size() > 1 else "")
	return t + ("  (%d/%d)" % [int(w.n), tot] if tot > 1 else "")
func _agg_testo() -> void: G.ui.incarico(testo(scelto) if scelto != "" else "")
func segui(id: String) -> void: scelto = id if scelto != id else ""; G.dati.inc_scelto = scelto; _agg_testo()

# ---------- la pagina del diario
func pagina(u, c: Container) -> void:
	var w := 640.0; var a: VBoxContainer = Diario._col(c, w, 10); a.add_child(u._lab("In corso", 27, u.ORO, u.f_tit)); var T: Dictionary = Testi.INC; var l := T.keys().filter(func(i): return stato(i) >= 0 and stato(i) < 99)
	if l.is_empty(): a.add_child(Diario.testo(u, "Nessuno. Chi ha qualcosa da chiedere ha una stella azzurra sopra la testa.", 20, Color(1, 1, 1, 0.65), u.f_cors, w - 20))
	for id in l:
		var q: Dictionary = T[id]; var b: VBoxContainer = Diario.riquadro(u, a, w - 14); var h := HBoxContainer.new(); b.add_child(h); var n: Label = u._lab(q.nome, 24, Color.WHITE, u.f_bold); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(n); h.add_child(u._bott("Non seguire più" if scelto == id else "Segui", func(): segui(id); u.mostra_diario(4), 18)); b.add_child(Diario.testo(u, testo(id) if lav.has(id) else String(q.passi[stato(id)].t), 20, Color(COL, 0.95), u.f_testo, w - 60)); b.add_child(u._lab(q.dove, 17, Color(1, 1, 1, 0.5), u.f_cors))
	var d: VBoxContainer = Diario._col(c, w, 10); var f: Array = T.keys().filter(fatto); d.add_child(u._lab("Conclusi: %d su %d" % [f.size(), T.size()], 27, u.ORO, u.f_tit))
	for id in f: var b: VBoxContainer = Diario.riquadro(u, d, w - 14, false); b.add_child(u._lab(T[id].nome, 22, Color(1, 1, 1, 0.9), u.f_bold)); b.add_child(Diario.testo(u, T[id].fine, 18, Color(u.CARTA, 0.8), u.f_cors, w - 60))
	var s: Array = INC.keys().filter(aperto); if not s.is_empty(): d.add_child(u._lab("Voci di paese", 27, u.ORO, u.f_tit)); for id in s: d.add_child(Diario.testo(u, "%s: qualcuno ha bisogno di una mano" % INC[id].dove, 19, Color(1, 1, 1, 0.65), u.f_testo, w - 20))
