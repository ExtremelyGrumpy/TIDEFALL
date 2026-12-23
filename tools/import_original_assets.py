"""Copy the ORIGINAL All Hallow's Eve assets (from the FFDec export) into the
Godot project with semantic names."""
import os, shutil, struct

SRC = r"C:\Users\Anthony\Documents\Default Project\rev_allhallows\export_assets"
DST = r"C:\Users\Anthony\Documents\Default Project\tidefall\original"
os.makedirs(os.path.join(DST, "art"), exist_ok=True)
os.makedirs(os.path.join(DST, "audio"), exist_ok=True)

def copy_frames(char, out_name, frames=None):
    src = os.path.join(SRC, f"DefineSprite_{char}")
    if not os.path.isdir(src):
        print("MISSING folder", char); return
    pngs = sorted([f for f in os.listdir(src) if f.endswith(".png")], key=lambda s: int(os.path.splitext(s)[0]))
    for i, f in enumerate(pngs, 1):
        if frames and i not in frames: continue
        shutil.copy(os.path.join(src, f), os.path.join(DST, "art", f"{out_name}_{i}.png"))

def copy_mp3(char, out_name):
    src = os.path.join(SRC, "sounds", f"{char}.mp3")
    alt = os.path.join(SRC, f"{char}.mp3")
    p = src if os.path.exists(src) else (alt if os.path.exists(alt) else None)
    if p is None:
        print("MISSING mp3", char); return
    shutil.copy(p, os.path.join(DST, "audio", f"{out_name}.mp3"))

# ---- art ----
copy_frames(84, "background")            # 4 frames: complex x2, simple x2
copy_frames(93, "mansion")               # 2 frames
for char, nm in [(276, "defense1"), (280, "defense2"), (283, "defense3"), (287, "defense4"),
                 (291, "defense5"), (297, "defense6"), (268, "defense7"), (271, "defense8")]:
    copy_frames(char, nm)
copy_frames(300, "defbar")
copy_frames(319, "player")               # 3 frames: aim/left/right
copy_frames(634, "cursor")
for char, nm in [(525, "head"), (544, "body"), (551, "tail"), (369, "leg_left"),
                 (393, "leg_right"), (452, "arm_right"), (504, "arm_left")]:
    copy_frames(char, nm)                # 9 skins each
copy_frames(582, "blood")                # 25 frames
copy_frames(646, "muzzle")               # 21 frames (weapon w -> frame w*2+2)
copy_frames(628, "weapon_hud")
copy_frames(40, "loader_stone")
copy_frames(880, "title")                # title animation frames

# ---- audio (original mp3s, semantic names) ----
for i, ch in enumerate(range(636, 645)): copy_mp3(ch, f"fire_{i}")     # 9 weapons
copy_mp3(645, "mine_blast")
copy_mp3(648, "empty")
for i, ch in enumerate([651, 652, 653, 654, 655, 656, 657, 658]):
    copy_mp3(ch, f"reload_{i}")
for i, ch in enumerate(range(661, 668)): copy_mp3(ch, f"defense_break_{i}")
voices = {0: range(670, 677), 1: range(679, 685), 2: range(687, 694), 3: range(696, 700),
          4: range(702, 708), 5: range(710, 716), 6: range(718, 723), 7: [], 8: range(725, 731)}
for t, rng in voices.items():
    for i, ch in enumerate(rng):
        copy_mp3(ch, f"voice_{t}_{i}")
for i, ch in enumerate(range(732, 738)): copy_mp3(ch, f"hit_{i}")
copy_mp3(110, "music_title")
copy_mp3(111, "music_game_start")
copy_mp3(112, "music_upkeep")
copy_mp3(113, "music_game_over")
copy_mp3(116, "cue_weapon_buy")
copy_mp3(117, "cue_defense_buy")
copy_mp3(118, "cue_defense_repair")
copy_mp3(119, "cue_gun_select")

n_art = len(os.listdir(os.path.join(DST, "art")))
n_audio = len(os.listdir(os.path.join(DST, "audio")))
print(f"copied {n_art} art files, {n_audio} audio files")
