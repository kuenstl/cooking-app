extends Node
## Reads texts aloud: own voice file first, then German text-to-speech, otherwise silence.

enum Source { NONE, FILE, TTS }

const FOLDER := "res://audio/voice/"
const EXTENSIONS: PackedStringArray = ["ogg", "mp3", "wav"]
## The speech engine of the tablet starts in the background, so it may need a few tries.
const LOOKUP_ATTEMPTS := 5
const LOOKUP_PAUSE := 1.5

## How the last text was read. Used by the tests.
var last_source := Source.NONE

var _player: AudioStreamPlayer
var _retry: Timer
var _tts_voice := ""
var _attempts_left := LOOKUP_ATTEMPTS
var _waiting_text := ""
## Asking for voices blocks while the speech engine is not answering. In a thread the game just goes on.
var _lookup: Thread


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_retry = Timer.new()
	_retry.one_shot = true
	_retry.timeout.connect(_look_for_voice)
	add_child(_retry)
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		_retry.start(0.7)
	else:
		_attempts_left = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		stop()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _retry != null and _tts_voice.is_empty() and _lookup == null:
		# Perhaps a German voice was installed in the meantime.
		if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
			_attempts_left = LOOKUP_ATTEMPTS
			_retry.start(LOOKUP_PAUSE)


## Reads a text aloud and stops whatever was being read.
func say(text: String, file_name := "") -> void:
	stop()
	last_source = Source.NONE
	var stream := _find_file(file_name)
	if stream != null:
		_player.stream = stream
		_player.play()
		last_source = Source.FILE
	elif not _tts_voice.is_empty():
		_speak(text)
	elif _attempts_left > 0:
		_waiting_text = text


func say_phrase(key: String) -> void:
	say(Phrases.text(key), key)


func stop() -> void:
	_waiting_text = ""
	_player.stop()
	if not _tts_voice.is_empty():
		DisplayServer.tts_stop()


func _speak(text: String) -> void:
	if text.is_empty():
		return
	DisplayServer.tts_speak(text, _tts_voice, 100, 1.0, 0.9)
	last_source = Source.TTS


func _find_file(file_name: String) -> AudioStream:
	if file_name.is_empty():
		return null
	for extension in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, file_name, extension]
		if ResourceLoader.exists(path):
			return ResourceLoader.load(path) as AudioStream
	return null


func _look_for_voice() -> void:
	if _lookup != null:
		return
	_attempts_left -= 1
	_lookup = Thread.new()
	_lookup.start(func() -> void: _use_voices.call_deferred(DisplayServer.tts_get_voices()))


func _use_voices(voices: Array[Dictionary]) -> void:
	_lookup.wait_to_finish()
	_lookup = null
	_tts_voice = pick_german_voice(voices)
	if not _tts_voice.is_empty():
		if not _waiting_text.is_empty():
			_speak(_waiting_text)
			_waiting_text = ""
	elif voices.is_empty() and _attempts_left > 0:
		_retry.start(LOOKUP_PAUSE)
	else:
		# No German voice. An English voice reading German would only confuse her.
		_attempts_left = 0
		_waiting_text = ""


## Prefers Austrian German, then any German voice. Voices that need the internet are skipped.
static func pick_german_voice(voices: Array[Dictionary]) -> String:
	var german := ""
	for voice in voices:
		var language := str(voice.get("language", "")).to_lower().replace("-", "_")
		var voice_id := str(voice.get("id", ""))
		if voice_id.is_empty() or voice_id.to_lower().contains("network"):
			continue
		if language.begins_with("de_at") or language.begins_with("deu_aut"):
			return voice_id
		if german.is_empty() and (language == "de" or language.begins_with("de_") or language.begins_with("deu")):
			german = voice_id
	return german
