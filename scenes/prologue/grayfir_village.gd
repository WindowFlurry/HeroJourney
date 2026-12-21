extends "res://scenes/prologue/prologue_scene_base.gd"

const PLAYER_HOUSE_SCENE := "res://scenes/prologue/player_house.tscn"
const GARETH_HOUSE_SCENE := "res://scenes/prologue/gareth_house.tscn"
const PLAZA_SCENE := "res://scenes/prologue/plaza.tscn"
const BLACKSMITH_SCENE := "res://scenes/prologue/blacksmith.tscn"
const EAST_GATE_SCENE := "res://scenes/prologue/east_gate.tscn"

# 与场景里 5 个门贴图（gate_closed 48x24，按各自缩放）的实际显示范围一致。
const ENTRY_ZONES := {
	"player_house": Rect2(91.4, 201.2, 67.2, 33.6),
	"gareth_house": Rect2(552.4, 201.2, 67.2, 33.6),
	"plaza": Rect2(320.4, 75.2, 67.2, 33.6),
	"blacksmith": Rect2(94.4, 375.2, 67.2, 33.6),
	"east_gate": Rect2(626.6, 310.8, 76.8, 38.4),
}

var entries := {}
var entry_prompts := {}


func on_scene_ready() -> void:
	show_map_title("灰杉村")
	entries = ENTRY_ZONES.duplicate()
	entry_prompts = {
		"player_house": "进入玩家住宅",
		"gareth_house": "进入加雷斯的屋子",
		"plaza": "进入中央广场",
		"blacksmith": "进入铁匠铺",
		"east_gate": "前往东门",
	}
	resolve_spawn(Vector2(305, 255), {
		"player_house": Vector2(145, 240),
		"gareth_house": Vector2(560, 240),
		"plaza": Vector2(350, 290),
		"blacksmith": Vector2(165, 390),
		"east_gate": Vector2(660, 330),
	})
	player.set_spawn_position(Vector2(305, 255))
	refresh_objective()


func refresh_objective() -> void:
	if not Global.gareth_talked:
		set_objective("前往加雷斯的屋子")
		set_tutorial("沿村庄道路向东，进入加雷斯的屋子")
	elif Global.profession.is_empty():
		set_objective("前往中央广场选择职业")
		set_tutorial("中央广场位于村庄道路中央")
	elif not Global.tutorial_attack_done or not Global.tutorial_weapon_skill_done:
		set_objective("返回中央广场完成训练")
		set_tutorial("尚未完成全部职业训练")
	elif not Global.prologue_chest_opened:
		set_objective("前往铁匠铺领取补给")
		set_tutorial("铁匠铺位于村庄西南侧")
	else:
		set_objective("前往东门")
		set_tutorial("沿村庄道路向东前往东门")


func on_scene_process(_delta: float) -> void:
	var nearest := ""
	var nearest_distance := INF
	for entry_id in entries:
		var zone: Rect2 = entries[entry_id]
		if not player_in_zone(zone, PLAYER_BODY_RADIUS):
			continue
		var distance: float = player.global_position.distance_to(zone.get_center())
		if distance < nearest_distance:
			nearest = entry_id
			nearest_distance = distance
	if nearest.is_empty():
		hud.call("clear_interaction")
		return
	hud.call("show_interaction", "[%s] %s" % [
		Settings.binding_text("interact"),
		entry_prompts[nearest],
	])
	if not Input.is_action_just_pressed("interact"):
		return
	match nearest:
		"player_house":
			travel_to(PLAYER_HOUSE_SCENE)
		"gareth_house":
			travel_to(GARETH_HOUSE_SCENE)
		"plaza":
			travel_to(PLAZA_SCENE)
		"blacksmith":
			travel_to(BLACKSMITH_SCENE)
		"east_gate":
			travel_to(EAST_GATE_SCENE)


func on_after_revive() -> void:
	player.global_position = Vector2(305, 255)

