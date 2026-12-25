extends Node
## Checks the building blocks and plays the whole dish with a simulated mouse.
## godot --headless res://tests/run_tests.tscn
## Two independent parts can run at the same time: -- --part=units   and   -- --part=game
## With pictures: godot res://tests/run_tests.tscn -- --shots=/some/folder

const GAME := preload("res://scenes/main.tscn")
const MIN_TOUCH := 160.0

var _failures := 0
var _checks := 0
var _shots := ""
var _part := ""
var _save_path := ""
var _game: Control
var _mouse := Vector2.ZERO
## Where the 1920x1200 stage begins. Not zero in headless mode, because that window is square.
var _origin := Vector2.ZERO


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--part="):
			_part = argument.trim_prefix("--part=")
	_save_path = "user://test_fortschritt_%d.json" % OS.get_process_id()
	SaveGame.path = _save_path
	_remove_save()
	SaveGame.load_progress()
	if _part != "game":
		_test_mask()
		_test_voice_choice()
		_test_save()
		_test_recipes()
		await _test_foreign_pictures()
		await _test_gestures()
	if _part != "units":
		await _test_play_through()
	_remove_save()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, what: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAILED: " + what)


# --- Building blocks ---

func _test_mask() -> void:
	var full := Image.create_empty(100, 100, false, Image.FORMAT_RGBA8)
	full.fill(Color.WHITE)
	var half := full.duplicate() as Image
	half.fill_rect(Rect2i(0, 0, 50, 100), Color.TRANSPARENT)
	var mask := PaintMask.new([full, half])
	mask.stroke(Vector2(0.1, 0.5), Vector2(0.1, 0.5), 0.05)
	_check(mask.coverage() == 0.0, "painting beside the wanted area does not count")
	mask.stroke(Vector2(0.75, 0.5), Vector2(0.75, 0.5), 2.0)
	_check(is_equal_approx(mask.coverage(), 1.0), "a huge stamp covers everything")
	var empty := Image.create_empty(100, 100, false, Image.FORMAT_RGBA8)
	_check(PaintMask.new([full, empty]).coverage() == 0.0, "an empty layer falls back to the food")
	_check(PaintMask.new([empty, empty]).coverage() == 1.0, "nothing to paint counts as done")


func _test_voice_choice() -> void:
	var english: Dictionary = {"id": "en", "language": "en_US"}
	var german: Dictionary = {"id": "de-x-local", "language": "de_DE"}
	var online: Dictionary = {"id": "de-at-x-network", "language": "de_AT"}
	var austrian: Dictionary = {"id": "at", "language": "de_AT"}
	_check(Voice.pick_german_voice([]) == "", "no voices")
	_check(Voice.pick_german_voice([english]) == "", "English does not read German")
	_check(Voice.pick_german_voice([english, online, german]) == "de-x-local", "online voices are skipped")
	_check(Voice.pick_german_voice([german, austrian]) == "at", "Austrian voice first")
	_check(Voice.pick_german_voice([{}]) == "", "broken voice entry")
	Voice.say("Test", "gibt_es_nicht")
	_check(Voice.last_source != Voice.Source.FILE, "missing voice file does not crash")
	Voice.stop()


func _test_save() -> void:
	for broken: String in ["", "{kaputt", "[1, 2]", "{\"stickers\": 5}", "{\"stickers\": [1, null, \"a\", \"a\"]}"]:
		var file := FileAccess.open(_save_path, FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		SaveGame.load_progress()
		_check(not SaveGame.has_sticker("schnittlauchbrot"), "damaged save file: " + broken)
	_check(SaveGame.has_sticker("a"), "good entries survive")
	_remove_save()
	SaveGame.load_progress()
	SaveGame.add_sticker("probe")
	SaveGame.load_progress()
	_check(SaveGame.has_sticker("probe"), "sticker is still there after loading")
	_remove_save()
	SaveGame.load_progress()


func _test_recipes() -> void:
	var recipes := RecipeCatalog.load_all()
	_check(recipes.size() >= 1, "at least one recipe")
	var ids: Array[String] = []
	for recipe in recipes:
		_check(not ids.has(recipe.id), "recipe id is unique: " + recipe.id)
		ids.append(recipe.id)
		var pictures: Array[String] = [recipe.sticker_image]
		pictures.append_array(recipe.dish_images)
		for ingredient in recipe.ingredients:
			pictures.append(ingredient.image)
		for step in recipe.steps:
			_check(ResourceLoader.exists("res://scenes/gestures/%s.tscn" % step.gesture), "gesture exists: " + step.gesture)
			_check(not step.text.is_empty() and not step.icon.is_empty(), "step has text and icon")
			pictures.append_array([step.icon, step.ingredient_image, step.tool_image, step.piece_image, step.result_image])
			pictures.append_array(step.base_images)
			pictures.append_array(step.card_images)
		for picture in pictures:
			_check(picture.is_empty() or ResourceLoader.exists("res://art/%s.png" % picture), "picture exists: " + picture)


## Scanned drawings have other sizes and proportions, or may be missing.
func _test_foreign_pictures() -> void:
	var step := RecipeStep.new()
	step.base_images = ["schnittlauch_prise"]
	step.ingredient_image = "gibt_es_nicht"
	var gesture := await _open_gesture("spread", step)
	var from := GestureBase.FOOD_RECT.position
	for y in range(0, 700, 70):
		gesture.call("_paint", from + Vector2(0, y), from + Vector2(900, y))
	await _wait(0.6)
	_check(gesture.get("_finished") as bool, "spreading works on a square picture with a missing layer")
	gesture.queue_free()


# --- Gestures one by one ---

func _open_gesture(gesture_name: String, step: RecipeStep) -> GestureBase:
	var gesture := (load("res://scenes/gestures/%s.tscn" % gesture_name) as PackedScene).instantiate() as GestureBase
	add_child(gesture)
	gesture.setup(step)
	gesture.start()
	await get_tree().process_frame
	return gesture


func _count_completed(gesture: GestureBase) -> Array[int]:
	var counter: Array[int] = [0]
	gesture.completed.connect(func() -> void: counter[0] += 1)
	return counter


func _touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = _to_window(at)
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = _to_window(at)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _test_gestures() -> void:
	var recipe := RecipeCatalog.load_all()[0]
	# Tap: wrong places only wiggle, two fingers complete it once.
	var tap := await _open_gesture("tap_place", recipe.steps[0])
	var tapped := _count_completed(tap)
	_touch(0, Vector2(1880, 1180), true)
	_touch(0, Vector2(1880, 1180), false)
	_touch(0, Vector2(1000, 100), true)
	_touch(0, Vector2(1000, 100), false)
	_check(tap.is_running, "tapping beside it does not place the bread")
	_touch(0, GestureBase.SOURCE_RECT.position - Vector2(10, 40), true)
	_touch(1, GestureBase.BOARD_RECT.get_center(), true)
	_touch(0, Vector2(100, 700), false)
	_touch(1, Vector2(900, 700), false)
	await _wait(1.2)
	_check(tapped[0] == 1, "tap completes exactly once")
	tap.queue_free()

	# Spread: 79 % is not enough, 80 % is.
	var spread := await _open_gesture("spread", recipe.steps[1])
	var values: Array[float] = []
	spread.progress.connect(func(value: float) -> void: values.append(value))
	var mask := spread.get("_mask") as PaintMask
	mask.set("_covered_count", floori(0.79 * (mask.get("_wanted_count") as int)))
	_touch(0, Vector2(480, 1120), true)
	_check(spread.is_running, "79 % butter is not finished")
	mask.set("_covered_count", ceili(0.8 * (mask.get("_wanted_count") as int)))
	_drag(0, Vector2(482, 1121))
	_check(not spread.is_running, "80 % butter is finished")
	_check(values.back() == 1.0, "progress ends at 1")
	_touch(0, Vector2(482, 1121), false)
	spread.queue_free()

	# Cut: along the chives does nothing, slanted and zigzag swipes count, a fast jump counts once.
	var cut := await _open_gesture("cut_swipe", recipe.steps[2])
	var cuts := func() -> int: return (cut.get("_is_cut") as PackedByteArray).count(1)
	_swipe([Vector2(560, 700), Vector2(1540, 720)])
	_check(cuts.call() == 0, "swiping along the chives does not cut")
	_swipe([Vector2(900, 460), Vector2(900, 960)])
	_check(cuts.call() == 1, "one long swipe is one cut")
	_swipe([Vector2(700, 900), Vector2(1000, 640)])
	_check(cuts.call() == 2, "a slanted swipe upwards cuts")
	_swipe([Vector2(1200, 560), Vector2(1220, 860), Vector2(1240, 560)])
	_check(cuts.call() == 4, "back and forth is two cuts")
	_swipe([Vector2(1200, 700), Vector2(1200, 720)])
	_check(cuts.call() == 4, "a tiny movement does not cut")
	_swipe([Vector2(560, 560), Vector2(560, 860)])
	_swipe([Vector2(560, 560), Vector2(560, 860)])
	_check(not cut.is_running, "swiping twice at the same place still finishes")
	cut.queue_free()

	# Sprinkle: starting on the bread does nothing, letting go early keeps what has fallen.
	var sprinkle := await _open_gesture("sprinkle", recipe.steps[3])
	var fallen := func() -> int: return (sprinkle.get("_bits") as Array).size()
	var bowl := GestureBase.SOURCE_RECT.get_center()
	var food := GestureBase.FOOD_RECT.get_center()
	_swipe([food, food + Vector2(200, 0)])
	_check(fallen.call() == 0, "nothing falls without a pinch")
	_swipe([bowl, food])
	var before := fallen.call() as int
	_check(before > 0 and sprinkle.is_running, "some bits fall on the way")
	await _wait(0.3)
	_check(fallen.call() == before, "nothing falls after letting go")
	_touch(0, bowl, true)
	_drag(0, food)
	await _wait(0.6)
	_check(fallen.call() as int > before + 1, "holding still sprinkles slowly")
	_touch(0, food, false)
	sprinkle.queue_free()

	# Stuck: the hand appears by itself, a touch hides it, and it comes back even after wrong touches.
	var stuck := await _open_gesture("cut_swipe", recipe.steps[2])
	stuck.hint_delay = 0.3
	_check(not stuck.is_hint_visible(), "no hand at the start")
	await _wait(0.5)
	_check(stuck.is_hint_visible(), "the hand appears when she is stuck")
	_touch(0, Vector2(700, 700), true)
	_check(not stuck.is_hint_visible(), "touching hides the hand")
	_touch(0, Vector2(700, 700), false)
	await _wait(0.5)
	_check(stuck.is_hint_visible(), "the hand comes back")
	stuck.queue_free()
	await get_tree().process_frame


func _swipe(points: PackedVector2Array) -> void:
	_touch(0, points[0], true)
	for i in range(1, points.size()):
		for k in range(1, 5):
			_drag(0, points[i - 1].lerp(points[i], k / 4.0))
	_touch(0, points[-1], false)


# --- The whole game with the mouse ---

func _test_play_through() -> void:
	_game = GAME.instantiate() as Control
	add_child(_game)
	await _wait(0.6)
	_origin = (_game.get("current").get_node("%Stage") as Control).global_position
	_check_buttons("kitchen")
	await _shot("1_kueche")
	await _click_button(_find_button("Schnittlauchbrot"))
	await _wait_for_screen(&"cooking")

	await _shot("2_tippen")
	await _wait(5.1)
	_check(_gesture().is_hint_visible(), "the hint appears after about 5 seconds")
	await _shot("2_tippen_hilfe")
	_check_buttons("cooking")
	await _click(GestureBase.SOURCE_RECT.get_center())
	await _wait_for_step(1)

	await _mouse_down(Vector2(740, 520))
	for row in 5:
		var y := 520.0 + row * 110.0
		await _mouse_to(Vector2(740 if row % 2 == 1 else 1380, y))
		if row == 2:
			await _shot("3_streichen")
		if row < 4 and _step() == 1 and _gesture().is_running:
			await _mouse_to(Vector2(_mouse.x, y + 110.0))
	await _mouse_up()
	await _wait_for_step(2)

	await _shot("4_schneiden")
	for i in 6:
		var x := 620.0 + i * 170.0
		await _mouse_down(Vector2(x, 480))
		await _mouse_to(Vector2(x + 40, 900))
		await _mouse_up()
		if i == 2:
			await _wait(0.3)
			await _shot("4_schneiden_halb")
	await _wait_for_step(3)

	await _mouse_down(GestureBase.SOURCE_RECT.get_center())
	await _mouse_to(Vector2(800, 560))
	await _mouse_to(Vector2(1300, 600))
	await _shot("5_streuen")
	for target: Vector2 in [Vector2(780, 700), Vector2(1330, 760), Vector2(800, 850), Vector2(1300, 880), Vector2(800, 600)]:
		if _step() == 3 and _gesture().is_running:
			await _mouse_to(target)
	await _mouse_up()

	await _wait_for_screen(&"finish")
	_check(SaveGame.has_sticker("schnittlauchbrot"), "sticker is saved")
	await _wait(2.4)
	await _shot("6_essen")
	await _wait(5.2)
	await _shot("6_pickerl")
	_check_buttons("finish")
	await _click_button(_game.get("current").get_node("%Next") as Button)
	await _wait_for_screen(&"recipe_card")
	await _shot("7_rezeptkarte")
	_check_buttons("recipe_card")
	await _click_button(_game.get("current").get_node("%Cookbook") as Button)
	await _wait_for_screen(&"cookbook")
	await _shot("8_kochbuch")
	_check_buttons("cookbook")
	_game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_for_screen(&"kitchen")
	SaveGame.load_progress()
	_check(SaveGame.has_sticker("schnittlauchbrot"), "sticker survives a restart")
	_game.queue_free()


func _gesture() -> GestureBase:
	return _game.get("current").get("gesture") as GestureBase


func _step() -> int:
	return _game.get("current").get("step_index") as int


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_for_screen(screen: StringName) -> void:
	for i in 100:
		if _game.get("current_name") == screen and not (_game.get("_switching") as bool):
			await _wait(0.5)
			return
		await _wait(0.1)
	_check(false, "screen was not reached: " + screen)


func _wait_for_step(index: int) -> void:
	for i in 60:
		if _game.get("current_name") == &"cooking" and _step() == index:
			await _wait(0.5)
			return
		await _wait(0.1)
	_check(false, "step was not reached: %d" % index)


func _to_window(at: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * at


func _send_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0 as MouseButtonMask
	event.pressed = pressed
	event.position = _to_window(_origin + _mouse)
	event.global_position = event.position
	Input.parse_input_event(event)


func _mouse_down(at: Vector2) -> void:
	_mouse = at
	_send_button(true)
	await get_tree().process_frame


func _mouse_up() -> void:
	_send_button(false)
	await get_tree().process_frame


func _mouse_to(target: Vector2) -> void:
	var from := _mouse
	var steps := maxi(1, ceili(from.distance_to(target) / 40.0))
	for i in range(1, steps + 1):
		var event := InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.position = _to_window(_origin + from.lerp(target, float(i) / steps))
		event.global_position = event.position
		event.relative = _to_window(target) / steps - _to_window(from) / steps
		Input.parse_input_event(event)
		_mouse = from.lerp(target, float(i) / steps)
		await get_tree().process_frame


func _click(at: Vector2) -> void:
	await _mouse_down(at)
	await _wait(0.05)
	await _mouse_up()


func _click_button(button: Button) -> void:
	_check(button != null, "button exists")
	if button != null:
		await _click(button.get_global_rect().get_center() - _origin)


func _buttons() -> Array[Button]:
	var found: Array[Button] = []
	for node in _game.find_children("*", "Button", true, false):
		if (node as Button).is_visible_in_tree():
			found.append(node as Button)
	return found


func _find_button(title: String) -> Button:
	for button in _buttons():
		for label in button.find_children("*", "Label", true, false):
			if (label as Label).text == title:
				return button
	return null


func _check_buttons(screen: String) -> void:
	var area := get_viewport().get_visible_rect()
	for button in _buttons():
		var smallest := minf(button.size.x, button.size.y)
		_check(smallest >= MIN_TOUCH, "%s: %s is large enough (%d px)" % [screen, button.name, smallest])
		_check(area.encloses(button.get_global_rect()), "%s: %s is on the screen" % [screen, button.name])


func _shot(shot_name: String) -> void:
	if _shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(shot_name + ".png"))


func _remove_save() -> void:
	if FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(_save_path)
