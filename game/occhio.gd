extends CanvasLayer
## Il cannocchiale: si tiene premuto, la rotella avvicina, il clic segna sulla carta e sulla bussola quello che si sta guardando.
const G = preload("res://game/g.gd")
const Carta = preload("res://game/carta.gd")
const VETRO := """shader_type canvas_item;
uniform float apre = 0.0; uniform float rap = 1.78;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(rap, 1.0); float r = length(p); float R = mix(1.25, 0.462, apre); float w = fwidth(r) * 1.5;
	float fuori = smoothstep(R - w, R + w, r); float anello = fuori * (1.0 - smoothstep(R + 0.017, R + 0.017 + w, r)); float a = atan(p.y, p.x);
	vec3 ottone = vec3(0.60, 0.42, 0.18) * (0.50 + 0.50 * abs(sin(a * 1.0 + 0.7))) * (0.75 + 0.25 * smoothstep(0.0, 0.008, r - R));
	float bordo = smoothstep(R * 0.66, R, r) * 0.62;
	float croce = (step(abs(p.y), fwidth(p.y) * 0.6) * step(0.018, abs(p.x)) * step(abs(p.x), 0.060) + step(abs(p.x), fwidth(p.x) * 0.6) * step(0.018, abs(p.y)) * step(abs(p.y), 0.060)) * 0.75;
	COLOR = vec4(mix(mix(vec3(0.012, 0.009, 0.006), ottone, anello), vec3(1.0, 0.93, 0.78), croce * (1.0 - fuori)), max(max(fuori, bordo * apre), croce * apre));
}"""
var aperto := 0.0
var zoom := 4.0
var punto := Vector3.INF           # che cosa c'e' in mezzo alla lente
var _v: ColorRect
var _lab: Label
var _aiuto: Label
var _t := 0.0

func _ready() -> void:
	layer = 11; process_mode = Node.PROCESS_MODE_PAUSABLE
	_v = ColorRect.new(); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = VETRO; _v.material = m; _v.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_v); _v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lab = G.ui._lab("", 25, Color(1.0, 0.95, 0.84), G.ui.f_testo); add_child(_lab); G.ui._ancora(_lab, 0.5, 0.60, 900)
	_aiuto = G.ui._lab("", 18, Color(1.0, 0.95, 0.84, 0.72), G.ui.f_testo); add_child(_aiuto); G.ui._ancora(_aiuto, 0.115, 0.42, 300); visible = false

func attivo() -> bool: return aperto > 0.02
func _vale() -> bool:
	return G.gioco.in_gioco and bool(G.dati.get("cannocchiale", false)) and not G.pg.fermo and G.ui.schermo == null and G.ui.dial.is_empty() and not G.in_scuola() and G.pg.modo in ["piedi", "seduto", "barca", "bordo", "scopa"] and not G.pg.immerso
func stringe() -> float: return lerpf(1.0, zoom, smoothstep(0.0, 1.0, aperto))
func campo(f: float) -> float: return rad_to_deg(2.0 * atan(tan(deg_to_rad(f) * 0.5) / stringe())) if attivo() else f
func dolce() -> float: return 1.0 / stringe() if attivo() else 1.0
func rotella(v: int) -> void: zoom = clampf(zoom * (1.18 if v > 0 else 1.0 / 1.18), 2.5, 9.0); G.suono.fai("s_clic", -16, 1.6 + zoom * 0.05)

func _process(dt: float) -> void:
	var su: bool = Input.is_action_pressed("cannocchiale") and _vale(); var prima := aperto; aperto = move_toward(aperto, 1.0 if su else 0.0, dt * (4.5 if su else 6.5))
	if prima <= 0.0 and aperto > 0.0: G.suono.fai("p_legno2", -8, 1.5); _t = 0.0; _aiuto.text = G.tt("Rotella\npiù vicino, più lontano\n\n{lancia}\nsegna sulla carta")
	if G.ui.hud.modulate.a != 1.0 or aperto > 0.0: G.ui.hud.modulate.a = 1.0 - smoothstep(0.0, 0.6, aperto)      # dentro la lente niente barre ne' bussola
	if aperto <= 0.0: visible = false; punto = Vector3.INF; return
	visible = true; var s := get_viewport().get_visible_rect().size; (_v.material as ShaderMaterial).set_shader_parameter("apre", smoothstep(0.0, 1.0, aperto)); (_v.material as ShaderMaterial).set_shader_parameter("rap", s.x / maxf(s.y, 1.0))
	_lab.modulate.a = smoothstep(0.6, 1.0, aperto); _aiuto.modulate.a = _lab.modulate.a; _t -= dt; if _t > 0.0: return
	_t = 0.12; punto = _guardato(); _lab.text = "" if punto == Vector3.INF else dove(punto) + "   ·   " + lontano(G.pg.global_position.distance_to(punto))

func _guardato() -> Vector3:
	## il primo pezzo di mondo sulla linea dello sguardo: prima le cose solide li' vicino, poi la terra e il mare fino all'orizzonte
	var c: Camera3D = G.pg.cam; var o := c.global_position; var d := -c.global_basis.z; var q := PhysicsRayQueryParameters3D.create(o, o + d * 260.0, 1); q.exclude = [G.pg.get_rid()]; var r := c.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty(): return r.position
	var t := 1.0; var m: float = G.mondo.meta
	for i in 420:
		var p := o + d * t; if absf(p.x) > m or absf(p.z) > m or t > 5000.0: return Vector3.INF
		var h := p.y - maxf(G.alt(p.x, p.z), 0.0); if h <= 0.0: return Vector3(p.x, maxf(G.alt(p.x, p.z), 0.0), p.z)
		if d.y > 0.0 and h > 420.0: return Vector3.INF
		t += clampf(h * 0.45, 0.6 + t * 0.004, 60.0)
	return Vector3.INF

static func lontano(d: float) -> String: return "%d m" % int(roundf(d / 5.0) * 5.0) if d < 995.0 else ("%.1f km" % (d / 1000.0)).replace(".", "." if G.Lingua.en else ",")
static func dove(p: Vector3) -> String:
	var N: Dictionary = Carta.NOMI.get(G.mondo.nome, {}); var k0 := ""; var d0 := 1e9
	for k in N: if G.luoghi.P.has(k): var q: Vector3 = G.luoghi.P[k]; var d := Vector2(q.x - p.x, q.z - p.z).length(); if d < d0: d0 = d; k0 = k
	if k0 != "" and d0 < (150.0 if k0 in Carta.GRANDI else 90.0): return G.t(N[k0])
	if p.y < 0.3 and G.alt(p.x, p.z) < -1.5: return G.t("Mare aperto")
	return G.t("Terre senza nome") if k0 == "" or d0 > 520.0 else G.Lingua.gia(G.t("Dalle parti di %s") % G.t(N[k0]))

func segna() -> void:
	if aperto < 0.7: return
	punto = _guardato()
	if punto == Vector3.INF: G.ui.suggerisci("Lì c'è solo cielo", 2.0); return
	if not Carta.appunta(punto, 1): G.ui.suggerisci("La carta è piena di appunti: cancellane qualcuno", 3.0); return
	G.gioco.segna(punto); G.suono.fai("s_stella", -7, 1.25); G.ui.notifica(G.Lingua.gia(G.t("Segnato sulla carta: %s") % dove(punto)))
