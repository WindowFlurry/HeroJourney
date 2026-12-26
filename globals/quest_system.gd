extends Node

signal quest_changed(quest_id: String)
signal chapter_changed(chapter_id: String)
signal chapter_completed(chapter_id: String)
signal guardian_progress_changed
signal state_changed
signal adventure_rank_changed(rank_id: String)
signal promotion_available_changed(available: bool)

enum TownGoal { REGISTER, GUARDIANS, REPORT, SAIL, EPILOGUE, FREE }
const FREE_EXPLORE := "主线已完成 · 自由探索"

const CHAPTERS := {
	"chapter_1": {
		"number": 1,
		"title": "灰杉村之章",
		"subtitle": "从村庄走向白鹿镇",
	},
	"chapter_2": {
		"number": 2,
		"title": "三碑守护者之章",
		"subtitle": "三座誓火，任意顺序",
	},
	"chapter_3": {
		"number": 3,
		"title": "赤冠终焉之章",
		"subtitle": "驶向烬冠岛，终结赤冠",
	},
}

const QUESTS := {
	"C1-MQ01": {"chapter": "chapter_1", "title": "黎明之前", "objective": "与加雷斯交谈", "counts_for_rank": true, "minimum_rank": "novice"},
	"C1-MQ02": {"chapter": "chapter_1", "title": "神的注视", "objective": "沿 101 · 神谕山径前往山谷并选择职业", "counts_for_rank": true, "minimum_rank": "novice"},
	"C1-MQ03": {"chapter": "chapter_1", "title": "初次握剑", "objective": "完成普通攻击训练并领取补给", "counts_for_rank": true, "minimum_rank": "novice"},
	"C1-MQ04": {"chapter": "chapter_1", "title": "翼兽来袭", "objective": "击退两波翼蜥并守住灰杉村东门", "counts_for_rank": true, "minimum_rank": "novice"},
	"C1-MQ05": {"chapter": "chapter_1", "title": "前往白鹿镇", "objective": "沿 110 · 灰鹿古道抵达白鹿镇", "counts_for_rank": true, "minimum_rank": "novice"},
	"C2-MQ01": {"chapter": "chapter_2", "title": "白鹿镇的公会", "objective": "与米拉交谈，接受三碑调查任务", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-B01": {"chapter": "chapter_2", "title": "白桦林的守护者", "objective": "击败灰袍守林人莫尔并点燃林地誓火", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-B02": {"chapter": "chapter_2", "title": "修道院的守护者", "objective": "击败失誓骑士罗兰并点燃誓约誓火", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-B03": {"chapter": "chapter_2", "title": "海崖的守护者", "objective": "击败赤烬龙裔 · 斯卡并点燃海潮誓火", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-MQ02": {"chapter": "chapter_2", "title": "三碑共鸣", "objective": "返回白鹿镇与米拉交谈", "counts_for_rank": true, "minimum_rank": "silver"},
	"C2-MQ03": {"chapter": "chapter_2", "title": "烬潮航线", "objective": "前往白鹿镇码头，准备最终航线", "counts_for_rank": true, "minimum_rank": "silver"},
	"C3-MQ01": {"chapter": "chapter_3", "title": "向烬冠岛进发", "objective": "从白鹿镇码头出海，抵达烬冠岛", "counts_for_rank": true, "minimum_rank": "silver"},
	"C3-MQ02": {"chapter": "chapter_3", "title": "灰烬朝圣路", "objective": "登上烬冠岛，进入龙巢", "counts_for_rank": true, "minimum_rank": "silver"},
	"C3-MQ03": {"chapter": "chapter_3", "title": "赤冠之龙", "objective": "击败瓦洛斯第一阶段", "counts_for_rank": true, "minimum_rank": "gold"},
	"C3-MQ04": {"chapter": "chapter_3", "title": "誓约终结", "objective": "击败瓦洛斯最终阶段", "counts_for_rank": true, "minimum_rank": "gold"},
	"C3-MQ05": {"chapter": "chapter_3", "title": "灰烬之后", "objective": "返回白鹿镇与米拉交谈", "counts_for_rank": true, "minimum_rank": "gold"},
}

const QUEST_ORDER := [
	"C1-MQ01", "C1-MQ02", "C1-MQ03", "C1-MQ04", "C1-MQ05",
	"C2-MQ01", "C2-B01", "C2-B02", "C2-B03", "C2-MQ02", "C2-MQ03",
	"C3-MQ01", "C3-MQ02", "C3-MQ03", "C3-MQ04", "C3-MQ05",
]

const CHAPTER_ORDER := ["chapter_1", "chapter_2", "chapter_3"]

const QUEST_FLOW_HINTS := {
	"C1-MQ01": "在灰杉村找到加雷斯爵士 → 听取村庄危机 → 接下任务",
	"C1-MQ02": "离开灰杉村北门 → 沿 101 神谕山径 → 抵达神谕山谷 → 在职业石碑处选择职业",
	"C1-MQ03": "回到灰杉村训练场 → 完成普通攻击训练 → 打开新手补给箱",
	"C1-MQ04": "前往灰杉村东门 → 击退两波翼蜥 → 守住东门",
	"C1-MQ05": "离开灰杉村 → 沿 110 灰鹿古道向东 → 抵达白鹿镇",
	"C2-MQ01": "前往白鹿镇 → 进入冒险者公会 → 与米拉交谈登记",
	"C2-B01": "白鹿镇南门 → 120 白桦径 → 修复前哨木桥 → 击败莫尔 → 点燃林地誓火",
	"C2-B02": "白鹿镇北门 → 130 失誓朝圣路 → 进入修道院 → 完成圣物室与钟楼机关 → 护送伊莲 → 击败罗兰 → 点燃誓约誓火",
	"C2-B03": "白鹿镇东门 → 140 赤烬驿道 → 进入赤烬海岸 → 点亮灯塔 → 取得透镜并校准铜镜 → 取得潮门钥匙 → 击败斯卡 → 点燃海潮誓火",
	"C2-MQ02": "完成白桦林、修道院、赤烬海岸三处誓火 → 返回白鹿镇冒险者公会 → 向米拉汇报",
	"C2-MQ03": "从公会出发 → 前往白鹿镇东南码头 → 确认最终航线出航条件",
	"C3-MQ01": "从白鹿镇东南码头出海 → 驾驶小船避开黑礁 → 抵达烬冠岛",
	"C3-MQ02": "登上烬冠岛 → 穿过前哨与旧誓残碑 → 进入龙巢",
	"C3-MQ03": "进入瓦洛斯战场 → 躲避爪击与龙焰 → 击败第一阶段",
	"C3-MQ04": "进入第二阶段 → 利用黑曜石柱躲避攻击 → 击败瓦洛斯最终阶段",
	"C3-MQ05": "战斗结束后返航 → 返回白鹿镇冒险者公会 → 与米拉完成最后的誓约",
}

# 任务日志配色：暖栗木面板 + 旧羊皮纸暗面，贴合低饱和大地色风格。
const QUEST_PANEL_BG := Color(0.165, 0.125, 0.085, 0.985)
const QUEST_FRAME_BORDER := Color(0.55, 0.41, 0.22, 0.95)
const QUEST_SIDEBAR_BG := Color(0.135, 0.098, 0.062, 0.95)
const QUEST_SIDEBAR_BORDER := Color(0.36, 0.28, 0.15, 0.72)
const QUEST_CONTENT_BG := Color(0.20, 0.155, 0.105, 0.78)
const QUEST_CONTENT_BORDER := Color(0.30, 0.235, 0.14, 0.65)
const QUEST_SLOT_BG := Color(0.11, 0.085, 0.055, 0.9)

const GUARDIANS := {
	"birch": {
		"quest": "C2-B01",
		"name": "灰袍守林人莫尔",
		"boss_flag": "boss_defeated",
		"oath_name": "林地誓火",
		"oath_flag": "first_stele_lit",
	},
	"monastery": {
		"quest": "C2-B02",
		"name": "失誓骑士罗兰",
		"boss_flag": "roland_defeated",
		"oath_name": "誓约誓火",
		"oath_flag": "second_stele_lit",
	},
	"coast": {
		"quest": "C2-B03",
		"name": "赤烬龙裔 · 斯卡",
		"boss_flag": "ska_defeated",
		"oath_name": "海潮誓火",
		"oath_flag": "third_stele_lit",
	},
}

const ADVENTURE_RANK_ORDER := ["novice", "bronze", "silver", "gold", "mythril", "dragoncrown"]
const ADVENTURE_RANKS := {
	"novice": {
		"name": "见习冒险者",
		"title": "灰杉村见习者",
		"threshold": 0,
		"unlocks": ["基础任务", "序章任务"],
	},
	"bronze": {
		"name": "青铜级冒险者",
		"title": "灰杉村新晋者",
		"threshold": 2,
		"unlocks": ["支线任务", "公会公告板", "普通道路悬赏"],
	},
	"silver": {
		"name": "白银级冒险者",
		"title": "白鹿镇守望者",
		"threshold": 7,
		"unlocks": ["职业专属任务", "高级装备配方"],
	},
	"gold": {
		"name": "黄金级冒险者",
		"title": "三碑见证者",
		"threshold": 13,
		"unlocks": ["精英悬赏", "稀有装备", "烬冠岛后期委托"],
	},
	"mythril": {
		"name": "秘银级冒险者",
		"title": "烬冠猎手",
		"threshold": 20,
		"unlocks": ["高难度区域任务", "挑战型悬赏", "特殊称号与徽章"],
	},
	"dragoncrown": {
		"name": "龙冠级冒险者",
		"title": "赤冠终结者",
		"threshold": 0,
		"unlocks": ["通关称号", "龙冠徽章", "后期内容资格"],
	},
}
const RANKS := ["见习冒险者", "青铜级冒险者", "白银级冒险者", "黄金级冒险者", "秘银级冒险者", "龙冠级冒险者"]
const WORLD_EVENT_TASKS := {
	"bridge_tracking_done": "EV-BRIDGE-TRACKING",
	"monastery_bell_solved": "EV-MONASTERY-BELL",
	"coast_lighthouse_lit": "EV-COAST-LIGHTHOUSE",
}
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const EMBER_SCENE := "res://scenes/maps/ember_crown_island_overworld.tscn"

var chapter_states := {}
var quest_states := {}
var guardian_states := {}
var oathstone_states := {}
var visited_areas := {}
var rank_awarded := 0
var adventure_rank := {}
var chapter2_reported := false
var ending_complete := false
var final_boss_phase := 0
var claimed_chapter_supply_id := ""
var log_open := false
var log_tab := "main"
var chapter_expanded := {}

var _sync_timer := 0.0
var _suppress_save := false
var _ui_layer: CanvasLayer
var _ui_root: Control
var _quest_text: RichTextLabel
var _log_main_text: RichTextLabel
var _log_bounty_text: RichTextLabel
var _log_main_tab: Button
var _log_bounty_tab: Button
var _log_bounty_count: Label
var _log_close: Button
var _chapter_default_id := ""
var _font: SystemFont
var _last_announced_chapter := ""
var _last_eligible_rank := -1
var _training_player: Node
var _training_hits := 0
var _promotion_root: Control
var _promotion_path: Label
var _promotion_progress: Label
var _promotion_unlocks: Label
var _promotion_confirm: Button
var _promotion_hud: Node
var promotion_open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	reset_state(false)
	_build_ui()
	call_deferred("_announce_current_chapter")


func _process(delta: float) -> void:
	_ensure_player_connections()
	_sync_timer -= delta
	if _sync_timer <= 0.0:
		_sync_timer = 0.2
		sync_from_flags()
		_track_current_area()
	_update_tracker()


func reset_state(announce: bool = false) -> void:
	_suppress_save = true
	chapter_states = {
		"chapter_1": "active",
		"chapter_2": "locked",
		"chapter_3": "locked",
	}
	quest_states = {}
	for quest_id in QUEST_ORDER:
		quest_states[quest_id] = "active" if quest_id == "C1-MQ01" else "locked"
	guardian_states = {
		"birch": "not_started",
		"monastery": "not_started",
		"coast": "not_started",
	}
	oathstone_states = {"birch": "inactive", "monastery": "inactive", "coast": "inactive"}
	visited_areas = {}
	rank_awarded = 0
	_initialize_adventure_rank("novice")
	chapter2_reported = false
	ending_complete = false
	final_boss_phase = 0
	claimed_chapter_supply_id = ""
	_last_announced_chapter = ""
	_last_eligible_rank = -1
	promotion_open = false
	if _promotion_root != null:
		_promotion_root.visible = false
	_suppress_save = false
	_refresh_ui()
	state_changed.emit()
	if announce:
		_announce_chapter("chapter_1")


func sync_from_flags() -> void:
	var changed := false
	changed = _update_guardians() or changed
	changed = _update_chapter_one() or changed
	changed = _update_chapter_two() or changed
	changed = _update_chapter_three() or changed
	changed = _sync_adventure_task_records() or changed
	if changed:
		_refresh_ui()
		state_changed.emit()
		_request_autosave()
	_update_rank_cache()
	var forge := get_node_or_null("/root/WeaponForge")
	if forge != null:
		forge.call("sync_rank_from_guardians")


func _update_guardians() -> bool:
	var changed := false
	for guardian_id in GUARDIANS:
		var data: Dictionary = GUARDIANS[guardian_id]
		var boss_done := bool(Global.get(str(data["boss_flag"])))
		var oath_done := bool(Global.get(str(data["oath_flag"])))
		var next_boss := "not_started"
		if boss_done:
			next_boss = "defeated"
		elif quest_states.get(str(data["quest"]), "locked") != "locked":
			next_boss = "active"
		if guardian_states[guardian_id] != next_boss:
			guardian_states[guardian_id] = next_boss
			changed = true
		var next_oath := "activated" if oath_done else "inactive"
		if oathstone_states[guardian_id] != next_oath:
			oathstone_states[guardian_id] = next_oath
			changed = true
		if boss_done and oath_done:
			changed = _complete_quest(str(data["quest"])) or changed
	if changed:
		guardian_progress_changed.emit()
	return changed


func _update_chapter_one() -> bool:
	if chapter_states["chapter_1"] == "completed":
		return false
	var changed := false
	changed = _complete_if("C1-MQ01", Global.gareth_talked) or changed
	if _quest_done("C1-MQ01"):
		changed = _activate_quest("C1-MQ02") or changed
	changed = _complete_if("C1-MQ02", not Global.profession.is_empty()) or changed
	if _quest_done("C1-MQ02"):
		changed = _activate_quest("C1-MQ03") or changed
	var training_done := (
		Global.tutorial_attack_done
		and Global.tutorial_weapon_skill_done
	)
	changed = _complete_if("C1-MQ03", training_done and Global.prologue_chest_opened) or changed
	if _quest_done("C1-MQ03"):
		changed = _activate_quest("C1-MQ04") or changed
	var assault_done := Global.wave1_cleared and Global.wave2_cleared and Global.east_gate_cleared
	changed = _complete_if("C1-MQ04", assault_done) or changed
	if _quest_done("C1-MQ04"):
		changed = _activate_quest("C1-MQ05") or changed
	var reached_town: bool = bool(visited_areas.get("white_deer_town", false)) or Global.prologue_completed
	changed = _complete_if("C1-MQ05", _all_done(["C1-MQ01", "C1-MQ02", "C1-MQ03", "C1-MQ04"]) and reached_town) or changed
	if _all_done(["C1-MQ01", "C1-MQ02", "C1-MQ03", "C1-MQ04", "C1-MQ05"]):
		changed = _complete_chapter("chapter_1") or changed
	return changed


func _update_chapter_two() -> bool:
	if chapter_states["chapter_1"] != "completed":
		return false
	if chapter_states["chapter_2"] == "locked":
		chapter_states["chapter_2"] = "active"
		chapter_changed.emit("chapter_2")
		_announce_chapter("chapter_2")
	var changed := false
	if chapter_states["chapter_2"] == "active":
		changed = _activate_quest("C2-MQ01") or changed
	changed = _complete_if("C2-MQ01", Global.guild_registered) or changed
	if _quest_done("C2-MQ01"):
		for quest_id in ["C2-B01", "C2-B02", "C2-B03"]:
			changed = _activate_quest(quest_id) or changed
	_update_guardians()
	if _all_done(["C2-B01", "C2-B02", "C2-B03"]):
		changed = _activate_quest("C2-MQ02") or changed
	changed = _complete_if("C2-MQ02", chapter2_reported) or changed
	if _quest_done("C2-MQ02"):
		changed = _activate_quest("C2-MQ03") or changed
	changed = _complete_if("C2-MQ03", Global.final_route_unlocked and (visited_areas.get("white_deer_dock", false) or visited_areas.get("red_ash_dock", false))) or changed
	if _all_done(["C2-MQ01", "C2-B01", "C2-B02", "C2-B03", "C2-MQ02", "C2-MQ03"]):
		changed = _complete_chapter("chapter_2") or changed
	return changed


func _update_chapter_three() -> bool:
	if chapter_states["chapter_2"] != "completed":
		return false
	if chapter_states["chapter_3"] == "locked":
		chapter_states["chapter_3"] = "active"
		chapter_changed.emit("chapter_3")
		_announce_chapter("chapter_3")
	var changed := false
	if chapter_states["chapter_3"] == "active":
		changed = _activate_quest("C3-MQ01") or changed
	changed = _complete_if("C3-MQ01", visited_areas.get("ember_crown_island", false)) or changed
	if _quest_done("C3-MQ01"):
		changed = _activate_quest("C3-MQ02") or changed
	changed = _complete_if("C3-MQ02", visited_areas.get("dragon_nest", false)) or changed
	if _quest_done("C3-MQ02"):
		changed = _activate_quest("C3-MQ03") or changed
	changed = _complete_if("C3-MQ03", final_boss_phase >= 2 or Global.valos_defeated) or changed
	if _quest_done("C3-MQ03"):
		changed = _activate_quest("C3-MQ04") or changed
	changed = _complete_if("C3-MQ04", Global.valos_defeated) or changed
	if _quest_done("C3-MQ04"):
		changed = _activate_quest("C3-MQ05") or changed
	changed = _complete_if("C3-MQ05", ending_complete) or changed
	if _all_done(["C3-MQ01", "C3-MQ02", "C3-MQ03", "C3-MQ04", "C3-MQ05"]):
		changed = _complete_chapter("chapter_3") or changed
	return changed


func notify_area_entered(area_id: String) -> void:
	if area_id.is_empty():
		return
	visited_areas[area_id] = true
	sync_from_flags()


func announce_current_chapter() -> void:
	_announce_current_chapter()


func _track_current_area() -> void:
	if get_tree().current_scene == null:
		return
	var path := get_tree().current_scene.scene_file_path
	if path.ends_with("white_deer_town_overworld.tscn"):
		visited_areas["white_deer_town"] = true
	elif path.ends_with("red_ash_coast_overworld.tscn"):
		visited_areas["red_ash_coast"] = true
	elif path.ends_with("oathbreak_abbey_overworld.tscn"):
		visited_areas["oathbreak_abbey"] = true
	elif path.ends_with("birch_woodland_overworld.tscn"):
		visited_areas["birch_woodland"] = true
	elif path.ends_with("ember_crown_island_overworld.tscn"):
		visited_areas["ember_crown_island"] = true
		var player := get_tree().get_first_node_in_group("Player")
		if player != null and player.global_position.y >= 1250.0:
			visited_areas["dragon_nest"] = true


func interact_with_npc(npc_id: String, hud: Node = null) -> void:
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	match npc_id:
		"gareth":
			if not Global.gareth_talked:
				Global.gareth_talked = true
				_show_dialog(
					hud,
					"加雷斯爵士",
					gareth_intro_text(),
				)
				sync_from_flags()
				SaveGame.save_game("灰杉村")
			else:
				_show_dialog(hud, "加雷斯爵士", _gareth_hint())
		"profession_stone":
			if not Global.gareth_talked:
				_show_dialog(hud, "职业石碑", "石碑没有回应。先去加雷斯的屋子了解情况。")
			elif hud != null and hud.has_method("open_profession_select"):
				if not hud.profession_selected.is_connected(_on_profession_selected):
					hud.profession_selected.connect(_on_profession_selected)
				hud.call("open_profession_select", Global.profession, not Global.profession.is_empty())
		"supply_chest":
			if not Global.tutorial_weapon_skill_done:
				_show_dialog(hud, "补给箱", "箱盖上的银誓封条尚未解除。" + _gareth_hint())
			elif not Global.prologue_chest_opened:
				Global.prologue_chest_opened = true
				var player := get_tree().get_first_node_in_group("Player")
				grant_starter_supply(player)
				sync_from_flags()
				SaveGame.save_game("灰杉村补给箱")
				if hud != null:
					_show_dialog(
						hud,
						"补给箱",
						"获得职业武器、见习者皮甲、生命药水 ×2、法力药水 ×2、草药 ×2与银誓徽记。\n用 [%s] / [%s] 切换右下角物品。选中武器时按 [%s] 普通攻击，选中消耗品时长按同一按键使用。\n职业技能需在白鹿镇冒险者公会用贡献点兑换；兑换后按 [%s] / [%s] / [%s] 释放。" % [
							Settings.binding_text("slot_prev"),
							Settings.binding_text("slot_next"),
							Settings.binding_text("action"),
							Settings.binding_text("skill_1"), Settings.binding_text("skill_2"),
							Settings.binding_text("skill_3"),
						],
					)
			else:
				if not Global.tutorial_attack_done:
					_show_dialog(hud, "补给箱", "补给已经领取。先回训练场击打训练木桩，完成攻击训练。")
				elif Global.east_gate_cleared:
					_show_dialog(hud, "补给箱", "补给已经领取。")
				else:
					_show_dialog(hud, "补给箱", "补给已经领取。沿村庄道路前往东门。")
		"mira":
			_talk_to_mira(hud)


func grant_starter_supply(player: Node) -> void:
	if player == null:
		return
	if player.has_method("get_profession_weapon_item"):
		var weapon_item := str(player.call("get_profession_weapon_item"))
		if not weapon_item.is_empty() and int(Global.inventory.get(weapon_item, 0)) <= 0:
			Global.add_item(weapon_item, 1)
	if int(Global.inventory.get("recruit_armor", 0)) <= 0 and str(Global.equipment["chest"].get("id", "")).is_empty():
		Global.add_item("recruit_armor", 1)
		Global.move_item_to_equipment("chest", {"kind": "inventory_item", "item_id": "recruit_armor"})
	Global.add_item("potion", 2)
	Global.add_item("mana_potion", 2)
	Global.add_item("herb", 2)
	if int(Global.inventory.get("silver_oath_sigil", 0)) <= 0:
		Global.add_item("silver_oath_sigil", 1)
	Global.ensure_hotbar_defaults()
	if player.has_method("equip_base_armor"):
		player.call("equip_base_armor")


func _ensure_player_connections() -> void:
	var player := get_tree().get_first_node_in_group("Player")
	if player == null:
		return
	if _training_player == player and player.training_action.is_connected(_on_training_action):
		return
	_training_player = player
	if not player.training_action.is_connected(_on_training_action):
		player.training_action.connect(_on_training_action)


func _on_training_action(action_name: String) -> void:
	if Global.profession.is_empty():
		return
	var player := get_tree().get_first_node_in_group("Player")
	if player == null:
		return
	var near_dummy := false
	for dummy in get_tree().get_nodes_in_group("TrainingDummies"):
		if dummy is Node2D and player.global_position.distance_to(dummy.global_position) <= 105.0:
			near_dummy = true
			break
	if not near_dummy:
		return
	var was_attack := Global.tutorial_attack_done
	var was_weapon_skill := Global.tutorial_weapon_skill_done
	match action_name:
		"attack":
			if not Global.tutorial_attack_done:
				_training_hits += 1
				if _training_hits >= 2:
					Global.tutorial_attack_done = true
		"weapon_skill":
			if Global.tutorial_attack_done:
				Global.tutorial_weapon_skill_done = true
	sync_from_flags()
	if was_attack == Global.tutorial_attack_done and was_weapon_skill == Global.tutorial_weapon_skill_done:
		return
	if not _quest_done("C1-MQ03"):
		# Picking up supplies is still pending, so the quest itself hasn't changed state.
		state_changed.emit()
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		var next_step := "前往灰杉村东门" if Global.prologue_chest_opened else "前往新手补给箱领取装备"
		hud.call("show_notice", "训练完成：%s" % next_step, 2.6)


func open_profession_stone(profession_id: String, hud: Node = null) -> void:
	# 三座职业石碑的入口：预选被触摸的职业，并允许 ESC 暂时不选。
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	if not Global.gareth_talked:
		_show_dialog(hud, "职业石碑", "石碑没有回应。先去加雷斯的屋子了解情况。")
		return
	if hud == null or not hud.has_method("open_profession_select"):
		return
	if not hud.profession_selected.is_connected(_on_profession_selected):
		hud.profession_selected.connect(_on_profession_selected)
	hud.call("open_profession_select", profession_id, true)


func _on_profession_selected(profession_id: String) -> void:
	var player := get_tree().get_first_node_in_group("Player")
	if player == null or profession_id.is_empty():
		return
	var previous := str(player.get("profession"))
	if not previous.is_empty() and previous != profession_id:
		Global.profession_reselects += 1
	player.call("setup_profession", profession_id)
	Global.profession = profession_id
	var weapon_item := str(player.call("get_profession_weapon_item"))
	if int(Global.inventory.get(weapon_item, 0)) <= 0:
		Global.add_item(weapon_item, 1)
	if Global.hotbar[0].is_empty() or Global.hotbar[0] in ["warrior_weapon", "ranger_weapon", "mage_weapon"]:
		Global.move_item_to_hotbar(0, {"kind": "inventory_item", "item_id": weapon_item})
	sync_from_flags()
	SaveGame.save_game("神谕山谷")
	var hud := get_tree().get_first_node_in_group("HUD")
	var profession_name: String = str({"warrior": "战士", "ranger": "游侠", "mage": "法师"}.get(profession_id, "冒险者"))
	var was_initial := previous.is_empty()
	if hud != null and hud.has_method("is_profession_animation_running") and bool(hud.call("is_profession_animation_running")):
		await hud.profession_animation_finished
		if not is_instance_valid(hud):
			return
	var dialog_text := profession_intro_text(profession_id) if was_initial else "你重新选择了%s之路。\n职业被动已自动生效；主动技能可在技能界面查看和配置，兑换仍需白鹿镇冒险者公会的贡献点。" % profession_name
	_show_dialog(
		hud,
		"%s职业石碑" % profession_name,
		dialog_text,
	)


func _talk_to_mira(hud: Node) -> void:
	if chapter_states["chapter_1"] != "completed":
		_show_dialog(hud, "米拉", "先完成灰杉村的试炼吧。等你拿到银誓徽记，再来冒险者公会报到。")
		return
	if not Global.guild_registered:
		Global.guild_registered = true
		sync_from_flags()
		SaveGame.save_game("白鹿镇公会")
		_show_dialog(
			hud,
			"米拉",
			mira_registration_text(),
		)
		return
	if _all_done(["C2-B01", "C2-B02", "C2-B03"]) and (not chapter2_reported or not Global.final_route_unlocked):
		chapter2_reported = true
		Global.final_route_unlocked = true
		visited_areas.erase("white_deer_dock")
		visited_areas.erase("red_ash_dock")
		sync_from_flags()
		SaveGame.save_game("白鹿镇公会")
		_show_dialog(
			hud,
			"米拉",
			"三碑已经共鸣。白鹿镇东南的码头已经备好了小船，\n出海后驶向烬冠岛。",
		)
		return
	if Global.valos_defeated and not ending_complete:
		ending_complete = true
		Global.all_main_completed = true
		sync_from_flags()
		SaveGame.save_game("灰烬之后")
		_show_dialog(hud, "米拉", "赤冠熄灭了。你守住了三处誓火，也完成了银誓的最后一条誓约。\n我会把你的名字记进公会名册。往后的路，由你自己选。")
		return
	if is_promotion_available():
		_open_promotion(hud)
		return
	_show_dialog(hud, "米拉", _mira_hint())


func _gareth_hint() -> String:
	if not Global.gareth_talked:
		return "先去村中找加雷斯爵士。"
	var hint := ""
	if story_finished():
		hint = "你回来了。村里人一直盼着能当面向你道谢。"
	elif _quest_done("C1-MQ05"):
		hint = "东门已经安全了。难得回来，去村里走走吧。"
	elif not _quest_done("C1-MQ02"):
		hint = "沿村庄北面的 101 · 神谕山径前往山谷，职业石碑会回应你。"
	elif not _quest_done("C1-MQ03"):
		hint = _training_objective() + "。"
	elif not _quest_done("C1-MQ04"):
		hint = "东门正在告警。击退两波翼蜥，守住村庄。"
	else:
		hint = "沿 110 · 灰鹿古道前往白鹿镇，把这里的消息带给冒险者公会。"
	return "%s\n地图按 [%s] 查看，任务按 [%s] 查看；当前目标会显示在小地图下方。" % [
		hint,
		Settings.binding_text("world_map"),
		Settings.binding_text("quest_log"),
	]


func gareth_intro_text() -> String:
	return "丰收祭到了，孩子。数百年前，人类与赤冠之龙瓦洛斯立下誓约；如今封印正在衰弱。先去神谕山谷触摸职业石碑，选定道路后，我会告诉你该怎样握紧第一把武器。\n先记住两样东西：按 [%s] 打开地图。地图会先显示你所在的区域，返回地区总览后能查看各条道路；靠近休息点即可解锁，之后点击已解锁的休息点图标就能传送。\n按 [%s] 打开任务日志，主线、悬赏和晋升进度都在里面；当前该做什么也会显示在小地图下方。" % [
		Settings.binding_text("world_map"),
		Settings.binding_text("quest_log"),
	]


func profession_intro_text(profession_id: String) -> String:
	var profession_name := str({"warrior": "战士", "ranger": "游侠", "mage": "法师"}.get(profession_id, "冒险者"))
	var resource_name := str({"warrior": "战意", "ranger": "专注", "mage": "奥能"}.get(profession_id, "职业资源"))
	var passive_id := SkillCatalog.resource_passive_for(profession_id)
	var passive_name := SkillCatalog.skill_name(passive_id) if not passive_id.is_empty() else "职业被动"
	var passive_desc := str(SkillCatalog.get_skill(passive_id).get("description", "")) if not passive_id.is_empty() else ""
	return "你选择了%s之路。左上角从上到下四条状态分别是：\n生命（红）归零会倒下；法力（蓝）释放职业技能时消耗，不会自动回复；护甲（青）优先吸收伤害，脱战 5 秒后每秒恢复 1 点；%s（第 4 条）会随战斗积累并强化职业技能。\n你的职业被动「%s」已自动生效：%s\n按 [%s] 打开技能界面，可查看并配置底部三个技能槽；主动技能需在白鹿镇冒险者公会用贡献点兑换，装配后按 [%s] / [%s] / [%s] 释放，武器特技按 [%s]。" % [
		profession_name,
		resource_name,
		passive_name,
		passive_desc,
		Settings.binding_text("character_menu"),
		Settings.binding_text("skill_1"),
		Settings.binding_text("skill_2"),
		Settings.binding_text("skill_3"),
		Settings.binding_text("weapon_skill"),
	]


func mira_registration_text() -> String:
	return "赤冠之龙瓦洛斯的封印正在崩坏，边境的三座誓火石碑就是最后的警戒。\n白鹿镇向南通往白桦林地，向北通往失誓修道院，向东通往赤烬海岸。击败守护者并亲手点燃石碑，顺序由你决定。\n公会左侧墙边的委托板会在你晋升青铜级后开放；可接取道路悬赏，完成后回到委托板提交并换取贡献点。"


func _mira_hint() -> String:
	var hint := ""
	match town_goal():
		TownGoal.FREE:
			hint = "誓约已经完成。想接新委托就去看看悬赏板，想出门走走也随时欢迎。"
		TownGoal.SAIL:
			hint = "从白鹿镇东南码头出海，前往烬冠岛。"
		TownGoal.GUARDIANS:
			hint = "还有这些地方的誓火需要点燃：%s。三处誓火都点燃后，再回来找我。" % _remaining_regions()
	if hint.is_empty():
		hint = "暂无可接任务。"
	if Global.guild_registered and rank_id() == "novice" and not story_finished():
		hint += "\n公会左侧墙边有委托板；晋升青铜级后可接取悬赏。"
	return hint


func story_finished() -> bool:
	return ending_complete or Global.all_main_completed or _quest_done("C3-MQ05")


# Shared by the two HUDs, Mira's prompt and the minimap. This does not advance quests.
func town_goal() -> TownGoal:
	if story_finished():
		return TownGoal.FREE
	if Global.valos_defeated:
		return TownGoal.EPILOGUE
	if not Global.guild_registered:
		return TownGoal.REGISTER
	if guardian_completed_count() < 3:
		return TownGoal.GUARDIANS
	if not chapter2_reported or not Global.final_route_unlocked:
		return TownGoal.REPORT
	return TownGoal.SAIL


func _remaining_regions() -> String:
	var regions: PackedStringArray = []
	if not Global.first_stele_lit:
		regions.append("南门 · 白桦林地")
	if not Global.second_stele_lit:
		regions.append("北门 · 失誓修道院")
	if not Global.third_stele_lit:
		regions.append("东门 · 赤烬海岸")
	return "　".join(regions)


func show_town_guidance(hud: Node, in_guild: bool) -> void:
	var objective := ""
	var tip := ""
	match town_goal():
		TownGoal.REGISTER:
			objective = "与公会接待员米拉交谈" if in_guild else "前往冒险者公会，与米拉交谈"
		TownGoal.GUARDIANS:
			objective = "点燃三处誓火（%d/3）" % guardian_completed_count()
			tip = _remaining_regions()
		TownGoal.REPORT:
			objective = "向米拉汇报三碑调查结果" if in_guild else "回公会向米拉复命"
			tip = "三处誓火已经共鸣"
		TownGoal.SAIL:
			objective = "前往白鹿镇码头，乘船前往烬冠岛"
			tip = "码头在镇子东南，乘小船出海前往烬冠岛"
		TownGoal.EPILOGUE:
			objective = "与米拉完成最后的誓约" if in_guild else "返回冒险者公会，与米拉交谈"
			tip = "瓦洛斯已被击败"
		TownGoal.FREE:
			objective = FREE_EXPLORE
	hud.call("set_objective", objective)
	hud.call("show_tutorial", tip)


func _show_dialog(hud: Node, speaker: String, text: String) -> void:
	if hud == null:
		return
	if hud.has_method("show_dialog"):
		hud.call("show_dialog", speaker, text)
	elif hud.has_method("show_notice"):
		hud.call("show_notice", "%s：%s" % [speaker, text], 4.0)


func promote_adventure_rank() -> bool:
	var target := promotion_target_id()
	if target.is_empty() or not _rank_requirements_met(target):
		return false
	var previous := rank_name()
	adventure_rank["rank_id"] = target
	adventure_rank["title"] = rank_title_for(target)
	adventure_rank["completed_count"] = adventure_completed_count()
	Global.player_title = str(adventure_rank["title"])
	rank_awarded = _rank_index(target)
	_last_eligible_rank = rank_awarded
	_update_rank_cache()
	adventure_rank_changed.emit(target)
	state_changed.emit()
	_refresh_ui()
	Sfx.play("craft", 0.72, 1.5)
	SaveGame.save_game("冒险者授勋：%s" % previous)
	return true


func _open_promotion(hud: Node) -> void:
	if not is_promotion_available() or _promotion_root == null:
		_show_dialog(hud, "米拉", _mira_hint())
		return
	_promotion_hud = hud
	_refresh_promotion_panel()
	promotion_open = true
	_promotion_root.visible = true
	get_tree().paused = true
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", true)
	_promotion_confirm.grab_focus()


func _refresh_promotion_panel() -> void:
	if _promotion_root == null:
		return
	var target := promotion_target_id()
	if target.is_empty():
		_close_promotion(false)
		return
	var target_data: Dictionary = rank_data(target)
	_promotion_path.text = "%s  →  %s" % [rank_name(), str(target_data["name"])]
	var task_progress := promotion_progress_text()
	_promotion_progress.text = "冒险者资历  %s\n晋升条件    %s" % [
		task_progress,
		promotion_mainline_text(),
	]
	_promotion_unlocks.text = "新权限\n%s" % promotion_unlocks_text()


func _close_promotion(resume_game: bool = true) -> void:
	promotion_open = false
	if _promotion_root != null:
		_promotion_root.visible = false
	if resume_game:
		get_tree().paused = false
		var player := get_tree().get_first_node_in_group("Player")
		if player != null and player.has_method("set_input_locked"):
			player.call("set_input_locked", false)


func _confirm_promotion() -> void:
	var old_name := rank_name()
	var target := promotion_target_id()
	if target.is_empty():
		_close_promotion()
		return
	var target_name := rank_name_for(target)
	var unlocks := promotion_unlocks_text().replace("\n", "  ")
	var hud := _promotion_hud
	_close_promotion()
	if not promote_adventure_rank():
		return
	if hud != null:
		_show_dialog(
			hud,
			"米拉",
			"%s徽章已经记录在公会名册。\n%s → %s\n%s" % [target_name, old_name, target_name, unlocks],
		)


func notify_final_boss_phase(phase: int) -> void:
	final_boss_phase = maxi(final_boss_phase, phase)
	Global.valos_phase = final_boss_phase
	sync_from_flags()
	SaveGame.save_game("烬冠岛 · 龙巢")


func notify_final_boss_defeated() -> void:
	final_boss_phase = 2
	Global.valos_phase = 2
	Global.valos_defeated = true
	sync_from_flags()
	SaveGame.save_game("赤冠终焉")


func complete_ending() -> void:
	ending_complete = true
	Global.all_main_completed = true
	sync_from_flags()
	SaveGame.save_game("灰烬之后")


func is_route_unlocked(route_id: String) -> bool:
	if route_id in ["ember", "ember_crown", "red_ash_dock"]:
		return guardian_completed_count() == 3
	return false


func guardian_completed_count() -> int:
	var count := 0
	for data in GUARDIANS.values():
		if bool(Global.get(str(data["boss_flag"]))) and bool(Global.get(str(data["oath_flag"]))):
			count += 1
	return count


func current_chapter_id() -> String:
	if chapter_states["chapter_3"] != "locked":
		return "chapter_3"
	if chapter_states["chapter_2"] != "locked":
		return "chapter_2"
	return "chapter_1"


func current_chapter_title() -> String:
	var data: Dictionary = CHAPTERS[current_chapter_id()]
	return "第%d章 · %s" % [int(data["number"]), str(data["title"])]


func highest_completed_chapter() -> String:
	for i in range(CHAPTER_ORDER.size() - 1, -1, -1):
		var chapter_id := str(CHAPTER_ORDER[i])
		if str(chapter_states.get(chapter_id, "locked")) == "completed":
			return chapter_id
	return ""


func pending_chapter_supply_id() -> String:
	var highest := highest_completed_chapter()
	if highest.is_empty() or highest == claimed_chapter_supply_id:
		return ""
	return highest


func pending_chapter_supply_number() -> int:
	var chapter_id := pending_chapter_supply_id()
	if chapter_id.is_empty():
		return 0
	return int((CHAPTERS.get(chapter_id, {}) as Dictionary).get("number", 0))


func has_pending_chapter_supply() -> bool:
	return not pending_chapter_supply_id().is_empty()


func claim_chapter_supply() -> Dictionary:
	var chapter_id := pending_chapter_supply_id()
	if chapter_id.is_empty():
		return {"ok": false, "reason": "当前没有可领取的章节补给"}
	var number := int((CHAPTERS.get(chapter_id, {}) as Dictionary).get("number", 0))
	claimed_chapter_supply_id = chapter_id
	Global.add_item("potion", 2)
	Global.add_item("mana_potion", 2)
	state_changed.emit()
	return {
		"ok": true,
		"chapter_id": chapter_id,
		"number": number,
		"potion": 2,
		"mana_potion": 2,
	}


func current_objective_text() -> String:
	if story_finished():
		return FREE_EXPLORE
	if Global.valos_defeated:
		return str(QUESTS["C3-MQ05"]["objective"])
	var chapter_id := current_chapter_id()
	for quest_id in QUEST_ORDER:
		if str(QUESTS[quest_id]["chapter"]) != chapter_id:
			continue
		if quest_states.get(quest_id, "locked") == "active":
			var objective := str(QUESTS[quest_id]["objective"])
			if quest_id == "C1-MQ03":
				return _training_objective()
			if quest_id == "C2-B01" and Global.boss_defeated and not Global.first_stele_lit:
				objective = "点燃林地誓火"
			elif quest_id == "C2-B02" and Global.roland_defeated and not Global.second_stele_lit:
				objective = "点燃誓约誓火"
			elif quest_id == "C2-B03" and Global.ska_defeated and not Global.third_stele_lit:
				objective = "点燃海潮誓火"
			return objective
	if chapter_id == "chapter_2":
		return "三碑守护者：%d / 3" % guardian_completed_count()
	return current_chapter_title()


func quest_state(quest_id: String) -> String:
	return str(quest_states.get(quest_id, "locked"))


func _initialize_adventure_rank(rank_id_value: String = "novice") -> void:
	var safe_id := rank_id_value if ADVENTURE_RANKS.has(rank_id_value) else "novice"
	var data: Dictionary = ADVENTURE_RANKS[safe_id]
	adventure_rank = {
		"rank_id": safe_id,
		"completed_task_ids": [],
		"completed_count": 0,
		"promotion_available": false,
		"title": str(data["title"]),
	}
	Global.player_title = str(data["title"])
	rank_awarded = _rank_index(safe_id)
	_last_eligible_rank = rank_awarded


func _rank_index(rank_id_value: String) -> int:
	var index := ADVENTURE_RANK_ORDER.find(rank_id_value)
	return maxi(index, 0)


func rank_id() -> String:
	var value := str(adventure_rank.get("rank_id", "novice"))
	return value if ADVENTURE_RANKS.has(value) else "novice"


func rank_data(rank_id_value: String = "") -> Dictionary:
	var key := rank_id_value if not rank_id_value.is_empty() else rank_id()
	return ADVENTURE_RANKS.get(key, ADVENTURE_RANKS["novice"])


func rank_name() -> String:
	return str(rank_data()["name"])


func rank_title() -> String:
	return str(adventure_rank.get("title", rank_data()["title"]))


func rank_color() -> Color:
	match rank_id():
		"bronze":
			return Color(0.84, 0.52, 0.3)
		"silver":
			return Color(0.84, 0.89, 0.94)
		"gold":
			return Color(1.0, 0.78, 0.3)
		"mythril":
			return Color(0.48, 0.78, 1.0)
		"dragoncrown":
			return Color(1.0, 0.34, 0.18)
	return Color(0.78, 0.72, 0.6)


func adventure_completed_count() -> int:
	var ids = adventure_rank.get("completed_task_ids", [])
	return ids.size() if ids is Array else 0


func adventure_task_ids() -> Array:
	var ids = adventure_rank.get("completed_task_ids", [])
	return ids.duplicate() if ids is Array else []


func has_adventure_task(task_id: String) -> bool:
	var ids = adventure_rank.get("completed_task_ids", [])
	return ids is Array and ids.has(task_id)


func skill_slot_capacity() -> int:
	return Global.SKILL_SLOT_COUNT


func is_skill_slot_unlocked(slot_number: int) -> bool:
	return slot_number >= 1 and slot_number <= Global.SKILL_SLOT_COUNT


func can_accept_task(quest_id_value: String) -> bool:
	if not QUESTS.has(quest_id_value):
		return false
	var minimum := str(QUESTS[quest_id_value].get("minimum_rank", "novice"))
	return _rank_index(rank_id()) >= _rank_index(minimum)


func can_accept_side_tasks() -> bool:
	return _rank_index(rank_id()) >= _rank_index("bronze")


func can_use_guild_board() -> bool:
	return can_accept_side_tasks()


func can_accept_profession_quests() -> bool:
	return _rank_index(rank_id()) >= _rank_index("silver")


func can_accept_region_boss_quests() -> bool:
	return can_accept_profession_quests()


func can_use_high_level_recipes() -> bool:
	return can_accept_profession_quests()


func can_accept_elite_bounties() -> bool:
	return _rank_index(rank_id()) >= _rank_index("gold")


func can_accept_endgame_commissions() -> bool:
	return _rank_index(rank_id()) >= _rank_index("mythril")


func available_task_types_text() -> String:
	match rank_id():
		"novice":
			return "序章任务"
		"bronze":
			return "主线 · 支线 · 普通悬赏"
		"silver":
			return "主线 · 职业任务 · 区域 Boss"
		"gold":
			return "职业任务 · 精英悬赏 · 后期委托"
		"mythril":
			return "高难区域 · 挑战悬赏"
	return "通关称号与后期内容"


func is_promotion_available() -> bool:
	return bool(adventure_rank.get("promotion_available", false))


func promotion_target_id() -> String:
	if is_promotion_available():
		return _next_rank_id()
	return ""


func next_rank_id() -> String:
	return _next_rank_id()


func promotion_target_name() -> String:
	var target := promotion_target_id()
	return rank_name_for(target) if not target.is_empty() else ""


func promotion_target_threshold() -> int:
	var target := promotion_target_id()
	if target.is_empty():
		return 0
	return int(rank_data(target).get("threshold", 0))


func promotion_remaining() -> int:
	var target := promotion_target_id()
	if target.is_empty():
		return 0
	return maxi(promotion_target_threshold() - adventure_completed_count(), 0)


func promotion_progress_text() -> String:
	var target := promotion_target_id()
	if target.is_empty():
		return ""
	if target == "dragoncrown":
		return "特殊晋升"
	var threshold := promotion_target_threshold()
	var completed := adventure_completed_count()
	if completed >= threshold:
		return "已满足晋升条件（资历 %d，要求 %d）" % [completed, threshold]
	return "%d / %d" % [completed, threshold]


func promotion_mainline_text() -> String:
	var target := promotion_target_id()
	match target:
		"bronze":
			return "序章已完成" if chapter_states["chapter_1"] == "completed" else "序章尚未完成"
		"silver":
			return "白鹿镇公会委托已登记" if _quest_done("C2-MQ01") else "尚未完成公会登记"
		"gold":
			return "三座誓火石碑已共鸣" if guardian_completed_count() == 3 else "三碑进度 %d / 3" % guardian_completed_count()
		"mythril":
			return "区域 Boss %d / 2" % mini(_completed_boss_quest_count(), 2)
		"dragoncrown":
			return "赤冠之龙瓦洛斯已击败" if Global.valos_defeated else "尚未击败瓦洛斯"
	return current_chapter_title()


func promotion_unlocks_text() -> String:
	var target := promotion_target_id()
	if target.is_empty():
		return ""
	var lines: Array[String] = []
	var unlocks = rank_data(target).get("unlocks", [])
	if unlocks is Array:
		for item in unlocks:
			lines.append("◆ %s" % str(item))
	return "\n".join(lines)


func rank_name_for(rank_id_value: String) -> String:
	if rank_id_value.is_empty():
		return ""
	return str(rank_data(rank_id_value)["name"])


func rank_title_for(rank_id_value: String) -> String:
	if rank_id_value.is_empty():
		return ""
	return str(rank_data(rank_id_value).get("title", ""))


func _next_rank_id() -> String:
	var index := _rank_index(rank_id())
	if index >= ADVENTURE_RANK_ORDER.size() - 1:
		return ""
	if rank_id() == "gold" and (Global.valos_defeated or ending_complete):
		return "dragoncrown"
	return str(ADVENTURE_RANK_ORDER[index + 1])


func _rank_requirements_met(rank_id_value: String) -> bool:
	var threshold := int(rank_data(rank_id_value).get("threshold", 999))
	if adventure_completed_count() < threshold:
		return false
	match rank_id_value:
		"bronze":
			return chapter_states["chapter_1"] == "completed"
		"silver":
			return _quest_done("C2-MQ01")
		"gold":
			return guardian_completed_count() == 3 and _quest_done("C2-MQ02")
		"mythril":
			return _completed_boss_quest_count() >= 2
		"dragoncrown":
			return Global.valos_defeated or ending_complete
	return false


func _completed_boss_quest_count() -> int:
	var count := 0
	for data in GUARDIANS.values():
		if _quest_done(str(data["quest"])):
			count += 1
	return count


func _completed_side_quest_count() -> int:
	var count := 0
	if Global.bridge_tracking_done:
		count += 1
	if Global.monastery_bell_solved:
		count += 1
	if Global.coast_lighthouse_lit:
		count += 1
	return count


func _update_rank_cache() -> void:
	if adventure_rank.is_empty():
		_initialize_adventure_rank("novice")
	var target := _next_rank_id()
	var available := not target.is_empty() and _rank_requirements_met(target)
	var previous := bool(adventure_rank.get("promotion_available", false))
	adventure_rank["completed_count"] = adventure_completed_count()
	adventure_rank["promotion_available"] = available
	rank_awarded = _rank_index(rank_id())
	if previous != available:
		promotion_available_changed.emit(available)
	if _last_eligible_rank != rank_awarded:
		_last_eligible_rank = rank_awarded
		state_changed.emit()


func _task_counts_for_rank(task_id: String) -> bool:
	if not QUESTS.has(task_id):
		return true
	return bool(QUESTS[task_id].get("counts_for_rank", true))


func _record_adventure_task(task_id: String, emit_change: bool = true) -> bool:
	if task_id.is_empty() or has_adventure_task(task_id) or not _task_counts_for_rank(task_id):
		return false
	var ids = adventure_rank.get("completed_task_ids", [])
	if not (ids is Array):
		ids = []
	ids.append(task_id)
	adventure_rank["completed_task_ids"] = ids
	adventure_rank["completed_count"] = ids.size()
	if emit_change:
		adventure_rank_changed.emit(rank_id())
		state_changed.emit()
		_update_rank_cache()
	return true


func _sync_adventure_task_records() -> bool:
	var changed := false
	for quest_id_value in QUEST_ORDER:
		if _quest_done(quest_id_value) and _task_counts_for_rank(quest_id_value):
			changed = _record_adventure_task(quest_id_value, false) or changed
	for flag_name in WORLD_EVENT_TASKS:
		if bool(Global.get(str(flag_name))):
			changed = _record_adventure_task(str(WORLD_EVENT_TASKS[flag_name]), false) or changed
	if changed:
		adventure_rank_changed.emit(rank_id())
	return changed


func _complete_if(quest_id: String, condition: bool) -> bool:
	if not condition:
		return false
	return _complete_quest(quest_id)


func _activate_quest(quest_id: String) -> bool:
	if quest_states.get(quest_id, "locked") != "locked":
		return false
	quest_states[quest_id] = "active"
	quest_changed.emit(quest_id)
	return true


func _complete_quest(quest_id: String) -> bool:
	if quest_states.get(quest_id, "locked") == "completed":
		return false
	quest_states[quest_id] = "completed"
	_record_adventure_task(quest_id, false)
	match quest_id:
		"C1-MQ03":
			Global.skill_points += 1
		"C1-MQ04":
			if int(Global.inventory.get("silver_oath_sigil", 0)) <= 0:
				Global.add_item("silver_oath_sigil", 1)
	quest_changed.emit(quest_id)
	return true


func _complete_chapter(chapter_id: String) -> bool:
	if chapter_states.get(chapter_id, "locked") == "completed":
		return false
	chapter_states[chapter_id] = "completed"
	chapter_completed.emit(chapter_id)
	_announce_chapter(chapter_id, true)
	var next_chapter := ""
	match chapter_id:
		"chapter_1":
			next_chapter = "chapter_2"
		"chapter_2":
			next_chapter = "chapter_3"
	if not next_chapter.is_empty() and chapter_states.get(next_chapter, "locked") == "locked":
		chapter_states[next_chapter] = "active"
		chapter_changed.emit(next_chapter)
		_announce_chapter(next_chapter)
	return true


func _quest_done(quest_id: String) -> bool:
	return quest_states.get(quest_id, "locked") == "completed"


func _all_done(ids: Array) -> bool:
	for quest_id in ids:
		if not _quest_done(str(quest_id)):
			return false
	return true


func _announce_current_chapter() -> void:
	if story_finished():
		return
	var chapter_id := current_chapter_id()
	if _last_announced_chapter != chapter_id:
		_announce_chapter(chapter_id)


func _announce_chapter(chapter_id: String, completed: bool = false) -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null or not hud.has_method("show_banner"):
		return
	var data: Dictionary = CHAPTERS.get(chapter_id, {})
	if data.is_empty():
		return
	_last_announced_chapter = chapter_id
	var chapter := "第%s章" % ["一", "二", "三"][int(data["number"]) - 1]
	if completed:
		hud.call("show_banner", chapter + "完成", str(data["title"]), 2.0, "done")
	else:
		hud.call("show_banner", str(data["title"]), str(data["subtitle"]), 2.8, "chapter", chapter)


func _request_autosave() -> void:
	if _suppress_save or get_tree().current_scene == null:
		return
	if get_tree().get_first_node_in_group("Player") == null:
		return
	SaveGame.save_game("任务进度")


func export_state() -> Dictionary:
	return {
		"chapters": chapter_states.duplicate(true),
		"chapter_2": {
			"bosses": guardian_states.duplicate(true),
			"oathstones": oathstone_states.duplicate(true),
		},
		"quests": quest_states.duplicate(true),
		"visited_areas": visited_areas.duplicate(true),
		"adventure_rank": adventure_rank.duplicate(true),
		"rank_awarded": rank_awarded,
		"chapter2_reported": chapter2_reported,
		"ending_complete": ending_complete,
		"final_boss_phase": final_boss_phase,
		"claimed_chapter_supply_id": claimed_chapter_supply_id,
	}


func import_state(data: Dictionary) -> void:
	if data.is_empty():
		sync_from_flags()
		return
	_suppress_save = true
	var saved_chapters = data.get("chapters", {})
	if saved_chapters is Dictionary:
		for chapter_id in chapter_states:
			chapter_states[chapter_id] = str(saved_chapters.get(chapter_id, chapter_states[chapter_id]))
	if data.has("claimed_chapter_supply_id"):
		var saved_supply = data.get("claimed_chapter_supply_id")
		claimed_chapter_supply_id = str(saved_supply) if saved_supply is String else ""
	else:
		claimed_chapter_supply_id = highest_completed_chapter()
	var saved_quests = data.get("quests", {})
	if saved_quests is Dictionary:
		for quest_id in QUEST_ORDER:
			quest_states[quest_id] = str(saved_quests.get(quest_id, quest_states[quest_id]))
	var chapter_two = data.get("chapter_2", {})
	if chapter_two is Dictionary:
		var bosses = chapter_two.get("bosses", {})
		if bosses is Dictionary:
			for key in guardian_states:
				guardian_states[key] = str(bosses.get(key, guardian_states[key]))
		var oatstones = chapter_two.get("oathstones", {})
		if oatstones is Dictionary:
			for key in oathstone_states:
				oathstone_states[key] = str(oatstones.get(key, oathstone_states[key]))
	var areas = data.get("visited_areas", {})
	if areas is Dictionary:
		visited_areas = areas.duplicate(true)
	var saved_rank = data.get("adventure_rank", {})
	if saved_rank is Dictionary and saved_rank.has("rank_id"):
		_initialize_adventure_rank(str(saved_rank.get("rank_id", "novice")))
		var saved_tasks = saved_rank.get("completed_task_ids", [])
		if saved_tasks is Array:
			for task_id in saved_tasks:
				_record_adventure_task(str(task_id), false)
		if saved_rank.has("title"):
			adventure_rank["title"] = str(saved_rank.get("title", adventure_rank["title"]))
	else:
		_initialize_adventure_rank(_legacy_rank_id(data))
	chapter2_reported = bool(data.get("chapter2_reported", false))
	ending_complete = bool(data.get("ending_complete", false))
	final_boss_phase = int(data.get("final_boss_phase", 0))
	_suppress_save = false
	sync_from_flags()
	_refresh_ui()


func _legacy_rank_id(data: Dictionary) -> String:
	var inferred := "bronze"
	var old_rank := int(data.get("rank_awarded", -1))
	var old_map := {
		1: "bronze",
		2: "silver",
		3: "gold",
		4: "dragoncrown",
	}
	if old_rank > 0 and old_map.has(old_rank):
		inferred = str(old_map[old_rank])
	if str(chapter_states.get("chapter_2", "locked")) == "completed":
		inferred = _later_rank_id(inferred, "silver")
	if bool(Global.valos_defeated) or ending_complete:
		inferred = _later_rank_id(inferred, "gold")
	return inferred


func _later_rank_id(a: String, b: String) -> String:
	return a if _rank_index(a) >= _rank_index(b) else b


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 60
	_ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui_layer)
	_ui_root = Control.new()
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui_root.visible = false
	_ui_layer.add_child(_ui_root)
	var dim := ColorRect.new()
	dim.color = Color(0.045, 0.035, 0.022, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.add_child(dim)

	var panel := Panel.new()
	panel.name = "QuestLogPanel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -224.0
	panel.offset_right = 224.0
	panel.offset_top = -123.0
	panel.offset_bottom = 123.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style(QUEST_PANEL_BG, QUEST_FRAME_BORDER, 4))
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ui_root.add_child(panel)

	# 顶部木梁标题带：把标题区与下面的羊皮纸内容区分开。
	var header_band := ColorRect.new()
	header_band.name = "HeaderBand"
	header_band.color = Color(0.16, 0.115, 0.07, 1.0)
	header_band.position = Vector2(1, 1)
	header_band.size = Vector2(446, 28)
	header_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(header_band)

	var header := _label("任务日志", 12, Color(1.0, 0.84, 0.48))
	header.position = Vector2(14, 6)
	header.size = Vector2(220, 19)
	panel.add_child(header)

	_log_close = _button("关闭", 7)
	_log_close.name = "CloseLogButton"
	_log_close.position = Vector2(342, 7)
	_log_close.size = Vector2(92, 20)
	_log_close.pressed.connect(close_log)
	panel.add_child(_log_close)

	var header_line := ColorRect.new()
	header_line.color = Color(0.52, 0.39, 0.2, 0.8)
	header_line.position = Vector2(12, 34)
	header_line.size = Vector2(424, 1)
	header_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(header_line)

	var sidebar := Panel.new()
	sidebar.name = "Sidebar"
	sidebar.position = Vector2(12, 41)
	sidebar.size = Vector2(76, 194)
	sidebar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_theme_stylebox_override("panel", _panel_style(QUEST_SIDEBAR_BG, QUEST_SIDEBAR_BORDER, 3))
	sidebar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(sidebar)

	_log_main_tab = _button("主线", 8)
	_log_main_tab.name = "MainTabButton"
	_log_main_tab.position = Vector2(18, 50)
	_log_main_tab.size = Vector2(64, 28)
	_log_main_tab.pressed.connect(_switch_log_tab.bind("main"))
	panel.add_child(_log_main_tab)

	_log_bounty_tab = _button("悬赏", 8)
	_log_bounty_tab.name = "BountyTabButton"
	_log_bounty_tab.position = Vector2(18, 84)
	_log_bounty_tab.size = Vector2(64, 28)
	_log_bounty_tab.pressed.connect(_switch_log_tab.bind("bounty"))
	panel.add_child(_log_bounty_tab)

	_log_bounty_count = _label("", 6, Color(1.0, 0.84, 0.48))
	_log_bounty_count.name = "BountyCount"
	_log_bounty_count.position = Vector2(64, 94)
	_log_bounty_count.size = Vector2(15, 10)
	_log_bounty_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_log_bounty_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_log_bounty_count)

	var sidebar_divider := ColorRect.new()
	sidebar_divider.color = Color(0.44, 0.34, 0.2, 0.62)
	sidebar_divider.position = Vector2(94, 41)
	sidebar_divider.size = Vector2(1, 194)
	sidebar_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(sidebar_divider)

	_log_main_text = _create_log_text("MainLogText")
	_log_main_text.meta_clicked.connect(_on_main_log_meta_clicked)
	_log_main_text.position = Vector2(102, 42)
	_log_main_text.size = Vector2(334, 192)
	panel.add_child(_log_main_text)

	_log_bounty_text = _create_log_text("BountyLogText")
	_log_bounty_text.position = Vector2(102, 42)
	_log_bounty_text.size = Vector2(334, 192)
	panel.add_child(_log_bounty_text)
	_quest_text = _log_main_text

	_build_promotion_ui()
	_refresh_ui()
	_switch_log_tab("main")


func _build_promotion_ui() -> void:
	_promotion_root = Control.new()
	_promotion_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_promotion_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_promotion_root.visible = false
	_ui_layer.add_child(_promotion_root)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.012, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_promotion_root.add_child(dim)
	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -180.0
	panel.offset_right = 180.0
	panel.offset_top = -104.0
	panel.offset_bottom = 104.0
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.044, 0.03, 0.995), Color(0.92, 0.68, 0.24, 1.0), 5))
	_promotion_root.add_child(panel)
	var title := _label("冒险者阶级晋升", 13, Color(1.0, 0.82, 0.38))
	title.position = Vector2(14, 8)
	title.size = Vector2(260, 20)
	panel.add_child(title)
	var guild := _label("白鹿镇冒险者公会 · 米拉", 7, Color(0.7, 0.63, 0.51))
	guild.position = Vector2(15, 27)
	guild.size = Vector2(260, 12)
	panel.add_child(guild)
	var divider := ColorRect.new()
	divider.color = Color(0.52, 0.37, 0.18, 0.8)
	divider.position = Vector2(14, 42)
	divider.size = Vector2(332, 1)
	panel.add_child(divider)
	_promotion_path = _label("", 11, Color(1.0, 0.85, 0.47))
	_promotion_path.position = Vector2(14, 50)
	_promotion_path.size = Vector2(332, 18)
	_promotion_path.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(_promotion_path)
	_promotion_progress = _label("", 7, Color(0.9, 0.86, 0.75))
	_promotion_progress.position = Vector2(20, 74)
	_promotion_progress.size = Vector2(320, 35)
	_promotion_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_promotion_progress)
	var unlock_panel := Panel.new()
	unlock_panel.position = Vector2(20, 114)
	unlock_panel.size = Vector2(320, 48)
	unlock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unlock_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.065, 0.04, 0.95), Color(0.42, 0.32, 0.17, 0.8), 3))
	panel.add_child(unlock_panel)
	_promotion_unlocks = _label("", 7, Color(0.86, 0.92, 0.72))
	_promotion_unlocks.position = Vector2(8, 5)
	_promotion_unlocks.size = Vector2(304, 38)
	_promotion_unlocks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_panel.add_child(_promotion_unlocks)
	_promotion_confirm = _button("确认授勋", 8)
	_promotion_confirm.position = Vector2(216, 174)
	_promotion_confirm.size = Vector2(72, 22)
	_promotion_confirm.pressed.connect(_confirm_promotion)
	panel.add_child(_promotion_confirm)
	var later := _button("稍后再说", 7)
	later.position = Vector2(286, 174)
	later.size = Vector2(60, 22)
	later.pressed.connect(_close_promotion.bind(true))
	panel.add_child(later)
	var hint := _label("晋升不会因后续任务失败而降级", 6, Color(0.58, 0.54, 0.46))
	hint.position = Vector2(18, 180)
	hint.size = Vector2(190, 12)
	panel.add_child(hint)


func _input(event: InputEvent) -> void:
	if promotion_open:
		if event.is_action_pressed("ui_cancel"):
			_close_promotion()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("quest_log"):
		if log_open:
			close_log()
		elif _can_open_log():
			open_log()
		get_viewport().set_input_as_handled()
		return
	if log_open and event.is_action_pressed("ui_cancel"):
		close_log()
		get_viewport().set_input_as_handled()


func _can_open_log() -> bool:
	if get_tree().current_scene == null or promotion_open:
		return false
	if get_tree().current_scene.scene_file_path == MAIN_MENU_SCENE:
		return false
	if get_tree().paused and not log_open:
		return false
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		for property_name in ["dialog_active", "select_active", "character_open", "death_open"]:
			if hud.get(property_name) == true:
				return false
	return true


func open_log() -> void:
	if not _can_open_log() or _ui_root == null:
		return
	log_open = true
	_sync_chapter_dropdown_default(true)
	_refresh_ui()
	_switch_log_tab("main")
	_ui_root.visible = true
	get_tree().paused = true
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", true)


func close_log() -> void:
	if not log_open:
		return
	log_open = false
	_ui_root.visible = false
	get_tree().paused = false
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", false)
	_update_tracker()


func _refresh_ui() -> void:
	if _log_main_text == null:
		return
	_sync_chapter_dropdown_default(false)
	_log_main_text.text = _build_main_log_text()
	_log_bounty_text.text = _build_bounty_log_text()
	var accepted := _accepted_bounty_count()
	_log_bounty_count.text = str(accepted) if accepted > 0 else ""
	_log_bounty_count.visible = accepted > 0
	_log_close.text = "关闭  [%s / Esc]" % Settings.binding_text("quest_log")
	_refresh_log_tab_state()
	_update_tracker()


func tracker_line() -> String:
	if log_open or get_tree().paused:
		return ""
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path == MAIN_MENU_SCENE:
		return ""
	var progress := ""
	if current_chapter_id() == "chapter_2":
		progress = " · 三碑 %d/3" % guardian_completed_count()
	if is_promotion_available():
		progress += " · ★ 可晋升"
	return "%s%s  [%s]" % [
		"任务日志" if story_finished() else current_chapter_title(),
		progress,
		Settings.binding_text("quest_log"),
	]


func _update_tracker() -> void:
	# 进度文案由 HUD 在任务栏中拉取（tracker_line），这里保留刷新入口。
	pass


func _create_log_text(node_name: String) -> RichTextLabel:
	var text := RichTextLabel.new()
	text.name = node_name
	text.bbcode_enabled = true
	text.scroll_active = true
	text.fit_content = false
	text.meta_underlined = false
	text.mouse_filter = Control.MOUSE_FILTER_STOP
	text.add_theme_font_override("normal_font", _font)
	text.add_theme_font_override("bold_font", _font)
	text.add_theme_font_size_override("normal_font_size", 7)
	text.add_theme_font_size_override("bold_font_size", 8)
	text.add_theme_constant_override("line_separation", 1)
	text.add_theme_color_override("default_color", Color(0.9, 0.86, 0.76))
	text.add_theme_stylebox_override("normal", _panel_style(QUEST_CONTENT_BG, QUEST_CONTENT_BORDER, 2))
	return text


func _switch_log_tab(tab: String) -> void:
	log_tab = "bounty" if tab == "bounty" else "main"
	_refresh_log_tab_state()
	_reset_log_scroll()


func _refresh_log_tab_state() -> void:
	if _log_main_text == null:
		return
	var bounty_active := log_tab == "bounty"
	_log_main_text.visible = not bounty_active
	_log_bounty_text.visible = bounty_active
	_style_log_tab(_log_main_tab, not bounty_active)
	_style_log_tab(_log_bounty_tab, bounty_active)


func _reset_log_scroll() -> void:
	if _log_main_text != null:
		_log_main_text.scroll_to_line(0)
	if _log_bounty_text != null:
		_log_bounty_text.scroll_to_line(0)


func _style_log_tab(button: Button, selected: bool) -> void:
	if button == null:
		return
	var normal_bg := Color(0.24, 0.18, 0.08, 1.0) if selected else Color(0.09, 0.075, 0.06, 0.96)
	var normal_border := Color(1.0, 0.82, 0.4, 1.0) if selected else Color(0.42, 0.33, 0.19, 0.9)
	var hover_bg := Color(0.29, 0.22, 0.1, 1.0) if selected else Color(0.16, 0.12, 0.07, 0.98)
	var hover_border := Color(1.0, 0.86, 0.48, 1.0) if selected else Color(0.75, 0.58, 0.28, 0.95)
	button.add_theme_stylebox_override("normal", _panel_style(normal_bg, normal_border, 3))
	button.add_theme_stylebox_override("hover", _panel_style(hover_bg, hover_border, 3))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.18, 0.13, 0.06, 1.0), Color(0.95, 0.75, 0.35, 1.0), 3))
	var font_color := Color(1.0, 0.9, 0.62) if selected else Color(0.78, 0.72, 0.62)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.62) if selected else Color(1.0, 0.86, 0.52))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.84, 0.48))


func _sync_chapter_dropdown_default(force: bool) -> void:
	var current := current_chapter_id()
	if not force and not chapter_expanded.is_empty() and _chapter_default_id == current:
		return
	_chapter_default_id = current
	chapter_expanded = {}
	for chapter_id in CHAPTER_ORDER:
		chapter_expanded[chapter_id] = chapter_id == current


func _toggle_chapter(chapter_id: String) -> void:
	if not CHAPTERS.has(chapter_id):
		return
	chapter_expanded[chapter_id] = not bool(chapter_expanded.get(chapter_id, false))
	_refresh_ui()


func _on_main_log_meta_clicked(meta: Variant) -> void:
	_toggle_chapter(str(meta))


func _chapter_progress(chapter_id: String) -> Dictionary:
	var completed := 0
	var total := 0
	for quest_id in QUEST_ORDER:
		if str(QUESTS[quest_id].get("chapter", "")) != chapter_id:
			continue
		total += 1
		if str(quest_states.get(quest_id, "locked")) == "completed":
			completed += 1
	var filled := clampi(completed, 0, total)
	# 方块格：已完成填金/绿，未完成留暗棕槽。单格用实心方块，不使用圆点字符。
	var bar_parts: Array[String] = []
	for index in total:
		bar_parts.append("■" if index < filled else "□")
	return {
		"completed": completed,
		"total": total,
		"bar": " ".join(bar_parts),
	}


func _build_main_log_text() -> String:
	var lines: Array[String] = []
	for chapter_id in CHAPTER_ORDER:
		var chapter: Dictionary = CHAPTERS[chapter_id]
		var state := str(chapter_states.get(chapter_id, "locked"))
		var progress := _chapter_progress(chapter_id)
		var state_color := "#d8b969" if state == "active" else ("#78b98a" if state == "completed" else "#77736b")
		var expanded := bool(chapter_expanded.get(chapter_id, false))
		var arrow := "▼" if expanded else "▶"
		var dots := str(progress["bar"]).split(" ")
		var header_parts: Array[String] = [
			"[color=%s]%s 第%d章 · %s[/color]" % [
				state_color,
				arrow,
				int(chapter["number"]),
				str(chapter["title"]),
			],
		]
		for index in dots.size():
			var dot_color := state_color if index < int(progress["completed"]) else "#5c5346"
			header_parts.append("[color=%s]%s[/color]" % [dot_color, dots[index]])
		lines.append("[font_size=8][url=%s]%s[/url][/font_size]" % [
			chapter_id,
			"  ".join(header_parts),
		])
		if not expanded:
			lines.append("")
			continue
		if state == "locked":
			lines.append("[color=#77736b]  章节尚未解锁，完成前置章节后开放[/color]")
			lines.append("")
			continue

		if chapter_id == "chapter_2":
			lines.append("[color=#d7b86a]誓火 %d / 3（林地 %s  誓约 %s  海潮 %s）  · 三位守护者顺序自选[/color]" % [
				guardian_completed_count(),
				_oath_mark("birch"),
				_oath_mark("monastery"),
				_oath_mark("coast"),
			])

		var chapter_completed := state == "completed"
		for quest_id in QUEST_ORDER:
			if str(QUESTS[quest_id].get("chapter", "")) != chapter_id:
				continue
			var qstate := str(quest_states.get(quest_id, "locked"))
			var icon := "◇"
			var title_color := "#77736b"
			if qstate == "completed":
				icon = "✓"
				title_color = "#6d8576" if chapter_completed else "#83bd91"
			elif qstate == "active":
				icon = "◆"
				title_color = "#c6ab64" if chapter_completed else "#f0cf79"

			var quest_title := str(QUESTS[quest_id].get("title", ""))
			if quest_id == "C2-B01" or quest_id == "C2-B02" or quest_id == "C2-B03":
				quest_title += "（顺序自选）"
			lines.append("[color=%s][font_size=7]  %s %s[/font_size][/color]" % [
				title_color,
				icon,
				quest_title,
			])
			if qstate == "locked":
				lines.append("[color=#716c63]    流程提示将在任务解锁后显示[/color]")
				continue
			if qstate == "active":
				var current_objective := _quest_current_objective(quest_id)
				if not current_objective.is_empty():
					lines.append("[color=#c8b98e]    当前：%s[/color]" % current_objective)
			var hint := str(QUEST_FLOW_HINTS.get(quest_id, ""))
			var hint_color := "#667068" if qstate == "completed" else "#b9ae93"
			lines.append("[color=%s]    流程提示：%s[/color]" % [hint_color, hint])
		lines.append("")
	return "\n".join(lines)


func _quest_current_objective(quest_id: String) -> String:
	match quest_id:
		"C1-MQ03":
			return _training_objective()
		"C2-B01":
			if Global.boss_defeated and not Global.first_stele_lit:
				return "灰袍守林人莫尔已击败，等待点燃林地誓火"
		"C2-B02":
			if Global.roland_defeated and not Global.second_stele_lit:
				return "罗兰已击败，等待点燃誓约誓火"
		"C2-B03":
			if Global.ska_defeated and not Global.third_stele_lit:
				return "斯卡已击败，等待点燃海潮誓火"
	return str(QUESTS.get(quest_id, {}).get("objective", ""))


func _build_bounty_log_text() -> String:
	var cards: Array[String] = []
	for raw in BountySystem.get_slots():
		if not (raw is Dictionary):
			continue
		var slot: Dictionary = raw
		var state := str(slot.get("state", BountySystem.STATE_AVAILABLE))
		if state != BountySystem.STATE_ACTIVE and state != BountySystem.STATE_READY:
			continue
		cards.append(_build_bounty_card(slot))
	if cards.is_empty():
		return "[center][color=#d7b86a][font_size=7]当前没有已接悬赏[/font_size][/color]\n[color=#8d887e]可前往白鹿镇冒险者公会委托板接取。[/color][/center]"
	return "\n".join(cards)


func _build_bounty_card(slot: Dictionary) -> String:
	var state := str(slot.get("state", BountySystem.STATE_ACTIVE))
	var ready := state == BountySystem.STATE_READY
	var level_index := int(slot.get("level_index", 0))
	var level := BountyCatalog.level_name(level_index)
	var level_title := BountyCatalog.level_title(level_index)
	var title := str(slot.get("title", "悬赏"))
	var kind := str(slot.get("kind", "normal"))
	var kind_text := "精英讨伐" if kind == "elite" else "普通讨伐"
	var region := BountyCatalog.region_name(str(slot.get("region_id", "")))
	var target := _bounty_target_name(slot)
	var progress := BountySystem.progress_text(slot)
	var reward := int(slot.get("reward", 0))
	var status := BountySystem.state_text(state)
	var next_step := _bounty_next_step(slot)
	var border_color := "#f2cb70" if ready else "#5c4828"
	var title_color := "#ffe08a" if ready else "#e7c36f"
	var body_color := "#d8c394" if ready else "#c7bfae"
	var border := ""
	for _index in 72:
		border += "━"
	var lines: Array[String] = []
	lines.append("[color=%s]%s[/color]" % [border_color, border])
	lines.append("[color=%s][font_size=7]  等级 %s（%s）· %s    【%s】[/font_size][/color]" % [
		title_color,
		level,
		level_title,
		title,
		status,
	])
	lines.append("[color=%s]  地区：%s    类型：%s[/color]" % [body_color, region, kind_text])
	lines.append("[color=%s]  目标：%s    %s[/color]" % [body_color, target, progress])
	lines.append("[color=#d7b86a]  奖励：%d 贡献点[/color]" % reward)
	lines.append("[color=%s]  下一步：%s[/color]" % ["#ffe08a" if ready else "#b9ad93", next_step])
	lines.append("[color=%s]%s[/color]" % [border_color, border])
	return "\n".join(lines)


func _bounty_target_name(slot: Dictionary) -> String:
	var target_id := str(slot.get("target_id", ""))
	var profile := BountyCatalog.target_profile(target_id)
	if not profile.is_empty():
		return str(profile.get("name", target_id))
	return target_id if not target_id.is_empty() else "未知目标"


func _bounty_next_step(slot: Dictionary) -> String:
	var state := str(slot.get("state", BountySystem.STATE_ACTIVE))
	var kind := str(slot.get("kind", "normal"))
	if state == BountySystem.STATE_READY:
		return "返回白鹿镇公会委托板 → 提交悬赏"
	if kind == "elite":
		if bool(slot.get("elite_defeated", false)):
			return "返回白鹿镇公会委托板 → 提交悬赏"
		if int(slot.get("elite_charge", 0)) >= int(slot.get("elite_required", 7)):
			return "精英目标已出现 → 击败精英 → 返回公会提交"
		return "在目标地区继续击杀 → 累计七杀后追猎精英 → 返回公会提交"
	return "前往目标地区 → 击败指定目标 → 返回白鹿镇公会提交"


func _accepted_bounty_count() -> int:
	var count := 0
	for raw in BountySystem.get_slots():
		if raw is Dictionary:
			var state := str((raw as Dictionary).get("state", ""))
			if state == BountySystem.STATE_ACTIVE or state == BountySystem.STATE_READY:
				count += 1
	return count


func _build_log_text() -> String:
	return _build_main_log_text()


func _training_objective() -> String:
	if not Global.tutorial_attack_done:
		return "在训练木桩旁进行两次普通攻击"
	if not Global.prologue_chest_opened:
		return "打开训练场东侧的新手补给箱"
	return "已完成普通攻击训练并领取补给"


func _oath_mark(key: String) -> String:
	return "◆" if oathstone_states.get(key, "inactive") == "activated" else "□"


func _panel_style(bg: Color, border: Color, radius: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _label(text: String, size_value: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, size_value: int) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", _font)
	button.add_theme_font_size_override("font_size", size_value)
	button.add_theme_color_override("font_color", Color(0.94, 0.87, 0.72))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.52))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.1, 0.08, 0.06, 0.96), Color(0.5, 0.39, 0.22), 2))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.18, 0.13, 0.07, 0.98), Color(0.92, 0.7, 0.32), 2))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.24, 0.17, 0.08, 1.0), Color(1.0, 0.8, 0.4), 2))
	return button
