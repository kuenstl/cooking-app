class_name BigButton
extends Button
## Round picture button, never smaller than 160 px, with sound and a little bounce.

const MIN_SIZE := Vector2(170, 170)

@export var picture := ""

var _tween: Tween


func _ready() -> void:
	custom_minimum_size = custom_minimum_size.max(MIN_SIZE)
	focus_mode = Control.FOCUS_NONE
	if not picture.is_empty():
		icon = Art.texture(picture)
		expand_icon = true
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button_down.connect(_on_down)
	button_up.connect(_bounce_to.bind(Vector2.ONE))


## Gently calls for attention until it is pressed.
func pulse() -> void:
	pivot_offset = size / 2.0
	_restart_tween().set_loops()
	_tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.5).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func _on_down() -> void:
	Sfx.play("knopf")
	_bounce_to(Vector2(0.9, 0.9))


func _bounce_to(target: Vector2) -> void:
	pivot_offset = size / 2.0
	_restart_tween()
	_tween.tween_property(self, "scale", target, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _restart_tween() -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	return _tween
