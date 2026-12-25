extends Node
## Checks the building blocks and plays the whole dish with a simulated mouse.
## godot --headless res://tests/run_tests.tscn
## Parts can run at the same time: -- --part=units   or the id of one recipe: -- --part=liptauer
## With pictures: godot res://tests/run_tests.tscn -- --shots=/some/folder

const GAME := preload("res://scenes/main.tscn")
const MIN_TOUCH := 160.0

var _failures := 0
var _checks := 0
var _shots := ""
var _print_texts := false
var _part := ""
var _save_path := ""
var _game: Control
var _mouse := Vector2.ZERO
## Where the 1920x1200 stage begins. Not zero in headless mode, because that window is square.
var _origin := Vector2.ZERO
## All texts seen on the screen, printed with -- --texts
var _texts: Dictionary[String, bool] = {}


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument == "--texts":
			_print_texts = true
		elif argument.begins_with("--part="):
			_part = argument.trim_prefix("--part=")
	_save_path = "user://test_fortschritt_%d.json" % OS.get_process_id()
	SaveGame.path = _save_path
	_remove_save()
	SaveGame.load_progress()
	if _part in ["", "units"]:
		_test_mask()
		_test_voice_choice()
		_test_save()
		_test_recipes()
		await _test_opening()
		await _test_foreign_pictures()
		await _test_gestures()
	for recipe in RecipeCatalog.load_all():
		if _part in ["", recipe.id]:
			await _test_play_through(recipe)
	_remove_save()
	if _print_texts:
		print("\n".join(_texts.keys()))
	print("%s: %d checks, %d failed" % [_part if not _part.is_empty() else "all", _checks, _failures])
	await _fall_silent()
	get_tree().quit(1 if _failures > 0 else 0)


## Ends the sentence that is being read. The audio thread needs a moment to let go of it, otherwise Godot reports it
## as still in use.
func _fall_silent() -> void:
	Voice.stop()
	for i in 3:
		OS.delay_msec(60)
		await get_tree().process_frame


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
	# The website has no threads, so the orders have to be done at once.
	Voice.set("_has_threads", false)
	Voice.set("_job_look", true)
	Voice.call("_order_speech", "")
	_check(not Voice.get("_job_speak") and not Voice.get("_job_look"), "speech also works without threads")
	Voice.set("_has_threads", OS.has_feature("threads"))


## Only a part of the file fits on it.
class FullTablet extends "res://scripts/autoload/save_game.gd":
	func _write(file_path: String, text: String) -> void:
		super(file_path, text.left(20))


func _test_save() -> void:
	for broken: String in ["", "{kaputt", "[1, 2]", "{\"stickers\": 5}", "{\"stickers\": [1, null, \"a\", \"a\"]}"]:
		var file := FileAccess.open(_save_path, FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		SaveGame.load_progress()
		_check(not SaveGame.has_sticker("liptauer"), "damaged save file: " + broken)
	_check(SaveGame.has_sticker("a"), "good entries survive")
	_remove_save()
	SaveGame.load_progress()
	SaveGame.add_sticker("probe")
	SaveGame.load_progress()
	_check(SaveGame.has_sticker("probe"), "sticker is still there after loading")
	var full := FullTablet.new()
	full.path = _save_path
	full.load_progress()
	full.add_sticker("kein_platz")
	full.free()
	SaveGame.load_progress()
	_check(SaveGame.has_sticker("probe"), "a full tablet does not damage the old progress")
	_check(not FileAccess.file_exists(_save_path + ".neu"), "no half file stays behind")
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
		for region in recipe.regions:
			pictures.append(region.flag)
		for step in recipe.steps:
			_check(ResourceLoader.exists("res://scenes/gestures/%s.tscn" % step.gesture), "gesture exists: " + step.gesture)
			_check(not step.text.is_empty() and not step.icon.is_empty(), "step has text and icon")
			pictures.append_array([step.icon, step.ingredient_image, step.tool_image, step.piece_image, step.result_image])
			pictures.append_array(step.base_images)
			pictures.append_array(step.stage_images)
			_check(step.gesture != "coat" or step.stage_images.size() == step.base_images.size(), "every plate has its picture")
			pictures.append_array(step.card_images)
		for picture in pictures:
			_check(picture.is_empty() or ResourceLoader.exists("res://art/%s.png" % picture), "picture exists: " + picture)


## Every sticker opens the next dish. Nothing that was earned is ever covered again.
func _test_opening() -> void:
	var all := RecipeCatalog.load_all()
	var start := RecipeCatalog.open_dishes(all)
	_check(start == all.slice(0, RecipeCatalog.OPEN_UNCOOKED), "at the start the first dishes are open")
	SaveGame.add_sticker(all[0].id)
	_check(RecipeCatalog.open_dishes(all) == all.slice(0, RecipeCatalog.OPEN_UNCOOKED + 1), "a sticker opens the next dish")
	SaveGame.add_sticker(all[0].id)
	_check(RecipeCatalog.open_dishes(all).size() == RecipeCatalog.OPEN_UNCOOKED + 1, "the same dish again opens nothing")
	SaveGame.add_sticker(all[-1].id)
	_check(RecipeCatalog.open_dishes(all).has(all[-1]), "an earlier sticker keeps its dish open")
	for cooked in all.size() + 1:
		_remove_save()
		SaveGame.load_progress()
		for i in cooked:
			SaveGame.add_sticker(all[i].id)
		var open := RecipeCatalog.open_dishes(all)
		_check(open.size() == mini(cooked + RecipeCatalog.OPEN_UNCOOKED, all.size()), "%d cooked: the right number is open" % cooked)
		var game := GAME.instantiate() as Control
		add_child(game)
		await get_tree().process_frame
		var kitchen := game.get("current") as Control
		var back := kitchen.get_node("%Back") as Button
		var forward := kitchen.get_node("%Forward") as Button
		while back.visible:
			back.pressed.emit()
		var titles: Array[String] = []
		var places := 0
		while true:
			var shown := kitchen.get_node("%Dishes").get_children()
			_check(shown.size() >= 1 and shown.size() <= 6, "%d cooked: no page is empty or too full" % cooked)
			places += shown.size()
			for place in shown:
				for label: Label in place.find_children("*", "Label", true, false):
					titles.append(label.text)
			if not forward.visible:
				break
			forward.pressed.emit()
		var wanted: Array[String] = []
		for dish in open:
			wanted.append(dish.title)
		_check(titles == wanted, "%d cooked: every open dish is on a page" % cooked)
		_check(places == open.size() + (1 if open.size() < all.size() else 0), "%d cooked: one cover for the next dish" % cooked)
		game.queue_free()
		await get_tree().process_frame
	_remove_save()
	SaveGame.load_progress()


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

	# The same round food as a small and as a huge scan: on the screen it is equally big.
	var radii: Array[float] = []
	for picture_size: Vector2i in [Vector2i(300, 200), Vector2i(1800, 1200)]:
		var food := _make_picture(picture_size)
		var tear_step := RecipeStep.new()
		tear_step.base_images = ["pfanne"]
		tear_step.ingredient_image = "test_bild"
		var tear := await _open_gesture("tear", tear_step)
		radii.append(tear.get("_radius") as float)
		var hint := tear.call("_hint_points") as PackedVector2Array
		_check(GestureBase.BOARD_RECT.grow(100).has_point(hint[1]), "the hand stays at the food: %s" % picture_size)
		tear.queue_free()
		food.take_over_path("")
	_check(absf(radii[0] - radii[1]) < 1.0, "tearing does not depend on the size of the scan: %s" % [radii])

	# A thick roll of dough: every strip has to be drawn. Lost strips are only seen as "ERROR" in the log.
	var roll := _make_picture(Vector2i(400, 300))
	var bend_step := RecipeStep.new()
	bend_step.ingredient_image = "test_bild"
	var bend := await _open_gesture("bend", bend_step)
	for share: float in [0.3, 0.7, 1.0]:
		var bent := bend.get("_bent") as PackedFloat32Array
		bent.fill(share)
		bend.set("_bent", bent)
		for one: Control in bend.get("_rolls"):
			one.queue_redraw()
		await _wait(0.1)
	bend.queue_free()
	roll.take_over_path("")


## A picture that only exists in memory, with the name "test_bild". It has no empty edges.
func _make_picture(picture_size: Vector2i) -> ImageTexture:
	var image := Image.create_empty(picture_size.x, picture_size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var picture := ImageTexture.create_from_image(image)
	picture.take_over_path("res://art/test_bild.png")
	return picture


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


## The first step with this gesture.
func _step_with(gesture: String) -> RecipeStep:
	for recipe in RecipeCatalog.load_all():
		for step in recipe.steps:
			if step.gesture == gesture:
				return step
	return null


func _test_gestures() -> void:
	# Tap: wrong places only wiggle, two fingers complete it once.
	var tap := await _open_gesture("tap_place", _step_with("tap_place"))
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
	var spread := await _open_gesture("spread", _step_with("spread"))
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
	var cut := await _open_gesture("cut_swipe", _step_with("cut_swipe"))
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
	var sprinkle := await _open_gesture("sprinkle", _step_with("sprinkle"))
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

	await _test_new_gestures()
	_test_long_names()

	# Stuck: the hand appears by itself, a touch hides it, and it comes back even after wrong touches.
	var stuck := await _open_gesture("cut_swipe", _step_with("cut_swipe"))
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


func _test_long_names() -> void:
	var label := Label.new()
	add_child(label)
	for words: String in ["Liptauer", "Grießnockerlsuppe", "Marillenknödel"]:
		label.text = words
		FitText.apply(label, 46, 360.0)
		_check(label.get_minimum_size().x <= 360.0, "long name fits: " + words)
	label.text = "Liptauer"
	FitText.apply(label, 46, 360.0)
	_check(label.get_theme_font_size("font_size") == 46, "a short name keeps its size")
	label.queue_free()


func _test_new_gestures() -> void:
	var steps: Dictionary[String, RecipeStep] = {}
	for recipe in RecipeCatalog.load_all():
		for step in recipe.steps:
			if not steps.has(step.gesture):
				steps[step.gesture] = step
	var source := GestureBase.SOURCE_RECT.get_center()
	var food := GestureBase.FOOD_RECT.get_center()

	# Peel: only along the cucumber, both directions count.
	var peel := await _open_gesture("peel", steps["peel"])
	var peeled := func() -> int: return (peel.get("_is_cut") as PackedByteArray).count(1)
	_swipe([Vector2(900, 540), Vector2(900, 900)])
	_check(peeled.call() == 0, "swiping across does not peel")
	_swipe([Vector2(700, 640), Vector2(1400, 660), Vector2(700, 680)])
	_check(peeled.call() == 2, "back and forth peels two strips")
	peel.queue_free()

	# Slice: tiny movements add up, beside the slicer nothing happens.
	var grate := await _open_gesture("grate", steps["grate"])
	_swipe([Vector2(1300, 500), Vector2(1300, 1000)])
	_check((grate.get("_slices") as Array).is_empty(), "rubbing the bowl does not slice")
	for i in 10:
		_swipe([Vector2(730, 700), Vector2(730, 760)])
	_check((grate.get("_slices") as Array).size() == 2, "short strokes add up")
	grate.queue_free()

	# Stir: scribbling works as well as circles.
	var stir := await _open_gesture("stir", steps["stir"])
	var stirred := _count_completed(stir)
	for i in 14:
		_swipe([food + Vector2(-150, -40), food + Vector2(150, 40)])
	await _wait(0.9)
	_check(stirred[0] == 1, "scribbling in the bowl also stirs")
	stir.queue_free()

	# Pour: letting go keeps what is in the bowl, a second finger does not disturb.
	var pour := await _open_gesture("pour", steps["pour"])
	_touch(0, food, true)
	await _wait(0.2)
	_check(pour.get("_poured") as float == 0.0, "nothing pours without the jug")
	_touch(0, food, false)
	_touch(0, source, true)
	_drag(0, food)
	_touch(1, Vector2(1800, 1000), true)
	await _wait(0.3)
	_touch(1, Vector2(1800, 1000), false)
	_touch(0, food, false)
	var poured := pour.get("_poured") as float
	_check(poured > 0.1, "the jug pours above the bowl")
	await _wait(0.3)
	_check(pour.get("_poured") as float == poured, "it stops after letting go and keeps the amount")
	pour.queue_free()

	# Eggs: every tap counts, but not while an egg opens.
	var crack := await _open_gesture("crack", steps["crack"])
	var cracked := _count_completed(crack)
	for i in 8:
		_swipe([source])
	_check((crack.get("_current") as int) == 0 and not cracked[0], "fast tapping opens only one egg at a time")
	await _wait(1.4)
	_check((crack.get("_current") as int) == 1, "the next egg comes")
	for i in 3:
		_swipe([source])
	await _wait(1.8)
	_check(cracked[0] == 1, "all eggs are open")
	crack.queue_free()

	# Separate: the yolk moves only when the egg is open, and only sideways.
	var separate := await _open_gesture("separate", steps["separate"])
	var separated := _count_completed(separate)
	_swipe([source - Vector2(150, 0), source + Vector2(150, 0)])
	_check((separate.get("_tips") as int) == 0, "a closed egg cannot be separated")
	for i in 2:
		_swipe([source])
	await _wait(0.6)
	_check(separate.get("_is_tipping") as bool, "three taps open the egg")
	_swipe([source, source + Vector2(0, 200)])
	_check((separate.get("_tips") as int) == 0, "swiping down does not tip the yolk")
	for i in 3:
		_swipe([source - Vector2(90, 0), source + Vector2(90, 0)])
		await _wait(0.8)
	await _wait(1.2)
	_check((separate.get("_current") as int) == 1 and not separated[0], "the yolk is in the bowl and the next egg comes")
	_check(((separate.get("_white") as TextureRect).scale.x) > 0.5, "the white is in the small bowl")
	separate.queue_free()

	# Flip: only upwards.
	var flip := await _open_gesture("flip", steps["flip"])
	_swipe([food, food + Vector2(300, 20)])
	_check((flip.get("_flips") as int) == 0, "swiping sideways does not flip")
	_swipe([food, food + Vector2(0, 200), food + Vector2(30, 40)])
	_check((flip.get("_flips") as int) == 1, "down and up again flips once")
	flip.queue_free()

	# Roll: back and forth adds up, only the way to the right rolls.
	var roll := await _open_gesture("roll", steps["roll"])
	var rolled := _count_completed(roll)
	_swipe([food + Vector2(200, 0), food - Vector2(200, 0)])
	_check((roll.get("_travelled") as float) == 0.0, "swiping back does not roll")
	for i in 5:
		_swipe([food - Vector2(100, 0), food + Vector2(100, 0)])
	await _wait(1.3)
	_check(rolled[0] == 1, "short strokes roll it up")
	roll.queue_free()

	# Shape: every lump needs its own rubbing.
	var shape := await _open_gesture("shape", steps["shape"])
	var lump := shape.call("_centre", 0) as Vector2
	for i in 12:
		_swipe([lump - Vector2(80, 0), lump + Vector2(80, 0)])
	var rubbed := shape.get("_rubbed") as PackedFloat32Array
	_check(rubbed[0] >= 900.0 and rubbed[2] == 0.0 and shape.is_running, "one lump is ready, the others still wait")
	shape.queue_free()

	# Whisk: circles work as well as going back and forth.
	var whisk := await _open_gesture("whisk", steps["whisk"])
	var whisked := _count_completed(whisk)
	_swipe([Vector2(1750, 900), Vector2(1850, 1000), Vector2(1750, 900)])
	_check((whisk.get("_travelled") as float) == 0.0, "whisking beside the bowl does nothing")
	for i in 60:
		_swipe([food + Vector2.from_angle(i * 0.5) * 170.0, food + Vector2.from_angle(i * 0.5 + 0.5) * 170.0])
	await _wait(1.0)
	_check(whisked[0] == 1, "circles also make foam")
	whisk.queue_free()

	# Tear: tapping is not enough, one long scribble tears it all.
	var tear := await _open_gesture("tear", steps["tear"])
	var torn := _count_completed(tear)
	for i in 10:
		_swipe([food])
	_check((tear.get("_is_loose") as PackedByteArray).count(1) == 0, "tapping does not tear")
	for i in 10:
		_swipe([food, food + Vector2(0, 130)])
	await _wait(1.6)
	_check(torn[0] == 1, "pulling at the same place again also tears the rest")
	tear.queue_free()

	# Shake: a second finger does not disturb, the pan goes back.
	var shake := await _open_gesture("shake", steps["shake"])
	_touch(0, food, true)
	_drag(0, food + Vector2(400, 0))
	_touch(1, food, true)
	_drag(1, food + Vector2(-300, 0))
	var pan := shake.get("_food") as Control
	_check(pan.position.x - GestureBase.FOOD_RECT.position.x == 130.0, "the pan stays on the board")
	_check((shake.get("_travelled") as float) == 400.0, "only one finger holds the pan")
	_touch(1, food, false)
	_touch(0, food, false)
	await _wait(0.5)
	_check(pan.position.is_equal_approx(GestureBase.FOOD_RECT.position), "the pan goes back")
	# One hand rests on the pan, the other one shakes it.
	_touch(0, food, true)
	await _wait(0.5)
	_touch(1, food + Vector2(200, 0), true)
	_drag(1, food + Vector2(260, 0))
	_check(pan.position.x - GestureBase.FOOD_RECT.position.x == 60.0, "the pan follows the moving hand without a jump")
	_drag(0, food + Vector2(-100, 0))
	_check(pan.position.x - GestureBase.FOOD_RECT.position.x == 60.0, "the resting hand does not pull it back")
	shake.queue_free()

	# Pound: fast tapping is fine, beside the meat nothing happens.
	var pound := await _open_gesture("pound", steps["pound"])
	var pounded := _count_completed(pound)
	_swipe([Vector2(100, 1000)])
	_check((pound.get("_taps") as int) == 0, "pounding the table does nothing")
	for i in 12:
		_swipe([food])
	await _wait(0.9)
	_check(pounded[0] == 1, "fast tapping makes it flat, once")
	pound.queue_free()

	# Coat: the order counts, and she can let go in between.
	var coat := await _open_gesture("coat", steps["coat"])
	var coated := _count_completed(coat)
	var plate := func(index: int) -> Vector2: return coat.call("_plate_centre", index) as Vector2
	# Below the first two plates, straight to the crumbs.
	_swipe([source, Vector2(source.x, 1120), Vector2(1450, 1120), plate.call(2) as Vector2, plate.call(2) as Vector2 + Vector2(100, 0)])
	_check((coat.get("_stage") as int) == 0, "crumbs do not stick before flour and egg")
	for i in 3:
		var at := plate.call(i) as Vector2
		_swipe([coat.call("_food_centre") as Vector2, at - Vector2(100, 0), at + Vector2(100, 0), at - Vector2(100, 0), at])
		_check((coat.get("_stage") as int) == i + 1, "covered on plate %d" % i)
	await _wait(1.2)
	_check(coated[0] == 1, "covered with everything")
	coat.queue_free()

	# Wrap: a short pull is not enough, two fingers may work at the same time.
	var wrap := await _open_gesture("wrap", steps["wrap"])
	var wrapped := _count_completed(wrap)
	var edges: PackedVector2Array = []
	for i in 5:
		edges.append(food + Vector2.from_angle(wrap.call("_angle", i) as float) * 280.0)
	_swipe([edges[0], edges[0].lerp(food, 0.15)])
	await _wait(0.3)
	_check((wrap.get("_closed") as PackedFloat32Array)[0] == 0.0, "a flap falls open again after a tiny pull")
	_touch(0, edges[1], true)
	_touch(1, edges[2], true)
	_drag(0, food)
	_drag(1, food)
	_touch(0, food, false)
	_touch(1, food, false)
	_check((wrap.get("_closed") as PackedFloat32Array).count(1.0) == 2, "two fingers close two flaps")
	for i: int in [0, 3, 4]:
		_swipe([edges[i], food])
	await _wait(1.6)
	_check(wrapped[0] == 1, "wrapped up")
	wrap.queue_free()

	# The last two flaps with two fingers. The second one lets go while the first flap still falls shut.
	wrap = await _open_gesture("wrap", steps["wrap"])
	wrapped = _count_completed(wrap)
	for i in 3:
		_swipe([edges[i], food])
	_touch(0, edges[3], true)
	_touch(1, edges[4], true)
	_drag(0, edges[3].lerp(food, 0.6))
	_drag(1, edges[4].lerp(food, 0.6))
	_touch(0, edges[3].lerp(food, 0.6), false)
	await _wait(0.08)
	_touch(1, edges[4].lerp(food, 0.6), false)
	await _wait(1.6)
	_check(wrapped[0] == 1, "wrapped up, although the last two flaps close one shortly after the other")
	wrap.queue_free()

	# Knead: pressing alone also works.
	var knead := await _open_gesture("knead", steps["knead"])
	var kneaded := _count_completed(knead)
	_swipe([Vector2(150, 1000)])
	_check((knead.get("_worked") as float) == 0.0, "pressing the table does nothing")
	for i in 23:
		_swipe([food])
	await _wait(1.2)
	_check(kneaded[0] == 1, "only pressing also kneads")
	knead.queue_free()

	# Bend: both ends of every roll, one after the other.
	var bend := await _open_gesture("bend", steps["bend"])
	var bent := _count_completed(bend)
	var ends := (bend.get("_bent") as PackedFloat32Array).size()
	var first_end := bend.call("_end", 0) as Vector2
	_swipe([first_end, first_end + Vector2(0, 160)])
	_check((bend.get("_bent") as PackedFloat32Array)[0] == 1.0, "one pull bends one end")
	_check((bend.get("_bent") as PackedFloat32Array).count(0.0) == ends - 1, "the other ends stay straight")
	for i in range(1, ends):
		var end := bend.call("_end", i) as Vector2
		_swipe([end, end + Vector2(0, 160)])
	await _wait(1.1)
	_check(bent[0] == 1, "all ends are bent")
	bend.queue_free()

	# Braid: from above and from below in turns, the wrong side does nothing.
	var braid := await _open_gesture("braid", steps["braid"])
	var plaited := _count_completed(braid)
	var pull := braid.call("_hint_points") as PackedVector2Array
	var other := Vector2(pull[0].x, 2.0 * food.y - pull[0].y)
	_swipe([other, food])
	_check((braid.get("_crossing") as int) == 0 and is_zero_approx(braid.get("_pulled") as float), "the strand has to wait for its turn")
	_swipe([pull[0], pull[0].lerp(pull[1], 0.5)])
	_check((braid.get("_crossing") as int) == 0 and (braid.get("_pulled") as float) > 0.3, "half a pull stays where it is")
	_swipe([braid.call("_end") as Vector2, pull[1]])
	_check((braid.get("_crossing") as int) == 1, "two short pulls make one crossing")
	_swipe([other, food - Vector2(0, 40)])
	_check((braid.get("_crossing") as int) == 2, "then the strand from the other side")
	for i in 4:
		pull = braid.call("_hint_points") as PackedVector2Array
		_swipe([pull[0], pull[1]])
	await _wait(1.8)
	_check(plaited[0] == 1, "six crossings make the plait")
	braid.queue_free()

	# Stretch: pushing together does nothing, both directions are needed.
	var stretch := await _open_gesture("stretch", steps["stretch"])
	var stretched := _count_completed(stretch)
	_swipe([food + Vector2(350, 200), food])
	_check((stretch.get("_pulled") as Vector2) == Vector2.ZERO, "pushing together does not stretch")
	for i in 5:
		_swipe([food, food + Vector2(300, 0)])
	_check(stretch.is_running, "sideways alone is not enough")
	var hint := stretch.call("_hint_points") as PackedVector2Array
	_check(hint[1].y > hint[0].y, "the hand shows the missing direction")
	for i in 5:
		_swipe([food, food + Vector2(0, 250)])
	await _wait(1.0)
	_check(stretched[0] == 1, "stretched thin")
	stretch.queue_free()

	# Bake: beside the oven the tray goes back.
	var bake := await _open_gesture("bake", steps["bake"])
	var baked := _count_completed(bake)
	_swipe([source, source + Vector2(60, 250)])
	await _wait(0.5)
	_check(bake.is_running, "beside the oven nothing bakes")
	_check((bake.get("_tray") as Control).get_rect().get_center().distance_to(source) < 1.0, "the tray goes back")
	_swipe([source, food])
	await _wait(5.0)
	_check(baked[0] == 1, "baked and out again")
	bake.queue_free()

	# Put in: two at once, one falls beside and comes back.
	var drag := await _open_gesture("drag_into", steps["drag_into"])
	var homes := drag.get("_homes") as PackedVector2Array
	var waiting := drag.get("_waiting") as Array
	_touch(0, homes[0], true)
	_touch(1, homes[1], true)
	_drag(0, food)
	_drag(1, food + Vector2(100, 0))
	_touch(0, food, false)
	_touch(1, food + Vector2(100, 0), false)
	_check(waiting.size() == 2, "two fingers put in two things")
	_swipe([homes[2], Vector2(300, 1150)])
	await _wait(0.5)
	_check(waiting.size() == 2, "dropping it beside the pot is no problem")
	_swipe([homes[2], food])
	_swipe([homes[3], food])
	_check(not drag.is_running, "all in the pot")
	drag.queue_free()


func _swipe(points: PackedVector2Array) -> void:
	_touch(0, points[0], true)
	for i in range(1, points.size()):
		for k in range(1, 5):
			_drag(0, points[i - 1].lerp(points[i], k / 4.0))
	_touch(0, points[-1], false)


# --- The whole game with the mouse ---

## Earlier dishes are cooked, as in a real game, so that this one is no longer under its cover.
func _open_dish(recipe: Recipe) -> void:
	for other in RecipeCatalog.load_all():
		if other.order < recipe.order:
			SaveGame.add_sticker(other.id)


func _test_play_through(recipe: Recipe) -> void:
	_open_dish(recipe)
	_game = GAME.instantiate() as Control
	add_child(_game)
	await _wait(0.6)
	_origin = (_game.get("current").get_node("%Stage") as Control).global_position
	_check_screen("kitchen")
	await _shot("0_kueche")
	await _click_dish(recipe)
	await _wait_for_screen(&"cooking")
	for i in recipe.steps.size():
		await _wait_for_step(i)
		_check_screen("cooking")
		await _shot("%d_%s" % [i + 1, recipe.steps[i].gesture])
		await _play_step(recipe.steps[i], i)

	await _wait_for_screen(&"finish")
	_check(SaveGame.has_sticker(recipe.id), "sticker is saved")
	_check_screen("finish")
	await _wait(2.2)
	await _shot("7_essen")
	var next := _game.get("current").get_node("%Next") as Button
	for i in 80:
		if next.visible:
			break
		await _wait(0.1)
	await _wait(0.2)
	await _shot("7_pickerl")
	_check_screen("finish")
	await _click_button(next)
	await _wait_for_screen(&"recipe_card")
	await _shot("8_rezeptkarte")
	await _check_all_steps(recipe)
	await _click_button(_game.get("current").get_node("%Cookbook") as Button)
	await _wait_for_screen(&"cookbook")
	await _shot("9_kochbuch")
	_check_screen("cookbook")
	_check(_find_button(recipe.title) != null, "the new sticker is in view")
	_game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_for_screen(&"kitchen")
	SaveGame.load_progress()
	_check(SaveGame.has_sticker(recipe.id), "sticker survives a restart")
	_game.queue_free()


## Every step is on one page of the recipe card.
func _check_all_steps(recipe: Recipe) -> void:
	var card := _game.get("current") as Control
	var forward := card.get_node("%Forward") as Button
	var numbers: Array[String] = []
	for page in 5:
		_check_screen("recipe_card")
		for label: Label in card.get_node("%Steps").find_children("*", "Label", true, false):
			if label.text.trim_suffix(".").is_valid_int():
				numbers.append(label.text)
		if not forward.visible:
			break
		await _click_button(forward)
		await _wait(0.2)
		await _shot("8_rezeptkarte_%d" % (page + 2))
	var wanted: Array[String] = []
	for i in recipe.steps.size():
		wanted.append("%d." % (i + 1))
	_check(numbers == wanted, "the recipe card shows every step once: %s" % [numbers])


## Plays one step the way a child would. Takes a picture in the middle.
func _play_step(step: RecipeStep, index: int) -> void:
	var source := GestureBase.SOURCE_RECT.get_center()
	var food := GestureBase.FOOD_RECT.get_center()
	var middle := "%d_%s_mitte" % [index + 1, step.gesture]
	match step.gesture:
		"tap_place":
			await _click(source)
		"spread":
			await _mouse_down(Vector2(740, 520))
			await _path([Vector2(1380, 520), Vector2(1380, 630), Vector2(740, 630), Vector2(740, 740), Vector2(1380, 740)])
			await _shot(middle)
			await _path([Vector2(1380, 850), Vector2(740, 850), Vector2(740, 960), Vector2(1380, 960)])
			await _mouse_up()
		"cut_swipe":
			for i in 6:
				var x := 640.0 + i * 160.0
				await _mouse_down(Vector2(x, 480))
				await _path([Vector2(x + 30, 940)])
				await _mouse_up()
				if i == 2:
					await _wait(0.3)
					await _shot(middle)
		"peel":
			for i in 5:
				var y := 580.0 + i * 65.0
				await _mouse_down(Vector2(620, y))
				await _path([Vector2(1500, y + 20)])
				await _mouse_up()
				if i == 2:
					await _shot(middle)
		"grate":
			await _mouse_down(Vector2(730, 500))
			for i in 4:
				await _path([Vector2(730, 950), Vector2(730, 500)])
				if i == 1:
					await _shot(middle)
			await _mouse_up()
		"stir":
			await _mouse_down(food + Vector2(0, -180))
			for i in 60:
				await _path([food + Vector2.from_angle(TAU * (i + 1) / 14.0 - PI / 2.0) * 180.0])
				if i == 20:
					await _shot(middle)
			await _mouse_up()
		"pour":
			await _mouse_down(source)
			await _path([food])
			await _wait(1.2)
			await _shot(middle)
			await _wait(1.5)
			await _mouse_up()
		"drag_into":
			for i in step.amount:
				await _mouse_down((_gesture().get("_homes") as PackedVector2Array)[i])
				await _path([food + Vector2(40 * i, 0)])
				await _mouse_up()
				if i == 1:
					await _wait(0.3)
					await _shot(middle)
		"separate":
			for i in maxi(step.amount, 1):
				for k in 3:
					await _click(source)
					await _wait(0.1)
				await _until_ready()
				for k in 3:
					await _mouse_down(source - Vector2(90, 0))
					await _path([source + Vector2(90, 0)])
					await _mouse_up()
					await _until_ready()
		"crack":
			for i in 3 * maxi(step.amount, 1):
				await _click(source)
				await _wait(0.1)
				# While an egg opens, the next one is not ready yet.
				for k in 40:
					if _gesture() == null or not _gesture().get("_is_opening"):
						break
					await _wait(0.1)
				if i == 1:
					await _shot(middle)
		"flip":
			for i in 2:
				await _mouse_down(food + Vector2(0, 100))
				await _path([food - Vector2(0, 150)])
				await _mouse_up()
				await _wait(0.2)
				if i == 0:
					await _shot(middle)
				await _wait(0.9)
		"roll":
			await _mouse_down(food - Vector2(300, 0))
			await _path([food])
			await _shot(middle)
			await _path([food + Vector2(320, 0)])
			await _mouse_up()
			# Wide things need another stroke.
			await _mouse_down(food - Vector2(300, 0))
			await _path([food + Vector2(320, 0)])
			await _mouse_up()
		"shape":
			for i in 3:
				var lump := _gesture().call("_centre", i) as Vector2
				await _mouse_down(lump - Vector2(90, 0))
				for k in 3:
					await _path([lump + Vector2(90, 0), lump - Vector2(90, 0)])
				await _mouse_up()
				if i == 1:
					await _shot(middle)
		"whisk":
			await _mouse_down(food - Vector2(160, 0))
			for i in 16:
				await _path([food + Vector2(160, 10), food - Vector2(160, 10)])
				if i == 4:
					await _shot(middle)
			await _mouse_up()
		"tear":
			await _mouse_down(food)
			for i in 12:
				await _path([food + Vector2.from_angle(TAU * i / 12.0) * 200.0])
				if i == 4:
					await _wait(0.3)
					await _shot(middle)
			await _mouse_up()
		"shake":
			await _mouse_down(food)
			for i in 16:
				await _path([food + Vector2(120, 0), food - Vector2(120, 0)])
				if i == 4:
					await _shot(middle)
			await _mouse_up()
		"pound":
			for i in 8:
				await _click(food + Vector2(40 * (i % 3) - 40, 0))
				await _wait(0.1)
				if i == 4:
					await _shot(middle)
		"coat":
			await _mouse_down(source)
			for i in 3:
				var plate := _gesture().call("_plate_centre", i) as Vector2
				await _path([plate - Vector2(150, 0), plate + Vector2(140, 0)])
				if i == 1:
					await _shot(middle)
			await _mouse_up()
		"wrap":
			for i in 5:
				var edge := food + Vector2.from_angle(_gesture().call("_angle", i) as float) * 290.0
				await _mouse_down(edge)
				await _path([food])
				await _mouse_up()
				if i == 2:
					await _wait(0.3)
					await _shot(middle)
		"knead":
			await _mouse_down(food)
			for i in 14:
				await _path([food + Vector2(150, 60 * (i % 3) - 60), food - Vector2(150, 40)])
				if i == 5:
					await _shot(middle)
			await _mouse_up()
		"bend":
			for i in 2 * step.amount:
				var end := _gesture().call("_end", i) as Vector2
				await _mouse_down(end)
				await _path([end + Vector2(0, 190)])
				await _mouse_up()
				if i == 2:
					await _shot(middle)
		"stretch":
			for i in 5:
				for way: Vector2 in [Vector2(300, 0), Vector2(0, 220), Vector2(-300, 0), Vector2(0, -220)]:
					await _mouse_down(food)
					await _path([food + way])
					await _mouse_up()
				if i == 1:
					await _shot(middle)
		"braid":
			for i in 6:
				var pull := _gesture().call("_hint_points") as PackedVector2Array
				await _mouse_down(pull[0])
				await _path([pull[0].lerp(pull[1], 0.5)])
				if i == 3:
					await _shot(middle)
				await _path([pull[1]])
				await _mouse_up()
		"bake":
			await _mouse_down(source)
			await _path([food])
			await _mouse_up()
			await _wait(1.6)
			await _shot(middle)
		"sprinkle":
			await _mouse_down(source)
			await _path([Vector2(900, 600), Vector2(1200, 640)])
			await _shot(middle)
			await _path([Vector2(900, 720), Vector2(1220, 780), Vector2(920, 840), Vector2(1200, 880), Vector2(900, 640), Vector2(1200, 700)])
			await _mouse_up()
		_:
			_check(false, "the test does not know the gesture " + step.gesture)


## Moves on through the points, but stops when the step is finished.
## Waits until an egg is open, the yolk has landed or the next egg has come.
func _until_ready() -> void:
	for i in 60:
		if _gesture() == null or not _gesture().get("_is_opening"):
			return
		await _wait(0.05)


func _path(points: PackedVector2Array) -> void:
	for point in points:
		if _gesture() == null or not _gesture().is_running:
			return
		await _mouse_to(point)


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


## Turns the pages of the kitchen from the first one until the dish is there.
func _click_dish(recipe: Recipe) -> void:
	var kitchen := _game.get("current") as Control
	for way: String in ["%Back", "%Forward"]:
		for i in 5:
			var turn := kitchen.get_node(way) as Button
			if _find_button(recipe.title) != null or not turn.visible:
				break
			await _click_button(turn)
			await _wait(0.2)
	await _click_button(_find_button(recipe.title))


func _click_button(button: Button) -> void:
	_check(button != null, "button exists")
	if button != null:
		await _click(button.get_global_rect().get_center() - _origin)


func _path_free(points: PackedVector2Array) -> void:
	for point in points:
		await _mouse_to(point)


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


func _check_screen(screen: String) -> void:
	var area := get_viewport().get_visible_rect()
	if screen == "recipe_card":
		var panel := (_game.find_child("IngredientPanel", true, false) as Control).get_global_rect()
		for button in _buttons():
			_check(not panel.intersects(button.get_global_rect()), "recipe_card: no button lies on the ingredients")
	for node in _game.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() or label.get_parent_control().get_global_rect().size.x < 1.0:
			continue
		# A label grows with its text, so it is compared with the box around it.
		_check(label.get_parent_control().get_global_rect().grow(1.0).encloses(label.get_global_rect())
				and label.get_line_count() == label.get_visible_line_count(), "%s: text fits: %s" % [screen, label.text])
		_check(label.name != &"StepText" or label.get_line_count() == 1, "%s: one line: %s" % [screen, label.text])
		_texts[label.text] = true
	for button in _buttons():
		var smallest := minf(button.size.x, button.size.y)
		_check(smallest >= MIN_TOUCH, "%s: %s is large enough (%d px)" % [screen, button.name, smallest])
		_check(area.encloses(button.get_global_rect()), "%s: %s is on the screen" % [screen, button.name])


func _shot(shot_name: String) -> void:
	if _shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(_part + "_" + shot_name + ".png"))


func _remove_save() -> void:
	if FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(_save_path)
