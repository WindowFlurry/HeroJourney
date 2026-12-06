"""Expanded Oathbreak Abbey concept: 2700x2100, overview + 3 regions."""

from __future__ import annotations
import os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_grayfir_concept as c

ROOT = c.ROOT
OUT = os.path.join(ROOT, "docs", "visual", "concept", "abbey")
A = os.path.join(ROOT, "graphics", "monastery")
W, H = 2700, 2100
PLAYER = c.assets["player"]
FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"
CREAM = (230, 224, 206)


def load(n):
    return Image.open(os.path.join(A, n)).convert("RGBA")


FLOOR = load("floor.png"); WALL = load("wall.png"); GRAVE = load("graveyard.png")
CARPET = load("carpet.png"); PILLAR = load("pillar.png"); PEW = load("pew.png")
CANDLE = load("candle.png"); TOMB = load("gravestone.png"); FENCE = load("iron_fence.png")
ALTAR = load("altar.png"); GLASS = load("stained_glass.png"); BANNER = load("banner.png")
DEAD = load("dead_tree.png"); RUBBLE = load("rubble.png"); RELIQUARY = load("reliquary.png")


def F(s, b=False):
    return ImageFont.truetype(FONT_B if b else FONT, s)


def text(d, xy, s, size=16, color=CREAM, bold=False, anchor="la"):
    d.text(xy, s, font=F(size, bold), fill=color, anchor=anchor)


def tiles(im, rect, strip, seed=0):
    x0, y0, x1, y1 = rect
    ts = 32
    cols = max(1, strip.width // 16)
    rnd = random.Random(seed)
    for y in range(y0, y1, ts):
        for x in range(x0, x1, ts):
            col = rnd.randrange(cols)
            cell = strip.crop((col*16, 0, col*16+16, 16)).resize((ts, ts), Image.NEAREST)
            im.alpha_composite(cell, (x, y))


def prop(im, spr, x, y, s=2.0, anchor="bottom"):
    spr = spr.resize((max(1, int(spr.width*s)), max(1, int(spr.height*s))), Image.NEAREST)
    px = int(x - spr.width/2)
    py = int(y - spr.height) if anchor == "bottom" else int(y - spr.height/2)
    im.alpha_composite(spr, (px, py))


def glow(im, x, y, r, color, a=100):
    lay = Image.new("RGBA", im.size, (0,0,0,0)); d = ImageDraw.Draw(lay)
    for i in range(6, 0, -1):
        rr = int(r*i/6)
        d.ellipse([x-rr,y-rr,x+rr,y+rr], fill=color+(int(a*(1-i/7)),))
    im.alpha_composite(lay.filter(ImageFilter.GaussianBlur(5)))


def candle(im, x, y):
    prop(im, CANDLE, x, y, 1.6)
    glow(im, x, y-14, 34, (255,170,76), 95)


def boss(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([x-18,y-64,x+18,y-24], fill=(34,36,38,255))
    d.polygon([(x-28,y-38),(x,y-78),(x+28,y-38),(x+20,y-8),(x-20,y-8)], fill=(43,45,48,255))
    d.line([(x+18,y-40),(x+58,y-90)], fill=(108,108,104,255), width=4)
    d.line([(x+58,y-90),(x+70,y-108)], fill=(150,148,138,255), width=2)
    d.ellipse([x-8,y-56,x+8,y-42], fill=(80,92,100,255))


def stele(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle([x-14,y-66,x+14,y], radius=5, fill=(64,74,82,255), outline=(110,126,132,255), width=1)
    d.ellipse([x-8,y-50,x+8,y-34], fill=(120,170,188,255))


def bell(im, x, y, r=22):
    d = ImageDraw.Draw(im, "RGBA")
    d.polygon([(x-r,y),(x-r+5,y-30),(x+r-5,y-30),(x+r,y)], fill=(128,98,56,255))
    d.rectangle([x-2,y-44,x+2,y-30], fill=(146,114,68,255))
    d.ellipse([x-9,y,x+9,y+7], fill=(78,60,38,255))
    d.line([(x,y-30),(x,y-52)], fill=(172,144,88,255), width=1)


def world():
    random.seed(2700)
    im = Image.new("RGBA", (W,H), (25,34,36,255)); d = ImageDraw.Draw(im,"RGBA")
    for _ in range(260):
        x,y=random.randint(0,W),random.randint(0,H)
        d.ellipse([x,y,x+random.randint(24,100),y+random.randint(8,32)],fill=(16,23,28,80))

    # south outer grave approach
    tiles(im,(300,1600,2400,2010),GRAVE,1001)
    tiles(im,(1080,1460,1620,1660),FLOOR,1002)
    for row in range(7):
        for col in range(19):
            if col in (9,10):
                continue
            prop(im,TOMB,410+col*105+random.randint(-7,7),1680+row*46,1.8)
    # mausoleums / statues
    for x in (430, 2250):
        d.rectangle([x-55,1660,x+55,1725],fill=(63,69,72,255)); d.polygon([(x-65,1660),(x,1625),(x+65,1660)],fill=(39,44,48,255))
        d.rectangle([x-16,1685,x+16,1725],fill=(28,33,36,255))
    for x in (760, 1950):
        prop(im,DEAD,x,1900,2.0)
    for x in (960, 1740):
        d.rectangle([x-8,1710,x+8,1760],fill=(113,116,108,255)); d.ellipse([x-12,1690,x+12,1720],fill=(139,139,128,255))
    for x in (360,2330): prop(im,DEAD,x,1660,2.4)
    for x in range(380,2350,90): prop(im,FENCE,x,1630,1.8)

    # west cloister garden
    tiles(im,(150,680,780,1260),FLOOR,1003)
    tiles(im,(300,820,620,1100),GRAVE,1004)
    d.ellipse([420,900,620,1080],fill=(43,70,68,255))
    d.ellipse([450,925,590,1055],fill=(68,106,102,255))
    for x,y in [(240,760),(700,760),(240,1180),(700,1180),(360,1000),(660,1000)]:
        d.ellipse([x-34,y-30,x+34,y+30],fill=(45,67,48,255))
        d.ellipse([x-30,y-27,x+30,y+24],fill=(61,86,58,255))
    for x,y in [(260,850),(700,850),(260,1100),(700,1100)]:
        d.rectangle([x-28,y-4,x+28,y+4],fill=(93,70,47,255))
    # hedges, flower beds, statuary around the fountain
    for r in [(180,720,760,748),(180,1192,760,1220),(180,720,208,1220),(732,720,760,1220)]:
        d.rectangle(r,fill=(48,72,52,255)); d.rectangle([r[0]+4,r[1]+4,r[2]-4,r[3]-4],fill=(61,88,62,255))
    for x,y in [(300,820),(620,820),(300,1160),(620,1160)]:
        d.ellipse([x-28,y-15,x+28,y+15],fill=(58,83,60,255))
        for i in range(4):
            d.ellipse([x-18+i*10,y-8,x-12+i*10,y-2],fill=(176,154,104,255))
    for x,y in [(250,960),(700,960),(250,1080),(700,1080)]:
        d.rectangle([x-6,y-20,x+6,y],fill=(92,94,88,255)); d.ellipse([x-9,y-32,x+9,y-16],fill=(132,134,124,255))
    candle(im, 360, 780); candle(im, 640, 1180)

    # central nave
    tiles(im,(780,680,1950,1260),FLOOR,1005)
    tiles(im,(1330,680,1370,1260),CARPET,1006)
    for y in range(760,1220,90):
        for x in (860,1050,1700,1890): prop(im,PILLAR,x,y+24,2.0)
    for y in range(800,1180,60):
        for x in (1120,1570): prop(im,PEW,x,y,2.0)
    prop(im,ALTAR,1350,1170,2.2)
    candle(im,1326,1152); candle(im,1374,1152)
    prop(im,GLASS,860,760,2.0); prop(im,GLASS,1870,760,2.0)
    prop(im,BANNER,980,780,1.6); prop(im,BANNER,1720,780,1.6)
    for y in (760,900,1040,1180):
        candle(im,1320,y); candle(im,1380,y)
    for x,y in [(900,1000),(1800,1000),(900,1120),(1800,1120)]:
        prop(im,PEW,x,y,1.8)

    # east bell defense room 520x420
    tiles(im,(1810,680,2330,1100),FLOOR,1007)
    for x in (1930,2070,2210):
        bell(im,x,820)
        d.line([(x,820),(x,1080)],fill=(92,76,52,255),width=2)
    prop(im,ALTAR,2070,1060,1.8)
    candle(im,2330,1080); candle(im,1850,700)
    for x in (1850, 2290):
        prop(im,PILLAR,x,760,2.0); prop(im,PILLAR,x,1000,2.0)
    prop(im,BANNER,1880,730,1.6); prop(im,BANNER,2260,730,1.6)
    prop(im,PEW,1930,1080,1.6); prop(im,PEW,2200,1080,1.6)
    prop(im,RELIQUARY,300,700,2.6)

    # north sanctum
    tiles(im,(650,200,2050,680),FLOOR,1008)
    tiles(im,(1330,300,1370,680),CARPET,1009)
    prop(im,ALTAR,1350,560,2.4)
    boss(im,1350,520); stele(im,1350,400); candle(im,1350,590)
    for x in (760,1940):
        prop(im,GLASS,x,380,2.4)
        prop(im,BANNER,x+70,380,1.8)
    for x in (780,1920): prop(im,DEAD,x,620,2.4)

    # outer walls
    for r in [(120,120,2580,150),(120,120,150,1980),(2550,120,2580,1980),
              (120,1950,1080,1980),(1620,1950,2580,1980),
              (650,200,780,230),(1950,200,2050,230),
              (780,680,820,1260),(650,680,700,1260),
              (780,1260,1080,1300),(1620,1260,1950,1300),
              (300,1260,780,1300),(1950,1260,2400,1300),
              (1080,1660,1120,1950),(1580,1660,1620,1950)]:
        tiles(im,r,WALL,910)
    d.rectangle([1060,1930,1100,2010],fill=(67,54,40,255))
    d.rectangle([1600,1930,1640,2010],fill=(67,54,40,255))
    d.rectangle([1040,1918,1660,1934],fill=(135,112,82,255))
    d.polygon([(1040,1918),(1350,1884),(1660,1918)],fill=(77,62,48,255))

    # moon shafts / fog / night tint
    lay=Image.new("RGBA",(W,H),(0,0,0,0)); ld=ImageDraw.Draw(lay)
    for x in (900,1800):
        ld.polygon([(x,680),(x+30,680),(x+120,1260),(x+80,1260)],fill=(140,176,194,14))
    im.alpha_composite(lay)
    fog=Image.new("RGBA",(W,H),(0,0,0,0)); fd=ImageDraw.Draw(fog); rnd=random.Random(55)
    for _ in range(80):
        x,y=rnd.randint(150,2550),rnd.randint(160,1980); r=rnd.randint(50,180)
        fd.ellipse([x-r,y-r//3,x+r,y+r//3],fill=(170,182,184,rnd.randint(8,16)))
    im.alpha_composite(fog.filter(ImageFilter.GaussianBlur(18)))
    im.alpha_composite(Image.new("RGBA",(W,H),(10,18,30,36)))
    vig=Image.new("L",(W,H),0)
    ImageDraw.Draw(vig).ellipse([-W*.15,-H*.16,W*1.15,H*1.16],fill=255)
    vig=vig.filter(ImageFilter.GaussianBlur(90))
    dark=Image.new("RGBA",(W,H),(6,8,12,255)); dark.putalpha(vig.point(lambda p:int((255-p)*0.32)))
    im.alpha_composite(dark)
    return im


def labels(im):
    out=im.copy(); d=ImageDraw.Draw(out,"RGBA")
    for label,x,y in [("南门外墓园",1350,1900),("西侧回廊花园",460,620),
                      ("中央礼拜堂",1350,1270),("北侧圣所",1350,190),
                      ("东侧钟楼防守区",2070,620)]:
        tw=max(120,len(label)*18)
        d.rectangle([x-tw//2,y-16,x+tw//2,y+4],fill=(14,18,20,225),outline=(120,112,94,255),width=1)
        text(d,(x,y-6),label,15,CREAM,anchor="mm")
    return out


def crop(im,cx,cy):
    v=im.crop((cx-240,cy-135,cx+240,cy+135)).convert("RGBA")
    spr=c.crop_cell(PLAYER,0,0,48,48); spr=spr.crop(spr.getbbox())
    c.paste(v,spr,240,150,scale=.75,anchor="bottom",tint=(204,214,222))
    return v.resize((1920,1080),Image.NEAREST)


def save():
    w=world()
    labels(w).convert("RGB").save(os.path.join(OUT,"abbey_expanded_overview.png"))
    for n,(x,y) in {"graveyard":(1350,1760),"garden":(460,1000),"bell":(2070,900)}.items():
        crop(w,x,y).convert("RGB").save(os.path.join(OUT,"abbey_expanded_"+n+".png"))
    print("expanded abbey concept saved")


if __name__ == "__main__":
    save()
