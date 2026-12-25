class_name GestureBase
extends Control
## Shared interface of all gestures.
##
## From outside: setup(step), start(), show_hint() and the two signals.
## A new gesture overrides only the methods below "Hooks". All positions are in this control (1920x1200).

## 0.0 to 1.0, never goes down.
signal progress(value: float)
## Sent once, after the closing animation.
signal completed

## Where things lie, the same for every gesture so that steps blend into each other.
const FOOD_RECT := Rect2(610, 380, 900, 670)
const BOARD_RECT := Rect2(470, 300, 1180, 830)
const SOURCE_RECT := Rect2(24, 480, 430, 430)
const TOOL_REST := Vector2(1785, 680)
## Touches above this line belong to the buttons of the banner.
const TOUCH_TOP := 240.0

## Seconds without progress until the hand shows the gesture.
@export var hint_delay := 5.0

var step: RecipeStep
var is_running := false

var _value := 0.0
var _finished := false
var _idle := 0.0
var _fingers: Dictionary[int, Vector2] = {}
var _hand: HintHand
var _tool: TextureRect
var _tool_tween: Tween


func setup(new_step: RecipeStep) -> void:
	step = new_step
	_build()
	_hand = HintHand.new()
	add_child(_hand)


func start() -> void:
	is_running = true
	_idle = 0.0


func show_hint() -> void:
	if is_running and _hand != null:
		_hand.play(_hint_points())


func is_hint_visible() -> bool:
	return _hand != null and _hand.visible


# --- Hooks for the gestures ---

## Create the pictures here.
func _build() -> void:
	pass


func _touch_down(_finger: int, _at: Vector2) -> void:
	pass


func _touch_move(_finger: int, _from: Vector2, _to: Vector2) -> void:
	pass


func _touch_up(_finger: int, _at: Vector2) -> void:
	pass


## One point shows a tap, several points show a swipe.
func _hint_points() -> PackedVector2Array:
	return []


## Closing animation, may use await.
func _play_finish() -> void:
	pass


# --- Tools for the gestures ---

func _set_progress(value: float) -> void:
	if value <= _value or _finished:
		return
	_value = minf(value, 1.0)
	_idle = 0.0
	_hand.stop()
	progress.emit(_value)


func _finish() -> void:
	if _finished:
		return
	_set_progress(1.0)
	_finished = true
	is_running = false
	_fingers.clear()
	_hand.stop()
	_rest_tool()
	await _play_finish()
	if is_inside_tree():
		completed.emit()


func _add_food(names: PackedStringArray, rect: Rect2) -> FoodStack:
	var food := FoodStack.new()
	food.position = rect.position
	food.size = rect.size
	add_child(food)
	food.set_pictures(names)
	return food


## Adds the picture that follows the finger. "tip" is the point of the picture that is under the finger.
func _add_tool(tool_size: Vector2, tip: Vector2) -> void:
	if step.tool_image.is_empty():
		return
	_tool = TextureRect.new()
	_tool.texture = Art.texture(step.tool_image)
	_tool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tool.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool.size = tool_size
	_tool.pivot_offset = tool_size * tip
	_tool.position = TOOL_REST - _tool.pivot_offset
	_tool.z_index = 10
	add_child(_tool)


func _move_tool(at: Vector2) -> void:
	if _tool == null:
		return
	if _tool_tween != null:
		_tool_tween.kill()
	_tool.position = at - _tool.pivot_offset


func _rest_tool() -> void:
	if _tool == null:
		return
	if _tool_tween != null:
		_tool_tween.kill()
	_tool_tween = create_tween()
	_tool_tween.tween_property(_tool, "position", TOOL_REST - _tool.pivot_offset, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A free picture around a centre point, for example a falling bit.
func _add_picture(picture: String, picture_size: Vector2, centre: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = Art.texture(picture)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = picture_size
	node.pivot_offset = picture_size / 2.0
	node.position = centre - picture_size / 2.0
	add_child(node)
	return node


## Fades the result picture in and the loose bits out, so that the dish looks the same in every step.
func _blend_into_result(food: FoodStack, bits: Array[TextureRect] = []) -> void:
	var tween := create_tween()
	tween.tween_interval(0.25)
	if not step.result_image.is_empty():
		var result := food.add_picture(step.result_image)
		result.modulate.a = 0.0
		tween.tween_property(result, "modulate:a", 1.0, 0.4)
	else:
		tween.tween_interval(0.4)
	for bit in bits:
		tween.parallel().tween_property(bit, "modulate:a", 0.0, 0.4)
	await tween.finished


## A little shake that says "touch me".
func _wiggle(node: Control) -> void:
	node.pivot_offset = node.size / 2.0
	var tween := node.create_tween()
	for angle: float in [0.07, -0.07, 0.04, 0.0]:
		tween.tween_property(node, "rotation", angle, 0.07)


# --- Input ---

func _process(delta: float) -> void:
	if not is_running:
		return
	_idle += delta
	if _idle >= hint_delay and not _hand.visible:
		show_hint()


func _input(event: InputEvent) -> void:
	if not is_running:
		return
	if event is InputEventScreenTouch:
		var touch := make_input_local(event) as InputEventScreenTouch
		if touch.pressed and not touch.canceled:
			if touch.position.y < TOUCH_TOP:
				return
			if _hand.visible:
				_hand.stop()
				# Wrong attempts do not count as progress, so the hand comes back soon.
				_idle = maxf(0.0, hint_delay - 2.5)
			_fingers[touch.index] = touch.position
			_touch_down(touch.index, touch.position)
		elif _fingers.has(touch.index):
			_lift(touch.index)
	elif event is InputEventScreenDrag:
		var drag := make_input_local(event) as InputEventScreenDrag
		if _fingers.has(drag.index):
			var from := _fingers[drag.index]
			_fingers[drag.index] = drag.position
			_touch_move(drag.index, from, drag.position)


func _notification(what: int) -> void:
	# Fingers that were down when the app lost focus never report "up".
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		for finger: int in _fingers.keys():
			_lift(finger)


func _lift(finger: int) -> void:
	var at := _fingers[finger]
	_fingers.erase(finger)
	_touch_up(finger, at)
	if _fingers.is_empty():
		_rest_tool()
