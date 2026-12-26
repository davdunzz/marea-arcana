extends Node
## quali texture e modelli restano fuori dopo aver caricato tutte le mappe: usati.tscn
const G = preload("res://game/g.gd"); const Mats = preload("res://game/mats.gd")
func _ready() -> void:
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); var visti := {}
	G.dati = {"tappa": "libero", "libro": 3, "finito": true, "finito2": true, "finito3": true, "incantesimi": ["lux"], "mappa": "isola", "pos": [0, 100, 0], "bacchetta": 1, "nome": "Davide", "ora": 10.0, "casa": 1}
	for m in ["isola", "brumaria", "arcipelago"]:
		G.dati.mappa = m; await g._carica_mappa(m); await g._entra()
		for i in 60: await get_tree().process_frame
		for d in ["tex", "hd"]:
			for f in DirAccess.get_files_at("res://assets/" + d): var p := "res://assets/%s/%s" % [d, f.trim_suffix(".import")]; if ResourceLoader.has_cached(p): visti[p] = true
	for id in load("res://game/persone.gd").dati(): var n: Node3D = load("res://game/persone.gd").crea(id); add_child(n)
	for d in ["tex", "hd"]:
		var l := {}
		for f in DirAccess.get_files_at("res://assets/" + d): var p := "res://assets/%s/%s" % [d, f.trim_suffix(".import")]; if not visti.has(p) and not ResourceLoader.has_cached(p): l[f.trim_suffix(".import")] = true
		print("MAI ", d, " ", " ".join(l.keys()))
	OS.kill(OS.get_process_id())
