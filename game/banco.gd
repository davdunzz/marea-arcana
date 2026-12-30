extends RefCounted
## Il banco di prova: spegne una cosa alla volta e guarda di quanto respira la scheda video. Dura pochi secondi, e alla fine rimette tutto com'era.
const G = preload("res://game/g.gd")
static var esito := {}             # l'ultima prova: {qui, tutto, voci: [[nome, ms], ...], meta, tri, disegni}
static var in_corso := false
static var fretta := 1.0          # le prove automatiche ne fanno meno

static func _nascondi(l: Array) -> Callable:
	var prima := l.map(func(x): return x.visible); for x in l: x.visible = false
	return func(): for i in l.size(): if is_instance_valid(l[i]): l[i].visible = prima[i]

static func _voci(vp: Viewport) -> Array:
	## [nome, funzione che spegne e restituisce come riaccendere]
	var e: Environment = G.cielo.env; var l: DirectionalLight3D = G.cielo.luce; var erba := []; var rocce := []; var alberi := []; var r := []
	if G.flora:
		for t in G.flora.tappeti: erba.append_array(t.nodi)
		for x in G.flora.get_children(): if x is MultiMeshInstance3D and not x in erba: (rocce if x.has_meta("roccia") else alberi).append(x)
	r.append(["Erba", func(): return _nascondi(erba)]); r.append(["Alberi e cespugli", func(): return _nascondi(alberi)]); r.append(["Pareti di roccia", func(): return _nascondi(rocce)])
	if G.luoghi: r.append(["Case, oggetti e persone", func(): return _nascondi([G.luoghi])])
	if G.mare: r.append(["Mare", func(): return _nascondi([G.mare])])
	var sp = G.mare.specchio if G.mare else null; r.append(["Riflesso nel porto", func(): sp.spento = true; return func(): sp.spento = false] if sp and sp.forza > 0.0 else [])
	if G.luoghi and G.luoghi.base_luci and G.cielo.notte > 0.3: r.append(["Lumi accesi", func(): return _nascondi([G.luoghi.base_luci, G.luoghi.aloni] + G.luoghi.lavate)])
	if G.luoghi and G.luoghi.minuzie and G.luoghi.minuzie.visible: r.append(["Erbacce, panni e fumo", func(): return _nascondi([G.luoghi.minuzie])])
	r.append(["Riflessi sul pavimento e sul bagnato", func(): e.ssr_enabled = false; return func(): e.ssr_enabled = true] if e.ssr_enabled else [])
	r.append(["Ombre del sole", func(): l.shadow_enabled = false; return func(): l.shadow_enabled = true] if l.shadow_enabled else [])
	r.append(["Nebbia nell'aria", func(): e.volumetric_fog_enabled = false; return func(): e.volumetric_fog_enabled = true] if e.volumetric_fog_enabled else [])
	r.append(["Luce riflessa", func(): e.ssil_enabled = false; return func(): e.ssil_enabled = true] if e.ssil_enabled else [])
	r.append(["Ombre negli angoli", func(): e.ssao_enabled = false; return func(): e.ssao_enabled = true] if e.ssao_enabled else [])
	r.append(["Cielo e nuvole", func(): var m := e.background_mode; e.background_mode = Environment.BG_COLOR; return func(): e.background_mode = m])
	r.append(["Bagliori", func(): e.glow_enabled = false; return func(): e.glow_enabled = true] if e.glow_enabled else [])
	r.append(["Bordi lisci", func(): var m := vp.msaa_3d; var s := vp.screen_space_aa; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; return func(): vp.msaa_3d = m; vp.screen_space_aa = s])
	return r.filter(func(x): return not x.is_empty())

static func _gpu(nodo: Node, vp: Viewport, attesa: int, quanti: int) -> float:
	## il lavoro della scheda per un fotogramma: valore di mezzo di piu' misure, dopo aver aspettato che le cose si assestino
	var id := vp.get_viewport_rid(); var u := Time.get_ticks_usec(); var prec := 0; var simili := 0; var n := 0; attesa = maxi(2, int(attesa * fretta)); quanti = maxi(3, int(quanti * fretta))
	while n < attesa or (simili < 3 and n < attesa + 40):
		await nodo.get_tree().process_frame; var o := Time.get_ticks_usec(); simili = simili + 1 if absi(o - u - prec) < maxi(prec, o - u) * 0.35 else 0; prec = o - u; u = o; n += 1
	var l := []
	for i in quanti: await nodo.get_tree().process_frame; l.append(RenderingServer.viewport_get_measured_render_time_gpu(id) + (G.mare.specchio.ms() if G.mare and G.mare.specchio else 0.0))
	l.sort(); return l[l.size() / 2]

static func prova(nodo: Node, avviso: Callable) -> void:
	if in_corso or G.mondo == null: return
	in_corso = true; var vp := nodo.get_viewport(); var id := vp.get_viewport_rid(); var sc := vp.scaling_3d_scale; RenderingServer.viewport_set_measure_render_time(id, true); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var voci := _voci(vp); var es := {"voci": [], "luogo": G.rapporto.luogo(), "pos": G.pg.global_position.round() if G.pg else Vector3.ZERO}; avviso.call(0, voci.size() + 1)
	es.tutto = await _gpu(nodo, vp, 20, 24); es.tri = int(RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) + RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)); es.disegni = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	for i in voci.size():
		if not is_instance_valid(nodo) or not nodo.is_inside_tree(): break
		avviso.call(i + 1, voci.size() + 1); var torna: Callable = voci[i][1].call(); var senza := await _gpu(nodo, vp, 10, 18); torna.call(); es.voci.append([voci[i][0], es.tutto - senza])
	vp.scaling_3d_scale = sc * 0.7071; es.meta = await _gpu(nodo, vp, 12, 18); vp.scaling_3d_scale = sc
	if vp.scaling_3d_mode != Viewport.SCALING_3D_MODE_FSR2: G.opz["fsr2"] = true; G.gioco.punti(vp, sc); es.fsr2 = await _gpu(nodo, vp, 14, 18); G.opz["fsr2"] = false; G.gioco.punti(vp, sc)
	es.voci.sort_custom(func(a, b): return a[1] > b[1]); esito = es; in_corso = false; G.gioco.applica_opzioni("fps"); G.gioco.applica_opzioni("fluido"); avviso.call(-1, 0)

static func righe() -> PackedStringArray:
	var r := PackedStringArray(); if esito.is_empty(): return r
	r.append(""); r.append(G.t("*Prova della scheda*")); r.append(G.t("%s (%d, %d, %d): %.1f ms a fotogramma, con metà dei punti %.1f") % [esito.luogo, esito.pos.x, esito.pos.y, esito.pos.z, esito.tutto, esito.meta]); r.append(G.t("%.1f milioni di triangoli, %d disegni") % [esito.tri / 1e6, esito.disegni])
	var v := PackedStringArray(); for q in esito.voci: v.append("%s %.1f" % [G.t(q[0]), maxf(q[1], 0.0)])
	if esito.has("fsr2"): r.append(G.t("Con la nitidezza intelligente (FSR 2): %.1f ms") % esito.fsr2)
	r.append(G.t("Quanto pesano (ms): ") + ", ".join(v)); return r
