extends Node
## prova una salita a piedi: nodo, da x,y,z a x,y,z (locali).  -- mappa=arcipelago nodo=poppa da=-13,1,-5.4 a=0,5,-9
const G = preload("res://game/g.gd")
func fr(n: int) -> void: for i in n: await get_tree().physics_frame
func v3(s: String) -> Vector3: var q := s.split(","); return Vector3(float(q[0]), float(q[1]), float(q[2]))
func _ready() -> void:
	var opz := {"mappa": "arcipelago", "nodo": "poppa", "da": "-14,1,-5.4", "a": "0.6,5,-9.4"}; for a in OS.get_cmdline_user_args(): opz[a.get_slice("=", 0)] = a.get_slice("=", 1)
	G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza = true
	G.dati = {"tappa": "tre_isole", "incantesimi": G.magia.ORDINE.duplicate(), "mappa": opz.mappa, "pos": [-452, 5, -1120], "yaw": 0.0, "bacchetta": 1, "nome": "Davide", "casa": 1, "libro": 3, "polena": 1, "ora": 11.0, "sigilli": ["a", "b", "c"]}
	await g._carica_mappa(opz.mappa); await g._entra(); G.nemici.liberi = false; await fr(20)
	var n: Node3D = G.luoghi.nodi[opz.nodo]; var a := n.to_global(v3(opz.da)); var b := n.to_global(v3(opz.a)); a.y = maxf(a.y, G.alt(a.x, a.z) + 0.2); G.pg.teletrasporta(a, 0.0); G.mondo.aggiorna(a, true); G.flora.aggiorna(a, true); await fr(30)
	for giro in String(opz.get("via", "")).split(";", false).size() + 1:
		var l := String(opz.get("via", "")).split(";", false); var m: Vector3 = n.to_global(v3(l[giro])) if giro < l.size() else b; var t := 0
		while Vector2(m.x - G.pg.global_position.x, m.z - G.pg.global_position.z).length() > 0.7 and t < 400:
			var v := m - G.pg.global_position; G.pg.yaw = atan2(-v.x, -v.z); G.pg.auto_mov = Vector2(0, -1); t += 1; await fr(1)
			if t % 40 == 0:
				var c := []; for i in G.pg.get_slide_collision_count(): c.append(str(G.pg.get_slide_collision(i).get_collider().get_parent().name) + str(G.pg.get_slide_collision(i).get_normal().snapped(Vector3.ONE * 0.1)))
				print("  ", n.to_local(G.pg.global_position).snapped(Vector3.ONE * 0.01), " mondo ", G.pg.global_position.snapped(Vector3.ONE * 0.1), " terra ", G.pg.is_on_floor(), " ", c)
		print("tratto ", giro, ": ", n.to_local(G.pg.global_position).snapped(Vector3.ONE * 0.01), " in ", t)
	G.pg.auto_mov = Vector2.ZERO; OS.kill(OS.get_process_id())
