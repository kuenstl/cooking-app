extends Node
## Remembers the earned stickers in user://. A missing or damaged file means a fresh start.

const VERSION := 1

var path := "user://fortschritt.json"
var _stickers: Array[String] = []


func _ready() -> void:
	load_progress()


func has_sticker(recipe_id: String) -> bool:
	return _stickers.has(recipe_id)


func add_sticker(recipe_id: String) -> void:
	if has_sticker(recipe_id):
		return
	_stickers.append(recipe_id)
	_save()


func load_progress() -> void:
	_stickers.clear()
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("Spielstand nicht lesbar, es geht von vorne los.")
		return
	var saved: Variant = (json.data as Dictionary).get("stickers", [])
	if saved is Array:
		for entry: Variant in saved:
			if entry is String and not _stickers.has(entry):
				_stickers.append(entry)


func _save() -> void:
	# Write to a second file first, so that a crash never damages the old progress.
	var temporary := path + ".neu"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("Spielstand konnte nicht gespeichert werden.")
		return
	file.store_string(JSON.stringify({"version": VERSION, "stickers": _stickers}, "\t"))
	file.close()
	DirAccess.rename_absolute(temporary, path)
