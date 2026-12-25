extends Screen
## Picture recipe for making the dish for real, together with a parent. Every step can be tapped to hear it.

const TALL_SIZE := Vector2(445, 570)
const WIDE_SIZE := Vector2(605, 284)
## Up to four steps stand side by side, more steps go into two rows.
const MAX_TALL := 4


func _ready() -> void:
	%Title.text = recipe.title
	%Home.pressed.connect(go.bind(&"kitchen"))
	%Speaker.pressed.connect(Voice.say_phrase.bind("karte_einleitung"))
	%Cookbook.pressed.connect(go.bind(&"cookbook"))
	%Again.pressed.connect(go.bind(&"cooking", recipe))
	%Ingredients.add_child(_make_label(Phrases.text("du_brauchst"), 44))
	for ingredient in recipe.ingredients:
		%Ingredients.add_child(_make_ingredient(ingredient))
	var count := recipe.steps.size()
	var tall := count <= MAX_TALL
	%Steps.columns = count if tall else maxi(3, ceili(count / 2.0))
	for i in count:
		%Steps.add_child(_make_step(i + 1, recipe.steps[i], tall))
	Voice.say_phrase("karte_einleitung")


func _make_ingredient(ingredient: RecipeIngredient) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var picture := FoodStack.new()
	picture.custom_minimum_size = Vector2(200, 120)
	box.add_child(picture)
	picture.set_pictures([ingredient.image])
	box.add_child(_make_label(ingredient.text, 36))
	return box


func _make_step(number: int, step: RecipeStep, tall: bool) -> BigButton:
	var words := step.card_text if not step.card_text.is_empty() else step.text
	var tile_size := TALL_SIZE if tall else WIDE_SIZE
	var tile := BigButton.new()
	tile.theme_type_variation = &"CardButton"
	tile.custom_minimum_size = tile_size
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.pressed.connect(Voice.say.bind(words, step.card_voice))
	var counter := _make_label("%d." % number, 56 if tall else 46)
	counter.position = Vector2(30, 14) if tall else Vector2(24, 8)
	tile.add_child(counter)
	# Tall tiles: picture above the text. Wide tiles: picture beside the text.
	var picture := FoodStack.new()
	picture.position = Vector2(35, 125) if tall else Vector2(24, 78)
	picture.size = Vector2(tile_size.x - 70, 235) if tall else Vector2(220, 185)
	tile.add_child(picture)
	picture.set_pictures(step.card_images)
	var label := _make_label(words, 38 if tall else 33)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", -6 if tall else -12)
	label.position = Vector2(20, 365) if tall else Vector2(254, 92 if step.needs_adult else 20)
	label.size = Vector2(tile_size.x - 40, 190) if tall else Vector2(tile_size.x - 274, 180 if step.needs_adult else 245)
	tile.add_child(label)
	if step.needs_adult:
		var line := _make_adult_line()
		line.position = Vector2(tile_size.x - 335, 12)
		tile.add_child(line)
	return tile


func _make_adult_line() -> Control:
	var line := HBoxContainer.new()
	line.size = Vector2(310, 80)
	line.alignment = BoxContainer.ALIGNMENT_END
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := FoodStack.new()
	picture.custom_minimum_size = Vector2(80, 80)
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
