extends Node
## Giocare insieme. Chi ospita apre la sua partita e da' un codice; gli amici entrano dalla loro. Nessun server: i computer si parlano fra loro.
## Ognuno tiene la propria storia e il proprio salvataggio. Si condividono i corpi, gli incantesimi, i nemici, l'ora del giorno, le parole e i duelli.
const G = preload("res://game/g.gd")
const Amico = preload("res://game/amico.gd")
const Codice = preload("res://game/codice.gd")
const Mago = preload("res://game/mago.gd")
const PROTO := 2                    # cambia quando le versioni non si capiscono piu'
const MASSIMO := 8
const MODI := ["piedi", "acqua", "barca", "scopa", "seduto", "cavallo", "bordo"]
const GESTI := [["Saluta", "saluto"], ["Applaudi", "applaude"], ["Esulta", "esulta"], ["Balla", "balla"], ["Balla meglio", "balla2"], ["Di' di sì", "annuisce"], ["Di' di no", "nega"], ["Siediti per terra", "siede_terra"], ["Inchinati", "inginocchia"]]
const COLORI := [Color(1.0, 0.62, 0.45), Color(0.55, 0.85, 1.0), Color(0.72, 1.0, 0.55), Color(1.0, 0.80, 0.35), Color(0.86, 0.65, 1.0), Color(0.45, 1.0, 0.85), Color(1.0, 0.55, 0.75)]
const FORMA := {"dardo": [TYPE_STRING, TYPE_FLOAT, TYPE_FLOAT, TYPE_VECTOR3, TYPE_VECTOR3, TYPE_BOOL, TYPE_COLOR, TYPE_FLOAT], "onda": [TYPE_VECTOR3, TYPE_COLOR, TYPE_FLOAT], "arco": [TYPE_VECTOR3, TYPE_VECTOR3, TYPE_COLOR], "fulmine": [TYPE_VECTOR3], "vento": [TYPE_VECTOR3, TYPE_VECTOR3], "fili": [TYPE_VECTOR3, TYPE_VECTOR3, TYPE_COLOR], "turbine": [TYPE_VECTOR3, TYPE_VECTOR3, TYPE_FLOAT, TYPE_FLOAT, TYPE_COLOR], "brace": [TYPE_VECTOR3, TYPE_FLOAT, TYPE_FLOAT], "lancia": []}
signal cambiato

var stato := "solo"                 # solo, apro, ospito, entro, dentro
var codice := ""                    # da dare agli amici
var ritorno := ""                   # da ridare a chi ospita, se da soli non ci si trova
var avviso := ""
var _sbagli := 0
var difficile := false              # la rete di casa non lascia entrare nessuno da solo
var amici := {}                     # numero -> {nome, asp, nodo, luogo, visto, colore, posto}
var duello := {}                    # {con, dal}: contro chi e da quando
var ui: CanvasLayer
var rete_vera := false              # nelle prove: usa davvero router e servizi, come a casa
var _peer: ENetMultiplayerPeer
var _segreto := 0
var _dove := {}
var _servizio: Array = []
var _filo: Thread
var _t_stato := 0.0
var _t_branco := 0.0
var _t_ora := 0.0
var _t_vivo := 0.0
var _riflesso := false              # sto rifacendo un gesto altrui: non va rimandato indietro
var _annulla := false
var _uid := 0
var _conta := {}
var _spinte := {}                   # indirizzi a cui aprire la porta, finche' non entrano
var _sfida := {}
var bordo := 0                      # sulla barca di chi sono seduto
var sedia := 0
var scafo_mare: Node3D              # la barca di un amico, se e' piu' vicina della mia: dentro non ci deve entrare acqua
var _verso := 0.0
var _t_mio := 0.0
var _t_sec := 0.0
var sentite: Array = []             # le ultime cose dette: [nome, parole]

static func sveglia() -> void:
	## resta anche quando si torna al menu e si cambia partita
	if G.insieme != null and is_instance_valid(G.insieme): return
	var n: Node = load("res://game/insieme.gd").new(); n.name = "Insieme"; G.insieme = n; G.gioco.get_tree().root.add_child.call_deferred(n)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var mp := multiplayer as SceneMultiplayer; mp.auth_callback = _parola; mp.auth_timeout = 8.0; mp.allow_object_decoding = false
	mp.peer_authenticating.connect(_bussa); multiplayer.peer_connected.connect(_arriva); multiplayer.peer_disconnected.connect(_parte); multiplayer.server_disconnected.connect(func(): _fine.call_deferred("Chi ospitava ha chiuso la partita"))      # mai chiudere mentre si ascolta: Godot non lo perdona
	ui = load("res://game/insieme_ui.gd").new(); add_child(ui)
func _exit_tree() -> void: if _filo and _filo.is_started(): _filo.wait_to_finish()

func vivo() -> bool: return stato in ["ospito", "dentro"]
func ospite() -> bool: return stato == "ospito"
func _luogo() -> int: return 0 if G.gioco == null or not G.gioco.in_gioco or G.mondo == null else hash(G.mondo.nome + ("/scuola" if G.in_scuola() else ""))
func _dillo(t: String) -> void: avviso = t; cambiato.emit()
func _mio_nome() -> String: return _nome_buono(String(G.dati.get("nome", "")) if G.dati else "")
static func _nome_buono(t: String) -> String:
	var o := ""; for c in t.strip_edges(): if c.unicode_at(0) >= 32 and c not in ["[", "]", "<", ">", "{", "}"]: o += c
	return o.substr(0, 18) if o != "" else "Senza nome"

# ---------- collegarsi
func _in_disparte(f: Callable) -> Variant:
	## le domande alla rete aspettano secondi interi: si fanno su un filo a parte, il gioco non si ferma
	if _filo and _filo.is_started(): _filo.wait_to_finish()
	_filo = Thread.new(); _filo.start(f); while _filo.is_alive(): await get_tree().process_frame
	return _filo.wait_to_finish()

func ospita() -> void:
	if stato != "solo": return
	stato = "apro"; _annulla = false; codice = ""; _dillo("Chiedo al router di lasciar passare gli amici…")
	var d: Dictionary = {"locale": Codice.libera(), "casa": "127.0.0.1", "ip": "127.0.0.1", "porta": 0, "ferma": true, "servizio": [], "aperta": true} if G.prova and not rete_vera else await _in_disparte(Codice.affacciati)
	if _annulla: stato = "solo"; cambiato.emit(); return
	if d.is_empty() or int(d.locale) == 0: stato = "solo"; _dillo("Non trovo una porta libera su questo computer"); return
	if d.porta == 0: d.porta = d.locale
	_peer = ENetMultiplayerPeer.new(); if _peer.create_server(d.locale, MASSIMO - 1) != OK: stato = "solo"; _peer = null; _dillo("Non riesco ad aprire la partita: un altro programma usa la stessa porta"); return
	_sbagli = 0; randomize(); _segreto = randi() & 4095; d.segreto = _segreto; _dove = d; _servizio = d.servizio; difficile = not d.aperta and not d.ferma; multiplayer.multiplayer_peer = _peer; stato = "ospito"; codice = Codice.scrivi(d)
	_dillo("" if d.ip != "" else "Senza Internet il codice vale solo per chi è sulla stessa rete di casa")

func entra(t: String) -> void:
	if stato != "solo": return
	var c := Codice.leggi(t)
	if c.is_empty(): _dillo("Questo codice non torna. Controlla di averlo copiato tutto"); return
	if c.chi == "ritorno": _dillo("Questo è un codice di ritorno: va scritto da chi ospita, non da chi entra"); return
	stato = "entro"; _annulla = false; ritorno = ""; _segreto = int(c.segreto); _dillo("Cerco la partita del tuo amico…")
	var io: Dictionary = {} if (G.prova and not rete_vera) or c.chi == "indirizzo" else await _in_disparte(func(): return Codice.stun(Codice.PORTA_MIA))
	var vie := []; var casa: bool = c.casa != "" and (c.ip == "" or c.ip == io.get("ip", "") or Codice.privato(c.ip))
	if casa: vie.append([c.casa, int(c.locale)])
	if c.ip != "" and not (casa and G.prova and not rete_vera): vie.append([c.ip, int(c.porta)])
	if vie.is_empty(): vie.append([c.casa, int(c.locale)])
	for giro in 40:
		for v in vie:
			if _annulla: _chiudi_filo(); return
			if await _tenta(v[0], v[1], 2.5 if casa and v[0] == c.casa else 5.0): return
			if stato != "entro": return
		if giro == 0 and not io.is_empty():
			ritorno = Codice.scrivi_ritorno(io.ip, io.porta); difficile = not io.ferma; _dillo("Da solo non riesco a entrare. Manda al tuo amico il codice qui sotto: lo scriverà lui, e la porta si aprirà")
		elif giro == 0: _dillo("Non trovo la partita. Il codice è di adesso? Chi ospita ha ancora il gioco aperto?")
		if G.prova and not rete_vera and giro > 1: break
	_fine("Non sono riuscito a entrare")

func _tenta(ip: String, porta: int, attesa: float) -> bool:
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(ip, porta, 0, 0, 0, 0 if G.prova and not rete_vera else Codice.PORTA_MIA) != OK and _peer.create_client(ip, porta) != OK: return false
	multiplayer.multiplayer_peer = _peer; var t := 0.0
	while t < attesa and not _annulla and stato == "entro":
		await get_tree().process_frame; t += get_process_delta_time()
		if _peer == null or _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED: break
		if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: attesa = maxf(attesa, 9.0)      # ci siamo trovati: ora le presentazioni
	if stato == "dentro": return true
	if stato == "entro": multiplayer.multiplayer_peer = null; if _peer: _peer.close()
	_peer = null; return false

func aiuta(t: String) -> void:
	## il codice di ritorno di un amico: si bussa alla sua porta, cosi' la nostra resta socchiusa per lui
	var c := Codice.leggi(t); if c.get("chi", "") != "ritorno": _dillo("Questo non è un codice di ritorno. È quello che il tuo amico vede quando non riesce a entrare"); return
	_spinte["%s:%d" % [c.ip, c.porta]] = {"ip": c.ip, "porta": c.porta, "t": 120.0}; _dillo("Porta socchiusa per il tuo amico: può entrare nei prossimi due minuti")

func esci() -> void: _annulla = true; if stato in ["ospito", "dentro", "entro"]: _fine("")
func _chiudi_filo() -> void: stato = "solo"; cambiato.emit()
func _fine(perche: String) -> void:
	if stato == "solo": return
	var era := vivo(); for id in amici.keys(): _togli(id)
	if bordo != 0 and G.pg and G.pg.modo == "bordo": scendi(true)
	bordo = 0; scafo_mare = null; amici.clear(); duello = {}; _sfida = {}; _spinte.clear(); stato = "solo"; codice = ""; ritorno = ""; difficile = false; var p := _peer; _peer = null; multiplayer.multiplayer_peer = null; if p: p.close()
	if era and not _dove.is_empty() and _dove.get("aperta", false) and (rete_vera or not G.prova): var po := int(_dove.locale); _in_disparte(func(): Codice.router(po, false))
	_dove = {}; if G.nemici: G.nemici.via_ombre()
	if G.cielo: G.cielo.fretta_amici = 1.0
	_dillo(perche); if era and perche != "" and G.ui: G.ui.notifica(perche)

# ---------- la parola d'ordine: prima di tutto il resto, versione e segreto
func _bussa(id: int) -> void:
	if id == 1 and stato == "entro": (multiplayer as SceneMultiplayer).send_auth(1, var_to_bytes([PROTO, _segreto, String(G.VERSIONE)]))
func _parola(id: int, b: PackedByteArray) -> void:
	var mp := multiplayer as SceneMultiplayer; var v = bytes_to_var(b) if b.size() < 400 else null
	if stato == "ospito":
		var no := ""; if not v is Array or v.size() != 3 or not v[0] is int or not v[1] is int: no = "codice"
		elif v[0] != PROTO: no = "versione"
		elif _sbagli > 60 or (v[1] != _segreto and not (v[1] == -1 and Codice.privato(_peer.get_peer(id).get_remote_address()))): no = "codice"; _sbagli += 1      # chi tira a indovinare trova chiuso
		elif amici.size() >= MASSIMO - 1: no = "pieno"
		mp.send_auth(id, var_to_bytes([no == "", no])); if no == "": mp.complete_auth(id)
		else: await get_tree().create_timer(0.8).timeout; if vivo() and id in mp.get_authenticating_peers(): mp.disconnect_peer(id)
	elif stato == "entro" and id == 1:
		if v is Array and v.size() == 2 and v[0] is bool and v[0]: mp.complete_auth(1)
		else: _fine.call_deferred({"versione": "Avete due versioni diverse del gioco: riavviatelo tutti e due, si aggiorna da solo", "pieno": "La partita è piena: ci stanno in otto"}.get(v[1] if v is Array and v.size() == 2 else "", "Il codice è scaduto: chiedine uno nuovo a chi ospita"))

func _arriva(id: int) -> void:
	if id == 1 and stato == "entro": stato = "dentro"; ritorno = ""; _dillo(""); if G.ui: G.ui.notifica("Sei nella partita del tuo amico")
	_ciao.rpc_id(id, _mio_nome(), aspetto())
func _parte(id: int) -> void:
	if not amici.has(id): return
	var n: String = amici[id].nome; if duello.get("con", 0) == id: _pari()
	_togli(id); amici.erase(id); if G.nemici: G.nemici.via_ombre(id)
	if G.ui: G.ui.notifica(G.Lingua.gia(G.t("%s ha lasciato la partita") % n))
	cambiato.emit()
func aspetto() -> Dictionary:
	var v := Mago.veste(); return {"stoffa": v.stoffa, "filo": v.filo, "pelle": Mago.pelle(), "magia": Mago.tinta(Color(1.0, 0.86, 0.62)), "bacchetta": Mago.legno(int(G.dati.get("bacchetta", 0))) if G.dati else 0}

## il saluto viaggia sullo stesso canale della parola d'ordine: su un altro potrebbe arrivare prima di lei e andare perso
@rpc("any_peer", "call_remote", "reliable", 0)
func _ciao(n: String, a: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id(); if amici.size() >= MASSIMO: return
	var b := {}; for k in ["stoffa", "filo", "pelle", "magia"]: b[k] = a[k] if a.get(k) is Color else Color(0.2, 0.25, 0.4)
	b["bacchetta"] = clampi(int(a.bacchetta), 0, 8) if a.get("bacchetta") is int else 1; var nuovo := not amici.has(id); n = _nome_buono(n)
	if nuovo: amici[id] = {"nome": n, "asp": b, "nodo": null, "luogo": 0, "visto": 0, "colore": COLORI[(id - 1) % COLORI.size()] if id > 1 else COLORI[1], "posto": Vector3.INF, "fretta": 1.0, "vita": 1.0, "bordo": 0, "sedia": 0}
	else: _togli(id); amici[id].nome = n; amici[id].asp = b
	if nuovo:
		if G.dati != null: G.dati["amici_visti"] = int(G.dati.get("amici_visti", 0)) + 1
		if G.ui: G.ui.notifica(G.Lingua.gia(G.t("%s è qui") % n)); G.suono.fai("s_campana", -10, 1.4)
	for k in _spinte.keys(): _spinte.erase(k)
	cambiato.emit()
@rpc("any_peer", "call_remote", "reliable", 0)
func _chi_sei() -> void: _ciao.rpc_id(multiplayer.get_remote_sender_id(), _mio_nome(), aspetto())
func mi_vesto() -> void: if vivo() and not amici.is_empty(): _ciao.rpc(_mio_nome(), aspetto())

# ---------- dove sono
func _process(dt: float) -> void:
	if stato == "solo": return
	if ospite() and _peer and _peer.host:
		_t_vivo -= dt
		if _t_vivo <= 0.0:
			_t_vivo = 0.4; for k in _spinte.keys(): var s: Dictionary = _spinte[k]; s.t -= 0.4; _peer.host.socket_send(s.ip, s.porta, PackedByteArray([77])); if s.t <= 0.0: _spinte.erase(k)
			_t_mio += 0.4; if _t_mio > 12.0 and _servizio.size() == 2: _t_mio = 0.0; _peer.host.socket_send(_servizio[0], _servizio[1], PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]))      # tiene aperta la strada nel router
	if not vivo(): return
	_t_sec += dt; if _t_sec >= 1.0:
		_t_sec = 0.0; _conta.clear(); for id in multiplayer.get_peers(): if not amici.has(id) and amici.size() < MASSIMO: _chi_sei.rpc_id(id)
	if amici.is_empty(): return
	var qui := _luogo(); _t_stato -= dt; _t_branco -= dt; _t_ora -= dt
	if _t_stato <= 0.0: _t_stato = 0.066; _manda(qui)
	if _t_branco <= 0.0 and qui != 0: _t_branco = 0.1; _manda_branco(qui)
	if ospite() and _t_ora <= 0.0 and qui != 0: _t_ora = 2.0; _ora_di.rpc(G.cielo.ora, G.cielo.tempesta_mira)
	var fr := 1.0
	for id in amici:
		var a: Dictionary = amici[id]; var si: bool = qui != 0 and a.luogo == qui and int(Engine.get_process_frames() * 41.6667) - int(a.visto) < 6000
		if si and not is_instance_valid(a.nodo): _metti(id)
		elif not si and is_instance_valid(a.nodo): _togli(id)
		if int(Engine.get_process_frames() * 41.6667) - int(a.visto) < 6000: fr = maxf(fr, a.fretta)
	if qui != 0: G.cielo.fretta_amici = fr if ospite() else 1.0
	_a_bordo(qui)
	_duella()

func _metti(id: int) -> void:
	var a: Dictionary = amici[id]; var n := Amico.new(); n.id = id; n.nome = a.nome; n.asp = a.asp; n.name = "amico%d" % id; G.gioco.add_child(n); n.global_position = a.posto if a.posto != Vector3.INF else Vector3.ZERO; a.nodo = n; if a.has("ultimo"): n.ricevi(a.ultimo)
func _togli(id: int) -> void:
	var n = amici[id].nodo; if is_instance_valid(n): n.queue_free()
	amici[id].nodo = null

func _manda(qui: int) -> void:
	var pg = G.pg; if qui == 0 or pg == null: _sono.rpc(0, int(Engine.get_process_frames() * 41.6667), Vector3.ZERO, 0.0, 0.0, 0, Vector3.ZERO, 0, 1.0, 0, 0); return
	var m: int = 5 if pg.sella else maxi(MODI.find(pg.modo), 0); var p: Vector3 = pg.global_position; var y: float = pg.yaw; var v: Vector3 = pg.get_real_velocity() if m in [0, 1, 3, 5] else Vector3.ZERO
	if m == 2: p = G.barca.global_position; y = G.barca.rotta; v = G.barca.avanti() * G.barca.vel
	var s := (1 if pg.is_on_floor() or m != 0 else 0) | (2 if G.magia.luce_on else 0) | (4 if G.magia.scudo_attivo() else 0) | (8 if pg.immerso else 0) | (32 if pg.taglia < 0.8 else 0); _sono.rpc(qui, int(Engine.get_process_frames() * 41.6667), p, wrapf(y, -PI, PI), pg.pitch, m, v, s, clampf(pg.vita / maxf(pg.vita_max, 1.0), 0.0, 1.0) if G.cielo.fretta < 1.05 else -G.cielo.fretta, bordo, sedia)

@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _sono(l: int, t: int, p: Vector3, y: float, b: float, m: int, v: Vector3, s: int, vi: float, di: int, se: int) -> void:
	var id := multiplayer.get_remote_sender_id(); if not amici.has(id) or not p.is_finite() or not v.is_finite() or not is_finite(y) or not is_finite(b) or not is_finite(vi): return
	var a: Dictionary = amici[id]; a.luogo = l; a.visto = int(Engine.get_process_frames() * 41.6667); a.posto = p.clamp(Vector3.ONE * -9000.0, Vector3.ONE * 9000.0); a.fretta = clampf(-vi, 1.0, 60.0) if vi < 0.0 else 1.0; a.vita = clampf(vi, 0.0, 1.0) if vi >= 0.0 else a.vita
	a.bordo = di if m == 6 else 0; a.sedia = clampi(se, 0, Amico.POSTI.size() - 1); a.ultimo = [t, a.posto, y, b, clampi(m, 0, 6), v.limit_length(80.0), s]; if is_instance_valid(a.nodo): a.nodo.ricevi(a.ultimo)

@rpc("authority", "call_remote", "unreliable", 0)
func _ora_di(o: float, te: float) -> void:
	## l'ora e il tempo sono quelli di chi ospita
	if _luogo() == 0 or not is_finite(o) or not is_finite(te) or (G.regia and G.regia.attiva) or not G.cielo.scorre: return
	o = fposmod(o, 24.0); var d := wrapf(o - G.cielo.ora, -12.0, 12.0)
	if absf(d) > 0.03: G.cielo.ora = fposmod(G.cielo.ora + (d if absf(d) > 0.6 else d * 0.35), 24.0); G.cielo._agg = 0.0
	if G.mondo.nome != "arcipelago": G.cielo.tempesta_mira = clampf(te, 0.0, 1.0)

# ---------- incantesimi: ognuno li vede partire da chi li lancia
func eco(cosa: String, dati: Array) -> void:
	if _riflesso or amici.is_empty() or not vivo(): return
	var l := _luogo(); for id in amici: if amici[id].luogo == l and l != 0: _eco.rpc_id(id, l, cosa, dati)
@rpc("any_peer", "call_remote", "reliable", 2)
func _eco(l: int, cosa: String, d: Array) -> void:
	var id := multiplayer.get_remote_sender_id(); if l != _luogo() or l == 0 or not amici.has(id) or not _buoni(id, cosa, d): return
	var a: Dictionary = amici[id]; var n = a.nodo; _riflesso = true; var M: Node3D = G.magia
	match cosa:
		"lancia": if is_instance_valid(n): n.lancia()
		"dardo":
			var contro: bool = d[5]; var c: Dictionary = M._dardo(d[0], clampf(d[1], 1.0, 80.0), clampf(d[2], 0.0, 60.0), d[3], (d[4] as Vector3).normalized(), false, d[6], clampf(d[7], 0.2, 3.0))
			if not contro: c["amico"] = id; c.mio = duello.get("con", 0) != id or not in_duello(); c.danno = float(c.danno) * 0.55; G.suono.qui({"ignis": "s_ignis", "gelum": "s_gelum", "lux": "s_lux"}.get(d[0], "s_vis_lancio"), d[3], -4, 1.0, 14.0)
		"onda": M.onda(d[0], d[1], clampf(d[2], 0.5, 40.0))
		"arco": M.arco(d[0], d[1], d[2])
		"fulmine": M.fulmine(d[0])
		"vento": M._vento_fx(d[0], (d[1] as Vector3).normalized()); G.suono.qui("s_ventus", d[0], -3, 1.0, 14.0)
		"fili": M._fili(d[0], d[1], d[2])
		"turbine": M.turbine(d[0], (d[1] as Vector3).limit_length(12.0), clampf(d[2], 0.2, 8.0), clampf(d[3], 0.5, 5.0), d[4]); M.turbini.back()["finto"] = true
		"brace": M.brace(d[0], clampf(d[1], 0.5, 5.0), clampf(d[2], 0.2, 8.0)); M.braci.back()["finto"] = true
	_riflesso = false
func _buoni(id: int, cosa: String, d: Array) -> bool:
	## arriva da un altro computer: si controlla tutto prima di usarlo
	if not FORMA.has(cosa): return false
	_conta[id] = int(_conta.get(id, 0)) + 1; if _conta[id] > 90: return false
	var f: Array = FORMA[cosa]; if d.size() != f.size(): return false
	for i in f.size():
		if typeof(d[i]) != f[i]: return false
		if f[i] == TYPE_VECTOR3 and not (d[i] as Vector3).is_finite() or f[i] == TYPE_FLOAT and not is_finite(d[i]): return false
	if cosa == "dardo" and (not d[0] in ["ignis", "gelum", "lux", "vis", "scintilla"] or (d[4] as Vector3).length() < 0.5): return false
	return true
func tocca(p: Vector3) -> bool: var n = amici.get(duello.get("con", 0), {}).get("nodo"); return in_duello() and is_instance_valid(n) and n.centro().distance_to(p) < 0.95
func rimanda(p: Vector3) -> Vector3: var n = amici.get(duello.get("con", 0), {}).get("nodo"); return (n.centro() - p).normalized() if is_instance_valid(n) else G.pg.guarda()
func io_lancio(verso: Vector3, r: float, md: float, danno: float) -> void:
	## i colpi che non volano (il fulmine, la raffica): in duello si guarda se l'avversario era li'
	if not in_duello(): return
	var n = amici.get(duello.con, {}).get("nodo"); if not is_instance_valid(n): return
	var o: Vector3 = G.pg.cam.global_position; var v: Vector3 = n.centro() - o; if v.length() < md and v.normalized().dot(verso) > r: _subisci.rpc_id(duello.con, danno * 0.55, G.pg.global_position)
@rpc("any_peer", "call_remote", "reliable", 2)
func _subisci(q: float, da: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id(); if not is_finite(q) or not da.is_finite() or _luogo() == 0 or not amici.has(id): return
	if q < 0.0: G.pg.colpisci(clampf(-q, 0.0, 40.0), da)              # un nemico suo mi ha morso
	elif in_duello() and duello.con == id: G.pg.colpisci(clampf(q, 0.0, 45.0), da)

# ---------- nemici: chi li ha svegliati li muove, gli altri li vedono e possono colpirli
func numero() -> int: _uid += 1; return _uid
func _manda_branco(qui: int) -> void:
	var l := []; var vic := []
	for id in amici: if amici[id].luogo == qui: vic.append(id)
	if vic.is_empty(): return
	for e in G.nemici.vivi:
		if G.nemici.di_chi(e) != 0 or e.morto: continue
		if not vic.any(func(id): return (amici[id].posto as Vector3).distance_to(e.global_position) < 150.0): continue
		l.append(e.ritratto()); if l.size() >= 14: break
	for id in vic: _branco.rpc_id(id, qui, l)
@rpc("any_peer", "call_remote", "unreliable_ordered", 3)
func _branco(l: int, lista: Array) -> void:
	var id := multiplayer.get_remote_sender_id(); if l != _luogo() or l == 0 or not amici.has(id) or lista.size() > 14: return
	for q in lista: if q is Array: G.nemici.ombra(id, q)
func al_padrone(e: Node3D, cosa: String, d: Array) -> void: if amici.has(e.padrone): _al_padrone.rpc_id(e.padrone, e.uid, cosa, d)
@rpc("any_peer", "call_remote", "reliable", 2)
func _al_padrone(uid: int, cosa: String, d: Array) -> void:
	var id := multiplayer.get_remote_sender_id(); if not amici.has(id) or G.nemici == null: return
	for e in G.nemici.vivi: if G.nemici.di_chi(e) == 0 and e.uid == uid and not e.morto: e.aiutato(id, cosa, d); return
func morto(e: Node3D, chi: int) -> void: if vivo() and not amici.is_empty(): _morto.rpc(e.uid, chi)
@rpc("any_peer", "call_remote", "reliable", 2)
func _morto(uid: int, chi: int) -> void:
	var id := multiplayer.get_remote_sender_id(); if amici.has(id) and G.nemici: G.nemici.ombra_cade(id, uid, chi == multiplayer.get_unique_id())
func morso(id: int, q: float, da: Vector3) -> void: if amici.has(id): _subisci.rpc_id(id, -q, da)
func preda(p: Vector3) -> int:
	## chi e' piu' vicino a un nemico: 0 sono io, altrimenti l'amico
	if amici.is_empty(): return 0
	var qui := _luogo(); var d: float = G.pg.global_position.distance_to(p) - 1.5; var o := 0
	if G.pg.vita <= 0.0 or G.pg.fermo: d = 1e9
	for id in amici: var a: Dictionary = amici[id]; if a.luogo == qui and is_instance_valid(a.nodo) and a.vita > 0.01 and a.nodo.modo in [0, 5]: var x: float = a.nodo.global_position.distance_to(p); if x < d: d = x; o = id
	return o

# ---------- parole, gesti, raggiungersi
func di(t: String) -> void:
	t = t.strip_edges().substr(0, 160); if t == "" or not vivo(): return
	_dice.rpc(t); ui.riga(_mio_nome(), t, Color(1.0, 0.93, 0.78))
@rpc("any_peer", "call_remote", "reliable", 1)
func _dice(t: String) -> void:
	var id := multiplayer.get_remote_sender_id(); if not amici.has(id): return
	_conta[id] = int(_conta.get(id, 0)) + 8; if _conta[id] > 90: return
	var o := ""; for c in t.substr(0, 160): o += c if c.unicode_at(0) >= 32 else " "
	var a: Dictionary = amici[id]; ui.riga(a.nome, o, a.colore); sentite.append([a.nome, o]); if sentite.size() > 60: sentite.pop_front()
	if is_instance_valid(a.nodo): a.nodo.dice(o)
	if G.suono: G.suono.fai("s_clic", -8, 1.3)
func gesto(n: int) -> void: if vivo(): _gesto.rpc(n); ui.riga("", G.t(GESTI[n][0]), Color(1, 1, 1, 0.6))
@rpc("any_peer", "call_remote", "reliable", 1)
func _gesto(n: int) -> void:
	var id := multiplayer.get_remote_sender_id(); if amici.has(id) and n >= 0 and n < GESTI.size() and is_instance_valid(amici[id].nodo): amici[id].nodo.gesto(GESTI[n][1])
func raggiungi(id: int) -> void:
	if not puo_raggiungere(id): return
	var p: Vector3 = amici[id].posto; var nave := _nave(id); G.ui.chiudi(); await G.ui.dissolvi(1.0, 0.35)
	if G.pg.sella: G.pg.smonta()
	if G.pg.modo == "scopa": G.pg.scendi_scopa()
	G.pg.alzati()
	if nave != 0 and posto_libero(nave) >= 0: G.gioco._posa(p, G.pg.yaw); sali(nave); await G.ui.dissolvi(0.0, 0.5); return
	for i in 16:
		var a := i * 2.4; var q := p + Vector3(cos(a), 0, sin(a)) * (1.8 + i * 0.25); q.y = maxf(G.alt(q.x, q.z), p.y) + 0.3
		if G.alt(q.x, q.z) > -0.3 and _libero(q): p = q; break
	var v: Vector3 = amici[id].posto - p; G.gioco._posa(p, atan2(-v.x, -v.z)); await G.ui.dissolvi(0.0, 0.5)
func _libero(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); q.collision_mask = 1; q.shape = CapsuleShape3D.new(); q.shape.radius = 0.36; q.shape.height = 1.7; q.transform.origin = p + Vector3(0, 1.05, 0); q.exclude = [G.pg.get_rid()]; return G.pg.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func puo_raggiungere(id: int) -> bool: return amici.has(id) and G.pg.modo in ["piedi", "acqua", "seduto", "scopa"] and amici[id].luogo == _luogo() and not G.in_scuola() and amici[id].posto != Vector3.INF and (amici[id].get("ultimo", [0, 0, 0, 0, 0])[4] in [0, 4, 5] or (_nave(id) != 0 and posto_libero(_nave(id)) >= 0)) and not (G.regia and G.regia.attiva) and G.ui.dial.is_empty() and G.lavori != null and G.lavori.cor.is_empty()

# ---------- nella stessa barca
func scafo(di: int) -> Node3D:
	## la barca di qualcuno: la mia, o quella che vedo sotto di lui
	if di == multiplayer.get_unique_id(): return G.barca if G.pg != null and G.pg.modo == "barca" else null
	var n = amici.get(di, {}).get("nodo"); return n.barca if is_instance_valid(n) and n.modo == 2 and is_instance_valid(n.barca) else null
func sedile(chi: int) -> Variant:
	## dove sta seduto un passeggero, nel mondo (0: io). Niente se la barca non c'e'
	var di: int = bordo if chi == 0 else int(amici.get(chi, {}).get("bordo", 0)); if di == 0: return null
	var b := scafo(di); return null if b == null else b.global_transform * Transform3D(Basis(), Amico.POSTI[sedia if chi == 0 else int(amici[chi].sedia)])
func posto_libero(di: int) -> int:
	for k in Amico.POSTI.size(): if not amici.values().any(func(x): return int(x.bordo) == di and int(x.sedia) == k): return k
	return -1
func _nave(id: int) -> int:
	## chi porta la barca su cui sta questo amico: lui, o quello che lo porta
	var m: int = amici.get(id, {}).get("ultimo", [0, 0, 0, 0, 0])[4]; if m == 2: return id
	return int(amici[id].bordo) if m == 6 and scafo(int(amici[id].bordo)) != null and int(amici[id].bordo) != multiplayer.get_unique_id() else 0
func invito() -> Dictionary:
	## la barca di un amico a portata di mano
	if not G.pg.modo in ["piedi", "acqua"] or G.pg.sella or in_duello(): return {}
	var o: Vector3 = G.pg.cam.global_position; var m := 0; var md := 6.0
	for id in amici:
		var b := scafo(id); if b == null: continue
		var v := b.global_position + Vector3(0, 0.6, 0) - o; var d := Vector2(v.x, v.z).length(); if d < md and v.normalized().dot(G.pg.guarda()) > 0.3 and posto_libero(id) >= 0: md = d; m = id
	return {} if m == 0 else {"id": "bordo", "t": G.Lingua.gia(G.t("Sali in barca con %s") % amici[m].nome), "f": sali.bind(m)}
func sali(di: int) -> void:
	var k := posto_libero(di); var b := scafo(di); if k < 0 or b == null: return
	bordo = di; sedia = k; G.pg.smonta(); if G.pg.immerso: G.pg._emergi()
	G.pg.modo = "bordo"; _verso = _imbardata(b); G.suono.fai("s_cigolio", -4); G.pg.yaw = _verso + PI; G.ui.suggerisci("Ventus soffia nella vela · {usa} scendi", 6.0)
func scendi(persa := false) -> void:
	## a riva se c'e', se no in acqua. Se la barca e' sparita in mare aperto si torna dov'era la terra
	var b := scafo(bordo); bordo = 0; if G.pg.modo != "bordo": return
	var y: float = G.pg.yaw; var ferma: Vector3 = G.pg.sicuro; var p: Vector3 = G.barca.riva(b.global_transform if b else Transform3D(Basis(), G.pg.global_position)); G.pg.modo = "piedi"
	if persa and p.y < 0.0 and ferma != Vector3.INF: G.gioco._posa(ferma, y); G.ui.notifica("La barca non c'è più: sei tornato a riva")
	else: G.pg.teletrasporta(p, y); G.pg.sicuro = ferma; G.pg._cam_y = p.y + 1.6
func _imbardata(b: Node3D) -> float: var a := b.global_basis.z; return atan2(a.x, a.z)
func verso() -> float: return _verso
func gira() -> float:
	## di quanto ha virato la barca dall'ultima volta: chi e' seduto gira con lei
	var b := scafo(bordo); if b == null: return 0.0
	var y := _imbardata(b); var d := wrapf(y - _verso, -PI, PI); _verso = y; return d
func _a_bordo(qui: int) -> void:
	if bordo != 0 and G.pg != null:
		if G.pg.modo != "bordo": bordo = 0
		elif scafo(bordo) == null: scendi(true)
		elif amici.keys().any(func(x): return int(amici[x].bordo) == bordo and int(amici[x].sedia) == sedia and x < multiplayer.get_unique_id()):
			var k := posto_libero(bordo); if k >= 0: sedia = k
			else: scendi()
	# l'acqua non entra nella barca piu' vicina
	scafo_mare = null; if qui == 0 or G.pg == null or G.in_scuola(): return
	var o: Vector3 = G.pg.cam.global_position; var md := o.distance_to(G.barca.global_position) if G.barca.pronta else 1e9
	for id in amici: var b := scafo(id); if b != null and b.global_position.distance_to(o) < md: md = b.global_position.distance_to(o); scafo_mare = b
	if scafo_mare: G.mare.mat.set_shader_parameter("barca", scafo_mare.global_transform.affine_inverse()); G.mare.mat.set_shader_parameter("barca_on", 1.0)
func soffia() -> void: if amici.has(bordo): _soffio.rpc_id(bordo)
@rpc("any_peer", "call_remote", "reliable", 2)
func _soffio() -> void:
	var id := multiplayer.get_remote_sender_id(); if amici.has(id) and int(amici[id].bordo) == multiplayer.get_unique_id() and G.pg != null and G.pg.modo == "barca": G.barca.raffica(); G.suono.fai("s_ventus", -4)

# ---------- duelli fra amici
func in_duello() -> bool: return not duello.is_empty() and int(Engine.get_process_frames() * 41.6667) >= int(duello.dal)
func sfida() -> void:
	## chi ho davanti
	if not duello.is_empty(): return
	var o: Vector3 = G.pg.cam.global_position; var m := 0; var k := 0.7
	for id in amici: var n = amici[id].nodo; if is_instance_valid(n) and amici[id].luogo == _luogo(): var v: Vector3 = n.centro() - o; if v.length() < 25.0 and v.normalized().dot(G.pg.guarda()) > k: k = v.normalized().dot(G.pg.guarda()); m = id
	if m == 0: G.ui.suggerisci("Per sfidare qualcuno mettiti davanti a lui", 3.0); return
	_sfida = {"a": m, "t": int(Engine.get_process_frames() * 41.6667)}; _duello.rpc_id(m, "sfida"); G.ui.notifica(G.Lingua.gia(G.t("Hai sfidato %s") % amici[m].nome))
func accetta() -> void:
	var id := int(_sfida.get("da", 0)); if not amici.has(id) or not duello.is_empty(): return
	_duello.rpc_id(id, "accetta"); _comincia(id)
@rpc("any_peer", "call_remote", "reliable", 1)
func _duello(cosa: String) -> void:
	var id := multiplayer.get_remote_sender_id(); if not amici.has(id) or _luogo() == 0: return
	var n: String = amici[id].nome
	match cosa:
		"sfida": if duello.is_empty(): _sfida = {"da": id, "t": int(Engine.get_process_frames() * 41.6667)}; ui.chiede(n)
		"accetta": if int(_sfida.get("a", 0)) == id and duello.is_empty(): _comincia(id)
		"perso":
			var con := int(duello.get("con", 0))
			if con == id: duello = {}; G.pg.vita = G.pg.vita_max; G.dati["duelli_amici"] = int(G.dati.get("duelli_amici", 0)) + 1; G.ui.titolo("Hai vinto", G.Lingua.gia(G.t("%s si inchina. Quasi volentieri.") % n)); G.suono.fai("s_stella", -2, 0.9); G.suono.fai("s_campana", -8, 1.5)
		"pari": if int(duello.get("con", 0)) == id: _pari(false)
func _comincia(id: int) -> void:
	_sfida = {}; duello = {"con": id, "dal": int(Engine.get_process_frames() * 41.6667) + 3400}; G.pg.vita = G.pg.vita_max; G.pg.mana = G.pg.mana_max; ui.chiede(""); ui.conto(amici[id].nome)
func perso() -> void:
	## la vita e' finita, ma e' un gioco: si torna in piedi, con un inchino
	var id := int(duello.get("con", 0)); duello = {}; if not amici.has(id): return
	_duello.rpc_id(id, "perso"); G.pg.vita = G.pg.vita_max; G.pg.intoccabile = 2.0; G.ui.titolo("Stavolta no", G.Lingua.gia(G.t("%s ha avuto la meglio. Si può sempre chiedere la rivincita.") % amici[id].nome))
func _pari(dillo := true) -> void:
	var id := int(duello.get("con", 0)); duello = {}; if dillo and amici.has(id): _duello.rpc_id(id, "pari")
	if G.ui: G.ui.notifica("Il duello è finito senza un vincitore")
func _duella() -> void:
	if not _sfida.is_empty() and int(Engine.get_process_frames() * 41.6667) - int(_sfida.t) > 14000: _sfida = {}; ui.chiede("")
	if duello.is_empty(): return
	var a: Dictionary = amici.get(duello.con, {}); if a.is_empty() or a.luogo != _luogo() or (a.posto as Vector3).distance_to(G.pg.global_position) > 90.0: _pari()

# ---------- per la bussola, per la carta, per il rapporto
func rapporto() -> String:
	if not vivo(): return "da solo" + (" (%s)" % avviso if avviso != "" else "")
	var o := "%s, amici %d, router %s, rete %s" % [stato, amici.size(), "aperto" if _dove.get("aperta", false) else "no", "difficile" if difficile else "normale"]
	if _peer and _peer.host: for p in _peer.host.get_peers(): o += ", %d ms" % int(p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	return o
func segnali() -> Array:
	var o := []; var qui := _luogo(); for id in amici: var a: Dictionary = amici[id]; if a.luogo == qui and qui != 0 and a.posto != Vector3.INF: o.append({"id": id, "nome": a.nome, "p": a.nodo.global_position if is_instance_valid(a.nodo) else a.posto, "c": a.colore})
	return o
