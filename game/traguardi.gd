extends RefCounted
## I traguardi: medaglie che restano per sempre, percentuale della partita, e cio' che sbloccano.
const G = preload("res://game/g.gd")
const Mago = preload("res://game/mago.gd")
const Testi = preload("res://game/testi.gd")
const TestiInc = preload("res://game/testi_inc.gd")
const Testi2 = preload("res://game/testi2.gd")
const Testi3 = preload("res://game/testi3.gd")
const Arte = preload("res://game/arte.gd")
const DOVE := "user://traguardi.json"
const METALLI := ["Bronzo", "Argento", "Oro", "Madreperla"]
# chiave (nell'ordine delle icone), metallo, nome, come si prende
const LISTA := [
	["isola", 0, "Fuori dalla carta", "Lascia lo Scoglio di Nessuno"],
	["legno", 0, "Il ramo giusto", "Fatti scegliere da una bacchetta"],
	["casa", 0, "Una sedia con il tuo posto", "Entra in una Casa di Astralba"],
	["libro1", 1, "Il nome nel mare", "Finisci il Libro Primo"],
	["libro2", 1, "La notte che manca", "Finisci il Libro Secondo"],
	["libro3", 2, "Un nome per tutti", "Finisci il Libro Terzo"],
	["ancora", 2, "Da capo, ma meglio", "Finisci il Libro Primo in un nuovo giro"],
	["stelle", 2, "Ventiquattro desideri", "Raccogli tutte le stelle cadute"],
	["forzieri", 1, "Nessun lucchetto è per sempre", "Apri tutti i forzieri di Brumaria"],
	["bottiglie", 1, "Posta in ritardo", "Leggi tutti i messaggi in bottiglia, anche quelli delle isole"],
	["figurine", 1, "Il mazzo completo", "Trova tutte le figurine dei Presidi"],
	["pesci", 1, "Cena per tutti", "Pesca ogni specie di pesce"],
	["grosso", 0, "Grande così", "Tira su un pesce più pesante di te"],
	["bestie", 1, "Li conosco tutti", "Incontra ogni creatura del bestiario"],
	["unioni", 1, "Due più due, tuono", "Scopri tutte le congiunzioni"],
	["mano", 0, "Mano sicura", "Porta un incantesimo all'ultimo grado"],
	["maestro", 2, "Nove su nove", "Porta tutti gli incantesimi all'ultimo grado"],
	["parate", 1, "Rispedito al mittente", "Alza lo scudo all'ultimo istante, trenta volte"],
	["schivate", 0, "Neanche spettinato", "Schiva venticinque colpi per un soffio"],
	["pace", 1, "Un nome a testa", "Restituisci alla pace cento Silenti"],
	["incarichi", 2, "A disposizione", "Porta a termine tutti gli incarichi"],
	["circolo", 1, "Inchino finale", "Batti tutti gli avversari del Circolo dei Duelli"],
	["voti", 1, "Prima fila", "Prendi il voto più alto in cinque materie"],
	["scopa", 0, "Più in alto dei gabbiani", "Vola per quindici chilometri"],
	["barca", 0, "Piede marino", "Naviga per dieci chilometri"],
	["fondale", 0, "Un respiro lungo", "Passa cinque minuti sott'acqua"],
	["luoghi", 0, "Ovunque, una volta", "Metti piede in tutti i luoghi di Brumaria"],
	["cavallo", 0, "Nuvola lo sa", "Cavalca per cinque chilometri"],
	["ricordi", 2, "Vecchie conoscenze", "Vinci tutte le rivincite"],
	["tempesta", 2, "Con il vento contro", "Finisci un Libro a difficoltà Tempesta"],
	["tutto", 3, "Marea piena", "Porta una partita al cento per cento"],
	["porte", 0, "Toc toc toc", "Bussa a sessanta porte"],
	["lavori", 1, "Mani fidate", "Finisci trenta lavori delle bacheche"],
	["chiavi", 2, "Le chiavi del paese", "Ottieni la cittadinanza onoraria di un paese"],
	["allarme", 1, "Non suonava le ore", "Difendi tre volte un paese nella notte"],
	["zuppa", 0, "Zuppa di refurtiva", "Cucina dieci zuppe con le verdure degli altri"],
	["erbe", 1, "Pollice verde", "Trova tutte e dodici le erbe da pozione"],
	["pozioni", 2, "Chimica, più o meno", "Scopri tutte le pozioni"],
	["amici", 0, "In buona compagnia", "Gioca nella stessa partita di un amico"],
	["ciurma", 1, "Tutti a bordo", "Naviga per due chilometri sulla barca di un amico"]]
static var _presi := {}
static var _letto := false
static var _coda: Array = []

static func _leggi() -> void:
	if _letto: return
	_letto = true; if G.prova: return
	if FileAccess.file_exists(DOVE): var j = JSON.parse_string(FileAccess.get_file_as_string(DOVE)); if j is Dictionary: _presi = j
static func _scrivi() -> void:
	if G.prova: return
	var f := FileAccess.open(DOVE, FileAccess.WRITE); if f: f.store_string(JSON.stringify(_presi)); f.close()

static func ha(id: String) -> bool: _leggi(); return _presi.has(id)
static func prese() -> int: _leggi(); return LISTA.filter(func(q): return _presi.has(q[0])).size()
static func riga(id: String) -> Array:
	for q in LISTA: if q[0] == id: return q
	return []

static func _n(d: Dictionary, k: String) -> int: var v = d.get(k, []); return (v as Array).size() if v is Array else ((v as Dictionary).size() if v is Dictionary else int(v))

static func conta(id: String, d: Dictionary = G.dati) -> Array:
	## [quanto si e' fatto, quanto serve]
	var oltre := func(t: String) -> int: return int(G.storia != null and G.storia.indice(String(d.get("tappa", "risveglio"))) > G.storia.indice(t))
	match id:
		"isola": return [int(d.get("mappa", "isola") != "isola" or oltre.call("varco") > 0), 1]
		"legno": return [int(int(d.get("bacchetta", 0)) > 0), 1]
		"casa": return [int(d.has("casa")), 1]
		"libro1": return [int(d.get("finito", false) or oltre.call("finale")), 1]
		"libro2": return [int(d.get("finito2", false) or oltre.call("festa")), 1]
		"libro3": return [int(d.get("finito3", false)), 1]
		"ancora": return [int(int(d.get("giro", 0)) > 0 and (d.get("finito", false) or oltre.call("finale") > 0)), 1]
		"stelle": return [_n(d, "stelle"), 24]
		"forzieri": return [_n(d, "forzieri"), 18]
		"bottiglie": return [_n(d, "bottiglie") + _n(d, "bottiglie3"), 18]
		"figurine": return [_n(d, "figurine"), Testi2.FIGURINE.size()]
		"pesci": return [_n(d, "pesci"), TestiInc.PESCI.size() + Testi3.PESCI3.size()]
		"grosso": var m := 0.0; for k in (d.get("pesci", {}) as Dictionary): m = maxf(m, float(d.pesci[k].p)); return [mini(int(m), 75), 75]
		"bestie": return [(d.get("bestie", {}) as Dictionary).keys().filter(func(k): return Arte.BESTIE.has(k)).size(), Arte.BESTIE.size()]
		"unioni": return [_n(d, "unioni"), Arte.UNIONI.size()]
		"mano": return [mini(_maestri(d), 1), 1]
		"maestro": return [_maestri(d), 9]
		"parate": return [int(d.get("parate", 0)), 30]
		"schivate": return [int(d.get("schivate_ok", 0)), 25]
		"pace": return [int(d.get("sconfitti", 0)), 100]
		"incarichi": var k := 0; for q in TestiInc.INC: k += int(int((d.get("inc", {}) as Dictionary).get(q, -1)) >= 99); return [k, TestiInc.INC.size()]
		"circolo": return [int(d.get("circolo", 0)), Testi2.DUELLANTI.size()]
		"voti": return [(d.get("voti", {}) as Dictionary).values().filter(func(x): return int(x) >= 3).size(), 5]
		"scopa": return [int(float(d.get("km_volo", 0.0))), 15]
		"barca": return [int(float(d.get("km_mare", 0.0))), 10]
		"cavallo": return [int(float(d.get("km_sella", 0.0))), 5]
		"fondale": return [int(float(d.get("t_fondo", 0.0)) / 60.0), 5]
		"luoghi": return [_n(d, "visti"), 12]
		"ricordi": return [_n(d, "ricordi"), 6]
		"tempesta": return [int(d.get("duro", false)), 1]
		"tutto": return [int(completo(d) * 100.0 + 0.001), 100]
		"porte": return [int((d.get("vivo", {}) as Dictionary).get("porte", 0)), 60]
		"zuppa": return [int((d.get("vivo", {}) as Dictionary).get("zuppe", 0)), 10]
		"lavori": return [int((d.get("lavori", {}) as Dictionary).get("n", 0)), 30]
		"allarme": return [int((d.get("lavori", {}) as Dictionary).get("difese", 0)), 3]
		"chiavi": return [mini(int(((d.get("lavori", {}) as Dictionary).get("fama", {}) as Dictionary).values().reduce(func(a, b): return maxi(int(a), int(b)), 0)), 25), 25]
		"erbe": return [_n(d, "erbe_viste"), 12]
		"pozioni": return [_n(d, "pozioni_sapute"), 10]
		"amici": return [int(d.get("amici_visti", 0)), 1]
		"ciurma": return [int(float(d.get("km_bordo", 0.0))), 2]
	return [0, 1]

static func _maestri(d: Dictionary) -> int:
	var k := 0; for s in (d.get("maestria", {}) as Dictionary): k += int(float(d.maestria[s]) >= float(Arte.SOGLIE[4]))
	return k

static func completo(d: Dictionary = G.dati) -> float:
	if G.storia == null or d.is_empty(): return 0.0
	var s: float = maxf(G.storia.indice(String(d.get("tappa", "risveglio"))), 0) / float(G.storia.tappe.size() - 1); if d.get("finito3", false): s = 1.0
	var t := s * 0.40
	for q in [["incarichi", 0.14], ["stelle", 0.07], ["maestro", 0.06], ["forzieri", 0.05], ["bottiglie", 0.05], ["pesci", 0.05], ["bestie", 0.05], ["unioni", 0.05], ["figurine", 0.04], ["voti", 0.02], ["circolo", 0.02]]: var c := conta(q[0], d); t += clampf(float(c[0]) / maxf(float(c[1]), 1.0), 0.0, 1.0) * float(q[1])
	return clampf(t, 0.0, 1.0)

static func premi(id: String) -> Array:
	## che cosa apre questa medaglia: [tipo, nome]
	var l := []
	for v in Mago.VESTI: if v[5] == id: l.append(["Nuova veste", v[1]])
	for v in Mago.LEGNI: if v[2] == id: l.append(["Nuova bacchetta", v[1]])
	for v in Mago.MAGIE: if v[3] == id: l.append(["Nuovo colore della magia", v[1]])
	return l

static func controlla() -> void:
	## una volta ogni tanto, mentre si gioca
	_leggi(); var nuovi := []
	for q in LISTA:
		if _presi.has(q[0]): continue
		var c := conta(q[0]); if int(c[0]) >= int(c[1]): nuovi.append(q[0])
	if nuovi.is_empty(): return
	for id in nuovi: _presi[id] = Time.get_date_string_from_system()
	_scrivi()
	if nuovi.size() > 4: G.ui.notifica("%d medaglie erano già tue: sono nel diario, con quello che aprono" % nuovi.size()); G.suono.fai("s_sigillo", -4); return
	_coda.append_array(nuovi)

static func mostra_prossima() -> void:
	if _coda.is_empty(): return
	G.ui.medaglia(_coda.pop_front())

# ---------- disegno
static func disco(id: String, lato: float, acceso := true) -> ColorRect:
	var k := 0; for i in LISTA.size(): if LISTA[i][0] == id: k = i
	var c := ColorRect.new(); c.custom_minimum_size = Vector2(lato, lato); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var m := ShaderMaterial.new(); m.shader = load("res://game/mats.gd").sh("medaglia"); m.set_shader_parameter("segni", load("res://assets/ui/medaglie.png")); m.set_shader_parameter("cella", Vector2(k % 6, k / 6)); m.set_shader_parameter("metallo", LISTA[k][1]); m.set_shader_parameter("acceso", 1.0 if acceso else 0.0); c.material = m; return c

static func _anello(lato: float, v: float, u) -> Control:
	var a := Control.new(); a.custom_minimum_size = Vector2(lato, lato); a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.draw.connect(func():
		var c := Vector2(lato, lato) * 0.5; var r := lato * 0.42; a.draw_arc(c, r, 0, TAU, 72, Color(1, 1, 1, 0.10), 11.0, true); if v > 0.002: a.draw_arc(c, r, -PI / 2, -PI / 2 + TAU * v, maxi(8, int(72 * v)), u.ORO, 11.0, true)
		a.draw_string(u.f_tit, Vector2(0, c.y + 15), "%d%%" % int(v * 100.0 + 0.001), HORIZONTAL_ALIGNMENT_CENTER, lato, 42, Color(1, 0.95, 0.84)))
	return a

static func pagina(u, c: Container) -> void:
	var Di = load("res://game/diario.gd"); _leggi(); var L: float = Di.L; var s: VBoxContainer = Di._col(c, L - 20.0, 14); var te := HBoxContainer.new(); te.add_theme_constant_override("separation", 26); s.add_child(te); te.add_child(_anello(136, completo(), u))
	var vt := VBoxContainer.new(); vt.alignment = BoxContainer.ALIGNMENT_CENTER; vt.add_theme_constant_override("separation", 2); te.add_child(vt); vt.add_child(u._lab("Questa partita", 29, u.ORO, u.f_tit)); vt.add_child(Di.testo(u, "Storia, incarichi, raccolte, incantesimi e scuola, tutto insieme.", 20, Color(1, 1, 1, 0.78), u.f_testo, 620)); vt.add_child(Di.testo(u, "Medaglie: %d su %d. Restano tue anche cominciando da capo." % [prese(), LISTA.size()], 20, Color(1, 1, 1, 0.78), u.f_testo, 620))
	var b: Button = u._bott("Il tuo mago", func(): load("res://game/diario.gd").mostra(u, 8), 23); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END; te.add_child(b)
	var g: GridContainer = Di._griglia(s, 3); var w := (L - 28.0) / 3.0 - 6.0
	for q in LISTA:
		var si := _presi.has(q[0]); var p: VBoxContainer = Di.riquadro(u, g, w, si); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); p.add_child(h); h.add_child(disco(q[0], 78, si)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 1); h.add_child(v)
		v.add_child(u._lab(q[2], 22, Color.WHITE if si else Color(1, 1, 1, 0.55), u.f_bold)); v.add_child(Di.testo(u, q[3], 17, Color(1, 1, 1, 0.78 if si else 0.50), u.f_testo, w - 140)); var n := conta(q[0])
		if not si and int(n[1]) > 1: var ba := ProgressBar.new(); ba.show_percentage = false; ba.custom_minimum_size = Vector2(w - 190, 7); ba.max_value = float(n[1]); ba.value = float(n[0]); var f1 := StyleBoxFlat.new(); f1.bg_color = Color(1, 1, 1, 0.10); f1.set_corner_radius_all(3); var f2 := StyleBoxFlat.new(); f2.bg_color = Color(u.ORO, 0.85); f2.set_corner_radius_all(3); ba.add_theme_stylebox_override("background", f1); ba.add_theme_stylebox_override("fill", f2); var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 9); ba.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(ba); r.add_child(u._lab("%d/%d" % [mini(int(n[0]), int(n[1])), int(n[1])], 15, Color(1, 1, 1, 0.6), u.f_sans)); v.add_child(r)
		for z in premi(q[0]): v.add_child(Di.testo(u, "%s: %s" % [z[0], z[1]], 16, Color(u.ORO, 1.0 if si else 0.55), u.f_cors, w - 140))
