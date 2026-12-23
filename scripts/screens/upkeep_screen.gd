extends Control
## Upkeep shed â€” port of the original shop (frame 165 + buttons 766/772/782/786/794):
## buy weapons/defenses, repair walls, assign main/alt weapons, save game.

var main: Node = null
var desc: Label
var grid: Control
var money_label: Label
var ui_root: Control = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := preload("res://scripts/world/background.gd").new()
	bg.detail = 0
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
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
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.position = Vector2(20, 8)
	root.add_theme_constant_override("separation", 4)
	ui_root.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "UPKEEP SHED"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("7df2c0"))
	head.add_child(title)
	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 20)
	money_label.add_theme_color_override("font_color", Color("ffe9a8"))
	head.add_child(money_label)
	var tally := Label.new()
	tally.text = "  next assault #%d of %d   |   game kills %d" % [
		Globals.gbl_level + 1, Globals.win_levels(), Globals.ar_player[Globals.PGKL]]
	tally.add_theme_font_size_override("font_size", 12)
	tally.add_theme_color_override("font_color", Color("bfe8dc"))
	head.add_child(tally)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	root.add_child(cols)

	# ---- weapons column ----
	var wc := VBoxContainer.new()
	wc.add_theme_constant_override("separation", 2)
	cols.add_child(wc)
	wc.add_child(_header("WEAPONS", "cost | clip | dmg"))
	for q in 9:
		wc.add_child(_weapon_row(q))

	# ---- defenses column ----
	var dc := VBoxContainer.new()
	dc.add_theme_constant_override("separation", 2)
	cols.add_child(dc)
	dc.add_child(_header("DEFENSES", "power | cost"))
	for q in 10:
		dc.add_child(_defense_row(q))

	# ---- description + actions ----
	desc = Label.new()
	desc.text = ""
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("bfe8dc"))
	desc.custom_minimum_size = Vector2(1050, 44)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(desc)

	var actions := HBoxContainer.new()
	root.add_child(actions)
	actions.add_child(_action_btn("SAVE GAME", func():
		Globals.save_game()
		Audio.sfx("save_chime")
		desc.text = "Your game has been saved."))
	actions.add_child(_action_btn("BEGIN ASSAULT %d" % (Globals.gbl_level + 1), func():
		Audio.sfx("level_up")
		main._start_level()))
	var note := Label.new()
	note.text = "the tide rises..."
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
	actions.add_child(note)

func _header(txt: String, cols: String) -> Control:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color("e6f2ee"))
	l.custom_minimum_size = Vector2(190, 0)
	h.add_child(l)
	var r := Label.new()
	r.text = cols
	r.add_theme_font_size_override("font_size", 10)
	r.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
	h.add_child(r)
	return h

func _weapon_row(q: int) -> Control:
	var w: Array = Globals.WEAPONS[q]
	var owned: bool = Globals.ar_player[Globals.PW0 + q] != -1
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var name_l := Label.new()
	name_l.text = w[0]
	name_l.custom_minimum_size = Vector2(150, 0)
	name_l.add_theme_font_size_override("font_size", 12)
	name_l.add_theme_color_override("font_color", Color("e6f2ee") if owned else Color(1, 1, 1, 0.45))
	row.add_child(name_l)
	var stats := Label.new()
	stats.text = "$%d | %d | %d" % [w[1], w[2], w[4]]
	stats.custom_minimum_size = Vector2(110, 0)
	stats.add_theme_font_size_override("font_size", 11)
	stats.add_theme_color_override("font_color", Color("ffe9a8"))
	row.add_child(stats)
	var affordable: bool = Globals.ar_player[Globals.PMON] >= w[1]
	var buy := _mini_btn("BUY" if not owned else "OWNED", not owned and affordable, func():
		# original button 782 (UI gate is the affordability check, kept verbatim)
		Audio.sfx("buy")
		Globals.ar_player[Globals.PMON] -= w[1]
		Globals.ar_player[Globals.PW0 + q] = w[2]
		_hover_weapon(q))
	buy.tooltip_text = "Buy the %s." % w[0]
	row.add_child(buy)
	var main_b := _mini_btn("MAIN", owned and Globals.ar_player[Globals.PWP1] != q, func():
		# original button 794
		Audio.sfx("click")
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
		Audio.sfx("click")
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
	row.add_theme_constant_override("separation", 4)
	var name_l := Label.new()
	name_l.text = d[0]
	name_l.custom_minimum_size = Vector2(150, 0)
	name_l.add_theme_font_size_override("font_size", 12)
	name_l.add_theme_color_override("font_color", Color("e6f2ee") if cur != -1 else Color(1, 1, 1, 0.45))
	row.add_child(name_l)
	var stats := Label.new()
	if cur != -1:
		stats.text = "%d | repair $%d" % [int(ceil(cur)), Globals.repair_cost(q)]
	else:
		stats.text = "+%d | $%d" % [d[2], d[1]]
	stats.custom_minimum_size = Vector2(150, 0)
	stats.add_theme_font_size_override("font_size", 11)
	stats.add_theme_color_override("font_color", Color("ffe9a8"))
	row.add_child(stats)

	if cur == -1:
		var affordable: bool = p[Globals.PMON] >= d[1]
		var buy := _mini_btn("BUY", affordable, func():
			# original button 766
			Audio.sfx("buy")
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
			Audio.sfx("repair")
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
		var ok := _mini_btn("OK", false, func(): pass)
		row.add_child(ok)
	return row

func _mini_btn(text: String, enabled: bool, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(64, 22)
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(action)
	return b

func _action_btn(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 15)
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

