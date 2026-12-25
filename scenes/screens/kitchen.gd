extends Screen
## Start screen: the dishes stand on the shelf and on the counter. Tap one to cook it, or open the cookbook.
## The next dish still waits under a cover. More than six dishes go onto further pages, so none is cut off.

## The upper row stands on the shelf, the lower row on the counter.
const PLACE_SIZE := Vector2(433, 372)
const COLUMNS := 3
const ON_A_PAGE := 6

var _dishes: Array[Recipe] = []
var _has_cover := false
var _page := 0

@onready var _places: GridContainer = %Dishes
@onready var _back: BigButton = %Back
@onready var _forward: BigButton = %Forward


func _ready() -> void:
	var all := RecipeCatalog.load_all()
	_dishes = RecipeCatalog.open_dishes(all)
	_has_cover = _dishes.size() < all.size()
	_places.columns = COLUMNS
	# The newest dishes are the ones without a sticker, so she sees them first.
	for i in _dishes.size():
		if not SaveGame.has_sticker(_dishes[i].id):
			_page = _page_of(i)
	_show_page()
	_back.pressed.connect(_turn_page.bind(-1))
	_forward.pressed.connect(_turn_page.bind(1))
	%Title.text = Phrases.text("kueche_begruessung")
	%Cookbook.pressed.connect(go.bind(&"cookbook"))
	%Speaker.pressed.connect(_greet)
	%Baer.pressed.connect(_greet)
	_greet()


func _page_of(index: int) -> int:
	return floori(index / float(ON_A_PAGE))


func _turn_page(way: int) -> void:
	_page += way
	_show_page()


func _show_page() -> void:
	for place in _places.get_children():
		_places.remove_child(place)
		place.queue_free()
	var count := _dishes.size() + (1 if _has_cover else 0)
	for i in range(_page * ON_A_PAGE, mini((_page + 1) * ON_A_PAGE, count)):
		_places.add_child(_make_place(_dishes[i]) if i < _dishes.size() else _make_cover())
	_back.visible = _page > 0
	_forward.visible = _page < _page_of(count - 1)


func _greet() -> void:
	Voice.say_phrase("kueche_begruessung")


func _make_place(dish: Recipe) -> BigButton:
	var width := PLACE_SIZE.x
	var place := BigButton.new()
	place.theme_type_variation = &"PlainButton"
	place.custom_minimum_size = PLACE_SIZE
	place.pressed.connect(go.bind(&"cooking", dish))
	var picture := FoodStack.new()
	picture.position = Vector2(20, 0)
	picture.size = Vector2(width - 40, 262)
	place.add_child(picture)
	picture.set_pictures(dish.dish_images)
	# The sign is as wide as its text.
	var row := CenterContainer.new()
	row.position = Vector2(0, 274)
	row.size = Vector2(width, 92)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(row)
	var title := Label.new()
	title.theme_type_variation = &"SignLabel"
	title.text = dish.title
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(title)
	FitText.apply(title, 46, width - 70)
	return place


func _make_cover() -> BigButton:
	var place := BigButton.new()
	place.theme_type_variation = &"PlainButton"
	place.custom_minimum_size = PLACE_SIZE
	place.pressed.connect(Voice.say_phrase.bind("noch_zugedeckt"))
	var picture := FoodStack.new()
	picture.position = Vector2(20, 0)
	picture.size = Vector2(PLACE_SIZE.x - 40, 262)
	place.add_child(picture)
	picture.set_pictures(["glocke"])
	return place
