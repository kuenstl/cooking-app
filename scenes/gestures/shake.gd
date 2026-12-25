extends GestureBase
## Shake: hold the pan and move it back and forth, until the food is golden.

const TOLERANCE := 100.0
const REACH := Vector2(130, 50)
## How far the food slides behind the pan.
const SLIDE := 26.0
const SOUND_DISTANCE := 420.0
## A finger that stays this close to one spot is only resting.
const RESTING_DISTANCE := 40.0
## After resting this long, the holding finger gives the pan to another one that moves.
const RESTING_SECONDS := 0.3

@export var needed_distance := 3000.0

var _food: FoodStack
var _result: TextureRect
var _loose: Array[TextureRect] = []
var _homes: PackedVector2Array = []
var _holding := -1
## How long the holding finger has been resting.
var _rested := 0.0
## Where each finger on the pan was when it last really moved.
var _spots: Dictionary[int, Vector2] = {}
var _grabbed := Vector2.ZERO
var _travelled := 0.0
var _until_sound := 0.0
var _slide := Vector2.ZERO
var _back: Tween


func _build() -> void:
	_food = _add_food(step.base_images, FOOD_RECT)
	_food.add_picture(step.ingredient_image)
	_result = _food.add_picture(step.result_image)
	_result.modulate.a = 0.0
	_loose = _food.layers_from(step.base_images.size())
	for layer in _loose:
		_homes.append(layer.position)


func _process(delta: float) -> void:
	super(delta)
	_rested += delta


func _touch_down(finger: int, at: Vector2) -> void:
	if not FOOD_RECT.grow(TOLERANCE).has_point(at):
		if _holding < 0:
			_wiggle(_food)
		return
	_spots[finger] = at
	if _holding < 0:
		_grab(finger, at)


func _touch_move(finger: int, from: Vector2, to: Vector2) -> void:
	if not _spots.has(finger):
		return
	var really_moved := to.distance_to(_spots[finger]) > RESTING_DISTANCE
	if really_moved:
		_spots[finger] = to
	if finger != _holding:
		# A palm or the other hand may lie on the pan. The hand that moves gets it.
		if not really_moved or (_holding >= 0 and _rested < RESTING_SECONDS):
			return
		_grab(finger, from)
	if really_moved:
		_rested = 0.0
	var way := (to - _grabbed).clamp(-REACH, REACH)
	_food.position = FOOD_RECT.position + way
	_slide = (_slide - (to - from) * 0.25).limit_length(SLIDE)
	_place_loose()
	var length := from.distance_to(to)
	_travelled += length
	_until_sound += length
	if _until_sound > SOUND_DISTANCE:
		_until_sound = 0.0
		Sfx.play("brutzeln", 0.12)
	var value := _travelled / needed_distance
	_result.modulate.a = clampf(value, 0.0, 1.0)
	_set_progress(value * 0.999)
	if value >= 1.0:
		_finish()


func _touch_up(finger: int, _at: Vector2) -> void:
	_spots.erase(finger)
	if finger == _holding:
		_put_back()


func _grab(finger: int, at: Vector2) -> void:
	if _back != null:
		_back.kill()
	_holding = finger
	_rested = 0.0
	_grabbed = at - (_food.position - FOOD_RECT.position)
	Sfx.play("brutzeln", 0.1)


func _place_loose() -> void:
	for i in _loose.size():
		_loose[i].position = _homes[i] + _slide


func _slide_to(offset: Vector2) -> void:
	_slide = offset
	_place_loose()


func _put_back() -> void:
	_holding = -1
	_back = create_tween().set_parallel()
	_back.tween_property(_food, "position", FOOD_RECT.position, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_back.tween_method(_slide_to, _slide, Vector2.ZERO, 0.3)


func _hint_points() -> PackedVector2Array:
	var left := FOOD_RECT.get_center() - Vector2(140, 0)
	var right := FOOD_RECT.get_center() + Vector2(140, 0)
	return [left, right, left, right]


func _play_finish() -> void:
	_put_back()
	_back.tween_property(_result, "modulate:a", 1.0, 0.3)
	await _back.finished
	await create_tween().tween_interval(0.25).finished
