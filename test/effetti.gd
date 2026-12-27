extends Node
## Cosa si prepara in ritardo, mentre si gioca: per ogni gesto conta i passaggi grafici compilati proprio mentre si disegna (sono gli scatti della prima volta).
## gv test/effetti.tscn q=2 solo=scuola,magie,nemici,posti
const G = preload("res://game/g.gd")
var g: Node
var opz := {"q": "1", "solo": "", "scalda": "1", "mappa": "brumaria"}
var _c := []
func _conta() -> Array: return [Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)]
func passo(nome: String, n := 4) -> void:
	var mx := 0.0; var u := Time.get_ticks_usec()
	for i in n: await RenderingServer.frame_post_draw; var o := Time.get_ticks_usec(); mx = maxf(mx, (o - u) / 1000.0); u = o
	var c := _conta(); var d := []; for i in 5: d.append(int(c[i] - _c[i]))
	_c = c; print("EFF %-34s disegno %3d  superfici %3d  maglie %3d  speciali %3d  schermo %2d   peggio %6.0f ms" % ([nome] + d + [mx]))
func vuole(s: String) -> bool: return opz.solo == "" or s in opz.solo.split(",")
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	get_viewport().disable_3d = false; G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = int(opz.q); G.ui.auto_avanza = true; var vp := get_viewport(); G.opz["_scalda"] = opz.scalda == "1"
	G.dati = {"tappa": "pozioni" if opz.mappa == "brumaria" else "ritorno", "libro": 2, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "pos": [-729, 92, -1240] if opz.mappa == "brumaria" else [168, 7, 96], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 1, "monete": 40, "ora": 11.0, "cavallo": true, "sveglio2": true, "sveglio3": true, "punti": [150, 160, 155], "infusi": 3, "volpe": "Brace"}
	await g._carica_mappa(opz.mappa); g.applica_opzioni("*"); vp.msaa_3d = Viewport.MSAA_DISABLED; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; RenderingServer.directional_shadow_atlas_set_size(512, true); _c = _conta(); print("EFF inizio ", _c)
	await g._entra(); G.nemici.liberi = false; await passo("entrati", 2); await passo("poco dopo", 6); G.pg.mana = 999; G.pg.intoccabile = 999.0
	for k in 4: G.pg.yaw = k * PI / 2; await passo("guardo a %d" % (k * 90), 2)
	if vuole("magie"):
		for s in G.magia.ORDINE: G.pg.mana = 999; G.magia.attesa = 0.0; G.magia.scelto = s; G.magia.premi(); await passo("magia " + s, 6); G.magia.rilascia(); await passo("  dopo " + s, 4)
		if G.pg.modo == "scopa": G.pg.scendi_scopa()
		G.pg.pitch = -0.6
		for s in ["ignis", "gelum", "fulgur"]: G.pg.mana = 999; G.magia.attesa = 0.0; G.magia.scelto = s; G.magia.premi(); await passo("magia a terra " + s, 8)
		G.pg.pitch = 0.0
	if vuole("nemici"):
		for t in load("res://game/nemico.gd").DATI: var o: Vector3 = G.pg.global_position - G.pg.global_basis.z * 5.0; var p: Vector3 = o + G.pg.guarda() * 6.0; p.y = G.alt(p.x, p.z); var n = G.nemici.crea(t, p); await passo("nemico " + t, 4); if is_instance_valid(n): n.colpito(5.0, "ignis", Vector3.UP) if n.has_method("colpito") else null; await passo("  colpito", 2); G.nemici.svuota("")
	if vuole("scuola"):
		for st in ["scale", "pozioni", "biblioteca", "duelli", "comune", "studio", "cripta"]: var S = G.scuola.STANZE[st]; G.scuola.metti_dentro(st, Vector3((S.a.x + S.b.x) * 0.5, S.y, (S.a.z + S.b.z) * 0.5), 0.0); await passo("stanza " + st, 3); G.pg.yaw += PI; await passo("  alle spalle", 2)
		G.scuola.metti_fuori(Vector3(-729, G.alt(-729, -1240) + 0.1, -1240), 0.0); await passo("di nuovo fuori", 3)
	if vuole("posti"):
		for l in ["portolume", "molo", "colledoro", "mulino", "borgosalice", "fangombra", "strega", "brinalba", "monastero", "drago", "ambra", "rovine", "selva", "madre", "campo", "faro"]:
			var p: Vector3 = G.luoghi.P[l]; g._posa(Vector3(p.x + 9, maxf(G.alt(p.x + 9, p.z + 9), 0.0) + 0.1, p.z + 9), PI * 0.25); await passo("posto " + l, 4); G.pg.yaw += PI; await passo("  alle spalle", 2)
		G.cielo.ora = 23.0; G.cielo._agg = 0; await passo("notte", 4); G.cielo.tempesta = 1.0; G.cielo.tempesta_mira = 1.0; await passo("tempesta", 6); G.cielo.ora = 11.0; G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0; G.cielo._agg = 0
		var m: Vector3 = G.luoghi.P.molo; G.barca.appari(Vector3(m.x - 60, 0, m.z + 90), 0.0); G.pg.teletrasporta(G.barca.global_position + Vector3(0, 1.5, 0), 0.0); G.barca.sali(); await passo("barca", 5); G.barca.scendi() if G.barca.has_method("scendi") else null; await passo("giu dalla barca", 4)
	print("EFF fine ", _conta()); OS.kill(OS.get_process_id())
