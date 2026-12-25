extends Screen
## Picture recipe for making the dish for real, together with a parent. Every step can be tapped to hear it.

const STEP_SIZE := Vector2(445, 570)


func _ready() -> void:
	%Title.text = recipe.title
	%Home.pressed.connect(go.bind(&"kitchen"))
	%Speaker.pressed.connect(Voice.say_phrase.bind("karte_einleitung"))
	%Cookbook.pressed.connect(go.bind(&"cookbook"))
	%Again.pressed.connect(go.bind(&"cooking", recipe))
	%Ingredients.add_child(_make_label(Phrases.text("du_brauchst"), 44))
	for ingredient in recipe.ingredients:
		%Ingredients.add_child(_make_ingredient(ingredient))
	for i in recipe.steps.size():
		%Steps.add_child(_make_step(i + 1, recipe.steps[i]))
	Voice.say_phrase("karte_einleitung")


func _make_ingredient(ingredient: RecipeIngredient) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var picture := FoodStack.new()
	picture.custom_minimum_size = Vector2(280, 120)
	box.add_child(picture)
	picture.set_pictures([ingredient.image])
	box.add_child(_make_label(ingredient.text, 38))
	return box


func _make_step(number: int, step: RecipeStep) -> BigButton:
	var words := step.card_text if not step.card_text.is_empty() else step.text
	var tile := BigButton.new()
	tile.theme_type_variation = &"CardButton"
	tile.custom_minimum_size = STEP_SIZE
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.pressed.connect(Voice.say.bind(words, step.card_voice))
	var counter := _make_label("%d." % number, 56)
	counter.position = Vector2(30, 14)
	tile.add_child(counter)
	var picture := FoodStack.new()
	picture.position = Vector2(35, 125)
	picture.size = Vector2(STEP_SIZE.x - 70, 235)
	tile.add_child(picture)
	picture.set_pictures(step.card_images)
	var label := _make_label(words, 38)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(20, 365)
	label.size = Vector2(STEP_SIZE.x - 40, 190)
	tile.add_child(label)
	if step.needs_adult:
		tile.add_child(_make_adult_line())
	return tile


func _make_adult_line() -> Control:
	var line := HBoxContainer.new()
	line.position = Vector2(105, 18)
	line.size = Vector2(STEP_SIZE.x - 130, 95)
	line.alignment = BoxContainer.ALIGNMENT_END
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := FoodStack.new()
	picture.custom_minimum_size = Vector2(95, 95)
	line.add_child(picture)
	picture.set_pictures(["symbol_erwachsene"])
	var words := _make_label(Phrases.text("mit_erwachsenen").replace(" ", "\n"), 32)
	words.add_theme_constant_override("line_spacing", -20)
	line.add_child(words)
	return line


func _make_label(words: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
