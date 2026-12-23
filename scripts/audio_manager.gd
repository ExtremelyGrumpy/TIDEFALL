extends Node
## Audio manager — all-new synthesized ocean/abyss sounds, same functional slots
## as the original (weapon fires, reloads, creature voices, foley, music cues).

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
	var dir := DirAccess.open("res://audio")
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".wav"):
			_pending.append("res://audio/" + f)
			ResourceLoader.load_threaded_request("res://audio/" + f)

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
		if stream is AudioStreamWAV:
			var name := path.get_file().get_basename()
			if FileAccess.file_exists(path.get_basename() + ".loop"):
				stream = stream.duplicate()
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = stream.data.size() / 2
			_music[name] = stream
			_sfx[name] = stream
	_pending.clear()

func _load_dir() -> void:
	var dir := DirAccess.open("res://audio")
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".wav"):
			var path := "res://audio/" + f
			var stream: AudioStream = load(path)
			if stream is AudioStreamWAV:
				if FileAccess.file_exists(path.get_basename() + ".loop"):
					stream = stream.duplicate()
					stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
					stream.loop_begin = 0
					var bytes: PackedByteArray = stream.data
					stream.loop_end = bytes.size() / 2  # 16-bit mono samples
				_music[f.get_basename()] = stream
			_sfx[f.get_basename()] = stream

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
