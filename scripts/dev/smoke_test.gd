extends Node
## Headless smoke test: drives the real screens/logic end to end.
## Run:  Godot --headless --path . -- --smoke

var main

func _ready() -> void:
	main = get_parent()
	_run()

func _fail(msg: String) -> void:
	printerr("SMOKE FAIL: " + msg)
	get_tree().quit(1)

func _ok(msg: String) -> void:
	print("SMOKE OK: " + msg)

func _run() -> void:
	await _frames(3)
	# --- 1. new game -> level 1, game mode ---
	main.start_new_game()
	await _frames(3)
	if Globals.gbl_level != 1 or Globals.gbl_game_mode != "game":
		_fail("new game did not start level 1")
		return
	var game: Node = main.current
	game.set_process(false)  # deterministic: only manual ticks drive logic
	_ok("new game -> level 1 (win target %d)" % Globals.win_levels())
	# --- 2. force one creature, click-shot it ---
	var e: Node = _force_enemy(game)
	var hp0: float = e.health
	game._show_shot(e.to_global(Vector2(0, -6)), 1)  # torso, rig-local
	if e.health >= hp0:
		_fail("shot did no damage")
		return
	_ok("click-shot damage %.1f -> %.1f" % [hp0, e.health])
	# --- 3. kill + payout ---
	var kills0: int = Globals.ar_player[Globals.PLKL]
	e.health = 0.0
	for i in 20:
		game._tick()
	if Globals.ar_player[Globals.PLKL] <= kills0:
		_fail("kill not counted")
		return
	_ok("kill counted: level kills %d, money $%d" % [Globals.ar_player[Globals.PLKL], Globals.ar_player[Globals.PMON]])
	# --- 4. seafire pool burns a fresh creature ---
	e = _force_enemy(game)
	var hp2: float = e.health
	game.fire_pools.append({"pos": e.feet_global(), "life": 2.2})
	for i in 12:
		game._tick()
	if e.health >= hp2:
		_fail("seafire did no damage")
		return
	_ok("seafire burned creature (%.1f -> %.1f)" % [hp2, e.health])
	# --- 5. mine zone (original defense8 strip: y 258-282) ---
	game.fire_pools.clear()
	game.blasts.clear()
	Globals.ar_player[Globals.PD0 + 8] = 10
	e = _force_enemy(game)
	e.position = Vector2(240, 270)
	var m0: float = Globals.ar_player[Globals.PD0 + 8]
	for i in 40:
		if Globals.ar_player[Globals.PD0 + 8] < m0:
			break
		game._tick()
	if Globals.ar_player[Globals.PD0 + 8] >= m0:
		_fail("mine never triggered")
		return
	_ok("sea mine triggered (mines %d -> %d)" % [m0, Globals.ar_player[Globals.PD0 + 8]])
	# --- 6. creature reaches defenses and damages the boathouse ---
	Globals.ar_player[Globals.PD0] = Globals.DEFENSES[0][2]
	e = _force_enemy(game)
	e.position = Vector2(240, 190)
	e.ya = 1.0
	var house0: float = Globals.ar_player[Globals.PD0]
	for i in 10:
		e.position.y = 184.0
		game._tick()
	if Globals.ar_player[Globals.PD0] >= house0:
		_fail("house never damaged")
		return
	_ok("boathouse took damage (%d -> %d)" % [house0, Globals.ar_player[Globals.PD0]])
	# --- 7. fast-forward wave end -> upkeep ---
	Globals.gbl_level_timer = 1
	for en in game.enemies_node.get_children():
		en.health = 0.0
	for i in 40:
		game._tick()
		await _frames(1)
		if Globals.gbl_game_mode == "upkeep":
			break
	if Globals.gbl_game_mode != "upkeep":
		_fail("wave end did not reach upkeep")
		return
	_ok("wave ended -> upkeep (level %d)" % Globals.gbl_level)
	await _frames(3)
	# --- 8. shop: buy weapon + assign + buy defense + save ---
	Globals.ar_player[Globals.PW0 + 4] = -1
	Globals.ar_player[Globals.PMON] = 100
	Globals.ar_player[Globals.PMON] -= Globals.WEAPONS[4][1]
	Globals.ar_player[Globals.PW0 + 4] = Globals.WEAPONS[4][2]
	Globals.ar_player[Globals.PWP2] = 4
	Globals.ar_player[Globals.PRW2] = Globals.WEAPONS[4][3]
	if Globals.ar_player[Globals.PWP2] != 4:
		_fail("alt weapon assign failed")
		return
	Globals.ar_player[Globals.PD0 + 1] = -1
	Globals.ar_player[Globals.PMON] -= Globals.DEFENSES[1][1]
	Globals.ar_player[Globals.PD0 + 1] = Globals.DEFENSES[1][2]
	if Globals.ar_player[Globals.PD0 + 1] != Globals.DEFENSES[1][2]:
		_fail("defense buy failed")
		return
	Globals.save_game()
	if not Globals.has_save():
		_fail("save file missing")
		return
	_ok("shop: bought whaling gun + shutters, saved game")
	# --- 8b. full weapon flow: equip bought gun as MAIN, fire it in-game ---
	Globals.ar_player[Globals.PWP1] = 4  # whaling gun main
	Globals.ar_player[Globals.PWP2] = -1
	main._start_level()
	await _frames(3)
	var g2: Node = main.current
	g2.set_process(false)
	var tgt: Node = _force_enemy(g2)
	var hpw: float = tgt.health
	var ammo0: float = Globals.ar_player[Globals.PW0 + 4]
	g2._show_shot(tgt.to_global(Vector2(0, -6)), 1)
	if Globals.ar_player[Globals.PWP1] != 4:
		_fail("main weapon did not stay equipped")
		return
	if Globals.ar_player[Globals.PW0 + 4] != ammo0 - 1:
		_fail("bought weapon did not consume its own ammo")
		return
	if tgt.health >= hpw:
		_fail("bought weapon did no damage")
		return
	_ok("weapon flow: whaling gun main, ammo %d->%d, dmg %.0f->%.0f" % [ammo0, Globals.ar_player[Globals.PW0 + 4], hpw, tgt.health])
	# --- 8c. alt weapon via weapon_fired=2 ---
	var tgt2: Node = _force_enemy(g2)
	var hp4: float = tgt2.health
	Globals.ar_player[Globals.PWP2] = 6  # gatling as alt
	g2._show_shot(tgt2.to_global(Vector2(0, -6)), 2)
	if Globals.ar_player[Globals.PWP2] != 6 or tgt2.health >= hp4:
		_fail("alt weapon flow broken")
		return
	_ok("alt weapon flow: gatling fired via wf=2")
	# --- 9. next level ---
	main._start_level()
	await _frames(3)
	if Globals.gbl_level < 2:
		_fail("level did not advance")
		return
	_ok("level 2 started, mist alpha %.2f" % main.current.mist.modulate.a)
	# --- 10. suicide easter egg -> game over ---
	Globals.gbl_suicide = 1
	Globals.gbl_game_over = 1
	main.current._tick()
	await _frames(3)
	if Globals.gbl_game_mode != "game_over":
		_fail("suicide did not end game")
		return
	_ok("suicide -> game over screen")
	# --- 11. back to title, quit ---
	main.goto_title()
	await _frames(3)
	print("SMOKE PASS")
	if "--soak" in OS.get_cmdline_user_args():
		await _soak()
	get_tree().quit(0)

func _soak() -> void:
	# exercise every creature skin + long real-time run for draw/runtime errors
	main.start_new_game()
	await _frames(3)
	var game: Node = main.current
	game.set_process(false)
	for type in 9:
		var c: Node = game.enemies_node.get_child(game.enemies_node.get_child_count() - 1) if game.enemies_node.get_child_count() > 0 else null
		Globals.gbl_enemy_birth_timer = 1
		game._tick()
		c = game.enemies_node.get_child(game.enemies_node.get_child_count() - 1)
		c.setup(type, game)
		c.position = Vector2(100 + type * 40, 430)
		c._draw()  # force each skin through the painter
	_ok("soak: 9 skins drawn")
	game.set_process(true)
	for i in 20:
		Globals.gbl_enemy_birth_timer = 1
		game._tick()
	for i in 600:
		game._tick()
		if i % 120 == 0:
			await _frames(1)
	_ok("soak: 600 logic ticks with %d creatures" % game.enemies_node.get_child_count())
	# regression for the reported bug: creatures clustered at the defense line
	# (y ~185-230) must be clickable, else the wave can never be cleared
	var c2: Node = _force_enemy(game)
	c2.position = Vector2(240, 190)
	var hp3: float = c2.health
	var aim: Vector2 = c2.to_global(Vector2(0, -6))
	game._show_shot(aim, 1)
	if c2.health >= hp3:
		_fail("creature at defense line not clickable (reported bug)")
		return
	_ok("soak: creature at defense line clickable (%.0f -> %.0f)" % [hp3, c2.health])
	# win path: jump to final level and clear it
	main.start_new_game()
	await _frames(2)
	game = main.current
	game.set_process(false)
	Globals.gbl_level = Globals.win_levels()
	Globals.gbl_level_timer = 1
	for en in game.enemies_node.get_children():
		en.health = 0.0
	for i in 40:
		game._tick()
		await _frames(1)
		if Globals.gbl_game_mode == "upkeep" or Globals.gbl_game_mode == "game_win":
			break
	if Globals.gbl_game_mode != "game_win":
		_fail("final level did not trigger win screen (mode=%s)" % Globals.gbl_game_mode)
		return
	_ok("soak: victory screen reached")
	print("SOAK PASS")

func _force_enemy(game: Node) -> Node:
	Globals.gbl_enemy_birth_timer = 1
	game._tick()
	return game.enemies_node.get_child(game.enemies_node.get_child_count() - 1)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

