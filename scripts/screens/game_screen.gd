extends Node2D
## The gameplay engine â€” a faithful 30 Hz port of the original game_loop
## (frames 139/140/153): reload_weapons, move_player, auto_repair, spawn
## cadence, wave timer, click-to-shoot combat, area effects, upkeep handoff.

const Creature := preload("res://scripts/world/creature.gd")
const Hud := preload("res://scripts/screens/hud.gd")
const Background := preload("res://scripts/world/background.gd")
const Defenses := preload("res://scripts/world/defenses.gd")
const PlayerDraw := preload("res://scripts/world/player_draw.gd")

var main: Node = null
var tick_acc := 0.0
var ended := false

var background: Node2D
var defenses: Node2D
var enemies_node: Node2D
var fx_node: Node2D
var mist: Node2D
var player: Node2D
var hud: Control

var player_x := 250.0
var player_facing := 0
var weapon_fired := 0

var fire_pools: Array = []   # {pos, life}
var blasts: Array = []       # {pos, life, kind}  kind: "charge"|"mine"
var tracers: Array = []      # {from, to, life}
var ichors: Array = []       # {pos, vel, life}

# zone rects (original defense7 / defense8 hitTest areas)
const URCHIN_RECT := Rect2(134, 213, 271, 49)   # defense7 art bounds (270,237 271x49)
const MINE_RECT := Rect2(134, 258, 251, 24)    # defense8 art bounds (259,269 251x17)
const MINE_RADIUS := 45.0
const CHARGE_RADIUS := 55.0
const FIRE_RADIUS := 45.0

func _ready() -> void:
	background = Background.new()
	background.detail = Globals.opt_detail
	add_child(background)
	defenses = Defenses.new()
	defenses.game = self
	add_child(defenses)
	enemies_node = Node2D.new()
	add_child(enemies_node)
	player = PlayerDraw.new()
	player.position = Vector2(player_x, 68)  # original player placement (250, 67.8)
	player.scale = Vector2(0.42, 0.42)  # original player art is 14x32 px on screen
	add_child(player)
	fx_node = _Fx.new()
	fx_node.game = self
	add_child(fx_node)
	mist = _Mist.new()
	mist.modulate.a = clampf(Globals.gbl_level * 5.0 / 100.0, 0, 1)
	add_child(mist)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _exit_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _process(delta: float) -> void:
	tick_acc += delta
	var step := 1.0 / float(Globals.FPS)
	while tick_acc >= step:
		tick_acc -= step
		_tick()
	queue_redraw()

func _tick() -> void:
	if ended:
		return
	_reload_weapons()
	_move_player()
	_auto_repair()
	# original show_hud(): game over when the 7 blocking defenses sum to 0
	var def_sum := 0.0
	for q in 7:
		if Globals.ar_player[Globals.PD0 + q] >= 0:
			def_sum += Globals.ar_player[Globals.PD0 + q]
	if def_sum == 0:
		Globals.gbl_game_over = 1
	if Globals.gbl_level_timer > 0:
		Globals.gbl_level_timer -= 1
		_create_new_enemy()
	for e in enemies_node.get_children():
		e.tick()
	_update_effects()
	# original frame-153 flow control
	if Globals.gbl_game_over == 1:
		ended = true
		main.goto_game_over.call_deferred()
	elif Globals.gbl_level_timer > 0 or Globals.gbl_enemy_total > Globals.ar_player[Globals.PLKL]:
		pass  # loop
	else:
		ended = true
		Globals.ar_player[Globals.PGKL] += Globals.ar_player[Globals.PLKL]
		if Globals.gbl_level == Globals.win_levels():
			main.goto_win.call_deferred()
		else:
			main.goto_upkeep.call_deferred()

# ---------------- port of show_hud-era systems ----------------
func _reload_weapons() -> void:
	var p: Array = Globals.ar_player
	var w1: int = p[Globals.PWP1]
	if p[Globals.PW0 + w1] == 0:
		p[Globals.PRW1] += 1
		if p[Globals.PRW1] >= Globals.WEAPONS[w1][3]:
			p[Globals.PW0 + w1] = Globals.WEAPONS[w1][2]
			p[Globals.PRW1] = Globals.WEAPONS[w1][3]  # original quirk kept
			Audio.sfx("reload_%d" % w1)
	var w2: int = p[Globals.PWP2]
	if p[Globals.PW0 + w2] == 0 and w2 != -1:
		p[Globals.PRW2] += 1
		if p[Globals.PRW2] >= Globals.WEAPONS[w2][3]:
			p[Globals.PW0 + w2] = Globals.WEAPONS[w2][2]
			p[Globals.PRW2] = Globals.WEAPONS[w2][3]

func _move_player() -> void:
	var m := get_global_mouse_position()
	if m.x < player_x - 40 and player_x > 225:
		player_x -= 1.0
		player_facing = -1
	elif m.x > player_x + 40 and player_x < 275:
		player_x += 1.0
		player_facing = 1
	else:
		player_facing = 0
	player.position.x = player_x
	player.facing = player_facing
	player.weapon_index = Globals.ar_player[Globals.PWP1]

func _auto_repair() -> void:
	var p: Array = Globals.ar_player
	if p[Globals.PDAR] > 0:
		var q := 6
		while q >= 0:
			if p[Globals.PD0 + q] >= 0 and p[Globals.PD0 + q] < Globals.DEFENSES[q][2]:
				p[Globals.PD0 + q] += p[Globals.PDAR] / 20.0
				p[Globals.PD0 + q] = minf(p[Globals.PD0 + q], Globals.DEFENSES[q][2])
				break
			q -= 1

func _create_new_enemy() -> void:
	Globals.gbl_enemy_birth_timer -= 1
	if Globals.gbl_enemy_birth_timer == 0:
		var c := Creature.new()
		enemies_node.add_child(c)
		c.setup(Globals.create_enemy_type(), self)
		c.z_index = 0
		Globals.gbl_enemy_birth_timer = Globals.get_enemy_birth_rate()
		Globals.gbl_enemy_total += 1
		Audio.sfx("splash", -8.0, 0.25)
		ichor_at(c.position + Vector2(0, 20), 1.4, Color(0.85, 0.95, 1.0))

# ---------------- combat ----------------
func _input(event: InputEvent) -> void:
	if ended or not (event is InputEventMouseButton):
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	var m := get_global_mouse_position()
	weapon_fired = _check_ammo()
	if weapon_fired == 0:
		Audio.sfx("empty", -4.0, 0.1)
		return
	# suicide easter egg (original DefineButton2_310)
	if m.distance_to(player.position + Vector2(0, -12)) < 14.0:
		var widx: int = Globals.ar_player[Globals.PWP1 + (weapon_fired - 1) * 2]
		if widx < 7:
			Audio.sfx("suicide")
			Globals.gbl_suicide = 1
			Globals.gbl_game_over = 1
	_show_shot(m, weapon_fired)

func _check_ammo() -> int:
	var p: Array = Globals.ar_player
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SPACE):
		if p[Globals.PW0 + p[Globals.PWP2]] > 0:
			return 2
		return 0
	if p[Globals.PW0 + p[Globals.PWP1]] > 0:
		return 1
	return 0

func _show_shot(m: Vector2, wf: int) -> void:
	var p: Array = Globals.ar_player
	var widx: int = p[Globals.PWP1 + (wf - 1) * 2]
	p[Globals.PW0 + widx] -= 1
	if p[Globals.PW0 + widx] == 0:
		p[Globals.PRW1 + (wf - 1) * 2] = 0
	Audio.sfx("fire_%d" % widx, -2.0, 0.08)
	var tip := player.position + Vector2(10.0 * (1 if m.x >= player_x else -1), -12)
	if widx < 7:
		tracers.append({"from": tip, "to": m, "life": 0.16})
		# hit test enemies, topmost depth first (later children draw on top)
		for i in range(enemies_node.get_child_count() - 1, -1, -1):
			var e = enemies_node.get_child(i)
			var part: String = e.part_at(m) if e.has_method("part_at") else ""
			if part != "":
				e.apply_damage(Globals.WEAPONS[widx][4] * Globals.PART_MULT[part], part, m)
				return
	elif widx == 7:
		fire_pools.append({"pos": Vector2(m.x, maxf(m.y, 200.0)), "life": 2.2})
	elif widx == 8:
		blasts.append({"pos": Vector2(m.x, maxf(m.y, 200.0)), "life": 0.9, "kind": "charge"})

# ---------------- zone & area effects (called by creature ticks) ----------------
func check_zone_weapons(e) -> void:
	var p: Array = Globals.ar_player
	var feet: Vector2 = e.feet_global()
	# urchin bed (original defense7): 1/20 per frame, 1 damage, consumes a bed
	if URCHIN_RECT.has_point(feet) and p[Globals.PD0 + 7] > 0 and e.health > 0:
		if randf() * 20.0 < 1.0:
			e.health -= 1.0
			p[Globals.PD0 + 7] -= 1
			if p[Globals.PD0 + 7] == 0:
				p[Globals.PD0 + 7] = -1
			ichor_at(feet, 0.8, Color(0.4, 0.3, 0.5))
			Audio.sfx("nail", -8.0, 0.2)
	# sea mines (original defense8): 9/10 chance, 30 damage, consumes a mine
	if MINE_RECT.has_point(feet) and p[Globals.PD0 + 8] > 0 and e.health > 0:
		if randf() * 10.0 < 9.0:
			e.health -= 30.0
			p[Globals.PD0 + 8] -= 1
			if p[Globals.PD0 + 8] == 0:
				p[Globals.PD0 + 8] = -1
			blasts.append({"pos": feet, "life": 0.8, "kind": "mine"})
			ichor_at(feet, 1.2)
			Audio.sfx("mine", -2.0)

func check_area_effects(e) -> void:
	if e.health <= 0:
		return
	var feet: Vector2 = e.feet_global()
	for f in fire_pools:
		if feet.distance_to(f["pos"]) < FIRE_RADIUS and randf() * 10.0 < 3.0:
			e.health -= Globals.WEAPONS[7][4] / 5.0
			ichor_at(feet + Vector2(0, -10), 0.6, Color(0.4, 1.0, 0.7))
	for b in blasts:
		# original: mine blasts hit 9/10 per frame, depth-charge blasts 10/10
		var chance := 9.0 if b["kind"] == "mine" else 10.0
		var r: float = MINE_RADIUS if b["kind"] == "mine" else CHARGE_RADIUS
		if feet.distance_to(b["pos"]) < r and randf() * 10.0 < chance:
			e.health -= Globals.WEAPONS[8][4] / 10.0
			ichor_at(feet + Vector2(0, -10), 0.6)

func ichor_at(pos: Vector2, amount: float, col: Color = Color(0.45, 0.85, 0.6)) -> void:
	for i in int(3 + amount * 5):
		ichors.append({
			"pos": pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)),
			"vel": Vector2(randf_range(-40, 40), randf_range(-90, -20)),
			"life": randf_range(0.3, 0.7), "col": col,
		})

func _update_effects() -> void:
	var dt := 1.0 / float(Globals.FPS)
	for f in fire_pools: f["life"] -= dt
	fire_pools = fire_pools.filter(func(f): return f["life"] > 0)
	for b in blasts: b["life"] -= dt
	blasts = blasts.filter(func(b): return b["life"] > 0)
	for t in tracers: t["life"] -= dt
	tracers = tracers.filter(func(t): return t["life"] > 0)
	for ic in ichors:
		ic["life"] -= dt
		ic["vel"].y += 260.0 * dt
		ic["pos"] += ic["vel"] * dt
	ichors = ichors.filter(func(ic): return ic["life"] > 0)

# ---------------- internal painters ----------------
class _Fx extends Node2D:
	var game: Node2D
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for tr in game.tracers:
			var a: float = clampf(tr["life"] / 0.16, 0, 1)
			draw_line(tr["from"], tr["to"], Color(1, 1, 0.85, a * 0.85), 1.6)
			draw_circle(tr["to"], 2.5, Color(1, 1, 0.8, a * 0.7))
		for f in game.fire_pools:
			var k: float = clampf(f["life"] / 2.2, 0, 1)
			var fl := 0.8 + 0.2 * sin(t * 17.0 + f["pos"].x)
			draw_circle(f["pos"], game.FIRE_RADIUS * (1.15 - k * 0.4) * fl, Color(0.18, 0.55, 0.42, 0.30 * k))
			draw_circle(f["pos"], game.FIRE_RADIUS * (0.8 - k * 0.4) * fl, Color(0.35, 0.95, 0.65, 0.35 * k))
			for i in 5:
				var a := t * 3.0 + i * TAU / 5.0
				var fp: Vector2 = f["pos"] + Vector2(cos(a) * 26.0, sin(a * 1.7) * 10.0 - fposmod(t * 30.0 + i * 13.0, 26.0))
				draw_circle(fp, 3.0, Color(0.5, 1.0, 0.75, 0.5 * k))
		for b in game.blasts:
			var k2: float = clampf(b["life"] / 0.9, 0, 1)
			var r: float = (game.MINE_RADIUS if b["kind"] == "mine" else game.CHARGE_RADIUS) * (1.6 - k2)
			draw_circle(b["pos"], r, Color(0.9, 0.95, 1.0, 0.4 * k2))
			draw_arc(b["pos"], r * 1.2, 0, TAU, 24, Color(1, 1, 1, 0.5 * k2), 3.0)
			for i in 7:
				var a2 := i * TAU / 7.0
				draw_circle(b["pos"] + Vector2(cos(a2), sin(a2)) * r * 0.8, 4.0 * k2, Color(0.8, 0.95, 1.0, 0.5 * k2))
		for ic in game.ichors:
			draw_circle(ic["pos"], 2.2, Color(ic["col"], clampf(ic["life"] * 2.0, 0, 0.9)))

class _Mist extends Node2D:
	func _draw() -> void:
		var W := 550.0
		for i in 5:
			var a := 0.10 - i * 0.015
			draw_rect(Rect2(0, 200 + i * 40, W, 60), Color(0.75, 0.85, 0.88, a))





