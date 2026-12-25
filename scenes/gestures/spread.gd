extends GestureBase
## Spread: the finger paints the ingredient onto the food. Any number of fingers may help.

const SOUND_DISTANCE := 130.0

## Part of the area that has to be covered. The rest fills in by itself.
@export_range(0.1, 1.0) var needed_coverage := 0.8
@export var brush_radius := 80.0

var _food: FoodStack
var _mask: PaintMask
var _travelled := 0.0


func _build() -> void:
	_food = _add_food(step.base_images, FOOD_RECT)
	var layer := _food.add_picture(step.ingredient_image)
	var index := step.base_images.size()
	_mask = PaintMask.new([_food.layer_pixels(0), _food.layer_pixels(index)])
	(layer.material as ShaderMaterial).set_shader_parameter("paint", _mask.texture)
	_add_tool(Vector2(190, 500), Vector2(0.5, 0.12))


func _touch_down(_finger: int, at: Vector2) -> void:
	Sfx.play("streichen", 0.1)
	_paint(at, at)


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	_travelled += from.distance_to(to)
	if _travelled > SOUND_DISTANCE:
		_travelled = 0.0
		Sfx.play("streichen", 0.15)
	_paint(from, to)


func _paint(from: Vector2, to: Vector2) -> void:
	_move_tool(to)
	var radius := brush_radius / _food.food_rect().size.y
	_mask.stroke(_food.to_uv(from - _food.position), _food.to_uv(to - _food.position), radius)
	var covered := _mask.coverage()
	_set_progress(covered / needed_coverage * 0.999)
	if covered >= needed_coverage:
		_finish()


func _process(delta: float) -> void:
	super(delta)
	if _mask != null:
		_mask.update_texture()


func _hint_points() -> PackedVector2Array:
	var area := FOOD_RECT.grow_individual(-190, -200, -190, -190)
	var points: PackedVector2Array = []
	for i in 4:
		var y := area.position.y + area.size.y * i / 3.0
		points.append(Vector2(area.position.x if i % 2 == 0 else area.end.x, y))
	return points


func _play_finish() -> void:
	var full := _food.add_picture(step.ingredient_image)
	full.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(full, "modulate:a", 1.0, 0.4)
	await tween.finished
