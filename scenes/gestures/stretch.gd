extends GestureBase
## Stretch: pulling outwards makes the dough wide and thin, until the cloth below shows through.

const TOLERANCE := 80.0
const SMALLEST := Vector2(0.36, 0.42)
const SOUND_DISTANCE := 260.0

## How far she pulls sideways, and up and down.
@export var needed := Vector2(1100, 750)

var _thick: FoodStack
var _thin: FoodStack
var _pulled := Vector2.ZERO
var _until_sound := 0.0


func _build() -> void:
	_add_food(step.base_images, FOOD_RECT)
	_thin = _add_food([step.result_image], FOOD_RECT)
	_thick = _add_food([step.ingredient_image], FOOD_RECT)
	for dough: FoodStack in [_thin, _thick]:
		dough.pivot_offset = FOOD_RECT.size / 2.0
	_show_dough()


func _touch_down(_finger: int, at: Vector2) -> void:
	if BOARD_RECT.grow(TOLERANCE).has_point(at):
		Sfx.play("streichen", 0.1)
	else:
		_wiggle(_thick)


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	if not BOARD_RECT.grow(TOLERANCE).has_point(to):
		return
	# Only the way out from the middle pulls, on each side.
	var centre := FOOD_RECT.get_center()
	var way := ((to - centre).abs() - (from - centre).abs()).max(Vector2.ZERO)
	_pulled = (_pulled + way).min(needed)
	_until_sound += way.length()
	if _until_sound > SOUND_DISTANCE:
		_until_sound = 0.0
		Sfx.play("streichen", 0.15)
	_show_dough()
	var value := _value_of_pull()
	_set_progress(value * 0.999)
	if value >= 1.0:
		_finish()


func _value_of_pull() -> float:
	return (_pulled.x / needed.x + _pulled.y / needed.y) / 2.0


func _show_dough() -> void:
	var stretched := SMALLEST + (Vector2.ONE - SMALLEST) * (_pulled / needed)
	_thick.scale = stretched
	_thin.scale = stretched
	_thick.modulate.a = 1.0 - _value_of_pull()


## Shows the direction that is still missing.
func _hint_points() -> PackedVector2Array:
	var centre := FOOD_RECT.get_center()
	if _pulled.x / needed.x <= _pulled.y / needed.y:
		return [centre + Vector2(60, 0), centre + Vector2(400, 0)]
	return [centre + Vector2(0, 40), centre + Vector2(0, 300)]


func _play_finish() -> void:
	_thick.modulate.a = 0.0
	await create_tween().tween_interval(0.6).finished
