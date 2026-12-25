"""Bake eight right/left pose pairs on the same 48px grid as ClassSprite."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'graphics/characters/player_warrior.png'
OUTPUT = ROOT / 'scenes/visual/assets/actors/warrior_skills.png'
INK, RIM, STEEL, LIT = '#221a22', '#58626c', '#a6b1bc', '#eef3f7'
GOLD, HAND = '#d6af60', '#9c643e'


def shield_pose(source, dx, dy, x, y, rush=False):
    im = Image.new('RGBA', (48, 48))
    pen = ImageDraw.Draw(im)
    # Keep the boots planted. Shift only the torso and trail the cape behind it.
    if rush:
        pen.polygon([(25, 26), (7, 21), (1, 23), (6, 26), (1, 29), (10, 33), (24, 32)], INK)
        pen.polygon([(24, 27), (7, 22), (3, 23), (9, 26), (3, 29), (14, 31)], '#803447')
        pen.polygon([(7, 24), (19, 27), (18, 31), (9, 29), (13, 28)], '#5e2533')
    else:
        im.alpha_composite(source.crop((7, 24, 18, 42)), (7, 24))
    for boot, lean in [(15, 4), (26, -2)]:
        pen.line([(boot + lean + 2, 34), (boot + 2, 39)], INK, 6)
        pen.line([(boot + lean + 2, 35), (boot + 2, 39)], '#57361f', 3)
        pen.rectangle((boot, 38, boot + 5, 41), INK)
        pen.rectangle((boot + 1, 38, boot + 4, 40), '#76492b')
        pen.line([(boot + 2, 38), (boot + 3, 38)], HAND)
    pen.rectangle((19, 31, 28, 37), INK)
    pen.rectangle((20, 33, 27, 35), RIM)
    pen.rectangle((14 + dx, 28, x, 32), INK)
    pen.rectangle((17 + dx, 29, x, 31), HAND)
    pen.rectangle((24, 28 + dy, x, 32 + dy), INK)
    pen.rectangle((25, 29 + dy, x, 31 + dy), RIM)
    pen.line([(26, 29 + dy), (x, 29 + dy)], STEEL)
    im.alpha_composite(source.crop((16, 15, 31, 26)), (16 + dx, 15 + dy))
    im.alpha_composite(source.crop((17, 26, 27, 34)), (17 + dx, 26 + dy))
    pen.line([(20, 34 + dy), (25, 34 + dy)], '#76492b')
    pen.point((24, 34 + dy), GOLD)
    # Reverse grip, sword clear of the shield silhouette.
    h = 32 + dy
    pen.line([(4, h + 4), (18, h)], INK, 4)
    pen.line([(5, h + 4), (17, h)], STEEL, 2)
    pen.line([(5, h + 3), (17, h - 1)], LIT)
    pen.line([(15, h - 3), (17, h + 3)], GOLD, 2)
    pen.rectangle((18, h - 2, 21, h + 1), INK)
    pen.rectangle((18, h - 1, 20, h), HAND)
    pen.ellipse((x - 7, y - 8, x + 7, y + 8), INK)
    pen.ellipse((x - 6, y - 7, x + 6, y + 7), RIM)
    pen.arc((x - 6, y - 7, x + 6, y + 7), 155, 340, LIT, 2)
    pen.ellipse((x - 5, y - 6, x + 5, y + 6), '#57361f')
    pen.ellipse((x - 4, y - 5, x + 4, y + 4), '#803447')
    pen.line([(x, y - 5), (x, y + 5)], GOLD)
    pen.line([(x - 4, y), (x + 4, y)], GOLD)
    pen.ellipse((x - 3, y - 3, x + 3, y + 3), INK)
    pen.ellipse((x - 2, y - 2, x + 2, y + 2), STEEL)
    pen.rectangle((x - 1, y - 2, x, y - 1), LIT)
    return im


def cut_pose(source, tip_y):
    im = source.copy()
    pen = ImageDraw.Draw(im)
    pen.rectangle((34, 25, 47, 36), (0, 0, 0, 0))
    pen.line([(31, 30), (46, tip_y)], INK, 5)
    pen.line([(35, 30), (46, tip_y)], STEEL, 3)
    pen.line([(35, 29), (46, tip_y - 1)], LIT)
    lean = 1 if tip_y > 30 else -1
    pen.line([(34 + lean, 26), (34 - lean, 34)], GOLD, 2)
    return im


def main():
    src = Image.open(SOURCE).convert('RGBA')

    def frame(index):
        return src.crop((48 * index, 0, 48 * (index + 1), 48))

    poses = [
        shield_pose(frame(0), 4, 2, 37, 31, True),
        cut_pose(frame(14), 24),
        cut_pose(frame(14), 37),
        shield_pose(frame(0), 2, 3, 38, 33),
        shield_pose(frame(0), 1, 1, 33, 30),
        shield_pose(frame(0), 0, 0, 29, 28),
        shield_pose(frame(0), -1, 1, 32, 26),
        frame(2),
    ]
    assert poses[3].getbbox()[2] > poses[0].getbbox()[2] > poses[5].getbbox()[2]
    atlas = Image.new('RGBA', src.size)
    for index, pose in enumerate(poses):
        atlas.paste(pose, (index * 96, 0))
        atlas.paste(ImageOps.mirror(pose), (index * 96 + 48, 0))
    atlas.save(OUTPUT)


if __name__ == '__main__':
    main()
