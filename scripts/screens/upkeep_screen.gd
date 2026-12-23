extends Control
## Upkeep Shed — rebuilt on the ORIGINAL's exact screen layout (from the SWF):
##   weap_0..8 rows at x 258.4, y 39.0..176.2 (17.05 px apart)
##   def_0..9  rows at x 258.4, y 232.4..384.1 (16.85 px apart)
##   left panel: tally (upkeep_money/points/level/kills), item_description,
##   save + begin-next-assault controls.
## Behaviors are verbatim ports of buttons 766/772/782/786/794/778.

var main: Node = null
var desc: Label
var money_label: Label
var ui_root: Control = null

const ROW_X := 258.4
const WEP_Y0 := 39.0
const WEP_DY := 17.05
const DEF_Y0 := 232.4
const DEF_DY := 16.85

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := preload("res://scripts/world/background.gd").new()
	bg.detail = 0
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_build()

func _build() -> void:
	# rebuild ONLY the UI layer - the world background must survive
	if is_instance_valid(ui_root):
		ui_root.queue_free()
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ui_root)
	var font := ThemeDB.fallback_font

	# ---- left panel: tally + description + controls ----
	var left := VBoxContainer.new()
	left.position = Vector2(12, 30)
	left.custom_minimum_size = Vector2(200, 0)
	left.add_theme_constant_override("separation", 6)
	ui_root.add_child(left)

	var title := Label.new()
	title.text = "UPKEEP SHED"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("7df2c0"))
	left.add_child(title)

	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 18)
	money_label.add_theme_color_override("font_color", Color("ffe9a8"))
	left.add_child(money_label)

	var p: Array = Globals.ar_player
	var tally := Label.new()
	tally.text = "Money:      $%d\nPoints:     %d\nLevel:      %d/%d\nLevel kills: %d\nGame kills:  %d" % [
		int(p[Globals.PMON]), int(p[Globals.PPTS]), Globals.gbl_level,
		Globals.win_levels(), int(p[Globals.PLKL]), int(p[Globals.PGKL])]
	tally.add_theme_font_size_override("font_size", 12)
	tally.add_theme_color_override("font_color", Color("bfe8dc"))
	left.add_child(tally)

	desc = Label.new()
	desc.text = ""
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color("bfe8dc"))
	desc.custom_minimum_size = Vector2(210, 90)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(desc)

	left.add_child(_action_btn("SAVE GAME", func():
		Globals.save_game()
		desc.text = "Your game has been saved."))
	left.add_child(_action_btn("BEGIN ASSAULT %d" % (Globals.gbl_level + 1), func():
		main._start_level()))

	# ---- weapon column at the original x/y ----
	var wcol := VBoxContainer.new()
	wcol.position = Vector2(ROW_X - 130, WEP_Y0 - 4)
	wcol.add_theme_constant_override("separation", 0)
	ui_root.add_child(wcol)
	var wh := Label.new()
	wh.text = "WEAPONS            cost/clip/dmg"
	wh.add_theme_font_size_override("font_size", 10)
	wh.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	wcol.add_child(wh)
	for q in 9:
		wcol.add_child(_weapon_row(q))

	# ---- defense column at the original x/y ----
	var dcol := VBoxContainer.new()
	dcol.position = Vector2(ROW_X - 130, DEF_Y0 - 4)
	dcol.add_theme_constant_override("separation", 0)
	ui_root.add_child(dcol)
	var dh := Label.new()
	dh.text = "DEFENSES              power/cost"
	dh.add_theme_font_size_override("font_size", 10)
	dh.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	dcol.add_child(dh)
	for q in 10:
		dcol.add_child(_defense_row(q))

func _weapon_row(q: int) -> Control:
	var w: Array = Globals.WEAPONS[q]
	var owned: bool = Globals.ar_player[Globals.PW0 + q] != -1
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var name_l := Label.new()
	name_l.text = w[0]
	name_l.custom_minimum_size = Vector2(120, 15)
	name_l.add_theme_font_size_override("font_size", 10)
	name_l.add_theme_color_override("font_color", Color("e6f2ee") if owned else Color(1, 1, 1, 0.45))
	row.add_child(name_l)
	var stats := Label.new()
	stats.text = "$%d/%d/%d" % [w[1], w[2], w[4]]
	stats.custom_minimum_size = Vector2(78, 15)
	stats.add_theme_font_size_override("font_size", 9)
	stats.add_theme_color_override("font_color", Color("ffe9a8"))
	row.add_child(stats)
	var affordable: bool = Globals.ar_player[Globals.PMON] >= w[1]
	var buy := _mini_btn("BUY" if not owned else "OWNED", not owned and affordable, func():
		# original button 782 (UI gate is the affordability check, kept verbatim)
		Audio.sfx("cue_weapon_buy")
		Globals.ar_player[Globals.PMON] -= w[1]
		Globals.ar_player[Globals.PW0 + q] = w[2]
		_hover_weapon(q))
	row.add_child(buy)
	var main_b := _mini_btn("MAIN", owned and Globals.ar_player[Globals.PWP1] != q, func():
		# original button 794
		Audio.sfx("cue_gun_select")
		var p: Array = Globals.ar_player
		if p[Globals.PWP2] == q:
			var t1: int = p[Globals.PWP1]
			p[Globals.PWP1] = q
			p[Globals.PWP2] = t1
			var t2: float = p[Globals.PRW1]
			p[Globals.PRW1] = p[Globals.PRW2]
			p[Globals.PRW2] = t2
		else:
			p[Globals.PWP1] = q
			p[Globals.PRW1] = Globals.WEAPONS[q][3]
		_hover_weapon_main(q))
	row.add_child(main_b)
	var alt_b := _mini_btn("ALT", owned and Globals.ar_player[Globals.PWP2] != q, func():
		# original button 786
		Audio.sfx("cue_gun_select")
		var p: Array = Globals.ar_player
		if p[Globals.PWP1] == q:
			var t1: int = p[Globals.PWP2]
			p[Globals.PWP2] = q
			p[Globals.PWP1] = t1
			var t2: float = p[Globals.PRW2]
			p[Globals.PRW2] = p[Globals.PRW1]
			p[Globals.PRW1] = t2
		else:
			p[Globals.PWP2] = q
			p[Globals.PRW2] = Globals.WEAPONS[q][3]
		_hover_weapon_alt(q))
	row.add_child(alt_b)
	for b in [buy, main_b, alt_b]:
		b.mouse_entered.connect(func():
			if b == buy and not owned: _hover_weapon(q))
		b.mouse_exited.connect(func(): desc.text = "")
	return row

func _defense_row(q: int) -> Control:
	var d: Array = Globals.DEFENSES[q]
	var p: Array = Globals.ar_player
	var cur: float = p[Globals.PD0 + q]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var name_l := Label.new()
	name_l.text = d[0]
	name_l.custom_minimum_size = Vector2(120, 15)
	name_l.add_theme_font_size_override("font_size", 10)
	name_l.add_theme_color_override("font_color", Color("e6f2ee") if cur != -1 else Color(1, 1, 1, 0.45))
	row.add_child(name_l)
	var stats := Label.new()
	if cur != -1:
		stats.text = "%d | rep$%d" % [int(ceil(cur)), Globals.repair_cost(q)]
	else:
		stats.text = "+%d | $%d" % [d[2], d[1]]
	stats.custom_minimum_size = Vector2(78, 15)
	stats.add_theme_font_size_override("font_size", 9)
	stats.add_theme_color_override("font_color", Color("ffe9a8"))
	row.add_child(stats)

	if cur == -1:
		var affordable: bool = p[Globals.PMON] >= d[1]
		var buy := _mini_btn("BUY", affordable, func():
			# original button 766
			Audio.sfx("cue_defense_buy")
			Globals.ar_player[Globals.PMON] -= d[1]
			if q < Globals.PDAR - Globals.PD0:
				Globals.ar_player[Globals.PD0 + q] = d[2]
			else:
				Globals.ar_player[Globals.PD0 + q] = 1
			_hover_defense_buy(q))
		row.add_child(buy)
		buy.mouse_entered.connect(func(): _hover_defense_buy(q))
		buy.mouse_exited.connect(func(): desc.text = "")
	elif q < 7 and Globals.repair_cost(q) > 0 and p[Globals.PMON] > 0:
		var rep := _mini_btn("REPAIR", true, func():
			# original button 772 (full or partial repair)
			Audio.sfx("cue_defense_repair")
			var cost: int = Globals.repair_cost(q)
			if p[Globals.PMON] >= cost:
				p[Globals.PMON] -= cost
				p[Globals.PD0 + q] = d[2]
			else:
				var pct: float = p[Globals.PMON] / float(cost)
				p[Globals.PMON] = 0
				p[Globals.PD0 + q] += cost * pct
			_hover_defense_repair(q))
		row.add_child(rep)
		rep.mouse_entered.connect(func(): _hover_defense_repair(q))
		rep.mouse_exited.connect(func(): desc.text = "")
	else:
		row.add_child(_mini_btn("OK", false, func(): pass))
	return row

func _mini_btn(text: String, enabled: bool, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(52, 15)
	b.add_theme_font_size_override("font_size", 9)
	b.pressed.connect(action)
	return b

func _action_btn(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(func():
		Audio.sfx("click")
		action.call())
	return b

# ---- hover descriptions (original rollOver texts, reskinned) ----
func _hover_weapon(q: int) -> void:
	desc.text = "Buy the %s. Clip of %d, damage %d." % [Globals.WEAPONS[q][0], Globals.WEAPONS[q][2], Globals.WEAPONS[q][4]]
func _hover_weapon_main(q: int) -> void:
	desc.text = "The %s is now your main weapon." % Globals.WEAPONS[q][0]
func _hover_weapon_alt(q: int) -> void:
	desc.text = "The %s is now your alternate weapon.\nHold CTRL or SPACE to use it instead of your main weapon." % Globals.WEAPONS[q][0]
func _hover_defense_buy(q: int) -> void:
	desc.text = "Buy %s to strengthen your defenses." % Globals.DEFENSES[q][0]
func _hover_defense_repair(q: int) -> void:
	desc.text = "Repair your %s." % Globals.DEFENSES[q][0]

func _process(_d: float) -> void:
	if money_label:
		money_label.text = "$ %d" % int(Globals.ar_player[Globals.PMON])




