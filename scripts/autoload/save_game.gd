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
	var text := JSON.stringify({"version": VERSION, "stickers": _stickers}, "\t")
	_write(temporary, text)
	# On a full tablet the file stays empty or ends too early. Then the old progress has to stay.
	if FileAccess.get_file_as_string(temporary) != text or DirAccess.rename_absolute(temporary, path) != OK:
		push_warning("Spielstand konnte nicht gespeichert werden.")
		DirAccess.remove_absolute(temporary)


## The tests replace this to play a full tablet.
func _write(file_path: String, text: String) -> void:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
