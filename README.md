# TIDEFALL

**A complete Godot 4 reskin of *All Hallow's Eve* (2004, Skip Ernst / Seawana) â€” same logic, new world.**

Instead of zombies shambling toward a house, **sea creatures wade out of the ocean**
and climb the shore toward your **boathouse at the base of a towering ocean cliff**,
under a lighthouse whose beam sweeps the dusk.

Everything is reskinned â€” art, sounds, names, theme â€” while the engine is a
frame-faithful port of the reverse-engineered original (see the sibling
`rev_allhallows` teardown / ALL-HALLOWS repo).

## Run it

Open the folder in **Godot 4.3+** and press Play (stage is the original's exact 500x400, 2x window), or:

```powershell
godot --path .
```

## What carried over (logic 1:1)

- **9 sea creatures** (Shore Skitter â†’ Abyssal Titan) with the original stat table
  `[points, hp/money, defense damage, speed, size]` and spawn scaling
  (they rise huge from the surf, shrinking as they close the distance)
- **7-part hitzone combat**: head Ã—1.5, body Ã—1.0, legs Ã—0.75, arms Ã—0.4, tail Ã—0.3
- **9 weapons**: Slingshot, Flintlock, Blunderbuss, Harpoon Pistol, Whaling Gun,
  Long Rifle, Gatling Harpoon, Seafire Jug (fire pools), Depth Charge (blasts)
- **10 defenses**: Boathouse, Plank Shutters, Sandbags, Driftwood Barricade,
  Fisher's Net, Razor Kelp, Iron Tidal Gate, Urchin Bed, Sea Mines, Repair Crabs
  (incl. the exact attack-priority ladder 6â†’0 and zone weapons)
- **Wave math**: `timer = 1000 + levelÃ—20Ã—difficulty` frames at a fixed 30 Hz tick,
  spawn rate `max(5-d, 40-levelÃ—d + rndÃ—(90-2Ã—level))`, type unlock
  `min(ceil(level/(5-d)), 9)`
- **Economy**: kill pays `hp Ã— (4 âˆ’ difficulty)`, repair costs `ceil((maxâˆ’cur)/2)`
  with partial repair, upkeep shed between assaults, save/load
- **Campaign**: win at `35 âˆ’ 5Ã—difficulty` levels (Easy 30 / Normal 25 / Hard 20)
- **Sea mist** thickens 5%/level (the original's fog)
- **The easter egg**: click the fisherman while holding a gun. Don't.

## What's new (reskin)

- All art drawn procedurally in GDScript (`_draw`): cliff, lighthouse with
  sweeping beam, animated surf, moon & stars, 9 distinct creature silhouettes
  (crab, eel-man, angler, squid-man, shark-man, deep one, leviathan, titanâ€¦)
- All 50 audio cues synthesized from scratch (`tools/gen_audio.py` â†’ `audio/*.wav`):
  per-weapon shots/reloads, 9 creature voices, splashes, seafire crackle,
  mines, and 5 music loops (title / upkeep / battle / dirge / fanfare)

## Dev tools

```powershell
godot --headless --path . -- --smoke         # 11-assertion logic test
godot --headless --path . -- --smoke --soak  # + 9 skins, 600 ticks, win path
godot --path . -- --shots                    # screenshot capture to _shots/
python tools/gen_audio.py                    # regenerate all audio
```

## Credits

- Original game & design: **All Hallow's Eve** Â© 2004 Skip Ernst / Seawana
- Reverse engineering: JPEXS FFDec teardown of the FlashArch archive copy
- This port: GDScript reimplementation, no original assets used

