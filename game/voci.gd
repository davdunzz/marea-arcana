extends Node
## Le voci recitate. Ogni battuta ha la sua registrazione, che si trova da chi parla e dalle parole italiane.
## assets/voci/<lingua>.json: "chi" dice che voce ha una persona, "b" dove sta ogni battuta: [inizio, byte, secondi, labbra].
## Le registrazioni sono in fila negli archivi assets/voci/<lingua>/<voce>.bin (ogg). Una voce alla volta: chi comincia zittisce chi parlava.
const G = preload("res://game/g.gd")
const Persone = preload("res://game/persone.gd")
const D := "res://assets/voci/"
const RITMO := 20.0                # quante volte al secondo cambia la bocca
const BOCCHE := "aeioumfn"         # le forme della bocca: tre forze per ciascuna, dalla lettera A in poi
const RIMBOMBO := {"scale": [0.72, 0.20], "cripta": [0.85, 0.30], "muto": [0.9, 0.34], "duelli": [0.6, 0.14], "biblioteca": [0.6, 0.12], "mensa": [0.7, 0.16], "studio": [0.35, 0.07], "comune": [0.35, 0.06], "pozioni": [0.45, 0.10]}
var _ind := {}
var _piatti: Array[AudioStreamPlayer] = []
var _spazio: Array[AudioStreamPlayer3D] = []
var _j := 0
var _ora := {}                     # la battuta in corso: {p, lab, dur, t, nodo, tipo}
var giu := 0.0                     # quanto si abbassano musica e ambiente mentre qualcuno parla
static var raccolta := false       # nelle prove: si prende nota di chi dice che cosa
static var sentite := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE; raccolta = G.prova and OS.has_environment("VOCI_NOTA")
	for n in ["Voci", "Voci in sala", "Voci oltre la porta"]:
		if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	var pt := AudioServer.get_bus_index("Voci oltre la porta"); AudioServer.set_bus_send(pt, "Voci")
	if AudioServer.get_bus_effect_count(pt) == 0: var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 950.0; lp.resonance = 0.35; AudioServer.add_bus_effect(pt, lp); var rv := AudioEffectReverb.new(); rv.room_size = 0.35; rv.wet = 0.12; AudioServer.add_bus_effect(pt, rv)
	var s := AudioServer.get_bus_index("Voci in sala"); AudioServer.set_bus_send(s, "Voci")
	if AudioServer.get_bus_effect_count(s) == 0: var r := AudioEffectReverb.new(); r.hipass = 0.25; r.damping = 0.55; r.predelay_msec = 40; r.wet = 0.1; r.dry = 1.0; AudioServer.add_bus_effect(s, r)
	for i in 2:
		var p := AudioStreamPlayer.new(); p.bus = "Voci"; add_child(p); _piatti.append(p)
		var q := AudioStreamPlayer3D.new(); q.bus = "Voci"; q.max_distance = 60; q.max_db = 3.0; q.attenuation_filter_cutoff_hz = 20500; q.panning_strength = 0.6; add_child(q); _spazio.append(q)
	_indice()

func _lingua() -> String: return "en" if G.Lingua.en and FileAccess.file_exists(D + "en.json") else "it"      # senza voci inglesi: voci italiane e scritte inglesi, come al cinema
func _indice() -> Dictionary:
	var l := _lingua()
	if not _ind.has(l): var j = JSON.parse_string(FileAccess.get_file_as_string(D + l + ".json")) if FileAccess.file_exists(D + l + ".json") else null; _ind[l] = j if j is Dictionary else {"chi": {}, "b": {}}
	return _ind[l]

static func piano(t: String) -> String:
	## la battuta come sta nell'indice: il nome del mago e quello dell'isola cambiano da partita a partita
	for k in [["nome", "@"], ["nome_isola", "#"]]: var n := String(G.dati.get(k[0], "")); if n.length() > 1: t = t.replace(n, k[1])
	return t
static func chiave(voce: String, t: String) -> String: return (voce + "|" + t).md5_text().left(12)

func voce_di(chi: String, n: Node3D = null) -> String:
	if chi == "Tu" or chi.begins_with("Giorno ") or chi in ["Messaggio", "Avviso"]: return ["tu_m", "tu_f", ""][clampi(int(G.opz.get("tu", 0)), 0, 2)]
	var m: Dictionary = _indice().chi
	if n and "modello" in n and (chi == "" or chi == n.nome): var q := Persone.trova(n.id, n.modello); var p := "p:" + String(Persone.dati()[q].get("come", q) if q != "" else ""); if m.has(p): return m[p]
	return String(m.get(chi, ""))

func _cerca(chi: String, t: String, n: Node3D) -> Array:
	var v := voce_di(chi, n); return [] if v == "" else [v] + (_indice().b.get(chiave(v, piano(t)), []) as Array)

func quanto(chi: String, t: String, n: Node3D = null) -> float: var b := _cerca(chi, t, n); return b[3] if b.size() > 3 else 0.0
func parla() -> bool: return not _ora.is_empty()
func resta() -> float: return 0.0 if _ora.is_empty() else maxf(float(_ora.dur) - float(_ora.t), 0.0)

func di(chi: String, t: String, n: Node3D = null, tipo := "dialogo") -> float:
	## la recita, e dice quanti secondi dura. Zero: per questa battuta non c'e' registrazione
	if raccolta: segna(chi, t, n, tipo)
	if t.to_lower().trim_prefix("…").begins_with("toc"): for k in 3: get_tree().create_timer(0.10 + k * (0.24 if chi == "Tu" else 0.55), false).timeout.connect(func(): G.suono.fai("p_legno%d" % (1 + k), 2.0 if chi == "Tu" else 4.0, 0.66 if chi == "Tu" else 0.42))      # chi bussa non ha voce: si sentono i colpi
	if G.prova and not raccolta: return 0.0
	var b := _cerca(chi, t, n); zitte()
	if b.size() < 4 or raccolta or float(G.opz.get("v_voc", 1.0)) <= 0.001: return 0.0
	var f := FileAccess.open(D + _lingua() + "/" + b[0] + ".bin", FileAccess.READ); if f == null: return 0.0
	f.seek(int(b[1])); var s := AudioStreamOggVorbis.load_from_buffer(f.get_buffer(int(b[2]))); if s == null: return 0.0
	_j = 1 - _j; var bus := _sala(tipo); var p: Node
	if n and is_instance_valid(n) and n.is_inside_tree():
		var q := _spazio[_j]; q.stream = s; q.bus = bus; q.volume_db = 3.0 if tipo != "porta" else 9.0; q.unit_size = 60.0 if tipo == "canto" else 5.0; q.max_distance = 500.0 if tipo == "canto" else 60.0; q.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE if tipo in ["fumetto", "canto", "porta"] else AudioStreamPlayer3D.ATTENUATION_DISABLED; q.global_position = _bocca(n); q.play(); p = q
	else: var q := _piatti[_j]; q.stream = s; q.bus = bus; q.volume_db = 0.0; q.play(); p = q
	_ora = {"p": p, "lab": b[4] if b.size() > 4 else "", "dur": float(b[3]), "t": 0.0, "nodo": n, "tipo": tipo}; return float(b[3])

func _sala(tipo: String) -> String:
	## nelle sale della scuola la voce torna indietro dalle pietre. Il diario no: parla dentro la testa
	if tipo == "porta": return "Voci oltre la porta"
	if tipo == "diario" or not G.in_scuola() or not RIMBOMBO.has(G.scuola.dentro): return "Voci"
	var r: AudioEffectReverb = AudioServer.get_bus_effect(AudioServer.get_bus_index("Voci in sala"), 0); var q: Array = RIMBOMBO[G.scuola.dentro]
	if r.room_size != q[0]: r.room_size = q[0]; r.wet = q[1]
	return "Voci in sala"

func _bocca(n: Node3D) -> Vector3: return n.global_position + Vector3(0, 1.55 * (float(n.scala) if "scala" in n else 1.0), 0)

func zitte() -> void:
	## chi parlava smette, senza schiocco
	if _ora.is_empty(): return
	var p: Node = _ora.p; _ora = {}
	if p.playing: var tw := create_tween(); tw.tween_property(p, "volume_db", -40.0, 0.07); tw.tween_callback(p.stop)

func _exit_tree() -> void: if raccolta: scrivi("%s/%d.json" % [OS.get_environment("VOCI_NOTA"), OS.get_process_id()])

func _process(dt: float) -> void:
	if raccolta and G.dati.get("nome", "") == "Prova": G.dati.nome = "Xaverio"
	giu = move_toward(giu, 1.0 if not _ora.is_empty() and _ora.tipo not in ["fumetto", "porta"] else 0.0, dt * (4.0 if not _ora.is_empty() else 1.2))
	if _ora.is_empty(): return
	_ora.t += dt; var p: Node = _ora.p; var t: float = _ora.t; if p.playing: t = p.get_playback_position() + AudioServer.get_time_since_last_mix(); _ora.t = lerpf(_ora.t, t, 0.2)
	var n = _ora.nodo
	if n and is_instance_valid(n):
		if p is AudioStreamPlayer3D: p.global_position = _bocca(n)
		if "parla_t" in n: n.parla_t = maxf(n.parla_t, 0.25)
		var v = n.volto if "volto" in n else (n.get_meta("volto") if n.has_meta("volto") else null); var k := int(t * RITMO); var l: String = _ora.lab
		if v and k >= 0 and k < l.length(): var c := l.unicode_at(k) - 65; v.suona(BOCCHE[c / 3] if c >= 0 else "", (c % 3 + 1) / 3.0 if c >= 0 else 0.0)
	if _ora.t >= _ora.dur: _ora = {}

# ---------- nelle prove
static func segna(chi: String, t: String, n: Node3D, tipo: String) -> void:
	var id := String(n.id) if n and "id" in n else ""; sentite["|".join([chi, id, tipo, piano(t)])] = [chi, id, n.nome if id != "" else "", n.modello if id != "" else "", float(n.scala) if id != "" else 1.0, tipo, piano(t), G.voci != null and G.voci._cerca(chi, t, n).size() > 3]
static func segna_frasi(n: Node3D) -> void: for f in n.frasi: segna(n.nome, f, n, "fumetto")
static func scrivi(p: String) -> void:
	var o := {}; if FileAccess.file_exists(p): o = JSON.parse_string(FileAccess.get_file_as_string(p))
	o.merge(sentite, true); var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(o, " ", false)); f.close()
