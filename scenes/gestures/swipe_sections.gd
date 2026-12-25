class_name SwipeSections
extends GestureBase
## Base for cutting and peeling: every swipe in the right direction changes one section of the ingredient.
## Subclasses only set the swipe direction and the look in _init() and _section_done().

const MAX_AREA := Rect2(540, 440, 1040, 540)
const TOLERANCE := 50.0
## How slanted a swipe may be: 0.35 allows about 70 degrees away from straight.
const MIN_SLOPE := 0.35
## Fast swipes jump, so they are followed in small steps.
const STEP_LENGTH := 20.0

@export_range(2, 12) var sections := 6

## Direction of the swipe. The sections lie side by side across this direction.
var swipe_axis := Vector2.DOWN
## How far a finger has to move before the swipe counts.
var swipe_length := 90.0

var _area: Rect2
var _view: Control
var _before: Texture2D
var _after: Texture2D
## Borders of the sections from 0.0 to 1.0. Empty edges of the picture do not get their own section.
var _borders: PackedFloat32Array = []
## Where the ingredient itself begins and ends inside of its picture.
var _first_edge := 0.0
var _last_edge := 1.0
## 0.0 is untouched, 1.0 is done. Values between are the animation.
var _shown: PackedFloat32Array = []
var _is_cut: PackedByteArray = []
## Where the current swipe of each finger began.
var _swipe_start: Dictionary[int, Vector2] = {}
## After a swipe: the turning point the finger has to come back from before the next one.
var _turning_point: Dictionary[int, Vector2] = {}
var _direction: Dictionary[int, float] = {}


## Sound and extra pictures for a finished section.
func _section_done(_at: Vector2) -> void:
	pass


func _build() -> void:
	_before = Art.texture(step.ingredient_image)
	_after = Art.texture(step.result_image)
	var picture_size := _before.get_size()
	var fitted := picture_size * minf(MAX_AREA.size.x / picture_size.x, MAX_AREA.size.y / picture_size.y)
	_area = Rect2(MAX_AREA.get_center() - fitted / 2.0, fitted)
	_shown.resize(sections)
	_is_cut.resize(sections)
	_find_borders()
	_view = Control.new()
	_view.position = _area.position
	_view.size = _area.size
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_sections)
	add_child(_view)
	_add_tool(Vector2(200, 530), Vector2(0.5, 0.2))


func _find_borders() -> void:
	var used := Rect2(Art.pixels(_before, Vector2i(100, 100)).get_used_rect())
	var side := _side_axis()
	var from := used.position.dot(side) / 100.0
	var to := used.end.dot(side) / 100.0
	if to - from < 0.1:
		from = 0.0
		to = 1.0
	for i in sections + 1:
		_borders.append(lerpf(from, to, float(i) / sections))
	_borders[0] = 0.0
	_borders[sections] = 1.0
	_first_edge = from
	_last_edge = to


func _side_axis() -> Vector2:
	return Vector2(swipe_axis.y, swipe_axis.x)


## Middle of a section in this control, on the centre line of the ingredient.
func _section_centre(index: int) -> Vector2:
	var share := lerpf(_first_edge, _last_edge, (index + 0.5) / sections)
	var side := _side_axis()
	return _area.get_center() * swipe_axis + (_area.position + _area.size * share) * side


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
	if not _area.grow(TOLERANCE).has_point(at):
		_forget(finger)
		return
	if _turning_point.has(finger):
		# Already counted in this direction. Moving on does nothing, coming back starts the next swipe.
		var turning := _turning_point[finger]
		if (at - turning).dot(swipe_axis) * _direction[finger] >= 0.0:
			_turning_point[finger] = at
			return
		_turning_point.erase(finger)
		_swipe_start[finger] = turning
	if not _swipe_start.has(finger):
		_swipe_start[finger] = at
		return
	var way := at - _swipe_start[finger]
	var along := way.dot(swipe_axis)
	if way.length() >= swipe_length and absf(along) >= MIN_SLOPE * absf(way.dot(_side_axis())):
		_direction[finger] = signf(along)
		_turning_point[finger] = at
		_swipe_start.erase(finger)
		_finish_section(at - way / 2.0, at)


## Takes the nearest section that is still untouched, so that no swipe is wasted.
func _finish_section(middle: Vector2, finger_at: Vector2) -> void:
	var side := _side_axis()
	var best := -1
	var best_distance := INF
	for i in sections:
		var distance := absf((_section_centre(i) - middle).dot(side))
		if _is_cut[i] == 0 and distance < best_distance:
			best = i
			best_distance = distance
	if best < 0:
		return
	_is_cut[best] = 1
	_section_done(finger_at)
	create_tween().tween_method(_animate_section.bind(best), 0.0, 1.0, 0.25)
	var done := _is_cut.count(1)
	_set_progress(float(done) / sections)
	if done == sections:
		_finish()


func _animate_section(value: float, index: int) -> void:
	_shown[index] = value
	_view.queue_redraw()


func _draw_sections() -> void:
	var side := _side_axis()
	for i in sections:
		var share := Rect2(side * _borders[i], swipe_axis + side * (_borders[i + 1] - _borders[i]))
		if _shown[i] < 1.0:
			_draw_part(_before, share, Vector2.ZERO, 1.0 - _shown[i])
		if _shown[i] > 0.0:
			_draw_part(_after, share, _hop(_shown[i]), _shown[i])


## Offset of a section while it changes.
func _hop(_value: float) -> Vector2:
	return Vector2.ZERO


func _draw_part(picture: Texture2D, share: Rect2, offset: Vector2, alpha: float) -> void:
	var picture_size := picture.get_size()
	var target := Rect2(share.position * _area.size + offset, share.size * _area.size)
	var source := Rect2(share.position * picture_size, share.size * picture_size)
	_view.draw_texture_rect_region(picture, target, source, Color(1, 1, 1, alpha))


func _hint_points() -> PackedVector2Array:
	var centre := _section_centre(maxi(_is_cut.find(0), 0))
	var reach := swipe_axis * (_area.size.dot(swipe_axis) / 2.0 - 20.0)
	return [centre - reach, centre + reach]


func _play_finish() -> void:
	await get_tree().create_timer(0.5).timeout
