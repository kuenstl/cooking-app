extends GestureBase
## Bake: push the tray into the oven. The door closes, it bakes by itself, and the tray comes out golden.
## "base_images" are the open oven and the closed door.

const OVEN_RECT := Rect2(455, 280, 1210, 868)
const INSIDE := Rect2(740, 555, 640, 455)
const TRAY_SIZE := Vector2(420, 299)
const TOLERANCE := 120.0
const BAKING_TIME := 2.2

var _tray: TextureRect
var _door: TextureRect
var _holding := -1


func _build() -> void:
	_add_picture(step.base_images[0], OVEN_RECT.size, OVEN_RECT.get_center())
	_tray = _add_picture(step.ingredient_image, TRAY_SIZE, SOURCE_RECT.get_center())
	_tray.z_index = 10


func _touch_down(finger: int, at: Vector2) -> void:
	if _holding < 0 and SOURCE_RECT.grow(TOLERANCE).has_point(at):
		_holding = finger
		Sfx.play("knopf")
		_move_tray(at)
	elif _holding < 0:
		_wiggle(_tray)


func _touch_move(finger: int, _from: Vector2, to: Vector2) -> void:
	if finger != _holding:
		return
	_move_tray(to)
	# It slides in by itself as soon as it is well inside.
	if INSIDE.has_point(to):
		_finish()


func _touch_up(finger: int, at: Vector2) -> void:
	if finger != _holding:
		return
	_holding = -1
	if OVEN_RECT.has_point(at):
		_finish()
		return
	var tween := _tray.create_tween()
	tween.tween_property(_tray, "position", SOURCE_RECT.get_center() - TRAY_SIZE / 2.0, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _move_tray(at: Vector2) -> void:
	_tray.position = at - TRAY_SIZE / 2.0


func _hint_points() -> PackedVector2Array:
	return [SOURCE_RECT.get_center(), INSIDE.get_center()]


func _play_finish() -> void:
	_tray.rotation = 0.0
	_tray.z_index = 0
	await _slide_tray(INSIDE, 0.35)
	Sfx.play("plumps")
	var golden := _add_picture(step.result_image, _tray.size, _tray.position + _tray.size / 2.0)
	golden.modulate.a = 0.0
	if step.base_images.size() > 1:
		_door = _add_picture(step.base_images[1], OVEN_RECT.size, OVEN_RECT.get_center())
		_door.pivot_offset = OVEN_RECT.size * Vector2(0.5, 0.92)
		_door.scale.y = 0.0
		await create_tween().tween_property(_door, "scale:y", 1.0, 0.25).finished
	Sfx.play("brutzeln")
	await create_tween().tween_property(golden, "modulate:a", 1.0, BAKING_TIME).finished
	Sfx.play("fertig")
	if _door != null:
		await create_tween().tween_property(_door, "scale:y", 0.0, 0.25).finished
	_tray.visible = false
	_tray = golden
	await _slide_tray(Rect2(FOOD_RECT.position, FOOD_RECT.size), 0.4)
	await create_tween().tween_interval(0.5).finished


func _slide_tray(place: Rect2, time: float) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_tray, "position", place.position, time).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_tray, "size", place.size, time).set_trans(Tween.TRANS_SINE)
	await tween.finished
