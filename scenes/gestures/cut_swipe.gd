extends SwipeSections
## Cut: every swipe across the ingredient swaps one section for ready-made pieces.


func _init() -> void:
	swipe_axis = Vector2.DOWN
	swipe_length = 90.0


func _section_done(_at: Vector2) -> void:
	Sfx.play("schnitt", 0.08)


func _hop(value: float) -> Vector2:
	return Vector2(0, -34.0 * sin(value * PI))
