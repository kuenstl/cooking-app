extends GestureBase
## Cut: every swipe across the ingredient swaps one section for ready-made pieces.

const AREA := Rect2(540, 500, 1040, 420)
const TOLERANCE := 50.0
## How far a finger has to move across before it counts as a cut.
const CUT_LENGTH := 90.0
## How slanted a swipe may be: 0.35 allows about 70 degrees away from straight.
const MIN_SLOPE := 0.35
## Fast swipes jump, so they are followed in small steps.
const STEP_LENGTH := 20.0

@export_range(2, 12) var sections := 6

var _view: Control
var _whole: Texture2D
var _pieces: Texture2D
## 0.0 is whole, 1.0 is cut. Values between are the animation.
var _cut: PackedFloat32Array = []
var _is_cut: PackedByteArray = []
## Where the current swipe of each finger began.
var _swipe_start: Dictionary[int, Vector2] = {}
## After a cut: the turning point the finger has to come back from before the next cut.
var _turning_point: Dictionary[int, Vector2] = {}
var _direction: Dictionary[int, float] = {}


func _build() -> void:
	_whole = Art.texture(step.ingredient_image)
	_pieces = Art.texture(step.result_image)
	_cut.resize(sections)
	_is_cut.resize(sections)
	_view = Control.new()
	_view.position = AREA.position
	_view.size = AREA.size
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_sections)
	add_child(_view)
	_add_tool(Vector2(200, 530), Vector2(0.5, 0.2))


func _touch_down(finger: int, at: Vector2) -> void:
	_move_tool(at)
	_forget(finger)
	_follow(finger, at)


func _touch_move(finger: int, from: Vector2, to: Vector2) -> void:
	_move_tool(to)
	var steps := maxi(1, ceili(from.distance_to(to) / STEP_LENGTH))
	for i in range(1, steps + 1):
		_follow(finger, from.lerp(to, float(i) / steps))
		if not is_running:
			return


func _touch_up(finger: int, _at: Vector2) -> void:
	_forget(finger)


func _forget(finger: int) -> void:
	_swipe_start.erase(finger)
	_turning_point.erase(finger)


func _follow(finger: int, at: Vector2) -> void:
	if not AREA.grow(TOLERANCE).has_point(at):
		_forget(finger)
		return
	if _turning_point.has(finger):
		# Already cut in this direction. Moving on does nothing, coming back starts the next cut.
		var direction := _direction[finger]
		var turning := _turning_point[finger]
		if (at.y - turning.y) * direction >= 0.0:
			_turning_point[finger] = at
			return
		_turning_point.erase(finger)
		_swipe_start[finger] = turning
	if not _swipe_start.has(finger):
		_swipe_start[finger] = at
		return
	var way := at - _swipe_start[finger]
	if way.length() >= CUT_LENGTH and absf(way.y) >= MIN_SLOPE * absf(way.x):
		_direction[finger] = signf(way.y)
		_turning_point[finger] = at
		_swipe_start.erase(finger)
		_cut_at((at.x + at.x - way.x) / 2.0)


## Cuts the nearest section that is still whole, so that no swipe is wasted.
func _cut_at(x: float) -> void:
	var best := -1
	var best_distance := INF
	for i in sections:
		var centre := AREA.position.x + AREA.size.x * (i + 0.5) / sections
		if _is_cut[i] == 0 and absf(centre - x) < best_distance:
			best = i
			best_distance = absf(centre - x)
	if best < 0:
		return
	_is_cut[best] = 1
	Sfx.play("schnitt", 0.08)
	var tween := create_tween()
	tween.tween_method(_animate_cut.bind(best), 0.0, 1.0, 0.25)
	var done := _is_cut.count(1)
	_set_progress(float(done) / sections)
	if done == sections:
		_finish()


func _animate_cut(value: float, index: int) -> void:
	_cut[index] = value
	_view.queue_redraw()


func _draw_sections() -> void:
	for i in sections:
		var share := Rect2(float(i) / sections, 0.0, 1.0 / sections, 1.0)
		var target := Rect2(share.position * AREA.size, share.size * AREA.size)
		if _cut[i] < 1.0:
			_draw_part(_whole, share, target, 1.0 - _cut[i])
		if _cut[i] > 0.0:
			# The pieces hop a little when they appear.
			target.position.y -= sin(_cut[i] * PI) * 34.0
			_draw_part(_pieces, share, target, _cut[i])


func _draw_part(picture: Texture2D, share: Rect2, target: Rect2, alpha: float) -> void:
	var picture_size := picture.get_size()
	var source := Rect2(share.position * picture_size, share.size * picture_size)
	_view.draw_texture_rect_region(picture, target, source, Color(1, 1, 1, alpha))


func _hint_points() -> PackedVector2Array:
	var next := maxi(_is_cut.find(0), 0)
	var x := AREA.position.x + AREA.size.x * (next + 0.5) / sections
	return [Vector2(x, AREA.position.y + 20), Vector2(x, AREA.end.y - 20)]


func _play_finish() -> void:
	await get_tree().create_timer(0.5).timeout
