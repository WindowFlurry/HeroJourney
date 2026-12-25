"""Native 176 x 144 cells. Foot pivot (88,132); second row is the awakened palette."""
from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[2] / 'scenes/visual/assets/actors'
ink, dark, steel, light, edge = '#111424','#222639','#485268','#8694a1','#d5ded4'
bronze, gold, sun = '#784329','#d5994a','#ffe596'


def poly(points, color, border=None):
    pen.polygon(points, color, border)


def line(points, color, width=1):
    pen.line(points, color, width)


def jewel(x,y,r,c):
    poly([(x,y-r*2),(x+r,y),(x,y+r*2),(x-r,y)],c,ink)
    poly([(x,y-r*2+2),(x,y+r),(x-r+1,y)],'#fffacb')


def moir(f, hot):
    c = '#87fff3' if hot else '#48c5ff'
    # Hem, embroidered panels and birch-bark collar.
    for s in [-1,1]:
        def side(points, color, border=None):
            poly([(88+s*x,y) for x,y in points],color,border)
        side([(0,42),(28,57),(32,95),(44,122),(26,116),(18,131),(0,127)],dark,ink)
        side([(10,61),(22,58),(26,92),(36,116),(23,109),(18,119)],steel)
        side([(6,80),(14,84),(23,122),(15,129),(5,125)],light,ink)
        side([(6,80),(10,84),(18,120),(14,126)],steel)
        side([(0,48),(22,47),(38,61),(28,60),(34,69),(7,64)],light,ink)
        side([(3,54),(22,49),(34,58),(16,55),(6,61)],edge)
        for j in range(3):
            x=88+s*(5+j*5)
            pen.rectangle((x,62-j*2,x+1,64-j*2),gold)
        if hot:
            line([(88+s*12,48),(88+s*29,32),(88+s*33,14)],gold,3)
            line([(88+s*30,30),(88+s*40,23),(88+s*41,17)],sun,2)
            line([(88+s*30,29),(88+s*24,17)],sun,2)
        jewel(88+s*41,42+(f*3+s*5)%12,3,c)
    poly([(63,39),(66,22),(77,13),(96,10),(110,22),(114,42),(103,53),(84,60),(66,50)],steel,ink)
    poly([(65,34),(71,21),(83,15),(98,14),(79,22),(72,36)],light)
    poly([(70,40),(76,29),(89,23),(105,33),(108,45),(88,57),(72,48)],ink,gold)
    poly([(103,31),(110,42),(105,50),(88,58),(103,44)],dark)
    for x in [79,94]:
        pen.ellipse((x-4,36,x+4,44),'#174d80')
        pen.rectangle((x-2,37,x+2,42),c)
        line([(x,38),(x,41)],'#ffffff',2)
    jewel(88,21,3,gold)
    jewel(88,65,4,c)
    line([(66,89),(87,92),(110,89)],bronze,5)
    line([(66,88),(87,91),(109,88)],gold,2)
    for i in range(3): jewel(88,94+i*10,3,c if hot else gold)
    x,y=[(51,40),(51,38),(54,32),(46,43),(54,32),(47,69)][f]
    line([(45,128),(x,y+12),(x-9,y),(x-5,y-12)],ink,6)
    line([(44,126),(x-1,y+12),(x-10,y),(x-6,y-12)],gold,2)
    line([(x,y+12),(x+10,y),(x+6,y-12)],bronze,4)
    jewel(x,y,7 if f==2 else 5,c)
    for j in [16,19,22]: line([(x-4,y+j),(x+3,y+j)],sun)
    pen.ellipse((42,72,54,84),dark,gold)
    x,y=(126,48) if f==3 else (121,78)
    line([(109,61),(x,y)],ink,14)
    line([(109,61),(x,y)],steel,10)
    pen.ellipse((x-6,y-6,x+6,y+6),dark,gold)
    pen.ellipse((x-3,y+21,x+3,y+27),gold,ink)
    poly([(x-10,y+23),(x-7,y+10),(x,y+6),(x+7,y+10),(x+10,y+23)],gold,ink)
    line([(x-5,y+18),(x-3,y+11),(x,y+9)],sun,2)
    line([(x-9,y+21),(x+9,y+21)],bronze,2)
    if f==4:
        for k in range(5): jewel(60+k*14,70+abs(k-2)*7,3,c)


def roland(f,hot):
    c='#ffba54' if hot else '#74e1ec'
    cloth='#982e35' if hot else '#234f66'
    poly([(79,57),(118,49),(134,67),(140,93),(164,115),(133,109),(147,124),(104,111)],cloth,ink)
    line([(126,64),(137,96),(157,112),(129,106),(142,121)],gold,2)
    # Discard the old sword; keep engraved plate and helm from the actor sheet.
    body=knight.crop((0,0,120,120)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    ImageDraw.Draw(body).polygon([(0,0),(25,0),(25,32),(38,64),(24,70),(0,82)],(0,0,0,0))
    cell.alpha_composite(body,(28,17))
    poly([(78,27),(79,17),(92,17),(96,26)],bronze,ink)
    line([(79,22),(91,21)],sun,2)
    line([(81,23),(87,14),(102,10),(118,15),(129,30),(114,24)],ink,9)
    line([(81,23),(87,14),(102,10),(118,15),(129,30),(114,24)],cloth,6)
    line([(83,20),(92,12),(107,11),(120,18)],c,2)
    line([(57,48),(65,50),(78,48)],c,2)
    line([(57,49),(63,50)],sun)
    poly([(77,85),(101,83),(100,116),(88,126),(78,116)],cloth,gold)
    jewel(89,103,4,c)
    # Blade rotates around a fixed gauntlet, with a long central fuller.
    x,y=[(54,86),(55,85),(63,70),(56,83),(50,90),(56,99)][f]
    dx,dy=[(-.45,-.89),(-.56,-.83),(.12,-.99),(-.99,-.10),(-.9,.43),(-.86,.5)][f]
    def p(a,b): return (round(x+dx*a-dy*b),round(y+dy*a+dx*b))
    line([p(-12,0),p(14,0)],ink,7)
    poly([p(9,-7),p(43,-5),p(53,0),p(43,5),p(9,7)],steel,ink)
    poly([p(10,-6),p(42,-4),p(51,0),p(11,0)],edge)
    line([p(12,0),p(46,0)],c if hot else bronze,2)
    line([p(11,-12),p(8,0),p(11,12)],ink,6)
    line([p(11,-12),p(8,0),p(11,12)],gold,3)
    jewel(x,y,4,c)
    x=75 if f==4 else 118
    y=58 if f==4 else 63
    for k,col in [(0,ink),(2,gold),(4,dark),(6,cloth)]:
        poly([(x-21+k,y+5+k),(x,y+k),(x+21-k,y+5+k),(x+17-k,y+37-k),(x,y+53-k),(x-17+k,y+37-k)],col)
    line([(x,y+6),(x,y+45)],gold,3)
    line([(x-13,y+18),(x+13,y+18)],sun,2)
    jewel(x,y+21,6,c)
    for s in [-1,1]: line([(x+s*13,y+11),(x+s*10,y+30),(x+s*5,y+35)],light)


def ska(f,hot):
    c='#ffca49' if hot else '#ff6b26'
    shell='#452633' if hot else '#322b37'
    body=drake.crop((0,0,172,172))
    cell.alpha_composite(body,(2,9))
    for j,(x,y,h) in enumerate([(71,38,23),(87,49,27),(99,62,24),(111,76,20),(122,92,15),(137,106,11)]):
        if hot: h+=5
        poly([(x-7,y+6),(x+6,y-h),(x+10,y-6),(x+8,y+11)],shell,ink)
        poly([(x-5,y+4),(x+6,y-h+3),(x+1,y+2)],'#925146')
        line([(x-5,y+6),(x+2,y),(x+7,y+10)],c,3 if hot else 2)
        line([(x-4,y+5),(x+1,y+1)],sun)
    poly([(48,47),(68,35),(89,22),(80,40),(62,50)],bronze,ink)
    line([(50,46),(69,35),(86,25)],sun,2)
    for x,y in [(85,74),(98,85),(113,99),(85,95)]:
        poly([(x-9,y),(x,y-5),(x+9,y),(x+3,y+9)],shell,ink)
        line([(x-8,y),(x,y-4),(x+7,y)],c,2)
    line([(42,55),(58,50),(65,46)],ink,4)
    line([(42,53),(58,48),(65,44)],gold,2)
    if hot: line([(18,77),(40,78),(55,74),(68,80)],sun,2)
    if f==2:
        poly([(17,77),(53,76),(68,81),(47,94),(21,89)],ink,bronze)
        poly([(23,81),(50,78),(60,81),(43,90),(24,87)],'#ff5621')
        pen.ellipse((29,79,46,87),'#fff298')
        for x in [21,29,49]: poly([(x,77),(x+4,77),(x+2,83)],edge)
    x,y=[(63,104),(61,100),(65,105),(33,92),(43,76),(66,112)][f]
    line([(82,91),(x,y)],ink,20)
    line([(82,91),(x,y)],shell,16)
    line([(79,85),(x,y-6)],c,2)
    for i in range(4):
        a,b=round(82+(x-82)*i/3),round(91+(y-91)*i/3)
        poly([(a-8,b-6),(a,b-9),(a+7,b-3),(a+4,b+7),(a-6,b+5)],shell,ink)
        line([(a-7,b-5),(a,b-8),(a+6,b-3)],'#a37750',2)
        line([(a-6,b-3),(a,b-5)],bronze,2)
    for j in range(3):
        u,v=x+j*6,y+j*2
        poly([(u,v-7),(u+6,v),(u-10,v+9)],sun,ink)


knight=Image.open(root/'still_sworn_sheet.png').convert('RGBA')
drake=Image.open(root/'ska_sheet.png').convert('RGBA')
for paint in [moir,roland,ska]:
    sheet=Image.new('RGBA',(176*6,288))
    for row in range(2):
        for frame in range(6):
            cell=Image.new('RGBA',(176,144))
            pen=ImageDraw.Draw(cell)
            paint(frame,row)
            dx,dy=[(0,0),(0,-2),(1,-3),(-3,0),(0,0),(0,0)][frame]
            if paint==ska and frame==4: dy=3
            if frame==5:
                cell=cell.resize((176,106),Image.Resampling.NEAREST)
                dy=35
            sheet.alpha_composite(cell,(176*frame+dx,144*row+dy))
    sheet.save(root/(paint.__name__+'_guardian.png'))
