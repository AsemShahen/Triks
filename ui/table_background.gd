class_name TableBackground
extends Control
## Radial felt gradient drawn in code.


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, UiKit.BG)

	var center := size * 0.5
	var radius := maxf(size.x, size.y) * 0.72
	var steps := 26
	for i in range(steps, 0, -1):
		var t := float(i) / float(steps)
		var col := Color("#1d7150").lerp(UiKit.BG, t)
		draw_circle(center, radius * t, col)

	# Soft gold ring around the playing area.
	var ring := UiKit.GOLD
	ring.a = 0.06
	draw_arc(center, minf(size.x, size.y) * 0.40, 0.0, TAU, 96, ring, 2.0)
