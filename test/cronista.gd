extends Node
## Segna i fotogrammi lenti (solo lavoro del processore): dove si era e quanto sono durati.
const G = preload("res://game/g.gd")
var soglia := 12.0
var _u := 0
var _n := 0
var _pc := [0, 0, 0, 0, 0]      # effetti preparati dal motore fino al fotogramma prima
var tutti := PackedFloat32Array()
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = -1000
func _process(_dt: float) -> void:
	var ora := Time.get_ticks_usec(); var ms := (ora - _u) / 1000.0; _u = ora; _n += 1
	if G.gioco == null or not G.gioco.in_gioco or _n < 5: return
	tutti.append(ms)
	var c := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION].map(func(x): return int(Performance.get_monitor(x))); var di := []; for i in 5: di.append(c[i] - _pc[i])
	_pc = c
	if ms > soglia: print("EFFETTI ", di, " magia ", G.magia.scelto, " figli ", G.magia.get_children().slice(-6).map(func(x): return x.get_class()))
	if ms > soglia: print("LENTO %6.1f ms  fot %d  %s  %s  tappa %s  %s%s  nodi %d" % [ms, _n, G.scuola.dentro if G.in_scuola() else G.mondo.nome + " " + str(G.pg.global_position.snapped(Vector3.ONE)), G.pg.modo, G.dati.get("tappa", ""), "nero " if G.ui.velo.color.a > 0.9 else "", "scena" if G.regia.attiva else "", Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
func fine() -> void:
	var t := tutti.duplicate(); t.sort(); var n := t.size(); if n > 0: print("LENTO totale %d  mediana %.2f  99%% %.2f  99.9%% %.2f  max %.1f" % [n, t[n / 2], t[int(n * 0.99)], t[int(n * 0.999)], t[n - 1]])
