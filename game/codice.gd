extends RefCounted
## Il codice per giocare insieme: dentro c'e' l'indirizzo di chi ospita, scritto con lettere che non si confondono. Nessun server di mezzo.
## Qui stanno anche le due domande che un computer fa per sapere come lo si vede da fuori: al router di casa (UPnP) e a un servizio pubblico (STUN).
const ALFA := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"      # 32 segni, senza I, O, 0 e 1
const PORTA := 47331
const PORTE := 6                                     # se la prima e' occupata si provano le altre
const PORTA_MIA := 47345                              # da dove parte chi entra
const STUN := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478], ["stun1.l.google.com", 19302]]

# ---------- parole e numeri
static func _segni(l: Array) -> String:
	## l: [[numero, quanti bit]…], dal bit piu' alto
	var a := 0; var n := 0; var o := ""
	for q in l:
		for i in range(int(q[1]) - 1, -1, -1):
			a = (a << 1) | ((int(q[0]) >> i) & 1); n += 1
			if n == 5: o += ALFA[a]; a = 0; n = 0
	return o + (ALFA[a << (5 - n)] if n > 0 else "")
static func _numeri(t: String, l: Array) -> Array:
	var b := []; for c in t: var k := ALFA.find(c); for i in range(4, -1, -1): b.append((k >> i) & 1)
	var o := []; var p := 0
	for q in l:
		var v := 0
		for i in int(q): v = (v << 1) | (int(b[p]) if p < b.size() else 0); p += 1
		o.append(v)
	return o
static func ip_n(t: String) -> int:
	var q := t.split("."); if q.size() != 4: return 0
	var v := 0
	for x in q:
		if not x.is_valid_int() or int(x) < 0 or int(x) > 255: return 0
		v = v * 256 + int(x)
	return v
static func n_ip(v: int) -> String: return "%d.%d.%d.%d" % [(v >> 24) & 255, (v >> 16) & 255, (v >> 8) & 255, v & 255]
static func _prova(t: String) -> int: return absi(hash("marea" + t)) & 16383
static func _pulito(t: String) -> String:
	var o := ""; for c in t.to_upper(): if ALFA.contains(c): o += c
	return o
static func _gruppi(t: String, l: Array) -> String:
	var o := PackedStringArray(); var p := 0
	for n in l: o.append(t.substr(p, n)); p += int(n)
	return "-".join(o)

static func scrivi(d: Dictionary) -> String:
	## chi ospita: indirizzo da fuori, indirizzo dentro casa, porta, una parola segreta
	var t := _segni([[ip_n(d.ip), 32], [d.porta, 16], [ip_n(d.get("casa", "")), 32], [int(d.segreto) & 4095, 12], [clampi(int(d.locale) - PORTA, 0, 7), 3], [1 if d.get("aperta", false) else 0, 1]])      # 96 bit: 20 segni
	return _gruppi(t + _segni([[_prova(t), 14]]), [6, 6, 5, 6])
static func scrivi_ritorno(ip: String, porta: int) -> String:
	## chi entra e non ci riesce da solo: il suo indirizzo, da dare a chi ospita
	var t := _segni([[ip_n(ip), 32], [porta, 16]]); return _gruppi(t + _segni([[_prova(t), 14]]), [4, 4, 5])
static func leggi(t: String) -> Dictionary:
	## {} se non e' un codice. "chi": "ospite" (22-23 segni), "ritorno" (13), "indirizzo" (numeri coi punti)
	t = t.strip_edges(); var p := t.split(":")
	if t.count(".") == 3 and ip_n(p[0]) != 0: return {"chi": "indirizzo", "ip": p[0], "porta": int(p[1]) if p.size() > 1 and p[1].is_valid_int() else PORTA, "casa": "", "segreto": -1}
	var s := _pulito(t); var n := s.length()
	if n == 23:
		var c := s.substr(0, 20); if s.substr(20) != _segni([[_prova(c), 14]]): return {}
		var v := _numeri(c, [32, 16, 32, 12, 3, 1]); return {"chi": "ospite", "ip": n_ip(v[0]) if v[0] != 0 else "", "porta": v[1], "casa": n_ip(v[2]) if v[2] != 0 else "", "segreto": v[3], "locale": PORTA + v[4], "aperta": v[5] == 1}
	if n == 13:
		var c := s.substr(0, 10); if s.substr(10) != _segni([[_prova(c), 14]]): return {}
		var v := _numeri(c, [32, 16]); return {"chi": "ritorno", "ip": n_ip(v[0]), "porta": v[1]}
	return {}

# ---------- indirizzi
static func privato(ip: String) -> bool:
	var v := ip_n(ip); var a := (v >> 24) & 255; var b := (v >> 16) & 255
	return v == 0 or a in [10, 127] or (a == 192 and b == 168) or (a == 172 and b >= 16 and b < 32) or (a == 100 and b >= 64 and b < 128) or (a == 169 and b == 254)
static func di_casa() -> String:
	## l'indirizzo di questo computer nella rete di casa
	var m := ""; var voto := -1
	for x in IP.get_local_addresses():
		if x.count(".") != 3 or x.begins_with("127.") or x.begins_with("169.254."): continue
		var k := 3 if x.begins_with("192.168.") else (2 if x.begins_with("10.") else (1 if privato(x) else 0)); if k > voto: voto = k; m = x
	return m

# ---------- come mi vedono da fuori (bloccano: vanno chiamate da un filo a parte)
static func _domanda(id: PackedByteArray) -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]); b.append_array(id); return b
static func _risposta(b: PackedByteArray, id: PackedByteArray) -> Dictionary:
	if b.size() < 20 or b[0] != 1 or b[1] != 1 or b.slice(8, 20) != id: return {}
	var p := 20
	while p + 4 <= b.size():
		var t := b[p] * 256 + b[p + 1]; var n := b[p + 2] * 256 + b[p + 3]; if p + 4 + n > b.size(): return {}
		if t in [0x0020, 0x0001] and n >= 8 and b[p + 5] == 1:
			var po := b[p + 6] * 256 + b[p + 7]; var ip := (b[p + 8] << 24) | (b[p + 9] << 16) | (b[p + 10] << 8) | b[p + 11]
			if t == 0x0020: po ^= 0x2112; ip ^= 0x2112A442
			return {"ip": n_ip(ip), "porta": po}
		p += 4 + n + (4 - n % 4) % 4
	return {}
static func stun(porta: int, dove: Array = STUN, attesa := 1300) -> Dictionary:
	## chiede a due servizi pubblici: se rispondono la stessa porta, chiunque puo' trovarmi li'
	var u := PacketPeerUDP.new(); if u.bind(porta, "*") != OK: return {}
	var v := []; var via := []
	for s in dove:
		var ip: String = s[0] if ip_n(s[0]) != 0 else IP.resolve_hostname(s[0], IP.TYPE_IPV4); if ip == "": continue
		var id := PackedByteArray(); for i in 12: id.append(randi() & 255)
		u.set_dest_address(ip, s[1]); var fine := Time.get_ticks_msec() + attesa; var giro := 0; var r := {}
		while Time.get_ticks_msec() < fine and r.is_empty():
			if giro % 20 == 0: u.put_packet(_domanda(id))
			giro += 1; OS.delay_msec(20)
			while u.get_available_packet_count() > 0 and r.is_empty(): r = _risposta(u.get_packet(), id)
		if not r.is_empty(): v.append(r); via = [ip, s[1]]
		if v.size() >= 2: break
	u.close(); if v.is_empty(): return {}
	return {"ip": v[0].ip, "porta": v[0].porta, "ferma": v.size() < 2 or v[0].porta == v[1].porta, "servizio": via}
static func router(porta: int, apri := true) -> String:
	## chiede al router di far passare chi bussa a quella porta; risponde con l'indirizzo di casa visto da fuori, o "" se non vuole
	var u := UPNP.new(); if u.discover(1800, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS or u.get_gateway() == null or not u.get_gateway().is_valid_gateway(): return ""
	if not apri: u.delete_port_mapping(porta, "UDP"); return ""
	if u.add_port_mapping(porta, porta, "Marea Arcana", "UDP", 21600) != UPNP.UPNP_RESULT_SUCCESS and u.add_port_mapping(porta, porta, "Marea Arcana", "UDP", 0) != UPNP.UPNP_RESULT_SUCCESS: return ""      # sei ore; qualche router accetta solo "per sempre"
	return u.query_external_address()
static func libera() -> int:
	for i in PORTE: var u := PacketPeerUDP.new(); if u.bind(PORTA + i, "*") == OK: u.close(); return PORTA + i
	return 0
static func affacciati() -> Dictionary:
	## tutto quello che serve per ospitare
	var p := libera(); if p == 0: return {}
	var s := stun(p); var r := router(p); var d := {"locale": p, "casa": di_casa(), "ip": s.get("ip", ""), "porta": s.get("porta", p), "ferma": s.get("ferma", true), "servizio": s.get("servizio", []), "aperta": false}
	if r != "" and not privato(r): d.ip = r; d.porta = p; d.aperta = true
	return d
