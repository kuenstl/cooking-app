extends GestureBase
## Stir: moving round in the bowl mixes the layers into the result. Any movement inside the bowl helps.
## "ingredient_image" is optional: a second bowl that stands beside, so that nobody mixes up the two.

const TOLERANCE := 60.0
const SOUND_DISTANCE := 260.0
const BESIDE_SIZE := Vector2(330, 330)

## About three rounds.
@export var needed_distance := 3600.0

var _food: FoodStack
var _result: TextureRect
var _travelled := 0.0
var _until_sound := 0.0
var _turned := 0.0


func _build() -> void:
	if not step.ingredient_image.is_empty():
		_add_picture(step.ingredient_image, BESIDE_SIZE, SOURCE_RECT.get_center())
	_food = _add_food(step.base_images, FOOD_RECT)
	_result = _food.add_picture(step.result_image)
	_result.modulate.a = 0.0
	_add_tool(Vector2(200, 530), Vector2(0.5, 0.2))


func _touch_down(_finger: int, at: Vector2) -> void:
	_move_tool(at)
	Sfx.play("ruehren", 0.1)


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	_move_tool(to)
	if not _food.food_rect().grow(TOLERANCE).has_point(to - _food.position):
		return
	var length := from.distance_to(to)
	_travelled += length
	_until_sound += length
	if _until_sound >= SOUND_DISTANCE:
		_until_sound = 0.0
		Sfx.play("ruehren", 0.15)
	_turn(from, to)
	var value := _travelled / needed_distance
	_show_mixed(clampf(value, 0.0, 1.0))
	_set_progress(value * 0.999)
	if value >= 1.0:
		_finish()


func _show_mixed(value: float) -> void:
	_result.modulate.a = value


## The content follows the spoon around the middle of the bowl.
func _turn(from: Vector2, to: Vector2) -> void:
	var centre := FOOD_RECT.get_center()
	if from.distance_to(centre) < 50.0 or to.distance_to(centre) < 50.0:
		return
	_turned += (from - centre).angle_to(to - centre) * 0.6
	_show_turned(_turned)


func _show_turned(angle: float) -> void:
	for layer in _food.layers_from(1):
		layer.pivot_offset = layer.size / 2.0
		layer.rotation = angle


func _hint_points() -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i in 13:
		points.append(FOOD_RECT.get_center() + Vector2.from_angle(TAU * i / 12.0 - PI / 2.0) * 170.0)
	return points


func _play_finish() -> void:
	# Turn on to a full round, so that the next step continues with exactly the same picture.
	var tween := create_tween().set_parallel()
	tween.tween_method(_show_turned, _turned, roundf(_turned / TAU) * TAU, 0.6) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_result, "modulate:a", 1.0, 0.3)
	await tween.finished
