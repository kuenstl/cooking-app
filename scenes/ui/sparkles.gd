class_name Sparkles
extends RefCounted
## A short burst of little stars as praise.

static func burst(parent: Control, centre: Vector2, count := 12, reach := 330.0) -> void:
	for i in count:
		var star := TextureRect.new()
		star.texture = Art.texture("funkeln")
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.size = Vector2.ONE * randf_range(50, 90)
		star.pivot_offset = star.size / 2.0
		star.position = centre - star.size / 2.0
		star.scale = Vector2.ZERO
		star.z_index = 15
		parent.add_child(star)
		var angle := TAU * i / count + randf_range(-0.2, 0.2)
		var target := star.position + Vector2.from_angle(angle) * reach * randf_range(0.7, 1.15)
		var tween := star.create_tween()
		tween.set_parallel()
		tween.tween_property(star, "position", target, 0.8).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tween.tween_property(star, "scale", Vector2.ONE, 0.25)
		tween.tween_property(star, "rotation", randf_range(-1.5, 1.5), 0.8)
		tween.tween_property(star, "modulate:a", 0.0, 0.35).set_delay(0.5)
		tween.chain().tween_callback(star.queue_free)
