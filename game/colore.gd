extends RefCounted
## Il colore dell'immagine finita, come in un film: ombre fredde e luci calde, un aspetto per ogni ora, per il brutto tempo, per le case, la scuola e il mondo sott'acqua.
## E' una tabella di colori (33 per lato) rifatta una fetta per fotogramma, e solo se l'aspetto si e' mosso: la sfumatura e' lenta e non pesa.
const N := 33                       # il motore legge la tabella dal centro delle caselle: ogni casella tiene il colore del proprio centro, e le ultime quasi il bordo
const LUCE := 1.16                 # quanta luce entra nell'occhio di giorno
# ombre r g b, luci r g b (0.5 e' neutro), saturazione, contrasto, quanta luce entra rispetto al giorno
const ASPETTI := {
	"alba": [0.46, 0.485, 0.555, 0.59, 0.52, 0.44, 1.02, 0.14, 1.10],
	"giorno": [0.475, 0.51, 0.535, 0.53, 0.51, 0.475, 1.03, 0.16, 1.0],
	"tramonto": [0.45, 0.485, 0.575, 0.62, 0.52, 0.41, 1.04, 0.12, 1.22],
	"notte": [0.42, 0.54, 0.57, 0.60, 0.52, 0.40, 1.0, 0.10, 1.62],
	"tempesta": [0.47, 0.52, 0.54, 0.49, 0.51, 0.52, 0.80, 0.16, 1.05],
	"interno": [0.475, 0.50, 0.535, 0.55, 0.51, 0.455, 1.0, 0.08, 1.0],
	"scuola": [0.475, 0.50, 0.53, 0.545, 0.51, 0.46, 1.0, 0.04, 1.05],
	"sotto": [0.45, 0.535, 0.56, 0.48, 0.525, 0.53, 1.0, 0.10, 1.0],
}
var env: Environment
var _asp := {}                     # gli stessi numeri, pronti per i conti
var _tav := {}                     # le tabelle: "mondo" cambia con l'ora, "scuola" e "sotto" sono fisse
var _fette: Array[Image] = []; var _b := 0
var _mira := PackedFloat32Array(); var _ora := PackedFloat32Array(); var _fatto := PackedFloat32Array()
var _posto := ""; var _centri := PackedFloat32Array()

func _init(e: Environment) -> void:
	for i in N: _centri.append((0.25 if i == 0 else N - 0.25 if i == N - 1 else i + 0.5) / N)
	env = e; for k in ASPETTI: _asp[k] = PackedFloat32Array(ASPETTI[k])
	_mira = _asp.giorno.duplicate(); _fatto = _mira.duplicate(); _fatto[0] = 9.0; _ora = _mira.duplicate(); _fette = _tutta(_ora); _tav["mondo"] = _nuova(_fette)
	for k in ["scuola", "sotto"]: _tav[k] = _nuova(_tutta(_asp[k]))
	env.adjustment_enabled = true

func tavola() -> Texture3D: return _tav[_posto] if _posto != "" else _tav.mondo

func passo(s: float, mattina: bool, notte: float, tempesta: float, interno: float, gufo: float, posto: String, subito := false) -> void:
	## s: quanto e' alto il sole. Si chiama a ogni fotogramma
	var fissa: PackedFloat32Array = _asp.get(posto, PackedFloat32Array())
	if fissa.is_empty():
		var a: PackedFloat32Array = _asp.alba if mattina else _asp.tramonto; var g: PackedFloat32Array = _asp.giorno; var n: PackedFloat32Array = _asp.notte; var t: PackedFloat32Array = _asp.tempesta; var d: PackedFloat32Array = _asp.interno
		var kg := smoothstep(0.08, 0.42, s); var kn := 1.0 - smoothstep(-0.20, -0.03, s); var kt := tempesta * lerpf(0.9, 0.5, kn); var scarto := 0.0
		for i in 9: var v := lerpf(lerpf(lerpf(a[i], g[i], kg), n[i], kn), t[i], kt if i < 8 else kt * (1.0 - kn)); v = lerpf(v, d[i], interno); _mira[i] = v; if i < 8: scarto = maxf(scarto, absf(v - _fatto[i]))
		env.tonemap_exposure = LUCE * lerpf(_mira[8], 1.15, gufo * 0.6)
		if scarto > 0.10 or subito and scarto > 0.0: _ora = _mira.duplicate(); _fatto = _ora; _b = 0; _fette = _tutta(_ora); _tav.mondo.update(_fette)      # la prima volta, o un salto d'ora: tutta e subito, che nessuno la veda arrivare
		elif _b > 0 or scarto > 0.003:
			if _b == 0: _ora = _mira.duplicate()
			_fette[_b] = _fetta(_b, _ora); _b = (_b + 1) % N
			if _b == 0: _fatto = _ora; _tav.mondo.update(_fette)
	else: env.tonemap_exposure = LUCE * (fissa[8] + (0.35 * notte if posto == "sotto" else 0.0))
	if posto != _posto: _posto = posto; env.adjustment_color_correction = _tav[posto]

func _nuova(f: Array[Image]) -> ImageTexture3D: var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGBAH, N, N, N, false, f); return t
func _tutta(p: PackedFloat32Array) -> Array[Image]:
	var r: Array[Image] = []; for b in N: r.append(_fetta(b, p))
	return r
func _fetta(b: int, p: PackedFloat32Array) -> Image:
	var d := PackedFloat32Array(); d.resize(N * N * 4); var i := 0; var om := (Vector3(p[0], p[1], p[2]) - Vector3.ONE * 0.5) * 0.35; var lu := (Vector3(p[3], p[4], p[5]) - Vector3.ONE * 0.5) * 0.30; var sat := p[6]; var con := p[7]; var tre := Vector3.ONE * 3.0; var bb := _centri[b]
	for g in N:
		var gg := _centri[g]; var l0 := gg * 0.7152 + bb * 0.0722
		for r in N:
			var rr := _centri[r]; var l := l0 + rr * 0.2126; var k := l * l * (3.0 - 2.0 * l); var v := (Vector3.ONE * l).lerp(Vector3(rr, gg, bb), sat).clamp(Vector3.ZERO, Vector3.ONE)
			v = (v.lerp(v * v * (tre - v * 2.0), con) + om * ((1.0 - k) * (1.0 - k)) + lu * k).clamp(Vector3.ZERO, Vector3.ONE); d[i] = v.x; d[i + 1] = v.y; d[i + 2] = v.z; d[i + 3] = 1.0; i += 4
	var im := Image.create_from_data(N, N, false, Image.FORMAT_RGBAF, d.to_byte_array()); im.convert(Image.FORMAT_RGBAH); return im
