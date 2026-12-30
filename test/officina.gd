extends Node
## L'officina della grafica: il gioco resta aperto su un'inquadratura fissa e si provano i ritocchi uno dopo l'altro senza ricaricare la mappa.
## -- dir=/tmp/porto q=2 mappa=brumaria   Ogni file cmd.gd messo nella cartella viene eseguito: extends RefCounted, func vai(o) -> void
const G = preload("res://game/g.gd")
var g: Node; var dir := "/tmp/porto"; var piove := -1.0      # da 0 a 1: tiene fermo il brutto tempo
func _process(_d: float) -> void: if piove >= 0.0 and G.cielo: G.cielo.tempesta = piove; G.cielo.tempesta_mira = piove
func fr(n: int) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	get_viewport().disable_3d = true; var opz := {"q": "2", "mappa": "brumaria", "tappa": "libero", "punti": "1.0", "nubi": "1"}
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	dir = opz.get("dir", dir); DirAccess.make_dir_recursive_absolute(dir); load("res://game/cielo.gd").nubi_q = int(opz.nubi); G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; G.opz.qualita = int(opz.q); if opz.has("mezze"): load("res://game/mats.gd").meta_tex = true      # tavole a meta', per computer con poca memoria
	G.dati = {"tappa": opz.tappa, "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "pos": [-268, 6, 1205], "yaw": 0.0, "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Davide", "casa": 1, "monete": 40, "ora": 21.0, "cavallo": true, "sveglio2": true}
	await g._carica_mappa(opz.mappa); await g._entra(); G.nemici.liberi = false; g.applica_opzioni("*")
	if opz.punti != "no": var vp := get_viewport(); vp.msaa_3d = Viewport.MSAA_DISABLED; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; vp.scaling_3d_scale = float(opz.punti); RenderingServer.directional_shadow_atlas_set_size(2048, true)
	await fr(20); G.ui.visible = false; G.pg.braccia.visible = false; G.pg.fermo = true; G.cielo.scorre = false; print("PRONTO")
	if opz.has("lista"):      # tutte le foto di un elenco, poi si chiude (sui computer di GitHub)
		for f in JSON.parse_string(FileAccess.get_file_as_string(opz.lista)):
			piove = float(f.get("piove", -1.0)); if piove < 0.0: G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0
			await punta(f.l, Vector3(f.da[0], f.da[1], f.da[2]), Vector3(f.a[0], f.a[1], f.a[2]), f.ora); G.luoghi._t = 0.0
			if f.has("pre"): var s := GDScript.new(); s.source_code = "extends RefCounted\nconst G = preload(\"res://game/g.gd\")\nfunc vai(o) -> void:\n\t" + String(f.pre).replace("\n", "\n\t") + "\n"; s.reload(); await s.new().vai(self)
			if piove >= 0.0 or f.has("pre"): await assesta(14)
			await foto(f.n, int(f.get("giri", 6)))
		print("FINITO"); await get_tree().create_timer(0.5).timeout; OS.kill(OS.get_process_id()); return      # senza salutare: l'uscita normale a volte resta appesa
	while true:
		await get_tree().process_frame; OS.delay_msec(60); var f := dir + "/cmd.gd"
		if not FileAccess.file_exists(f): continue
		var s := GDScript.new(); s.source_code = FileAccess.get_file_as_string(f); DirAccess.remove_absolute(f)
		if s.reload() == OK: await s.new().vai(self)
		print("FATTO")
func punta(luogo: String, da: Vector3, a: Vector3, ora := 21.0) -> void:
	## la cinepresa: posti relativi al luogo, quote sul mare o sul terreno come in test/posti
	var p: Vector3 = G.luoghi.P.get(luogo, Vector3.ZERO); var o := p + da; var m := p + a      # "@": coordinate del mondo
	if luogo != "@": o.y = maxf(G.alt(o.x, o.z), 0.0) + da.y; m.y = maxf(G.alt(m.x, m.z), 0.0) + a.y
	var vecchia: float = G.cielo.ora; Engine.time_scale = 1.0; G.pg.set_physics_process(true); G.pg.teletrasporta(o - Vector3(0, 1.62, 0), 0.0); G.mondo.aggiorna(o, true); G.flora.aggiorna(o, true); await fr(30); G.cielo.ora = ora; G.cielo._agg = 0
	G.pg.teletrasporta(o - Vector3(0, 1.62, 0), 0.0); var d := m - o; G.pg.yaw = atan2(-d.x, -d.z); G.pg.pitch = atan2(d.y, Vector2(d.x, d.z).length()); G.pg.set_physics_process(false); G.pg.velocity = Vector3.ZERO; G.pg._abbassa = 1.0; await fr(4); G.pg.global_position = o - Vector3(0, 1.62, 0); G.pg._agg_cam(0.0, true)
	if absf(vecchia - ora) > 0.05 or not _pronto: _pronto = true; await assesta()
var _pronto := false
func assesta(n := 20) -> void:
	## la luce del cielo si rifa' un pezzo per fotogramma: dopo un cambio d'ora aspetta che sia tutta nuova, disegnando in piccolo
	var vp := get_viewport(); var k := vp.scaling_3d_scale; vp.scaling_3d_scale = 0.25; vp.disable_3d = false; for i in n: await get_tree().process_frame
	vp.scaling_3d_scale = k; vp.disable_3d = true
func foto(nome: String, giri := 5) -> void:
	get_viewport().disable_3d = false; for i in giri: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nome]); get_viewport().disable_3d = true; print("foto ", nome, " disegni ", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), " ktri ", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
