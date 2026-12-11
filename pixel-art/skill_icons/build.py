import sys
sys.path.insert(0, r"C:/Users/Lenovo/.claude/skills/pixel-art-studio/scripts")

from pixelstudio import Sprite
from PIL import Image, ImageDraw

OUT = "#17120e"
INK = "#2a2118"
BONE = "#efe0bc"
BONE_D = "#b8a47c"
STEEL = "#aab4c0"
STEEL_D = "#5c6674"
GOLD = "#f0c060"
GOLD_D = "#a87428"
RED = "#d84830"
RED_D = "#8a2418"
ORANGE = "#f08a3c"
ORANGE_D = "#a85418"
BLUE = "#5a9ae0"
BLUE_D = "#2c4f8a"
CYAN = "#6ad8e0"
CYAN_D = "#2a7a86"
GREEN = "#78c85a"
GREEN_D = "#3a6e2c"
PURPLE = "#b07ae0"
PURPLE_D = "#63408c"

PAL = [OUT, INK, BONE, BONE_D, STEEL, STEEL_D, GOLD, GOLD_D,
       RED, RED_D, ORANGE, ORANGE_D, BLUE, BLUE_D, CYAN, CYAN_D,
       GREEN, GREEN_D, PURPLE, PURPLE_D]


def C(s):
    return Sprite(24, 24, palette=PAL, snap=False)


def finish(s, out=OUT):
    s.outline(out, where="outside")
    return s


# ---------------- motifs ----------------

def slash(s, c, d):
    pts = [(5, 19), (7, 13), (11, 8), (17, 4)]
    for o in (0, 1, 2):
        for i in range(len(pts) - 1):
            s.line(pts[i][0] + o, pts[i][1] + o, pts[i + 1][0] + o, pts[i + 1][1] + o, c if o < 2 else d)
    s.line(19, 3, 19, 8, GOLD)
    s.line(16, 5, 21, 5, GOLD)
    s.px(19, 5, BONE)


def shield(s, c, d, bone=True):
    s.polygon([(12, 2), (21, 5), (20, 14), (12, 22), (4, 14), (3, 5)], d)
    s.polygon([(12, 4), (19, 6), (18, 13), (12, 19), (6, 13), (5, 6)], c)
    if bone:
        s.line(12, 6, 12, 17, BONE)
        s.line(8, 10, 16, 10, BONE)


def rune_shield(s, c, d):
    shield(s, c, d, bone=False)
    s.line(9, 8, 12, 6, BONE)
    s.line(12, 6, 15, 9, BONE)
    s.line(15, 9, 12, 12, BONE)
    s.line(12, 12, 9, 9, BONE)
    s.px(12, 15, CYAN)


def boot(s, c, d, speed=True):
    s.polygon([(8, 3), (13, 3), (13, 13), (20, 13), (20, 19), (7, 19), (7, 10)], c)
    s.rect(7, 17, 20, 19, d)
    s.line(9, 6, 11, 6, BONE)
    s.line(10, 10, 12, 10, BONE_D)
    if speed:
        s.line(3, 6, 6, 6, GOLD)
        s.line(2, 10, 5, 10, GOLD)
        s.line(4, 14, 6, 14, GOLD_D)


def guard_boot(s):
    boot(s, BLUE, BLUE_D, speed=False)
    s.polygon([(10, 5), (14, 6), (14, 10), (12, 12), (10, 10)], BONE)
    s.px(12, 6, BLUE_D)
    s.px(12, 8, BLUE_D)
    s.line(3, 8, 6, 8, GOLD)
    s.line(3, 13, 6, 13, GOLD)


def roll_boot(s):
    boot(s, GREEN, GREEN_D, speed=False)
    for i in range(4):
        s.line(3 + i, 16 - i * 2, 6 + i, 16 - i * 2, GOLD_D)
    s.px(20, 4, BONE)


def swirl(s, c, d):
    pts = [(18, 4), (11, 4), (6, 9), (7, 15), (13, 18), (18, 15), (19, 10), (15, 7)]
    for o in (0, 1):
        for i in range(len(pts) - 1):
            s.line(pts[i][0] + o, pts[i][1] + o, pts[i + 1][0] + o, pts[i + 1][1] + o, c if o == 0 else d)
    s.line(12, 9, 15, 11, GOLD)
    s.line(15, 11, 13, 14, GOLD_D)
    s.px(18, 4, BONE)


def fist(s, c, d):
    s.rect(8, 8, 17, 17, c)
    for x in (8, 11, 14, 17):
        s.rect(x, 5, x + 1, 9, c)
        s.px(x, 5, BONE)
    s.rect(7, 16, 18, 18, d)
    s.line(4, 6, 7, 9, GOLD)
    s.line(20, 8, 17, 11, GOLD)
    s.line(4, 13, 7, 13, GOLD_D)
    s.px(19, 4, BONE)


def skull(s, c, d):
    s.rect(7, 5, 16, 14, BONE)
    s.rect(6, 8, 17, 13, BONE)
    s.rect(9, 15, 14, 19, BONE)
    s.rect(9, 9, 11, 12, OUT)
    s.rect(13, 9, 15, 12, OUT)
    s.px(12, 13, OUT)
    s.line(9, 17, 14, 17, OUT)
    s.px(10, 19, c)
    s.px(13, 19, c)


def drop(s, c, d):
    s.polygon([(12, 2), (18, 11), (18, 16), (12, 21), (6, 16), (6, 11)], c)
    s.polygon([(12, 6), (15, 12), (13, 17), (10, 13)], d)
    s.line(9, 10, 10, 13, BONE)
    s.px(10, 9, BONE)


def heart(s, c, d):
    s.circle(9, 9, 4, c, fill=True)
    s.circle(15, 9, 4, c, fill=True)
    s.polygon([(5, 10), (19, 10), (12, 21)], c)
    s.circle(8, 8, 2, d, fill=True)
    s.px(9, 7, BONE)


def heart_shield(s, c, d):
    s.polygon([(12, 2), (21, 5), (20, 14), (12, 22), (4, 14), (3, 5)], d)
    s.polygon([(12, 4), (19, 6), (18, 13), (12, 19), (6, 13), (5, 6)], c)
    s.circle(10, 9, 2, RED, fill=True)
    s.circle(14, 9, 2, RED, fill=True)
    s.polygon([(8, 10), (16, 10), (12, 16)], RED)
    s.px(10, 8, BONE)


def broken_shield(s, c, d):
    shield(s, c, d, bone=False)
    s.line(13, 4, 11, 8, OUT)
    s.line(11, 8, 14, 11, OUT)
    s.line(14, 11, 11, 15, OUT)
    s.line(11, 15, 13, 19, OUT)
    s.line(17, 8, 20, 7, OUT)


def rhythm(s, c, d):
    for i, h in enumerate((6, 10, 14)):
        x = 7 + i * 5
        s.rect(x, 20 - h, x + 2, 20, c)
    s.line(5, 4, 12, 8, GOLD)
    s.line(12, 8, 19, 4, GOLD)
    s.px(19, 4, BONE)


def arrow(s, c, d, x=12, top=2, bottom=21, head=5):
    s.rect(x - 1, top + head, x + 1, bottom, STEEL)
    s.polygon([(x, top), (x - head, top + head + 1), (x + head, top + head + 1)], c)
    s.line(x - 4, bottom - 4, x, bottom, BONE)
    s.line(x + 4, bottom - 4, x, bottom, BONE)
    s.line(x - 3, bottom - 1, x + 3, bottom - 1, d)


def arrows3(s, c, d):
    for i, x in enumerate((6, 12, 18)):
        s.rect(x - 1, 8, x + 1, 20, STEEL)
        s.polygon([(x, 3), (x - 4, 8), (x + 4, 8)], c)
        s.line(x - 3, 17, x, 20, BONE)
        s.line(x + 3, 17, x, 20, BONE)


def chain_arrow(s, c, d):
    s.line(4, 20, 20, 4, STEEL)
    s.polygon([(21, 3), (14, 6), (18, 10)], c)
    s.circle(10, 14, 3, BONE_D, fill=False)
    s.circle(14, 10, 3, BONE_D, fill=False)
    s.px(10, 14, d)
    s.px(14, 10, d)


def pierce(s, c, d):
    s.line(3, 12, 21, 12, STEEL)
    s.polygon([(22, 12), (16, 8), (16, 16)], c)
    s.polygon([(12, 4), (17, 12), (12, 20), (7, 12)], OUT, fill=False)
    s.polygon([(12, 6), (15, 12), (12, 18), (9, 12)], d)
    s.px(12, 12, BONE)


def jaw_trap(s, c, d):
    s.polygon([(3, 9), (7, 4), (12, 8), (17, 4), (21, 9), (21, 11), (3, 11)], d)
    s.polygon([(3, 15), (7, 20), (12, 16), (17, 20), (21, 15), (21, 13), (3, 13)], c)
    s.circle(12, 12, 2, GOLD, fill=True)
    s.px(12, 12, OUT)


def puddle(s, c, d):
    s.ellipse(3, 12, 21, 21, d)
    s.ellipse(5, 12, 19, 19, c)
    s.circle(8, 9, 2, c, fill=True)
    s.circle(16, 7, 2, c, fill=True)
    s.circle(13, 5, 1, BONE, fill=True)
    s.px(7, 7, BONE)


def dummy(s, c, d):
    s.line(12, 4, 12, 21, BONE_D)
    s.line(5, 10, 19, 10, BONE_D)
    s.circle(12, 6, 3, GOLD, fill=True)
    s.polygon([(7, 12), (17, 12), (15, 20), (9, 20)], c)
    s.line(9, 14, 15, 14, d)
    s.px(11, 5, OUT)
    s.px(13, 5, OUT)


def eye(s, c, d):
    s.polygon([(3, 12), (8, 6), (16, 6), (21, 12), (16, 18), (8, 18)], BONE)
    s.circle(12, 12, 4, c, fill=True)
    s.circle(12, 12, 2, OUT, fill=True)
    s.px(10, 10, BONE)


def eye_mark(s, c, d):
    eye(s, c, d)
    s.circle(12, 12, 9, GOLD, fill=False)
    s.line(12, 1, 12, 4, GOLD)
    s.line(12, 20, 12, 23, GOLD)
    s.line(1, 12, 4, 12, GOLD)
    s.line(20, 12, 23, 12, GOLD)


def rain(s, c, d):
    for i, x in enumerate((5, 10, 15, 20)):
        y = 3 + (i % 2) * 3
        s.line(x, y, x, y + 7, STEEL)
        s.polygon([(x, y + 11), (x - 3, y + 7), (x + 3, y + 7)], c)
        s.line(x - 2, y + 1, x + 2, y + 1, BONE_D)


def back_arrow(s, c, d):
    s.line(8, 10, 21, 10, STEEL)
    s.polygon([(2, 10), (8, 6), (8, 14)], c)
    s.line(17, 8, 17, 5, BONE)
    s.line(19, 8, 19, 5, BONE)
    s.line(16, 6, 20, 6, GOLD)
    s.line(8, 18, 15, 18, d)
    s.line(15, 18, 18, 16, d)


def crosshair(s, c, d):
    s.circle(12, 12, 7, GOLD, fill=False)
    s.circle(12, 12, 2, c, fill=True)
    for x, y in ((12, 1), (12, 20), (1, 12), (20, 12)):
        pass
    s.line(12, 2, 12, 6, GOLD)
    s.line(12, 18, 12, 22, GOLD)
    s.line(2, 12, 6, 12, GOLD)
    s.line(18, 12, 22, 12, GOLD)
    s.px(12, 12, BONE)


def gear(s, c, d):
    s.circle(12, 12, 7, c, fill=True)
    for x, y in ((11, 2), (11, 19), (2, 11), (19, 11)):
        s.rect(x, y, x + 2, y + 2, d)
    s.circle(12, 12, 3, OUT, fill=True)
    s.circle(12, 12, 2, BONE_D, fill=True)
    s.px(12, 12, GOLD)


def paw(s, c, d):
    for i, x in enumerate((6, 12, 18)):
        s.line(x - 2, 19, x + 3, 5, c)
    s.circle(12, 19, 4, d, fill=True)
    s.px(12, 19, BONE)


def sparkle(s, c, d):
    s.polygon([(12, 1), (14, 10), (23, 12), (14, 14), (12, 23), (10, 14), (1, 12), (10, 10)], c)
    s.px(12, 12, BONE)
    s.line(19, 4, 21, 2, GOLD)
    s.line(4, 19, 2, 21, GOLD)


def orb(s, c, d, r=5):
    s.circle(12, 12, r, d, fill=True)
    s.circle(12, 11, r - 1, c, fill=True)
    s.circle(10, 9, 1, BONE, fill=True)
    s.circle(12, 12, r + 3, CYAN_D, fill=False)
    s.line(3, 18, 7, 15, c)
    s.px(5, 20, c)
    s.px(3, 15, BONE_D)


def big_orb(s, c, d):
    orb(s, c, d, 7)
    s.circle(20, 5, 1, BONE, fill=True)
    s.circle(18, 19, 1, c, fill=True)


def snowflake(s, c, d):
    for dx, dy in ((0, 9), (8, 4), (-8, 4), (8, -4), (-8, -4), (0, -9)):
        s.line(12, 12, 12 + dx, 12 + dy, c)
        s.line(12 + dx // 2, 12 + dy // 2, 12 + dx // 2 + 2, 12 + dy // 2 - 2, d)
    s.circle(12, 12, 2, BONE, fill=True)
    s.circle(12, 12, 8, CYAN_D, fill=False)


def shard(s, c, d):
    s.polygon([(12, 1), (17, 13), (13, 22), (9, 14)], c)
    s.polygon([(12, 5), (14, 13), (12, 18), (11, 12)], BONE)
    s.line(6, 8, 9, 5, d)
    s.line(15, 20, 19, 17, d)


def bolt(s, c, d):
    pts = [(14, 1), (5, 13), (10, 13), (8, 22), (19, 9), (13, 9), (17, 1)]
    s.polygon(pts, c)
    s.line(15, 4, 10, 12, BONE)
    s.line(11, 12, 9, 18, BONE)
    s.line(3, 5, 6, 7, d)
    s.line(18, 17, 21, 19, d)


def flames(s, c, d):
    s.polygon([(7, 21), (4, 14), (7, 8), (9, 13), (10, 5), (13, 11), (15, 3), (18, 13), (20, 18), (16, 21)], c)
    s.polygon([(9, 21), (8, 16), (11, 11), (13, 15), (15, 10), (17, 17), (15, 21)], d)
    s.polygon([(11, 21), (11, 17), (13, 15), (14, 18), (13, 21)], GOLD)


def meteor(s, c, d):
    s.circle(16, 8, 5, BONE_D, fill=True)
    s.circle(17, 7, 3, BONE, fill=True)
    s.polygon([(4, 20), (7, 11), (11, 12), (9, 18)], c)
    s.polygon([(2, 21), (5, 15), (8, 17), (5, 21)], d)
    s.px(3, 18, GOLD)
    s.px(7, 8, GOLD)
    s.px(12, 4, GOLD)


def clock(s, c, d):
    s.circle(12, 12, 8, GOLD, fill=True)
    s.circle(12, 12, 6, d, fill=True)
    s.line(12, 12, 12, 7, BONE)
    s.line(12, 12, 16, 14, BONE)
    s.px(12, 12, OUT)
    for x, y in ((12, 3), (12, 21), (3, 12), (21, 12)):
        s.px(x, y, BONE)


def sigil(s, c, d):
    s.polygon([(12, 2), (21, 12), (12, 22), (3, 12)], d)
    s.polygon([(12, 5), (18, 12), (12, 19), (6, 12)], c)
    s.circle(12, 12, 4, OUT, fill=False)
    s.line(12, 8, 15, 12, BONE)
    s.line(15, 12, 12, 16, BONE)
    s.line(12, 16, 9, 12, BONE)
    s.line(9, 12, 12, 8, BONE)


def echo(s, c, d):
    s.circle(8, 12, 3, c, fill=True)
    s.circle(8, 12, 7, d, fill=False)
    s.circle(8, 12, 11, CYAN_D, fill=False)
    s.px(20, 5, BONE)
    s.px(21, 17, GOLD)


def forbidden(s, c, d):
    s.circle(12, 12, 8, PURPLE_D, fill=False)
    s.circle(12, 12, 6, PURPLE, fill=False)
    for x, y in ((12, 3), (12, 21), (3, 12), (21, 12)):
        s.px(x, y, BONE)
    s.line(5, 19, 19, 5, RED)
    s.line(5, 20, 20, 5, RED_D)
    s.px(12, 12, OUT)


def elements(s, c, d):
    s.polygon([(6, 6), (9, 3), (12, 6), (9, 9)], ORANGE)
    s.polygon([(15, 6), (18, 3), (21, 6), (18, 9)], CYAN)
    s.polygon([(6, 18), (9, 15), (12, 18), (9, 21)], GREEN)
    s.polygon([(15, 18), (18, 15), (21, 18), (18, 21)], PURPLE)
    s.px(12, 12, BONE)


def sword(s, c, d):
    s.polygon([(12, 1), (15, 6), (14, 15), (12, 18), (10, 15), (9, 6)], STEEL)
    s.line(12, 3, 12, 15, BONE)
    s.rect(6, 15, 18, 17, GOLD)
    s.rect(11, 18, 13, 21, d)
    s.px(12, 2, BONE)


def bow(s, c, d):
    s.line(6, 3, 3, 8, c)
    s.line(3, 8, 3, 16, c)
    s.line(3, 16, 6, 21, c)
    s.line(6, 3, 6, 21, BONE_D)
    s.line(4, 12, 21, 12, STEEL)
    s.polygon([(22, 12), (16, 9), (16, 15)], GREEN)
    s.line(17, 9, 20, 7, BONE)
    s.line(17, 15, 20, 17, BONE)


def staff(s, c, d):
    s.line(7, 21, 16, 5, BONE_D)
    s.line(8, 21, 17, 5, d)
    s.circle(17, 5, 4, c, fill=True)
    s.circle(17, 5, 2, GOLD, fill=True)
    s.px(16, 4, BONE)
    s.px(21, 2, GOLD)
    s.px(13, 9, GOLD)


# ---------------- icon map ----------------

ICONS = {
    "warrior_breach_charge": lambda s: (boot(s, ORANGE, ORANGE_D), finish(s)),
    "warrior_horizontal_slash": lambda s: (slash(s, STEEL, STEEL_D), finish(s)),
    "warrior_guard_step": lambda s: (guard_boot(s), finish(s)),
    "warrior_shield_wall": lambda s: (shield(s, BLUE, BLUE_D), finish(s)),
    "warrior_shield_shock": lambda s: (shield(s, CYAN, CYAN_D), finish(s)),
    "warrior_counter_stance": lambda s: (shield(s, GOLD, GOLD_D), s.line(3, 3, 21, 21, STEEL), finish(s)),
    "warrior_earthshaker_roar": lambda s: (fist(s, ORANGE, ORANGE_D), finish(s)),
    "warrior_whirlwind": lambda s: (swirl(s, STEEL, STEEL_D), finish(s)),
    "warrior_execution": lambda s: (skull(s, RED, RED_D), finish(s)),
    "warrior_blood_fury": lambda s: (drop(s, RED, RED_D), finish(s)),
    "warrior_war_intent": lambda s: (flames(s, ORANGE, ORANGE_D), finish(s)),
    "warrior_unyielding": lambda s: (heart_shield(s, STEEL, STEEL_D), finish(s)),
    "warrior_armor_breaker": lambda s: (broken_shield(s, PURPLE, PURPLE_D), finish(s)),
    "warrior_battle_rhythm": lambda s: (rhythm(s, GOLD, GOLD_D), finish(s)),

    "ranger_evasive_roll": lambda s: (roll_boot(s), finish(s)),
    "ranger_triple_shot": lambda s: (arrows3(s, GREEN, GREEN_D), finish(s)),
    "ranger_binding_arrow": lambda s: (chain_arrow(s, GREEN, GREEN_D), finish(s)),
    "ranger_cloud_piercer": lambda s: (pierce(s, GREEN, GREEN_D), finish(s)),
    "ranger_bear_trap": lambda s: (jaw_trap(s, STEEL, STEEL_D), finish(s)),
    "ranger_tar_trap": lambda s: (puddle(s, GREEN_D, INK), finish(s)),
    "ranger_decoy": lambda s: (dummy(s, GREEN, GREEN_D), finish(s)),
    "ranger_hunters_mark": lambda s: (eye_mark(s, RED, RED_D), finish(s)),
    "ranger_arrow_rain": lambda s: (rain(s, GREEN, GREEN_D), finish(s)),
    "ranger_backstep_shot": lambda s: (back_arrow(s, GREEN, GREEN_D), finish(s)),
    "ranger_focus": lambda s: (eye(s, BLUE, BLUE_D), finish(s)),
    "ranger_steady_aim": lambda s: (crosshair(s, GOLD, GOLD_D), finish(s)),
    "ranger_trap_mastery": lambda s: (gear(s, GOLD, GOLD_D), finish(s)),
    "ranger_predator_instinct": lambda s: (paw(s, RED, RED_D), finish(s)),

    "mage_blink": lambda s: (sparkle(s, PURPLE, PURPLE_D), finish(s)),
    "mage_arcane_bolt": lambda s: (orb(s, BLUE, BLUE_D), finish(s)),
    "mage_charged_orb": lambda s: (big_orb(s, BLUE, BLUE_D), finish(s)),
    "mage_frost_nova": lambda s: (snowflake(s, CYAN, CYAN_D), finish(s)),
    "mage_ice_lance": lambda s: (shard(s, CYAN, CYAN_D), finish(s)),
    "mage_chain_lightning": lambda s: (bolt(s, PURPLE, PURPLE_D), finish(s)),
    "mage_fire_wall": lambda s: (flames(s, ORANGE, ORANGE_D), finish(s)),
    "mage_meteor": lambda s: (meteor(s, ORANGE, ORANGE_D), finish(s)),
    "mage_time_prison": lambda s: (clock(s, GOLD, GOLD_D), finish(s)),
    "mage_ward": lambda s: (rune_shield(s, BLUE, BLUE_D), finish(s)),
    "mage_ember_sigil": lambda s: (sigil(s, ORANGE, ORANGE_D), finish(s)),
    "mage_spell_echo": lambda s: (echo(s, PURPLE, PURPLE_D), finish(s)),
    "mage_forbidden_mastery": lambda s: (forbidden(s, PURPLE, PURPLE_D), finish(s)),
    "mage_elemental_affinity": lambda s: (elements(s, PURPLE, PURPLE_D), finish(s)),

    "weapon_sword_focus": lambda s: (sword(s, GOLD, GOLD_D), finish(s)),
    "weapon_bow_gale": lambda s: (bow(s, GREEN, GREEN_D), finish(s)),
    "weapon_staff_ember": lambda s: (staff(s, ORANGE, ORANGE_D), finish(s)),
}


def main():
    out_dir = "graphics/ui/skill_icons"
    import os
    os.makedirs(out_dir, exist_ok=True)
    ids = list(ICONS.keys())
    thumbs = []
    for sid in ids:
        s = C(sid)
        ICONS[sid](s)
        path = os.path.join(out_dir, sid + ".png")
        s.save_png(path)
        thumbs.append((sid, path))
    # contact sheet for review
    scale = 4
    cols = 9
    cell = 24 * scale + 14
    rows = (len(thumbs) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, rows * (cell + 14) + 12), (30, 26, 22, 255))
    d = ImageDraw.Draw(sheet)
    for i, (sid, path) in enumerate(thumbs):
        im = Image.open(path).convert("RGBA").resize((24 * scale, 24 * scale), Image.NEAREST)
        x = (i % cols) * cell + 7
        y = (i // cols) * (cell + 14) + 6
        sheet.alpha_composite(im, (x, y))
        d.text((x, y + 24 * scale + 2), sid.replace("_", " "), fill=(230, 220, 190))
    import os as _os
    _os.makedirs("pixel-art/skill_icons", exist_ok=True)
    sheet.save("pixel-art/skill_icons/preview.png")
    print("wrote", len(ids), "icons and preview.png")


if __name__ == "__main__":
    main()
