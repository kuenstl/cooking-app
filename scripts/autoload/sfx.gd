extends Node
## Plays short sounds from res://audio/sfx/ by name. Missing files are simply silent.

const FOLDER := "res://audio/sfx/"
const EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3"]
const PLAYERS := 8

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams: Dictionary[String, AudioStream] = {}


func _ready() -> void:
	for i in PLAYERS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound: String, pitch_variation := 0.0) -> void:
	if not _streams.has(sound):
		_streams[sound] = _find(sound)
	if _streams[sound] == null:
		return
	var player := _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = _streams[sound]
	player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.play()


func _find(sound: String) -> AudioStream:
	for extension in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, sound, extension]
		if ResourceLoader.exists(path):
			return ResourceLoader.load(path) as AudioStream
	push_warning("Geräusch fehlt: " + FOLDER + sound)
	return null
