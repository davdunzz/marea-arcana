extends Node3D
const Mats=preload("res://game/mats.gd")
# creature.tscn -- out.jpg nome:anim:tempo ...
func _ready():
	var a:=OS.get_cmdline_user_args(); var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.5,.6,.7); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.75,.82,.95); e.ambient_light_energy=.7; var w:=WorldEnvironment.new(); w.environment=e; add_child(w)
	var l:=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-42,30,0); l.light_energy=1.7; add_child(l); var i:=0
	for q in a.slice(1):
		var k:=q.split(":"); var s:=Mats.scena("creature/"+k[0]); add_child(s); var ap:AnimationPlayer=s.find_children("*","AnimationPlayer",true,false)[0]
		if i<40: print(k[0]," ",ap.get_animation_list())
		ap.play(k[1]); ap.seek(float(k[2]),true); ap.speed_scale=0; await get_tree().process_frame
		var bb:=AABB(); var pr:=true
		for m in s.find_children("*","MeshInstance3D",true,false):
			var sk:Skeleton3D=m.get_node(m.skeleton) if m.skin else null
			if sk:
				for b in sk.get_bone_count():
					var p:Vector3=sk.global_transform*sk.get_bone_global_pose(b).origin
					if pr: bb=AABB(p,Vector3.ZERO); pr=false
					else: bb=bb.expand(p)
		print("   ossa ",bb); var sc:=1.0/maxf(bb.size.length(),.01); s.scale*=sc; s.position=Vector3((i%4)*1.2,-(i/4)*1.1,0)-(bb.position+bb.size*.5)*sc; s.rotation_degrees.y=0; i+=1
	var c:=Camera3D.new(); c.projection=Camera3D.PROJECTION_ORTHOGONAL; c.size=max(((i-1)/4+1)*1.1,2.7)+.2; add_child(c); c.position=Vector3(1.8+3,1.5-((i-1)/4)*.55,5); c.look_at(Vector3(1.8,-((i-1)/4)*.55,0)); c.current=true
	for k in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a[0],.9); get_tree().quit()
