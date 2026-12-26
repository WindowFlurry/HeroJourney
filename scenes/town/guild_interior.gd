extends "res://scenes/prologue/prologue_scene_base.gd"

## 冒险者公会 · 主厅（白鹿镇）
## 内饰方案见 docs/视觉美化_冒险者公会内饰概念.md
## 房间 480×272 世界单位 = 30×17 格，1 格 16 单位（素材 1:1，1 像素 = 1 单位）。

const TOWN_SCENE := "res://scenes/maps/white_deer_town_overworld.tscn"

const FLOOR_TEX: Texture2D = preload("res://graphics/town/guild/floor_room.png")
const WALL_TEX: Texture2D = preload("res://graphics/town/guild/wall_plaster.png")
const TIMBER_TEX: Texture2D = preload("res://graphics/town/guild/timber.png")
const BEAM_H_TEX: Texture2D = preload("res://graphics/town/guild/beam_h.png")
const POST_V_TEX: Texture2D = preload("res://graphics/town/guild/post_v.png")
const BRACE_TEX: Texture2D = preload("res://graphics/town/guild/brace.png")
const COUNTER_FRONT: Texture2D = preload("res://graphics/town/guild/counter_front.png")
const COUNTER_SIDE: Texture2D = preload("res://graphics/town/guild/counter_side.png")
const FIREPLACE: Texture2D = preload("res://graphics/town/guild/fireplace.png")
const QUEST_BOARD: Texture2D = preload("res://graphics/town/guild/quest_board.png")
const DAIS: Texture2D = preload("res://graphics/town/guild/dais.png")
const MAP_TABLE: Texture2D = preload("res://graphics/town/guild/map_table.png")
const STOOL: Texture2D = preload("res://graphics/town/guild/stool.png")
const BANNER: Texture2D = preload("res://graphics/town/guild/banner.png")
const RUG_RED: Texture2D = preload("res://graphics/town/guild/rug_red.png")
const RUG_FUR: Texture2D = preload("res://graphics/town/guild/rug_fur.png")
const SHIELD: Texture2D = preload("res://graphics/town/guild/shield.png")
const STAIRS: Texture2D = preload("res://graphics/town/guild/stairs.png")
const BENCH: Texture2D = preload("res://graphics/town/guild/bench.png")
const CHAIR: Texture2D = preload("res://graphics/town/guild/chair.png")
const BADGES: Array[Texture2D] = [
	preload("res://graphics/town/guild/badge_0.png"),
	preload("res://graphics/town/guild/badge_1.png"),
	preload("res://graphics/town/guild/badge_2.png"),
	preload("res://graphics/town/guild/badge_3.png"),
	preload("res://graphics/town/guild/badge_4.png"),
	preload("res://graphics/town/guild/badge_5.png"),
]
const BARREL: Texture2D = preload("res://graphics/town/guild/barrel_guild.png")
const CRATE: Texture2D = preload("res://graphics/town/guild/crate_guild.png")
const CHEST: Texture2D = preload("res://graphics/town/guild/chest_guild.png")
const PLANT: Texture2D = preload("res://graphics/town/guild/plant.png")
const DOOR: Texture2D = preload("res://graphics/town/guild/door_guild.png")
const TAPESTRY: Texture2D = preload("res://graphics/town/guild/tapestry.png")
const LIGHT_TEX: Texture2D = preload("res://graphics/camp/light_radial.png")
const GLOW_TEX: Texture2D = preload("res://graphics/fx/glow_white.png")
const BOUNTY_BOARD_SCENE: PackedScene = preload("res://scenes/bounty/bounty_board.tscn")

const ENTRANCE := Vector2(240, 198)
const DOOR_POS := Vector2(240, 230)
const COUNTER_POS := Vector2(280, 178)
const BOARD_POS := Vector2(176, 76)
const DAIS_POS := Vector2(272, 116)
const SUPPLY_POS := Vector2(440, 212)

var fire_light: PointLight2D
var fire_base := 0.9
var elapsed := 0.0
var prompt_active := false
var _player_at_exit := false
var bounty_board: Control


func on_scene_ready() -> void:
	# 房间节点已烘焙进 guild_interior.tscn（Objects 下），可直接在编辑器 2D 视图里拖；
	# 没有 BakedRoom 标记（纯程序化骨架）时才回退到运行时搭建。
	if get_node_or_null("BakedRoom") == null:
		build_room()
		_build_props()
		_build_lights()
	fire_light = objects.get_node_or_null("FireLight") as PointLight2D
	if fire_light != null:
		fire_base = fire_light.energy
	# 兼容尚未烘焙的骨架场景：米拉不在 Objects 下时补移进去。
	var mira := objects.get_node_or_null("MiraQuestNPC")
	if mira == null:
		mira = get_node_or_null("MiraQuestNPC")
	if mira != null and mira.get_parent() != objects:
		mira.reparent(objects, false)
	# 门洞是一个 Area2D，形状可以在编辑器里拖；进圈后按交互键（默认 F）才离开。
	var exit_area := get_node_or_null("ExitDoorArea") as Area2D
	if exit_area != null:
		exit_area.body_entered.connect(_on_exit_door_entered)
		exit_area.body_exited.connect(_on_exit_door_exited)
	# 门洞下方是画外的暗底：加一道不可见空气墙，玩家只能停在门口，不能走出画面。
	add_blocker(Rect2(226, 252, 28, 24))
	resolve_spawn(ENTRANCE, {"entrance": ENTRANCE, "guild_door": ENTRANCE})
	player.set_spawn_position(ENTRANCE)
	player.z_index = 0   # 和家具同层，交给 Y 排序决定前后
	_player_at_exit = false
	_fix_camera()
	show_map_title("冒险者公会")
	QuestSystem.state_changed.connect(_refresh_guidance)
	Settings.bindings_changed.connect(_refresh_guidance)
	_refresh_guidance()


func _refresh_guidance() -> void:
	QuestSystem.show_town_guidance(hud, true)


func _draw() -> void:
	# 房间外的暗底放在 Objects 里（z=-30）画，这里不再自绘：
	# 节点自身的绘制会盖住所有负 z 的子项。
	pass


func _fix_camera() -> void:
	# 单屏房间：固定镜头，不再跟随玩家
	var player_cam: Node = player.get_node_or_null("Camera2D")
	if player_cam != null:
		player_cam.set("enabled", false)
	var cam := Camera2D.new()
	cam.name = "RoomCamera"
	cam.position = Vector2(240, 136)
	objects.add_child(cam)
	cam.make_current()


# ---------------------------------------------------------------- 房间
func build_room() -> void:
	# 全房间按 Y 轴排序：同一 z 下，y 越大越靠前（挡住后面的东西）
	objects.y_sort_enabled = true
	var modulate_node := CanvasModulate.new()
	modulate_node.color = Color(0.94, 0.90, 0.83)
	add_child(modulate_node)

	# 房间外的暗底（最底层）
	var bg := ColorRect.new()
	bg.position = Vector2(-80, -80)
	bg.size = Vector2(640, 432)
	bg.color = Color(0.055, 0.047, 0.04)
	bg.z_index = -30
	objects.add_child(bg)

	_floor(Rect2(16, 32, 448, 240), 1201)
	_wall(Rect2(0, 0, 480, 80))
	_wall(Rect2(0, 80, 16, 160))
	_wall(Rect2(464, 80, 16, 160))
	_wall(Rect2(0, 240, 228, 32))
	_wall(Rect2(252, 240, 228, 32))

	# 墙脚阴影：让墙与地板分开
	_band(Rect2(16, 80, 448, 3), Color(0.12, 0.08, 0.05, 0.30), -17)
	_band(Rect2(16, 83, 448, 3), Color(0.12, 0.08, 0.05, 0.18), -17)
	_band(Rect2(16, 86, 448, 3), Color(0.12, 0.08, 0.05, 0.09), -17)

	# 护墙板与踢脚线
	_band(Rect2(0, 72, 480, 8), Color(0.447, 0.286, 0.208), -17)
	_band(Rect2(0, 79, 480, 1), Color(0.16, 0.11, 0.08, 0.55), -17)
	_band(Rect2(8, 80, 8, 160), Color(0.447, 0.286, 0.208), -17)
	_band(Rect2(464, 80, 8, 160), Color(0.447, 0.286, 0.208), -17)


func _band(rect: Rect2, color: Color, z: int = -17) -> void:
	var band := ColorRect.new()
	band.position = rect.position
	band.size = rect.size
	band.color = color
	band.z_index = z
	objects.add_child(band)


func _floor(rect: Rect2, _seed_value: int) -> void:
	# 单屏房间用整块地板贴图，避免图块重复
	var sprite := Sprite2D.new()
	sprite.texture = FLOOR_TEX
	sprite.centered = false
	sprite.position = rect.position
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = -20
	objects.add_child(sprite)


func _wall(rect: Rect2) -> void:
	var choices: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
	]
	var layer := add_tile_area(rect, WALL_TEX, choices, 1, int(rect.position.x + rect.position.y) + 7)
	layer.z_index = -18
	add_blocker(rect)


# ---------------------------------------------------------------- 家具
func _prop(tex: Texture2D, center: Vector2, prop_scale: float = 1.0, z: int = 0) -> Sprite2D:
	# 贴图往上挪半高、同时把 offset 下移半高：画面不变，但节点原点落在"脚底"，
	# Y 排序才会按物体底边比较而不是中心。
	var sprite := add_sprite(tex, center, prop_scale)
	var half := tex.get_height() * 0.5 * prop_scale
	sprite.offset = Vector2(0, tex.get_height() * 0.5)
	sprite.position = center - Vector2(0, half)
	sprite.z_index = z
	return sprite


func _add_board_marker() -> void:
	var marker := Panel.new()
	marker.name = "QuestBoardMarker"
	marker.position = Vector2(155, 32)
	marker.size = Vector2(80, 15)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 31
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.30, 0.18, 0.05, 0.97)
	style.border_color = Color(1.0, 0.82, 0.32, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	marker.add_theme_stylebox_override("panel", style)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	var label := Label.new()
	label.name = "Label_委托板_01"
	label.text = "委托板"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.66))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arrow := Label.new()
	arrow.text = "▼"
	arrow.position = Vector2(30, 13)
	arrow.size = Vector2(20, 10)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.add_theme_font_override("font", font)
	arrow.add_theme_font_size_override("font_size", 8)
	arrow.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	arrow.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01))
	arrow.add_theme_constant_override("outline_size", 2)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(arrow)
	add_child(marker)


func _build_props() -> void:
	# 木构架：顶梁 + 腰梁 + 立柱 + 角撑（对齐精修图的墙面粉刷 + 露明木架）
	_prop(BEAM_H_TEX, Vector2(240, 11), 1.0, -14)
	_prop(BEAM_H_TEX, Vector2(240, 36), 1.0, -15)
	for x in [16, 96, 240, 368, 464]:
		_prop(POST_V_TEX, Vector2(x, 80), 1.0, -14)
	var brace_l := _prop(BRACE_TEX, Vector2(14, 24), 1.0, -14)
	brace_l.flip_h = false
	var brace_r := _prop(BRACE_TEX, Vector2(466, 24), 1.0, -14)
	brace_r.flip_h = true

	# 旗帜
	_prop(BANNER, Vector2(118, 56), 1.0, -14)
	# 挂盾（壁炉左侧，对齐精修图的左上角）
	_prop(SHIELD, Vector2(36, 54), 1.0, -14)
	# 委托板 ×2
	_prop(QUEST_BOARD, Vector2(176, 78), 1.0, -14)
	_prop(QUEST_BOARD, Vector2(214, 78), 1.0, -14)
	_add_board_marker()
	# 授勋台上方的公会挂毯
	_prop(TAPESTRY, Vector2(266, 52), 1.0, -14)
	# 六阶徽章 + 两面盾牌（避开楼梯）
	for i in 6:
		_prop(BADGES[i], Vector2(300 + i * 12, 56), 1.0, -14)
	_prop(SHIELD, Vector2(372, 58), 1.0, -14)
	_prop(SHIELD, Vector2(390, 58), 1.0, -14)

	# 柜台（L 形）与授勋台
	_prop(COUNTER_FRONT, Vector2(280, 144), 1.0, 0)
	_prop(COUNTER_SIDE, Vector2(240, 112), 1.0, 0)
	_prop(CHAIR, Vector2(312, 118), 1.0, 0)
	_prop(DAIS, Vector2(272, 96), 1.0, 0)

	# 壁炉区（壁炉贴墙：顶边接房梁、底边落墙脚线；x 对齐精修图的左中位置）
	_prop(FIREPLACE, Vector2(84, 46), 1.0, -8)
	_prop(BENCH, Vector2(142, 104), 1.0, 0)
	_prop(RUG_FUR, Vector2(84, 128), 1.0, -12)
	_prop(BARREL, Vector2(26, 206), 1.0, 0)

	# 洽谈区（圆桌居中偏左下，红毯在左下角）
	_prop(RUG_RED, Vector2(72, 198), 1.0, -12)
	_prop(MAP_TABLE, Vector2(196, 200), 1.0, 0)
	for pos in [Vector2(160, 206), Vector2(232, 206), Vector2(196, 230)]:
		_prop(STOOL, pos, 1.0, 0)

	# 楼梯与仓库
	_prop(STAIRS, Vector2(432, 108), 1.0, -8)
	_prop(BARREL, Vector2(392, 132), 1.0, 0)
	_prop(BARREL, Vector2(408, 140), 1.0, 0)
	_prop(CRATE, Vector2(424, 156), 1.0, 0)
	_prop(PLANT, Vector2(452, 168), 1.0, 0)

	# 寄存补给角
	_prop(CHEST, Vector2(440, 214), 1.0, 0)
	_prop(CRATE, Vector2(408, 218), 1.0, 0)

	# 门
	_prop(DOOR, DOOR_POS, 1.0, -6)
	add_world_label("出口", Vector2(240, 260), 7, Color(0.92, 0.82, 0.62))

	# 碰撞
	add_blocker(Rect2(224, 112, 112, 32))    # 柜台横段
	add_blocker(Rect2(224, 80, 32, 32))      # 后台矮柜（L 形左端）
	add_blocker(Rect2(256, 64, 32, 32))      # 授勋台
	add_blocker(Rect2(60, 86, 48, 10))      # 壁炉炉台
	add_blocker(Rect2(110, 84, 64, 20))      # 靠墙长凳
	add_blocker(Rect2(400, 74, 64, 34))      # 楼梯
	add_blocker(Rect2(172, 182, 48, 36))     # 地图桌


# ---------------------------------------------------------------- 灯光
func _build_lights() -> void:
	fire_light = _add_light(Vector2(84, 78), Color(1.0, 0.60, 0.30), fire_base, 1.25)
	fire_light.name = "FireLight"
	_add_light(Vector2(280, 124), Color(1.0, 0.78, 0.48), 0.55, 1.3).name = "CounterLight"
	_add_light(Vector2(440, 112), Color(1.0, 0.74, 0.44), 0.35, 1.0).name = "StairLight"
	_add_light(Vector2(196, 196), Color(1.0, 0.86, 0.60), 0.35, 0.8).name = "TableLight"
	var door_light := _add_light(Vector2(240, 244), Color(0.85, 0.92, 1.0), 0.25, 1.5)
	door_light.name = "DoorLight"
	door_light.shadow_enabled = false

	# 壁炉火堆的加法光晕
	var glow := add_sprite(GLOW_TEX, Vector2(84, 70), 1.0, Color(1.0, 0.55, 0.22, 0.16))
	glow.name = "FireGlow"
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.z_index = -10
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat


func _add_light(pos: Vector2, color: Color, energy: float, tex_scale: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = tex_scale
	light.shadow_enabled = false
	light.position = pos
	objects.add_child(light)
	return light


# ---------------------------------------------------------------- 交互
func on_scene_process(delta: float) -> void:
	elapsed += delta
	if fire_light != null and is_instance_valid(fire_light):
		fire_light.energy = fire_base * (1.0 + 0.07 * sin(elapsed * 3.1) + 0.04 * sin(elapsed * 7.7))

	if player == null:
		return
	var key := "[%s]" % Settings.binding_text("interact")
	var pos: Vector2 = player.global_position

	if _player_at_exit:
		_show_prompt("%s 离开公会" % key)
		if Input.is_action_just_pressed("interact"):
			_clear_prompt()
			travel_to(TOWN_SCENE, "guild_door")
		return

	# 柜台这一段交给米拉本人（MiraQuestNPC），这里不再挂占位对话

	if pos.distance_to(BOARD_POS) <= 28.0:
		_show_prompt("%s 翻阅委托板" % key)
		if Input.is_action_just_pressed("interact"):
			if not QuestSystem.can_use_guild_board():
				hud.call("show_dialog", "委托板", "公会委托板只向青铜级及以上冒险者开放。先完成见习阶段并接受米拉的授勋。")
			else:
				_open_bounty_board()
		return

	if pos.distance_to(DAIS_POS) <= 26.0:
		_show_prompt("%s 查看阶级墙" % key)
		if Input.is_action_just_pressed("interact"):
			hud.call("show_dialog", "阶级墙",
				"见习、青铜、白银、黄金、秘银、龙冠。六枚徽章从旧到新排开，最右边那枚还空着位置。")
		return

	if pos.distance_to(SUPPLY_POS) <= 30.0:
		if QuestSystem.has_pending_chapter_supply():
			_show_prompt("%s 领取第%d章补给" % [key, QuestSystem.pending_chapter_supply_number()])
			if Input.is_action_just_pressed("interact"):
				_claim_chapter_supply()
		else:
			_show_prompt("%s 查看寄存补给" % key)
			if Input.is_action_just_pressed("interact"):
				hud.call("show_notice", "当前没有可领取的章节补给", 1.8)
		return

	_clear_prompt()


func _show_prompt(text: String) -> void:
	hud.call("show_interaction", text)
	prompt_active = true


func _clear_prompt() -> void:
	if prompt_active:
		hud.call("clear_interaction")
		prompt_active = false


func _claim_chapter_supply() -> void:
	var result := QuestSystem.claim_chapter_supply()
	if not bool(result.get("ok", false)):
		hud.call("show_notice", "当前没有可领取的章节补给", 1.8)
		return
	SaveGame.save_game("白鹿镇公会")
	hud.call("show_notice", "获得第%d章补给：血药 ×2、法力药水 ×2" % int(result.get("number", 0)), 2.6)


func _open_bounty_board() -> void:
	if bounty_board == null or not is_instance_valid(bounty_board):
		bounty_board = BOUNTY_BOARD_SCENE.instantiate() as Control
		bounty_board.z_index = 70
		if hud is CanvasLayer:
			hud.add_child(bounty_board)
		else:
			add_child(bounty_board)
	bounty_board.call("open", player)


# ---------------------------------------------------------------- 门洞
func _on_exit_door_entered(body: Node2D) -> void:
	if body != player:
		return
	_player_at_exit = true


func _on_exit_door_exited(body: Node2D) -> void:
	if body != player:
		return
	_player_at_exit = false
	_clear_prompt()


func on_after_revive() -> void:
	player.global_position = ENTRANCE
	_player_at_exit = false
	_clear_prompt()
