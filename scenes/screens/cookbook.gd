extends Screen
## An open book with all stickers. An earned sticker opens the recipe card, an empty place starts cooking.

## Two pages side by side with two columns each. More dishes go onto further pages.
const COLUMNS := 4
const ON_A_PAGE := 8
const PLACE_HEIGHT := 415.0
## Below the sticker there is room for the name.
const TITLE_HEIGHT := 95.0
const NOT_YET := Color(1, 1, 1, 0.28)

var _dishes: Array[Recipe] = []
var _open: Array[Recipe] = []
var _page := 0

@onready var _stickers: GridContainer = %Stickers


func _ready() -> void:
	%Home.pressed.connect(go.bind(&"kitchen"))
	%Back.pressed.connect(_turn_page.bind(-1))
	%Forward.pressed.connect(_turn_page.bind(1))
	_dishes = RecipeCatalog.load_all()
	_open = RecipeCatalog.open_dishes(_dishes)
	_stickers.columns = COLUMNS
	# Coming from a recipe card, its dish is in view.
	for i in _dishes.size():
		if recipe != null and _dishes[i].id == recipe.id:
			_page = floori(i / float(ON_A_PAGE))
	_show_page()
	Voice.say_phrase("kochbuch_offen")


func _turn_page(way: int) -> void:
	_page += way
	_show_page()


func _show_page() -> void:
	for place in _stickers.get_children():
		_stickers.remove_child(place)
		place.queue_free()
	var place_size := Vector2(floorf(_stickers.size.x / COLUMNS), PLACE_HEIGHT)
	var last := mini((_page + 1) * ON_A_PAGE, _dishes.size())
	for i in range(_page * ON_A_PAGE, last):
		_stickers.add_child(_make_place(_dishes[i], place_size, _open.has(_dishes[i])))
	%Back.visible = _page > 0
	%Forward.visible = last < _dishes.size()


func _make_place(dish: Recipe, place_size: Vector2, is_open: bool) -> BigButton:
	var earned := SaveGame.has_sticker(dish.id)
	var place := BigButton.new()
	place.theme_type_variation = &"PlainButton"
	place.custom_minimum_size = place_size
	if is_open:
		place.pressed.connect(go.bind(&"recipe_card" if earned else &"cooking", dish))
	else:
		place.pressed.connect(Voice.say_phrase.bind("noch_zugedeckt"))
	var sticker_size := place_size.y - TITLE_HEIGHT
	var area := Rect2((place_size.x - sticker_size) / 2.0, 6, sticker_size, sticker_size)
	if not earned:
		place.add_child(_make_picture("pickerl_platz", area))
	if not is_open:
		place.add_child(_make_picture("glocke", area.grow(-55)))
		return place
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
