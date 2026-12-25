extends GestureBase
## Roll: swiping to the right rolls up the pancake from its left edge. Short strokes add up.

const ROLL_WIDTH := 170.0
const RESULT_RECT := Rect2(540, 500, 1040, 420)
const TOLERANCE := 90.0
const SOUND_DISTANCE := 150.0
const COLUMNS := 90

var _food: FoodStack
var _view: Control
var _roll: TextureRect
var _pictures: Array[Texture2D] = []
## Top and bottom of the pancake from 0.0 to 1.0 for every column of the picture.
var _spans: PackedVector2Array = []
var _rect: Rect2
var _first := 0.0
var _last := 1.0
var _travelled := 0.0
var _until_sound := 0.0


func _build() -> void:
	# The stack is only used to find out where the pancake lies.
	_food = _add_food(step.base_images, FOOD_RECT)
	_rect = _food.food_rect()
	_rect.position += FOOD_RECT.position
	_food.visible = false
	for picture in step.base_images:
		_pictures.append(Art.texture(picture))
	_find_spans()
	_view = Control.new()
	_view.position = _rect.position
	_view.size = _rect.size
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_rest)
	add_child(_view)
	_roll = _add_picture(step.piece_image, Vector2(ROLL_WIDTH, _rect.size.y), _rect.get_center())
	_roll.stretch_mode = TextureRect.STRETCH_SCALE
	_show(0.0)


func _find_spans() -> void:
	var pixels := Art.pixels(_pictures[0], Vector2i(COLUMNS, COLUMNS))
	var used := Rect2(pixels.get_used_rect())
	if used.has_area():
		_first = used.position.x / COLUMNS
		_last = used.end.x / COLUMNS
	for x in COLUMNS:
		var top := 1.0
		var bottom := 0.0
		for y in COLUMNS:
			if pixels.get_pixel(x, y).a > 0.5:
				top = minf(top, float(y) / COLUMNS)
				bottom = maxf(bottom, float(y + 1) / COLUMNS)
		_spans.append(Vector2(top, bottom))


func _touch_down(_finger: int, _at: Vector2) -> void:
	Sfx.play("streichen", 0.1)


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	if not BOARD_RECT.grow(TOLERANCE).has_point(to):
		return
	var way := maxf(0.0, to.x - from.x)
	_travelled += way
	_until_sound += way
	if _until_sound > SOUND_DISTANCE:
		_until_sound = 0.0
		Sfx.play("streichen", 0.15)
	var value := _travelled / ((_last - _first) * _rect.size.x)
	_show(minf(value, 1.0))
	_set_progress(value * 0.999)
	if value >= 1.0:
		_finish()


func _show(value: float) -> void:
	var front := lerpf(_first, _last, value)
	# The roll is as long as the widest part it has taken up so far.
	var top := 1.0
	var bottom := 0.0
	for x in mini(int(front * COLUMNS) + 1, COLUMNS):
		top = minf(top, _spans[x].x)
		bottom = maxf(bottom, _spans[x].y)
	_roll.visible = bottom > top and value > 0.0
	var height := maxf(0.0, bottom - top) * _rect.size.y
	var width := ROLL_WIDTH * lerpf(0.45, 1.0, value)
	_roll.size = Vector2(width, height)
	_roll.pivot_offset = _roll.size / 2.0
	_roll.position = _rect.position + Vector2(front * _rect.size.x - width / 2.0, top * _rect.size.y)
	_view.queue_redraw()


func _draw_rest() -> void:
	var front := lerpf(_first, _last, minf(_travelled / ((_last - _first) * _rect.size.x), 1.0))
	if front >= _last:
		return
	for picture in _pictures:
		var size_of_picture := picture.get_size()
		_view.draw_texture_rect_region(picture,
				Rect2(front * _rect.size.x, 0, (1.0 - front) * _rect.size.x, _rect.size.y),
				Rect2(front * size_of_picture.x, 0, (1.0 - front) * size_of_picture.x, size_of_picture.y))


func _hint_points() -> PackedVector2Array:
	var centre := FOOD_RECT.get_center()
	return [centre - Vector2(280, 0), centre + Vector2(280, 0)]


func _play_finish() -> void:
	# The roll turns and lies down in the middle, ready for the next step.
	var result := _add_food([step.result_image], RESULT_RECT)
	result.modulate.a = 0.0
	Sfx.play("schwupp")
	var tween := create_tween()
	tween.tween_property(_roll, "position", RESULT_RECT.get_center() - _roll.size / 2.0, 0.35).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_roll, "rotation", PI / 2.0, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(result, "modulate:a", 1.0, 0.25)
	tween.parallel().tween_property(_roll, "modulate:a", 0.0, 0.25)
	tween.tween_interval(0.3)
	await tween.finished
