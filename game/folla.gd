extends Node3D
## I passanti dei paesi grandi: camminano lungo le strade attorno a chi gioca, si fermano, chiacchierano in due, e quando sono lontani ricompaiono altrove.
## Sono pochi e sempre gli stessi nodi: un paese pieno di gente costa quanto una dozzina di persone.
const G = preload("res://game/g.gd")
const Npc = preload("res://game/npc.gd")
const Persone = preload("res://game/persone.gd")
const Testi = preload("res://game/testi_vivo.gd")
const STOFFE := ["b0c4a8", "a8c0d8", "c8a8a0", "d0b478", "9ab0a0", "b89ac0", "c8c0a8", "8fa8b8", "c09070", "a8a890"]
const VESTI := ["6a3a34", "3f5a4a", "5a4a30", "3c4a68", "74502c", "5a3a5a", "4a4a48", "6e2e2a"]
const CHIOME := ["6a4a2a", "2c1c14", "8a5a2a", "a88a5a", "4a2c1a", "9a9a98", "7a3a1a"]
const NOMI := {"m": "Passante", "f": "Passante", "b": "Bambino", "g": "Bambina"}
var gente: Array = []              # {n, k, da, a, prima, sosta, con, bimbo}
var reti := {}
var paese := ""
var _t := 0.0
var _giro := 0
var _nel := false

func carica() -> void:
	var d: Dictionary = load("res://game/paesi.gd").leggi()
	for k in d:
		var P: Array = d[k].nodi; var v := {}
		for e in d[k].archi:
			var a := int(e[0]); var b := int(e[1])
			if not v.has(a): v[a] = []
			if not v.has(b): v[b] = []
			v[a].append(b); v[b].append(a)
		reti[k] = {"c": Vector2(d[k].centro[0], d[k].centro[1]), "r": float(d[k].raggio), "p": P, "v": v, "vivi": v.keys()}
	var r := RandomNumberGenerator.new(); r.seed = 91
	for i in 22:
		var bimbo: bool = i in [5, 11, 16, 20]; var base: String = (["teo", "bimba"][i % 2] if bimbo else Testi.VOCI[i % 8]); var id := "passante%d" % i
		Persone.variante(id, base, STOFFE[r.randi() % 10], VESTI[r.randi() % 8], CHIOME[r.randi() % 7] if i % 3 != 0 else ""); var f: bool = String(Persone.dati()[base].testa.sesso) == "f"
		var n := Npc.new(); n.id = id; n.nome = NOMI["g" if f else "b"] if bimbo else NOMI["f" if f else "m"]; n.modello = base; n.gesto = "fermo"; n.aperto = true; n.frasi = Testi.STRADA.get(base, []); n.tono = 1.5 if bimbo else (1.15 if f else 0.9); n.scala = 0.72 if bimbo else r.randf_range(0.95, 1.05); n.passo = 2.5 if bimbo else r.randf_range(1.15, 1.5); n.corre = bimbo; n.visible = false
		n.position = Vector3(0, -400, 0); add_child(n); n.process_mode = Node.PROCESS_MODE_DISABLED; gente.append({"n": n, "k": -1, "prima": -1, "sosta": 0.0, "con": null, "bimbo": bimbo, "lato": r.randf_range(-1.0, 1.0)})

func quanti() -> int:
	if G.lavori and not G.lavori._assalto.is_empty(): return 0      # allarme: tutti in casa
	var q: int = [7, 12, 17, 22][clampi(int(G.opz.get("qualita", 2)), 0, 3)]; var c = G.cielo; return maxi(2, int(q * lerpf(1.0, 0.3, c.notte) * lerpf(1.0, 0.45, clampf(c.tempesta * 1.6, 0, 1))))

func _punto(k: String, i: int, verso := Vector2.ZERO, lato := 0.0) -> Vector3:
	var p: Array = reti[k].p[i]; var x: float = p[0]; var z: float = p[1]
	if verso != Vector2.ZERO: var w := Vector2(-verso.y, verso.x) * lato * float(p[2]) * 0.62; x += w.x; z += w.y
	return Vector3(x, G.alt(x, z), z)

func _via(g: Dictionary) -> void:
	var n: Node3D = g.n; if g.con: g.con.con = null; g.con.sosta = 0.0; g.con = null
	n.visible = false; n.process_mode = Node.PROCESS_MODE_DISABLED; n.position = Vector3(0, -400, 0); n.rotta = []; g.k = -1; G.gioco.togli_interagibile("npc_" + n.id)

func _nasce(g: Dictionary, vicino: bool) -> void:
	## compare a un incrocio dove nessuno guarda
	var R: Dictionary = reti[paese]; var o: Vector3 = G.pg.global_position; var cam: Camera3D = G.pg.cam
	for t in 14:
		var i: int = R.vivi[randi() % R.vivi.size()]; var p := _punto(paese, i); var d := p.distance_to(o); if d > 92.0 or d < (9.0 if vicino else 34.0): continue
		if not vicino and d < 78.0 and cam.is_position_in_frustum(p + Vector3.UP): continue
		if gente.any(func(x): return x.k >= 0 and x.n.global_position.distance_to(p) < 5.0): continue
		var n: Node3D = g.n; g.k = i; g.prima = -1; g.sosta = 0.0; n.visible = true; n.process_mode = Node.PROCESS_MODE_INHERIT; n.piazza(p, randf() * 360.0); n.rotta = []; n.mestiere("fermo")
		if not n.frasi.is_empty(): G.gioco.interagibile("npc_" + n.id, n, 2.5, "Parla", func(): n.borbotta(), 1.3)
		_avanti(g); return

func _avanti(g: Dictionary) -> void:
	## il prossimo tratto: dritto se si puo', indietro solo in fondo a un vicolo
	var R: Dictionary = reti[paese]; var v: Array = R.v.get(g.k, []); if v.is_empty(): _via(g); return
	var l := v.filter(func(x): return x != g.prima); if l.is_empty(): l = v
	var a: Array = R.p[g.k]; var best: int = l[randi() % l.size()]
	if g.prima >= 0 and l.size() > 1 and randf() < 0.6:
		var b: Array = R.p[g.prima]; var dir := Vector2(a[0] - b[0], a[1] - b[1]).normalized(); var m := -9.0
		for x in l: var c: Array = R.p[x]; var s := dir.dot(Vector2(c[0] - a[0], c[1] - a[1]).normalized()); if s > m: m = s; best = x
	var c: Array = R.p[best]; var ve := Vector2(c[0] - a[0], c[1] - a[1]).normalized(); g.prima = g.k; g.k = best; g.n.rotta = [_punto(paese, best, ve, g.lato)]

func _process(dt: float) -> void:
	if G.pg == null or not G.gioco.in_gioco or G.regia.attiva: return
	_t -= dt; if _t > 0.0: return
	_t = 0.12; var o: Vector3 = G.pg.global_position; var qui := ""
	if not G.in_scuola(): for k in reti: if Vector2(o.x, o.z).distance_to(reti[k].c) < reti[k].r + 75.0: qui = k
	if qui != paese:
		for g in gente: if g.k >= 0: _via(g)
		paese = qui; _nel = false
	if paese == "": return
	_scappa(); var subito := not _nel; _nel = true; var max_ := quanti(); var vivi := 0
	for i in gente.size():
		var g: Dictionary = gente[i]; var n: Node3D = g.n
		if g.k < 0:
			if i < max_ and (subito or randf() < 0.25): _nasce(g, subito)
			continue
		var d := n.global_position.distance_to(o); vivi += 1
		if d > 104.0 or (i >= max_ and d > 45.0): _via(g); continue
		if g.sosta > 0.0:
			g.sosta -= 0.12
			if g.sosta <= 0.0: n.mestiere("fermo"); g.con = null; _avanti(g)
			elif g.con and randf() < 0.035: var p: bool = n.gesto == "parla"; n.mestiere("ascolta" if p else "parla"); g.con.n.mestiere("parla" if p else "ascolta")
			continue
		if not n.rotta.is_empty(): continue
		if not g.bimbo and randf() < 0.10:
			g.sosta = randf_range(4.0, 9.0); n.mestiere("fermo")
		elif not g.bimbo and randf() < 0.35:
			for h in gente:
				if h == g or h.k < 0 or h.bimbo or h.sosta > 0.0 or h.n.global_position.distance_to(n.global_position) > 4.5: continue
				# due che si incontrano: si fermano a parlare, uno di fronte all'altro
				var w: Vector3 = h.n.global_position - n.global_position; g.con = h; h.con = g; g.sosta = randf_range(9.0, 18.0); h.sosta = g.sosta + 0.5; n.rotta = []; h.n.rotta = []; n._yaw0 = atan2(w.x, w.z); h.n._yaw0 = atan2(-w.x, -w.z); n.mestiere("parla"); h.n.mestiere("ascolta"); break
		if g.sosta <= 0.0: _avanti(g)

var _paura := false
func _grida() -> void:
	var T = load("res://game/testi_lavori.gd"); var o: Vector3 = G.pg.global_position
	for g in gente: if g.k >= 0 and not g.bimbo and g.n.global_position.distance_to(o) < 30.0: G.ui.fumetto(g.n.nome, T.ASSALTO_GENTE[randi() % 3], 3.5, g.n); return
func _scappa() -> void:
	## quando suona l'allarme si corre via; chi non e' guardato e' gia' al sicuro
	var a: bool = G.lavori != null and not G.lavori._assalto.is_empty()
	if a != _paura:
		_paura = a; if a: _grida()
		for g in gente: g.n.corre = a or g.bimbo; g.n.passo = 3.6 if a else (2.5 if g.bimbo else 1.3)
	if not a: return
	for g in gente:
		if g.k < 0: continue
		if g.sosta > 0.0: g.sosta = 0.0; g.con = null; g.n.mestiere("fermo")
		if not G.pg.cam.is_position_in_frustum(g.n.global_position + Vector3.UP): _via(g)

func svuota() -> void: for g in gente: if g.k >= 0: _via(g)
