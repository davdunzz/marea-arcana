extends Node
## Pianta dei luoghi: pianta.tscn -- mappa file.json x0 x1 z0 z1 : tutto cio' che sta in un riquadro, con ingombro, persone e punti delle missioni
const G = preload("res://game/g.gd")
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g)
	G.dati = {"tappa": "libero", "finito3": true, "incantesimi": ["lux"], "mappa": a[0], "pos": [0, 100, 0], "bacchetta": 1, "nome": "Davide", "ora": 10.0}
	await g._carica_mappa(a[0]); await g._entra()
	for i in 40: await get_tree().process_frame
	var o := []; var r := Rect2(float(a[2]), float(a[4]), float(a[3]) - float(a[2]), float(a[5]) - float(a[4]))
	for n in G.luoghi.find_children("*", "Node3D", true, false):
		if n.scene_file_path == "" or not r.has_point(Vector2(n.global_position.x, n.global_position.z)): continue
		var b := AABB(); var primo := true
		for m in n.find_children("*", "MeshInstance3D", true, false): var q: AABB = m.global_transform * m.get_aabb(); b = q if primo else b.merge(q); primo = false
		o.append({"f": n.scene_file_path.get_file().trim_suffix(".glb"), "x": n.global_position.x, "y": n.global_position.y, "z": n.global_position.z, "g": rad_to_deg(n.global_rotation.y), "b": [b.position.x, b.position.z, b.end.x, b.end.z, b.end.y - b.position.y], "n": String(n.name)})
	var p := []
	for n in g.find_children("*", "Node3D", true, false):
		var s: Script = n.get_script(); if s and s.resource_path.ends_with("npc.gd") and r.has_point(Vector2(n.global_position.x, n.global_position.z)): p.append({"x": n.global_position.x, "z": n.global_position.z, "n": String(n.get("id")), "o": str(n.get("orari") if n.get("orari") != null else "")})
	for q in g.interagibili if "interagibili" in g else []: var w: Vector3 = q.n.global_position if q is Dictionary and q.has("n") and is_instance_valid(q.n) else Vector3.INF; if w != Vector3.INF and r.has_point(Vector2(w.x, w.z)): p.append({"x": w.x, "z": w.z, "n": "!" + str(q.get("et", "")), "o": ""})
	var f := FileAccess.open(a[1], FileAccess.WRITE); f.store_string(JSON.stringify({"cose": o, "gente": p, "luoghi": {}})); f.close(); print("pianta ", o.size(), " cose, ", p.size(), " persone"); OS.kill(OS.get_process_id())
