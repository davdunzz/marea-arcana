extends Node
## ritratti nel gioco vero: gente.tscn -- dir=/tmp/x mappa=brumaria tappa=libero ora=10 dist=1.7 [parla=1] id id id ...   (id@x,y,z:gx,gy,gz = camera libera: punto e mira relativi alla persona)
const G = preload("res://game/g.gd")
var opz := {"dir": "/tmp", "mappa": "brumaria", "ora": "10", "q": "2", "tappa": "libero", "dist": "1.7", "attesa": "70", "libro": "1"}
func _ready() -> void:
	var chi := []
	for a in OS.get_cmdline_user_args():
		if a.contains("="): opz[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else: chi.append(a)
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = int(opz.q)
	G.dati = {"tappa": opz.tappa, "incantesimi": ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"], "mappa": opz.mappa, "bacchetta": 1, "nome": "Davide", "ora": float(opz.ora), "cavallo": true, "sigilli": ["a", "b", "c"], "libro": int(opz.libro), "casa": 1, "monete": 50}
	if opz.has("dati"): G.dati.merge(JSON.parse_string(opz.dati), true)
	await g._carica_mappa(opz.mappa); var p: Vector3 = G.luoghi.P["portolume" if opz.mappa == "brumaria" else "inizio"]; G.dati.pos = [p.x, G.alt(p.x, p.z), p.z]; await g._entra(); g.applica_opzioni("qualita"); G.cielo.scorre = false; G.cielo.ora = float(opz.ora); G.nemici.liberi = false
	if chi.is_empty(): print("npc: ", G.storia.npc.keys()); get_tree().quit(); return
	var k := 0
	for c in chi:
		var id: String = c.get_slice("@", 0); var n: Node3D = G.storia.npc.get(id); if n == null: print("manca ", id); continue
		var f := Vector3(sin(n._yaw0), 0, cos(n._yaw0)); var o := n.global_position + f * float(opz.dist); var m := n.global_position + Vector3(0, 1.5 * n.scala, 0); if c.contains("@"): var q: PackedStringArray = c.get_slice("@", 1).split(":"); var a: PackedStringArray = q[0].split(","); var b: PackedStringArray = q[1].split(","); o = n.global_position + Vector3(float(a[0]), float(a[1]), float(a[2])); m = n.global_position + Vector3(float(b[0]), float(b[1]), float(b[2]))
		g._posa(o + Vector3(0, 0.3, 0), 0.0); G.pg.fermo = true; G.pg.set_physics_process(false); G.pg.global_position = Vector3(o.x, maxf(o.y, G.alt(o.x, o.z)), o.z); G.pg.reset_physics_interpolation(); var d := (m - G.pg.global_position - Vector3(0, 1.62, 0)).normalized(); G.pg.yaw = atan2(-d.x, -d.z); G.pg.pitch = asin(d.y); G.pg._cam_y = G.pg.global_position.y + 1.62
		for i in int(opz.attesa): await get_tree().process_frame
		if opz.has("parla"): n.battuta(opz.parla); n.parla_t = 9.0
		get_viewport().disable_3d = false; G.ui.hud.visible = opz.has("hud")
		for i in 14: if opz.has("parla") and i % 3 == 0: n.lettera("aeiou"[(i / 3) % 5]) ; await get_tree().process_frame
		await RenderingServer.frame_post_draw; k += 1; var nf := "%s/%02d_%s.jpg" % [opz.dir, k, id]; get_viewport().get_texture().get_image().save_jpg(nf, 0.92); print(nf, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); get_viewport().disable_3d = true
	OS.kill(OS.get_process_id())
