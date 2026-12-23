extends Node2D
## Main state router — mirrors the original timeline flow:
## title_loop -> game_start -> game_loop -> upkeep_loop -> game_over / game_win

enum Screen { TITLE, GAME, UPKEEP, GAME_OVER, WIN }

var current: Node = null

func _ready() -> void:
	randomize()
	Globals.load_options()
	goto_preloader()

func goto_preloader() -> void:
	_clear()
	current = preload("res://scripts/screens/preloader_screen.gd").new()
	current.main = self
	add_child(current)
	if "--smoke" in OS.get_cmdline_user_args():
		var smoke := Node.new()
		smoke.set_script(preload("res://scripts/dev/smoke_test.gd"))
		add_child(smoke)
	if "--bot" in OS.get_cmdline_user_args():
		var bot := Node.new()
		bot.set_script(preload("res://scripts/dev/bot_test.gd"))
		add_child(bot)
	if "--shots" in OS.get_cmdline_user_args():
		var shots := Node.new()
		shots.set_script(preload("res://scripts/dev/screenshot.gd"))
		add_child(shots)

func _clear() -> void:
	if is_instance_valid(current):
		current.queue_free()
	current = null

func goto_title() -> void:
	_clear()
	Globals.gbl_game_mode = "title"
	current = preload("res://scripts/screens/title_screen.gd").new()
	current.main = self
	add_child(current)
	Audio.music("music_title")

func start_new_game() -> void:
	Globals.reset_run()
	Globals.saved_game = 0
	_start_level()

func continue_game() -> void:
	Globals.load_save()
	Globals.saved_game = 1
	Globals.recall_max_scores_reset()
	_start_level()

func _start_level() -> void:
	_clear()
	Globals.level_setup()
	current = preload("res://scripts/screens/game_screen.gd").new()
	current.main = self
	add_child(current)
	Audio.music("music_game")

func goto_upkeep() -> void:
	_clear()
	Globals.gbl_game_mode = "upkeep"
	current = preload("res://scripts/screens/upkeep_screen.gd").new()
	current.main = self
	add_child(current)
	Audio.music("music_upkeep")

func goto_game_over() -> void:
	_clear()
	Globals.gbl_game_mode = "game_over"
	Globals.recall_max_scores()
	current = preload("res://scripts/screens/end_screen.gd").new()
	current.main = self
	current.is_win = false
	add_child(current)
	Audio.music("music_gameover")

func goto_win() -> void:
	_clear()
	Globals.gbl_game_mode = "game_win"
	Globals.recall_max_scores()
	current = preload("res://scripts/screens/end_screen.gd").new()
	current.main = self
	current.is_win = true
	add_child(current)
	Audio.music("music_win")
