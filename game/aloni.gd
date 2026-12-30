extends MultiMeshInstance3D
## Il velo di luce attorno ai lumi all'aperto (lampioni, lanterne, candele, fuochi): un solo disegno per tutta la mappa, spento di giorno.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
var _posto := {}                   # nodo -> caselle
var _mossi: Array = []             # quelli appesi a barche e navi: seguono le onde
var _tinte := PackedColorArray()    # colore e forza di ognuno: chi si riaccende torna com'era
var _forza := -1.0
func prepara(luci: Array, galla: Array) -> void:
	_posto.clear(); _mossi.clear(); _tinte.clear(); 
	for e in luci: if is_instance_valid(e[0]) and e[6] and e.size() < 8 and _fuori(e[0]): e[0].set_meta("all_aperto", true)      # un fuoco all'aperto: di notte si vede da lontano e scalda piu' largo
	var l := luci.filter(func(e): return is_instance_valid(e[0]) and e.size() < 8 and (not e[5] or e[0].has_meta("all_aperto")))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2.ONE; mm.mesh = q; mm.instance_count = l.size(); multimesh = mm
	var m := ShaderMaterial.new(); m.shader = Mats.sh("alone"); m.render_priority = 2; material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; custom_aabb = AABB(Vector3(-4000, -200, -4000), Vector3(8000, 900, 8000)); _forza = -1.0
	var navi := galla.map(func(e): return e[0])
	for i in l.size():
		var e: Array = l[i]; var c: Color = e[2]; var n: Node3D = e[0]; _tinte.append(Color(c.r, c.g, c.b, clampf(e[3] / 2.2, 0.35, 1.3))); mm.set_instance_custom_data(i, _tinte[i] if not n.has_meta("spento") else Color(0, 0, 0, 0)); _metti(i, n.global_position + e[1], e[4] * 0.42)
		_posto[n] = _posto.get(n, []) + [i]; if n.get_parent() in navi: _mossi.append([i, n, e[1], e[4] * 0.42])
static func _fuori(n: Node) -> bool:
	while n is Node3D:
		if n.has_meta("casa"): return false
		n = n.get_parent()
	return true
func _metti(i: int, p: Vector3, s: float) -> void: multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), p))
func spegni(n: Node3D, si: bool) -> void:
	for i in _posto.get(n, []): multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0) if si else _tinte[i])
func passo(buio: float, foschia: float, aria: float) -> void:
	## aria: in ultra la foschia vera attorno ai lumi fa gia' una parte del lavoro
	var f := smoothstep(0.25, 0.7, buio) * (1.0 - 0.4 * aria); visible = f > 0.01 and multimesh != null and multimesh.instance_count > 0
	if not visible: return
	if absf(f - _forza) > 0.005: _forza = f; (material_override as ShaderMaterial).set_shader_parameter("forza", f)
	(material_override as ShaderMaterial).set_shader_parameter("foschia", foschia)
	for e in _mossi: if is_instance_valid(e[1]): _metti(e[0], (e[1] as Node3D).global_position + e[2], e[3])
