extends Node

class InputLockPlayer extends Node2D:
	var input_locked := false

	func set_input_locked(value: bool) -> void:
		input_locked = value


var failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	Global.reset_state()
	QuestSystem.reset_state(false)
	var gareth_intro := QuestSystem.gareth_intro_text()
	_check(
		gareth_intro.contains("地图") and gareth_intro.contains(Settings.binding_text("world_map")),
		"Gareth introduces the map function and its binding"
	)
	_check(
		gareth_intro.contains("任务日志") and gareth_intro.contains(Settings.binding_text("quest_log")),
		"Gareth introduces the quest function and its binding"
	)
	_check(
		gareth_intro.contains("休息点") and gareth_intro.contains("传送"),
		"Gareth introduces map rest-point teleport"
	)
	Global.gareth_talked = true
	_check(
		QuestSystem._gareth_hint().contains("传送"),
		"Gareth repeat map hint keeps the teleport explanation"
	)
	Global.gareth_talked = false
	var warrior_intro := QuestSystem.profession_intro_text("warrior")
	_check(
		warrior_intro.contains("生命") and warrior_intro.contains("法力") and warrior_intro.contains("护甲") and warrior_intro.contains("战意"),
		"profession intro explains all four top-left bars"
	)
	_check(
		warrior_intro.contains("被动") and warrior_intro.contains("技能界面") and warrior_intro.contains(Settings.binding_text("character_menu")),
		"profession intro explains passive and skill interface"
	)
	_check(warrior_intro.contains("职业特点"), "profession intro names class characteristics")
	_check(QuestSystem.profession_intro_text("ranger").contains("专注"), "ranger intro names its resource bar")
	_check(QuestSystem.profession_intro_text("mage").contains("奥能"), "mage intro names its resource bar")
	_check(QuestSystem.mira_registration_text().contains("委托板"), "Mira registration dialogue introduces the bounty board")
	_check(QuestSystem.mira_registration_text().contains("章节补给") and QuestSystem.mira_registration_text().contains("血药"), "Mira registration explains chapter potion supplies")
	var main_button := QuestSystem.find_child("MainTabButton", true, false) as Button
	var bounty_button := QuestSystem.find_child("BountyTabButton", true, false) as Button
	var main_text := QuestSystem.find_child("MainLogText", true, false) as RichTextLabel
	var bounty_text := QuestSystem.find_child("BountyLogText", true, false) as RichTextLabel
	var bounty_count := QuestSystem.find_child("BountyCount", true, false) as Label
	_check(main_button != null and main_button.text == "主线", "main tab button exists")
	_check(bounty_button != null and bounty_button.text == "悬赏", "bounty tab button exists")
	_check(main_text != null and bounty_text != null, "both quest log content areas exist")
	_check(bounty_count != null, "bounty count exists")
	_check(QuestSystem.QUEST_FLOW_HINTS.size() == 15, "all fifteen quest flow hints are defined")
	_check(not QuestSystem.QUESTS.has("C3-MQ02"), "legacy dragon nest quest is removed")
	_check(QuestSystem.skill_slot_capacity() == 3, "skill slots are fixed at three")
	_check(QuestSystem.is_skill_slot_unlocked(3) and not QuestSystem.is_skill_slot_unlocked(4), "only three skill slots exist")
	if main_button == null or bounty_button == null or main_text == null or bounty_text == null or bounty_count == null:
		_check(false, "quest log UI nodes are incomplete")
		get_tree().quit(1)
		return

	var fake_player := InputLockPlayer.new()
	add_child(fake_player)
	fake_player.add_to_group("Player")
	QuestSystem.open_log()
	_check(QuestSystem.log_open and get_tree().paused, "quest log opens and pauses the game")
	_check(fake_player.input_locked, "opening quest log locks player input")
	_check(QuestSystem.log_tab == "main", "quest log opens on the main tab by default")
	_check(main_text.visible and not bounty_text.visible, "main content is visible by default")
	_check(QuestSystem.find_child("LogSummary", true, false) == null, "adventurer summary row is removed")
	_check(not main_text.text.contains("冒险者阶级") and not main_text.text.contains("资历：") and not main_text.text.contains("技能槽："), "main page omits adventurer information")
	_check(main_text.text.contains("第1章 · 灰杉村之章"), "chapter 1 title is shown")
	_check(main_text.text.contains("□") and not main_text.text.contains("0 / 5") and not main_text.text.contains("0 / 6"), "chapter progress uses squares instead of numbers")
	_check(main_text.text.contains("▶ 第2章 · 三碑守护者之章"), "locked chapter shows its title and progress dots")
	_check(main_text.text.contains("流程提示：在灰杉村找到加雷斯爵士"), "active quest shows its flow hint")
	_check(main_text.text.contains("流程提示将在任务解锁后显示"), "locked quest hides its flow hint")
	_check(not main_text.text.contains("已完成") and not main_text.text.contains("进行中") and not main_text.text.contains("未激活"), "main page omits redundant status labels")
	_check(bool(QuestSystem.chapter_expanded.get("chapter_1", false)), "current chapter starts expanded")
	_check(not bool(QuestSystem.chapter_expanded.get("chapter_2", true)), "other chapters start collapsed")
	_check(main_text.text.contains("▼ 第1章") and main_text.text.contains("▶ 第2章") and main_text.text.contains("▶ 第3章"), "chapter dropdown arrows reflect state")
	main_text.emit_signal("meta_clicked", "chapter_1")
	_check(not bool(QuestSystem.chapter_expanded.get("chapter_1", true)), "clicking chapter title collapses it")
	_check(main_text.text.contains("▶ 第1章") and not main_text.text.contains("流程提示：在灰杉村找到加雷斯爵士"), "collapsed chapter hides task flow hints")
	main_text.emit_signal("meta_clicked", "chapter_1")
	_check(main_text.text.contains("▼ 第1章") and main_text.text.contains("流程提示：在灰杉村找到加雷斯爵士"), "clicking collapsed chapter expands it again")
	main_text.emit_signal("meta_clicked", "chapter_2")
	_check(bool(QuestSystem.chapter_expanded.get("chapter_2", false)), "locked chapter can be opened as a dropdown")
	_check(main_text.text.contains("章节尚未解锁"), "expanded locked chapter shows unlock notice")
	main_text.emit_signal("meta_clicked", "chapter_2")
	_check(not bool(QuestSystem.chapter_expanded.get("chapter_2", true)), "locked chapter can collapse again")
	var chapter_progress: Dictionary = QuestSystem._chapter_progress("chapter_1")
	_check(int(chapter_progress.get("completed", -1)) == 0 and int(chapter_progress.get("total", -1)) == 5, "chapter progress helper returns counts")
	_check(str(chapter_progress.get("bar", "")) == "□ □ □ □ □", "chapter progress uses one square per chapter task")

	bounty_button.emit_signal("pressed")
	_check(QuestSystem.log_tab == "bounty", "bounty tab switches to bounty page")
	_check(not main_text.visible and bounty_text.visible, "bounty content replaces main content")
	_check(get_tree().paused, "switching log tab keeps the game paused")
	_check(bounty_text.text.contains("当前没有已接悬赏"), "empty bounty page shows empty title")
	_check(bounty_text.text.contains("可前往白鹿镇冒险者公会委托板接取。"), "empty bounty page shows guidance")
	_check(not bounty_count.visible, "zero accepted bounty count is hidden")

	main_button.emit_signal("pressed")
	_check(QuestSystem.log_tab == "main" and main_text.visible and not bounty_text.visible, "main tab restores main content")
	QuestSystem.close_log()
	_check(not QuestSystem.log_open and not get_tree().paused, "quest log closes and resumes the game")
	_check(not fake_player.input_locked, "closing quest log restores player input")
	bounty_button.emit_signal("pressed")
	QuestSystem.open_log()
	_check(QuestSystem.log_tab == "main", "reopening quest log resets to main tab")
	QuestSystem.close_log()
	remove_child(fake_player)
	fake_player.free()
	_check(QuestSystem.chapter_states["chapter_1"] == "active", "chapter 1 starts active")
	_check(QuestSystem.chapter_states["chapter_2"] == "locked", "chapter 2 starts locked")
	_check(QuestSystem.quest_state("C2-B01") == "locked", "guardian quests start locked")
	_check(QuestSystem.claimed_chapter_supply_id == "" and not QuestSystem.has_pending_chapter_supply(), "new game has no chapter supply reward")

	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.tutorial_attack_done = true
	Global.tutorial_skill_done = true
	Global.tutorial_weapon_skill_done = true
	Global.prologue_chest_opened = true
	Global.wave1_cleared = true
	Global.wave2_cleared = true
	Global.east_gate_cleared = true
	QuestSystem.sync_from_flags()
	QuestSystem.notify_area_entered("white_deer_town")
	_check(QuestSystem.quest_state("C1-MQ05") == "completed", "chapter 1 tasks complete in order")
	_check(QuestSystem.chapter_states["chapter_2"] == "active", "chapter 2 unlocks after chapter 1")
	_check(QuestSystem.quest_state("C2-MQ01") == "active", "guild quest activates")
	_check(QuestSystem.town_goal() == QuestSystem.TownGoal.REGISTER, "guild guidance starts with registration")
	_check(QuestSystem.adventure_completed_count() == 5, "unique chapter 1 tasks count as adventure experience")
	_check(QuestSystem.promotion_target_id() == "bronze", "chapter 1 makes bronze promotion available")
	_check(QuestSystem.promotion_progress_text().contains("已满足晋升条件"), "promotion progress explains met requirement")
	_check(not QuestSystem.promotion_progress_text().contains("5 / 2"), "promotion progress avoids inverted fraction")
	_check(QuestSystem.promote_adventure_rank(), "bronze promotion succeeds through the guild")
	_check(QuestSystem.rank_id() == "bronze", "promotion updates the adventure rank")
	_check(QuestSystem.skill_slot_capacity() == 3, "bronze rank keeps three active skill slots")
	var chapter2_log: String = QuestSystem._build_log_text()
	_check(chapter2_log.contains("第1章 · 灰杉村之章") and not chapter2_log.contains("5 / 5"), "chapter 1 completion uses dots without numeric duplication")
	_check(str(QuestSystem._chapter_progress("chapter_1").get("bar", "")) == "■ ■ ■ ■ ■", "completed chapter fills all five task squares")
	_check(chapter2_log.contains("第2章 · 三碑守护者之章") and not chapter2_log.contains("0 / 6"), "chapter 2 progress starts with six empty dots")
	_check(str(QuestSystem._chapter_progress("chapter_2").get("bar", "")) == "□ □ □ □ □ □", "chapter 2 progress has six empty task squares")
	_check(chapter2_log.contains("顺序自选") and chapter2_log.contains("誓火 0 / 3"), "chapter 2 shows guardian freedom and oath progress")
	QuestSystem.open_log()
	_check(bool(QuestSystem.chapter_expanded.get("chapter_2", false)), "new current chapter opens expanded")
	_check(not bool(QuestSystem.chapter_expanded.get("chapter_1", true)), "completed chapter opens collapsed")
	QuestSystem.close_log()
	var count_after_promotion := QuestSystem.adventure_completed_count()
	QuestSystem._complete_quest("C1-MQ01")
	_check(QuestSystem.adventure_completed_count() == count_after_promotion, "completed task ids cannot add rank progress twice")

	Global.guild_registered = true
	QuestSystem.sync_from_flags()
	for quest_id in ["C2-B01", "C2-B02", "C2-B03"]:
		_check(QuestSystem.quest_state(quest_id) == "active", "%s activates independently" % quest_id)
	var guardian_log: String = QuestSystem._build_log_text()
	_check(guardian_log.contains("白桦林的守护者（顺序自选）"), "guardian task is marked as free-order")
	_check(guardian_log.contains("流程提示：白鹿镇南门 → 白桦径 → 修复前哨木桥"), "guardian quest shows its full flow hint")

	Global.boss_defeated = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.guardian_completed_count() == 0, "boss alone does not complete guardian quest")
	Global.first_stele_lit = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.guardian_completed_count() == 1, "boss and oathstone complete one guardian")
	_check(str(QuestSystem._chapter_progress("chapter_2").get("bar", "")) == "■ ■ □ □ □ □", "chapter 2 fills exactly one square per completed task")
	_check(not QuestSystem._remaining_regions().contains("白桦林地"), "completed regions leave the tracker")
	_check(QuestSystem.adventure_completed_count() == 7, "guild and first guardian tasks reach silver threshold")
	_check(QuestSystem.promotion_target_id() == "silver", "silver promotion requires seven unique tasks")
	_check(QuestSystem.promote_adventure_rank(), "silver promotion succeeds")
	_check(QuestSystem.skill_slot_capacity() == 3, "silver rank keeps three active skill slots")

	Global.ska_defeated = true
	Global.third_stele_lit = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.guardian_completed_count() == 2, "coast guardian can be completed out of order")
	Global.roland_defeated = true
	Global.second_stele_lit = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.guardian_completed_count() == 3, "all guardian pairs count correctly")
	_check(QuestSystem.quest_state("C2-MQ02") == "active", "three-stone resonance activates")
	_check(QuestSystem.is_route_unlocked("ember"), "ember route unlocks after all oathstones")

	_check(QuestSystem.town_goal() == QuestSystem.TownGoal.REPORT, "report three oaths to Mira")
	QuestSystem.notify_area_entered("white_deer_dock")
	QuestSystem.interact_with_npc("mira")
	_check(QuestSystem.town_goal() == QuestSystem.TownGoal.SAIL, "Mira directs the player to the dock")
	_check(QuestSystem.quest_state("C2-MQ03") == "active", "route task activates after Mira report")
	_check(QuestSystem.chapter_states["chapter_2"] != "completed", "early dock visit is cleared when route unlocks")
	_check(not Global.inventory.has("radar") and not Global.hotbar.has("radar"), "Mira route grant no longer gives radar")
	QuestSystem.notify_area_entered("white_deer_dock")
	_check(QuestSystem.chapter_states["chapter_2"] == "completed", "reaching dock completes chapter 2")
	_check(QuestSystem.chapter_states["chapter_3"] == "active", "chapter 3 unlocks")
	_check(QuestSystem.current_objective_text().contains("白鹿镇码头"), "chapter 3 points to the playable dock")

	QuestSystem.notify_area_entered("ember_crown_island")
	_check(QuestSystem.quest_state("C3-MQ01") == "completed", "arriving at ember crown completes the voyage task")
	_check(QuestSystem.quest_state("C3-MQ03") == "active", "final boss task activates directly upon arriving at ember crown")
	QuestSystem.notify_final_boss_phase(2)
	_check(QuestSystem.promotion_target_id() == "gold", "thirteen tasks and three oathstones unlock gold promotion")
	_check(QuestSystem.promote_adventure_rank(), "gold promotion succeeds")
	_check(QuestSystem.skill_slot_capacity() == 3, "gold rank keeps three active skill slots")
	Global.valos_defeated = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.promotion_target_id() == "dragoncrown", "defeating Valos unlocks the special dragoncrown promotion")
	_check(QuestSystem.promote_adventure_rank(), "dragoncrown promotion succeeds")
	_check(MinimapData.objective_for("guild_interior", Vector2.ZERO).name.contains("米拉"), "Mira is marked before epilogue")
	QuestSystem.interact_with_npc("mira")
	_check(QuestSystem.town_goal() == QuestSystem.TownGoal.FREE, "epilogue ends guidance")
	_check(MinimapData.objective_for("guild_interior", Vector2.ZERO).is_empty(), "no lingering guild objective")
	_check(MinimapData.objective_for("white_deer_town", Vector2.ZERO).is_empty(), "no lingering town objective")
	_check(not QuestSystem._build_log_text().contains("返回白鹿镇与米拉交谈"), "completed log drops turn-in instructions")
	_check(QuestSystem.chapter_states["chapter_3"] == "completed", "chapter 3 reaches completed state")
	_check(QuestSystem.quest_state("C3-MQ05") == "completed", "epilogue completes after final boss")

	var saved := QuestSystem.export_state()
	QuestSystem.reset_state(false)
	QuestSystem.import_state(saved)
	_check(QuestSystem.chapter_states["chapter_3"] == "completed", "save round-trip keeps chapter state")
	_check(QuestSystem.current_objective_text() == QuestSystem.FREE_EXPLORE, "completed objective survives reload")
	_check(QuestSystem.guardian_completed_count() == 3, "save round-trip keeps guardian progress")
	_check(QuestSystem.rank_id() == "dragoncrown", "save round-trip keeps the adventure rank")
	_check(QuestSystem.adventure_completed_count() == int(saved["adventure_rank"]["completed_count"]), "save round-trip keeps unique task records")

	Global.reset_state()
	QuestSystem.reset_state(false)
	var legacy_save := {
		"chapters": {"chapter_1": "completed", "chapter_2": "locked", "chapter_3": "locked"},
		"quests": {"C1-MQ01": "completed"},
		"chapter_2": {"bosses": {}, "oathstones": {}},
		"rank_awarded": 0,
	}
	QuestSystem.import_state(legacy_save)
	_check(QuestSystem.rank_id() == "bronze", "legacy save without task records migrates to bronze")
	_check(QuestSystem.has_adventure_task("C1-MQ01"), "legacy completed main quest is restored to the task id set")
	_check(QuestSystem.claimed_chapter_supply_id == "chapter_1", "legacy save treats highest completed chapter as claimed")
	_check(not QuestSystem.has_pending_chapter_supply(), "legacy save does not grant historical chapter supply")
	_check_chapter_supply_rules()

	if failures.is_empty():
		print("QUEST_SYSTEM_SMOKE_OK")
	else:
		for failure in failures:
			push_error("QUEST_SYSTEM_SMOKE_FAIL: " + failure)
		print("QUEST_SYSTEM_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _check_chapter_supply_rules() -> void:
	Global.reset_state()
	QuestSystem.reset_state(false)
	Global.inventory["potion"] = 0
	Global.inventory["mana_potion"] = 0
	QuestSystem._complete_chapter("chapter_1")
	_check(QuestSystem.pending_chapter_supply_id() == "chapter_1", "chapter 1 completion creates pending supply")
	_check(QuestSystem.pending_chapter_supply_number() == 1, "pending supply reports chapter 1")
	var claimed := QuestSystem.claim_chapter_supply()
	_check(bool(claimed.get("ok", false)) and int(claimed.get("number", 0)) == 1, "chapter 1 supply claims once")
	_check(int(Global.inventory["potion"]) == 2 and int(Global.inventory["mana_potion"]) == 2, "chapter supply grants two red and two blue potions")
	_check(QuestSystem.claimed_chapter_supply_id == "chapter_1" and not QuestSystem.has_pending_chapter_supply(), "claimed chapter is recorded")
	_check(not bool(QuestSystem.claim_chapter_supply().get("ok", true)), "claimed chapter cannot be claimed again")
	_check(int(Global.inventory["potion"]) == 2 and int(Global.inventory["mana_potion"]) == 2, "duplicate claim does not add potions")

	Global.reset_state()
	QuestSystem.reset_state(false)
	QuestSystem._complete_chapter("chapter_1")
	QuestSystem._complete_chapter("chapter_2")
	_check(QuestSystem.pending_chapter_supply_id() == "chapter_2", "unclaimed chapter 1 is replaced by chapter 2")
	var overwritten := QuestSystem.claim_chapter_supply()
	_check(int(overwritten.get("number", 0)) == 2, "overwritten reward uses newest chapter")
	_check(int(Global.inventory["potion"]) == 2 and int(Global.inventory["mana_potion"]) == 2, "overwritten reward does not stack")

	Global.reset_state()
	QuestSystem.reset_state(false)
	QuestSystem._complete_chapter("chapter_1")
	QuestSystem._complete_chapter("chapter_2")
	QuestSystem._complete_chapter("chapter_3")
	_check(QuestSystem.pending_chapter_supply_id() == "chapter_3", "unclaimed chapter 2 is replaced by chapter 3")
	var exported := QuestSystem.export_state()
	_check(str(exported.get("claimed_chapter_supply_id", "missing")) == "", "unclaimed supply exports empty claimed id")
	QuestSystem.import_state(exported)
	_check(QuestSystem.pending_chapter_supply_id() == "chapter_3", "unclaimed supply survives export and import")
	QuestSystem.claim_chapter_supply()
	exported = QuestSystem.export_state()
	_check(str(exported.get("claimed_chapter_supply_id", "")) == "chapter_3", "claimed supply exports chapter id")
	QuestSystem.reset_state(false)
	QuestSystem.import_state(exported)
	_check(QuestSystem.claimed_chapter_supply_id == "chapter_3" and not QuestSystem.has_pending_chapter_supply(), "claimed supply survives export and import")

	Global.reset_state()
	QuestSystem.reset_state(false)
	QuestSystem.import_state({
		"chapters": {"chapter_1": "completed", "chapter_2": "locked", "chapter_3": "locked"},
		"quests": {},
		"chapter_2": {"bosses": {}, "oathstones": {}},
		"claimed_chapter_supply_id": "",
	})
	_check(QuestSystem.claimed_chapter_supply_id == "" and QuestSystem.pending_chapter_supply_id() == "chapter_1", "explicit empty claimed id remains claimable")

	Global.reset_state()
	QuestSystem.reset_state(false)
	QuestSystem.import_state({
		"chapters": {"chapter_1": "completed", "chapter_2": "completed", "chapter_3": "active"},
		"quests": {},
		"chapter_2": {"bosses": {}, "oathstones": {}},
	})
	_check(QuestSystem.claimed_chapter_supply_id == "chapter_2", "missing legacy claimed id migrates to highest completed chapter")
	_check(not QuestSystem.has_pending_chapter_supply(), "legacy completed chapters grant no backlog supply")

	Global.reset_state()
	QuestSystem.reset_state(false)
	QuestSystem.import_state({
		"chapters": {"chapter_1": "active", "chapter_2": "locked", "chapter_3": "locked"},
		"quests": {},
		"chapter_2": {"bosses": {}, "oathstones": {}},
	})
	_check(QuestSystem.claimed_chapter_supply_id == "" and not QuestSystem.has_pending_chapter_supply(), "legacy save with no completed chapter has no supply")
