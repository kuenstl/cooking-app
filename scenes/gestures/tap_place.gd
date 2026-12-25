extends GestureBase
## Tap: the ingredient hops onto the board. Tapping the ingredient or the board both work.

const TOLERANCE := 70.0

var _food: FoodStack


func _build() -> void:
	_food = _add_food([step.ingredient_image], SOURCE_RECT)


func _touch_down(_finger: int, at: Vector2) -> void:
	if SOURCE_RECT.grow(TOLERANCE).has_point(at) or BOARD_RECT.has_point(at):
		_finish()
	else:
		Sfx.play("knopf")
		_wiggle(_food)


func _hint_points() -> PackedVector2Array:
	return [SOURCE_RECT.get_center()]


func _play_finish() -> void:
	Sfx.play("knopf")
	_food.rotation = 0.0
	var peak := Rect2(FOOD_RECT.position - Vector2(170, 190), FOOD_RECT.size)
	var tween := create_tween()
	tween.tween_property(_food, "position", peak.position, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_food, "size", peak.size, 0.28)
	tween.tween_property(_food, "position", FOOD_RECT.position, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(Sfx.play.bind("plumps"))
	tween.tween_callback(func() -> void: _food.pivot_offset = _food.size * Vector2(0.5, 0.9))
	tween.tween_property(_food, "scale", Vector2(1.05, 0.92), 0.08)
	tween.tween_property(_food, "scale", Vector2.ONE, 0.16)
	await tween.finished
