shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// un banco di pesci: tutto il nuoto sta qui, la CPU non fa niente. Si aprono quando passi in mezzo.
uniform vec3 pg = vec3(0.0, -999.0, 0.0);
uniform vec2 giro = vec2(9.0, 6.0);
uniform float v = 0.5;
uniform vec3 col1 : source_color = vec3(0.9, 0.55, 0.15);
uniform vec3 col2 : source_color = vec3(0.95, 0.93, 0.85);
uniform float dim = 0.4;
varying vec3 q;
vec3 via(vec4 c, float s) {
	float w = s * v * (0.92 + 0.16 * c.y) + (c.x - 0.5) * 1.5;
	float l = 1.0 + (c.z - 0.5) * 0.34 + 0.10 * sin(s * 0.7 + c.y * 9.0);
	return vec3(cos(w) * giro.x * l + sin(w * 2.0) * 1.6, (c.w - 0.5) * 1.9 + 0.7 * sin(w * 1.7 + c.y * 2.0), sin(w) * giro.y * l);
}
void vertex() {
	vec3 a = via(INSTANCE_CUSTOM, TIME), b = via(INSTANCE_CUSTOM, TIME + 0.12);
	vec3 o = NODE_POSITION_WORLD + a - pg; float d = length(o); a += (o / max(d, 0.01)) * 2.6 * smoothstep(3.6, 0.4, d);
	vec3 f = normalize(b - via(INSTANCE_CUSTOM, TIME)), r = normalize(cross(vec3(0, 1, 0), f)), u = cross(f, r);
	vec3 p = VERTEX; q = p; p.x += sin(TIME * (8.0 + INSTANCE_CUSTOM.y * 4.0) + INSTANCE_CUSTOM.x * 40.0 + p.z * 5.0) * 0.09 * (0.5 - p.z);
	float g = dim * (0.75 + 0.5 * INSTANCE_CUSTOM.y); VERTEX = a + (r * p.x + u * p.y + f * p.z) * g; NORMAL = normalize(r * NORMAL.x + u * NORMAL.y + f * NORMAL.z);
}
void fragment() {
	float s = smoothstep(-0.10, 0.12, q.y); vec3 c = mix(col2, col1, s); c = mix(c, vec3(0.05), smoothstep(0.035, 0.02, distance(q.yz, vec2(0.025, 0.34)))); c *= mix(1.0, 0.72, step(abs(fract(q.z * 4.0) - 0.5), 0.10) * step(q.z, 0.2));
	ALBEDO = c; ROUGHNESS = 0.32; SPECULAR = 0.6; METALLIC = 0.25; BACKLIGHT = c * 0.25; NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
