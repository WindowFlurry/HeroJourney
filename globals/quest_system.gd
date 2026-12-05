extends Node

signal quest_changed(quest_id: String)
signal chapter_changed(chapter_id: String)
signal chapter_completed(chapter_id: String)
signal guardian_progress_changed
signal state_changed
signal adventure_rank_changed(rank_id: String)
signal promotion_available_changed(available: bool)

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
	"C1-MQ02": {"chapter": "chapter_1", "title": "神的注视", "objective": "沿 101 神谕山径前往山谷并选择职业", "counts_for_rank": true, "minimum_rank": "novice"},
	"C1-MQ03": {"chapter": "chapter_1", "title": "初次握剑", "objective": "完成攻击、技能、特技与物品教学", "counts_for_rank": true, "minimum_rank": "novice"},
	"C1-MQ04": {"chapter": "chapter_1", "title": "翼兽来袭", "objective": "击退两波翼蜥并守住灰杉村东门", "counts_for_rank": true, "minimum_rank": "novice"},
	"C1-MQ05": {"chapter": "chapter_1", "title": "前往白鹿镇", "objective": "沿 110 灰鹿古道抵达白鹿镇", "counts_for_rank": true, "minimum_rank": "novice"},
	"C2-MQ01": {"chapter": "chapter_2", "title": "白鹿镇的公会", "objective": "与米拉交谈，接受三碑调查任务", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-B01": {"chapter": "chapter_2", "title": "白桦林的守护者", "objective": "击败灰袍守林人莫尔并点燃林地誓火", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-B02": {"chapter": "chapter_2", "title": "修道院的守护者", "objective": "击败失誓骑士罗兰并点燃誓约誓火", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-B03": {"chapter": "chapter_2", "title": "海崖的守护者", "objective": "击败双首翼龙斯卡并点燃海潮誓火", "counts_for_rank": true, "minimum_rank": "bronze"},
	"C2-MQ02": {"chapter": "chapter_2", "title": "三碑共鸣", "objective": "返回白鹿镇与米拉交谈", "counts_for_rank": true, "minimum_rank": "silver"},
	"C2-MQ03": {"chapter": "chapter_2", "title": "烬潮航线", "objective": "前往白鹿镇码头，准备最终航线", "counts_for_rank": true, "minimum_rank": "silver"},
	"C3-MQ01": {"chapter": "chapter_3", "title": "向烬冠岛进发", "objective": "在赤烬海岸码头登船", "counts_for_rank": true, "minimum_rank": "silver"},
	"C3-MQ02": {"chapter": "chapter_3", "title": "灰烬朝圣路", "objective": "穿过前哨、旧誓残碑与誓火大门", "counts_for_rank": true, "minimum_rank": "silver"},
	"C3-MQ03": {"chapter": "chapter_3", "title": "赤冠之龙", "objective": "击败瓦洛斯第一阶段", "counts_for_rank": true, "minimum_rank": "gold"},
	"C3-MQ04": {"chapter": "chapter_3", "title": "誓约终结", "objective": "击败瓦洛斯最终阶段", "counts_for_rank": true, "minimum_rank": "gold"},
	"C3-MQ05": {"chapter": "chapter_3", "title": "灰烬之后", "objective": "返回白鹿镇与米拉交谈", "counts_for_rank": true, "minimum_rank": "gold"},
}

const QUEST_ORDER := [
	"C1-MQ01", "C1-MQ02", "C1-MQ03", "C1-MQ04", "C1-MQ05",
	"C2-MQ01", "C2-B01", "C2-B02", "C2-B03", "C2-MQ02", "C2-MQ03",
	"C3-MQ01", "C3-MQ02", "C3-MQ03", "C3-MQ04", "C3-MQ05",
]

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
		"name": "双首翼龙斯卡",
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
		"skill_slots": 2,
		"unlocks": ["基础任务", "序章任务"],
	},
	"bronze": {
		"name": "青铜级冒险者",
		"title": "灰杉村新晋者",
		"threshold": 2,
		"skill_slots": 2,
		"unlocks": ["支线任务", "公会公告板", "普通道路悬赏"],
	},
	"silver": {
		"name": "白银级冒险者",
		"title": "白鹿镇守望者",
		"threshold": 7,
		"skill_slots": 3,
		"unlocks": ["职业专属任务", "第三个主动技能槽", "高级装备配方"],
	},
	"gold": {
		"name": "黄金级冒险者",
		"title": "三碑见证者",
		"threshold": 13,
		"skill_slots": 4,
		"unlocks": ["第四个主动技能槽", "精英悬赏", "稀有装备", "烬冠岛后期委托"],
	},
	"mythril": {
		"name": "秘银级冒险者",
		"title": "烬冠猎手",
		"threshold": 20,
		"skill_slots": 4,
		"unlocks": ["高难度区域任务", "挑战型悬赏", "特殊称号与徽章"],
	},
	"dragoncrown": {
		"name": "龙冠级冒险者",
		"title": "赤冠终结者",
		"threshold": 0,
		"skill_slots": 4,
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
var log_open := false

var _sync_timer := 0.0
var _suppress_save := false
var _ui_layer: CanvasLayer
var _ui_root: Control
var _quest_text: RichTextLabel
var _tracker_panel: Panel
var _tracker_label: Label
var _stamp_label: Label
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
		and Global.tutorial_skill_done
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
	changed = _complete_if("C2-MQ03", visited_areas.get("white_deer_dock", false) or visited_areas.get("red_ash_dock", false)) or changed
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
					"丰收祭到了，孩子。数百年前，人类与赤冠之龙瓦洛斯立下誓约；如今封印正在衰弱。\n先去神谕山谷触摸职业石碑。选定道路后，我会告诉你该怎样握紧第一把武器。",
				)
				sync_from_flags()
				SaveGame.save_game("灰杉村")
			else:
				_show_dialog(hud, "加雷斯爵士", _gareth_hint())
		"profession_stone":
			if not Global.gareth_talked:
				_show_dialog(hud, "职业石碑", "石碑没有回应。先去加雷斯的屋子了解情况。")
			elif not Global.profession.is_empty() and Global.profession_reselects >= 1:
				_show_dialog(hud, "职业石碑", "离开神谕山谷前只能重新选择一次职业。你的道路已经确定。")
			elif hud != null and hud.has_method("open_profession_select"):
				if not hud.profession_selected.is_connected(_on_profession_selected):
					hud.profession_selected.connect(_on_profession_selected)
				hud.call("open_profession_select", Global.profession, not Global.profession.is_empty())
		"supply_chest":
			if not Global.tutorial_weapon_skill_done:
				_show_dialog(hud, "补给箱", "箱盖上的银誓封条尚未解除。先完成训练场的攻击、技能与武器特技教学。")
			elif not Global.prologue_chest_opened:
				Global.prologue_chest_opened = true
				var player := get_tree().get_first_node_in_group("Player")
				if player != null and player.has_method("get_profession_weapon_item"):
					var weapon_item := str(player.call("get_profession_weapon_item"))
					if not weapon_item.is_empty() and int(Global.inventory.get(weapon_item, 0)) <= 0:
						Global.add_item(weapon_item, 1)
				if int(Global.inventory.get("recruit_armor", 0)) <= 0 and str(Global.equipment["chest"].get("id", "")).is_empty():
					Global.add_item("recruit_armor", 1)
					Global.move_item_to_equipment("chest", {"kind": "inventory_item", "item_id": "recruit_armor"})
				Global.add_item("herb", 2)
				if int(Global.inventory.get("silver_oath_sigil", 0)) <= 0:
					Global.add_item("silver_oath_sigil", 1)
				Global.ensure_hotbar_defaults()
				if player != null and player.has_method("equip_base_armor"):
					player.call("equip_base_armor")
				sync_from_flags()
				SaveGame.save_game("灰杉村补给箱")
				if hud != null:
					_show_dialog(
						hud,
						"补给箱",
						"获得职业武器、见习者皮甲、2 份草药与银誓徽记。\n[1～4 / 滚轮] 选择快捷栏，左键攻击，右键武器特技，[%s] 使用草药。" % Settings.binding_text("use_herb"),
					)
			else:
				_show_dialog(hud, "补给箱", "补给已经领取。沿村庄道路前往东门。")
		"mira":
			_talk_to_mira(hud)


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
	var was_skill := Global.tutorial_skill_done
	var was_weapon_skill := Global.tutorial_weapon_skill_done
	match action_name:
		"attack":
			if not Global.tutorial_attack_done:
				_training_hits += 1
				if _training_hits >= 2:
					Global.tutorial_attack_done = true
		"skill":
			if Global.tutorial_attack_done:
				Global.tutorial_skill_done = true
		"weapon_skill":
			if Global.tutorial_skill_done:
				Global.tutorial_weapon_skill_done = true
	sync_from_flags()
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		if not was_attack and Global.tutorial_attack_done:
			hud.call("show_notice", "基础攻击掌握：继续练习职业技能", 2.2)
		elif not was_skill and Global.tutorial_skill_done:
			hud.call("show_notice", "职业技能掌握：最后试一次武器特技", 2.2)
		elif not was_weapon_skill and Global.tutorial_weapon_skill_done:
			hud.call("show_notice", "训练完成：前往新手补给箱领取装备", 2.6)


func open_profession_stone(profession_id: String, hud: Node = null) -> void:
	# 三座职业石碑的入口：预选被触摸的职业，并允许 ESC 暂时不选。
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	if not Global.gareth_talked:
		_show_dialog(hud, "职业石碑", "石碑没有回应。先去加雷斯的屋子了解情况。")
		return
	if not Global.profession.is_empty() and Global.profession_reselects >= 1:
		_show_dialog(hud, "职业石碑", "离开神谕山谷前只能重新选择一次职业。你的道路已经确定。")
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
		if Global.profession_reselects >= 1:
			var blocked_hud := get_tree().get_first_node_in_group("HUD")
			if blocked_hud != null:
				blocked_hud.call("show_notice", "离开山谷前只能重新选择一次职业", 2.5)
			return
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
	var skill_name := str(player.call("get_skill_name"))
	var weapon_skill_name := str(player.call("get_weapon_skill_name"))
	_show_dialog(
		hud,
		"%s职业石碑" % profession_name,
		"你选择了%s之路。\n[%s] %s\n[%s] %s\n回到灰杉村训练场，用木桩熟悉这两种战斗方式。" % [
			profession_name,
			Settings.binding_text("dash"),
			skill_name,
			Settings.binding_text("weapon_skill"),
			weapon_skill_name,
		],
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
			"赤冠之龙瓦洛斯的封印正在崩坏，边境的三座誓火石碑就是最后的警戒。\n白鹿镇向南通往白桦林地，向北通往失誓修道院，向东通往赤烬海岸。击败守护者并亲手点燃石碑，顺序由你决定。",
		)
		return
	if _all_done(["C2-B01", "C2-B02", "C2-B03"]) and (not chapter2_reported or not Global.final_route_unlocked):
		chapter2_reported = true
		Global.final_route_unlocked = true
		if int(Global.inventory.get("radar", 0)) <= 0:
			Global.add_item("radar", 1)
		var radar_slot := 1
		for i in Global.HOTBAR_SIZE:
			if str(Global.hotbar[i]).is_empty():
				radar_slot = i
				break
		Global.move_item_to_hotbar(radar_slot, {"kind": "inventory_item", "item_id": "radar"})
		sync_from_flags()
		SaveGame.save_game("白鹿镇公会")
		_show_dialog(
			hud,
			"米拉",
			"三碑已经共鸣。这是龙潮雷达，航行时能指出最终岛的方向和距离。\n白鹿镇码头已经备好了小船，从码头出海，跟着雷达的方向走。",
		)
		if hud != null:
			hud.call("set_objective", "前往白鹿镇码头，乘船前往最终岛")
			hud.call("show_center_tip", "最终航线", "雷达已入手。去白鹿镇码头按 F 上船，航行时按 F 扫描。", 4.8)
		return
	if Global.valos_defeated and not ending_complete:
		ending_complete = true
		Global.all_main_completed = true
		sync_from_flags()
		SaveGame.save_game("灰烬之后")
		_show_dialog(hud, "米拉", "赤冠熄灭了。你完成了银誓的最后一条誓约。勇者，灰烬之后仍有路。")
		return
	if is_promotion_available():
		_open_promotion(hud)
		return
	_show_dialog(hud, "米拉", _mira_hint())


func _gareth_hint() -> String:
	if not _quest_done("C1-MQ02"):
		return "沿村庄北面的 101 神谕山径前往山谷，职业石碑会回应你。"
	if not _quest_done("C1-MQ03"):
		return "回到训练场，完成攻击、技能、特技与补给教学。"
	if not _quest_done("C1-MQ04"):
		return "东门正在告警。击退两波翼蜥，守住村庄。"
	return "沿 110 灰鹿古道前往白鹿镇，把这里的消息带给冒险者公会。"


func _mira_hint() -> String:
	if chapter_states["chapter_2"] == "active":
		if _all_done(["C2-B01", "C2-B02", "C2-B03"]):
			return "三碑已共鸣。带好龙潮雷达，去白鹿镇码头上的小船，跟着雷达的方向前往最终岛。"
		return "白鹿镇向南通往白桦林地，向北通往失誓修道院，向东通往赤烬海岸。守护者任务没有顺序限制，完成任意一组“击败 Boss + 点燃石碑”后回来查看进度。"
	if chapter_states["chapter_3"] == "active":
		return "烬冠岛上的龙巢就在岛屿深处。瓦洛斯的两个阶段都必须击败。"
	return "暂无可接任务。"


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
	var task_progress := "特殊晋升" if target == "dragoncrown" else "%d / %d" % [
		adventure_completed_count(),
		int(target_data.get("threshold", 0)),
	]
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
	SaveGame.save_game("烬脊峰")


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
		if _quest_done(str(data["quest"])):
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


func current_objective_text() -> String:
	var chapter_id := current_chapter_id()
	for quest_id in QUEST_ORDER:
		if str(QUESTS[quest_id]["chapter"]) != chapter_id:
			continue
		if quest_states.get(quest_id, "locked") == "active":
			var objective := str(QUESTS[quest_id]["objective"])
			if quest_id == "C2-B01" and Global.boss_defeated and not Global.first_stele_lit:
				objective = "点燃林地誓火"
			elif quest_id == "C2-B02" and Global.roland_defeated and not Global.second_stele_lit:
				objective = "点燃誓约誓火"
			elif quest_id == "C2-B03" and Global.ska_defeated and not Global.third_stele_lit:
				objective = "点燃海潮誓火"
			return objective
	if chapter_id == "chapter_2":
		return "三碑守护者：%d / 3" % guardian_completed_count()
	if chapter_id == "chapter_3" and Global.valos_defeated:
		return "返回白鹿镇与米拉交谈"
	for quest_id in QUEST_ORDER:
		if quest_states.get(quest_id, "locked") != "completed":
			continue
	return "主线任务已完成"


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
	return int(rank_data().get("skill_slots", 2))


func is_skill_slot_unlocked(slot_number: int) -> bool:
	return slot_number >= 1 and slot_number <= skill_slot_capacity()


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
	_show_chapter_stamp(chapter_id)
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
	var title := "章节完成 · 第%d章 %s" % [int(data["number"]), str(data["title"])] if completed else "第%d章 · %s" % [int(data["number"]), str(data["title"])]
	hud.call("show_banner", title, str(data["subtitle"]), 2.8)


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
	dim.color = Color(0.01, 0.015, 0.012, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.add_child(dim)
	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -160.0
	panel.offset_right = 160.0
	panel.offset_top = -95.0
	panel.offset_bottom = 95.0
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.05, 0.04, 0.985), Color(0.72, 0.55, 0.25, 0.9), 4))
	_ui_root.add_child(panel)
	var header := _label("任务日志", 12, Color(1.0, 0.84, 0.48))
	header.position = Vector2(12, 7)
	header.size = Vector2(220, 19)
	panel.add_child(header)
	var subtitle := _label("主线与章节进度", 7, Color(0.68, 0.62, 0.5))
	subtitle.position = Vector2(13, 25)
	panel.add_child(subtitle)
	var divider := ColorRect.new()
	divider.color = Color(0.48, 0.36, 0.2, 0.65)
	divider.position = Vector2(12, 37)
	divider.size = Vector2(296, 1)
	panel.add_child(divider)
	_quest_text = RichTextLabel.new()
	_quest_text.bbcode_enabled = true
	_quest_text.scroll_active = true
	_quest_text.fit_content = false
	_quest_text.position = Vector2(12, 43)
	_quest_text.size = Vector2(296, 112)
	_quest_text.add_theme_font_override("normal_font", _font)
	_quest_text.add_theme_font_size_override("normal_font_size", 7)
	_quest_text.add_theme_color_override("default_color", Color(0.9, 0.86, 0.76))
	panel.add_child(_quest_text)
	var close_button := _button("关闭  [J / Esc]", 7)
	close_button.position = Vector2(240, 160)
	close_button.size = Vector2(68, 18)
	close_button.pressed.connect(close_log)
	panel.add_child(close_button)
	_tracker_panel = Panel.new()
	_tracker_panel.anchor_left = 1.0
	_tracker_panel.anchor_right = 1.0
	_tracker_panel.offset_left = -190.0
	_tracker_panel.offset_right = -6.0
	_tracker_panel.offset_top = 5.0
	_tracker_panel.offset_bottom = 32.0
	_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.04, 0.03, 0.76), Color(0.65, 0.48, 0.22, 0.58), 3))
	_ui_layer.add_child(_tracker_panel)
	_tracker_label = _label("", 6, Color(1.0, 0.88, 0.58))
	_tracker_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tracker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tracker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tracker_panel.add_child(_tracker_label)
	_stamp_label = _label("", 16, Color(1.0, 0.78, 0.3))
	_stamp_label.anchor_left = 0.5
	_stamp_label.anchor_right = 0.5
	_stamp_label.anchor_top = 0.5
	_stamp_label.anchor_bottom = 0.5
	_stamp_label.offset_left = -220.0
	_stamp_label.offset_right = 220.0
	_stamp_label.offset_top = -30.0
	_stamp_label.offset_bottom = 30.0
	_stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_label.visible = false
	_ui_layer.add_child(_stamp_label)
	_build_promotion_ui()
	_refresh_ui()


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
	_refresh_ui()
	_ui_root.visible = true
	_tracker_panel.visible = false
	get_tree().paused = true
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", true)


func close_log() -> void:
	if not log_open:
		return
	log_open = false
	_ui_root.visible = false
	_tracker_panel.visible = true
	get_tree().paused = false
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", false)
	_update_tracker()


func _refresh_ui() -> void:
	if _quest_text == null:
		return
	_quest_text.text = _build_log_text()
	_update_tracker()


func _update_tracker() -> void:
	if _tracker_panel == null:
		return
	var in_menu := get_tree().current_scene != null and get_tree().current_scene.scene_file_path == MAIN_MENU_SCENE
	_tracker_panel.visible = not in_menu and not log_open and not get_tree().paused
	if in_menu:
		return
	var progress := ""
	if current_chapter_id() == "chapter_2":
		progress = " · 三碑 %d/3" % guardian_completed_count()
	if is_promotion_available():
		progress += " · ★ 可晋升"
	_tracker_label.text = "%s%s\n%s  [%s]" % [
		current_chapter_title(),
		progress,
		current_objective_text(),
		Settings.binding_text("quest_log"),
	]


func _build_log_text() -> String:
	var lines: Array[String] = []
	var title_suffix := "    称号：%s" % Global.player_title if not Global.player_title.is_empty() else ""
	lines.append("[color=#d7b86a][font_size=8]冒险者阶级：%s    资历：%d    技能槽：%d / 4%s[/font_size][/color]" % [
		rank_name(),
		adventure_completed_count(),
		skill_slot_capacity(),
		title_suffix,
	])
	if is_promotion_available():
		var target := promotion_target_id()
		var progress_text := "特殊晋升" if target == "dragoncrown" else "%d / %d" % [
			adventure_completed_count(),
			promotion_target_threshold(),
		]
		lines.append("[color=#f2cb70]可晋升：%s · 返回白鹿镇找米拉授勋（%s）[/color]" % [
			rank_name_for(target),
			progress_text,
		])
	elif rank_id() != "dragoncrown":
		var next_target := _next_rank_id()
		if not next_target.is_empty():
			var unlock_names = rank_data(next_target).get("unlocks", [])
			var unlock_text := " · ".join(unlock_names) if unlock_names is Array else ""
			lines.append("[color=#8f8777]下一阶级：%s · 资历 %d / %d[/color]" % [
				rank_name_for(next_target),
				adventure_completed_count(),
				int(rank_data(next_target).get("threshold", 0)),
			])
			if not unlock_text.is_empty():
				lines.append("[color=#777064]解锁：%s[/color]" % unlock_text)
	lines.append("")
	for chapter_id in ["chapter_1", "chapter_2", "chapter_3"]:
		var chapter: Dictionary = CHAPTERS[chapter_id]
		var state := str(chapter_states[chapter_id])
		var state_text: String = str({"active": "进行中", "completed": "已完成", "locked": "未解锁"}.get(state, state))
		var state_color := "#d8b969" if state == "active" else ("#78b98a" if state == "completed" else "#77736b")
		lines.append("[color=%s][font_size=8]第%d章  %s[/font_size]    %s[/color]" % [state_color, int(chapter["number"]), str(chapter["title"]), state_text])
		if state != "locked":
			for quest_id in QUEST_ORDER:
				if str(QUESTS[quest_id]["chapter"]) != chapter_id:
					continue
				var qstate := str(quest_states[quest_id])
				if qstate == "locked":
					continue
				var icon := "✓" if qstate == "completed" else "◆"
				var color := "#83bd91" if qstate == "completed" else "#f0cf79"
				var objective := str(QUESTS[quest_id]["objective"])
				if quest_id == "C1-MQ03":
					objective = _training_objective()
				elif quest_id == "C2-B01" and Global.boss_defeated and not Global.first_stele_lit:
					objective = "灰袍守林人莫尔已击败，等待点燃林地誓火"
				elif quest_id == "C2-B02" and Global.roland_defeated and not Global.second_stele_lit:
					objective = "罗兰已击败，等待点燃誓约誓火"
				elif quest_id == "C2-B03" and Global.ska_defeated and not Global.third_stele_lit:
					objective = "斯卡已击败，等待点燃海潮誓火"
				lines.append("[color=%s]  %s %s[/color]  [color=#a9a293]%s[/color]" % [color, icon, str(QUESTS[quest_id]["title"]), objective])
			if chapter_id == "chapter_2" and state != "locked":
				lines.append("[color=#d7b86a]  誓火：林地 %s   誓约 %s   海潮 %s   %d / 3[/color]" % [
					_oath_mark("birch"),
					_oath_mark("monastery"),
					_oath_mark("coast"),
					guardian_completed_count(),
				])
		lines.append("")
	lines.append("[color=#8d887e]%s 打开/关闭任务日志 · Esc 关闭[/color]" % Settings.binding_text("quest_log"))
	return "\n".join(lines)


func _training_objective() -> String:
	var flags := [
		Global.tutorial_attack_done,
		Global.tutorial_skill_done,
		Global.tutorial_weapon_skill_done,
		Global.prologue_chest_opened,
	]
	var done := 0
	for value in flags:
		if value:
			done += 1
	return "基础教学与补给 %d / 4" % done


func _oath_mark(key: String) -> String:
	return "◆" if oathstone_states.get(key, "inactive") == "activated" else "□"


func _show_chapter_stamp(chapter_id: String) -> void:
	if _stamp_label == null:
		return
	var data: Dictionary = CHAPTERS.get(chapter_id, {})
	if data.is_empty():
		return
	_stamp_label.text = "第%d章完成\n%s" % [int(data["number"]), str(data["title"])]
	_stamp_label.modulate.a = 0.0
	_stamp_label.visible = true
	var tween := create_tween()
	tween.tween_property(_stamp_label, "modulate:a", 1.0, 0.3)
	tween.tween_interval(1.6)
	tween.tween_property(_stamp_label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func() -> void: _stamp_label.visible = false)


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
