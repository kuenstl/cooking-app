extends Screen
## An open book with all stickers. An earned sticker opens the recipe card, an empty place starts cooking.

## Two pages side by side: one column on each page, and two columns when there are more dishes.
const MAX_IN_TWO_COLUMNS := 4
const PLACE_HEIGHT := 415.0
const STICKER_SIZE := 320.0
const NOT_YET := Color(1, 1, 1, 0.28)


func _ready() -> void:
	%Home.pressed.connect(go.bind(&"kitchen"))
	var dishes := RecipeCatalog.load_all()
	var stickers := %Stickers as GridContainer
	stickers.columns = 2 if dishes.size() <= MAX_IN_TWO_COLUMNS else 4
	var width := floorf((%PageScroll as ScrollContainer).size.x / stickers.columns)
	for dish in dishes:
		stickers.add_child(_make_place(dish, width))
	Voice.say_phrase("kochbuch_offen")


func _make_place(dish: Recipe, width: float) -> BigButton:
	var earned := SaveGame.has_sticker(dish.id)
	var place := BigButton.new()
	place.theme_type_variation = &"PlainButton"
	place.custom_minimum_size = Vector2(width, PLACE_HEIGHT)
	place.mouse_filter = Control.MOUSE_FILTER_PASS
	place.pressed.connect(go.bind(&"recipe_card" if earned else &"cooking", dish))
	var corner := Vector2((width - STICKER_SIZE) / 2.0, 6)
	if not earned:
		place.add_child(_make_picture("pickerl_platz", corner))
	var sticker := _make_picture(dish.sticker_image, corner)
	sticker.modulate = Color.WHITE if earned else NOT_YET
	place.add_child(sticker)
	var title := Label.new()
	title.text = dish.title
	title.clip_text = true
	title.position = Vector2(10, 330)
	title.size = Vector2(width - 20, 75)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(title)
	FitText.apply(title, 46, width - 30)
	return place


func _make_picture(picture: String, corner: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = Art.texture(picture)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = corner
	node.size = Vector2(STICKER_SIZE, STICKER_SIZE)
	return node
