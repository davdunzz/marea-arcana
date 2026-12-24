extends Node3D
## Animali: gabbiani in stormo, cervi e volpi che scappano, mucche al pascolo, balene e delfini al largo.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
var stormi: Array = []
var bestie: Array = []
var mare_: Array = []
var _t := 0.0
var _tm := 0.0
const TIPI := {"cervo": [0.42, 9.0, 16.0], "cerva": [0.40, 9.0, 16.0], "volpe": [0.24, 7.0, 11.0], "cavallo": [0.44, 8.0, 5.0], "mucca": [0.36, 3.0, 0.0], "asino": [0.38, 4.0, 0.0], "cane": [0.24, 5.0, 0.0]}

func carica() -> void:
	var sh := Shader.new(); sh.code = "shader_type spatial;render_mode cull_disabled;void vertex(){float f=sin(TIME*(6.+INSTANCE_CUSTOM.x*2.)+INSTANCE_CUSTOM.y*6.28);f*=smoothstep(-.4,.5,sin(TIME*.4+INSTANCE_CUSTOM.y*20.));VERTEX.y+=abs(VERTEX.x)*(f*.55+.12)-pow(abs(VERTEX.x),2.)*.12;}void fragment(){ALBEDO=mix(vec3(.93,.94,.96),vec3(.18,.19,.22),smoothstep(.75,.95,abs(UV.x*2.-1.)));ROUGHNESS=.8;BACKLIGHT=vec3(.3);}"
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var P := [[-1.0, -0.06], [-0.5, -0.16], [-0.08, -0.14], [0.08, -0.14], [0.5, -0.16], [1.0, -0.06]]; var Q := [[-1.0, -0.02], [-0.5, 0.12], [-0.08, 0.14], [0.08, 0.14], [0.5, 0.12], [1.0, -0.02]]
	for i in 5:
		for v in [P[i], Q[i], P[i + 1], P[i + 1], Q[i], Q[i + 1]]: st.set_uv(Vector2(v[0] * 0.5 + 0.5, 0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(v[0] * 0.62, 0, v[1]))
	for v in [Vector3(-0.08, 0, -0.14), Vector3(0, 0.05, 0.36), Vector3(0.08, 0, -0.14), Vector3(-0.07, 0, -0.12), Vector3(0.0, 0.02, -0.40), Vector3(0.07, 0, -0.12)]: st.set_uv(Vector2(0.5, 0)); st.set_normal(Vector3.UP); st.add_vertex(v)
	var me := st.commit(); var m := ShaderMaterial.new(); m.shader = sh; me.surface_set_material(0, m)
	var P0: Dictionary = G.luoghi.P; var cen := [P0.inizio, P0.faro, P0.caletta] if G.mondo.nome == "isola" else [P0.molo, P0.faro, P0.astralba, P0.isola1, P0.isola2, P0.isola3, P0.naufragio, P0.lago]
	for c in cen:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = 9; var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 60, 120)); i.visibility_range_end = 420; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); i.position = Vector3(c.x, maxf(c.y, 0.0) + 20.0, c.z); var u := []
		for k in 9: mm.set_instance_custom_data(k, Color(randf(), randf(), 0, 0)); u.append([randf_range(12, 38), randf_range(0.22, 0.42) * (1 if randf() < 0.7 else -1), randf() * TAU, randf_range(-6, 9)])
		stormi.append([mm, u, i])
	if G.mondo.nome == "brumaria":
		var c: Vector3 = P0.colledoro
		for q in [["mucca", 52, 40], ["mucca", 58, 46], ["mucca", 48, 50], ["asino", 38, -8], ["cavallo", 62, 20], ["cavallo", 68, 26]]: bestia(q[0], Vector3(c.x + q[1], 0, c.z + q[2]))
		bestia("cane", P0.portolume + Vector3(6, 0, 14)); bestia("asino", P0.campo + Vector3(8, 0, 7))
		for i in 26:
			var r := RandomNumberGenerator.new(); r.seed = 400 + i; var b: Vector3 = [P0.selva, P0.fonte, P0.ambra, P0.bivio, P0.borgosalice, P0.madre][i % 6]
			for k in 10: var p := b + Vector3(r.randf_range(-190, 190), 0, r.randf_range(-190, 190)); if G.alt(p.x, p.z) > 5.0 and G.mondo.normale(p.x, p.z).y > 0.86 and not G.nemici.sicuro(p): bestia(["cervo", "cerva", "volpe", "cerva"][i % 4], p); break
		for q in [["balena", 420, 1900, 5.5], ["balena", -1880, 300, 6.5], ["delfino", -420, 1500, 1.5], ["delfino", 200, 1560, 1.5], ["delfino", 900, 1650, 1.5], ["balena", 1890, -300, 6.0]]: _marino(q[0], q[1], q[2], q[3])
	else: bestia("volpe", P0.tempio + Vector3(22, 0, -14)); _marino("delfino", 150, 330, 1.5); _marino("delfino", 175, 350, 1.5); _marino("balena", -330, 330, 5.0)

func bestia(t: String, p: Vector3) -> void:
	var n := Node3D.new(); n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(n); n.position = Vector3(p.x, G.alt(p.x, p.z), p.z); bestie.append({"n": n, "t": t, "m": null, "a": null, "casa": n.position, "meta": n.position, "att": randf() * 5.0, "yaw": randf() * TAU, "fuga": 0.0, "an": ""})

func _marino(t: String, x: float, z: float, s: float) -> void:
	var m := Mats.scena("creature/" + t); add_child(m); m.scale = Vector3.ONE * s; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; var n: String = a.get_animation_list()[0]; a.get_animation(n).loop_mode = Animation.LOOP_LINEAR; a.play(n); mare_.append([m, Vector2(x, z), t, randf() * TAU, false, a])

func _an(b: Dictionary, suff: String, v := 1.0) -> void:
	if b.an == suff: return
	b.an = suff; var n: String = "AnimalArmature|" + suff; if b.a.has_animation(n): b.a.get_animation(n).loop_mode = Animation.LOOP_LINEAR; b.a.play(n, 0.3, v)

func _process(dt: float) -> void:
	if G.pg == null or not G.gioco.in_gioco: return
	_t += dt; var o: Vector3 = G.pg.global_position
	for s in stormi:
		if s[2].global_position.distance_to(o) > 430.0: continue
		s[2].visible = G.cielo.notte < 0.6
		for k in 9: var u: Array = s[1][k]; var a: float = u[2] + _t * u[1]; var p := Vector3(cos(a) * u[0], u[3] + sin(_t * 0.5 + k) * 2.0, sin(a) * u[0]); var d := signf(u[1]); s[0].set_instance_transform(k, Transform3D(Basis(Vector3.UP, atan2(-sin(a) * d, cos(a) * d)) * Basis(Vector3.BACK, -0.35 * d), p))
	for b in bestie:
		var n: Node3D = b.n; var v: Vector3 = o - n.position; var dist := v.length()
		if dist > 150.0:
			if b.m: b.m.queue_free(); b.m = null
			continue
		var T: Array = TIPI[b.t]
		if b.m == null: b.m = Mats.scena("creature/" + b.t); n.add_child(b.m); b.m.scale = Vector3.ONE * T[0]; b.a = b.m.find_children("*", "AnimationPlayer", true, false)[0]; b.an = ""
		b.att -= dt; b.fuga = maxf(b.fuga - dt, 0.0); var vel := 0.0; var dir := Vector3.ZERO
		if T[2] > 0.0 and dist < T[2] and G.pg.modo != "barca": b.fuga = 3.5
		if b.fuga > 0.0: dir = Vector3(-v.x, 0, -v.z).normalized(); vel = T[1]
		else:
			var w: Vector3 = b.meta - n.position; w.y = 0
			if w.length() < 1.0:
				if b.att <= 0.0:
					var a := randf() * TAU; b.att = randf_range(4, 14); b.meta = b.casa + Vector3(cos(a), 0, sin(a)) * randf_range(3, 18)
			elif b.att <= 0.0 or b.an == "Walk": dir = w.normalized(); vel = 1.1
		if vel > 0.0:
			var p := n.position + dir * vel * dt; var y: float = G.alt(p.x, p.z)
			if y > 0.6 and absf(y - n.position.y) < 1.2: n.position = Vector3(p.x, y, p.z)
			else: b.meta = b.casa; b.fuga = 0.0
			b.yaw = lerp_angle(b.yaw, atan2(dir.x, dir.z), 1.0 - exp(-dt * 6.0)); _an(b, "Gallop" if vel > 3 else "Walk")
		else: _an(b, "Eating" if int(b.casa.x) % 2 == 0 else "Idle")
		b.m.rotation.y = b.yaw
	for q in mare_:
		var m: Node3D = q[0]; var R := 40.0 if q[2] == "balena" else 24.0; var w := 0.09 if q[2] == "balena" else 0.30; var a: float = q[3] + _t * w; var p := Vector3(q[1].x + cos(a) * R, 0, q[1].y + sin(a) * R)
		if Vector2(p.x - o.x, p.z - o.z).length() > 600.0: m.visible = false; continue
		m.visible = true; var salto := sin(_t * (0.35 if q[2] == "balena" else 1.5) + q[3]); var y: float = salto * (2.6 if q[2] == "balena" else 1.5) - (2.9 if q[2] == "balena" else 0.7); m.position = Vector3(p.x, y, p.z); var inc := cos(_t * (0.35 if q[2] == "balena" else 1.5) + q[3]) * (0.28 if q[2] == "balena" else 0.75)
		m.rotation = Vector3(-inc, atan2(-sin(a), cos(a)), 0)
		if salto > 0.93 and not q[4]:
			q[4] = true
			if p.distance_to(o) < 140: G.suono.qui("s_tuffo", p, 4, 0.55 if q[2] == "balena" else 0.9, 22)
			if q[2] == "balena": preload("res://game/fx.gd").emetti(self, {"pos": p + Vector3(0, 1.5, 0), "una": true, "espl": 0.4, "n": 40, "vita": 1.8, "m": preload("res://game/fx.gd").mat(0, 1.0), "dim": 1.0, "vel": 6.0, "vel2": 9.5, "dir": Vector3.UP, "spread": 12, "grav": Vector3(0, -6, 0), "col": [Color(0.9, 0.97, 1, 0.55), Color(0.9, 0.97, 1, 0)], "scala": [0.4, 1.2, 2.2], "aabb": 20.0, "vis": 600})
		elif salto < 0.0: q[4] = false

func svuota() -> void:
	for c in get_children(): c.queue_free()
	stormi.clear(); bestie.clear(); mare_.clear()
