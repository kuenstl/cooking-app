extends Screen
## Picture recipe for making the dish for real, together with a parent. Every step can be tapped to hear it.

const TALL_SIZE := Vector2(445, 770)
const WIDE_SIZE := Vector2(605, 376)
## With more than one page the tiles are narrower, which leaves room for the arrow.
const PAGE_SIZE := Vector2(540, 376)
## Up to four steps stand side by side, up to six in two rows, and more go onto further pages.
const MAX_TALL := 4
const ON_A_PAGE := 6
const IN_A_ROW := 3
const ARROW_SPACE := 190.0
const INGREDIENT_SIZE := Vector2(200, 100)

var _page := 0


func _ready() -> void:
	%Title.text = recipe.title
	%Title.visible = recipe.regions.is_empty()
	%Regions.visible = not recipe.regions.is_empty()
	for region in recipe.regions:
		%Regions.add_child(_make_region(region))
	%Home.pressed.connect(go.bind(&"kitchen"))
	%Speaker.pressed.connect(Voice.say_phrase.bind("karte_einleitung"))
	%Cookbook.pressed.connect(go.bind(&"cookbook", recipe))
	%Again.pressed.connect(go.bind(&"cooking", recipe))
	_fill_ingredients()
	%Back.pressed.connect(_turn_page.bind(-1))
	%Forward.pressed.connect(_turn_page.bind(1))
	_show_page()
	Voice.say_phrase("karte_einleitung")


func _turn_page(way: int) -> void:
	_page += way
	_show_page()


func _show_page() -> void:
	for old_row in %Steps.get_children():
		%Steps.remove_child(old_row)
		old_row.queue_free()
	var count := recipe.steps.size()
	var tall := count <= MAX_TALL
	var tile_size := TALL_SIZE if tall else (WIDE_SIZE if count <= ON_A_PAGE else PAGE_SIZE)
	var in_a_row := count if tall else IN_A_ROW
	var first := _page * ON_A_PAGE
	var last := mini(first + ON_A_PAGE, count)
	%Back.visible = _page > 0
	%Forward.visible = last < count
	var view := %StepArea as Control
	view.offset_left = 30.0 + (ARROW_SPACE if _page > 0 else 0.0)
	view.offset_right = 1890.0 - (ARROW_SPACE if last < count else 0.0)
	var row: HBoxContainer
	for i in range(first, last):
		if (i - first) % in_a_row == 0:
			row = HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 18)
			%Steps.add_child(row)
		row.add_child(_make_step(i + 1, recipe.steps[i], tile_size))


## The flag, and beside it the name of the dish above the name of the state.
func _make_region(region: RecipeRegion) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	var flag := FoodStack.new()
	flag.custom_minimum_size = Vector2(150, 106)
	line.add_child(flag)
	flag.set_pictures([region.flag])
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -14)
	words.add_child(_make_label(region.dish_name, 50))
	words.add_child(_make_label(region.region, 34))
	line.add_child(words)
	return line


## With many ingredients they move closer together, so that the panel does not grow under the buttons.
func _fill_ingredients() -> void:
	var heading := VBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", -8)
	heading.add_child(_make_label(Phrases.text("du_brauchst"), 44))
	heading.add_child(_make_label(recipe.makes, 38))
	var row := %Ingredients as HBoxContainer
	row.add_child(heading)
	var room := (%IngredientPanel as Control).size.x - 80.0 - row.get_combined_minimum_size().x
	var width := minf(INGREDIENT_SIZE.x, floorf(room / maxi(recipe.ingredients.size(), 1)) - row.get_theme_constant("separation"))
	for ingredient in recipe.ingredients:
		row.add_child(_make_ingredient(ingredient, width))


func _make_ingredient(ingredient: RecipeIngredient, width: float) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -10)
	var picture := FoodStack.new()
	picture.custom_minimum_size = Vector2(width, INGREDIENT_SIZE.y)
	box.add_child(picture)
	picture.set_pictures([ingredient.image])
	for words: String in [ingredient.amount, ingredient.text]:
		var label := _make_label(words, 38)
		box.add_child(label)
		FitText.apply(label, 38, width)
	return box


func _make_step(number: int, step: RecipeStep, tile_size: Vector2) -> BigButton:
	var tall := tile_size == TALL_SIZE
	var side := 236.0 if tile_size == WIDE_SIZE else 196.0
	var words := step.card_text if not step.card_text.is_empty() else step.text
	var tile := BigButton.new()
	tile.theme_type_variation = &"CardButton"
	tile.custom_minimum_size = tile_size
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.pressed.connect(Voice.say.bind(words, step.card_voice))
	var counter := _make_label("%d." % number, 64 if tall else 56)
	counter.position = Vector2(30, 14) if tall else Vector2(24, 8)
	tile.add_child(counter)
	# Tall tiles: picture above the text. Wide tiles: picture beside the text.
	var picture := FoodStack.new()
	picture.position = Vector2(30, 140) if tall else Vector2(26, 104 + (236 - side) / 2.0)
	picture.size = Vector2(tile_size.x - 60, 310) if tall else Vector2(side, side)
	tile.add_child(picture)
	picture.set_pictures(step.card_images)
	var label := _make_label(words, 46 if tall else 41)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", -8 if tall else -14)
	label.position = Vector2(20, 470) if tall else Vector2(side + 32, 112 if step.needs_adult else 30)
	label.size = Vector2(tile_size.x - 40, 270) if tall else Vector2(tile_size.x - side - 50, 236 if step.needs_adult else 318)
	tile.add_child(label)
	if step.needs_adult:
		var line := _make_adult_line()
		line.position = Vector2(tile_size.x - 365, 16)
		tile.add_child(line)
	return tile


func _make_adult_line() -> Control:
	var line := HBoxContainer.new()
	line.size = Vector2(340, 88)
	line.alignment = BoxContainer.ALIGNMENT_END
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := FoodStack.new()
	picture.custom_minimum_size = Vector2(88, 88)
	line.add_child(picture)
	picture.set_pictures(["symbol_erwachsene"])
	var words := _make_label(Phrases.text("mit_erwachsenen").replace(" ", "\n"), 36)
	words.add_theme_constant_override("line_spacing", -23)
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
