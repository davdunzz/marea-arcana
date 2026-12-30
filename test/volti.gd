extends Node3D
## I volti da vicino, in uno studio con tre luci: per provare pelle, occhi, capelli e vestiti in fretta.   volti.tscn -- dir=/tmp/porto q=3
## poi ogni cmd.gd messo nella cartella viene eseguito: extends RefCounted, func vai(o) -> void
const G = preload("res://game/g.gd"); const Mats = preload("res://game/mats.gd"); const Persone = preload("res://game/persone.gd")
var dir := "/tmp/porto"; var cam: Camera3D; var gente := {}; var chiave: SpotLight3D; var taglio: SpotLight3D; var riempi: OmniLight3D; var amb: Environment
func _ready() -> void:
	get_viewport().disable_3d = true; var opz := {"q": "3"}
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	dir = opz.get("dir", dir); G.opz.qualita = int(opz.q); G.prova = true; Mats.rilievo = 1.0 if int(opz.q) >= 2 else 0.0
	amb = Environment.new(); amb.background_mode = Environment.BG_COLOR; amb.background_color = Color(0.10, 0.105, 0.115); amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; amb.ambient_light_color = Color(0.62, 0.68, 0.80); amb.ambient_light_energy = 0.42; amb.tonemap_mode = Environment.TONE_MAPPER_AGX; amb.tonemap_exposure = 1.15; amb.ssao_enabled = true; amb.ssao_radius = 0.35; amb.ssao_intensity = 1.6
	var w := WorldEnvironment.new(); w.environment = amb; add_child(w)
	chiave = SpotLight3D.new(); add_child(chiave); chiave.position = Vector3(-1.5, 2.3, 1.9); chiave.look_at(Vector3(0, 1.62, 0)); chiave.spot_range = 9; chiave.spot_angle = 30; chiave.light_energy = 9.0; chiave.light_color = Color(1.0, 0.90, 0.78); chiave.shadow_enabled = true; chiave.light_size = 0.12; chiave.shadow_blur = 1.2; chiave.shadow_bias = 0.02; chiave.shadow_normal_bias = 0.6
	taglio = SpotLight3D.new(); add_child(taglio); taglio.position = Vector3(1.5, 2.25, -1.7); taglio.look_at(Vector3(0, 1.66, 0)); taglio.spot_range = 8; taglio.spot_angle = 30; taglio.light_energy = 8.0; taglio.light_color = Color(0.72, 0.84, 1.0); taglio.shadow_enabled = true; taglio.shadow_bias = 0.02; taglio.shadow_normal_bias = 0.6
	riempi = OmniLight3D.new(); add_child(riempi); riempi.position = Vector3(1.6, 1.5, 1.9); riempi.light_energy = 0.7; riempi.light_color = Color(0.80, 0.86, 1.0); riempi.omni_range = 6
	cam = Camera3D.new(); cam.fov = 18; cam.near = 0.05; add_child(cam); cam.current = true; RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH); get_viewport().positional_shadow_atlas_size = 4096; get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; get_viewport().msaa_3d = Viewport.MSAA_4X if int(opz.q) == 3 else (Viewport.MSAA_2X if int(opz.q) == 2 else Viewport.MSAA_DISABLED)
	print("PRONTO")
	while true:
		await get_tree().process_frame; OS.delay_msec(40); var f := dir + "/cmd.gd"
		if not FileAccess.file_exists(f): continue
		var s := GDScript.new(); s.source_code = FileAccess.get_file_as_string(f); DirAccess.remove_absolute(f)
		if s.reload() == OK: await s.new().vai(self)
		print("FATTO")
func rileggi(sh: Array) -> void:
	## rilegge dal disco gli shader ritoccati
	for q in sh: ResourceLoader.load("res://shaders/%s.gdshader" % q, "", ResourceLoader.CACHE_MODE_REPLACE)
func una(id: String) -> Node3D:
	if gente.has(id): return gente[id]
	var s: Node3D = Persone.crea(id); add_child(s); var pl := AnimationPlayer.new(); s.add_child(pl); pl.add_animation_library("", load("res://game/pg.gd").libreria()); pl.play("fermo3"); pl.seek(0.6, true); pl.speed_scale = 0.0; gente[id] = s; return s
func volto(f: String, id: String, giro := 0.0, alto := 1.60, dist := 1.75, giri := 4) -> void:
	## una persona sola davanti alla camera
	for k in gente: gente[k].visible = k == id
	var s := una(id); s.visible = true; s.rotation_degrees.y = giro; cam.look_at_from_position(Vector3(0, alto + 0.03, dist), Vector3(0, alto, 0)); get_viewport().disable_3d = false
	for i in giri: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, f]); get_viewport().disable_3d = true; print("foto ", f, " ktri ", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
