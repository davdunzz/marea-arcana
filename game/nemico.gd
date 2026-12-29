extends Node3D
## Un singolo nemico: cerca, insegue, colpisce, svanisce.
const G = preload("res://game/g.gd")
const Mats = preload("res://game/mats.gd")
const Fx = preload("res://game/fx.gd")
const Pg = preload("res://game/pg.gd")
const Arte = preload("res://game/arte.gd")
const Bestie = preload("res://game/bestie.gd")
const DATI := {
	"silente": {"vita": 70.0, "vel": 3.6, "danno": 12.0, "vista": 30.0, "tiro": 17.0, "raggio": 0.65, "alto": 1.15, "scala": 1.08},
	"signore": {"vita": 260.0, "vel": 3.2, "danno": 18.0, "vista": 45.0, "tiro": 24.0, "raggio": 1.1, "alto": 2.0, "scala": 1.85},
	"cancellatore": {"vita": 55.0, "vel": 4.5, "danno": 10.0, "vista": 40.0, "tiro": 19.0, "raggio": 0.6, "alto": 1.15, "scala": 1.0},
	"armatura": {"vita": 150.0, "vel": 2.7, "danno": 17.0, "vista": 60.0, "tiro": 0.0, "raggio": 0.75, "alto": 1.15, "scala": 1.12, "persona": "armatura", "anim": ["fermo", "cammina", "corri", "attacca", "muore", "colpito"]},
	"lupo": {"vita": 45.0, "vel": 7.4, "danno": 10.0, "vista": 26.0, "tiro": 0.0, "raggio": 0.6, "alto": 0.6, "scala": 0.30, "file": "lupo", "anim": ["AnimalArmature|Idle", "AnimalArmature|Walk", "AnimalArmature|Gallop", "AnimalArmature|Attack", "AnimalArmature|Death", "AnimalArmature|Idle_HitReact_Left"]},
	"ragno": {"vita": 55.0, "vel": 5.0, "danno": 11.0, "vista": 22.0, "tiro": 0.0, "raggio": 0.8, "alto": 0.5, "scala": 0.34, "file": "ragno", "anim": ["SpiderArmature|Spider_Idle", "SpiderArmature|Spider_Walk", "SpiderArmature|Spider_Walk", "SpiderArmature|Spider_Attack", "SpiderArmature|Spider_Death", "SpiderArmature|Spider_Idle"]},
	"affogato": {"vita": 62.0, "vel": 2.6, "danno": 13.0, "vista": 24.0, "tiro": 0.0, "raggio": 0.6, "alto": 1.05, "scala": 1.0, "corpo": "affogato", "anim": ["morto_fermo", "morto_cammina", "morto_corre", "morto_attacca", "muore", "colpito"]},
	"spaventapasseri": {"vita": 78.0, "vel": 6.4, "danno": 15.0, "vista": 30.0, "tiro": 0.0, "raggio": 0.6, "alto": 1.2, "scala": 1.06, "corpo": "spaventapasseri", "anim": ["", "morto_corre", "morto_corre", "morto_attacca", "muore", "colpito"]},
	"granchio": {"vita": 88.0, "vel": 3.6, "danno": 15.0, "vista": 15.0, "tiro": 0.0, "raggio": 0.85, "alto": 0.45, "scala": 1.0, "corpo": "granchio"},
	"vespa": {"vita": 26.0, "vel": 8.0, "danno": 8.0, "vista": 26.0, "tiro": 0.0, "raggio": 0.65, "alto": 0.70, "scala": 0.30, "file": "vespa", "anim": ["WaspArmature|Wasp_Flying", "WaspArmature|Wasp_Flying", "WaspArmature|Wasp_Flying", "WaspArmature|Wasp_Attack", "WaspArmature|Wasp_Death", "WaspArmature|Wasp_Flying"]},
	"serpente": {"vita": 42.0, "vel": 3.4, "danno": 6.0, "vista": 13.0, "tiro": 0.0, "raggio": 0.6, "alto": 0.25, "scala": 1.5, "file": "serpente", "anim": ["fermo", "striscia", "striscia", "morso", "muore", "colpito"]},
	"golem": {"vita": 560.0, "vel": 2.5, "danno": 28.0, "vista": 17.0, "tiro": 0.0, "raggio": 1.5, "alto": 2.1, "scala": 2.2, "corpo": "golem", "anim": ["fermo", "cammina", "cammina", "attacca", "muore", "colpito"]},
	"drago": {"vita": 900.0, "vel": 5.0, "danno": 24.0, "vista": 200.0, "tiro": 46.0, "raggio": 3.4, "alto": 2.6, "scala": 3.0, "file": "drago", "anim": ["fermo", "cammina", "cammina", "attacca", "muore", "colpito"]}}
var tipo := "silente"
var scena := ""
var d: Dictionary
var vita := 70.0
var vita0 := 70.0
var raggio := 0.6
var morto := false
var arrabbiato := false
var stordito := 0.0
var gelato := 0.0
var brucia := 0.0
var tempra := 0.0                  # fragile: ogni colpo vale di piu'
var legato := 0.0                  # filo d'oro di Nexus
var travolto := 0.0                # portato via dal vento
var abbagliato := 0.0
var grande := 1.0                  # le bestie con un nome sono piu' grosse
var nome := ""
var _v := Vector3.ZERO
var _spinta := Vector3.ZERO
var _att := 0.0
var _casa := Vector3.ZERO
var _meta := Vector3.ZERO
var _tm := 0.0
var mod: Node3D
var anim: AnimationPlayer
var an := ""
var mat_ombra: ShaderMaterial
var _lam := 0.0
var _colp := 0.0
var fase := ""
var _tf := 0.0
var alt_volo := 0.0
var invulnerabile := false
var _blocca := 0.0
var _yaw := 0.0
var quando_muore := Callable()
var _su := 0.0                     # sollevato da Vis
var _su0 := 1.0
var _br := 0.0
var _br_d := 5.0
var _fuoco: GPUParticles3D
var _maglie: Array = []
var _velo := 0
var _ult := ""                     # l'ultimo incantesimo che l'ha colpito
var _sveglio := 0.0                # lo spaventapasseri si muove anche se lo guardi
var _visto := false
var _scontri := 0
var _tasso: Array = []
var padrone := 0                   # 0: mio. Altrimenti e' il nemico di un amico, e questo e' solo il suo riflesso
var uid := 0
var _arr: Array = []
var _ult_v := 0
var _chi_ult := 0                  # quale amico l'ha colpito per ultimo
var _preda := 0                    # chi sta inseguendo: 0 me, altrimenti un amico

func _ready() -> void:
	# chi e' cresciuto trova nemici un po' piu' tosti
	var forza := 1.0 + 0.06 * int(G.dati.get("potere", 0)); for x in ["ignis", "gelum", "fulgur", "vis", "ventus"]: forza += 0.018 * Arte.grado(x)
	d = DATI[tipo]; vita = d.vita * forza * grande * grande * [0.8, 1.0, 1.3][int(G.opz.get("difficolta", 1))] * G.rinforzo().x; vita0 = vita; raggio = d.raggio * grande; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if d.has("file"):
		mod = Mats.scena("creature/" + d.file, {"LightBlue": "ala"} if tipo == "vespa" else {}); anim = mod.find_children("*", "AnimationPlayer", true, false)[0]
		for a in anim.get_animation_list(): anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in [d.anim[0], d.anim[1], d.anim[2], "vola", "plana"] else Animation.LOOP_NONE
	elif d.has("corpo"):
		match d.corpo:
			"granchio": mod = Bestie.Granchio.new()
			"golem": mod = Bestie.golem()
			"spaventapasseri": mod = Bestie.spaventapasseri()
			"affogato": mod = Bestie.affogato()
		if d.corpo != "granchio": anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria())
		if tipo == "affogato": Fx.emetti(self, {"n": 10, "vita": 0.8, "m": Fx.mat(3, 0.9), "dim": 0.05, "vel": 0.1, "vel2": 0.5, "box": Vector3(0.28, 0.7, 0.22), "pos": Vector3(0, 0.95, 0), "grav": Vector3(0, -6, 0), "col": [Color(0.55, 0.8, 0.85, 0.9), Color(0.55, 0.8, 0.85, 0.2)], "vis": 45}); G.luoghi.luce(self, Vector3(0, 1.1, 0.4), Color(0.35, 0.95, 0.88), 0.8, 4.5, true)
	elif d.has("persona"):
		mod = Mats.scena("corpi/" + d.persona)
		anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria())
	else:
		mod = Mats.scena("corpi/silente"); mat_ombra = Mats.prendi("ombra").duplicate()
		for m in mod.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count(): if m.get_surface_override_material(i) is ShaderMaterial: m.set_surface_override_material(i, mat_ombra)
		anim = AnimationPlayer.new(); mod.add_child(anim); anim.add_animation_library("", Pg.libreria())
		Fx.emetti(self, {"n": 16, "vita": 1.7, "m": Fx.mat_fumo(), "dim": 1.0 * d.scala, "vel": 0.25, "vel2": 0.7, "forma": 0.35, "pos": Vector3(0, 0.45, 0), "col": [Color(0.03, 0.02, 0.06, 0), Color(0.05, 0.03, 0.10, 0.5), Color(0.05, 0.03, 0.10, 0)], "scala": [0.6, 1.0, 1.5], "anim": true, "vis": 70}); Fx.magia_aria(self, Color(0.5, 0.25, 1.0), 0.8, 10)
	mod.scale = Vector3.ONE * d.scala * grande; add_child(mod); _anim(0); _att = randf_range(0.5, 1.5); _maglie = mod.find_children("*", "MeshInstance3D", true, false)
	if tipo != "drago" and mat_ombra: mat_ombra.set_shader_parameter("dissolvi", 1.0); create_tween().tween_method(func(v): mat_ombra.set_shader_parameter("dissolvi", v), 1.0, 0.0, 1.1)
	if tipo == "affogato": _blocca = 2.2; anima("morto_sorge", 1.0, true)
	if tipo == "golem": fase = "dorme"; anima("inginocchia"); mod.rotation.y = _yaw

func metti(p: Vector3) -> void: global_position = p; _casa = p; _meta = p
func pos_centro() -> Vector3: return global_position + Vector3(0, d.alto * grande, 0)
func grosso() -> bool: return tipo in Arte.GROSSI

func _anim(i: int, vel := 1.0, forza := false) -> void:
	if tipo == "granchio":
		mod.vel = [0.0, 0.5, 1.0, 0.0, 0.0, 0.0][i]; if i == 3: mod.morde = 1.0
	else: anima((d.anim[i] if d.has("anim") else ["fermo", "cammina", "corri", "inc_lancia", "muore", "colpito"][i]), vel, forza)
func anima(n: String, vel := 1.0, forza := false) -> void:
	if anim == null or (an == n and not forza) or not anim.has_animation(n): return
	an = n; anim.play(n, 0.18, vel); if forza: anim.seek(0.0)

# ---------- quello che gli succede addosso
func gela(t: float) -> void:
	if padrone != 0: G.insieme.al_padrone(self, "gela", [t]); return
	gelato = maxf(gelato, t * (0.35 if grosso() else 1.0)); brucia = 0.0
func lega(t: float) -> void:
	if padrone != 0: G.insieme.al_padrone(self, "lega", [t]); return
	legato = t
func accendi(t: float) -> void:
	if padrone != 0: G.insieme.al_padrone(self, "accendi", [t]); return
	if tipo in ["golem", "affogato", "drago", "granchio"] or morto or gelato > 0.0: return
	brucia = maxf(brucia, t); _br_d = 5.0 * G.magia.potenza("ignis") * (1.6 if Arte.grado("ignis") >= 1 else 1.0) * Arte.debole(tipo, "ignis")
	if _fuoco == null: _fuoco = Fx.emetti(self, {"n": 14, "vita": 0.6, "m": Fx.mat_fiamma(1.25, 0.66), "dim": 0.8 * maxf(raggio, 0.6) / 0.6, "vel": 0.6, "vel2": 1.4, "dir": Vector3.UP, "spread": 14, "forma": 0.4 * raggio / 0.6, "pos": Vector3(0, d.alto * grande, 0), "col": [Color(1, 0.42, 0.08, 0), Color(1, 0.30, 0.05, 0.9), Color(0.5, 0.06, 0.02, 0)], "scala": [0.5, 1.0, 0.4], "anim": true, "vis": 90})
	_fuoco.emitting = true
func solleva(t: float) -> void:
	if padrone != 0: G.insieme.al_padrone(self, "solleva", [t]); return
	if not grosso() and tipo != "drago": _su = t; _su0 = t; stordito = maxf(stordito, t + 0.5)
func risucchia(p: Vector3, dt: float, r: float) -> void:
	if grosso(): return
	var v := p - global_position; v.y = 0; travolto = maxf(travolto, 0.6); if v.length() > 0.6: var n := v.normalized(); _spinta = _spinta.lerp(n * 8.0 + n.cross(Vector3.UP) * 5.0, 1.0 - exp(-dt * 6.0))
static var _vel := {}
static func _strato(k: int) -> Material:
	if k == 0: return null
	if not _vel.has(k):
		var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if k == 1: m.albedo_color = Color(0.55, 0.84, 1.0, 0.46); m.roughness = 0.2; m.metallic_specular = 0.9; m.emission_enabled = true; m.emission = Color(0.04, 0.16, 0.24); m.rim_enabled = true; m.rim = 0.9; m.rim_tint = 0.2
		elif k == 2: m.albedo_color = Color(0.60, 0.68, 0.80, 0.55); m.metallic = 0.7; m.roughness = 0.35
		else: m.albedo_color = Color(1.0, 0.34, 0.06, 0.30); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_vel[k] = m
	return _vel[k]

func _stati(dt: float) -> void:
	stordito = maxf(stordito - dt, 0.0); gelato = maxf(gelato - dt, 0.0); _colp = maxf(_colp - dt, 0.0); brucia = maxf(brucia - dt, 0.0); tempra = maxf(tempra - dt, 0.0); legato = maxf(legato - dt, 0.0); travolto = maxf(travolto - dt, 0.0); abbagliato = maxf(abbagliato - dt, 0.0); _sveglio = maxf(_sveglio - dt, 0.0)
	if _fuoco and brucia <= 0.0: _fuoco.emitting = false
	if brucia > 0.0:
		_br += dt
		if _br >= 0.5:
			_br = 0.0; vita -= _br_d * 0.5; _lam = maxf(_lam, 0.35)
			if vita <= 0.0: _ult = "ignis"; muori(); return
	var k := 1 if gelato > 0.0 else (2 if tempra > 0.0 else (3 if brucia > 0.0 else 0))
	if k != _velo: _velo = k; for m in _maglie: if is_instance_valid(m): m.material_overlay = _strato(k)
	if _su > 0.0:
		_su -= dt
		if _su <= 0.0: Fx.emetti(get_parent(), {"pos": global_position, "una": true, "n": 12, "vita": 0.9, "m": Fx.mat_fumo(), "dim": 1.2, "vel": 1.5, "vel2": 3.0, "anello": 0.5, "damp": 3.0, "spread": 80, "col": [Color(0.6, 0.57, 0.5, 0), Color(0.6, 0.57, 0.5, 0.4), Color(0.6, 0.57, 0.5, 0)], "anim": true}); danno(8.0, "eco", global_position)

func danno(q: float, magia := "", da := Vector3.ZERO) -> void:
	if morto or invulnerabile: return
	if padrone != 0: _lam = 1.0; G.suono.combatti = 9.0; G.suono.qui("s_colpo", pos_centro(), -3); G.ui.segno_colpo(false, 1.0); G.insieme.al_padrone(self, "danno", [q, magia, da]); return
	var m: float = Arte.debole(tipo, magia); var u := ""
	if Arte.DONI.has(magia):
		_ult = magia; u = Arte.quale(self, magia); if u != "": m *= Arte.unisci(self, u, magia)
		if morto: return
		if q > 2.0: Arte.usa(magia, 1.2); Arte.impara(tipo, magia)
	if tipo == "granchio":
		# davanti e' tutto corazza; a pancia in su, no
		if mod.sotto > 0.5: m *= 2.0
		elif magia in ["vis", "ventus", "scutum"]: _tasso = [4.5]; mod.sotto = 1.0; _blocca = 0.0; G.suono.qui("s_pietra", pos_centro(), 0, 1.4)
		elif magia != "eco" and magia != "fulgur" and da != Vector3.ZERO and Vector3(da.x - global_position.x, 0, da.z - global_position.z).normalized().dot(Vector3(sin(_yaw), 0, cos(_yaw))) > 0.2: m *= 0.35; G.suono.qui("s_colpo", pos_centro(), 2, 1.9); G.ui.suggerisci("Davanti è tutto corazza. Rovescialo, con Vis o con Ventus", 4.0)
	if tempra > 0.0 and u != "tempra": m *= 1.5 if grosso() else 2.0
	if abbagliato > 0.0 and Arte.grado("lux") >= 3 and magia != "lux": m *= 1.6
	var tot := q * m; vita -= tot; arrabbiato = true; _sveglio = 2.5; _lam = 1.0; G.suono.combatti = 9.0; G.suono.qui("s_colpo", pos_centro(), -3)
	if magia == "gelum": gela(3.6 if Arte.grado("gelum") < 1 else 5.0)
	elif magia == "ignis" and u != "nube": accendi(2.5 if Arte.grado("ignis") < 1 else 4.5)
	if legato > 0.0 and magia != "eco": for e in G.nemici.vivi.duplicate(): if is_instance_valid(e) and e != self and not e.morto and e.legato > 0.0: e.danno(tot * (0.45 if Arte.grado("nexus") < 4 else 0.85), "eco", da)
	if morto: return
	if tipo == "golem":
		if fase == "dorme": _desta()
		elif magia == "vis" or u != "":
			_scontri += 1
			if _scontri >= 3 and fase != "barcolla": _scontri = 0; _fase("barcolla", 2.4); anima("barcolla", 1.0, true)
	if tipo != "drago" and tipo != "golem" and _colp <= 0.0 and q > 9 and _su <= 0.0: _colp = 0.55; _anim(5, 1.0, true)
	G.ui.segno_colpo(vita <= 0.0, m)
	if vita <= 0.0: muori()
	elif tipo == "cancellatore" and gelato <= 0.0 and randf() < 0.5: _salta_via()

func _salta_via() -> void:
	## i Cancellatori si cancellano da qui e si riscrivono la'
	var v := (G.pg.global_position - global_position); v.y = 0; var p := global_position + v.normalized().rotated(Vector3.UP, PI / 2 * [1, -1][randi() % 2]) * randf_range(4.0, 6.5); var o := global_position + Vector3.UP; var q := PhysicsRayQueryParameters3D.create(o, Vector3(p.x, o.y, p.z), 1)
	if get_world_3d().direct_space_state.intersect_ray(q): return
	Fx.scoppio(get_parent(), pos_centro(), Color(0.92, 0.92, 1.0), 0.9); p.y = G.alt(p.x, p.z) if not G.in_scuola() else global_position.y; global_position = p; Fx.scoppio(get_parent(), pos_centro(), Color(0.92, 0.92, 1.0), 0.9); G.suono.qui("s_dissolvi", p, -4, 1.7)

func spingi(f: Vector3) -> void:
	if padrone != 0: G.insieme.al_padrone(self, "spingi", [f]); return
	if tipo != "drago" and tipo != "golem": _spinta += f; arrabbiato = true

func svanisci() -> void:
	if morto: return
	morto = true
	if mat_ombra: var t := create_tween(); t.tween_method(func(v): mat_ombra.set_shader_parameter("dissolvi", v), 0.0, 1.0, 1.0); t.tween_callback(queue_free)
	else: queue_free()

func muori() -> void:
	if morto: return
	if G.insieme: G.insieme.morto(self, _chi_ult)
	morto = true; vita = 0.0; G.dati["sconfitti"] = int(G.dati.get("sconfitti", 0)) + 1; Arte.sconfitta(tipo); if _ult != "": Arte.usa(_ult, 3.0)
	if _fuoco: _fuoco.emitting = false
	if quando_muore.is_valid(): quando_muore.call()
	if nome != "" and G.ui.rivale.get("nome", "") == nome: G.ui.rivale = {}
	if tipo == "drago": return
	if gelato > 0.0 and Arte.grado("gelum") >= 4: var p := pos_centro(); Arte._schegge(p, 1.3); G.nemici.area(p, 5.0, 26.0 * G.magia.potenza("gelum"), "eco", self); for e in G.nemici.vicini(p, 5.0, self): e.gela(2.5)
	if mat_ombra:
		G.suono.qui("s_dissolvi", pos_centro(), 1); G.suono.qui("s_lamento", pos_centro(), -4, randf_range(0.8, 1.2)); Fx.emetti(get_parent(), {"pos": pos_centro(), "una": true, "espl": 0.5, "n": 60, "vita": 1.7, "m": Fx.mat(3, 3.0), "dim": 0.10, "vel": 0.6, "vel2": 2.2, "forma": 0.6 * d.scala, "grav": Vector3(0, 1.4, 0), "turb": 1.6, "col": [Color(0.8, 0.6, 1, 1), Color(0.5, 0.25, 1, 1), Color(0.3, 0.1, 0.8, 0)]})
		var t := create_tween(); t.tween_method(func(v): mat_ombra.set_shader_parameter("dissolvi", v), 0.0, 1.0, 0.9); t.tween_callback(queue_free)
	elif tipo == "golem": _crolla()
	elif tipo == "granchio": mod.sotto = 1.0; mod.vel = 0.0; var t := create_tween(); t.tween_interval(2.6); t.tween_property(mod, "position:y", -1.6, 1.5); t.tween_callback(queue_free)
	else:
		if tipo in ["affogato", "spaventapasseri"]: Fx.emetti(get_parent(), {"pos": pos_centro(), "una": true, "espl": 0.6, "n": 40, "vita": 1.4, "m": Fx.mat(3, 1.6), "dim": 0.10, "vel": 1.0, "vel2": 3.0, "forma": 0.5, "grav": Vector3(0, -3, 0), "col": [Color(0.6, 1.0, 1.0), Color(0.3, 0.7, 0.8, 0)] if tipo == "affogato" else [Color(1.0, 0.8, 0.4), Color(0.8, 0.5, 0.15, 0)]}); G.suono.qui("s_lamento", pos_centro(), -4, 0.7)
		anim.speed_scale = 1.0; _anim(4, 1.0, true); var t := create_tween(); if alt_volo > 0.1: t.tween_property(self, "global_position:y", global_position.y - alt_volo, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(3.0); t.tween_property(mod, "position:y", -1.2, 1.5); t.tween_callback(queue_free)
	G.pg.mana = minf(G.pg.mana + 18.0, G.pg.mana_max); G.pg.vita = minf(G.pg.vita + 6.0, G.pg.vita_max); G.storia.sconfitto(tipo, scena)
	if randf() < 0.45 and scena == "": G.gioco.monete(randi_range(1, 4) if not grosso() else 25)

func _osservato() -> bool:
	var v: Vector3 = pos_centro() - G.pg.cam.global_position; return v.length() < 50.0 and v.normalized().dot(-G.pg.cam.global_basis.z) > 0.64

# ---------- insieme agli amici
func ritratto() -> Array:
	## com'e' adesso, per chi lo guarda da un altro computer
	var a := 0; if anim and an != "": a = anim.get_animation_list().find(an) + 1
	return [uid, tipo, global_position, _yaw, a, clampf(vita / maxf(vita0, 1.0), 0.0, 1.0), grande, (1 if gelato > 0.0 else 0) | (2 if brucia > 0.0 else 0) | (4 if tempra > 0.0 else 0) | (8 if tipo == "granchio" and mod.sotto > 0.5 else 0) | (16 if fase == "dorme" else 0), nome, float(mod.vel) if tipo == "granchio" else (anim.speed_scale if anim else 1.0)]
func specchia(q: Array) -> void:
	_ult_v = int(Engine.get_process_frames() * 41.6667); _arr = [q[2], q[3]]; vita = vita0 * clampf(q[5], 0.0, 1.0); var s: int = q[7]; gelato = 0.3 if s & 1 else 0.0; tempra = 0.3 if s & 4 else 0.0; brucia = 0.3 if s & 2 else 0.0
	if tipo == "granchio": mod.vel = clampf(q[9], 0.0, 1.0); mod.sotto = 1.0 if s & 8 else 0.0
	elif anim:
		var l := anim.get_animation_list(); var k: int = q[4] - 1; if k >= 0 and k < l.size(): anima(l[k])
		anim.speed_scale = clampf(q[9], 0.0, 2.0)
	if (q[2] as Vector3).distance_to(global_position) > 14.0: global_position = q[2]
func _riflesso(dt: float) -> void:
	if int(Engine.get_process_frames() * 41.6667) - _ult_v > 1600: svanisci(); return
	if _arr.is_empty(): return
	global_position = global_position.lerp(_arr[0], 1.0 - exp(-dt * 9.0)); _yaw = lerp_angle(_yaw, _arr[1], 1.0 - exp(-dt * 9.0)); mod.rotation.y = _yaw
	var k := 1 if gelato > 0.0 else (2 if tempra > 0.0 else (3 if brucia > 0.0 else 0)); if k != _velo: _velo = k; for m in _maglie: if is_instance_valid(m): m.material_overlay = _strato(k)
	if global_position.distance_to(G.pg.global_position) < 30.0: G.suono.combatti = maxf(G.suono.combatti, 3.0)
func aiutato(chi: int, cosa: String, a: Array) -> void:
	## un amico l'ha colpito dal suo computer
	match cosa:
		"danno": if a.size() == 3 and a[0] is float and is_finite(a[0]) and a[1] is String and a[2] is Vector3 and (a[2] as Vector3).is_finite(): _chi_ult = chi; danno(clampf(a[0], 0.0, 160.0), a[1], a[2]); _chi_ult = 0
		"gela", "lega", "accendi", "solleva": if a.size() == 1 and a[0] is float and is_finite(a[0]): _chi_ult = chi; call(cosa, clampf(a[0], 0.0, 12.0))
		"spingi": if a.size() == 1 and a[0] is Vector3 and (a[0] as Vector3).is_finite(): spingi((a[0] as Vector3).limit_length(24.0))
func cade(mio: bool) -> void:
	## il riflesso se ne va come se n'e' andato l'originale; chi l'ha finito ne ha il merito
	if mio: Arte.sconfitta(tipo); G.dati["sconfitti"] = int(G.dati.get("sconfitti", 0)) + 1; G.pg.mana = minf(G.pg.mana + 18.0, G.pg.mana_max); G.pg.vita = minf(G.pg.vita + 6.0, G.pg.vita_max); G.ui.segno_colpo(true, 1.0); if randf() < 0.45: G.gioco.monete(randi_range(1, 4))
	if mat_ombra:
		G.suono.qui("s_dissolvi", pos_centro(), 1); Fx.emetti(get_parent(), {"pos": pos_centro(), "una": true, "espl": 0.5, "n": 60, "vita": 1.7, "m": Fx.mat(3, 3.0), "dim": 0.10, "vel": 0.6, "vel2": 2.2, "forma": 0.6 * d.scala, "grav": Vector3(0, 1.4, 0), "turb": 1.6, "col": [Color(0.8, 0.6, 1, 1), Color(0.5, 0.25, 1, 1), Color(0.3, 0.1, 0.8, 0)]}); svanisci(); return
	morto = true; if tipo == "granchio": mod.sotto = 1.0; mod.vel = 0.0
	elif anim: anim.speed_scale = 1.0; _anim(4, 1.0, true)
	var t := create_tween(); t.tween_interval(2.6); t.tween_property(mod, "position:y", -1.4, 1.5); t.tween_callback(queue_free)

func _process(dt: float) -> void:
	if padrone != 0 and not morto and G.gioco.in_gioco: _riflesso(dt)
	if _lam > 0.0: _lam = maxf(_lam - dt * 5.0, 0.0); if mat_ombra: mat_ombra.set_shader_parameter("colpo", _lam * 0.6)
	if morto or not G.gioco.in_gioco or padrone != 0: return
	_stati(dt); _att -= dt
	if morto: return
	if anim: anim.speed_scale = 0.05 if gelato > 0.0 else 1.0
	if tipo == "drago": _drago(dt); return
	_preda = G.insieme.preda(global_position) if G.insieme and not G.insieme.amici.is_empty() else 0; var altri: bool = _preda != 0
	var g: Vector3 = G.insieme.amici[_preda].nodo.global_position if altri else G.pg.global_position; var v := g - global_position; var dist := v.length(); var pf: bool = not altri and (G.pg.fermo or G.pg.vita <= 0.0); var vede: bool = dist < d.vista * (1.6 if arrabbiato else (0.5 if not altri and G.erbario.ha("gatto") else 1.0)) and not pf and (altri or (not G.pg.modo in ["barca", "bordo"] and G.magia.nascosto <= 0.0))
	if vede and scena == "" and G.nemici.sicuro(g) and not arrabbiato: vede = false
	if vede and not _visto and dist < 24.0: _visto = true; Arte.incontra(tipo); _verso_suo(2.0)
	if nome != "" and tipo != "golem" and vede and dist < 34.0 and G.ui.rivale.is_empty(): _targa()
	if tipo == "golem": _golem(dt, v, dist, vede); return
	if tipo == "vespa": _vespa(dt, v, dist, vede); return
	var vel := 0.0; var dir := Vector3.ZERO; var frena := 0.0 if gelato > 0.0 or stordito > 0.0 or _colp > 0.2 or _su > 0.0 else 1.0; if legato > 0.0 and Arte.grado("nexus") >= 3: frena *= 0.5
	if tipo == "granchio" and mod.sotto > 0.5:
		frena = 0.0
		if _tasso.is_empty() or _tasso[0] <= 0.0: mod.sotto = 0.0
		else: _tasso[0] -= dt
	if tipo == "spaventapasseri" and vede:
		# si muove solo quando non lo guardi
		if _sveglio <= 0.0 and _osservato(): anim.speed_scale = 0.0; _v = Vector3.ZERO; _spinta = Vector3.ZERO; G.suono.combatti = maxf(G.suono.combatti, 3.0); return
	if vede:
		G.suono.combatti = maxf(G.suono.combatti, 5.0); dir = Vector3(v.x, 0, v.z).normalized(); var att := 2.1 * maxf(d.scala, 1.0) if d.tiro > 0.0 else 1.7 * maxf(grande, 1.0)
		if _blocca > 0.0: _blocca -= dt
		elif tipo == "serpente" and dist > att and dist < 4.6 and _att <= 0.0 and frena > 0.0: _att = 2.4; _blocca = 0.75; _anim(3, 1.3, true); _spinta = dir * 11.0; get_tree().create_timer(0.30).timeout.connect(_morsi)
		elif dist < att:
			if _att <= 0.0 and frena > 0.0: _att = 1.5; _blocca = 0.7; _anim(3, 1.4, true); get_tree().create_timer(0.34).timeout.connect(_morsi)
		elif d.tiro > 0.0 and dist < d.tiro and dist > att * 1.6 and _att <= 0.0 and frena > 0.5:
			_att = randf_range(2.0, 3.4); _blocca = 0.9; _anim(3, 1.2, true); _carica(); get_tree().create_timer(0.45).timeout.connect(_tira)
		else: vel = d.vel if dist > att * 0.85 else 0.0
		if d.tiro > 0.0 and dist < d.tiro * 0.55 and dist > att * 1.3: dir = (dir + dir.cross(Vector3.UP) * sin(_casa.x + int(Engine.get_process_frames() * 41.6667) * 0.0006) * 0.9).normalized(); vel *= 0.75
		if tipo == "affogato": vel *= 1.0 if dist > 7.0 else 1.75
		if tipo == "serpente" and _att > 1.2: dir = -dir; vel = d.vel
	else:
		_tm -= dt; if _blocca > 0.0: _blocca -= dt
		if _tm <= 0.0: _tm = randf_range(3, 8); var a := randf() * TAU; _meta = _casa + Vector3(cos(a), 0, sin(a)) * randf_range(2, 9)
		var w := _meta - global_position; w.y = 0; if w.length() > 1.0 and tipo != "spaventapasseri" and _blocca <= 0.0: dir = w.normalized(); vel = d.vel * 0.35
	# evita di ammucchiarsi
	for e in G.nemici.vivi: if is_instance_valid(e) and e != self and not e.morto: var s: Vector3 = global_position - e.global_position; s.y = 0; if s.length() < 1.6 and s.length() > 0.01: dir += s.normalized() * 0.6
	_v = _v.lerp(dir * vel * frena, 1.0 - exp(-dt * 5.0)); _spinta = _spinta.lerp(Vector3.ZERO, 1.0 - exp(-dt * 4.0)); _sposta(global_position + (_v + _spinta) * dt, dt)
	var gira := Vector3(v.x, 0, v.z) if vede else _v
	if tipo == "granchio" and vede and dist > 3.6: gira = gira.rotated(Vector3.UP, 1.15)       # corre di lato
	if gira.length() > 0.3 and gelato <= 0.0: _yaw = lerp_angle(_yaw, atan2(gira.x, gira.z), 1.0 - exp(-dt * 7.0)); mod.rotation.y = _yaw
	if _blocca <= 0.0 and _colp <= 0.0 and _su <= 0.0: var s := _v.length(); _anim(0 if s < 0.4 else (1 if s < 3.4 or mat_ombra else 2), 1.0 if s < 3.4 else 1.3)
	if tipo == "spaventapasseri" and _v.length() < 0.4 and _blocca <= 0.0 and an != "" and _colp <= 0.0: an = ""; anim.stop(); (mod.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).reset_bone_poses()

func _sposta(np: Vector3, dt: float, su := 0.0) -> void:
	var y: float = G.alt(np.x, np.z)
	if y < (0.05 if tipo not in ["affogato", "granchio"] else -1.1) and G.mondo.bioma(np.x, np.z).g < 0.3: np = global_position; y = G.alt(np.x, np.z)
	if G.in_scuola(): np = _muri(np); y = np.y
	var salto := sin(PI * clampf(1.0 - _su / _su0, 0.0, 1.0)) * 2.4 if _su > 0.0 else 0.0
	np.y = G.segui(global_position.y, maxf(y, -0.1 if tipo not in ["affogato", "granchio"] else -1.1) + su + salto + (0.12 + sin(int(Engine.get_process_frames() * 41.6667) * 0.002 + _casa.x) * 0.10 if mat_ombra else 0.0), 12, dt); global_position = np

func _carica() -> void:
	## un attimo di luce nella mano prima del colpo: il segnale per schivare
	Fx.emetti(self, {"pos": Vector3(0, d.alto + 0.35, 0), "una": true, "espl": 0.0, "n": 18, "vita": 0.4, "m": Fx.mat(3, 3.2), "dim": 0.10, "vel": 0.2, "forma": 0.9, "radiale": -9.0, "col": [Color(0.7, 0.4, 1.0, 0), Color(0.75, 0.5, 1.0), Color.WHITE]})

func _muri(np: Vector3) -> Vector3:
	## dentro la scuola: non si attraversano pareti e colonne, e si segue il pavimento vero
	var sp := get_world_3d().direct_space_state; var o := global_position + Vector3.UP * 0.9; var m := Vector3(np.x - global_position.x, 0, np.z - global_position.z); var l := m.length()
	if l > 0.0001:
		var q := PhysicsRayQueryParameters3D.create(o, o + m / l * (l + 0.55), 1); var r := sp.intersect_ray(q)
		if r: var n := Vector3(r.normal.x, 0, r.normal.z).normalized(); m = m.slide(n) + n * 0.02; q = PhysicsRayQueryParameters3D.create(o, o + m.normalized() * (m.length() + 0.5), 1); if sp.intersect_ray(q): m = Vector3.ZERO
	var p := global_position + m; var g := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 4.0, 1); var s := sp.intersect_ray(g)
	return Vector3(p.x, s.position.y if s else global_position.y, p.z) if s else global_position

func _morsi() -> void:
	if morto or not is_inside_tree() or gelato > 0.0 or stordito > 0.0 or (tipo == "granchio" and mod.sotto > 0.5): return
	_verso_suo(-2.0)
	if _preda != 0:
		var n = G.insieme.amici.get(_preda, {}).get("nodo"); if is_instance_valid(n) and n.global_position.distance_to(global_position) < (2.9 * maxf(d.scala, 1.0) if d.tiro > 0 else 2.6 * maxf(grande, 1.0)): G.insieme.morso(_preda, d.danno * sqrt(grande), global_position)
		return
	if G.pg.global_position.distance_to(global_position) < (2.7 * maxf(d.scala, 1.0) if d.tiro > 0 else 2.4 * maxf(grande, 1.0)):
		if tipo == "serpente" and G.pg.intoccabile <= 0.0 and not G.magia.scudo_attivo(): G.pg.veleno = 5.0
		G.pg.colpisci(d.danno * sqrt(grande), global_position)

func _tira() -> void:
	if morto or not is_inside_tree() or gelato > 0.0 or stordito > 0.0: return
	var o := pos_centro() + Vector3(0, 0.3, 0); var am = G.insieme.amici.get(_preda, {}).get("nodo") if _preda != 0 else null; var g: Vector3 = (am.global_position + Vector3(0, 1.0, 0) + am.vel * 0.25) if is_instance_valid(am) else (G.pg.global_position + Vector3(0, 1.0, 0) + G.pg.velocity * 0.25); G.suono.qui("s_vis_lancio", o, -3, 0.7); G.magia.dardo_nemico(o, (g - o).normalized(), d.danno * 0.8); if tipo == "signore": for a in [-0.2, 0.2]: G.magia.dardo_nemico(o, (g - o).normalized().rotated(Vector3.UP, a), d.danno * 0.6)

const VERSI := {"affogato": ["s_affogato", 1.0], "spaventapasseri": ["s_paglia", 1.0], "granchio": ["s_granchio", 1.0], "vespa": ["s_vespa", 1.0], "serpente": ["s_serpente", 1.0], "lupo": ["s_lupo", 1.0], "ragno": ["s_ragno", 1.0]}
var _t_verso := 0
func _verso_suo(v: float) -> void:
	if not VERSI.has(tipo) or Engine.get_physics_frames() - _t_verso < 70 or (tipo == "lupo" and v < 0.0): return
	_t_verso = Engine.get_physics_frames(); G.suono.qui(VERSI[tipo][0], global_position, v, float(VERSI[tipo][1]) / sqrt(grande) * randf_range(0.93, 1.07), 11.0)

# ---------- la vespa: gira attorno, poi scende in picchiata; il vento la butta a terra
func _vespa(dt: float, v: Vector3, dist: float, vede: bool) -> void:
	_tf -= dt; if fase == "": fase = "gira"; _tf = randf_range(1.0, 2.5)
	if (travolto > 0.0 or gelato > 0.0 or stordito > 0.0) and fase != "terra": _fase("terra", 2.6); G.suono.qui("s_atterra", global_position, -6, 1.5)
	var mira_y := 1.75 + sin(int(Engine.get_process_frames() * 41.6667) * 0.004 + _casa.x) * 0.35; var dir := Vector3.ZERO; var vel: float = d.vel; var piano := Vector3(v.x, 0, v.z)
	match fase:
		"terra": mira_y = 0.12; vel = 0.0; mod.rotation.z = lerp_angle(mod.rotation.z, 1.3, dt * 6.0); if _tf <= 0.0 and gelato <= 0.0: _fase("gira", 1.6); mod.rotation.z = 0.0
		"picchia":
			mira_y = 0.55; dir = piano.normalized(); vel *= 1.45
			if piano.length() < 1.5 and _att <= 0.0:
				_anim(3, 1.4, true); if G.pg.global_position.distance_to(global_position) < 2.6: G.pg.colpisci(d.danno * sqrt(grande), global_position)
				_fase("gira", randf_range(1.6, 3.2)); _att = 2.0
			elif _tf <= 0.0: _fase("gira", 1.5)
		_:
			if vede:
				G.suono.combatti = maxf(G.suono.combatti, 4.0); var r := piano.normalized(); dir = (r.cross(Vector3.UP) * (1.0 if int(_casa.x * 7.0) % 2 == 0 else -1.0) + r * clampf((piano.length() - 5.5) * 0.5, -1.0, 1.0)).normalized(); vel *= 0.7; if _tf <= 0.0 and piano.length() < 13.0: _fase("picchia", 1.7); G.suono.qui("s_vespa", global_position, 0, 1.1, 15)
			else:
				var w := _meta - global_position; w.y = 0; if w.length() < 1.0 or _tm <= 0.0: _tm = randf_range(3, 7); var a := randf() * TAU; _meta = _casa + Vector3(cos(a), 0, sin(a)) * randf_range(3, 9)
				_tm -= dt; dir = w.normalized(); vel *= 0.25
	alt_volo = G.segui(alt_volo, mira_y, 3.2 if fase != "terra" else 6.0, dt); _v = _v.lerp(dir * vel, 1.0 - exp(-dt * 3.0)); _spinta = _spinta.lerp(Vector3.ZERO, 1.0 - exp(-dt * 3.0)); _sposta(global_position + (_v + _spinta) * dt, dt, alt_volo)
	var gi := piano if vede else _v; if gi.length() > 0.3 and fase != "terra": _yaw = lerp_angle(_yaw, atan2(gi.x, gi.z), 1.0 - exp(-dt * 6.0)); mod.rotation.y = _yaw
	if fase != "picchia" and _att < 1.4: _anim(0)

# ---------- il guardiano di pietra
func _desta() -> void:
	_fase("desta", 1.7); arrabbiato = true; anima("morto_sorge", 1.1, true); G.suono.qui("s_golem", global_position, 8, 1.0, 34); G.pg.scossa = maxf(G.pg.scossa, 0.5); Arte.incontra(tipo); _polvere(3.0)
	if nome == "": nome = "Guardiano di pietra"
	_targa()
func _targa() -> void:
	G.ui.rivale = {"nome": nome, "vita": func(): return vita / vita0 if is_instance_valid(self) and not morto else 0.0, "col": Color(0.85, 0.5, 0.2), "sotto": ""}
func _polvere(r: float) -> void: Fx.emetti(get_parent(), {"pos": global_position + Vector3(0, 0.2, 0), "una": true, "n": 24, "vita": 1.5, "m": Fx.mat_fumo(), "dim": 2.6, "vel": 3.5 * r / 3.0, "vel2": 7.5 * r / 3.0, "anello": 1.2, "damp": 5.0, "spread": 85, "col": [Color(0.62, 0.58, 0.5, 0), Color(0.62, 0.58, 0.5, 0.55), Color(0.62, 0.58, 0.5, 0)], "anim": true, "aabb": 14.0})
func _golem(dt: float, v: Vector3, dist: float, vede: bool) -> void:
	_tf -= dt; var piano := Vector3(v.x, 0, v.z); var dir := Vector3.ZERO; var lento := 0.4 if gelato > 0.0 else 1.0; if anim: anim.speed_scale = lento
	match fase:
		"dorme":
			if vede and dist < d.vista: _desta()
			return
		"desta": _verso(piano, dt, 2.0); if _tf <= 0.0: _fase("insegue", 0.0); _att = 0.8
		"insegue":
			_verso(piano, dt, 2.2); anima("cammina", 0.8)
			if dist > 60.0 or (not vede and dist > 40.0): _riposa(); return
			if dist > 3.4 * grande: dir = piano.normalized()
			if _att <= 0.0 and vede:
				if dist < 5.0 * grande: _fase("pugno", 1.9); anima("attacca", 0.62, true)
				elif dist < 34.0 and dist > 9.0: _fase("lancia", 1.8); anima("raccoglie", 1.1, true)
		"pugno":
			if _tf > 1.0: _verso(piano, dt, 2.0)
			if _tf <= 1.05 and _att <= 0.0:
				_att = 2.6; var p := global_position + Vector3(sin(_yaw), 0, cos(_yaw)) * 1.6 * grande; G.suono.qui("s_scoppio", p, 6, 0.5, 30); G.pg.scossa = maxf(G.pg.scossa, 0.8); _polvere(6.0); G.magia._anello(p + Vector3(0, 0.3, 0), Vector3.UP, Color(1.0, 0.7, 0.35), 5.0)
				# l'onda corre rasoterra: chi salta non la sente
				if G.pg.global_position.distance_to(p) < 6.2 * grande:
					if G.pg.is_on_floor() or G.pg.global_position.distance_to(p) < 2.0: G.pg.colpisci(d.danno * sqrt(grande), p)
					else: G.ui.segnala("Saltata!", Color(0.8, 0.95, 1.0)); G.pg.mana = minf(G.pg.mana + 12.0, G.pg.mana_max)
			if _tf <= 0.0: _fase("insegue", 0.0); _att = randf_range(0.9, 1.7)
		"lancia":
			_verso(piano, dt, 2.5)
			if _tf <= 0.75 and _att <= 0.0: _att = 3.2; var o := global_position + Vector3(0, 3.6 * grande, 0) + Vector3(sin(_yaw), 0, cos(_yaw)) * 1.5; var g: Vector3 = G.pg.global_position + Vector3(0, 1.0, 0) + G.pg.velocity * 0.45; var c: Dictionary = G.magia._dardo("masso", 19.0, d.danno * 0.8, o, (g - o).normalized(), false, Color(0.8, 0.55, 0.3), 0.01); var ro := Bestie._p(c.nodo, Mats.maglia("natura/rocciaB"), Vector3.ZERO, Vector3(randf() * 3, randf() * 3, 0), Vector3.ONE * 0.8); ro.material_override = Bestie._roc; ro.create_tween().tween_property(ro, "rotation", Vector3(9, 6, 4), 3.0).as_relative(); G.suono.qui("s_vis_lancio", o, 4, 0.5, 25)
			if _tf <= 0.0: _fase("insegue", 0.0); _att = randf_range(1.4, 2.6)
		"barcolla": if _tf <= 0.0: _fase("insegue", 0.0); _att = 0.9
	_v = _v.lerp(dir * d.vel * lento, 1.0 - exp(-dt * 3.0)); _sposta(global_position + _v * dt, dt)
func _riposa() -> void: fase = "dorme"; vita = vita0; arrabbiato = false; anima("inginocchia"); if G.ui.rivale.get("nome", "") == nome: G.ui.rivale = {}
func _crolla() -> void:
	## torna a essere un mucchio di sassi
	G.ui.rivale = {}; G.suono.qui("s_pietra", global_position, 8, 0.6, 30); G.pg.scossa = maxf(G.pg.scossa, 0.7); _polvere(5.0)
	for at in mod.find_children("*", "BoneAttachment3D", true, false):
		var m: MeshInstance3D = at.get_child(0) if at.get_child_count() > 0 else null
		if m == null: continue
		var b := RigidBody3D.new(); b.mass = 40; b.collision_layer = 4; b.collision_mask = 1 | 4; get_parent().add_child(b); b.global_position = m.to_global(m.mesh.get_aabb().get_center()); var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.36 * grande; c.shape = s; b.add_child(c); m.reparent(b); b.add_to_group("mobili"); b.linear_velocity = Vector3(randf_range(-3, 3), randf_range(1, 4), randf_range(-3, 3)); b.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)); var t := b.create_tween(); t.tween_interval(randf_range(14.0, 20.0)); t.tween_property(m, "scale", m.scale * 0.01, 0.8); t.tween_callback(b.queue_free)
	queue_free.call_deferred()

# ---------- la dragonessa: vola in cerchio, atterra, soffia fuoco, carica
func _drago(dt: float) -> void:
	_tf -= dt; var g: Vector3 = G.pg.global_position; var v := g - global_position; v.y = 0; var dist := v.length(); var y: float = G.alt(global_position.x, global_position.z)
	if fase == "": fase = "attesa"; _tf = 1.0
	G.suono.combatti = 6.0
	match fase:
		"attesa":
			anima("fermo"); _verso(v, dt, 2.5)
			if _tf <= 0.0:
				var r := randf()
				if dist < 11.0 and r < 0.6: _fase("morso", 1.3)
				elif r < 0.72: _fase("soffio", 3.4)
				elif r < 0.86: _fase("carica", 2.2)
				else: _fase("decolla", 1.4)
		"resa":
			alt_volo = G.segui(alt_volo, 0.0, 1.8, dt); anima("atterra" if alt_volo > 0.9 else "fermo", 0.6); _verso(v, dt, 1.4); G.suono.combatti = 0.0
		"morso":
			if _att <= 0.0: _att = 2.0; anima("attacca", 1.2, true); get_tree().create_timer(0.5).timeout.connect(func(): if not morto and G.pg.global_position.distance_to(bocca()) < 5.2: G.pg.colpisci(d.danno, global_position))
			if _tf <= 0.0: _fase("attesa", randf_range(0.7, 1.5))
		"soffio":
			_verso(v, dt, 1.3)
			if an != "fuoco": anima("fuoco", 0.9, true); G.suono.qui("s_ruggito", bocca(), 4, 1.15, 25); get_tree().create_timer(0.7).timeout.connect(_fiato)
			if _tf < 2.6 and _tf > 0.6 and _att <= 0.0: _att = 0.28; var fd := Vector3(sin(_yaw), 0, cos(_yaw)); var w: Vector3 = G.pg.global_position - bocca(); w.y = 0; if w.length() < 21.0 and w.normalized().dot(fd) > 0.88: G.pg.colpisci(6.5, bocca())
			if _tf <= 0.0: _fase("attesa", randf_range(1.2, 2.2))
		"carica":
			anima("cammina", 2.4); _verso(v, dt, 1.6); global_position += Vector3(sin(_yaw), 0, cos(_yaw)) * 11.0 * dt * (0.3 if gelato > 0 else 1.0)
			if dist < 5.0 and _att <= 0.0: _att = 1.5; G.pg.colpisci(d.danno * 0.9, global_position)
			if _tf <= 0.0 or global_position.distance_to(_casa) > 34.0: _fase("attesa", 1.4)
		"decolla":
			anima("vola", 1.2); alt_volo = G.segui(alt_volo, 13.0, 1.3, dt); if _tf <= 0.0: _fase("giro", randf_range(6.0, 9.0)); _meta = global_position
		"giro":
			anima("vola"); alt_volo = G.segui(alt_volo, 13.0, 1.3, dt); var a := atan2(global_position.x - _casa.x, global_position.z - _casa.z) + dt * 0.55; var p := _casa + Vector3(sin(a), 0, cos(a)) * 27.0; var w := p - global_position; w.y = 0; global_position += w.limit_length(13.0 * dt) ; _verso(Vector3(cos(a), 0, -sin(a)), dt, 3.0)
			if _att <= 0.0: _att = 1.5; var o := bocca(); G.suono.qui("s_ignis", o, 2, 0.7, 20); G.magia.dardo_nemico(o, (g + Vector3(0, 0.6, 0) + G.pg.velocity * 0.5 - o).normalized(), 15.0, 20.0); G.suono.qui("s_ali", global_position, 0, 0.8, 25)
			if _tf <= 0.0: _fase("scende", 2.0)
		"scende":
			anima("atterra", 0.8); alt_volo = G.segui(alt_volo, 0.0, 2.4, dt); var w := _casa + (g - _casa).limit_length(12.0) - global_position; w.y = 0; if dist > 8.0: global_position += w.limit_length(6.0 * dt)
			if _tf <= 0.0: alt_volo = 0.0; G.pg.scossa = 0.6; G.suono.qui("s_scoppio", global_position, 3, 0.6, 25); Fx.emetti(get_parent(), {"pos": global_position, "una": true, "n": 26, "vita": 1.6, "m": Fx.mat_fumo(), "dim": 3.2, "vel": 5.0, "vel2": 9.0, "anello": 2.0, "damp": 6.0, "spread": 90, "col": [Color(0.7, 0.72, 0.76, 0), Color(0.7, 0.72, 0.76, 0.5), Color(0.7, 0.72, 0.76, 0)], "anim": true}); _fase("attesa", 2.6)
	global_position.y = G.segui(global_position.y, y + alt_volo, 8, dt); var fd := Vector3(sin(_yaw), 0, cos(_yaw)); mod.rotation.y = _yaw
	var co := global_position - _casa; co.y = 0; if co.length() > 40.0: var k := _casa + co.normalized() * 40.0; global_position.x = k.x; global_position.z = k.z

func _fase(f: String, t: float) -> void: fase = f; _tf = t; _att = 0.0
func _verso(v: Vector3, dt: float, k: float) -> void: if v.length() > 0.1: _yaw = lerp_angle(_yaw, atan2(v.x, v.z), 1.0 - exp(-dt * k * (0.3 if gelato > 0 else 1.0)))
func bocca() -> Vector3: return global_position + Vector3(sin(_yaw), 0, cos(_yaw)) * 6.4 + Vector3(0, 2.6, 0)
func _fiato() -> void:
	if morto or fase != "soffio": return
	G.suono.qui("s_soffio", bocca(), 5, 1.0, 25); var dd := Vector3(sin(_yaw), -0.14, cos(_yaw)); var n := Node3D.new(); add_child(n); n.global_position = bocca()
	var p := Fx.emetti(n, {"n": 90, "vita": 0.95, "m": Fx.mat_fiamma(1.15, 0.80, 5.0), "dim": 2.4, "vel": 16.0, "vel2": 22.0, "dir": dd, "spread": 9, "col": [Color(1, 0.42, 0.08, 1.0), Color(1, 0.24, 0.03, 0.95), Color(0.40, 0.05, 0.01, 0)], "scala": [0.3, 1.0, 1.7], "anim": true, "aabb": 30.0}); G.luoghi.luce(n, dd * 6, Color(1, 0.5, 0.2), 5.0, 22.0, true, true)
	n.create_tween().tween_callback(n.queue_free).set_delay(3.2); p.create_tween().tween_property(p, "emitting", false, 0.0).set_delay(1.9)
