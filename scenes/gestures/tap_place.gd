extends GestureBase
## Tap: the ingredient hops onto the board, or into the bowl if "base_images" shows one.
## Tapping the ingredient or the board both work.

const TOLERANCE := 70.0

var _target: FoodStack
var _food: FoodStack


func _build() -> void:
	if not step.base_images.is_empty():
		_target = _add_food(step.base_images, FOOD_RECT)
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
	if _target == null:
		await _hop_to(FOOD_RECT, Vector2(170, 190))
		_food.pivot_offset = _food.size * Vector2(0.5, 0.9)
		var tween := create_tween()
		tween.tween_property(_food, "scale", Vector2(1.05, 0.92), 0.08)
		tween.tween_property(_food, "scale", Vector2.ONE, 0.16)
		await tween.finished
	else:
		var small := Rect2(FOOD_RECT.get_center() - Vector2(130, 130), Vector2(260, 260))
		await _hop_to(small, Vector2(120, 330))
		create_tween().tween_property(_food, "modulate:a", 0.0, 0.35)
		await _blend_into_result(_target)


func _hop_to(place: Rect2, peak: Vector2) -> void:
	var tween := create_tween()
	tween.tween_property(_food, "position", place.position - peak, 0.28) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_food, "size", place.size, 0.28)
	tween.tween_property(_food, "position", place.position, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(Sfx.play.bind("plumps"))
	await tween.finished
