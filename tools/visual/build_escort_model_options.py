from PIL import Image, ImageDraw, ImageFont
import os
W,H=1280,520
BG=(18,20,24,255); PANEL=(28,31,37,255); LINE=(82,74,60,255); TEXT=(224,216,198,255); DIM=(150,146,136,255)
font_path='C:/Windows/Fonts/msyh.ttc'
def F(s):
    try: return ImageFont.truetype(font_path,s)
    except: return ImageFont.load_default()
def px(draw, box, color):
    x0,y0,x1,y1=box; draw.rectangle([x0,y0,x1,y1],fill=color)
def sprite_a(step=0):
    im=Image.new('RGBA',(32,48),(0,0,0,0)); d=ImageDraw.Draw(im)
    # lantern glow
    d.ellipse([21,19,29,27],fill=(90,64,30,80))
    # hood / veil / body
    d.polygon([(9,5),(16,2),(23,5),(25,15),(21,21),(11,21),(7,15)],fill=(36,39,45,255))
    d.polygon([(11,8),(16,6),(21,8),(22,14),(19,19),(13,19),(10,14)],fill=(174,164,144,255))
    d.ellipse([13,10,19,16],fill=(174,132,104,255))
    d.rectangle([14,11,18,15],fill=(202,166,138,255))
    d.rectangle([12,18,20,31],fill=(58,62,68,255))
    d.polygon([(10,20),(7,31),(12,31),(14,24)],fill=(48,52,58,255))
    d.polygon([(22,20),(25,31),(20,31),(18,24)],fill=(48,52,58,255))
    d.rectangle([12,31,15,39+step],fill=(39,42,48,255))
    d.rectangle([17-step,31,20,39],fill=(39,42,48,255))
    d.rectangle([8,21,11,32],fill=(112,88,54,255))
    d.rectangle([23,21,26,32],fill=(112,88,54,255))
    # lantern
    d.line([9,22,13,26],fill=(122,96,62,255),width=1)
    d.rectangle([19,23,26,31],fill=(118,91,52,255))
    d.rectangle([20,24,25,29],fill=(238,186,92,255))
    d.rectangle([21,25,24,28],fill=(255,238,170,255))
    return im
def sprite_b(step=0):
    im=Image.new('RGBA',(32,48),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.polygon([(7,6),(16,2),(25,6),(27,18),(22,25),(10,25),(5,18)],fill=(44,38,31,255))
    d.polygon([(11,8),(16,6),(21,8),(22,16),(19,22),(13,22),(10,16)],fill=(84,72,56,255))
    d.rectangle([12,12,20,16],fill=(117,94,70,255))
    d.rectangle([11,22,21,34],fill=(63,56,46,255))
    d.polygon([(6,22),(3,36),(10,36),(12,27)],fill=(52,47,39,255))
    d.polygon([(26,22),(29,36),(22,36),(20,27)],fill=(52,47,39,255))
    d.rectangle([12,34,15,42+step],fill=(43,38,32,255))
    d.rectangle([17-step,34,20,42],fill=(43,38,32,255))
    d.line([24,14,30,44],fill=(126,95,57,255),width=2)
    d.ellipse([28,42,32,46],fill=(160,129,78,255))
    d.rectangle([8,25,11,34],fill=(95,72,47,255))
    return im
def sprite_c(step=0):
    im=Image.new('RGBA',(32,48),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.ellipse([7,15,25,35],fill=(80,125,145,80))
    d.polygon([(10,8),(16,3),(22,8),(25,20),(22,31),(19,40),(16,44),(13,40),(10,31),(7,20)],fill=(118,164,176,190))
    d.polygon([(12,10),(16,7),(20,10),(21,18),(19,25),(18,34),(14,34),(13,25),(11,18)],fill=(164,202,208,190))
    d.ellipse([13,10,19,17],fill=(196,224,226,220))
    d.ellipse([15,12,17,15],fill=(36,56,64,255))
    d.line([10,24,5,35],fill=(125,170,180,170),width=1)
    d.line([22,24,27,35],fill=(125,170,180,170),width=1)
    d.line([16,27,16,41],fill=(100,150,164,110),width=3)
    return im
def panel(im,x,y,title,sub,func,color):
    d=ImageDraw.Draw(im); d.rectangle([x,y,x+286,y+420],fill=PANEL,outline=LINE)
    d.text((x+14,y+12),title,font=F(22),fill=TEXT)
    d.text((x+14,y+42),sub,font=F(14),fill=DIM)
    for i,step in enumerate([0,2]):
        s=func(step).resize((128,192),Image.NEAREST)
        im.alpha_composite(s,(x+15+i*132,y+78))
    # baseline / frame
    d.line([x+20,y+270,x+266,y+270],fill=(67,65,58,255))
    d.text((x+144,y+330),"idle / walk",font=F(14),fill=DIM,anchor="mm")
    d.text((x+144,y+374),color,font=F(14),fill=TEXT,anchor="mm")
im=Image.new('RGBA',(W,H),BG); d=ImageDraw.Draw(im)
d.text((32,24),"守墓人伊莲 · 新模型候选",font=F(30),fill=TEXT)
d.text((32,68),"32×48 硬边像素；左边为 idle，右边为行走帧；仅预览，未改游戏。",font=F(16),fill=DIM)
# current
try:
    cur=Image.open('graphics/coast/pilgrim.png').convert('RGBA').resize((128,192),Image.NEAREST)
    im.alpha_composite(cur,(45,190))
except Exception: pass
d.text((330,24),"",font=F(1),fill=TEXT)
panel(im,32,120,"A · 提灯守墓修女","兜帽 + 面纱 + 提灯；轮廓最清楚",sprite_a,"推荐：暖灯提供护送目标焦点")
panel(im,338,120,"B · 灰袍守墓人","旧守墓人；法杖 + 行囊，更低调",sprite_b,"备选：接近旧版，但暗处不易读")
panel(im,644,120,"C · 幽魂守墓人","半透明蓝白幽魂；和亡者敌人区分明显",sprite_c,"备选：氛围强，但“活人的誓约”会改动")
d.text((950,190),"当前模型",font=F(20),fill=TEXT)
d.text((950,222),"pilgrim.png",font=F(14),fill=DIM)
# current model panel separately
d.rectangle([932,120,1248,540],fill=PANEL,outline=LINE)
pil=Image.open('graphics/coast/pilgrim.png').convert('RGBA')
for i in range(2):
    s=pil.resize((128,128),Image.NEAREST)
    im.alpha_composite(s,(952+i*132,190+i*10))
d.text((1090,380),"当前 64×64；偏大、偏旅人",font=F(14),fill=TEXT,anchor="mm")
d.text((1090,410),"需要换成更小、更像守墓人的角色",font=F(14),fill=DIM,anchor="mm")
os.makedirs('docs/visual/concept/abbey',exist_ok=True)
im.convert('RGB').save('docs/visual/concept/abbey/escort_model_options.png')
print('saved escort_model_options.png')
