extends GestureBase
## Knead: pressing and pushing the dough with one or more fingers makes it smooth.

const TOLERANCE := 80.0
const SOUND_DISTANCE := 320.0
## A press counts like a short way.
const PRESS := 160.0
const SQUEEZE := 0.16

@export var needed_distance := 3600.0

var _rough: FoodStack
var _smooth: FoodStack
var _worked := 0.0
var _until_sound := 0.0
var _push := Vector2.ZERO


func _build() -> void:
	_rough = _add_food([step.ingredient_image], FOOD_RECT)
	_smooth = _add_food([step.result_image], FOOD_RECT)
	_smooth.modulate.a = 0.0
	for dough: FoodStack in [_rough, _smooth]:
		dough.pivot_offset = FOOD_RECT.size / 2.0


func _touch_down(_finger: int, at: Vector2) -> void:
	if not FOOD_RECT.grow(TOLERANCE).has_point(at):
		_wiggle(_rough)
		return
	Sfx.play("ruehren", 0.15)
	_push = (at - FOOD_RECT.get_center()) / FOOD_RECT.size * 2.0
	_work(PRESS)


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	if not FOOD_RECT.grow(TOLERANCE).has_point(to):
		return
	var length := from.distance_to(to)
	_push = (_push + (to - from) / 90.0).limit_length(1.0)
	_until_sound += length
	if _until_sound > SOUND_DISTANCE:
		_until_sound = 0.0
		Sfx.play("ruehren", 0.15)
	_work(length)


func _work(amount: float) -> void:
	_worked += amount
	var value := _worked / needed_distance
	_smooth.modulate.a = clampf(value * 1.2 - 0.2, 0.0, 1.0)
	_set_progress(value * 0.999)
	if value >= 1.0:
		_finish()


## The dough gives way to the finger and slowly comes back.
func _process(delta: float) -> void:
	super(delta)
	_push = _push.move_toward(Vector2.ZERO, delta * 1.6)
	var wide := absf(_push.x) - absf(_push.y)
	for dough: FoodStack in [_rough, _smooth]:
		dough.scale = Vector2(1.0 + SQUEEZE * wide, 1.0 - SQUEEZE * wide)
		dough.position = FOOD_RECT.position + _push * 34.0
		dough.rotation = _push.x * _push.y * 0.12


func _hint_points() -> PackedVector2Array:
	var centre := FOOD_RECT.get_center()
	return [centre - Vector2(130, 60), centre + Vector2(130, 60), centre + Vector2(-130, 60), centre + Vector2(130, -60)]


func _play_finish() -> void:
	_smooth.modulate.a = 1.0
	_rough.visible = false
	await create_tween().tween_interval(0.8).finished
