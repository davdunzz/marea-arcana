extends Node3D
# foto: vista.tscn -- mappa out.jpg ora x y z guardax guarday guardaz [tempesta] ; ripetibile separando con "+"
const G=preload("res://game/g.gd")
func _ready():
	var a:=OS.get_cmdline_user_args(); var nome:=a[0]
	var m=preload("res://game/mondo.gd").new(); G.mondo=m; add_child(m); var t0:=Time.get_ticks_msec(); m.carica(nome); print("mondo ",Time.get_ticks_msec()-t0)
	var s=preload("res://game/mare.gd").new(); G.mare=s; add_child(s); s.carica(); s.collega()
	var c=preload("res://game/cielo.gd").new(); G.cielo=c; add_child(c); c.scorre=false; c.qualita(2)
	var f=preload("res://game/flora.gd").new(); G.flora=f; add_child(f); t0=Time.get_ticks_msec(); f.carica(); print("flora ",Time.get_ticks_msec()-t0)
	if ResourceLoader.exists("res://game/luoghi.gd"): var l=load("res://game/luoghi.gd").new(); G.luoghi=l; add_child(l); t0=Time.get_ticks_msec(); l.costruisci(nome); print("luoghi ",Time.get_ticks_msec()-t0)
	if OS.has_environment("SVEGLIA") and G.isole: G.isole.tart.metti(1.0); G.isole.sveglia_vulcano(true); G.isole.accendi_faro(true); for i in 5: G.isole.accendi_lume(i,true)
	var cam:=Camera3D.new(); cam.fov=70; cam.far=8000; cam.near=.08; add_child(cam); cam.current=true
	var foto:=[]; var cur:=[]
	for x in a.slice(1):
		if x=="+": foto.append(cur); cur=[]
		else: cur.append(x)
	foto.append(cur)
	for q in foto:
		c.ora=float(q[1]); c._agg=0; var o:=Vector3(float(q[2]),float(q[3]),float(q[4])); if o.y<1000 and q[3].begins_with("+"): o.y=m.altezza(o.x,o.z)+float(q[3].substr(1))
		var g:=Vector3(float(q[5]),float(q[6]),float(q[7])); if q[6].begins_with("+"): g.y=m.altezza(g.x,g.z)+float(q[6].substr(1))
		c.tempesta=float(q[8]) if q.size()>8 else 0.0; c.tempesta_mira=c.tempesta; c.nebbia_mira=0; cam.look_at_from_position(o,g); RenderingServer.global_shader_parameter_set("occhio",o); c.interno=0.0
		m.aggiorna(o,true); f.aggiorna(o,true); s.segui(o); s.tempo=20.0
		for i in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(q[0],0.9)
		print(q[0]," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," draw ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	OS.kill(OS.get_process_id())
