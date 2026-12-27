extends Node
## Fotografa la carta a diversi ingrandimenti.   gv test/carta.tscn dir=/tmp/f/carta [mappa=brumaria]
const G = preload("res://game/g.gd")
func _ready() -> void:
	get_viewport().disable_3d = true; var dir := "/tmp/f/carta"; var mp := "brumaria"
	for a in OS.get_cmdline_user_args(): var p := a.split("="); if p[0] == "dir": dir = p[1]
	for a in OS.get_cmdline_user_args(): var p := a.split("="); if p[0] == "mappa": mp = p[1]
	DirAccess.make_dir_recursive_absolute(dir); G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = 0; load("res://game/mats.gd").meta_tex = true
	G.dati = {"tappa": "eudora", "mappa": mp, "pos": [0, 6, 1100], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 1, "monete": 20, "infusi": 1, "incantesimi": ["lux", "vis", "ignis"], "visti": ["Portolume"], "passati": ["portolume", "colledoro", "molo", "borgosalice", "selva"], "stelle": [1, 2, 5], "segni": {"brumaria": [[-420, 900, 0], [200, 300, 1], [900, 500, 3], [-900, 100, 4], [-300, 1150, 2]]}, "inc": {}}
	await g._carica_mappa(mp); g.in_gioco = true; G.pg.fermo = false
	if mp == "brumaria": G.storia.riprendi() if G.storia.has_method("riprendi") else null; G.dati.guide = g.guide.map(func(x): return x.id).slice(0, 5)
	var o: Vector3 = G.luoghi.P.portolume if mp == "brumaria" else G.luoghi.P.values()[0]; G.pg.teletrasporta(o + Vector3(6, 1, 20), 0.6); g.segna(o + Vector3(40, 0, -60)); await get_tree().create_timer(0.5).timeout
	G.ui.velo.color.a = 0.0; G.ui.mostra_mappa(); await get_tree().create_timer(0.5).timeout; var t = G.ui.schermo.get_children().filter(func(c): return "zoom_mira" in c)[0]; print("icone ", t.icone.size())
	var k := 0
	for z in [[1.0, o, null], [3.2, o + Vector3(80, 0, -260), "Colledoro"], [12.0, o + Vector3(0, 0, -30), "Taverna"], [9.0, G.luoghi.P.get("borgosalice", o), null]]:
		t.zoom_mira = minf(z[0], t.massimo()); t.zoom = t.zoom_mira; t.cen = Vector2((z[1].x + t.me) / (2 * t.me), (z[1].z + t.me) / (2 * t.me)); t._sistema()
		if z[2] != null: for i in t.icone: if i.n == z[2]: t._mostra_scheda(i); break
		await get_tree().create_timer(0.4).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [dir, mp, k], 0.9); k += 1
	print("CARTA fatta"); get_tree().quit()
