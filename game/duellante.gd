extends Node3D
## Un avversario umano, in pedana: si muove, para, schiva, carica i colpi. Non si fa male nessuno: a zero si inchina.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Persone = preload("res://game/persone.gd")
const Volto = preload("res://game/volto.gd")
const Pg = preload("res://game/pg.gd")
# vita, danno, attesa fra gli attacchi, velocita' dei colpi, probabilita' di parare e di scansarsi, mosse
const LIVELLI := [
	{"vita": 110.0, "danno": 9.0, "pausa": 2.4, "v": 13.0, "para": 0.12, "scansa": 0.15, "mosse": ["singolo", "singolo", "doppio"]},
	{"vita": 140.0, "danno": 11.0, "pausa": 2.0, "v": 15.0, "para": 0.22, "scansa": 0.25, "mosse": ["singolo", "doppio", "carico"]},
	{"vita": 170.0, "danno": 12.0, "pausa": 1.8, "v": 16.0, "para": 0.28, "scansa": 0.30, "mosse": ["doppio", "ventaglio", "carico"]},
	{"vita": 230.0, "danno": 15.0, "pausa": 2.1, "v": 17.0, "para": 0.10, "scansa": 0.12, "mosse": ["carico", "carico", "fulmine", "singolo"]},
	{"vita": 210.0, "danno": 13.0, "pausa": 1.5, "v": 18.0, "para": 0.45, "scansa": 0.30, "mosse": ["doppio", "ventaglio", "fulmine", "carico"]},
	{"vita": 240.0, "danno": 14.0, "pausa": 1.35, "v": 20.0, "para": 0.40, "scansa": 0.45, "mosse": ["ventaglio", "doppio", "fulmine", "carico", "finta"]},
	{"vita": 320.0, "danno": 16.0, "pausa": 1.15, "v": 22.0, "para": 0.60, "scansa": 0.50, "mosse": ["ventaglio", "doppio", "fulmine", "carico", "finta", "carico"]}]
var tipo := "duellante"
var scena := "duello"
var livello := 1
var modello := "livio"
var tinta := Color(0.72, 0.42, 1.0)
var d: Dictionary
var vita := 100.0
var vita_max := 100.0
var raggio := 0.45
var morto := false                 # "finito": non e' piu' un bersaglio
var arrabbiato := true
var stordito := 0.0
var gelato := 0.0
# cio' che le congiunzioni si aspettano da ogni avversario: qui quasi tutto scivola via
var brucia := 0.0
var tempra := 0.0
var legato := 0.0
var travolto := 0.0
var abbagliato := 0.0
func gela(t: float) -> void: gelato = maxf(gelato, minf(t, 1.4))
func accendi(_t: float) -> void: pass
func lega(_t: float) -> void: pass
func solleva(_t: float) -> void: pass
func risucchia(_p: Vector3, _dt: float, _r: float) -> void: pass
var invulnerabile := true          # finche' non si comincia
var mod: Node3D
var volto: Volto
var anim: AnimationPlayer
var an := ""
var arena := {}                    # {c, ax, lx, lz, y}: centro, asse, mezza lunghezza, mezza larghezza
var finito := Callable()
var attivo := false
var _att := 1.5
var _yaw := 0.0
var _scudo := 0.0
var _bolla: MeshInstance3D
var _colp := 0.0
var _lato := 1.0
var _tl := 0.0
var _scarto := Vector3.ZERO
var _tsc := 0.0
var _spinta := Vector3.ZERO
var _occupato := 0.0
var _mano: Node3D
var _carica: Node3D
var _rit := 0.0

func _ready() -> void:
	d = LIVELLI[clampi(livello, 0, LIVELLI.size() - 1)]; vita_max = d.vita * [0.8, 1.0, 1.25][int(G.opz.get("difficolta", 1))]; vita = vita_max; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var chi: String = Persone.trova(modello, modello); mod = Persone.crea(chi) if chi != "" else Mats.scena("personaggi/" + modello); volto = Volto.new(mod) if mod.has_meta("mosse") else null; if volto: volto.umore = "serio"
	add_child(mod); anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria()); _a("torcia")
	var sk: Array = mod.find_children("*", "Skeleton3D", true, false); var b := BoneAttachment3D.new(); b.bone_name = "hand_l"; sk[0].add_child(b); _mano = b; var w: Node3D = load("res://game/mano.gd").grezza([1, 2, 3, 5, 6, 3, 8, 7][livello % 8]); b.add_child(w); w.position = Vector3(0.0, 0.088, 0.030); w.rotation_degrees = Vector3(0, 0, -72); w.scale = Vector3(1.45, 1.35, 1.45)
	_bolla = MeshInstance3D.new(); var m := SphereMesh.new(); m.radius = 1.25; m.height = 2.5; m.radial_segments = 32; m.rings = 16; var t := ShaderMaterial.new(); t.shader = Mats.sh("energia"); t.set_shader_parameter("tipo", 1); t.set_shader_parameter("sfuma", 0.12); t.set_shader_parameter("rumore", load("res://assets/tex/rumore.png")); t.set_shader_parameter("colore", tinta); m.material = t; _bolla.mesh = m; _bolla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_bolla); _bolla.position.y = 1.0; _bolla.visible = false

func metti(p: Vector3) -> void: global_position = p
func pos_centro() -> Vector3: return global_position + Vector3(0, 1.15, 0)
func punta() -> Vector3: return _mano.global_position + Vector3(0, 0.15, 0) if _mano else pos_centro()
func _a(n: String, v := 1.0, forza := false) -> void:
	if (an == n and not forza) or not anim.has_animation(n): return
	an = n; anim.play(n, 0.16, v); if forza: anim.seek(0.0)

func comincia() -> void: attivo = true; invulnerabile = false; _att = 1.0

func danno(q: float, magia := "", da := Vector3.ZERO) -> void:
	if G.magia: G.magia.Arte.usa(magia, 0.8)
	if morto or invulnerabile: return
	if _scudo > 0.0:
		G.suono.qui("s_scutum", pos_centro(), 0, 1.3); G.ui.segnala("Parato", Color(1, 1, 1, 0.8))
		if livello >= 4 and randf() < 0.45: G.magia.dardo_nemico(punta(), (_mira() - punta()).normalized(), d.danno, d.v, tinta)
		return
	q = minf(q, 34.0)
	if magia in ["vis", "ventus"]: q = minf(q, 12.0)
	vita -= q; _colp = 0.35 if q > 9 else 0.15; G.suono.combatti = 9.0; G.suono.qui("s_colpo", pos_centro(), -2); G.ui.segno_colpo(vita <= 0.0); _a("colpito", 1.3, true)
	if magia == "gelum": gelato = 1.4
	Fx.scoppio(G.magia, pos_centro(), tinta.lightened(0.3), 0.5)
	if vita <= 0.0: _vinto()

func spingi(f: Vector3) -> void: if not morto and _scudo <= 0.0: _spinta += f * 0.5

func _vinto() -> void:
	morto = true; vita = 0.0; attivo = false; _a("accucciato"); G.suono.combatti = 0.0; Fx.scoppio(G.magia, pos_centro(), Color(1, 0.85, 0.5), 1.4)
	if finito.is_valid(): finito.call()
func svanisci() -> void: queue_free()
func muori() -> void: _vinto()

func _mira() -> Vector3: return G.pg.global_position + Vector3(0, 1.05, 0) + G.pg.velocity * clampf(global_position.distance_to(G.pg.global_position) / d.v, 0.0, 0.9) * 0.45

func _process(dt: float) -> void:
	if G.pg == null or arena.is_empty(): return
	stordito = 0.0; gelato = maxf(gelato - dt, 0.0); _colp = maxf(_colp - dt, 0.0); _occupato = maxf(_occupato - dt, 0.0); anim.speed_scale = 0.35 if gelato > 0.0 else 1.0
	if _scudo > 0.0: _scudo -= dt; _bolla.visible = _scudo > 0.0; (_bolla.mesh as SphereMesh).material.set_shader_parameter("vita", clampf(_scudo * 2.5, 0.0, 0.6))
	var v: Vector3 = G.pg.global_position - global_position; v.y = 0; _yaw = lerp_angle(_yaw, atan2(v.x, v.z), 1.0 - exp(-dt * 9.0)); mod.rotation.y = _yaw
	if volto: volto.umore = "paura" if vita < vita_max * 0.25 else ("arrabbiato" if _colp > 0.0 else "serio"); volto.agg(dt, G.pg.cam.global_position, self)
	if not attivo: return
	G.suono.combatti = maxf(G.suono.combatti, 3.0)
	# movimento: distanza giusta lungo la pedana, passi di lato
	var ax: Vector3 = arena.ax; var la := ax.cross(Vector3.UP); var s := (global_position - arena.c as Vector3).dot(ax); var l := (global_position - arena.c as Vector3).dot(la); var sg := (G.pg.global_position - arena.c as Vector3).dot(ax); var dist := absf(s - sg); var vs := 0.0; var verso := signf(s - sg) if absf(s - sg) > 0.1 else 1.0
	_tl -= dt
	if _tl <= 0.0: _tl = randf_range(0.7, 1.9); _lato = [-1.0, 1.0, 0.0][randi() % 3]
	if dist < 7.0: vs = verso * 2.6
	elif dist > 13.0: vs = -verso * 2.4
	var vl := _lato * 1.7; var mol := (0.25 if gelato > 0.0 else 1.0) * (0.0 if _colp > 0.1 or _occupato > 0.0 else 1.0)
	if _tsc > 0.0: _tsc -= dt; vl = _scarto.dot(la) * 9.0; vs = 0.0; mol = 1.0
	_spinta = _spinta.lerp(Vector3.ZERO, 1.0 - exp(-dt * 5.0)); s = clampf(s + (vs * mol + _spinta.dot(ax)) * dt, -arena.lx, arena.lx); l = clampf(l + (vl * mol + _spinta.dot(la)) * dt, -arena.lz, arena.lz); if absf(l) >= arena.lz - 0.01: _lato = -signf(l)
	var np: Vector3 = arena.c + ax * s + la * l; np.y = arena.y; global_position = np
	if _colp <= 0.0 and _occupato <= 0.0: _a("cammina" if mol > 0.0 and (absf(vs) + absf(vl)) > 0.6 else "torcia")
	_difendi(dt, la)
	_att -= dt * (0.4 if gelato > 0.0 else 1.0)
	if _att <= 0.0 and _colp <= 0.0 and not G.pg.fermo: _att = d.pausa * randf_range(0.75, 1.3); call("m_" + d.mosse[randi() % d.mosse.size()])

func _difendi(dt: float, la: Vector3) -> void:
	_rit -= dt
	if _rit > 0.0 or _scudo > 0.0 or _tsc > 0.0 or gelato > 0.0: return
	for c in G.magia.colpi:
		if not c.mio or not is_instance_valid(c.nodo): continue
		var r: Vector3 = pos_centro() - c.nodo.global_position; if r.length() > 6.5 or r.normalized().dot((c.v as Vector3).normalized()) < 0.9: continue
		_rit = 0.8; var k := randf()
		if k < d.para: _scudo = 0.75; _bolla.visible = true; _a("inc_fermo", 1.0, true); _occupato = 0.3; G.suono.qui("s_scutum", pos_centro(), -4, 1.2)
		elif k < d.para + d.scansa: _scarto = la * (1.0 if randf() < 0.5 else -1.0); _tsc = 0.22; G.suono.qui("s_ventus", pos_centro(), -10, 1.6)
		return

# ---------- mosse
func _tira(scarto := 0.0, dn := 1.0, vv := 1.0) -> void:
	if morto or not is_inside_tree(): return
	var o := punta(); var v := (_mira() - o).normalized().rotated(Vector3.UP, scarto); G.suono.qui("s_vis_lancio", o, -2, 1.1); G.magia.dardo_nemico(o, v, d.danno * dn, d.v * vv, tinta)
func _gesto(t := 0.35) -> void: _occupato = t; _a("inc_lancia", 1.5, true)
func _dopo(t: float, f: Callable) -> void: create_tween().tween_callback(f).set_delay(t)
func m_singolo() -> void: _gesto(); _dopo(0.28, _tira)
func m_doppio() -> void: _gesto(0.6); _dopo(0.26, _tira); _dopo(0.56, _tira)
func m_ventaglio() -> void:
	_gesto(0.5); _dopo(0.34, func(): for a in [-0.13, 0.0, 0.13]: _tira(a, 0.75))
func m_finta() -> void: _gesto(0.4); G.suono.qui("s_vuoto", punta(), -4); _dopo(0.75, _tira.bind(0.0, 1.0, 1.35))
func m_carico() -> void:
	_occupato = 1.15; _a("inc_fermo", 1.0, true); var n := Node3D.new(); G.magia.add_child(n); n.global_position = punta(); Fx.magia_aria(n, tinta, 0.35, 30); G.suono.qui("s_nexus", punta(), -8, 1.5); var t := create_tween(); t.tween_interval(0.85); t.tween_callback(func(): if is_instance_valid(n): n.queue_free()); t.tween_callback(func(): if not morto and _colp <= 0.0: _a("inc_lancia", 1.6, true); _tira(0.0, 1.9, 1.7); G.suono.qui("s_ignis", punta(), 0, 0.8))
func m_fulmine() -> void:
	_occupato = 0.8; _a("inc_fermo", 1.0, true); var p: Vector3 = G.pg.global_position; p.y = arena.y + 0.04; segno_a_terra(p, 1.5, 1.05, tinta, d.danno * 1.5)

static func segno_a_terra(p: Vector3, r: float, t: float, c: Color, dn: float) -> void:
	## un cerchio che avvisa, poi il colpo dall'alto
	var n := Node3D.new(); G.magia.add_child(n); n.global_position = p; var q := Fx.cerchio(n, c, r); q.scale = Vector3.ONE * 0.2; var tw := n.create_tween(); tw.tween_property(q, "scale", Vector3.ONE, t * 0.85).set_ease(Tween.EASE_OUT); tw.tween_interval(t * 0.15)
	tw.tween_callback(func():
		var g: Vector3 = G.pg.global_position; Fx.scoppio(G.magia, p + Vector3.UP * 0.5, c, 1.1); Fx.lampo_luce(G.magia, p + Vector3.UP * 1.5, c, 6.0, 9.0, 0.35); Fx.colonna(n, c, 12.0, r * 0.7); G.suono.qui("s_fulgur", p, -6, 1.3); G.pg.scossa = maxf(G.pg.scossa, 0.25)
		if Vector2(g.x - p.x, g.z - p.z).length() < r + 0.15 and absf(g.y - p.y) < 2.4: G.pg.colpisci(dn, p))
	tw.tween_interval(0.35); tw.tween_callback(n.queue_free)
