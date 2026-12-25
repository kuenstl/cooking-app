extends GestureBase
## Tear: every pull tears a piece off. One long movement can tear several pieces.

const PIECES := 8
const PULL := 100.0
const TOLERANCE := 70.0
## How far a loose piece moves out.
const GAP := 24.0
## How uneven the torn edges are.
const JAGS := 5
const CRUMB := Color("fff0b8")

var _pan: FoodStack
var _pieces: Array[Node2D] = []
var _middles: PackedFloat32Array = []
var _is_loose: PackedByteArray = []
var _pulled: Dictionary[int, float] = {}
## Middle and size of the food on the screen, whatever size the picture has.
var _centre: Vector2
var _radius := 0.0


func _build() -> void:
	_pan = _add_food(step.base_images, FOOD_RECT)
	var texture := Art.texture(step.ingredient_image)
	var picture_size := texture.get_size()
	var factor := minf(FOOD_RECT.size.x / picture_size.x, FOOD_RECT.size.y / picture_size.y)
	var pixels := Art.pixels(texture, Vector2i(96, 96))
	var used := Rect2(pixels.get_used_rect())
	if not used.has_area():
		used = Rect2(0, 0, 96, 96)
	used.position *= picture_size / 96.0
	used.size *= picture_size / 96.0
	var middle := used.get_center()
	_centre = FOOD_RECT.get_center() + (middle - picture_size / 2.0) * factor
	_radius = maxf(used.size.x, used.size.y) / 2.0 * factor
	var tears: Array[PackedVector2Array] = []
	for i in PIECES:
		tears.append(_make_tear(TAU * (i + randf_range(-0.15, 0.15)) / PIECES))
	for i in PIECES:
		_add_piece(texture, middle, factor, tears[i], tears[(i + 1) % PIECES])
		_middles.append(TAU * (i + 0.5) / PIECES)
		_is_loose.append(0)
	_add_tool(Vector2(190, 500), Vector2(0.5, 0.05))


## A jagged line from the middle to beyond the edge.
func _make_tear(angle: float) -> PackedVector2Array:
	var line: PackedVector2Array = [Vector2.ZERO]
	var along := Vector2.from_angle(angle)
	for i in range(1, JAGS + 1):
		var side := along.orthogonal() * randf_range(-15, 15)
		line.append(along * _radius * 1.15 * i / JAGS + side)
	return line


func _add_piece(texture: Texture2D, middle: Vector2, factor: float, first: PackedVector2Array, second: PackedVector2Array) -> void:
	var outline := first.duplicate()
	var from := first[-1]
	outline.append(from.rotated(from.angle_to(second[-1]) / 2.0) * 1.15)
	for i in range(second.size() - 1, 0, -1):
		outline.append(second[i])
	var uv: PackedVector2Array = []
	for point in outline:
		uv.append(point / factor + middle)
	var piece := Polygon2D.new()
	piece.texture = texture
	piece.polygon = outline
	piece.uv = uv
	piece.position = _centre
	add_child(piece)
	# The soft inside shows at the torn edges.
	for line: PackedVector2Array in [first, second]:
		var edge := Line2D.new()
		edge.points = _until_radius(line)
		edge.width = 9.0
		edge.default_color = CRUMB
		edge.joint_mode = Line2D.LINE_JOINT_ROUND
		edge.visible = false
		piece.add_child(edge)
	_pieces.append(piece)


func _until_radius(line: PackedVector2Array) -> PackedVector2Array:
	var inside: PackedVector2Array = []
	for point in line:
		if point.length() < _radius * 0.94:
			inside.append(point)
	return inside


func _touch_down(finger: int, at: Vector2) -> void:
	_move_tool(at)
	Sfx.play("knopf")
	_pulled[finger] = 0.0


func _touch_move(finger: int, from: Vector2, to: Vector2) -> void:
	_move_tool(to)
	if to.distance_to(_centre) > _radius + TOLERANCE + PULL:
		return
	_pulled[finger] += from.distance_to(to)
	if _pulled[finger] >= PULL:
		_pulled[finger] = 0.0
		_tear_off(_nearest(to))


func _touch_up(finger: int, _at: Vector2) -> void:
	_pulled.erase(finger)


func _nearest(at: Vector2) -> int:
	var angle := (at - _centre).angle()
	var best := -1
	for i in PIECES:
		if _is_loose[i] == 0 and (best < 0 or _away(i, angle) < _away(best, angle)):
			best = i
	return best


func _away(index: int, angle: float) -> float:
	return absf(angle_difference(_middles[index], angle))


func _tear_off(index: int) -> void:
	if index < 0:
		return
	_is_loose[index] = 1
	Sfx.play("reissen", 0.12)
	var piece := _pieces[index]
	for edge: Line2D in piece.get_children():
		edge.visible = true
	var tween := piece.create_tween().set_parallel()
	tween.tween_property(piece, "position", _centre + Vector2.from_angle(_middles[index]) * GAP, 0.18) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(piece, "rotation", randf_range(-0.09, 0.09), 0.18)
	var loose := _is_loose.count(1)
	_set_progress(float(loose) / PIECES * 0.999)
	if loose >= PIECES:
		_finish()


func _hint_points() -> PackedVector2Array:
	var index := maxi(_is_loose.find(0), 0)
	var out := Vector2.from_angle(_middles[index])
	return [_centre + out * 40.0, _centre + out * (_radius + 60.0)]


func _play_finish() -> void:
	await create_tween().tween_interval(0.35).finished
	var tween := create_tween().set_parallel()
	for piece in _pieces:
		tween.tween_property(piece, "modulate:a", 0.0, 0.4).set_delay(0.25)
	await _blend_into_result(_pan)
