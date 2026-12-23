from PIL import Image
im = Image.open(r"C:\Users\Anthony\Documents\Default Project\tidefall\_shots\2_game.png").convert("RGB")
print("size:", im.size)
# coarse 11x8 grid sample
for gy in range(8):
    row = []
    for gx in range(11):
        x = int((gx + 0.5) * im.size[0] / 11)
        y = int((gy + 0.5) * im.size[1] / 8)
        row.append(str(im.getpixel((x, y))))
    print(" ".join(row))
