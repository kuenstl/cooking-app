extends Screen
## Shows all stickers. An earned sticker opens the recipe card, an empty place starts cooking.

const PLACE_SIZE := Vector2(400, 440)
const NOT_YET := Color(0.75, 0.75, 0.75, 0.35)


func _ready() -> void:
	%Home.pressed.connect(go.bind(&"kitchen"))
	for dish in RecipeCatalog.load_all():
		%Stickers.add_child(_make_place(dish))
	Voice.say_phrase("kochbuch_offen")


func _make_place(dish: Recipe) -> BigButton:
	var earned := SaveGame.has_sticker(dish.id)
	var place := BigButton.new()
	place.theme_type_variation = &"StickerButton"
	place.custom_minimum_size = PLACE_SIZE
	place.mouse_filter = Control.MOUSE_FILTER_PASS
	place.pressed.connect(go.bind(&"recipe_card" if earned else &"cooking", dish))
	var sticker := TextureRect.new()
	sticker.texture = Art.texture(dish.sticker_image)
	sticker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sticker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sticker.position = Vector2(40, 20)
	sticker.size = Vector2(320, 320)
	sticker.modulate = Color.WHITE if earned else NOT_YET
	place.add_child(sticker)
	var title := Label.new()
	title.text = dish.title
	title.add_theme_font_size_override("font_size", 40)
	title.clip_text = true
	title.position = Vector2(10, 345)
	title.size = Vector2(PLACE_SIZE.x - 20, 75)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(title)
	return place
