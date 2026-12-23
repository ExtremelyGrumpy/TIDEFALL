extends Control
## HUD at the ORIGINAL's exact placements (from the SWF):
##   weapon_1 (91,1) 60x18, weapon_2 (154,1) 60x18
##   total_defense_bar (2,15) 20x4 x4 scale, time_bar (226,15) 20x4 x4 scale
##   defbars live on the field (see defenses.gd arc)

var game: Node = null

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var p: Array = Globals.ar_player
	var font := ThemeDB.fallback_font
	# ---- defense total (original: sum of slots 0..6) + bar at (2,15) ----
	var temp := 0.0
	var temp2 := 0.0
	for q in 7:
		if p[Globals.PD0 + q] >= 0:
			temp += p[Globals.PD0 + q]
			temp2 += Globals.DEFENSES[q][2]
	draw_string(font, Vector2(2, 12), "Defenses:%d" % int(ceil(temp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("e6f2ee"))
	draw_rect(Rect2(2, 15, 80, 6), Color(0, 0, 0, 0.6))
	if temp2 > 0:
		draw_rect(Rect2(2, 15, 80 * clampf(temp / temp2, 0, 1), 6), Color("7df2c0").lerp(Color("d84a3a"), 1.0 - clampf(temp / temp2, 0, 1)))
	# ---- assault countdown + time bar at (226,15) ----
	var remaining := Globals.win_levels() - Globals.gbl_level
	var secs := int(ceil(float(Globals.gbl_level_timer) / 30.0))
	draw_string(font, Vector2(226, 12), "Assault:%d-%ds" % [remaining, secs], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("bfe8dc"))
	draw_rect(Rect2(226, 15, 80, 6), Color(0, 0, 0, 0.6))
	if Globals.gbl_level_timer_max > 0:
		draw_rect(Rect2(226, 15, 80 * clampf(float(Globals.gbl_level_timer) / Globals.gbl_level_timer_max, 0, 1), 6), Color("ffd94a"))
	# ---- economy, top right ----
	draw_string(font, Vector2(316, 12), "$:%d" % int(p[Globals.PMON]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ffe9a8"))
	draw_string(font, Vector2(382, 12), "Pts:%d" % int(p[Globals.PPTS]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("bfe8dc"))
	draw_string(font, Vector2(446, 12), "Kills:%d" % int(p[Globals.PLKL]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e6f2ee"))
	# ---- weapon panels at the original spots ----
	_weapon_panel(Vector2(91, 1), p[Globals.PWP1], p[Globals.PRW1], font)
	if p[Globals.PWP2] != -1:
		_weapon_panel(Vector2(154, 1), p[Globals.PWP2], p[Globals.PRW2], font)
	# ---- crosshair cursor ----
	var m := get_global_mouse_position()
	var col := Color("7df2c0") if _over_enemy(m) else Color("e6f2ee")
	draw_arc(m, 9.0, 0, TAU, 20, col, 1.6)
	draw_line(m + Vector2(-14, 0), m + Vector2(-4, 0), col, 1.6)
	draw_line(m + Vector2(4, 0), m + Vector2(14, 0), col, 1.6)
	draw_line(m + Vector2(0, -14), m + Vector2(0, -4), col, 1.6)
	draw_line(m + Vector2(0, 4), m + Vector2(0, 14), col, 1.6)

func _weapon_panel(pos: Vector2, widx: int, reload_t: float, font: Font) -> void:
	if widx < 0 or widx >= Globals.WEAPONS.size():
		return
	var w: Array = Globals.WEAPONS[widx]
	var ammo: float = Globals.ar_player[Globals.PW0 + widx]
	# 60x18 panel (original weapon_1/2 char 628)
	draw_rect(Rect2(pos.x, pos.y, 60, 18), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(pos.x, pos.y, 60, 18), Color("7df2c0", 0.35), false, 1.0)
	var short: String = w[0].split(" ")[0]
	draw_string(font, pos + Vector2(3, 8), short, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e6f2ee"))
	draw_string(font, pos + Vector2(34, 8), "%d" % int(ammo), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ffe9a8"))
	# reload bar (percent = reload timer / reload frames)
	var pct: float = clampf(float(reload_t) / float(w[3]), 0, 1)
	draw_rect(Rect2(pos.x + 3, pos.y + 11, 54, 4), Color(0, 0, 0, 0.6))
	if ammo <= 0:
		draw_rect(Rect2(pos.x + 3, pos.y + 11, 54 * (1.0 - pct), 4), Color("ffd94a"))
	else:
		draw_rect(Rect2(pos.x + 3, pos.y + 11, 54 * (1.0 - pct), 4), Color("7df2c0", 0.5))

func _over_enemy(m: Vector2) -> bool:
	if game == null:
		return false
	for e in game.enemies_node.get_children():
		if e.has_method("part_at") and e.part_at(m) != "":
			return true
	return false
