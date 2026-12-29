extends CompositorEffect
## La scia del movimento per le riprese (shaders/scia.glsl).
var rd: RenderingDevice; var sh: RID; var pipe: RID; var sp: RID; var sl: RID
var forza := 0.5
var _tp := Transform3D(); var _pp := Projection(); var _ok := false; var _detto := false
func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; needs_motion_vectors = true; access_resolved_color = true; access_resolved_depth = true; rd = RenderingServer.get_rendering_device()
	if rd: RenderingServer.call_on_render_thread(_prepara)
func _prepara() -> void:
	var f: RDShaderFile = load("res://shaders/scia.glsl"); sh = rd.shader_create_from_spirv(f.get_spirv()); if sh.is_valid(): pipe = rd.compute_pipeline_create(sh)
	var s := RDSamplerState.new(); s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; sl = rd.sampler_create(s); sp = rd.sampler_create(RDSamplerState.new())
func salta() -> void: _ok = false
func _render_callback(_tipo: int, dati: RenderData) -> void:
	if rd == null or not pipe.is_valid(): return
	var b: RenderSceneBuffersRD = dati.get_render_scene_buffers(); var sd: RenderSceneDataRD = dati.get_render_scene_data(); if b == null or sd == null: return
	var s: Vector2i = b.get_internal_size(); if s.x == 0 or s.y == 0: return
	var tr := sd.get_cam_transform(); var pr := sd.get_cam_projection(); var tp := _tp; var pp := _pp; var c := _ok; _tp = tr; _pp = pr; _ok = true
	if not c or forza <= 0.0: return
	var ri := pp * Projection(tp.affine_inverse() * tr) * pr.inverse()
	var uso := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	if not b.has_texture("film", "copia"): b.create_texture("film", "copia", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, uso, RenderingDevice.TEXTURE_SAMPLES_1, s, 1, 1, true, false)
	var copia := b.get_texture("film", "copia"); var col := b.get_color_layer(0); var ha: bool = b.has_texture("render_buffers", "velocity"); var ve := b.get_velocity_layer(0) if ha else b.get_depth_layer(0)
	if not _detto: _detto = true; print("SCIA velocita' ", ha, " ", ve.is_valid(), " formato ", rd.texture_get_format(col).format)
	var u := []
	for q in [[0, col, sl], [1, b.get_depth_layer(0), sp], [2, ve, sp]]: var x := RDUniform.new(); x.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; x.binding = q[0]; x.add_id(q[2]); x.add_id(q[1]); u.append(x)
	var f := RDUniform.new(); f.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; f.binding = 3; f.add_id(copia); u.append(f)
	var pc := PackedFloat32Array(); for i in 4: for v in [ri[i].x, ri[i].y, ri[i].z, ri[i].w]: pc.append(v)
	pc.append_array([float(s.x), float(s.y), forza, 1.0 if ha and ve.is_valid() else 0.0]); var by := pc.to_byte_array()
	var ins := UniformSetCacheRD.get_cache(sh, 0, u); var l := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l, pipe); rd.compute_list_bind_uniform_set(l, ins, 0); rd.compute_list_set_push_constant(l, by, by.size()); rd.compute_list_dispatch(l, (s.x - 1) / 8 + 1, (s.y - 1) / 8 + 1, 1); rd.compute_list_end()
	rd.texture_copy(copia, col, Vector3.ZERO, Vector3.ZERO, Vector3(s.x, s.y, 1), 0, 0, 0, 0)
