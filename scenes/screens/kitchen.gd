extends Screen
## Start screen: the dishes stand on the shelf and on the counter. Tap one to cook it, or open the cookbook.

## The upper row stands on the shelf, the lower row on the counter.
const PLACE_HEIGHT := 372.0
const MAX_PLACE_WIDTH := 560.0
## With more columns than fit, half a dish at the edge shows that the shelf can be swiped.
const MAX_COLUMNS := 3
const COLUMNS_IN_VIEW := 3.4
const MAX_IN_ONE_ROW := 2

@onready var _dishes: GridContainer = %Dishes


func _ready() -> void:
	var dishes := RecipeCatalog.load_all()
	_dishes.columns = maxi(1, dishes.size() if dishes.size() <= MAX_IN_ONE_ROW else ceili(dishes.size() / 2.0))
	var scroll := %DishScroll as ScrollContainer
	var in_view := float(_dishes.columns) if _dishes.columns <= MAX_COLUMNS else COLUMNS_IN_VIEW
	var width := floorf(minf(scroll.size.x / in_view, MAX_PLACE_WIDTH))
	for dish in dishes:
		_dishes.add_child(_make_place(dish, width))
	%Title.text = Phrases.text("kueche_begruessung")
	%Cookbook.pressed.connect(go.bind(&"cookbook"))
	%Speaker.pressed.connect(_greet)
	%Baer.pressed.connect(_greet)
	_greet()


func _greet() -> void:
	Voice.say_phrase("kueche_begruessung")


func _make_place(dish: Recipe, width: float) -> BigButton:
	var place := BigButton.new()
	place.theme_type_variation = &"PlainButton"
	place.custom_minimum_size = Vector2(width, PLACE_HEIGHT)
	place.mouse_filter = Control.MOUSE_FILTER_PASS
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
