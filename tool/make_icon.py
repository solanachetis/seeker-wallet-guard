import sys
from PIL import Image, ImageDraw
S = 1024
bg = (16, 42, 36, 255)        # dark teal, matches the app
teal = (126, 214, 190, 255)   # app accent
white = (240, 248, 245, 255)
img = Image.new("RGBA", (S, S), bg)
d = ImageDraw.Draw(img)
# shield
cx = S / 2
top, bottom, half = 190, 860, 300
pts = [(cx, top), (cx + half, top + 90), (cx + half, 520), (cx, bottom), (cx - half, 520), (cx - half, top + 90)]
d.polygon(pts, fill=teal)
inner = [(cx, top + 48), (cx + half - 44, top + 118), (cx + half - 44, 512), (cx, bottom - 62), (cx - half + 44, 512), (cx - half + 44, top + 118)]
d.polygon(inner, fill=bg)
# magnifying glass
r, ring = 120, 34
mx, my = cx - 30, 470
d.ellipse([mx - r, my - r, mx + r, my + r], outline=white, width=ring)
d.line([(mx + r * 0.68, my + r * 0.68), (mx + r * 1.55, my + r * 1.55)], fill=white, width=ring + 8)
out = sys.argv[1]
img.save(out + "/icon_1024.png")
img.resize((512, 512), Image.LANCZOS).save(out + "/icon_512.png")
for name, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    img.resize((px, px), Image.LANCZOS).save(f"{out}/ic_launcher_{name}.png")
