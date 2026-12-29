extends CompositorEffect
## La scia del movimento per le riprese (shaders/scia.glsl).
var rd: RenderingDevice; var sh: RID; var pipe: RID; var sp: RID; var sl: RID; var sh2: RID; var pipe2: RID; var sh3: RID; var pipe3: RID; var bu: RID
var forza := 0.5
var vicino := 0.0                 # in prima persona: la mano
var soggetti: Array = []          # [posto nel mondo, raggio, quanto s'e' mosso]
var fuoco := 0.0                  # a che distanza e' il fuoco (0: tutto nitido)
var diaf := 0.01                  # quanto si apre: raggio dei dischi lontani, in altezze di quadro
var _tp := Transform3D(); var _pp := Projection(); var _ok := false
func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; access_resolved_color = true; access_resolved_depth = true; rd = RenderingServer.get_rendering_device()
	if rd: RenderingServer.call_on_render_thread(_prepara)
func _prepara() -> void:
	var f: RDShaderFile = load("res://shaders/scia.glsl"); sh = rd.shader_create_from_spirv(f.get_spirv()); if sh.is_valid(): pipe = rd.compute_pipeline_create(sh)
	var f2: RDShaderFile = load("res://shaders/scia_copia.glsl"); sh2 = rd.shader_create_from_spirv(f2.get_spirv()); if sh2.is_valid(): pipe2 = rd.compute_pipeline_create(sh2)
	var f3: RDShaderFile = load("res://shaders/scia_prof.glsl"); sh3 = rd.shader_create_from_spirv(f3.get_spirv()); if sh3.is_valid(): pipe3 = rd.compute_pipeline_create(sh3)
	var s := RDSamplerState.new(); s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; sl = rd.sampler_create(s); sp = rd.sampler_create(RDSamplerState.new()); bu = rd.storage_buffer_create(16 * (4 + 4 + 2 + 16))
func salta() -> void: _ok = false
static func _mat(p: Projection, v: PackedFloat32Array) -> void: for i in 4: v.append_array([p[i].x, p[i].y, p[i].z, p[i].w])
func _render_callback(_tipo: int, dati: RenderData) -> void:
	if rd == null or not pipe.is_valid(): return
	var b: RenderSceneBuffersRD = dati.get_render_scene_buffers(); var sd: RenderSceneDataRD = dati.get_render_scene_data(); if b == null or sd == null: return
	var s: Vector2i = b.get_internal_size(); if s.x == 0 or s.y == 0: return
	var tr := sd.get_cam_transform(); var pr := sd.get_cam_projection(); var tp := _tp; var pp := _pp; var c := _ok; _tp = tr; _pp = pr; _ok = true
	var uso := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	if not b.has_texture("film", "copia"): b.create_texture("film", "copia", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, uso, RenderingDevice.TEXTURE_SAMPLES_1, s, 1, 1, true, false)
	var prof: RID = b.get_depth_layer(0)
	if b.get_msaa_3d() != RenderingServer.VIEWPORT_MSAA_DISABLED:
		if not b.has_texture("film", "prof"): b.create_texture("film", "prof", RenderingDevice.DATA_FORMAT_R32_SFLOAT, uso, RenderingDevice.TEXTURE_SAMPLES_1, s, 1, 1, true, false)
		prof = b.get_texture("film", "prof"); var a := RDUniform.new(); a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; a.binding = 0; a.add_id(sp); a.add_id(b.get_depth_layer(0, true)); var z := RDUniform.new(); z.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; z.binding = 1; z.add_id(prof)
		var in3 := UniformSetCacheRD.get_cache(sh3, 0, [a, z]); var l3 := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l3, pipe3); rd.compute_list_bind_uniform_set(l3, in3, 0); rd.compute_list_dispatch(l3, (s.x - 1) / 8 + 1, (s.y - 1) / 8 + 1, 1); rd.compute_list_end()
	var copia := b.get_texture("film", "copia"); var col := b.get_color_layer(0); var v := PackedFloat32Array(); _mat(pr.inverse(), v); _mat(pp * Projection(tp.affine_inverse() * tr), v); var so := soggetti.slice(0, 8)
	v.append_array([float(s.x), float(s.y), forza if c else 0.0, float(so.size()), vicino, 0.0, 0.0, 0.0]); var gi := tr.basis.inverse(); var inv := tr.affine_inverse()
	for i in 8:
		if i < so.size(): var p: Vector3 = inv * (so[i][0] as Vector3); var m: Vector3 = gi * (so[i][2] as Vector3); v.append_array([p.x, p.y, p.z, float(so[i][1]), m.x, m.y, m.z, 0.0])
		else: v.append_array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var by := v.to_byte_array(); rd.buffer_update(bu, 0, by.size(), by); var u := []
	for q in [[0, col, sl], [1, prof, sp]]: var x := RDUniform.new(); x.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; x.binding = q[0]; x.add_id(q[2]); x.add_id(q[1]); u.append(x)
	var f := RDUniform.new(); f.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; f.binding = 2; f.add_id(copia); u.append(f); var g := RDUniform.new(); g.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; g.binding = 3; g.add_id(bu); u.append(g)
	var ins := UniformSetCacheRD.get_cache(sh, 0, u); var l := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l, pipe); rd.compute_list_bind_uniform_set(l, ins, 0); rd.compute_list_dispatch(l, (s.x - 1) / 8 + 1, (s.y - 1) / 8 + 1, 1); rd.compute_list_end()
	var v2 := []
	for q in [[0, copia, sl], [1, prof, sp]]: var x := RDUniform.new(); x.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; x.binding = q[0]; x.add_id(q[2]); x.add_id(q[1]); v2.append(x)
	var y := RDUniform.new(); y.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; y.binding = 2; y.add_id(col); v2.append(y); var pc := PackedFloat32Array([float(s.x), float(s.y), pr.z.z, pr.w.z, fuoco, diaf * s.y, diaf * s.y * 1.35, 0.0]).to_byte_array()
	var in2 := UniformSetCacheRD.get_cache(sh2, 0, v2); var l2 := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l2, pipe2); rd.compute_list_bind_uniform_set(l2, in2, 0); rd.compute_list_set_push_constant(l2, pc, pc.size()); rd.compute_list_dispatch(l2, (s.x - 1) / 8 + 1, (s.y - 1) / 8 + 1, 1); rd.compute_list_end()
