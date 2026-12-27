extends Node
## L'erba: quanti ciuffi si risparmiano, quanto costa cambiare tessera, e che non ne manchi nessuno di quelli che lo shader disegnerebbe.
const G = preload("res://game/g.gd")
func _px(im: Image, x: float, z: float) -> Color:      # come la scheda: filtro lineare
	var n := im.get_width(); var u: float = (x + G.mondo.meta) / (2.0 * G.mondo.meta) * n - 0.5; var v: float = (z + G.mondo.meta) / (2.0 * G.mondo.meta) * n - 0.5; var i := floori(u); var j := floori(v); var q := func(a: int, b: int) -> Color: return im.get_pixel(clampi(a, 0, n - 1), clampi(b, 0, n - 1))
	return (q.call(i, j) as Color).lerp(q.call(i + 1, j), u - i).lerp((q.call(i, j + 1) as Color).lerp(q.call(i + 1, j + 1), u - i), v - j)
func _ready() -> void:
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = 3; var guai := 0
	for mp in ["isola", "brumaria", "arcipelago"]:
		G.dati = {"tappa": "eudora", "mappa": mp, "pos": [0, 6, 0], "bacchetta": 1, "nome": "Prova", "casa": 1}; await g._carica_mappa(mp); g.applica_opzioni("*"); for i in 3: await get_tree().process_frame
		var F = G.flora; var ctrl: Image = G.mondo.img_ctrl
		for k in G.luoghi.P:
			var P: Vector3 = G.luoghi.P[k]; var t0 := Time.get_ticks_usec(); F.aggiorna(P, true); var ms := (Time.get_ticks_usec() - t0) / 1000.0; var ora := 0; var prima := 0
			for t in F.tappeti:
				if t.lido: continue
				var tri := 0; var me: Mesh = t.nodi[0].multimesh.mesh; for s in me.get_surface_count(): tri += (me as ArrayMesh).surface_get_array_index_len(s) / 3
				for i in t.nodi.size():
					var q: MultiMeshInstance3D = t.nodi[i]; var d := Vector2(q.position.x + t.lato * 0.5 - P.x, q.position.z + t.lato * 0.5 - P.z).length(); if d > q.visibility_range_end or d < q.visibility_range_begin: continue
					prima += t.cn * tri; if q.visible: ora += q.multimesh.visible_instance_count * tri
			var pe := 0
			for t in F.tappeti:      # controprova a caso
				if t.lido: continue
				for r in 3:
					var i: int = randi() % t.nodi.size(); var q: MultiMeshInstance3D = t.nodi[i]; var w: Vector2i = t.chi[i]; var V: Array = t.mm[posmod(w.x * 3 + w.y * 5 + w.x * w.y, t.mm.size())]; var ci := {}; var b: PackedFloat32Array = q.multimesh.buffer if q.visible else PackedFloat32Array(); var n: int = q.multimesh.visible_instance_count if q.visible else 0
					for e in n: ci[Vector3(b[e * 16 + 3], b[e * 16 + 11], b[e * 16 + 12])] = true
					for e in t.cn:
						var v := Vector3(V[0][e * 16 + 3], V[0][e * 16 + 11], V[0][e * 16 + 12]); var x: float = w.x * t.lato + v.x; var z: float = w.y * t.lato + v.y; if G.alt(x, z) < 0.26: continue
						var c := _px(ctrl, x, z); var den: float = c.a * 1.35 if not t.fiori else maxf(c.a * 0.97, 0.55 if c.b > 0.3 else 0.0)
						if v.z <= den - 0.002 and not ci.has(v): pe += 1
			guai += pe; print("ERBA %-10s %-12s prima %5dk ora %5dk  (%d%%)  tutto in %.0f ms  mancanti %d" % [mp, k, prima / 1000, ora / 1000, 100.0 * ora / maxi(prima, 1), ms, pe])
		# una camminata, e un volo
		for vel in [6.0, 34.0]:
			var p: Vector3 = G.luoghi.P.values()[0]; F.aggiorna(p, true); var pic := 0.0; var som := 0.0; var fila := 0
			for i in 900: p += Vector3(0.8, 0, 0.6) * vel / 60.0; var t0 := Time.get_ticks_usec(); F.aggiorna(p); var d := (Time.get_ticks_usec() - t0) / 1000.0; pic = maxf(pic, d); som += d; fila = maxi(fila, F.coda_t.size())
			print("PASSO %-10s a %2.0f m/s: media %.2f ms, il peggiore %.1f ms, coda piu' lunga %d" % [mp, vel, som / 900.0, pic, fila])
	print("ERBA problemi: ", guai); get_tree().quit(mini(guai, 1))
