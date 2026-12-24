extends Node
## Quanto pesa ogni gruppo di oggetti sullo schermo.  -- q=0 x=-250 z=1106
const G = preload("res://game/g.gd")
var opz := {"q": "0", "x": "-246", "z": "1103", "yaw": "0.4"}
func conta(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; print("%-22s tris %8d draw %5d" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
func senza(n: String, l: Array) -> void:
	for x in l: x.visible = false
	await conta("senza " + n)
	for x in l: x.visible = true
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = int(opz.q); var x := float(opz.x); var z := float(opz.z)
	G.dati = {"tappa": "olmo", "incantesimi": ["lux"], "mappa": "brumaria", "pos": [x, 6.5, z], "yaw": float(opz.yaw), "ora": 10.0}
	await g._carica_mappa("brumaria"); await g._entra(); g.applica_opzioni("qualita"); for i in 60: await get_tree().process_frame
	get_viewport().disable_3d = false; await conta("tutto"); G.cielo.luce.shadow_enabled = false; await conta("senza ombre"); G.cielo.luce.shadow_enabled = true
	var ed := []; var og := []; var al := []; var np := []
	for n in G.luoghi.get_children():
		if not n is Node3D: continue
		if n.has_method("piazza"): np.append(n)
		elif n.has_meta("casa") or String(n.scene_file_path).contains("edifici") or String(n.scene_file_path).contains("castello"): ed.append(n)
		elif String(n.scene_file_path).contains("alberi"): al.append(n)
		else: og.append(n)
	await senza("edifici (%d)" % ed.size(), ed); await senza("oggetti (%d)" % og.size(), og); await senza("alberi messi (%d)" % al.size(), al); await senza("persone (%d)" % np.size(), np)
	var er := []; for t in G.flora.tappeti: er.append_array(t.nodi)
	await senza("erba", er); await senza("tutta la flora", [G.flora]); await senza("terreno", [G.mondo]); await senza("mare", [G.mare]); await senza("fauna", [g.get_node("fauna")]); get_tree().quit()
