extends Node
## Foto delle schermate: menu, dialoghi, mappa, diario.  -- out=/tmp/s cosa=menu,pausa,...
const G = preload("res://game/g.gd")
const Testi = preload("res://game/testi.gd")
var opz := {"out": "/tmp/s", "mappa": "brumaria", "cosa": "menu,opzioni,crediti,comandi,dialogo,scelte,pagina,mappa,diario,pausa,negozio,nome,note", "ora": "10"}
var g: Node
func foto(n: String) -> void:
	get_viewport().disable_3d = false
	for z in 10: await get_tree().process_frame      # la luce del cielo si aggiorna in qualche fotogramma
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [opz.out, n], 0.9); get_viewport().disable_3d = true; print("foto ", n)
func fr(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true
	for a in OS.get_cmdline_user_args(): var q := a.split("="); if q.size() == 2: opz[q[0]] = q[1]
	DirAccess.make_dir_recursive_absolute(opz.out); G.prova = true; g = load("res://game/gioco.tscn").instantiate(); add_child(g); var c: PackedStringArray = opz.cosa.split(","); G.opz.qualita = 2
	if "menu" in c:
		await g._menu_iniziale(); await fr(20); await foto("menu"); G.ui.opzioni("menu"); await fr(15); await foto("opzioni"); G.ui.crediti(); await fr(15); await foto("crediti"); G.ui.comandi("menu"); await fr(15); await foto("comandi")
	if c.size() == 1 and c[0] == "menu": get_tree().quit(); return
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/%s/mappa.json" % opz.mappa)); var v: Array = d.luoghi["tobia" if opz.mappa == "isola" else ("piazza" if opz.mappa == "arcipelago" else "portolume")]
	G.dati = {"tappa": "brezza", "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "pos": [v[0] + 4, v[2] + 1, v[1] + 13], "yaw": 2.6, "bacchetta": 2, "sigilli": ["a"], "nome": "Davide", "casa": 1, "monete": 40, "ora": float(opz.ora), "cavallo": true, "stelle": [1, 2, 3], "bottiglie": [1, 4], "guide": ["portolume", "colledoro", "borgosalice"], "forzieri": [2], "canna": 1, "maestria": {"ignis": 150, "gelum": 70, "vis": 30, "fulgur": 260, "lux": 25, "scutum": 12, "ventus": 64}, "unioni": {"frantumo": 3, "nube": 1, "stella": 2}, "bestie": {"silente": {"n": 12, "s": ["lux"]}, "lupo": {"n": 3, "s": ["ignis"]}, "granchio": {"n": 1, "s": ["vis"]}, "golem": {"n": 0, "s": []}, "affogato": {"n": 7, "s": []}}, "pesci": {"triglia": {"n": 3, "p": 0.8}, "tonno": {"n": 1, "p": 21.4}, "carpa": {"n": 2, "p": 4.1}}, "inc": {"cane": 99, "pacco": 99, "zucche": 0, "pesca": 0, "ettore": 1}, "inc_scelto": "zucche"}
	if opz.mappa == "arcipelago": G.dati.merge({"tappa": opz.get("tappa", "tre_isole"), "libro": 3, "polena": 1, "sveglio2": true, "sveglio3": true, "bimba": "Pulce", "nome_isola": "Casa Storta", "nomi3": Array(String(opz.get("nomi", "dondola,promessa")).split(",", false)), "viste3": ["faro", "tartaruga", "cimitero", "fornace", "isoletta0", "isoletta4"], "bottiglie3": [0, 1, 2, 4], "forzieri3": [1]}, true); G.dati.bestie.merge({"squalo": {"n": 2, "s": ["fulgur"]}, "tentacolo": {"n": 5, "s": ["ignis"]}, "muta": {"n": 1, "s": []}}, true); G.dati.pesci.merge({"nessuno": {"n": 1, "p": 1.4}}, true)
	G.ui.chiudi(false); await g._carica_mappa(opz.mappa); await g._entra(); await fr(30); await foto("gioco")
	if opz.has("medaglie"): for x in String(opz.medaglie).split(","): load("res://game/traguardi.gd")._presi[x] = "2026-12-25"
	for k in ["veste", "legno", "magia", "pelle"]: if opz.has(k): load("res://game/mago.gd").metti(k, int(opz[k]))
	for k in ["interfaccia", "testi", "colori"]: if opz.has(k): G.opz[k] = int(opz[k]); g.applica_opzioni(k)
	if opz.has("contrasto"): G.opz.contrasto = true; g.applica_opzioni("contrasto")
	if "dialogo" in c: G.ui.dialogo(G.storia.npc.pp1, Testi.BREZZA_1, Callable()); await fr(60); G.ui.dial.car = 999; G.ui.lab_dice.visible_characters = -1; await foto("dialogo"); G.ui.dial.righe = []; G.ui._prossima()
	if "scelte" in c: G.ui.dialogo(null, [Testi.SPECCHIO[0][0], {"scelte": [[Testi.SPECCHIO[0][1][0], Callable()], [Testi.SPECCHIO[0][1][1], Callable()], [Testi.SPECCHIO[0][1][2], Callable()]]}], Callable()); await fr(20); G.ui._prossima(); await fr(20); await foto("scelte"); G.ui._scegli(0); await fr(5)
	for q in [["pagina", func(): G.ui.pagina("ignis", Callable())], ["mappa", G.ui.mostra_mappa], ["diario", G.ui.mostra_diario], ["diario1", func(): G.ui.mostra_diario(1)], ["diario2", func(): G.ui.mostra_diario(2)], ["diario3", func(): G.ui.mostra_diario(3)], ["diario4", func(): G.ui.mostra_diario(4)], ["diario6", func(): G.ui.mostra_diario(6)], ["diario7", func(): G.ui.mostra_diario(7)], ["diario8", func(): G.ui.mostra_diario(8)], ["diario9", func(): G.dati.finito3 = true; G.dati.ricordi = {"fonte": 84.0, "drago": 131.0}; G.ui.mostra_diario(9)], ["agio", func(): load("res://game/menu.gd").opzioni(G.ui, "pausa", 3)], ["rapporto", func(): G.rapporto.scatta(); G.rapporto.mostra(G.ui, "pausa")], ["pausa", G.ui.menu_pausa], ["negozio", func(): g.negozio("merc")], ["nome", func(): G.ui.chiedi_nome(func(_n): pass)]]:
		if q[0] in c: q[1].call(); await fr(35); await foto(q[0]); G.ui.chiudi(); await fr(3)
	if "medaglia" in c: G.ui.medaglia("libro1"); await fr(75); await foto("medaglia"); await fr(5)
	if "note" in c: G.ui.notifica("Stella caduta 4/24 — il tuo mana cresce: +10"); G.ui.notifica("Vela — il secondo pezzo della barca", "nexus"); G.ui.titolo("Portolume", "Il porto delle lanterne"); G.ui.diario(Testi.DIARIO.elio); await fr(100); await foto("note")
	OS.kill(OS.get_process_id())
