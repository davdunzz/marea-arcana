extends Node3D
## Regia: avvio, mappe, salvataggi, comandi, interazioni, negozi, tesori, gare.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Testi = preload("res://game/testi.gd")
const Scene = preload("res://game/scene.gd")
const Scene3 = preload("res://game/scene3.gd")
const Testi3 = preload("res://game/testi3.gd")
const Comodi = preload("res://game/comodi.gd")
const Traguardi = preload("res://game/traguardi.gd")
const Agio = preload("res://game/agio.gd")
const Ricordi = preload("res://game/ricordi.gd")
var SALVA: String:                  # il file della partita in corso
	get: return Comodi.file()
const OPZ := "user://opzioni.json"
const BOTTIGLIE := ["A chi trova: il mare è l'unica posta che non perde le lettere, le ritarda soltanto.", "Giorno 41. I gabbiani hanno eletto un capo. Non sono io.", "Se senti bussare da sotto il ghiaccio, non è educazione rispondere.", "Cara Marta, l'isola non è sulla carta perché la carta l'ho disegnata io, e volevo tenermela.", "Il segreto del Polpo Sapiente? Non sa niente. Ma ascolta benissimo.", "Il primo Silente aveva un nome bellissimo. Lo scrivo qui, così resta: Aurelio.", "Chi vola alto vede le balene. Chi vola basso le conosce.", "Preside, la torre est non pende. È il resto del castello che esagera."]
var in_gioco := false
var inter: Array = []
var vicino := {}
var segnalino := Vector3.INF
var guide: Array = []
var _in := false
var _t_salva := 60.0
var _fr := 0
var gara := {}
var tesori: Array = []
var _zona := ""
var _tz := 0.0
var _menu_cam := 0.0
var boot: Node                      # riferimento al lanciatore (versione)
var _t_glob := 0.0

func versione() -> String: return String(G.opz.get("_versione", G.VERSIONE))

func _ready() -> void:
	G.gioco = self; process_mode = Node.PROCESS_MODE_ALWAYS; _carica_opzioni(); Comodi.prepara()
	var mk := func(p: String, padre: Node) -> Node: var n: Node = load("res://game/" + p + ".gd").new(); n.name = p; padre.add_child(n); return n
	G.dati = _leggi()
	G.suono = mk.call("suono", self); G.cielo = mk.call("cielo", self); G.mare = mk.call("mare", self); G.mare.carica(); G.magia = mk.call("magia", self); G.nemici = mk.call("nemici", self); G.ui = mk.call("ui", self); G.storia = mk.call("storia3", self); mk.call("lezioni", self); G.pg = mk.call("pg", self); G.barca = mk.call("barca", self); G.regia = mk.call("regia", self); G.incarichi = mk.call("incarichi3", self); G.pesca = mk.call("pesca", self); G.rapporto = mk.call("rapporto", self); G.occhio = mk.call("occhio", self); mk.call("erbario", self); load("res://game/insieme.gd").sveglia(); G.vista = Vector3.INF
	for n in [G.cielo, G.mare, G.magia, G.nemici, G.storia, G.pg, G.barca, G.lezioni, G.incarichi, G.pesca, G.erbario]: n.process_mode = Node.PROCESS_MODE_PAUSABLE
	applica_opzioni("*"); G.pg.cam.current = true; get_tree().auto_accept_quit = false
	if not G.prova: _menu_iniziale()

static var _guardia: Thread
static func chiudi() -> void:
	## esce; se la scheda video sta ancora preparando gli effetti e il gioco resta appeso, dopo qualche secondo si chiude lo stesso
	if _guardia: return
	_guardia = Thread.new(); _guardia.start(func(): OS.delay_msec(6000); OS.kill(OS.get_process_id()))
	(Engine.get_main_loop() as SceneTree).quit()

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST:
		if in_gioco and not G.pg.fermo: salva()
		chiudi()
	elif w == NOTIFICATION_APPLICATION_FOCUS_OUT and in_gioco and not G.prova and G.ui.schermo == null and G.ui.dial.is_empty() and not G.pg.fermo: G.ui.menu_pausa.call_deferred(); G.ferma()

# ---------- opzioni
func _carica_opzioni() -> void:
	var v: String = String(G.opz.get("_versione", G.VERSIONE)); var def := {"qualita": _indovina(), "schermo": 1, "fps": 0, "difficolta": 1, "scala": 1.0, "fsr2": false, "fov": 72.0, "mouse": 1.0, "scossa": 1.0, "v_mus": 0.8, "v_eff": 0.9, "v_amb": 0.85, "v_voc": 1.0, "tu": 0, "scorri": true, "inverti": false, "posto": 1, "testo": 1.0, "corsa": 0, "fluido": true, "conta": false, "dondolio": 1.0, "tasti": {}, "lingua": "it" if FileAccess.file_exists(OPZ) or OS.get_locale_language() == "it" else "en"}
	if FileAccess.file_exists(OPZ): var j = JSON.parse_string(FileAccess.get_file_as_string(OPZ)); if j is Dictionary: def.merge(j, true)
	# la grafica della 4.0 chiede di piu': la prima volta la qualita' scelta prima si riporta a quella adatta alla scheda. Poi si cambia come si vuole
	if int(def.get("grafica", 0)) < 4: def.qualita = mini(int(def.qualita), _indovina()); def["grafica"] = 4
	for k in ["_versione", "_build", "_server"]: def[k] = G.opz.get(k, "")
	if G.prova: def.lingua = "en" if "lingua=en" in OS.get_cmdline_user_args() else "it"; G.Lingua.prova = true
	G.opz = def; load("res://game/mats.gd").meta_tex = _poca_memoria(int(def.qualita)); G.opz["_versione"] = v; G.Lingua.scegli(G.opz.lingua == "en")
func _indovina() -> int:
	var n := RenderingServer.get_video_adapter_name().to_lower(); var t := RenderingServer.get_video_adapter_type()
	if t == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or n.contains("intel") and not n.contains("arc") or n.contains("llvmpipe"): return 0
	for k in ["rtx", "gtx 108", "gtx 107", "gtx 166", "rx 57", "rx 66", "rx 67", "rx 68", "rx 69", "rx 7", "rx 9", "arc"]: if n.contains(k): return 2
	return 1
static func _poca_memoria(q: int) -> bool:
	## schede integrate o con due giga: le tavole dei materiali si caricano a meta' lato
	var n := RenderingServer.get_video_adapter_name().to_lower(); if q == 0: return true
	for k in ["gtx 1050", "gt 10", "gtx 9", "gtx 7", "gtx 6", " mx", "radeon r7", "radeon r9", "quadro"]: if n.contains(k): return true
	return false
func salva_opzioni() -> void: var f := FileAccess.open(OPZ, FileAccess.WRITE); if f: f.store_string(JSON.stringify(G.opz)); f.close()
func applica_opzioni(k: String) -> void:
	var q := int(G.opz.qualita); var vp := get_viewport()
	if k in ["*", "qualita", "scala", "fsr2"]:
		G.cielo.qualita(q); load("res://game/mats.gd").qualita(q, get_tree()); punti(vp, [0.62, 0.85, 1.0, 1.0][q] * float(G.opz.scala)); vp.fsr_sharpness = 0.3; vp.use_occlusion_culling = true; vp.mesh_lod_threshold = [6.0, 3.0, 1.5, 0.8][q]; G.opz["particelle"] = [0.55, 0.8, 1.0, 1.0][q]
		if G.flora:
			G.flora.d0 = [16.0, 28.0, 42.0, 70.0][q]; G.flora.d1 = [58.0, 100.0, 150.0, 230.0][q]; G.flora.ombre = [0.0, 60.0, 95.0, 140.0][q]; G.flora.ricche = [26.0, 48.0, 80.0, 110.0][q]; G.flora.medie = [110.0, 160.0, 210.0, 250.0][q]; G.flora.scala_dist = [0.5, 0.75, 1.0, 1.4][q]; G.flora.qualita_erba = [0.22, 0.6, 1.0, 1.2][q]; G.flora.fili = [5.0, 7.0, 10.0, 14.0][q]
			if k == "qualita" and in_gioco: G.flora.rifai()
		if G.mondo: G.mondo.fattore = [2.6, 3.0, 3.0, 3.6][q]; G.mondo.mat.set_shader_parameter("lod_base", G.mondo.foglia * G.mondo.fattore); G.mondo.mat.set_shader_parameter("ombra_bosco", 1.0 if q == 0 else 0.0); G.mondo.ultimo = Vector3(1e9, 0, 0)
	if k in ["*", "schermo"] and not G.prova: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if int(G.opz.schermo) == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
	if k in ["*", "fps"]: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if int(G.opz.fps) == 0 else DisplayServer.VSYNC_DISABLED); Engine.max_fps = [0, 60, 120, 0][int(G.opz.fps)]
	if k in ["*", "testi"]: G.ui.grandezza()
	Agio.applica(k)
	if k == "lingua": G.Lingua.scegli(G.opz.lingua == "en"); G.ui.rinfresca()
	if k in ["*", "fluido", "qualita", "scala", "fsr2"]: _flu = 1.0; RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), bool(G.opz.fluido) or bool(G.opz.conta))
	for v in [["v_mus", "Musica"], ["v_eff", "Effetti"], ["v_amb", "Ambiente"], ["v_voc", "Voci"]]: if k in ["*", v[0]]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(v[1]), linear_to_db(maxf(float(G.opz[v[0]]), 0.0001)))

# ---------- salvataggi
func _leggi() -> Dictionary: return Comodi.leggi()
func salva() -> void:
	if not in_gioco or G.dati.has("ricordo") or G.prova and not G.opz.has("_prova_salva"): return      # un ricordo non si salva: la partita vera e' gia' al sicuro
	var p: Vector3 = G.pg.sicuro if G.pg.modo != "scopa" else G.pg.global_position; G.dati.mappa = G.mondo.nome; G.dati.pos = [p.x, p.y, p.z]; G.dati.yaw = G.pg.yaw; G.dati.ora = G.cielo.ora; G.dati.barca = [G.barca.global_position.x, G.barca.global_position.z, G.barca.rotta] if G.barca.pronta else []; G.dati.in_barca = G.pg.modo == "barca"; G.dati.scelto = G.magia.scelto; G.dati.dentro = ""
	if G.in_scuola(): var l: Vector3 = G.scuola.to_local(p); G.dati.dentro = G.scuola.dentro; G.dati.pos_dentro = [l.x, l.y, l.z]; var c: Vector3 = G.scuola.uscita_vicina(); G.dati.pos = [c.x, c.y, c.z]
	G.dati.quando = Time.get_datetime_string_from_system(false, true); Comodi.scrivi(G.dati)

# ---------- avvio e mappe
func _menu_iniziale() -> void:
	G.ui.caricamento("Il mare si alza…"); await get_tree().process_frame; await get_tree().process_frame; await _carica_mappa("isola"); G.cielo.ora = 18.35; G.cielo.scorre = false; G.cielo.copertura = 0.5; G.suono.forzato = "tema"; G.ui.fine_caricamento(); mostra_menu(); await G.ui.dissolvi(0.0, 1.5)
	var rete := Array(OS.get_cmdline_user_args()).filter(func(x): return x.begins_with("prova-rete="))
	if "prova-avvio" in OS.get_cmdline_user_args(): _prova_avvio()
	elif not rete.is_empty(): _prova_rete(String(rete[0]).get_slice("=", 1))
	else: _novita()

func _prova_avvio() -> void:
	## usata dalla pubblicazione automatica: il gioco esportato parte davvero, su entrambe le mappe?
	var r := {"versione": versione(), "scheda": RenderingServer.get_video_adapter_name(), "motore": RenderingServer.get_current_rendering_driver_name()}; print("PROVA versione ", r.versione)
	if DisplayServer.get_name() != "headless": await _foto_prova("menu")
	G.opz["_prova_salva"] = true; G.prova = true; G.ui.auto_avanza = true; nuova(); var t := Time.get_ticks_msec()
	while (not in_gioco or G.pg.fermo) and Time.get_ticks_msec() - t < 240000: await get_tree().process_frame
	r["isola"] = in_gioco; G.pg.auto_mov = Vector2(0, -1); var p: Vector3 = G.pg.global_position; await get_tree().create_timer(3.0).timeout; r["cammina"] = G.pg.global_position.distance_to(p) > 2.0; G.pg.auto_mov = Vector2.ZERO
	storia_a("approdo"); await viaggia("brumaria", []); r["brumaria"] = in_gioco and G.mondo.nome == "brumaria"; await get_tree().create_timer(3.0).timeout; r["fps"] = Engine.get_frames_per_second(); r["naviga"] = G.barca.pronta and G.pg.modo == "barca"
	if DisplayServer.get_name() != "headless": await _foto_prova("brumaria")
	# le stanze della scuola sono arrivate tutte, luci comprese?
	G.dati.merge({"libro": 2, "casa": 1, "punti": [150, 160, 155]}, true); r["scuola"] = true
	for q in [["scale", Vector3(0, 0, 9)], ["biblioteca", Vector3(-20, 7, 0.6)], ["pozioni", Vector3(-22, -4, 0)], ["duelli", Vector3(17, 0, 0)], ["comune", Vector3(0, 7, 18)], ["studio", Vector3(16, 14, 0)], ["cripta", Vector3(0, -60, -24)], ["muto", Vector3(0, -200, 12)]]:
		G.scuola.metti_dentro(q[0], q[1], PI / 2); await get_tree().create_timer(0.7).timeout; var va: bool = G.scuola.dentro == q[0] and G.scuola.stanze.has(q[0]) and G.scuola.to_local(G.pg.global_position).distance_to(q[1]) < 1.2; if not va: r["scuola"] = false; print("PROVA scuola: qualcosa non va in ", q[0], " ", G.scuola.dentro, " ", G.scuola.to_local(G.pg.global_position))
		if DisplayServer.get_name() != "headless" and q[0] in ["scale", "biblioteca"]: await _foto_prova(q[0])
	r["fogli"] = Mats.fogli_a_posto(); var ok: bool = r.isola and r.cammina and r.brumaria and r.naviga and r.scuola and r.fogli; r["ok"] = ok; var f := FileAccess.open("user://prova.json", FileAccess.WRITE); f.store_string(JSON.stringify(r)); f.close(); print("PROVA ", JSON.stringify(r)); get_tree().quit(0 if ok else 3)

func _prova_rete(chi: String) -> void:
	## anche questa la usa la pubblicazione: due copie vere sullo stesso Windows, una ospita e l'altra entra col codice
	G.prova = true; G.ui.auto_avanza = true; var I = G.insieme; I.rete_vera = true; nuova(); var t := Time.get_ticks_msec(); var f := "user://prova_codice.txt"; var r := {"chi": chi}
	while (not in_gioco or G.pg.fermo) and Time.get_ticks_msec() - t < 240000: await get_tree().process_frame
	G.dati["nome"] = chi; t = Time.get_ticks_msec()
	if chi == "ospita":
		I.ospita(); while I.stato == "apro": await get_tree().process_frame
		r["aperta"] = I.stato == "ospito"; r["indirizzo"] = I._dove.get("ip", "") != ""; r["router"] = I._dove.get("aperta", false); r["difficile"] = I.difficile; r["secondi"] = (Time.get_ticks_msec() - t) / 1000.0; var o := FileAccess.open(f + ".tmp", FileAccess.WRITE); o.store_string(I.codice); o.close(); DirAccess.rename_absolute(f + ".tmp", f)
	else:
		while not FileAccess.file_exists(f) and Time.get_ticks_msec() - t < 240000: await get_tree().process_frame
		I.entra(FileAccess.get_file_as_string(f))
	t = Time.get_ticks_msec(); while (I.amici.is_empty() or not is_instance_valid(I.amici.values()[0].nodo)) and Time.get_ticks_msec() - t < 90000: await get_tree().process_frame
	await get_tree().create_timer(5.0).timeout; r["ok"] = I.vivo() and not I.amici.is_empty() and is_instance_valid(I.amici.values()[0].nodo); r["rapporto"] = I.rapporto(); var g := FileAccess.open("user://prova_%s.json" % chi, FileAccess.WRITE); g.store_string(JSON.stringify(r)); g.close(); print("PROVA RETE ", JSON.stringify(r))
	await get_tree().create_timer(3.0).timeout; I.esci(); await get_tree().create_timer(0.5).timeout; get_tree().quit(0 if r.ok else 3)

func _foto_prova(n: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("user://prova_%s.jpg" % n, 0.9)

func storia_a(t: String) -> void: G.dati.tappa = t

func _novita() -> void:
	## mentre si gioca, ogni tanto guarda se e' uscita una versione nuova
	var s: String = G.opz.get("_server", "")
	if s == "": return
	while true:
		await get_tree().create_timer(900.0, true).timeout; var h := HTTPRequest.new(); h.timeout = 10.0; add_child(h)
		if h.request(s + "manifest.json") == OK:
			var r: Array = await h.request_completed
			if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
				var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
				if j is Dictionary and int(j.get("build", 0)) > int(G.opz.get("_build", 0)): G.ui.notifica("È uscita la versione %s: arriverà da sola al prossimo avvio" % j.versione); h.queue_free(); return
		h.queue_free()
func mostra_menu() -> void: G.ui.menu_principale()

func nuova() -> void: G.dati = {"tappa": "risveglio", "incantesimi": [], "mappa": "isola", "monete": 0}; _entra()
func continua() -> void: G.dati = _leggi(); _entra()

func _entra() -> void:
	if _in: return
	_in = true; G.ui.chiudi(false); await G.ui.dissolvi(1.0, 0.8); G.suono.forzato = ""; G.suono.suona(""); G.cielo.scorre = true; var nu: bool = not G.dati.has("pos"); var mp: String = G.dati.get("mappa", "isola")
	if G.mondo == null or G.mondo.nome != mp: G.ui.caricamento("Le pagine si riordinano…"); G.ui.velo.color.a = 0.0; await _carica_mappa(mp); G.ui.velo.color.a = 1.0; G.ui.fine_caricamento()
	else: _ripulisci_mappa(); G.luoghi.svuota(); await get_tree().process_frame; G.luoghi.costruisci(mp); $fauna.carica(); G.vivo.carica(); G.erbario.carica(mp); if mp == "brumaria": G.scuola.costruisci()
	G.pg.mana_max = float(G.dati.get("mana_max", 100.0)); G.pg.vita_max = float(G.dati.get("vita_max", 100.0)); G.pg.vita = G.pg.vita_max; G.pg.mana = G.pg.mana_max; G.pg.bacchetta(int(G.dati.get("bacchetta", 0))); G.magia.scelto = G.dati.get("scelto", "lux"); G.magia.Arte.vecchi(); G.cielo.ora = float(G.dati.get("ora", 6.6)); G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0; G.pg.modo = "piedi"
	var pos: Vector3; var y := 0.0
	if nu: pos = G.luoghi.P.inizio; pos.y = G.alt(pos.x, pos.z) + 0.1; y = 0.9; G.cielo.tempesta = 0.8; G.cielo.ora = 6.3
	else: var a: Array = G.dati.pos; pos = Vector3(a[0], a[1] + 0.1, a[2]); y = float(G.dati.get("yaw", 0.0))
	_posa(pos, y); await _scalda()
	in_gioco = true; G.ui.hud.visible = true; if G.dati.has("barca") and (G.dati.barca as Array).size() == 3: G.barca.appari(Vector3(G.dati.barca[0], 0, G.dati.barca[1]), float(G.dati.barca[2]))
	else: G.barca.pronta = false; G.barca.visible = false
	var ib: bool = G.dati.get("in_barca", false) and G.barca.pronta
	if ib: G.pg.modo = "barca"
	_tesori(); G.storia.riprendi()
	# solo adesso, a mondo allestito: dentro la scuola le quote del terreno non valgono
	if not nu and String(G.dati.get("dentro", "")) != "" and G.scuola and not G.in_scuola() and G.dati.has("pos_dentro"): var q: Array = G.dati.pos_dentro; G.scuola.metti_dentro(String(G.dati.dentro), Vector3(q[0], q[1], q[2]), y - G.scuola.global_rotation.y)
	if ib: G.barca.sali()
	mouse(); G.ui.agg_incantesimi()
	if nu: await _risveglio()
	else: await G.ui.dissolvi(0.0, 1.4)
	_in = false

func _posa(p: Vector3, y: float) -> void:
	G.mondo.aggiorna(p, true); G.mondo.svuota_collisioni(); G.mondo.collisioni(p, true); G.flora.aggiorna(p, true); G.mare.segui(p); RenderingServer.global_shader_parameter_set("occhio", p + Vector3.UP * 1.6); G.pg.teletrasporta(p, y)

func calma(al_massimo := 1.6) -> void:
	## dietro al nero: aspetta che i fotogrammi tornino regolari, poi si puo' far vedere il mondo
	if G.prova: return
	var buoni := 0; var t0 := Time.get_ticks_msec(); var u := Time.get_ticks_usec(); var soglia := maxf(26.0, 1500.0 / maxf(Engine.get_frames_per_second(), 5.0))
	while buoni < 4 and Time.get_ticks_msec() - t0 < al_massimo * 1000.0:
		await get_tree().process_frame; var o := Time.get_ticks_usec(); buoni = buoni + 1 if (o - u) * 0.001 < soglia else 0; u = o

static var _scaldato := {}
func _scalda() -> void:
	## fa disegnare una volta tutto dietro al nero, cosi' la grafica non scatta alla prima magia
	var vero: bool = not G.prova or bool(G.opz.get("_scalda", false)); var n := Node3D.new(); add_child(n); G.pg.cam.make_current(); n.global_position = G.pg.cam.global_position + G.pg.guarda() * 6.0
	if vero:
		Fx.prepara(n); Mats.prepara_vivi(n); Fx.scoppio(n, Vector3.ZERO, Color(1, 0.5, 0.2), 0.5); Fx.fuoco(n, Vector3.ZERO, 0.5, false); Fx.cerchio(n, Color.WHITE, 0.5); Fx.vortice(n, Color.WHITE, 0.5); Fx.colonna(n, Color.WHITE, 2.0); G.magia.onda(n.global_position, Color.WHITE, 1.0)
		G.magia._vento_fx(n.global_position, G.pg.guarda()); G.magia.Saetta.colpo(n, n.global_position, n.global_position + Vector3.UP, Color(0.7, 0.85, 1.0), {"larga": 0.17, "rami": 5, "livelli": 5, "amp": 0.11, "dura": 0.40})
		for m in ["corpi/silente", "oggetti/pagina", "oggetti/cristallo1"]: var s := Mats.scena(m); n.add_child(s); s.scale = Vector3.ONE * 0.1
		if G.dati.get("cavallo", false) and G.mondo.nome == "brumaria": var ca := Mats.scena("creature/nuvola"); ca.visible = false; n.add_child(ca)
		# le creature che compaiono all'improvviso: una volta per mappa si preparano qui, nascoste
		if not _scaldato.has(G.mondo.nome) and int(G.opz.qualita) > 0: _scaldato[G.mondo.nome] = true; for t in ["lupo", "spaventapasseri", "vespa", "golem", "affogato"]: var e: Node3D = G.nemici.crea(t, n.global_position - Vector3.UP * 60.0); e.process_mode = Node.PROCESS_MODE_DISABLED; e.visible = false; n.tree_exiting.connect(func(): if is_instance_valid(e): e.queue_free())
	for i in (12 if vero else 3): await get_tree().process_frame
	if vero: await calma(2.5)
	n.queue_free()

func _risveglio() -> void:
	G.pg.fermo = true; G.pg.pitch = 1.1; G.suono.fai("s_tuono", -6)
	if not G.prova:
		if G.regia.si_puo(): await Scene.prologo(); G.pg.fermo = true; _segui_cam(G.pg.cam.global_position); await get_tree().create_timer(0.8).timeout
		else: await get_tree().create_timer(0.8).timeout
		for t in (Testi.INTRO if not G.regia.si_puo() else []): await _narra(t, 3.2)
		# le palpebre
		for q in [[0.55, 1.1], [1.0, 0.5], [0.25, 0.9], [0.85, 0.35], [0.0, 1.6]]: await G.ui.dissolvi(q[0], q[1])
	else: await G.ui.dissolvi(0.0, 0.05)
	var tw := G.pg.create_tween(); tw.tween_property(G.pg, "pitch", 0.0, 2.2).set_trans(Tween.TRANS_SINE); await tw.finished; G.pg.fermo = false; G.ui.titolo("Marea Arcana", "Prologo — Lo Scoglio di Nessuno"); G.ui.suggerisci("{passi} per muoverti · Mouse per guardarti attorno · {corri} per correre", 9.0)

func _ripulisci_mappa() -> void:
	in_gioco = false; G.pg.smonta(); if G.scuola and is_instance_valid(G.scuola): G.scuola.svuota()
	G.ui.rivale = {}; G.ui.quadrante = {}; G.ui.togli_pannello()
	inter.clear(); vicino = {}; guide.clear(); G.incarichi.svuota(); G.pesca.svuota(); segnalino = Vector3.INF; gara = {}; tesori.clear(); G.magia.svuota(); G.nemici.svuota(); G.suono.forzato = ""; if get_node_or_null("fauna"): $fauna.svuota()
	if G.lavori: G.lavori.svuota()
	if G.vivo: G.vivo.svuota()
	if G.folla: G.folla.svuota()

func _carica_mappa(nome: String) -> void:
	_ripulisci_mappa(); load("res://game/persone.gd").scorda(); Mats._pacchi.clear(); G.mondo = null; G.luoghi = null; G.isole = null; G.flora = null; G.scuola = null; G.storia.npc.clear()
	G.vivo = null; G.folla = null; G.lavori = null
	for q in ["mondo", "flora", "luoghi", "fauna", "scuola", "vivo", "folla", "lavori"]: var v := get_node_or_null(q); if v: remove_child(v); v.queue_free()
	await get_tree().process_frame
	var mk := func(p: String) -> Node: var n: Node = load("res://game/" + p + ".gd").new(); n.name = p; n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n); return n
	G.mondo = mk.call("mondo"); G.mondo.carica(nome); G.ui.progresso(0.35); await get_tree().process_frame; G.mare.collega(); G.luoghi = mk.call("luoghi"); G.luoghi.costruisci(nome)
	if nome == "brumaria": mk.call("scuola").costruisci(); load("res://game/mats.gd").prepara_scuola()
	G.ui.progresso(0.7); await get_tree().process_frame; G.flora = mk.call("flora"); applica_opzioni("scala"); G.flora.carica(); G.ui.progresso(0.9); await get_tree().process_frame; var f = mk.call("fauna"); f.carica(); G.vivo = mk.call("vivo"); G.vivo.carica(); G.erbario.carica(nome); G.folla = mk.call("folla"); if nome == "brumaria": G.folla.carica()
	G.lavori = mk.call("lavori")
	G.ui.progresso(1.0); var p: Vector3 = G.luoghi.P[("inizio" if nome == "isola" else "molo")]; _posa(p + Vector3.UP, 0.0)

func _narra(r: String, t: float) -> void:
	## una riga sul nero, letta ad alta voce: resta quanto serve
	var v: float = G.voci.di("Narratore", r, null, "scena"); t = maxf(t, v + 0.8); G.ui.titolo("", r, t - 1.6); await get_tree().create_timer(t).timeout

func viaggia(nome: String, righe: Array) -> void:
	## traversata fra le mappe
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 1.6); in_gioco = false; G.suono.forzato = "mare"; G.ui.hud.visible = false
	for r in (righe if not G.prova else []): await _narra(r, 3.6)
	var sud: bool = nome == "arcipelago"; var prima: bool = sud and not (G.dati.get("visti3", []) as Array).has("Un'isola")
	G.ui.caricamento("Rotta verso sud…" if sud else "Rotta per Brumaria…"); G.ui.velo.color.a = 0.0; await get_tree().process_frame; await _carica_mappa(nome); G.dati.mappa = nome; G.suono.forzato = "isole" if sud else "mare"; G.cielo.ora = 19.0 if prima else 7.4; G.cielo.tempesta = 0.0; G.cielo.tempesta_mira = 0.0; G.mare.forza_mira = 1.0; G.cielo.copertura = 0.42; var a: Vector3 = G.luoghi.P.arrivo; G.pg.modo = "piedi"; G.barca.appari(a, atan2(G.luoghi.P.molo.x - a.x, G.luoghi.P.molo.z - a.z) if sud else PI); _posa(Vector3(a.x, 2, a.z), 0.0); G.pg.modo = "barca"; if prima: G.mare.forza = 0.05; G.mare.forza_mira = 0.05
	await _scalda(); G.ui.velo.color.a = 1.0; G.ui.fine_caricamento()
	if nome == "brumaria" and not (G.dati.get("visti", []) as Array).has("Portolume"): await Scene.arrivo(); G.pg.fermo = true
	if prima: await Scene3.rotta_sud(); G.pg.fermo = true
	in_gioco = true; G.ui.hud.visible = true; _tesori(); G.storia.riprendi(); G.barca.sali(); G.barca.vel = 7.0; G.pg.fermo = false; salva(); G.ui.dissolvi(0.0, 2.2); G.ui.titolo("Libro Terzo" if prima else ("Le isole" if sud else "Brumaria"), "Le Isole Senza Nome" if prima else ("Dove le carte finivano" if sud else ("Libro Primo — Il nome nel mare" if G.storia.libro() == 1 else "Casa")), 4.0); _fine_mare()

func _fine_mare() -> void:
	await get_tree().create_timer(14.0).timeout
	if G.suono.forzato in ["mare", "isole"] and G.storia.attuale() != "muta3": G.suono.forzato = ""

func al_menu() -> void:
	salva(); get_tree().paused = false; G.ui.chiudi(false); await G.ui.dissolvi(1.0, 0.6); in_gioco = false; G.ui.hud.visible = false; get_tree().change_scene_to_file("res://game/gioco.tscn")

func visione(righe: Array, fine: Callable) -> void:
	G.pg.fermo = true; await G.ui.dissolvi(1.0, 1.2 if not G.prova else 0.02); var o: Vector3 = G.pg.global_position; var y: float = G.pg.yaw
	if G.regia.si_puo(): await Scene.visione(); _posa(o, y)
	else: for r in (righe if not G.prova else []): G.ui.titolo("", r, 2.6); await get_tree().create_timer(4.6).timeout
	await G.ui.dissolvi(0.0, 1.4 if not G.prova else 0.02); G.pg.fermo = false; fine.call()

func finale() -> void:
	G.suono.forzato = "astralba"; G.dati.finito = true; G.pg.fermo = true; if int(G.opz.get("difficolta", 1)) == 2: G.dati.duro = true
	await get_tree().create_timer(0.6).timeout
	if G.regia.si_puo(): await Scene.finale_primo()
	else: for r in (Testi.FINALE if not G.prova else []):
		if r != Testi.FINALE[-1]: await _narra(r, 5.4)
		else: G.ui.titolo(r, "Fine del Libro Primo", 3.2); await get_tree().create_timer(5.4).timeout
	G.pg.fermo = false; G.suono.forzato = ""; G.storia.avanti(); G.ui.suggerisci("Volatus: seleziona la scopa e premi {lancia} per volare (all'aperto)", 9.0)

func svieni() -> void:
	G.pg.fermo = true; G.pg.smonta(); G.suono.fai("s_dissolvi", 0, 0.6); await G.ui.dissolvi(1.0, 0.9); G.nemici.svuota(""); G.pg.vita = G.pg.vita_max; G.pg.mana = G.pg.mana_max; var p: Vector3 = _rinascita(); if G.pg.modo == "scopa": G.pg.scendi_scopa()
	G.pg.modo = "piedi"
	if G.in_scuola(): G.pg.teletrasporta(p, G.pg.yaw)
	else: _posa(p, G.pg.yaw)
	if G.mondo.nome == "arcipelago": _barca_vicina(p)
	for i in 4: await get_tree().process_frame
	await calma()
	if G.storia.has_method("svenuto"): G.storia.svenuto()
	await G.ui.dissolvi(0.0, 1.0); G.pg.fermo = false; G.ui.diario(["Hai perso i sensi. Io no: ho fatto la guardia.", "Riproviamo. Magari stavolta con lo scudo.", "Lux li acceca. Lo dico perché ci tengo a noi."][randi() % 3])
func _rinascita() -> Vector3:
	if G.in_scuola(): return G.scuola.rinascita()
	var b: Vector3 = G.pg.sicuro; var bd := 1e18; var c := []
	if G.mondo.nome == "isola": c = ["inizio", "rune", "tobia", "tempio", "rovi", "vento", "faro"]
	elif G.mondo.nome == "arcipelago": c = ["piazza", "tartaruga", "cimitero", "fornace", "casa", "isoletta0", "isoletta1", "isoletta2", "isoletta3", "isoletta4", "isoletta7", "isoletta8", "isoletta9"]
	else: c = ["portolume", "colledoro", "mulino", "caccia", "fonte", "madre", "cerchio", "strega", "campo", "monastero", "borgosalice", "cancello", "rovine", "bivio", "naufragio"]
	for k in c: var v: Vector3 = G.luoghi.P[k] + Vector3(4.5, 0, 6.5); var d := v.distance_squared_to(G.pg.global_position); if d < bd: bd = d; b = v
	b.y = G.alt(b.x, b.z) + 0.3; return b
func _barca_vicina(p: Vector3) -> void:
	## sulle isole senza barca non si va da nessuna parte: aspetta sempre alla riva piu' vicina
	var best := Vector3.INF; var bd := 1e9
	for k in 32:
		var d := Vector3(cos(k * TAU / 32), 0, sin(k * TAU / 32)); var r := 6.0
		while r < 260.0 and r < bd:
			var q := p + d * r
			if G.alt(q.x, q.z) < -1.4 and G.alt(q.x + d.x * 5.0, q.z + d.z * 5.0) < -1.4: bd = r; best = q + d * 1.5; break
			r += 3.0
	if best != Vector3.INF: G.barca.appari(Vector3(best.x, 0, best.z), atan2(best.x - p.x, best.z - p.z)); G.barca.ripara()
func sblocca() -> void:
	await G.ui.dissolvi(1.0, 0.4)
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	G.pg.modo = "piedi"
	if G.in_scuola(): G.pg.teletrasporta(_rinascita(), G.pg.yaw)
	else: var p := _rinascita(); _posa(p, G.pg.yaw); if G.mondo.nome == "arcipelago": _barca_vicina(p)
	await calma(); await G.ui.dissolvi(0.0, 0.6); G.pg.fermo = false

# ---------- interazioni
func interagibile(id: String, n: Variant, r: float, t: String, f: Callable, alto := 0.0) -> void: togli_interagibile(id); inter.append({"id": id, "n": n, "r": r, "t": t, "f": f, "a": alto})
func cambia_testo(id: String, t: String) -> void:
	for x in inter: if x.id == id: x.t = t
func togli_interagibile(id: String) -> void: inter = inter.filter(func(x): return x.id != id)
func ha_interagibile(id: String) -> bool: return inter.any(func(x): return x.id == id)
func _pi(x: Dictionary) -> Vector3: return x.n.global_position if x.n is Node3D else x.n

func _cerca() -> void:
	vicino = {}; if G.pg.fermo or not in_gioco: G.ui.lab_prompt.text = ""; return
	if G.pg.modo == "barca": vicino = {"id": "scendi", "t": "Scendi dalla barca" if absf(G.barca.vel) < 2.5 else "", "f": G.barca.scendi}; _rotta(G.barca.global_position)
	elif G.pg.modo == "bordo": vicino = {"id": "scendi", "t": "Scendi dalla barca", "f": G.insieme.scendi}; _rotta(G.pg.global_position)
	else:
		var o: Vector3 = G.pg.global_position + Vector3(0, 1.0, 0); var d: Vector3 = G.pg.guarda(); var m := -1e9
		for x in inter:
			if typeof(x.n) == TYPE_OBJECT and not is_instance_valid(x.n): continue
			var v: Vector3 = _pi(x) + Vector3(0, x.a, 0) - G.pg.cam.global_position; var dist: float = (_pi(x) - o).length() - (1.0 if x.a > 0.0 else 0.0); if absf(v.y) < 3.5: dist = Vector2(v.x, v.z).length()
			if dist < x.r + 0.6: var s := v.normalized().dot(d) * 5.0 - dist * 0.3; if s > m: m = s; vicino = x
		if G.barca.pronta and G.barca.global_position.distance_to(G.pg.global_position) < 6.2:      # con qualcuno di fianco sul molo decide lo sguardo
			var v: Vector3 = G.barca.global_position + Vector3(0, 0.8, 0) - G.pg.cam.global_position; if vicino.is_empty() or v.normalized().dot(d) * 5.0 - Vector2(v.x, v.z).length() * 0.3 > m: vicino = {"id": "sali", "t": "Sali sulla barca", "f": G.barca.sali}
		if G.insieme.vivo(): var q: Dictionary = G.insieme.invito(); if not q.is_empty(): vicino = q
	G.ui.lab_prompt.text = "" if vicino.is_empty() or vicino.t == "" else G.tt("[{usa}]  ") + G.tt(vicino.t)

func _rotta(o: Vector3) -> void:
	## ai bordi del mare si cambia mappa
	if not G.storia.has_method("rotte"): return
	var r: Dictionary = G.storia.rotte(); if r.is_empty(): return
	if Vector2(o.x - r.p.x, o.z - r.p.z).length() < 150.0: vicino = {"id": "rotta", "t": "Fai rotta per " + r.nome, "f": func(): viaggia(r.mappa, r.righe)}
func usa() -> void: if not vicino.is_empty() and not G.pg.fermo: var x := vicino; vicino = {}; G.suono.fai("s_clic", -10); G.pg.braccia.gesto("prendi"); x.f.call()

func mouse() -> void: if in_gioco and G.ui.schermo == null and not G.prova: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func schermo_chiuso() -> void: get_tree().paused = false; if in_gioco: mouse(); G.pg.fermo = not G.ui.dial.is_empty()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("schermo"): G.opz.schermo = 1 - int(G.opz.schermo); applica_opzioni("schermo"); salva_opzioni(); return
	if not in_gioco:
		if e.is_action_pressed("ui_cancel") and G.ui.nome_schermo in ["opzioni", "comandi", "crediti", "partite", "conferma", "rapporto"]: salva_opzioni(); G.ui._torna("menu")
		return
	if _foto: return
	var s: String = G.ui.nome_schermo
	if G.pesca and G.pesca.stato != "" and s == "": G.pesca.tasto(e); return
	if e.is_action_pressed("ui_cancel"):
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B and s == "" : if G.ui.dial.is_empty() and not G.pg.fermo: return      # B in gioco e' un comando, non la pausa
		if s in ["pagina", "nome"]: return
		if s != "":
			if s in ["opzioni", "comandi", "rapporto"]: G.ui._torna("pausa")
			else: G.ui.chiudi()
		elif G.ui.dial.is_empty(): G.ferma(); G.ui.menu_pausa()
		return
	if s != "":
		if (e.is_action_pressed("mappa") and s == "mappa") or (e.is_action_pressed("diario") and s == "diario"): G.ui.chiudi()
		return
	if not G.ui.dial.is_empty():
		if e.is_action_pressed("usa") or e.is_action_pressed("salta") or e.is_action_pressed("lancia"): G.ui.avanza(); get_viewport().set_input_as_handled()
		elif e is InputEventKey and e.pressed and G.ui.dial.scelta and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_6: var k: int = e.physical_keycode - KEY_1; if k < G.ui.dial.righe[G.ui.dial.k].scelte.size(): G.ui._scegli(k)
		return
	if G.pg.fermo: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: var m: float = 0.0022 * float(G.opz.mouse) * G.occhio.dolce(); G.pg.gira(Vector2(e.relative.x * m, e.relative.y * m * (-1.0 if G.opz.inverti else 1.0)))
	elif e.is_action_pressed("lancia") and G.occhio.attivo(): G.occhio.segna()
	elif e.is_action_pressed("lancia"): G.magia.premi()
	elif e.is_action_released("lancia"): G.magia.rilascia()
	elif e.is_action_pressed("scaglia"): G.magia.destro()
	elif e.is_action_pressed("usa"): usa()
	elif e.is_action_pressed("cavallo"): G.pg.monta()
	elif e.is_action_pressed("schiva"): G.pg.schiva()
	elif e.is_action_pressed("infuso"): G.pg.bevi()
	elif e.is_action_pressed("pozioni"): G.erbario.borsa()
	elif e.is_action_pressed("foto"): foto()
	elif e.is_action_pressed("rapporto"): G.rapporto.scatta(); G.ferma(); G.rapporto.mostra(G.ui, "pausa")
	elif e.is_action_pressed("mappa"): G.ferma(); G.ui.mostra_mappa()
	elif e.is_action_pressed("diario"): G.ferma(); G.ui.mostra_diario()
	elif e.is_action_pressed("gesti") and G.insieme.vivo(): G.insieme.ui.gesti()
	elif e.is_action_pressed("parla") and G.insieme.vivo(): G.insieme.ui.scrivi()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: _rotella(1)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _rotella(-1)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9: G.magia.scegli(G.magia.ORDINE[e.physical_keycode - KEY_1])
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] and G.occhio.attivo(): G.occhio.rotella(-1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]: G.magia.ruota(-1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)

func _rotella(v: int) -> void:
	if G.occhio.attivo(): G.occhio.rotella(v)
	elif G.magia.preso: G.magia.dist_preso = clampf(G.magia.dist_preso + 0.6 * v, 2.5, 12.0)
	else: G.magia.ruota(-v)

func brano_zona() -> String:
	if G.in_scuola(): return {"cripta": "cripta", "muto": "cripta"}.get(G.scuola.dentro, "scuola")
	if G.isole: return G.isole.brano()
	if G.cielo.interno > 0.6 or _zona == "astralba": return "astralba"
	if G.pg.modo in ["barca", "bordo"]: return "mare"
	return {"isola": "isola", "paese": "villaggio", "borgo": "villaggio", "selva": "selva", "palude": "palude", "monte": "montagna", "rete": "villaggio", "vento": "villaggio", "cenere": "villaggio", "alba": "villaggio"}.get(_zona, "isola")

func _process(dt: float) -> void:
	if G.mondo == null or G.pg == null: return
	if not in_gioco:
		if G.ui.nome_schermo in ["menu", "opzioni", "comandi", "crediti", "conferma", "partite", "rapporto"]: # panorama del menu
			_menu_cam += dt * 0.012; var a := 2.05 + sin(_menu_cam) * 0.25; var c := Vector3(20, 20, -40); var p := Vector3(cos(a) * 395, 21 + sin(_menu_cam * 2.0) * 3, sin(a) * 395); G.pg.set_process(false); G.pg.braccia.visible = false; G.pg.cam.look_at_from_position(p, c + Vector3(-60, 12, 0)); G.pg.cam.fov = 58; _segui_cam(p)
		return
	if not G.pg.is_processing() and G.ui.nome_schermo == "": G.pg.set_process(true)
	if get_tree().paused: return
	# nelle scene filmate il dettaglio sta dove guarda la scena
	var o: Vector3 = G.pg.cam.global_position if G.vista == Vector3.INF else G.vista; _segui_cam(o); G.mondo.collisioni(G.pg.global_position); _fr += 1; _t_glob += dt; G.dati["tempo"] = float(G.dati.get("tempo", 0.0)) + dt; _fluido(dt); G.rapporto.misura(dt); _conti(dt)
	if G.dati.has("ricordo"): Ricordi.passo(dt)
	if _fr % 6 == 0: _cerca()
	_zone(dt); _gara(dt); _tesori_vicini(dt); _t_salva -= dt
	if _t_salva <= 0.0 and not G.pg.fermo and G.suono.combatti <= 0.0 and G.ui.dial.is_empty(): _t_salva = 60.0; salva()
	# levetta destra
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if j.length() > 0.18 and not G.pg.fermo: G.pg.gira(j * dt * 2.6 * float(G.opz.mouse) * G.occhio.dolce())

var _dov := Vector3.INF
var _t_conti := 0.0
var _t_med := 0.0
func _conti(dt: float) -> void:
	## strada fatta per mare, in volo, a cavallo; minuti sott'acqua; medaglie nuove
	_t_conti += dt; if _t_conti < 0.5: return
	var p: Vector3 = G.barca.global_position if G.pg.modo == "barca" else G.pg.global_position; var l := Vector2(p.x - _dov.x, p.z - _dov.z).length() if _dov != Vector3.INF else 0.0; _dov = p
	if l < 45.0:
		if G.pg.modo == "bordo": G.dati["km_bordo"] = float(G.dati.get("km_bordo", 0.0)) + l / 1000.0
		var k := "km_mare" if G.pg.modo in ["barca", "bordo"] else ("km_volo" if G.pg.modo == "scopa" else ("km_sella" if G.pg.sella else ""))
		if k != "" and l > 0.05: G.dati[k] = snappedf(float(G.dati.get(k, 0.0)) + l * 0.001, 0.0001)
	if G.pg.immerso: G.dati["t_fondo"] = snappedf(float(G.dati.get("t_fondo", 0.0)) + _t_conti, 0.1)
	_t_med += _t_conti; _t_conti = 0.0
	if _t_med < 1.5 or G.regia.attiva or not G.ui.dial.is_empty() or G.ui.schermo != null: return
	_t_med = 0.0; Traguardi.controlla(); if not is_instance_valid(G.ui._med): Traguardi.mostra_prossima()

var _ult_o := Vector3.ZERO
func _segui_cam(o: Vector3) -> void:
	RenderingServer.global_shader_parameter_set("occhio", o); RenderingServer.global_shader_parameter_set("giocatore", G.pg.global_position)
	if G.in_scuola(): return
	var salto := o.distance_squared_to(_ult_o) > 3600.0; _ult_o = o            # dopo uno stacco il mondo attorno si prepara tutto insieme
	G.mondo.aggiorna(o, salto); G.flora.aggiorna(o, salto); G.mare.segui(o); G.cielo.meteo(o, G.mondo.bioma(o.x, o.z).b)

func _zone(dt: float) -> void:
	_tz -= dt
	if _tz > 0.0 or G.regia.attiva: return      # nelle scene il tempo lo decide la scena
	_tz = 0.5
	if G.in_scuola(): _zona = "astralba"; G.cielo.interno = 1.0; G.cielo.tempesta_mira = 0.0; G.cielo.nebbia_mira = 0.0; _entrato(true); return
	if G.isole: G.cielo.interno = 0.0; G.cielo.aurora = 0.0; G.isole.zona(G.pg.global_position); return
	var o: Vector3 = G.pg.global_position; var z := ""; var b: Color = G.mondo.bioma(o.x, o.z); var P: Dictionary = G.luoghi.P; var dd := func(n: String) -> float: return Vector2(o.x - P[n].x, o.z - P[n].z).length()
	if G.mondo.nome == "isola": z = "isola"
	elif dd.call("astralba") < 105.0 and o.y > 85.0: z = "astralba"
	elif dd.call("portolume") < 225.0 or dd.call("colledoro") < 160.0: z = "paese"
	elif dd.call("borgosalice") < 115.0: z = "borgo"
	elif dd.call("retequieta") < 120.0: z = "rete"
	elif dd.call("ventolana") < 125.0: z = "vento"
	elif dd.call("cenerbosco") < 105.0: z = "cenere"
	elif dd.call("ultimalba") < 125.0: z = "alba"
	elif b.g > 0.4: z = "palude"
	elif b.b > 0.35 or o.y > 125.0: z = "monte"
	elif dd.call("selva") < 480.0 or b.r > 0.45: z = "selva"
	if z != _zona:
		_zona = z; var vi: Array = G.dati.get("visti", []); var nn: String = {"paese": "Portolume" if dd.call("portolume") < 225.0 else "Colledoro", "borgo": "Borgosalice", "palude": "Fangombra", "monte": "Brinalba", "selva": "Valle d'Ambra" if b.r > 0.45 else "Selva Sussurrante", "astralba": "Astralba", "rete": "Retequieta", "vento": "Ventolana", "cenere": "Cenerbosco", "alba": "Ultimalba"}.get(z, "") if G.mondo.nome == "brumaria" else ""
		if nn != "" and not vi.has(nn): vi.append(nn); G.dati.visti = vi; G.ui.titolo(nn, {"Portolume": "Il porto delle lanterne", "Colledoro": "I campi che cantano", "Borgosalice": "Il paese dei maghi", "Fangombra": "La palude che ricorda", "Brinalba": "Il tetto del mondo", "Valle d'Ambra": "L'autunno che non finisce", "Selva Sussurrante": "Non lasciare il sentiero", "Astralba": "Scuola di Magia, dall'Anno della Prima Marea", "Retequieta": "Il paese che aspetta la marea", "Ventolana": "Cinque mulini sul filo del vento", "Cenerbosco": "Dove il fuoco dorme sottoterra", "Ultimalba": "Il primo sole, prima di tutti"}[nn], 2.6)
	# dentro alla Sala Grande o nelle botteghe
	var dentro := 0.0
	if G.mondo.nome == "brumaria":
		var l: Vector3 = G.luoghi.nodi.castello.to_local(o); if absf(l.x) < 8.5 and l.z < -9.4 and l.z > -54.5 and l.y > -2: dentro = 1.0
		for q in ["taverna", "bottega", "emporio"]: var v: Vector3 = G.luoghi.nodi[q].to_local(o); if absf(v.x) < (3.8 if q == "taverna" else 2.8) and absf(v.z) < (5.8 if q == "taverna" else 3.8) and v.y < 4: dentro = 1.0
		for q in G.luoghi.CASE: var v: Vector3 = G.luoghi.nodi[q].to_local(o); if absf(v.x) < G.luoghi.CASE[q][0] and absf(v.z) < G.luoghi.CASE[q][1] and v.y > -1.0 and v.y < 4.0: dentro = 1.0
	var tw := create_tween(); tw.tween_property(G.cielo, "interno", dentro, 0.45); _entrato(dentro > 0.5)
	G.cielo.aurora = move_toward(G.cielo.aurora, 0.9 if (o.z < -500.0 and G.mondo.nome == "brumaria") else 0.0, 0.05)
	# il tempo cambia da solo, tranne nelle scene
	if G.storia.attuale() not in ["varco", "risveglio", "volo", "stelle", "creature", "festa", "colazione"]: var k := sin(_t_glob * 0.0061 + 1.3) * sin(_t_glob * 0.0023); G.cielo.tempesta_mira = smoothstep(0.62, 0.92, k) * 0.75; G.cielo.copertura = 0.40 + 0.16 * sin(_t_glob * 0.004); G.mare.forza_mira = 1.0 + G.cielo.tempesta_mira * 0.8
	elif G.storia.attuale() == "risveglio": G.cielo.tempesta_mira = 0.25
	elif G.storia.attuale() != "varco": G.mare.forza_mira = 1.0
	if G.mondo.nome == "brumaria" and b.g > 0.5 and G.storia.attuale() not in ["drago", "difesa"]: G.cielo.nebbia_mira = 0.55
	elif G.cielo.nebbia_mira == 0.55: G.cielo.nebbia_mira = 0.0

func _entrato(si: bool) -> void:
	if not si: return
	G.pg.smonta()
	if G.pg.modo == "scopa": G.pg.scendi_scopa()

# ---------- tesori: stelle, forzieri, bottiglie, pietre-guida
func _tesori() -> void:
	if G.isole: G.isole.tesori(); return
	if G.mondo.nome != "brumaria": return
	var rg := RandomNumberGenerator.new(); rg.seed = 2024; var P: Dictionary = G.luoghi.P; var n := 0
	while n < 24:
		var p := Vector3(rg.randf_range(-1700, 1700), 0, rg.randf_range(-1500, 1300)); p.y = G.alt(p.x, p.z)
		if p.y < 4.0 or p.y > 300.0 or G.mondo.normale(p.x, p.z).y < 0.88 or tesori.any(func(t): return t.pos.distance_to(p) < 260.0): continue
		_tesoro("stella", n, p + Vector3(0, 1.3, 0)); n += 1
	var f := [["portolume", 40, -12], ["faro", 7, 10], ["colledoro", 44, 12], ["caccia", -11, 5], ["madre", -14, 12], ["cerchio", 5, -13], ["fonte", 8, -9], ["strega", -14, 6], ["ninfee", 6, 6], ["ambra", 12, -10], ["rovine", -20, 6], ["campo", -12, -6], ["monastero", 14, -20], ["drago", -30, 26], ["borgosalice", -34, 30], ["isolotto", 4, 5], ["isola1", -6, 9], ["isola2", 8, 10]]
	for k in f.size(): var b: Vector3 = P[f[k][0]]; var p := Vector3(b.x + f[k][1], 0, b.z + f[k][2]); p.y = G.alt(p.x, p.z); _tesoro("forziere", k, p)
	var bo := [["naufragio", -30, 40], ["isola3", 20, 10], ["isola2", -40, 60], ["isola1", 60, 30], ["faro", 50, 30], ["molo", 70, -6], ["lago", 190, 60], ["arrivo", 0, 0]]
	for k in bo.size():
		var b: Vector3 = P[bo[k][0]]; var p := Vector3(b.x + bo[k][1], 0, b.z + bo[k][2]); var best := p; var bd := 1e9
		for i in 400: var a := i * 2.4; var r := sqrt(i) * 7.0; var q := Vector3(p.x + cos(a) * r, 0, p.z + sin(a) * r); var h: float = G.alt(q.x, q.z); if h > 0.35 and h < 1.6 and r < bd: bd = r; best = Vector3(q.x, h, q.z)
		if bd < 1e8: _tesoro("bottiglia", k, best)
	for q in [["portolume", "Portolume", 12, 20], ["colledoro", "Colledoro", 12, -16], ["caccia", "Selva Sussurrante", 10, 6], ["madre", "Quercia Madre", 18, -12], ["strega", "Fangombra", -9, -10], ["ambra", "Valle d'Ambra", -8, 8], ["rovine", "Vetusta", 14, 16], ["monastero", "Monastero di Brinalba", -10, 16], ["borgosalice", "Borgosalice", 12, 22], ["cancello", "Cancello di Astralba", 12, 12], ["retequieta", "Retequieta", 13, -10], ["ventolana", "Ventolana", -13, -9], ["cenerbosco", "Cenerbosco", 14, -6], ["ultimalba", "Ultimalba", -20, -8], ["isolotto", "Isolotto del lago", -5, 4], ["naufragio", "Costa del Naufrago", 8, -8], ["isola2", "Isola del Sonno", 10, -14]]:
		var b: Vector3 = P[q[0]]; var p := Vector3(b.x + q[2], 0, b.z + q[3]); p.y = G.alt(p.x, p.z); var m: Node3D = G.luoghi.metti("oggetti/menhir", p.x, p.z, 30, -0.2, 0.8, 500); var g := {"id": q[0], "nome": q[1], "pos": p, "nodo": m, "accesa": false}; guide.append(g); if (G.dati.get("guide", []) as Array).has(q[0]): _accendi_guida(g)
const DOVE_T := {"stella": "stelle", "forziere": "forzieri", "bottiglia": "bottiglie", "bott3": "bottiglie3", "forz3": "forzieri3"}
func _tesoro(t: String, k: int, p: Vector3) -> void: tesori.append({"t": t, "k": k, "pos": p, "nodo": null, "preso": (G.dati.get(DOVE_T[t], []) as Array).any(func(x): return int(x) == k)})
func _accendi_guida(g: Dictionary) -> void:
	if g.accesa: return
	g.accesa = true; var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(2, 3.2, "rune.webp", Color(0.45, 0.85, 1.0)), 0.9); g.nodo.add_child(q); q.position.y = 1.9; Fx.magia_aria(g.nodo, Color(0.35, 0.8, 1.0), 0.9, 16); G.luoghi.luce(g.nodo, Vector3(0, 1.6, 0), Color(0.35, 0.8, 1.0), 1.6, 7.0, true)
var _tt := 0.0
func _tesori_vicini(dt: float) -> void:
	_tt -= dt
	if _tt > 0.0: return
	_tt = 0.4; var o: Vector3 = G.pg.global_position
	for t in tesori:
		var d: float = t.pos.distance_to(o); var id := "tes_%s%d" % [t.t, t.k]
		if t.preso: pass
		elif d < 150.0 and t.nodo == null:
			var n := Node3D.new(); G.luoghi.add_child(n); n.global_position = t.pos; t.nodo = n
			match t.t:
				"stella":
					var m := Mats.scena("oggetti/stella"); n.add_child(m)
					for q in m.find_children("*", "MeshInstance3D", true, false): q.material_override = Mats.piatto(Color(1.0, 0.88, 0.5), "", 0.3, 0.0, 2.2)
					m.position.y = -0.25; m.create_tween().set_loops().tween_property(m, "rotation:y", TAU, 4.0).from(0.0); Fx.magia_aria(n, Color(1.0, 0.85, 0.5), 0.6, 16); Fx.colonna(n, Color(1.0, 0.85, 0.5, 0.35), 24.0, 0.35); interagibile(id, n, 2.4, "Raccogli la stella caduta", _prendi.bind(t))
				"forziere", "forz3": var m := Mats.scena("oggetti/forziere"); n.add_child(m); Fx.magia_aria(n, Color(1.0, 0.8, 0.4), 0.6, 8); interagibile(id, n, 2.6, "Apri il forziere", _prendi.bind(t), 0.5)
				"bottiglia", "bott3": var m := Mats.scena("oggetti/pozione2"); n.add_child(m); m.scale = Vector3.ONE * 1.6; m.rotation_degrees = Vector3(0, 40, 75); m.position.y = 0.12; Fx.magia_aria(n, Color(0.6, 0.9, 1.0), 0.5, 10); interagibile(id, n, 2.4, "Leggi il messaggio nella bottiglia", _prendi.bind(t))
		elif d > 190.0 and t.nodo: t.nodo.queue_free(); t.nodo = null; togli_interagibile(id)
	for g in guide:
		if not g.accesa and g.pos.distance_to(o) < 13.0:
			var l: Array = G.dati.get("guide", []); l.append(g.id); G.dati.guide = l; _accendi_guida(g); G.suono.fai("s_stella", -4); G.magia.onda(g.pos + Vector3.UP, Color(0.35, 0.8, 1.0), 9.0); G.ui.notifica("Pietra-guida risvegliata: %s. Dalla mappa ({mappa}) puoi tornare qui." % g.nome)
func _prendi(t: Dictionary) -> void:
	togli_interagibile("tes_%s%d" % [t.t, t.k]); t.preso = true; var kk: String = DOVE_T[t.t]; var l: Array = G.dati.get(kk, []); l.append(t.k); G.dati[kk] = l; var n: Node3D = t.nodo
	match t.t:
		"stella":
			G.suono.fai("s_stella", -1); Fx.scoppio(G.luoghi, t.pos, Color(1, 0.85, 0.5), 1.2); if n: n.queue_free()
			if l.size() % 4 == 0: G.pg.mana_max += 10; G.dati.mana_max = G.pg.mana_max; G.ui.notifica("Stella caduta %d/24 — il tuo mana cresce: +10" % l.size())
			else: G.ui.notifica("Stella caduta %d/24" % l.size())
			if l.size() == 24: G.ui.titolo("Tutte le stelle", "Il cielo ringrazia, e tu pure", 3.0)
		"forziere", "forz3":
			G.suono.fai("s_forziere", -2)
			if n:
				for c in n.get_children(): c.queue_free()
				n.add_child(Mats.scena("oggetti/forziere_ap"))
			monete(8 + (t.k * 7) % 11); if t.k % 6 == 5: G.pg.vita_max += 10; G.dati.vita_max = G.pg.vita_max; G.ui.notifica("Amuleto di corallo: +10 vita")
		"bottiglia":
			G.suono.fai("s_pagina", 0)
			if n: n.queue_free()
			G.ui.dialogo(null, [["Messaggio", BOTTIGLIE[t.k]]], Callable()); monete(3)
		"bott3":
			G.suono.fai("s_pagina", 0)
			if n: n.queue_free()
			G.ui.notifica("Bottiglia %d di 10" % l.size()); G.ui.dialogo(null, [Testi3.BOTTIGLIE[t.k]], _letta.bind(l.size()))
	salva()
func _letta(n: int) -> void:
	if n == 1: G.ui.diario("Questa calligrafia… storta, veloce, con le «g» che sembrano lumache. È la tua.")
	elif n == 10: G.ui.diario("Tutte e dieci. Diglielo, a Marea.")
func monete(n: int) -> void:
	if n > 0 and G.erbario.ha("fortuna"): n *= 2
	G.dati.monete = int(G.dati.get("monete", 0)) + n; G.ui.notifica("+%d monete" % n)

func negozio(id: String) -> void:
	var m := int(G.dati.get("monete", 0)); var v := []; var po := int(G.dati.get("potere", 0)); var vi := int((float(G.dati.get("vita_max", 100.0)) - 100.0) / 10.0)
	var amico: bool = G.lavori != null and G.lavori.amico(G.pg.global_position) >= 2      # chi e' di casa paga meno
	var compra := func(costo: int, f: Callable): G.dati.monete = m - (int(ceil(costo * 0.85)) if amico else costo); f.call(); G.suono.fai("s_forziere", -4); G.ui.chiudi(); salva()
	var posto: bool = G.lavori != null and G.lavori.mappe().size() < 3
	var tubo := func(costo: int) -> Array: return ["Cannocchiale", -1 if G.dati.get("cannocchiale", false) else costo, func(): compra.call(costo, func(): G.dati.cannocchiale = true; G.ui.notifica("Cannocchiale: tieni premuto {cannocchiale}, e segna sulla carta quello che vedi")), "Per vedere i guai prima che loro vedano te. Quello che inquadri si può segnare sulla carta."]
	if id == "merc": v = [["Stivali del viandante", -1 if G.dati.get("stivali", false) else 18, func(): compra.call(18, func(): G.dati.stivali = true; G.ui.notifica("Stivali del viandante: corri il 12% più veloce")), "Camminano volentieri. Corrono anche di più."], ["Cuore di corallo", 14 + vi * 6 if vi < 6 else -1, func(): compra.call(14 + vi * 6, func(): G.pg.vita_max += 10; G.dati.vita_max = G.pg.vita_max; G.ui.notifica("+10 vita")), "Dieci punti vita in più, per sempre."], tubo.call(22), ["Mappa del tesoro", 16 if posto else -1, func(): compra.call(16, func(): G.lavori.nuova_mappa()), "Usata. La X, però, è ancora buona.", "prima finisci le tue"]]
	elif id == "mappe": v = [["Mappa del tesoro", 12 if posto else -1, func(): compra.call(12, func(): G.lavori.nuova_mappa()), "Segna una X vera su un posto vero. Il resto tocca a te. Al massimo tre per volta.", "prima finisci le tue"], ["Una soffiata", 8 if not _mancante().is_empty() else -1, func(): compra.call(8, func(): _soffiata()), "Il forziere, la stella o il messaggio più vicino che ti manca: una croce sulla carta, e nessuna domanda.", "hai già trovato tutto"], tubo.call(15)]
	elif id == "erbe":
		var nuove: Array = G.erbario.T.POZIONI.keys().filter(func(p): return not G.erbario.dati().ricette.has(p))
		v = [["Un mazzetto misto", 9, func(): compra.call(9, func(): for i in 3: G.erbario.metti(G.erbario.T.ORDINE[randi() % 7], 1)), "Tre erbe pescate a caso dal grembiule. Il grembiule ha buon gusto."], ["Un cesto di erbe scomode", 18, func(): compra.call(18, func(): for q in ["brina", "luna", "radice"]: G.erbario.metti(q, 1)), "Una foglia di brina, un sasso di luna, una radice brontolona. Le ho prese io, tu non hai le ginocchia adatte."],
			["Una ricetta macchiata di tè", 26 if not nuove.is_empty() else -1, func(): compra.call(26, func(): G.dati.ricette.append(nuove[0]); G.ui.notifica(G.Lingua.gia(G.t("Ricetta imparata: %s") % G.t(G.erbario.T.POZIONI[nuove[0]].n)))), "Una pozione che ancora non sai, scritta con la mia calligrafia migliore. È la peggiore del paese.", "le sai già tutte"]]
	else: v = [["Cera per bacchette", 20 + po * 12 if po < 4 else -1, func(): compra.call(20 + po * 12, func(): G.dati.potere = po + 1; G.ui.notifica("Incantesimi più potenti: +10%")), "Lucida il legno e il carattere."], ["Cristallo di marea", 16, func(): compra.call(16, func(): G.pg.mana_max += 5; G.dati.mana_max = G.pg.mana_max; G.ui.notifica("+5 mana")), "Cinque punti mana in più, per sempre."]]
	if amico: for q in v: if int(q[1]) > 0: q[1] = int(ceil(int(q[1]) * 0.85))
	G.pg.fermo = true; G.ui.negozio({"merc": "La bancarella di Zeno", "mappe": "Le mappe di Nonno Bussola", "erbe": "Il grembiule di Nonna Ghianda"}.get(id, "Zolfanella & Figlie, articoli magici"), v)

func _mancante() -> Dictionary:
	## il tesoro piu' vicino che ancora manca, e che non ha gia' una croce sulla carta
	var o: Vector3 = G.pg.global_position; var m := {}; var d0 := 1e9; var l: Array = load("res://game/carta.gd").segni()
	for t in tesori:
		if t.preso or not t.t in ["stella", "forziere", "forz3", "bottiglia", "bott3"]: continue
		var d := Vector2(t.pos.x - o.x, t.pos.z - o.z).length(); if d < d0 and not l.any(func(s): return Vector2(s[0] - t.pos.x, s[1] - t.pos.z).length() < 6.0): d0 = d; m = t
	return m
func _soffiata() -> void:
	var t := _mancante(); if t.is_empty(): return
	load("res://game/carta.gd").appunta(t.pos, 2); segna(t.pos); G.ui.notifica({"stella": "Una croce nuova sulla carta: una stella caduta", "forziere": "Una croce nuova sulla carta: un forziere", "forz3": "Una croce nuova sulla carta: un forziere"}.get(t.t, "Una croce nuova sulla carta: un messaggio in bottiglia"))
func segna(p: Vector3) -> void: segnalino = p
func salta_a(g: Dictionary) -> void:
	get_tree().paused = false; if G.in_scuola() and not G.ui.Pianta.libero(): G.ui.suggerisci("Non adesso: prima finisci quello che stai facendo", 3.0); return
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	G.pg.fermo = true; G.suono.fai("s_nexus", -2, 0.8); await G.ui.dissolvi(1.0, 0.6); if G.in_scuola(): G.scuola.metti_fuori(g.pos, G.pg.yaw); G.pg.modo = "piedi"; var p: Vector3 = g.pos + Vector3(2.2, 0, 2.2); p.y = G.alt(p.x, p.z) + 0.2; _posa(p, G.pg.yaw); if G.mondo.nome == "arcipelago": _barca_vicina(p)
	for i in 4: await get_tree().process_frame
	await calma()
	G.pg.fermo = false; await G.ui.dissolvi(0.0, 0.8)

# ---------- corsa degli anelli
func prepara_gare() -> void:
	var g: Vector3 = G.luoghi.P.cancello; var p := g + Vector3(10, 0, 4); p.y = G.alt(p.x, p.z); var s: Node3D = G.luoghi.metti("oggetti/stendardo", p.x, p.z, 40, 0, 1, 300); interagibile("gara", s, 3.5, "Comincia la corsa degli anelli", _via)
func _via() -> void:
	if not G.magia.conosce("volatus"): return
	var c: Vector3 = G.luoghi.P.astralba; var pt := []; for i in 16: var a := i * TAU / 16 + 0.9; var r := 175.0 + sin(i * 2.1) * 45.0; pt.append(c + Vector3(cos(a) * r, 40.0 + sin(i * 1.3) * 32.0, sin(a) * r))
	gara = {"k": -1, "pt": pt, "t": 0.0, "n": null, "n2": null}; _anello_gara(); G.pg.sali_scopa(); G.ui.suggerisci("Attraversa tutti gli anelli. Il tempo parte dal primo!", 6.0)
func _anello_gara() -> void:
	gara.k += 1; if gara.n and is_instance_valid(gara.n): gara.n.queue_free()
	if gara.k >= gara.pt.size():
		var t: float = gara.t; gara = {}; segnalino = Vector3.INF; var r := float(G.dati.get("record", 9999.0)); G.suono.fai("m_j_missione", -3)
		if t < r: G.dati.record = t; G.ui.titolo("%.1f secondi" % t, "Nuovo record!", 3.0); monete(15)
		else: G.ui.titolo("%.1f secondi" % t, "Il tuo record è %.1f" % r, 3.0)
		salva(); return
	var n := Fx.vortice(G.luoghi, Color(1.0, 0.8, 0.4, 0.9), 9.0); n.global_position = gara.pt[gara.k]; var pr: Vector3 = gara.pt[(gara.k + 1) % gara.pt.size()]; n.look_at(pr); gara.n = n; segnalino = gara.pt[gara.k]
func _gara(dt: float) -> void:
	if gara.is_empty(): return
	if gara.k > 0: gara.t += dt; G.ui.suggerisci("Anello %d/%d   ·   %.1f s" % [gara.k, gara.pt.size(), gara.t], 0.7)
	if G.pg.global_position.distance_to(gara.pt[gara.k]) < 9.5: G.suono.fai("s_raccogli", -2, 1.0 + gara.k * 0.03); G.pg.v_scopa += G.pg.guarda() * 8.0; Fx.scoppio(G.luoghi, gara.pt[gara.k], Color(1, 0.8, 0.4), 2.2); _anello_gara()
	elif G.pg.modo != "scopa" and gara.t > 1.0:
		if gara.n: gara.n.queue_free()
		gara = {}; segnalino = Vector3.INF; G.ui.suggerisci("Corsa interrotta. Lo stendardo ti aspetta al cancello", 4.0)

# ---------- fluidita': la risoluzione interna segue la fatica della scheda video
static func punti(vp: Viewport, sc: float) -> void:
	## quanti punti si disegnano davvero. Con la nitidezza intelligente se ne disegnano meno e FSR 2 ricostruisce gli altri dai fotogrammi di prima
	var q := int(G.opz.qualita); var f2: bool = bool(G.opz.get("fsr2", false)); vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q if not f2 else 0]; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if f2 else (Viewport.SCREEN_SPACE_AA_FXAA if q < 1 else Viewport.SCREEN_SPACE_AA_SMAA)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if f2 else (Viewport.SCALING_3D_MODE_FSR if sc < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR); vp.scaling_3d_scale = clampf(sc * (0.75 if q > 1 else 0.85), 0.4, 1.0) if f2 else sc
var _flu := 1.0
var _flu_t := 0.0
var _flu_n := 0
var _flu_s := 0.0
var _flu_giu := 0
func _fluido(dt: float) -> void:
	_flu_t += dt; _flu_n += 1; _flu_s = maxf(_flu_s, dt)
	if _flu_t < 1.0: return
	var fps := _flu_n / _flu_t; var vp := get_viewport(); var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()); if gpu > 0.0 and G.mare and G.mare.specchio: gpu += G.mare.specchio.ms()
	G.ui.conta(fps, gpu, _flu_s * 1000.0, vp.scaling_3d_scale); G.rapporto.scheda(gpu); _flu_t = 0.0; _flu_n = 0; _flu_s = 0.0
	if not bool(G.opz.get("fluido", true)) or gpu <= 0.0 or G.prova: return
	var meta := 1000.0 / (float([60, 60, 120, 60][int(G.opz.fps)])) * 0.88; var q := int(G.opz.qualita); var base: float = [0.62, 0.85, 1.0, 1.0][q] * float(G.opz.scala); var nuovo := clampf(_flu * sqrt(meta / gpu), 0.62, 1.0)
	if nuovo < _flu - 0.03: _flu = lerpf(_flu, nuovo, 0.6)
	elif nuovo > _flu + 0.05: _flu = minf(_flu + 0.03, 1.0)
	else: return
	punti(vp, base * _flu)
	# al minimo e ancora in affanno: si scende di qualita', una volta ogni tanto
	_flu_giu = _flu_giu + 1 if _flu < 0.66 and fps < 42.0 else 0
	if _flu_giu > 8 and q > 0: _flu_giu = 0; G.opz.qualita = q - 1; applica_opzioni("qualita"); salva_opzioni(); G.ui.notifica("Ho alleggerito un po' la grafica, per tenere il gioco fluido. Si cambia nelle Opzioni")

# ---------- foto
var _foto: Node
func foto() -> void:
	if _foto or not in_gioco or not G.ui.dial.is_empty(): return
	_foto = load("res://game/foto.gd").new(); add_child(_foto); _foto.tree_exited.connect(func(): _foto = null)
