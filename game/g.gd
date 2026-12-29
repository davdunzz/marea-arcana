extends RefCounted
## Riferimenti condivisi. Niente autoload e niente class_name: cosi' ogni file si puo' sostituire con un aggiornamento.
const VERSIONE := "1.0.0"
const Lingua = preload("res://game/lingua.gd")
static var gioco: Node            # game/gioco.gd
static var mondo: Node3D          # game/mondo.gd
static var pg: Node3D             # giocatore
static var ui: CanvasLayer
static var suono: Node
static var voci: Node             # le voci recitate
static var storia: Node           # missioni
static var magia: Node3D
static var cielo: Node3D
static var mare: Node3D
static var flora: Node3D
static var barca: Node3D
static var luoghi: Node3D
static var nemici: Node3D
static var scuola: Node3D         # l'interno di Astralba
static var lezioni: Node          # lezioni e duelli
static var regia: Node            # scene filmate
static var incarichi: Node3D      # piccole storie dei villaggi
static var isole: Node3D          # la terza mappa, quando c'e'
static var pesca: Node3D
static var vivo: Node3D           # il mondo da toccare
static var folla: Node3D          # i passanti
static var lavori: Node3D         # le bacheche dei paesi
static var erbario: Node3D        # erbe, calderoni e boccette
static var insieme: Node           # gli amici collegati; resta anche cambiando partita
static func ferma() -> void:
	## si apre una schermata: da soli il mondo aspetta, con gli amici no
	if insieme != null and insieme.vivo(): pg.fermo = true
	else: gioco.get_tree().paused = true
static var occhio: CanvasLayer     # il cannocchiale
static var rapporto: Node         # il testo da mandare quando qualcosa non va
static var vista := Vector3.INF     # durante le scene: dove sta la camera
static var prova := false         # vero durante i test automatici
static var opz := {}              # opzioni
static var dati := {}             # salvataggio in corso
static var pad := false           # l'ultimo comando e' arrivato da un controller

static func t(x: String) -> String: return Lingua.di(x) if Lingua.en else x   # la frase nella lingua scelta

static func tt(t: String) -> String:
	## testo da mostrare: nella lingua scelta, e al posto di {usa}, {corri}… il nome del tasto di adesso
	if Lingua.en: t = Lingua.di(t)
	if not t.contains("{"): return t
	var c = load("res://game/comodi.gd"); t = t.replace("{passi}", c.passi())
	for a in c.TASTI: if t.contains("{" + a + "}"): t = t.replace("{" + a + "}", c.nome(a) if not Lingua.en else Lingua.di(c.nome(a)))
	return Lingua.gia(t)

static func ris(p: String) -> Resource:
	return load(p) if ResourceLoader.exists(p) else null

static func alt(x: float, z: float) -> float:
	# dentro la scuola vale il suo pavimento, ma solo li' attorno: la barca, in mare, resta in mare
	if scuola and is_instance_valid(scuola) and scuola.dentro != "" and Vector2(x - scuola.global_position.x, z - scuola.global_position.z).length_squared() < 40000.0: return scuola.pavimento(x, z)
	return mondo.altezza(x, z) if mondo else 0.0

static func rinforzo() -> Vector2:
	## quanto sono piu' robusti e piu' cattivi i nemici: nuovo giro, ricordi
	var g := mini(int(dati.get("giro", 0)), 4); var r := Vector2(1.0 + 0.5 * g, 1.0 + 0.28 * g); return r * Vector2(1.45, 1.2) if dati.has("ricordo") else r

static func in_scuola() -> bool: return scuola != null and is_instance_valid(scuola) and scuola.dentro != ""

static func segui(a: float, b: float, k: float, dt: float) -> float:
	return lerpf(a, b, 1.0 - exp(-k * dt))

static func segui3(a: Vector3, b: Vector3, k: float, dt: float) -> Vector3:
	return a.lerp(b, 1.0 - exp(-k * dt))

static func h01(x: float, y := 0.0) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)
