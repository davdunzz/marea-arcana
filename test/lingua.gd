extends SceneTree
## L'inglese: le frasi composte si riconoscono? i tasti restano al loro posto?   godot --headless --path . --script res://test/lingua.gd
func _init() -> void:
	var L = load("res://game/lingua.gd"); L.prova = true; L.scegli(true); var err := 0
	var casi := [["Parla con Mastro Olmo", "Talk to Master Olmo"], ["Casa Faro. Bentornato a casa, Davide.", "House Beacon. Welcome home, Davide."], ["Pietra-guida risvegliata: Lago Specchio. Dalla mappa ({mappa}) puoi tornare qui.", "Waystone awakened: Mirror Lake. You can come back here from the map ({mappa})."],
		["Stelle 3/24    Monete 40    Infusi 2 (F)", "Stars 3/24    Coins 40    Infusi 2 (F)"], ["Rane di Silvano: 5 su 5  ·  riportale a lui", "Silvano’s frogs: 5 of 5  ·  take them back to him"], ["Petali di ninfea: portalo al calderone", "Water lily petals: carry it to the cauldron"],
		["Portolume: qualcuno ha bisogno di una mano", "Portolume: someone needs a hand"], ["Prossimo: Maestro", "Next: Master"], ["Congiunzione: Frantumo. Gelum, poi Vis. Il ghiaccio va in pezzi: danno triplo, e schegge tutto intorno.", "Conjunction: Shatter. Gelum, then Vis. The ice breaks to pieces: triple damage, and shards everywhere."],
		["Anello 3 di 12   ·   Livio è avanti di 14 metri", "Ring 3 of 12   ·   Livio is avanti by 14 metres"], ["Marea", "Marea"], ["Un nome che non c'è da nessuna parte", "Un nome che non c'è da nessuna parte"], ["Bacchetta di quercia e brace — incantesimi più forti, +20 mana", "Wand of oak and ember — stronger spells, +20 mana"], ["✦ Una statua che russa", "✦ A statue that snores"],
		["Alba al faro di Portolume", "Dawn at the Portolume lighthouse"], ["12.5 secondi", "12.5 seconds"], ["4 dicembre", "4 dicembre"], ["Fangombra, mare  ·  dalle 21 alle 4", "Fangombra, sea  ·  from 21 to 4"], ["0,8 kg   × 3", "0.8 kg   × 3"], ["Ignis · Sicuro. I nemici bruciano più a lungo.", "Ignis · Confident. Enemies burn for longer."], ["Vampata!", "Blaze!"], ["›  Mescola tre volte, a tempo", "›  Stir three times, in rhythm"], ["Difendi il faro  (3/7)", "Defend the lighthouse  (3/7)"], ["", ""], ["  ", "  "], ["75%", "75%"]]
	for c in casi:
		var r: String = L.di(c[0]); if r != c[1]: err += 1; print("DIVERSO  «", c[0], "»\n   ", r, "\n   ", c[1])
	var t0 := Time.get_ticks_usec(); for i in 300: L.di("%d fps  ·  scheda %.1f ms  ·  picco %.0f ms  ·  risoluzione %d%%  ·  prova" % [i, i * 0.1, float(i), i])
	var t1 := Time.get_ticks_usec(); for i in 300: L.di("frase mai vista numero %d, con una virgola" % i)
	print("modello ", snappedf((t1 - t0) / 300.0, 0.1), " µs   sconosciuta ", snappedf((Time.get_ticks_usec() - t1) / 300.0, 0.1), " µs   ", L.di("60 fps  ·  scheda 3.1 ms  ·  picco 9 ms  ·  risoluzione 85%  ·  x"))
	var l := Label.new(); root.add_child(l); l.text = "Riprendi"; print("scritta: ", l.tr("Riprendi"), " / ", tr("Mappa"), " / ", TranslationServer.get_locale()); L.scegli(false); print("italiano: ", tr("Mappa"), " / ", TranslationServer.get_locale())
	print("LINGUA ", len(casi) - err, " su ", len(casi)); quit(0 if err == 0 else 1)
