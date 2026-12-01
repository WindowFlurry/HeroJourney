extends Node

signal quest_changed(quest_id: String)
signal chapter_changed(chapter_id: String)
signal chapter_completed(chapter_id: String)
signal guardian_progress_changed
signal state_changed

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
	"C1-MQ01": {"chapter": "chapter_1", "title": "黎明之前", "objective": "与加雷斯交谈"},
	"C1-MQ02": {"chapter": "chapter_1", "title": "神的注视", "objective": "沿 101 神谕山径前往山谷并选择职业"},
	"C1-MQ03": {"chapter": "chapter_1", "title": "初次握剑", "objective": "完成攻击、技能、特技与物品教学"},
	"C1-MQ04": {"chapter": "chapter_1", "title": "翼兽来袭", "objective": "击退两波翼蜥并守住灰杉村东门"},
	"C1-MQ05": {"chapter": "chapter_1", "title": "前往白鹿镇", "objective": "沿 110 灰鹿古道抵达白鹿镇"},
	"C2-MQ01": {"chapter": "chapter_2", "title": "白鹿镇的公会", "objective": "与米拉交谈，接受三碑调查任务"},
	"C2-B01": {"chapter": "chapter_2", "title": "白桦林的守护者", "objective": "击败裂牙格鲁姆并点燃林地誓火"},
	"C2-B02": {"chapter": "chapter_2", "title": "修道院的守护者", "objective": "击败失誓骑士罗兰并点燃誓约誓火"},
	"C2-B03": {"chapter": "chapter_2", "title": "海崖的守护者", "objective": "击败双首翼龙斯卡并点燃海潮誓火"},
	"C2-MQ02": {"chapter": "chapter_2", "title": "三碑共鸣", "objective": "返回白鹿镇与米拉交谈"},
	"C2-MQ03": {"chapter": "chapter_2", "title": "烬潮航线", "objective": "前往赤烬海岸码头"},
	"C3-MQ01": {"chapter": "chapter_3", "title": "向烬冠岛进发", "objective": "在赤烬海岸码头登船"},
	"C3-MQ02": {"chapter": "chapter_3", "title": "灰烬朝圣路", "objective": "穿过前哨、旧誓残碑与誓火大门"},
	"C3-MQ03": {"chapter": "chapter_3", "title": "赤冠之龙", "objective": "击败瓦洛斯第一阶段"},
	"C3-MQ04": {"chapter": "chapter_3", "title": "誓约终结", "objective": "击败瓦洛斯最终阶段"},
	"C3-MQ05": {"chapter": "chapter_3", "title": "灰烬之后", "objective": "返回白鹿镇与米拉交谈"},
}

const QUEST_ORDER := [
	"C1-MQ01", "C1-MQ02", "C1-MQ03", "C1-MQ04", "C1-MQ05",
	"C2-MQ01", "C2-B01", "C2-B02", "C2-B03", "C2-MQ02", "C2-MQ03",
	"C3-MQ01", "C3-MQ02", "C3-MQ03", "C3-MQ04", "C3-MQ05",
]

const GUARDIANS := {
	"birch": {
		"quest": "C2-B01",
		"name": "裂牙格鲁姆",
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

const RANKS := ["见习冒险者", "青铜级", "白银级", "黄金级", "龙冠级"]
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const EMBER_SCENE := "res://scenes/maps/ember_crown_island_overworld.tscn"

var chapter_states := {}
var quest_states := {}
var guardian_states := {}
var oathstone_states := {}
var visited_areas := {}
var rank_awarded := 0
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
	chapter2_reported = false
	ending_complete = false
	final_boss_phase = 0
	_last_announced_chapter = ""
	_last_eligible_rank = -1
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
	changed = _complete_if("C2-MQ03", visited_areas.get("red_ash_dock", false)) or changed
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
			"赤冠之龙瓦洛斯的封印正在崩坏，边境的三座誓火石碑就是最后的警戒。\n前往白桦林地、失誓修道院和赤烬海岸，击败守护者并亲手点燃石碑。顺序由你决定。",
		)
		return
	if _all_done(["C2-B01", "C2-B02", "C2-B03"]) and not chapter2_reported:
		chapter2_reported = true
		sync_from_flags()
		SaveGame.save_game("白鹿镇公会")
		_show_dialog(hud, "米拉", "三碑已经共鸣。去赤烬海岸码头，航线会带你前往烬冠岛。")
		return
	if Global.valos_defeated and not ending_complete:
		ending_complete = true
		Global.all_main_completed = true
		sync_from_flags()
		SaveGame.save_game("灰烬之后")
		_show_dialog(hud, "米拉", "赤冠熄灭了。你完成了银誓的最后一条誓约。勇者，灰烬之后仍有路。")
		return
	var eligible := _eligible_rank_index()
	if eligible > rank_awarded:
		rank_awarded = eligible
		SaveGame.save_game("冒险者授勋")
		_refresh_ui()
		_show_dialog(hud, "米拉", "你的功绩已经得到承认。即日起，你的冒险者阶级为：%s。" % RANKS[rank_awarded])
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
			return "三碑已共鸣，去赤烬海岸码头准备登船。"
		return "守护者任务没有顺序限制。完成任意一组“击败 Boss + 点燃石碑”后回来查看进度。"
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


func rank_name() -> String:
	return RANKS[clampi(rank_awarded, 0, RANKS.size() - 1)]


func eligible_rank_name() -> String:
	return RANKS[_eligible_rank_index()]


func _eligible_rank_index() -> int:
	if ending_complete and _completed_side_quest_count() >= 1:
		return 4
	if Global.valos_defeated:
		return 3
	if chapter_states["chapter_2"] == "completed" and guardian_completed_count() == 3:
		return 2
	if chapter_states["chapter_1"] == "completed":
		return 1
	return 0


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
	var eligible := _eligible_rank_index()
	if eligible != _last_eligible_rank:
		_last_eligible_rank = eligible
		state_changed.emit()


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
	rank_awarded = int(data.get("rank_awarded", 0))
	chapter2_reported = bool(data.get("chapter2_reported", false))
	ending_complete = bool(data.get("ending_complete", false))
	final_boss_phase = int(data.get("final_boss_phase", 0))
	_suppress_save = false
	sync_from_flags()
	_refresh_ui()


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
	_refresh_ui()


func _input(event: InputEvent) -> void:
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
	if get_tree().current_scene == null:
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
	_tracker_label.text = "%s%s\n%s  [%s]" % [
		current_chapter_title(),
		progress,
		current_objective_text(),
		Settings.binding_text("quest_log"),
	]


func _build_log_text() -> String:
	var lines: Array[String] = []
	var title_suffix := "    称号：%s" % Global.player_title if not Global.player_title.is_empty() else ""
	lines.append("[color=#d7b86a][font_size=8]冒险者阶级：%s    技能点：%d%s[/font_size][/color]" % [rank_name(), Global.skill_points, title_suffix])
	var eligible := _eligible_rank_index()
	if eligible > rank_awarded:
		lines.append("[color=#f2cb70]可晋升：%s · 返回白鹿镇找米拉授勋[/color]" % RANKS[eligible])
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
					objective = "裂牙格鲁姆已击败，等待点燃林地誓火"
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
