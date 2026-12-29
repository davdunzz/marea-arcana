extends Node
## Le strade dei paesi sono libere? Lungo ogni tratto dove cammina la gente si prova a far stare una persona: al centro (ci passa chi gioca) e ai lati.
const G = preload("res://game/g.gd")
func _ready() -> void:
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g); G.opz.qualita = 0; var guai := 0
	G.dati = {"tappa": "eudora", "mappa": "brumaria", "pos": [0, 6, 1100], "bacchetta": 1, "nome": "Prova", "casa": 1, "visti": ["Portolume"], "inc": {}}
	await g._carica_mappa("brumaria"); await get_tree().physics_frame; await get_tree().physics_frame
	var sp: PhysicsDirectSpaceState3D = G.pg.get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); q.collision_mask = 1; q.shape = CapsuleShape3D.new(); q.shape.radius = 0.32; q.shape.height = 1.5; q.exclude = [G.pg.get_rid()]
	for k in G.folla.reti:
		var R: Dictionary = G.folla.reti[k]; G.pg.teletrasporta(Vector3(R.c.x, G.alt(R.c.x, R.c.y) + 1, R.c.y)); for x in G.folla.gente: G.folla._via(x)
		G.folla.set_process(false); await get_tree().physics_frame; var centro := 0; var lati := 0; var tot := 0; var chi := {}; var dove := []
		for a in R.v: for b in R.v[a]: if b > a:
			var p0: Array = R.p[a]; var p1: Array = R.p[b]; var u := Vector2(p0[0], p0[1]); var v := Vector2(p1[0], p1[1]); var d := (v - u).normalized(); var n := Vector2(-d.y, d.x); var m := maxi(1, int(u.distance_to(v) / 0.8)); var ultimo := ""
			for i in m + 1:
				var t := float(i) / m; var w := lerpf(p0[2], p1[2], t) * 0.62
				for l in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					var c: Vector2 = u.lerp(v, t) + n * w * l; var y: float = G.alt(c.x, c.y); q.transform.origin = Vector3(c.x, y + 1.15, c.y); tot += 1; var h := sp.intersect_shape(q, 1); if h.is_empty(): continue
					var o: Node = h[0].collider; while o and o.get_parent() != G.luoghi and o.get_parent() != g and o.get_parent(): o = o.get_parent()
					var nome := String(o.get_meta("cosa", o.get_meta("che", o.name))) if o else "?"; chi[nome] = chi.get(nome, 0) + 1
					if l == 0.0:
						centro += 1; if nome != ultimo: dove.append("%s (%.0f, %.0f)" % [nome, c.x, c.y]); ultimo = nome
					else: lati += 1
		print("VIE %-12s punti %d, occupati al centro %d, ai lati %d   %s" % [k, tot, centro, lati, chi]); for x in dove.slice(0, 30): print("    ", x)
		if centro > 2: guai += 1
	print("VIE problemi: ", guai); get_tree().quit(mini(guai, 1))
