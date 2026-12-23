extends Node

# 场景脚步：布靴（默认）、草地/土路、木板/室内、水域/近水泥地。
# 皮革软步与石板/硬地两个候选按验收结果不接入游戏。
# 每个 v2 脚步文件内部含主声 + 约 0.24s 后的第二声，同为 0.48s。
# 每个地形两套双声变体（A/B），连续行走时交替播放，降低重复感。

const VARIANTS := {
	"cloth": [
		preload("res://audio/footsteps/step_cloth.wav"),
		preload("res://audio/footsteps/step_cloth_b.wav"),
	],
	"grass": [
		preload("res://audio/footsteps/step_grass.wav"),
		preload("res://audio/footsteps/step_grass_b.wav"),
	],
	"wood": [
		preload("res://audio/footsteps/step_wood.wav"),
		preload("res://audio/footsteps/step_wood_b.wav"),
	],
	"mud": [
		preload("res://audio/footsteps/step_mud.wav"),
		preload("res://audio/footsteps/step_mud_b.wav"),
	],
}

# 各脚步源文件响度不同，按 RMS 近似对齐（Sfx 池为 -7dB，脚步再压低）。
const TERRAIN_VOLUME_DB := {
	"cloth": -10.0,
	"grass": -8.5,
	"wood": -10.0,
	"mud": -6.0,
}

const DEFAULT_TERRAIN := "cloth"
# 行走：与模型完整双脚切换周期一致（左脚→右脚→左脚 = CLASS_WALK_STEP_TIME 0.20s × 4）。
# 每个双声文件一次含两次落脚声，因此每秒平均落脚数仍与模型单脚切换一致。
const WALK_INTERVAL := 0.80
# 奔跑：按验收指定 0.40 秒/步，明显快于行走。
const RUN_INTERVAL := 0.40
const VOICE_COUNT := 2

const GRASS_SCENES := [
	"res://scenes/level/game.tscn",
	"res://scenes/maps/grayfir_village_overworld.tscn",
	"res://scenes/prologue/grayfir_village.tscn",
	"res://scenes/prologue/plaza.tscn",
	"res://scenes/prologue/east_gate.tscn",
	"res://scenes/maps/route_101_overworld.tscn",
	"res://scenes/maps/sacred_valley_overworld.tscn",
	"res://scenes/maps/route_110_overworld.tscn",
	"res://scenes/maps/route_120_overworld.tscn",
	"res://scenes/maps/route_130_overworld.tscn",
	"res://scenes/maps/birch_woodland_overworld.tscn",
]

const WOOD_SCENES := [
	"res://scenes/town/guild_interior.tscn",
	"res://scenes/prologue/player_house.tscn",
	"res://scenes/prologue/gareth_house.tscn",
	"res://scenes/prologue/blacksmith.tscn",
	"res://scenes/coast/wreck_interior.tscn",
]

const CLOTH_SCENES := [
	"res://scenes/maps/route_140_overworld.tscn",
	"res://scenes/maps/white_deer_town_overworld.tscn",
	"res://scenes/maps/oathbreak_abbey_overworld.tscn",
	"res://scenes/monastery/monastery.tscn",
	"res://scenes/maps/red_ash_coast_overworld.tscn",
	"res://scenes/coast/coast.tscn",
	"res://scenes/coast/lighthouse_interior.tscn",
	"res://scenes/coast/final_island.tscn",
	"res://scenes/maps/ember_crown_island_overworld.tscn",
	"res://scenes/prologue/white_deer_town.tscn",
	"res://scenes/coast/sea_route.tscn",
]

const MONASTERY_ZONES := [
	# 西侧回廊花园水池及近水岸边（池面显示/碰撞中心约 (-160, 762)，池面半径约 86×56，泥水区略大于池面）。
	{"type": "ellipse", "center": Vector2(-160, 762), "radius": Vector2(112, 82), "terrain": "mud"},
]

const WHITE_DEER_ZONES := [
	# 码头木栈桥优先于水面。
	{"type": "rect", "rect": Rect2(812, 391, 96, 92), "terrain": "wood"},
	{"type": "rect", "rect": Rect2(744, 424, 224, 132), "terrain": "mud"},
]

const COAST_ZONES := [
	# 沉船入口木栈道 / 沉船宝库木地板 / 宝库门口。
	{"type": "rect", "rect": Rect2(920, 1420, 60, 100), "terrain": "wood"},
	{"type": "rect", "rect": Rect2(1530, 1300, 160, 140), "terrain": "wood"},
	{"type": "rect", "rect": Rect2(1590, 1440, 40, 20), "terrain": "wood"},
	# 低滩湿沙与近海边缘。
	{"type": "rect", "rect": Rect2(64, 1500, 2272, 80), "terrain": "mud"},
	# 沉船湾浅滩与海藻地边缘。
	{"type": "ellipse", "center": Vector2(950, 1455), "radius": Vector2(210, 44), "terrain": "mud"},
]

const SCENE_ZONES := {
	"res://scenes/maps/birch_woodland_overworld.tscn": [
		# 修好的木桥。
		{"type": "rect", "rect": Rect2(382, 1148, 36, 136), "terrain": "wood"},
		# 前哨营地木台。
		{"type": "rect", "rect": Rect2(112, 994, 176, 144), "terrain": "wood"},
		# 出生点右侧水塘近水岸边。
		{"type": "ellipse", "center": Vector2(300, -130), "radius": Vector2(84, 68), "terrain": "mud"},
		# 林地池塘近水岸边。
		{"type": "ellipse", "center": Vector2(-96, 360), "radius": Vector2(112, 82), "terrain": "mud"},
	],
	"res://scenes/maps/sacred_valley_overworld.tscn": [
		# 神谕山谷水池及近水岸边。
		{"type": "ellipse", "center": Vector2(620, 290), "radius": Vector2(175, 112), "terrain": "mud"},
	],
	"res://scenes/maps/oathbreak_abbey_overworld.tscn": MONASTERY_ZONES,
	"res://scenes/monastery/monastery.tscn": MONASTERY_ZONES,
	"res://scenes/maps/white_deer_town_overworld.tscn": WHITE_DEER_ZONES,
	"res://scenes/maps/red_ash_coast_overworld.tscn": COAST_ZONES,
	"res://scenes/coast/coast.tscn": COAST_ZONES,
}

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _variant_cursor := {}
var _moving := false
var _timer := 0.0


func _ready() -> void:
	for i in VOICE_COUNT:
		var player := AudioStreamPlayer.new()
		player.name = "StepVoice%d" % i
		player.bus = "SFX"
		add_child(player)
		_players.append(player)


func update(delta: float, direction: Vector2, running: bool, world_pos: Vector2, sailing: bool) -> void:
	if sailing or direction.length_squared() <= 0.0001:
		_moving = false
		_timer = 0.0
		return
	var interval := RUN_INTERVAL if running else WALK_INTERVAL
	if not _moving:
		_moving = true
		_timer = 0.0
	_timer -= delta
	if _timer <= 0.0:
		_timer = interval
		_play_step(world_pos)


func reset() -> void:
	_moving = false
	_timer = 0.0
	for player in _players:
		player.stop()


func _play_step(world_pos: Vector2) -> void:
	if DisplayServer.get_name() == "headless" or _players.is_empty():
		return
	var scene_path := ""
	var scene := get_tree().current_scene
	if scene != null:
		scene_path = scene.scene_file_path
	var terrain := resolve_terrain(scene_path, world_pos)
	var variants: Array = VARIANTS.get(terrain, VARIANTS[DEFAULT_TERRAIN])
	if variants.is_empty():
		return
	var variant_index := int(_variant_cursor.get(terrain, 0)) % variants.size()
	_variant_cursor[terrain] = (variant_index + 1) % variants.size()
	var stream: AudioStream = variants[variant_index]
	if stream == null:
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = 1.0
	player.volume_db = float(TERRAIN_VOLUME_DB.get(terrain, -10.0))
	player.play()


func resolve_terrain(scene_path: String, world_pos: Vector2) -> String:
	for zone in SCENE_ZONES.get(scene_path, []):
		if _zone_contains(zone, world_pos):
			return str(zone.get("terrain", DEFAULT_TERRAIN))
	if scene_path in GRASS_SCENES:
		return "grass"
	if scene_path in WOOD_SCENES:
		return "wood"
	if scene_path in CLOTH_SCENES:
		return "cloth"
	return DEFAULT_TERRAIN


func _zone_contains(zone: Dictionary, pos: Vector2) -> bool:
	match str(zone.get("type", "")):
		"rect":
			var rect: Rect2 = zone["rect"]
			return rect.has_point(pos)
		"circle":
			var center: Vector2 = zone["center"]
			return pos.distance_to(center) <= float(zone["radius"])
		"ellipse":
			var center: Vector2 = zone["center"]
			var radius: Vector2 = zone["radius"]
			var delta := pos - center
			if radius.x <= 0.0 or radius.y <= 0.0:
				return false
			var nx := delta.x / radius.x
			var ny := delta.y / radius.y
			return nx * nx + ny * ny <= 1.0
	return false
