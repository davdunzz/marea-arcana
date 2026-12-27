extends Node
## Musica con dissolvenza, ambienti in base al luogo, effetti 2D e 3D, voci mormorate.
const G = preload("res://game/g.gd")
const D := "res://assets/audio/"
const AMB := ["a_onde", "a_vento", "a_pioggia", "a_grilli", "a_uccelli", "a_gabbiani", "a_palude", "a_magia", "a_fuoco"]
var amb := {}
var mus: Array[AudioStreamPlayer] = []
var att := 0
var brano := ""
var forzato := ""                  # brano imposto da una scena
var piatti: Array[AudioStreamPlayer] = []
var spazio: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var _c := {}
var combatti := 0.0
var _pausa := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Musica", "Effetti", "Ambiente"]:
		if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20000; AudioServer.add_bus_effect(0, lp)
	G.voci = load("res://game/voci.gd").new(); add_child(G.voci)
	for a in AMB:
		var p := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load(D + a + ".ogg").duplicate(); s.loop = true; p.stream = s; p.bus = "Ambiente"; p.volume_db = -80; add_child(p); amb[a] = [p, 0.0, 0.0]
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Musica"; p.volume_db = -80; add_child(p); mus.append(p)
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Effetti"; add_child(p); piatti.append(p)
	for i in 18: var p := AudioStreamPlayer3D.new(); p.bus = "Effetti"; p.unit_size = 7.0; p.max_distance = 120; p.attenuation_filter_cutoff_hz = 9000; add_child(p); spazio.append(p)

func _s(n: String) -> AudioStream:
	if not _c.has(n): _c[n] = G.ris(D + n + ".ogg") if ResourceLoader.exists(D + n + ".ogg") else G.ris(D + n + ".mp3")
	return _c[n]

func fai(n: String, vol := 0.0, tono := 1.0) -> void:
	var s := _s(n)
	if s == null: return
	var p := piatti[_i]; _i = (_i + 1) % piatti.size(); p.stream = s; p.volume_db = vol; p.pitch_scale = tono * randf_range(0.97, 1.03); p.play()

func qui(n: String, pos: Vector3, vol := 0.0, tono := 1.0, dist := 7.0) -> void:
	var s := _s(n)
	if s == null: return
	var p := spazio[_j]; _j = (_j + 1) % spazio.size(); p.stream = s; p.global_position = pos; p.volume_db = vol; p.unit_size = dist; p.pitch_scale = tono * randf_range(0.95, 1.05); p.play()

func passo(sup: String) -> void:
	match sup:
		"sabbia": fai("sand" + ["l", "r"][randi() % 2] + str(randi_range(1, 3)), -13)
		"pietra": fai("stone" + ["l", "r"][randi() % 2] + str(randi_range(1, 3)), -13)
		"legno": fai("p_legno" + str(randi_range(1, 4)), -14)
		"neve": fai("p_neve" + str(randi_range(1, 4)), -10)
		"acqua": fai("s_bracciata", -16, 1.4)
		_: fai("p_erba" + str(randi_range(1, 4)), -11)

func voce(pos: Vector3, tono: float) -> void: qui("v_" + str(randi_range(1, 8)), pos, -9, tono, 5)

func tuono(rit: float) -> void: get_tree().create_timer(rit).timeout.connect(func(): fai("s_tuono", -4 - rit * 2.0, randf_range(0.8, 1.1)))

func suona(n: String) -> void:
	if n == brano: return
	brano = n; att = 1 - att; var p := mus[att]
	if n == "": return
	var s: AudioStream = _s("m_" + n)
	if s: s = s.duplicate(); s.loop = false; p.stream = s; p.play()

var _db := [-80.0, -80.0]           # a che volume deve stare ciascuno dei due brani
var _tv := 0.0
func _vol(p: AudioStreamPlayer, db: float) -> void:
	## i volumi si toccano solo quando cambiano davvero, e poche volte al secondo: ogni ritocco scomoda il filo che mescola l'audio
	if absf(p.volume_db - db) > 0.15: p.volume_db = db

func _process(dt: float) -> void:
	_tv += dt; var ora := _tv >= 0.05; if ora: _tv = 0.0
	for i in 2:
		var su: bool = i == att and brano != ""; var v: float = _db[i]; v = move_toward(v, -9.0 if su else -70.0, dt * (22.0 if su else 16.0)) if v > -69 or su else -80.0
		if su: v = maxf(v, -40.0)
		_db[i] = v; if ora: _vol(mus[i], v - 5.0 * G.voci.giu)
		if not su and v < -65 and mus[i].playing: mus[i].stop()
	# finito il brano: una pausa di silenzio, poi riparte
	if brano != "" and not mus[att].playing:
		_pausa += dt
		if _pausa > (1.0 if brano == "battaglia" or forzato != "" else 28.0): _pausa = 0.0; var b := brano; brano = ""; suona(b)
	for a in amb:
		var q: Array = amb[a]; q[1] = G.segui(q[1], q[2], 1.2, dt); var p: AudioStreamPlayer = q[0]; if ora: _vol(p, linear_to_db(maxf(q[1], 0.0001)) - 4.0 * G.voci.giu)
		if q[1] > 0.004 and not p.playing: p.play(randf() * 5.0)
		elif q[1] <= 0.003 and p.playing: p.stop()
	combatti = maxf(combatti - dt, 0.0)
	if G.pg == null or G.mondo == null or G.gioco == null or not G.gioco.in_gioco: return
	var o: Vector3 = G.pg.global_position; var alt: float = o.y; var ci = G.cielo; var bio: Color = G.mondo.bioma(o.x, o.z); var ct: Color = G.mondo.controllo(o.x, o.z); var den: float = 1.0 - ci.interno * 0.8
	var riva: float = clampf(1.0 - (alt - 2.0) / 22.0, 0.0, 1.0) * clampf(G.mondo.aperto(o.x, o.z) + (0.7 if absf(o.x) < G.mondo.meta and _mare_vicino(o) else 0.0), 0.0, 1.0)
	amb.a_onde[2] = riva * 0.55 * den * (1.0 + G.mare.forza * 0.25); amb.a_vento[2] = clampf(0.06 + alt / 260.0 + ci.tempesta * 0.5 + G.pg.vento_volo, 0, 0.8) * den; amb.a_pioggia[2] = smoothstep(0.4, 0.9, ci.tempesta) * 0.5 * lerpf(1.0, 0.35, ci.interno) * (1.0 - bio.b)
	var bosco := clampf(ct.b * 1.4 + 0.15, 0, 1) * clampf(alt / 4.0, 0, 1); amb.a_uccelli[2] = bosco * 0.36 * (1.0 - ci.notte) * (1.0 - ci.tempesta) * (1.0 - bio.b) * den; amb.a_grilli[2] = clampf(0.2 + bosco, 0, 1) * 0.16 * ci.notte * (1.0 - ci.tempesta) * (1.0 - bio.b) * clampf(alt / 3.0, 0, 1) * den; amb.a_gabbiani[2] = riva * 0.16 * (1.0 - ci.notte) * (1.0 - ci.tempesta) * den; amb.a_palude[2] = bio.g * 0.4; amb.a_magia[2] = G.pg.vicino_magia * 0.5
	amb.a_fuoco[2] = 0.0
	if G.isole: var v: float = G.isole.vita(); amb.a_onde[2] *= clampf(G.mare.forza * 1.3, 0.04, 1.0); amb.a_gabbiani[2] *= 1.0 if v > 0.3 else 0.0; amb.a_vento[2] *= lerpf(0.25, 1.0, v); amb.a_uccelli[2] *= lerpf(0.0, 1.0, v)
	if G.in_scuola():
		for a in amb: amb[a][2] = 0.0
		var st: String = G.scuola.dentro; amb.a_fuoco[2] = {"comune": 0.5, "pozioni": 0.30, "scale": 0.12, "studio": 0.14, "biblioteca": 0.10, "duelli": 0.12}.get(st, 0.0); amb.a_vento[2] = {"scale": 0.05, "cripta": 0.22, "muto": 0.14}.get(st, 0.02); amb.a_magia[2] = {"cripta": 0.12, "muto": 0.22}.get(st, 0.0) + G.pg.vicino_magia * 0.5
	var taglio := 600.0 if ci.sotto else 20000.0; var lp := AudioServer.get_bus_effect(0, 0) as AudioEffectLowPassFilter; if lp.cutoff_hz != taglio: lp.cutoff_hz = taglio
	if forzato != "": suona(forzato)
	elif combatti > 0.0: suona("battaglia")
	elif G.gioco: suona(G.gioco.brano_zona())

var _mv := 0.0
var _mb := false
func _mare_vicino(o: Vector3) -> bool:
	_mv -= get_process_delta_time()
	if _mv <= 0.0:
		_mv = 0.8; _mb = false
		for i in 8:
			var a := i * TAU / 8
			for r in [25.0, 55.0]: if G.mondo.aperto(o.x + cos(a) * r, o.z + sin(a) * r) > 0.25: _mb = true
	return _mb
