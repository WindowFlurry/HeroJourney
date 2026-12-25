# Bake the active in-world sheets containing resampling haze. Requires Pillow and NumPy.
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "scenes/visual/assets/actors"

# Source, columns, rows, display scale and palette size. Even frame extents keep
# centered sprites on the same pixel grid in both directions.
SHEETS = {
    "coast/pilgrim": (1, 1, 1.0, 24),
    "enemies/monastery/mourner_sheet": (3, 2, 0.85, 16),
    "enemies/monastery/bone_gleaner_sheet": (3, 2, 0.85, 18),
    "enemies/monastery/ember_crown_sheet": (3, 2, 1.0, 20),
    "enemies/coast/ash_feather_sheet": (3, 2, 0.9, 18),
    "enemies/coast/dragonfire_digger_sheet": (3, 2, 1.0, 20),
    "enemies/coast/slag_skink_sheet": (3, 2, 0.76, 18),
    "enemies/coast/ferry_strangler_sheet": (3, 2, 1.05, 20),
    "enemies/coast/gamehound_sheet": (3, 2, 0.85, 18),
    "enemies/coast/menhir_golem_sheet": (3, 2, 1.0, 20),
    "enemies/coast/lava_span_basilisk_sheet": (3, 2, 1.35, 26),
    "enemies/coast/cinder_falcon_sheet": (3, 2, 1.4, 26),
    "enemies/monastery/still_sworn_sheet": (3, 2, 1.9, 15),
    "enemies/coast/ska_sheet": (3, 2, 1.35, 34),
    "boss/boss_sheet": (13, 4, 1.0, 46),
    "boss/birch_mage_sheet": (6, 1, 0.75, 0),
}


def prepare(frame, size, name):
    if name == "birch_mage_sheet":
        # The mage already has a pixel palette; the translucent pixels are wisps.
        return frame.resize(size, Image.Resampling.NEAREST)
    # Isolated premultiplied resize so neither adjacent cells nor matte RGB bleed in.
    if frame.size != size:
        frame = frame.resize(size, Image.Resampling.BICUBIC)
    src = np.asarray(frame, dtype=np.float32)
    alpha = src[..., 3]
    rgb = src[..., :3]
    body = alpha >= 112
    warm = (rgb[..., 0] > 175) & (rgb[..., 0] > rgb[..., 2] * 1.6)
    violet = (rgb[..., 2] > 130) & (rgb[..., 2] > rgb[..., 1] * 1.3)
    fx = (warm | violet) & (alpha > 25) & (alpha < 240)
    out_a = np.where(fx, alpha, np.where(body, 255, 0))
    blurred = np.asarray(frame.filter(ImageFilter.GaussianBlur(0.95)), dtype=np.float32)
    local = np.clip(rgb - blurred[..., :3], -29, 29)
    inside = np.asarray(frame.getchannel("A").filter(ImageFilter.MinFilter(3))) >= 112
    ink = body & ~inside & ~fx
    amount = 1.7 if name == "still_sworn_sheet" else 0.75
    rgb = (rgb - 85) * 1.08 + 89 + local * np.where(inside, amount, 0.12)[..., None]
    rgb[ink] *= 0.64
    rgb[fx] = src[..., :3][fx]
    return Image.fromarray(np.clip(np.dstack((rgb, out_a)), 0, 255).astype("uint8"))


def armor(frame, col, row):
    # The walking pose lifts the helmet and sword two pixels; the other row faces left.
    if row:
        frame = frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        col = 2 - col
    d = ImageDraw.Draw(frame)
    ink, dark, copper, light = "#271c21", "#563b31", "#b28862", "#ffe4ae"
    dy = -2 if col == 1 else 0
    dx = 1 if col == 1 else 0

    def stroke(points, color, width=1):
        d.line([(x + dx, y + dy) for x, y in points], color, width)

    stroke([(49, 34), (61, 37), (72, 40), (84, 35)], ink, 2)
    stroke([(50, 33), (61, 36), (72, 38), (83, 34)], copper)
    for x, y, h in [(59, 28, 5), (63, 25, 9), (68, 24, 11), (75, 25, 10), (80, 27, 6)]:
        stroke([(x, y), (x, y + h)], ink, 2)
        stroke([(x - 2, y), (x - 2, y + h - 1)], light if x <= 68 else copper)
    stroke([(52, 24), (60, 21), (70, 18), (80, 21), (84, 24)], dark)
    stroke([(51, 23), (60, 20), (69, 17)], light)
    stroke([(62, 8), (67, 13), (69, 17)], copper, 2)
    stroke([(55, 16), (59, 14), (59, 18), (55, 18)], light, 2)
    stroke([(52, 51), (60, 56), (68, 57), (74, 54)], copper)
    stroke([(52, 53), (61, 58), (68, 59), (75, 55)], ink, 2)
    stroke([(34, 65), (42, 69), (51, 65), (54, 59)], ink, 2)
    stroke([(35, 63), (42, 67), (49, 64)], copper)
    stroke([(36, 61), (43, 55), (45, 56)], light)
    stroke([(89, 69), (99, 44), (108, 31)], light, 2)
    stroke([(91, 70), (101, 45), (109, 33)], copper)
    stroke([(92, 70), (103, 46), (109, 36)], dark)
    stroke([(84, 70), (101, 78)], ink, 3)
    stroke([(84, 69), (101, 77)], copper)
    stroke([(59, 88), (68, 88), (64, 94), (59, 88)], dark)
    return frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if row else frame


def bake(path, columns, rows, scale, colors):
    src = Image.open(ROOT / "graphics" / (path + ".png")).convert("RGBA")
    name = Path(path).name
    assert src.width % columns == src.height % rows == 0
    w, h = src.width // columns, src.height // rows
    tw, th = (2 * round(n * scale / 2) for n in (w, h))
    out = Image.new("RGBA", (tw * columns, th * rows))
    for row in range(rows):
        for col in range(columns):
            x, y = col * w, row * h
            frame = src.crop((x, y, x + w, y + h))
            clean = prepare(frame, (tw, th), name)
            out.paste(clean, (col * tw, row * th))
    if colors:
        # A single palette per animation prevents frame-to-frame colour shimmer.
        a = np.array(out)
        # Reserve the original hue of small magical highlights and breath effects.
        red, green, blue, alpha = a.astype(np.int16).transpose(2, 0, 1)
        violet = (blue > 105) & (blue - green > 30) & (blue > red)
        amber = (red > 172) & (red - green > 69) & (green > blue)
        solid = (alpha == 255) & ~(violet | amber)
        samples = Image.fromarray(a[solid, :3].reshape(-1, 1, 3))
        indexed = samples.quantize(
            colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
        )
        a[solid, :3] = np.asarray(indexed.convert("RGB")).reshape(-1, 3)
        a[a[..., 3] == 0] = 0
        out = Image.fromarray(a)
    if name == "still_sworn_sheet":
        for row in range(rows):
            for col in range(columns):
                x, y = col * tw, row * th
                cell = out.crop((x, y, x + tw, y + th))
                alpha = cell.getchannel("A")
                restored = armor(cell, col, row)
                restored.putalpha(alpha)
                out.paste(restored, (x, y))
    out.save(OUT / (name + ".png"))
    print(name, f"{w}x{h} -> {tw}x{th}", columns * rows, "frames")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for path, args in SHEETS.items():
        bake(path, *args)
