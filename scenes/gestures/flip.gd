extends GestureBase
## Flip: a swipe upwards throws the pancake into the air. It turns and lands in the pan again.

const SWIPE_LENGTH := 110.0
const TOLERANCE := 80.0
const HEIGHT := 330.0

@export_range(1, 4) var default_amount := 2

var _pan: FoodStack
var _cake: FoodStack
var _start: Dictionary[int, Vector2] = {}
var _flips := 0
var _amount := 1
var _is_flying := false


func _build() -> void:
	_amount = step.amount if step.amount > 0 else default_amount
	_pan = _add_food(step.base_images, FOOD_RECT)
	_cake = _add_food([step.ingredient_image], FOOD_RECT)
	_cake.pivot_offset = FOOD_RECT.size / 2.0


func _touch_down(finger: int, at: Vector2) -> void:
	if FOOD_RECT.grow(TOLERANCE).has_point(at):
		_start[finger] = at
		if not _is_flying:
			Sfx.play("knopf")
			_shake_pan()


func _touch_move(finger: int, _from: Vector2, to: Vector2) -> void:
	if not _start.has(finger):
		return
	# Going down first is fine: the swipe counts from its lowest point.
	if to.y > _start[finger].y:
		_start[finger] = to
	elif _start[finger].y - to.y >= SWIPE_LENGTH and not _is_flying:
		_start.erase(finger)
		_fly()


func _touch_up(finger: int, _at: Vector2) -> void:
	_start.erase(finger)


func _shake_pan() -> void:
	var tween := create_tween()
	for offset: float in [10.0, -10.0, 0.0]:
		tween.tween_property(_pan, "position:x", FOOD_RECT.position.x + offset, 0.05)
		tween.parallel().tween_property(_cake, "position:x", FOOD_RECT.position.x + offset, 0.05)


func _fly() -> void:
	_is_flying = true
	_flips += 1
	Sfx.play("schwupp", 0.06)
	_set_progress(float(_flips) / _amount * 0.999)
	_cake.z_index = 10
	var ground := FOOD_RECT.position.y
	var tween := create_tween()
	tween.tween_property(_cake, "position:y", ground - HEIGHT, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_cake, "scale", Vector2(0.95, 0.0), 0.32)
	tween.tween_callback(_cake.set_pictures.bind(PackedStringArray([step.result_image])))
	tween.tween_property(_cake, "position:y", ground, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_cake, "scale", Vector2.ONE, 0.3)
	tween.tween_callback(Sfx.play.bind("brutzeln"))
	tween.tween_property(_cake, "scale", Vector2(1.05, 0.94), 0.07)
	tween.tween_property(_cake, "scale", Vector2.ONE, 0.12)
	await tween.finished
	_cake.z_index = 0
	_is_flying = false
	if _flips >= _amount:
		_finish()


func _hint_points() -> PackedVector2Array:
	var centre := FOOD_RECT.get_center()
	return [centre + Vector2(0, 130), centre - Vector2(0, 230)]


func _play_finish() -> void:
	await get_tree().create_timer(0.4).timeout
