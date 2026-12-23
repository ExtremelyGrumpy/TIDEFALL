# TIDEFALL

**A complete Godot 4 reskin of *All Hallow's Eve* (2004, Skip Ernst / Seawana) — same logic, new world.**

Instead of zombies shambling toward a house, **sea creatures wade out of the ocean**
and climb the shore toward your **boathouse at the base of a towering ocean cliff**,
under a lighthouse whose beam sweeps the dusk.

Everything is reskinned — art, sounds, names, theme — while the engine is a
frame-faithful port of the reverse-engineered original (see the sibling
`rev_allhallows` teardown / ALL-HALLOWS repo).

## Run it

Open the folder in **Godot 4.3+** and press Play, or:

```powershell
godot --path .
```

## What carried over (logic 1:1)

- **9 sea creatures** (Shore Skitter → Abyssal Titan) with the original stat table
  `[points, hp/money, defense damage, speed, size]` and spawn scaling
  (they rise huge from the surf, shrinking as they close the distance)
- **7-part hitzone combat**: head ×1.5, body ×1.0, legs ×0.75, arms ×0.4, tail ×0.3
- **9 weapons**: Slingshot, Flintlock, Blunderbuss, Harpoon Pistol, Whaling Gun,
  Long Rifle, Gatling Harpoon, Seafire Jug (fire pools), Depth Charge (blasts)
- **10 defenses**: Boathouse, Plank Shutters, Sandbags, Driftwood Barricade,
  Fisher's Net, Razor Kelp, Iron Tidal Gate, Urchin Bed, Sea Mines, Repair Crabs
  (incl. the exact attack-priority ladder 6→0 and zone weapons)
- **Wave math**: `timer = 1000 + level×20×difficulty` frames at a fixed 30 Hz tick,
  spawn rate `max(5-d, 40-level×d + rnd×(90-2×level))`, type unlock
  `min(ceil(level/(5-d)), 9)`
- **Economy**: kill pays `hp × (4 − difficulty)`, repair costs `ceil((max−cur)/2)`
  with partial repair, upkeep shed between assaults, save/load
- **Campaign**: win at `35 − 5×difficulty` levels (Easy 30 / Normal 25 / Hard 20)
- **Sea mist** thickens 5%/level (the original's fog)
- **The easter egg**: click the fisherman while holding a gun. Don't.

## What's new (reskin)

- All art drawn procedurally in GDScript (`_draw`): cliff, lighthouse with
  sweeping beam, animated surf, moon & stars, 9 distinct creature silhouettes
  (crab, eel-man, angler, squid-man, shark-man, deep one, leviathan, titan…)
- All 50 audio cues synthesized from scratch (`tools/gen_audio.py` → `audio/*.wav`):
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

- Original game & design: **All Hallow's Eve** © 2004 Skip Ernst / Seawana
- Reverse engineering: JPEXS FFDec teardown of the FlashArch archive copy
- This port: GDScript reimplementation, no original assets used
