extends Node
## Screenshot capture for visual verification.
## Run (windowed):  Godot --path . -- --shots

var main

func _ready() -> void:
	main = get_parent()
	_run()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://_shots/%s.png" % name)
	print("SHOT ", name)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://_shots")
	await _frames(5)
	await _shot("1_title")
	# game with creatures from several types
	main.start_new_game()
	await _frames(2)
	var game: Node = main.current
	game.set_process(false)
	for i in 8:
		Globals.gbl_enemy_birth_timer = 1
		game._tick()
		var c: Node = game.enemies_node.get_child(game.enemies_node.get_child_count() - 1)
		c.setup(i % 9, game)
		c.position = Vector2(90 + i * 52, 430 - i * 28)
	# defenses + effects staged
	Globals.ar_player[Globals.PD0 + 1] = 8000
	Globals.ar_player[Globals.PD0 + 2] = 6000
	Globals.ar_player[Globals.PD0 + 3] = 9000
	Globals.ar_player[Globals.PD0 + 4] = 7000
	Globals.ar_player[Globals.PD0 + 5] = 5000
	Globals.ar_player[Globals.PD0 + 6] = 10000
	Globals.ar_player[Globals.PD0 + 7] = 6
	Globals.ar_player[Globals.PD0 + 8] = 8
	Globals.ar_player[Globals.PDAR] = 3
	game.fire_pools.append({"pos": Vector2(180, 330), "life": 2.2})
	game.blasts.append({"pos": Vector2(330, 360), "life": 0.9, "kind": "charge"})
	for i in 5:
		game._tick()
	await _frames(2)
	await _shot("2_game")
	# upkeep
	main.goto_upkeep()
	await _frames(4)
	await _shot("3_upkeep")
	# game over
	Globals.gbl_suicide = 1
	main.goto_game_over()
	await _frames(4)
	await _shot("4_gameover")
	print("SHOTS DONE")
	get_tree().quit(0)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
