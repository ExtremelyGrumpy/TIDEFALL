"""Pixel-level sanity check of the captured screenshots."""
from PIL import Image
import os

SHOTS = r"C:\Users\Anthony\Documents\Default Project\tidefall\_shots"

def avg(im, box):
    px = im.crop(box).resize((1, 1), Image.BILINEAR).getpixel((0, 0))
    return px[:3]

for name in ["1_title", "2_game", "3_upkeep", "4_gameover"]:
    p = os.path.join(SHOTS, name + ".png")
    im = Image.open(p).convert("RGB")
    w, h = im.size
    top = avg(im, (0, 0, w, h // 8))          # sky
    mid = avg(im, (0, int(h*0.45), w, int(h*0.55)))  # defenses/creatures band
    bot = avg(im, (0, int(h*0.88), w, h))     # ocean
    colors = im.getcolors(maxcolors=200000)
    print(f"{name}: {w}x{h} sky={top} mid={mid} ocean={bot} distinct_colors={len(colors)}")

# creature presence: count orange-ish (crab) + purple (squid) pixels in game shot
im = Image.open(os.path.join(SHOTS, "2_game.png")).convert("RGB")
orange = purple = green = white = 0
for r, g, b in im.getdata():
    if r > 140 and 60 < g < 130 and b < 80: orange += 1
    if 80 < r < 140 and 50 < g < 110 and b > 120: purple += 1
    if g > 200 and b > 170 and r < 150: green += 1
    if r > 240 and g > 240 and b > 240: white += 1
print(f"2_game: crab_orange={orange} squid_purple={purple} seafire_green={green} foam_white={white}")
