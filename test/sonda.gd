extends Node
## cosa c'e' qui? sonda.tscn -- scale:x,y,z ...   (raggi in croce a varie altezze, e i corpi che toccano la capsula)
const G = preload("res://game/g.gd")
func _ready() -> void:
	get_viewport().disable_3d = true; G.prova = true; var g = load("res://game/gioco.tscn").instantiate(); add_child(g)
	G.dati = {"tappa": "libero", "finito3": true, "incantesimi": ["lux", "vis", "ignis", "ventus", "nexus", "scutum", "gelum", "fulgur", "volatus"], "mappa": "brumaria", "pos": [0, 100, 0], "bacchetta": 1, "nome": "Davide", "casa": 1, "ora": 12.0, "cavallo": true, "sigilli": ["a", "b", "c"], "libro": 2, "punti": [180, 260, 90]}
	await g._carica_mappa("brumaria"); var c: Node3D = G.luoghi.nodi.castello; var p := c.to_global(Vector3(0, 0.4, -20)); G.dati.pos = [p.x, p.y, p.z]; await g._entra()
	for f in OS.get_cmdline_user_args():
		if not f.contains(":"): continue
		var q := f.split(":"); var a := q[1].split(","); var o := Vector3(float(a[0]), float(a[1]), float(a[2])); G.scuola.metti_dentro(q[0], o, 0.0)
		for i in 30: await get_tree().physics_frame
		var sp: PhysicsDirectSpaceState3D = G.pg.get_world_3d().direct_space_state
		for h in [0.05, 0.3, 0.8, 1.4]:
			for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
				var w: Vector3 = G.scuola.to_global(o + Vector3(0, h, 0)); var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(w, G.scuola.to_global(o + Vector3(0, h, 0) + d * 3.0), 0xFFFFFFFF, [G.pg.get_rid()]))
				if not r.is_empty(): print("  h %.2f %s -> %s  %s strato %d" % [h, d, G.scuola.to_local(r.position).snapped(Vector3.ONE * 0.01), r.collider.get_path().get_concatenated_names().right(70), r.collider.collision_layer])
		var s := PhysicsShapeQueryParameters3D.new(); var k := CapsuleShape3D.new(); k.radius = 0.5; k.height = 1.75; s.shape = k; s.transform.origin = G.scuola.to_global(o + Vector3(0, 0.95, 0)); s.exclude = [G.pg.get_rid()]; s.collision_mask = 0xFFFFFFFF
		for r in sp.intersect_shape(s, 12): print("  tocca ", r.collider.get_path().get_concatenated_names().right(80), " strato ", r.collider.collision_layer, " pos ", G.scuola.to_local(r.collider.global_position).snapped(Vector3.ONE * 0.01))
	get_tree().quit()
