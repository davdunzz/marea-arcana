extends Node3D
## Un provino recitato, in primo piano: provino.tscn -- scaletta.json cartella      (--fixed-fps 24)
## scaletta: {"sfondo": jpg, "righe": [{"persona", "nome", "testo", "lab", "da", "dur", "umore", "gesto", "sfondo"}], "fine": secondi}
const Persone = preload("res://game/persone.gd")
const Volto = preload("res://game/volto.gd")
const V = preload("res://game/voci.gd")
var s := {}
var chi := {}
var t := 0.0
var n := 0
var cam: Camera3D
var fondo: MeshInstance3D
var lab: Label
var nom: Label
var fuori := ""
var ora := -1
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); s = JSON.parse_string(FileAccess.get_file_as_string(a[0])); fuori = a[1]
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.1, 0.12, 0.16); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.82, 0.95); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 6.0; var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	for q in [[Vector3(-32, 34, 0), 1.7, Color(1, 0.95, 0.88), true]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; l.shadow_enabled = q[3]; l.shadow_bias = 0.05; l.shadow_normal_bias = 1.4; l.directional_shadow_max_distance = 60; l.directional_shadow_split_1 = 0.06; add_child(l)
	cam = Camera3D.new(); add_child(cam); cam.fov = 24; cam.position = Vector3(0, 1.6, 2.1); cam.current = true
	fondo = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(5.4, 3.04); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.material = m; fondo.mesh = q; add_child(fondo); fondo.position = Vector3(0, 1.6, -4.0)
	var al = load("res://game/pg.gd").libreria()
	for r in s.righe:
		if chi.has(r.persona) or r.persona == "": continue
		var p: Node3D = Persone.crea(r.persona); add_child(p); p.visible = false; var ap := AnimationPlayer.new(); p.add_child(ap); ap.add_animation_library("", al); var alto := 1.6
		for sk in p.find_children("*", "Skeleton3D", true, false): var b: int = sk.find_bone("Head"); if b >= 0: alto = sk.get_bone_global_rest(b).origin.y + 0.07
		chi[r.persona] = {"n": p, "a": ap, "v": Volto.new(p), "alto": alto}
	var ui := CanvasLayer.new(); add_child(ui); var vs := get_viewport().get_visible_rect().size
	var om := ColorRect.new(); om.color = Color(0, 0, 0, 0.45); om.position = Vector2(0, vs.y * 0.80); om.size = Vector2(vs.x, vs.y * 0.20); ui.add_child(om)
	nom = Label.new(); lab = Label.new()
	for z in [[nom, 0.815, 26, Color(0.93, 0.76, 0.42), "res://assets/fonts/IMFell.ttf"], [lab, 0.865, 27, Color.WHITE, ""]]:
		var l: Label = z[0]; l.position = Vector2(vs.x * 0.06, vs.y * z[1]); l.size = Vector2(vs.x * 0.88, 40); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", int(z[2] * vs.y / 720.0)); l.add_theme_color_override("font_color", z[3]); if z[4] != "": l.add_theme_font_override("font", load(z[4]))
		ui.add_child(l)
func _process(dt: float) -> void:
	var k := -1; for i in s.righe.size(): if t >= float(s.righe[i].da) - 0.35: k = i
	if k != ora and k >= 0:
		ora = k; var r: Dictionary = s.righe[k]; nom.text = r.nome; lab.text = r.testo; for c in chi.values(): c.n.visible = false
		if r.persona != "": var c: Dictionary = chi[r.persona]; c.n.visible = true; c.a.play(r.get("gesto", "fermo3")); c.a.advance(0.6); c.v.umore = r.get("umore", "sereno"); cam.position = Vector3(0.10 * (1 if k % 2 else -1), c.alto + 0.02, 2.15); cam.look_at(Vector3(0, c.alto - 0.13, 0)); fondo.position.y = c.alto - 0.3
		if r.get("sfondo", "") != "": (fondo.mesh.material as StandardMaterial3D).albedo_texture = ImageTexture.create_from_image(Image.load_from_file(r.sfondo))
	if k >= 0:
		var r: Dictionary = s.righe[k]
		if r.persona != "":
			var c: Dictionary = chi[r.persona]; var i := int((t - float(r.da)) * V.RITMO); var l: String = r.lab
			if t >= float(r.da) and i < l.length(): var x := l.unicode_at(i) - 65; c.v.suona(V.BOCCHE[x / 3] if x >= 0 else "", (x % 3 + 1) / 3.0 if x >= 0 else 0.0)
			c.v.agg(dt, cam.global_position, c.n); cam.position.z = lerpf(2.15, 1.85, clampf((t - float(r.da)) / maxf(float(r.dur), 1.0), 0, 1))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [fuori, n], 0.93); n += 1; t += dt
	if t > float(s.fine): get_tree().quit()
