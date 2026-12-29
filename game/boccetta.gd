extends Control
## Una boccetta disegnata: vetro, tappo e un liquido del suo colore.
var col := Color.WHITE
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_vertical = Control.SIZE_SHRINK_CENTER
func _draw() -> void:
	var h := minf(size.y, size.x * 1.7); var w := h / 1.7; var o := (size - Vector2(w, h)) * 0.5; var c := o + Vector2(w * 0.5, h * 0.68); var r := w * 0.46
	draw_rect(Rect2(o + Vector2(w * 0.34, h * 0.16), Vector2(w * 0.32, h * 0.26)), Color(0.75, 0.88, 0.95, 0.35)); draw_circle(c, r, Color(0.75, 0.88, 0.95, 0.28), true, -1, true)
	var l := PackedVector2Array(); for i in 25: var a := lerpf(-0.18, PI + 0.18, i / 24.0); l.append(c + Vector2(cos(a), sin(a)) * r * 0.86)
	draw_colored_polygon(l, col); draw_arc(c, r, 0, TAU, 32, Color(1, 1, 1, 0.55), 1.4, true); draw_circle(c + Vector2(-r * 0.38, -r * 0.30), r * 0.16, Color(1, 1, 1, 0.75), true, -1, true)
	draw_rect(Rect2(o + Vector2(w * 0.30, h * 0.04), Vector2(w * 0.40, h * 0.14)), Color(0.62, 0.42, 0.24)); draw_line(o + Vector2(w * 0.28, h * 0.19), o + Vector2(w * 0.72, h * 0.19), Color(1, 1, 1, 0.5), 1.4, true)
