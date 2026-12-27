extends Node
## Foto da punti precisi.  -- dir=/tmp/p ora=11 "nome=nodo,x,y,z,gx,gy,gz"   (nodo: di luoghi.nodi con @, oppure luogo; y relativa al suolo se luogo)
const G = preload("res://game/g.gd")
var g: Node
func fr(n: int) -> void: for i in n: await get_tree().physics_frame
func _mano(opz: Dictionary) -> void:
	## mano=1 legno=3 veste=2 magia=1 pelle=4 nuda=1 gesto=ignis,0.12
	if not opz.has("mano"): return
	for k in ["veste", "legno", "magia", "pelle"]: if opz.has(k): load("res://game/mago.gd").metti(k, int(opz[k]))
	if opz.has("nuda"): G.dati.bacchetta = 0; G.pg.bacchetta(0)
	if opz.has("gesto"): var q: PackedStringArray = String(opz.gesto).split(","); G.pg.lancia_anim(q[0]); for i in int(float(q[1]) * 60.0): G.pg.braccia.aggiorna(1.0 / 60.0, {"giro": Vector2.ZERO, "vel": Vector3.ZERO, "passo": 0.0, "corsa": 0.0, "abbassa": 0.0, "tiene": false, "vento": 0.0, "bagna": 0.0})
	G.pg._agg_cam(0.0001); Engine.time_scale = 0.0001
func _ready() -> void:
	get_viewport().disable_3d = true; var opz := {"dir": "/tmp/p", "ora": "11", "mappa": "brumaria", "tappa": "eudora", "dopo": "40"}; var l := []
	for a in OS.get_cmdline_user_args():
		var q := a.split("="); if q.size() != 2: continue
		if q[1].count(",") >= 6: l.append([q[0], q[1].split(",")])
		else: opz[q[0]] = q[1]
	load("res://game/cielo.gd").nubi_q = int(opz.get("nubi", 1)); DirAccess.make_dir_recursive_absolute(opz.dir); G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; G.opz.qualita = 2
	G.dati = {"tappa": opz.tappa, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "pos": [-250, 6, 1110], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Davide", "casa": 1, "monete": 40, "ora": float(opz.ora), "cavallo": true, "sveglio2": true}
	if opz.mappa == "arcipelago": G.dati.libro = 3; G.dati.polena = 1; G.dati.nome_isola = "Casa Storta"; G.dati.nomi3 = Array(String(opz.get("nomi", "")).split(",", false)); var m0 := Vector3(-452, 3, -1120); G.dati.pos = [m0.x, m0.y, m0.z]; if G.dati.tappa == "eudora": G.dati.tappa = "luce3"
	await g._carica_mappa(opz.mappa); await g._entra(); G.nemici.liberi = false; g.applica_opzioni("*"); print("pronto ", Time.get_ticks_msec()); if opz.has("q"): G.opz.qualita = int(opz.q); g.applica_opzioni("qualita"); await fr(10)
	if opz.has("svelta"): var vp := get_viewport(); vp.msaa_3d = Viewport.MSAA_DISABLED; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; vp.scaling_3d_scale = float(opz.svelta); RenderingServer.directional_shadow_atlas_set_size(2048, true)
	await fr(30); G.ui.visible = false; G.pg.cam.cull_mask = 0x7FFFF
	for q in l:
		var v: PackedStringArray = q[1]; var o := Vector3(float(v[1]), float(v[2]), float(v[3])); var t := Vector3(float(v[4]), float(v[5]), float(v[6])); var a: Vector3; var b: Vector3
		if not (G.luoghi.nodi.has(v[0].substr(1)) if v[0].begins_with("@") else G.luoghi.P.has(v[0])): print("foto ERRORE posto sconosciuto ", v[0], " tra ", G.luoghi.P.keys(), G.luoghi.nodi.keys()); continue
		if v[0].begins_with("@"): var n: Node3D = G.luoghi.nodi[v[0].substr(1)]; a = n.to_global(o); b = n.to_global(t)
		else: var p: Vector3 = G.luoghi.P[v[0]]; a = Vector3(p.x + o.x, maxf(G.alt(p.x + o.x, p.z + o.z), 0.0) + o.y, p.z + o.z); b = Vector3(p.x + t.x, maxf(G.alt(p.x + t.x, p.z + t.z), 0.0) + t.y, p.z + t.z)
		Engine.time_scale = 1.0; G.pg.teletrasporta(a - Vector3(0, 1.62, 0), 0.0); G.mondo.aggiorna(a, true); G.flora.aggiorna(a, true); await fr(int(opz.dopo)); G.cielo.ora = float(opz.ora); G.cielo._agg = 0
		G.pg.teletrasporta(a - Vector3(0, 1.62, 0), 0.0); var d := b - a; G.pg.yaw = atan2(-d.x, -d.z); G.pg.pitch = atan2(d.y, Vector2(d.x, d.z).length()); G.pg.set_physics_process(false); G.pg.velocity = Vector3.ZERO; G.pg.fermo = not opz.has("mano"); G.pg._abbassa = 1.0 if G.pg.fermo else 0.0; G.pg.braccia.visible = false; G.ui.visible = opz.has("hud"); G.ui.hud.visible = opz.has("hud"); await fr(6); _mano(opz); G.pg.global_position = a - Vector3(0, 1.62, 0); G.pg._agg_cam(0.0, true)
		if opz.has("mare"): G.mare.visible = opz.mare != "0"
		if opz.has("pezzi"): var u: PackedStringArray = String(opz.pezzi).split(","); for m in G.mondo.pezzi: if m.visible and absf(m.position.x + m.scale.x * 0.5 - float(u[0])) < 100 and absf(m.position.z + m.scale.z * 0.5 - float(u[1])) < 100: print("pezzo ", m.position, " lato ", m.scale.x, " aabb ", m.custom_aabb)
		if opz.has("fsr2"): G.opz["fsr2"] = true; G.gioco.punti(get_viewport(), 1.0)
		get_viewport().disable_3d = false; for i in int(opz.get("giri", "12")): await get_tree().process_frame
		if opz.has("rompi"):      # le cose attorno al punto guardato vanno in pezzi, e la foto le coglie in volo
			var k := 0; for e in G.vivo.vicine(b, 5.0): if G.vivo.CORPO.has(e.che) and k < 3: G.vivo.rompi(e, Vector3(0, 3, 0)); k += 1
			for i in int(opz.rompi): await get_tree().physics_frame
			for i in 3: await get_tree().process_frame
		if opz.has("occl"):      # con e senza i volumi nascosti: i numeri scendono, la foto deve restare identica
			var vo := get_viewport(); vo.use_occlusion_culling = false; for i in 3: await get_tree().process_frame
			await _conta(q[0] + " senza"); get_viewport().get_texture().get_image().save_png("%s/%s_senza.png" % [opz.dir, q[0]]); vo.use_occlusion_culling = true; for i in 3: await get_tree().process_frame
			await _conta(q[0] + " con"); get_viewport().get_texture().get_image().save_png("%s/%s_con.png" % [opz.dir, q[0]])
		if opz.get("conti", "") == "2": await _conta(q[0])
		if opz.get("conti", "") == "1": await _conti()
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.dir, q[0]], 0.9); G.pg.set_physics_process(true); print("foto ", q[0], " ktri ", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), " disegni ", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), " MB ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), " ms ", Time.get_ticks_msec(), " sotto ", G.cielo.sotto, " cam ", G.pg.cam.global_position.snapped(Vector3.ONE*0.1), " liv ", snappedf(G.mare.livello(G.pg.cam.global_position.x, G.pg.cam.global_position.z), 0.01), " alt ", snappedf(G.alt(G.pg.cam.global_position.x, G.pg.cam.global_position.z), 0.1), " limp ", G.cielo.limpido, " fog ", G.cielo.env.fog_light_color, " ", G.cielo.env.fog_density); get_viewport().disable_3d = true
	OS.kill(OS.get_process_id())
func _conta(cosa: String) -> int:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var v := get_viewport().get_viewport_rid(); var a := RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME); var b := RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME); var c := RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME); var d := RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("foto conto %-22s vista %6d k  ombre %6d k   disegni %5d + %5d" % [cosa, a / 1000, b / 1000, c, d]); return a
func _conti() -> void:
	## chi pesa di piu': si nasconde un gruppo alla volta e si guarda quanto cala
	await _conta("tutto"); var gr := {}
	for t in G.flora.tappeti: gr["tappeto " + str(t.lato) + ("l" if t.lido else "")] = gr.get("tappeto " + str(t.lato) + ("l" if t.lido else ""), []) + t.nodi
	for k in G.flora.vicini: for x in G.flora.vicini[k]: var n: String = "flora " + ("ombre" if x.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else String(x.get_meta("chi", "vicini"))); gr[n] = gr.get(n, []) + [x]
	for k in G.flora.ricchi: for x in G.flora.ricchi[k]: var n: String = "flora " + ("ombre" if x.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else String(x.get_meta("chi", "vicini"))); gr[n] = gr.get(n, []) + [x]
	var sg := []; for x in G.flora.get_children(): if x is MultiMeshInstance3D and x.has_meta("sagoma"): sg.append(x)
	gr["scogliere"] = G.flora.get_children().filter(func(x): return x is MultiMeshInstance3D and not x.has_meta("sagoma") and String(x.multimesh.mesh.resource_name).contains("scoglia") or x is MultiMeshInstance3D and x.multimesh.mesh.get_surface_count() > 0 and x.multimesh.mesh is ArrayMesh and String(x.multimesh.mesh.surface_get_name(0)).contains("scoglia"))
	gr["sagome"] = sg; gr["mondo"] = [G.mondo]; gr["mare"] = [G.mare]
	gr["luoghi"] = G.luoghi.get_children().filter(func(x): return x is Node3D)
	var pesi := {}      # stima dei luoghi, senza disegnare: triangoli del modello che si vede a questa distanza
	for x in G.luoghi.find_children("*", "MeshInstance3D", true, false):
		if not x.is_visible_in_tree() or not x.mesh is ArrayMesh: continue
		var o: Vector3 = G.pg.cam.global_position; var bb: AABB = x.global_transform * x.get_aabb(); var d: float = o.distance_to(bb.get_center()); if x.visibility_range_end > 0.0 and d > x.visibility_range_end or d < x.visibility_range_begin or not G.pg.cam.is_position_in_frustum(bb.get_center()) and not bb.has_point(o) and d > bb.size.length(): continue
		var tr := 0; for s in x.mesh.get_surface_count(): tr += maxi(x.mesh.surface_get_array_index_len(s), 0) / 3
		var q := x; while q.get_parent() != G.luoghi: q = q.get_parent()
		var n: String = String(x.name) + (" ombra" if x.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else ""); var e: Array = pesi.get(n, [0, 0]); pesi[n] = [e[0] + tr, e[1] + 1]
	var pl := []; for k in pesi: pl.append([pesi[k][0], pesi[k][1], k])
	pl.sort_custom(func(a, b): return a[0] > b[0])
	for e in pl.slice(0, 22): print("foto luogo %7d k in %4d  %s" % [e[0] / 1000, e[1], e[2]])
	for x in G.storia.npc.values(): if is_instance_valid(x): gr["gente"] = gr.get("gente", []) + [x]
	var tot: int = await _conta("tutto"); var esito := []
	for k in gr:
		var prima := []; for x in gr[k]: prima.append(x.visible); x.visible = false
		var v := get_viewport().get_viewport_rid(); for i in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var a := RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME); var b := RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		esito.append([tot - a, b, k]); for i in gr[k].size(): gr[k][i].visible = prima[i]
	esito.sort_custom(func(a, b): return a[0] > b[0])
	for e in esito.slice(0, 16): print("foto peso %7d k  (ombre senza %6d k)  %s" % [e[0] / 1000, e[1] / 1000, e[2]])
