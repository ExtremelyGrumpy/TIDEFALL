extends Control
## Title screen â€” new game / continue / instructions / options.

var main: Node = null
var panel: Control = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# original title screen art (char 880, frame with the title fully lit)
	var art := TextureRect.new()
	art.texture = load("res://original/art/title_25.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.stretch_mode = TextureRect.STRETCH_KEEP
	add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.2)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_build()

func _build() -> void:
	if panel:
		panel.queue_free()
	panel = VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(360, 0)
	panel.add_theme_constant_override("separation", 10)
	panel.position = Vector2(275 - 180, 60)
	add_child(panel)

	var title := Label.new()
	title.text = "T I D E F A L L"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color("e6f2ee"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)

	var sub := Label.new()
	sub.text = "the deep ones climb for the cliffhouse"
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color("7df2c0"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(sub)

	panel.add_child(_spacer(14))
	_btn("NEW SIEGE", func(): main.start_new_game())
	if Globals.has_save():
		_btn("CONTINUE LAST STAND", func(): main.continue_game())
	_btn("INSTRUCTIONS", _show_instructions)
	_btn("OPTIONS", _show_options)

	var hint := Label.new()
	hint.text = "a logic-faithful reskin of \"All Hallow's Eve\" (2004, Skip Ernst / Seawana)"
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(_spacer(20))
	panel.add_child(hint)

func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

func _btn(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func():
		Audio.sfx("click")
		action.call())
	panel.add_child(b)
	return b

func _show_instructions() -> void:
	_build_info(
		"HOW TO DEFEND THE CLIFFHOUSE\n\n" +
		"- Sea creatures wade from the surf toward your boathouse door.\n" +
		"- CLICK a creature to fire. Head hits count 1.5x, tail 0.3x.\n" +
		"- Hold CTRL or SPACE to fire your alternate weapon.\n" +
		"- Clips refill on their own when empty; bigger guns reload slower.\n" +
		"- Survive the assault, then spend your coin in the upkeep shed:\n" +
		"  buy weapons, raise walls, lay urchin beds and sea mines.\n" +
		"- If the boathouse falls, the deep takes you.\n" +
		"- Keep the fisherman alive. Do not click him.\n")
	Globals.opt_detail = Globals.opt_detail  # no-op; keep options untouched

func _show_options() -> void:
	if panel:
		panel.queue_free()
	panel = VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(360, 0)
	panel.position = Vector2(275 - 180, 60)
	add_child(panel)
	var t := Label.new()
	t.text = "OPTIONS"
	t.add_theme_font_size_override("font_size", 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(t)
	panel.add_child(_spacer(8))

	for d in 3:
		var diff := d + 1
		var b := Button.new()
		b.text = "DIFFICULTY: %s%s" % [Globals.DIFF_NAMES[diff], "  (chosen)" if Globals.opt_difficulty == diff else ""]
		b.custom_minimum_size = Vector2(0, 32)
		b.pressed.connect(func():
			Audio.sfx("click")
			Globals.opt_difficulty = diff
			Globals.save_options()
			_show_options())
		panel.add_child(b)

	var det := Button.new()
	det.text = "DETAIL: %s" % ("COMPLEX (waves, drifting sky)" if Globals.opt_detail == 2 else "SIMPLE")
	det.custom_minimum_size = Vector2(0, 32)
	det.pressed.connect(func():
		Audio.sfx("click")
		Globals.opt_detail = 2 if Globals.opt_detail == 1 else 1
		Globals.save_options()
		_show_options())
	panel.add_child(det)

	var qual := Button.new()
	qual.text = "QUALITY: %s" % ["LOW", "MEDIUM", "HIGH"][clampi(Globals.opt_quality, 0, 2)]
	qual.custom_minimum_size = Vector2(0, 32)
	qual.pressed.connect(func():
		Audio.sfx("click")
		Globals.opt_quality = (Globals.opt_quality + 1) % 3
		Globals.apply_quality()
		Globals.save_options()
		_show_options())
	panel.add_child(qual)

	var mus := Button.new()
	mus.text = "MUSIC: %s" % ("ON" if Globals.gbl_sound_music == 1 else "OFF")
	mus.custom_minimum_size = Vector2(0, 32)
	mus.pressed.connect(func():
		Globals.gbl_sound_music = 1 if Globals.gbl_sound_music == 0 else 0
		Globals.save_options()
		_show_options())
	panel.add_child(mus)

	var sfx := Button.new()
	sfx.text = "SOUND: %s" % ("ON" if Globals.gbl_sound_effects == 1 else "OFF")
	sfx.custom_minimum_size = Vector2(0, 32)
	sfx.pressed.connect(func():
		Globals.gbl_sound_effects = 1 if Globals.gbl_sound_effects == 0 else 0
		Globals.save_options()
		Audio.sfx("click")
		_show_options())
	panel.add_child(sfx)

	panel.add_child(_spacer(8))
	_btn("BACK", _build)

func _build_info(text: String) -> void:
	if panel:
		panel.queue_free()
	panel = VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(460, 0)
	panel.position = Vector2(275 - 230, 40)
	add_child(panel)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color("e6f2ee"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(l)
	panel.add_child(_spacer(10))
	_btn("BACK", _build)


