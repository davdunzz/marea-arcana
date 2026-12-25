extends Node
# disegna le sagome degli alberi lontani: 8 viste per specie, colore e normali
const Mats=preload("res://game/mats.gd")
var L:=["quercia1","quercia2","quercia3","frassino1","frassino2","betulla1","betulla2","pino1","pino2","pino3","salice1","secco1","secco2"]
func _ready():
	var nome:="sagome"; if "palme" in OS.get_cmdline_user_args(): L=["palma1","palma2"]; nome="sagome2"
	var S:=256; var A:=Image.create_empty(S*8,S*L.size(),false,Image.FORMAT_RGBA8); var B:=Image.create_empty(S*8,S*L.size(),false,Image.FORMAT_RGBA8); var info:={}
	var vp:=SubViewport.new(); vp.size=Vector2i(S*2,S*2); vp.transparent_bg=true; vp.own_world_3d=true; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(vp)
	var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.near=.1; cam.far=400; vp.add_child(cam); cam.current=true
	var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(0,0,0,0); e.tonemap_mode=Environment.TONE_MAPPER_LINEAR; cam.environment=e
	var code:="shader_type spatial;render_mode unshaded,cull_disabled;uniform sampler2D tex:source_color,filter_linear_mipmap;uniform vec4 tinta:source_color=vec4(1.);uniform bool f=false;uniform bool nm=false;varying vec3 on;void vertex(){on=NORMAL;}void fragment(){vec4 t=texture(tex,UV);if(f&&t.a<.4)discard;ALBEDO=nm?pow(normalize(on)*.5+.5,vec3(2.2)):t.rgb*tinta.rgb;}"
	var sh:=Shader.new(); sh.code=code
	for r in L.size():
		var mi:=MeshInstance3D.new(); mi.mesh=Mats.maglia("alberi/"+L[r],L[r]+"_0"); vp.add_child(mi); var bb:=mi.mesh.get_aabb(); var R:float=max(max(-bb.position.x,bb.end.x),max(-bb.position.z,bb.end.z))*1.02; var H:float=bb.end.y*1.01; info[L[r]]=[R,H]
		var ms:=[]
		for i in mi.mesh.get_surface_count():
			var o:ShaderMaterial=mi.mesh.surface_get_material(i); var m:=ShaderMaterial.new(); m.shader=sh; var tx=o.get_shader_parameter("tex"); var t=o.get_shader_parameter("tinta"); if tx==null: tx=ImageTexture.create_from_image(Image.create_empty(4,4,false,Image.FORMAT_RGBA8)); (tx as ImageTexture).set_image(_bianca()); t=o.get_shader_parameter("colore")
			m.set_shader_parameter("tex",tx); m.set_shader_parameter("tinta",t if t!=null else Color.WHITE); m.set_shader_parameter("f",o.shader.resource_path.contains("foglie")); mi.set_surface_override_material(i,m); ms.append(m)
		# quadrato di disegno: larghezza 2R, altezza H -> riempiamo tutta la cella
		cam.size=H; mi.scale=Vector3(1,1,1)
		for v in 8:
			var a:=v*TAU/8.0; cam.position=Vector3(sin(a)*150,H*.5,cos(a)*150); cam.look_at(Vector3(0,H*.5,0)); 
			vp.size=Vector2i(int(S*2*2*R/H),S*2) if 2*R/H<4 else Vector2i(S*2,S*2)
			for p in 2:
				for m in ms: m.set_shader_parameter("nm",p==1)
				for k in 2: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im:=vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(S,S,Image.INTERPOLATE_LANCZOS); (A if p==0 else B).blit_rect(im,Rect2i(0,0,S,S),Vector2i(v*S,r*S))
		mi.free(); print(L[r],info[L[r]])
	A.save_png("/home/claude/build/%s_d.png"%nome); B.save_png("/home/claude/build/%s_n.png"%nome)
	var f:=FileAccess.open("res://assets/models/alberi/%s.json"%nome,FileAccess.WRITE); f.store_string(JSON.stringify(info)); f.close(); get_tree().quit()
func _bianca() -> Image: var i:=Image.create_empty(4,4,false,Image.FORMAT_RGBA8); i.fill(Color.WHITE); return i
