extends Node2D
## Background = the ORIGINAL background_image (char 84) flattened frame,
## placed exactly where the original places it (250,175). Complex/simple mode
## per opt_detail, like the original's gotoAndStop("complex"/"simple").
## The sea mist replicates foreground_top.fog (alpha = level * 5).

const ART := "res://original/art/"

var detail := 1
var _t := 0.0

func _ready() -> void:
	position = Vector2(250, 175)
	var bg := Sprite2D.new()
	bg.texture = load(ART + ("background_2.png" if detail >= 1 else "background_4.png"))
	bg.centered = false
	bg.offset = Vector2(-488, -269)  # bg origin (0,0) sits at PNG pixel (488,269)
	add_child(bg)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# sea mist over the field (original fog alpha = gbl_level * 5)
	var a := clampf(Globals.gbl_level * 5.0 / 100.0, 0, 1) if Globals.gbl_game_mode == "game" else 0.0
	if a > 0:
		for i in 5:
			draw_rect(Rect2(-250, -40 + i * 80, 500, 90), Color(0.75, 0.85, 0.88, (0.10 - i * 0.015) * a))
