shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, world_vertex_coords;
// quello che galleggia nell'acqua, e che da' la misura di quanto ci si muove
global uniform float notte;
uniform float forza = 1.0;
varying vec2 u;
varying float a_;
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float L = 13.0; vec3 cam = CAMERA_POSITION_WORLD; vec3 b = c.xyz * L + vec3(sin(TIME * 0.21 + c.w * 30.0), -TIME * 0.05 * (0.4 + c.w), cos(TIME * 0.17 + c.x * 30.0)) * 0.7;
	vec3 p = cam + mod(b - cam + L * 0.5, L) - L * 0.5; float g = mix(0.006, 0.022, c.w * c.w); vec3 v = p - cam; float r = length(v);
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * g * 2.0; u = UV * 2.0 - 1.0;
	a_ = smoothstep(L * 0.5, L * 0.3, r) * smoothstep(0.3, 1.0, r) * step(p.y, -0.15) * (0.5 + 0.5 * sin(TIME * 0.8 + c.y * 50.0));
}
void fragment() { ALBEDO = vec3(0.62, 0.90, 0.86); ALPHA = smoothstep(1.0, 0.1, length(u)) * a_ * 0.42 * forza * (1.0 - notte * 0.6); }
