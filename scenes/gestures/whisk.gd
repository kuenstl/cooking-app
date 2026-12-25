extends "res://scenes/gestures/stir.gd"
## Whisk: beating back and forth makes the foam grow. Any movement inside the bowl helps, like in "stir".

const BUBBLE_DISTANCE := 90.0
const SMALLEST := 0.35

var _until_bubble := 0.0


func _touch_move(finger: int, from: Vector2, to: Vector2) -> void:
	super(finger, from, to)
	_until_bubble += from.distance_to(to)
	if _until_bubble > BUBBLE_DISTANCE and _food.is_on_food(to - _food.position):
		_until_bubble = 0.0
		_pop_bubble(to + Vector2(randf_range(-70, 70), randf_range(-70, 30)))


func _show_mixed(value: float) -> void:
	_result.pivot_offset = _result.size / 2.0
	_result.modulate.a = minf(1.0, value * 2.5)
	_result.scale = Vector2.ONE * lerpf(SMALLEST, 1.0, value)


## The bowl is held still, so nothing turns.
func _turn(_from: Vector2, _to: Vector2) -> void:
	pass


func _pop_bubble(at: Vector2) -> void:
	var bubble_size := Vector2.ONE * randf_range(36, 70)
	var bubble := _add_picture(step.piece_image, bubble_size, at)
	bubble.scale = Vector2(0.3, 0.3)
	var tween := bubble.create_tween()
	tween.tween_property(bubble, "scale", Vector2.ONE, 0.18)
	tween.parallel().tween_property(bubble, "position:y", bubble.position.y - 40.0, 0.4)
	tween.tween_property(bubble, "modulate:a", 0.0, 0.12)
	tween.tween_callback(bubble.queue_free)


func _hint_points() -> PackedVector2Array:
	var left := FOOD_RECT.get_center() - Vector2(150, 0)
	var right := FOOD_RECT.get_center() + Vector2(150, 0)
	return [left, right, left, right, left]


func _play_finish() -> void:
	var tween := create_tween()
	tween.tween_property(_result, "scale", Vector2(1.06, 1.06), 0.15)
	tween.tween_property(_result, "scale", Vector2.ONE, 0.2)
	tween.tween_interval(0.25)
	await tween.finished
