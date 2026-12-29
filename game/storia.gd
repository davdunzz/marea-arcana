extends Node
## Le missioni, in ordine. Per aggiungere una tappa: una voce in _elenco() e la funzione che la avvia.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Npc = preload("res://game/npc.gd")
const Scene = preload("res://game/scene.gd")
const Testi = preload("res://game/testi.gd")
var tappe: Array = []
var i := 0
var npc := {}
var cont := 0
var tot := 0
var _ogni := Callable()
var _t := 0.0
var _lanciati := {}
var roba: Node3D                   # oggetti di scena della tappa
var _punti: Array = []
var _cervo: Node3D
var _amb := 14.0
var _rip := false                   # la tappa arriva da un salvataggio: niente scena filmata

func _ready() -> void: _elenco()

func _elenco() -> void:
	# id, mappa, testo, luogo
	tappe = [
		["risveglio", "isola", "Raggiungi il bagliore tra i relitti", "relitto"],
		["pagina_lux", "isola", "Segui il sentiero: una pagina ti chiama dal cerchio di pietre", "rune"],
		["rune", "isola", "Lancia Lux sulle pietre che brillano", "rune"],
		["tobia", "isola", "C'è del fumo a est: parla con chi vive nella capanna", "tobia"],
		["pagina_vis", "isola", "Sali al tempio in cima all'isola", "tempio"],
		["blocchi", "isola", "Solleva i blocchi con Vis e posali sulle piastre", "tempio"],
		["albero", "isola", "Prendi l'albero maestro ai piedi della statua", "tempio"],
		["pagina_ignis", "isola", "Trova la pagina nel giardino di spine, a ovest", "rovi"],
		["bracieri", "isola", "Accendi i tre bracieri con Ignis", "rovi"],
		["silenti", "isola", "Sconfiggi i Silenti", "rovi"],
		["vela", "isola", "Brucia i rovi e prendi la vela", "rovi"],
		["pagina_ventus", "isola", "Raggiungi la rupe del vento, a nord-est", "vento"],
		["campane", "isola", "Fai suonare le tre campane con Ventus", "vento"],
		["timone", "isola", "Prendi il timone dall'altare", "vento"],
		["pagina_nexus", "isola", "Sali in cima al vecchio faro", "faro"],
		["lente", "isola", "Accendi la lente del faro con Lux", "faro"],
		["ritorno", "isola", "Porta i pezzi a Tobia", "falo"],
		["barca", "isola", "Ricuci la barca con Nexus", "caletta"],
		["imbarco", "isola", "Sali a bordo", "caletta"],
		["varco", "isola", "Segui la luce del faro, dritto nella tempesta", "varco"],
		["approdo", "brumaria", "Attracca al molo di Portolume", "molo"],
		["brezza", "brumaria", "Parla con la Capitana Brezza sul molo", "molo"],
		["olmo", "brumaria", "Cerca la bottega di Mastro Olmo, in piazza", "portolume"],
		["bacchetta", "brumaria", "Scegli la tua bacchetta", "portolume"],
		["berta", "brumaria", "Raggiungi Colledoro e parla con Berta, la mugnaia", "mulino"],
		["pale", "brumaria", "Una pagina è impigliata nelle pale: usa Ventus sul mulino", "mulino"],
		["difesa", "brumaria", "Difendi il mulino", "mulino"],
		["spiga", "brumaria", "Parla con Nonna Spiga al pozzo di Colledoro", "colledoro"],
		["elio", "brumaria", "Passa il ponte e trova Elio, il guardiacaccia", "caccia"],
		["cervo", "brumaria", "Segui il cervo bianco", "madre"],
		["funghi", "brumaria", "Risveglia con Lux i funghi attorno alla Quercia Madre", "madre"],
		["fonte", "brumaria", "Libera la Fonte Gelata dal Signore Silente", "fonte"],
		["pagina_gelum", "brumaria", "Prendi la pagina sull'altare della fonte", "fonte"],
		["cerchio", "brumaria", "Spegni con Gelum i monoliti che bruciano", "cerchio"],
		["sigillo_radice", "brumaria", "Prendi il Sigillo della Radice", "cerchio"],
		["ortica", "brumaria", "Attraversa Fangombra e cerca la strega Ortica", "strega"],
		["ingredienti", "brumaria", "Raccogli ninfee e funghi lunari nella palude", "ninfee"],
		["pozione", "brumaria", "Riscalda il calderone con Ignis", "strega"],
		["monaco", "brumaria", "Sali al monastero di Brinalba", "monastero"],
		["drago", "brumaria", "Spezza i cristalli neri con Fulgur", "drago"],
		["cura", "brumaria", "Il suo cuore è scoperto: lancia Lux sulla dragonessa", "drago"],
		["cancello", "brumaria", "Porta i tre Sigilli al cancello di Astralba", "cancello"],
		["ponte", "brumaria", "Ricuci il ponte con Nexus", "cancello"],
		["eudora", "brumaria", "Entra nella Sala Grande", "astralba"],
		["specchio", "brumaria", "Guarda nello Specchio delle Maree", "astralba"],
		["finale", "brumaria", "Raccogli l'ultima pagina", "astralba"],
		["libero", "brumaria", "Brumaria è tua: esplora, vola, trova le stelle cadute", ""]]

func indice(id: String) -> int:
	for k in tappe.size(): if tappe[k][0] == id: return k
	return -1
func attuale() -> String: return tappe[i][0] if i < tappe.size() else "libero"
func fatta(id: String) -> bool: return i > indice(id)
func P(n: String) -> Vector3: return G.luoghi.P.get(n, Vector3.ZERO)

# ---------- avanzamento
func riprendi() -> void:
	i = maxi(indice(String(G.dati.get("tappa", "risveglio"))), 0); _pulisci(); _allestisci(); _avvia(true)

func avanti() -> void:
	G.suono.fai("m_j_missione", -9); i = mini(i + 1, tappe.size() - 1); G.dati.tappa = tappe[i][0]; _pulisci(); _avvia(false); G.gioco.salva()

func _pulisci() -> void:
	cont = 0; tot = 0; _ogni = Callable(); _punti.clear(); _t = 0.0
	if roba and is_instance_valid(roba): roba.queue_free()
	roba = Node3D.new(); G.magia.add_child(roba)
	for e in G.nemici.vivi: if attuale() == "cura" and e.tipo == "drago": e.scena = "cura"
	G.nemici.svuota("tappa")
	for n in npc.values(): if is_instance_valid(n): n.segno.visible = false

func _avvia(rip: bool) -> void:
	_rip = rip
	var t: Array = tappe[i]; G.ui.obiettivo(t[2] + _conta())
	if has_method("t_" + t[0]): call("t_" + t[0])
	if not rip and Testi.DIARIO.has(t[0]): get_tree().create_timer(1.6).timeout.connect(func(): if attuale() == t[0]: G.ui.diario(Testi.DIARIO[t[0]]))
	_amb = 30.0

func _conta() -> String: return "  (%d/%d)" % [cont, tot] if tot > 0 else ""
func conta(n := 1) -> void:
	cont += n; G.ui.obiettivo(tappe[i][2] + _conta()); G.suono.fai("s_raccogli", -6)
	if cont == tot: _dopo(0.7)

func _dopo(t: float) -> void:
	## passa alla tappa seguente fra t secondi, se nel frattempo non e' cambiato nulla
	var k := i; await get_tree().create_timer(t).timeout
	if k == i: avanti()

func meta_attuale() -> Vector3:
	if i >= tappe.size() or G.luoghi == null: return Vector3.INF
	if not _punti.is_empty():
		var o: Vector3 = G.pg.global_position; var b := Vector3.INF; var bd := 1e18
		for p in _punti:
			var w := Vector3.INF
			if typeof(p) == TYPE_VECTOR3: w = p
			elif typeof(p) == TYPE_OBJECT and is_instance_valid(p): w = p.global_position
			if w != Vector3.INF and w.distance_squared_to(o) < bd: bd = w.distance_squared_to(o); b = w
		if b != Vector3.INF: return b
	return P(tappe[i][3]) if tappe[i][3] != "" else Vector3.INF

func lanciato(s: String) -> void: _lanciati[s] = int(_lanciati.get(s, 0)) + 1
func sconfitto(_tipo: String, scena: String) -> void:
	if scena == "tappa" and has_method("k_" + attuale()): call("k_" + attuale())

func _process(dt: float) -> void:
	if G.gioco == null or not G.gioco.in_gioco: return
	_t += dt
	if _ogni.is_valid(): _ogni.call(dt)
	# se ti fermi troppo a lungo, il diario ti ricorda dove andare
	_amb -= dt
	if _amb <= 0.0 and not G.pg.fermo:
		_amb = randf_range(75, 120); var l := _sproni(); if not l.is_empty() and G.suono.combatti <= 0.0: G.ui.diario(l[randi() % l.size()])

func incarichi() -> Node3D: return G.incarichi
func _sproni() -> Array: return Testi.LIBERO if attuale() == "libero" else Testi.SPRONI

# ---------- mattoni riutilizzabili
func persona(id: String, nome: String, modello: String, p: Vector3, gradi: float, opz := {}) -> Node3D:
	var n := Npc.new(); n.id = id; n.nome = nome; n.modello = modello; n.gesto = opz.get("gesto", "fermo"); n.tono = opz.get("tono", 1.0); n.frasi = opz.get("frasi", []); n.scala = opz.get("scala", 1.0); n.umore = opz.get("umore", "sereno"); n.pose = opz.get("pose", []); n.giro = opz.get("giro", []); G.luoghi.add_child(n); n.piazza(p, gradi, opz.get("y", INF)); npc[id] = n
	if not n.frasi.is_empty() or opz.has("parla"): G.gioco.interagibile("npc_" + id, n, 2.8, "Parla con " + nome, func(): _chiacchiera(n), 1.3)
	return n

func _chiacchiera(n: Node3D) -> void:
	if n.has_meta("dialogo") and n.id not in ["merc", "emp", "ghianda"]: (n.get_meta("dialogo") as Callable).call()
	elif G.incarichi.parla(n.id): pass
	elif n.has_meta("dialogo"): (n.get_meta("dialogo") as Callable).call()
	else: n.borbotta()

func incontro(id: String, righe: Array, fine: Callable) -> void:
	var n: Node3D = npc.get(id)
	if n == null: return
	n.segno.visible = true; _punti = [n]
	if not G.gioco.ha_interagibile("npc_" + id): G.gioco.interagibile("npc_" + id, n, 2.8, "Parla con " + n.nome, func(): _chiacchiera(n), 1.3)
	n.set_meta("dialogo", func(): n.segno.visible = false; n.remove_meta("dialogo"); G.ui.dialogo(n, righe, fine))

func pagina(incant: String, p: Vector3, fatto := Callable()) -> Node3D:
	var n := Node3D.new(); roba.add_child(n); n.global_position = p; var m := Mats.scena("oggetti/pagina"); n.add_child(m); m.scale = Vector3.ONE * 1.6; var c: Color = G.magia.INFO[incant].col; Fx.magia_aria(n, c, 0.7, 26); Fx.colonna(n, Color(c, 0.5), 46.0, 0.5, 1.0); G.luoghi.luce(n, Vector3.ZERO, c, 2.0, 7.0, true); _punti = [n]
	var tw := m.create_tween().set_loops(); tw.tween_property(m, "rotation:y", TAU, 6.0).from(0.0); var t2 := m.create_tween().set_loops(); t2.tween_property(m, "position:y", 0.14, 1.5).set_trans(Tween.TRANS_SINE); t2.tween_property(m, "position:y", -0.08, 1.5).set_trans(Tween.TRANS_SINE)
	G.gioco.interagibile("pagina", n, 2.8, "Raccogli la pagina", func():
		G.gioco.togli_interagibile("pagina"); G.suono.fai("s_pagina", -2); G.suono.fai("m_j_incantesimo", -6); G.magia.onda(n.global_position, c, 9.0); n.visible = false; G.magia.impara(incant); G.ui.pagina(incant, fatto if fatto.is_valid() else avanti))
	return n

func oggetto(id: String, modello: String, p: Vector3, testo: String, c: Color, fatto: Callable, s := 1.0, alto := 0.0) -> Node3D:
	var n := Node3D.new(); roba.add_child(n); n.global_position = p; var m := Mats.scena("oggetti/" + modello); n.add_child(m); m.scale = Vector3.ONE * s; Fx.magia_aria(n, c, 0.7, 18); _punti.append(n)
	G.gioco.interagibile(id, n, 3.0, testo, func(): G.gioco.togli_interagibile(id); _punti.erase(n); G.suono.fai("s_raccogli", -3); G.magia.onda(n.global_position + Vector3.UP * 0.5, c, 4.0); n.queue_free(); fatto.call(), alto)
	return n

func dono(testo: String, icona := "") -> void: G.ui.notifica(testo, icona); G.suono.fai("s_forziere", -4)
func cima(nodo: String, dy := 1.9) -> Vector3: return G.luoghi.nodi[nodo].global_position + Vector3(0, dy, 0)
func onda_nemici(l: Array, centro: Vector3, r := 11.0) -> void:
	for k in l.size(): var a := k * TAU / l.size() + randf(); var p := centro + Vector3(cos(a), 0, sin(a)) * r; p.y = G.alt(p.x, p.z); var e = G.nemici.crea(l[k], p, "tappa"); e.arrabbiato = true

# ---------- allestimento delle mappe
func _allestisci() -> void:
	npc.clear()
	if G.mondo.nome == "isola": _scena_isola()
	else: _scena_brumaria()

func _scena_isola() -> void:
	G.nemici.quieti = [[Vector2(P("tobia").x, P("tobia").z), 40.0]]
	var f := P("falo"); persona("tobia", "Tobia", "tobia", Vector3(f.x + 1.9, 0, f.z + 0.6), -95, {"tono": 0.82, "gesto": "fermo", "frasi": Testi.TOBIA})
	for k in 3:
		var b := RigidBody3D.new(); b.mass = 60; b.collision_layer = 4; b.collision_mask = 1 | 2 | 4; b.add_to_group("mobili"); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.position.y = 0.5; b.add_child(c); var m := Mats.scena("oggetti/blocco"); b.add_child(m); G.luoghi.add_child(b); G.luoghi.nodi["blocco%d" % k] = b
		var t := P("tempio"); var q: Vector3 = [Vector3(-9, 0, -4), Vector3(9.5, 0, -2), Vector3(-7, 0, 12)][k]; b.global_position = Vector3(t.x + q.x, G.alt(t.x + q.x, t.z + q.z) + 0.1, t.z + q.z)
		if fatta("blocchi"): b.freeze = true; b.global_position = cima("piastra%d" % k, 1.0)
	if fatta("bracieri"): for k in 3: Fx.fuoco(G.luoghi.nodi["braciere%d" % k], Vector3(0, 1.0, 0), 0.8, true, Color(1.0, 0.6, 0.3))
	if not fatta("vela"): _rovi()
	if fatta("rune"): for k in [0, 2, 5]: _runa_accesa(k)
	if fatta("lente"): _fascio()
	_scafo(fatta("barca"))

func _runa_accesa(k: int) -> void:
	var n: Node3D = G.luoghi.nodi["menhir%d" % k]; var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(2, 3.2, "rune.webp", Color(0.45, 0.85, 1.0)), 0.9); n.add_child(q); q.position = Vector3(0, 1.7, 0.0); G.luoghi.luce(n, Vector3(0, 1.6, 0), Color(0.5, 0.85, 1.0), 1.8, 7.0, true)

func _rovi() -> void:
	var b := P("rovi"); var n := Node3D.new(); G.luoghi.add_child(n); G.luoghi.nodi["rovi"] = n; n.global_position = Vector3(b.x - 2, G.alt(b.x - 2, b.z - 12), b.z - 12)
	var rg := RandomNumberGenerator.new(); rg.seed = 5; var ma := Mats.piatto(Color(0.13, 0.08, 0.06), "legno", 0.9); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 46:
		var a := rg.randf() * TAU; var r := rg.randf_range(1.2, 2.6); var p0 := Vector3(cos(a) * r, -0.2, sin(a) * r); var v := Vector3(rg.randf_range(-1, 1), rg.randf_range(0.8, 1.6), rg.randf_range(-1, 1)); var pr := p0; var w := rg.randf_range(0.045, 0.11)
		for s in 7:
			var nx := pr + v * 0.42; v += Vector3(rg.randf_range(-0.8, 0.8), rg.randf_range(-0.75, 0.25), rg.randf_range(-0.8, 0.8)); var d := (nx - pr).normalized(); var x := d.cross(Vector3(0.3, 1, 0.1)).normalized(); var y := d.cross(x); var w2 := w * 0.84
			for q in 4: var a0 := q * TAU / 4; var a1 := (q + 1) * TAU / 4; var A := pr + (x * cos(a0) + y * sin(a0)) * w; var B := pr + (x * cos(a1) + y * sin(a1)) * w; var C := nx + (x * cos(a0) + y * sin(a0)) * w2; var D := nx + (x * cos(a1) + y * sin(a1)) * w2; for z in [A, C, B, B, C, D]: st.add_vertex(z)
			if s % 2 == 0: var sp := pr + (x * cos(s) + y * sin(s)) * 0.24; for z in [pr + d * 0.04, sp, pr - d * 0.04]: st.add_vertex(z)
			pr = nx; w = w2
	st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = ma; n.add_child(mi); var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = CylinderShape3D.new(); cs.shape.radius = 2.6; cs.shape.height = 3.0; cs.position.y = 1.2; sb.add_child(cs); n.add_child(sb)

func _fascio() -> void:
	var f := cima("faro", 24.0); var n := Node3D.new(); G.luoghi.add_child(n); n.global_position = f; G.luoghi.nodi["fascio"] = n; var c := Fx.colonna(n, Color(1.0, 0.85, 0.5, 0.55), 900.0, 5.0, 1.0); c.position = Vector3.ZERO; var m := P("varco"); m.y = 6; n.look_at(m); c.rotation.x = PI / 2; c.position.z = -450; (c.mesh as CylinderMesh).top_radius = 26.0; (c.mesh as CylinderMesh).bottom_radius = 1.0
	var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(3, 2.6, "", Color(1.0, 0.82, 0.5)), 5.0); n.add_child(q)

func _ormeggio() -> Vector3:
	## il punto piu' vicino a riva dove la barca galleggia
	var c := P("caletta"); var d := Vector3(11, 0, 5).normalized(); var p := c
	for k in 60:
		p = c + d * (k * 0.4)
		if G.alt(p.x, p.z) < -0.7: break
	p += d * 0.8; p.y = 0.0; return p

func _scafo(intera: bool) -> void:
	var c := P("caletta")
	if intera:
		if G.pg.modo != "barca": G.barca.appari(_ormeggio(), 1.2)
	else:
		var n := Node3D.new(); G.luoghi.add_child(n); G.luoghi.nodi["scafo"] = n; var p := Vector3(c.x + 1, 0, c.z - 5); p.y = G.alt(p.x, p.z); n.global_position = p; var m := Mats.scena("oggetti/barchetta"); n.add_child(m); m.rotation_degrees = Vector3(0, 60, 26); m.position.y = 0.1; m.scale = Vector3.ONE * 1.15
		for k in 6: var o := Mats.scena("oggetti/" + ["cassa", "barile"][k % 2] if k < 1 else "natura/tronco"); n.add_child(o); o.scale = Vector3.ONE * 0.45; o.position = Vector3(cos(k * 1.1) * 3.0, 0.02, sin(k * 1.1) * 3.0); o.position.y = G.alt(p.x + o.position.x, p.z + o.position.z) - p.y; o.rotation.y = k * 1.3

func _scena_brumaria() -> void:
	var a := P("portolume"); var m := P("molo"); var c := P("colledoro"); var mu := P("mulino"); var b := P("borgosalice"); var rov := P("rovine")
	G.nemici.quieti = ["retequieta", "ventolana", "cenerbosco", "ultimalba"].map(func(k): return [Vector2(P(k).x, P(k).z), 140.0]) + [[Vector2(a.x, a.z), 235.0], [Vector2(m.x, m.z), 70.0], [Vector2(c.x, c.z), 170.0], [Vector2(P("monastero").x, P("monastero").z), 70.0], [Vector2(b.x, b.z), 125.0], [Vector2(P("astralba").x, P("astralba").z), 150.0], [Vector2(P("cancello").x, P("cancello").z), 45.0], [Vector2(P("campo").x, P("campo").z), 30.0], [Vector2(P("strega").x, P("strega").z), 24.0], [Vector2(P("monastero").x, P("monastero").z), 50.0], [Vector2(mu.x, mu.z), 45.0], [Vector2(P("caccia").x, P("caccia").z), 30.0], [Vector2(P("drago").x, P("drago").z), 70.0]]
	persona("brezza", "Capitana Brezza", "brezza", Vector3(m.x + 3, 0, m.z + 12), 0, {"tono": 1.25, "frasi": Testi.BREZZA})
	var bo: Node3D = G.luoghi.nodi.bottega; var po: Vector3 = bo.to_global(Vector3(0.4, 0.06, -2.1)); persona("olmo", "Mastro Olmo", "olmo", po, bo.rotation_degrees.y, {"tono": 0.75, "y": po.y, "frasi": Testi.OLMO})
	var ta: Node3D = G.luoghi.nodi.taverna; var pt: Vector3 = ta.to_global(Vector3(-1.2, 0.06, -5.0)); persona("oste", "Oste Bastiano", "oste", pt, ta.rotation_degrees.y, {"tono": 0.85, "y": pt.y, "frasi": Testi.OSTE})
	var ps: Vector3 = ta.to_global(Vector3(-2.4, 0.06, -0.72)); persona("avv1", "Pescatore Nando", "paesano3", ps, ta.rotation_degrees.y, {"tono": 0.9, "y": ps.y, "gesto": "seduto", "frasi": Testi.PORTO})
	persona("merc", "Mercante Zeno", "mercante", Vector3(a.x - 11, 0, a.z + 13), 150, {"tono": 0.95, "frasi": Testi.MERCANTE, "parla": true}).set_meta("dialogo", func(): G.gioco.negozio("merc"))
	persona("pp1", "Lucilla", "paesana1", Vector3(a.x + 5, 0, a.z + 8), 200, {"tono": 1.3, "frasi": Testi.PORTO, "giro": [Vector3(a.x + 5, 0, a.z + 8), Vector3(a.x + 6, 0, a.z + 40), Vector3(a.x + 3, 0, a.z + 60)]}); persona("pp2", "Bruno", "paesano1", Vector3(a.x - 6, 0, a.z - 7), 40, {"tono": 0.9, "frasi": Testi.PORTO, "giro": [Vector3(a.x - 6, 0, a.z - 7), Vector3(a.x - 5, 0, a.z - 45)]}); persona("pp5", "Zita la fornaia", "paesana3", Vector3(a.x + 1, 0, a.z + 17), 180, {"tono": 1.25, "frasi": Testi.MERCATO}); persona("pp6", "Vecchio Ettore", "paesano1", Vector3(a.x - 13, 0, a.z - 4), 90, {"tono": 0.7, "frasi": Testi.MERCATO, "giro": [Vector3(a.x - 13, 0, a.z - 4), Vector3(a.x - 7, 0, a.z - 22), Vector3(a.x + 4, 0, a.z - 60)]}); persona("pp7", "Rosalba", "paesana1", Vector3(a.x + 7, 0, a.z + 24), 10, {"tono": 1.3, "frasi": Testi.MERCATO, "giro": [Vector3(a.x + 7, 0, a.z + 24), Vector3(a.x + 6, 0, a.z + 70), Vector3(m.x + 4, 0, m.z - 6)]}); persona("pp8", "Mozzo Pino", "paesano2", Vector3(m.x - 6, 0, m.z + 2), 60, {"tono": 1.35, "scala": 0.85, "frasi": Testi.PORTO, "giro": [Vector3(m.x - 6, 0, m.z + 2), Vector3(m.x + 12, 0, m.z + 6)]}); persona("g2", "Guardia", "guardia", Vector3(a.x - 3.5, 0, a.z - 84), 0, {"tono": 0.75, "frasi": Testi.GUARDIA})
	persona("pp3", "Amina", "paesana2", Vector3(a.x + 10, 0, a.z - 8), 300, {"tono": 1.2, "frasi": Testi.PORTO}); persona("pp4", "Il piccolo Teo", "paesano2", Vector3(a.x + 2, 0, a.z + 5.5), 0, {"tono": 1.7, "scala": 0.68, "frasi": Testi.TEO, "gesto": "balla"}); persona("g1", "Guardia", "guardia", Vector3(a.x + 4.2, 0, a.z - 84), 0, {"tono": 0.8, "frasi": Testi.GUARDIA}); persona("mar1", "Marinaio", "paesano3", Vector3(m.x - 14, 0, m.z + 8), 20, {"tono": 0.85, "frasi": Testi.PORTO})
	persona("berta", "Berta", "berta", Vector3(mu.x - 6, 0, mu.z + 9), 200, {"tono": 1.15, "frasi": Testi.BERTA}); persona("spiga", "Nonna Spiga", "spiga", Vector3(c.x + 1, 0, c.z + 5), 20, {"tono": 1.05, "frasi": Testi.SPIGA}); persona("pc1", "Contadino", "paesano3", Vector3(c.x - 9, 0, c.z + 13), 120, {"tono": 0.8, "frasi": Testi.CAMPI}); persona("pc2", "Contadina", "paesana3", Vector3(c.x + 28, 0, c.z - 10), 240, {"tono": 1.2, "frasi": Testi.CAMPI, "giro": [Vector3(c.x + 28, 0, c.z - 10), Vector3(c.x + 12, 0, c.z - 2)]})
	var h := P("caccia"); persona("elio", "Elio", "elio", Vector3(h.x + 3, 0, h.z - 6.5), 180, {"tono": 0.95, "frasi": Testi.ELIO}); var s := P("strega"); persona("ortica", "Ortica", "ortica", Vector3(s.x + 3.4, 0, s.z + 9.4), 60, {"tono": 1.1, "frasi": Testi.ORTICA})
	persona("monaco", "Fratello Anselmo", "monaco", P("monastero") + Vector3(0, 0, 3), 0, {"tono": 0.7, "frasi": Testi.MONACO}); persona("zingaro", "Mira la viandante", "paesana3", P("campo") + Vector3(3, 0, 2), 230, {"tono": 1.2, "frasi": Testi.VIANDANTI}); persona("arch", "Archeologo Tullio", "paesano2", rov + Vector3(4, 0, 3), 200, {"tono": 0.9, "frasi": Testi.ROVINE, "gesto": "aggiusta"})
	persona("silvano", "Professor Silvano", "silvano", Vector3(b.x + 4, 0, b.z + 9), 20, {"tono": 0.9, "frasi": Testi.SILVANO}); var em: Node3D = G.luoghi.nodi.emporio; var pe: Vector3 = em.to_global(Vector3(0.4, 0.06, -2.1)); persona("emp", "Madama Zolfanella", "studente4", pe, em.rotation_degrees.y, {"tono": 1.3, "y": pe.y, "frasi": Testi.MERCANTE, "parla": true}).set_meta("dialogo", func(): G.gioco.negozio("emp"))
	persona("st1", "Nico, primo anno", "studente1", Vector3(b.x - 8, 0, b.z + 6), 100, {"tono": 1.25, "frasi": Testi.STUDENTI, "giro": [Vector3(b.x - 8, 0, b.z + 6), Vector3(b.x - 6, 0, b.z + 34)]}); persona("st4", "Fiammetta, secondo anno", "studente2", Vector3(b.x + 6, 0, b.z + 17), 200, {"tono": 1.35, "frasi": Testi.STUDENTI, "giro": [Vector3(b.x + 6, 0, b.z + 17), Vector3(b.x + 7, 0, b.z - 34)]}); persona("st5", "Orso, quinto anno", "studente3", Vector3(b.x - 5, 0, b.z - 14), 20, {"tono": 0.85, "frasi": Testi.STUDENTI}); persona("bb1", "Libraia Costanza", "paesana1", Vector3(b.x + 9, 0, b.z + 13.6), 180, {"tono": 1.1, "frasi": Testi.LIBRAIA})
	persona("st2", "Viola, terzo anno", "studente2", Vector3(b.x + 11, 0, b.z - 8), 320, {"tono": 1.3, "frasi": Testi.STUDENTI}); persona("st3", "Kofi, quarto anno", "studente3", Vector3(b.x - 11, 0, b.z - 10), 60, {"tono": 1.0, "frasi": Testi.STUDENTI})
	var ca: Node3D = G.luoghi.nodi.castello; var gr: float = ca.rotation_degrees.y; var loc := func(x: float, y: float, z: float) -> Vector3: return ca.to_global(Vector3(x, y, z))
	var q: Vector3 = loc.call(0, 0.36, -45.0); persona("eudora", "Preside Eudora", "eudora", q, gr, {"tono": 1.08, "y": q.y, "frasi": Testi.EUDORA})
	_mestieri(a, m, c, b, ta)
	var Tp = load("res://game/testi_paesi.gd")
	for id in Tp.GENTE:
		var g: Array = Tp.GENTE[id]; var c0: Vector3 = P(g[1]); if c0 == Vector3.ZERO: continue
		var op: Dictionary = {"tono": g[5], "frasi": Tp.FRASI[id]}; op.merge(g[6]); var pn := persona(id, g[0], id, Vector3(c0.x + g[2], 0, c0.z + g[3]), g[4], op); if id == "bussola": pn.set_meta("dialogo", func(): G.gioco.negozio("mappe"))
		if id == "ghianda": pn.set_meta("dialogo", func(): G.ui.dialogo(pn, [Tp.FRASI.ghianda[randi() % 3], {"scelte": [["Ha delle erbe da vendere?", func(): G.gioco.negozio.call_deferred("erbe")], ["Passavo solo a salutare", Callable()]]}], Callable()))
	var k := 0
	for e in [[-6.35, -20.0, 90, "studente1"], [-6.35, -29.0, 90, "studente3"], [-4.05, -24.0, -90, "studente2"], [6.35, -18.0, -90, "studente4"], [6.35, -31.0, -90, "studente1"], [4.05, -26.0, 90, "studente3"], [4.05, -21.0, 90, "studente2"]]: var w: Vector3 = loc.call(e[0], 0.0, e[1]); persona("sala%d" % k, "Studente", e[3], w, gr + e[2], {"tono": 1.2, "y": w.y - 0.02, "gesto": "seduto", "frasi": Testi.STUDENTI}); k += 1
	var w2: Vector3 = loc.call(-10, 0.05, 50); persona("st6", "Bianca, secondo anno", "studente4", w2, gr + 40, {"tono": 1.3, "y": w2.y, "frasi": Testi.STUDENTI}); w2 = loc.call(8, 0.05, 26); persona("st7", "Tommaso, prefetto", "studente1", w2, gr + 200, {"tono": 1.0, "y": w2.y, "frasi": Testi.STUDENTI})
	if fatta("cancello"): G.luoghi.nodi.grata.position.y += 8.4
	_ponte_stato(fatta("ponte"))
	if fatta("cura"): _drago_amico()
	if G.pg.modo != "barca": G.barca.appari(Vector3(m.x - 30, 0, m.z + 42), 0.4)
	if fatta("funghi"): for z in 5: _fungo_acceso(z)
	G.incarichi.allestisci()

func _mestieri(a: Vector3, m: Vector3, c: Vector3, b: Vector3, ta: Node3D) -> void:
	## chi lavora, chi rientra, chi la sera si ritrova alla taverna
	var T := func(x: float, z: float) -> Vector3: return ta.to_global(Vector3(x, 0.06, z))
	var tr: float = ta.rotation_degrees.y; var ty: float = (T.call(0, 0) as Vector3).y; var fu := Vector3(a.x + 20.5, 0, a.z - 13.0)
	# la fucina: incudine, braciere, secchio
	var inc := Node3D.new(); G.luoghi.add_child(inc); inc.global_position = Vector3(fu.x + 0.75, G.alt(fu.x + 0.75, fu.z), fu.z); var fe := Mats.prendi("acciaio")
	for q in [[Vector3(0.34, 0.42, 0.34), 0.21, "legnoS"], [Vector3(0.24, 0.16, 0.20), 0.50, ""], [Vector3(0.62, 0.15, 0.24), 0.655, ""]]: var bo := BoxMesh.new(); bo.size = q[0]; bo.material = Mats.prendi(q[2]) if q[2] != "" else fe; var mi := MeshInstance3D.new(); mi.mesh = bo; mi.position.y = q[1]; inc.add_child(mi); mi.visibility_range_end = 90.0
	G.luoghi.braciere(fu.x + 2.2, fu.z - 1.4); G.luoghi.metti("oggetti/secchio", fu.x + 1.7, fu.z + 0.9)
	var l := {
		"drusiano": ["Drusiano, il fabbro", 0.7, [[6.5, 19.0, fu, 90, "martella"], [19.0, 23.5, T.call(-2.4, 1.9), tr + 180, "seduto", ty]]],
		"iole": ["Iole, pescatrice", 1.2, [[5.0, 12.0, Vector3(m.x - 20.0, 0, m.z + 11.0), 0, "lenza_presa"], [12.0, 19.0, Vector3(a.x - 7.5, 0, a.z + 12.6), 160, "fermo"], [19.0, 24.0, T.call(2.3, 2.6), tr + 180, "seduto_parla", ty]]],
		"gildo": ["Gildo, suonatore", 1.0, [[10.0, 18.5, Vector3(a.x + 3.2, 0, a.z - 6.4), 30, "suona"], [18.5, 1.5, T.call(2.6, -2.2), tr - 25, "suona", ty]]],
		"adele": ["Adele, giardiniera", 1.15, [[6.5, 19.5, Vector3(b.x + 12.2, 0, b.z + 3.4), 200, "innaffia", INF, []]]],
		"paesano1": ["Mietitore", 0.85, [[6.0, 18.5, Vector3(c.x - 82, 0, c.z - 78), 40, "miete"], [18.5, 23.0, Vector3(c.x + 4, 0, c.z + 9.5), 200, "fermo"]]],
		"paesana1": ["Mietitrice", 1.25, [[6.0, 18.5, Vector3(c.x - 88, 0, c.z - 86), 80, "semina"], [18.5, 22.5, Vector3(c.x + 5.6, 0, c.z + 9.0), 240, "fermo"]]],
		"paesano3": ["Taglialegna", 0.8, [[7.0, 18.0, P("caccia") + Vector3(-9.5, 0, 3.0), 120, "spacca"]]],
		"paesano2": ["Zappatore", 0.9, [[6.0, 18.5, Vector3(c.x + 74, 0, c.z + 62), 10, "scava"]]]}
	for id in l: var q: Array = l[id]; var n: Node3D = persona(id, q[0], id, q[2][0][2], q[2][0][3], {"tono": q[1], "frasi": Testi.MESTIERI.get(id, Testi.CAMPI), "gesto": q[2][0][4]}); n.turni = q[2]
	# la sera, in taverna, si balla; i bambini vanno a letto
	npc.pp3.turni = [[7.0, 19.5, Vector3(a.x + 10, 0, a.z - 8), 300, "fermo"], [19.5, 1.0, T.call(0.4, 1.6), tr + 60, "balla2", ty]]; npc.pp1.turni = [[7.0, 20.0, Vector3(a.x + 5, 0, a.z + 8), 200, "fermo", INF, npc.pp1.giro], [20.0, 0.5, T.call(-0.7, 0.4), tr + 240, "balla3", ty]]
	npc.pp4.turni = [[7.5, 20.5, Vector3(a.x + 2, 0, a.z + 5.5), 0, "balla"]]; npc.pp7.turni = [[7.0, 21.0, Vector3(a.x + 7, 0, a.z + 24), 10, "fermo", INF, npc.pp7.giro]]; npc.pp2.turni = [[6.0, 20.0, Vector3(a.x - 6, 0, a.z - 7), 40, "fermo", INF, npc.pp2.giro], [20.0, 1.0, T.call(1.2, -0.6), tr + 200, "applaude", ty]]
	npc.g2.turni = [[6.0, 19.5, npc.g2.global_position, 0, "fermo"], [19.5, 6.0, npc.g2.global_position, 0, "fermo", INF, [Vector3(a.x - 3.5, 0, a.z - 80), Vector3(a.x - 3.0, 0, a.z - 24), Vector3(a.x - 4.5, 0, a.z + 26)]]]

func _ponte_stato(ok: bool) -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = 3
	for s in G.luoghi.nodi.ponte.get_children():
		if not s.has_meta("casa"): s.set_meta("casa", s.transform)
		for b in s.find_children("*", "StaticBody3D", true, false): b.collision_layer = 1 if ok else 0
		s.transform = s.get_meta("casa")
		if not ok: s.position += Vector3(rg.randf_range(-9, 9), rg.randf_range(-20, -4), rg.randf_range(-9, 9)); s.rotation += Vector3(rg.randf_range(-0.6, 0.6), rg.randf_range(-0.5, 0.5), rg.randf_range(-0.6, 0.6))

# ==================== ISOLA ====================
func t_risveglio() -> void:
	var p := cima("altare_diario", 0.95); oggetto("diario", "diario", p, "Prendi il diario", Color(1.0, 0.82, 0.45), func(): G.dati.diario = true; G.ui.dialogo(null, Testi.PRIMO_DIARIO, avanti), 1.5); Fx.colonna(roba, Color(1.0, 0.82, 0.45, 0.6), 40.0, 0.5).global_position = p + Vector3(0, 20, 0)
func t_pagina_lux() -> void: pagina("lux", cima("altare_rune"))
func t_rune() -> void:
	tot = 3
	for k in [0, 2, 5]:
		var n: Node3D = G.luoghi.nodi["menhir%d" % k]; _punti.append(n); G.magia.bersaglio("runa%d" % k, "lux", n.global_position + Vector3(0, 1.6, 0), 1.6, func(): _punti.erase(n); _runa_accesa(k); G.magia.onda(n.global_position + Vector3.UP, Color(0.5, 0.85, 1.0), 6.0); conta())
	G.ui.obiettivo(tappe[i][2] + _conta()); G.ui.suggerisci("Mira una pietra che brilla e premi {lancia}", 8.0)
func t_tobia() -> void: incontro("tobia", Testi.TOBIA_1, avanti)
func t_pagina_vis() -> void: pagina("vis", cima("altare_tempio"))
func t_blocchi() -> void:
	tot = 3; var fatti := {}; G.ui.suggerisci("Tieni premuto {lancia} su un blocco per sollevarlo, poi lascialo sulla piastra", 10.0)
	for k in 3: var q := Fx.cerchio(roba, Color(0.7, 0.45, 1.0), 1.4); q.global_position = cima("piastra%d" % k, 1.06); q.name = "pc%d" % k
	_ogni = func(_dt):
		_punti.clear()
		for k in 3:
			if fatti.has(k): continue
			var c := cima("piastra%d" % k, 1.0); _punti.append(c)
			for j in 3:
				var b: RigidBody3D = G.luoghi.nodi["blocco%d" % j]
				if b.freeze: continue
				if Vector2(b.global_position.x - c.x, b.global_position.z - c.z).length() < 1.3 and absf(b.global_position.y - c.y) < 1.5:
					fatti[k] = true; if G.magia.preso == b: G.magia.molla()
					b.freeze = true; b.remove_from_group("mobili"); var tw := b.create_tween(); tw.tween_property(b, "global_transform", Transform3D(Basis(), c), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); G.suono.qui("s_pietra", c, 3); Fx.scoppio(roba, c, Color(0.7, 0.45, 1.0), 0.9); var pc := roba.get_node_or_null("pc%d" % k); if pc: pc.queue_free()
					conta(); break
		# un blocco caduto in mare torna al suo posto
		for j in 3: var b: RigidBody3D = G.luoghi.nodi["blocco%d" % j]; if not b.freeze and (b.global_position.y < G.alt(b.global_position.x, b.global_position.z) - 2.0 or b.global_position.distance_to(P("tempio")) > 60.0): b.linear_velocity = Vector3.ZERO; b.global_position = P("tempio") + Vector3(j * 2 - 2, 2, 5)
	G.ui.obiettivo(tappe[i][2] + _conta())
func t_albero() -> void:
	G.suono.fai("s_pietra", -2); G.pg.scossa = 0.4; var p := cima("altare_tempio", 1.4); oggetto("albero", "forziere", p, "Apri il forziere: l'albero maestro", Color(1, 0.8, 0.4), func(): dono("Albero maestro — uno dei tre pezzi della barca"); avanti(), 1.0)
func t_pagina_ignis() -> void: pagina("ignis", cima("altare_rovi"))
func t_bracieri() -> void:
	tot = 3
	for k in 3:
		var n: Node3D = G.luoghi.nodi["braciere%d" % k]; _punti.append(n); G.magia.bersaglio("br%d" % k, "ignis", n.global_position + Vector3(0, 1.1, 0), 1.3, func(): _punti.erase(n); Fx.fuoco(n, Vector3(0, 1.0, 0), 0.8); G.suono.qui("s_ignis", n.global_position, 2); conta())
	G.ui.obiettivo(tappe[i][2] + _conta())
func t_silenti() -> void: tot = 3; G.cielo.nebbia_mira = 0.5; onda_nemici(["silente", "silente", "silente"], P("rovi"), 12.0); G.ui.obiettivo(tappe[i][2] + _conta()); _ogni = _controlla_nemici.bind(["silente", "silente", "silente"], "rovi", 12.0)
func k_silenti() -> void:
	conta()
	if cont >= tot: G.cielo.nebbia_mira = 0.0
func _controlla_nemici(_dt: float, l: Array, dove: String, r: float) -> void:
	# se i nemici sparissero (caricamento, caduta), li rimettiamo
	if _t > 4.0 and cont < tot and G.nemici.di_scena("tappa") == 0: _t = 0.0; onda_nemici(l.slice(0, tot - cont), P(dove), r)
func t_vela() -> void:
	if G.luoghi.nodi.has("rovi") and is_instance_valid(G.luoghi.nodi.rovi):
		var n: Node3D = G.luoghi.nodi.rovi; _punti = [n]; G.magia.bersaglio("rovi", "ignis", n.global_position + Vector3(0, 1.3, 0), 2.6, _brucia_rovi.bind(n))
	else: var b := P("rovi"); _forz_vela(Vector3(b.x - 2, G.alt(b.x - 2, b.z - 12), b.z - 12))
func _brucia_rovi(n: Node3D) -> void:
	for k in 6: Fx.fuoco(n, Vector3(cos(k * 1.05) * 1.6, 0.3 + (k % 3) * 0.6, sin(k * 1.05) * 1.6), 1.5, k == 0)
	G.suono.qui("s_ignis", n.global_position, 5, 0.7); _punti.clear(); var p := n.global_position
	await get_tree().create_timer(2.2).timeout
	if is_instance_valid(n): n.queue_free()
	G.luoghi.nodi.erase("rovi"); _forz_vela(p)
func _forz_vela(p: Vector3) -> void: oggetto("vela", "forziere", p, "Apri il forziere: la vela", Color(1, 0.8, 0.4), func(): dono("Vela — il secondo pezzo della barca"); avanti())
func t_pagina_ventus() -> void: pagina("ventus", cima("altare_vento"))
func t_campane() -> void:
	tot = 3
	for k in 3:
		var n: Node3D = G.luoghi.nodi["campana%d" % k]; _punti.append(n); G.magia.bersaglio("ca%d" % k, "ventus", n.global_position + Vector3(0, 0.5, 0), 2.0, _campana.bind(n, k))
	G.ui.obiettivo(tappe[i][2] + _conta())
func _campana(n: Node3D, k: int) -> void:
	_punti.erase(n); G.suono.qui("s_campana", n.global_position, 6, [0.84, 1.0, 1.26][k], 30); var tw := n.create_tween()
	for z in 6: tw.tween_property(n, "rotation:x", 0.7 * pow(0.7, z) * (1 if z % 2 == 0 else -1), 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "rotation:x", 0.0, 0.3); conta()
func t_timone() -> void: oggetto("timone", "forziere", cima("altare_vento", 1.4), "Apri il forziere: il timone", Color(1, 0.8, 0.4), func(): dono("Timone — ora i pezzi ci sono tutti"); avanti())
func t_pagina_nexus() -> void: pagina("nexus", G.luoghi.nodi.faro.global_position + Vector3(2.9, 23.4, 0)); G.ui.suggerisci("La scala gira attorno al faro. Sali fino in cima", 7.0)
func t_lente() -> void:
	var p := cima("faro", 24.0); _punti = [p]; G.magia.bersaglio("lente", "lux", p, 2.6, func(): _punti.clear(); _fascio(); G.suono.fai("s_nexus", -2, 0.8); G.pg.scossa = 0.4; G.magia.onda(p, Color(1, 0.85, 0.5), 40.0); _dopo(3.0))
func t_ritorno() -> void: incontro("tobia", Testi.TOBIA_2, avanti)
func t_barca() -> void:
	var n: Node3D = G.luoghi.nodi.get("scafo"); if n == null or not is_instance_valid(n): avanti(); return
	_punti = [n]; G.magia.bersaglio("scafo", "nexus", n.global_position + Vector3(0, 0.8, 0), 3.0, func(): _costruisci_barca(n))
func _costruisci_barca(n: Node3D) -> void:
	var c := P("caletta"); var fine := _ormeggio() + Vector3(0, 0.2, 0); var da := n.global_position + Vector3(0, 1, 0); _punti.clear(); G.pg.scossa = 0.4; var rg := RandomNumberGenerator.new()
	for k in 40:
		var a := Mats.scena("natura/tronco") if k % 5 == 0 else null; var m := MeshInstance3D.new()
		if a == null: var b := BoxMesh.new(); b.size = Vector3(0.24, 0.06, rg.randf_range(1.2, 2.6)); m.mesh = b; m.material_override = Mats.prendi("legnoC" if k % 2 else "legnoS"); a = m
		else: m.free(); a.scale = Vector3.ONE * 0.3
		roba.add_child(a); a.global_position = da + Vector3(rg.randf_range(-4, 4), -0.6, rg.randf_range(-4, 4)); var su := da.lerp(fine, 0.5) + Vector3(rg.randf_range(-3, 3), rg.randf_range(4, 8), rg.randf_range(-3, 3)); var tw: Tween = a.create_tween(); tw.tween_interval(k * 0.045); tw.tween_property(a, "global_position", su, 0.8).set_trans(Tween.TRANS_SINE); tw.parallel().tween_property(a, "rotation", Vector3(rg.randf_range(-3, 3), rg.randf_range(-3, 3), rg.randf_range(-3, 3)), 1.5); tw.tween_property(a, "global_position", fine + Vector3(rg.randf_range(-0.6, 0.6), rg.randf_range(0, 0.6), rg.randf_range(-1.6, 1.6)), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); tw.tween_callback(a.queue_free)
	n.queue_free(); G.luoghi.nodi.erase("scafo"); G.suono.fai("s_nexus", 0, 0.7)
	get_tree().create_timer(3.3).timeout.connect(func(): G.barca.appari(fine, 1.2); Fx.scoppio(G.luoghi, fine + Vector3.UP, Color(1, 0.8, 0.3), 2.6); G.suono.fai("s_forziere", 0, 0.8); G.suono.fai("s_tuffo", -4); G.ui.diario("È intera. L'ho fatta io. L'abbiamo fatta noi. Va bene, l'hai fatta tu."); avanti())
func t_imbarco() -> void:
	if not G.barca.pronta: var c := P("caletta"); G.barca.appari(_ormeggio(), 1.2)
	_punti = [G.barca]; _ogni = _a_bordo
func _a_bordo(_d: float) -> void: if G.pg.modo == "barca": avanti()
func t_varco() -> void:
	var v := P("varco"); v.y = 6.0; _punti = [v]; var vo := Fx.vortice(roba, Color(0.45, 0.75, 1.0, 0.9), 17.0); vo.global_position = v; G.luoghi.luce(vo, Vector3.ZERO, Color(0.4, 0.7, 1.0), 6.0, 40.0, true)
	var porte := []
	for k in 3: var t := (k + 1) / 4.0; var c := P("caletta") + Vector3(40, 0, 40); var p := c.lerp(v, t); var g := Fx.vortice(roba, Color(1.0, 0.8, 0.4, 0.5), 5.0); g.global_position = Vector3(p.x, 4.0, p.z); porte.append(g)
	_ogni = func(_d):
		var o: Vector3 = G.pg.global_position; vo.look_at(Vector3(o.x, 6.0, o.z) + Vector3(0.01, 0, 0.01)); var k := smoothstep(330.0, 60.0, Vector2(o.x - v.x, o.z - v.z).length()); G.cielo.tempesta_mira = k; G.mare.forza_mira = 1.0 + k * 1.15
		for g in porte:
			if not is_instance_valid(g): continue
			g.look_at(Vector3(o.x, 4.0, o.z) + Vector3(0.01, 0, 0.01))
			if Vector2(o.x - g.global_position.x, o.z - g.global_position.z).length() < 9.0: G.barca.raffica(); G.suono.fai("s_stella", -3); Fx.scoppio(G.luoghi, g.global_position, Color(1, 0.8, 0.4), 2.0); g.queue_free()
		if Vector2(o.x - v.x, o.z - v.z).length() < 15.0: _ogni = Callable(); _attraversa()
func _attraversa() -> void:
	G.pg.fermo = true; G.pg.scossa = 1.0; G.suono.fai("s_nexus", 2, 0.5); G.suono.fai("s_tuono", 0); i = indice("approdo"); G.dati.tappa = "approdo"; G.gioco.viaggia("brumaria", Testi.TRAVERSATA)

# ==================== BRUMARIA ====================
func t_approdo() -> void:
	_punti = [Vector3(P("molo").x, 1.0, P("molo").z + 34)]; _ogni = _sbarcato
func _sbarcato(_d: float) -> void: if G.pg.modo != "barca" and G.pg.global_position.distance_to(P("molo")) < 70.0 and G.pg.modo != "acqua": avanti()
func t_brezza() -> void: incontro("brezza", Testi.BREZZA_1, avanti)
func t_olmo() -> void: incontro("olmo", Testi.OLMO_1, avanti)
func t_bacchetta() -> void:
	var b: Node3D = G.luoghi.nodi.bottega
	for k in 3:
		var n := Node3D.new(); roba.add_child(n); n.global_transform = Transform3D(b.global_basis.orthonormalized(), b.to_global(Vector3(-0.55 + k * 0.95, 1.30, -0.95))); var m: Node3D = load("res://game/mano.gd").grezza(k + 1); n.add_child(m); m.rotation_degrees = Vector3(0, 0, 66 + k * 12); m.position = Vector3(0.24, -0.02, 0); m.scale = Vector3.ONE * 1.8; var tw := m.create_tween().set_loops(); tw.tween_property(m, "position:y", 0.05, 1.5 + k * 0.2).set_trans(Tween.TRANS_SINE); tw.tween_property(m, "position:y", -0.02, 1.5 + k * 0.2).set_trans(Tween.TRANS_SINE); var c: Color = [Color(1.0, 0.75, 0.35), Color(0.35, 1.0, 0.75), Color(0.75, 0.35, 1.0)][k]; Fx.magia_aria(n, c, 0.35, 14); _punti.append(n); G.luoghi.luce(n, Vector3.ZERO, c, 0.8, 2.5, true)
		G.gioco.interagibile("bac%d" % k, n, 2.6, "Impugna: " + Testi.BACCHETTE[k][0], func():
			G.pg.bacchetta(k + 1); G.pg.mostra_mano = true; G.pg.braccia.gesto("giro", Testi.BACC_LUCE[k]); G.suono.fai("s_lux", -4, 0.8 + k * 0.2); G.ui.dialogo(npc.olmo, [Testi.BACCHETTE[k][1], {"scelte": [["È lei. Lo sento.", func(): _bacchetta(k)], ["Provo un'altra.", func(): G.pg.bacchetta(0); G.pg.mostra_mano = false]]}], Callable()))
func _bacchetta(k: int) -> void:
	G.pg.mostra_mano = false; G.pg.braccia.gesto.call_deferred("scutum", Testi.BACC_LUCE[k])
	for z in 3: G.gioco.togli_interagibile("bac%d" % z)
	G.dati.bacchetta = k + 1; G.pg.bacchetta(k + 1); G.magia.onda(G.pg.global_position + Vector3.UP, [Color(1.0, 0.75, 0.35), Color(0.35, 1.0, 0.75), Color(0.75, 0.35, 1.0)][k], 8.0); G.suono.fai("s_nexus", -2); G.pg.mana_max += 20; G.dati.mana_max = G.pg.mana_max; dono(Testi.BACCHETTE[k][0] + " — incantesimi più forti, +20 mana"); get_tree().create_timer(0.6).timeout.connect(func(): G.ui.dialogo(npc.olmo, Testi.OLMO_2, avanti))
func t_berta() -> void: incontro("berta", Testi.BERTA_1, avanti)
func t_pale() -> void:
	var p: Node3D = G.luoghi.nodi.pale; _punti = [p]; var f := Mats.scena("oggetti/pagina"); p.add_child(f); f.position = Vector3(0, 4.6, 0.3); f.scale = Vector3.ONE * 3.0; G.magia.bersaglio("pale", "ventus", p.global_position, 5.0, _libera_pale.bind(p, f))
func _libera_pale(p: Node3D, f: Node3D) -> void:
	_punti.clear(); f.queue_free(); G.suono.qui("s_ventus", p.global_position, 4); var tw := p.create_tween(); tw.tween_method(func(v): p.rotate_object_local(Vector3.BACK, v), 0.28, 0.0, 3.5); var g := P("mulino") + Vector3(-7, 0, 13); g.y = G.alt(g.x, g.z) + 1.3
	await get_tree().create_timer(1.0).timeout
	if attuale() == "pale": pagina("scutum", g)
func t_difesa() -> void:
	tot = 9; G.cielo.nebbia_mira = 0.6
	if G.cielo.ora < 19.0 and G.cielo.ora > 5.0: G.cielo.create_tween().tween_property(G.cielo, "ora", 19.6, 5.0)
	G.ui.obiettivo(tappe[i][2] + _conta()); _ogni = _ondate
func _ondate(_d: float) -> void:
	if G.nemici.di_scena("tappa") > 0 or _t < 3.0 or cont >= tot: return
	_t = 0.0; var l := []
	for z in mini(2 + cont / 3, tot - cont): l.append("silente")
	onda_nemici(l, P("mulino") + Vector3(-6, 0, 12), 15.0); G.suono.fai("s_lamento", -4)
func k_difesa() -> void:
	conta()
	if cont >= tot: G.cielo.nebbia_mira = 0.0
func t_spiga() -> void: G.cielo.nebbia_mira = 0.0; incontro("spiga", Testi.SPIGA_1, func(): _sigillo("Sigillo della Terra"); _nuvola(); avanti())
func _nuvola() -> void: G.dati.cavallo = true; dono("Nuvola, cavalla di Nonna Spiga: premi {cavallo} per chiamarla"); G.ui.suggerisci("Premi {cavallo} per montare su Nuvola", 12.0)
func _sigillo(n: String) -> void:
	if not G.dati.has("sigilli"): G.dati.sigilli = []
	if not G.dati.sigilli.has(n): G.dati.sigilli.append(n)
	dono(n + "  (%d/3)" % G.dati.sigilli.size()); G.suono.fai("s_campanile", -6)
func t_elio() -> void: incontro("elio", Testi.ELIO_1, avanti)
func t_cervo() -> void:
	var a := P("caccia"); var b := P("madre"); var vie := []
	for r in G.mondo.dati.strade:
		var p0 := Vector2(r[0][0], r[0][1]); var p1 := Vector2(r[-1][0], r[-1][1])
		if p0.distance_to(Vector2(a.x, a.z)) < 12 and p1.distance_to(Vector2(b.x, b.z)) < 12: vie = r
	_cervo = Mats.scena("creature/cervo"); roba.add_child(_cervo); _cervo.scale = Vector3.ONE * 0.56; _cervo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var ml := Mats.piatto(Color(0.80, 0.92, 1.0), "", 0.5, 0.0, 0.55)
	for m in _cervo.find_children("*", "MeshInstance3D", true, false): m.material_override = ml
	Fx.magia_aria(_cervo, Color(0.65, 0.88, 1.0), 2.4, 30); G.luoghi.luce(_cervo, Vector3(0, 1.5, 0), Color(0.6, 0.85, 1.0), 2.4, 11.0, true); var an: AnimationPlayer = _cervo.find_children("*", "AnimationPlayer", true, false)[0]; for q in ["Idle", "Gallop", "Walk"]: an.get_animation("AnimalArmature|" + q).loop_mode = Animation.LOOP_LINEAR
	var pti := []; for q in vie: pti.append(Vector3(q[0], 0, q[1]))
	if pti.size() < 3: pti = [a, a.lerp(b, 0.5), b]
	var st := {"k": 0.0, "an": ""}; var lung := 0.0; for z in pti.size() - 1: lung += (pti[z] as Vector3).distance_to(pti[z + 1])
	_punti = [_cervo]; _ogni = _muovi_cervo.bind(pti, st, lung, an)
func _lungo(pti: Array, l: float) -> Vector3:
	for z in pti.size() - 1:
		var d: float = (pti[z] as Vector3).distance_to(pti[z + 1])
		if l <= d: return (pti[z] as Vector3).lerp(pti[z + 1], l / maxf(d, 0.01))
		l -= d
	return pti[-1]
func _muovi_cervo(dt: float, pti: Array, st: Dictionary, lung: float, an: AnimationPlayer) -> void:
	var o: Vector3 = G.pg.global_position; var c: Vector3 = _cervo.global_position; var dist := Vector2(o.x - c.x, o.z - c.z).length(); var va: bool = dist < (30.0 if G.pg.sella else 20.0) and st.k < lung - 14.0
	if st.k == 0.0 or va: st.k += (9.5 if dist < 11.0 else 6.5) * (1.7 if G.pg.sella else 1.0) * dt
	var p := _lungo(pti, st.k); var p2 := _lungo(pti, st.k + 1.5); p.y = G.alt(p.x, p.z); _cervo.global_position = p; var f := p2 - p; f.y = 0
	if va and f.length() > 0.05: _cervo.rotation.y = lerp_angle(_cervo.rotation.y, atan2(f.x, f.z), 1.0 - exp(-dt * 6.0))
	elif not va: _cervo.rotation.y = lerp_angle(_cervo.rotation.y, atan2(o.x - c.x, o.z - c.z), 1.0 - exp(-dt * 3.0))
	var n := "Gallop" if va else "Idle"
	if st.an != n: st.an = n; an.play("AnimalArmature|" + n, 0.3)
	if st.k >= lung - 14.0 and dist < 16.0: _ogni = Callable(); G.suono.fai("s_stella", -2); Fx.scoppio(G.luoghi, c + Vector3.UP * 1.5, Color(0.7, 0.9, 1.0), 2.4); avanti()
func _fungo_acceso(k: int) -> void: var n: Node3D = G.luoghi.nodi["fungone%d" % k]; G.luoghi.luce(n, Vector3(0, 2.0, 0), Color(0.3, 0.95, 1.0), 3.2, 13.0, true); Fx.magia_aria(n, Color(0.3, 0.95, 1.0), 0.3, 30)
func t_funghi() -> void:
	tot = 5
	for k in 5: var n: Node3D = G.luoghi.nodi["fungone%d" % k]; _punti.append(n); G.magia.bersaglio("fu%d" % k, "lux", n.global_position + Vector3(0, 1.8, 0), 1.9, _risveglia_fungo.bind(n, k))
	G.ui.obiettivo(tappe[i][2] + _conta())
func _risveglia_fungo(n: Node3D, k: int) -> void:
	_punti.erase(n); _fungo_acceso(k); G.suono.qui("s_lux", n.global_position, 3, 0.8 + k * 0.12); conta()
	if cont >= tot: G.ui.diario(Testi.QUERCIA)
func t_fonte() -> void:
	tot = 3; onda_nemici(["signore", "silente", "silente"], P("fonte"), 6.0)
	for e in G.nemici.vivi: e.arrabbiato = false
	G.ui.obiettivo(tappe[i][2] + _conta()); _ogni = _controlla_nemici.bind(["silente", "silente", "signore"], "fonte", 6.0)
func k_fonte() -> void: conta()
func t_pagina_gelum() -> void: pagina("gelum", cima("altare_fonte"))
func t_cerchio() -> void:
	tot = 3
	for k in [1, 5, 9]:
		var n: Node3D = G.luoghi.nodi["monolito%d" % k]; _punti.append(n); var f := Fx.fuoco(roba, n.global_position + Vector3(0, 2.0, 0), 1.9, true, Color(0.55, 0.25, 1.0)); G.magia.bersaglio("mo%d" % k, "gelum", n.global_position + Vector3(0, 1.9, 0), 2.0, func(): _punti.erase(n); f.queue_free(); G.magia.onda(n.global_position + Vector3.UP * 2, Color(0.6, 0.9, 1.0), 6.0); G.suono.qui("s_gelum", n.global_position, 4, 0.8); conta())
	G.ui.obiettivo(tappe[i][2] + _conta())
func t_sigillo_radice() -> void: oggetto("sig", "sigillo", cima("altare_cerchio", 2.2), "Prendi il Sigillo della Radice", Color(0.4, 1.0, 0.55), func(): _sigillo("Sigillo della Radice"); avanti(), 2.0)
func t_ortica() -> void: incontro("ortica", Testi.ORTICA_1, avanti)
func t_ingredienti() -> void:
	tot = 6; var c := P("ninfee"); var rg := RandomNumberGenerator.new(); rg.seed = 11; var acqua := []; var terra := []
	for z in 900:
		var p := c.lerp(P("strega"), rg.randf() * 0.7) + Vector3(rg.randf_range(-110, 110), 0, rg.randf_range(-110, 110)); var h: float = G.alt(p.x, p.z)
		if h < -0.55 and acqua.size() < 3 and acqua.all(func(q): return q.distance_to(p) > 26.0): acqua.append(Vector3(p.x, 0.05, p.z))
		if h > 0.7 and h < 3.5 and terra.size() < 3 and terra.all(func(q): return q.distance_to(p) > 26.0) and p.distance_to(P("strega")) > 25.0: terra.append(Vector3(p.x, h, p.z))
	for z in acqua.size(): _raccolta("ninfa%d" % z, acqua[z], true)
	for z in terra.size(): _raccolta("luna%d" % z, terra[z], false)
	tot = acqua.size() + terra.size(); G.ui.obiettivo(tappe[i][2] + _conta()); G.ui.suggerisci("Gelum sull'acqua crea lastre di ghiaccio su cui camminare", 8.0)
func _raccolta(id: String, p: Vector3, nin: bool) -> void:
	var n := Node3D.new(); roba.add_child(n); n.global_position = p; _punti.append(n); var c := Color(1.0, 0.6, 0.85) if nin else Color(0.6, 0.8, 1.0)
	if nin: n.add_child(_ninfea())
	else: var m := Mats.scena("natura/fungo"); n.add_child(m); m.scale = Vector3.ONE * 2.6
	Fx.magia_aria(n, c, 0.6, 16); Fx.colonna(n, Color(c, 0.35), 14.0, 0.35); G.luoghi.luce(n, Vector3(0, 0.6, 0), c, 1.4, 6.0, true)
	G.gioco.interagibile(id, n, 3.2, "Raccogli la ninfea" if nin else "Raccogli il fungo lunare", _raccogli.bind(id, n, p, nin))
func _raccogli(id: String, n: Node3D, p: Vector3, nin: bool) -> void:
	G.gioco.togli_interagibile(id); _punti.erase(n); n.queue_free(); conta()
	if not nin and randf() < 0.7: onda_nemici(["ragno"], p, 7.0)
func _ninfea() -> Node3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := Node3D.new()
	for l in 3:
		for k in 8:
			var a := k * TAU / 8 + l * 0.4; var r := 0.42 - l * 0.10; var h := 0.10 + l * 0.12; var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-sin(a), 0, cos(a)) * 0.11
			for v in [Vector3(0, 0.06, 0), d * r * 0.55 + s + Vector3(0, h * 0.6, 0), d * r + Vector3(0, h + 0.05, 0), Vector3(0, 0.06, 0), d * r + Vector3(0, h + 0.05, 0), d * r * 0.55 - s + Vector3(0, h * 0.6, 0)]: st.add_vertex(v)
	st.generate_normals(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Mats.piatto(Color(1.0, 0.72, 0.86), "", 0.5, 0.0, 0.35); (m.material_override as ShaderMaterial).shader = Mats.sh("piatto"); n.add_child(m); m.scale = Vector3.ONE * 1.3
	var c := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.75; cy.bottom_radius = 0.7; cy.height = 0.03; c.mesh = cy; c.material_override = Mats.piatto(Color(0.18, 0.42, 0.16), "", 0.4); n.add_child(c); return n
func t_pozione() -> void:
	var n: Node3D = G.luoghi.nodi.calderone; _punti = [n]; G.magia.bersaglio("cald", "ignis", n.global_position + Vector3(0, 0.6, 0), 1.7, _bolle.bind(n))
func _bolle(n: Node3D) -> void:
	Fx.scoppio(roba, n.global_position + Vector3.UP * 1.4, Color(0.4, 1.0, 0.55), 1.8); G.suono.fai("s_nexus", -2, 0.7); _punti = [npc.ortica]
	await get_tree().create_timer(1.0).timeout
	G.ui.dialogo(npc.ortica, Testi.ORTICA_2, _bevi)
func _bevi() -> void: G.gioco.visione(Testi.VISIONE, func(): pagina("fulgur", npc.ortica.global_position + Vector3(-2.4, 1.3, 1.2)))
func t_monaco() -> void: incontro("monaco", Testi.MONACO_1, avanti)
func t_drago() -> void:
	tot = 3; G.cielo.nebbia_mira = 0.35; var c := P("drago"); var dr = G.nemici.crea("drago", c + Vector3(0, 0, -8), "tappa"); dr.invulnerabile = true; dr.fase = "attesa"; dr._tf = 3.0; G.suono.fai("s_ruggito", 0); G.pg.scossa = 0.6
	for k in 3:
		var a := k * TAU / 3 + 0.5; var p := c + Vector3(cos(a), 0, sin(a)) * 25.0; p.y = G.alt(p.x, p.z); var n := Node3D.new(); roba.add_child(n); n.global_position = p; var m := Mats.scena("oggetti/cristallo1"); n.add_child(m); m.scale = Vector3(4.4, 5.2, 4.4); var mt := Mats.piatto(Color(0.05, 0.02, 0.09), "", 0.08, 0.3, 1.0); for q in m.find_children("*", "MeshInstance3D", true, false): q.material_override = mt
		Fx.magia_aria(n, Color(0.5, 0.2, 1.0), 2.4, 40); Fx.colonna(n, Color(0.45, 0.2, 1.0, 0.5), 30.0, 0.8); G.luoghi.luce(n, Vector3(0, 2.5, 0), Color(0.5, 0.25, 1.0), 3.0, 12.0, true); _punti.append(n)
		G.magia.bersaglio("cr%d" % k, "fulgur", p + Vector3(0, 2.4, 0), 2.8, func(): _punti.erase(n); G.suono.qui("s_gelum", p, 8, 0.5, 25); Fx.scoppio(G.luoghi, p + Vector3.UP * 2.5, Color(0.6, 0.3, 1.0), 3.0); n.queue_free(); G.suono.fai("s_ruggito", -2, 1.1); conta())
	G.ui.obiettivo(tappe[i][2] + _conta())
	if not _rip: await Scene.drago(dr)
func t_cura() -> void:
	var dr = null
	for e in G.nemici.vivi: if is_instance_valid(e) and e.tipo == "drago": dr = e
	if dr == null: dr = G.nemici.crea("drago", P("drago") + Vector3(0, 0, -8), "cura")
	dr.fase = "resa"; dr.invulnerabile = true; _punti = [dr]
	var l := Fx.magia_aria(dr, Color(0.5, 0.2, 1.0), 3.0, 60); l.position.y = 2.0
	G.magia.bersaglio("cuore", "lux", dr, 5.0, _guarisci.bind(dr))
func _guarisci(dr: Node3D) -> void:
	_punti.clear(); G.magia.onda(dr.global_position + Vector3.UP * 2, Color(1.0, 0.9, 0.6), 26.0); Fx.scoppio(G.luoghi, dr.global_position + Vector3.UP * 3, Color(1.0, 0.85, 0.5), 4.0); G.suono.fai("s_ruggito", -2, 1.25); G.suono.combatti = 0.0; dr.anima("ruggito", 0.9, true); G.cielo.nebbia_mira = 0.0
	await get_tree().create_timer(2.6).timeout
	G.ui.dialogo(null, Testi.DRAGO, func():
		var q: Vector3 = dr.global_position if is_instance_valid(dr) else P("drago")
		if is_instance_valid(dr) and G.regia.si_puo(): dr.visible = false
		await Scene.volo_cenerina(q); _sigillo("Sigillo della Vetta"); _drago_amico(); avanti())
func _drago_amico() -> void:
	if G.luoghi.nodi.has("amica"): return
	G.nemici.svuota("cura")
	var m := Mats.scena("creature/drago"); G.luoghi.add_child(m); G.luoghi.nodi["amica"] = m; m.scale = Vector3.ONE * 3.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; a.get_animation("vola").loop_mode = Animation.LOOP_LINEAR; a.play("vola"); var c := P("brinalba"); var tw := m.create_tween().set_loops(); tw.tween_method(func(t): m.global_position = Vector3(c.x + cos(t) * 330.0, 330.0 + sin(t * 3.0) * 25.0, c.z + sin(t) * 300.0); m.rotation = Vector3(0, -t, -0.25), 0.0, TAU, 70.0)
func t_cancello() -> void:
	var n: Node3D = G.luoghi.nodi.cancello; _punti = [n]; G.gioco.interagibile("canc", n, 7.0, "Posa i tre Sigilli", _posa_sigilli.bind(n), 1.5)
func _posa_sigilli(n: Node3D) -> void:
	G.gioco.togli_interagibile("canc"); _punti.clear()
	for k in 3:
		var s := Mats.scena("oggetti/sigillo"); n.add_child(s); s.scale = Vector3.ONE * 1.9; var a := deg_to_rad([130, 90, 50][k]); var fi := Vector3(4.1 * cos(a), 5 + 4.1 * sin(a), 0.85); s.position = n.to_local(G.pg.punta()); s.rotation_degrees.x = 90; var tw := s.create_tween(); tw.tween_interval(k * 0.7); tw.tween_property(s, "position", fi, 1.0).set_trans(Tween.TRANS_CUBIC); tw.tween_callback(_sigillo_posato.bind(n, fi, k))
	await get_tree().create_timer(3.6).timeout
	var g: Node3D = G.luoghi.nodi.grata; G.suono.fai("s_pietra", 2, 0.7); G.pg.scossa = 0.5; var t := g.create_tween(); t.tween_property(g, "position:y", g.position.y + 8.4, 3.0).set_trans(Tween.TRANS_SINE); t.tween_callback(avanti)
func _sigillo_posato(n: Node3D, fi: Vector3, k: int) -> void: G.suono.fai("s_campanile", -4, 0.9 + k * 0.2); Fx.scoppio(n, fi, [Color(1, 0.8, 0.3), Color(0.4, 1, 0.5), Color(1, 0.45, 0.25)][k], 1.2)
func t_ponte() -> void:
	var g: Vector3 = G.luoghi.nodi.cancello.global_position; var d := (P("astralba") - P("cancello")); d.y = 0; d = d.normalized(); var p := g + d * 34.0; p.y = P("cancello").y - 4.0; _punti = [g + d * 9.0]; G.magia.bersaglio("ponte", "nexus", p, 16.0, _ricuci_ponte)
func _ricuci_ponte() -> void:
	_punti.clear(); G.suono.fai("s_nexus", 2, 0.6); G.pg.scossa = 0.6; var k := 0
	for s in G.luoghi.nodi.ponte.get_children(): var tw: Tween = s.create_tween(); tw.tween_interval(k * 0.32); tw.tween_property(s, "transform", s.get_meta("casa"), 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_callback(_segmento.bind(s)); k += 1
	await get_tree().create_timer(5.6).timeout
	avanti()
func _segmento(s: Node3D) -> void:
	G.suono.qui("s_pietra", s.global_position, 5, 0.9, 30); Fx.scoppio(G.luoghi, s.global_position, Color(1, 0.8, 0.3), 2.2)
	for b in s.find_children("*", "StaticBody3D", true, false): b.collision_layer = 1
	# chi stava proprio dove torna il ponte si ritrova sopra, non murato sotto
	var l: Vector3 = s.to_local(G.pg.global_position); if absf(l.x) < 4.5 and absf(l.z) < 6.0 and l.y < 0.4 and l.y > -7.0: G.pg.teletrasporta(s.to_global(Vector3(clampf(l.x, -2.0, 2.0), 0.35, l.z)), G.pg.yaw)
func t_eudora() -> void:
	incontro("eudora", Testi.EUDORA_1, avanti)
	if not _rip: Scene.castello()
func t_specchio() -> void:
	var s: Node3D = G.luoghi.nodi.specchio; _punti = [s]; G.gioco.interagibile("spec", s, 5.0, "Guarda nello Specchio", _domande, 2.6)
func _domande() -> void:
	G.gioco.togli_interagibile("spec"); _punti.clear(); _attiva_specchio(1.0); var pun := [0, 0, 0]; var r := []
	for d in Testi.SPECCHIO:
		r.append(d[0]); var sc := []
		for z in 3: sc.append([d[1][z], func(): pun[z] += 1])
		r.append({"scelte": sc})
	G.ui.dialogo(null, r, _responso.bind(pun))
func _responso(pun: Array) -> void:
	var m := 0
	for z in 3: if pun[z] > pun[m]: m = z
	G.ui.chiedi_nome(func(n: String): _casa(m, n))
func _attiva_specchio(v: float) -> void:
	for m in G.luoghi.nodi.specchio.find_children("*", "MeshInstance3D", true, false):
		for z in m.mesh.get_surface_count():
			var t = m.get_surface_override_material(z)
			if t is ShaderMaterial and t.shader.resource_path.contains("specchio"): t.set_shader_parameter("attivo", v)
func _casa(k: int, nome: String) -> void:
	G.dati.nome = nome; G.dati.casa = k; G.pg.braccia.vesti(); var c: Array = Testi.CASE[k]; G.magia.onda(cima("specchio", 2.5), c[1], 24.0); G.suono.fai("m_j_missione", -3); G.ui.titolo(c[0], c[2]); G.suono.forzato = "astralba"
	for q in 8: Fx.scoppio(G.luoghi, cima("specchio", 3.0) + Vector3(randf_range(-6, 6), randf_range(0, 5), randf_range(-3, 3)), c[1], 1.4)
	get_tree().create_timer(5.0).timeout.connect(func(): G.ui.dialogo(npc.eudora, Testi.eudora_2(nome, c[0]), avanti))
func t_finale() -> void:
	_attiva_specchio(0.3); var s: Node3D = G.luoghi.nodi.specchio; pagina("volatus", s.to_global(Vector3(0, 1.4, 3.4)), func(): G.suono.forzato = ""; G.gioco.finale())
func t_libero() -> void:
	G.gioco.prepara_gare()
	if G.dati.get("finito3", false): G.gioco.interagibile("specchio", cima("specchio", 1.6), 3.4, "Specchio delle Maree: rivivi un ricordo", func(): get_tree().paused = true; G.ui.mostra_diario(9))
