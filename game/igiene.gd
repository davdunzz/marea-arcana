extends CompositorEffect
## Pulizia dell'immagine prima del bagliore: toglie i pixel infiniti o senza senso, che altrimenti diventano dischi bianchi (shaders/igiene.glsl).
var rd: RenderingDevice
var sh: RID
var pipe: RID

func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; rd = RenderingServer.get_rendering_device()
	if rd: RenderingServer.call_on_render_thread(_prepara)

func _prepara() -> void:
	var f: RDShaderFile = load("res://shaders/igiene.glsl"); if f == null: return
	sh = rd.shader_create_from_spirv(f.get_spirv()); if sh.is_valid(): pipe = rd.compute_pipeline_create(sh)

func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and sh.is_valid(): rd.free_rid(sh)

func _render_callback(_tipo: int, dati: RenderData) -> void:
	if rd == null or not pipe.is_valid(): return
	var b: RenderSceneBuffersRD = dati.get_render_scene_buffers(); if b == null: return
	var s: Vector2i = b.get_internal_size(); if s.x == 0 or s.y == 0: return
	for v in b.get_view_count():
		var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.binding = 0; u.add_id(b.get_color_layer(v))
		var insieme := UniformSetCacheRD.get_cache(sh, 0, [u]); var l := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l, pipe); rd.compute_list_bind_uniform_set(l, insieme, 0); rd.compute_list_dispatch(l, (s.x - 1) / 8 + 1, (s.y - 1) / 8 + 1, 1); rd.compute_list_end()
