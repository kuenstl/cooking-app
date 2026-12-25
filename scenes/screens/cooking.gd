extends Screen
## Leads through the steps of a recipe. Each step is one gesture scene.

const GESTURE_PATH := "res://scenes/gestures/%s.tscn"

var step_index := -1
var gesture: GestureBase

@onready var _holder: Control = %GestureHolder
@onready var _banner: Panel = %Banner
@onready var _icon: TextureRect = %StepIcon
@onready var _text: Label = %StepText
@onready var _dots: StepDots = %Dots
@onready var _badge: BigButton = %AdultBadge


func _ready() -> void:
	%Home.pressed.connect(go.bind(&"kitchen"))
	%Speaker.pressed.connect(_read_step)
	_badge.pressed.connect(Voice.say_phrase.bind("mit_erwachsenen"))
	_next_step()


func _next_step() -> void:
	step_index += 1
	if step_index >= recipe.steps.size():
		go(&"finish", recipe)
		return
	var step := recipe.steps[step_index]
	var path := GESTURE_PATH % step.gesture
	if not ResourceLoader.exists(path):
		push_error("Geste fehlt, Schritt wird übersprungen: " + path)
		_next_step()
		return
	var previous := gesture
	gesture = (load(path) as PackedScene).instantiate() as GestureBase
	_holder.add_child(gesture)
	# The old step lies on top and fades out, so that the food does not flicker.
	_holder.move_child(gesture, 0)
	gesture.setup(step)
	gesture.progress.connect(_dots.set_value)
	gesture.completed.connect(_on_completed, CONNECT_ONE_SHOT)
	if previous != null:
		var fade := previous.create_tween()
		fade.tween_property(previous, "modulate:a", 0.0, 0.3)
		fade.tween_callback(previous.queue_free)
	_icon.texture = Art.texture(step.icon)
	_text.text = step.text
	_dots.show_step(recipe.steps.size(), step_index)
	_dots.position.x = (_banner.size.x + 200.0 - _dots.custom_minimum_size.x) / 2.0
	_badge.visible = step.needs_adult
	_read_step()
	gesture.start()


func _on_completed() -> void:
	Sfx.play("fertig")
	Sparkles.burst(%Stage, GestureBase.FOOD_RECT.get_center())
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree() and not is_queued_for_deletion():
		_next_step()


func _read_step() -> void:
	var step := recipe.steps[step_index]
	Voice.say(step.text, step.voice)
