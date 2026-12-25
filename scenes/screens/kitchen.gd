extends Screen
## Start screen: choose a dish or open the cookbook.

const CARD_SIZE := Vector2(420, 400)
const MAX_IN_ONE_ROW := 2

@onready var _dishes: GridContainer = %Dishes


func _ready() -> void:
	var dishes := RecipeCatalog.load_all()
	# Two rows as soon as there are more dishes. Further columns can be reached by swiping.
	_dishes.columns = dishes.size() if dishes.size() <= MAX_IN_ONE_ROW else ceili(dishes.size() / 2.0)
	for dish in dishes:
		_dishes.add_child(_make_card(dish))
	%Cookbook.pressed.connect(go.bind(&"cookbook"))
	Voice.say_phrase("kueche_begruessung")


func _make_card(dish: Recipe) -> BigButton:
	var card := BigButton.new()
	card.theme_type_variation = &"CardButton"
	card.custom_minimum_size = CARD_SIZE
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.pressed.connect(go.bind(&"cooking", dish))
	var picture := FoodStack.new()
	picture.position = Vector2(40, 30)
	picture.size = Vector2(CARD_SIZE.x - 80, 255)
	card.add_child(picture)
	picture.set_pictures(dish.dish_images)
	var title := Label.new()
	title.text = dish.title
	title.add_theme_font_size_override("font_size", 46)
	title.clip_text = true
	title.position = Vector2(10, 300)
	title.size = Vector2(CARD_SIZE.x - 20, 75)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(title)
	return card
