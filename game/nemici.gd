extends Node3D
## I Silenti, i lupi, i ragni e la dragonessa.
const G = preload("res://game/g.gd")
const Nemico = preload("res://game/nemico.gd")
var vivi: Array = []
var _t := 0.0
var liberi := true                 # comparse spontanee nel mondo
var quieti: Array = []             # [Vector2, raggio]: zone sicure

func crea(tipo: String, p: Vector3, scena := "") -> Node3D:
	var n := Nemico.new(); n.tipo = tipo; n.scena = scena; add_child(n); n.metti(p); vivi.append(n); n.tree_exiting.connect(func(): vivi.erase(n)); return n

func di_scena(s: String) -> int: return vivi.filter(func(e): return e.scena == s and not e.morto).size()

func sicuro(p: Vector3) -> bool:
	for q in quieti: if Vector2(p.x, p.z).distance_to(q[0]) < q[1]: return true
	return false

func _process(dt: float) -> void:
	if G.pg == null or not G.gioco.in_gioco: return
	_t -= dt
	if _t > 0.0: return
	_t = 2.5; var o: Vector3 = G.pg.global_position; vivi = vivi.filter(func(e): return is_instance_valid(e))
	for e in vivi.duplicate(): if e.scena == "" and (e.global_position.distance_to(o) > 120.0 or (sicuro(e.global_position) and not e.arrabbiato)): e.svanisci()
	if not liberi or G.mondo.nome != "brumaria" or G.pg.modo in ["barca", "scopa"] or sicuro(o) or G.pg.fermo: return
	var n := vivi.filter(func(e): return e.scena == "" and not e.morto).size(); var notte: float = G.cielo.notte; var b: Color = G.mondo.bioma(o.x, o.z); var c: Color = G.mondo.controllo(o.x, o.z)
	var mx := int(round(lerpf(2.0, 5.0, notte) * [0.6, 1.0, 1.4][int(G.opz.get("difficolta", 1))]))
	if n >= mx or randf() > lerpf(0.10, 0.34, notte): return
	for k in 8:
		var a := randf() * TAU; var r := randf_range(38, 62); var p := o + Vector3(cos(a) * r, 0, sin(a) * r); p.y = G.alt(p.x, p.z)
		if p.y < 0.6 or sicuro(p) or G.mondo.normale(p.x, p.z).y < 0.75: continue
		var tp := "silente"
		if b.g > 0.4: tp = "ragno" if randf() < 0.6 else "silente"
		elif c.b > 0.3 and randf() < 0.55: tp = "lupo"
		elif b.b > 0.4 and randf() < 0.6: tp = "lupo"
		elif notte < 0.3 and c.b < 0.2: continue
		var q := 1 if tp != "lupo" else randi_range(1, 3)
		for i in q: crea(tp, p + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
		break

func colpito_da(a: Vector3, b: Vector3, r: float):
	for e in vivi:
		if not is_instance_valid(e) or e.morto: continue
		var c: Vector3 = e.pos_centro(); var p := Geometry3D.get_closest_point_to_segment(c, a, b); if p.distance_to(c) < r + e.raggio: return e
	return null

func vicino_mira(o: Vector3, d: Vector3, md: float, cosm: float):
	var m = null; var mv := cosm
	for e in vivi:
		if not is_instance_valid(e) or e.morto: continue
		var v: Vector3 = e.pos_centro() - o; var k := v.normalized().dot(d); if v.length() < md and k > mv: mv = k; m = e
	return m

func area(p: Vector3, r: float, d: float, tipo: String) -> void:
	for e in vivi.duplicate(): if is_instance_valid(e) and not e.morto and e.pos_centro().distance_to(p) < r + e.raggio: e.danno(d, tipo, p)

func spinta(o: Vector3, d: Vector3, r: float, cosm: float, f: float, dn: float, tipo: String) -> void:
	for e in vivi.duplicate():
		if not is_instance_valid(e) or e.morto: continue
		var v: Vector3 = e.pos_centro() - o
		if v.length() < r + e.raggio and (cosm < -1.0 or v.normalized().dot(d) > cosm): e.spingi((v.normalized() if d == Vector3.ZERO else d) * f); e.danno(dn, tipo, o)

func stordisci(p: Vector3, r: float, t: float) -> void:
	for e in vivi: if is_instance_valid(e) and not e.morto and e.tipo in ["silente", "cancellatore"] and e.global_position.distance_to(p) < r: e.stordito = t; e.danno(4.0, "lux", p)

func svuota(scena := "*") -> void:
	for e in vivi: if is_instance_valid(e) and (scena == "*" or e.scena == scena): e.queue_free()
	vivi = vivi.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
