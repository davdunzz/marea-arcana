extends Node3D
## Quello che la magia si aspetta da chiunque possa essere colpito. Chi eredita da qui ridefinisce solo cio' che gli serve.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Arte = preload("res://game/arte.gd")
var tipo := ""
var scena := "tappa"
var nome := ""
var vita := 100.0
var vita_max := 100.0
var raggio := 1.0
var grande := 1.0
var morto := false
var arrabbiato := true
var invulnerabile := false
var stordito := 0.0
var gelato := 0.0
var brucia := 0.0
var tempra := 0.0
var legato := 0.0
var travolto := 0.0
var abbagliato := 0.0
var quando_muore := Callable()

func pos_centro() -> Vector3: return global_position
func gela(t: float) -> void: gelato = maxf(gelato, t)
func accendi(t: float) -> void: brucia = maxf(brucia, t)
func lega(t: float) -> void: legato = maxf(legato, t)
func solleva(_t: float) -> void: pass
func risucchia(_p: Vector3, _dt: float, _r: float) -> void: pass
func spingi(_v: Vector3) -> void: pass
func svanisci() -> void: queue_free()
func ferito(_tot: float, _magia: String, _da: Vector3) -> void: pass
func muori() -> void: morto = true; Arte.sconfitta(tipo); if quando_muore.is_valid(): quando_muore.call()

func danno(q: float, magia := "", da := Vector3.ZERO) -> void:
	if morto or invulnerabile: return
	var m: float = Arte.debole(tipo, magia)
	if Arte.DONI.has(magia) and q > 2.0: Arte.usa(magia, 1.2); Arte.impara(tipo, magia)
	if gelato > 0.0 and magia in ["vis", "fulgur", "scutum"]: m *= 1.5
	var tot := q * m; vita -= tot; G.suono.combatti = 9.0; G.suono.qui("s_colpo", pos_centro(), 0)
	if magia == "gelum": gela(2.6)
	elif magia == "ignis": accendi(2.5)
	G.ui.segno_colpo(vita <= 0.0, m); ferito(tot, magia, da)
	if vita <= 0.0: vita = 0.0; muori()

func tempi(dt: float) -> void:
	stordito = maxf(stordito - dt, 0.0); gelato = maxf(gelato - dt, 0.0); legato = maxf(legato - dt, 0.0); travolto = maxf(travolto - dt, 0.0); abbagliato = maxf(abbagliato - dt, 0.0); tempra = maxf(tempra - dt, 0.0)
	if brucia > 0.0 and not morto: brucia -= dt; vita -= dt * 5.0; if vita <= 0.0: vita = 0.0; muori()
