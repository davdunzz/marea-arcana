extends Node3D
## I Silenti, i lupi, i ragni e la dragonessa.
const G = preload("res://game/g.gd")
const Nemico = preload("res://game/nemico.gd")
var vivi: Array = []
var _t := 0.0
var liberi := true                 # comparse spontanee nel mondo
var quieti: Array = []             # [Vector2, raggio]: zone sicure

func crea(tipo: String, p: Vector3, scena := "", grande := 1.0, nome := "") -> Node3D:
	var n := Nemico.new(); n.tipo = tipo; n.scena = scena; n.grande = grande; n.nome = nome; n.uid = G.insieme.numero() if G.insieme else 0; add_child(n); n.metti(p); vivi.append(n); n.tree_exiting.connect(func(): vivi.erase(n)); return n

static func di_chi(e) -> int:
	## 0 e' mio, un numero e' di quell'amico, -1 non si divide con nessuno (duellanti, Aurelio, la Muta, gli squali)
	return e.padrone if is_instance_valid(e) and e is Nemico else -1

# ---------- i nemici degli amici: si vedono e si colpiscono, ma li muove chi li ha svegliati
func ombra(id: int, q: Array) -> void:
	## q: numero, tipo, posto, verso, animazione, vita, grandezza, stati, nome, extra. Arriva da fuori: si controlla
	if q.size() != 10 or not q[0] is int or not q[1] is String or not Nemico.DATI.has(q[1]) or not q[2] is Vector3 or not (q[2] as Vector3).is_finite() or not q[3] is float or not q[4] is int or not q[5] is float or not q[6] is float or not q[7] is int or not q[8] is String or not q[9] is float: return
	var e = null
	for x in vivi: if di_chi(x) == id and x.uid == q[0]: e = x; break
	if e == null:
		if (q[2] as Vector3).distance_to(G.pg.global_position) > 170.0 or vivi.filter(func(x): return di_chi(x) > 0).size() >= 24: return
		var n := Nemico.new(); n.tipo = q[1]; n.grande = clampf(q[6], 0.5, 3.0); n.nome = (q[8] as String).substr(0, 30); n.padrone = id; n.uid = q[0]; n.scena = "amici"; add_child(n); n.metti(q[2]); vivi.append(n); n.tree_exiting.connect(func(): vivi.erase(n)); e = n
	if not e.morto: e.specchia(q)
func ombra_cade(id: int, uid: int, mio: bool) -> void:
	for x in vivi: if di_chi(x) == id and x.uid == uid and not x.morto: x.cade(mio); return
func via_ombre(id := 0) -> void:
	for x in vivi.duplicate(): if di_chi(x) > 0 and (id == 0 or x.padrone == id): x.queue_free()
	vivi = vivi.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
func di_scena(s: String) -> int: return vivi.filter(func(e): return e.scena == s and not e.morto).size()

func sicuro(p: Vector3) -> bool:
	for q in quieti: if Vector2(p.x, p.z).distance_to(q[0]) < q[1]: return true
	return false

func _process(dt: float) -> void:
	if G.pg == null or not G.gioco.in_gioco: return
	_t -= dt
	if _t > 0.0: return
	_t = 2.5; var o: Vector3 = G.pg.global_position; vivi = vivi.filter(func(e): return is_instance_valid(e))
	for e in vivi.duplicate(): if di_chi(e) <= 0 and e.scena == "" and (e.global_position.distance_to(o) > 120.0 or (sicuro(e.global_position) and not e.arrabbiato)): e.svanisci()
	if not liberi or G.mondo.nome != "brumaria" or G.pg.modo in ["barca", "bordo", "scopa"] or sicuro(o) or G.pg.fermo: return
	var n := vivi.filter(func(e): return e.scena == "" and not e.morto).size(); var notte: float = G.cielo.notte
	var mx := int(round(lerpf(2.0, 5.0, notte) * [0.6, 1.0, 1.4][int(G.opz.get("difficolta", 1))]))
	if n >= mx or randf() > lerpf(0.10, 0.34, notte): return
	for k in 8:
		var a := randf() * TAU; var r := randf_range(38, 62); var p := o + Vector3(cos(a) * r, 0, sin(a) * r); p.y = G.alt(p.x, p.z)
		if p.y < 0.6 or sicuro(p) or G.mondo.normale(p.x, p.z).y < 0.75: continue
		var q := _chi(p, notte, G.mondo.bioma(p.x, p.z), G.mondo.controllo(p.x, p.z))
		if q[0] == "": continue
		for i in int(q[1]): var z := p + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)); crea(q[0], z, "", 1.32 if int(G.dati.get("giro", 0)) > 0 and randf() < 0.18 else 1.0)
		break

func _chi(p: Vector3, notte: float, b: Color, c: Color) -> Array:
	## chi puo' comparire qui, a quest'ora
	var buio := notte > 0.45
	if c.a > 0.5 and p.y < 6.0: return ["affogato", randi_range(1, 3)] if buio else (["granchio", randi_range(1, 2)] if randf() < 0.6 else ["", 0])
	if buio and _nel_campo(p) and randf() < 0.75: return ["spaventapasseri", randi_range(2, 3)]
	if b.g > 0.4: return ["serpente", randi_range(1, 2)] if randf() < 0.35 else (["ragno", 1] if randf() < 0.6 else ["silente", 1])
	if b.r > 0.5 and not buio and randf() < 0.6: return ["vespa", randi_range(2, 3)]
	if c.b > 0.3 and randf() < 0.55: return ["lupo", randi_range(1, 3)]
	if b.b > 0.4 and randf() < 0.6: return ["lupo", randi_range(1, 3)]
	if notte < 0.3 and c.b < 0.2: return ["", 0]
	return ["silente", 1]
func _nel_campo(p: Vector3) -> bool:
	for q in G.mondo.dati.get("campi", []): var v := Vector2(p.x - q[0], p.z - q[1]).rotated(deg_to_rad(q[4])); if absf(v.x) < q[2] * 0.5 + 4.0 and absf(v.y) < q[3] * 0.5 + 4.0: return true
	return false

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

func area(p: Vector3, r: float, d: float, tipo: String, tranne = null) -> void:
	for e in vivi.duplicate(): if is_instance_valid(e) and e != tranne and not e.morto and e.pos_centro().distance_to(p) < r + e.raggio: e.danno(d, tipo, p)

func vicini(p: Vector3, r: float, tranne = null) -> Array:
	## i nemici entro r, dal piu' vicino
	var l := []
	for e in vivi: if is_instance_valid(e) and e != tranne and not e.morto and e.pos_centro().distance_to(p) < r + e.raggio: l.append(e)
	l.sort_custom(func(a, b): return a.pos_centro().distance_squared_to(p) < b.pos_centro().distance_squared_to(p)); return l

func spinta(o: Vector3, d: Vector3, r: float, cosm: float, f: float, dn: float, tipo: String) -> Array:
	var presi := []
	for e in vivi.duplicate():
		if not is_instance_valid(e) or e.morto: continue
		var v: Vector3 = e.pos_centro() - o
		if v.length() < r + e.raggio and (cosm < -1.0 or v.normalized().dot(d) > cosm): e.spingi((v.normalized() if d == Vector3.ZERO else d) * f); e.danno(dn, tipo, o); presi.append(e)
	return presi.filter(func(e): return is_instance_valid(e) and not e.morto)

func stordisci(p: Vector3, r: float, t: float, q := 4.0) -> void:
	for e in vivi.duplicate(): if is_instance_valid(e) and not e.morto and e.tipo in ["silente", "cancellatore", "affogato", "vespa"] and e.global_position.distance_to(p) < r: e.stordito = t; e.abbagliato = t; e.danno(q, "lux", p)

func svuota(scena := "*") -> void:
	for e in vivi: if is_instance_valid(e) and (scena == "*" or e.scena == scena): e.queue_free()
	vivi = vivi.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
