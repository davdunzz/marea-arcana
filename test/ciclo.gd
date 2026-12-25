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
	for f in ["user://salvataggio.json", "user://salvataggio.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	if "solo2" in OS.get_cmdline_user_args(): get_tree().change_scene_to_file("res://game/gioco.tscn"); await finche(func(): return G.ui != null and is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"); bottone("Nuova partita"); await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 9000); await _libro_secondo(); print("CICLO problemi=%d" % err); get_tree().quit(1 if err else 0); return
	get_tree().change_scene_to_file("res://game/gioco.tscn"); ok(await finche(func(): return G.ui != null and is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"), "si apre il menu")
	ok(not bottone("Continua"), "niente Continua senza salvataggio"); bottone("Opzioni"); await fr(5); ok(G.ui.nome_schermo == "opzioni", "opzioni"); bottone("Indietro"); await fr(5); ok(G.ui.nome_schermo == "menu", "ritorno al menu"); ok(bottone("Nuova partita"), "nuova partita")
	ok(await finche(func(): return G.gioco.in_gioco and not G.pg.fermo, 9000), "l'introduzione finisce e si gioca"); var p: Vector3 = G.pg.global_position
	tasto(KEY_W, true); await fr(90); tasto(KEY_W, false); ok(G.pg.global_position.distance_to(p) > 4.0, "W cammina (%.1f m)" % G.pg.global_position.distance_to(p)); p = G.pg.global_position
	tasto(KEY_SHIFT, true); tasto(KEY_W, true); await fr(90); tasto(KEY_W, false); tasto(KEY_SHIFT, false); ok(G.pg.global_position.distance_to(p) > 9.0, "Shift corre (%.1f m)" % G.pg.global_position.distance_to(p)); await fr(40)
	var y: float = G.pg.global_position.y; tasto(KEY_SPACE, true); await fr(12); tasto(KEY_SPACE, false); ok(G.pg.global_position.y > y + 0.5, "Spazio salta (%.2f m)" % (G.pg.global_position.y - y)); await fr(60)
	var yw: float = G.pg.yaw; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; var m := InputEventMouseMotion.new(); m.relative = Vector2(200, 50); Input.parse_input_event(m); await fr(3); ok(absf(G.pg.yaw - yw) > 0.2 or DisplayServer.get_name() == "headless", "il mouse gira la testa")
	# il diario, con E e i clic
	var a: Vector3 = G.gioco._pi(G.gioco.inter.filter(func(q): return q.id == "diario")[0]); G.gioco._posa(a + Vector3(1.6, -0.6, 0.4), 0.0); var v: Vector3 = a + Vector3(0, 1.0, 0) - G.pg.cam.global_position; G.pg.yaw = atan2(-v.x, -v.z); await fr(20); ok(G.gioco.vicino.get("id", "") == "diario", "vicino al diario"); ok(G.ui.lab_prompt.text.contains("[E]"), "appare il suggerimento"); await premi(KEY_E); ok(not G.ui.dial.is_empty(), "E apre il dialogo"); var n := 0
	while not G.ui.dial.is_empty() and n < 60: n += 1; clic(); await fr(3); clic(MOUSE_BUTTON_LEFT, false); await fr(3)
	ok(G.ui.dial.is_empty() and G.storia.attuale() == "pagina_lux", "il dialogo finisce coi clic (%d)" % n); ok(not G.pg.fermo, "ci si muove di nuovo")
	await premi(KEY_ESCAPE); ok(G.ui.nome_schermo == "pausa" and get_tree().paused, "Esc mette in pausa"); await premi(KEY_ESCAPE); ok(G.ui.schermo == null and not get_tree().paused, "Esc riprende"); await premi(KEY_M); ok(G.ui.nome_schermo == "mappa", "M apre la mappa"); await premi(KEY_M); ok(G.ui.schermo == null, "M la chiude"); await premi(KEY_J); ok(G.ui.nome_schermo == "diario", "J apre il diario"); await premi(KEY_J); ok(G.ui.schermo == null and not get_tree().paused, "J lo chiude")
	G.magia.impara("lux"); G.magia.impara("ignis"); await premi(KEY_1); ok(G.magia.scelto == "lux", "1 sceglie Lux"); clic(MOUSE_BUTTON_WHEEL_DOWN); await fr(3); ok(G.magia.scelto == "ignis", "la rotella cambia incantesimo"); G.pg.pitch = 0.5; clic(); await fr(4); clic(MOUSE_BUTTON_LEFT, false); ok(G.magia.colpi.size() == 1, "clic lancia Ignis"); await fr(120)
	var pos: Vector3 = G.pg.sicuro; await premi(KEY_ESCAPE); ok(bottone("Salva"), "salva e torna al menu"); await fr(5); ok(await finche(func(): return is_instance_valid(G.ui) and G.ui.nome_schermo == "menu"), "di nuovo al menu"); await fr(10); ok(bottone("Continua"), "Continua"); ok(await finche(func(): return G.gioco.in_gioco and not G.pg.fermo), "riprende"); await fr(30); ok(G.pg.global_position.distance_to(pos) < 3.0, "stesso posto (%.1f m)" % G.pg.global_position.distance_to(pos)); ok(G.storia.attuale() == "pagina_lux" and G.magia.conosce("ignis"), "stessa storia e stessi incantesimi")
	# svenimento
	G.pg.colpisci(500.0); await fr(5); ok(G.pg.fermo, "si sviene"); ok(await finche(func(): return not G.pg.fermo and G.pg.vita > 50.0), "e ci si risveglia")
	await _libro_secondo()
	bottone("x"); print("CICLO problemi=%d" % err); get_tree().quit(1 if err else 0)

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
