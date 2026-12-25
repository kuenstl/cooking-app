class_name HintHand
extends TextureRect
## A hand that shows a gesture again and again: one point is a tap, several points are a swipe.

const HAND_SIZE := Vector2(230, 230)
## Where the finger tip is in the picture symbol_hand.
const TIP := Vector2(0.49, 0.06)
const SPEED := 750.0

var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	size = HAND_SIZE
	pivot_offset = HAND_SIZE * TIP
	z_index = 20
	visible = false


func _ready() -> void:
	texture = Art.texture("symbol_hand")


func play(points: PackedVector2Array) -> void:
	stop()
	if points.is_empty():
		return
	visible = true
	modulate.a = 0.0
	scale = Vector2.ONE
	position = _corner(points[0])
	_tween = create_tween().set_loops()
	_tween.tween_property(self, "position", _corner(points[0]), 0.0)
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_property(self, "scale", Vector2(0.82, 0.82), 0.18)
	if points.size() == 1:
		_tween.tween_property(self, "scale", Vector2.ONE, 0.18)
		_tween.tween_interval(0.35)
	else:
		for i in range(1, points.size()):
			var seconds := maxf(points[i - 1].distance_to(points[i]) / SPEED, 0.12)
			_tween.tween_property(self, "position", _corner(points[i]), seconds)
		_tween.tween_property(self, "scale", Vector2.ONE, 0.18)
	_tween.tween_property(self, "modulate:a", 0.0, 0.25)
	_tween.tween_interval(0.4)


func stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	visible = false


func _corner(tip: Vector2) -> Vector2:
	return tip - HAND_SIZE * TIP
