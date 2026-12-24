extends RefCounted
## Riferimenti condivisi. Niente autoload e niente class_name: cosi' ogni file si puo' sostituire con un aggiornamento.
const VERSIONE := "1.0.0"
static var gioco: Node            # game/gioco.gd
static var mondo: Node3D          # game/mondo.gd
static var pg: Node3D             # giocatore
static var ui: CanvasLayer
static var suono: Node
static var storia: Node           # missioni
static var magia: Node3D
static var cielo: Node3D
static var mare: Node3D
static var flora: Node3D
static var barca: Node3D
static var luoghi: Node3D
static var nemici: Node3D
static var prova := false         # vero durante i test automatici
static var opz := {}              # opzioni
static var dati := {}             # salvataggio in corso

static func ris(p: String) -> Resource:
	return load(p) if ResourceLoader.exists(p) else null

static func alt(x: float, z: float) -> float:
	return mondo.altezza(x, z) if mondo else 0.0

static func segui(a: float, b: float, k: float, dt: float) -> float:
	return lerpf(a, b, 1.0 - exp(-k * dt))

static func segui3(a: Vector3, b: Vector3, k: float, dt: float) -> Vector3:
	return a.lerp(b, 1.0 - exp(-k * dt))

static func h01(x: float, y := 0.0) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)
