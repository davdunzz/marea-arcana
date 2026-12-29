extends RefCounted
## Dopo il finale: i ricordi (gli scontri piu' duri, da rivivere) e il nuovo giro (da capo, con quello che si e' imparato).
const G = preload("res://game/g.gd")
# chiave, tappa della storia, mappa, luogo, distanza da cui si comincia, nome, dove
const LISTA := [
	["silenti", "silenti", "isola", "rovi", 16.0, "Tre ombre tra i rovi", "Scoglio di Nessuno"],
	["difesa", "difesa", "brumaria", "mulino", 14.0, "La notte del mulino", "Colledoro"],
	["fonte", "fonte", "brumaria", "fonte", 24.0, "Il Signore della fonte gelata", "Selva Sussurrante"],
	["drago", "drago", "brumaria", "drago", 30.0, "Cenerina, prima che guarisse", "Brinalba"],
	["aurelio", "aurelio", "brumaria", "", 0.0, "Il Primo Silente", "Sotto Astralba"],
	["muta", "muta3", "arcipelago", "ultima", 0.0, "La Muta", "L'ultima isola"]]
const PASSANO := ["maestria", "unioni", "bestie", "sconfitti", "parate", "schivate", "schivate_ok", "lanci", "tempo", "km_mare", "km_volo", "t_fondo"]
static var prima := {}             # la partita vera, mentre si e' dentro a un ricordo
static var _via := false

static func aperti() -> bool: return bool(G.dati.get("finito3", false)) and not dentro()
static func dentro() -> bool: return G.dati != null and G.dati.has("ricordo")
static func riga(id: String) -> Array:
	for q in LISTA: if q[0] == id: return q
	return []

static func tempo(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60]

static func comincia(id: String) -> void:
	## come caricare una partita ferma a quella tappa: la storia sa gia' come si fa
	if _via or dentro(): return
	_via = true; while G.gioco._in: await G.gioco.get_tree().process_frame
	var q := riga(id); G.gioco.salva(); prima = G.dati.duplicate(true); var d := prima.duplicate(true); d.ricordo = id; d.ricordo_t = 0.0; d.tappa = q[1]; d.mappa = q[2]; d.dentro = ""; d.in_barca = false; d.ora = {"difesa": 19.4, "fonte": 18.2, "drago": 16.8, "muta": 17.6, "silenti": 18.6}.get(id, 12.0); d.aur_ko = 0
	var m = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/%s/mappa.json" % q[2])); var l: Dictionary = m.luoghi
	if id == "aurelio": var a: Array = l.astralba; d.pos = [a[0], 92.6, a[1]]; d.dentro = "muto"; d.pos_dentro = [0.0, -200.0, 22.0]; d.aurelio_lib = false
	elif id == "muta": var u: Array = l.get("casa", l.ultima); d.pos = [u[0] + 3.0, u[2] + 1.0, u[1] + 4.0]; d.erase("barca")
	else: var u: Array = l[q[3]]; d.pos = [u[0] + float(q[4]) * 0.6, u[2] + 1.5, u[1] + float(q[4]) * 0.8]; d.yaw = atan2(0.6, 0.8); d.erase("barca")
	G.dati = d; G.gioco.get_tree().paused = false; G.pg.fermo = false; await G.gioco._entra(); _via = false
	G.ui.titolo(q[5], "Un ricordo, un po' più duro di com'era", 3.2); G.ui.suggerisci("Per tornare al presente: Esc, poi «Lascia il ricordo»", 7.0)

static func passo(dt: float) -> void: G.dati.ricordo_t = float(G.dati.get("ricordo_t", 0.0)) + dt

static func vinto() -> void:
	if _via: return
	_via = true; var id: String = G.dati.ricordo; var t := float(G.dati.ricordo_t); var r: Dictionary = prima.get("ricordi", {}); var nuovo := not r.has(id); var rec := not nuovo and t < float(r[id]); r[id] = t if nuovo else minf(t, float(r[id])); prima.ricordi = r; prima.monete = int(prima.get("monete", 0)) + (40 if nuovo else 15)
	G.pg.intoccabile = 9.0; G.suono.fai("m_j_missione", -2); G.ui.titolo("Ricordo vinto", tempo(t) + ("  ·  il tuo tempo migliore" if rec else ""), 2.8); await G.gioco.get_tree().create_timer(4.2 if not G.prova else 0.1).timeout
	_via = false; await lascia()

static func lascia() -> void:
	## si torna esattamente dov'eravamo
	if _via or prima.is_empty(): return
	_via = true; var d := prima; prima = {}
	for k in PASSANO: if G.dati.has(k): d[k] = G.dati[k]
	G.gioco.get_tree().paused = false; G.pg.fermo = false; if not G.ui.dial.is_empty(): G.ui.dial = {}; G.ui.pan_dial.visible = false
	while G.gioco._in: await G.gioco.get_tree().process_frame
	G.dati = d; await G.gioco._entra(); G.gioco.salva(); _via = false

# ---------- da capo
static func nuovo_giro() -> void:
	## restano incantesimi, gradi, raccolte e aspetto; la storia ricomincia e i nemici crescono
	var v := G.dati; var d := {"tappa": "risveglio", "mappa": "isola", "giro": int(v.get("giro", 0)) + 1, "incantesimi": (v.get("incantesimi", []) as Array).filter(func(s): return s != "volatus")}
	for k in PASSANO + ["mago", "potere", "monete", "infusi", "erbe", "erbe_viste", "ricette", "boccette", "pozioni_sapute", "erbe_tot", "pozioni_fatte", "canna", "pesci", "pescati", "pescatore", "pescatore3", "stelle", "forzieri", "forzieri3", "bottiglie", "bottiglie3", "figurine", "voti", "record", "stivali", "ricordi", "duro", "circolo", "km_sella", "cavallo", "volpe"]: if v.has(k): d[k] = v[k]
	d.mana_max = 100.0 + (float(v.get("mana_max", 100.0)) - 100.0) * 0.5; d.vita_max = 100.0 + (float(v.get("vita_max", 100.0)) - 100.0) * 0.5; var f := {}; var inc := load("res://game/testi_inc.gd"); for k in v.get("inc", {}): if inc.INC.has(k) and int(v.inc[k]) >= 99: f[k] = 99
	if not f.is_empty(): d.inc = f
	var n: int = G.gioco.Comodi.libero(); if n > 0: G.opz.posto = n; G.gioco.salva_opzioni()
	G.dati = d; G.gioco.get_tree().paused = false; G.gioco._entra()

static func nome_giro() -> String: var g := int(G.dati.get("giro", 0)); return ["", "Secondo giro", "Terzo giro", "Quarto giro"][mini(g, 3)] if g < 4 else "%d° giro" % (g + 1)

# ---------- la pagina del diario
static func pagina(u, c: Container) -> void:
	var Di = load("res://game/diario.gd"); var s: VBoxContainer = Di._col(c, 790.0, 10); s.add_child(u._lab("Ricordi", 27, u.ORO, u.f_tit)); s.add_child(Di.testo(u, "Lo Specchio delle Maree li tiene tutti. Rivivili quando vuoi: sono un po' più duri di come li ricordavi, e la partita di adesso resta dov'è.", 20, Color(1, 1, 1, 0.75), u.f_cors, 780))
	var r: Dictionary = G.dati.get("ricordi", {}); var si: bool = aperti() and G.pg.modo == "piedi" and G.suono.combatti <= 0.0
	for q in LISTA:
		var b: VBoxContainer = Di.riquadro(u, s, 780.0); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); b.add_child(h); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); v.add_child(u._lab(q[5], 24, Color.WHITE, u.f_bold)); v.add_child(u._lab(q[6], 18, Color(1, 1, 1, 0.60), u.f_cors))
		if r.has(q[0]): var t: Label = u._lab("Vinto in %s" % tempo(float(r[q[0]])), 20, Color(0.6, 1.0, 0.7), u.f_testo); t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(t)
		var x: Button = u._bott("Rivivi", comincia.bind(q[0]), 21); x.disabled = not si; x.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(x)
	if not si: s.add_child(Di.testo(u, "Per cominciarne uno devi essere a piedi e al sicuro.", 18, Color(1.0, 0.8, 0.6, 0.8), u.f_cors, 780))
	var d: VBoxContainer = Di._col(c, 470.0, 10); d.add_child(u._lab("Da capo, più forte", 27, u.ORO, u.f_tit)); d.add_child(Di.testo(u, "La storia ricomincia dallo Scoglio. Tieni gli incantesimi con i loro gradi, le raccolte, le monete e l'aspetto del tuo mago.", 20, Color(1, 1, 1, 0.80), u.f_testo, 460)); d.add_child(Di.testo(u, "I nemici saranno più robusti e colpiranno più forte. Qualcuno, ogni tanto, sarà anche più grosso.", 20, Color(1, 1, 1, 0.80), u.f_testo, 460))
	var li: bool = G.gioco.Comodi.libero() > 0; d.add_child(Di.testo(u, "Comincia in un posto libero: questa partita resta com'è." if li else "I tre posti sono pieni: prenderà il posto di questa partita.", 18, Color(0.62, 0.90, 1.0) if li else Color(1.0, 0.75, 0.5), u.f_cors, 460))
	var z: Button = u._bott("Comincia il nuovo giro", func(): u.conferma("Si riparte dallo Scoglio di Nessuno, con tutto quello che hai imparato." if li else "Si riparte dallo Scoglio di Nessuno. Questa partita lascerà il posto al nuovo giro.", nuovo_giro, "", "Sì, da capo"), 24); z.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; d.add_child(z)
