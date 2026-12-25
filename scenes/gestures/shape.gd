extends GestureBase
## Shape: rubbing over a lump of dough turns it into a smooth dumpling. "amount" is the number of lumps.

const LUMP_SIZE := Vector2(330, 264)
const REACH := 230.0
const SOUND_DISTANCE := 240.0

@export_range(1, 5) var default_amount := 3
@export var distance_per_lump := 900.0

var _lumps: Array[TextureRect] = []
var _shaped: Array[TextureRect] = []
var _rubbed: PackedFloat32Array = []
var _until_sound := 0.0


func _build() -> void:
	var amount := step.amount if step.amount > 0 else default_amount
	var gap := BOARD_RECT.size.x / amount
	for i in amount:
		# Zigzag, so that the lumps have room.
		var offset := 0.0 if amount == 1 else (-110.0 if i % 2 == 0 else 130.0)
		var place := Vector2(BOARD_RECT.position.x + gap * (i + 0.5), BOARD_RECT.get_center().y + offset)
		_lumps.append(_add_picture(step.ingredient_image, LUMP_SIZE, place))
		var shaped := _add_picture(step.result_image, LUMP_SIZE, place)
		shaped.modulate.a = 0.0
		_shaped.append(shaped)
		_rubbed.append(0.0)
	_add_tool(Vector2(190, 500), Vector2(0.5, 0.2))


func _touch_down(_finger: int, at: Vector2) -> void:
	_move_tool(at)
	Sfx.play("ruehren", 0.1)
	var index := _nearest(at)
	if index >= 0:
		_wiggle(_lumps[index])


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	_move_tool(to)
	var index := _nearest(to)
	if index < 0:
		return
	var way := from.distance_to(to)
	_until_sound += way
	if _until_sound > SOUND_DISTANCE:
		_until_sound = 0.0
		Sfx.play("ruehren", 0.15)
	_rubbed[index] = minf(_rubbed[index] + way, distance_per_lump)
	var value := _rubbed[index] / distance_per_lump
	_shaped[index].modulate.a = value
	_lumps[index].modulate.a = 1.0 - value * value
	if value >= 1.0:
		Sfx.play("plumps", 0.1)
		_hop(_shaped[index])
	var total := 0.0
	for part in _rubbed:
		total += part
	_set_progress(total / (distance_per_lump * _lumps.size()) * 0.999)
	if _nearest_open() < 0:
		_finish()


## The closest lump under the finger that is not finished yet.
func _nearest(at: Vector2) -> int:
	var best := -1
	var best_distance := REACH
	for i in _lumps.size():
		var distance := _centre(i).distance_to(at)
		if _rubbed[i] < distance_per_lump and distance < best_distance:
			best = i
			best_distance = distance
	return best


func _nearest_open() -> int:
	for i in _lumps.size():
		if _rubbed[i] < distance_per_lump:
			return i
	return -1


func _centre(index: int) -> Vector2:
	return _lumps[index].position + LUMP_SIZE / 2.0


func _hop(node: Control) -> void:
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2(1.15, 1.15), 0.1)
	tween.tween_property(node, "scale", Vector2.ONE, 0.15)


func _hint_points() -> PackedVector2Array:
	var centre := _centre(maxi(_nearest_open(), 0))
	var left := centre - Vector2(100, 0)
	var right := centre + Vector2(100, 0)
	return [left, right, left, right]


func _play_finish() -> void:
	await get_tree().create_timer(0.5).timeout
