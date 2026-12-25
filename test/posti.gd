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
	DirAccess.make_dir_recursive_absolute(opz.dir); G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; G.opz.qualita = 2
	G.dati = {"tappa": opz.tappa, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "pos": [-250, 6, 1110], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Davide", "casa": 1, "monete": 40, "ora": float(opz.ora), "cavallo": true, "sveglio2": true}
	if opz.mappa == "arcipelago": G.dati.libro = 3; G.dati.polena = 1; G.dati.nome_isola = "Casa Storta"; G.dati.nomi3 = Array(String(opz.get("nomi", "")).split(",", false)); var m0 := Vector3(-452, 3, -1120); G.dati.pos = [m0.x, m0.y, m0.z]; if G.dati.tappa == "eudora": G.dati.tappa = "luce3"
	await g._carica_mappa(opz.mappa); await g._entra(); G.nemici.liberi = false; g.applica_opzioni("*"); await fr(30); G.ui.visible = false; G.pg.cam.cull_mask = 0x7FFFF
	for q in l:
		var v: PackedStringArray = q[1]; var o := Vector3(float(v[1]), float(v[2]), float(v[3])); var t := Vector3(float(v[4]), float(v[5]), float(v[6])); var a: Vector3; var b: Vector3
		if v[0].begins_with("@"): var n: Node3D = G.luoghi.nodi[v[0].substr(1)]; a = n.to_global(o); b = n.to_global(t)
		else: var p: Vector3 = G.luoghi.P[v[0]]; a = Vector3(p.x + o.x, maxf(G.alt(p.x + o.x, p.z + o.z), 0.0) + o.y, p.z + o.z); b = Vector3(p.x + t.x, maxf(G.alt(p.x + t.x, p.z + t.z), 0.0) + t.y, p.z + t.z)
		Engine.time_scale = 1.0; G.pg.teletrasporta(a - Vector3(0, 1.62, 0), 0.0); G.mondo.aggiorna(a, true); G.flora.aggiorna(a, true); await fr(int(opz.dopo)); G.cielo.ora = float(opz.ora); G.cielo._agg = 0
		G.pg.teletrasporta(a - Vector3(0, 1.62, 0), 0.0); var d := b - a; G.pg.yaw = atan2(-d.x, -d.z); G.pg.pitch = atan2(d.y, Vector2(d.x, d.z).length()); G.pg.set_physics_process(false); G.pg.velocity = Vector3.ZERO; G.pg.fermo = not opz.has("mano"); G.pg._abbassa = 1.0 if G.pg.fermo else 0.0; G.pg.braccia.visible = false; G.ui.visible = opz.has("hud"); G.ui.hud.visible = opz.has("hud"); await fr(6); _mano(opz); G.pg.global_position = a - Vector3(0, 1.62, 0); G.pg._agg_cam(0.0, true)
		if opz.has("mare"): G.mare.visible = opz.mare != "0"
		if opz.has("pezzi"): var u: PackedStringArray = String(opz.pezzi).split(","); for m in G.mondo.pezzi: if m.visible and absf(m.position.x + m.scale.x * 0.5 - float(u[0])) < 100 and absf(m.position.z + m.scale.z * 0.5 - float(u[1])) < 100: print("pezzo ", m.position, " lato ", m.scale.x, " aabb ", m.custom_aabb)
		get_viewport().disable_3d = false; for i in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.dir, q[0]], 0.9); get_viewport().disable_3d = true; G.pg.set_physics_process(true); print("foto ", q[0], " sotto ", G.cielo.sotto, " cam ", G.pg.cam.global_position.snapped(Vector3.ONE*0.1), " liv ", snappedf(G.mare.livello(G.pg.cam.global_position.x, G.pg.cam.global_position.z), 0.01), " alt ", snappedf(G.alt(G.pg.cam.global_position.x, G.pg.cam.global_position.z), 0.1), " limp ", G.cielo.limpido, " fog ", G.cielo.env.fog_light_color, " ", G.cielo.env.fog_density)
	OS.kill(OS.get_process_id())
