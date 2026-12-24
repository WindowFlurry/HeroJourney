extends Node2D

# 失誓修道院统一氛围层：与白桦林地同构的光影 / 装饰 / 音效。
# 只加视觉与声音节点，不改碰撞、战斗、任务、存档。

const KIT := preload("res://scenes/visual/atmosphere_kit.gd")
const AMBIENCE_SCRIPT: Script = preload("res://scenes/level/ambience.gd")
const DECOR_TEX: Texture2D = preload("res://graphics/tilesets/decoration.png")
const FERN: Texture2D = preload("res://graphics/trees/white_birch/white_birch_fern.png")
const FLOWER: Texture2D = preload("res://graphics/trees/white_birch/white_birch_flower.png")
const RUBBLE: Texture2D = preload("res://graphics/monastery/rubble.png")
const PILLAR := preload("res://scenes/visual/assets/abbey/pillar.png")
const BANNER := preload("res://scenes/visual/assets/abbey/banner.png")
const IVY := preload("res://scenes/visual/assets/abbey/ivy.png")
const SHRUB := preload("res://scenes/visual/assets/abbey/shrub.png")
const FOLIAGE := preload("res://scenes/visual/assets/abbey/foliage.png")
const VOTIVES := preload("res://scenes/visual/assets/abbey/votives.png")
const POND_CENTER := Vector2(-160, 762)
const MOON_BEAM_SHADER: Shader = preload("res://scenes/visual/shaders/moon_beam.gdshader")
const TOWER_MOON_DIR := Vector2(-0.80, 0.58)
const MOON_BEAMS := [
	{"name": "GateMoon", "origin": Vector2(1016, 1150), "half_start": 17.0, "half_end": 65.0, "length": 220.0, "intensity": 0.30, "phase": 0.2},
	{"name": "NaveMoon", "origin": Vector2(1060, 728), "half_start": 16.0, "half_end": 56.0, "length": 245.0, "intensity": 0.28, "phase": 0.4},
	{"name": "GardenMoon", "origin": Vector2(18, 607), "half_start": 12.0, "half_end": 58.0, "length": 246.0, "intensity": 0.26, "phase": 0.7},
	{"name": "ReliquaryMoon", "origin": Vector2(448, 514), "half_start": 16.0, "half_end": 42.0, "length": 196.0, "intensity": 0.29, "phase": 0.9},
	{"name": "RoseMoon", "origin": Vector2(888, 80), "half_start": 18.0, "half_end": 52.0, "length": 185.0, "intensity": 0.25, "phase": 1.2},
	{"name": "TowerMoonBeamNorth", "origin": Vector2(1592, 440), "half_start": 15.0, "half_end": 46.0, "length": 240.0, "intensity": 0.50, "phase": 0.0},
	{"name": "TowerMoonBeamEast", "origin": Vector2(1760, 520), "half_start": 24.0, "half_end": 72.0, "length": 290.0, "intensity": 0.45, "phase": 1.7},
]

const FOCUS_POS := Vector2(888, 806)
const FOCUS_COLOR := Color(1.0, 0.42, 0.14)
const FOCUS_ENERGY := 1.3
const FOCUS_SCALE := 2.5
const ACCENT_POS := Vector2(888, 107)
const ACCENT_COLOR := Color(1.0, 0.55, 0.24)
const ACCENT_ENERGY := 0.55
const ACCENT_SCALE := 2.6
const PARTICLE_VISIBILITY := Rect2(-500, -200, 3000, 1700)

# 与白桦林地一致的 5 套 / 66 个粒子：远景雾 10、远景点缀 18、焦点烛尘 14、近景雾 8、近景点缀 16。
const PARTICLE_CONFIGS := [
	{"tex": "fog", "amount": 10, "life": 16.0, "pos": Vector2(950, 620), "box": Vector2(520, 520),
		"vel": Vector2(1.0, 4.0), "s_min": 1.4, "s_max": 2.4, "color": Color(0.70, 0.78, 1.0, 0.085), "additive": false, "z": 30},
	{"tex": "glow", "amount": 18, "life": 7.0, "pos": Vector2(950, 600), "box": Vector2(520, 460),
		"vel": Vector2(1.0, 4.0), "s_min": 0.05, "s_max": 0.10, "color": Color(0.88, 0.82, 0.68, 0.55), "additive": true, "z": 25},
	{"tex": "glow", "amount": 14, "life": 3.8, "pos": Vector2(888, 838), "box": Vector2(70, 50),
		"vel": Vector2(3.0, 9.0), "s_min": 0.06, "s_max": 0.12, "color": Color(1.0, 0.60, 0.28, 0.85), "additive": true, "z": 10},
	{"tex": "fog", "amount": 8, "life": 16.0, "pos": Vector2(888, 840), "box": Vector2(300, 120),
		"vel": Vector2(1.0, 3.0), "s_min": 1.2, "s_max": 2.0, "color": Color(0.70, 0.78, 1.0, 0.075), "additive": false, "z": 30},
	{"tex": "glow", "amount": 16, "life": 7.0, "pos": Vector2(888, 830), "box": Vector2(260, 120),
		"vel": Vector2(1.0, 3.0), "s_min": 0.05, "s_max": 0.10, "color": Color(1.0, 0.82, 0.55, 0.80), "additive": true, "z": 25},
]

const OCCLUDER_SPOTS := [
	# 存档点焦点光附近的柱子、长椅与祭坛（与 4 盏灯预算一起构成光影层次）。
	{"pos": Vector2(620, 852), "size": Vector2(8, 70)},
	{"pos": Vector2(1156, 852), "size": Vector2(8, 70)},
	{"pos": Vector2(620, 432), "size": Vector2(8, 70)},
	{"pos": Vector2(1156, 432), "size": Vector2(8, 70)},
	{"pos": Vector2(690, 702), "size": Vector2(52, 18)},
	{"pos": Vector2(690, 772), "size": Vector2(52, 18)},
	{"pos": Vector2(690, 832), "size": Vector2(52, 18)},
	{"pos": Vector2(1086, 702), "size": Vector2(52, 18)},
	{"pos": Vector2(1086, 772), "size": Vector2(52, 18)},
	{"pos": Vector2(1086, 832), "size": Vector2(52, 18)},
	{"pos": Vector2(888, 852), "size": Vector2(46, 20)},
]

var scene_root: Node
var objects: Node2D
var player: Node2D
var elapsed := 0.0
var focus_light: PointLight2D
var accent_light: PointLight2D
var focus_glow: Sprite2D
var flicker_glows: Array = []


func _ready() -> void:
	scene_root = get_parent()
	if scene_root == null:
		return
	objects = scene_root.get_node_or_null("Objects") as Node2D
	player = get_tree().get_first_node_in_group("Player") as Node2D
	_add_mood()
	_add_lights()
	_add_occluders()
	_add_particles()
	_add_decor()
	_add_tower_moonlight()
	_add_ambience()


func _process(delta: float) -> void:
	elapsed += delta
	if focus_light != null:
		focus_light.energy = KIT.focus_energy(FOCUS_ENERGY, elapsed)
		if focus_glow != null:
			focus_glow.modulate.a = 0.30 + sin(elapsed * 9.0) * 0.035 + sin(elapsed * 15.0) * 0.02
	for entry in flicker_glows:
		var sprite: Sprite2D = entry["sprite"]
		if sprite == null or not is_instance_valid(sprite):
			continue
		var base: Color = entry["color"]
		var depth: float = entry["depth"]
		var value := 1.0 + sin(elapsed * float(entry["speed"]) + float(entry["phase"])) * depth
		sprite.modulate = Color(base.r, base.g, base.b, clampf(base.a * value, 0.0, 1.0))


func _add_mood() -> void:
	if scene_root.get_node_or_null("Mood") == null:
		KIT.make_mood(scene_root, "abbey", Vector2(888, 850))
	KIT.make_global_fog(scene_root, 0.10)


func _add_lights() -> void:
	if scene_root.get_node_or_null("FocusLight") == null:
		focus_light = KIT.make_focus_light(scene_root, FOCUS_POS, FOCUS_COLOR, FOCUS_ENERGY, FOCUS_SCALE)
	if scene_root.get_node_or_null("AccentLight") == null:
		accent_light = KIT.make_accent_light(scene_root, ACCENT_POS, ACCENT_COLOR, ACCENT_ENERGY, ACCENT_SCALE)
	focus_glow = KIT.make_glow(self, FOCUS_POS + Vector2(0, 4), Color(1.0, 0.34, 0.08, 0.30), Vector2(2.2, 1.7), 6, true)
	# 彩窗与关键烛火只用 additive glow 呼吸，不额外占用 Light2D。
	var blue_windows := [
		{"pos": Vector2(600, 42), "scale": Vector2(2.3, 1.9), "alpha": 0.22},
		{"pos": Vector2(888, 50), "scale": Vector2(3.0, 2.7), "alpha": 0.34},
		{"pos": Vector2(1176, 42), "scale": Vector2(2.3, 1.9), "alpha": 0.22},
		{"pos": Vector2(1592, 410), "scale": Vector2(2.3, 2.5), "alpha": 0.32},
		{"pos": Vector2(1776, 520), "scale": Vector2(1.9, 2.4), "alpha": 0.28},
	]
	for i in blue_windows.size():
		var entry: Dictionary = blue_windows[i]
		var glow := KIT.make_glow(self, entry["pos"], Color(0.45, 0.65, 1.0, float(entry["alpha"])), entry["scale"], 3, true)
		flicker_glows.append({
			"sprite": glow, "color": glow.modulate,
			"speed": 1.1 + float(i) * 0.17, "phase": float(i) * 1.3, "depth": 0.22,
		})
	var warm_candles := [
		Vector2(864, 798), Vector2(912, 798), Vector2(864, 98), Vector2(912, 98),
		Vector2(828, 905), Vector2(948, 905), Vector2(330, 631),
		Vector2(790, 1258), Vector2(986, 1258),
		Vector2(560, 592), Vector2(1216, 592),
		Vector2(400, 582), Vector2(1580, 582),
		Vector2(1320, 690), Vector2(1696, 690),
	]
	for i in warm_candles.size():
		var glow := KIT.make_glow(self, warm_candles[i], Color(1.85, 0.72, 0.20, 0.39), Vector2(1.6, 1.4), 3, true)
		flicker_glows.append({
			"sprite": glow, "color": glow.modulate,
			"speed": 5.5 + float(i % 3) * 0.7, "phase": float(i) * 2.1, "depth": 0.26,
		})
	var pond_glow := KIT.make_glow(self, POND_CENTER, Color(0.45, 0.72, 0.72, 0.12), Vector2(2.2, 1.5), 2, true)
	flicker_glows.append({
		"sprite": pond_glow, "color": pond_glow.modulate,
		"speed": 0.9, "phase": 0.4, "depth": 0.18,
	})


func _add_occluders() -> void:
	var occ_parent: Node2D = objects if objects != null else self
	if player != null and player.get_node_or_null("PlayerOccluder") == null:
		KIT.make_occluder(player, Vector2(0, -13), Vector2(10, 26), "PlayerOccluder")
	for i in OCCLUDER_SPOTS.size():
		var spot: Dictionary = OCCLUDER_SPOTS[i]
		KIT.make_occluder(occ_parent, spot["pos"], spot["size"], "PropOccluder%d" % (i + 1))


func _add_particles() -> void:
	KIT.add_particle_suite(self, PARTICLE_CONFIGS, PARTICLE_VISIBILITY)


func _add_decor() -> void:
	# Keep the doorway clear; the paired pillars sit over the existing south wall.
	for side in [-1, 1]:
		var x: int = 888 + side * 78
		_sprite(self, PILLAR, Vector2(x, 926), 1.0).z_index = 1
		_sprite(self, BANNER, Vector2(x, 917), 1.0).z_index = 2
		_sprite(self, VOTIVES, Vector2(888 + side * 60, 924), 1.0).z_index = 2
		_sprite(self, BANNER, Vector2(888 + side * 64, 1207), 1.0).z_index = 2
		for offset in [126, 192, 258]:
			var vines := _sprite(self, IVY, Vector2(888 + side * offset, 1240), 1.0)
			vines.flip_h = side < 0
			_sprite(self, SHRUB, Vector2(888 + side * offset, 956), 1.0)
	for x in [-250, -150, 0]:
		for y in [500, 900, 1100, 1260]:
			_sprite(self, IVY, Vector2(x, y - 31), 1.0).z_index = 2
	for x in [686, 773, 1006, 1090]:
		_sprite(self, FOLIAGE, Vector2(x, 1314), 1.0)
	var decor := Node2D.new()
	decor.name = "AbbeyDecorScatter"
	decor.z_index = 0
	add_child(decor)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	var dry := Color(0.52, 0.47, 0.38, 0.88)
	var dry_dark := Color(0.42, 0.39, 0.33, 0.82)
	var garden_green := Color(0.48, 0.56, 0.44, 0.88)
	var garden_flower := Color(0.64, 0.62, 0.72, 0.82)
	var dust := Color(0.44, 0.44, 0.52, 0.65)

	_scatter_zone(decor, rng, Rect2(310, 940, 1160, 220), 20, 8, 5, 0, dry, dry_dark, [])
	_scatter_zone(decor, rng, Rect2(620, 1228, 530, 86), 8, 4, 0, 0, dry, dry_dark, [])
	_scatter_zone(decor, rng, Rect2(-282, 400, 310, 912), 18, 5, 6, 5, garden_green, dry_dark, [])
	_scatter_zone(decor, rng, Rect2(1812, 522, 564, 364), 8, 4, 0, 0, dry, dry_dark, [])
	_scatter_zone(decor, rng, Rect2(510, 100, 756, 780), 0, 8, 0, 0, dust, dust, [Rect2(864, 96, 48, 800)])
	# 池塘岸边：芦苇与石头（不放进水面）。
	for i in 10:
		var angle := TAU * float(i) / 10.0 + 0.4
		var p := POND_CENTER + Vector2(cos(angle) * 96.0, sin(angle) * 65.0)
		var reed := _sprite(decor, FERN, p, rng.randf_range(0.75, 0.95), Color(0.48, 0.56, 0.46, 0.9))
		reed.flip_h = rng.randf() < 0.5
	for i in 4:
		var angle := TAU * float(i) / 4.0 + 0.9
		var p := POND_CENTER + Vector2(cos(angle) * 98.0, sin(angle) * 68.0)
		_sprite(decor, RUBBLE, p, 0.75, Color(0.62, 0.66, 0.66, 0.9))
	# 残烛周围的一圈浅烛泪。
	for pos in CANDLE_WAX_SPOTS:
		KIT.make_glow(decor, pos, Color(0.92, 0.80, 0.56, 0.16), Vector2(0.55, 0.20), 0, false)
	# 入口前景：深色石柱剪影压住画面下缘（z=19，玩家 z=10，交互文字 z=20 在其上）。
	for pos in [Vector2(548, 1348), Vector2(1228, 1348)]:
		var fg := _sprite(self, PILLAR, pos, 2.0, Color(0.35, 0.40, 0.52, 0.88))
		fg.z_index = 19


const CANDLE_WAX_SPOTS := [
	Vector2(790, 1258), Vector2(986, 1258), Vector2(560, 592), Vector2(1216, 592),
	Vector2(400, 582), Vector2(1580, 582), Vector2(1320, 682), Vector2(1696, 682),
]


func _scatter_zone(parent: Node2D, rng: RandomNumberGenerator, rect: Rect2, tufts: int, rocks: int,
		ferns: int, flowers: int, tint_a: Color, tint_b: Color, exclude_rects: Array) -> void:
	var tuft_regions := [Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16), Rect2(32, 0, 16, 16), Rect2(48, 0, 16, 16)]
	var rock_regions := [Rect2(0, 16, 16, 16), Rect2(16, 16, 16, 16), Rect2(32, 16, 16, 16), Rect2(48, 16, 16, 16)]
	for i in tufts:
		var p := _pick_scatter_spot(rng, rect, exclude_rects)
		if p == Vector2.INF:
			continue
		_atlas_sprite(parent, tuft_regions[rng.randi_range(0, 3)], p, rng.randf_range(0.55, 0.82), tint_a)
	for i in rocks:
		var p := _pick_scatter_spot(rng, rect, exclude_rects)
		if p == Vector2.INF:
			continue
		_atlas_sprite(parent, rock_regions[rng.randi_range(0, 3)], p, rng.randf_range(0.5, 0.78), tint_b)
	for i in ferns:
		var p := _pick_scatter_spot(rng, rect, exclude_rects)
		if p == Vector2.INF:
			continue
		_sprite(parent, FERN, p, rng.randf_range(0.65, 0.9), tint_b)
	for i in flowers:
		var p := _pick_scatter_spot(rng, rect, exclude_rects)
		if p == Vector2.INF:
			continue
		_sprite(parent, FLOWER, p, rng.randf_range(0.6, 0.85), tint_a)


func _pick_scatter_spot(rng: RandomNumberGenerator, rect: Rect2, exclude_rects: Array) -> Vector2:
	for _attempt in 6:
		var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
		if _in_pond_ellipse(p):
			continue
		var blocked := false
		for ex in exclude_rects:
			if (ex as Rect2).has_point(p):
				blocked = true
				break
		if blocked:
			continue
		return p
	return Vector2.INF


func _in_pond_ellipse(pos: Vector2, rx: float = 104.0, ry: float = 78.0) -> bool:
	var d := (pos - POND_CENTER) / Vector2(rx, ry)
	return d.length() < 1.0


func _atlas_sprite(parent: Node2D, region: Rect2, pos: Vector2, sprite_scale: float, tint: Color) -> Sprite2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = DECOR_TEX
	atlas.region = region
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.centered = false
	sprite.offset = Vector2(-region.size.x * 0.5, -region.size.y)
	sprite.position = pos
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.modulate = tint
	sprite.z_index = 0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
	return sprite


func _sprite(parent: Node2D, texture: Texture2D, pos: Vector2, sprite_scale: float, tint: Color = Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = pos
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.modulate = tint
	sprite.z_index = 0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
	return sprite



func _add_tower_moonlight() -> void:
	if get_node_or_null("TowerMoonlight") != null:
		return
	var moonlight := Node2D.new()
	moonlight.name = "TowerMoonlight"
	add_child(moonlight)
	var dir := TOWER_MOON_DIR.normalized()
	var perp := Vector2(-dir.y, dir.x)
	for cfg in MOON_BEAMS:
		var origin: Vector2 = cfg["origin"]
		var w0 := float(cfg["half_start"])
		var w1 := float(cfg["half_end"])
		var beam_end := origin + dir * float(cfg["length"])
		var beam := Polygon2D.new()
		beam.name = str(cfg["name"])
		beam.polygon = PackedVector2Array([
			origin - perp * w0, origin + perp * w0,
			beam_end + perp * w1, beam_end - perp * w1,
		])
		beam.texture = KIT.GLOW_TEX
		var tex_size := KIT.GLOW_TEX.get_size()
		# Polygon2D 的 uv 以贴图像素为单位，之后会按贴图尺寸归一化到 0..1。
		beam.uv = PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.0, tex_size.y),
			Vector2(tex_size.x, tex_size.y), Vector2(tex_size.x, 0.0),
		])
		beam.color = Color(1.0, 1.0, 1.0, 1.0)
		beam.z_index = 0
		beam.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var material := ShaderMaterial.new()
		material.shader = MOON_BEAM_SHADER
		material.set_shader_parameter("intensity", float(cfg["intensity"]))
		material.set_shader_parameter("phase", float(cfg["phase"]))
		beam.material = material
		moonlight.add_child(beam)
	# 光束落点的柔光（additive glow，不新增 Light2D）。
	var pools := [
		{"pos": Vector2(1400, 582), "scale": Vector2(2.7, 1.5), "alpha": 0.16},
		{"pos": Vector2(1522, 690), "scale": Vector2(3.4, 2.0), "alpha": 0.14},
	]
	for pool in pools:
		KIT.make_glow(moonlight, pool["pos"], Color(0.45, 0.64, 1.0, float(pool["alpha"])), pool["scale"], 0, true)
	# 钟与柱在月光中的柔和落影，叠在光柱之上、道具之下。
	var shadows := [
		{"pos": Vector2(1339, 652), "radius": Vector2(17.0, 6.0), "alpha": 0.30},
		{"pos": Vector2(1429, 652), "radius": Vector2(17.0, 6.0), "alpha": 0.30},
		{"pos": Vector2(1519, 652), "radius": Vector2(17.0, 6.0), "alpha": 0.30},
		{"pos": Vector2(1331, 483), "radius": Vector2(13.0, 5.0), "alpha": 0.24},
		{"pos": Vector2(1731, 483), "radius": Vector2(13.0, 5.0), "alpha": 0.24},
		{"pos": Vector2(1582, 448), "radius": Vector2(24.0, 5.0), "alpha": 0.16},
	]
	for shadow in shadows:
		var radius: Vector2 = shadow["radius"]
		var spr := KIT.make_contact_shadow(
			moonlight, shadow["pos"],
			Vector2(radius.x * 2.0 / 32.0, radius.y * 2.0 / 32.0),
			float(shadow["alpha"]), 0
		)
		spr.name = "MoonShadow"


func _add_ambience() -> void:
	if scene_root.get_node_or_null("Ambience") != null:
		return
	var ambience := Node2D.new()
	ambience.name = "Ambience"
	ambience.set_script(AMBIENCE_SCRIPT)
	ambience.set("region", "abbey")
	scene_root.add_child(ambience)
