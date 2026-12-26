extends "res://scenes/prologue/prologue_scene_base.gd"

const ROUTE_110 := "res://scenes/maps/route_110_overworld.tscn"
const ROUTE_101 := "res://scenes/maps/route_101_overworld.tscn"
const EAST_GATE_SCENE := "res://scenes/prologue/east_gate.tscn"
const DEFAULT_SPAWN := Vector2(168, 330)
# 北门楼贴图 x258..342 y4..68、东门楼贴图 x860..964 y252..328，
# 感应区覆盖门楼附近并保留到达点（(280,82)/(860,320)）在区外。
const NORTH_GATE_ZONE := Rect2(250.0, 0.0, 100.0, 76.0)
const EAST_GATE_ZONE := Rect2(872.0, 276.0, 60.0, 64.0)
const INTRO_LINES := [
	"先用 WASD 移动，鼠标左键朝光标方向普攻；长按左键可以连续攻击。",
	"灰杉村，丰收祭的前夕。你在这里长大，如今到了选定职业的年纪。",
	"按照村子的习俗，祭典前你必须前往神谕山谷，触摸职业石碑，决定今后的道路。",
	"加雷斯爵士让你先去见他。他说，有件事必须在你选定职业前告诉你。",
]
var gate_notice_cooldown := 0.0
var intro_index := 0
var intro_active := false


func on_scene_ready() -> void:
	show_map_title("灰杉村")
	QuestSystem.notify_area_entered("grayfir_village")
	resolve_spawn(DEFAULT_SPAWN, {
		"route_west": Vector2(860, 320),
		"route101": Vector2(280, 82),
		"east_gate": Vector2(860, 320),
	})
	player.set_spawn_position(DEFAULT_SPAWN)
	_refresh_story_objective()
	QuestSystem.state_changed.connect(_refresh_story_objective)
	Settings.bindings_changed.connect(_refresh_story_objective)
	if not hud.dialog_finished.is_connected(_on_dialog_finished):
		hud.dialog_finished.connect(_on_dialog_finished)
	if not Global.prologue_intro_seen and not loaded_from_save:
		call_deferred("_start_intro")


func on_scene_process(delta: float) -> void:
	if intro_active:
		hud.call("clear_interaction")
		return
	gate_notice_cooldown = maxf(gate_notice_cooldown - delta, 0.0)
	if player_in_zone(EAST_GATE_ZONE):
		if QuestSystem.quest_state("C1-MQ03") == "completed":
			if Global.east_gate_cleared:
				travel_to(ROUTE_110, "grayfir")
			else:
				travel_to(EAST_GATE_SCENE)
		else:
			player.global_position.x = EAST_GATE_ZONE.position.x - 4.0
			if gate_notice_cooldown <= 0.0:
				gate_notice_cooldown = 1.5
				hud.call("show_notice", "先完成职业选择、训练与补给，再前往东门")
	elif player_in_zone(NORTH_GATE_ZONE):
		if Global.gareth_talked:
			travel_to(ROUTE_101, "south")
		else:
			player.global_position.y = NORTH_GATE_ZONE.end.y + 6.0
			if gate_notice_cooldown <= 0.0:
				gate_notice_cooldown = 1.5
				hud.call("show_notice", "先与加雷斯交谈，取得离开村庄的许可")


func _start_intro() -> void:
	if intro_active or Global.prologue_intro_seen:
		return
	intro_active = true
	intro_index = 0
	player.call("set_input_locked", true)
	hud.call("show_dialog", "旁白", INTRO_LINES[intro_index])


func _on_dialog_finished() -> void:
	if not intro_active:
		return
	intro_index += 1
	if intro_index < INTRO_LINES.size():
		hud.call("show_dialog", "旁白", INTRO_LINES[intro_index])
		return
	intro_active = false
	Global.prologue_intro_seen = true
	player.call("set_input_locked", false)
	_refresh_story_objective()
	SaveGame.save_game("灰杉村")


func _refresh_story_objective() -> void:
	set_objective(QuestSystem.current_objective_text())
	if QuestSystem.story_finished():
		set_tutorial("")
	elif not Global.gareth_talked:
		set_tutorial("村庄中段的房屋旁站着加雷斯爵士")
	elif Global.profession.is_empty():
		set_tutorial("从村庄北门沿 101 · 神谕山径前往神谕山谷")
	elif not Global.tutorial_attack_done:
		set_tutorial("选中武器，按 [%s] 进行普通攻击" % Settings.binding_text("action"))
	elif not Global.prologue_chest_opened:
		set_tutorial("靠近补给箱，按 [%s] 打开" % Settings.binding_text("interact"))
	elif QuestSystem.quest_state("C1-MQ05") == "completed":
		set_tutorial("")
	else:
		set_tutorial("沿 110 · 灰鹿古道前往白鹿镇" if Global.east_gate_cleared else "沿村庄道路向东前往东门")


func on_after_revive() -> void:
	player.global_position = DEFAULT_SPAWN

