extends Node
## salva e riprendi in ogni punto del Libro Terzo: a terra, in mare, sott'acqua, a meta' di ogni isola
const G = preload("res://game/g.gd")
const Testi3 = preload("res://game/testi3.gd")
var err := 0
var n := 0
var g
func male(s: String) -> void: err += 1; print("PROBLEMA: ", s)
func ind(t: String) -> int:
	for i in G.storia.tappe.size(): if G.storia.tappe[i][0] == t: return i
	return -1
func prova(t: String, mappa: String, pos: Vector3, dove: String, extra := {}) -> void:
	var nm := {"tre_isole": 1, "sirene3": 4, "sotto3": 4, "registro3": 5, "bonaccia3": 5, "ultima3": 5, "muta3": 5, "nome3": 5, "festa3": 6, "libero": 6}
	G.dati = {"tappa": t, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": mappa, "pos": [pos.x, pos.y, pos.z], "yaw": 0.3, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": n % 3, "monete": 20, "ora": [10.0, 21.5, 6.2][n % 3], "libro": 3, "ponte3": 1, "sveglio2": true, "sveglio3": true, "volpe": "Brace", "sezione_muta": true, "muro142": true, "salto_fatto": true, "finito": true, "finito2": true, "polena": n % 3, "nomi3": ["ancora", "dondola", "promessa", "vetriola", "altomare", "ultima"].slice(0, nm.get(t, 0)), "bolla": ind(t) > ind("sirene3"), "infusi": 2}
	if nm.get(t, 0) == 6: G.dati.nome_isola = "Prova"
	G.dati.merge(extra, true); g.in_gioco = false; g._in = false; var f := FileAccess.open(g.SALVA, FileAccess.WRITE); f.store_string(JSON.stringify(G.dati)); f.close(); g.continua(); var k := 0
	while (not g.in_gioco or g._in or G.pg.fermo) and k < 1500: k += 1; await get_tree().physics_frame
	n += 1; var che := "%s · %s" % [t, dove]
	if k >= 1500: male("%s: non riparte (in gioco %s, fermo %s, dialogo %s)" % [che, g.in_gioco, G.pg.fermo, not G.ui.dial.is_empty()]); G.pg.fermo = false; return
	for z in 50: await get_tree().physics_frame
	if G.mondo.nome != mappa: male("%s: mappa %s" % [che, G.mondo.nome])
	if ind(G.storia.attuale()) < ind(t): male("%s: la storia torna a %s" % [che, G.storia.attuale()])
	var p: Vector3 = G.pg.global_position; if not p.is_finite() or (G.pg.modo == "piedi" and p.y < G.alt(p.x, p.z) - 1.0): male("%s: sotto terra a %s" % [che, p])
	if mappa == "arcipelago" and G.isole == null: male(che + ": isole non costruite")
	if not t in ["nome3", "festa3", "muta3"] and Vector2(p.x - pos.x, p.z - pos.z).length() > 40.0: male("%s: riparte a %.0f m da dov'era" % [che, Vector2(p.x - pos.x, p.z - pos.z).length()])
	if G.gioco.get_node("fauna").get_child_count() == 0: male(che + ": senza animali")
func _ready() -> void:
	G.prova = true; get_viewport().disable_3d = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true
	await g._carica_mappa("brumaria"); var a: Vector3 = G.luoghi.P.portolume
	for t in ["brezza3", "scafo3", "salpa3", "libero"]: await prova(t, "brumaria", a + Vector3(4, 1, 12), "Portolume")
	var P := {}; var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/arcipelago/mappa.json")); for k in d.luoghi: P[k] = Vector3(d.luoghi[k][0], d.luoghi[k][2], d.luoghi[k][1])
	var posti := {"piazza": P.piazza + Vector3(5, 1, 9), "tartaruga": P.tartaruga + Vector3(4, 1, 6), "relitto": P.relitto + Vector3(-12, 1, 6), "in mare": Vector3(60, 0.2, 220), "sul fondo": P.sommersa + Vector3(20, 1.0, 10), "ultima": P.casa + Vector3(9, 1, 9), "sirene": P.sirene + Vector3(6, 1, 12)}
	var tt: Array = G.storia.tappe.map(func(q): return q[0]); var i0 := tt.find("luce3")
	for i in range(i0, tt.size()):
		if tt[i] in ["libero"] and i < tt.size() - 1: continue
		for w in posti: await prova(tt[i], "arcipelago", posti[w], w)
	# a meta' di ogni isola
	for id in Testi3.ISOLE:
		for k in Testi3.ISOLE[id].passi.size():
			await prova("tre_isole", "arcipelago", posti[{"dondola": "tartaruga", "promessa": "relitto", "vetriola": "piazza"}[id]], "%s, passo %d" % [id, k], {"inc": {id: k}, "inc_scelto": id})
			if G.incarichi.stato(id) < k: male("%s: il passo %d torna a %d" % [id, k, G.incarichi.stato(id)])
	print("RIPRESE3: %d, problemi %d" % [n, err]); get_tree().quit(1 if err else 0)
