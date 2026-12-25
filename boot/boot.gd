extends Control
## Avvio: controlla GitHub, scarica l'aggiornamento, lo applica e apre il gioco.
## ATTENZIONE: questo file parte prima della patch. Se cambia, la pubblicazione crea da sola un nuovo eseguibile di base.
const SERVER := "https://github.com/davdunzz/marea-arcana/releases/latest/download/"
const DIR := "user://aggiornamenti/"
const STATO := DIR + "stato.json"
const PATCH := DIR + "patch.pck"
var server := SERVER
var base := ""
var testo: Label
var barra: ColorRect
var fondo: ColorRect
var http: HTTPRequest
# la lingua si sceglie nel gioco: qui si legge soltanto
const EN := {"Si salpa…": "Setting sail…", "Cerco novità oltre l'orizzonte…": "Looking for news beyond the horizon…", "Nessuna connessione: si gioca lo stesso": "No connection: we sail anyway", "Arriva la versione %s": "Version %s is coming in", "Aggiornamento rimandato: connessione interrotta": "Update postponed: connection lost", "Controllo che sia tutto a posto…": "Checking that everything is in order…", "Aggiornamento rimandato: file incompleto": "Update postponed: incomplete file", "C'è una versione nuova: spostami in una cartella dove posso scrivere": "There is a new version: please move me to a folder where I can write", "Pronto. Riparto…": "Ready. Starting again…", "  ·  %.1f di %.1f MB": "  ·  %.1f of %.1f MB"}
var _en := false
func _l(t: String) -> String: return EN.get(t, t) if _en else t
var _peso := 0
var _scarico := false

func _ready() -> void:
	var o := _json("user://opzioni.json"); _en = o.get("lingua", "it" if not o.is_empty() or OS.get_locale_language() == "it" else "en") == "en"; set_anchors_preset(PRESET_FULL_RECT); _scena(); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	if OS.is_debug_build():
		for a in OS.get_cmdline_user_args(): if a.begins_with("server="): server = a.substr(7)
	var j = _json("res://boot/base.json"); base = j.get("base", "")
	var exe := OS.get_executable_path()
	if FileAccess.file_exists(exe + ".old"): DirAccess.remove_absolute(exe + ".old")
	await get_tree().process_frame; await get_tree().process_frame
	if base != "" and not "niente-aggiornamenti" in OS.get_cmdline_user_args(): await _aggiorna()
	_applica(); await _dici(_l("Si salpa…")); get_tree().change_scene_to_file("res://game/gioco.tscn")

func _json(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(p)); return j if j is Dictionary else {}

func _aggiorna() -> void:
	_dici(_l("Cerco novità oltre l'orizzonte…")); var m := await _manifesto()
	if m.is_empty(): _dici(_l("Nessuna connessione: si gioca lo stesso")); return
	var st := _json(STATO)
	if m.get("base", "") == base:
		var p: Dictionary = m.get("patch", {}); var mia := int(st.get("build", 0)) if st.get("base", "") == base and FileAccess.file_exists(PATCH) else 0
		if int(m.build) == mia or int(p.get("byte", 0)) == 0: return
		if await _scarica(p, PATCH + ".tmp", _l("Arriva la versione %s") % m.versione):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH)); DirAccess.rename_absolute(ProjectSettings.globalize_path(PATCH + ".tmp"), ProjectSettings.globalize_path(PATCH)); _salva({"base": base, "build": int(m.build), "versione": m.versione, "sha256": p.sha256, "exe_provato": st.get("exe_provato", "")})
	else: await _nuovo_exe(m, st)

func _manifesto() -> Dictionary:
	http = HTTPRequest.new(); http.timeout = 7.0; add_child(http)
	if http.request(server + "manifest.json", ["Cache-Control: no-cache"]) != OK: http.queue_free(); return {}
	var r: Array = await http.request_completed; http.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200: return {}
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()); return j if j is Dictionary and j.has("build") and j.has("base") else {}

func _scarica(p: Dictionary, dove: String, t: String) -> bool:
	http = HTTPRequest.new(); http.use_threads = true; http.download_file = dove; http.download_chunk_size = 1 << 18; add_child(http); _peso = int(p.byte); _dici(t); fondo.visible = true; _scarico = true
	if http.request(server + String(p.file)) != OK: _scarico = false; return false
	var r: Array = await http.request_completed; _scarico = false; http.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200: _dici(_l("Aggiornamento rimandato: connessione interrotta")); return false
	_dici(_l("Controllo che sia tutto a posto…")); await get_tree().process_frame
	if FileAccess.get_sha256(dove) != String(p.sha256): DirAccess.remove_absolute(ProjectSettings.globalize_path(dove) if dove.begins_with("user://") else dove); _dici(_l("Aggiornamento rimandato: file incompleto")); return false
	return true

func _nuovo_exe(m: Dictionary, st: Dictionary) -> void:
	## cambia anche il motore: si sostituisce l'eseguibile e si riparte
	var e: Dictionary = m.get("exe", {}); if e.is_empty() or st.get("exe_provato", "") == e.sha256: return
	var exe := OS.get_executable_path(); var nuovo := exe + ".nuovo"; var f := FileAccess.open(nuovo, FileAccess.WRITE)
	if f == null: _dici(_l("C'è una versione nuova: spostami in una cartella dove posso scrivere")); await get_tree().create_timer(3.5).timeout; return
	f.close()
	if not await _scarica(e, nuovo, _l("Arriva la versione %s") % m.versione): DirAccess.remove_absolute(nuovo); return
	st["exe_provato"] = e.sha256; _salva(st)
	if OS.get_name() != "Windows": OS.execute("chmod", ["+x", nuovo])
	var fatto := false
	for i in 20: # l'antivirus puo' tenere il file per qualche istante
		if DirAccess.rename_absolute(exe, exe + ".old") == OK: fatto = true; break
		await get_tree().create_timer(0.3).timeout
	if not fatto: DirAccess.remove_absolute(nuovo); st["exe_provato"] = ""; _salva(st); return
	if DirAccess.rename_absolute(nuovo, exe) != OK: DirAccess.rename_absolute(exe + ".old", exe); return
	_dici(_l("Pronto. Riparto…")); await get_tree().create_timer(0.6).timeout; OS.create_process(exe, (["--headless"] if DisplayServer.get_name() == "headless" else []) + ["--"] + Array(OS.get_cmdline_user_args())); get_tree().quit(); await get_tree().create_timer(60.0).timeout

func _applica() -> void:
	var st := _json(STATO); var v := _json("res://versione.json")
	if base != "" and st.get("base", "") == base and FileAccess.file_exists(PATCH):
		if FileAccess.get_sha256(PATCH) == st.get("sha256", ""):
			if ProjectSettings.load_resource_pack(PATCH, true): v = _json("res://versione.json")
		else: DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH))
	var g = load("res://game/g.gd"); g.opz["_versione"] = v.get("versione", g.VERSIONE); g.opz["_build"] = int(v.get("build", 0)); g.opz["_server"] = server if base != "" else ""

func _salva(d: Dictionary) -> void: var f := FileAccess.open(STATO, FileAccess.WRITE); if f: f.store_string(JSON.stringify(d)); f.close()
func _dici(t: String) -> void: testo.text = t; await get_tree().process_frame

func _process(_d: float) -> void:
	if _scarico and http and is_instance_valid(http) and _peso > 0:
		var b := http.get_downloaded_bytes(); barra.anchor_right = lerpf(barra.anchor_left, 0.7, clampf(float(b) / _peso, 0, 1)); testo.text = testo.text.get_slice("  ·  ", 0) + _l("  ·  %.1f di %.1f MB") % [b / 1048576.0, _peso / 1048576.0]

func _scena() -> void:
	var s := ColorRect.new(); s.set_anchors_preset(PRESET_FULL_RECT); add_child(s); var sm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type canvas_item;void fragment(){vec2 u=UV;vec3 c=mix(vec3(.035,.06,.13),vec3(.10,.13,.26),u.y);c=mix(c,vec3(.55,.33,.27),smoothstep(.35,.72,u.y)*.45);for(int i=0;i<5;i++){float f=float(i);float y=.62+f*.075+sin(u.x*(7.+f*2.3)+TIME*(.55+f*.12)+f*1.7)*.014+sin(u.x*(17.-f)+TIME*.8+f)*.006;c=mix(c,mix(vec3(.10,.40,.48),vec3(.02,.10,.18),f/4.)*(1.+.25*smoothstep(.02,.0,u.y-y)),smoothstep(y,y+.002,u.y));}vec2 m=(u-vec2(.74,.27))*vec2(1.78,1.);float d=length(m);c=mix(c,vec3(1.,.93,.78),smoothstep(.092,.089,d)*(1.-smoothstep(.085,.082,length(m-vec2(.038,-.02)))));c+=vec3(1.,.85,.6)*.10*exp(-d*5.);COLOR=vec4(c,1.);}"
	sm.shader = sh; s.material = sm; var t := _lab("Marea Arcana", 92, "res://assets/fonts/IMFell.ttf", Color(1, 0.95, 0.84)); t.anchor_top = 0.30; t.anchor_bottom = 0.30; testo = _lab("", 24, "res://assets/fonts/Alegreya-Italic.ttf", Color(0.93, 0.87, 0.74)); testo.anchor_top = 0.90; testo.anchor_bottom = 0.90
	fondo = _riga(Color(1, 1, 1, 0.14), 0.7); fondo.visible = false; barra = _riga(Color(0.93, 0.76, 0.42), 0.3)
func _riga(c: Color, d: float) -> ColorRect: var q := ColorRect.new(); q.color = c; q.anchor_left = 0.3; q.anchor_right = d; q.anchor_top = 0.955; q.anchor_bottom = 0.955; q.offset_bottom = 4; add_child(q); return q
func _lab(t: String, s: int, f: String, c: Color) -> Label:
	var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.anchor_right = 1.0; l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6)); l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_constant_override("shadow_outline_size", 6)
	if ResourceLoader.exists(f): l.add_theme_font_override("font", ResourceLoader.load(f, "", ResourceLoader.CACHE_MODE_IGNORE))
	add_child(l); return l
