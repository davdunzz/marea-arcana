extends Node3D
## Il mondo da toccare: porte a cui bussare, panche, pozzi, campane, bestie, orti, casse da frugare, sollevare e rompere, lumi da accendere.
## Un solo punto d'interazione, che si sposta sulla cosa piu' vicina allo sguardo: il resto del gioco non se ne accorge.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Testi = preload("res://game/testi_vivo.gd")
const FARE := {"panca": "siedi", "panca2": "siedi", "sgabello": "siedi", "pozzo": "acqua", "fontana": "acqua", "calderone": "cucina", "falo": "cucina",
	"cassa": "fruga", "cassa2": "fruga", "cassa3": "fruga", "barile": "fruga", "barile2": "fruga", "cesta": "fruga", "cesta2": "fruga", "sacco": "fruga", "sacchi": "fruga", "sacco_grano": "fruga", "vaso": "fruga", "vaso2": "fruga",
	"zucca": "cogli", "cavolo": "cogli", "mais": "cogli", "lampione": "luce", "braciere": "luce", "torcia": "luce", "secchio": "", "barile3": "", "pacco": "", "pacco2": ""}
# come si comporta una cosa staccata da terra: forma, massa, di che cosa e' fatta (vuoto: non si rompe)
const CORPO := {"cassa": ["scatola", 28.0, "legno"], "cassa2": ["scatola", 20.0, "legno"], "cassa3": ["scatola", 22.0, "legno"], "barile": ["cilindro", 30.0, "legno"], "barile2": ["cilindro", 30.0, "legno"], "barile3": ["scatola", 28.0, "legno"],
	"cesta": ["scatola", 3.0, "paglia"], "cesta2": ["scatola", 3.0, "paglia"], "secchio": ["cilindro", 3.5, "legno"], "vaso": ["cilindro", 6.0, "coccio"], "vaso2": ["scatola", 8.0, "coccio"], "sacco": ["scatola", 16.0, ""], "sacco_grano": ["scatola", 20.0, ""],
	"zucca": ["palla", 5.0, "zucca"], "cavolo": ["palla", 2.0, "foglie"], "sgabello": ["scatola", 5.0, "legno"], "pacco": ["scatola", 6.0, "legno"], "pacco2": ["scatola", 6.0, "legno"]}
const TINTE := {"coccio": Color(0.34, 0.205, 0.14), "zucca": Color(0.80, 0.36, 0.07), "foglie": Color(0.30, 0.46, 0.20), "paglia": Color(0.60, 0.46, 0.24)}
const VERDURE := {"zucca": "Zucca", "cavolo": "Cavolo", "mais": "Pannocchia"}
const LATO := 4.0
const SCIOLTI := 26
var cose: Array = []               # {id, che, fare, n, p (dove si guarda), r}
var griglia := {}
var qui := {}                      # la cosa offerta adesso
var sciolti: Array = []
var rotti: Array = []
var _t := 0.0
var _testo := ""
var _bocca := Node3D.new()         # da dove viene la voce dietro la porta
var _dette := {}
var _taci := 0.0
var _campana := 0.0
var _ora := -1
var _schegge := 0
var _tp := 0

func _ready() -> void: add_child(_bocca)

# ---------- che cosa c'e' in giro
func carica() -> void:
	svuota()
	for n in G.luoghi.get_children():
		if not n is Node3D or not n.has_meta("cosa"): continue
		var c := String(n.get_meta("cosa")); if not FARE.has(c): continue
		var b := _misura(n); _metti(c, FARE[c], n, n.global_transform * (b.get_center() if c not in ["lampione", "pozzo", "fontana"] else Vector3(0.0, 1.0, 0.0)), {"siedi": 1.9, "acqua": 2.7 if c == "pozzo" else 4.2, "cucina": 2.3, "luce": 1.9}.get(FARE[c], 1.75))
	if G.mondo.nome == "brumaria":
		var chiuse := []; for k in G.luoghi.CASE: if G.luoghi.nodi.has(k): chiuse.append(G.luoghi.nodi[k])      # dove si entra non si bussa
		for q in load("res://game/paesi.gd").porte:
			if q[2] in chiuse: continue
			var che := String(q[2].get_meta("che", "")); _metti(che, "campana" if che == "chiesa" else "porta", q[2], q[0], 2.2, q[1])

func _metti(che: String, fare: String, n: Node3D, p: Vector3, r: float, verso := Vector3.ZERO) -> void:
	var e := {"id": "%d_%d" % [roundi(p.x * 25.0), roundi(p.z * 25.0)], "che": che, "fare": fare, "n": n, "p": p, "r": r, "verso": verso}; cose.append(e)
	var k := Vector2i(floori(p.x / LATO), floori(p.z / LATO)); if not griglia.has(k): griglia[k] = []
	griglia[k].append(e); if fare == "cogli" and _oggi("colti").has(e.id) and che != "mais": _nascondi(e, true); _colti.append(e)

func svuota() -> void:
	for e in sciolti: if is_instance_valid(e.get("rb")): e.rb.queue_free()
	sciolti.clear(); rotti.clear(); _colti.clear(); cose.clear(); griglia.clear(); qui = {}; _testo = ""; _ora = -1

func _misura(n: Node3D) -> AABB:
	## l'ingombro del modello, nelle sue misure
	var b := AABB(); var primo := true; var inv := n.global_transform.affine_inverse()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).ends_with("_om"): continue
		var q: AABB = (inv * m.global_transform) * m.get_aabb(); b = q if primo else b.merge(q); primo = false
	return b

func vicine(p: Vector3, r: float) -> Array:
	var out := []; var a := Vector2i(floori((p.x - r) / LATO), floori((p.z - r) / LATO)); var b := Vector2i(floori((p.x + r) / LATO), floori((p.z + r) / LATO))
	for i in range(a.x, b.x + 1): for j in range(a.y, b.y + 1): for e in griglia.get(Vector2i(i, j), []): if e.p.distance_to(p) < r: out.append(e)
	return out

func _conta(k: String, n := 1) -> int:
	var d: Dictionary = G.dati.get("vivo", {}); d[k] = int(d.get(k, 0)) + n; G.dati.vivo = d; return d[k]
func _oggi(k: String) -> Dictionary:
	## quello che si e' gia' fatto oggi: a mezzanotte ricomincia
	var d: Dictionary = G.dati.get("vivo", {}); var g := int(G.dati.get("giorni", 0)); if int(d.get("g", -1)) != g: d.g = g; d.colti = {}; d.frugati = {}
	G.dati.vivo = d; return d[k]

# ---------- che cosa si offre
func _process(dt: float) -> void:
	_taci -= dt; _campana -= dt; _rintocchi(); _t -= dt
	if _t > 0.0: return
	_t = 0.1; _torna(); _tp += 1; if _tp % 12 == 0 and G.pg and G.gioco.in_gioco and not G.in_scuola(): load("res://game/carta.gd").passa(G.pg.global_position)
	if G.pg == null or not G.gioco.in_gioco or G.pg.fermo or G.pg.modo not in ["piedi", "seduto"] or G.pg.sella or G.in_scuola() or G.regia.attiva or G.magia.trattiene(): _offri({}); return
	if G.pg.modo == "seduto": _offri({}); return
	var altro: Dictionary = G.gioco.vicino; if not altro.is_empty() and altro.id != "vivo": _offri({}); return
	var o: Vector3 = G.pg.cam.global_position; var g: Vector3 = G.pg.guarda(); var pie: Vector3 = G.pg.global_position; var m := -9.0; var best := {}
	for e in vicine(pie, 5.0):
		if e.fare in ["", "via"] or e.has("rb") or e.has("rotto"): continue
		var v: Vector3 = e.p - o; var d := Vector2(v.x, v.z).length(); if d > e.r or absf(e.p.y - pie.y) > 2.4: continue
		var s := v.normalized().dot(g); if s < (0.80 if e.fare in ["fruga", "cogli"] else 0.62): continue
		if e.fare == "porta" and (e.verso as Vector3).dot(o - e.p) < 0.0: continue      # da dentro non si bussa
		s = s * 4.0 - d * 0.5 + (0.6 if e.fare in ["siedi", "acqua", "cucina", "campana"] else 0.0); if s > m and _dice(e) != "": m = s; best = e
	for b in G.gioco.get_node("fauna").bestie:
		if b.m == null or not Testi.CAREZZE.has(b.t): continue
		var v: Vector3 = b.n.global_position + Vector3(0, 0.9, 0) - o; var d := Vector2(v.x, v.z).length(); var s := v.normalized().dot(g)
		if d < 2.8 and s > 0.6 and s * 4.0 - d * 0.5 > m: m = s * 4.0 - d * 0.5; best = {"id": "bestia", "fare": "carezza", "b": b, "p": b.n.global_position + Vector3(0, 1.0, 0)}
	_offri(best)

func _offri(e: Dictionary) -> void:
	if e.is_empty():
		if not qui.is_empty(): qui = {}; _testo = ""; G.gioco.togli_interagibile("vivo")
		return
	var t := _dice(e); if not qui.is_empty() and qui.id == e.id and t == _testo and e.fare != "carezza" and G.gioco.ha_interagibile("vivo"): return
	qui = e; _testo = t; G.gioco.interagibile("vivo", e.p, 12.0, t, _usa)

func _dice(e: Dictionary) -> String:
	match e.fare:
		"porta": return "Bussa"
		"campana": return "Suona la campana" if _campana <= 0.0 else ""
		"siedi": return "Siediti"
		"acqua": return "Bevi" if G.pg.vita < G.pg.vita_max - 1.0 else ("Lancia una moneta" if int(G.dati.get("monete", 0)) > 0 else "Specchiati nell'acqua")
		"cucina": var n := _verdure(); return "" if e.has("spento") else "Calderone" if e.che == "calderone" else ("Cucina una zuppa" if n >= 3 else "Zuppa: servono tre verdure")
		"fruga": return "Fruga" if not _oggi("frugati").has(e.id) else ""
		"cogli": return "Raccogli" if not _oggi("colti").has(e.id) else ""
		"luce": return ("Accendi" if e.has("spento") else "") if e.che == "lampione" else ("Accendi" if e.has("spento") else "Spegni") if G.magia.conosce("ignis") and e.che != "torcia" else ""
		"carezza": return "Accarezza"
	return ""

func _usa() -> void:
	var e := qui; if e.is_empty(): return
	match e.fare:
		"porta": _bussa(e)
		"campana": _suona(e)
		"siedi": _siedi(e)
		"acqua": _acqua(e)
		"cucina":
			if e.che == "calderone": G.erbario.calderone(e, _cucina.bind(e))
			else: _cucina(e)
		"fruga": _fruga(e)
		"cogli": _cogli(e)
		"luce": lume(e, e.has("spento"))
		"carezza": _accarezza(e.b)
	_t = 0.0

func _pensa(t: String) -> void: if not _dette.has(t): _dette[t] = true; G.ui.diario(t)      # il diario una cosa la dice una volta sola

# ---------- porte
func _bussa(e: Dictionary) -> void:
	var p: Vector3 = e.p; var h := absi(hash(e.id)); var adesso := int(Engine.get_process_frames() * 41.6667); e.volte = int(e.get("volte", 0)) + 1 if adesso - int(e.get("quando", -99999)) < 45000 else 1; e.quando = adesso; e.fare = "via"; _offri({})
	for k in 3: get_tree().create_timer(0.05 + k * 0.21, false).timeout.connect(func(): G.suono.qui("p_legno%d" % (1 + (k + h) % 4), p, 5, 0.62 + 0.05 * (k % 2), 14))
	_conta("porte"); await get_tree().create_timer(1.35 + (h % 10) * 0.08, false).timeout
	if not is_instance_valid(e.n) or not G.gioco.in_gioco: return
	e.fare = "porta"; if G.voci.parla() or not G.ui.dial.is_empty(): return
	if h % 6 == 0 and e.volte < 3: G.ui.suggerisci("Nessuno risponde. Però una tenda si è mossa." if e.volte == 1 else "Silenzio. Un silenzio che trattiene il fiato.", 3.5); return
	var chi: String = Testi.VOCI[h % Testi.VOCI.size()]; var ora: float = G.cielo.ora; var r: Array = Testi.PORTE[chi]; e.giro = int(e.get("giro", h / 8)) + 1; var i := 4 if e.volte >= 3 else (3 if ora > 22.0 or ora < 5.5 else int(e.giro) % 3)
	dice(chi, r[i], p - Vector3(0, 0.3, 0), "Da dietro la porta", "porta"); if i == 4: e.volte = 0; if chi == "paesana2" and not _oggi("frugati").has(e.id): _oggi("frugati")[e.id] = 1; G.gioco.monete(1)

func dice(voce: String, t: String, p: Vector3, nome: String, tipo := "fumetto") -> void:
	## una frase che viene da un punto del mondo, con la voce di qualcuno
	_bocca.global_position = p - Vector3(0, 1.55, 0); var v: float = G.voci.di("p:" + voce, t, _bocca, tipo); G.ui.suggerisci(G.Lingua.gia(G.t("%s: «%s»") % [G.t(nome), G.tt(t)]), maxf(3.6, v + 0.7))

# ---------- campane
func _suona(e: Dictionary) -> void:
	_campana = 5.0; rintocco(e, 6.0); _conta("campane"); _pensa(Testi.CAMPANA)
	for g in G.folla.gente if G.folla else []: if g.k >= 0 and g.n.global_position.distance_to(e.p) < 45.0 and not g.bimbo and randf() < 0.6: g.n.gesticola("saluta")
func rintocco(e: Dictionary, forza := 0.0) -> void: G.suono.qui("s_campanile", e.p + Vector3(0, 14, 0), forza, 1.0, 110)
func _rintocchi() -> void:
	## le chiese battono le ore da sole
	var h := int(G.cielo.ora) if G.cielo else 0; if h == _ora: return
	var prima := _ora; _ora = h; if prima < 0 or h < 7 or h > 21 or G.pg == null or not G.gioco.in_gioco or G.in_scuola(): return
	for e in cose: if e.fare == "campana" and e.p.distance_to(G.pg.global_position) < 280.0: for k in (3 if h == 12 else 1): get_tree().create_timer(0.1 + k * 1.9, false).timeout.connect(rintocco.bind(e, 1.0))

# ---------- panche
func _siedi(e: Dictionary) -> void:
	var n: Node3D = e.n; var f: Vector3 = n.global_basis.z; f.y = 0; f = f.normalized(); var v: Vector3 = G.pg.global_position - n.global_position; v.y = 0
	if e.che != "panca": f = f if f.dot(v) >= 0.0 else -f; if e.che == "sgabello" and v.length() > 0.1: f = v.normalized()
	var l: Vector3 = n.global_basis.x.normalized(); var sc: float = n.global_basis.x.length(); var q: Vector3 = n.global_position + l * (clampf(v.dot(l), -0.55 * sc, 0.55 * sc) if e.che != "sgabello" else 0.0) + f * 0.06
	G.pg.siedi(Vector3(q.x, n.global_position.y + 0.42 * sc, q.z), atan2(-f.x, -f.z)); _conta("panche"); _pensa(Testi.PANCA); G.ui.suggerisci("Il tempo corre mentre riposi. Muoviti per alzarti", 4.0)

# ---------- acqua
func _acqua(e: Dictionary) -> void:
	var p: Vector3 = e.p; G.suono.qui("s_tuffo", p, -8, 1.7, 8)
	if G.pg.vita < G.pg.vita_max - 1.0: G.pg.vita = G.pg.vita_max; G.pg.veleno = 0.0; G.suono.fai("s_bracciata", -6, 1.5); G.ui.suggerisci("Acqua fredda, buona. Rimette al mondo", 3.0); return
	if int(G.dati.get("monete", 0)) <= 0: G.ui.suggerisci("L'acqua ti restituisce una faccia. È la tua, a quanto pare", 3.5); return
	G.dati.monete = int(G.dati.monete) - 1; var n := _conta("desideri"); Fx.scoppio(self, p + Vector3(0, 0.2, 0), Color(0.65, 0.85, 1.0), 0.6); G.pg.mana = G.pg.mana_max
	if n % 7 == 0: G.gioco.monete(5); G.ui.diario(Testi.FONTANA[2]); return
	_pensa(Testi.FONTANA[[0, 1, 3][n % 3]]); G.ui.suggerisci("Una moneta in meno, un desiderio in più", 3.0)

# ---------- bestie
func _accarezza(b: Dictionary) -> void:
	var p: Vector3 = b.n.global_position; var v: Vector3 = G.pg.global_position - p; b.att = 7.0; b.meta = p; b.fuga = 0.0; b.yaw = atan2(v.x, v.z) + 0.9; G.pg.braccia.gesto("prendi"); G.suono.qui("s_paglia", p + Vector3.UP, -8, 1.3, 6)
	Fx.emetti(self, {"pos": p + Vector3(0, 1.5 if b.t != "cane" else 0.9, 0), "una": true, "espl": 0.5, "n": 9, "vita": 1.3, "m": Fx.mat(3, 2.2), "dim": 0.09, "vel": 0.35, "vel2": 0.8, "dir": Vector3.UP, "spread": 50, "forma": 0.3, "col": [Color(1, 0.72, 0.5, 0), Color(1, 0.62, 0.45, 0.9), Color(1, 0.5, 0.4, 0)]})
	_conta("carezze"); var l: Array = G.dati.vivo.get("bestie", []); if not l.has(b.t): l.append(b.t); G.dati.vivo.bestie = l
	_pensa(Testi.CAREZZE[b.t]); if b.t == "cane" or b.has("mia"): b.segue = 60.0

# ---------- orti e pentole
func _verdure() -> int:
	var n := 0; for k in G.dati.get("dispensa", {}): n += int(G.dati.dispensa[k])
	return n
func _cogli(e: Dictionary) -> void:
	_oggi("colti")[e.id] = 1; var d: Dictionary = G.dati.get("dispensa", {}); d[e.che] = int(d.get(e.che, 0)) + 1; G.dati.dispensa = d; G.pg.braccia.gesto("prendi"); G.suono.qui("s_paglia", e.p, -4, 1.1, 6); G.suono.fai("s_raccogli", -14, 1.2)
	if e.che != "mais": _nascondi(e, true); _colti.append(e)
	Fx.emetti(self, {"pos": e.p, "una": true, "n": 10, "vita": 0.8, "m": Fx.mat_fumo(), "dim": 0.35, "vel": 0.4, "vel2": 1.1, "grav": Vector3(0, -1.5, 0), "col": [Color(0.22, 0.16, 0.10, 0), Color(0.24, 0.18, 0.11, 0.5), Color(0.24, 0.18, 0.11, 0)], "anim": true})
	_conta("raccolti"); G.ui.notifica(G.Lingua.gia(G.t("%s · in dispensa: %d") % [G.t(VERDURE[e.che]), _verdure()])); _protesta(e.p, Testi.ORTO, 0.45)
func _cucina(e: Dictionary) -> void:
	if _verdure() < 3: G.ui.suggerisci("Gli orti dei paesi sono pieni di zucche, cavoli e pannocchie. Basta non farsi vedere", 4.5); return
	var d: Dictionary = G.dati.dispensa; var n := 3; var dentro := []
	while n > 0:
		for k in VERDURE: if n > 0 and int(d.get(k, 0)) > 0: d[k] = int(d[k]) - 1; n -= 1; dentro.append(k)
	G.suono.qui("s_bracciata", e.p, 0, 0.7, 9); G.suono.qui("s_ignis", e.p, -12, 1.4, 8); Fx.emetti(self, {"pos": e.p + Vector3(0, 0.7, 0), "una": true, "espl": 0.3, "n": 16, "vita": 2.4, "m": Fx.mat_fumo(0.2), "dim": 0.9, "vel": 0.5, "vel2": 1.0, "grav": Vector3(0, 0.5, 0), "forma": 0.3, "col": [Color(0.9, 0.88, 0.8, 0), Color(0.9, 0.88, 0.8, 0.4), Color(0.9, 0.88, 0.8, 0)], "scala": [0.5, 1.0, 1.6], "anim": true})
	_conta("zuppe"); G.pg.vita = G.pg.vita_max; if G.dati.has("infusi"): G.dati.infusi = int(G.dati.infusi) + 1; G.ui.notifica("+%d infusi" % 1)
	G.ui.suggerisci("Una zuppa bollente. Sa di campagna e di refurtiva", 3.5); _t = 0.0

# ---------- frugare
func _fruga(e: Dictionary) -> void:
	_oggi("frugati")[e.id] = 1; G.pg.braccia.gesto("prendi"); G.suono.qui("s_paglia" if e.che in ["cesta", "cesta2", "sacco", "sacchi", "sacco_grano"] else "p_legno%d" % randi_range(1, 4), e.p, -3, 1.0 if e.che.begins_with("s") or e.che.begins_with("ces") else 0.8, 7)
	_conta("casse"); var x := randf(); if _bottino(x, 0.16): _pensa(Testi.FRUGA[3]); return
	if x > 0.72: _pensa(Testi.FRUGA[randi() % 3])
	G.ui.suggerisci(["Vuoto", "Paglia", "Polvere, e un bottone", "Niente che valga la pena"][randi() % 4], 1.6); _protesta(e.p, Testi.ORTO, 0.12)
func _bottino(x: float, quanto: float) -> bool:
	if x > quanto or G.mondo.nome == "isola": return false
	G.suono.fai("s_raccogli", -8, 1.3); G.gioco.monete(1 + int(x * 997.0) % 3); return true

func _protesta(p: Vector3, frasi: Dictionary, prob: float) -> void:
	## se qualcuno ha visto, si fa sentire
	if _taci > 0.0 or randf() > prob or G.folla == null: return
	for g in G.folla.gente:
		if g.k < 0 or g.bimbo or g.n.global_position.distance_to(p) > 16.0 or not frasi.has(g.n.modello): continue
		_taci = 25.0; g.n.guarda_qui(4.0); G.ui.fumetto(g.n.nome, frasi[g.n.modello], 4.0, g.n); return

# ---------- lumi
func lume(e: Dictionary, acceso: bool) -> void:
	if e.has("spento") != acceso: return
	var n: Node3D = e.n
	if acceso: e.erase("spento"); n.remove_meta("spento"); G.suono.qui("s_ignis", e.p, -8, 1.3, 9); _conta("lumi")
	else: e.spento = true; n.set_meta("spento", true); G.suono.qui("s_soffio", e.p, -6, 1.2, 8); Fx.emetti(self, {"pos": e.p + Vector3(0, 0.8 if e.che == "braciere" else 1.7, 0), "una": true, "espl": 0.4, "n": 6, "vita": 1.8, "m": Fx.mat_fumo(), "dim": 0.5, "vel": 0.4, "grav": Vector3(0, 0.5, 0), "col": [Color(0.3, 0.3, 0.3, 0), Color(0.3, 0.3, 0.3, 0.4), Color(0.3, 0.3, 0.3, 0)], "anim": true})
	for c in n.get_children(): if c is Node3D and c.has_meta("fuoco"): c.visible = acceso
	if acceso and e.che == "braciere" and not n.get_children().any(func(c): return c.has_meta("fuoco")): Fx.fuoco(n, Vector3(0, 1.0, 0), 0.8)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var mt: Material = m.get_active_material(s) if not acceso else null
			if acceso and m.has_meta("spenta%d" % s): m.set_surface_override_material(s, m.get_meta("spenta%d" % s)); m.remove_meta("spenta%d" % s)
			elif mt is StandardMaterial3D and mt.emission_enabled: m.set_meta("spenta%d" % s, m.get_surface_override_material(s)); var b: StandardMaterial3D = mt.duplicate(); b.emission_enabled = false; m.set_surface_override_material(s, b)
			elif mt is ShaderMaterial and float(mt.get_shader_parameter("luminoso") if mt.get_shader_parameter("luminoso") != null else 0.0) > 0.1: m.set_meta("spenta%d" % s, m.get_surface_override_material(s)); var b: ShaderMaterial = mt.duplicate(); b.set_shader_parameter("luminoso", 0.0); m.set_surface_override_material(s, b)

# ---------- quello che fa la magia
func colpito(tipo: String, p: Vector3, forza := 1.0) -> void:
	## un incantesimo e' finito qui
	var r := {"ignis": 1.5, "fulgur": 2.8, "gelum": 1.1, "vis": 1.6}.get(tipo, 0.0) as float; if r <= 0.0: return
	for e in vicine(p, r + 1.8):
		if e.fare == "luce":
			if tipo in ["ignis", "gelum"] and minf(p.distance_to(e.p), p.distance_to(e.p + Vector3(0, 1.75, 0))) < 1.5: lume(e, tipo == "ignis")
			continue
		if not CORPO.has(e.che) or e.has("rotto") or p.distance_to(_dove(e)) > r + 0.35: continue
		var v: Vector3 = (_dove(e) - p); v.y = absf(v.y) + 0.5; v = v.normalized() * 6.0 * forza
		if CORPO[e.che][2] != "" and (tipo != "gelum" or CORPO[e.che][2] == "coccio"): rompi(e, v)
		else: var rb := stacca(e); if rb: rb.linear_velocity = v * 0.6
func raffica(o: Vector3, d: Vector3, lungo: float, forza: float) -> void:
	## una spinta a cono: le cose leggere volano, quelle pesanti si spostano
	var n := 0
	for q in G.luoghi.pale: if is_instance_valid(q) and q.has_meta("vento") and forza < 9.0 and q.global_position.distance_to(o) < 34.0 and (q.global_position - o).normalized().dot(d) > 0.7: q.set_meta("giri", minf(float(q.get_meta("giri")) + 2.2, 4.5)); G.suono.qui("s_cigolio", q.global_position, 2, 0.8, 30)
	for e in vicine(o + d * lungo * 0.5, lungo * 0.6 + 1.0):
		if e.fare == "luce" and forza < 9.0 and e.has("n") and (e.p - o).normalized().dot(d) > 0.8 and e.p.distance_to(o) < lungo: lume(e, false); continue
		if not CORPO.has(e.che) or e.has("rotto") or n > 7: continue
		var v: Vector3 = _dove(e) - o; var l := v.length(); if l > lungo or v.normalized().dot(d) < 0.72: continue
		var rb := stacca(e); if rb == null: continue
		n += 1; rb.linear_velocity += (d + Vector3.UP * 0.4) * forza * (1.0 - l / lungo * 0.6) * clampf(9.0 / rb.mass, 0.35, 1.3); rb.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4))
func afferra(o: Vector3, d: Vector3, lungo: float) -> RigidBody3D:
	## Vis: la cosa che si sta guardando si stacca da terra
	var m := 0.965; var best := {}
	for e in vicine(o + d * minf(lungo, 12.0) * 0.5, minf(lungo, 12.0) * 0.5 + 1.5):
		if not CORPO.has(e.che) or e.has("rotto") or e.has("rb"): continue
		var v: Vector3 = _dove(e) - o; var l := v.length(); var s := v.normalized().dot(d) - l * 0.0015; if s > m and l < 12.0: m = s; best = e
	return stacca(best) if not best.is_empty() else null
func _dove(e: Dictionary) -> Vector3: return e.rb.global_position if e.has("rb") and is_instance_valid(e.rb) else e.p

func stacca(e: Dictionary) -> RigidBody3D:
	## da arredo a oggetto vero: pesa, rotola, galleggia, si rompe
	if e.has("rb"): return e.rb if is_instance_valid(e.rb) else null
	if not is_instance_valid(e.n) or not e.n.visible: return null
	while sciolti.size() >= SCIOLTI: _rimetti(sciolti[0])
	var n: Node3D = e.n; var q: Array = CORPO[e.che]; var b := _misura(n); var sc: float = n.global_basis.x.length(); var z := b.size * sc * 0.96; var rb := RigidBody3D.new(); rb.mass = q[1]; rb.collision_layer = 4; rb.collision_mask = 1 | 2 | 4; rb.angular_damp = 0.9; rb.linear_damp = 0.12; rb.continuous_cd = true; rb.contact_monitor = true; rb.max_contacts_reported = 3
	var f := PhysicsMaterial.new(); f.friction = 0.8; f.bounce = 0.12; rb.physics_material_override = f; var c := CollisionShape3D.new()
	match q[0]:
		"cilindro": var s := CylinderShape3D.new(); s.radius = maxf(minf(z.x, z.z) * 0.5, 0.08); s.height = z.y; c.shape = s
		"palla": var s := SphereShape3D.new(); s.radius = maxf((z.x + z.y + z.z) / 6.0, 0.1); c.shape = s
		_: var s := BoxShape3D.new(); s.size = z; c.shape = s
	rb.add_child(c); add_child(rb); rb.global_transform = Transform3D(n.global_basis.orthonormalized(), n.global_transform * b.get_center() + Vector3(0, 0.03, 0)); e.casa = [n.get_parent(), n.transform]; _solido(n, false); n.reparent(rb, true)
	rb.add_to_group("mobili"); rb.reset_physics_interpolation(); e.rb = rb; e.v = Vector3.ZERO; e.eta = 0.0; sciolti.append(e); rb.body_entered.connect(_urto.bind(e)); return rb
func _solido(n: Node3D, si: bool) -> void: for c in n.find_children("*", "StaticBody3D", true, false): c.collision_layer = 1 if si else 0
var _colti: Array = []              # orti spogliati: a mezzanotte ricrescono, se non guarda nessuno
func _nascondi(e: Dictionary, via: bool) -> void: if is_instance_valid(e.n): e.n.visible = not via; _solido(e.n, not via)

func _urto(_c: Node, e: Dictionary) -> void:
	if not e.has("rb") or not is_instance_valid(e.rb): return
	var u: float = ((e.v as Vector3) - e.rb.linear_velocity).length(); if u < 1.6: return
	if u > (8.5 if CORPO[e.che][2] in ["legno", "paglia"] else 5.0) and CORPO[e.che][2] != "": rompi.call_deferred(e, e.v * 0.45); return
	G.suono.qui("s_paglia" if CORPO[e.che][2] in ["", "paglia", "foglie"] else ("p_legno%d" % randi_range(1, 4) if CORPO[e.che][2] == "legno" else "s_colpo"), e.rb.global_position, clampf(u * 1.4 - 12.0, -12, 2), randf_range(0.8, 1.1), 9)

func _physics_process(dt: float) -> void:
	for e in sciolti:
		if not is_instance_valid(e.rb): continue
		var rb: RigidBody3D = e.rb; e.v = rb.linear_velocity; e.eta += dt; if rb.sleeping: continue
		var p := rb.global_position; var li: float = G.mare.livello(p.x, p.z) if G.alt(p.x, p.z) < 0.4 else -99.0
		if p.y < li + 0.25: rb.apply_central_force(Vector3.UP * rb.mass * 9.8 * clampf((li + 0.25 - p.y) * 2.6, 0.0, 2.2)); rb.linear_velocity *= 1.0 - dt * 1.6; rb.angular_velocity *= 1.0 - dt * 1.2      # il legno galleggia
		if p.y < G.alt(p.x, p.z) - 1.5: rb.global_position.y = G.alt(p.x, p.z) + 0.5; rb.linear_velocity = Vector3.ZERO

func _rimetti(e: Dictionary) -> void:
	sciolti.erase(e); var rb = e.get("rb"); e.erase("rb")
	if is_instance_valid(e.n) and e.has("casa") and is_instance_valid(e.casa[0]): e.n.reparent(e.casa[0], false); e.n.transform = e.casa[1]; if not e.has("rotto"): _solido(e.n, true)
	if is_instance_valid(rb): if G.magia.preso == rb: G.magia.molla()
	if is_instance_valid(rb): rb.queue_free()

func _torna() -> void:
	## quello che e' stato spostato o rotto torna a posto quando non guarda nessuno
	if G.pg == null: return
	if not _colti.is_empty(): var c := _oggi("colti"); for e in _colti.duplicate(): if not c.has(e.id) and e.p.distance_to(G.pg.global_position) > 60.0: _colti.erase(e); _nascondi(e, false)
	for e in sciolti.duplicate(): if not is_instance_valid(e.get("rb")) or e.eta > 45.0 and e.rb.global_position.distance_to(G.pg.global_position) > 85.0 and e.casa[1].origin.distance_to(G.pg.global_position) > 85.0: _rimetti(e)
	for e in rotti.duplicate(): if int(Engine.get_process_frames() * 41.6667) - int(e.rotto) > 240000 and e.p.distance_to(G.pg.global_position) > 110.0: rotti.erase(e); e.erase("rotto"); _nascondi(e, false)

func rompi(e: Dictionary, v: Vector3) -> void:
	if e.has("rotto") or not CORPO.has(e.che): return
	var p := _dove(e); var b := _misura(e.n); var z: Vector3 = b.size * e.n.global_basis.x.length(); e.rotto = int(Engine.get_process_frames() * 41.6667); if e.has("rb"): _rimetti(e)
	_nascondi(e, true); rotti.append(e); var fatto: String = CORPO[e.che][2]
	match fatto:
		"legno": G.suono.qui("s_colpo", p, 0, 0.75, 14); G.suono.qui("p_legno%d" % randi_range(1, 4), p, 4, 0.7, 14)
		"coccio": G.suono.qui("s_vetro", p, -2, 0.62, 12)
		_: G.suono.qui("s_paglia", p, 2, 0.8, 9)
	_scheggia(p, z, fatto, v); Fx.emetti(self, {"pos": p, "una": true, "n": 8, "vita": 1.1, "m": Fx.mat_fumo(), "dim": 0.8, "vel": 0.8, "vel2": 1.8, "damp": 2.0, "forma": 0.25, "col": [Color(0.42, 0.36, 0.28, 0), Color(0.42, 0.36, 0.28, 0.35), Color(0.42, 0.36, 0.28, 0)], "scala": [0.5, 1.0, 1.5], "anim": true})
	_conta("rotti"); if not _oggi("frugati").has(e.id) and fatto in ["legno", "coccio"]: _oggi("frugati")[e.id] = 1; _bottino(randf(), 0.22)
	if fatto == "legno": _pensa(Testi.ROTTO)
	_protesta(p, Testi.ORTO, 0.35)

static var _mt := {}
static func materia(k: String) -> Material:
	if not _mt.has(k):
		if k == "legno": _mt[k] = Mats.prendi("legnoS")
		else: var m := StandardMaterial3D.new(); m.albedo_color = TINTE[k]; m.roughness = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _mt[k] = m
	return _mt[k]
func _scheggia(p: Vector3, z: Vector3, k: String, v: Vector3) -> void:
	var n := {"legno": 9, "coccio": 8, "zucca": 7, "foglie": 5, "paglia": 5}[k] as int; if int(G.opz.get("qualita", 2)) == 0: n = n / 2 + 1
	if _schegge > 54: return
	for i in n:
		var rb := RigidBody3D.new(); rb.mass = 0.6; rb.collision_layer = 0; rb.collision_mask = 1; rb.angular_damp = 1.2; var me: Mesh; var d: Vector3
		if k == "legno": d = Vector3(randf_range(0.35, 0.85) * z.y, 0.03, randf_range(0.09, 0.15))
		elif k == "coccio": d = Vector3(randf_range(0.06, 0.15), 0.018, randf_range(0.05, 0.12))
		else: d = Vector3.ONE * randf_range(0.07, 0.17) * Vector3(1.0, 0.6, 1.0)
		if k in ["legno", "coccio"]: me = BoxMesh.new(); me.size = d
		else: me = SphereMesh.new(); me.radius = d.x * 0.5; me.height = d.y; me.radial_segments = 7; me.rings = 3
		var m := MeshInstance3D.new(); m.mesh = me; m.material_override = materia(k); m.visibility_range_end = 45.0; rb.add_child(m); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = d.max(Vector3.ONE * 0.05); rb.add_child(c); add_child(rb)
		rb.global_position = p + Vector3(randf_range(-0.4, 0.4) * z.x, randf_range(-0.2, 0.45) * z.y, randf_range(-0.4, 0.4) * z.z); rb.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU); rb.linear_velocity = v * randf_range(0.4, 1.0) + Vector3(randf_range(-2.2, 2.2), randf_range(1.0, 3.6), randf_range(-2.2, 2.2)); rb.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)); rb.reset_physics_interpolation()
		_schegge += 1; var tw := rb.create_tween(); tw.tween_interval(randf_range(5.0, 9.0)); tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.5); tw.tween_callback(func(): rb.queue_free()); rb.tree_exited.connect(func(): _schegge -= 1)
