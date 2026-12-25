class_name Art
extends RefCounted
## Loads pictures by name. A missing picture gives a grey placeholder instead of an error.

const FOLDER := "res://art/"
const EXTENSIONS: PackedStringArray = ["png", "jpg", "jpeg", "webp", "svg"]

static var _placeholder: Texture2D

static func texture(picture: String) -> Texture2D:
	for extension in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, picture, extension]
		if ResourceLoader.exists(path):
			var found := ResourceLoader.load(path) as Texture2D
			if found != null:
				return found
	push_warning("Bild fehlt: " + FOLDER + picture)
	if _placeholder == null:
		var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.6, 0.6, 0.6))
		_placeholder = ImageTexture.create_from_image(image)
	return _placeholder


## Returns readable pixels scaled to the given size.
static func pixels(source: Texture2D, size: Vector2i) -> Image:
	var image := source.get_image()
	if image == null or image.is_empty():
		image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		return image
	image = image.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	return image
