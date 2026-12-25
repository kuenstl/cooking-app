extends "res://scenes/gestures/crack.gd"
## Separate: crack the egg as in "crack", then tip the yolk from one shell half to the other by swiping sideways.
## The white drips into the small bowl below, and the yolk ends up in the big one.

const BOWL_CENTRE := Vector2(239, 800)
const BOWL_SIZE := Vector2(400, 400)
const SEPARATE_PLACE := Vector2(239, 460)
const HALF_SIZE := Vector2(190, 190)
const HALF_DISTANCE := 105.0
## The yolk looks out of the shell.
const YOLK_IN_SHELL := Vector2(0, -42)
const PURE_YOLK_SIZE := Vector2(134, 134)
const DROP_SIZE := Vector2(62, 84)
## From egg to egg in the big bowl, as in the result picture.
const YOLK_SPREAD := Vector2(167, 84)
const YOLK_CENTRE := Vector2(0, 10)
const TIP_DISTANCE := 110.0
const BOWL := "schuessel_rot"
const WHITE := "eiklar_in_schuessel"
const HALF := "ei_haelfte"
const DROP := "eiklartropfen"

@export_range(1, 6) var needed_tips := 3

var _white: TextureRect
var _halves: Array[TextureRect] = []
var _yolk: TextureRect
var _is_tipping := false
var _tips := 0
## The yolk lies in the left (-1) or in the right (1) half.
var _side := -1
var _travelled := 0.0


func _build() -> void:
	_add_picture(BOWL, BOWL_SIZE, BOWL_CENTRE)
	_white = _add_picture(WHITE, BOWL_SIZE, BOWL_CENTRE)
	_white.scale = Vector2.ZERO
	super()


func _egg_place() -> Vector2:
	return SEPARATE_PLACE


func _waiting_place(index: int) -> Vector2:
	return SEPARATE_PLACE if index == 0 else Vector2(239 + 130 * (index - 1), 1095)


func _actions_per_egg() -> int:
	return needed_taps + needed_tips


func _touch_down(finger: int, at: Vector2) -> void:
	if not _is_tipping:
		super(finger, at)


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	if not _is_tipping or _is_opening:
		return
	# Both directions count: the yolk can only go to the other half anyway.
	_travelled += absf(to.x - from.x)
	if _travelled >= TIP_DISTANCE:
		_travelled = 0.0
		_tip_yolk()


func _touch_up(_finger: int, _at: Vector2) -> void:
	_travelled = 0.0


func _open_egg() -> void:
	_is_opening = true
	_eggs[_current].hide()
	_side = -1
	_tips = 0
	_travelled = 0.0
	_yolk = _add_picture(step.piece_image, PURE_YOLK_SIZE, SEPARATE_PLACE + YOLK_IN_SHELL)
	_yolks.append(_yolk)
	_halves.clear()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for side: int in [-1, 1]:
		var half := _add_picture(HALF, HALF_SIZE, SEPARATE_PLACE)
		_halves.append(half)
		tween.tween_property(half, "position", _half_place(side) - HALF_SIZE / 2.0, 0.3)
	tween.tween_property(_yolk, "position", _yolk_place(_side), 0.3)
	await tween.finished
	_is_tipping = true
	_is_opening = false


func _half_place(side: int) -> Vector2:
	return SEPARATE_PLACE + Vector2(side * HALF_DISTANCE, 0)


func _yolk_place(side: int) -> Vector2:
	return _half_place(side) + YOLK_IN_SHELL - PURE_YOLK_SIZE / 2.0


func _tip_yolk() -> void:
	_is_opening = true
	_tips += 1
	var from := _halves[0 if _side < 0 else 1]
	var turn := 0.6 * -_side
	_side = -_side
	Sfx.play("schwupp", 0.08)
	_set_progress(_done(needed_taps + _tips))
	var target := _yolk_place(_side)
	var top := (_yolk.position + target) / 2.0 - Vector2(0, 80)
	var tween := create_tween()
	tween.tween_property(from, "rotation", turn, 0.12)
	tween.tween_property(_yolk, "position", top, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_drip)
	tween.tween_property(_yolk, "position", target, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(from, "rotation", 0.0, 0.12)
	await tween.finished
	if _tips < needed_tips:
		_is_opening = false
		return
	_is_tipping = false
	await _yolk_into_bowl()
	_next_egg()


func _drip() -> void:
	var drop := _add_picture(DROP, DROP_SIZE, SEPARATE_PLACE + Vector2(0, 40))
	var done := (_current * needed_tips + _tips) / float(_eggs.size() * needed_tips)
	var tween := drop.create_tween()
	tween.tween_property(drop, "position:y", BOWL_CENTRE.y - DROP_SIZE.y / 2.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(Sfx.play.bind("plumps", 0.08))
	tween.tween_callback(drop.queue_free)
	# The area grows evenly, not the width.
	var grow := _white.create_tween()
	grow.tween_interval(0.25)
	grow.tween_property(_white, "scale", Vector2.ONE * sqrt(done), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _yolk_into_bowl() -> void:
	var target := FOOD_RECT.get_center() + YOLK_CENTRE + (_current - (_eggs.size() - 1) / 2.0) * YOLK_SPREAD
	_yolk.move_to_front()
	_hand.move_to_front()
	var above := Vector2(target.x, SEPARATE_PLACE.y - 40.0)
	var tween := create_tween()
	tween.tween_property(_yolk, "position", above - PURE_YOLK_SIZE / 2.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for half in _halves:
		tween.parallel().tween_property(half, "modulate:a", 0.0, 0.3)
	tween.tween_property(_yolk, "position", target - PURE_YOLK_SIZE / 2.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(Sfx.play.bind("plumps"))
	tween.tween_property(_yolk, "scale", Vector2(1.12, 0.88), 0.07)
	tween.tween_property(_yolk, "scale", Vector2.ONE, 0.12)
	await tween.finished
	for half in _halves:
		half.queue_free()
	_halves.clear()


func _hint_points() -> PackedVector2Array:
	if not _is_tipping:
		return super()
	var here := _half_place(_side)
	var there := _half_place(-_side)
	return [here, there, here, there]
