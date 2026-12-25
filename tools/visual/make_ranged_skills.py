"""Build mirrored skill poses from the existing 48px player sheets."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / 'scenes/visual/assets/actors'
INK, WOOD, GOLD, SKIN = '#231c29', '#825037', '#d3a34b', '#f5ce9f'


def frame(role, idx):
    src = Image.open(ROOT / f'graphics/characters/player_{role}.png').convert('RGBA')
    return src.crop((48 * idx, 0, 48 * (idx + 1), 48))


def bake(role, poses):
    assert len(poses) == 8
    sheet = Image.new('RGBA', (768, 48))
    for i, pose in enumerate(poses):
        assert pose.getbbox() and pose.getbbox()[3] <= 42
        sheet.paste(pose, (96 * i, 0))
        sheet.paste(ImageOps.mirror(pose), (96 * i + 48, 0))
    sheet.save(OUTPUT / f'{role}_skills.png')


def crouch():
    src = frame('ranger', 0)
    im = Image.new('RGBA', src.size)
    im.alpha_composite(src.crop((9, 11, 33, 28)), (11, 18))
    d = ImageDraw.Draw(im)
    d.polygon([(13, 31), (24, 30), (22, 38), (7, 40), (10, 35)], '#304328', INK)
    d.line([(10, 37), (16, 32), (22, 32)], '#597939', 2)
    d.rectangle((17, 34, 28, 40), INK)
    d.rectangle((19, 34, 26, 37), '#9d7850')
    d.rectangle((24, 35, 31, 39), '#59412b')
    d.line([(28, 33), (33, 37), (39, 37)], INK, 5)
    d.line([(28, 33), (33, 37), (38, 37)], '#705136', 3)
    d.rectangle((37, 36, 39, 38), SKIN)
    return im


def roll(angle):
    ball = Image.new('RGBA', (24, 24))
    d = ImageDraw.Draw(ball)
    d.ellipse((1, 1, 22, 22), '#304328', INK)
    d.arc((2, 2, 21, 21), 110, 313, '#789644', 2)
    d.arc((5, 4, 19, 19), 65, 220, '#577132', 2)
    ball.alpha_composite(frame('ranger', 0).crop((16, 13, 31, 26)), (7, 3))
    d.line([(20, 14), (12, 18), (6, 13)], INK, 4)
    d.line([(20, 14), (12, 18), (6, 13)], WOOD, 2)
    d.line([(5, 12), (12, 17)], '#d6c59b', 1)
    im = Image.new('RGBA', (48, 48))
    im.alpha_composite(ball.rotate(angle, resample=Image.Resampling.NEAREST), (12, 18))
    return im


def loose(tilt, string_x):
    im = frame('ranger', 12)
    im.paste((0, 0, 0, 0), (31, 10, 48, 41))
    d = ImageDraw.Draw(im)
    d.line([(28, 29), (37, 27)], INK, 5)
    d.line([(28, 29), (37, 27)], '#d6c59b', 3)
    d.line([(34 + tilt, 14), (string_x, 27), (33 - tilt, 39)], '#e9debe')
    bow = [(34 + tilt, 14), (38 + tilt, 19), (38, 27), (38 - tilt, 34), (33 - tilt, 39)]
    d.line(bow, INK, 3)
    d.line(bow, '#bf8249', 1)
    d.rectangle((36, 26, 38, 28), WOOD)
    # Projectiles already exist at release. Show the vibrating string, not a second arrow.
    if string_x < 35:
        d.line([(40 + tilt, 21), (41, 26), (40 - tilt, 31)], '#e5eebc')
    return im


def wand(tip, grip, base, dy=0, tint='#609bf4'):
    im = Image.new('RGBA', (48, 48))
    source = frame('mage', 0)
    im.alpha_composite(source.crop((9, 14, 34, 41)), (9, 14 + dy))
    d = ImageDraw.Draw(im)
    d.line([(26, 29 + dy), grip], '#222044', 5)
    d.line([(26, 29 + dy), grip], '#67569a', 3)
    d.line([base, tip], INK, 3)
    d.line([base, tip], WOOD, 2)
    d.rectangle((grip[0]-1, grip[1]-1, grip[0]+1, grip[1]+1), SKIN)
    x, y = tip
    d.polygon([(x, y-5), (x+4, y), (x, y+5), (x-4, y)], GOLD, '#684436')
    d.polygon([(x, y-3), (x+2, y), (x, y+3), (x-2, y)], tint)
    d.line([(x-1, y), (x, y-2)], '#e3fbff')
    return im


def blink():
    src = frame('mage', 5)
    im = Image.new('RGBA', src.size)
    echo = Image.new('RGBA', src.size, '#91d6ff')
    echo.putalpha(src.getchannel('A'))
    im.alpha_composite(echo, (-4, 0))
    im.alpha_composite(Image.blend(src, echo, 0.36))
    return im


if __name__ == '__main__':
    bake('ranger', [crouch(), roll(-70), roll(-165), roll(-260),
                    loose(0, 32), loose(1, 29), loose(-2, 34), loose(0, 35)])
    bake('mage', [blink(), wand((39, 17), (33, 28), (29, 36)),
                  wand((40, 13), (34, 25), (29, 36), -1),
                  wand((43, 28), (34, 29), (27, 30)),
                  wand((35, 22), (35, 31), (35, 40), 1, '#95eaff'),
                  wand((36, 17), (35, 28), (34, 37), 0, '#95eaff'),
                  wand((31, 8), (31, 21), (31, 33), -1, '#fc7833'),
                  wand((42, 21), (35, 27), (28, 33), 0, '#fc7833')])
