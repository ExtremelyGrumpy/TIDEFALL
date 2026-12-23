import io

p = r"C:\Users\Anthony\Documents\Default Project\tidefall\scripts\dev\smoke_test.gd"
c = io.open(p, encoding="utf-8").read()
old = (
    "\te = _force_enemy(game)\n"
    "\te.position = Vector2(240, 262)\n"
    "\tvar m0: float = Globals.ar_player[Globals.PD0 + 8]\n"
    "\tfor i in 30:\n"
    "\t\tif Globals.ar_player[Globals.PD0 + 8] < m0:\n"
    "\t\t\tbreak\n"
    "\t\te.position = Vector2(240, 262)\n"
    "\t\tif i == 0:\n"
    "\t\t\tprint(\"SMOKE DBG feet=\", e.feet_global(), \" in_mine=\", game.MINE_RECT.has_point(e.feet_global()), \" mines=\", Globals.ar_player[Globals.PD0 + 8])\n"
    "\t\tgame._tick()"
)
new = (
    "\te = _force_enemy(game)\n"
    "\te.position = Vector2(240, 270)\n"
    "\tvar m0: float = Globals.ar_player[Globals.PD0 + 8]\n"
    "\tfor i in 40:\n"
    "\t\tif Globals.ar_player[Globals.PD0 + 8] < m0:\n"
    "\t\t\tbreak\n"
    "\t\tgame._tick()"
)
assert old in c, "pattern not found"
c = c.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(c)
print("patched")
