extends GestureBase
## Crack: a few taps on the egg, then it opens and falls into the bowl. "amount" is the number of eggs.

const EGG_SIZE := Vector2(260, 340)
const OPEN_SIZE := Vector2(520, 340)
const YOLK_SIZE := Vector2(200, 184)
const EGG_PLACE := Vector2(239, 695)
const TOLERANCE := 90.0
const CRACKED := "ei_sprung"
const OPEN := "ei_offen"

@export_range(1, 5) var needed_taps := 3
@export_range(1, 3) var default_amount := 1

var _bowl: FoodStack
var _eggs: Array[TextureRect] = []
var _yolks: Array[TextureRect] = []
var _current := 0
var _taps := 0
var _is_opening := false


func _build() -> void:
	_bowl = _add_food(step.base_images, FOOD_RECT)
	var amount := step.amount if step.amount > 0 else default_amount
	for i in amount:
		# The next eggs wait below, a bit smaller.
		var egg := _add_picture(step.ingredient_image, EGG_SIZE, _waiting_place(i))
		egg.scale = Vector2.ONE if i == 0 else Vector2(0.55, 0.55)
		_eggs.append(egg)


## Where the egg is that gets cracked.
func _egg_place() -> Vector2:
	return EGG_PLACE


func _waiting_place(index: int) -> Vector2:
	return EGG_PLACE if index == 0 else Vector2(60 + 180 * index, 1010)


func _touch_down(_finger: int, at: Vector2) -> void:
	if _is_opening:
		return
	if not SOURCE_RECT.grow(TOLERANCE).has_point(at) and not BOARD_RECT.has_point(at):
		_wiggle(_eggs[_current])
		return
	_taps += 1
	Sfx.play("knacks", 0.08)
	_set_progress(_done(_taps))
	if _taps < needed_taps:
		_eggs[_current].texture = Art.texture(CRACKED)
		_wiggle(_eggs[_current])
	else:
		_open_egg()


func _actions_per_egg() -> int:
	return needed_taps


## Progress after so many actions on the current egg. The last bit belongs to the closing animation.
func _done(actions: int) -> float:
	return (_current * _actions_per_egg() + actions) / float(_eggs.size() * _actions_per_egg()) * 0.999


func _open_egg() -> void:
	_is_opening = true
	var egg := _eggs[_current]
	egg.rotation = 0.0
	var spread := 0.0 if _eggs.size() == 1 else (_current - (_eggs.size() - 1) / 2.0) * 180.0
	var target := FOOD_RECT.get_center() + Vector2(spread, 20)
	var above := target - Vector2(0, 200)
	var tween := create_tween()
	tween.tween_property(egg, "position", above - egg.size / 2.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_drop_yolk.bind(egg, above, target))
	tween.tween_interval(0.3)
	tween.tween_property(egg, "modulate:a", 0.0, 0.25)
	await tween.finished
	_next_egg()


func _next_egg() -> void:
	_current += 1
	_taps = 0
	if _current >= _eggs.size():
		_finish()
		return
	var next := _eggs[_current]
	var come := create_tween().set_parallel()
	come.tween_property(next, "position", _egg_place() - next.size / 2.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	come.tween_property(next, "scale", Vector2.ONE, 0.3)
	await come.finished
	_is_opening = false


func _drop_yolk(egg: TextureRect, above: Vector2, target: Vector2) -> void:
	egg.texture = Art.texture(OPEN)
	egg.size = OPEN_SIZE
	egg.pivot_offset = OPEN_SIZE / 2.0
	egg.position = above - OPEN_SIZE / 2.0
	var yolk := _add_picture(step.piece_image, YOLK_SIZE, above)
	_yolks.append(yolk)
	var tween := yolk.create_tween()
	tween.tween_property(yolk, "position", target - YOLK_SIZE / 2.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(Sfx.play.bind("plumps"))
	tween.tween_property(yolk, "scale", Vector2(1.12, 0.88), 0.07)
	tween.tween_property(yolk, "scale", Vector2.ONE, 0.12)


func _hint_points() -> PackedVector2Array:
	return [_egg_place()]


func _play_finish() -> void:
	await _blend_into_result(_bowl, _yolks)
