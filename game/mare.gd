extends Node3D
## Il mare: una griglia che segue la camera, le stesse onde dello shader per galleggiare.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Riflesso = preload("res://game/riflesso.gd")
const W := [[0.86, 0.51, 0.062, 0.52], [-0.35, 0.94, 0.095, 0.33], [0.98, -0.17, 0.151, 0.20], [-0.77, -0.64, 0.235, 0.115], [0.29, -0.96, 0.37, 0.066], [0.62, 0.78, 0.58, 0.038]]
var mat: ShaderMaterial
var nodo: MeshInstance3D
var forza := 1.0
var forza_mira := 1.0
var tempo := 0.0
var scie: Array = []
var _sc_t := 0.0
var gorgo := Vector4(0, 0, 60, 0)   # il vortice: x, z, raggio, forza
var gorgo_mira := 0.0
var urti: Array = []                # onde ad anello che si allargano
var linee: Array = []               # strisce che ribollono dove sta per cadere qualcosa
var _pieno := true
var specchio: Riflesso              # quello che si riflette nei porti

func carica() -> void:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var A := 168; var r := [0.0]; var x := 0.0; var p := 0.42
	while x < 7600.0: x += p; r.append(x); p = maxf(0.42, x * 0.037)
	v.append(Vector3.ZERO)
	for i in range(1, r.size()):
		for k in A: var a := TAU * k / A + (i % 2) * PI / A; v.append(Vector3(cos(a) * r[i], 0, sin(a) * r[i]))
	for k in A: ix.append_array([0, 1 + k, 1 + (k + 1) % A])
	for i in range(r.size() - 2):
		for k in A:
			var a := 1 + i * A + k; var b := 1 + i * A + (k + 1) % A; var c := a + A; var d := b + A
			if i % 2 == 0: ix.append_array([a, c, b, b, c, d])
			else: ix.append_array([a, c, d, a, d, b])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); mat = ShaderMaterial.new(); mat.shader = Mats.sh("mare"); mat.render_priority = -20; me.surface_set_material(0, mat)      # il mare si disegna per primo: aloni, scintille, vortici e avvisi gli stanno sopra
	nodo = MeshInstance3D.new(); nodo.mesh = me; nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; nodo.custom_aabb = AABB(Vector3(-7600, -8, -7600), Vector3(15200, 16, 15200)); nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(nodo); nodo.layers = Riflesso.S_OCCHI
	for i in 16: scie.append(Vector4.ZERO)

func specchia(zone: Array[AABB], viste: Array[AABB]) -> void:
	## i tratti d'acqua calma dove il porto si riflette (vuoto: nessuno)
	if zone.is_empty() and specchio == null: return
	if specchio == null: specchio = Riflesso.new(); add_child(specchio); mat.set_shader_parameter("specchio", specchio.get_texture())
	specchio.zone = zone; specchio.viste = viste; specchio.forza = -1.0      # mappa nuova: al prossimo fotogramma ridice tutto a mare e terreno

func collega() -> void:
	var m = G.mondo; gorgo.w = 0.0; gorgo_mira = 0.0; urti.clear(); linee.clear(); _pieno = true
	for q in [["altezze", m.tex_h], ["campi", m.tex_campi], ["moto", load("res://assets/tex/moto_mare.png")], ["meta", m.meta], ["cella", m.cella]]: mat.set_shader_parameter(q[0], q[1])

func _process(dt: float) -> void:
	tempo += dt; forza = G.segui(forza, forza_mira, 0.35, dt)
	RenderingServer.global_shader_parameter_set("orologio", tempo); RenderingServer.global_shader_parameter_set("onde", forza)
	_sc_t -= dt
	for i in 16: scie[i].w = maxf(scie[i].w - dt * 0.16, 0.0); scie[i].z += dt * 0.55 * float(scie[i].w > 0.0)
	mat.set_shader_parameter("scia", scie); _acqua_viva(dt)

func segui(o: Vector3) -> void: nodo.position = Vector3(snappedf(o.x, 2.0), 0, snappedf(o.z, 2.0))

func scia(p: Vector3, f: float) -> void:
	if _sc_t > 0.0: return
	_sc_t = 0.33; scie.pop_back(); scie.push_front(Vector4(p.x, p.z, 1.5, clampf(f, 0, 1)))

func ampiezza(x: float, z: float) -> float:
	var d := -G.alt(x, z); var a: float = G.mondo.aperto(x, z); return lerpf(0.10, 1.0, a) * smoothstep(0.15, 5.0, d) * forza

func livello(x: float, z: float) -> float:
	var h := 0.0
	for i in 6:
		var w: Array = W[i]; var k: float = w[2]; var f: float = (w[0] * x + w[1] * z) * k - tempo * sqrt(9.8 * k) * 0.82 + i * 1.7
		h += w[3] * (exp(1.35 * (sin(f) - 1.0)) * 2.0 - 0.62)
	h *= ampiezza(x, z)
	if gorgo.w > 0.001 or not urti.is_empty(): h += _in_piu(x, z)
	return h

func _in_piu(x: float, z: float) -> float:
	## il vortice scava, le onde ad anello sollevano: le stesse formule dello shader
	var h := 0.0
	if gorgo.w > 0.001: var r := Vector2(x - gorgo.x, z - gorgo.y).length() / gorgo.z; h -= gorgo.w * 7.0 * (1.0 - smoothstep(0.6, 1.0, r)) / (1.0 + 25.0 * r * r)
	for u in urti: var q: float = (Vector2(x, z).distance_to(u.c) - u.r) / (5.0 + u.r * 0.02); h += u.a * exp(-q * q)
	return h * smoothstep(0.15, 5.0, -G.alt(x, z))

func urto(c: Vector3, v := 27.0, fino := 165.0, alto := 1.2, col := Color(0.24, 0.80, 1.0), r0 := 10.0) -> Dictionary:
	## un'onda ad anello: solleva l'acqua (e chi ci galleggia) mentre passa
	if urti.size() >= 6: urti.pop_front()
	var u := {"c": Vector2(c.x, c.z), "r": r0, "r0": r0, "v": v, "fino": fino, "a": 0.0, "alto": alto, "col": col, "f": 0.0}; urti.append(u); return u

func linea(da: Vector3, verso: Vector3, lunga: float, mezza := 3.0) -> Dictionary:
	if linee.size() >= 8: linee.pop_front()
	var l := {"da": da, "verso": verso, "l": lunga, "w": mezza, "f": 0.0, "via": false}; linee.append(l); return l

func _acqua_viva(dt: float) -> void:
	if gorgo_mira > 0.0 or gorgo.w > 0.0: gorgo.w = move_toward(gorgo.w, gorgo_mira, dt * 0.55); mat.set_shader_parameter("gorgo", gorgo)
	if urti.is_empty() and linee.is_empty() and not _pieno: return
	_pieno = not urti.is_empty() or not linee.is_empty()
	for u in urti: u.r += u.v * dt; u.f = smoothstep(0.0, 0.08, (u.r - u.r0) / u.fino) * (1.0 - smoothstep(0.62, 1.0, u.r / u.fino)); u.a = u.alto * u.f
	urti = urti.filter(func(u): return u.r < u.fino)
	for l in linee: l.f = move_toward(l.f, 0.0 if l.via else 1.0, dt * 5.0)
	linee = linee.filter(func(l): return not l.via or l.f > 0.0)
	var a: Array = []; var b: Array = []; var c: Array = []; var d: Array = []
	for u in urti: a.append(Vector4(u.c.x, u.c.y, u.r, u.a)); b.append(Vector4(u.col.r, u.col.g, u.col.b, u.f * u.col.a))
	for l in linee: c.append(Vector4(l.da.x, l.da.z, l.verso.x, l.verso.z)); d.append(Vector4(l.l, l.w, l.f, 0.0))
	a.resize(6); b.resize(6); c.resize(8); d.resize(8)
	for q in [a, b, c, d]:
		for i in q.size(): q[i] = Vector4.ZERO if q[i] == null else q[i]
	mat.set_shader_parameter("n_urti", urti.size()); mat.set_shader_parameter("n_linee", linee.size()); mat.set_shader_parameter("urti", a); mat.set_shader_parameter("urti_tinta", b); mat.set_shader_parameter("linee", c); mat.set_shader_parameter("linee_d", d)

func normale(x: float, z: float, e := 1.2) -> Vector3:
	return Vector3(livello(x - e, z) - livello(x + e, z), 2 * e, livello(x, z - e) - livello(x, z + e)).normalized()
