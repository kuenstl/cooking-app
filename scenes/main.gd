extends Control
## Shows one screen at a time and fades between them.

const SCREENS: Dictionary[StringName, PackedScene] = {
	&"kitchen": preload("res://scenes/screens/kitchen.tscn"),
	&"cooking": preload("res://scenes/screens/cooking.tscn"),
	&"finish": preload("res://scenes/screens/finish.tscn"),
	&"recipe_card": preload("res://scenes/screens/recipe_card.tscn"),
	&"cookbook": preload("res://scenes/screens/cookbook.tscn"),
}

var current_name: StringName = &""
var current: Screen

var _switching := false

@onready var _holder: Control = %Holder
@onready var _curtain: ColorRect = %Curtain


func _ready() -> void:
	show_screen(&"kitchen")


func show_screen(screen: StringName, recipe: Recipe = null) -> void:
	if _switching or not SCREENS.has(screen):
		return
	_switching = true
	Voice.stop()
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	if current != null:
		var close := create_tween()
		close.tween_property(_curtain, "modulate:a", 1.0, 0.18)
		await close.finished
		current.queue_free()
	current = SCREENS[screen].instantiate() as Screen
	current.recipe = recipe
	current.navigate.connect(show_screen)
	current_name = screen
	_holder.add_child(current)
	_switching = false
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(_curtain, "modulate:a", 0.0, 0.22)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()


## The back button of the tablet never closes the game by accident.
func _go_back() -> void:
	if current_name != &"kitchen":
		show_screen(&"kitchen")
