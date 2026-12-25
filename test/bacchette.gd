extends Node3D
## Le otto bacchette in fila: bacchette.tscn uscita.jpg
func _ready():
	var a:=OS.get_cmdline_user_args();var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sk:=Sky.new();var sm:=ProceduralSkyMaterial.new();sk.sky_material=sm;e.sky=sk;e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY;e.tonemap_mode=Environment.TONE_MAPPER_ACES;e.glow_enabled=true;var w:=WorldEnvironment.new();w.environment=e;add_child(w)
	var l:=DirectionalLight3D.new();add_child(l);l.light_energy=1.6;l.rotation_degrees=Vector3(-40,35,0);l.shadow_enabled=true;l.directional_shadow_max_distance=3
	var c:=Camera3D.new();add_child(c);c.fov=30;c.near=.02;c.current=true;var da:=0.12;c.position=Vector3(0,.12,.80)
	var lu:=[Color(1,.45,.12),Color(.35,1,.75),Color(.7,.4,1),Color(1,.45,.4),Color(.5,.75,1),Color(1,.85,.5),Color(1,.8,.35),Color(.3,1,.9)]
	for k in 8:
		var b:Node3D=(load("res://assets/models/oggetti/bacchetta%d.glb"%(k+1)) as PackedScene).instantiate();add_child(b);b.position=Vector3((k-3.5)*.092,0,0);b.rotation_degrees=Vector3(0,20,0);var m:=ShaderMaterial.new();m.shader=load("res://shaders/bacchetta.gdshader");m.set_shader_parameter("lume",lu[k]);m.set_shader_parameter("grana",load("res://assets/tex/mano_grana_n.png"))
		for q in b.find_children("*","MeshInstance3D",true,false):q.material_override=m;q.lod_bias=20
	var im:=[]
	for p in [[Vector3(0,.12,.80),30.0],[Vector3(-.17,.015,.42),20.0],[Vector3(.19,.015,.42),20.0]]:
		c.position=p[0];c.fov=p[1]
		for i in 4:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var g:=get_viewport().get_texture().get_image();g.convert(Image.FORMAT_RGB8);im.append(g)
	var W:int=im[0].get_width();var H:int=im[0].get_height();var o:=Image.create_empty(W,H*3,false,Image.FORMAT_RGB8)
	for i in 3:o.blit_rect(im[i],Rect2i(0,0,W,H),Vector2i(0,i*H))
	o.save_jpg(a[0],.92);get_tree().quit()
