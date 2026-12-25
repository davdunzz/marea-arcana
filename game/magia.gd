extends Node3D
## I nove incantesimi e i loro effetti.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Arte = preload("res://game/arte.gd")
const Mago = preload("res://game/mago.gd")
const ORDINE := ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"]
const INFO := {
	"lux": {"nome": "Lux", "col": Color(1.0, 0.88, 0.55), "mana": 6.0, "attesa": 0.5, "descr": "Una luce che ti segue e risveglia le rune. Acceca le Ombre.", "uso": "{lancia}: accendi, o lancia luce sulle rune"},
	"vis": {"nome": "Vis", "col": Color(0.70, 0.45, 1.0), "mana": 4.0, "attesa": 0.35, "descr": "Solleva le cose pesanti come fossero pensieri.", "uso": "Tieni premuto per sollevare, {scaglia} per scagliare"},
	"ignis": {"nome": "Ignis", "col": Color(1.0, 0.45, 0.12), "mana": 12.0, "attesa": 0.42, "descr": "Fuoco. Accende bracieri, brucia rovi e nemici.", "uso": "{lancia}: palla di fuoco"},
	"ventus": {"nome": "Ventus", "col": Color(0.62, 0.95, 0.88), "mana": 12.0, "attesa": 0.65, "descr": "Una raffica. Guarda a terra e ti solleva; in aria tieni {salta} per planare.", "uso": "{lancia}: raffica. Verso terra: balzo. In barca: vento in poppa"},
	"nexus": {"nome": "Nexus", "col": Color(1.0, 0.80, 0.28), "mana": 20.0, "attesa": 1.0, "descr": "Ricuce ciò che è spezzato.", "uso": "{lancia} su qualcosa di rotto che brilla d'oro"},
	"scutum": {"nome": "Scutum", "col": Color(0.35, 0.72, 1.0), "mana": 22.0, "attesa": 1.2, "descr": "Uno scudo che ferma tutto per cinque secondi.", "uso": "{lancia}: alza lo scudo"},
	"gelum": {"nome": "Gelum", "col": Color(0.60, 0.90, 1.0), "mana": 14.0, "attesa": 0.55, "descr": "Gela i nemici. Sull'acqua crea lastre su cui camminare.", "uso": "{lancia}: scheggia di ghiaccio. Sull'acqua: una lastra"},
	"fulgur": {"nome": "Fulgur", "col": Color(0.62, 0.72, 1.0), "mana": 24.0, "attesa": 0.95, "descr": "Un fulmine dal cielo, dove guardi.", "uso": "{lancia}: fulmine. Spezza i cristalli neri"},
	"volatus": {"nome": "Volatus", "col": Color(0.82, 0.62, 1.0), "mana": 0.0, "attesa": 0.8, "descr": "La scopa ricorda come si vola. Tu pure, a quanto pare.", "uso": "{lancia}: sali o scendi dalla scopa"}}
var scelto := "lux"
var attesa := 0.0
var luce_on := false
var globo: Node3D
var preso: RigidBody3D
var dist_preso := 4.0
var scudo: MeshInstance3D
var t_scudo := 0.0
var colpi: Array = []              # proiettili: {nodo, v, vita, tipo, mio, danno}
var bersagli: Array = []           # {id, magia, pos/nodo, raggio, fatto}
var lastre: Array = []
var raggio_vis: MeshInstance3D
var _im: ImmediateMesh
var auto_tieni := false
var nascosto := 0.0                # la nube bianca: nessuno ti vede
var turbini: Array = []            # {nodo, v, t, r}
var braci: Array = []              # {nodo, p, r, t, s}
var scagliati: Array = []          # {r, t, v}
var _t_punge := 0.0
var _t_scudo0 := 5.0
var _fili_im: ImmediateMesh

func conosce(s: String) -> bool: return (G.dati.get("incantesimi", []) as Array).has(s)
func trattiene() -> bool: return preso != null
func scudo_attivo() -> bool: return t_scudo > 0.0
func colore(s: String) -> Color:
	var c: Color = INFO[s].col; var b := int(G.dati.get("bacchetta", 0))
	return Mago.tinta(c if b == 0 else c.lerp([Color.WHITE, Color(1.0, 0.75, 0.35), Color(0.35, 1.0, 0.75), Color(0.75, 0.35, 1.0)][b], 0.22))
var muti := {}                     # parole rubate: nome -> secondi
func grado(s: String) -> int: return Arte.grado(s)
func potenza(s := "") -> float: return (1.0 + 0.08 * Arte.grado(s) if s != "" else 1.0) * (1.25 if G.lezioni and G.lezioni.effetti.has("brace") else 1.0) * (1.35 if int(G.dati.get("bacchetta", 0)) > 0 else 1.0) * (1.0 + 0.1 * int(G.dati.get("potere", 0)))

func _ready() -> void:
	_im = ImmediateMesh.new(); raggio_vis = MeshInstance3D.new(); raggio_vis.mesh = _im; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true; raggio_vis.material_override = m; _fili_im = ImmediateMesh.new(); var fi := MeshInstance3D.new(); fi.mesh = _fili_im; fi.material_override = m; fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(fi); raggio_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; raggio_vis.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(raggio_vis)

func scegli(s: String) -> void:
	if conosce(s) and s != scelto: molla(); scelto = s; G.suono.fai("s_passa", -8); G.ui.agg_incantesimi()

func ruota(d: int) -> void:
	var l := ORDINE.filter(conosce)
	if l.size() > 1: scegli(l[posmod(l.find(scelto) + d, l.size())])

func impara(s: String) -> void:
	if not G.dati.has("incantesimi"): G.dati.incantesimi = []
	if not conosce(s): G.dati.incantesimi.append(s)
	scelto = s; G.ui.agg_incantesimi()

func bersaglio(id: String, magia: String, n: Variant, raggio: float, fatto: Callable, aura := true) -> void:
	togli_bersaglio(id); var b := {"id": id, "magia": magia, "nodo": n if n is Node3D else null, "pos": n if n is Vector3 else Vector3.ZERO, "raggio": raggio, "fatto": fatto, "aura": null}
	if aura:
		var a := Node3D.new(); add_child(a); a.global_position = _pb(b); Fx.magia_aria(a, INFO[magia].col, raggio * 0.55, 26); b.aura = a
	bersagli.append(b)

func togli_bersaglio(id: String) -> void:
	for b in bersagli.duplicate():
		if b.id == id:
			if b.aura and is_instance_valid(b.aura): b.aura.queue_free()
			bersagli.erase(b)

func _pb(b: Dictionary) -> Vector3: return b.nodo.global_position + b.pos if b.nodo and is_instance_valid(b.nodo) else b.pos

func _tocca(magia: String, p: Vector3, r := 0.6) -> bool:
	for b in bersagli.duplicate():
		if b.magia == magia and _pb(b).distance_to(p) < b.raggio + r: var f: Callable = b.fatto; togli_bersaglio(b.id); Arte.usa(magia, 3.0); f.call(); return true
	return false

func mira(maxd := 60.0) -> Dictionary:
	var c: Camera3D = G.pg.cam; var o := c.global_position; var d := -c.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(o, o + d * maxd, 1 | 4 | 8); q.exclude = [G.pg.get_rid()]; q.collide_with_areas = false; var r := get_world_3d().direct_space_state.intersect_ray(q); var t := maxd; var out := {"pos": o + d * maxd, "nor": Vector3.UP, "corpo": null, "acqua": false, "colpito": false}
	if r: t = o.distance_to(r.position); out.pos = r.position; out.nor = r.normal; out.corpo = r.collider; out.colpito = true
	# terreno lontano, fuori dalle collisioni caricate
	var s := 6.0
	while s < t and s < maxd:
		var p := o + d * s; var h: float = G.alt(p.x, p.z)
		if p.y < h - 0.3: out.pos = Vector3(p.x, h, p.z); out.nor = G.mondo.normale(p.x, p.z); out.colpito = true; t = s; break
		s += 1.5 if s < 60 else 4.0
	if d.y < -0.01 and o.y > 0.0:
		var ta := -o.y / d.y; var pa := o + d * ta
		if ta < t and ta < maxd and G.alt(pa.x, pa.z) < -0.1: out.pos = pa; out.nor = Vector3.UP; out.acqua = true; out.corpo = null; out.colpito = true
	return out

func _process(dt: float) -> void:
	if G.pg == null: return
	for k in muti.keys(): muti[k] -= dt; if muti[k] <= 0.0: muti.erase(k); G.ui.agg_incantesimi()
	attesa = maxf(attesa - dt, 0.0); nascosto = maxf(nascosto - dt, 0.0); _colpi(dt); _tieni(dt); _scudo(dt); _arte(dt)
	if globo:
		var t := Time.get_ticks_msec() * 0.001; var c: Camera3D = G.pg.cam; var m := c.global_position + c.global_basis * Vector3(-0.75 + sin(t * 1.1) * 0.08, 0.35 + sin(t * 1.7) * 0.07, -1.5); globo.global_position = G.segui3(globo.global_position, m, 5, dt)
	for l in lastre.duplicate():
		l.t -= dt
		if l.t < 1.5: l.nodo.scale = Vector3.ONE * maxf(l.t / 1.5, 0.01)
		if l.t <= 0.0: l.nodo.queue_free(); lastre.erase(l)

func premi() -> void:
	if (G.dati.get("incantesimi", []) as Array).is_empty() or attesa > 0.0 or (G.pg.modo == "acqua" and not G.pg.immerso): return
	if muti.has(scelto): G.suono.fai("s_vuoto", -6, 0.7); G.ui.segnala("…", Color(0.7, 0.6, 1.0)); attesa = 0.3; return
	var i: Dictionary = INFO[scelto]
	if G.pg.modo == "scopa" and scelto not in ["volatus", "ignis", "fulgur", "lux", "gelum"] and grado("volatus") < 2: return
	if G.pg.immerso and scelto in ["ignis", "volatus"]: attesa = 0.6; G.pg.bolle(G.pg.punta(), 16, 0.11); G.suono.fai("s_bracciata", -8, 1.6); G.ui.segnala("Bolle.", Color(0.7, 0.95, 1.0)); return
	if G.pg.mana < i.mana: G.suono.fai("s_vuoto", -8); G.ui.lampo_mana(); return
	G.pg.mana -= i.mana; attesa = i.attesa; G.pg.lancia_anim(scelto); G.dati["lanci"] = int(G.dati.get("lanci", 0)) + 1
	Fx.emetti(self, {"pos": G.pg.punta(), "una": true, "n": 12, "vita": 0.4, "m": Fx.mat(3, 3.0), "dim": 0.05, "vel": 0.6, "vel2": 1.8, "col": [Color.WHITE, colore(scelto), Color(colore(scelto), 0)]})
	if scelto != "volatus": Arte.usa(scelto, 0.2)
	call("fai_" + scelto); G.storia.lanciato(scelto)

func rilascia() -> void: if preso: molla()
func destro() -> void: if preso: scaglia()

# ---------- Lux
func fai_lux() -> void:
	if G.lezioni and G.lezioni.lux_stella(): return
	G.suono.fai("s_lux", -5); var m := mira(40.0); var col := colore("lux")
	for b in bersagli: if b.magia == "lux" and (_pb(b).distance_to(m.pos) < b.raggio + 1.5 or _sulla_linea(_pb(b), b.raggio, 40.0)): _dardo("lux", 34.0, 0.0); return
	if luce_on: spegni_lux()
	else:
		luce_on = true; globo = Node3D.new(); add_child(globo); globo.global_position = G.pg.punta(); var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.86, 0.62); l.light_energy = 2.6; l.omni_range = 19.0 if grado("lux") < 1 else 25.0; l.omni_attenuation = 1.1; l.shadow_enabled = int(G.opz.get("qualita", 2)) >= 2; globo.add_child(l)
		var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(0, 3.6, "", Color(1.0, 0.86, 0.62)), 0.5); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; globo.add_child(q); Fx.magia_aria(globo, col, 0.18, 16)
	var o: Vector3 = G.pg.global_position + Vector3.UP; var g := grado("lux"); var ra := 13.0 if g < 1 else 18.0
	if scudo_attivo() and not G.nemici.vicini(o, 24.0).is_empty():
		Arte.scopri("alba"); ra = 24.0; G.pg.vita = minf(G.pg.vita + 25.0, G.pg.vita_max); Fx.lampo_luce(self, o, Color(1.0, 0.92, 0.7), 16.0, 40.0, 0.9); G.suono.fai("s_sigillo", -6, 1.6); for e in G.nemici.vicini(o, 24.0): e.danno(24.0 * potenza("lux"), "lux", o)
	if g >= 4: G.pg.vita = minf(G.pg.vita + 12.0, G.pg.vita_max)
	onda(o, col, ra); G.nemici.stordisci(o, ra, 2.2 if g < 1 else 3.4, 4.0 if g < 4 else 18.0)

func spegni_lux() -> void: luce_on = false; if globo: globo.queue_free(); globo = null

func _sulla_linea(p: Vector3, r: float, md: float) -> bool:
	var o: Vector3 = G.pg.cam.global_position; var d: Vector3 = G.pg.guarda(); var t := (p - o).dot(d); return t > 0.0 and t < md and (o + d * t).distance_to(p) < r + 0.5

func onda(p: Vector3, c: Color, r: float) -> void:
	var s := MeshInstance3D.new(); var m := SphereMesh.new(); m.radius = 1.0; m.height = 2.0; var t := ShaderMaterial.new(); t.shader = Mats.sh("energia"); t.set_shader_parameter("tipo", 1); t.set_shader_parameter("colore", c); t.set_shader_parameter("rumore", load("res://assets/tex/rumore.png")); m.material = t; s.mesh = m; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s); s.global_position = p; s.scale = Vector3.ONE * 0.2
	var tw := s.create_tween().set_parallel(); tw.tween_property(s, "scale", Vector3.ONE * r, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART); tw.tween_method(func(v): t.set_shader_parameter("vita", v), 0.8, 0.0, 0.7); tw.chain().tween_callback(s.queue_free)

# ---------- proiettili
func _dardo(tipo: String, v: float, danno: float, da := Vector3.INF, verso := Vector3.INF, mio := true, tinta := Color(0.55, 0.22, 1.0), gr := 1.0) -> Dictionary:
	var c: Color = colore(tipo) if mio and INFO.has(tipo) else tinta; var n := Node3D.new(); add_child(n); var o: Vector3 = G.pg.punta() if da == Vector3.INF else da; n.global_position = o
	var d: Vector3 = (mira(120.0).pos - o).normalized() if verso == Vector3.INF else verso
	var q := MeshInstance3D.new(); q.mesh = Fx.quad(Fx.mat(0, 2.3 if tipo != "gelum" else 3.2, "", c if tipo != "ignis" else Color(1.0, 0.36, 0.07)), (1.3 if tipo in ["ignis", "gelum"] else 0.95) * gr); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(q); var mt: ShaderMaterial = q.mesh.material
	if tipo == "ignis": Fx.emetti(n, {"n": 22, "vita": 0.42, "m": Fx.mat(4, 1.5, "fire.webp"), "dim": 0.85 * gr, "vel": 0.3, "forma": 0.12 * gr, "col": [Color(1, 0.50, 0.16, 0.75), Color(1, 0.24, 0.05, 0.6), Color(0.5, 0.07, 0.02, 0)], "scala": [0.7, 1.0, 0.4], "anim": true})
	Fx.emetti(n, {"n": 26, "vita": 0.6, "m": Fx.mat(3, 3.5), "dim": 0.12, "vel": 0.4, "vel2": 1.3, "forma": 0.1, "grav": Vector3(0, -1.5, 0), "col": [c.lightened(0.45), c, Color(c, 0)], "scala": [1.0, 0.7, 0.0]})
	if tipo == "gelum": var k := Mats.scena("oggetti/cristallo2"); n.add_child(k); k.scale = Vector3(0.35, 0.45, 0.35); k.rotation_degrees.x = 90
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = 2.2; l.omni_range = 7.0; n.add_child(l); if absf(d.y) < 0.99: n.look_at(o + d)
	var cc := {"nodo": n, "v": d * v, "vita": 4.0, "tipo": tipo, "mio": mio, "danno": danno, "mat": mt, "tinta": tinta, "gr": gr}; colpi.append(cc); return cc

func dardo_nemico(da: Vector3, verso: Vector3, danno: float, v := 13.0, tinta := Color(0.55, 0.22, 1.0)) -> void: _dardo("vis", v, danno, da, verso, false, tinta)

func _colpi(dt: float) -> void:
	var sp := get_world_3d().direct_space_state
	for c in colpi.duplicate():
		var n: Node3D = c.nodo; c.vita -= dt; var a := n.global_position
		if c.has("cerca") and is_instance_valid(c.cerca) and not c.cerca.morto: c.v = (c.v as Vector3).lerp((c.cerca.pos_centro() - a).normalized() * 20.0, 1.0 - exp(-dt * 7.0))
		var b: Vector3 = a + c.v * dt; var fine := false; var p := b; var nor := Vector3.UP
		if c.mio:
			var e = G.nemici.colpito_da(a, b, 0.75)
			if e and c.get("evita") != e:
				fine = true; p = e.pos_centro(); c["preso"] = e; if c.tipo != "lux": e.danno(c.danno, c.tipo if INFO.has(c.tipo) else "eco", a)
				if c.tipo == "scintilla": e.accendi(2.5)
			if not fine:
				for q in bersagli: if q.magia == c.tipo and _pb(q).distance_to(b) < q.raggio + 0.4: fine = true; p = b; break
		else:
			var g: Vector3 = G.pg.global_position + Vector3(0, 1.1, 0)
			if g.distance_to(b) < 0.8 + (0.5 if scudo_attivo() else 0.0):
				if scudo_attivo() and not c.has("rif"):
					if t_scudo > _t_scudo0 - (PARATA if grado("scutum") < 2 else PARATA + 0.2): _parata(c, b); continue
					Arte.usa("scutum", 1.5); if grado("scutum") >= 4: _parata(c, b, false); continue
				fine = true; p = b; G.pg.colpisci(c.danno, a)
		if not fine:
			var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 4); var r := sp.intersect_ray(q)
			if r: fine = true; p = r.position; nor = r.normal
			elif b.y < G.alt(b.x, b.z): fine = true; p = Vector3(b.x, G.alt(b.x, b.z), b.z)
			elif b.y < G.mare.livello(b.x, b.z) and G.alt(b.x, b.z) < -0.05 and a.y >= G.mare.livello(a.x, a.z) - 0.05: fine = true; p = b; nor = Vector3.UP; if c.tipo == "gelum" and c.mio: _lastra(b)
		if fine or c.vita <= 0.0:
			colpi.erase(c); n.queue_free()
			if fine: _impatto(c, p, nor)
		else: n.global_position = b

func _impatto(c: Dictionary, p: Vector3, nor: Vector3) -> void:
	var col: Color = colore(c.tipo) if c.mio and INFO.has(c.tipo) else c.tinta; var g := grado(c.tipo) if c.mio and INFO.has(c.tipo) else 0; var gr: float = c.get("gr", 1.0)
	match c.tipo:
		"ignis":
			G.suono.qui("s_scoppio", p, 2, 1.0, 12); Fx.scoppio(self, p, Color(1.0, 0.5, 0.15), 1.1 * gr); G.pg.scossa = maxf(G.pg.scossa, clampf(0.5 * gr - p.distance_to(G.pg.global_position) * 0.02, 0, 0.4 * gr))
			Fx.emetti(self, {"pos": p + nor * 0.4, "una": true, "n": 5, "vita": 0.75, "m": Fx.mat(4, 1.7, "explosion.webp"), "dim": 2.8 * gr, "vel": 0.6, "forma": 0.4, "col": [Color(1, 0.58, 0.24, 0.9), Color(1, 0.36, 0.11, 0.8), Color(0.9, 0.22, 0.06, 0)], "anim": true, "scala": [0.8, 1.2, 1.4]})
			Fx.emetti(self, {"pos": p + nor * 0.4, "una": true, "n": 9, "vita": 2.2, "m": Fx.mat_fumo(), "dim": 1.7, "vel": 0.6, "vel2": 1.6, "grav": Vector3(0, 0.6, 0), "col": [Color(0.14, 0.13, 0.13, 0), Color(0.2, 0.19, 0.18, 0.4), Color(0.3, 0.3, 0.3, 0)], "scala": [0.5, 1.2, 1.9], "anim": true, "damp": 0.8})
			if c.mio:
				G.nemici.area(p, 2.8 * gr, c.danno * 0.6, "ignis"); _tocca("ignis", p, 1.2)
				if g >= 2 and nor.y > 0.6 and p.y > G.mare.livello(p.x, p.z) + 0.05: brace(p, 2.0 * gr, 4.0)
				if g >= 3: _scintille(p, c.get("preso"))
		"gelum":
			G.suono.qui("s_gelum", p, -2, 1.1, 9); Fx.scoppio(self, p, col, 0.7)
			if c.mio:
				_tocca("gelum", p, 0.8)
				if g >= 2 and c.has("preso"): onda(p, col, 3.4); for q in G.nemici.vicini(p, 3.4, c.preso): q.gela(2.2)
		"lux": G.suono.qui("s_lux", p, 0, 1.2, 9); Fx.scoppio(self, p, col, 0.8); _tocca("lux", p, 1.2)
		_: G.suono.qui("s_colpo", p, -6, 1.3); Fx.scoppio(self, p, col, 0.6)

const PARATA := 0.42                # secondi dopo Scutum in cui un colpo torna al mittente
func _parata(c: Dictionary, p: Vector3, piena := true) -> void:
	c.mio = true; c["rif"] = true; c.vita = 4.0; c.danno = maxf(c.danno, 12.0) * 2.2; var e = null; var bd := 1e9; if not piena: c.danno *= 0.5
	for q in G.nemici.vivi: if is_instance_valid(q) and not q.morto: var d: float = q.pos_centro().distance_to(p) - q.pos_centro().direction_to(p).dot(-G.pg.guarda()) * -6.0; if d < bd: bd = d; e = q
	c.v = ((e.pos_centro() - p).normalized() if e else G.pg.guarda()) * maxf((c.v as Vector3).length() * 1.7, 26.0)
	if not piena: G.suono.fai("s_scutum", -8, 1.7); return
	Arte.usa("scutum", 4.0); G.pg.mana = minf(G.pg.mana + 26.0, G.pg.mana_max); onda(p, colore("scutum"), 5.0); G.suono.fai("s_scutum", 0, 1.6); G.suono.fai("s_campana", -10, 1.8); G.pg.scossa = 0.25; G.ui.segnala("Parata!", Color(0.55, 0.85, 1.0)); G.dati["parate"] = int(G.dati.get("parate", 0)) + 1
	if not G.prova: Engine.time_scale = 0.35; await get_tree().create_timer(0.22, true, false, true).timeout; Engine.time_scale = 1.0

func fai_ignis() -> void: var g := grado("ignis"); G.suono.fai("s_ignis", -5, 1.0 if g < 4 else 0.8); _dardo("ignis", 38.0, 34.0 * potenza("ignis") * (1.25 if g >= 4 else 1.0), Vector3.INF, Vector3.INF, true, Color.WHITE, 1.65 if g >= 4 else 1.0)
func fai_gelum() -> void:
	G.suono.fai("s_gelum", -7); var q := 22.0 * potenza("gelum"); _dardo("gelum", 40.0, q)
	if grado("gelum") >= 3: var o: Vector3 = G.pg.punta(); var d: Vector3 = (mira(120.0).pos - o).normalized(); for a in [-0.10, 0.10]: _dardo("gelum", 40.0, q * 0.55, o, d.rotated(Vector3.UP, a), true, Color.WHITE, 0.75)

func _scintille(p: Vector3, tranne) -> void:
	var k := 0
	for e in G.nemici.vicini(p, 13.0, tranne):
		var c := _dardo("scintilla", 13.0, 13.0 * potenza("ignis"), p + Vector3(0, 0.8, 0), Vector3(randf_range(-1, 1), 1.4, randf_range(-1, 1)).normalized(), true, Color(1.0, 0.5, 0.14), 0.7); c["cerca"] = e; c.vita = 1.8; if tranne != null: c["evita"] = tranne
		k += 1; if k >= 3: break

func brace(p: Vector3, r: float, t: float) -> void:
	## terreno in fiamme
	if braci.size() > 7: var v: Dictionary = braci.pop_front(); v.nodo.queue_free()
	var n := Node3D.new(); add_child(n); n.global_position = p; var pa := Fx.emetti(n, {"n": 26, "vita": 0.8, "m": Fx.mat(4, 2.2, "fire.webp"), "dim": 1.15, "vel": 0.5, "vel2": 1.2, "dir": Vector3.UP, "spread": 12, "box": Vector3(r * 0.62, 0.05, r * 0.62), "grav": Vector3(0, 0.8, 0), "col": [Color(1, 0.55, 0.2, 0), Color(1, 0.45, 0.14, 0.85), Color(0.7, 0.12, 0.03, 0)], "scala": [0.5, 1.0, 0.5], "anim": true, "ruota": false, "vis": 110}); G.luoghi.luce(n, Vector3(0, 0.9, 0), Color(1.0, 0.5, 0.2), 2.6, 8.0, true, true); G.suono.qui("s_soffio", p, -6, 1.4)
	braci.append({"nodo": n, "p": p, "r": r, "t": t, "s": 0.0, "pa": pa})

func turbine(p: Vector3, v: Vector3, t: float, r: float, c: Color) -> void:
	## una colonna d'aria che gira e tira a se' chi le sta vicino
	if turbini.size() > 3: var z: Dictionary = turbini.pop_front(); z.nodo.queue_free()
	var n := Node3D.new(); add_child(n); n.global_position = p; var m := Fx.colonna(n, Color(c, 0.75), 4.6 * r / 2.2, r * 0.95, 0.9); (m.mesh as CylinderMesh).bottom_radius = r * 0.22; (m.mesh as CylinderMesh).rings = 6
	Fx.emetti(n, {"n": 46, "vita": 1.1, "m": Fx.mat(3, 1.8), "dim": 0.10, "vel": 0.4, "vel2": 1.0, "anello": r * 0.8, "orbita": 0.9, "loc": true, "grav": Vector3(0, 4.0, 0), "col": [Color(c, 0), c, Color(c, 0)], "vis": 110}); Fx.emetti(n, {"n": 12, "vita": 1.2, "m": Fx.mat_fumo(0.1), "dim": 1.6, "vel": 0.6, "vel2": 1.4, "anello": r * 0.7, "orbita": 0.6, "loc": true, "grav": Vector3(0, 1.4, 0), "col": [Color(0.8, 0.82, 0.8, 0), Color(0.8, 0.82, 0.8, 0.26), Color(0.8, 0.82, 0.8, 0)], "scala": [0.5, 1.0, 1.5], "anim": true, "vis": 90})
	m.create_tween().set_loops().tween_property(m, "rotation:y", TAU, 0.55).as_relative(); G.suono.qui("s_ventus", p, 0, 0.7, 12); turbini.append({"nodo": n, "v": v, "t": t, "r": r, "s": 0.0})

func arco(a: Vector3, b: Vector3, col: Color) -> void:
	## una scarica tra due punti
	var im := ImmediateMesh.new(); var mi := MeshInstance3D.new(); mi.mesh = im; mi.material_override = raggio_vis.material_override; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); var sg := randf() * 99.0; var l := a.distance_to(b)
	var f := func(al: float):
		im.clear_surfaces(); var c: Vector3 = G.pg.cam.global_position
		for q in [[0.13, 0.35], [0.045, 1.0]]:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in 15:
				var k := i / 14.0; var v := a.lerp(b, k) + (Vector3(G.h01(i, sg) - 0.5, G.h01(i, sg + 3.0) - 0.5 + 0.12 * l * 0.2, G.h01(i, sg + 7.0) - 0.5) * minf(l * 0.22, 1.7) * sin(k * PI)); var la := (b - a).cross(c - v).normalized() * (q[0] as float); var cc := Color(col.r * 2.2, col.g * 2.2, col.b * 2.4, (q[1] as float) * al)
				im.surface_set_color(cc); im.surface_add_vertex(v + la); im.surface_set_color(cc); im.surface_add_vertex(v - la)
			im.surface_end()
	f.call(1.0); var tw := mi.create_tween(); tw.tween_method(f, 1.0, 0.0, 0.32); tw.tween_callback(mi.queue_free); Fx.scoppio(self, b, col, 0.7); G.suono.qui("s_scarica", b, -3, 1.0, 13)

func _arte(dt: float) -> void:
	# il globo che punge
	if luce_on and globo and grado("lux") >= 2:
		_t_punge -= dt
		if _t_punge <= 0.0:
			_t_punge = 0.5; var l: Array = G.nemici.vicini(G.pg.global_position, 10.0)
			if not l.is_empty(): _t_punge = 1.3; var e: Node3D = l[0]; arco(globo.global_position, e.pos_centro(), Color(1.0, 0.86, 0.5)); e.danno(7.0 * potenza("lux"), "lux", globo.global_position)
	for b in braci.duplicate():
		b.t -= dt; b.s -= dt
		if b.s <= 0.0: b.s = 0.4; for e in G.nemici.vicini(b.p, b.r + 0.3): e.accendi(1.6)
		if b.t <= 0.0: braci.erase(b); b.pa.emitting = false; var n: Node3D = b.nodo; n.create_tween().tween_callback(n.queue_free).set_delay(1.0)
	for t in turbini.duplicate():
		t.t -= dt; t.s -= dt; var n: Node3D = t.nodo; var p := n.global_position + (t.v as Vector3) * dt; p.y = G.segui(n.global_position.y, maxf(G.alt(p.x, p.z), 0.0) if not G.in_scuola() else n.global_position.y, 10, dt); n.global_position = p; n.scale = Vector3.ONE * clampf(t.t * 2.0, 0.05, 1.0)
		for e in G.nemici.vicini(p, t.r + 3.5): e.risucchia(p, dt, t.r)
		if t.s <= 0.0: t.s = 0.5; for e in G.nemici.vicini(p, t.r + 1.0): e.danno(4.0 * potenza("ventus"), "eco", p)
		if t.t <= 0.0: turbini.erase(t); n.queue_free()
	for s in scagliati.duplicate():
		s.t -= dt; var r: RigidBody3D = s.r
		if s.t <= 0.0 or not is_instance_valid(r) or r == preso: scagliati.erase(s); continue
		var e = G.nemici.colpito_da(r.global_position - r.linear_velocity * dt, r.global_position, 0.9); var urto: bool = (r.linear_velocity - (s.v as Vector3)).length() > 7.0; s.v = r.linear_velocity
		if e or urto:
			scagliati.erase(s); var p := r.global_position; if e: Arte.usa("vis", 3.0); e.danno(44.0 * potenza("vis"), "vis", p); e.spingi(r.linear_velocity.limit_length(12.0) * 0.8)
			G.suono.qui("s_pietra", p, 2, 0.8, 14)
			if grado("vis") >= 2: onda(p, colore("vis"), 4.5); G.nemici.area(p, 4.0, 24.0 * potenza("vis"), "vis", e); Fx.scoppio(self, p, colore("vis"), 1.3); G.pg.scossa = maxf(G.pg.scossa, 0.3)
	_legami()

func _legami() -> void:
	## i fili d'oro tra i nemici legati
	_fili_im.clear_surfaces(); var l: Array = G.nemici.vivi.filter(func(e): return is_instance_valid(e) and not e.morto and e.legato > 0.0)
	if l.size() < 2: return
	var t := Time.get_ticks_msec() * 0.001; var c: Vector3 = G.pg.cam.global_position
	for i in l.size() - (1 if l.size() == 2 else 0):
		var a: Vector3 = l[i].pos_centro(); var b: Vector3 = l[(i + 1) % l.size()].pos_centro(); _fili_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 17: var q := k / 16.0; var v := a.lerp(b, q) + Vector3(0, -sin(q * PI) * 0.35 + sin(q * 14.0 - t * 6.0) * 0.05, 0); var la := (b - a).cross(c - v).normalized() * 0.028; var cc := Color(1.9, 1.4, 0.55, 0.55 + 0.35 * sin(q * 20.0 - t * 9.0)); _fili_im.surface_set_color(cc); _fili_im.surface_add_vertex(v + la); _fili_im.surface_set_color(cc); _fili_im.surface_add_vertex(v - la)
		_fili_im.surface_end()

func _lastra(p: Vector3) -> void:
	for l in lastre: if Vector2(l.nodo.position.x - p.x, l.nodo.position.z - p.z).length() < 1.6: l.t = 30.0; return
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 2.5; cy.height = 0.5; cs.shape = cy; cs.position.y = -0.1; b.add_child(cs); b.name = "ghiaccio"
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pt := []
	for i in 11: var a := i * TAU / 11; var r := 2.5 * randf_range(0.82, 1.12); pt.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for i in 11:
		var a: Vector3 = pt[i]; var q: Vector3 = pt[(i + 1) % 11]; var g := Vector3(0, -0.45, 0)
		for v in [Vector3(0, 0.15, 0), a + Vector3(0, 0.13, 0), q + Vector3(0, 0.13, 0), a + Vector3(0, 0.13, 0), a * 0.8 + g, q + Vector3(0, 0.13, 0), q + Vector3(0, 0.13, 0), a * 0.8 + g, q * 0.8 + g]: st.add_vertex(v)
	st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.90, 0.98); m.roughness = 0.2; m.metallic_specular = 0.8; m.emission_enabled = true; m.emission = Color(0.12, 0.30, 0.40); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.normal_enabled = true; m.normal_texture = load("res://assets/tex/increspa.png"); mi.material_override = m; b.add_child(mi)
	add_child(b); b.position = Vector3(p.x, 0.06, p.z); b.scale = Vector3.ONE * 0.05; b.create_tween().tween_property(b, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); lastre.append({"nodo": b, "t": 30.0}); if lastre.size() > 26: lastre[0].t = minf(lastre[0].t, 1.4)

# ---------- Vis
func _vis_corpo() -> RigidBody3D:
	var o: Vector3 = G.pg.cam.global_position; var d: Vector3 = G.pg.guarda(); var m: RigidBody3D = null; var mv := 0.0; var ld := 22.0 if grado("vis") < 1 else 32.0
	for r in get_tree().get_nodes_in_group("mobili"):
		if not is_instance_valid(r) or r.freeze and not r.has_meta("incastro"): continue
		var v: Vector3 = r.global_position - o; var l := v.length()
		var q := v.normalized().dot(d); if l < ld and q > 0.90 and q - l * 0.004 > mv: mv = q - l * 0.004; m = r
	return m

func fai_vis() -> void:
	var r := _vis_corpo()
	if r:
		preso = r; Arte.usa("vis", 0.5); r.freeze = false; r.gravity_scale = 0.0; r.linear_damp = 5.0; r.angular_damp = 4.0; dist_preso = clampf(r.global_position.distance_to(G.pg.cam.global_position), 3.0, 9.0); G.suono.fai("s_vis", -10)
		if r.has_meta("incastro"): r.remove_meta("incastro")
		return
	for b in bersagli.duplicate():
		if b.magia == "vis" and _sulla_linea(_pb(b), b.raggio, 24.0): G.suono.fai("s_vis", -6); _fili(G.pg.punta(), _pb(b), colore("vis")); var f: Callable = b.fatto; togli_bersaglio(b.id); f.call(); return
	# senza oggetti: spinta
	G.suono.fai("s_vis_lancio", -5); var o: Vector3 = G.pg.global_position + Vector3.UP; var d: Vector3 = G.pg.guarda(); var g := grado("vis")
	for e in G.nemici.spinta(o, d if g < 4 else Vector3.ZERO, 11.0 if g < 1 else 14.0, 0.55 if g < 4 else -2.0, 12.0 if g < 1 else 15.0, 14.0 * potenza("vis"), "vis"): if g >= 3: e.solleva(1.3)
	onda(o + d * (2.0 if g < 4 else 0.0), colore("vis"), 5.0 if g < 4 else 11.0); _tocca("vis", o + d * 4.0, 3.0)

func _tieni(dt: float) -> void:
	_im.clear_surfaces()
	if preso == null: return
	if not is_instance_valid(preso) or G.pg.mana <= 0.5 or (not Input.is_action_pressed("lancia") and not auto_tieni) or G.pg.fermo: molla(); return
	var c: Camera3D = G.pg.cam; var m := c.global_position - c.global_basis.z * dist_preso; m.y = maxf(m.y, G.alt(m.x, m.z) + 0.55); var v := (m - preso.global_position) * 7.0; preso.linear_velocity = preso.linear_velocity.lerp(v.limit_length(16.0), 1.0 - exp(-dt * 12.0)); preso.angular_velocity = preso.angular_velocity.lerp(Vector3(0.2, 0.7, 0.1), dt * 2.0)
	if preso.global_position.distance_to(c.global_position) > 26.0: molla(); return
	# filo di energia tra bacchetta e oggetto
	var a: Vector3 = G.pg.punta(); var b := preso.global_position; var col := colore("vis"); var t := Time.get_ticks_msec() * 0.001; var lato := (b - a).cross(c.global_position - a).normalized()
	for f in 3:
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 25:
			var k := i / 24.0; var p := a.lerp(b, k) + Vector3(sin(k * 9.0 + t * 7.0 + f * 2.1), cos(k * 8.0 - t * 6.0 + f), sin(k * 7.0 + t * 5.0)) * 0.13 * sin(k * PI); var w := lerpf(0.008, 0.035, k); var cc := Color(col.r * 1.1, col.g * 0.9, col.b * 1.25, 0.6)
			_im.surface_set_color(cc); _im.surface_add_vertex(p + lato * w); _im.surface_set_color(cc); _im.surface_add_vertex(p - lato * w)
		_im.surface_end()

func molla() -> void:
	if preso == null: return
	if is_instance_valid(preso): preso.gravity_scale = 1.0; preso.linear_damp = 0.2; preso.angular_damp = 0.8; preso.linear_velocity *= 0.35
	preso = null; auto_tieni = false

func scaglia() -> void:
	var r := preso; molla(); if r and is_instance_valid(r): r.linear_velocity = G.pg.guarda() * 24.0 + Vector3.UP * 2.0; G.suono.fai("s_vis_lancio", -4); scagliati.append({"r": r, "t": 2.2, "v": r.linear_velocity})

# ---------- Ventus
func fai_ventus() -> void:
	G.suono.fai("s_ventus", -4); var o: Vector3 = G.pg.global_position + Vector3(0, 1.2, 0); var d: Vector3 = G.pg.guarda(); var col := colore("ventus")
	if G.pg.immerso: G.pg.spinta_sub = G.pg.guarda() * 15.0; G.pg.bolle(o + Vector3(0, 1.2, 0) + G.pg.guarda(), 24, 0.10)
	if G.pg.modo == "barca": G.barca.raffica(); _vento_fx(o + Vector3(0, 1, 0), G.barca.avanti()); return
	if d.y < -0.62:
		G.pg.velocity = Vector3(G.pg.velocity.x * 1.25, 12.5 if grado("ventus") < 1 else 14.6, G.pg.velocity.z * 1.25); G.pg.floor_snap_length = 0.0; G.pg._coyote = 0.0; G.pg.global_position.y += 0.1; Fx.emetti(self, {"pos": G.pg.global_position, "una": true, "n": 40, "vita": 0.7, "m": Fx.mat(0, 1.0), "dim": 0.5, "vel": 3.0, "vel2": 7.0, "anello": 0.8, "dir": Vector3.UP, "spread": 60, "damp": 5.0, "col": [Color(col, 0.6), Color(col, 0)]}); _tocca("ventus", G.pg.global_position, 2.0); return
	_vento_fx(o, d); var g := grado("ventus"); for e in G.nemici.spinta(o, d, 15.0 if g < 1 else 19.0, 0.5, 17.0 if g < 1 else 20.0, 10.0 * potenza("ventus"), "ventus"): e.travolto = maxf(e.travolto, 1.8)
	if g >= 2:
		var dp := Vector3(d.x, 0, d.z).normalized(); for a in ([0.0] if g < 4 else [-0.38, 0.38]): turbine(G.pg.global_position + dp.rotated(Vector3.UP, a) * 3.0, dp.rotated(Vector3.UP, a) * 7.5, 2.4 if g < 3 else 4.8, 1.9 if g < 3 else 2.8, col)
	for r in get_tree().get_nodes_in_group("mobili"):
		var v: Vector3 = r.global_position - o
		if v.length() < 13.0 and v.normalized().dot(d) > 0.6 and not r.freeze: r.apply_central_impulse((d + Vector3.UP * 0.35) * r.mass * 7.0)
	for b in bersagli.duplicate():
		if b.magia == "ventus":
			var v := _pb(b) - o
			if v.length() < 24.0 and v.normalized().dot(d) > 0.86: var f: Callable = b.fatto; togli_bersaglio(b.id); f.call()

func _vento_fx(o: Vector3, d: Vector3) -> void:
	var col := colore("ventus")
	Fx.emetti(self, {"pos": o + d * 1.2, "una": true, "espl": 0.75, "n": 46, "vita": 0.75, "m": Fx.mat(0, 0.8), "dim": 0.8, "vel": 14.0, "vel2": 24.0, "dir": d, "spread": 17, "damp": 14.0, "col": [Color(col, 0.0), Color(col, 0.42), Color(col, 0)], "scala": [0.4, 1.0, 2.0], "turb": 2.2})
	Fx.emetti(self, {"pos": o + d * 1.2, "una": true, "espl": 0.6, "n": 26, "vita": 0.9, "m": Fx.mat(3, 2.5), "dim": 0.09, "vel": 12.0, "vel2": 22.0, "dir": d, "spread": 14, "damp": 9.0, "col": [Color.WHITE, col, Color(col, 0)], "turb": 3.0})
	for i in 3: get_tree().create_timer(i * 0.07).timeout.connect(func(): _anello(o + d * (1.5 + i * 2.0), d, col, 1.0 + i * 0.7))

func _anello(p: Vector3, d: Vector3, c: Color, r: float) -> void:
	var m := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.9; t.outer_radius = 1.0; t.rings = 32; t.ring_segments = 6; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(c, 0.35); s.disable_fog = true; t.material = s; m.mesh = t; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = p
	m.global_basis = Basis(Quaternion(Vector3.UP, d.normalized())) if d.normalized().dot(Vector3.UP) > -0.99 else Basis(Vector3.RIGHT, PI); m.scale = Vector3.ONE * r * 0.4; var tw := m.create_tween().set_parallel(); tw.tween_property(m, "scale", Vector3.ONE * r * 1.5, 0.45); tw.tween_property(m, "global_position", p + d * 4.0, 0.45); tw.tween_property(s, "albedo_color:a", 0.0, 0.45); tw.chain().tween_callback(m.queue_free)

# ---------- Nexus
func fai_nexus() -> void:
	G.suono.fai("s_nexus", -3); var col := colore("nexus"); var o: Vector3 = G.pg.punta(); var m := mira(45.0); var trovato := false
	for b in bersagli.duplicate():
		if b.magia == "nexus" and (_sulla_linea(_pb(b), b.raggio, 60.0) or _pb(b).distance_to(m.pos) < b.raggio + 2.0): var p := _pb(b); trovato = true; Arte.usa("nexus", 6.0); _fili(o, p, col); var f: Callable = b.fatto; togli_bersaglio(b.id); f.call(); break
	if trovato: return
	var g := grado("nexus"); var e = G.nemici.vicino_mira(G.pg.cam.global_position, G.pg.guarda(), 32.0, 0.965)
	if e:
		var l := [e]; for q in G.nemici.vicini(e.pos_centro(), 13.0, e): if l.size() < (2 if g < 1 else (3 if g < 4 else 5)): l.append(q)
		for q in l: q.lega(6.0 if g < 2 else 10.0); _fili(o, q.pos_centro(), col)
		Arte.usa("nexus", 1.5 * l.size()); return
	# niente da riparare e nessuno da legare: ricuce chi lo lancia
	if G.pg.vita < G.pg.vita_max - 1.0: Arte.usa("nexus", 2.0); G.pg.vita = minf(G.pg.vita + [16.0, 24.0, 32.0, 40.0, 50.0][g], G.pg.vita_max); G.suono.fai("s_stella", -8, 1.1); Fx.emetti(self, {"pos": G.pg.global_position, "una": true, "espl": 0.3, "n": 34, "vita": 1.2, "m": Fx.mat(3, 3.2), "dim": 0.09, "vel": 1.2, "vel2": 2.6, "dir": Vector3.UP, "spread": 10, "anello": 0.8, "col": [Color.WHITE, col, Color(col, 0)]}); return
	_fili(o, m.pos if m.colpito and o.distance_to(m.pos) < 25 else o + G.pg.guarda() * 12.0, col)

func _fili(a: Vector3, b: Vector3, c: Color) -> void:
	var n := 26
	for i in n: Fx.emetti(self, {"pos": a.lerp(b, float(i) / n) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.35 * sin(PI * i / n), "una": true, "n": 3, "vita": 0.7 + i * 0.03, "m": Fx.mat(3, 3.5), "dim": 0.12, "vel": 0.2, "vel2": 0.8, "col": [Color.WHITE, c, Color(c, 0)], "turb": 1.0})
	Fx.scoppio(self, b, c, 1.1); var q := Node3D.new(); add_child(q); q.global_position = b; q.global_position.y = G.alt(b.x, b.z) + 0.08; var r := Fx.cerchio(q, c, 2.6); r.scale = Vector3.ONE * 0.1; var tw := r.create_tween(); tw.tween_property(r, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(0.8); tw.tween_property(r, "scale", Vector3.ONE * 0.01, 0.4); tw.tween_callback(q.queue_free)

# ---------- Scutum
func fai_scutum() -> void:
	G.suono.fai("s_scutum", -4); _t_scudo0 = 5.0 if grado("scutum") < 1 else 7.0; t_scudo = _t_scudo0
	if scudo == null:
		scudo = MeshInstance3D.new(); var m := SphereMesh.new(); m.radius = 1.7; m.height = 3.4; m.radial_segments = 40; m.rings = 20; var t := ShaderMaterial.new(); t.shader = Mats.sh("energia"); t.set_shader_parameter("tipo", 1); t.set_shader_parameter("sfuma", 0.12); t.set_shader_parameter("rumore", load("res://assets/tex/rumore.png")); m.material = t; scudo.mesh = m; scudo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; scudo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(scudo)
	scudo.visible = true; (scudo.mesh as SphereMesh).material.set_shader_parameter("colore", colore("scutum")); G.nemici.spinta(G.pg.global_position + Vector3.UP, Vector3.ZERO, 4.5, -2.0, 10.0, 6.0 * potenza("scutum"), "scutum"); _tocca("scutum", G.pg.global_position, 6.0)

func _scudo(dt: float) -> void:
	if scudo == null or not scudo.visible: return
	t_scudo -= dt; scudo.global_position = G.pg.cam.global_position - Vector3(0, 0.5, 0); (scudo.mesh as SphereMesh).material.set_shader_parameter("vita", clampf(t_scudo * 1.5, 0.0, 0.62)); 
	if t_scudo <= 0.0:
		scudo.visible = false; if grado("scutum") >= 3: var o: Vector3 = G.pg.global_position + Vector3.UP; onda(o, colore("scutum"), 9.0); G.suono.fai("s_scoppio", -6, 1.3); G.nemici.spinta(o, Vector3.ZERO, 8.0, -2.0, 14.0, 30.0 * potenza("scutum"), "scutum")

# ---------- Fulgur
func fai_fulgur() -> void:
	var m := mira(90.0); var p: Vector3 = m.pos; var e = G.nemici.vicino_mira(G.pg.cam.global_position, G.pg.guarda(), 70.0, 0.985)
	if e: p = e.pos_centro()
	for b in bersagli: if b.magia == "fulgur" and _sulla_linea(_pb(b), b.raggio, 90.0): p = _pb(b)
	var g := grado("fulgur"); var w := 62.0 * potenza("fulgur"); fulmine(p); G.nemici.area(p, 4.2 if g < 1 else 5.6, w, "fulgur"); _tocca("fulgur", p, 1.5)
	if g >= 2: var a := p; var k := 0; for q in G.nemici.vicini(p, 14.0, e): arco(a, q.pos_centro(), Color(0.72, 0.82, 1.0)); a = q.pos_centro(); q.danno(w * 0.5, "eco", p); k += 1; if k >= (2 if g < 3 else 4): break
	if g >= 4:
		for i in 3: get_tree().create_timer(0.35 + i * 0.35).timeout.connect(func():
			if not is_inside_tree() or G.pg == null: return
			var l: Array = G.nemici.vicini(p, 16.0); var z: Vector3 = (l[randi() % l.size()] as Node3D).pos_centro() if not l.is_empty() else p + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)); fulmine(z); G.nemici.area(z, 3.4, w * 0.45, "fulgur"))

func fulmine(p: Vector3) -> void:
	G.suono.fai("s_fulgur", -2); G.pg.scossa = maxf(G.pg.scossa, 0.55); G.cielo.lampo = 0.9; var col := Color(0.72, 0.82, 1.0); var im := ImmediateMesh.new(); var mi := MeshInstance3D.new(); mi.mesh = im; mi.material_override = raggio_vis.material_override; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var su := p + Vector3(randf_range(-9, 9), 62, randf_range(-9, 9)); var tr := [[su, p, 0.30, 26]]
	for i in 5: var k := randf_range(0.25, 0.8); var a := su.lerp(p, k); tr.append([a, a + Vector3(randf_range(-9, 9), randf_range(-13, -4), randf_range(-9, 9)), 0.10, 9])
	var disegna := func(al: float):
		im.clear_surfaces(); var c: Camera3D = G.pg.cam
		for t in tr:
			for q in [[t[2], 0.35 * al], [t[2] * 0.3, 1.0 * al]]:
				im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var sg := 5
				for i in int(t[3]) + 1:
					var k: float = float(i) / float(t[3]); var v: Vector3 = (t[0] as Vector3).lerp(t[1], k); if i > 0 and i < t[3]: v += Vector3(G.h01(i + t[2] * 77, sg) - 0.5, 0, G.h01(i * 3.1 + t[2] * 31, sg) - 0.5) * 2.6 * (1.0 - absf(k - 0.5))
					var la: Vector3 = ((t[1] as Vector3) - (t[0] as Vector3)).cross(c.global_position - v).normalized() * q[0]; im.surface_set_color(Color(col.r * 2.4, col.g * 2.4, col.b * 2.6, q[1])); im.surface_add_vertex(v + la); im.surface_set_color(Color(col.r * 2.4, col.g * 2.4, col.b * 2.6, q[1])); im.surface_add_vertex(v - la)
				im.surface_end()
	disegna.call(1.0); var tw := mi.create_tween(); tw.tween_method(disegna, 1.0, 0.25, 0.09); tw.tween_method(disegna, 1.0, 0.0, 0.28); tw.tween_callback(mi.queue_free)
	Fx.scoppio(self, p, col, 1.6); Fx.lampo_luce(self, p + Vector3.UP * 2, col, 14.0, 34.0, 0.45)
	Fx.emetti(self, {"pos": p, "una": true, "n": 34, "vita": 0.9, "m": Fx.mat(3, 4.0), "dim": 0.14, "vel": 5.0, "vel2": 13.0, "dir": Vector3.UP, "spread": 80, "grav": Vector3(0, -14, 0), "col": [Color.WHITE, col, Color(col, 0)]})

# ---------- Volatus
func fai_volatus() -> void:
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	elif G.isole and not G.isole.ha("ultima"): G.ui.diario("Niente vento, niente scopa. È nel manuale. Pagina due."); G.suono.fai("s_vuoto", -8)
	elif G.in_scuola() or G.cielo.interno > 0.5: G.ui.diario("Qui dentro no. Ho già rotto un lampadario, credo.")
	else: G.pg.sali_scopa()

func svuota_effetti() -> void:
	## passaggio di stanza: via proiettili e lastre, restano bersagli e luce
	molla(); t_scudo = 0.0; if scudo: scudo.visible = false
	for c in colpi: c.nodo.queue_free()
	for l in lastre: l.nodo.queue_free()
	colpi.clear(); lastre.clear(); _via_arte()

func _via_arte() -> void:
	for t in turbini + braci: if is_instance_valid(t.nodo): t.nodo.queue_free()
	turbini.clear(); braci.clear(); scagliati.clear(); nascosto = 0.0

func svuota() -> void:
	molla(); spegni_lux(); t_scudo = 0.0; if scudo: scudo.visible = false
	for b in bersagli.duplicate(): togli_bersaglio(b.id)
	for c in colpi: c.nodo.queue_free()
	for l in lastre: l.nodo.queue_free()
	colpi.clear(); lastre.clear(); _via_arte()
