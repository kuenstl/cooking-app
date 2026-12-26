extends Screen
## Poldi the bear eats the dish, then the sticker flies in.

const BITES: PackedVector3Array = [Vector3(0.3, 0.08, 0.34), Vector3(0.7, 0.06, 0.36), Vector3(0.5, 0.42, 0.36)]

## A new sticker opens the next dish, if there is one left.
var _opens_dish := false

@onready var _bear: TextureRect = %Baer
@onready var _dish: FoodStack = %Dish
@onready var _sticker: TextureRect = %Sticker
@onready var _next: BigButton = %Next
@onready var _text: Label = %FinishText


func _ready() -> void:
	# Saved first: the sticker is hers even if she leaves early.
	var dishes := RecipeCatalog.load_all()
	var open_before := RecipeCatalog.open_dishes(dishes).size()
	SaveGame.add_sticker(recipe.id)
	_opens_dish = RecipeCatalog.open_dishes(dishes).size() > open_before
	%Home.pressed.connect(go.bind(&"kitchen"))
	%Speaker.pressed.connect(func() -> void: Voice.say(recipe.finish_text, recipe.finish_voice))
	_next.pressed.connect(go.bind(&"recipe_card", recipe))
	_dish.set_pictures(recipe.dish_images)
	_dish.first_bite_layer = 1 if recipe.in_bowl else 0
	_sticker.texture = Art.texture(recipe.sticker_image)
	_text.text = recipe.finish_text
	Voice.say(recipe.finish_text, recipe.finish_voice)
	_play()


func _play() -> void:
	# A tween of this screen stops by itself when the screen is closed.
	var rest := _dish.position
	var mouth := rest - Vector2(0, 110)
	var tween := create_tween()
	tween.tween_interval(1.0)
	for i in BITES.size():
		tween.tween_callback(_show_bear.bind("baer_offen"))
		tween.tween_property(_dish, "position", mouth, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_callback(_take_bite.bind(i))
		tween.tween_interval(0.15)
		tween.tween_property(_dish, "position", rest, 0.3)
		tween.tween_interval(0.55)
	# The last piece disappears in one go.
	_dish.pivot_offset = Vector2(_dish.size.x / 2.0, 0.0)
	tween.tween_callback(_show_bear.bind("baer_offen"))
	tween.tween_property(_dish, "position", mouth, 0.3)
	if recipe.in_bowl:
		tween.tween_interval(0.25)
		for layer in _dish.layers_from(1):
			tween.parallel().tween_property(layer, "modulate:a", 0.0, 0.25)
	else:
		tween.tween_property(_dish, "scale", Vector2.ZERO, 0.25)
	tween.tween_callback(_show_bear.bind("baer_kaut"))
	tween.tween_callback(Sfx.play.bind("mampfen_%d" % (BITES.size() + 1)))
	tween.tween_property(_dish, "position", rest, 0.3)
	tween.tween_interval(0.4)
	tween.tween_callback(_show_bear.bind("baer_froh"))
	tween.tween_callback(_hop)
	tween.tween_interval(0.9)
	tween.tween_callback(_show_sticker)


func _show_bear(picture: String) -> void:
	_bear.texture = Art.texture(picture)


func _take_bite(index: int) -> void:
	var bite := BITES[index]
	_show_bear("baer_kaut")
	_dish.bite(Vector2(bite.x, bite.y), bite.z)
	# Every bite sounds different.
	Sfx.play("mampfen_%d" % (index + 1))


func _hop() -> void:
	var ground := _bear.position.y
	var tween := create_tween()
	for height: float in [50.0, 30.0]:
		tween.tween_property(_bear, "position:y", ground - height, 0.16).set_ease(Tween.EASE_OUT)
		tween.tween_property(_bear, "position:y", ground, 0.16).set_ease(Tween.EASE_IN)


func _show_sticker() -> void:
	Sfx.play("pickerl")
	var phrase := "pickerl_und_rezept" if _opens_dish else "pickerl_bekommen"
	_text.text = Phrases.text(phrase)
	Voice.say_phrase(phrase)
	_sticker.visible = true
	_sticker.pivot_offset = _sticker.size / 2.0
	_sticker.scale = Vector2(2.2, 2.2)
	_sticker.rotation = -0.6
	_sticker.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_sticker, "modulate:a", 1.0, 0.2)
	tween.tween_property(_sticker, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sticker, "rotation", 0.1, 0.45)
	Sparkles.burst(%Stage, _sticker.position + _sticker.size / 2.0, 14, 400.0)
	tween.chain().tween_callback(_show_next)


func _show_next() -> void:
	_next.visible = true
	_next.pulse()
