extends GestureBase
## Slice: rubbing up and down the slicer makes slices fly into the bowl. "tool_image" is the slicer.

const SLICER_RECT := Rect2(520, 310, 420, 810)
const BOWL_RECT := Rect2(1010, 420, 600, 600)
const PIECE_SIZE := Vector2(300, 330)
const SLICE_SIZE := Vector2(120, 120)
const TOLERANCE := 110.0

@export var needed_slices := 12
@export var distance_per_slice := 230.0

var _bowl: FoodStack
var _piece: TextureRect
var _slices: Array[TextureRect] = []
var _travelled := 0.0


func _build() -> void:
	_bowl = _add_food(step.base_images, BOWL_RECT)
	_add_picture(step.tool_image, SLICER_RECT.size, SLICER_RECT.get_center())
	_piece = _add_picture(step.ingredient_image, PIECE_SIZE, SLICER_RECT.get_center() - Vector2(0, 120))


func _touch_down(_finger: int, at: Vector2) -> void:
	if SLICER_RECT.grow(TOLERANCE).has_point(at):
		Sfx.play("knopf")
		_slide_to(at)
	else:
		_wiggle(_piece)


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	if not SLICER_RECT.grow(TOLERANCE).has_point(to):
		return
	_slide_to(to)
	_travelled += absf(to.y - from.y)
	_set_progress(_travelled / (needed_slices * distance_per_slice) * 0.999)
	while _slices.size() < needed_slices and _travelled >= (_slices.size() + 1) * distance_per_slice:
		_cut_slice()
	if _slices.size() >= needed_slices:
		_finish()


func _slide_to(at: Vector2) -> void:
	var y := clampf(at.y, SLICER_RECT.position.y + 190.0, SLICER_RECT.end.y - 170.0)
	_piece.position.y = y - PIECE_SIZE.y / 2.0


func _cut_slice() -> void:
	Sfx.play("hobeln", 0.12)
	var reach := BOWL_RECT.size.x * 0.28
	var target := BOWL_RECT.get_center() + Vector2.from_angle(randf() * TAU) * reach * sqrt(randf())
	var slice := _add_picture(step.piece_image, SLICE_SIZE, SLICER_RECT.get_center() + Vector2(120, 60))
	_slices.append(slice)
	var tween := slice.create_tween().set_parallel()
	tween.tween_property(slice, "position:x", target.x - SLICE_SIZE.x / 2.0, 0.35)
	tween.tween_property(slice, "position:y", target.y - SLICE_SIZE.y / 2.0, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(slice, "rotation", randf_range(-2.0, 2.0), 0.35)
	# The piece gets shorter with every slice.
	_piece.scale.y = lerpf(1.0, 0.25, float(_slices.size()) / needed_slices)


func _hint_points() -> PackedVector2Array:
	var x := SLICER_RECT.get_center().x
	var top := Vector2(x, SLICER_RECT.position.y + 200)
	var bottom := Vector2(x, SLICER_RECT.end.y - 200)
	return [top, bottom, top, bottom]


func _play_finish() -> void:
	create_tween().tween_property(_piece, "modulate:a", 0.0, 0.3)
	await create_tween().tween_interval(0.3).finished
	await _blend_into_result(_bowl, _slices)
