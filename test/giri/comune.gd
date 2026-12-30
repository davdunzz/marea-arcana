extends RefCounted
## Un giro filmato della Sala Comune, per il visore delle stanze (test/stanza.tscn): si copia in <dir>/cmd.gd. SCENA=numero della ripresa, PROVA=1 una foto sola a meta' ripresa, DA e A = solo quei fotogrammi (quelli prima passano in piccolo, cosi' fuoco e persone sono al punto giusto)
const Volto = preload("res://game/volto.gd")
# fotogrammi, da dove (occhio, mira), a dove, campo visivo, fuoco (metri, quanto sfoca)
const SCENE := [
	[105, [Vector3(0.9, 8.72, 14.9), Vector3(-2.6, 8.15, 24.0)], [Vector3(0.1, 8.60, 17.3), Vector3(-3.6, 8.20, 24.2)], 68.0, []],
	[95, [Vector3(-1.9, 8.25, 24.3), Vector3(-7.4, 8.15, 20.9)], [Vector3(-2.9, 8.05, 23.7), Vector3(-7.6, 8.25, 21.0)], 52.0, []],
	[95, [Vector3(1.75, 8.58, 20.35), Vector3(2.28, 8.52, 21.95)], [Vector3(2.0, 8.57, 20.45), Vector3(2.28, 8.53, 21.95)], 33.0, [2.0, 0.09]],
	[95, [Vector3(2.7, 8.35, 16.0), Vector3(5.6, 7.95, 18.0)], [Vector3(3.2, 8.15, 16.25), Vector3(5.3, 7.90, 17.8)], 48.0, [2.9, 0.07]],
	[95, [Vector3(-6.30, 8.07, 19.85), Vector3(-3.95, 8.17, 20.94)], [Vector3(-6.00, 8.10, 20.02), Vector3(-3.95, 8.19, 20.90)], 21.0, [3.0, 0.08]]]
func vai(o) -> void:
	var k := int(OS.get_environment("SCENA")); var prova := OS.get_environment("PROVA") != ""; var s: Array = SCENE[k]; var n: int = s[0]; var da := int(OS.get_environment("DA")); var fin := int(OS.get_environment("A")) if OS.get_environment("A") != "" else n; seed(77 + k)
	var chi := [["olmo", Vector3(2.75, 7, 21.85), -140.0, "fermo2", true], ["viola", Vector3(1.75, 7, 22.05), 118.0, "fermo3", false], ["nico", Vector3(-3.95, 7, 20.75), -90.0, "seduto", true], ["kofi", Vector3(-5.55, 7, 24.35), 170.0, "conserte", false], ["fiammetta", Vector3(-6.35, 7, 23.25), 150.0, "seduto", false], ["eudora", Vector3(-1.2, 7, 26.6), -30.0, "fermo3", false], ["livio", Vector3(5.7, 7, 17.4), -90.0, "seduto", false], ["bianca", Vector3(3.5, 7, 17.4), 90.0, "seduto", false], ["tommaso", Vector3(0.55, 7, 23.9), 90.0, "seduto", false]]
	var v := []; var vuote := "aaeeiiooummnnss   "; var r := RandomNumberGenerator.new(); r.seed = 5 + k
	for q in chi:
		var p: Node3D = o.persona(q[0], q[1], q[2], q[3], 0.3 + 0.7 * v.size()); for a in p.get_children(): if a is AnimationPlayer: a.speed_scale = 1.0
		var vo = Volto.new(p); vo.umore = "sereno"; v.append([vo, p, q[4], 0.0])
	var c: Camera3D = o.cam; c.fov = s[3]
	if not s[4].is_empty(): var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = true; at.dof_blur_far_distance = s[4][0]; at.dof_blur_far_transition = 2.2; at.dof_blur_amount = s[4][1]; c.attributes = at
	var fi: Color = o.Lampade.finestre(o.c.notte); var kf: float = o.Scuola.finestre(o.nome, o.c.notte); fi = Color(fi.r * kf, fi.g * kf, fi.b * kf); var dt := 1.0 / 30.0; var vp: Viewport = o.get_viewport()
	var passi: Array = [n / 2] if prova else range(-24, fin)
	for g in o.find_children("*", "GPUParticles3D", true, false): g.use_fixed_seed = true; g.seed = 11; g.restart(true)
	for f in passi:
		var t := clampf(float(f) / (n - 1), 0.0, 1.0); t = lerpf(t, t * t * (3.0 - 2.0 * t), 0.55); c.look_at_from_position((s[1][0] as Vector3).lerp(s[2][0], t), (s[1][1] as Vector3).lerp(s[2][1], t))
		for i in (40 if f == passi[0] else 1): o.lampade.passo(0.1 if f == passi[0] else dt, c.position)
		o.lampade.illumina(o.gente, o.forza, fi, 1.0); var am: Color = o.lampade.ambiente(c.position, o.forza, fi)
		if am.a > 0.5: o.c.amb_scuola = am; o.c.scena.light_energy = 0.0
		if f == passi[0]: for l in o.luci_: l.light_energy = l.get_meta("e") * 0.5
		for q in v:
			q[3] -= dt; if q[2] and q[3] <= 0.0: q[3] = r.randf_range(0.07, 0.15); q[0].lettera(vuote[r.randi() % vuote.length()])
			q[0].agg(dt, (q[1] as Node3D).global_position + (q[1] as Node3D).global_basis.z * 2.0 + Vector3.UP * 1.62, q[1])
		vp.disable_3d = false; vp.scaling_3d_scale = 0.2 if f < da and not prova else 1.0; await o.get_tree().process_frame
		if f < da: continue
		if prova: for i in 5: await o.get_tree().process_frame
		await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_jpg("%s/f_%d_%04d.jpg" % [o.dir, k, f], 0.95); print("foto f_%d_%04d" % [k, f])
	vp.disable_3d = true
	if not prova: print("FINE"); OS.kill(OS.get_process_id())
	for q in v: o.gente.erase(q[1]); q[1].queue_free()
	c.attributes = null
