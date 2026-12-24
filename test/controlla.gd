extends SceneTree
func _init():
	var ok := true
	for d in ["res://boot", "res://game", "res://test"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and f != "controlla.gd":
				var s = load(d + "/" + f)
				if s == null or not s.can_instantiate(): ok = false; print("ERRORE ", f)
	print("script ok" if ok else "script con errori"); quit(0 if ok else 1)
