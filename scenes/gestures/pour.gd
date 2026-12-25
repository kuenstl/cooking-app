extends GestureBase
## Pour: drag the jug over the bowl. It tips by itself and pours as long as it is above the bowl.

const TOLERANCE := 70.0
const JUG_SIZE := Vector2(360, 420)
## The jug hangs up and left of the finger, so that the hand does not hide the stream.
const JUG_OFFSET := Vector2(-190, -170)
const DROP_SIZE := Vector2(40, 54)
const DROP_PAUSE := 0.05

## Seconds above the bowl, in as many goes as she likes.
@export var needed_seconds := 2.4

var _food: FoodStack
var _jug: TextureRect
var _liquid: TextureRect
var _holding := -1
var _poured := 0.0
var _until_drop := 0.0
var _until_sound := 0.0
var _jug_tween: Tween


func _build() -> void:
	_food = _add_food(step.base_images, FOOD_RECT)
	_liquid = _food.add_picture(step.result_image)
	_liquid.modulate.a = 0.0
	_jug = _add_picture(step.ingredient_image, JUG_SIZE, SOURCE_RECT.get_center())
	_jug.z_index = 10


func _touch_down(finger: int, at: Vector2) -> void:
	if _holding < 0 and SOURCE_RECT.grow(TOLERANCE).has_point(at):
		_holding = finger
		Sfx.play("knopf")
		_move_jug(at)
	elif _holding < 0:
		_wiggle(_jug)


func _touch_move(finger: int, _from: Vector2, to: Vector2) -> void:
	if finger == _holding:
		_move_jug(to)


func _touch_up(finger: int, _at: Vector2) -> void:
	if finger == _holding:
		_put_back()


func _process(delta: float) -> void:
	super(delta)
	if not is_running or not _is_pouring():
		return
	_poured += delta
	_until_drop -= delta
	_until_sound -= delta
	if _until_drop <= 0.0:
		_until_drop = DROP_PAUSE
		_drop(_fingers[_holding])
	if _until_sound <= 0.0:
		_until_sound = 0.3
		Sfx.play("giessen", 0.08)
	var value := _poured / needed_seconds
	_liquid.modulate.a = clampf(value, 0.0, 1.0)
	_set_progress(value * 0.999)
	if value >= 1.0:
		_finish()


func _is_pouring() -> bool:
	return _fingers.has(_holding) and _food.is_on_food(_fingers[_holding] - _food.position)


func _move_jug(at: Vector2) -> void:
	if _jug_tween != null:
		_jug_tween.kill()
	_jug.position = at + JUG_OFFSET - JUG_SIZE / 2.0
	_jug.rotation = 0.85 if _is_pouring() else 0.15


func _put_back() -> void:
	_holding = -1
	if _jug_tween != null:
		_jug_tween.kill()
	_jug_tween = create_tween().set_parallel()
	_jug_tween.tween_property(_jug, "position", SOURCE_RECT.get_center() - JUG_SIZE / 2.0, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_jug_tween.tween_property(_jug, "rotation", 0.0, 0.35)


func _drop(at: Vector2) -> void:
	var start := at + Vector2(randf_range(-10, 10), -40)
	var drop := _add_picture(step.piece_image, DROP_SIZE, start)
	var tween := drop.create_tween()
	tween.tween_property(drop, "position:y", drop.position.y + 130.0, 0.22).set_ease(Tween.EASE_IN)
	tween.tween_property(drop, "modulate:a", 0.0, 0.1)
	tween.tween_callback(drop.queue_free)


func _hint_points() -> PackedVector2Array:
	var centre := FOOD_RECT.get_center()
	return [SOURCE_RECT.get_center(), centre, centre + Vector2(60, 40), centre]


func _play_finish() -> void:
	_put_back()
	await create_tween().tween_property(_liquid, "modulate:a", 1.0, 0.4).finished
