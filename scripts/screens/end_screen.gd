extends Control
## Game over & victory â€” port of sprites 852/869 + tally (set_tally_values).

var main: Node = null
var is_win := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := preload("res://scripts/world/background.gd").new()
	# (original title art is layered by the shade below; keep the world bg)
	bg.detail = Globals.opt_detail
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.62 if not is_win else 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var p: Array = Globals.ar_player
	var sum_up := ""
	if is_win:
		sum_up = "THE TIDE IS BROKEN\n\nThe last creature sinks back into the dark.\nThe cliffhouse stands. The lantern still burns."
	else:
		if Globals.gbl_suicide == 1:
			sum_up = "Your own shot silences the shore.\nThe deep takes what remains of you."
		else:
			sum_up = "The creatures shatter the boathouse,\noverpower you,\nand drag you beneath the waves."

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(500, 0)
	box.position = Vector2(275 - 250, 70)
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	var title := Label.new()
	title.text = "VICTORY" if is_win else "THE TIDE PREVAILS"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("7df2c0") if is_win else Color("d84a3a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var body := Label.new()
	body.text = sum_up
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color("e6f2ee"))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)

	var tallies := Label.new()
	tallies.text = "\nAssaults survived: %d of %d\nKills this siege: %d\nPoints: %d\nBest money held: $%d" % [
		Globals.gbl_level, Globals.win_levels(), int(p[Globals.PGKL]), int(p[Globals.PPTS]), Globals.gbl_money_max]
	tallies.add_theme_font_size_override("font_size", 13)
	tallies.add_theme_color_override("font_color", Color("bfe8dc"))
	tallies.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tallies)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_action(row, "TRY AGAIN", func(): main.start_new_game())
	_action(row, "TITLE", func(): main.goto_title())

func _action(parent: Control, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 42)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func():
		Audio.sfx("click")
		action.call())
	parent.add_child(b)


