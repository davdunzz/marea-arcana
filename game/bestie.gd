extends RefCounted
## I corpi delle creature nuove. Quelle fatte a pezzi si muovono da qui, senza animazioni registrate.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Persone = preload("res://game/persone.gd")
const Pg = preload("res://game/pg.gd")

static func _p(padre: Node3D, me: Mesh, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = me; padre.add_child(m); m.position = pos; m.rotation = rot; m.scale = sc; return m

class Granchio extends Node3D:
	const Mats = preload("res://game/mats.gd")
	var corpo := Node3D.new()
	var zampe := []
	var bracci := []
	var fase := 0.0
	var vel := 0.0                    # quanto corre, 0-1
	var morde := 0.0                  # 1 all'inizio del colpo, poi scende
	var sotto := 0.0                  # 1 = rovesciato
	var _t := 0.0
	var tinta := Color.WHITE
	func _init() -> void:
		add_child(corpo); corpo.position.y = 0.42; var B = load("res://game/bestie.gd"); var g := "creature/granchio"; B._p(corpo, Mats.maglia(g, "guscio"))
		for s in [1.0, -1.0]:
			for i in 4:
				var a := Node3D.new(); corpo.add_child(a); a.position = Vector3(0.50 * s, -0.07, 0.27 - i * 0.19); var y: float = [0.42, 0.14, -0.16, -0.46][i]; a.rotation.y = (-y if s > 0 else PI + y)
				var c: MeshInstance3D = B._p(a, Mats.maglia(g, "coscia")); var p: MeshInstance3D = B._p(c, Mats.maglia(g, "punta"), Vector3(0.50, 0.15, 0)); zampe.append([c, p, i * 1.7 + (0.0 if s > 0 else PI), s])
			var br: MeshInstance3D = B._p(corpo, Mats.maglia(g, "braccio"), Vector3(0.40 * s, 0.0, 0.40), Vector3(0, -0.35 if s > 0 else PI + 0.35, 0)); var ch: MeshInstance3D = B._p(br, Mats.maglia(g, "chela"), Vector3(0.38, 0.07, 0.10 * s), Vector3(0, -0.25 if s > 0 else PI + 0.25, 0), Vector3.ONE * (1.0 if s > 0 else 0.84)); var di: MeshInstance3D = B._p(ch, Mats.maglia(g, "dito"), Vector3(0.0, 0.06, 0.40)); bracci.append([br, ch, di, s])
	func _process(dt: float) -> void:
		_t += dt; fase += dt * (2.0 + 15.0 * vel) * (1.0 if sotto < 0.5 else 1.4); morde = maxf(morde - dt * 1.9, 0.0); var a := 0.05 + 0.22 * vel + 0.25 * sotto
		for z in zampe: var q := sin(fase + z[2]); z[0].rotation.z = q * a + maxf(cos(fase + z[2]), 0.0) * a * 0.9; z[1].rotation.z = -q * a * 1.5; z[0].rotation.y = cos(fase * 0.5 + z[2]) * 0.08 * vel
		var k := sin(minf(1.0 - morde, 1.0) * PI) if morde > 0.0 else 0.0; var apre := 0.28 + sin(_t * 1.7) * 0.12 + (0.6 if morde > 0.55 else -0.35 * k)
		for b in bracci: b[0].rotation.z = 0.12 + sin(_t * 1.3 + b[3]) * 0.05 + k * 0.25; b[0].position.z = 0.40 + k * 0.32; b[2].rotation.x = -maxf(apre, 0.0)
		corpo.position.y = 0.42 + absf(sin(fase)) * 0.025 * vel + sotto * 0.02; corpo.rotation.z = lerp_angle(corpo.rotation.z, PI if sotto > 0.5 else 0.0, 1.0 - exp(-dt * 11.0)); corpo.rotation.x = sin(_t * 5.0) * 0.10 * sotto

static var _roc: StandardMaterial3D
static func golem(cuore := Color(1.0, 0.55, 0.18)) -> Node3D:
	## uno scheletro vestito di sassi
	if _roc == null: _roc = StandardMaterial3D.new(); _roc.albedo_texture = load("res://assets/tex/coast_land_rocks_04_d.webp"); _roc.normal_enabled = true; _roc.normal_texture = load("res://assets/tex/coast_land_rocks_04_n.webp"); _roc.normal_scale = 1.3; _roc.uv1_triplanar = true; _roc.uv1_scale = Vector3.ONE * 1.6; _roc.roughness = 0.95; _roc.albedo_color = Color(0.92, 0.94, 0.88)
	var c := Persone.crea("spaventapasseri"); var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]; for m in c.find_children("*", "MeshInstance3D", true, false): m.queue_free()
	var pezzi := [["pelvis", "spine_01", 0.50, 0.36, 0.42], ["spine_01", "spine_02", 0.62, 0.34, 0.50], ["spine_02", "spine_03", 0.90, 0.46, 0.64], ["spine_03", "neck_01", 1.16, 0.52, 0.76], ["Head", "", 0.34, 0.32, 0.36]]
	for l in ["_l", "_r"]: pezzi.append_array([["upperarm" + l, "lowerarm" + l, 0.40, 0.44, 0.40, 0.14], ["lowerarm" + l, "hand" + l, 0.46, 0.46, 0.46, 0.20], ["hand" + l, "", 0.46, 0.42, 0.46, 0.20], ["thigh" + l, "calf" + l, 0.42, 0.56, 0.44, 0.05], ["calf" + l, "foot" + l, 0.46, 0.54, 0.48, 0.07], ["foot" + l, "ball" + l, 0.42, 0.28, 0.52, 0.07]])
	var k := 0
	for q in pezzi:
		var b := sk.find_bone(q[0]); if b < 0: continue
		var f := sk.find_bone(q[1]) if q[1] != "" else -1; var of := sk.get_bone_rest(f).origin if f >= 0 else (Vector3(0, 0.12, 0) if q[0] == "Head" else Vector3(0, 0.10, 0)); var at := BoneAttachment3D.new(); at.bone_name = q[0]; sk.add_child(at); var me: Mesh = Mats.maglia("natura/roccia" + "ABCDE"[k % 5]); var bb := me.get_aabb(); k += 1
		var m := _p(at, me); m.material_override = _roc; var y := of.normalized() if of.length() > 0.01 else Vector3.UP; var gr := sk.get_bone_global_rest(b).basis.orthonormalized(); var z := (gr.inverse() * Vector3.BACK); z = (z - y * z.dot(y)).normalized(); var x := y.cross(z).normalized(); var ba := Basis(x, y, z).rotated(y, 0.0); var sc := Vector3(q[2] / bb.size.x, q[3] / bb.size.y, q[4] / bb.size.z); m.transform = Transform3D(ba * Basis.from_scale(sc), of * 0.5 - ba * (bb.get_center() * sc) + gr.inverse() * Vector3((float(q[5]) if q.size() > 5 else 0.0) * (1.0 if String(q[0]).ends_with("_l") else -1.0), 0, 0))
		if q[0] == "Head" or q[0] == "spine_03":
			var mb := StandardMaterial3D.new(); mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mb.albedo_color = cuore * 3.2; var em := BoxMesh.new(); em.material = Mats.tieni(mb); em.size = Vector3(0.055, 0.022, 0.03) if q[0] == "Head" else Vector3(0.05, 0.16, 0.03)
			for s in ([-1.0, 1.0] if q[0] == "Head" else [0.0]): var e := _p(at, em); e.transform = Transform3D(ba * Basis(Vector3.BACK, 0.25 * s), of * 0.5 + ba * Vector3(0.07 * s, 0.02, q[4] * 0.5 - 0.012))
	return c

static func spaventapasseri() -> Node3D:
	var c := Persone.crea("spaventapasseri"); var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]; var g := "creature/sacco"; var at := BoneAttachment3D.new(); at.bone_name = "Head"; sk.add_child(at); var hr := sk.get_bone_global_rest(sk.find_bone("Head")).affine_inverse()
	for n in ["testa", "cappello"]: var m := _p(at, Mats.maglia(g, n)); m.transform = hr * Transform3D(Basis(Vector3.RIGHT, 0.10) * Basis.from_scale(Vector3.ONE * 1.12), Vector3(0, 1.60, -0.02))
	for q in [["Head", Vector3(0, 1.53, -0.03), Vector3(PI, 0, 0), 0.9], ["Head", Vector3(0, 1.54, -0.02), Vector3.ZERO, 1.1], ["hand_l", Vector3.ZERO, Vector3.ZERO, 0.8], ["hand_r", Vector3.ZERO, Vector3.ZERO, 0.8], ["foot_l", Vector3.ZERO, Vector3.ZERO, 0.9], ["foot_r", Vector3.ZERO, Vector3.ZERO, 0.9]]:
		var a := BoneAttachment3D.new(); a.bone_name = q[0]; sk.add_child(a); var m := _p(a, Mats.maglia(g, "ciuffo")); var gr := sk.get_bone_global_rest(sk.find_bone(q[0]))
		if q[0] == "Head": m.transform = gr.affine_inverse() * Transform3D(Basis.from_euler(q[2]) * Basis.from_scale(Vector3.ONE * q[3]), q[1])
		else: var gi := sk.get_bone_parent(sk.find_bone(q[0])); var d := (gr.origin - sk.get_bone_global_rest(gi).origin).normalized(); m.transform = gr.affine_inverse() * Transform3D(Basis(Quaternion(Vector3.DOWN, d)) * Basis.from_scale(Vector3.ONE * q[3]), gr.origin - d * 0.03)
	return c

static func affogato() -> Node3D:
	var c := Persone.crea("affogato%d" % (randi() % 3 + 1)); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.55, 2.4, 2.2)
	for o in c.get_meta("occhi"): o.material_override = m
	var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]; var at := BoneAttachment3D.new(); at.bone_name = "Head"; sk.add_child(at); var hr := sk.get_bone_global_rest(sk.find_bone("Head")).affine_inverse()
	for s in [-1.0, 1.0]: var q := _p(at, Fx.quad(Fx.mat(0, 1.6, "", Color(0.35, 1.0, 0.95)), 0.17)); q.position = hr * Vector3(0.033 * s, 1.665, 0.10); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c
