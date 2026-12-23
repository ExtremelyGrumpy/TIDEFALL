"""Verify the new layout: tower center-top, fisherman on gallery, smaller creatures."""
from PIL import Image
im = Image.open(r"C:\Users\Anthony\Documents\Default Project\tidefall\_shots\2_game.png").convert("RGB")

def region(x0, y0, x1, y1):
    return im.crop((x0, y0, x1, y1))

def count_if(box, pred):
    return sum(1 for p in box.getdata() if pred(p))

# tower trunk should be light grey/white with red bands, x 208-272, y 118-236
trunk = region(215, 125, 265, 225)
light = count_if(trunk, lambda p: p[0] > 170 and p[1] > 170 and p[2] > 170)
red = count_if(trunk, lambda p: p[0] > 130 and p[1] < 90 and p[2] < 90)
print(f"tower trunk: light_px={light} red_band_px={red} (expect both > 200)")

# lamp room glow around y 62-84, x 222-258
lamp = region(224, 64, 256, 82)
warm = count_if(lamp, lambda p: p[0] > 200 and p[1] > 170 and p[2] < 140)
print(f"lamp glow px={warm} (expect > 200)")

# gallery/railing zone y 96-116
gal = region(210, 96, 270, 116)
deck = count_if(gal, lambda p: p[0] > 45 and p[0] < 120 and abs(p[0]-p[2]) < 40 and p[2] > p[0])
print(f"gallery deck px={deck} (expect > 300)")

# creature sizes: bounding box of non-background colors in bottom band
band = region(0, 340, 550, 400)
big = count_if(band, lambda p: (p[0] > 140 and 60 < p[1] < 130 and p[2] < 80) or (80 < p[0] < 140 and 50 < p[1] < 110 and p[2] > 120))
print(f"creature pixels in surf band: {big} (smaller figures than before)")

# ocean band should start ~385
oc = im.getpixel((30, 392)); be = im.getpixel((30, 370))
print(f"beach(30,370)={be} ocean(30,392)={oc}")
