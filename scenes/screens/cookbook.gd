extends Screen
## An open book with all stickers. An earned sticker opens the recipe card, an empty place starts cooking.

## Two pages side by side: one column on each page, and two columns when there are more dishes.
const MAX_IN_TWO_COLUMNS := 4
const PLACE_HEIGHT := 415.0
## With more than two rows, the next row peeks in at the bottom and shows that the page can be swiped.
const MAX_IN_TWO_ROWS := 8
const SMALL_PLACE_HEIGHT := 350.0
## Below the sticker there is room for the name.
const TITLE_HEIGHT := 95.0
const NOT_YET := Color(1, 1, 1, 0.28)


func _ready() -> void:
	%Home.pressed.connect(go.bind(&"kitchen"))
	var dishes := RecipeCatalog.load_all()
	var stickers := %Stickers as GridContainer
	stickers.columns = 2 if dishes.size() <= MAX_IN_TWO_COLUMNS else 4
	var height := PLACE_HEIGHT if dishes.size() <= MAX_IN_TWO_ROWS else SMALL_PLACE_HEIGHT
	var width := floorf((%PageScroll as ScrollContainer).size.x / stickers.columns)
	for dish in dishes:
		var place := _make_place(dish, Vector2(width, height))
		stickers.add_child(place)
		if recipe != null and dish.id == recipe.id:
			_show_place.call_deferred(place)
	Voice.say_phrase("kochbuch_offen")


## Coming from a recipe card, its dish is in view.
func _show_place(place: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(place) and is_inside_tree():
		(%PageScroll as ScrollContainer).ensure_control_visible(place)


func _make_place(dish: Recipe, place_size: Vector2) -> BigButton:
	var earned := SaveGame.has_sticker(dish.id)
	var place := BigButton.new()
	place.theme_type_variation = &"PlainButton"
	place.custom_minimum_size = place_size
	place.mouse_filter = Control.MOUSE_FILTER_PASS
	place.pressed.connect(go.bind(&"recipe_card" if earned else &"cooking", dish))
	var sticker_size := place_size.y - TITLE_HEIGHT
	var area := Rect2((place_size.x - sticker_size) / 2.0, 6, sticker_size, sticker_size)
	if not earned:
		place.add_child(_make_picture("pickerl_platz", area))
	var sticker := _make_picture(dish.sticker_image, area)
	sticker.modulate = Color.WHITE if earned else NOT_YET
	place.add_child(sticker)
	var title := Label.new()
	title.text = dish.title
	title.clip_text = true
	title.position = Vector2(10, place_size.y - 85)
	title.size = Vector2(place_size.x - 20, 75)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(title)
	FitText.apply(title, 46, place_size.x - 30)
	return place


func _make_picture(picture: String, area: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = Art.texture(picture)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = area.position
	node.size = area.size
	return node
