extends Node
## cerca buchi nei muri e nei pavimenti della scuola: raggi da ogni punto dove si cammina
const G = preload("res://game/g.gd")
func fr(n: int) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true; var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/brumaria/mappa.json")); var v: Array = d.luoghi.astralba
	G.dati = {"tappa": "statue", "incantesimi": G.magia.ORDINE.duplicate(), "mappa": "brumaria", "pos": [v[0], 92.6, v[1]], "bacchetta": 1, "sigilli": ["a", "b", "c"], "nome": "Prova", "casa": 0, "ora": 10.0, "libro": 2, "sveglio2": true, "sveglio3": true, "punti": [1, 2, 3], "volpe": "Brace", "sezione_muta": true, "muro142": true}
	await g._carica_mappa("brumaria"); g._entra(); while not g.in_gioco or G.pg.fermo: await fr(1)
	var S = G.scuola; var tot := 0
	for st in ["scale", "biblioteca", "pozioni", "duelli", "comune", "studio"]:
		S.metti_dentro(st, S.NODI[S.NODI.keys().filter(func(n): return S.stanza_di(S.NODI[n] + Vector3.UP * 0.5) == st)[0]], 0.0); await fr(8); var q: Dictionary = S.STANZE[st]; var sp: PhysicsDirectSpaceState3D = G.pg.get_world_3d().direct_space_state; var fuori := {}; var giu := {}
		var x: float = q.a.x - 0.5
		while x <= q.b.x + 0.5:
			var z: float = q.a.z - 0.5
			while z <= q.b.z + 0.5:
				# pavimento: c'e' qualcosa sotto?
				for y0 in ([1.0, 8.0, 15.0] if st == "scale" else [q.y + 1.0]):
					var p := PhysicsPointQueryParameters3D.new(); p.position = S.mondo(Vector3(x, y0, z)); p.collision_mask = 1
					if not sp.intersect_point(p, 1).is_empty(): continue
					var r := PhysicsRayQueryParameters3D.create(S.mondo(Vector3(x, y0, z)), S.mondo(Vector3(x, y0 - 40.0, z)), 1); var h := sp.intersect_ray(r)
					if h.is_empty(): giu["%.1f,%.1f,%.1f" % [x, y0, z]] = 1
				z += 0.25
			x += 0.25
		for n in S.NODI:
			var o: Vector3 = S.NODI[n]; if S.stanza_di(o + Vector3.UP * 0.5) != st: continue
			for hh in [0.25, 0.9, 1.6]:
				for k in 180:
					var a := k * TAU / 180; var da: Vector3 = o + Vector3(0, hh, 0); var ve := Vector3(cos(a), 0, sin(a)); var t := 60.0; for ax in [0, 2]: if absf(ve[ax]) > 0.001: t = minf(t, ((q.b[ax] + 1.2 if ve[ax] > 0 else q.a[ax] - 1.2) - da[ax]) / ve[ax])
					var r := PhysicsRayQueryParameters3D.create(S.mondo(da), S.mondo(da + ve * t), 1); r.hit_back_faces = true; var h := sp.intersect_ray(r); if h.is_empty(): fuori["%s h%.1f -> %s" % [n, hh, (da + ve * t).snapped(Vector3.ONE * 0.1)]] = 1
		print("STANZA ", st, " raggi fuori ", fuori.size(), " senza pavimento ", giu.size()); for k in fuori.keys(): print("   F ", k)
		for k in giu.keys(): print("   G ", k)
	OS.kill(OS.get_process_id())
