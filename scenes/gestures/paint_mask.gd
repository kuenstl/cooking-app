class_name PaintMask
extends RefCounted
## A small black and white picture that remembers where was painted, and how much of the wanted area is covered.

var size: Vector2i
var texture: ImageTexture

var _paint: PackedByteArray = []
var _wanted: PackedByteArray = []
var _wanted_count := 0
var _covered_count := 0
var _changed := false


## Only pixels that are visible in all given pictures count. All pictures need the same size.
func _init(pictures: Array[Image]) -> void:
	size = pictures[0].get_size()
	_wanted = _shared_area(pictures)
	_wanted_count = _wanted.count(1)
	if _wanted_count == 0:
		# The layer misses the food completely, for example after a very different drawing: use the food alone.
		_wanted = _shared_area([pictures[0]])
		_wanted_count = _wanted.count(1)
	_paint.resize(size.x * size.y)
	texture = ImageTexture.create_from_image(_image())


func coverage() -> float:
	return float(_covered_count) / _wanted_count if _wanted_count > 0 else 1.0


## Paints a thick line. Positions are 0..1 across the picture, the radius is relative to the height.
func stroke(from: Vector2, to: Vector2, radius: float) -> void:
	var start := from * Vector2(size)
	var end := to * Vector2(size)
	var pixels := maxf(radius * size.y, 1.0)
	var stamps := maxi(1, ceili(start.distance_to(end) / (pixels * 0.4)))
	for i in stamps + 1:
		_stamp(start.lerp(end, float(i) / stamps), pixels)


## Uploads the changes. Call at most once per frame.
func update_texture() -> void:
	if _changed:
		texture.update(_image())
		_changed = false


func _stamp(centre: Vector2, radius: float) -> void:
	_changed = true
	for y in range(maxi(0, ceili(centre.y - radius)), mini(size.y - 1, floori(centre.y + radius)) + 1):
		var half := sqrt(maxf(0.0, radius * radius - (y - centre.y) * (y - centre.y)))
		for x in range(maxi(0, ceili(centre.x - half)), mini(size.x - 1, floori(centre.x + half)) + 1):
			var index := y * size.x + x
			if _paint[index] == 0:
				_paint[index] = 255
				_covered_count += _wanted[index]


func _shared_area(pictures: Array[Image]) -> PackedByteArray:
	var area: PackedByteArray = []
	area.resize(size.x * size.y)
	area.fill(1)
	for picture in pictures:
		for y in size.y:
			for x in size.x:
				if picture.get_pixel(x, y).a < 0.5:
					area[y * size.x + x] = 0
	return area


func _image() -> Image:
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, _paint)
