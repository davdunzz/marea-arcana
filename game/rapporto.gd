extends Node
## Il rapporto di gioco: scheda video, fluidita', errori e punto della storia in un testo da incollare dove si vuole. Non parte mai da solo.
const G = preload("res://game/g.gd")
const Comodi = preload("res://game/comodi.gd")
const Banco = preload("res://game/banco.gd")
const APERTO := "user://aperto.json"
const CARTELLA := "user://rapporti"

class Orecchio extends Logger:
	## ascolta gli errori del motore, anche da altri fili
	var chiave := Mutex.new()
	var visti := {}
	func _log_error(_fu: String, file: String, riga: int, codice: String, perche: String, _ed: bool, _tipo: int, _tr: Array[ScriptBacktrace]) -> void:
		chiave.lock(); var t := "%s:%d  %s" % [file.get_file(), riga, (perche if perche != "" else codice).left(150)]
		if visti.has(t) or visti.size() < 40: visti[t] = int(visti.get(t, 0)) + 1
		chiave.unlock()

class Ultimo extends Node:
	## l'ultimo a lavorare in ogni fotogramma: fra il primo e lui c'e' tutto il lavoro del gioco
	var r: Node
	func _ready() -> void: process_priority = 100000; process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_d: float) -> void: r.lavoro = (Time.get_ticks_usec() - r._inizio) * 0.001

var _inizio := 0
var lavoro := 0.0
func _process(_d: float) -> void: _inizio = Time.get_ticks_usec()

var orecchio: Orecchio
static var zone := {}                     # luogo -> [secondi, fotogrammi, scatto peggiore]
static var tempi := PackedInt32Array()    # quanti fotogrammi per ogni millisecondo
static var gpu := 0.0
static var _gpu_n := 0
static var caduto := {}                   # l'altra volta si e' chiuso di colpo?
static var scatti := []                   # i fotogrammi piu' lunghi: [ms, secondo di gioco, luogo, punto, cos'era appena nato]
static var cpu := [0.0, 0.0, 0]            # processore: gioco, disegno, quante misure
static var _prec := [0.0, 0.0, 0.0]
static var _gioc := 0.0
var immagine: Image
var _t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = -100000; var u := Ultimo.new(); u.r = self; add_child(u); if tempi.is_empty(): tempi.resize(201)
	orecchio = Orecchio.new(); OS.add_logger(orecchio)
	if G.prova: return
	if FileAccess.file_exists(APERTO): var j = JSON.parse_string(FileAccess.get_file_as_string(APERTO)); if j is Dictionary: caduto = j
	_segna()

func _exit_tree() -> void:
	if orecchio: OS.remove_logger(orecchio)
	if not G.prova and FileAccess.file_exists(APERTO): DirAccess.remove_absolute(ProjectSettings.globalize_path(APERTO))

func _segna() -> void:
	## finche' il gioco e' aperto, un foglietto dice dove siamo: se resta li', vuol dire che si e' chiuso male
	var f := FileAccess.open(APERTO, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"versione": G.gioco.versione() if G.gioco else "", "quando": Time.get_datetime_string_from_system(false, true), "dove": _luogo(), "tappa": G.dati.get("tappa", "") if G.dati else ""})); f.close()

func misura(dt: float) -> void:
	## un fotogramma giocato
	if dt > 1.5: return
	_gioc += dt; var ora := [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
	if dt > 0.045 and (scatti.size() < 5 or dt * 1000.0 > scatti[-1][0]): scatti.append([dt * 1000.0, _gioc, _luogo(), G.pg.global_position.round() if G.pg else Vector3.ZERO, int(ora[0] - _prec[0]), int(ora[1] - _prec[1]), int(ora[2] - _prec[2])]); scatti.sort_custom(func(a, b): return a[0] > b[0]); scatti = scatti.slice(0, 5)
	_prec = ora
	var ms := clampi(int(dt * 1000.0), 0, 200); tempi[ms] += 1; var l := luogo(); var z: Array = zone.get(l, [0.0, 0, 0.0]); z[0] += dt; z[1] += 1; z[2] = maxf(z[2], dt); zone[l] = z
	_t += dt; if _t > 20.0 and not G.prova: _t = 0.0; _segna()

func scheda(ms: float) -> void:
	if ms > 0.0: gpu = (gpu * _gpu_n + ms) / (_gpu_n + 1); _gpu_n = mini(_gpu_n + 1, 600)
	var n: int = cpu[2]; var a := lavoro + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0; var b := RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()); cpu = [(cpu[0] * n + a) / (n + 1), (cpu[1] * n + b) / (n + 1), mini(n + 1, 600)]

func luogo() -> String: return G.t(_luogo())
func _luogo() -> String:
	if G.gioco == null or not G.gioco.in_gioco or G.mondo == null: return "Menu"
	if G.in_scuola(): return "Astralba"
	if G.mondo.nome == "isola": return "Scoglio di Nessuno"
	if G.isole: return "Isole Senza Nome"
	return {"rete": "Retequieta", "vento": "Ventolana", "cenere": "Cenerbosco", "alba": "Ultimalba", "paese": "Portolume e Colledoro", "borgo": "Borgosalice", "palude": "Fangombra", "monte": "Brinalba", "selva": "Selva Sussurrante", "astralba": "Astralba"}.get(G.gioco._zona, "Brumaria")

func _pulisci(t: String) -> String:
	## niente nomi di cartelle personali nel testo
	for k in ["USERNAME", "USER"]: var n := OS.get_environment(k); if n.length() > 2: t = t.replace(n, "…")
	return t

func _registro() -> PackedStringArray:
	## se l'altra volta e' caduto: le ultime righe di quel registro
	var out := PackedStringArray(); var d := DirAccess.open("user://logs"); if d == null: return out
	var scelto := ""; var quando := 0
	for f in d.get_files(): if f != "godot.log" and f.ends_with(".log"): var q := FileAccess.get_modified_time("user://logs/" + f); if q > quando: quando = q; scelto = f
	if scelto == "": return out
	var r := FileAccess.get_file_as_string("user://logs/" + scelto).split("\n", false); for x in r.slice(maxi(0, r.size() - 14)): out.append(_pulisci(x.strip_edges().left(170)))
	return out

func fluidita() -> Dictionary:
	var n := 0; var s := 0.0; for i in tempi.size(): n += tempi[i]; s += tempi[i] * (i + 0.5)
	if n < 60: return {}
	var peggio := 0; var q := 0; for i in range(tempi.size() - 1, -1, -1): q += tempi[i]; if q >= n * 0.01: peggio = i; break
	var dove := ""; var mi := 1e9; var sc := 0.0
	for z in zone: var v: Array = zone[z]; sc = maxf(sc, v[2]); if v[0] > 8.0 and v[1] / v[0] < mi: mi = v[1] / v[0]; dove = z
	return {"media": 1000.0 * n / s, "peggio": 1000.0 / (peggio + 0.5), "scatto": sc * 1000.0, "dove": dove, "fps_dove": mi, "minuti": s / 60000.0}

func righe(nota := "") -> PackedStringArray:
	var r := PackedStringArray(); var o: Dictionary = G.opz; var d: Dictionary = G.dati if G.dati else {}; var vp := get_viewport(); var me := OS.get_memory_info(); var dr := OS.get_video_adapter_driver_info()
	r.append(G.t("*MAREA ARCANA, rapporto di gioco*")); r.append(G.t("Versione %s, %s") % [G.gioco.versione(), Time.get_datetime_string_from_system(false, true).left(16)])
	if G.insieme and (G.insieme.vivo() or G.insieme.avviso != ""): r.append(G.t("Insieme agli amici") + ": " + G.insieme.rapporto())
	if nota != "": r.append(G.t("*Cosa è successo:* ") + nota)
	r.append(""); r.append(G.t("*Computer*")); r.append("%s %s, %s, %d GB" % [OS.get_distribution_name() if OS.get_distribution_name() != "" else OS.get_name(), OS.get_version(), OS.get_processor_name().strip_edges(), int(round(float(me.get("physical", 0)) / 1073741824.0))])
	r.append(G.t("Scheda: %s%s") % [RenderingServer.get_video_adapter_name(), G.t(", driver ") + String(dr[1]) if dr.size() > 1 else ""]); r.append(G.t("Schermo %d×%d, grafica %s, risoluzione interna %d%%, memoria video %d MB") % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, G.t(["bassa", "media", "alta", "ultra"][int(o.get("qualita", 1))]), int(round(vp.scaling_3d_scale * 100.0)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)])
	var f := fluidita(); r.append(""); r.append(G.t("*Fluidità*"))
	if f.is_empty(): r.append(G.t("Ancora niente da misurare"))
	else:
		r.append(G.t("Media %d fps, nei momenti peggiori %d, scatto più lungo %d ms (%s min di gioco)") % [f.media, f.peggio, f.scatto, ("%.0f" % f.minuti) if f.minuti >= 1.0 else G.t("meno di 1")])
		if gpu > 0.0: r.append(G.t("Lavoro della scheda: %.1f ms a fotogramma") % gpu)
		if cpu[2] > 0: r.append(G.t("Lavoro del processore: %.1f ms il gioco, %.1f ms il disegno") % [cpu[0], cpu[1]])
		if f.dove != "" and zone.size() > 1: r.append(G.t("Dove fatica di più: %s, %d fps") % [f.dove, f.fps_dove])
		var l := PackedStringArray()
		for x in scatti: l.append(G.t("%d ms a %d:%02d, %s (%d, %d, %d), nodi %+d, effetti %+d, memoria %+d MB") % [x[0], int(x[1]) / 60, int(x[1]) % 60, G.t(x[2]), x[3].x, x[3].y, x[3].z, x[4], x[5], x[6]])
		if not l.is_empty(): r.append(G.t("Scatti più lunghi: ") + "; ".join(l))
	r.append_array(Banco.righe())
	r.append(""); r.append(G.t("*Storia*"))
	if d.has("tappa"):
		var ob: String = G.ui.lab_ob.text if G.ui and G.gioco.in_gioco else ""; r.append(G.t("Libro %d, tappa «%s»%s") % [int(d.get("libro", 1)), d.tappa, ": " + ob if ob != "" else ""]); var p: Vector3 = G.pg.global_position if G.pg else Vector3.ZERO
		r.append(G.t("%s (%d, %d, %d), giocato %s, difficoltà %s") % [luogo(), p.x, p.y, p.z, Comodi.tempo(float(d.get("tempo", 0.0))), G.t(["Racconto", "Avventura", "Tempesta"][int(o.get("difficolta", 1))])]); var T = load("res://game/traguardi.gd"); r.append(G.t("Completamento %d%%, medaglie %d su %d%s") % [int(T.completo() * 100.0), T.prese(), T.LISTA.size(), G.t(", giro %d") % (int(d.giro) + 1) if int(d.get("giro", 0)) > 0 else ""])
	else: r.append(G.t("Nessuna partita aperta"))
	r.append(""); r.append(G.t("*Errori*")); orecchio.chiave.lock(); var v: Dictionary = orecchio.visti.duplicate(); orecchio.chiave.unlock(); var k := v.keys(); k.sort_custom(func(a, b): return v[a] > v[b])
	if v.is_empty(): r.append(G.t("Nessuno"))
	for x in k.slice(0, 8): r.append("%d× %s" % [v[x], _pulisci(x)])
	if not caduto.is_empty():
		r.append(G.t("L'altra volta si è chiuso di colpo: %s, %s, tappa «%s»") % [caduto.get("quando", ""), caduto.get("dove", ""), caduto.get("tappa", "")]); for x in _registro(): r.append("  " + x)
	return r

func scatta() -> void:
	## l'ultimo fotogramma prima del menu, da allegare
	if DisplayServer.get_name() == "headless": return
	immagine = get_viewport().get_texture().get_image()

func salva(t: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARTELLA)); var n := "rapporto_" + Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"); var f := FileAccess.open(CARTELLA + "/" + n + ".txt", FileAccess.WRITE); if f == null: return ""
	f.store_string(t); f.close()
	if immagine and not immagine.is_empty(): var q := immagine.duplicate() as Image; q.convert(Image.FORMAT_RGB8); q.save_jpg(CARTELLA + "/" + n + ".jpg", 0.88)
	return n

func breve(nota := "") -> String:
	## la versione corta, che sta in un collegamento
	var f := fluidita(); var d: Dictionary = G.dati if G.dati else {}; var t := "*Marea Arcana %s*\n" % G.gioco.versione(); if nota != "": t += nota.left(220) + "\n"
	t += G.t("%s, %s\n") % [RenderingServer.get_video_adapter_name(), OS.get_distribution_name() + " " + OS.get_version().left(12)]; if not f.is_empty(): t += G.t("%d fps di media, %d nei momenti peggiori\n") % [f.media, f.peggio]
	if d.has("tappa"): t += G.t("Libro %d, «%s», %s\n") % [int(d.get("libro", 1)), d.tappa, luogo()]
	orecchio.chiave.lock(); var n := orecchio.visti.size(); var p := String(orecchio.visti.keys()[0]).left(140) if n > 0 else ""; orecchio.chiave.unlock(); t += G.t("Errori: %d%s") % [n, " (" + p + ")" if n > 0 else ""]; if not caduto.is_empty(): t += G.t("\nL'altra volta si è chiuso di colpo")
	return t

func mostra(u: CanvasLayer, da: String) -> void:
	var r: Control = u._sfondo(0.84); var v: VBoxContainer = u._centro(r, 980, 12); v.add_child(u._tit("Rapporto di gioco", 50))
	var s: Label = u._lab("Un testo con scheda video, fluidità, errori e punto della storia. Non parte da solo: lo copi e lo mandi a chi vuoi.", 20, u.CARTA, u.f_cors); s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; s.custom_minimum_size.x = 960; s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s)
	var e := LineEdit.new(); e.max_length = 240; e.placeholder_text = G.tt("Cosa è successo? Due parole, se vuoi"); e.add_theme_font_override("font", u.f_testo); e.add_theme_font_size_override("font_size", 24); e.add_theme_stylebox_override("normal", u._stile(Color(0.05, 0.08, 0.13, 0.9), Color(u.ORO, 0.7), 8, 18, 9)); e.add_theme_stylebox_override("focus", u._stile(Color(0.08, 0.12, 0.18, 0.95), u.ORO, 8, 18, 9, 2)); v.add_child(e)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", u._stile(Color(0.03, 0.045, 0.075, 0.9), Color(1, 1, 1, 0.12), 8, 20, 14)); v.add_child(p); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(930, minf(470.0, u.get_viewport().get_visible_rect().size.y - 430.0)); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; p.add_child(sc)
	var l: Label = u._lab("", 18, Color(0.86, 0.90, 0.94), u.f_testo); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 910; sc.add_child(l); var agg := func(_x := ""): l.text = "\n".join(righe(e.text.strip_edges())).replace("*", "")
	agg.call(); e.text_changed.connect(agg)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 14); v.add_child(h); var avviso: Label = u._lab(" ", 20, Color(0.6, 1.0, 0.7), u.f_testo); avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tutto := func() -> String: return "\n".join(righe(e.text.strip_edges()))
	var b: Button = u._bott("Copia il testo", func(): DisplayServer.clipboard_set(tutto.call()); avviso.text = G.tt("Copiato. Ora incollalo in una chat"), 24); h.add_child(b)
	h.add_child(u._bott("Apri WhatsApp", func(): DisplayServer.clipboard_set(tutto.call()); OS.shell_open("https://wa.me/?text=" + breve(e.text.strip_edges()).uri_encode()); avviso.text = G.tt("Il riassunto è già nel messaggio. Il testo completo è negli appunti, pronto da incollare"), 24))
	h.add_child(u._bott("Salva testo e immagine", func(): if salva(tutto.call()) != "": OS.shell_open(ProjectSettings.globalize_path(CARTELLA)); avviso.text = G.tt("Salvati nella cartella che si è aperta"), 24))
	if G.gioco.in_gioco: h.add_child(u._bott("Prova la scheda", func():
		if Banco.in_corso: return
		await Banco.prova(self, func(i: int, n: int): if is_instance_valid(avviso): avviso.text = G.tt("Misuro… %d di %d") % [i, n] if i >= 0 else G.tt("Fatto. Ora il testo dice quanto pesa ogni cosa qui")); if is_instance_valid(l): agg.call(), 24))
	v.add_child(avviso); v.add_child(u._bott("Indietro", func(): u._torna(da), 24)); u.apri("rapporto", r)
