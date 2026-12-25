extends Node
## la luce torna subito quando si esce dalla scuola?
const G = preload("res://game/g.gd")
func _ready() -> void:
	G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g)
	G.dati = {"tappa": "libero", "finito3": true, "incantesimi": ["lux"], "mappa": "brumaria", "pos": [0, 100, 0], "bacchetta": 1, "nome": "Davide", "casa": 1, "ora": 21.0, "cavallo": true, "sigilli": ["a", "b", "c"], "libro": 2, "punti": [180, 260, 90], "stanze": ["scale"], "visti": ["Astralba"]}
	get_viewport().disable_3d = true; await g._carica_mappa("brumaria"); var c: Node3D = G.luoghi.nodi.castello; var p := c.to_global(Vector3(20, 0.4, 33)); G.dati.pos = [p.x, p.y, p.z]; await g._entra(); g.applica_opzioni("qualita"); G.cielo.scorre = false; G.cielo.ora = 21.0; get_viewport().disable_3d = false; c = G.luoghi.nodi.castello
	var y: float = atan2(-(c.to_global(Vector3(35, 2, 25.6)) - p).x, -(c.to_global(Vector3(35, 2, 25.6)) - p).z); G.pg.yaw = y
	var f := func(n: String): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/p3/%s.jpg" % n, 0.9)
	for i in 90: await get_tree().process_frame
	await f.call("a_fuori90"); G.scuola.metti_dentro("scale", Vector3(0, 0, 9), 0.0); for i in 60: await get_tree().process_frame
	await f.call("b_dentro"); G.scuola.metti_fuori(p, y); await get_tree().process_frame; await f.call("c_fuori1"); for i in 6: await get_tree().process_frame
	await f.call("d_fuori7"); for i in 60: await get_tree().process_frame
	await f.call("e_fuori70"); get_tree().quit()
