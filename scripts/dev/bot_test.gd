extends Node
## Bot playtest: plays TIDEFALL like a player through 3 full waves â€”
## auto-aims at the topmost living creature each tick and fires the main gun,
## buys upgrades between waves, until the upkeep->game cycle proves itself.
## Run:  Godot --headless --path . -- --bot

var main

func _ready() -> void:
	main = get_parent()
	_run()

func _fail(msg: String) -> void:
	printerr("BOT FAIL: " + msg)
	get_tree().quit(1)

func _run() -> void:
	await _frames(3)
	main.start_new_game()
	await _frames(3)
	var safeguard := 0
	for wave in 3:
		# --- play the wave: shoot the topmost creature every tick ---
		var shots := 0
		safeguard = 0
		while Globals.gbl_game_mode == "game" and safeguard < 200000:
			safeguard += 1
			var game: Node = main.current
			if game == null or not game.has_method("_tick"):
				break
			# aim at the topmost (closest to the house) living creature
			var target: Node2D = null
			for e in game.enemies_node.get_children():
				if e.health > 0 and (target == null or e.position.y < target.position.y):
					target = e
			if target != null:
				game._show_shot(target.to_global(Vector2(0, -6)), 1)
				shots += 1
			game._tick()
			if safeguard % 200 == 0:
				await _frames(1)
		if Globals.gbl_game_mode != "upkeep":
			_fail("wave %d did not reach upkeep (mode=%s, ticks=%d)" % [wave + 1, Globals.gbl_game_mode, safeguard])
			return
		print("BOT OK: wave %d cleared after %d shots -> upkeep" % [wave + 1, shots])
		await _frames(3)
		# --- shop: keep equipment, buy a defense if affordable ---
		var p: Array = Globals.ar_player
		if p[Globals.PMON] >= Globals.DEFENSES[1][1] and p[Globals.PD0 + 1] == -1:
			p[Globals.PMON] -= Globals.DEFENSES[1][1]
			p[Globals.PD0 + 1] = Globals.DEFENSES[1][2]
			print("BOT OK: bought plank shutters")
		# --- next assault ---
		main._start_level()
		await _frames(3)
	if Globals.gbl_level < 3:
		_fail("did not advance to assault 3")
		return
	print("BOT PASS: 3 full waves played, shop cycle works every time")
	get_tree().quit(0)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

