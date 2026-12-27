extends Node
## Rilievo del mondo costruito: che cosa c'e', dove, quanto e' grande. Serve a chi disegna i paesi.   rilievo.tscn -- uscita.json [tappa=libero]
const G = preload("res://game/g.gd")
func _v(p: Vector3) -> Array: return [snappedf(p.x, 0.01), snappedf(p.z, 0.01), snappedf(p.y, 0.01)]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var tappa := "libero"; for x in a: if x.begins_with("tappa="): tappa = x.get_slice("=", 1)
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true
	G.dati = {"tappa": tappa, "nome_isola": "Casa Storta", "incantesimi": ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"], "mappa": "brumaria", "pos": [-250, 8, 1105], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 1, "libro": 3, "sveglio2": true, "sveglio3": true, "finito": true, "finito2": true, "finito3": true, "visti": ["Portolume"], "punti": [150, 160, 155], "vita_max": 120.0, "mana_max": 160.0}
	await g._carica_mappa("brumaria"); await g._entra(); for i in 90: await get_tree().physics_frame
	var o := {"cose": [], "gente": [], "tesori": [], "inter": [], "luoghi": {}, "bestie": []}
	for n in G.luoghi.get_children():
		if not n is Node3D or n is Light3D or n is StaticBody3D: continue
		var b: AABB = G.luoghi._ingombro(n) if n.find_children("*", "MeshInstance3D", true, false).size() > 0 else AABB(); var c: Vector3 = n.global_transform * b.get_center()
		o.cose.append({"n": String(n.name).rstrip("0123456789@") if String(n.name).begins_with("@") else String(n.name), "f": n.scene_file_path.get_file(), "p": _v(n.global_position), "c": _v(c), "g": snappedf(rad_to_deg(n.global_rotation.y), 0.1), "m": [snappedf(b.size.x * n.scale.x, 0.01), snappedf(b.size.z * n.scale.z, 0.01), snappedf(b.size.y * n.scale.y, 0.01)], "casa": n.has_meta("casa")})
	for id in G.storia.npc:
		var n = G.storia.npc[id]; if not is_instance_valid(n): continue
		var gi := []; for q in n.giro: gi.append(_v(q))
		var tu := []; for q in n.turni: tu.append(_v(q[2])); if q.size() > 6: for z in q[6]: tu.append(_v(z))
		o.gente.append({"id": id, "nome": n.nome, "p": _v(n.global_position), "giro": gi, "turni": tu})
	for t in g.tesori: o.tesori.append({"t": t.t, "p": _v(t.pos)})
	for x in g.inter: if x.n is Vector3 or is_instance_valid(x.n): o.inter.append({"id": x.id, "p": _v(g._pi(x)), "r": x.r})
	for k in G.luoghi.P: o.luoghi[k] = _v(G.luoghi.P[k])
	var fa = g.get("fauna"); if fa == null: for n in g.get_children(): if n.get_script() and String(n.get_script().resource_path).ends_with("fauna.gd"): fa = n
	if fa: for b in fa.bestie: if b.has("n") and is_instance_valid(b.n): o.bestie.append({"p": _v(b.n.global_position), "t": String(b.n.name)})
	var f := FileAccess.open(a[0], FileAccess.WRITE); f.store_string(JSON.stringify(o)); f.close(); print("rilievo: cose %d gente %d tesori %d inter %d bestie %d" % [o.cose.size(), o.gente.size(), o.tesori.size(), o.inter.size(), o.bestie.size()]); get_tree().quit()
