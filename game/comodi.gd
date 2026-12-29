extends RefCounted
## Tasti modificabili e i loro nomi, partite salvate in tre posti.
const G = preload("res://game/g.gd")
const TASTI := {"avanti": [KEY_W, KEY_UP], "indietro": [KEY_S, KEY_DOWN], "sinistra": [KEY_A, KEY_LEFT], "destra": [KEY_D, KEY_RIGHT], "corri": [KEY_SHIFT], "salta": [KEY_SPACE], "scendi": [KEY_C, KEY_CTRL], "usa": [KEY_E], "schiva": [KEY_Q, KEY_ALT], "infuso": [KEY_R], "pozioni": [KEY_V], "cavallo": [KEY_F], "diario": [KEY_J, KEY_TAB], "mappa": [KEY_M], "cannocchiale": [KEY_Z], "gesti": [KEY_G], "parla": [KEY_ENTER, KEY_KP_ENTER], "foto": [KEY_P], "rapporto": [KEY_F8], "schermo": [KEY_F11], "lancia": [], "scaglia": []}
const TOPO := {"lancia": MOUSE_BUTTON_LEFT, "scaglia": MOUSE_BUTTON_RIGHT}
const LEVE := {"sinistra": [JOY_AXIS_LEFT_X, -1.0], "destra": [JOY_AXIS_LEFT_X, 1.0], "avanti": [JOY_AXIS_LEFT_Y, -1.0], "indietro": [JOY_AXIS_LEFT_Y, 1.0], "lancia": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "scaglia": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
const PULS := {"salta": JOY_BUTTON_A, "usa": JOY_BUTTON_X, "corri": JOY_BUTTON_LEFT_STICK, "scendi": JOY_BUTTON_B, "mappa": JOY_BUTTON_BACK, "diario": JOY_BUTTON_Y, "cavallo": JOY_BUTTON_DPAD_UP, "schiva": JOY_BUTTON_RIGHT_STICK, "infuso": JOY_BUTTON_DPAD_DOWN, "cannocchiale": JOY_BUTTON_DPAD_RIGHT, "gesti": JOY_BUTTON_DPAD_LEFT}
const NOMI := {"avanti": "Avanti · in barca: vela", "indietro": "Indietro · in barca: frena", "sinistra": "A sinistra", "destra": "A destra", "corri": "Corri", "salta": "Salta · in aria tieni premuto per planare", "scendi": "Scendi di quota, o verso il fondo", "usa": "Parla, raccogli, sali e scendi", "lancia": "Lancia l'incantesimo scelto", "scaglia": "Scaglia ciò che sollevi con Vis", "schiva": "Schiva", "infuso": "Bevi un infuso", "pozioni": "Le boccette: scegli una pozione e bevila", "cavallo": "Chiama Nuvola, la cavalla", "diario": "Diario", "mappa": "Mappa, o pianta della scuola", "cannocchiale": "Cannocchiale, se ce l'hai: tieni premuto", "gesti": "Con gli amici: gesti e duelli", "parla": "Con gli amici: scrivi", "foto": "Modalità foto", "rapporto": "Rapporto di gioco, per segnalare un problema", "schermo": "Schermo intero"}
const DETTI := {KEY_SPACE: "Spazio", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_ENTER: "Invio", KEY_UP: "Freccia su", KEY_DOWN: "Freccia giù", KEY_LEFT: "Freccia sinistra", KEY_RIGHT: "Freccia destra", KEY_BACKSPACE: "Backspace", KEY_DELETE: "Canc", KEY_INSERT: "Ins", KEY_HOME: "Inizio", KEY_END: "Fine", KEY_PAGEUP: "Pagina su", KEY_PAGEDOWN: "Pagina giù", KEY_CAPSLOCK: "Bloc Maiusc"}
const TOPI := {MOUSE_BUTTON_LEFT: "Clic", MOUSE_BUTTON_RIGHT: "Clic destro", MOUSE_BUTTON_MIDDLE: "Clic centrale", MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5"}
const PADI := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "View", JOY_BUTTON_LEFT_STICK: "Levetta sinistra premuta", JOY_BUTTON_RIGHT_STICK: "Levetta destra premuta", JOY_BUTTON_DPAD_UP: "Croce su", JOY_BUTTON_DPAD_DOWN: "Croce giù", JOY_BUTTON_DPAD_RIGHT: "Croce destra", JOY_BUTTON_DPAD_LEFT: "Croce sinistra"}

static func prepara() -> void:
	var miei: Dictionary = G.opz.get("tasti", {})
	for a in TASTI:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.3); var m: Dictionary = miei.get(a, {})
		if m.has("k"): _tasto(a, int(m.k))
		elif m.has("m"): _topo(a, int(m.m))
		elif TOPO.has(a): _topo(a, TOPO[a])
		elif not TASTI[a].is_empty(): _tasto(a, TASTI[a][0])
		for i in range(1, TASTI[a].size()): if not _preso(int(TASTI[a][i]), a, miei): _tasto(a, TASTI[a][i])
		if LEVE.has(a): var e := InputEventJoypadMotion.new(); e.axis = LEVE[a][0]; e.axis_value = LEVE[a][1]; InputMap.action_add_event(a, e)
		if PULS.has(a): var e := InputEventJoypadButton.new(); e.button_index = PULS[a]; InputMap.action_add_event(a, e)
	# menu col controller: A sceglie, B torna indietro
	for q in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_cancel", JOY_BUTTON_START]]:
		var e := InputEventJoypadButton.new(); e.button_index = q[1]; if not InputMap.action_has_event(q[0], e): InputMap.action_add_event(q[0], e)
static func _tasto(a: String, k: int) -> void: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
static func _topo(a: String, b: int) -> void: var e := InputEventMouseButton.new(); e.button_index = b; InputMap.action_add_event(a, e)
static func _preso(k: int, tranne: String, miei: Dictionary) -> bool:
	for a in miei: if a != tranne and int((miei[a] as Dictionary).get("k", -1)) == k: return true
	return false

static func attuale(a: String) -> Dictionary:
	var m: Dictionary = (G.opz.get("tasti", {}) as Dictionary).get(a, {})
	if not m.is_empty(): return m
	return {"m": TOPO[a]} if TOPO.has(a) else {"k": TASTI[a][0]}
static func riassegna(a: String, nuovo: Dictionary) -> void:
	## se il tasto era di un altro comando, i due se lo scambiano
	var miei: Dictionary = G.opz.get("tasti", {}); var vecchio := attuale(a)
	for b in TASTI: if b != a and str(attuale(b)) == str(nuovo): miei[b] = vecchio
	miei[a] = nuovo; G.opz["tasti"] = miei; prepara()
static func azzera() -> void: G.opz["tasti"] = {}; prepara()

static func nome_di(q: Dictionary) -> String:
	if q.has("m"): return TOPI.get(int(q.m), "Mouse %d" % int(q.m))
	var k := int(q.k); if DETTI.has(k): return DETTI[k]
	var l := DisplayServer.keyboard_get_label_from_physical(k) if DisplayServer.get_name() != "headless" else k
	return OS.get_keycode_string(l if l != 0 else k)
static func nome(a: String) -> String:
	## come si chiama adesso il tasto di questo comando, sulla tastiera o sul controller
	if G.pad:
		if PULS.has(a): return PADI[PULS[a]]
		if LEVE.has(a): return {"lancia": "RT", "scaglia": "LT"}.get(a, "Levetta sinistra")
	return nome_di(attuale(a))
static func passi() -> String: return "Levetta sinistra" if G.pad else "%s %s %s %s" % [nome("avanti"), nome("sinistra"), nome("indietro"), nome("destra")]

# ---------- partite
static func file(n := 0) -> String:
	if n == 0: n = int(G.opz.get("posto", 1))
	return "user://salvataggio.json" if n <= 1 else "user://salvataggio_%d.json" % n
static func leggi(n := 0) -> Dictionary:
	for p in [file(n), file(n) + ".bak"]:
		if FileAccess.file_exists(p): var j = JSON.parse_string(FileAccess.get_file_as_string(p)); if j is Dictionary and j.has("tappa"): return j
	return {}
static func scrivi(d: Dictionary) -> void:
	var p := file(); var g := ProjectSettings.globalize_path(p)
	if FileAccess.file_exists(p): DirAccess.copy_absolute(g, g + ".bak")
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d)); f.close(); DirAccess.rename_absolute(g + ".tmp", g)
static func cancella(n: int) -> void:
	for s in ["", ".bak", ".tmp"]: if FileAccess.file_exists(file(n) + s): DirAccess.remove_absolute(ProjectSettings.globalize_path(file(n) + s))
static func libero() -> int:
	for n in [1, 2, 3]: if leggi(n).is_empty(): return n
	return 0
static func tempo(s: float) -> String: return "%d h %02d min" % [int(s) / 3600, (int(s) / 60) % 60]
