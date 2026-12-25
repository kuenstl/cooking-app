class_name StepDots
extends Control
## One dot per step. The dot of the current step fills up while she works.

const RADIUS := 17.0
const GAP := 58.0
const OUTLINE := Color("4b2a1e")
const FILL := Color("6dbb4a")

var count := 0
var current := 0
var value := 0.0


func show_step(new_count: int, new_current: int) -> void:
	count = new_count
	current = new_current
	value = 0.0
	custom_minimum_size = Vector2(GAP * count, RADIUS * 2.0 + 10.0)
	queue_redraw()


func set_value(new_value: float) -> void:
	value = new_value
	queue_redraw()


func _draw() -> void:
	for i in count:
		var centre := Vector2(GAP * (i + 0.5), size.y / 2.0)
		draw_circle(centre, RADIUS + 5.0, OUTLINE, true, -1.0, true)
		draw_circle(centre, RADIUS, Color.WHITE, true, -1.0, true)
		var filled := 1.0 if i < current else (value if i == current else 0.0)
		if filled >= 1.0:
			draw_circle(centre, RADIUS, FILL, true, -1.0, true)
		elif filled > 0.01:
			var pie: PackedVector2Array = [centre]
			for k in 25:
				pie.append(centre + Vector2.from_angle(-PI / 2.0 + TAU * filled * k / 24.0) * RADIUS)
			draw_colored_polygon(pie, FILL)
