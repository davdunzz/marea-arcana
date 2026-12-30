extends Node3D
## Una stanza della scuola da sola, com'e' nel gioco (stesso cielo, stessi colori, stesse luci), per provare i ritocchi in fretta.
## stanza.tscn -- stanza=comune q=3 ora=21 dir=/tmp/porto   poi ogni cmd.gd messo nella cartella viene eseguito: extends RefCounted, func vai(o) -> void
const G = preload("res://game/g.gd"); const Mats = preload("res://game/mats.gd"); const Scuola = preload("res://game/scuola.gd"); const Fx = preload("res://game/fx.gd"); const Persone = preload("res://game/persone.gd"); const Spiragli = preload("res://game/spiragli.gd"); const Lampade = preload("res://game/lampade.gd")
var lampade: Node3D
var nome := "comune"; var dir := "/tmp/porto"; var c: Node; var cam: Camera3D; var n: Node3D; var sonda: ReflectionProbe; var gente: Array = []; var luci_: Array = []; var forza := 0.76
func _ready() -> void:
	get_viewport().disable_3d = true; var opz := {"q": "3", "ora": "21"}
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	dir = opz.get("dir", dir); nome = opz.get("stanza", nome); G.opz.qualita = int(opz.q); G.prova = true
	c = load("res://game/cielo.gd").new(); G.cielo = c; add_child(c); c.scorre = false; c.ora = float(opz.ora); c.interno = 1.0; c.qualita(int(opz.q)); c.luce.visible = false; c.scuola(true, Scuola.STANZE[nome]); Mats.rilievo = 1.0 if int(opz.q) >= 2 else 0.0
	cam = Camera3D.new(); cam.fov = 75; cam.far = 400; cam.near = 0.05; add_child(cam); cam.current = true; RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH); get_viewport().positional_shadow_atlas_size = 4096
	var vp := get_viewport(); vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	carica(); print("PRONTO")
	while true:
		await get_tree().process_frame; OS.delay_msec(40); var f := dir + "/cmd.gd"
		if not FileAccess.file_exists(f): continue
		var s := GDScript.new(); s.source_code = FileAccess.get_file_as_string(f); DirAccess.remove_absolute(f)
		if s.reload() == OK: await s.new().vai(self)
		print("FATTO")
func carica() -> void:
	## rilegge la stanza dal disco, anche se e' appena stata ricotta
	if n: n.queue_free(); luci_.clear(); gente.clear()
	n = Node3D.new(); add_child(n); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/scuola.json"))[nome]; var st: Dictionary = Scuola.STANZE[nome]
	Mats._luci.erase(nome); for k in Mats._int.keys(): if String(k).begins_with(nome + "@"): Mats._int.erase(k)
	var s: Node3D = (ResourceLoader.load("res://assets/models/scuola/%s.glb" % nome, "", ResourceLoader.CACHE_MODE_REPLACE_DEEP) as PackedScene).instantiate(); Mats.applica_interno(s, true, nome); n.add_child(s); var me := s.find_children("*", "MeshInstance3D", true, false)
	for m in me: m.layers = 1 << 10; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("mesh", me); luce(0.76)
	for q in d.luci:
		var l := OmniLight3D.new(); l.position = Vector3(q[0], q[1], q[2]); l.light_color = Color(q[3], q[4], q[5]); l.light_energy = q[6] * 1.6; l.omni_range = q[7] * 1.25; l.omni_attenuation = 1.4; l.light_specular = 0.4; l.light_cull_mask = 0xFFBFF; l.set_meta("e", l.light_energy); n.add_child(l); luci_.append(l)
	for q in d.fuochi: Fx.fuoco(n, Vector3(q[0], q[1], q[2]), q[3], false)
	load("res://game/sonde.gd")._c.erase(nome); if lampade: lampade.free()
	lampade = Lampade.new(); add_child(lampade); lampade.entra(nome, d, me)
	specchia(); var sp := Spiragli.new(); n.add_child(sp); sp.prepara(n, me, (st.a + st.b) * 0.5)
func specchia() -> void:
	if sonda: sonda.free()
	var st: Dictionary = Scuola.STANZE[nome]; var a: Vector3 = st.a; var b: Vector3 = st.b; var r := ReflectionProbe.new(); r.size = b - a; r.position = (a + b) * 0.5; r.origin_offset = Vector3(0, a.y + 3.2 - r.position.y, 0); r.interior = true; r.box_projection = true; r.update_mode = ReflectionProbe.UPDATE_ONCE; r.cull_mask = 1 << 10; r.max_distance = 60; r.intensity = 0.75; r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; n.add_child(r); sonda = r
func luce(k: float) -> void:
	k *= float(Scuola.STANZE[nome].get("k", 1.0)); forza = k; for m in n.get_meta("mesh"): m.set_instance_shader_parameter("luci", Vector4(k, k, k, Scuola.finestre(nome, c.notte)))
func persona(id: String, p: Vector3, gr: float, mossa := "fermo3", t := 0.6) -> Node3D:
	var s: Node3D = Persone.crea(id); n.add_child(s); s.position = p; s.rotation_degrees.y = gr; var pl := AnimationPlayer.new(); s.add_child(pl); pl.add_animation_library("", load("res://game/pg.gd").libreria()); if pl.has_animation(mossa): pl.play(mossa); pl.seek(t, true); pl.speed_scale = 0.0
	gente.append(s); return s
func foto(f: String, da: Vector3, a: Vector3, giri := 6) -> void:
	cam.look_at_from_position(da, a); for i in 40: lampade.passo(0.1, da)
	var fi: Color = Lampade.finestre(c.notte); var kf := Scuola.finestre(nome, c.notte); fi = Color(fi.r * kf, fi.g * kf, fi.b * kf); lampade.illumina(gente, forza, fi, 1.0); var am: Color = lampade.ambiente(da, forza, fi)
	if am.a > 0.5: c.amb_scuola = am; c.scena.light_energy = 0.0; for l in luci_: l.light_energy = l.get_meta("e") * 0.5
	get_viewport().disable_3d = false; for i in giri: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, f]); get_viewport().disable_3d = true; print("foto ", f, " disegni ", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), " ktri ", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
