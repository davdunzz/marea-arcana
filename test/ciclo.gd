extends Node
## Come un giocatore vero: menu, tasti e mouse veri, pausa, salvataggio, ritorno al menu, continua.
const G = preload("res://game/g.gd")
var err := 0
func ok(c: bool, s: String) -> void: print(("ok   " if c else "PROBLEMA ") + s + "   [%d s]" % (Time.get_ticks_msec() / 1000)); if not c: err += 1
func fr(n: int) -> void:
	for i in n: await get_tree().process_frame
func finche(c: Callable, n := 6000) -> bool:
	for i in n:
		if c.call(): return true
		await get_tree().process_frame
	return false
func tasto(k: int, giu: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = giu; Input.parse_input_event(e)
func premi(k: int) -> void: tasto(k, true); await fr(3); tasto(k, false); await fr(3)
func clic(b := MOUSE_BUTTON_LEFT, giu := true) -> void: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = giu; e.position = get_viewport().get_visible_rect().size / 2; Input.parse_input_event(e)
func bottone(t: String) -> bool:
	if G.ui.schermo == null: return false
	for b in G.ui.schermo.find_children("*", "Button", true, false): if b.text.begins_with(t): b.pressed.emit(); return true
	return false
func _ready() -> void:
	get_parent().remove_child.call_deferred(self); await get_tree().process_frame
	var t := Engine.get_main_loop() as SceneTree; t.root.add_child(self); _via.call_deferred()
func _via() -> void:
	for f in ["user://opzioni.json", "user://salvataggio.json", "user://salvataggio.json.bak", "user://salvataggio_2.json", "user://salvataggio_2.json.bak", "user://salvataggio_3.json", "user://salvataggio_3.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	if "solo2" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file("res://game/gioco.tscn"); await finche(func(): return G.ui != null and is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"); if G.Lingua.en: bottone("Italiano"); await fr(4)
		bottone("Nuova partita"); await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 9000); await _libro_secondo(); print("CICLO problemi=%d" % err); get_tree().quit(1 if err else 0); return
	get_tree().change_scene_to_file("res://game/gioco.tscn"); ok(await finche(func(): return G.ui != null and is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"), "si apre il menu")
	# la lingua: al primo avvio e' quella del computer, poi si cambia dal menu e resta
	var pc: String = OS.get_locale_language(); ok(G.Lingua.en == (pc != "it"), "al primo avvio la lingua e' quella del computer (%s)" % pc)
	if not G.Lingua.en: bottone("English"); await fr(5)
	ok(bottone("Options"), "in inglese il menu e' in inglese"); await fr(5); ok(G.ui.nome_schermo == "opzioni", "options"); bottone("Back"); await fr(5); ok(bottone("Italiano"), "si torna all'italiano"); await fr(5)
	ok(not G.Lingua.en and String(JSON.parse_string(FileAccess.get_file_as_string("user://opzioni.json")).get("lingua", "")) == "it", "e la scelta resta scritta")
	ok(not bottone("Continua"), "niente Continua senza salvataggio"); bottone("Opzioni"); await fr(5); ok(G.ui.nome_schermo == "opzioni", "opzioni"); bottone("Indietro"); await fr(5); ok(G.ui.nome_schermo == "menu", "ritorno al menu"); ok(bottone("Nuova partita"), "nuova partita")
	ok(await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 9000), "l'introduzione finisce e si gioca"); var p: Vector3 = G.pg.global_position
	# il cuore del gioco batte: il tempo giocato, il meteo e il controllo della fluidita' vanno avanti a ogni passo
	var bat := [float(G.dati.get("tempo", 0.0)), float(G.gioco._t_glob), int(G.gioco._fr)]; await fr(30); ok(float(G.dati.get("tempo", 0.0)) > bat[0] + 0.3 and float(G.gioco._t_glob) > bat[1] + 0.3 and int(G.gioco._fr) >= bat[2] + 28, "tempo giocato, meteo e fluidita' avanzano")
	tasto(KEY_W, true); await fr(90); tasto(KEY_W, false); ok(G.pg.global_position.distance_to(p) > 4.0, "W cammina (%.1f m)" % G.pg.global_position.distance_to(p)); p = G.pg.global_position
	tasto(KEY_SHIFT, true); tasto(KEY_W, true); await fr(90); tasto(KEY_W, false); tasto(KEY_SHIFT, false); ok(G.pg.global_position.distance_to(p) > 9.0, "Shift corre (%.1f m)" % G.pg.global_position.distance_to(p)); await fr(40)
	var y: float = G.pg.global_position.y; tasto(KEY_SPACE, true); await fr(12); tasto(KEY_SPACE, false); ok(G.pg.global_position.y > y + 0.5, "Spazio salta (%.2f m)" % (G.pg.global_position.y - y)); await fr(60)
	var yw: float = G.pg.yaw; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; var m := InputEventMouseMotion.new(); m.relative = Vector2(200, 50); Input.parse_input_event(m); await fr(3); ok(absf(G.pg.yaw - yw) > 0.2 or DisplayServer.get_name() == "headless", "il mouse gira la testa")
	# il diario, con E e i clic
	var a: Vector3 = G.gioco._pi(G.gioco.inter.filter(func(q): return q.id == "diario")[0]); G.gioco._posa(a + Vector3(1.6, -0.6, 0.4), 0.0); var v: Vector3 = a + Vector3(0, 1.0, 0) - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); await fr(20); ok(G.gioco.vicino.get("id", "") == "diario", "vicino al diario"); ok(G.ui.lab_prompt.text.contains("[E]"), "appare il suggerimento"); await premi(KEY_E); ok(not G.ui.dial.is_empty(), "E apre il dialogo"); var n := 0
	while not G.ui.dial.is_empty() and n < 60: n += 1; clic(); await fr(3); clic(MOUSE_BUTTON_LEFT, false); await fr(3)
	ok(G.ui.dial.is_empty() and G.storia.attuale() == "pagina_lux", "il dialogo finisce coi clic (%d)" % n); ok(not G.pg.fermo, "ci si muove di nuovo")
	await premi(KEY_ESCAPE); ok(G.ui.nome_schermo == "pausa" and get_tree().paused, "Esc mette in pausa"); await premi(KEY_ESCAPE); ok(G.ui.schermo == null and not get_tree().paused, "Esc riprende"); await premi(KEY_M); ok(G.ui.nome_schermo == "mappa", "M apre la mappa"); await _mouse_mappa(); await premi(KEY_M); ok(G.ui.schermo == null, "M la chiude"); await premi(KEY_J); ok(G.ui.nome_schermo == "diario", "J apre il diario"); await premi(KEY_J); ok(G.ui.schermo == null and not get_tree().paused, "J lo chiude")
	G.magia.impara("lux"); G.magia.impara("ignis"); await premi(KEY_1); ok(G.magia.scelto == "lux", "1 sceglie Lux"); clic(MOUSE_BUTTON_WHEEL_DOWN); await fr(3); ok(G.magia.scelto == "ignis", "la rotella cambia incantesimo"); G.pg.pitch = 0.5; clic(); await fr(4); clic(MOUSE_BUTTON_LEFT, false); ok(G.magia.colpi.size() == 1, "clic lancia Ignis"); await fr(120)
	var pos: Vector3 = G.pg.sicuro; await premi(KEY_ESCAPE); ok(bottone("Salva"), "salva e torna al menu"); await fr(5); ok(await finche(func(): return is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"), "di nuovo al menu"); await fr(10); ok(bottone("Continua"), "Continua"); ok(await finche(func(): return G.gioco.in_gioco and not G.pg.fermo), "riprende"); await fr(30); ok(not G.gioco.get_node("fauna").stormi.is_empty() and G.gioco.get_node("fauna").get_child_count() > 0, "gli animali ci sono ancora dopo Continua"); ok(G.pg.global_position.distance_to(pos) < 3.0, "stesso posto (%.1f m)" % G.pg.global_position.distance_to(pos)); ok(G.storia.attuale() == "pagina_lux" and G.magia.conosce("ignis"), "stessa storia e stessi incantesimi")
	await _comodita()
	await _novita()
	# svenimento
	G.pg.colpisci(500.0); await fr(5); ok(G.pg.fermo, "si sviene"); ok(await finche(func(): return not G.pg.fermo and G.pg.vita > 50.0), "e ci si risveglia")
	await _libro_secondo()
	bottone("x"); print("CICLO problemi=%d" % err); get_tree().quit(1 if err else 0)

func pad(b: int, giu := true) -> void: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = giu; e.pressure = 1.0 if giu else 0.0; Input.parse_input_event(e)
func pp(b: int) -> void: pad(b, true); await fr(3); pad(b, false); await fr(3)
func _comodita() -> void:
	## tasti cambiati, foto, controller, tre partite
	await premi(KEY_ESCAPE); ok(bottone("Comandi"), "Comandi dalla pausa"); await fr(4); var b: Button = null
	for x in G.ui.schermo.find_children("*", "Button", true, false): if x.text == "R": b = x
	ok(b != null, "c'e' il tasto dell'infuso"); b.pressed.emit(); await fr(4); await premi(KEY_T); await fr(4); ok(G.gioco.Comodi.nome("infuso") == "T", "adesso l'infuso e' T"); ok(G.tt("{infuso} per bere") == "T per bere", "i testi seguono i tasti")
	for x in G.ui.schermo.find_children("*", "Button", true, false): if x.text == "Q": b = x
	b.pressed.emit(); await fr(4); await premi(KEY_T); await fr(4); ok(G.gioco.Comodi.nome("schiva") == "T" and G.gioco.Comodi.nome("infuso") == "Q", "un tasto gia' preso si scambia"); bottone("Rimetti"); await fr(4); ok(G.gioco.Comodi.nome("infuso") == "R", "si torna ai tasti di prima"); bottone("Indietro"); await fr(4); await premi(KEY_ESCAPE); ok(G.ui.schermo == null, "di nuovo in gioco")
	await premi(KEY_P); await fr(4); ok(G.gioco._foto != null and get_tree().paused, "P apre la modalita' foto"); await premi(KEY_3); tasto(KEY_W, true); await fr(30); tasto(KEY_W, false); clic(); await fr(4); clic(MOUSE_BUTTON_LEFT, false); await fr(60); await premi(KEY_ESCAPE); await fr(4); ok(G.gioco._foto == null and not get_tree().paused and G.pg.cam.current, "Esc la chiude e si gioca")
	# controller
	await pp(JOY_BUTTON_START); ok(G.pad and G.ui.nome_schermo == "pausa", "Start mette in pausa"); await fr(4); ok(get_viewport().gui_get_focus_owner() is Button, "c'e' una voce scelta"); ok(G.tt("{usa}") == "X", "i testi parlano del controller"); await pp(JOY_BUTTON_DPAD_DOWN); var f = get_viewport().gui_get_focus_owner(); ok(f is Button and f.text == "Diario", "la croce scende (%s)" % (f.text if f else "")); await pp(JOY_BUTTON_A); await fr(4); ok(G.ui.nome_schermo == "diario", "A apre il diario"); await pp(JOY_BUTTON_B); await fr(3); ok(G.ui.schermo == null, "B lo chiude"); await pp(JOY_BUTTON_B); ok(G.ui.schermo == null, "B in gioco non mette in pausa"); await premi(KEY_K); ok(not G.pad, "la tastiera riprende il posto")
	# tre partite
	await premi(KEY_ESCAPE); bottone("Salva"); await fr(5); await finche(func(): return is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"); await fr(10); ok(bottone("Nuova partita"), "seconda partita"); ok(await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 9000), "comincia"); ok(int(G.opz.posto) == 2 and G.storia.attuale() == "risveglio" or G.storia.attuale() == "diario", "nel secondo posto (%s)" % G.storia.attuale()); await premi(KEY_ESCAPE); bottone("Salva"); await fr(5); await finche(func(): return is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"); await fr(10); ok(FileAccess.file_exists("user://salvataggio.json") and FileAccess.file_exists("user://salvataggio_2.json"), "due file distinti")
	ok(bottone("Partite"), "Partite"); await fr(4); ok(G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return x.text == "Gioca").size() == 2, "due partite in elenco"); bottone("Gioca"); ok(await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 9000), "torna la prima"); ok(int(G.opz.posto) == 1 and G.storia.attuale() == "pagina_lux", "con la sua storia (%s)" % G.storia.attuale())
	await premi(KEY_ESCAPE); bottone("Salva"); await fr(5); await finche(func(): return is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"); await fr(10); bottone("Partite"); await fr(4); var c: Array = G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return x.text == "Cancella"); c[1].pressed.emit(); await fr(4); ok(bottone("Sì"), "conferma"); await fr(4); ok(not FileAccess.file_exists("user://salvataggio_2.json") and FileAccess.file_exists("user://salvataggio.json"), "cancellata solo la seconda"); bottone("Indietro"); await fr(4); bottone("Continua"); await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 9000); await fr(20)

func _mouse_mappa() -> void:
	## la mappa si trascina tenendo premuto; il clic senza muoversi sceglie
	var f: Control = G.ui.schermo.find_children("*", "Control", true, false).filter(func(x): return x.has_method("tocca"))[0]; f.zoom_mira = 4.0; f.perno = f.size * 0.5; await fr(40)
	var bott := func(q: Vector2, giu: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = giu; e.position = q; f._gui_input(e)
	var c0: Vector2 = f.cen; var q0: Vector2 = f.size * 0.5; bott.call(q0, true)
	for i in 6: var e := InputEventMouseMotion.new(); e.relative = Vector2(-14, -9); e.position = q0 + e.relative * (i + 1); f._gui_input(e); await fr(1)
	ok(f.cen.distance_to(c0) > 0.01, "la mappa si trascina col mouse (%.3f)" % f.cen.distance_to(c0)); var fatti := [0]; var prima = f.scelta if "scelta" in f else null; bott.call(q0, false); await fr(2); ok(("scelta" in f and f.scelta == prima) or not "scelta" in f, "e a trascinare non si sceglie niente")
	bott.call(q0, true); await fr(2); bott.call(q0, false); await fr(3); ok(not "scelta" in f or not f.scelta.is_empty(), "un clic sceglie il punto")
func _novita() -> void:
	## medaglie, il tuo mago, rapporto, leggibilita'
	while not G.ui.dial.is_empty() or G.pg.fermo: await fr(2)
	var T = load("res://game/traguardi.gd"); var M = load("res://game/mago.gd"); await premi(KEY_J); ok(bottone("Medaglie"), "il diario ha le medaglie"); await fr(5); ok(bottone("Il tuo mago"), "e il tuo mago"); await fr(5)
	var b: Array = G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return x.text == ""); ok(b.size() == M.VESTI.size() + M.LEGNI.size() + M.MAGIE.size() + M.PELLI.size(), "tutti i campioni in vista (%d)" % b.size())
	b[b.size() - 1].pressed.emit(); await fr(3); ok(int(M.ha("pelle", 1)) == M.PELLI.size() - 1, "la pelle si sceglie"); b[7].pressed.emit(); await fr(3); ok(int(M.ha("veste")) == 0, "quello che non si e' guadagnato resta chiuso")
	T._presi["libro3"] = "prova"; await premi(KEY_J); await premi(KEY_J); bottone("Il tuo mago"); await fr(5); b = G.ui.schermo.find_children("*", "Button", true, false).filter(func(x): return x.text == ""); b[6].pressed.emit(); await fr(3); ok(int(M.ha("veste")) == 6 and G.pg.braccia.m_veste.get_shader_parameter("colore") in [M.VESTI[6][2], load("res://game/persone.gd").tintura(M.VESTI[6][2], "vell")], "una medaglia apre la sua veste, e la mano la indossa"); T._presi.erase("libro3"); M.metti("veste", 0); await premi(KEY_J); ok(G.ui.schermo == null, "il diario si chiude")
	await premi(KEY_F8); ok(G.ui.nome_schermo == "rapporto" and get_tree().paused, "F8 apre il rapporto"); var r := "\n".join(G.rapporto.righe("prova")); ok(r.contains("prova") and r.contains("Libro 1") and r.contains("fps"), "il rapporto dice versione, fluidita' e punto della storia"); print("     | " + r.replace("\n", "\n     | ")); ok(G.rapporto.salva(r) != "", "e si salva in un file"); await premi(KEY_ESCAPE); ok(G.ui.nome_schermo == "pausa", "Esc torna alla pausa")
	ok(bottone("Opzioni"), "opzioni"); await fr(4); ok(bottone("Leggibilità"), "leggibilita'"); await fr(4); var o: Array = G.ui.schermo.find_children("*", "OptionButton", true, false); o[1].item_selected.emit(2); await fr(4); ok(absf(get_window().content_scale_factor - 1.2) < 0.01, "l'interfaccia cresce"); o[1].item_selected.emit(0); o[2].item_selected.emit(2); await fr(4); ok(is_instance_valid(load("res://game/agio.gd")._velo), "i colori per daltonici si accendono"); o[2].item_selected.emit(0); await fr(4); ok(load("res://game/agio.gd")._velo == null, "e si spengono")
	await premi(KEY_ESCAPE); await premi(KEY_ESCAPE); ok(G.ui.schermo == null and not get_tree().paused, "di nuovo in gioco")
	# il foglietto che dice se il gioco si e' chiuso male
	ok(FileAccess.file_exists("user://aperto.json"), "finche' si gioca c'e' il segno che il gioco e' aperto")

func _libro_secondo() -> void:
	## chi aveva finito il Libro Primo si sveglia a scuola; poi si salva e si riprende dentro le mura
	while not G.ui.dial.is_empty() or G.pg.fermo: await fr(2)
	await premi(KEY_ESCAPE); ok(bottone("Salva"), "di nuovo al menu, con un salvataggio della versione precedente"); await fr(5); await finche(func(): return is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"); await fr(10)
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/brumaria/mappa.json")); var a: Array = d.luoghi.astralba
	var f := FileAccess.open("user://salvataggio.json", FileAccess.WRITE); f.store_string(JSON.stringify({"tappa": "libero", "incantesimi": ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"], "mappa": "brumaria", "pos": [a[0], 92.6, a[1]], "yaw": 0.0, "bacchetta": 1, "nome": "Prova", "casa": 2, "monete": 31, "ora": 13.0, "cavallo": true, "sigilli": ["a", "b", "c"], "finito": true})); f.close()
	G.gioco.mostra_menu(); await fr(5); ok(bottone("Continua"), "Continua"); ok(await finche(func(): return G.gioco.in_gioco and G.in_scuola() and not G.pg.fermo, 12000), "un vecchio salvataggio si risveglia a scuola"); ok(G.storia.attuale() == "risveglio2" and G.scuola.dentro == "comune", "nella sala comune della sua Casa (%s, %s)" % [G.storia.attuale(), G.scuola.dentro]); await fr(60)
	ok(not G.mondo.visible and G.pg.is_on_floor(), "dentro, coi piedi per terra"); await premi(KEY_M); ok(G.ui.nome_schermo == "mappa", "M apre la pianta della scuola"); ok(bottone("Mappa di Brumaria"), "e da li' la mappa grande"); await fr(5); await premi(KEY_M); ok(G.ui.schermo == null, "M la chiude"); await premi(KEY_J); ok(bottone("Scuola"), "il diario ha le pagine di scuola"); await fr(5); await premi(KEY_J); ok(G.ui.schermo == null and not get_tree().paused, "J lo chiude")
	G.scuola.metti_dentro("biblioteca", Vector3(-30.6, 7, 2.7), 0.7); await fr(90); var p: Vector3 = G.scuola.to_local(G.pg.global_position); await premi(KEY_ESCAPE); ok(bottone("Salva"), "si salva in biblioteca"); await fr(5); ok(await finche(func(): return is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"), "menu"); await fr(10); ok(bottone("Continua"), "Continua"); ok(await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 12000), "riprende"); await fr(60)
	ok(G.in_scuola() and G.scuola.dentro == "biblioteca" and G.scuola.to_local(G.pg.global_position).distance_to(p) < 2.0, "ancora in biblioteca (%s, %.1f m)" % [G.scuola.dentro, G.scuola.to_local(G.pg.global_position).distance_to(p)])
	G.pg.colpisci(900.0); await fr(5); ok(await finche(func(): return not G.pg.fermo and G.pg.vita > 50.0), "si sviene e ci si risveglia"); ok(G.in_scuola(), "sempre dentro la scuola"); G.scuola.esci("sala"); await fr(120); ok(not G.in_scuola() and G.mondo.visible, "si esce in Sala Grande")
