extends Control
## Preloader — faithful port of frame 3 (preloader_loop):
##   percent = ceil(loaded/total*100); loader stone fill = percent;
##   darkness._alpha = percent; loop until loaded, then title.
## The percent is REAL: it tracks threaded resource loading of all audio.

var main: Node = null
var percent := 0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Audio.begin_threaded_load()

func _process(_d: float) -> void:
	percent = int(ceil(Audio.load_progress() * 100.0))
	queue_redraw()
	if percent >= 100 and main.current == self:
		Audio.finish_load()
		main.goto_title()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	# darkness overlay: alpha follows percent exactly like the original
	draw_rect(Rect2(0, 0, 500, 400), Color(0, 0, 0, clampf(percent / 100.0, 0, 1)))
	# the loader stone (reskinned loader_stone)
	var centre := Vector2(250, 200)
	draw_circle(centre, 64, Color("2a323c"))
	draw_circle(centre + Vector2(-6, -8), 56, Color("3a4450"))
	draw_arc(centre, 64, 0, TAU, 40, Color("556270"), 2.0)
	# percent fill: shadow + highlight rings (percent_shadow / percent_highlight)
	draw_arc(centre, 44, -PI / 2, -PI / 2 + TAU * percent / 100.0, 40, Color("1d4a5e"), 10.0)
	draw_arc(centre, 44, -PI / 2, -PI / 2 + TAU * percent / 100.0, 40, Color("7df2c0"), 6.0)
	draw_string(font, centre + Vector2(-22, 6), "%d%%" % percent, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("e6f2ee"))
	draw_string(font, centre + Vector2(-70, 92), "the tide is rising...", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("bfe8dc"))
