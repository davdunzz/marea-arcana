extends RefCounted
## Tutti i materiali del gioco, assegnati per nome alle superfici dei modelli.
const T := "res://assets/tex/"
const HD := "res://assets/hd/"          # materiali scansionati: _d colore, _n normale, _o ombra+ruvidita'+metallo
static var _c := {}
static var ombre_edera := true
static var rilievo := 1.0             # quanto lavora il rilievo delle pietre (0 sulle schede lente)

static func _tx(n: String) -> Texture2D:
	var p := HD + n + ".webp"
	if ResourceLoader.exists(p): return load(p)
	p = T + n + ".webp"
	if not ResourceLoader.exists(p): p = T + n + ".png"
	return load(p)

static var _shd := {}
static func sh(n: String) -> Shader:
	## tenuti stretti: se nessuno li usa per un momento il motore li butta, e al prossimo incantesimo li ricompila fermando il gioco
	if not _shd.has(n): _shd[n] = load("res://shaders/" + n + ".gdshader")
	return _shd[n]

static func _std(d: String, n := "", r := "", rug := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tx(d)
	if n != "":
		m.normal_enabled = true; m.normal_texture = _tx(n)
	m.roughness = rug
	if r != "":
		m.roughness_texture = _tx(r); m.roughness = 1.0; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.metallic_specular = 0.35
	return m

static var meta_tex := false       # schede con poca memoria: le tavole grandi dei materiali a meta' lato
static var _arr := {}
## un foglio grande (strati, arredi, terreno): preparato da tools/arr.gd, gia' compresso per la scheda video
static func arr(p: String) -> Resource:
	if _arr.has(p): return _arr[p]
	var n := Texture2DArray.new(); _arr[p] = n
	if DisplayServer.get_name() == "headless": return n      # senza schermo non serve, e pesa
	var f := FileAccess.open("res://assets/arr/%s.bin" % p.get_file().get_basename(), FileAccess.READ)
	if f == null or f.get_32() != 0x31525241: push_error("[fogli] manca " + p); return n
	var w := f.get_32(); var h := f.get_32(); var s := f.get_32(); var fo := f.get_32(); var b := f.get_32(); var sal := f.get_32() if meta_tex else 0; var l: Array[Image] = []; var k := 2 if meta_tex else 1
	for i in s: f.seek(64 + i * b + sal); l.append(Image.create_from_data(w / k, h / k, true, fo, f.get_buffer(b - sal)))
	if n.create_from_images(l) != OK: push_error("[fogli] rovinato " + p)
	return n

## i fogli grandi ci sono tutti e sono interi: lo chiede la prova di avvio su Windows, che gira senza schermo
static func fogli_a_posto() -> bool:
	for n in ["strati_d", "strati_n", "interni_d", "interni_n", "arrediA_d", "arrediA_n", "arrediB_d", "arrediB_n", "terreno_d", "terreno_n"]:
		var f := FileAccess.open("res://assets/arr/%s.bin" % n, FileAccess.READ)
		if f == null or f.get_32() != 0x31525241: print("[fogli] manca ", n); return false
		var w := f.get_32(); var h := f.get_32(); var s := f.get_32(); var fo := f.get_32(); var b := f.get_32()
		if w < 256 or f.get_length() != 64 + s * b: print("[fogli] tronco ", n); return false
		f.seek(64 + (s - 1) * b); var im := Image.create_from_data(w, h, true, fo, f.get_buffer(b)); if im == null or im.is_empty(): print("[fogli] rovinato ", n); return false
	return true

static func piatto(col: Color, tipo := "", ruv := 0.8, met := 0.0, luce := 0.0, scala := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh("piatto")
	m.set_shader_parameter("colore", col); m.set_shader_parameter("ruvido", ruv); m.set_shader_parameter("metallo", met); m.set_shader_parameter("luminoso", luce); m.set_shader_parameter("scala", scala)
	match tipo:
		"legno", "pietra", "stoffa", "metallo":
			m.set_shader_parameter("grana", _tx("g_" + tipo + "_d")); m.set_shader_parameter("rilievo", _tx("g_" + tipo + "_n")); m.set_shader_parameter("forza", {"legno": 0.85, "pietra": 0.9, "stoffa": 0.55, "metallo": 0.5}[tipo]); m.set_shader_parameter("scala", scala * {"legno": 0.7, "pietra": 0.5, "stoffa": 2.2, "metallo": 1.0}[tipo])
		_: m.set_shader_parameter("forza", 0.0)
	return m

static func _pianta(shader: String, d: String, n := "", par := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh(shader); m.set_shader_parameter("tex", _tx(d))
	if n != "": m.set_shader_parameter("nor", _tx(n))
	for k in par: m.set_shader_parameter(k, par[k])
	return m

const FRONDE := {"quercia": Color(1.0, 1.0, 0.92), "faggio": Color(1.0, 1.0, 0.95), "betulla": Color(1.05, 1.03, 0.90), "salice": Color(1.02, 1.0, 0.95), "nocciolo": Color(1.0, 1.0, 0.95), "siepe": Color(0.95, 0.95, 0.9)}
static func _roccia(n: String, par: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh("roccia")
	for q in [["tex", _tx(n + "_d")], ["nor", _tx(n + "_n")], ["orm", _tx(n + "_o") if ResourceLoader.exists(HD + n + "_o.webp") else null], ["strati_d", arr("res://assets/tex/terreno_d.webp")], ["strati_n", arr("res://assets/tex/terreno_n.webp")]]: m.set_shader_parameter(q[0], q[1])
	for k in par: m.set_shader_parameter(k, par[k])
	return m
const PANNI := ["lino", "lana", "vell", "jac", "cuo"]
static func e_panno(n: String) -> bool:
	## lino1, vell2r, cuo3o, cuoio, maglia…: stoffe dei vestiti
	if n in ["cuoio", "cuoioN", "maglia", "acciaioP"]: return true
	var b := n.trim_suffix("r").trim_suffix("o"); return b.length() > 3 and b.right(1) in ["1", "2", "3"] and b.left(-1) in PANNI
static func _panno(nome: String) -> ShaderMaterial:
	## tessuti scansionati dei vestiti: [strato, trama, guadagno, cuoio, peluria, ruvido, metallo, rilievo]
	var k := nome.rstrip("ro").rstrip("123") if not nome.begins_with("cuoio") and nome != "maglia" and nome != "acciaioP" else nome; var q: Array = {"lino": [25, 1.35, 4.4, 0.0, 0.30, 1.05, 0.0, 0.9], "lana": [25, 0.85, 4.4, 0.0, 0.85, 1.25, 0.0, 1.1], "vell": [24, 1.0, 6.0, 0.0, 1.10, 1.05, 0.0, 0.8], "jac": [27, 1.6, 6.2, 0.0, 0.25, 0.75, 0.25, 1.0], "cuo": [26, 2.6, 1.75, 1.0, 0.12, 0.95, 0.0, 0.7], "acciaioP": [18, 0.9, 4.6, 0.0, 0.0, 0.74, 0.90, 0.6], "cuoio": [26, 2.0, 1.05, 1.0, 0.10, 0.90, 0.0, 0.8], "cuoioN": [26, 2.2, 0.42, 1.0, 0.10, 0.85, 0.0, 0.8], "maglia": [25, 3.2, 1.5, 0.0, 0.0, 0.55, 0.8, 1.6]}[k]
	var m := ShaderMaterial.new(); m.shader = sh("panno"); var tr := ["strato", "trama", "guadagno", "cuoio", "peluria", "ruvido", "metallo", "rilievo_t"]; for i in tr.size(): m.set_shader_parameter(tr[i], q[i])
	for x in [["strati_d", arr(HD + "strati_d.webp")], ["strati_n", arr(HD + "strati_n.webp")], ["rumore", load(T + "rumore.png")], ["fregio", _tx("ricamo_d")], ["fregio_n", _tx("ricamo_n")], ["pieghe_t", _tx("pieghe_n")], ["pieghe", {"lino": 0.95, "lana": 0.75, "vell": 0.70, "jac": 0.45, "cuo": 0.16}.get(k, 0.0)], ["bordo", 0.052 if nome.ends_with("r") else 0.0], ["colore", Color(1, 1, 1)]]: m.set_shader_parameter(x[0], x[1])
	if nome == "maglia": m.set_shader_parameter("colore", Color(0.55, 0.56, 0.58))
	if nome == "acciaioP": m.set_shader_parameter("colore", Color(0.60, 0.61, 0.64)); m.set_shader_parameter("orlo", 0.0)
	return m

static func prendi(nome: String, base: Material = null) -> Material:
	var col := Color.WHITE
	if base is BaseMaterial3D: col = base.albedo_color
	var k := nome + col.to_html()
	if _c.has(k): return _c[k]
	var m: Material = _crea(nome, col, base)
	_c[k] = m
	return m

static func _crea(nome: String, col: Color, base: Material) -> Material:
	# modelli rimasti coi vecchi nomi: stessa forma, materiali scansionati
	var solo: Array = FUORI.get(nome, DENTRO.get(nome, []))
	if not solo.is_empty() and nome != "none":
		var s := ShaderMaterial.new(); s.shader = sh("strato")
		for x in [["strati_d", arr(HD + "strati_d.webp")], ["strati_n", arr(HD + "strati_n.webp")], ["rumore", load(T + "rumore.png")], ["strato", solo[0]], ["tinta", solo[1]], ["metri", solo[2]], ["gira", solo[3]], ["rilievo", rilievo], ["lucido", solo[4] if solo.size() > 4 else 1.0]]: s.set_shader_parameter(x[0], x[1])
		return s
	if nome.begins_with("f_") and nome != "f_edera" and ResourceLoader.exists(HD + "fr_" + nome.substr(2) + "_d.webp"):
		var q := nome.substr(2); var ago := q.begins_with("pino"); return _pianta("foglie", "fr_" + q + "_d", "fr_" + q + "_n", {"tinta": FRONDE.get(q, Color.WHITE), "ampiezza": 0.45 if ago else 0.9, "traslucenza": 0.30 if ago else 0.75, "soglia": 0.40 if ago else 0.42, "lucido": 0.22 if ago else 0.38})
	if (nome.begins_with("c_") or nome.begins_with("r_")) and ResourceLoader.exists(HD + nome + "_d.webp"):
		return _pianta("corteccia", nome + "_d", nome + "_n", {"muschio": {"c_betulla": 0.12, "c_secco": 0.25, "c_quercia": 0.75, "c_faggio": 0.7}.get(nome, 0.45)})
	if nome == "c_pino3" or nome == "r_pino3": return _pianta("corteccia", "c_pino1_d", "c_pino1_n", {"muschio": 0.3})
	if nome == "c_secchi": return _pianta("corteccia", "r_pino1_d", "r_pino1_n", {"muschio": 0.2, "tinta": Color(0.8, 0.78, 0.76)})
	if nome == "none": return piatto(Color(0.40, 0.25, 0.15), "legno", 0.75)       # superfici senza materiale nei modelli originali: sono assi
	if nome == "strati" or nome == "strati2" or nome == "stratiD" or nome == "stratiP":     # case, castello, navi e arredi: un materiale solo per tutti gli strati
		var m := ShaderMaterial.new(); m.shader = sh("strati")
		if nome == "strati2": m.shader = Shader.new(); m.shader.code = sh("strati").code.replace("specular_schlick_ggx;", "specular_schlick_ggx,cull_disabled;")
		for q in [["strati_d", arr(HD + "strati_d.webp")], ["strati_n", arr(HD + "strati_n.webp")], ["rumore", load(T + "rumore.png")], ["rilievo", rilievo], ["fuori", 0.0 if nome == "stratiD" else 1.0]]: m.set_shader_parameter(q[0], q[1])
		if nome == "stratiP": m.set_shader_parameter("fughe", 0.22)
		return m
	if nome.begins_with("arredi"):     # oggetti scansionati, tutti in due array: arrediA, arrediB (col 2 in fondo: visti da due lati; col D: dentro casa)
		var m := ShaderMaterial.new(); m.shader = sh("arredi"); var a := nome.substr(0, 7)
		if nome.ends_with("2"): m.shader = Shader.new(); m.shader.code = sh("arredi").code.replace("specular_schlick_ggx;", "specular_schlick_ggx,cull_disabled;")
		for q in [["tex_d", arr(HD + a + "_d.webp")], ["tex_n", arr(HD + a + "_n.webp")], ["rumore", load(T + "rumore.png")], ["fuori", 0.0 if a.ends_with("B") or nome.ends_with("D") else 1.0]]: m.set_shader_parameter(q[0], q[1])
		return m
	match nome:
		"rete": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("rete_d"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.95; m.metallic_specular = 0.2; return m
		"veleP", "veleD":
			var m := StandardMaterial3D.new(); m.albedo_texture = _tx("vele_d"); m.albedo_color = Color(1.55, 1.42, 1.20); m.normal_enabled = true; m.normal_texture = _tx("vele_n"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.92; m.metallic_specular = 0.25; m.backlight_enabled = true; m.backlight = Color(0.52, 0.45, 0.33); return m
		"vetroL": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.95, 0.88, 0.70, 0.16); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.12; m.metallic_specular = 0.7; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.emission_enabled = true; m.emission = Color(1.0, 0.62, 0.25); m.emission_energy_multiplier = lerpf(0.10, 7.0, _sera); return m
		"vetroF": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.86, 0.80, 0.22); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.05; m.metallic_specular = 0.85; m.rim_enabled = true; m.rim = 0.6; m.rim_tint = 0.2; return m
		"pozV", "pozR", "pozA", "pozG", "pozP", "pozC":
			var c: Color = {"pozV": Color(0.10, 0.50, 0.14), "pozR": Color(0.55, 0.03, 0.04), "pozA": Color(0.05, 0.20, 0.62), "pozG": Color(0.75, 0.42, 0.04), "pozP": Color(0.32, 0.07, 0.52), "pozC": Color(0.04, 0.42, 0.46)}[nome]
			var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.12; m.metallic_specular = 0.6; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 0.35; return m
		"cristalloP", "cristalloA":
			var m := StandardMaterial3D.new(); m.albedo_color = Color(col.r * 0.8, col.g * 0.8, col.b * 0.9, 0.86); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS; m.roughness = 0.06; m.metallic_specular = 0.8; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 0.55; m.rim_enabled = true; m.rim = 0.8; m.rim_tint = 0.4; return m
		"Soup": var m := ShaderMaterial.new(); m.shader = sh("brodo"); return m
		"vetroC": var m := ShaderMaterial.new(); m.shader = sh("vetroC"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"fioriC": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("piantine_d"); m.normal_enabled = true; m.normal_texture = _tx("piantine_n"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.42; m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.75; m.backlight_enabled = true; m.backlight = Color(0.25, 0.3, 0.1); return m
		"f_edera": return _pianta("foglie", "fr_edera_d", "fr_edera_n", {"tinta": Color(1.30, 1.22, 0.80), "ampiezza": 0.35, "chioma": 0.0, "traslucenza": 0.5, "soglia": 0.42, "lucido": 0.45})
		"pelle":
			var m := StandardMaterial3D.new(); m.albedo_color = Color(col.r * 0.90, col.g * 0.86, col.b * 0.84); m.roughness = 0.62; m.rim_enabled = true; m.rim = 0.18; m.rim_tint = 0.7; m.metallic_specular = 0.3; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.16, 0.05, 0.03); return m
		"tinta": var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.75; m.rim_enabled = true; m.rim = 0.2; m.rim_tint = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"veste":
			if col.v < 0.22: col = col.lerp(Color(0.34, 0.37, 0.52), 0.72)      # le toghe nere restano scure, ma si devono leggere le pieghe
			var m := _std("Plaster_d", "Plaster_n", "", 0.92); m.albedo_color = Color(col.r * 1.12, col.g * 1.12, col.b * 1.12); m.uv1_scale = Vector3(1.2, 1.2, 1); m.normal_scale = 0.5; m.rim_enabled = true; m.rim = 0.4; m.rim_tint = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"bordo": var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.38; m.metallic = 0.65; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"ombra": var m := ShaderMaterial.new(); m.shader = sh("ombra"); m.set_shader_parameter("rumore", load(T + "rumore.png")); m.set_shader_parameter("strati_d", arr(HD + "strati_d.webp")); m.set_shader_parameter("strati_n", arr(HD + "strati_n.webp")); return m
		"occhi": var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(2.2, 1.6, 4.0); return m
		"MI_WindowGlass", "Windows": var m := ShaderMaterial.new(); m.shader = sh("finestra"); return m
		"MI_Vine":
			var m := StandardMaterial3D.new(); m.albedo_texture = _tx("foglia_edera"); m.albedo_color = Color(0.62, 0.80, 0.42); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.7; m.backlight_enabled = true; m.backlight = Color(0.2, 0.3, 0.08); return m
		"TegoleBlu": var m := _std("RoundTilesBlu_d", "RoundTiles_n", "RoundTiles_r"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"pietraCastello": var m := _std("Brick_d", "Brick_n", "Brick_r"); m.albedo_color = Color(1.12, 1.10, 1.12); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"pietraC": var m := _std("Plaster_d", "Plaster_n", "", 0.8); m.albedo_color = Color(0.92, 0.95, 1.0); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"lastrico": var m := _std("stone_tiles_d", "stone_tiles_n", "", 0.7); m.albedo_color = Color(0.70, 0.65, 0.58); return m
		"legnoC": var m := _std("legnoC_d", "legnoC_n"); m.albedo_color = Color(0.80, 0.70, 0.62); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"legnoS": var m := _std("legnoS_d", "legnoS_n"); m.albedo_color = Color(0.92, 0.80, 0.72); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"calce": var m := _std("Plaster_d", "Plaster_n"); m.albedo_color = Color(1.5, 1.45, 1.38); return m
		"calceRossa": var m := _std("Plaster_d", "Plaster_n"); m.albedo_color = Color(1.05, 0.28, 0.20); return m
		"ferro": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.13, 0.13, 0.15); m.metallic = 0.6; m.roughness = 0.55; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"tegolaFerro": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.10, 0.22, 0.22); m.metallic = 0.5; m.roughness = 0.5; return m
		"oro": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.95, 0.66, 0.22); m.metallic = 0.9; m.roughness = 0.32; return m
		"vetroFaro", "vetro":
			var m := StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.9, 0.95, 0.22); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"velaMarea": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("velaMarea_d"); m.roughness = 0.95; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.62, 0.56, 0.44); return m
		"tela": var m := piatto(Color(0.86, 0.78, 0.62), "stoffa", 0.95); return m
		"acquaFonte": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.10, 0.17, 0.15, 0.80); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.metallic_specular = 0.65; m.roughness = 0.05; m.normal_scale = 0.35; m.normal_enabled = true; m.normal_texture = _tx("increspa"); m.uv1_scale = Vector3(2, 2, 2); return m
		"vetrata": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("stained_glass_d"); m.emission_enabled = true; m.emission_texture = _tx("stained_glass_d"); m.emission_energy_multiplier = 1.5; m.roughness = 0.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"cort_palm": return _pianta("corteccia", "cort_palm_d", "cort_palm_n", {"muschio": 0.0})
		"f_palm": return _pianta("foglie", "f_palm_d", "", {"tinta": Color(1.0, 1.05, 0.72), "ampiezza": 0.55, "traslucenza": 0.8})
		"felce": return _pianta("foglie", "felce_d", "felce_n", {"tinta": Color(1.0, 1.0, 1.0), "ampiezza": 0.6, "soglia": 0.42, "lucido": 0.3, "traslucenza": 0.7})
		"e_soffione", "e_pervinca", "e_acetosella", "e_gazania", "e_eliofila", "e_ortica", "e_muschio": return _pianta("foglie", nome + "_d", nome + "_n", {"tinta": Color(1.1, 1.1, 1.05), "ampiezza": 0.35, "chioma": 0.0, "soglia": 0.36, "lucido": 0.3, "traslucenza": 0.75})
		"e_brina": var m := _std("e_brina_d", "e_brina_n", "", 0.22); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(1.15, 1.25, 1.35); m.metallic_specular = 0.9; m.rim_enabled = true; m.rim = 0.7; m.rim_tint = 0.2; m.emission_enabled = true; m.emission = Color(0.35, 0.75, 1.0); m.emission_energy_multiplier = 0.10; return m
		"e_radice": var m := _std("e_radice_d", "e_radice_n", "", 0.85); m.albedo_color = Color(1.35, 1.30, 1.22); return m
		"e_conchiglia": var m := _std("e_conchiglia_d", "e_conchiglia_n", "", 0.32); m.metallic_specular = 0.7; return m
		"e_luna": var m := _std("e_luna_d", "e_luna_n", "", 0.55); m.emission_enabled = true; m.emission = Color(0.42, 0.62, 1.0); m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission_texture = _tx("e_luna_d"); m.emission_energy_multiplier = 0.2; return m
		"e_seme": return _pianta("foglie", "e_seme_d", "", {"tinta": Color(1.5, 1.5, 1.45), "ampiezza": 0.35, "chioma": 0.0, "soglia": 0.20, "lucido": 0.0, "traslucenza": 1.0})
		"e_gambo": return piatto(Color(0.46, 0.52, 0.28), "", 0.8)
		"e_gambof": return piatto(Color(0.80, 0.84, 0.76), "", 0.6, 0.0, 0.08)
		"e_cappello": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.10, 0.42, 0.44); m.roughness = 0.28; m.metallic_specular = 0.6; m.rim_enabled = true; m.rim = 0.5; m.emission_enabled = true; m.emission = Color(0.05, 0.62, 0.66); m.emission_energy_multiplier = 0.2; return m
		"e_lamelle": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.55, 0.85, 0.80); m.roughness = 0.8; m.emission_enabled = true; m.emission = Color(0.45, 1.0, 0.92); m.emission_energy_multiplier = 0.3; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"faraglione": var m := ShaderMaterial.new(); m.shader = sh("guglia"); m.set_shader_parameter("strati_d", arr("res://assets/tex/terreno_d.webp")); m.set_shader_parameter("strati_n", arr("res://assets/tex/terreno_n.webp")); return m
		"rocciaA", "rocciaB", "rocciaC", "rocciaD", "rocciaE": return _roccia(nome, {"muschio": 0.75, "passo_grana": 1.1})
		"scogliaA", "scogliaB", "scogliaC", "lastra": return _roccia(nome, {"muschio": 0.55, "passo_grana": 0.45})
		"rock_moss_set_01", "rock_moss_set_02", "coastal_cliff_01", "namaqualand_cliff_01", "namaqualand_cliff_02", "coast_land_rocks_04": return _roccia({"rock_moss_set_01": "rocciaA", "rock_moss_set_02": "rocciaE", "coastal_cliff_01": "scogliaA", "namaqualand_cliff_01": "scogliaB", "namaqualand_cliff_02": "scogliaC", "coast_land_rocks_04": "lastra"}[nome], {})
		"tronco", "ceppo", "radici": return _roccia(nome, {"muschio": 0.6, "grana": 0.0})
		"montaigle_ruins_01", "montaigle_ruins_02", "montaigle_ruins_03": return _roccia(nome, {"tinta": Color(0.95, 0.96, 1.0), "passo_grana": 0.9})
		"statue": var m := _std("stone_tiles_d", "", "", 0.7); m.uv1_triplanar = true; m.uv1_scale = Vector3(0.5, 0.5, 0.5); m.albedo_color = Color(1.1, 1.12, 1.15); return m
		"vetroGot", "vetroRosa": var m := ShaderMaterial.new(); m.shader = sh("gotico"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"soffitto", "specchioMare": var m := ShaderMaterial.new(); m.shader = sh("soffitto" if nome == "soffitto" else "specchio"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"oroP": return piatto(Color(0.90, 0.60, 0.18), "metallo", 0.32, 0.85)
		"rame": return piatto(Color(0.72, 0.38, 0.20), "metallo", 0.35, 0.8)
		"gemma": return piatto(Color(0.35, 0.85, 1.0), "", 0.1, 0.0, 1.6)
		"lampada": return piatto(Color(1.0, 0.62, 0.25), "", 0.5, 0.0, lerpf(1.2, 5.0, _sera))
		"vetroV", "vetroR", "vetroA": return piatto(col, "", 0.08, 0.1, 0.35)
		"pietraR": var m := piatto(col, "pietra", 0.85, 0.0, 0.0, 0.8); m.set_shader_parameter("grana", _tx("terreno_roccia")) if false else null; return m
		"stendA", "stendV", "stendO", "arazzo", "cuoio", "carta", "cera", "paglia", "nero", "libroR", "libroB", "libroV", "libroG", "libroP": return piatto(col, "stoffa", 0.9)
		"pagina_volo": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("pagina"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.9; m.emission_enabled = true; m.emission_texture = _tx("pagina"); m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission = Color(1.0, 0.86, 0.62); m.emission_energy_multiplier = 0.20; m.backlight_enabled = true; m.backlight = Color(0.45, 0.36, 0.22); return m
		"pagina": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("pagina"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.emission_enabled = true; m.emission = Color(1.0, 0.85, 0.5); m.emission_energy_multiplier = 0.55; return m
		"spiga": var m := ShaderMaterial.new(); m.shader = sh("spiga"); return m
		"gambo": return piatto(Color(0.80, 0.78, 0.66), "", 0.6)
		"cappello": return piatto(Color(0.18, 0.75, 0.80), "", 0.35, 0.0, 0.9)
		"candela": return piatto(Color(0.96, 0.92, 0.80), "", 0.5, 0.0, 0.25)
		"parquet": var m := _std("parquet_d", "parquet_n", "", 0.42); m.albedo_color = Color(0.80, 0.80, 0.80); m.normal_scale = 0.8; return m
		"maiolica": var m := _std("maiolica_d", "maiolica_n", "", 0.30); m.albedo_color = Color(0.86, 0.84, 0.82); m.normal_scale = 0.7; return m
		"libri": var m := _std("libri_d", "libri_n", "", 0.55); m.albedo_color = Color(0.80, 0.78, 0.76); return m
		"gonfaloni": var m := _std("gonfaloni_d", "", "", 0.9); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"quadri": var m := _std("quadri_d", "", "", 0.45); return m
		"lavagna": var m := _std("lavagna_en_d" if load("res://game/lingua.gd").en else "lavagna_d", "", "", 0.85); m.albedo_color = Color(1.3, 1.3, 1.3); return m
		"nomi": var m := _std("nomi_d", "nomi_n", "", 0.8); return m
		"voltaBlu": var m := _std("Plaster_d", "Plaster_n", "", 0.9); m.albedo_color = Color(0.13, 0.21, 0.46); return m
		"piombo", "rosone", "vetrata": var m := ShaderMaterial.new(); m.shader = sh("piombo"); m.set_shader_parameter("rosa", ["piombo", "rosone", "vetrata"].find(nome)); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"muto": var m := ShaderMaterial.new(); m.shader = sh("muto"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"nebula": return prendi("soffitto")
		"buio": var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.012, 0.010, 0.016); m.disable_fog = true; return m
		"acciaio": return piatto(Color(0.40, 0.43, 0.48), "metallo", 0.34, 0.75)
		"brace": return piatto(Color(1.0, 0.30, 0.06), "", 0.9, 0.0, 2.6)
		"lampadaV": return piatto(Color(0.40, 1.0, 0.52), "", 0.5, 0.0, 2.4)
		"lumeV": return piatto(Color(0.10, 0.62, 0.30), "", 0.15, 0.0, 0.9)
		"mappamondo": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("mappamondo"); m.uv1_scale = Vector3(1.0 / 3.0, 1.0 / 1.445, 1.0); m.roughness = 0.45; m.metallic_specular = 0.45; return m
		"velluto": return piatto(col, "stoffa", 0.95)
		"vetroC": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.9, 0.95, 0.20); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"sabbia": return piatto(col, "", 0.6, 0.0, 0.5)
		"quadriA": var m := _std("quadriA_d", "quadriA_n", "", 0.42); m.normal_scale = 0.7; m.metallic_specular = 0.5; return m
		"fiamma": var m := ShaderMaterial.new(); m.shader = sh("fiammella"); return m
		"brace": return piatto(Color(1.0, 0.20, 0.03), "pietra", 0.95, 0.0, 1.6)
	if nome.begins_with("ciglia") or nome.begins_with("sopracciglia"): var m := ShaderMaterial.new(); m.shader = sh("ciglia"); m.set_shader_parameter("tex", _tx(nome)); m.set_shader_parameter("forza", {"ciglia_f": 0.72, "ciglia_m": 0.42}.get(nome, 0.92)); return m
	if nome == "barba" or nome.begins_with("sopra_") or nome.begins_with("cap_") and nome.substr(4) in CHIOME: var m := ShaderMaterial.new(); m.shader = sh("chioma"); m.set_shader_parameter("tex", _tx("chioma")); return m
	if nome.begins_with("cap_") or nome.begins_with("ciglia") or nome.begins_with("sopracciglia") or nome.begins_with("barba"):
		var m := ShaderMaterial.new(); m.shader = sh("capelli"); m.set_shader_parameter("tex", _tx(nome if nome != "barba_ciocche" else "cap_long01")); if not nome.begins_with("cap_"): m.set_shader_parameter("soglia", 0.80 if nome == "ciglia_m" else (0.55 if nome == "ciglia_f" else 0.30)); m.set_shader_parameter("lucido", 0.15)
		return m
	if e_panno(nome) and nome != "cuoio" or nome == "cuoio" and base != null and base.resource_name == "cuoio" and base.albedo_color == Color(1, 1, 1): return _panno(nome)
	if nome in ["stoffa1", "stoffa2", "stoffa3", "stoffaG", "pagliaC"]:       # cappelli e fazzoletti: un'unita' di UV sono tredici centimetri
		var m := _panno("lino1" if nome == "pagliaC" else "vell1"); m.set_shader_parameter("trama", 0.24 if nome == "pagliaC" else 0.13); m.set_shader_parameter("ombra_v", 0.0); m.set_shader_parameter("orlo", 0.0)
		if nome == "pagliaC": m.set_shader_parameter("colore", Color(0.66, 0.53, 0.32)); m.set_shader_parameter("rilievo_t", 1.8)
		return m
	if nome in ["stoffa1", "stoffa2", "stoffa3", "ricamo", "stoffaG"]:
		var m := ShaderMaterial.new(); m.shader = sh("stoffa"); var r := nome == "ricamo"; m.set_shader_parameter("trama", _tx("ricamo_d" if r else "tessuto_d")); m.set_shader_parameter("rilievo", _tx("ricamo_n" if r else "tessuto_n")); m.set_shader_parameter("ricamo", 1.0 if r else 0.0); m.set_shader_parameter("scala", Vector2.ONE if r else Vector2(3, 3)); return m
	if nome == "pelo": var m := ShaderMaterial.new(); m.shader = sh("pelo"); m.set_shader_parameter("tex", _tx("pelo")); return m
	if nome == "pagliaC": return piatto(Color(0.80, 0.62, 0.30), "stoffa", 0.9)
	if nome == "cuoioC": return piatto(Color(0.20, 0.11, 0.06), "stoffa", 0.6)
	match nome:
		"chitina": return piatto(Color(0.55, 0.13, 0.055), "pietra", 0.38, 0.0, 0.0, 1.8)
		"chitina_c": return piatto(Color(0.82, 0.62, 0.42), "pietra", 0.5, 0.0, 0.0, 1.8)
		"unghia": return piatto(Color(0.10, 0.055, 0.04), "", 0.3)
		"perla": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.01, 0.01, 0.015); m.roughness = 0.2; m.metallic_specular = 0.9; return m
		"iuta": var m := _std("tessuto_d", "tessuto_n", "", 0.95); m.albedo_color = Color(0.74, 0.55, 0.32); m.uv1_scale = Vector3(1.5, 1.5, 1); m.normal_scale = 1.4; return m
		"scaglie": var m := ShaderMaterial.new(); m.shader = sh("tartaruga"); m.set_shader_parameter("strati_d", arr(HD + "strati_d.webp")); m.set_shader_parameter("strati_n", arr(HD + "strati_n.webp")); m.set_shader_parameter("terra_d", arr("res://assets/tex/terreno_d.webp")); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"muta": var m := ShaderMaterial.new(); m.shader = sh("tentacolo"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"ventosa": var m := ShaderMaterial.new(); m.shader = sh("tentacolo"); m.set_shader_parameter("rumore", load(T + "rumore.png")); m.set_shader_parameter("pelle", Color(0.27, 0.215, 0.235)); m.set_shader_parameter("punti", 0.0); return m
		"occhio_muta", "occhio_tart":
			var m := ShaderMaterial.new(); m.shader = sh("occhione"); if nome == "occhio_tart": m.set_shader_parameter("iride", Color(0.75, 0.42, 0.10)); m.set_shader_parameter("lume", 0.35); m.set_shader_parameter("fessura", 0.0); m.set_shader_parameter("centro", Vector3(5.32, 1.75, 3.7))
			return m
		"corallo_r", "corallo_v", "corallo_g", "corallo_l": var m := ShaderMaterial.new(); m.shader = sh("corallo"); m.set_shader_parameter("rumore", load(T + "rumore.png")); m.set_shader_parameter("fitto", {"corallo_r": 1.0, "corallo_v": 1.5, "corallo_g": 1.2, "corallo_l": 0.8}[nome]); return m
		"cocco": return piatto(Color(0.23, 0.15, 0.07), "legno", 0.85)
		"lava": var m := ShaderMaterial.new(); m.shader = sh("lava"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"ala": var m := ShaderMaterial.new(); m.shader = sh("ala"); return m
		"filo": return piatto(Color(0.07, 0.045, 0.03), "stoffa", 0.9)
		"cordame": var m := ShaderMaterial.new(); m.shader = sh("corda"); m.set_shader_parameter("colore", col); return m
		"naveScafo", "navePonte", "naveAlberi", "naveVele": var m := ShaderMaterial.new(); m.shader = sh("nave"); m.set_shader_parameter("parte", ["naveScafo", "navePonte", "naveAlberi", "naveVele"].find(nome)); m.set_shader_parameter("colore", col); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"brace": var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(3.4, 1.35, 0.25); return m
		"paglia_c": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("tessuto_d"); m.albedo_color = Color(0.86, 0.64, 0.27); m.roughness = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"nastro_c": return piatto(Color(0.30, 0.05, 0.05), "stoffa", 0.9)
	if nome == "fibbia": return piatto(Color(0.90, 0.66, 0.26), "", 0.3, 0.85)
	if nome.begins_with("cute"):
		var m := ShaderMaterial.new(); m.shader = sh("pelle"); var q := nome.substr(4) if nome.length() > 4 else "gm"
		for x in [["tex", load(HD + "pelle_" + q + "_d.webp")], ["nor", load(HD + "pelle_" + q + "_n.webp")], ["pori", load(HD + "pori_n.webp")], ["rumore", load(T + "rumore.png")]]: m.set_shader_parameter(x[0], x[1])
		m.set_shader_parameter("rughe", {"v": 0.23, "m": 0.33}.get(nome.substr(4, 1), 0.42)); return m
	if nome == "denti": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.86, 0.83, 0.76); m.roughness = 0.3; return m
	if nome == "lingua": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.55, 0.20, 0.20); m.roughness = 0.4; return m
	if nome.begins_with("bestia_"):
		var m := ShaderMaterial.new(); m.shader = sh("bestia"); m.set_shader_parameter("tex", load("res://assets/hd/%s_d.webp" % nome)); m.set_shader_parameter("ril", load("res://assets/hd/%s_n.webp" % nome)); m.set_shader_parameter("passa", 1.0 if nome == "bestia_drago" else 0.0); return m
	if nome in ["manto", "pelo_b", "crine"]:
		var m := ShaderMaterial.new(); m.shader = sh(nome); m.set_shader_parameter("grana", load(T + "pelo3d.png")); m.set_shader_parameter("fine", pelo_fin); return m
	if nome == "occhio_b" or nome == "corno": var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.08 if nome == "occhio_b" else 0.55; m.metallic_specular = 0.7 if nome == "occhio_b" else 0.4; return m
	if nome.begins_with("occhio"): var m := ShaderMaterial.new(); m.shader = sh("occhio"); m.set_shader_parameter("tex", _tx("occhio")); var q: Array = IRIDI.get(nome.trim_prefix("occhio_"), IRIDI.brown); m.set_shader_parameter("dentro", Color(q[0])); m.set_shader_parameter("fuori", Color(q[1])); return m
	if nome.begins_with("tappeto"): var m := _std("tappeto_d", "tappeto_n", "", 0.95); m.albedo_color = Color(col.r * 1.5, col.g * 1.5, col.b * 1.5); return m
	if nome.begins_with("brodo") or nome.begins_with("vaso"): return piatto(col, "", 0.2, 0.0, 1.5)
	if base is BaseMaterial3D and base.albedo_texture == null:
		var n := nome.to_lower()
		var c := col.srgb_to_linear() if false else col
		if n.contains("wood") or n.contains("legno") or n in ["brown", "brown2", "darkbrown", "lightbrown", "trunk"]: return piatto(c.lightened(0.05), "legno", 0.8)
		if n.contains("stone") or n.contains("rock") or n in ["grey", "darkgrey", "lightgrey", "plaster", "beige"]: return piatto(c, "pietra", 0.85)
		if n.contains("gold"): return piatto(c, "", 0.3, 0.85)
		if n.contains("metal") or n.contains("steel") or n.contains("silver"): return piatto(c, "", 0.42, 0.7)
		if n.contains("fabric") or n.contains("sail") or n.contains("cloth") or n.contains("carpet"): return piatto(c, "stoffa", 0.95)
		if n.contains("fire") or n.contains("flame"): return piatto(c, "", 0.8, 0.0, 3.0)
		if n.contains("crystal") or n.contains("gem"): return piatto(c, "", 0.1, 0.1, 0.8)
		return piatto(c, "stoffa" if n.contains("red") or n.contains("white") else "", 0.75)
	return base

# ---------- interni: gli stessi materiali, ma con la luce gia' cotta nei vertici
static var _int := {}
# superfici degli interni -> strato dell'array, tinta, metri per unita' di UV, venatura lungo U, quanto e' lucida (1 com'e', meno = piu' lucida)
const FUORI := {"pietraCastello": [1, Vector3(0.96, 1.04, 1.22), 2.0, false], "pietraC": [5, Vector3(0.80, 0.82, 0.86), 2.0, false], "TegoleBlu": [15, Vector3(0.70, 0.72, 0.78), 2.0, false], "calce": [6, Vector3(1.45, 1.42, 1.36), 2.0, false], "calceRossa": [6, Vector3(0.50, 0.13, 0.09), 2.0, false], "MI_Plaster": [6, Vector3(1.20, 1.10, 0.88), 2.0, false], "MI_RedBrick": [3, Vector3(1.0, 1.0, 1.0), 2.0, false], "MI_Brick": [1, Vector3(0.92, 0.94, 1.0), 2.0, false], "MI_UnevenBrick": [0, Vector3(0.82, 0.84, 0.88), 2.0, false], "MI_RockTrim": [5, Vector3(0.80, 0.82, 0.86), 2.0, false], "MI_RoundTiles": [12, Vector3(1.0, 1.0, 1.0), 2.0, false], "MI_WoodTrim": [10, Vector3(0.9, 0.9, 0.9), 2.0, false], "MI_WoodTrim_Wear": [10, Vector3(1.0, 1.0, 1.0), 2.0, false], "MI_MetalOrnaments": [18, Vector3(0.42, 0.40, 0.39), 1.0, false], "ferro": [18, Vector3(0.42, 0.40, 0.39), 1.0, false]}
const IRIDI := {"brown": ["6f4122", "3c2212"], "brownlight": ["93632f", "5c3d1e"], "blue": ["7d92a3", "3f6080"], "green": ["7f8046", "4c5c3a"], "lightblue": ["a9bfca", "5f88a6"], "deepblue": ["5c7198", "2f426e"], "grey": ["9ca2a2", "5f696d"], "bluegreen": ["80998f", "45716d"], "ice": ["b8c8c6", "7a989b"]}      # il colore degli occhi: vicino alla pupilla, verso il bordo
const CHIOME := ["corti", "mossi", "tirati", "medi", "caschetto2", "lunghi", "ondulati", "ricci", "coda", "crocchia2", "treccia", "trecce"]      # pettinature a ciocche (tools/umani/chiome.py)
const TAPPETI := {"tappetoC": ["isfahan", Color(0.10, 0.33, 0.35)], "tappetoP": ["isfahan", Color(0.13, 0.15, 0.36)], "tappetoR": ["bucara", Color.WHITE], "tappetoB": ["bucara", Color.WHITE], "tappetoS": ["corsia", Color(0.40, 0.05, 0.07)], "tappetoK": ["corsia", Color(0.10, 0.33, 0.35)]}      # disegno, colore del campo
const DENTRO := {"casaS": [33, Vector3(0.10, 0.33, 0.35), 1.0, false, 0.9], "casaC": [24, Vector3(0.42, 0.74, 0.72), 1.0, false], "pietraC": [5, Vector3(0.90, 0.88, 0.84), 2.0, false], "pietraCastello": [1, Vector3(0.92, 0.96, 1.06), 2.0, false], "MI_Brick": [1, Vector3(0.92, 0.94, 1.0), 2.0, false], "MI_UnevenBrick": [0, Vector3(0.82, 0.84, 0.88), 2.0, false], "lastrico": [20, Vector3(0.92, 0.94, 0.96), 2.2, false, 0.50],
	"legnoS": [9, Vector3(0.42, 0.33, 0.26), 1.7, true, 0.85], "legnoC": [9, Vector3(0.74, 0.55, 0.38), 1.7, true, 0.8], "Wood": [9, Vector3(0.62, 0.46, 0.33), 1.0, true, 0.85, true], "DarkWood": [9, Vector3(0.36, 0.28, 0.22), 1.0, true, 0.8, true], "LightWood": [9, Vector3(0.95, 0.76, 0.54), 1.0, true, 0.9, true], "none": [9, Vector3(0.55, 0.41, 0.30), 1.0, true, 0.85, true],
	"parquet": [23, Vector3(0.44, 0.41, 0.38), 2.0, false, 0.46], "maiolica": [21, Vector3(1.0, 0.98, 0.96), 2.4, false, 0.36], "voltaBlu": [6, Vector3(0.10, 0.16, 0.34), 2.0, false], "cuoio": [26, Vector3(1.0, 0.9, 0.8), 1.0, false], "velluto": [24, Vector3(0.50, 0.08, 0.10), 0.8, false], "calce": [6, Vector3(1.10, 1.06, 0.98), 2.0, false]}
static var _mappe := {}
static func _stesa(o: Shader) -> Shader:
	## lo stesso shader, con la luce presa dalle tavole invece che dai vertici
	if not _mappe.has(o): var m := Shader.new(); m.code = o.code.replace("shader_type spatial;", "shader_type spatial;\n#define MAPPA"); _mappe[o] = m
	return _mappe[o]
static var _luci := {}
static func luce(stanza: String) -> Array:
	## le tavole della luce di una stanza, gia' compresse per la scheda video: candele e fuochi, finestre, direzione. Vuoto se non ci sono
	if _luci.has(stanza): return _luci[stanza]
	var o := []; _luci[stanza] = o; var f := FileAccess.open("res://assets/luce/%s.bin" % stanza, FileAccess.READ)
	if f == null or DisplayServer.get_name() == "headless": return o
	if f.get_32() != 0x3143554C: push_error("[luce] rovinata " + stanza); return o
	var meta := meta_tex or rilievo < 0.5
	for k in 6:
		var w := f.get_32(); var h := f.get_32(); var fo := f.get_32(); var n := f.get_32(); var z := f.get_32()
		if (k >= 3) != meta: f.seek(f.get_position() + z); continue
		o.append(ImageTexture.create_from_image(Image.create_from_data(w, h, false, fo, f.get_buffer(z).decompress(n, FileAccess.COMPRESSION_ZSTD))))
	return o
static func interno(nome: String, base: Material, stanza := "") -> Material:
	if stanza != "":      # la stessa superficie, con la luce di quella stanza
		var ks := "%s@%s%s" % [stanza, nome, base.albedo_color.to_html() if base is BaseMaterial3D else ""]
		if not _int.has(ks):
			var b := interno(nome, base)
			if b is ShaderMaterial and not luce(stanza).is_empty(): b = b.duplicate(); b.shader = _stesa(b.shader); var l := luce(stanza); for i in 3: b.set_shader_parameter(["luce_l", "luce_f", "luce_g"][i], l[i])
			_int[ks] = b
		return _int[ks]
	var k: String = nome + (base.albedo_color.to_html() if base is BaseMaterial3D else "")
	if _int.has(k): return _int[k]
	nome = nome.get_slice("~", 0)
	if TAPPETI.has(nome):
		var t := ShaderMaterial.new(); t.shader = sh("tappeto"); _int[k] = t; t.set_shader_parameter("tex", _tx("tap_%s_d" % TAPPETI[nome][0])); t.set_shader_parameter("nor", _tx("tap_%s_n" % TAPPETI[nome][0])); t.set_shader_parameter("tinta", TAPPETI[nome][1]); t.set_shader_parameter("casa", 0.0 if TAPPETI[nome][0] == "bucara" else 1.0); return t
	if DENTRO.has(nome):
		var q: Array = DENTRO[nome]; var s := ShaderMaterial.new(); s.shader = sh("interno_s"); _int[k] = s
		for x in [["strati_d", arr(HD + ("strati_d.webp" if q[0] < 28 else "interni_d.webp"))], ["strati_n", arr(HD + ("strati_n.webp" if q[0] < 28 else "interni_n.webp"))], ["foglio", q[0] - 28 if q[0] >= 28 else -1], ["rumore", load(T + "rumore.png")], ["strato", q[0]], ["tinta", q[1]], ["metri", q[2]], ["gira", q[3]], ["rilievo", rilievo], ["lucido", q[4] if q.size() > 4 else 1.0], ["tri", q.size() > 5]]: s.set_shader_parameter(x[0], x[1])
		return s
	if nome.begins_with("strati") or nome.begins_with("arredi"):          # arredi scansionati: stesso materiale, luce dai vertici
		var a: ShaderMaterial = prendi(nome, base).duplicate(); a.shader = sh("strati_i" if nome.begins_with("strati") else "arredi_i"); a.set_shader_parameter("fuori", 0.0); a.set_shader_parameter("cotta", 1.0); _int[k] = a
		if nome.begins_with("strati"): a.set_shader_parameter("interni_d", arr(HD + "interni_d.webp")); a.set_shader_parameter("interni_n", arr(HD + "interni_n.webp"))
		return a
	var m := prendi(nome, base); var o: Material = m; var smorza := {"legnoS": Color(0.74, 0.80, 0.86), "legnoC": Color(0.86, 0.90, 0.94), "pietraC": Color(0.92, 0.94, 1.0), "pietraCastello": Color(0.90, 0.92, 0.96), "oroP": Color(0.95, 1.08, 1.7)}
	if m is StandardMaterial3D and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and m.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		var s := ShaderMaterial.new(); s.shader = sh("nomi" if nome == "nomi" else ("interno_t" if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else "interno"))
		if m.albedo_texture: s.set_shader_parameter("tex", m.albedo_texture)
		if m.normal_enabled: s.set_shader_parameter("nor", m.normal_texture)
		if m.roughness_texture: s.set_shader_parameter("rug", m.roughness_texture)
		if nome == "nomi": s.set_shader_parameter("masch", _tx("nomi_m"))
		for q in [["tinta", m.albedo_color * smorza.get(nome, Color.WHITE)], ["scala", Vector2(m.uv1_scale.x, m.uv1_scale.y)], ["forza", m.normal_scale if m.normal_enabled else 0.0], ["ruvido", m.roughness], ["metallo", m.metallic], ["speculare", m.metallic_specular]]: s.set_shader_parameter(q[0], q[1])
		o = s
	elif m is ShaderMaterial and m.shader == sh("piatto"):
		var s := ShaderMaterial.new(); s.shader = sh("interno_p")
		for q in [["tinta", "colore"], ["tex", "grana"], ["nor", "rilievo"], ["forza", "forza"], ["ruvido", "ruvido"], ["metallo", "metallo"], ["luminoso", "luminoso"]]: var v = m.get_shader_parameter(q[1]); if v != null: s.set_shader_parameter(q[0], v)
		var c = m.get_shader_parameter("scala"); s.set_shader_parameter("scala", Vector2.ONE * float(c if c != null else 1.0)); o = s
		if smorza.has(nome): s.set_shader_parameter("tinta", (m.get_shader_parameter("colore") as Color) * smorza[nome])
	_int[k] = o; return o

static var _sera := 0.0
static func sera(v: float) -> void:
	## i vetri delle lanterne: accesi col buio (e nelle stanze), appena tiepidi di giorno
	if absf(v - _sera) < 0.01 and not (v in [0.0, 1.0] and v != _sera): return
	_sera = v
	for k in _c:
		if k.begins_with("vetroL"): (_c[k] as StandardMaterial3D).emission_energy_multiplier = lerpf(0.10, 7.0, v)
		elif k.begins_with("lampada") and not k.begins_with("lampadaV"): (_c[k] as ShaderMaterial).set_shader_parameter("luminoso", lerpf(1.2, 5.0, v))
static func lume_nomi(v: float) -> void:
	## i nomi incisi nei muri si accendono quando arriva Lux
	for k in _int: if k.begins_with("nomi"): _int[k].set_shader_parameter("lume", v)

# Anche i materiali semplici: quando sparisce l'ultimo di un tipo, il motore butta il suo programma e al prossimo lo rifa' da capo. Se ne tiene uno per tipo
static var _vivi := {}
static func tieni(m: BaseMaterial3D) -> BaseMaterial3D:
	var k := "%d %d %d %d %s %s %s %s %s" % [m.shading_mode, m.transparency, m.blend_mode, m.cull_mode, m.disable_fog, m.emission_enabled, m.normal_enabled, m.albedo_texture != null, m.no_depth_test]
	if not _vivi.has(k): _vivi[k] = m
	return m
static func prepara_vivi(padre: Node3D) -> void:
	## i tipi che nascono con le magie e nelle gare, messi al mondo una volta dietro al nero
	for q in [[0, 1, 1, 0, true, false, false], [0, 0, 0, 0, false, false, false], [1, 1, 0, 0, false, true, false], [1, 0, 0, 2, false, true, true]]:
		var m := StandardMaterial3D.new(); m.shading_mode = q[0]; m.transparency = q[1]; m.blend_mode = q[2]; m.cull_mode = q[3]; m.disable_fog = q[4]; m.emission_enabled = q[5]; m.normal_enabled = q[6]
		if q[6]: m.normal_texture = load("res://assets/tex/increspa.png")
		var i := MeshInstance3D.new(); var b := QuadMesh.new(); b.size = Vector2(0.02, 0.02); b.material = tieni(m); i.mesh = b; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; padre.add_child(i)

static var _tieni := []
static func prepara_scuola() -> void:
	## le immagini che servono solo dentro la scuola si leggono durante il caricamento, non davanti alla porta
	if DisplayServer.get_name() == "headless" or not _tieni.is_empty(): return
	for n in ["strati", "strati2", "arrediA", "arrediB", "vetrata", "oroP", "soffitto", "tappetoS", "nero", "gonfaloni", "ferro", "piombo", "voltaBlu", "libri", "mappamondo", "vetroC", "nomi", "muto", "pietraCastello", "pietraS", "legnoS", "legnoC", "pietraC", "lastrico", "parquet", "maiolica"]: _tieni.append(interno(n, null))
	_tieni.append(_tx("nomi_m"))

static func applica_interno(n: Node, figli := true, stanza := "") -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var b: Material = n.mesh.surface_get_material(i); var stesa: bool = stanza != "" and n.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_CUSTOM0
			n.set_surface_override_material(i, interno(b.resource_name if b else "none", b, stanza if stesa else ""))
	if figli: for c in n.get_children(): applica_interno(c, true, stanza)

static var pelo_fin := 30.0         # fin dove si vede il pelo degli animali (0: spento)
static func applica(n: Node, mappa := {}) -> void:
	if n is MeshInstance3D and n.mesh:
		if n.name == "pelo" and n.mesh.get_surface_count() > 0 and n.mesh.surface_get_material(0) and n.mesh.surface_get_material(0).resource_name == "pelo_b": n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = maxf(pelo_fin, 0.01); n.visible = pelo_fin > 0.0; n.add_to_group("pelosi")
		for i in n.mesh.get_surface_count():
			var b: Material = n.mesh.surface_get_material(i)
			var nome: String = b.resource_name if b else "none"
			n.set_surface_override_material(i, prendi(mappa.get(nome, nome), b))
	for c in n.get_children(): applica(c, mappa)

const NAVE := {"Wood": "naveScafo", "LightWood": "navePonte", "DarkWood": "naveAlberi", "Fabric": "naveVele"}
static func scena(p: String, mappa := {}) -> Node3D:
	var n: Node3D = _pacco(p).instantiate()
	applica(n, mappa); _livelli(n); return n

static var _pacchi := {}
static func _pacco(p: String) -> PackedScene:
	## gli ultimi modelli usati restano a portata di mano: un lupo che torna non si rilegge dal disco
	if not _pacchi.has(p):
		if _pacchi.size() >= 48: _pacchi.erase(_pacchi.keys()[0])
		_pacchi[p] = load("res://assets/models/" + p + ".glb")
	return _pacchi[p]

# ---------- due modelli per ogni edificio: quello ricco da vicino, quello semplice da lontano (che fa sempre l'ombra)
static var vicino := 34.0             # fin dove si vede quello ricco, oltre la meta' della sua misura (cala con la qualita')
static func _livelli(n: Node3D) -> void:
	for m in n.find_children("*_1", "MeshInstance3D", true, false):
		var r: MeshInstance3D = m.get_parent().get_node_or_null(String(m.name).trim_suffix("_1") + "_0"); if r == null or String(m.name).begins_with("interno"): continue
		var o: MeshInstance3D = m.duplicate(); o.name = String(m.name).trim_suffix("_1") + "_ombra"; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; m.get_parent().add_child(o); r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var d: float = r.mesh.get_aabb().size.length() * 0.5; for q in [[r, 0], [m, 1], [o, 2]]: q[0].set_meta("liv", q[1]); q[0].set_meta("raggio", d); q[0].add_to_group("due_livelli")
	portata(n, 0.0)
static func qualita(q: int, albero: SceneTree) -> void:
	vicino = [12.0, 18.0, 26.0, 40.0][q]; pelo_fin = [0.0, 14.0, 26.0, 45.0][q]
	for z in _c: if String(z).begins_with("manto") or String(z).begins_with("pelo_b"): _c[z].set_shader_parameter("fine", maxf(pelo_fin, 0.1))
	for m in albero.get_nodes_in_group("pelosi"): m.visibility_range_end = maxf(pelo_fin, 0.01); m.visible = pelo_fin > 0.0
	rilievo = [0.0, 0.0, 1.0, 1.0][q]
	for k in _c: if _c[k] is ShaderMaterial and (String(k).begins_with("strati") or _c[k].shader == sh("strato")): _c[k].set_shader_parameter("rilievo", rilievo)
	for k in _int: if _int[k] is ShaderMaterial and _int[k].get_shader_parameter("rilievo") != null and not (_int[k].get_shader_parameter("rilievo") is Texture2D): _int[k].set_shader_parameter("rilievo", rilievo)
	for m in albero.get_nodes_in_group("due_livelli"): portata(m.get_parent(), 0.0)
	load("res://game/persone.gd").qualita(q)
static func portata(n: Node, vis: float, margine := 6.0) -> void:
	## fin dove si vede un modello, tenendo conto dei due livelli. Tra i due niente margine: chi compare proprio a quella distanza (un taglio di scena, un viaggio) non vedrebbe ne' l'uno ne' l'altro
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		if m.has_meta("liv"):
			var l: int = m.get_meta("liv"); var d: float = vicino + float(m.get_meta("raggio"))
			if vis > 0.0: m.set_meta("vis", vis)
			if float(m.get_meta("vis", 0.0)) > 0.0: d = minf(d, maxf(float(m.get_meta("vis")) - 8.0, 4.0))
			if l == 1: m.visibility_range_begin = d; m.visibility_range_begin_margin = 0.0; m.visibility_range_end = float(m.get_meta("vis", 0.0)); m.visibility_range_end_margin = margine
			else: m.visibility_range_end = maxf(d, float(m.get_meta("ombra_fino", 0.0))) if l == 2 else d; m.visibility_range_end_margin = 0.0
		elif vis > 0.0: m.visibility_range_end = vis; m.visibility_range_end_margin = margine
const INTONACI := [Vector3(1, 1, 1), Vector3(1.0, 0.92, 0.78), Vector3(1.03, 0.90, 0.82), Vector3(0.92, 0.95, 0.86), Vector3(0.88, 0.94, 1.0), Vector3(1.06, 1.0, 0.92), Vector3(0.96, 0.86, 0.72), Vector3(1.10, 1.08, 1.04)]
const VERNICI := [9, 10, 11, 12, 24, 8, 2, 28]      # blu, verde, rosso, giallo, azzurro, porto, bruno, bordeaux (righe di TINTE in strati.py)
static func tinteggia(n: Node, seme: int, tetto := -1) -> void:
	## ogni casa ha il suo intonaco e la sua vernice, anche se il modello e' lo stesso
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if not m.has_meta("liv") or int(m.get_meta("liv")) == 2: continue
		m.set_instance_shader_parameter("muro", INTONACI[absi(seme) % INTONACI.size()]); m.set_instance_shader_parameter("scuri", float(VERNICI[absi(seme / 7) % VERNICI.size()])); if tetto >= 0: m.set_instance_shader_parameter("tetto_", float(tetto))

static func vernicia(n: Node, muro: Vector3, scuri: int, tetto := -1) -> void:
	## i colori di un paese intero
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if not m.has_meta("liv") or int(m.get_meta("liv")) == 2: continue
		m.set_instance_shader_parameter("muro", muro); m.set_instance_shader_parameter("scuri", float(scuri)); if tetto >= 0: m.set_instance_shader_parameter("tetto_", float(tetto))

static func liscia(me: Mesh, gradi := 44.0) -> Mesh:
	## normali morbide: un modello squadrato prende la luce come se fosse curvo, gli spigoli veri restano spigoli
	var k := "liscia:%s" % me.resource_path if me.resource_path != "" else "liscia:%d" % me.get_instance_id()
	if _c.has(k): return _c[k]
	var o := ArrayMesh.new(); var so := cos(deg_to_rad(gradi))
	for s in me.get_surface_count():
		var a := me.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ix := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null: ix = a[Mesh.ARRAY_INDEX]
		else: ix = PackedInt32Array(range(v.size()))
		var facce := PackedVector3Array(); var chi := {}
		for t in ix.size() / 3:
			var i0 := ix[t * 3]; var i1 := ix[t * 3 + 1]; var i2 := ix[t * 3 + 2]; var f := (v[i1] - v[i0]).cross(v[i2] - v[i0]); if f.dot(no[i0] + no[i1] + no[i2]) < 0.0: f = -f
			facce.append(f)
			for i in [i0, i1, i2]:
				var q := Vector3i((v[i] * 500.0).round())
				if not chi.has(q): chi[q] = []
				chi[q].append(t)
		var nv := PackedVector3Array(); var nn := PackedVector3Array()
		for j in ix.size():
			var f: Vector3 = facce[j / 3]; var fu := f.normalized(); var somma := Vector3.ZERO
			for t in chi[Vector3i((v[ix[j]] * 500.0).round())]:
				if facce[t].normalized().dot(fu) > so: somma += facce[t]
			nv.append(v[ix[j]]); nn.append(somma.normalized() if somma.length() > 1e-9 else no[ix[j]])
		var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = nv; r[Mesh.ARRAY_NORMAL] = nn; o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r); o.surface_set_material(s, me.surface_get_material(s))
	_c[k] = o; return o

static func nuda(p: String, nodo: String) -> ArrayMesh:
	## la maglia com'e' nel file, senza materiali
	var s: Node = (load("res://assets/models/" + p + ".glb") as PackedScene).instantiate(); var me: ArrayMesh = null
	for x in s.find_children("*", "MeshInstance3D", true, false): if x.name == nodo: me = x.mesh; break
	s.free(); return me

static func maglia(p: String, nodo := "") -> Mesh:
	## mesh con i materiali gia' assegnati, per i MultiMesh
	var k := "maglia:" + p + nodo
	if _c.has(k): return _c[k]
	var s: Node = (load("res://assets/models/" + p + ".glb") as PackedScene).instantiate(); var mi: MeshInstance3D = null
	for x in s.find_children("*", "MeshInstance3D", true, false):
		if nodo == "" or x.name == nodo: mi = x; break
	var me: ArrayMesh = mi.mesh.duplicate()
	for i in me.get_surface_count():
		var b := me.surface_get_material(i); me.surface_set_material(i, prendi(b.resource_name if b else "none", b))
	s.free(); _c[k] = me; return me
