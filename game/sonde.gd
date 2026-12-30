extends RefCounted
## Le sonde di una stanza: quanta luce c'e' in ogni punto dell'aria, calcolata col forno (tools/hd/forno.py). Chi si muove ci legge la luce del posto in cui sta.
const G = preload("res://game/g.gd")
var n := Vector3i.ZERO; var o := Vector3.ZERO; var passo := 1.0; var d := PackedFloat32Array()      # per punto: candele rgb, loro verso xyz, finestre, loro verso xyz, buono, -
static var _c := {}
static func di(stanza: String) -> RefCounted:
	if _c.has(stanza): return _c[stanza]
	_c[stanza] = null; var f := FileAccess.open("res://assets/luce/%s_p.bin" % stanza, FileAccess.READ)
	if f and f.get_32() == 0x31444E53:
		var s: RefCounted = load("res://game/sonde.gd").new(); s.n = Vector3i(f.get_32(), f.get_32(), f.get_32()); s.o = Vector3(f.get_float(), f.get_float(), f.get_float()); s.passo = f.get_float(); s.d = f.get_buffer(s.n.x * s.n.y * s.n.z * 48).to_float32_array(); _c[stanza] = s
	return _c[stanza]
func qui(p: Vector3, candele: float, fin: Color) -> Array:
	## p nelle misure della stanza -> [luce media, verso]. Le sonde finite dentro un muro non contano
	var q := (p - o) / passo; q = q.clamp(Vector3.ZERO, Vector3(n) - Vector3.ONE * 1.001); var a := Vector3i(q.floor()); var f := q - Vector3(a); var c := Vector3.ZERO; var v := Vector3.ZERO; var w := 0.0; var wv := Vector3.ZERO; var pe := 0.0
	for i in 8:
		var k := Vector3i(i & 1, (i >> 1) & 1, i >> 2); var b := a + k; var j := (b.x + n.x * (b.y + n.y * b.z)) * 12; var t := (f.x if k.x else 1.0 - f.x) * (f.y if k.y else 1.0 - f.y) * (f.z if k.z else 1.0 - f.z) * d[j + 10] + 1e-6
		c += Vector3(d[j], d[j + 1], d[j + 2]) * t; v += Vector3(d[j + 3], d[j + 4], d[j + 5]) * t; w += d[j + 6] * t; wv += Vector3(d[j + 7], d[j + 8], d[j + 9]) * t; pe += t
	c /= pe; v /= pe; var g := c.x * 0.32 + c.y * 0.52 + c.z * 0.16; c = Vector3(g, g, g).lerp(c, 0.76);      # come abitua() in luce_cotta
	w /= pe; wv /= pe; var lf := (fin.r + fin.g + fin.b) / 3.0; var lc := (c.x + c.y + c.z) / 3.0 * candele; var lt := maxf(lc + w * lf, 1e-4)
	return [Color(c.x * candele + w * fin.r, c.y * candele + w * fin.g, c.z * candele + w * fin.b), (v * candele + wv * lf) / lt]
static func maglie(x: Node) -> Array:
	if not x.has_meta("maglie_l"): x.set_meta("maglie_l", x.find_children("*", "GeometryInstance3D", true, false))
	return x.get_meta("maglie_l")
static func dai(x: Node3D, l: Array, k := 1.0) -> void:
	## scrive la luce addosso a una persona, senza scatti
	var c: Color = l[0]; var v: Vector3 = l[1]; var w := Vector4(c.r, c.g, c.b, 1.0)
	if x.has_meta("luce_l"): var p: Array = x.get_meta("luce_l"); w = (p[0] as Vector4).lerp(w, k); v = (p[1] as Vector3).lerp(v, k); w.w = 1.0
	x.set_meta("luce_l", [w, v])
	for m in maglie(x): if is_instance_valid(m): m.set_instance_shader_parameter("amb_c", w); m.set_instance_shader_parameter("amb_d", Vector4(v.x, v.y, v.z, 0.0))
static func togli(x: Node3D) -> void:
	if x.has_meta("luce_l"): x.remove_meta("luce_l"); for m in maglie(x): if is_instance_valid(m): m.set_instance_shader_parameter("amb_c", Vector4.ZERO)
