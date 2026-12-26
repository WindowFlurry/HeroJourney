"""Bake small, actor-free terrain plates in the coordinate space of MinimapData."""
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter

assets = Path(__file__).resolve().parents[2] / 'scenes/visual/assets'
out = assets / 'field_atlas'
out.mkdir(exist_ok=True)
plates = {
    'grayfir_village': ('grayfir/harvest', 320, 230, 960, 540),
    'white_deer_town': ('white_deer/crossroads', 320, 270, 960, 540),
    'route_101': ('sacred/pilgrim_path', 320, 230, 960, 540),
    'sacred_valley': ('sacred/oracle_basin', 320, 230, 960, 540),
    'east_gate': ('east_gate/yard', 320, 230, 800, 360),
    'route_110': ('route_110/crossing', 320, 270, 960, 540),
    'birch_woodland': ('birch/woodland', 316, 128, 1680, 1820),
    'coast': ('coast/salt_shore', 272, 160, 2272, 1728),
    'final_island': ('final_island/blackshore', 280, 180, 1040, 620),
    'wreck_interior': ('tide/hold', 0, 80, 480, 340),
    'lighthouse_interior': ('tide/chamber', 0, 80, 480, 340),
}
for road in ['route_120', 'route_130', 'route_140']:
    plates[road] = (road + '/road', 320, 270, 960, 540)

def load(name):
    return Image.open(assets / (name + '.png')).convert('RGBA')

for region, (name, left, top, w, h) in plates.items():
    src = load(name).crop((left, top, left + w, top + h))
    if region == 'grayfir_village':
        for house, x, y in [('cottage',167,292), ('manor',385,241), ('market',739,256), ('smithy',435,460)]:
            src.alpha_composite(load('grayfir/' + house), (x-108,y-128))
        for x,y in [(57,245),(215,174),(470,137),(542,129),(609,144),(868,215),(250,451),(311,448),(880,457),(535,469),(614,504)]:
            src.alpha_composite(load('grayfir/spruce'), (x-50,y-125))
    if region == 'white_deer_town':
        for house, x, y in [('inn',187,151), ('guild',720,154), ('shop',205,408), ('forge',740,408)]:
            src.alpha_composite(load('white_deer/' + house + '_front'), (x-130,y-156))
    if region == 'route_110':
        src.alpha_composite(load('route_110/shelter'), (531,131))
        src.alpha_composite(load('route_110/weathered_stag'), (282,133))
    if region == 'coast':
        for prop,x,y in [('galleon',950,1430),('beacon_off',700,800)]:
            obj=load('coast/'+prop)
            src.alpha_composite(obj,(x-64-obj.width//2,y-48-obj.height))
    # Keep detail at the scale of roads and roofs, not individual blades of grass.
    scale = min(0.5, 640/max(w,h))
    small = src.convert('RGB').resize((round(w*scale),round(h*scale)), Image.Resampling.BOX)
    small = small.filter(ImageFilter.MedianFilter(3))
    small = ImageEnhance.Color(small).enhance(0.84)
    small = Image.blend(small,Image.new('RGB',small.size,'#193031'),0.16)
    small.quantize(36,dither=Image.Dither.NONE).convert('RGB').save(out/(region+'.png'))
