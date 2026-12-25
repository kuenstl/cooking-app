class_name FitText
extends RefCounted
## Makes the letters of a one-line label smaller until a long name like "Grießnockerlsuppe" fits.

const SMALLEST := 28


static func apply(label: Label, font_size: int, max_width: float) -> void:
	var font := label.get_theme_font("font")
	var fitting := font_size
	while fitting > SMALLEST and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitting).x > max_width:
		fitting -= 1
	label.add_theme_font_size_override("font_size", fitting)
