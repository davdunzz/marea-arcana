extends RefCounted
## Tutti i materiali del gioco, assegnati per nome alle superfici dei modelli.
const T := "res://assets/tex/"
static var _c := {}
static var ombre_edera := true

static func _tx(n: String) -> Texture2D:
	var p := T + n + ".webp"
	if not ResourceLoader.exists(p): p = T + n + ".png"
	return load(p)

static func sh(n: String) -> Shader:
	return load("res://shaders/" + n + ".gdshader")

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

static func piatto(col: Color, tipo := "", ruv := 0.8, met := 0.0, luce := 0.0, scala := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh("piatto")
	m.set_shader_parameter("colore", col); m.set_shader_parameter("ruvido", ruv); m.set_shader_parameter("metallo", met); m.set_shader_parameter("luminoso", luce); m.set_shader_parameter("scala", scala)
	match tipo:
		"legno": m.set_shader_parameter("grana", _tx("legnoC_d")); m.set_shader_parameter("rilievo", _tx("legnoC_n")); m.set_shader_parameter("forza", 0.75)
		"pietra": m.set_shader_parameter("grana", _tx("Plaster_d")); m.set_shader_parameter("rilievo", _tx("Plaster_n")); m.set_shader_parameter("forza", 0.9)
		"stoffa": m.set_shader_parameter("grana", _tx("Plaster_d")); m.set_shader_parameter("rilievo", _tx("Plaster_n")); m.set_shader_parameter("forza", 0.35)
		_: m.set_shader_parameter("forza", 0.0)
	return m

static func _pianta(shader: String, d: String, n := "", par := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh(shader); m.set_shader_parameter("tex", _tx(d))
	if n != "": m.set_shader_parameter("nor", _tx(n))
	for k in par: m.set_shader_parameter(k, par[k])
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
	if nome == "none": return piatto(Color(0.40, 0.25, 0.15), "legno", 0.75)       # superfici senza materiale nei modelli originali: sono assi
	if nome.begins_with("MI_Peasant") or nome.begins_with("MI_Ranger"):
		var b := "Peasant" if nome.begins_with("MI_P") else "Ranger"; var m := _std(b + "_d", b + "_n", b + "_r"); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if nome.contains("#"): m.albedo_color = Color.html(nome.get_slice("#", 1)) * 1.12
		return m
	match nome:
		"pelle":
			var m := StandardMaterial3D.new(); m.albedo_color = Color(col.r * 0.90, col.g * 0.86, col.b * 0.84); m.roughness = 0.62; m.rim_enabled = true; m.rim = 0.18; m.rim_tint = 0.7; m.metallic_specular = 0.3; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.16, 0.05, 0.03); return m
		"tinta": var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.75; m.rim_enabled = true; m.rim = 0.2; m.rim_tint = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"veste":
			if col.v < 0.22: col = col.lerp(Color(0.34, 0.37, 0.52), 0.72)      # le toghe nere restano scure, ma si devono leggere le pieghe
			var m := _std("Plaster_d", "Plaster_n", "", 0.92); m.albedo_color = Color(col.r * 1.12, col.g * 1.12, col.b * 1.12); m.uv1_scale = Vector3(1.2, 1.2, 1); m.normal_scale = 0.5; m.rim_enabled = true; m.rim = 0.4; m.rim_tint = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"bordo": var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.38; m.metallic = 0.65; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"ombra": var m := ShaderMaterial.new(); m.shader = sh("ombra"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"occhi": var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(2.2, 1.6, 4.0); return m
		"MI_Brick", "MI_Plaster", "MI_RockTrim", "MI_RoundTiles", "MI_UnevenBrick":
			var b := nome.substr(3); var m := _std(b + "_d", b + "_n", b + "_r"); m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if b == "Plaster": m.albedo_color = Color(1.16, 1.10, 1.0)
			return m
		"MI_RedBrick": return _std("RedBrick_d", "Brick_n", "Brick_r")
		"MI_WoodTrim": var m := _std("WoodTrim_d", "WoodTrim_n", "WoodTrim_r"); m.albedo_color = Color(0.70, 0.62, 0.56); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"MI_WoodTrim_Wear": var m := _std("WoodTrim_d", "WoodTrim_n", "WoodTrim_r"); m.albedo_color = Color(0.88, 0.78, 0.70); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"MI_MetalOrnaments": var m := _std("MetalOrnaments_d", "", "MetalOrnaments_r"); m.metallic = 0.75; m.albedo_color = Color(0.62, 0.64, 0.70); return m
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
		"acquaFonte": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.10, 0.34, 0.38); m.roughness = 0.2; m.normal_enabled = true; m.normal_texture = _tx("increspa"); m.uv1_scale = Vector3(2, 2, 2); return m
		"vetrata": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("stained_glass_d"); m.emission_enabled = true; m.emission_texture = _tx("stained_glass_d"); m.emission_energy_multiplier = 1.5; m.roughness = 0.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"cort_oak", "cort_birch", "cort_pine", "cort_willow": return _pianta("corteccia", nome + "_d", nome + "_n", {"muschio": 0.15 if nome == "cort_birch" else 0.6})
		"cort_palm": return _pianta("corteccia", "cort_palm_d", "cort_palm_n", {"muschio": 0.0})
		"f_palm": return _pianta("foglie", "f_palm_d", "", {"tinta": Color(1.0, 1.05, 0.72), "ampiezza": 0.55, "traslucenza": 0.8})
		"f_oak": return _pianta("foglie", "f_oak_d", "", {"tinta": Color(0.86, 0.98, 0.60)})
		"f_ash": return _pianta("foglie", "f_ash_d", "", {"tinta": Color(0.95, 1.0, 0.72)})
		"f_aspen": return _pianta("foglie", "f_aspen_d", "", {"tinta": Color(0.60, 0.92, 0.44)})
		"f_pine": return _pianta("foglie", "f_pine_d", "", {"tinta": Color(0.78, 0.98, 0.72), "ampiezza": 0.5, "traslucenza": 0.3})
		"felce": return _pianta("foglie", "fern_02_d", "", {"tinta": Color(0.95, 1.25, 0.60), "ampiezza": 0.6, "soglia": 0.4})
		"rock_moss_set_01", "rock_moss_set_02": return _pianta("roccia", nome + "_d", nome + "_n", {"tinta": Color(1.55, 1.55, 1.6)})
		"faraglione": var m := ShaderMaterial.new(); m.shader = sh("guglia"); m.set_shader_parameter("strati_d", load("res://assets/tex/terreno_d.png")); m.set_shader_parameter("strati_n", load("res://assets/tex/terreno_n.png")); return m
		"coastal_cliff_01": return _pianta("roccia2", nome + "_d", nome + "_n", {"tinta": Color(1.9, 1.85, 1.85)})
		"namaqualand_cliff_01", "namaqualand_cliff_02", "coast_land_rocks_04": return _pianta("roccia2", nome + "_d", nome + "_n", {"tinta": Color(1.25, 1.25, 1.3)})
		"montaigle_ruins_01", "montaigle_ruins_02", "montaigle_ruins_03": return _pianta("roccia", nome + "_d", nome + "_n", {"tinta": Color(1.35, 1.32, 1.25)})
		"dead_tree", "tree_trunk": var m := _std(nome + "_d", nome + "_n"); return m
		"portal": var m := _std("portal_d", "portal_n"); return m
		"statue": var m := _std("stone_tiles_d", "", "", 0.7); m.uv1_triplanar = true; m.uv1_scale = Vector3(0.5, 0.5, 0.5); m.albedo_color = Color(1.1, 1.12, 1.15); return m
		"vetroGot", "vetroRosa": var m := ShaderMaterial.new(); m.shader = sh("gotico"); m.set_shader_parameter("rosa", 1 if nome == "vetroRosa" else 0); return m
		"soffitto", "specchioMare": var m := ShaderMaterial.new(); m.shader = sh("soffitto" if nome == "soffitto" else "specchio"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"oroP": return piatto(Color(0.90, 0.60, 0.18), "", 0.32, 0.85)
		"rame": return piatto(Color(0.72, 0.38, 0.20), "", 0.35, 0.8)
		"gemma": return piatto(Color(0.35, 0.85, 1.0), "", 0.1, 0.0, 1.6)
		"lampada": return piatto(Color(1.0, 0.62, 0.25), "", 0.5, 0.0, 3.2)
		"vetroV", "vetroR", "vetroA": return piatto(col, "", 0.08, 0.1, 0.35)
		"pietraR": var m := piatto(col, "pietra", 0.85, 0.0, 0.0, 0.8); m.set_shader_parameter("grana", _tx("terreno_roccia")) if false else null; return m
		"stendA", "stendV", "stendO", "arazzo", "cuoio", "carta", "cera", "paglia", "nero", "libroR", "libroB", "libroV", "libroG", "libroP": return piatto(col, "stoffa", 0.9)
		"pagina": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("pagina"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.emission_enabled = true; m.emission = Color(1.0, 0.85, 0.5); m.emission_energy_multiplier = 0.55; return m
		"spiga": var m := ShaderMaterial.new(); m.shader = sh("spiga"); return m
		"gambo": return piatto(Color(0.80, 0.78, 0.66), "", 0.6)
		"cappello": return piatto(Color(0.18, 0.75, 0.80), "", 0.35, 0.0, 0.9)
		"candela": return piatto(Color(0.96, 0.92, 0.80), "", 0.5, 0.0, 0.25)
		"parquet": var m := _std("parquet_d", "parquet_n", "", 0.42); m.albedo_color = Color(0.80, 0.80, 0.80); m.normal_scale = 0.8; return m
		"maiolica": var m := _std("maiolica_d", "maiolica_n", "", 0.30); m.albedo_color = Color(0.86, 0.84, 0.82); m.normal_scale = 0.7; return m
		"libri": var m := _std("libri_d", "libri_n", "", 0.62); m.albedo_color = Color(1.15, 1.08, 1.0); return m
		"gonfaloni": var m := _std("gonfaloni_d", "", "", 0.9); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"quadri": var m := _std("quadri_d", "", "", 0.45); return m
		"lavagna": var m := _std("lavagna_en_d" if load("res://game/lingua.gd").en else "lavagna_d", "", "", 0.85); m.albedo_color = Color(1.3, 1.3, 1.3); return m
		"nomi": var m := _std("nomi_d", "nomi_n", "", 0.8); return m
		"voltaBlu": var m := _std("Plaster_d", "Plaster_n", "", 0.9); m.albedo_color = Color(0.13, 0.21, 0.46); return m
		"piombo", "rosone", "vetrata": var m := ShaderMaterial.new(); m.shader = sh("piombo"); m.set_shader_parameter("rosa", ["piombo", "rosone", "vetrata"].find(nome)); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"muto": var m := ShaderMaterial.new(); m.shader = sh("muto"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"nebula": return prendi("soffitto")
		"buio": var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.012, 0.010, 0.016); m.disable_fog = true; return m
		"acciaio": return piatto(Color(0.40, 0.43, 0.48), "", 0.34, 0.75)
		"brace": return piatto(Color(1.0, 0.30, 0.06), "", 0.9, 0.0, 2.6)
		"lampadaV": return piatto(Color(0.40, 1.0, 0.52), "", 0.5, 0.0, 2.4)
		"lumeV": return piatto(Color(0.10, 0.62, 0.30), "", 0.15, 0.0, 0.9)
		"mappamondo": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("mappamondo"); m.uv1_scale = Vector3(1.0 / 3.0, 1.0 / 1.445, 1.0); m.roughness = 0.45; m.metallic_specular = 0.45; return m
		"velluto": return piatto(col, "stoffa", 0.95)
		"vetroC": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.9, 0.95, 0.20); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"sabbia": return piatto(col, "", 0.6, 0.0, 0.5)
		"fiamma": var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(3.2, 1.9, 0.7); return m
	if nome.begins_with("cap_") or nome.begins_with("ciglia") or nome.begins_with("sopracciglia") or nome.begins_with("barba"):
		var m := ShaderMaterial.new(); m.shader = sh("capelli"); m.set_shader_parameter("tex", _tx(nome if nome != "barba_ciocche" else "cap_long01")); if not nome.begins_with("cap_"): m.set_shader_parameter("soglia", 0.80 if nome == "ciglia_m" else (0.55 if nome == "ciglia_f" else 0.30)); m.set_shader_parameter("lucido", 0.15)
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
		"scaglie": var m := _std("coast_land_rocks_04_d", "coast_land_rocks_04_n", "", 0.82); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.11; m.normal_scale = 1.5; m.albedo_color = Color(0.56, 0.74, 0.46); return m
		"muta": var m := ShaderMaterial.new(); m.shader = sh("tentacolo"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"ventosa": var m := ShaderMaterial.new(); m.shader = sh("tentacolo"); m.set_shader_parameter("rumore", load(T + "rumore.png")); m.set_shader_parameter("pelle", Color(0.62, 0.42, 0.52)); m.set_shader_parameter("punti", 0.0); return m
		"occhio_muta", "occhio_tart":
			var m := ShaderMaterial.new(); m.shader = sh("occhione"); if nome == "occhio_tart": m.set_shader_parameter("iride", Color(0.75, 0.42, 0.10)); m.set_shader_parameter("lume", 0.35); m.set_shader_parameter("fessura", 0.0); m.set_shader_parameter("centro", Vector3(5.32, 1.75, 3.7))
			return m
		"corallo_r": return piatto(Color(0.86, 0.20, 0.16), "pietra", 0.7, 0.0, 0.05)
		"corallo_v": return piatto(Color(0.62, 0.24, 0.72), "pietra", 0.7, 0.0, 0.06)
		"corallo_g": return piatto(Color(0.90, 0.62, 0.22), "pietra", 0.8, 0.0, 0.04)
		"corallo_l": return piatto(Color(0.20, 0.66, 0.70), "pietra", 0.6, 0.0, 0.08)
		"cocco": return piatto(Color(0.23, 0.15, 0.07), "legno", 0.85)
		"lava": var m := ShaderMaterial.new(); m.shader = sh("lava"); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"ala": var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.80, 0.90, 0.95, 0.34); m.roughness = 0.2; m.metallic_specular = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"filo": return piatto(Color(0.07, 0.045, 0.03), "stoffa", 0.9)
		"cordame": var m := ShaderMaterial.new(); m.shader = sh("corda"); m.set_shader_parameter("colore", col); return m
		"naveScafo", "navePonte", "naveAlberi", "naveVele": var m := ShaderMaterial.new(); m.shader = sh("nave"); m.set_shader_parameter("parte", ["naveScafo", "navePonte", "naveAlberi", "naveVele"].find(nome)); m.set_shader_parameter("colore", col); m.set_shader_parameter("rumore", load(T + "rumore.png")); return m
		"brace": var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(3.4, 1.35, 0.25); return m
		"paglia_c": var m := StandardMaterial3D.new(); m.albedo_texture = _tx("tessuto_d"); m.albedo_color = Color(0.86, 0.64, 0.27); m.roughness = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
		"nastro_c": return piatto(Color(0.30, 0.05, 0.05), "stoffa", 0.9)
	if nome == "fibbia": return piatto(Color(0.90, 0.66, 0.26), "", 0.3, 0.85)
	if nome == "cute": var m := ShaderMaterial.new(); m.shader = sh("pelle"); return m
	if nome == "denti": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.86, 0.83, 0.76); m.roughness = 0.3; return m
	if nome == "lingua": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.55, 0.20, 0.20); m.roughness = 0.4; return m
	if nome.begins_with("occhio"): var m := StandardMaterial3D.new(); m.albedo_texture = _tx(nome if nome != "occhio" else "occhio_brown"); m.roughness = 0.2; m.metallic_specular = 0.65; return m
	if nome.begins_with("tappeto"): var m := _std("tappeto_d", "", "", 0.95); m.albedo_color = Color(col.r * 1.7, col.g * 1.7, col.b * 1.7); return m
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
static func interno(nome: String, base: Material) -> Material:
	var k: String = nome + (base.albedo_color.to_html() if base is BaseMaterial3D else "")
	if _int.has(k): return _int[k]
	nome = nome.get_slice("~", 0); var m := prendi(nome, base); var o: Material = m; var smorza := {"legnoS": Color(0.74, 0.80, 0.86), "legnoC": Color(0.86, 0.90, 0.94), "pietraC": Color(0.92, 0.94, 1.0), "pietraCastello": Color(0.90, 0.92, 0.96), "oroP": Color(0.95, 1.08, 1.7)}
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

static func lume_nomi(v: float) -> void:
	## i nomi incisi nei muri si accendono quando arriva Lux
	for k in _int: if k.begins_with("nomi"): _int[k].set_shader_parameter("lume", v)

static func applica_interno(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count(): var b: Material = n.mesh.surface_get_material(i); n.set_surface_override_material(i, interno(b.resource_name if b else "none", b))
	for c in n.get_children(): applica_interno(c)

static func applica(n: Node, mappa := {}) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var b: Material = n.mesh.surface_get_material(i)
			var nome: String = b.resource_name if b else "none"
			n.set_surface_override_material(i, prendi(mappa.get(nome, nome), b))
	for c in n.get_children(): applica(c, mappa)

const NAVE := {"Wood": "naveScafo", "LightWood": "navePonte", "DarkWood": "naveAlberi", "Fabric": "naveVele"}
const NAVI := ["oggetti/veliero", "arcipelago/relitto_prua", "arcipelago/relitto_poppa"]
static func scena(p: String, mappa := {}) -> Node3D:
	var s: PackedScene = load("res://assets/models/" + p + ".glb")
	var n: Node3D = s.instantiate()
	if p in NAVI:
		mappa = NAVE.merged(mappa, true)
		for x in n.find_children("*", "MeshInstance3D", true, false):
			if String(x.name) == "Sartie": x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif String(x.name) != "Jib_Sail": x.mesh = liscia(x.mesh)
	applica(n, mappa); return n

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
