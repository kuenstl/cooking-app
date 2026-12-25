extends GestureBase
## Sprinkle: take a pinch from the bowl and move over the food. Bits fall as long as the finger is above it.

const TOLERANCE := 70.0
const DROP_DISTANCE := 26.0
const DROP_PAUSE := 0.16
const SCATTER := 75.0
const BIT_SIZE := Vector2(40, 40)

@export var needed_bits := 46

var _food: FoodStack
var _bowl: FoodStack
var _bits: Array[TextureRect] = []
var _holding: Dictionary[int, bool] = {}
var _travelled := 0.0
var _waited := 0.0


func _build() -> void:
	_food = _add_food(step.base_images, FOOD_RECT)
	_bowl = _add_food([step.ingredient_image], SOURCE_RECT)
	_add_tool(Vector2(200, 200), Vector2(0.5, 0.5))
	if _tool != null:
		_tool.visible = false


func _touch_down(finger: int, at: Vector2) -> void:
	if SOURCE_RECT.grow(TOLERANCE).has_point(at):
		_holding[finger] = true
		Sfx.play("knopf")
		_wiggle(_bowl)
		_show_pinch(at)
	else:
		# She tried to start on the food: show where the ingredient is.
		_wiggle(_bowl)


func _touch_move(finger: int, from: Vector2, to: Vector2) -> void:
	if not _holding.has(finger):
		# Sliding over the bowl also picks up a pinch.
		if not SOURCE_RECT.has_point(to):
			return
		_holding[finger] = true
		Sfx.play("knopf")
	_show_pinch(to)
	if not _food.is_on_food(to - _food.position):
		return
	_travelled += from.distance_to(to)
	while _travelled >= DROP_DISTANCE and is_running:
		_travelled -= DROP_DISTANCE
		_drop(to)


func _touch_up(finger: int, _at: Vector2) -> void:
	_holding.erase(finger)
	if _holding.is_empty() and _tool != null:
		_tool.visible = false


func _process(delta: float) -> void:
	super(delta)
	if not is_running:
		return
	# Holding still above the food works too, only slower.
	_waited += delta
	if _waited < DROP_PAUSE:
		return
	_waited = 0.0
	for finger: int in _holding.keys():
		if is_running and _fingers.has(finger) and _food.is_on_food(_fingers[finger] - _food.position):
			_drop(_fingers[finger])


func _show_pinch(at: Vector2) -> void:
	if _tool != null:
		_tool.visible = true
	_move_tool(at)


func _drop(at: Vector2) -> void:
	var target := at
	for attempt in 6:
		var candidate := at + Vector2.from_angle(randf() * TAU) * SCATTER * sqrt(randf())
		if _food.is_on_food(candidate - _food.position):
			target = candidate
			break
	var bit := TextureRect.new()
	bit.texture = Art.texture(step.piece_image)
	bit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bit.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bit.size = BIT_SIZE
	bit.pivot_offset = BIT_SIZE / 2.0
	bit.position = target - BIT_SIZE / 2.0 - Vector2(0, 60)
	bit.scale = Vector2(1.5, 1.5)
	add_child(bit)
	_bits.append(bit)
	var tween := bit.create_tween().set_parallel()
	tween.tween_property(bit, "position:y", target.y - BIT_SIZE.y / 2.0, 0.2).set_ease(Tween.EASE_IN)
	tween.tween_property(bit, "scale", Vector2.ONE, 0.2)
	Sfx.play("streuen", 0.2)
	_set_progress(float(_bits.size()) / needed_bits)
	if _bits.size() >= needed_bits:
		_finish()


func _hint_points() -> PackedVector2Array:
	var centre := FOOD_RECT.get_center()
	return [SOURCE_RECT.get_center(), centre + Vector2(-180, -60), centre + Vector2(180, -60), centre + Vector2(0, 90)]


func _play_finish() -> void:
	_holding.clear()
	if _tool != null:
		_tool.visible = false
	# Blend into the finished picture, so that the dish looks the same everywhere.
	var finished := _food.add_picture(step.result_image)
	finished.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.25)
	tween.tween_property(finished, "modulate:a", 1.0, 0.4)
	for bit in _bits:
		tween.parallel().tween_property(bit, "modulate:a", 0.0, 0.4)
	await tween.finished
