extends RefCounted
## L'arte: livelli degli incantesimi, congiunzioni tra due magie, e cio' che si sa delle creature.
const G = preload("res://game/g.gd")
const Fx = preload("res://game/fx.gd")
const SOGLIE := [0.0, 20.0, 60.0, 140.0, 260.0]
const GRADI := ["Appreso", "Sicuro", "Esperto", "Maestro", "Arcano"]
const DONI := {
	"lux": ["La luce arriva più lontano, e acceca più a lungo", "Il globo punge le Ombre che ti si avvicinano", "Chi è accecato subisce molto più danno", "L'onda di luce ferisce loro e cura te"],
	"vis": ["Solleva da più lontano e spinge più forte", "Ciò che scagli esplode in un'onda d'urto", "La spinta fa volare via i nemici", "La spinta colpisce tutto intorno a te"],
	"ignis": ["I nemici bruciano più a lungo", "Dove colpisce, il terreno resta in fiamme", "L'esplosione lancia tre scintille che cercano altri nemici", "Non più una palla di fuoco: una cometa"],
	"ventus": ["La raffica è più lunga, il balzo più alto", "La raffica lascia un turbine che risucchia i nemici", "Il turbine è più grande e dura il doppio", "I turbini diventano due"],
	"nexus": ["Ti ricuce di più, e lega tre nemici", "Il legame dura più a lungo", "Chi è legato si muove a fatica", "Lega cinque nemici, e sentono tutto il dolore"],
	"scutum": ["Lo scudo dura più a lungo", "La parata è più facile", "Quando si spegne, lo scudo esplode", "Ogni colpo torna a chi l'ha lanciato"],
	"gelum": ["Il gelo dura più a lungo", "La scheggia gela anche chi è vicino", "Le schegge diventano tre", "Chi muore nel ghiaccio lo fa esplodere"],
	"fulgur": ["Il fulmine colpisce un'area più grande", "Salta su altri due nemici", "Salta su altri quattro", "Dopo il primo ne cadono altri tre"],
	"volatus": ["La scopa è più veloce", "Dalla scopa puoi lanciare ogni incantesimo", "La scopa è ancora più veloce", "Lasci una scia di stelle, e il mana torna mentre voli"]}
const UNIONI := {
	"frantumo": {"nome": "Frantumo", "da": "gelum", "poi": "vis", "descr": "Il ghiaccio va in pezzi: danno triplo, e schegge tutto intorno.", "indizio": "Il ghiaccio regge quasi tutto. Gli spintoni no."},
	"vetro": {"nome": "Tuono di vetro", "da": "gelum", "poi": "fulgur", "descr": "Il fulmine corre nel ghiaccio e salta su chiunque sia vicino.", "indizio": "D'inverno i temporali fanno più paura."},
	"nube": {"nome": "Nube bianca", "da": "gelum", "poi": "ignis", "descr": "Vapore. Per qualche secondo nessuno ti vede più.", "indizio": "Quando il ghiaccio incontra il fuoco, nessuno trova più la porta."},
	"tempra": {"nome": "Tempra", "da": "ignis", "poi": "gelum", "descr": "Chi passa dal fuoco al gelo diventa fragile: ogni colpo vale doppio.", "indizio": "I fabbri lo fanno alle spade. Tu fallo a chi le impugna."},
	"vampata": {"nome": "Vampata", "da": "ignis", "poi": "ventus", "descr": "Il vento porta le fiamme su tutti quelli davanti a te.", "indizio": "Mai soffiare su un fuoco. A meno che."},
	"stella": {"nome": "Stella rossa", "da": "ignis", "poi": "fulgur", "descr": "Quello che bruciava esplode.", "indizio": "Il cielo, quando vede una fiamma, a volte risponde."},
	"bufera": {"nome": "Bufera", "da": "ventus", "poi": "gelum", "descr": "Colpisci chi è travolto dal vento: gela tutto il gruppo.", "indizio": "Il freddo viaggia bene solo con il vento."},
	"occhio": {"nome": "Occhio del ciclone", "da": "ventus", "poi": "fulgur", "descr": "Il fulmine salta tra tutti quelli che il vento ha spostato.", "indizio": "Ogni tempesta comincia con l'aria che si muove."},
	"alba": {"nome": "Alba", "da": "scutum", "poi": "lux", "descr": "Con lo scudo alzato la luce esplode, e ti rimette in piedi.", "indizio": "Accendi la luce quando sei al riparo, non prima."},
	"filo": {"nome": "Filo d'oro", "da": "nexus", "poi": "fulgur", "descr": "Il fulmine segue il filo: chi è legato lo sente per intero.", "indizio": "Se li leghi insieme, basta colpirne uno."}}
const BESTIE := {
	"silente": {"nome": "Silente", "testo": "Un'ombra a cui hanno tolto il nome. Non ti odia: ha fame di parole.", "m": {"lux": 1.6, "ignis": 1.25, "fulgur": 1.2}},
	"cancellatore": {"nome": "Cancellatore", "testo": "Si cancella da qui e si riscrive là. Colpiscilo appena ricompare.", "m": {"lux": 1.6, "ignis": 1.25, "fulgur": 1.2}},
	"signore": {"nome": "Signore dei Silenti", "testo": "Quando troppi nomi finiscono nella stessa bocca, la bocca cresce.", "m": {"lux": 1.6, "ignis": 1.25, "fulgur": 1.2}},
	"armatura": {"nome": "Armatura vuota", "testo": "Fa la guardia da quando dentro c'era qualcuno. Nessuno le ha detto di smettere.", "m": {"vis": 3.0, "ventus": 3.0, "fulgur": 1.4, "ignis": 0.7, "gelum": 0.8}},
	"lupo": {"nome": "Lupo dei Monti Bruma", "testo": "Mai uno solo. Se ne vedi uno, gli altri vedono te.", "m": {"ignis": 1.3, "ventus": 1.2}},
	"ragno": {"nome": "Tessitrice", "testo": "Grande come una pecora, e con meno pazienza.", "m": {"ignis": 1.5, "gelum": 1.2, "vis": 0.85}},
	"affogato": {"nome": "Affogato", "testo": "Il mare gli ha preso il nome e gli ha lasciato gli stivali. Esce dall'acqua quando fa buio.", "m": {"fulgur": 1.8, "lux": 1.4, "ignis": 0.55, "ventus": 0.8}},
	"spaventapasseri": {"nome": "Spaventapasseri", "testo": "Di giorno sta fermo. Di notte sta fermo solo quando lo guardi.", "m": {"ignis": 2.2, "vis": 0.8, "gelum": 0.7, "fulgur": 1.2}},
	"granchio": {"nome": "Granchio corazza", "testo": "Davanti è uno scoglio. Rovesciato, molto meno.", "m": {"fulgur": 1.4, "ventus": 1.5, "vis": 1.5, "ignis": 0.8}},
	"vespa": {"nome": "Vespa d'ambra", "testo": "Vola basso, punge forte. Il vento la butta a terra.", "m": {"ventus": 2.4, "gelum": 1.5, "ignis": 1.2, "vis": 0.8}},
	"serpente": {"nome": "Biscia di Fangombra", "testo": "Il morso è poco. È quello che viene dopo. Ha il sangue freddo, e il freddo la ferma.", "m": {"gelum": 1.9, "ignis": 1.2, "ventus": 0.8}},
	"golem": {"nome": "Guardiano di pietra", "testo": "Tre maghi per svegliarlo. Per riaddormentarlo, di solito, ne avanza uno.", "m": {"vis": 1.7, "fulgur": 1.4, "ignis": 0.5, "gelum": 0.8, "ventus": 0.4}},
	"drago": {"nome": "Cenerina", "testo": "Non è cattiva. Ha una freccia nella spalla da quarant'anni.", "m": {"ignis": 0.4, "gelum": 1.6, "fulgur": 1.2}},
	"squalo": {"nome": "Squalo di Altomare", "testo": "Gira intorno alle torri da sette anni. Prima di mordere ci pensa: approfittane.", "m": {"fulgur": 1.7, "vis": 1.4, "gelum": 1.3}},
	"tentacolo": {"nome": "Braccio della Bonaccia", "testo": "Viene su dove il mare è troppo calmo. Non sopporta che qualcuno accenda la luce.", "m": {"lux": 1.5, "ignis": 1.5, "fulgur": 1.25, "gelum": 0.8, "ventus": 0.7}},
	"muta": {"nome": "La Muta", "testo": "Il mare, quando si dimentica di sé. Non la si sconfigge: le si restituisce qualcosa.", "m": {"lux": 1.3, "fulgur": 1.2, "ignis": 1.1, "gelum": 0.8}}}
const GROSSI := ["signore", "drago", "golem", "muta"]

# ---------- livelli
static func punti(s: String) -> float: return float((G.dati.get("maestria", {}) as Dictionary).get(s, 0.0))
static func grado(s: String) -> int:
	var p := punti(s); var g := 0
	for i in SOGLIE.size(): if p >= SOGLIE[i]: g = i
	return g
static func quanto(s: String) -> float:
	## da 0 a 1: quanto manca al prossimo livello
	var g := grado(s); return 1.0 if g >= 4 else (punti(s) - SOGLIE[g]) / (SOGLIE[g + 1] - SOGLIE[g])
static func usa(s: String, q: float) -> void:
	if not DONI.has(s) or G.dati.is_empty() or not (G.dati.get("incantesimi", []) as Array).has(s): return
	if not G.dati.has("maestria"): G.dati.maestria = {}
	var prima := grado(s); G.dati.maestria[s] = minf(punti(s) + q, SOGLIE[4]); var g := grado(s)
	if g > prima: _sale(s, g)
static func _sale(s: String, g: int) -> void:
	if G.ui == null or G.pg == null: return
	var c: Color = G.magia.INFO[s].col; G.ui.notifica("%s · %s. %s." % [G.magia.INFO[s].nome, GRADI[g], DONI[s][g - 1]], s); G.ui.agg_incantesimi(); G.suono.fai("s_sigillo", -5, 1.0 + g * 0.08); G.pg.mana = G.pg.mana_max; G.magia.onda(G.pg.global_position + Vector3.UP, c, 6.0)
	Fx.emetti(G.magia, {"pos": G.pg.global_position + Vector3(0, 0.2, 0), "una": true, "espl": 0.4, "n": 50, "vita": 1.5, "m": Fx.mat(3, 3.2), "dim": 0.10, "vel": 1.6, "vel2": 3.4, "dir": Vector3.UP, "spread": 12, "anello": 1.1, "col": [Color.WHITE, c, Color(c, 0)]})

static func vecchi() -> void:
	## partite cominciate prima che esistessero i livelli: chi e' gia' avanti non riparte da zero
	if G.dati.has("maestria"): return
	G.dati.maestria = {}; var q := 45.0 if G.storia and G.storia.libro() == 2 else (22.0 if (G.dati.get("incantesimi", []) as Array).size() > 5 else 0.0)
	for s in G.dati.get("incantesimi", []): G.dati.maestria[s] = q

# ---------- creature
static func debole(tipo: String, magia: String) -> float: return float((BESTIE.get(tipo, {}).get("m", {}) as Dictionary).get(magia, 1.0))
static func _scheda(tipo: String) -> Dictionary:
	if not G.dati.has("bestie"): G.dati.bestie = {}
	if not G.dati.bestie.has(tipo): G.dati.bestie[tipo] = {"n": 0, "s": []}
	return G.dati.bestie[tipo]
static func incontra(tipo: String) -> void:
	if not BESTIE.has(tipo) or (G.dati.get("bestie", {}) as Dictionary).has(tipo): return
	_scheda(tipo); if G.ui: G.ui.notifica("Nel bestiario: %s" % BESTIE[tipo].nome)
static func impara(tipo: String, magia: String) -> void:
	## la prima volta che si scopre cosa teme, o cosa regge
	var m := debole(tipo, magia); if not BESTIE.has(tipo) or (m < 1.15 and m > 0.9): return
	var s: Array = _scheda(tipo).s
	if magia in s: return
	s.append(magia); if G.ui: G.ui.notifica(("%s: teme %s" if m > 1.0 else "%s: %s gli fa poco") % [BESTIE[tipo].nome, G.magia.INFO[magia].nome], magia)
static func sconfitta(tipo: String) -> void: if BESTIE.has(tipo): var s := _scheda(tipo); s.n = int(s.n) + 1

# ---------- congiunzioni
static var _t_un := -9999
static func quale(e: Node3D, magia: String) -> String:
	match magia:
		"vis", "scutum": return "frantumo" if e.gelato > 0.0 else ""
		"ignis": return "nube" if e.gelato > 0.0 else ("vampata" if e.travolto > 0.0 else "")
		"ventus": return "vampata" if e.brucia > 0.0 else ""
		"gelum": return "bufera" if e.travolto > 0.0 else ("tempra" if e.brucia > 0.0 else "")
		"fulgur": return "vetro" if e.gelato > 0.0 else ("filo" if e.legato > 0.0 else ("stella" if e.brucia > 0.0 else ("occhio" if e.travolto > 0.0 else "")))
	return ""

static func scopri(u: String) -> void:
	## la prima volta finisce nel diario; ogni volta fa salire i due incantesimi
	var d: Dictionary = UNIONI[u]; if not G.dati.has("unioni"): G.dati.unioni = {}
	var n := int(G.dati.unioni.get(u, 0)); G.dati.unioni[u] = n + 1; G.ui.segnala(d.nome + "!", (G.magia.INFO[d.da].col as Color).lerp(G.magia.INFO[d.poi].col, 0.5).lightened(0.2)); usa(d.da, 2.0); usa(d.poi, 2.0)
	if n == 0: G.ui.notifica("Congiunzione: %s. %s, poi %s. %s" % [d.nome, G.magia.INFO[d.da].nome, G.magia.INFO[d.poi].nome, d.descr], d.poi); G.pg.mana = G.pg.mana_max; G.suono.fai("s_sigillo", -4, 1.3); G.gioco.monete(15)

static func unisci(e: Node3D, u: String, magia: String) -> float:
	## fa scattare la congiunzione e dice per quanto si moltiplica il colpo
	var ora := Engine.get_physics_frames(); var grosso: bool = e.tipo in GROSSI
	if ora - _t_un < 8: return 1.4
	_t_un = ora; scopri(u); var p: Vector3 = e.pos_centro(); var w: float = G.magia.potenza(magia); var mg: Node3D = G.magia
	match u:
		"frantumo":
			e.gelato = 0.0; _schegge(p, 1.4); G.suono.qui("s_vetro", p, 5, 0.9, 16); G.pg.scossa = maxf(G.pg.scossa, 0.35); G.nemici.area(p, 4.2, 20.0 * w, "eco", e); return 1.8 if grosso else 3.4
		"vetro":
			_schegge(p, 1.0); var k := 0
			for q in G.nemici.vicini(p, 11.0, e): mg.arco(p, q.pos_centro(), Color(0.65, 0.88, 1.0)); q.danno(34.0 * w, "eco", p); q.gela(1.6); k += 1; if k >= 6: break
			return 1.4 if grosso else 1.8
		"nube":
			e.gelato = 0.0; mg.nascosto = 5.0; G.pg.mana = minf(G.pg.mana + 25.0, G.pg.mana_max); G.suono.qui("s_soffio", p, 2, 1.5, 14); Fx.emetti(mg, {"pos": p, "una": true, "espl": 0.6, "n": 34, "vita": 4.6, "m": Fx.mat_fumo(0.25), "dim": 4.6, "vel": 1.2, "vel2": 4.2, "forma": 1.2, "damp": 1.6, "grav": Vector3(0, 0.12, 0), "col": [Color(0.9, 0.95, 1.0, 0), Color(0.9, 0.95, 1.0, 0.55), Color(0.9, 0.95, 1.0, 0)], "scala": [0.4, 1.0, 1.5], "anim": true, "aabb": 16.0})
			for q in G.nemici.vicini(p, 7.0): q.stordito = maxf(q.stordito, 1.0 if q.tipo in GROSSI else 2.6)
			return 1.3
		"tempra": e.brucia = 0.0; e.tempra = 4.0 if grosso else 7.0; G.suono.qui("s_colpo", p, 4, 0.5, 14); Fx.scoppio(mg, p, Color(0.75, 0.85, 1.0), 1.0); return 1.2
		"vampata":
			G.suono.qui("s_ignis", p, 4, 0.7, 16); Fx.scoppio(mg, p, Color(1.0, 0.45, 0.12), 1.9); mg.brace(p, 2.6, 3.5)
			for q in G.nemici.vicini(p, 8.0): q.accendi(5.0); if q != e: q.danno(26.0 * w, "eco", p)
			return 1.8
		"stella":
			e.brucia = 0.0; G.suono.qui("s_scoppio", p, 5, 0.8, 18); G.pg.scossa = maxf(G.pg.scossa, 0.6); Fx.scoppio(mg, p, Color(1.0, 0.35, 0.18), 2.6); Fx.emetti(mg, {"pos": p, "una": true, "n": 7, "vita": 0.85, "m": Fx.mat(4, 1.9, "explosion.webp"), "dim": 4.4, "vel": 1.0, "forma": 1.0, "col": [Color(1, 0.6, 0.3, 0.95), Color(1, 0.3, 0.12, 0.85), Color(0.8, 0.1, 0.05, 0)], "anim": true, "scala": [0.7, 1.2, 1.5]}); G.nemici.area(p, 6.2, 52.0 * w, "eco", e); return 1.7
		"bufera":
			G.suono.qui("s_gelum", p, 4, 0.6, 16); G.suono.qui("s_vetro", p, -2, 0.7, 16); mg.turbine(p, Vector3.ZERO, 3.2, 2.6, Color(0.75, 0.92, 1.0)); Fx.emetti(mg, {"pos": p, "una": true, "espl": 0.5, "n": 90, "vita": 1.5, "m": Fx.mat(3, 2.4), "dim": 0.12, "vel": 3.0, "vel2": 9.0, "forma": 1.5, "turb": 3.0, "damp": 2.0, "col": [Color.WHITE, Color(0.7, 0.92, 1.0), Color(0.6, 0.9, 1.0, 0)]})
			for q in G.nemici.vicini(p, 7.5): q.gela(1.2 if q.tipo in GROSSI else 4.2); if q != e: q.danno(16.0 * w, "eco", p)
			return 1.5
		"occhio":
			var a := p; var k := 0; mg.onda(p, Color(0.7, 0.85, 1.0), 9.0)
			for q in G.nemici.vicini(p, 14.0, e): mg.arco(a, q.pos_centro(), Color(0.75, 0.82, 1.0)); a = q.pos_centro(); q.danno(42.0 * w, "eco", p); k += 1; if k >= 7: break
			return 1.6
		"filo":
			for q in G.nemici.vivi.duplicate(): if is_instance_valid(q) and q != e and not q.morto and q.legato > 0.0: mg.arco(p, q.pos_centro(), Color(1.0, 0.85, 0.45)); q.danno(62.0 * w, "eco", p)
			return 1.3
	return 1.0

static func _schegge(p: Vector3, s: float) -> void:
	Fx.scoppio(G.magia, p, Color(0.7, 0.93, 1.0), 1.3 * s)
	Fx.emetti(G.magia, {"pos": p, "una": true, "n": 44, "vita": 1.1, "m": Fx.mat(3, 2.6), "dim": 0.24 * s, "vel": 4.0 * s, "vel2": 11.0 * s, "grav": Vector3(0, -12, 0), "damp": 1.0, "col": [Color.WHITE, Color(0.62, 0.90, 1.0), Color(0.5, 0.85, 1.0, 0)], "scala": [1.0, 0.8, 0.2]})
	Fx.emetti(G.magia, {"pos": p, "una": true, "n": 8, "vita": 1.4, "m": Fx.mat_fumo(0.3), "dim": 1.8 * s, "vel": 0.8, "vel2": 2.0, "damp": 1.4, "col": [Color(0.85, 0.95, 1.0, 0), Color(0.85, 0.95, 1.0, 0.45), Color(0.85, 0.95, 1.0, 0)], "scala": [0.5, 1.0, 1.6], "anim": true})
