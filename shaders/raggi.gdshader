shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, world_vertex_coords;
// i raggi di sole che entrano dalla superficie: seguono chi nuota, senza costare niente alla CPU
global uniform vec3 sole;
global uniform float notte;
uniform float forza = 1.0;
varying vec2 u;
varying float a_;
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float L = 38.0; vec3 cam = CAMERA_POSITION_WORLD; vec2 b = (c.xy - 0.5) * L;
	vec2 p = cam.xz + mod(b - cam.xz + L * 0.5, L) - L * 0.5; vec3 d = normalize(vec3(-sole.x * 0.55, -1.0, -sole.z * 0.55));
	vec3 q = vec3(p.x, cam.y, p.y); vec3 t = q - d * max(cam.y / d.y, 0.0); float l = 15.0; vec3 m = q - cam;
	vec3 s = normalize(cross(d, m + vec3(0.001, 0.0, 0.002))); float w = mix(0.35, 2.4, c.z * c.z) * (0.55 + 0.9 * UV.y);
	VERTEX = t + d * UV.y * l + s * (UV.x - 0.5) * w; u = UV; float r = distance(p, cam.xz);
	float o = 0.5 + 0.5 * sin(TIME * (0.25 + c.w * 0.45) + c.z * 40.0); a_ = o * o * smoothstep(L * 0.5, L * 0.28, r) * smoothstep(0.8, 4.0, r);
}
void fragment() {
	float x = 1.0 - abs(u.x * 2.0 - 1.0); float k = x * x * smoothstep(0.0, 0.06, u.y) * pow(max(1.0 - u.y, 0.0), 1.4);
	ALBEDO = mix(vec3(0.55, 0.95, 0.85), vec3(0.95, 1.0, 0.85), x) * 0.34; ALPHA = k * a_ * forza * (1.0 - notte * 0.8);
}
