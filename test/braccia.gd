extends Node3D
const Mats=preload("res://game/mats.gd")
func _ready():
	var a:=OS.get_cmdline_user_args(); var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.5,.6,.7); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.75,.82,.95); e.ambient_light_energy=.7; var w:=WorldEnvironment.new(); w.environment=e; add_child(w)
	var l:=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-42,30,0); l.light_energy=1.7; add_child(l)
	preload("res://game/g.gd").dati={"bacchetta":1,"incantesimi":["lux"]}
	var p=load("res://game/pg.gd").new(); add_child(p); p.bacchetta(1); p.set_process(false); p.set_physics_process(false); p.cam.current=true; var im:=[]
	for q in a.slice(1):
		var k:=q.split(":"); p.anim.play(k[0]); p.anim.seek(float(k[1]),true); p.anim.speed_scale=0; var la:=float(k[2]); p.braccia.transform=Transform3D(Basis(Vector3.UP,la*.10)*Basis(Vector3.RIGHT,la*.13),Vector3(.075,-.045,-la*.07))*Transform3D(Basis.from_scale(Vector3(1,1,-1)),Vector3(0,-1.5,-.06))
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var x:=get_viewport().get_texture().get_image(); x.resize(800,450); im.append(x)
	var o:=Image.create_empty(1600,450*((im.size()+1)/2),false,Image.FORMAT_RGB8)
	for i in im.size(): im[i].convert(Image.FORMAT_RGB8); o.blit_rect(im[i],Rect2i(0,0,800,450),Vector2i((i%2)*800,(i/2)*450))
	o.save_jpg(a[0],.9); get_tree().quit()
