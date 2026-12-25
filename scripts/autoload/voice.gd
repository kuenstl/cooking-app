extends Node
## Reads texts aloud: own voice file first, then German text-to-speech, otherwise silence.

enum Source { NONE, FILE, TTS }

const EXTENSIONS: PackedStringArray = ["ogg", "mp3", "wav"]
## The speech engine of the tablet starts in the background, so it may need a few tries.
const LOOKUP_ATTEMPTS := 5
const LOOKUP_PAUSE := 1.5

## How the last text was read. Used by the tests.
var last_source := Source.NONE
## The tests look into an empty folder to play without any voice.
var folder := "res://audio/voice/"

var _player: AudioStreamPlayer
var _retry: Timer
var _tts_voice := ""
var _attempts_left := LOOKUP_ATTEMPTS
var _waiting_text := ""
## Every call to the speech engine can block for as long as the engine does not answer. So all of them
## run in this thread: in the worst case the game stays silent, but it never freezes.
var _worker: Thread
var _wake := Semaphore.new()
var _mutex := Mutex.new()
## What the worker does next. Only the newest text counts. Guarded by the mutex.
var _job_look := false
var _job_speak := false
var _job_text := ""
var _job_voice := ""
var _job_quit := false
var _is_busy := false
## The website is built without threads: there a thread never runs, and the speech of a browser does not block.
var _has_threads := OS.has_feature("threads")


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
	elif what == NOTIFICATION_APPLICATION_RESUMED and _retry != null and _tts_voice.is_empty() and _attempts_left == 0:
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
		_order_speech("")


func _speak(text: String) -> void:
	if text.is_empty():
		return
	_order_speech(text)
	last_source = Source.TTS


func _find_file(file_name: String) -> AudioStream:
	if file_name.is_empty():
		return null
	for extension in EXTENSIONS:
		var path := "%s%s.%s" % [folder, file_name, extension]
		if ResourceLoader.exists(path):
			return ResourceLoader.load(path) as AudioStream
	return null


func _look_for_voice() -> void:
	_attempts_left -= 1
	_mutex.lock()
	_job_look = true
	_mutex.unlock()
	_wake_worker()


## An empty text only stops the current one.
func _order_speech(text: String) -> void:
	_mutex.lock()
	_job_speak = true
	_job_text = text
	_job_voice = _tts_voice
	_mutex.unlock()
	_wake_worker()


func _wake_worker() -> void:
	if not _has_threads:
		_do_jobs()
		return
	if _worker == null:
		_worker = Thread.new()
		_worker.start(_work)
	_wake.post()


func _work() -> void:
	_wake.wait()
	while _do_jobs():
		_wake.wait()


## Returns false when it is time to quit.
func _do_jobs() -> bool:
	_mutex.lock()
	var look := _job_look
	var speak := _job_speak
	var text := _job_text
	var voice := _job_voice
	var quit := _job_quit
	_job_look = false
	_job_speak = false
	_is_busy = not quit
	_mutex.unlock()
	if quit:
		return false
	if look:
		_use_voices.call_deferred(DisplayServer.tts_get_voices())
	if speak:
		DisplayServer.tts_stop()
		if not text.is_empty():
			DisplayServer.tts_speak(text, voice, 100, 1.0, 0.9)
	_mutex.lock()
	_is_busy = false
	_mutex.unlock()
	return true


func _exit_tree() -> void:
	if _worker == null:
		return
	_mutex.lock()
	_job_quit = true
	var is_stuck := _is_busy
	_mutex.unlock()
	_wake.post()
	if not is_stuck:
		_worker.wait_to_finish()


func _use_voices(voices: Array[Dictionary]) -> void:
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
