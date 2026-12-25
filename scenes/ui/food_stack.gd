class_name FoodStack
extends Control
## Draws food as layers. The first picture sets shape and proportions, all others are clipped to it.
## Works with any picture size: the food is fitted into this control.

const SHADER := preload("res://scenes/ui/food.gdshader")
const MAX_BITES := 4
const PIXELS_HEIGHT := 128

@export var pictures: PackedStringArray

var _layers: Array[TextureRect] = []
var _shape: Image
var _bites: PackedVector3Array = []

## Layers below this one are never bitten, for example a bowl.
var first_bite_layer := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit_layers)


func _ready() -> void:
	if not pictures.is_empty() and _layers.is_empty():
		set_pictures(pictures)


func set_pictures(names: PackedStringArray) -> void:
	for layer in _layers:
		layer.queue_free()
	_layers.clear()
	_shape = null
	_bites.clear()
	for picture in names:
		add_picture(picture)


## Adds a layer on top. "paint" is an optional mask texture: only its bright parts are visible.
func add_picture(picture: String, paint: Texture2D = null) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = Art.texture(picture)
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHADER
	if not _layers.is_empty():
		shader_material.set_shader_parameter("shape", _layers[0].texture)
	if paint != null:
		shader_material.set_shader_parameter("paint", paint)
	layer.material = shader_material
	add_child(layer)
	_layers.append(layer)
	_fit_layers()
	return layer


## All layers from the given one upwards.
func layers_from(first: int) -> Array[TextureRect]:
	return _layers.slice(first)


## The area the food really covers inside this control.
func food_rect() -> Rect2:
	if _layers.is_empty():
		return Rect2(Vector2.ZERO, size)
	var picture_size := _layers[0].texture.get_size()
	var factor := minf(size.x / picture_size.x, size.y / picture_size.y)
	var fitted := picture_size * factor
	return Rect2((size - fitted) / 2.0, fitted)


## Position as 0..1 across the food.
func to_uv(local_position: Vector2) -> Vector2:
	var rect := food_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return Vector2(-1, -1)
	return (local_position - rect.position) / rect.size


func is_on_food(local_position: Vector2) -> bool:
	var uv := to_uv(local_position)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return false
	if _shape == null:
		_shape = layer_pixels(0)
	return _shape.get_pixelv(Vector2i(uv * Vector2(_shape.get_size()))).a > 0.4


## Low-resolution pixels of one layer. All layers get the same size, because they lie exactly on each other.
func layer_pixels(index: int) -> Image:
	var picture_size := _layers[0].texture.get_size()
	var width := clampi(roundi(PIXELS_HEIGHT * picture_size.x / picture_size.y), 16, 512)
	return Art.pixels(_layers[index].texture, Vector2i(width, PIXELS_HEIGHT))


## Takes a round bite. Centre is 0..1 across the food, radius is relative to the height.
func bite(centre: Vector2, radius: float) -> void:
	if _bites.size() >= MAX_BITES:
		return
	_bites.append(Vector3(centre.x, centre.y, radius))
	var filled := _bites.duplicate()
	filled.resize(MAX_BITES)
	for layer in _layers.slice(first_bite_layer):
		var shader_material := layer.material as ShaderMaterial
		shader_material.set_shader_parameter("bites", filled)
		shader_material.set_shader_parameter("bite_count", _bites.size())


func _fit_layers() -> void:
	var rect := food_rect()
	for layer in _layers:
		layer.position = rect.position
		layer.size = rect.size
		(layer.material as ShaderMaterial).set_shader_parameter("aspect", rect.size.x / maxf(rect.size.y, 1.0))
