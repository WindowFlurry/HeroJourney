extends Node2D

# 赤烬海岸统一氛围层：与白桦林地同构的光影 / 装饰 / 音效。
# 只加视觉与声音节点，不改碰撞、战斗、任务、存档。

const KIT := preload("res://scenes/visual/atmosphere_kit.gd")
const AMBIENCE_SCRIPT: Script = preload("res://scenes/level/ambience.gd")
const DECOR_TEX: Texture2D = preload("res://graphics/tilesets/decoration.png")
const SHELLS: Texture2D = preload("res://graphics/coast/shells.png")
const DEAD_TREE: Texture2D = preload("res://graphics/monastery/dead_tree.png")

const FOCUS_POS := Vector2(260, 1456)
const FOCUS_COLOR := Color(1.0, 0.36, 0.08)
const FOCUS_ENERGY := 0.94
const FOCUS_SCALE := 1.9
const ACCENT_POS := Vector2(780, 850)
const ACCENT_COLOR := Color(1.0, 0.62, 0.26)
const ACCENT_ENERGY := 0.72
const ACCENT_SCALE := 2.6
const PARTICLE_VISIBILITY := Rect2(-900, -700, 4600, 3200)

# 与白桦林地一致的 5 套 / 66 个粒子：远景海雾 10、远景点缀 18、焦点余烬 14、近景雾 8、近景点缀 16。
const PARTICLE_CONFIGS := [
	{"tex": "fog", "amount": 10, "life": 16.0, "pos": Vector2(1200, 1400), "box": Vector2(900, 420),
		"vel": Vector2(0.6, 1.8), "s_min": 1.4, "s_max": 2.4, "color": Color(0.72, 0.82, 0.86, 0.065), "additive": false, "z": 30},
	{"tex": "glow", "amount": 18, "life": 7.0, "pos": Vector2(1250, 850), "box": Vector2(900, 480),
		"vel": Vector2(1.0, 3.0), "s_min": 0.04, "s_max": 0.09, "color": Color(0.88, 0.82, 0.70, 0.50), "additive": true, "z": 25},
	{"tex": "glow", "amount": 14, "life": 3.8, "pos": Vector2(260, 1454), "box": Vector2(70, 50),
		"vel": Vector2(3.0, 9.0), "s_min": 0.06, "s_max": 0.12, "color": Color(1.0, 0.52, 0.20, 0.85), "additive": true, "z": 10},
	{"tex": "fog", "amount": 8, "life": 16.0, "pos": Vector2(950, 1430), "box": Vector2(300, 100),
		"vel": Vector2(1.0, 3.0), "s_min": 1.2, "s_max": 2.0, "color": Color(0.80, 0.80, 0.72, 0.065), "additive": false, "z": 30},
	{"tex": "glow", "amount": 16, "life": 7.0, "pos": Vector2(330, 1420), "box": Vector2(260, 120),
		"vel": Vector2(1.0, 3.0), "s_min": 0.05, "s_max": 0.10, "color": Color(1.0, 0.82, 0.55, 0.75), "additive": true, "z": 25},
]

const CROW_SPOTS := [
	Vector2(520, 268), Vector2(860, 580), Vector2(1480, 560), Vector2(1120, 285),
]

const OCCLUDER_SPOTS := [
	{"pos": Vector2(360, 1444), "size": Vector2(64, 40)},
	{"pos": Vector2(378, 1522), "size": Vector2(8, 36)},
]

# 原 8 盏静态点光去掉真实 Light2D 后，其余 6 处用 additive glow 呼吸维持发光落点。
const PULSE_GLOWS := [
	{"pos": Vector2(929, 1414), "color": Color(1.8, 0.78, 0.23, 0.54), "scale": Vector2(1.8, 1.6), "speed": 1.6},
	{"pos": Vector2(970, 1414), "color": Color(1.8, 0.78, 0.23, 0.54), "scale": Vector2(1.8, 1.6), "speed": 1.8},
	{"pos": Vector2(845, 1348), "color": Color(1.0, 0.58, 0.24, 0.22), "scale": Vector2(1.6, 1.4), "speed": 1.9},
	{"pos": Vector2(390, 660), "color": Color(0.42, 0.88, 0.82, 0.24), "scale": Vector2(1.8, 1.6), "speed": 1.1},
	{"pos": Vector2(820, 300), "color": Color(1.0, 0.44, 0.16, 0.24), "scale": Vector2(1.8, 1.6), "speed": 1.3},
	{"pos": Vector2(2040, 540), "color": Color(1.0, 0.58, 0.24, 0.24), "scale": Vector2(2.0, 1.8), "speed": 1.4},
	{"pos": Vector2(2030, 700), "color": Color(1.0, 0.50, 0.20, 0.18), "scale": Vector2(2.8, 2.4), "speed": 1.0},
	{"pos": Vector2(880, 820), "color": Color(1.0, 0.50, 0.18, 0.22), "scale": Vector2(1.6, 1.4), "speed": 1.8},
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
	_add_crows()
	_add_ambience()


func _process(delta: float) -> void:
	elapsed += delta
	if focus_light != null:
		focus_light.energy = KIT.focus_energy(FOCUS_ENERGY, elapsed)
		if focus_glow != null:
			focus_glow.modulate.a = 0.32 + sin(elapsed * 9.0) * 0.035 + sin(elapsed * 15.0) * 0.02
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
		KIT.make_mood(scene_root, "coast", Vector2(300, 1440))
	KIT.make_global_fog(scene_root, 0.08)


func _add_lights() -> void:
	if scene_root.get_node_or_null("FocusLight") == null:
		focus_light = KIT.make_focus_light(scene_root, FOCUS_POS, FOCUS_COLOR, FOCUS_ENERGY, FOCUS_SCALE)
	if scene_root.get_node_or_null("AccentLight") == null:
		accent_light = KIT.make_accent_light(scene_root, ACCENT_POS, ACCENT_COLOR, ACCENT_ENERGY, ACCENT_SCALE)
	focus_glow = KIT.make_glow(self, FOCUS_POS + Vector2(0, 0), Color(1.0, 0.30, 0.05, 0.30), Vector2(2.2, 1.8), 6, true)
	for i in PULSE_GLOWS.size():
		var item: Dictionary = PULSE_GLOWS[i]
		var glow := KIT.make_glow(self, item["pos"], item["color"], item["scale"], 4, true)
		flicker_glows.append({
			"sprite": glow, "color": glow.modulate,
			"speed": float(item["speed"]), "phase": float(i) * 1.7, "depth": 0.18,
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
	var decor := Node2D.new()
	decor.name = "CoastDecorScatter"
	add_child(decor)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	var sand_light := Color(0.78, 0.74, 0.66, 0.9)
	var sand_dark := Color(0.60, 0.56, 0.50, 0.85)
	var ash_tint := Color(0.50, 0.46, 0.42, 0.85)
	var ash_dark := Color(0.42, 0.38, 0.36, 0.85)
	var path_tint := Color(0.62, 0.60, 0.54, 0.85)
	# 沙滩带：盐粒草簇、碎石与贝壳（不进入 y>1580 的海水区）。
	_scatter_zone(decor, rng, Rect2(120, 1455, 2200, 110), 18, 14, 0, 12, sand_light, sand_dark)
	# 灰烬崖地表。
	_scatter_zone(decor, rng, Rect2(270, 190, 1460, 180), 12, 10, 0, 0, ash_tint, ash_dark)
	# 石板路与高台边缘。
	_scatter_zone(decor, rng, Rect2(312, 1042, 450, 140), 10, 8, 0, 0, path_tint, ash_dark)
	_scatter_zone(decor, rng, Rect2(890, 722, 820, 86), 10, 8, 0, 0, path_tint, ash_dark)
	# 入口前景：深色枯树剪影压住画面下缘（z=19）。
	for pos in [Vector2(71, 1632), Vector2(458, 1635)]:
		var fg := _sprite(self, DEAD_TREE, pos, 1.9, Color(0.09, 0.09, 0.13, 0.88))
		fg.z_index = 19


func _scatter_zone(parent: Node2D, rng: RandomNumberGenerator, rect: Rect2, tufts: int, rocks: int,
		_ferns: int, shells: int, tint_a: Color, tint_b: Color) -> void:
	var tuft_regions := [Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16), Rect2(32, 0, 16, 16), Rect2(48, 0, 16, 16)]
	var rock_regions := [Rect2(0, 16, 16, 16), Rect2(16, 16, 16, 16), Rect2(32, 16, 16, 16), Rect2(48, 16, 16, 16)]
	for i in tufts:
		var p := _rand_in_rect(rng, rect)
		if p == Vector2.INF:
			continue
		_atlas_sprite(parent, tuft_regions[rng.randi_range(0, 3)], p, rng.randf_range(0.5, 0.78), tint_a)
	for i in rocks:
		var p := _rand_in_rect(rng, rect)
		if p == Vector2.INF:
			continue
		_atlas_sprite(parent, rock_regions[rng.randi_range(0, 3)], p, rng.randf_range(0.45, 0.72), tint_b)
	for i in shells:
		var p := _rand_in_rect(rng, rect)
		if p == Vector2.INF:
			continue
		_sprite(parent, SHELLS, p, rng.randf_range(0.8, 1.1), tint_a)


func _rand_in_rect(rng: RandomNumberGenerator, rect: Rect2) -> Vector2:
	var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
	if p.y > 1570.0:
		p.y = 1570.0
	return p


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
	sprite.z_index = 1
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
	sprite.z_index = 1
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
	return sprite


func _add_crows() -> void:
	KIT.add_crows(self, CROW_SPOTS, "Crow")


func _add_ambience() -> void:
	if scene_root.get_node_or_null("Ambience") != null:
		return
	var ambience := Node2D.new()
	ambience.name = "Ambience"
	ambience.set_script(AMBIENCE_SCRIPT)
	ambience.set("region", "coast")
	scene_root.add_child(ambience)
