extends SceneTree
## I fogli grandi dei materiali (muri, arredi, terreno) preparati per la scheda video alla loro misura vera, in assets/arr/*.bin.
## L'importatore di Godot li gonfierebbe alla potenza di due piu' vicina: quasi il doppio da scaricare e da tenere in memoria.
##   godot --headless --path . --script res://tools/arr.gd      (salta quelli che non sono cambiati)
const T := {"assets/hd/strati_d": [7, 4], "assets/hd/strati_n": [7, 4], "assets/hd/interni_d": [4, 2], "assets/hd/interni_n": [4, 2], "assets/hd/arrediA_d": [6, 3], "assets/hd/arrediA_n": [6, 3], "assets/hd/arrediB_d": [5, 3], "assets/hd/arrediB_n": [5, 3], "assets/tex/terreno_d": [4, 4], "assets/tex/terreno_n": [4, 4]}
const TESTA := 64

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/arr")); var male := 0
	for k: String in T:
		var sorgente := ProjectSettings.globalize_path("res://%s.webp" % k); var o := ProjectSettings.globalize_path("res://assets/arr/%s.bin" % k.get_file()); var firma := FileAccess.get_md5(sorgente)
		if FileAccess.file_exists(o):
			var v := FileAccess.open(o, FileAccess.READ); v.seek(28)
			if v.get_buffer(32).get_string_from_ascii() == firma: v.seek(0); v.get_32(); v.get_32(); v.get_32(); var n := v.get_32(); v.get_32(); var b := v.get_32(); if v.get_length() == TESTA + n * b: print("arr %s gia' pronto" % k.get_file()); continue
			v.close()
		var t := Time.get_ticks_msec(); var im := Image.load_from_file(sorgente)
		if im == null or im.is_empty(): print("ERRORE arr: non leggo ", sorgente); male += 1; continue
		var c: int = T[k][0]; var r: int = T[k][1]; var w := im.get_width() / c; var h := im.get_height() / r; var f: FileAccess = null
		for i in c * r:
			var q := im.get_region(Rect2i((i % c) * w, (i / c) * h, w, h)); q.convert(Image.FORMAT_RGBA8); q.generate_mipmaps(); var e := q.compress(Image.COMPRESS_BPTC)
			if e != OK or not q.is_compressed(): print("ERRORE arr: compressione di ", k); male += 1; break
			var d := q.get_data()
			if f == null:
				f = FileAccess.open(o, FileAccess.WRITE); f.store_buffer("ARR1".to_ascii_buffer())
				for x in [w, h, c * r, q.get_format(), d.size(), q.get_mipmap_offset(1)]: f.store_32(x)
				f.store_buffer(firma.to_ascii_buffer()); while f.get_position() < TESTA: f.store_8(0)
			f.store_buffer(d)
		if f: f.close()
		print("arr %s %dx%d x%d %.0f MB in %.0f s" % [k.get_file(), w, h, c * r, FileAccess.open(o, FileAccess.READ).get_length() / 1048576.0, (Time.get_ticks_msec() - t) / 1000.0])
	quit(1 if male else 0)
