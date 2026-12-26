"""生成「新的旅程」确认弹窗的像素素材（480x270 基准，1 像素 = 屏幕 4 像素）。

输出到 graphics/ui/，全部硬边、无抗锯齿、有限色板：
  ui_confirm_frame.png      40x40 九宫格，边距 12，深胡桃木框 + 铜钉
  ui_confirm_paper.png      16x16 九宫格，边距 5，奶油羊皮纸
  ui_confirm_title.png      16x16 九宫格，边距 5，木牌标题条
  ui_confirm_btn_primary_*.png  20x20 九宫格，边距 5，琥珀实心按钮 normal/hover/pressed
  ui_confirm_btn_ghost_*.png    20x20 九宫格，边距 5，米黄空心按钮 normal/hover
  ui_confirm_warn.png       16x16 琥珀菱形警告图标
  ui_confirm_cursor.png     7x9  选中三角

用法：python tools/ui/build_confirm_dialog_assets.py
"""

from PIL import Image
import os

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "graphics", "ui")
OUT_DIR = os.path.normpath(OUT_DIR)

# 色板：低饱和大地色，靠拢公会主厅的奶油灰泥 + 露明深棕木构
OUT = (26, 16, 10, 255)         # 1A100A 最外描边
WDK = (43, 26, 16, 255)         # 2B1A10 深木暗部
WD = (59, 36, 23, 255)          # 3B2417 木框暗部
WM = (110, 74, 46, 255)         # 6E4A2E 木框亮部
WL = (149, 106, 70, 255)        # 956A46 木纹高光
WH = (176, 131, 88, 255)        # B08358 木纹最亮

PAPER = (232, 216, 180, 255)    # E8D8B4 羊皮纸
PAPER_HI = (246, 236, 208, 255) # F6ECD0
PAPER_SH = (203, 182, 143, 255) # CBB68F
PAPER_SH2 = (178, 156, 118, 255)# B29C76
PAPER_MID = (222, 204, 166, 255)# DECCA6

INK = (74, 51, 32, 255)         # 4A3320
INK_SOFT = (104, 76, 50, 255)   # 684C32

AMBER = (224, 160, 42, 255)     # E0A02A
AMBER_DK = (180, 118, 28, 255)  # B4761C
AMBER_DEEP = (134, 84, 18, 255) # 865412
AMBER_HI = (255, 212, 101, 255) # FFD465
AMBER_PALE = (255, 240, 184, 255)# FFF0B8

BRASS = (201, 162, 74, 255)     # C9A24A
BRASS_HI = (240, 216, 155, 255) # F0D89B
BRASS_DK = (150, 118, 52, 255)  # 967634

CLEAR = (0, 0, 0, 0)

PROFILE_LEN = 12


def new_image(w, h):
    return Image.new("RGBA", (w, h), CLEAR)


def px(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def blit_span(img, y, x0, x1, color):
    for x in range(x0, x1 + 1):
        px(img, x, y, color)


def build_frame(size=40, band=PROFILE_LEN):
    """同心环状的雕花木框：由外向内 OUT/WDK/WD/WM/WL 交替，四角铜钉。"""
    img = new_image(size, size)
    ring = [
        OUT,      # 0 外描边
        WDK,      # 1 外沿暗部
        WM,       # 2 木面
        WM,       # 3
        WM,       # 4
        WD,       # 5 木纹暗线
        WM,       # 6
        WL,       # 7 木纹高光
        WM,       # 8
        WM,       # 9
        WM,       # 10 木面一直到内沿
        OUT,      # 11 与纸面之间的单线分隔
    ]
    for y in range(size):
        for x in range(size):
            d = min(x, y, size - 1 - x, size - 1 - y)
            if d < band:
                px(img, x, y, ring[d])

    # 四角铜钉：5x5，切角，左上亮右下暗
    stud = [
        (1, 1, BRASS_HI), (2, 1, BRASS_HI), (1, 2, BRASS_HI),
        (3, 1, BRASS), (1, 3, BRASS),
        (2, 2, BRASS_HI), (3, 2, BRASS), (2, 3, BRASS),
        (3, 3, BRASS_DK), (4, 2, BRASS_DK), (2, 4, BRASS_DK),
        (3, 2, BRASS), (4, 3, BRASS_DK), (3, 4, BRASS_DK),
    ]
    for ox, oy, sx, sy in ((0, 0, 1, 1), (size - 5, 0, -1, 1), (0, size - 5, 1, -1), (size - 5, size - 5, -1, -1)):
        for dx, dy, color in stud:
            x = ox + (dx if sx > 0 else 4 - dx)
            y = oy + (dy if sy > 0 else 4 - dy)
            px(img, x, y, color)

    # 角块内的短木纹，避免整圈太干净
    for cx, cy in ((2, 3), (3, 2)):
        px(img, 13 + cx, 4, WD)
        px(img, 13 + cx, 5, WD)
        px(img, 4, 13 + cy, WD)
        px(img, 5, 13 + cy, WD)
    return img


def build_paper(size=16):
    img = new_image(size, size)
    for y in range(size):
        for x in range(size):
            px(img, x, y, PAPER)
    # 内凹：上/左压暗（接触阴影），下/右只给一层很薄的反光
    for i in range(size):
        px(img, i, 0, PAPER_SH2)
        px(img, 0, i, PAPER_SH2)
        px(img, i, size - 1, PAPER_HI)
        px(img, size - 1, i, PAPER_HI)
    for i in range(1, size - 1):
        px(img, i, 1, PAPER_SH)
        px(img, 1, i, PAPER_SH)
        px(img, i, size - 2, PAPER_MID)
        px(img, size - 2, i, PAPER_MID)
    return img


def build_title(size=16):
    img = new_image(size, size)
    rows = [
        OUT, WD, WL, WM, WM,
        WM, WM, WD, WM, WM,
        WM, WM, WM, WD, (34, 20, 13, 255), OUT,
    ]
    for y, color in enumerate(rows):
        blit_span(img, y, 0, size - 1, color)
    # 左右两端压暗，形成牌匾的立体感
    for y in range(size):
        px(img, 0, y, OUT)
        px(img, size - 1, y, OUT)
        px(img, 1, y, WDK if 1 < y < size - 2 else WD)
        px(img, size - 2, y, WDK if 1 < y < size - 2 else WD)
    return img


def bevel(img, rect, outline, rim, body, hi, hi2, dark, deep, cut_corners=False):
    x0, y0, x1, y1 = rect
    for y in range(y0, y1):
        for x in range(x0, x1):
            dx0, dy0 = x - x0, y - y0
            dx1, dy1 = x1 - 1 - x, y1 - 1 - y
            d = min(dx0, dy0, dx1, dy1)
            if d == 0:
                px(img, x, y, outline)
            elif d == 1:
                px(img, x, y, rim)
            else:
                px(img, x, y, body)
    # 顶部与左侧高光
    for x in range(x0 + 2, x1 - 2):
        px(img, x, y0 + 2, hi)
        px(img, x, y0 + 3, hi2)
    for y in range(y0 + 2, y1 - 2):
        px(img, x0 + 2, y, hi)
        px(img, x0 + 3, y, hi2)
    # 底部与右侧阴影
    for x in range(x0 + 2, x1 - 2):
        px(img, x, y1 - 3, dark)
        px(img, x, y1 - 2, deep)
    for y in range(y0 + 2, y1 - 2):
        px(img, x1 - 3, y, dark)
        px(img, x1 - 2, y, deep)
    if cut_corners:
        for cx, cy in ((x0, y0), (x1 - 1, y0), (x0, y1 - 1), (x1 - 1, y1 - 1)):
            px(img, cx, cy, CLEAR)


def build_button(size=20, kind="primary", state="normal"):
    img = new_image(size, size)
    rect = (0, 0, size, size)
    if kind == "primary":
        palette = {
            "normal": ((58, 34, 16, 255), AMBER_DEEP, AMBER, (248, 196, 80, 255), (232, 172, 56, 255), AMBER_DK, (120, 74, 16, 255)),
            "hover": ((58, 34, 16, 255), (150, 94, 20, 255), (240, 176, 52, 255), (255, 240, 170, 255), (255, 220, 120, 255), (206, 140, 34, 255), (150, 92, 20, 255)),
            # 按下：高光/阴影对调，做出陷进去的感觉
            "pressed": ((58, 34, 16, 255), (240, 200, 120, 255), (198, 134, 32, 255), (170, 110, 26, 255), (178, 118, 30, 255), (210, 150, 40, 255), (226, 166, 54, 255)),
        }[state]
    else:
        palette = {
            "normal": ((58, 38, 24, 255), (112, 78, 48, 255), (206, 186, 148, 255), (226, 210, 178, 255), (214, 196, 162, 255), (166, 140, 104, 255), (134, 110, 80, 255)),
            "hover": ((58, 38, 24, 255), (150, 110, 70, 255), (222, 204, 168, 255), (244, 232, 204, 255), (234, 220, 190, 255), (178, 152, 116, 255), (146, 120, 88, 255)),
        }[state]
    bevel(img, rect, *palette, cut_corners=True)
    return img


def build_warn(size=16):
    """琥珀菱形警示图：1px 深描边 + 上左一道高光 + 深棕感叹号。"""
    img = new_image(size, size)
    cx = cy = (size - 1) / 2.0
    for y in range(size):
        for x in range(size):
            d = abs(x - cx) + abs(y - cy)
            if d > 6.9:
                continue
            if d > 5.9:
                color = OUT
            elif d > 4.9 and x + y < size - 4:
                color = AMBER_HI
            else:
                color = AMBER
            px(img, x, y, color)
    # 感叹号：竖笔 + 点
    for y in range(4, 9):
        px(img, 7, y, INK)
        px(img, 8, y, INK)
    for y in range(10, 12):
        px(img, 7, y, INK)
        px(img, 8, y, INK)
    return img


def build_cursor():
    """向右指的小三角，左边平直、右边收尖，用来标注当前选中按钮。"""
    img = new_image(7, 9)
    spans = [(0, 1), (0, 2), (0, 3), (0, 4), (0, 6), (0, 4), (0, 3), (0, 2), (0, 1)]
    for y, (x0, x1) in enumerate(spans):
        blit_span(img, y, x0, x1, OUT)
    inner = [(0, 0), (0, 1), (0, 2), (0, 3), (0, 5), (0, 3), (0, 2), (0, 1), (0, 0)]
    for y, (x0, x1) in enumerate(inner):
        for x in range(x0, x1 + 1):
            px(img, x, y, AMBER_HI if y < 4 else AMBER)
    return img


def save(img, name):
    path = os.path.join(OUT_DIR, name)
    img.save(path)
    print("saved", path, img.size)


def main():
    save(build_frame(), "ui_confirm_frame.png")
    save(build_paper(), "ui_confirm_paper.png")
    save(build_title(), "ui_confirm_title.png")
    for state in ("normal", "hover", "pressed"):
        save(build_button(kind="primary", state=state), "ui_confirm_btn_primary_%s.png" % state)
    for state in ("normal", "hover"):
        save(build_button(kind="ghost", state=state), "ui_confirm_btn_ghost_%s.png" % state)
    save(build_warn(), "ui_confirm_warn.png")
    save(build_cursor(), "ui_confirm_cursor.png")

    # 预览图（放大 8 倍，方便肉眼检查）
    names = [
        "ui_confirm_frame.png", "ui_confirm_paper.png", "ui_confirm_title.png",
        "ui_confirm_btn_primary_normal.png", "ui_confirm_btn_primary_hover.png",
        "ui_confirm_btn_primary_pressed.png", "ui_confirm_btn_ghost_normal.png",
        "ui_confirm_btn_ghost_hover.png", "ui_confirm_warn.png", "ui_confirm_cursor.png",
    ]
    scale = 8
    pad = 8
    total_w = sum(Image.open(os.path.join(OUT_DIR, n)).width * scale + pad for n in names) + pad
    total_h = max(Image.open(os.path.join(OUT_DIR, n)).height * scale for n in names) + pad * 2
    sheet = Image.new("RGBA", (total_w, total_h), (32, 26, 22, 255))
    x = pad
    for n in names:
        im = Image.open(os.path.join(OUT_DIR, n))
        big = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, pad))
        x += big.width + pad
    preview = os.path.join(os.environ.get("TEMP", "."), "confirm_assets_preview.png")
    sheet.save(preview)
    print("preview", preview)


if __name__ == "__main__":
    main()
