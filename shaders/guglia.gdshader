shader_type spatial;
#include "flora.gdshaderinc"
// roccia in piedi nel mare: la stessa pietra del terreno, proiettata sui tre assi, con la riga dell'acqua e il verde in cima
uniform sampler2DArray strati_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta = vec3(1.0);
varying vec3 wn; varying vec3 wp; varying float q_;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn2(vec2 p) { vec2 i = floor(p), f = fract(p); f *= f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; q_ = INSTANCE_CUSTOM.x; }
void fragment() {
	vec3 n = normalize(wn), b = pow(abs(n), vec3(5.0)); b /= b.x + b.y + b.z; float d = distance(wp, CAMERA_POSITION_WORLD), far = smoothstep(24.0, 90.0, d); float s = 0.15;
	vec2 u1 = wp.zy * s, u2 = wp.xz * s, u3 = wp.xy * s; vec4 a = texture(strati_d, vec3(u1, 10.0)) * b.x + texture(strati_d, vec3(u2, 10.0)) * b.y + texture(strati_d, vec3(u3, 10.0)) * b.z;
	vec4 g = texture(strati_d, vec3(u1 * 0.23, 10.0)) * b.x + texture(strati_d, vec3(u2 * 0.23, 10.0)) * b.y + texture(strati_d, vec3(u3 * 0.23, 10.0)) * b.z;
	vec4 q1 = texture(strati_n, vec3(u1, 10.0)), q2 = texture(strati_n, vec3(u2, 10.0)), q3 = texture(strati_n, vec3(u3, 10.0)); vec2 t1 = q1.rg * 2.0 - 1.0, t2 = q2.rg * 2.0 - 1.0, t3 = q3.rg * 2.0 - 1.0; vec3 na = vec3(0.0, -t1.y, t1.x) * b.x + vec3(t2.x, 0.0, -t2.y) * b.y + vec3(t3.x, -t3.y, 0.0) * b.z; float ao = q1.a * b.x + q2.a * b.y + q3.a * b.z, ru = q1.b * b.x + q2.b * b.y + q3.b * b.z;
	float l = dot(a.rgb, vec3(0.33)), lg = dot(g.rgb, vec3(0.33)); vec3 c = mix(a.rgb * (0.55 + lg * 1.6), g.rgb * 1.25, far * 0.7);
	float co = vn2(vec2(atan(n.x, n.z) * 3.0 + wp.x * 0.35 + wp.z * 0.35, wp.y * 0.05)); c *= mix(vec3(1.16, 1.10, 1.02), vec3(0.62, 0.60, 0.60), smoothstep(0.45, 0.85, co) * (1.0 - b.y));
	c *= mix(0.94, 1.08, 0.5 + 0.5 * sin(wp.y * 1.7 + vn2(wp.xz * 0.2) * 4.0)); c *= tinta * (0.86 + 0.28 * q_);
	float ve = smoothstep(0.52, 0.80, n.y + (l - 0.3) * 0.7 + (vn2(wp.xz * 0.5) - 0.5) * 0.3) * smoothstep(2.2, 5.0, wp.y); c = mix(c, vec3(0.060, 0.080, 0.022) * (0.55 + l * 2.6), ve * 0.86);
	float r = wp.y + (vn2(wp.xz * 0.9) - 0.5) * 0.5; c = mix(c, vec3(0.62, 0.60, 0.53) * (0.5 + l), smoothstep(0.9, 1.25, r) * smoothstep(2.1, 1.5, r) * 0.55); float bg = smoothstep(1.15, 0.55, r); c *= mix(vec3(1.0), vec3(0.30, 0.31, 0.27), bg);
	if (wp.y < 0.0) c *= mix(vec3(1.0), vec3(0.45, 0.8, 0.85), clamp(-wp.y * 0.12, 0.0, 1.0));
	ALBEDO = c; float k = mix(1.0, 0.4, far); vec3 w = normalize(n + na * 1.3 * k * (1.0 - ve * 0.5)); NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
	ROUGHNESS = mix(ru, 0.24, bg * step(0.0, wp.y)); SPECULAR = 0.35; AO = ao * mix(1.0, 0.55 + a.a * 0.45, 0.7); AO_LIGHT_AFFECT = 0.3;
}
