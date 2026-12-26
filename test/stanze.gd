extends Node3D
# foto di una stanza della scuola: stanze.tscn -- nome ora out.jpg x y z gx gy gz [+ out x y z gx gy gz ...]
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var c = load("res://game/cielo.gd").new(); G.cielo = c; add_child(c); c.scorre = false; c.ora = float(a[1]); c.interno = 1.0; c.qualita(2); c.luce.visible = false; c.env.background_mode = Environment.BG_COLOR; c.env.background_color = Color.BLACK
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/scuola.json"))[a[0]]; var s: Node3D = (load("res://assets/models/scuola/%s.glb" % a[0]) as PackedScene).instantiate(); Mats.applica_interno(s); add_child(s)
	for m in s.find_children("*", "MeshInstance3D", true, false): m.layers = 1 << 10; m.set_instance_shader_parameter("luci", Vector4(0.76, 0.76, 0.76, 0.76))
	var cam := Camera3D.new(); cam.fov = 75; cam.far = 400; cam.near = 0.05; add_child(cam); cam.current = true; var k := 2
	while k < a.size():
		if a[k] == "+": k += 1; continue
		var o := Vector3(float(a[k + 1]), float(a[k + 2]), float(a[k + 3])); cam.look_at_from_position(o, Vector3(float(a[k + 4]), float(a[k + 5]), float(a[k + 6])))
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a[k], 0.9); print(a[k], " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); k += 7
	OS.kill(OS.get_process_id())
