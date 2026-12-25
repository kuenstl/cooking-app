extends GestureBase
## Wrap: pull the edge of the dough to the middle, all around. The first base picture is the dough, the others lie on it.

const FLAPS := 5
const TOLERANCE := 90.0
## Where the dough folds, as part of the radius.
const FOLD := 0.5
## From here on a flap closes by itself after letting go.
const ENOUGH := 0.35
const DUMPLING_SIZE := Vector2(420, 420)
## Drawn where the dough is folded, in the colour of the outlines in the pictures.
const OUTLINE := Color("4b2a1e")
const OUTLINE_WIDTH := 11.0
const UNDERSIDE := Color(0.95, 0.92, 0.86)

var _view: Control
var _dough: Texture2D
var _on_top: FoodStack
var _flaps: Control
## 0.0 is open, 1.0 is closed. This is what counts.
var _closed: PackedFloat32Array = []
## The same as it looks right now. It runs behind while a flap closes or opens by itself.
var _shown: PackedFloat32Array = []
var _flap_tweens: Dictionary[int, Tween] = {}
var _held: Dictionary[int, int] = {}
var _radius := 0.0
## Where the dough really ends inside its picture.
var _edge := 0.0


func _build() -> void:
	_dough = Art.texture(step.base_images[0])
	_radius = minf(FOOD_RECT.size.x, FOOD_RECT.size.y) / 2.0
	var used := Art.pixels(_dough, Vector2i(96, 96)).get_used_rect()
	_edge = _radius * (used.size.x / 96.0 if used.has_area() else 1.0) * 0.98
	_closed.resize(FLAPS)
	_shown.resize(FLAPS)
	_view = _add_canvas(_draw_middle)
	_on_top = _add_food(step.base_images.slice(1), FOOD_RECT)
	_flaps = _add_canvas(_draw_flaps)


func _add_canvas(paint: Callable) -> Control:
	var canvas := Control.new()
	canvas.position = FOOD_RECT.get_center()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(paint)
	add_child(canvas)
	return canvas


func _angle(index: int) -> float:
	return TAU * index / FLAPS - PI / 2.0


func _draw_middle() -> void:
	var fold := _radius * FOLD
	var corner := fold / cos(PI / FLAPS)
	var points: PackedVector2Array = []
	for i in FLAPS:
		points.append(Vector2.from_angle(_angle(i) + PI / FLAPS) * corner)
	_draw_dough(_view, points, points, Color.WHITE)


## The open flaps lie flat, the closed ones are mirrored at the fold.
func _draw_flaps() -> void:
	var order := range(FLAPS)
	order.sort_custom(func(a: int, b: int) -> bool: return _shown[a] < _shown[b])
	for i: int in order:
		var out := Vector2.from_angle(_angle(i))
		var side := out.orthogonal()
		var fold := _radius * FOLD
		var half := fold * tan(PI / FLAPS)
		var flat: PackedVector2Array = [out * fold - side * half, out * fold + side * half]
		for k in range(8, -9, -1):
			flat.append(out.rotated(-PI / FLAPS * k / 8.0) * _radius)
		var folded: PackedVector2Array = []
		var turn := lerpf(1.0, -1.0, _shown[i])
		for point in flat:
			var along := point.dot(out)
			folded.append(point + out * ((along - fold) * (turn - 1.0)))
		# While it stands upright it is only a line.
		if absf(turn) > 0.02:
			_draw_dough(_flaps, folded, flat, Color.WHITE if turn > 0.0 else UNDERSIDE)
		_draw_outline(i, turn)


## A flap that moves shows its fold, and its sides once they are free.
func _draw_outline(index: int, turn: float) -> void:
	var out := Vector2.from_angle(_angle(index))
	var fold := _radius * FOLD
	var corners: PackedVector2Array = []
	for side: int in [-1, 1]:
		var along := out.rotated(side * PI / FLAPS)
		var from := along * fold / cos(PI / FLAPS)
		var to := along * _edge
		to += out * ((to.dot(out) - fold) * (turn - 1.0))
		corners.append(from)
		if _shown[index] > 0.0 or _shown[posmod(index + side, FLAPS)] > 0.0:
			_draw_line(from, to)
	if _shown[index] > 0.0:
		_draw_line(corners[0], corners[1])


func _draw_line(from: Vector2, to: Vector2) -> void:
	_flaps.draw_line(from, to, OUTLINE, OUTLINE_WIDTH, true)
	for point: Vector2 in [from, to]:
		_flaps.draw_circle(point, OUTLINE_WIDTH / 2.0, OUTLINE)


func _draw_dough(canvas: Control, points: PackedVector2Array, source: PackedVector2Array, colour: Color) -> void:
	var uv: PackedVector2Array = []
	for point in source:
		uv.append(point / (_radius * 2.0) + Vector2(0.5, 0.5))
	canvas.draw_colored_polygon(points, colour, uv, _dough)


func _touch_down(finger: int, at: Vector2) -> void:
	if at.distance_to(FOOD_RECT.get_center()) > _radius + TOLERANCE:
		_wiggle(_on_top)
		return
	Sfx.play("knopf")
	_grab(finger, at)


func _touch_move(finger: int, from: Vector2, to: Vector2) -> void:
	if not _held.has(finger):
		return
	var index := _held[finger]
	if _flap_tweens.has(index):
		# Taken again while it was still falling open: go on from there.
		_stop_flap(index)
		_closed[index] = _shown[index]
	var centre := FOOD_RECT.get_center()
	var way := from.distance_to(centre) - to.distance_to(centre)
	_closed[index] = clampf(_closed[index] + way / (_radius * 0.75), 0.0, 1.0)
	_show_flap(_closed[index], index)
	if _closed[index] >= 1.0:
		_held.erase(finger)
		_flap_done()


func _touch_up(finger: int, _at: Vector2) -> void:
	if not _held.has(finger):
		return
	var index := _held[finger]
	_held.erase(finger)
	var closes := _closed[index] >= ENOUGH
	_closed[index] = 1.0 if closes else 0.0
	_stop_flap(index)
	var tween := create_tween()
	tween.tween_method(_show_flap.bind(index), _shown[index], _closed[index], 0.18)
	tween.tween_callback(_stop_flap.bind(index))
	_flap_tweens[index] = tween
	if closes:
		_flap_done()


func _show_flap(value: float, index: int) -> void:
	_shown[index] = value
	_flaps.queue_redraw()


func _stop_flap(index: int) -> void:
	if _flap_tweens.has(index):
		_flap_tweens[index].kill()
		_flap_tweens.erase(index)


## The open flap that is closest to the finger.
func _grab(finger: int, at: Vector2) -> void:
	var angle := (at - FOOD_RECT.get_center()).angle()
	var best := -1
	for i in FLAPS:
		if _closed[i] >= 1.0 or _is_pulled(i):
			continue
		if best < 0 or absf(angle_difference(_angle(i), angle)) < absf(angle_difference(_angle(best), angle)):
			best = i
	if best >= 0:
		var resting: Variant = _held.find_key(best)
		if resting != null:
			_held.erase(resting)
		_held[finger] = best


## A resting hand only lies on a flap, so another finger may take it. A flap that is being pulled stays with its finger.
func _is_pulled(index: int) -> bool:
	return _held.values().has(index) and _closed[index] > 0.02


func _flap_done() -> void:
	Sfx.play("streichen", 0.1)
	var done := 0
	for value in _closed:
		if value >= 1.0:
			done += 1
	_set_progress(float(done) / FLAPS * 0.999)
	if done >= FLAPS:
		_finish()


func _hint_points() -> PackedVector2Array:
	var centre := FOOD_RECT.get_center()
	for i in FLAPS:
		if _closed[i] < 1.0:
			return [centre + Vector2.from_angle(_angle(i)) * _radius * 0.9, centre]
	return [centre]


func _play_finish() -> void:
	await create_tween().tween_interval(0.35).finished
	var dumpling := _add_picture(step.result_image, DUMPLING_SIZE, FOOD_RECT.get_center())
	dumpling.modulate.a = 0.0
	dumpling.scale = Vector2(1.3, 1.3)
	Sfx.play("plumps")
	var tween := create_tween().set_parallel()
	tween.tween_property(dumpling, "modulate:a", 1.0, 0.2)
	tween.tween_property(dumpling, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for node: Control in [_view, _on_top, _flaps]:
		tween.tween_property(node, "modulate:a", 0.0, 0.25)
	await tween.finished
	await create_tween().tween_interval(0.35).finished
