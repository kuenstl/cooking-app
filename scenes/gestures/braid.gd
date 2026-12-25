extends GestureBase
## Braid: pull the outer strand over the middle one, once from above and once from below, until the plait is done.
## The plait lies on its side: it starts on the left, and the loose ends are on the right.

const CROSSINGS := 6
## Where the strands are pressed together, and where their loose ends lie.
const LEFT := 590.0
const RIGHT := 1610.0
const START_WIDTH := 110.0
const KNOT_WIDTH := 110.0
## Distance between two strands in the plait, and between the loose ends.
const PLAIT_GAP := 96.0
const END_GAP := 215.0
const THICKNESS := 118.0
const REACH := 150.0
const STRIPS := 14
const NUDGE := 34.0

## The number of finished crossings.
var _crossing := 0
## How far the strand of this crossing is pulled over, 0.0 to 1.0.
var _pulled := 0.0
var _nudge := 0.0
## 1.0 when the plait is finished: the loose ends close.
var _closed := 0.0
var _middle := FOOD_RECT.get_center().y
var _canvas: Control
var _picture: Texture2D
var _nudge_tween: Tween


func _build() -> void:
	_picture = Art.texture(step.ingredient_image)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.size = Vector2(1920, 1200)
	_canvas.pivot_offset = FOOD_RECT.get_center()
	_canvas.draw.connect(_draw_plait)
	add_child(_canvas)


## The strand that comes next lies above (-1) or below (1) the others.
func _side() -> float:
	return _side_of(_crossing)


func _side_of(crossing: int) -> float:
	return -1.0 if crossing % 2 == 0 else 1.0


func _knot_x(knot: int) -> float:
	return LEFT + START_WIDTH + KNOT_WIDTH * knot


## The end of the strand that has to be pulled now.
func _end() -> Vector2:
	return Vector2(RIGHT - 60.0, _middle + _side() * END_GAP * (1.0 - _pulled))


func _touch_down(_finger: int, at: Vector2) -> void:
	Sfx.play("knopf")
	if not _is_on_strand(at):
		_show_next()


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	if _crossing >= CROSSINGS or not _is_on_strand(from):
		return
	# Only the way towards the middle counts, crooked ways are fine.
	_pulled = minf(_pulled + maxf((from.y - to.y) * _side(), 0.0) / END_GAP, 1.0)
	_canvas.queue_redraw()
	_set_progress((_crossing + _pulled) / CROSSINGS * 0.999)
	if _pulled >= 1.0:
		_cross()


## Anywhere on the loose part of the strand is good, from the plait to its end.
func _is_on_strand(at: Vector2) -> bool:
	var start := Vector2(_knot_x(_crossing), _middle + _side() * PLAIT_GAP)
	return Geometry2D.get_closest_point_to_segment(at, start, _end() + Vector2(60, 0)).distance_to(at) < REACH


## The outer and the middle strand change places.
func _cross() -> void:
	_crossing += 1
	_pulled = 0.0
	Sfx.play("plumps", 0.12)
	_canvas.queue_redraw()
	if _crossing >= CROSSINGS:
		_finish()
	else:
		_show_next()


## A little hop outwards of the strand that comes next.
func _show_next() -> void:
	if _nudge_tween != null:
		_nudge_tween.kill()
	_nudge = 0.0
	_nudge_tween = create_tween()
	_nudge_tween.tween_method(_set_nudge, 0.0, 1.0, 0.14)
	_nudge_tween.tween_method(_set_nudge, 1.0, 0.0, 0.2)


func _set_nudge(value: float) -> void:
	_nudge = value
	_canvas.queue_redraw()


func _set_closed(value: float) -> void:
	_closed = value
	_canvas.queue_redraw()


## Lanes are -1 (top), 0 (middle) and 1 (bottom). All strands look the same, so only the lanes count.
## In each crossing the strand that goes over comes last.
func _draw_plait() -> void:
	for lane: float in [1.0, 0.0, -1.0]:
		_draw_part(LEFT, _knot_x(0), _middle + lane * PLAIT_GAP * 0.3, _middle + lane * PLAIT_GAP)
	for part in _crossing:
		var side := _side_of(part)
		for way: Vector2 in [Vector2(-side, -side), Vector2(0, side), Vector2(side, 0)]:
			_draw_part(_knot_x(part), _knot_x(part + 1), _middle + way.x * PLAIT_GAP, _middle + way.y * PLAIT_GAP)
	var from := _knot_x(_crossing)
	if _crossing >= CROSSINGS:
		for lane: float in [-1.0, 0.0, 1.0]:
			_draw_part(from, RIGHT, _middle + lane * PLAIT_GAP, _middle + lane * END_GAP * (1.0 - _closed * 0.75))
		return
	# The loose ends. The crossing itself grows while she pulls.
	var next := _knot_x(_crossing + 1)
	var share := smoothstep(0.0, 1.0, (next - from) / (RIGHT - from))
	for way: Vector2 in [Vector2(-_side(), -_side()), Vector2(0, _side()), Vector2(_side(), 0)]:
		var target := lerpf(way.x, way.y, _pulled)
		var loose := way.x * lerpf(PLAIT_GAP, END_GAP, share)
		var bend := _middle + lerpf(loose, target * PLAIT_GAP, _pulled)
		var hop := _side() * NUDGE * _nudge if way.x == _side() else 0.0
		_draw_part(from, next, _middle + way.x * PLAIT_GAP, bend)
		_draw_part(next, RIGHT, bend, _middle + target * END_GAP + hop)


## Draws a piece of the picture in narrow strips along a soft curve, so it works with any picture.
func _draw_part(from_x: float, to_x: float, from_y: float, to_y: float) -> void:
	var before := Vector2(from_x, from_y)
	var up_before := Vector2(0, -THICKNESS / 2.0)
	for k in range(1, STRIPS + 1):
		var share := float(k) / STRIPS
		var at := Vector2(lerpf(from_x, to_x, share), lerpf(from_y, to_y, smoothstep(0.0, 1.0, share)))
		var slope := 6.0 * share * (1.0 - share) * (to_y - from_y) / (to_x - from_x)
		var up := Vector2(slope, -1.0).normalized() * THICKNESS / 2.0
		var u_before := (before.x - LEFT) / (RIGHT - LEFT)
		var u := (at.x - LEFT) / (RIGHT - LEFT)
		_canvas.draw_primitive([before + up_before, at + up, at - up, before - up_before],
				[Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE],
				[Vector2(u_before, 0), Vector2(u, 0), Vector2(u, 1), Vector2(u_before, 1)], _picture)
		before = at
		up_before = up


func _hint_points() -> PackedVector2Array:
	var end := _end()
	return [end, Vector2(end.x, _middle - _side() * 30.0)]


func _play_finish() -> void:
	var tween := create_tween()
	tween.tween_method(_set_closed, 0.0, 1.0, 0.3)
	await tween.finished
	var result := _add_food([step.result_image], FOOD_RECT)
	result.modulate.a = 0.0
	tween = create_tween()
	tween.tween_property(result, "modulate:a", 1.0, 0.35)
	tween.parallel().tween_property(_canvas, "modulate:a", 0.0, 0.35).set_delay(0.1)
	tween.tween_interval(0.35)
	await tween.finished
