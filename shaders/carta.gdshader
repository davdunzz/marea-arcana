shader_type canvas_item;
// la carta delle Isole Senza Nome: il foglio comincia vuoto, e l'inchiostro arriva dove sei stato
uniform sampler2D piena : filter_linear;
uniform vec3 isole[8];      // centro (0-1) e raggio
uniform float viste[8];
uniform float t = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f *= f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float m = 0.0; float r = n(UV * 38.0) * 0.030 + n(UV * 110.0) * 0.012;
	for (int i = 0; i < 8; i++) { float d = distance(UV, isole[i].xy) + r; m = max(m, viste[i] * smoothstep(isole[i].z * 1.12, isole[i].z * 0.92, d)); }
	vec4 a = texture(TEXTURE, UV), b = texture(piena, UV); COLOR = mix(a, b, m); COLOR.rgb *= 1.0 - 0.10 * m * (1.0 - m) * 4.0;
}
