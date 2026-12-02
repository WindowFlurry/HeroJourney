from PIL import Image, ImageDraw
import math, random

random.seed(77)
W, H = 1600, 1000
CX, CY = 800, 500
RX, RY = 700.0, 400.0


def island_points(n=96):
    pts = []
    for i in range(n):
        a = math.tau * i / n
        rx = RX + math.sin(a * 5.0) * 38.0
        ry = RY + math.cos(a * 3.0) * 28.0
        pts.append((CX + math.cos(a) * rx, CY + math.sin(a) * ry))
    return pts


img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
pts = island_points()
# island body / rim
d.polygon(pts, fill=(18, 13, 19, 255))
# rim ridge
inner = []
for i, (x, y) in enumerate(pts):
    dx, dy = x - CX, y - CY
    scale = 0.94
    inner.append((CX + dx * scale, CY + dy * scale))
d.polygon(inner, fill=(29, 20, 27, 255))
# outer dark outline
d.line(pts + [pts[0]], fill=(68, 36, 48, 255), width=10, joint="curve")
# ash flats
d.ellipse((310, 300, 830, 760), fill=(31, 23, 31, 255))
d.ellipse((690, 250, 1270, 730), fill=(28, 21, 29, 255))
# caldera depression
d.ellipse((450, 270, 1150, 790), fill=(25, 16, 20, 255), outline=(58, 26, 29, 255), width=5)
d.ellipse((505, 305, 1095, 755), fill=(14, 10, 13, 255), outline=(75, 31, 28, 255), width=4)
# lava lake
d.ellipse((620, 385, 980, 665), fill=(92, 24, 14, 255))
d.ellipse((655, 410, 945, 640), fill=(180, 47, 17, 255))
d.ellipse((700, 435, 900, 610), fill=(255, 94, 25, 255))
d.ellipse((745, 465, 855, 570), fill=(255, 196, 68, 255))
# lava cracks
for start, end, width in [
    ((760, 520), (520, 340), 5), ((820, 535), (1100, 350), 4),
    ((720, 570), (410, 690), 4), ((880, 560), (1200, 690), 5),
    ((790, 600), (650, 790), 3), ((800, 500), (800, 300), 3),
]:
    d.line([start, end], fill=(45, 14, 11, 255), width=width + 3)
    d.line([start, end], fill=(196, 51, 17, 255), width=width)
    d.line([start, end], fill=(255, 139, 39, 255), width=max(1, width // 2))
# rock ridges / obsidian chunks
for i in range(90):
    a = random.random() * math.tau
    rad = random.uniform(0.35, 0.95)
    x = CX + math.cos(a) * RX * rad
    y = CY + math.sin(a) * RY * rad
    if (x - CX) ** 2 / 300 ** 2 + (y - CY) ** 2 / 190 ** 2 < 1.0:
        continue
    w = random.randint(8, 34)
    h = random.randint(5, 20)
    d.polygon([(x - w, y + h), (x - w * 0.4, y - h), (x + w * 0.5, y - h * 0.6),
               (x + w, y + h)], fill=random.choice([
                   (36, 26, 38, 255), (48, 31, 43, 255), (24, 18, 25, 255)
               ]))
# ash specks
for i in range(420):
    a = random.random() * math.tau
    rad = random.uniform(0.12, 0.98)
    x = CX + math.cos(a) * RX * rad
    y = CY + math.sin(a) * RY * rad
    if (x - CX) ** 2 / 300 ** 2 + (y - CY) ** 2 / 190 ** 2 < 1.0:
        continue
    if random.random() < 0.3:
        color = (115, 43, 32, 130)
    else:
        color = (96, 78, 91, 100)
    d.rectangle((x, y, x + random.randint(1, 3), y + random.randint(1, 2)), fill=color)
# small ember glints
for i in range(32):
    a = random.random() * math.tau
    rad = random.uniform(0.2, 0.9)
    x = CX + math.cos(a) * RX * rad
    y = CY + math.sin(a) * RY * rad
    d.rectangle((x, y, x + 2, y + 2), fill=(255, 105, 31, 180))
# edge highlights
for i in range(0, len(pts), 3):
    x, y = pts[i]
    d.line([(x, y), (x + random.randint(-10, 10), y + random.randint(-10, 10))],
           fill=(88, 47, 59, 90), width=1)
img.save("graphics/boss/final_island_ground.png")
print("ground", img.size)

# obsidian pillar
p = Image.new("RGBA", (48, 120), (0, 0, 0, 0))
pd = ImageDraw.Draw(p)
pd.polygon([(9, 112), (14, 43), (23, 8), (32, 37), (39, 112)], fill=(14, 10, 16, 255))
pd.polygon([(12, 108), (17, 46), (23, 18), (29, 43), (35, 108)], fill=(37, 26, 43, 255))
pd.polygon([(18, 104), (21, 48), (23, 27), (27, 50), (30, 104)], fill=(58, 39, 66, 255))
pd.line([(23, 34), (23, 95)], fill=(120, 44, 96, 255), width=2)
pd.line([(19, 66), (26, 73)], fill=(196, 63, 45, 255), width=2)
pd.line([(25, 86), (30, 92)], fill=(196, 63, 45, 255), width=2)
pd.ellipse((11, 107, 37, 118), fill=(8, 6, 9, 180))
p.save("graphics/boss/obsidian_pillar.png")
print("pillar", p.size)

# small obsidian shard
s = Image.new("RGBA", (40, 56), (0, 0, 0, 0))
sd = ImageDraw.Draw(s)
sd.polygon([(5, 50), (10, 18), (22, 5), (33, 21), (36, 50)], fill=(13, 10, 15, 255))
sd.polygon([(9, 47), (13, 21), (22, 11), (30, 24), (32, 47)], fill=(40, 28, 49, 255))
sd.line([(20, 20), (20, 43)], fill=(116, 49, 102, 255), width=2)
sd.line([(16, 35), (25, 39)], fill=(188, 61, 42, 255), width=2)
sd.ellipse((6, 46, 35, 55), fill=(8, 6, 9, 160))
s.save("graphics/boss/obsidian_shard.png")
print("shard", s.size)
