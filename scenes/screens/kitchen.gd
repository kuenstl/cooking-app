extends Screen
## Start screen: choose a dish or open the cookbook.

const CARD_SIZE := Vector2(560, 500)

@onready var _dishes: HBoxContainer = %Dishes


func _ready() -> void:
	for dish in RecipeCatalog.load_all():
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
	picture.position = Vector2(50, 40)
	picture.size = Vector2(CARD_SIZE.x - 100, 320)
	card.add_child(picture)
	picture.set_pictures(dish.dish_images)
	var title := Label.new()
	title.text = dish.title
	title.clip_text = true
	title.position = Vector2(10, 385)
	title.size = Vector2(CARD_SIZE.x - 20, 80)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(title)
	return card
