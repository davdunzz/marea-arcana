extends Node
## foto della scuola dentro il gioco vero: scuola.tscn -- dir=/tmp/x ora=20 q=2 tappa=libero  biblioteca:x,y,z:gx,gy,gz ...   (fuori:... = coordinate del castello)
const G = preload("res://game/g.gd")
var opz := {"dir": "/tmp", "ora": "20", "q": "2", "tappa": "libero", "casa": "1", "attesa": "0"}
func _ready() -> void:
	var foto := []
	for a in OS.get_cmdline_user_args():
		if a.contains("="): var q := a.split("="); opz[q[0]] = q[1]
		elif a.contains(":"): foto.append(a.split(":"))
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = opz.has("avanza"); G.opz.qualita = int(opz.q)
	G.dati = {"tappa": opz.tappa, "incantesimi": ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"], "mappa": "brumaria", "pos": [0, 100, 0], "bacchetta": 1, "nome": "Davide", "casa": int(opz.casa), "ora": float(opz.ora), "cavallo": true, "sigilli": ["a", "b", "c"], "libro": 2, "punti": [180, 260, 90], "stanze": ["scale", "biblioteca", "pozioni", "duelli", "comune", "studio", "cripta", "muto"]}
	if opz.has("dati"): G.dati.merge(JSON.parse_string(opz.dati), true)
	await g._carica_mappa("brumaria"); var c: Node3D = G.luoghi.nodi.castello; var p := c.to_global(Vector3(0, 0.4, -20)); G.dati.pos = [p.x, p.y, p.z]; await g._entra(); g.applica_opzioni("qualita"); G.cielo.scorre = false; G.cielo.ora = float(opz.ora); c = G.luoghi.nodi.castello
	if opz.has("trucco"): G.scuola.apri_muro(true); G.scuola.apri_griglia()
	var k := 0
	for f in foto:
		var a: PackedStringArray = f[1].split(","); var b: PackedStringArray = f[2].split(","); var o := Vector3(float(a[0]), float(a[1]), float(a[2])); var m := Vector3(float(b[0]), float(b[1]), float(b[2])); var base: Node3D = c
		if f[0] != "fuori": base = G.scuola; G.scuola.metti_dentro(f[0], o, 0.0)
		elif G.in_scuola(): G.scuola.metti_fuori(c.to_global(o), 0.0)
		else: g._posa(c.to_global(o), 0.0)
		for i in int(float(opz.attesa) * 60) + 20: await get_tree().process_frame
		G.pg.set_physics_process(false); var w := base.to_global(o); G.pg.global_position = w; G.pg.reset_physics_interpolation(); var d := (base.to_global(m) - w - Vector3(0, 1.62, 0)).normalized(); G.pg.yaw = atan2(-d.x, -d.z); G.pg.pitch = asin(d.y); G.pg._cam_y = w.y + 1.62; g._segui_cam(w)
		if G.in_scuola(): G.scuola._aggiorna_stanza(true)
		get_viewport().disable_3d = false
		for i in (4 if not opz.has("regime") else 16): await get_tree().process_frame
		if opz.has("schermo"):
			G.dati.merge({"stanze": ["scale", "biblioteca", "comune", "pozioni"], "voti": {"Pozioni": 3, "Duelli": 1, "Volo": 2}, "figurine": [0, 3, 10, 11], "circolo": 2, "rane": 3, "volpe": "Biscotto", "muro142": true}, true)
			match opz.schermo:
				"mappa": G.ui.mostra_mappa()
				"diario": G.ui.mostra_diario(1)
				"comandi": G.ui.comandi("pausa")
			for i in 30: await get_tree().process_frame
		if opz.has("regime"):
			var vp := get_viewport().get_viewport_rid(); var mis := func(n: String):
				for z in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw; print("   ", n, "  vista: ", RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), " tri ", RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " draw   ombre: ", RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), " tri ", RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " draw")
			await mis.call("tutto"); G.scuola._agg = 1e9
			for ab in G.scuola.abitanti: ab.visible = false
			await mis.call("senza persone"); for x in G.scuola.stanze.values(): if x.has_meta("mesh"): for y in x.get_meta("mesh"): y.visible = false
			await mis.call("senza stanze"); for x in G.scuola.stanze.values(): x.visible = false
			await mis.call("senza porte e arredi"); G.scuola.visible = false; await mis.call("senza scuola")
			G.scuola._agg = 0.0; G.scuola.visible = true
			for x in G.scuola.stanze.values(): if x.has_meta("mesh"): for y in x.get_meta("mesh"): y.visible = true
			G.scuola._aggiorna_stanza(true)
		if opz.has("pulita"): G.ui.hud.visible = false; G.pg.braccia.visible = false; await get_tree().process_frame
		await RenderingServer.frame_post_draw; k += 1; var n := "%s/%02d_%s.jpg" % [opz.dir, k, f[0]]; get_viewport().get_texture().get_image().save_jpg(n, 0.9); print(n, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); get_viewport().disable_3d = true; G.pg.set_physics_process(true)
	get_tree().quit()
