extends Node
## cammina davvero su ogni tratto del grafo della scuola, avanti e indietro, poi vaga a caso in ogni stanza: camminate.tscn -- [caso=40]
const G = preload("res://game/g.gd")
var opz := {"caso": "30", "seme": "1"}
var t := 0.0
var problemi := 0
func male(s: String) -> void: problemi += 1; print("PROBLEMA: ", s)
func L() -> Vector3: return G.scuola.to_local(G.pg.global_position)
func passo() -> void: await get_tree().physics_frame; t += 1.0 / 60.0
func cammina(q: Vector3, sec: float) -> bool:
	while G.scuola._transito: await passo()
	var f := t + sec; var pr := L(); var tp := t
	while t < f:
		if G.scuola.dentro == "" or G.scuola._transito: G.pg.auto_mov = Vector2.ZERO; return false
		var l := L(); var v := q - l; v.y = 0
		if v.length() < 0.5: G.pg.auto_mov = Vector2.ZERO; return true
		var w: Vector3 = G.scuola.global_basis * v; G.pg.yaw = atan2(-w.x, -w.z); G.pg.pitch = 0.0; G.pg.auto_mov = Vector2(0, -1)
		if t - tp > 1.5:
			if l.distance_to(pr) < 0.25: G.pg.auto_salta = true
			pr = l; tp = t
		await passo()
	G.pg.auto_mov = Vector2.ZERO; return false
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.contains("="): var q := a.split("="); opz[q[0]] = q[1]
	seed(int(opz.seme)); get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true
	G.dati = {"tappa": "libero", "nome_isola": "Casa Storta", "nomi3": ["ancora", "dondola", "promessa", "vetriola", "altomare", "ultima"], "incantesimi": ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"], "mappa": "brumaria", "pos": [0, 100, 0], "bacchetta": 1, "nome": "Davide", "casa": 1, "ora": 12.0, "cavallo": true, "sigilli": ["a", "b", "c"], "libro": 3, "sveglio2": true, "sveglio3": true, "finito2": true, "finito3": true, "punti": [180, 260, 90], "muro142": true, "sezione_muta": true}
	await g._carica_mappa("brumaria"); var c: Node3D = G.luoghi.nodi.castello; var p := c.to_global(Vector3(0, 0.4, -20)); G.dati.pos = [p.x, p.y, p.z]; await g._entra()
	var S = G.scuola; S.giro_fermo = true
	for st in S.STANZE: if not st in ["cripta", "muto"]: if not S.stanze.has(st): S.monta(st)
	var n := 0
	for arco in ([] if opz.has("salta") else S.ARCHI):
		for verso in 2:
			var a: Vector3 = S.NODI[arco[verso]]; var b: Vector3 = S.NODI[arco[1 - verso]]; S.metti_dentro(S.stanza_di(a + Vector3.UP * 0.5), a, 0.0); for i in 12: await passo()
			if L().distance_to(a) > 0.9: male("al nodo %s non si sta: %s invece di %s" % [arco[verso], L().snapped(Vector3.ONE * 0.01), a])
			if not await cammina(b, 6.0 + a.distance_to(b) / 2.5): male("%s -> %s: fermo a %s verso %s" % [arco[verso], arco[1 - verso], L().snapped(Vector3.ONE * 0.01), b])
			elif absf(L().y - b.y) > 0.7: male("%s -> %s: quota %.2f invece di %.2f" % [arco[verso], arco[1 - verso], L().y, b.y])
			n += 1
	print("tratti percorsi: ", n, "  problemi: ", problemi)
	# le porte esterne: si esce, e subito dopo non si rientra da soli; poi si rientra camminando
	for id in S.USCITE:
		c = G.luoghi.nodi.castello; var u: Dictionary = S.USCITE[id]; var y := deg_to_rad(u.y); S.metti_dentro(S.stanza_di(u.p + Vector3.UP * 0.5), u.p - Vector3(sin(y), 0, cos(y)) * 2.2, 0.0); for i in 20: await passo()
		await cammina(u.p + Vector3(sin(y), 0, cos(y)) * 3.0, 6.0); for i in 60: await passo()
		if S.dentro != "": male("da %s non si esce: %s" % [id, L()]); continue
		var q0: Vector3 = G.pg.global_position; for i in 60: await passo()
		if S.dentro != "": male("%s: si rientra da soli" % id); continue
		print("uscita ", id, " -> ", c.to_local(q0).snapped(Vector3.ONE * 0.01), " a terra ", G.pg.is_on_floor())
		# fa quattro passi avanti e torna indietro
		var fw: Vector3 = Vector3(-sin(G.pg.yaw), 0, -cos(G.pg.yaw))
		for k in [1.0, -1.0]:
			G.pg.yaw = atan2(-fw.x * k, -fw.z * k); G.pg.auto_mov = Vector2(0, -1)
			for i in (60 if k > 0 else 200): await passo(); if S.dentro != "" or S._transito: break
			G.pg.auto_mov = Vector2.ZERO
		for i in 90: await passo()
		if S.dentro == "": male("%s: tornando indietro non si rientra, sono a %s" % [id, c.to_local(G.pg.global_position)])
	# a zonzo
	for st in S.STANZE:
		if st == "muto": continue
		var d: Dictionary = S.STANZE[st]; var partenza: Vector3 = Vector3(0, -58, -19) if st == "cripta" else Vector3.ZERO; var tr := []
		if st == "cripta": partenza = S.to_local(S.punto("cripta", "arrivo")) if S.dati.cripta.posti.has("arrivo") else partenza
		else: tr = S.NODI.keys().filter(func(k): return S.stanza_di(S.NODI[k] + Vector3.UP * 0.5) == st); partenza = S.NODI[tr[0]]
		S.metti_dentro(st, partenza, 0.0); S.giro_fermo = false; var cad := 0; var fine := t + float(opz.caso); var mira := 0.0; var fermo_da := t; var ul := L(); var visti := {}
		while t < fine:
			if t >= mira: mira = t + randf_range(0.8, 3.5); G.pg.yaw = randf() * TAU; G.pg.auto_corri = randf() < 0.5; G.pg.auto_salta = randf() < 0.4
			G.pg.auto_mov = Vector2(0, -1); if G.pg.fermo: await get_tree().process_frame
			await passo(); var l := L(); visti[Vector3i(l / 2.0)] = true
			if S.dentro == "" : S.metti_dentro(st, partenza, 0.0); continue
			var pav: float = S.pavimento(G.pg.global_position.x, G.pg.global_position.z) - S.global_position.y
			if l.y < pav - 1.0: cad += 1; if cad == 1: male("%s: sotto il pavimento a %s" % [st, l.snapped(Vector3.ONE * 0.01)]); S.metti_dentro(st, partenza, 0.0)
			if l.distance_to(ul) > 0.6: ul = l; fermo_da = t
			if t - fermo_da > 12.0: male("%s: incastrato a %s" % [st, l.snapped(Vector3.ONE * 0.01)]); S.metti_dentro(st, partenza, 0.0); fermo_da = t
		print("a zonzo in ", st, ": celle visitate ", visti.size(), " sotto il pavimento ", cad)
	print("FINE camminate, problemi: ", problemi); get_tree().quit(1 if problemi else 0)
