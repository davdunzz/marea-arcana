extends Node3D
const Mats=preload("res://game/mats.gd")
# figure.tscn -- out.jpg anim tempo [dist] nomi...
func _ready():
	var a:=OS.get_cmdline_user_args(); var nomi:=a.slice(3)
	var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.5,.6,.7); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.75,.82,.95); e.ambient_light_energy=.7; e.tonemap_mode=Environment.TONE_MAPPER_ACES; var w:=WorldEnvironment.new(); w.environment=e; add_child(w)
	var l:=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-42,30,0); l.light_energy=1.7; l.shadow_enabled=true; add_child(l)
	var lib=(load("res://assets/models/personaggi/anim.glb") as PackedScene).instantiate(); var ap:AnimationPlayer=lib.find_children("*","AnimationPlayer",true,false)[0]; print(ap.get_animation_list()); print(ap.get_animation(ap.get_animation_list()[0]).track_get_path(0))
	var al:=ap.get_animation_library("")
	var cols:int=mini(12,nomi.size()); var i:=0
	for n in nomi:
		var s:=Mats.scena("personaggi/"+n); add_child(s); s.position=Vector3((i%cols)*1.1,-(i/cols)*2.3,0); if n=="braccia": s.rotation_degrees.y=0
		var p:=AnimationPlayer.new(); s.add_child(p); p.add_animation_library("",al); p.play(a[1]); p.seek(float(a[2]),true); p.speed_scale=0
		if i==0: s.print_tree_pretty()
		i+=1
	var c:=Camera3D.new(); var rows:=(nomi.size()-1)/cols+1; c.projection=Camera3D.PROJECTION_ORTHOGONAL; c.size=max(rows*2.3,cols*1.1*9/16.0+.3); add_child(c); c.position=Vector3((cols-1)*.55,1.0-(rows-1)*1.15+.6,6); c.look_at(Vector3((cols-1)*.55,1.0-(rows-1)*1.15,0)); c.current=true
	for k in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a[0],.9); get_tree().quit()
