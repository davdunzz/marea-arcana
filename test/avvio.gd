extends Node
const G=preload("res://game/g.gd")
func _ready():
	G.prova=true; var g=load("res://game/gioco.tscn").instantiate(); add_child(g); G.ui.auto_avanza=true
	var m:=OS.get_cmdline_user_args(); await g._carica_mappa("isola"); g.nuova(); 
	for i in 300: await get_tree().process_frame
	print("in gioco ",g.in_gioco," pos ",G.pg.global_position," ob ",G.ui.lab_ob.text," fermo ",G.pg.fermo)
	get_tree().quit()
