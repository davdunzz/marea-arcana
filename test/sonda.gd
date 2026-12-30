extends Node3D
## Cerca chi manda numeri senza senso nella sonda dei riflessi di una stanza della scuola.   -- stanza=scale [uno=1]
const Mats = preload("res://game/mats.gd")
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func _ready() -> void:
	var opz := {"stanza": "scale"}; for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	var st: String = opz.stanza; var Sc = load("res://game/scuola.gd"); var d: Dictionary = Sc.STANZE[st]; Mats.meta_tex = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.004, 0.004, 0.008); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_color = d.amb; e.ambient_light_energy = d.e; e.ambient_light_sky_contribution = 0.0
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s: Node3D = load("res://assets/models/scuola/%s.glb" % st).instantiate(); Mats.applica_interno(s); add_child(s); var me := s.find_children("*", "MeshInstance3D", true, false); for m in me: m.layers = 1 << 10
	var r := ReflectionProbe.new(); var a: Vector3 = d.a; var b: Vector3 = d.b; r.size = b - a; r.position = (a + b) * 0.5; r.origin_offset = Vector3(0, a.y + 3.2 - r.position.y, 0) if st != "scale" else Vector3(0, -3.0, 5.0); r.interior = true; r.box_projection = true; r.update_mode = ReflectionProbe.UPDATE_ALWAYS; r.cull_mask = 1 << 10; r.max_distance = 60; r.intensity = 0.75; r.ambient_mode = ReflectionProbe.AMBIENT_COLOR; r.ambient_color = d.amb; r.ambient_color_energy = d.e; add_child(r)
	var c := Camera3D.new(); add_child(c); c.position = r.position + r.origin_offset + Vector3(0.5, 0, 0.5); c.current = true
	var p := MeshInstance3D.new(); var sf := SphereMesh.new(); sf.radius = 0.25; sf.height = 0.5; p.mesh = sf; var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.9, 0.9, 0.9); pm.roughness = 0.35; pm.metallic = 1.0; p.material_override = pm; add_child(p); p.position = c.position + Vector3(0, 0, -1)
	await fr(20); salva = "/tmp/porto/sonda_%s.png" % st; print("dico ", st, " tutto: ", await _sano(), " neri ", neri)
	var voci := []; for m in me: if m.mesh: for i in m.mesh.get_surface_count(): voci.append([m, i, m.mesh.surface_get_name(i)])
	var ok := StandardMaterial3D.new(); ok.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ok.albedo_color = Color(0.2, 0.2, 0.2); var nomi := {}; for v in voci: nomi[v[2]] = 1
	# prima tutto spento, poi si riaccende un materiale per volta: chi rompe la sonda e' il colpevole
	var veri := {}; for v in voci: veri[v] = v[0].get_surface_override_material(v[1]); v[0].set_surface_override_material(v[1], ok)
	await fr(16); print("dico tutto finto: ", await _sano()); var rotti := []
	for n in nomi:
		for v in voci: if v[2] == n: v[0].set_surface_override_material(v[1], veri[v])
		await fr(9); if not await _sano(): rotti.append([n, neri])
		for v in voci: if v[2] == n: v[0].set_surface_override_material(v[1], ok)
		await fr(9 if neri > 0 else 2)
	print("dico rotti: ", rotti); get_tree().quit()
func _sano() -> bool:
	## quanti punti neri ci sono sulla sfera che riflette la stanza
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var h := im.get_height(); var cx := im.get_width() / 2; neri = 0
	for y in h: for x in range(cx - h / 2, cx + h / 2):
		if Vector2(x - cx, y - h / 2).length() < h * 0.30: var c := im.get_pixel(x, y); if c.r + c.g + c.b < 0.045: neri += 1
	if salva != "": im.save_png(salva); salva = ""
	return neri == 0
var neri := 0; var salva := ""
