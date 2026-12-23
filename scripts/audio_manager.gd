extends Node
## Audio manager — plays the ORIGINAL All Hallow's Eve sounds (extracted from
## the SWF: 74 mp3s + raw-PCM wavs), semantic names, random variants supported.

var _sfx := {}
var _music := {}
var _music_player: AudioStreamPlayer
var _current_music := ""
var _pending: Array[String] = []
var _loading_started := false

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)

# --- threaded loading (drives the preloader's real percent) ---
func begin_threaded_load() -> void:
	if _loading_started:
		return
	_loading_started = true
	var dir := DirAccess.open("res://original/audio")
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".mp3") or f.ends_with(".wav"):
			_pending.append("res://original/audio/" + f)
			ResourceLoader.load_threaded_request("res://original/audio/" + f)

func load_progress() -> float:
	if _pending.is_empty():
		return 1.0
	var done := 0
	for path in _pending:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			done += 1
	return float(done) / float(_pending.size())

func finish_load() -> void:
	for path in _pending:
		var stream: AudioStream = ResourceLoader.load_threaded_get(path)
		if stream == null:
			continue
		var name := path.get_file().get_basename()
		if name.begins_with("music_"):
			if stream is AudioStreamMP3:
				stream = stream.duplicate()
				stream.loop = true
			_music[name] = stream
		_sfx[name] = stream
	_pending.clear()

func sfx(name: String, vol_db := 0.0, pitch_jitter := 0.0) -> void:
	if Globals.gbl_sound_effects != 1 or not _sfx.has(name):
		return
	var p := AudioStreamPlayer.new()
	p.stream = _sfx[name]
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.bus = "Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

## plays a random variant: sfx_random("voice_0_") -> voice_0_0 .. voice_0_N
func sfx_random(prefix: String, vol_db := 0.0, pitch_jitter := 0.0) -> void:
	var options: Array = []
	for name in _sfx:
		if name.begins_with(prefix):
			options.append(name)
	if options.is_empty():
		return
	options.sort()
	sfx(options[randi() % options.size()], vol_db, pitch_jitter)

func music(name: String) -> void:
	if _current_music == name and _music_player.playing:
		return
	_current_music = name
	_music_player.stop()
	if Globals.gbl_sound_music != 1 or not _music.has(name):
		return
	_music_player.stream = _music[name]
	_music_player.volume_db = -6.0
	_music_player.play()

func stop_music() -> void:
	_current_music = ""
	_music_player.stop()
