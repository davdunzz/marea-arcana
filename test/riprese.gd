extends Node
## salva e riprendi in ogni punto del Libro Secondo, da ogni stanza: la partita deve ripartire dov'era
const G = preload("res://game/g.gd")
var err := 0
func male(s: String) -> void: err += 1; print("PROBLEMA: ", s)
func ind(n: String) -> int:
	for i in G.storia.tappe.size(): if G.storia.tappe[i][0] == n: return i
	return -1
func _ready() -> void:
	G.prova = true; get_viewport().disable_3d = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true
	await g._carica_mappa("brumaria"); var a: Vector3 = G.luoghi.P.astralba; var n := 0
	for i in range(ind("risveglio2"), G.storia.tappe.size()):
		if i >= ind("brezza3") and G.storia.tappe[i][0] != "libero": continue      # il Libro Terzo ha la sua prova: riprese3
		var t: String = G.storia.tappe[i][0]; var st := [["scale", Vector3(6, 0, 5.6)], ["biblioteca", Vector3(-30.6, 7, 2.7)], ["", Vector3.ZERO]]
		if i > ind("scala142"): st.append(["cripta", Vector3(0.4, -60, -30)])
		if t in ["bracieri2", "porta", "aurelio", "ritorno2", "libero"]: st.append(["cripta", Vector3(0.3, -60, -122)])
		if t in ["aurelio", "ritorno2"]: st.append(["muto", Vector3(3, -200, 10)])
		for q in st:
			G.dati = {"tappa": t, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": "brumaria", "pos": [a.x, 92.6, a.z], "yaw": 0.3, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": n % 3, "monete": 20, "ora": 10.0, "cavallo": true, "libro": 2, "sveglio2": i > ind("risveglio2"), "sveglio3": i > ind("mattino2"), "punti": [150, 160, 155], "infusi": 2, "dentro": q[0], "pos_dentro": [q[1].x, q[1].y, q[1].z]}
			if t == "libero": G.dati.libro = 3; G.dati.finito3 = true; G.dati.nome_isola = "Prova"
			if i > ind("creature"): G.dati.volpe = "Brace"
			if i > ind("registro"): G.dati.sezione_muta = true
			if i > ind("scala142"): G.dati.muro142 = true
			if i > ind("salto"): G.dati.salto_fatto = true
			g.in_gioco = false; g._in = false; var f := FileAccess.open(g.SALVA, FileAccess.WRITE); f.store_string(JSON.stringify(G.dati)); f.close(); g.continua(); var k := 0
			while (not g.in_gioco or g._in or G.pg.fermo or G.scuola._transito) and k < 900: k += 1; await get_tree().physics_frame
			if k >= 900: male("%s in '%s': non riparte (in gioco %s, fermo %s, transito %s)" % [t, q[0], g.in_gioco, G.pg.fermo, G.scuola._transito]); G.pg.fermo = false; G.scuola._transito = false; continue
			for z in 40: await get_tree().physics_frame
			n += 1; var forzate := {"risveglio2": "comune", "mattino2": "comune", "aurelio": "muto", "ritorno2": "muto", "festa": ""}
			var atteso: String = forzate.get(t, q[0]); if G.storia.attuale() != t and not t in ["ritorno2", "festa"]: male("%s in '%s': la storia e' a %s" % [t, q[0], G.storia.attuale()])
			if G.scuola.dentro != atteso: male("%s in '%s': riparte in '%s'" % [t, q[0], G.scuola.dentro])
			elif q[0] == atteso and q[0] != "" and not t in forzate: var l: Vector3 = G.scuola.to_local(G.pg.global_position); if l.distance_to(q[1]) > 1.6: male("%s in '%s': riparte a %s invece di %s" % [t, q[0], l, q[1]])
			if G.scuola.dentro == "" and not G.mondo.visible: male("%s: fuori, ma il mondo e' nascosto" % t)
			var npc_fuori: Array = G.storia.npc.values().filter(func(x): return is_instance_valid(x) and x.stanza == "" and x.global_position.y > 400.0); if not npc_fuori.is_empty(): male("%s in '%s': abitanti del mondo a quota della scuola: %s" % [t, q[0], npc_fuori.map(func(x): return x.id)])
	print("RIPRESE: %d, problemi %d" % [n, err]); get_tree().quit(1 if err else 0)
