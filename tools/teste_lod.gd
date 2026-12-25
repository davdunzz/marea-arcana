extends SceneTree
## calcola una volta sola i livelli di dettaglio delle parti comuni delle teste (viso, nuca, acconciature)
const P = preload("res://game/persone.gd")
func _init() -> void:
	P.comune("viso/i"); var h := {}; var b := PackedByteArray(); var fatti := {}
	for id in P.dati():
		if not P.dati()[id].has("testa"): continue
		var t: Dictionary = P.leggi(id); var l := [["viso", "viso_p", "viso_n"], ["nuca", "nuca_p", "nuca_n"]]; if t.h.tipo.has("cap"): l.append([t.h.tipo.cap, "cap_p", "cap_n"])
		for q in l:
			if fatti.has(q[0]): continue
			fatti[q[0]] = true; var a := []; a.resize(Mesh.ARRAY_MAX); a[0] = P.pezzo(t, q[1]); a[1] = P.pezzo(t, q[2]); a[Mesh.ARRAY_TEX_UV] = P.comune(q[0] + "/uv"); a[Mesh.ARRAY_INDEX] = P.comune(q[0] + "/i"); a[Mesh.ARRAY_BONES] = P.comune(q[0] + "/j"); a[Mesh.ARRAY_WEIGHTS] = P.comune(q[0] + "/w")
			var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(25.0, 60.0, []); var z := []
			for k in im.get_surface_lod_count(0): var x: PackedByteArray = im.get_surface_lod_indices(0, k).to_byte_array(); h["%s/%d" % [q[0], k]] = [b.size(), x.size(), "i"]; z.append([im.get_surface_lod_size(0, k), k]); b.append_array(x)
			h[q[0]] = z; print(q[0], " ", (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, " -> ", z.map(func(y): return [snappedf(y[0], 0.0001), h["%s/%d" % [q[0], y[1]]][1] / 12]))
	var js := JSON.stringify({"h": h, "n": b.size()}).to_utf8_buffer(); var f := FileAccess.open("res://assets/teste/_lod.bin", FileAccess.WRITE); f.store_32(js.size()); f.store_buffer(js); f.store_buffer(b.compress(FileAccess.COMPRESSION_DEFLATE)); f.close(); quit()
