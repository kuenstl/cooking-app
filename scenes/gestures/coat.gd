extends GestureBase
## Coat: drag the food through all plates, one after the other. "base_images" are the plates,
## "stage_images" show the food after each plate. It stays where she lets go.

const FOOD_SIZE := Vector2(400, 285)
const PLATE_SIZE := Vector2(385, 385)
const PLATES_Y := 715.0
const GRAB_DISTANCE := 260.0
const REACH := 200.0

## How far the food moves on a plate until it is covered.
@export var needed_distance := 260.0

var _plates: Array[TextureRect] = []
var _food: TextureRect
var _holding := -1
var _stage := 0
var _rubbed := 0.0
var _until_wiggle := 0.0


func _build() -> void:
	var gap := BOARD_RECT.size.x / step.base_images.size()
	for i in step.base_images.size():
		_plates.append(_add_picture(step.base_images[i], PLATE_SIZE, Vector2(BOARD_RECT.position.x + gap * (i + 0.5), PLATES_Y)))
	_food = _add_picture(step.ingredient_image, FOOD_SIZE, SOURCE_RECT.get_center())
	_food.z_index = 10


func _touch_down(finger: int, at: Vector2) -> void:
	if _holding < 0 and _food_centre().distance_to(at) < GRAB_DISTANCE:
		_holding = finger
		Sfx.play("knopf")
		_move_food(at)
	elif _holding < 0:
		_wiggle(_food)


func _touch_move(finger: int, from: Vector2, to: Vector2) -> void:
	if finger != _holding:
		return
	_move_food(to)
	var length := from.distance_to(to)
	if _plate_centre(_stage).distance_to(to) < REACH:
		_rubbed += length
		_set_progress((_stage + minf(_rubbed / needed_distance, 1.0)) / _plates.size() * 0.999)
		if _rubbed >= needed_distance:
			_cover()
		return
	# On a later plate: the right one says "me first".
	_until_wiggle -= length
	for i in range(_stage + 1, _plates.size()):
		if _until_wiggle <= 0.0 and _plate_centre(i).distance_to(to) < REACH * 0.7:
			_until_wiggle = 600.0
			_wiggle(_plates[_stage])


func _touch_up(finger: int, _at: Vector2) -> void:
	if finger == _holding:
		_holding = -1


func _cover() -> void:
	Sfx.play("plumps" if _stage == 1 else "streuen", 0.1)
	if _stage < step.stage_images.size():
		_food.texture = Art.texture(step.stage_images[_stage])
	_rubbed = 0.0
	_stage += 1
	var tween := _food.create_tween()
	tween.tween_property(_food, "scale", Vector2(1.12, 1.12), 0.1)
	tween.tween_property(_food, "scale", Vector2.ONE, 0.15)
	if _stage >= _plates.size():
		_finish()


func _move_food(at: Vector2) -> void:
	_food.position = at - FOOD_SIZE / 2.0


func _food_centre() -> Vector2:
	return _food.position + FOOD_SIZE / 2.0


func _plate_centre(index: int) -> Vector2:
	return _plates[index].position + PLATE_SIZE / 2.0


func _hint_points() -> PackedVector2Array:
	var points: PackedVector2Array = [_food_centre()]
	for i in range(_stage, _plates.size()):
		points.append(_plate_centre(i))
	return points


func _play_finish() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_food, "position", FOOD_RECT.get_center() - FOOD_SIZE / 2.0, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_food, "scale", Vector2(1.5, 1.5), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	await create_tween().tween_interval(0.35).finished
