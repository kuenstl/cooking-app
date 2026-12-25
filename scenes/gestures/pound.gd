extends GestureBase
## Pound: every tap on the meat makes it thinner and wider.

const TOLERANCE := 60.0
## The thick piece grows for the first half, then the flat one takes over at about the same width.
const THICK_FROM := 0.62
const THICK_TO := 0.92
const FLAT_FROM := 0.8

@export_range(3, 20) var needed_taps := 8

var _thick: FoodStack
var _flat: FoodStack
var _taps := 0
var _squash: Tween


func _build() -> void:
	_thick = _add_food([step.ingredient_image], FOOD_RECT)
	_thick.pivot_offset = FOOD_RECT.size / 2.0
	_thick.scale = Vector2.ONE * THICK_FROM
	_flat = _add_food([step.result_image], FOOD_RECT)
	_flat.pivot_offset = FOOD_RECT.size / 2.0
	_flat.visible = false
	_add_tool(Vector2(210, 560), Vector2(0.5, 0.19))


func _touch_down(_finger: int, at: Vector2) -> void:
	_move_tool(at)
	if not FOOD_RECT.grow(TOLERANCE).has_point(at):
		_wiggle(_flat if _flat.visible else _thick)
		return
	_taps += 1
	Sfx.play("klopfen", 0.1)
	_hit()
	var value := float(_taps) / needed_taps
	_flatten(minf(value, 1.0))
	_set_progress(value * 0.999)
	if _taps >= needed_taps:
		_finish()


func _touch_move(_finger: int, _from: Vector2, to: Vector2) -> void:
	_move_tool(to)


func _hit() -> void:
	if _tool == null:
		return
	_tool.scale = Vector2(1.18, 1.18)
	_tool.create_tween().tween_property(_tool, "scale", Vector2.ONE, 0.1)


func _flatten(value: float) -> void:
	if _squash != null:
		_squash.kill()
	_flat.visible = value > 0.5
	_thick.visible = not _flat.visible
	var piece := _flat if _flat.visible else _thick
	var factor := lerpf(FLAT_FROM, 1.0, value * 2.0 - 1.0) if _flat.visible else lerpf(THICK_FROM, THICK_TO, value * 2.0)
	piece.rotation = 0.0
	_squash = create_tween()
	_squash.tween_property(piece, "scale", Vector2(factor * 1.06, factor * 0.96), 0.06)
	_squash.tween_property(piece, "scale", Vector2.ONE * factor, 0.12)


func _hint_points() -> PackedVector2Array:
	return [FOOD_RECT.get_center()]


func _play_finish() -> void:
	await create_tween().tween_interval(0.6).finished
