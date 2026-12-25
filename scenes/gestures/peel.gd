extends SwipeSections
## Peel: every swipe along the ingredient takes off one strip of the skin.


func _init() -> void:
	swipe_axis = Vector2.RIGHT
	swipe_length = 220.0
	sections = 5


func _section_done(at: Vector2) -> void:
	Sfx.play("hobeln", 0.1)
	if step.piece_image.is_empty():
		return
	# The strip of skin falls off.
	var strip := _add_picture(step.piece_image, Vector2(300, 120), at)
	var tween := strip.create_tween().set_parallel()
	tween.tween_property(strip, "position:y", strip.position.y + 330.0, 0.7) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(strip, "rotation", randf_range(-1.2, 1.2), 0.7)
	tween.tween_property(strip, "modulate:a", 0.0, 0.25).set_delay(0.45)
	tween.chain().tween_callback(strip.queue_free)
