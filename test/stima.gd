extends Node
## Quanti triangoli si vedono da un punto, senza disegnare: conta i modelli dei luoghi col livello giusto per la distanza.   stima.tscn -- q=3 "nome=posto,x,y,z,gx,gy,gz" …
const G = preload("res://game/g.gd")
func _ready() -> void:
	get_viewport().disable_3d = true; var q := 3; var l := []
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p[0] == "q": q = int(p[1])
		elif p.size() == 2: l.append([p[0], p[1].split(",")])
	G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = q
	G.dati = {"tappa": "eudora", "mappa": "brumaria", "pos": [-250, 6, 1110], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 1, "sveglio2": true}; await g._carica_mappa("brumaria"); await g._entra(); g.applica_opzioni("*"); for i in 5: await get_tree().process_frame
	var ms := []
	for x: MeshInstance3D in G.luoghi.find_children("*", "MeshInstance3D", true, false):
		if not x.mesh is ArrayMesh: continue
		var tr := 0; for s in x.mesh.get_surface_count(): tr += maxi(x.mesh.surface_get_array_index_len(s), 0) / 3
		var p: Node = x; while p.get_parent() != G.luoghi: p = p.get_parent()
		ms.append([x, tr, ((p as Node3D).scene_file_path.get_file().get_basename() if (p as Node3D).scene_file_path != "" else "~" + String(x.name).rstrip("0123456789")), x.global_transform * x.get_aabb().get_center(), x.get_aabb().size.length() * 0.5 * x.global_basis.x.length()])
	for w in l:
		var v: PackedStringArray = w[1]; var P: Vector3 = G.luoghi.P[v[0]]; var o := Vector3(P.x + float(v[1]), 0, P.z + float(v[3])); o.y = G.alt(o.x, o.z) + float(v[2]); var t := Vector3(P.x + float(v[4]), 0, P.z + float(v[6])); t.y = G.alt(t.x, t.z) + float(v[5]); var av := (t - o).normalized()
		var vis := {}; var om := {}; var tv := 0; var to := 0; var nv := 0
		for e in ms:
			var x: MeshInstance3D = e[0]; var d: float = o.distance_to(e[3])
			if x.visibility_range_end > 0.0 and d > x.visibility_range_end or d < x.visibility_range_begin: continue
			var dr: Vector3 = e[3] - o; var dentro: bool = d < e[4] + 1.0 or acos(clampf(dr.normalized().dot(av), -1, 1)) < 0.86 + atan(e[4] / d)
			if x.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and dentro: tv += e[1]; nv += 1; vis[e[2]] = vis.get(e[2], 0) + e[1]
			if x.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and d < 230: to += e[1]; om[e[2]] = om.get(e[2], 0) + e[1]
		var f := func(di: Dictionary) -> String: var k := di.keys(); k.sort_custom(func(a, b): return di[a] > di[b]); return " ".join(k.slice(0, 14).map(func(x): return "%s:%dk" % [x, di[x] / 1000]))
		print("STIMA %-9s vista %5dk (%d pezzi) ombre %5dk\n   vista: %s\n   ombre: %s" % [w[0], tv / 1000, nv, to / 1000, f.call(vis), f.call(om)])
	get_tree().quit()
