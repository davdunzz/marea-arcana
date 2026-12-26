extends Node
const G = preload("res://game/g.gd")
func _ready() -> void:
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g)
	G.dati = {"tappa": "libero", "finito3": true, "incantesimi": ["lux"], "mappa": "brumaria", "pos": [0, 100, 0], "bacchetta": 1, "nome": "Davide", "casa": 1, "ora": 12.0, "cavallo": true, "sigilli": ["a", "b", "c"], "libro": 2, "punti": [180, 260, 90]}
	await g._carica_mappa("brumaria"); var c: Node3D = G.luoghi.nodi.castello; var p := c.to_global(Vector3(0, 0.4, -20)); G.dati.pos = [p.x, p.y, p.z]; await g._entra()
	for st in [["scale", Vector3(-2.2, 0, 7.4)], ["biblioteca", Vector3(-24, 7, 1)], ["duelli", Vector3(18, 0, 0)]]:
		G.scuola.metti_dentro(st[0], st[1], 0.0); for i in 30: await get_tree().process_frame
		print(st[0], " luci registrate ", G.luoghi.luci.filter(func(l): return l.size() > 7).size(), " luoghi processa ", G.luoghi.is_processing(), " ", G.luoghi.can_process())
		for L in G.luoghi.attive: if L.visible: print("   ", G.scuola.to_local(L.global_position).snapped(Vector3.ONE * 0.1), " e ", snappedf(L.light_energy, 0.01), " r ", snappedf(L.omni_range, 0.1), " att ", L.omni_attenuation, " om ", L.shadow_enabled, " mask ", L.light_cull_mask, " dist ", snappedf(L.global_position.distance_to(G.pg.global_position), 0.1))
	OS.kill(OS.get_process_id())
