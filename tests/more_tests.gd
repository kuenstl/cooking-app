extends "res://tests/run_tests.gd"
## Second set of checks, built on the helpers of run_tests.gd. Always one part at a time:
## godot --headless --fixed-fps 60 res://tests/more_tests.tscn -- --part=files
## Parts: files, voice, layout, buttons, touch:<recipe id>, quit:<recipe id>
## With pictures of every step: godot --fixed-fps 60 res://tests/more_tests.tscn -- --part=layout --shots=/some/folder
## "NOTE" lines are observations for a person to judge. Only "FAILED" lines fail.

const COOKING := preload("res://scenes/screens/cooking.tscn")
const SMALLEST_TARGET := 162.0
const STAGE := Rect2(0, 0, 1920, 1200)
## A palm is three touches close together.
const PALM_SHAPE: PackedVector2Array = [Vector2(0, 0), Vector2(75, 45), Vector2(130, 105)]
const PALM_FINGERS: Array[int] = [5, 6, 7]
const PALM_IN_CORNER := Vector2(1760, 1070)
const PALM_ON_FOOD := Vector2(1240, 850)
## Which pictures a gesture cannot do without.
const NEEDS: Dictionary[String, PackedStringArray] = {
	"tap_place": ["ingredient_image"],
	"drag_into": ["base_images", "ingredient_image", "result_image"],
	"spread": ["base_images", "ingredient_image", "tool_image"],
	"cut_swipe": ["ingredient_image", "result_image", "tool_image"],
	"peel": ["ingredient_image", "result_image", "tool_image", "piece_image"],
	"grate": ["base_images", "ingredient_image", "result_image", "tool_image", "piece_image"],
	"pour": ["base_images", "ingredient_image", "result_image", "piece_image"],
	"stir": ["base_images", "result_image", "tool_image"],
	"sprinkle": ["base_images", "ingredient_image", "result_image", "tool_image", "piece_image"],
	"crack": ["base_images", "ingredient_image", "result_image", "piece_image"],
	"separate": ["base_images", "ingredient_image", "result_image", "piece_image"],
	"flip": ["base_images", "ingredient_image", "result_image"],
	"roll": ["base_images", "result_image", "piece_image"],
	"shape": ["ingredient_image", "result_image", "tool_image"],
	"whisk": ["base_images", "result_image", "tool_image", "piece_image"],
	"tear": ["base_images", "ingredient_image", "result_image", "tool_image"],
	"shake": ["base_images", "ingredient_image", "result_image"],
	"pound": ["ingredient_image", "result_image", "tool_image"],
	"coat": ["base_images", "ingredient_image", "stage_images"],
	"wrap": ["base_images", "result_image"],
	"knead": ["ingredient_image", "result_image"],
	"bend": ["ingredient_image"],
	"stretch": ["base_images", "ingredient_image", "result_image"],
	"bake": ["base_images", "ingredient_image", "result_image"],
	"braid": ["ingredient_image", "result_image"],
}

var _cooking: Screen
var _now: GestureBase
var _done: Array[int] = [0]
var _values: Array[float] = []
var _palm := Vector2.INF
var _random := RandomNumberGenerator.new()
var _source := GestureBase.SOURCE_RECT.get_center()
var _food := GestureBase.FOOD_RECT.get_center()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--part="):
			_part = argument.trim_prefix("--part=")
	_random.seed = 7
	seed(7)
	_save_path = "user://test_mehr_%d.json" % OS.get_process_id()
	SaveGame.path = _save_path
	_remove_save()
	SaveGame.load_progress()
	var kind := _part.get_slice(":", 0)
	var recipe := _recipe(_part.get_slice(":", 1))
	match kind:
		"files":
			_test_files()
			_test_recipe_rules()
			_test_sounds()
		"voice":
			await _test_voice()
		"layout":
			await _test_layout()
		"buttons":
			await _test_buttons_with_palm()
		"touch":
			for step in recipe.steps:
				await _test_touches(step)
		"quit":
			await _test_quitting(recipe)
		"killed_child":
			await _play_until_killed(recipe)
		_:
			_check(false, "unknown part: " + _part)
	_remove_save()
	# Closing animations and sounds come to an end, otherwise Godot reports them as leaks.
	# Sounds need real time, and --fixed-fps runs faster than that.
	await _wait(3.0)
	for player in Sfx.get("_players") as Array[AudioStreamPlayer]:
		player.stop()
	for i in 10:
		OS.delay_msec(30)
		await get_tree().process_frame
	print("%s: %d checks, %d failed" % [_part, _checks, _failures])
	await _fall_silent()
	get_tree().quit(1 if _failures > 0 else 0)


func _recipe(id: String) -> Recipe:
	for recipe in RecipeCatalog.load_all():
		if recipe.id == id:
			return recipe
	return null


func _note(what: String) -> void:
	print("NOTE: " + what)


# --- Files ---

func _all_files(folder: String, found: PackedStringArray = []) -> PackedStringArray:
	for file in DirAccess.get_files_at(folder):
		found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		if not inner.begins_with(".") and folder.path_join(inner) not in ["res://android", "res://build", "res://art_source"]:
			found = _all_files(folder.path_join(inner), found)
	return found


func _test_files() -> void:
	var scripts := 0
	for path in _all_files("res://"):
		match path.get_extension():
			"gd":
				var script := load(path) as GDScript
				# Editor plugins and scripts for the command line cannot run here, but they must compile.
				_check(script != null and (script.can_instantiate() or script.is_tool()), "script loads: " + path)
				scripts += 1
			"tscn":
				var scene := load(path) as PackedScene
				var node: Node = scene.instantiate() if scene != null else null
				_check(node != null, "scene loads: " + path)
				if node != null:
					node.free()
			"tres", "gdshader", "png", "wav", "ogg", "mp3", "ttf":
				_check(load(path) != null, "file loads: " + path)
	_check(scripts > 40, "all scripts were found (%d)" % scripts)


func _test_recipe_rules() -> void:
	var readme := FileAccess.get_file_as_string("res://README.md")
	var orders: Array[int] = []
	var files := 0
	for file in DirAccess.get_files_at(RecipeCatalog.FOLDER):
		files += 1
		_check(load(RecipeCatalog.FOLDER + file) is Recipe, "is a recipe: " + file)
	var recipes := RecipeCatalog.load_all()
	_check(files == recipes.size(), "no recipe file is left out (%d files, %d recipes)" % [files, recipes.size()])
	for recipe in recipes:
		var name_of := recipe.id
		_check(recipe.resource_path.get_file() == recipe.id + ".tres", "%s: file name is the id" % name_of)
		_check(not orders.has(recipe.order), "%s: has its own place" % name_of)
		orders.append(recipe.order)
		_check(not recipe.title.is_empty() and not recipe.finish_text.is_empty(), "%s: title and closing words" % name_of)
		_check(not recipe.dish_images.is_empty() and not recipe.ingredients.is_empty(), "%s: dish and ingredients" % name_of)
		_check(not recipe.makes.is_empty(), "%s: what the amounts are for" % name_of)
		_check(_has_picture(recipe.sticker_image), "%s: sticker picture" % name_of)
		for picture in recipe.dish_images:
			_check(_has_picture(picture), "%s: dish picture %s" % [name_of, picture])
		for ingredient in recipe.ingredients:
			_check(not ingredient.text.is_empty() and _has_picture(ingredient.image), "%s: ingredient %s" % [name_of, ingredient.text])
			_check(not ingredient.amount.is_empty(), "%s: amount of %s" % [name_of, ingredient.text])
		for region in recipe.regions:
			_check(not region.dish_name.is_empty() and not region.region.is_empty() and _has_picture(region.flag),
					"%s: name in %s" % [name_of, region.region])
		_check_voice(readme, recipe.finish_voice, "%s_fertig" % recipe.id, recipe.finish_text)
		for i in recipe.steps.size():
			_check_step(readme, recipe, i)
	for key: String in Phrases.TEXTS:
		# "du_brauchst" is only shown and never spoken.
		if key != "du_brauchst":
			_check_voice(readme, key, key, Phrases.text(key))


func _check_step(readme: String, recipe: Recipe, index: int) -> void:
	var step := recipe.steps[index]
	var name_of := "%s step %d (%s)" % [recipe.id, index + 1, step.gesture]
	_check(NEEDS.has(step.gesture), name_of + ": known gesture")
	_check(not step.text.is_empty() and _has_picture(step.icon), name_of + ": text and icon")
	_check(not step.card_images.is_empty(), name_of + ": card picture")
	_check(step.amount >= 0 and step.amount <= 8, name_of + ": amount")
	var needed: PackedStringArray = NEEDS.get(step.gesture, PackedStringArray())
	for property in needed:
		var value: Variant = step.get(property)
		var pictures: PackedStringArray = [value] if value is String else value
		_check(not pictures.is_empty(), "%s: %s is set" % [name_of, property])
		for picture in pictures:
			_check(_has_picture(picture), "%s: %s exists: '%s'" % [name_of, property, picture])
	for picture in step.card_images:
		_check(_has_picture(picture), "%s: card picture exists: %s" % [name_of, picture])
	_check_voice(readme, step.voice, "%s_schritt_%d" % [recipe.id, index + 1], step.text)
	_check_voice(readme, step.card_voice, "%s_karte_%d" % [recipe.id, index + 1], step.card_text)


## The table in README.md is what the parents record, so names and words must match the game.
func _check_voice(readme: String, key: String, expected: String, words: String) -> void:
	_check(key == expected, "voice name is %s, not '%s'" % [expected, key])
	_check(readme.contains("| `%s` | %s |" % [key, words]), "README has the words for " + key)


func _has_picture(picture: String) -> bool:
	return not picture.is_empty() and ResourceLoader.exists("res://art/%s.png" % picture)


## Every word in quotes on a line with "Sfx.play" is a sound.
func _test_sounds() -> void:
	var quoted := RegEx.create_from_string("\"([a-z_]+)\"")
	var used: Array[String] = []
	for path in _all_files("res://scenes"):
		if path.get_extension() != "gd":
			continue
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if not line.contains("Sfx.play"):
				continue
			for found in quoted.search_all(line):
				if not used.has(found.get_string(1)):
					used.append(found.get_string(1))
	_check(used.size() > 10, "sounds were found in the code (%d)" % used.size())
	for sound in used:
		var stream := Sfx.call("_find", sound) as AudioStream
		_check(stream != null and stream.get_length() > 0.02, "sound exists: " + sound)
	for file in DirAccess.get_files_at("res://audio/sfx"):
		if file.get_extension() == "wav" and not used.has(file.get_basename()):
			_note("sound is never used: " + file)


# --- Voice ---

func _test_voice() -> void:
	var keys: Array[String] = []
	keys.assign(Phrases.TEXTS.keys())
	# Only shown, never spoken.
	keys.erase("du_brauchst")
	for recipe in RecipeCatalog.load_all():
		keys.append(recipe.finish_voice)
		for step in recipe.steps:
			keys.append_array([step.voice, step.card_voice])
	var missing := 0
	for key in keys:
		Voice.say("Test", key)
		if Voice.last_source != Voice.Source.FILE:
			missing += 1
	_check(missing == 0, "every text has a voice file (%d of %d are missing, see tools/make_voices.py)" % [missing, keys.size()])

	Voice.set("_tts_voice", "")
	Voice.set("_attempts_left", 0)
	Voice.say("Test", "gibt_es_nicht")
	_check(Voice.last_source == Voice.Source.NONE, "no file and no speech: silence")
	Voice.say("", "")
	Voice.say_phrase("gibt_es_nicht")
	_check(Voice.last_source == Voice.Source.NONE, "empty text and unknown phrase: silence")
	Sfx.play("gibt_es_nicht")

	# A speech service that lists nothing, only English, or nonsense.
	for listed: Array in [[], [{"id": "en", "language": "en_US"}], [{"id": null, "language": null}, {}]]:
		var voices: Array[Dictionary] = []
		voices.assign(listed)
		Voice.set("_waiting_text", "Test")
		Voice.call("_use_voices", voices)
		_check((Voice.get("_tts_voice") as String).is_empty(), "no German voice is chosen from: %s" % [voices])

	# A voice that was removed again after it was found: every order goes to a service that cannot speak.
	Voice.call("_use_voices", [{"id": "weg", "language": "de_AT"}] as Array[Dictionary])
	for i in 200:
		Voice.say("Test %d" % i, "gibt_es_nicht")
		if i % 7 == 0:
			Voice.stop()
		if i % 20 == 0:
			await get_tree().process_frame
	_check(Voice.last_source == Voice.Source.TTS, "200 fast texts do not crash")
	Voice.notification(NOTIFICATION_APPLICATION_PAUSED)
	Voice.notification(NOTIFICATION_APPLICATION_RESUMED)

	# A recording wins over the speech service. It only exists in memory here.
	var stream := AudioStreamWAV.new()
	stream.data = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	stream.take_over_path("res://audio/voice/test_stimme.wav")
	Voice.say("Test", "test_stimme")
	_check(Voice.last_source == Voice.Source.FILE, "a recording is used first")
	Voice.stop()
	Voice.set("_tts_voice", "")
	await _wait(0.3)

	# One dish without any voice at all.
	var folder := Voice.folder
	Voice.folder = "res://audio/gibt_es_nicht/"
	await _play_dish(RecipeCatalog.load_all()[0])
	_check(SaveGame.has_sticker(RecipeCatalog.load_all()[0].id), "a dish can be cooked in silence")
	_check(Voice.last_source == Voice.Source.NONE, "nothing was read aloud")
	Voice.folder = folder


# --- Every gesture with touches ---

func _open_step(step: RecipeStep) -> void:
	var recipe := Recipe.new()
	recipe.id = "probe"
	recipe.steps = [step]
	await _open_recipe(recipe, 0)


func _open_recipe(recipe: Recipe, index: int) -> void:
	_cooking = COOKING.instantiate() as Screen
	_cooking.recipe = recipe
	_cooking.set("step_index", index - 1)
	add_child(_cooking)
	await get_tree().process_frame
	_origin = (_cooking.get_node("%Stage") as Control).global_position
	_now = _cooking.get("gesture") as GestureBase
	_done = _count_completed(_now)
	_values = []
	_now.progress.connect(func(value: float) -> void: _values.append(value))


func _close_step() -> void:
	_palm = Vector2.INF
	for finger in 8:
		_finger_up(finger, Vector2(5, 1195))
	_cooking.queue_free()
	await get_tree().process_frame


func _finger_down(finger: int, at: Vector2) -> void:
	_touch(finger, _origin + at, true)


func _finger_up(finger: int, at: Vector2) -> void:
	_touch(finger, _origin + at, false)


## One movement event per frame. Stops when the step is done.
func _stroke(finger: int, points: PackedVector2Array, speed := 45.0) -> void:
	_finger_down(finger, points[0])
	await _frame()
	for i in range(1, points.size()):
		var pieces := maxi(1, ceili(points[i - 1].distance_to(points[i]) / speed))
		for k in range(1, pieces + 1):
			if not _now.is_running:
				break
			_drag(finger, _origin + points[i - 1].lerp(points[i], float(k) / pieces))
			await _frame()
	_finger_up(finger, points[-1])
	await _frame()


func _tap(finger: int, at: Vector2) -> void:
	_finger_down(finger, at)
	await _frames(4)
	_finger_up(finger, at)
	await _frames(4)


func _frame() -> void:
	# A resting palm trembles a little.
	if _palm != Vector2.INF and Engine.get_process_frames() % 12 == 0:
		for i in 3:
			_drag(PALM_FINGERS[i], _origin + _palm + PALM_SHAPE[i] + Vector2(_random.randf_range(-3, 3), _random.randf_range(-3, 3)))
	await get_tree().process_frame


func _frames(amount: int) -> void:
	for i in amount:
		await _frame()


func _put_palm(at: Vector2) -> void:
	_palm = at
	for i in 3:
		_finger_down(PALM_FINGERS[i], at + PALM_SHAPE[i])


func _lift_palm() -> void:
	for i in 3:
		_finger_up(PALM_FINGERS[i], _palm + PALM_SHAPE[i])
	_palm = Vector2.INF


func _wait_until_done(seconds := 6.0) -> void:
	for i in int(seconds * 60.0):
		if _done[0] > 0:
			break
		await _frame()
	# A second signal would come within the closing animation.
	await _frames(20)


func _value() -> float:
	return _now.get("_value") as float


func _check_done(what: String) -> void:
	await _wait_until_done()
	_check(_done[0] == 1, "%s: done exactly once (%d times, progress %.2f)" % [what, _done[0], _value()])
	var grows := true
	for i in range(1, _values.size()):
		grows = grows and _values[i] >= _values[i - 1]
	_check(grows and (_values.is_empty() or (_values[0] > 0.0 and _values[-1] <= 1.0)), what + ": progress only grows")


func _test_touches(step: RecipeStep) -> void:
	var name_of := "%s %s" % [_part.get_slice(":", 1), step.gesture]

	await _open_step(step)
	await _do_right(0)
	await _check_done(name_of + ", correct")
	await _close_step()

	for attempt in 3:
		await _open_step(step)
		for round_of_play in 3:
			if _now.is_running:
				await _do_sloppy(0)
		await _check_done("%s, sloppy %d" % [name_of, attempt + 1])
		await _close_step()

	await _open_step(step)
	await _do_wrong(0)
	await _frames(30)
	_check(_done[0] == 0 and is_zero_approx(_value()), "%s, clearly wrong: nothing happens (progress %.2f)" % [name_of, _value()])
	if _done[0] == 0:
		await _do_right(0)
		await _check_done(name_of + ", correct after wrong")
	await _close_step()

	await _open_step(step)
	_put_palm(PALM_IN_CORNER)
	await _frames(20)
	_check(_done[0] == 0, name_of + ", palm in the corner: does nothing by itself")
	await _do_right(1)
	await _check_done(name_of + ", palm in the corner")
	await _close_step()

	# Palm on the food. Alone first, then she tries to work beside it.
	await _open_step(step)
	_put_palm(PALM_ON_FOOD)
	await _frames(180)
	if _done[0] > 0:
		_note("%s: a palm on the food already finishes the step" % name_of)
	else:
		if _value() > 0.0:
			_note("%s: a palm on the food counts as progress (%.2f)" % [name_of, _value()])
		await _do_right(1)
	await _check_done(name_of + ", palm on the food")
	await _close_step()

	# The palm lands in the middle of the gesture, and another finger taps around.
	await _open_step(step)
	_late_palm()
	await _do_right(0)
	if _now.is_running:
		await _do_right(0)
	await _check_done(name_of + ", palm lands later")
	await _close_step()

	# One hand holds the board or the pan still, the other one works.
	await _open_step(step)
	_finger_down(4, Vector2(660, 960))
	await _frames(30)
	if _now.is_running:
		await _do_right(0)
	await _check_done(name_of + ", other hand rests on the edge of the food")
	await _close_step()

	# Android takes the touch away (palm detection, a notification): nothing gets stuck.
	await _open_step(step)
	_finger_down(0, _source)
	await _frames(3)
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = _to_window(_origin + _source)
	event.canceled = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	_check((_now.get("_fingers") as Dictionary).is_empty(), name_of + ", cancelled touch: finger is gone")
	_finger_down(0, _food)
	_now.notification(NOTIFICATION_APPLICATION_PAUSED)
	_check((_now.get("_fingers") as Dictionary).is_empty(), name_of + ", app in the background: finger is gone")
	if _now.is_running:
		await _do_right(0)
	await _check_done(name_of + ", after cancelled touch")
	await _close_step()


func _late_palm() -> void:
	var gesture := _now
	await get_tree().create_timer(0.25).timeout
	if not is_instance_valid(gesture) or gesture != _now or not gesture.is_running:
		return
	_put_palm(PALM_ON_FOOD)
	for i in 3:
		_finger_down(3, Vector2(700 + 200 * i, 560))
		await get_tree().create_timer(0.05).timeout
		_finger_up(3, Vector2(700 + 200 * i, 560))
	await get_tree().create_timer(0.4).timeout
	if is_instance_valid(gesture) and gesture == _now and _palm != Vector2.INF:
		_lift_palm()


## Once, the way the hand shows it.
func _do_right(finger: int) -> void:
	match _now.step.gesture:
		"tap_place":
			await _tap(finger, _source)
		"drag_into":
			for home in (_now.get("_homes") as PackedVector2Array):
				await _stroke(finger, [home, _food])
		"spread":
			await _stroke(finger, _zigzag(700, 1420, [460, 550, 640, 730, 820, 910, 990]))
		"cut_swipe":
			for i in 6:
				await _stroke(finger, [Vector2(640 + 160 * i, 470), Vector2(640 + 160 * i, 950)])
		"peel":
			for i in 5:
				await _stroke(finger, [Vector2(600, 580 + 65 * i), Vector2(1520, 580 + 65 * i)])
		"grate":
			await _stroke(finger, _back_and_forth(Vector2(730, 480), Vector2(730, 950), 8))
		"pour":
			await _hold_jug(finger, _source, _food, 200)
		"stir":
			await _stroke(finger, _circles(_food, 180, 4))
		"sprinkle":
			var points: PackedVector2Array = [_source]
			points.append_array(_zigzag(860, 1260, [600, 680, 760, 840]))
			await _stroke(finger, points, 30.0)
		"crack":
			await _crack_eggs(finger, [Vector2.ZERO])
		"separate":
			await _separate_eggs(finger, Vector2.ZERO)
		"flip":
			for i in maxi(_now.step.amount, 1) + 1:
				await _stroke(finger, [_food + Vector2(0, 130), _food - Vector2(0, 230)])
				await _frames(70)
		"roll":
			await _stroke(finger, [_food - Vector2(440, 0), _food + Vector2(440, 0)])
		"shape":
			for i in (_now.get("_lumps") as Array).size():
				var lump := _now.call("_centre", i) as Vector2
				await _stroke(finger, _back_and_forth(lump - Vector2(100, 0), lump + Vector2(100, 0), 8))
		"whisk":
			await _stroke(finger, _back_and_forth(_food - Vector2(150, 0), _food + Vector2(150, 0), 24))
		"tear":
			for i in 8:
				var out := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
				await _stroke(finger, [_food + out * 40.0, _food + out * 260.0])
		"shake":
			await _stroke(finger, _back_and_forth(_food - Vector2(140, 0), _food + Vector2(140, 0), 14))
		"pound":
			for i in 8:
				await _tap(finger, _food)
		"coat":
			var way: PackedVector2Array = [_now.call("_food_centre") as Vector2]
			for i in (_now.get("_plates") as Array).size():
				var plate := _now.call("_plate_centre", i) as Vector2
				way.append_array([plate - Vector2(130, 0), plate + Vector2(130, 0), plate - Vector2(40, 0)] as PackedVector2Array)
			await _stroke(finger, way)
		"wrap":
			for i in 5:
				await _stroke(finger, [_flap(i, 290), _food])
		"knead":
			await _stroke(finger, _back_and_forth(_food - Vector2(150, 40), _food + Vector2(150, 40), 14))
		"bend":
			for i in (_now.get("_bent") as PackedFloat32Array).size():
				var end := _now.call("_end", i) as Vector2
				await _stroke(finger, [end, end + Vector2(0, 170)])
		"stretch":
			for i in 5:
				await _stroke(finger, [_food + Vector2(60, 0), _food + Vector2(400, 0)])
				await _stroke(finger, [_food + Vector2(0, 40), _food + Vector2(0, 300)])
		"bake":
			await _stroke(finger, [_source, _food])
		"braid":
			for i in 6:
				await _stroke(finger, _now.call("_hint_points") as PackedVector2Array)
		_:
			_check(false, "the test does not know the gesture " + _now.step.gesture)


## A 7-year-old in a hurry: beside the target, crooked, too short, letting go in between.
func _do_sloppy(finger: int) -> void:
	match _now.step.gesture:
		"tap_place":
			# Just below the picture, and the finger slides away. Not on the board, because that counts anyway.
			var edge := GestureBase.SOURCE_RECT
			var at := Vector2(_random.randf_range(edge.position.x, edge.end.x), edge.end.y + 45)
			await _stroke(finger, [at, at + _shaky(50)], 12.0)
		"drag_into":
			for i: int in (_now.get("_waiting") as Array).duplicate():
				var home := (_now.get("_homes") as PackedVector2Array)[i]
				# Lost on the way first, then dropped at the edge of the pot.
				await _stroke(finger, [home + _shaky(60), Vector2(480, 1100)])
				await _frames(25)
				await _stroke(finger, [home + _shaky(60), Vector2(620, 700) + _shaky(60)])
		"spread":
			# Fast and wavy, with gaps between the lines.
			for y: float in [470, 610, 750, 890, 990, 540, 680, 820]:
				await _stroke(finger, [Vector2(640, y) + _shaky(40), Vector2(1050, y) + _shaky(50), Vector2(1470, y) + _shaky(40)], 170.0)
		"cut_swipe":
			for i in 3:
				var x := _random.randf_range(700, 1400)
				await _stroke(finger, [Vector2(x, 560) + _shaky(40), Vector2(x + 130, 800) + _shaky(40)], 90.0)
		"peel":
			for i in 3:
				var y := _random.randf_range(600, 820)
				await _stroke(finger, [Vector2(700, y) + _shaky(40), Vector2(1000, y + 60) + _shaky(50), Vector2(1250, y) + _shaky(40)], 90.0)
		"grate":
			for i in 14:
				await _stroke(finger, [Vector2(730, 620) + _shaky(120), Vector2(730, 820) + _shaky(120)], 60.0)
		"pour":
			for i in 3:
				await _hold_jug(finger, _source + Vector2(200, 180), _food + _shaky(150), 50)
				await _frames(20)
		"stir":
			for i in 8:
				await _stroke(finger, [_food + _shaky(280), _food + _shaky(280), _food + _shaky(280)], 80.0)
		"sprinkle":
			for i in 3:
				var points: PackedVector2Array = [_source + Vector2(150, 200) + _shaky(40)]
				for k in 5:
					points.append(_food + _shaky(200))
				await _stroke(finger, points, 60.0)
		"crack":
			await _crack_eggs(finger, [Vector2(150, 0), Vector2(-60, 200), Vector2(180, -160)])
		"separate":
			await _separate_eggs(finger, Vector2(60, 130))
		"flip":
			for i in 2:
				await _stroke(finger, [_food + _shaky(60), _food + Vector2(60, 120), _food + Vector2(230, -130) + _shaky(40)], 60.0)
				await _frames(70)
		"roll":
			for i in 5:
				await _stroke(finger, [_food - Vector2(200, 0) + _shaky(80), _food + Vector2(150, 0) + _shaky(80)], 70.0)
		"shape":
			for i in (_now.get("_lumps") as Array).size():
				for k in 3:
					var lump := _now.call("_centre", i) as Vector2
					await _stroke(finger, [lump + _shaky(110), lump + _shaky(110), lump + _shaky(110), lump + _shaky(110)], 50.0)
		"whisk":
			for i in 10:
				await _stroke(finger, [_food + _shaky(280), _food + _shaky(280), _food + _shaky(280), _food + _shaky(280)], 80.0)
		"tear":
			for i in 5:
				await _stroke(finger, [_food + _shaky(150), _food + _shaky(280), _food + _shaky(280)], 70.0)
		"shake":
			for i in 5:
				await _stroke(finger, [_food + _shaky(150), _food + Vector2(330, 60) + _shaky(60), _food - Vector2(330, 60) + _shaky(60)], 90.0)
		"pound":
			for i in 5:
				await _tap(finger, _food + _shaky(300))
		"coat":
			for i in 3:
				# Puts it down between the plates.
				var plate := _now.call("_plate_centre", i) as Vector2
				var from := _now.call("_food_centre") as Vector2
				await _stroke(finger, [from + _shaky(90), plate + _shaky(100), plate + _shaky(100), plate + _shaky(100), plate + _shaky(100)], 60.0)
		"wrap":
			# Lets go before the middle.
			for i in 5:
				await _stroke(finger, [_flap(i, 300) + _shaky(50), _flap(i, 90) + _shaky(40)], 60.0)
				await _frames(15)
		"knead":
			for i in 8:
				await _stroke(finger, [_food + _shaky(280), _food + _shaky(280), _food + _shaky(280)], 80.0)
		"bend":
			for i in (_now.get("_bent") as PackedFloat32Array).size():
				var end := _now.call("_end", i) as Vector2
				await _stroke(finger, [end + _shaky(50), end + Vector2(0, 130) + _shaky(50)], 60.0)
		"stretch":
			for i in 6:
				var out := Vector2(300 if i % 2 == 0 else -300, 200 if i % 3 == 0 else -200)
				await _stroke(finger, [_food + _shaky(100), _food + out + _shaky(60)], 80.0)
		"bake":
			# Lost on the way first, then dropped at the edge of the oven.
			await _stroke(finger, [_source + _shaky(150), Vector2(300, 1150)])
			await _frames(25)
			await _stroke(finger, [_source + _shaky(150), Vector2(540, 700) + _shaky(50)])
		"braid":
			# Every strand in two short, crooked pulls, once grabbed far from its end.
			for i in 6:
				for grab: float in [-300.0, 0.0]:
					var end := _now.call("_end") as Vector2
					var side := signf(end.y - _food.y)
					await _stroke(finger, [end + Vector2(grab, 0) + _shaky(45), end + Vector2(grab - 80, -side * 150) + _shaky(30)], 60.0)


## Nothing here may count as progress.
func _do_wrong(finger: int) -> void:
	var beside := Vector2(1780, 1000)
	await _tap(finger, beside)
	await _stroke(finger, [beside, Vector2(1880, 1150), beside])
	# The banner belongs to the buttons.
	await _stroke(finger, [Vector2(900, 60), Vector2(900, 180)])
	match _now.step.gesture:
		"tap_place":
			await _stroke(finger, [Vector2(1780, 900), _food])
		"drag_into":
			await _tap(finger, _food)
			await _stroke(finger, [_food, _source])
			await _tap(finger, (_now.get("_homes") as PackedVector2Array)[0])
		"spread":
			await _stroke(finger, [Vector2(1720, 300), Vector2(1720, 1150)])
		"cut_swipe":
			await _stroke(finger, [Vector2(600, 700), Vector2(1520, 700)])
			await _tap(finger, _food)
		"peel":
			await _stroke(finger, [Vector2(1000, 480), Vector2(1000, 950)])
			await _tap(finger, _food)
		"grate":
			await _stroke(finger, _back_and_forth(Vector2(1310, 500), Vector2(1310, 950), 4))
			await _stroke(finger, [Vector2(600, 700), Vector2(860, 700)])
		"pour":
			await _hold_jug(finger, _food, _food, 60)
			await _tap(finger, _source)
			# Around the food, because over the food it rightly pours.
			await _stroke(finger, [_source, Vector2(239, 1140), Vector2(1750, 1140), Vector2(1750, 900), Vector2(1750, 1140)])
		"stir", "whisk", "shake", "tear":
			await _tap(finger, _food)
			await _stroke(finger, _circles(Vector2(190, 1040), 90, 3))
		"sprinkle":
			await _stroke(finger, [_food, _food + Vector2(200, 100)])
			await _stroke(finger, [_source, Vector2(300, 1120)])
		"crack":
			await _tap(finger, Vector2(1800, 700))
		"separate":
			await _tap(finger, Vector2(1800, 700))
			await _stroke(finger, [Vector2(1780, 900), Vector2(1880, 500)])
		"flip":
			await _stroke(finger, [_food - Vector2(0, 150), _food + Vector2(0, 200)])
			await _stroke(finger, [_food - Vector2(250, 0), _food + Vector2(250, 0)])
		"roll":
			await _stroke(finger, [_food + Vector2(300, 0), _food - Vector2(300, 0)])
			await _stroke(finger, [_food - Vector2(0, 200), _food + Vector2(0, 200)])
		"shape":
			await _tap(finger, _now.call("_centre", 0) as Vector2)
			await _stroke(finger, [Vector2(150, 400), Vector2(150, 1100)])
		"pound":
			await _tap(finger, Vector2(250, 1100))
		"coat":
			# Straight to the last plate.
			var last := _now.call("_plate_centre", 2) as Vector2
			await _stroke(finger, [_now.call("_food_centre") as Vector2, Vector2(239, 1130), Vector2(1450, 1130), last, last + Vector2(80, 0), last - Vector2(60, 0)])
			await _stroke(finger, [last, Vector2(1450, 1130), Vector2(239, 1130), _source])
		"wrap":
			await _tap(finger, _food)
			await _stroke(finger, [_food, _food + Vector2(300, 0)])
			# A tiny pull: the dough falls open again.
			await _stroke(finger, [_flap(0, 290), _flap(0, 260)])
		"knead":
			await _stroke(finger, _circles(Vector2(190, 1040), 90, 3))
		"bend":
			var end := _now.call("_end", 0) as Vector2
			await _tap(finger, end)
			await _stroke(finger, [end, end - Vector2(0, 150)])
		"stretch":
			await _tap(finger, _food)
			await _stroke(finger, [_food + Vector2(350, 200), _food])
		"bake":
			await _tap(finger, _source)
			await _stroke(finger, [_food, _source])
			await _stroke(finger, [_source, Vector2(300, 1150)])
		"braid":
			var end := _now.call("_end") as Vector2
			await _stroke(finger, [end, end + Vector2(0, signf(end.y - _food.y) * 120)])
			await _stroke(finger, [Vector2(150, 400), Vector2(150, 1100)])
			await _tap(finger, _food)


## A point on the way from the middle of the dough over one of its flaps.
func _flap(index: int, distance: float) -> Vector2:
	return _food + Vector2.from_angle(_now.call("_angle", index) as float) * distance


func _shaky(distance: float) -> Vector2:
	return Vector2(_random.randf_range(-distance, distance), _random.randf_range(-distance, distance))


func _zigzag(left: float, right: float, rows: PackedFloat32Array) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i in rows.size():
		points.append(Vector2(left if i % 2 == 0 else right, rows[i]))
		points.append(Vector2(right if i % 2 == 0 else left, rows[i]))
	return points


func _back_and_forth(from: Vector2, to: Vector2, times: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i in times:
		points.append(from if i % 2 == 0 else to)
	return points


func _circles(centre: Vector2, radius: float, rounds: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i in rounds * 16 + 1:
		points.append(centre + Vector2.from_angle(TAU * i / 16.0 - PI / 2.0) * radius)
	return points


func _hold_jug(finger: int, from: Vector2, to: Vector2, frames: int) -> void:
	_finger_down(finger, from)
	await _frame()
	for i in range(1, 16):
		_drag(finger, _origin + from.lerp(to, i / 15.0))
		await _frame()
	for i in frames:
		if not _now.is_running:
			break
		await _frame()
	_finger_up(finger, to)


func _crack_eggs(finger: int, offsets: PackedVector2Array) -> void:
	for i in 3 * (_now.get("_eggs") as Array).size():
		await _tap(finger, _source + offsets[i % offsets.size()])
		for k in 120:
			if not _now.is_running or not (_now.get("_is_opening") as bool):
				break
			await _frame()


func _separate_eggs(finger: int, offset: Vector2) -> void:
	for i in (_now.get("_eggs") as Array).size():
		for k in 3:
			await _tap(finger, _source + offset)
		await _until_egg_ready()
		for k in 3:
			var way := Vector2(100 if k % 2 == 0 else -100, offset.y / 2.0)
			await _stroke(finger, [_source + offset - way, _source + offset + way])
			await _until_egg_ready()


func _until_egg_ready() -> void:
	for k in 200:
		if not _now.is_running or not (_now.get("_is_opening") as bool):
			return
		await _frame()


# --- Buttons with a palm on the screen ---

func _test_buttons_with_palm() -> void:
	for palm_first: bool in [false, true]:
		var how := "palm on the table picture" if palm_first else "no palm"
		await _start_game()
		if palm_first:
			for i in 3:
				_finger_down(PALM_FINGERS[i], Vector2(1000, 1050) + PALM_SHAPE[i])
		await _touch_button(_game.get("current").get_node("%Cookbook") as Button)
		_check(_game.get("current_name") == &"cookbook", "%s: the cookbook button reacts" % how)
		await _touch_button(_game.get("current").get_node("%Home") as Button)
		_check(_game.get("current_name") == &"kitchen", "%s: the house button reacts" % how)
		await _touch_button(_find_button(RecipeCatalog.load_all()[0].title))
		_check(_game.get("current_name") == &"cooking", "%s: a dish reacts" % how)
		for i in 3:
			_finger_up(PALM_FINGERS[i], Vector2(1000, 1050) + PALM_SHAPE[i])
		_game.queue_free()
		await get_tree().process_frame


func _touch_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	_touch(1, at, true)
	await _wait(0.1)
	_touch(1, at, false)
	await _wait(1.2)


# --- Quitting halfway ---

func _start_game() -> void:
	_game = GAME.instantiate() as Control
	add_child(_game)
	await _wait(0.6)
	_origin = (_game.get("current").get_node("%Stage") as Control).global_position


func _start_dish(recipe: Recipe) -> void:
	await _click_dish(recipe)
	await _wait_for_screen(&"cooking")
	await _wait_for_step(0)
	_check(_step() == 0 and is_zero_approx(_gesture().get("_value") as float), "%s: starts from the beginning" % recipe.id)


func _play_dish(recipe: Recipe) -> void:
	_open_dish(recipe)
	await _start_game()
	await _start_dish(recipe)
	for i in recipe.steps.size():
		await _wait_for_step(i)
		await _play_step(recipe.steps[i], i)
	await _wait_for_screen(&"finish")
	_game.queue_free()
	await get_tree().process_frame


func _check_kitchen(recipe: Recipe, how: String) -> void:
	await _wait_for_screen(&"kitchen")
	await _wait(1.5)
	_check(_game.get("current_name") == &"kitchen", "%s, %s: stays in the kitchen" % [recipe.id, how])
	_check(_game.get_node("%Holder").get_child_count() == 1, "%s, %s: the old screen is gone" % [recipe.id, how])
	_check(not SaveGame.has_sticker(recipe.id), "%s, %s: no sticker for half a dish" % [recipe.id, how])


## Leaves after every step in another way, starts again, and cooks it to the end.
func _test_quitting(recipe: Recipe) -> void:
	_open_dish(recipe)
	await _start_game()
	var home := func() -> Button: return _game.get("current").get_node("%Home") as Button
	for stop in recipe.steps.size():
		await _start_dish(recipe)
		for i in stop:
			await _wait_for_step(i)
			await _play_step(recipe.steps[i], i)
		await _wait_for_step(stop)
		match stop % 3:
			0:
				# In the middle of the gesture, with the finger still on the screen.
				await _mouse_down(_source)
				await _path_free([_food])
				_game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
				await _check_kitchen(recipe, "back key in step %d" % (stop + 1))
				await _mouse_up()
			1:
				await _click_button(home.call() as Button)
				await _check_kitchen(recipe, "house in step %d" % (stop + 1))
			2:
				# The step is just finished and the next one is about to come.
				await _play_step(recipe.steps[stop], stop)
				await _wait(0.5)
				_game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
				_game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
				await _check_kitchen(recipe, "back key twice after step %d" % (stop + 1))
	await _start_dish(recipe)
	for i in recipe.steps.size():
		await _wait_for_step(i)
		# The tablet is switched off and on again.
		_game.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
		_game.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
		await _play_step(recipe.steps[i], i)
	await _wait_for_screen(&"finish")
	# Leaves while Poldi is still eating: the sticker is saved.
	await _click_button(home.call() as Button)
	await _wait_for_screen(&"kitchen")
	SaveGame.load_progress()
	_check(SaveGame.has_sticker(recipe.id), "%s: sticker after leaving Poldi early" % recipe.id)
	await _start_dish(recipe)
	_game.queue_free()
	await get_tree().process_frame

	# The whole app is killed in the middle of the second step.
	var child_save := "user://test_abbruch_%s.json" % recipe.id
	var output: Array = []
	var arguments: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"),
			"res://tests/more_tests.tscn", "--", "--part=killed_child:" + recipe.id]
	var code := OS.execute(OS.get_executable_path(), arguments, output, true)
	_check(code != 0 and "\n".join(output).contains("KILLED NOW"), "%s: the app was killed (%d)" % [recipe.id, code])
	SaveGame.path = child_save
	SaveGame.load_progress()
	_check(SaveGame.has_sticker("frueher"), "%s: earlier stickers survive a killed app" % recipe.id)
	_check(not SaveGame.has_sticker(recipe.id), "%s: a killed app gives no sticker" % recipe.id)
	DirAccess.remove_absolute(child_save)
	SaveGame.path = _save_path


func _play_until_killed(recipe: Recipe) -> void:
	SaveGame.path = "user://test_abbruch_%s.json" % recipe.id
	SaveGame.add_sticker("frueher")
	_open_dish(recipe)
	await _start_game()
	await _start_dish(recipe)
	await _play_step(recipe.steps[0], 0)
	await _wait_for_step(1)
	await _mouse_down(_source)
	print("KILLED NOW")
	OS.kill(OS.get_process_id())


# --- Layout ---

func _test_layout() -> void:
	_part = "layout"
	for recipe in RecipeCatalog.load_all():
		for i in recipe.steps.size():
			await _open_recipe(recipe, i)
			_game = _cooking
			await _wait(0.5)
			var name_of := "%s step %d (%s)" % [recipe.id, i + 1, recipe.steps[i].gesture]
			_check_targets(name_of)
			_check_labels(name_of)
			_check_pictures(name_of)
			await _shot_as("%s_%d_%s" % [recipe.id, i + 1, recipe.steps[i].gesture])
			await _close_step()
	await _start_game()
	for state: String in ["kitchen", "cookbook_empty", "kitchen_half", "cookbook_half", "kitchen_full", "cookbook_full"]:
		if state == "kitchen_half":
			_open_dish(RecipeCatalog.load_all()[5])
		elif state == "kitchen_full":
			for recipe in RecipeCatalog.load_all():
				SaveGame.add_sticker(recipe.id)
		_game.call("show_screen", &"kitchen" if state.begins_with("kitchen") else &"cookbook")
		await _wait(1.0)
		await _check_pages(state)
	for recipe in RecipeCatalog.load_all():
		for screen: StringName in [&"finish", &"recipe_card"]:
			_game.call("show_screen", screen, recipe)
			await _wait(1.0)
			await _check_pages("%s_%s" % [recipe.id, screen])
	_game.queue_free()


## Kitchen, cookbook and recipe card can have several pages.
func _check_pages(name_of: String) -> void:
	var screen := _game.get("current") as Control
	var back := screen.get_node_or_null("%Back") as Button
	var forward := screen.get_node_or_null("%Forward") as Button
	while back != null and back.visible:
		back.pressed.emit()
	for page in 5:
		await _wait(0.2)
		var page_name := "%s_%d" % [name_of, page + 1]
		_check_targets(page_name)
		_check_labels(page_name)
		await _shot_as("bild_" + page_name)
		if forward == null or not forward.visible:
			return
		forward.pressed.emit()
	_check(false, name_of + ": the pages end")


func _shot_as(shot_name: String) -> void:
	if _shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.get_size() == Vector2i(1920, 1200), "picture has 1920x1200: " + shot_name)
	image.save_png(_shots.path_join(shot_name + ".png"))


## Where something is on the stage of 1920x1200.
func _place_of(node: Control) -> Rect2:
	var rect := node.get_global_rect()
	rect.position -= _origin
	return rect


func _check_targets(name_of: String) -> void:
	var buttons := _buttons()
	_check(not buttons.is_empty(), name_of + ": has buttons")
	for button in buttons:
		_check(minf(button.size.x, button.size.y) >= SMALLEST_TARGET,
				"%s: %s is at least %d px (%d x %d)" % [name_of, button.name, SMALLEST_TARGET, button.size.x, button.size.y])
		var in_scroll := button.get_parent().get_parent() is ScrollContainer
		if not in_scroll:
			_check(STAGE.encloses(_place_of(button)), "%s: %s is on the screen" % [name_of, button.name])
		for node in _game.find_children("*", "Panel", true, false):
			var panel := node as Panel
			if panel.is_visible_in_tree() and not in_scroll and not panel.is_ancestor_of(button):
				_check(not _place_of(button).grow(-1).intersects(_place_of(panel).grow(-1)),
						"%s: %s and the box %s do not overlap" % [name_of, button.name, panel.name])
		for other in buttons:
			var both_scroll := in_scroll or other.get_parent().get_parent() is ScrollContainer
			if other.get_instance_id() > button.get_instance_id() and not both_scroll:
				_check(not _place_of(button).grow(-1).intersects(_place_of(other).grow(-1)),
						"%s: %s and %s do not overlap" % [name_of, button.name, other.name])


func _check_labels(name_of: String) -> void:
	for node in _game.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() or label.text.is_empty():
			continue
		_check(label.get_line_count() == label.get_visible_line_count(), "%s: all lines are visible: %s" % [name_of, label.text])
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		var widest := 0.0
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			for line in label.text.split("\n"):
				widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		else:
			for word in label.text.split(" "):
				widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		_check(widest <= label.size.x + 1.0, "%s: text is not cut off: %s (%d of %d px)" % [name_of, label.text, widest, label.size.x])


## Nothing of the food or the tools may lie under a button or leave the screen.
func _check_pictures(name_of: String) -> void:
	for child in _now.get_children():
		var node := child as Control
		if node == null or not node.visible or node is HintHand or node.size.x < 2.0:
			continue
		var place := _drawn_part(node)
		if not STAGE.grow(1).encloses(place):
			_note("%s: a picture leaves the screen: %s" % [name_of, place])
		for button in _buttons():
			var shared := place.intersection(_place_of(button))
			if shared.get_area() > 400.0:
				_note("%s: a picture and the button %s share %d x %d px" % [name_of, button.name, shared.size.x, shared.size.y])


## The part of a picture that is not transparent.
func _drawn_part(node: Control) -> Rect2:
	var place := _place_of(node)
	var picture := node as TextureRect
	if picture == null or picture.texture == null:
		return place
	var picture_size := picture.texture.get_size()
	var fitted := picture_size * minf(place.size.x / picture_size.x, place.size.y / picture_size.y)
	var used := Rect2(Art.pixels(picture.texture, Vector2i(100, 100)).get_used_rect())
	return Rect2(place.get_center() - fitted / 2.0 + used.position / 100.0 * fitted, used.size / 100.0 * fitted)
