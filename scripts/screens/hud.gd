extends Control
## HUD — same information slots as the original (show_hud): total defense wall +
## per-defense bars live on the field; money/points/kills; assault countdown;
## two weapon panels with rounds + reload bars; custom hook cursor.

var game: Node = null

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var p: Array = Globals.ar_player
	var font := ThemeDB.fallback_font
	var W := 550.0
	# ---- top bar backdrop ----
	draw_rect(Rect2(0, 0, W, 26), Color(0, 0, 0, 0.45))
	# ---- defenses (original show_hud: sum of slots 0..6) ----
	var temp := 0.0
	var temp2 := 0.0
	for q in 7:
		if p[Globals.PD0 + q] >= 0:
			temp += p[Globals.PD0 + q]
			temp2 += Globals.DEFENSES[q][2]
	draw_string(font, Vector2(8, 17), "Wall:%d" % int(ceil(temp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e6f2ee"))
	draw_rect(Rect2(78, 8, 80, 9), Color(0, 0, 0, 0.6))
	if temp2 > 0:
		draw_rect(Rect2(79, 9, 78 * clampf(temp / temp2, 0, 1), 7), Color("7df2c0").lerp(Color("d84a3a"), 1.0 - clampf(temp / temp2, 0, 1)))
	# ---- assault countdown (original hud_time format) ----
	var remaining := Globals.win_levels() - Globals.gbl_level
	var secs := int(ceil(float(Globals.gbl_level_timer) / 30.0))
	draw_string(font, Vector2(200, 17), "Assault:%d-%ds" % [remaining, secs], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("bfe8dc"))
	draw_rect(Rect2(322, 9, 60, 8), Color(0, 0, 0, 0.6))
	if Globals.gbl_level_timer_max > 0:
		draw_rect(Rect2(323, 10, 58 * clampf(float(Globals.gbl_level_timer) / Globals.gbl_level_timer_max, 0, 1), 6), Color("ffd94a"))
	# ---- economy ----
	draw_string(font, Vector2(400, 17), "$:%d" % int(p[Globals.PMON]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffe9a8"))
	draw_string(font, Vector2(452, 17), "Pts:%d" % int(p[Globals.PPTS]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("bfe8dc"))
	draw_string(font, Vector2(504, 17), "Kl:%d" % int(p[Globals.PLKL]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e6f2ee"))

	# ---- weapon panels ----
	_weapon_panel(Vector2(8, 320), p[Globals.PWP1], p[Globals.PRW1], "MAIN", font)
	if p[Globals.PWP2] != -1:
		_weapon_panel(Vector2(430, 320), p[Globals.PWP2], p[Globals.PRW2], "ALT (Ctrl/Space)", font)

	# ---- crosshair cursor ----
	var m := get_global_mouse_position()
	var col := Color("7df2c0") if _over_enemy(m) else Color("e6f2ee")
	draw_arc(m, 9.0, 0, TAU, 20, col, 1.6)
	draw_line(m + Vector2(-14, 0), m + Vector2(-4, 0), col, 1.6)
	draw_line(m + Vector2(4, 0), m + Vector2(14, 0), col, 1.6)
	draw_line(m + Vector2(0, -14), m + Vector2(0, -4), col, 1.6)
	draw_line(m + Vector2(0, 4), m + Vector2(0, 14), col, 1.6)

func _weapon_panel(pos: Vector2, widx: int, reload_t: float, tag: String, font: Font) -> void:
	if widx < 0 or widx >= Globals.WEAPONS.size():
		return
	var w: Array = Globals.WEAPONS[widx]
	var ammo: float = Globals.ar_player[Globals.PW0 + widx]
	var r := Rect2(pos.x, pos.y, 112, 62)
	draw_rect(r, Color(0, 0, 0, 0.5))
	draw_rect(r, Color("7df2c0", 0.35), false, 1.5)
	draw_string(font, pos + Vector2(6, 14), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("8fb8ac"))
	draw_string(font, pos + Vector2(6, 30), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e6f2ee"))
	draw_string(font, pos + Vector2(6, 45), "Ammo %d" % int(ammo), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffe9a8"))
	# reload bar (percent = reload timer / reload frames)
	var pct: float = clampf(float(reload_t) / float(w[3]), 0, 1)
	draw_rect(Rect2(pos.x + 6, pos.y + 50, 100, 7), Color(0, 0, 0, 0.6))
	if ammo <= 0:
		draw_rect(Rect2(pos.x + 6, pos.y + 50, 100 * (1.0 - pct), 5), Color("ffd94a"))
	else:
		draw_rect(Rect2(pos.x + 6, pos.y + 50, 100 * (1.0 - pct), 5), Color("7df2c0", 0.5))

func _over_enemy(m: Vector2) -> bool:
	if game == null:
		return false
	for e in game.enemies_node.get_children():
		if e.has_method("part_at") and e.part_at(m) != "":
			return true
	return false
