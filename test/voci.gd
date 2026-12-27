extends Node
## Le voci: ogni registrazione si apre, dura quanto dice l'indice, e un dialogo recitato va avanti da solo fino in fondo.   voci.tscn -- [lingua=it]
const G = preload("res://game/g.gd")
var guai := 0
func male(s: String) -> void: guai += 1; print("PROBLEMA: ", s)
func _ready() -> void:
	G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); for i in 3: await get_tree().process_frame
	var ling := "it"; for a in OS.get_cmdline_user_args(): if a.begins_with("lingua="): ling = a.get_slice("=", 1)
	if ling == "en": G.Lingua.scegli(true)
	var ind: Dictionary = G.voci._indice(); var tot := 0.0
	var note: Array = JSON.parse_string(FileAccess.get_file_as_string("res://test/voci_%s.json" % ling)); var n := 0
	for r in note:
		var b: Array = ind.b.get(G.voci.chiave(r[0], r[1]), []); if b.size() < 4: male("non c'e' %s | %s" % [r[0], r[1]]); continue
		var f := FileAccess.open("res://assets/voci/%s/%s.bin" % [ling, r[0]], FileAccess.READ); if f == null: male("archivio " + r[0]); continue
		f.seek(int(b[0])); var s := AudioStreamOggVorbis.load_from_buffer(f.get_buffer(int(b[1]))); if s == null: male("illeggibile " + r[1]); continue
		var l := s.get_length(); tot += l; n += 1; if l < float(b[2]) - 0.05 or l > float(b[2]) + 4.5: male("durata %.2f contro %.2f: %s" % [l, b[2], r[1]])
		if absf((b[3] as String).length() / G.voci.RITMO - float(b[2])) > 0.2: male("labbra lunghe %d per %.2f s: %s" % [(b[3] as String).length(), b[2], r[1]])
	print("battute %d, minuti %.1f" % [n, tot / 60.0])
	# un dialogo vero, in tempo reale
	await g._carica_mappa("isola"); g.nuova(); for i in 30: await get_tree().process_frame
	G.voci.raccolta = false; G.prova = false; G.opz.scorri = true; G.opz.v_voc = 1.0; g.in_gioco = true; var T = load("res://game/testi.gd"); var fine := [false]; G.voci.zitte(); G.ui.auto_avanza = false
	var att := 0.0; for r in T.PRIMO_DIARIO: att += G.voci.quanto(r[0], r[1]) + 0.4
	var t0 := Time.get_ticks_msec(); G.ui.dialogo(null, T.PRIMO_DIARIO, func(): fine[0] = true); var zitto := 0
	while not fine[0] and Time.get_ticks_msec() - t0 < att * 1000 * 1.5 + 8000: await get_tree().process_frame; zitto += 0 if G.voci.parla() or fine[0] else 1
	var d := (Time.get_ticks_msec() - t0) / 1000.0; print("dialogo recitato: %.1f s, attesi %.1f" % [d, att]); if not fine[0] or absf(d - att) > maxf(att * 0.2, 3.0): male("il dialogo non scorre con le voci")
	# si salta avanti: la voce si zittisce
	fine[0] = false; G.ui.dialogo(null, T.PRIMO_DIARIO, func(): fine[0] = true); for k in T.PRIMO_DIARIO.size() * 2: await get_tree().create_timer(0.15).timeout; G.ui.avanza()
	await get_tree().process_frame; if not fine[0]: male("saltando il dialogo non finisce")
	if G.voci.parla(): male("dopo il dialogo qualcuno parla ancora")
	# il diario parla quando il riquadro si apre
	G.ui.coda_diario.clear(); G.ui.diario(T.DIARIO.rune); await get_tree().create_timer(1.2).timeout; if not G.voci.parla(): male("il diario e' muto")
	G.opz.tu = 2; if G.voci.quanto("Tu", T.PRIMO_DIARIO[1][1]) > 0.0: male("la voce del mago doveva essere spenta")
	G.opz.tu = 1; if G.voci.quanto("Tu", T.PRIMO_DIARIO[1][1]) <= 0.0: male("manca la voce di ragazza")
	print("VOCI problemi=%d" % guai); get_tree().quit(1 if guai else 0)
