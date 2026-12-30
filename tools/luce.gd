extends SceneTree
## Le tavole della luce cotta (tools/hd/forno.py le scrive in build/luce/*.raw) compresse per la scheda video, a misura intera e a meta': assets/luce/*.bin
##   godot --headless --path . --script res://tools/luce.gd -- comune studio …
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/luce"))
	for k in OS.get_cmdline_user_args():
		var t := Time.get_ticks_msec(); var f := FileAccess.open("res://build/luce/%s.raw" % k, FileAccess.READ); if f == null: print("manca ", k); continue
		var w := f.get_32(); var h := f.get_32(); var gw := f.get_32(); var gh := f.get_32()
		var im := [Image.create_from_data(w, h, false, Image.FORMAT_RGBH, f.get_buffer(w * h * 6)), Image.create_from_data(w, h, false, Image.FORMAT_RG8, f.get_buffer(w * h * 2)), Image.create_from_data(gw, gh, false, Image.FORMAT_RGBA8, f.get_buffer(gw * gh * 4))]
		var o := FileAccess.open("res://assets/luce/%s.bin" % k, FileAccess.WRITE); o.store_buffer("LUC1".to_ascii_buffer()); var r := ""
		for giro in 2:
			for i in 3:
				var q: Image = im[i].duplicate(); if giro == 1: q.resize(q.get_width() / 2, q.get_height() / 2, Image.INTERPOLATE_BILINEAR)
				var e: int
				if i == 1: e = q.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RG)
				else: e = q.compress(Image.COMPRESS_BPTC)
				if e != OK: print("ERRORE compressione ", k, " ", i)
				var d := q.get_data(); var z := d.compress(FileAccess.COMPRESSION_ZSTD); for x in [q.get_width(), q.get_height(), q.get_format(), d.size(), z.size()]: o.store_32(x)
				o.store_buffer(z); r += " %d:%.1f/%.1f" % [q.get_format(), z.size() / 1048576.0, d.size() / 1048576.0]
		print("luce %s %dx%d  MB%s  in tutto %.1f MB, %.0f s" % [k, w, h, r, o.get_position() / 1048576.0, (Time.get_ticks_msec() - t) / 1000.0])
	quit()
