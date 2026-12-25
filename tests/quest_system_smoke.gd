extends Node

var failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	Global.reset_state()
	QuestSystem.reset_state(false)
	QuestSystem.open_log()
	_check(QuestSystem.log_open and get_tree().paused, "quest log opens and pauses the game")
	QuestSystem.close_log()
	_check(not QuestSystem.log_open and not get_tree().paused, "quest log closes and resumes the game")
	_check(QuestSystem.chapter_states["chapter_1"] == "active", "chapter 1 starts active")
	_check(QuestSystem.chapter_states["chapter_2"] == "locked", "chapter 2 starts locked")
	_check(QuestSystem.quest_state("C2-B01") == "locked", "guardian quests start locked")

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
	_check(QuestSystem.promote_adventure_rank(), "bronze promotion succeeds through the guild")
	_check(QuestSystem.rank_id() == "bronze", "promotion updates the adventure rank")
	_check(QuestSystem.skill_slot_capacity() == 2, "bronze rank keeps two active skill slots")
	var count_after_promotion := QuestSystem.adventure_completed_count()
	QuestSystem._complete_quest("C1-MQ01")
	_check(QuestSystem.adventure_completed_count() == count_after_promotion, "completed task ids cannot add rank progress twice")

	Global.guild_registered = true
	QuestSystem.sync_from_flags()
	for quest_id in ["C2-B01", "C2-B02", "C2-B03"]:
		_check(QuestSystem.quest_state(quest_id) == "active", "%s activates independently" % quest_id)

	Global.boss_defeated = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.guardian_completed_count() == 0, "boss alone does not complete guardian quest")
	Global.first_stele_lit = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.guardian_completed_count() == 1, "boss and oathstone complete one guardian")
	_check(not QuestSystem._remaining_regions().contains("白桦林地"), "completed regions leave the tracker")
	_check(QuestSystem.adventure_completed_count() == 7, "guild and first guardian tasks reach silver threshold")
	_check(QuestSystem.promotion_target_id() == "silver", "silver promotion requires seven unique tasks")
	_check(QuestSystem.promote_adventure_rank(), "silver promotion succeeds")
	_check(QuestSystem.skill_slot_capacity() == 3, "silver rank unlocks the third active skill slot")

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
	QuestSystem.interact_with_npc("mira")
	_check(QuestSystem.town_goal() == QuestSystem.TownGoal.SAIL, "Mira directs the player to the dock")
	_check(QuestSystem.quest_state("C2-MQ03") == "active", "route task activates after Mira report")
	QuestSystem.notify_area_entered("white_deer_dock")
	_check(QuestSystem.chapter_states["chapter_2"] == "completed", "reaching dock completes chapter 2")
	_check(QuestSystem.chapter_states["chapter_3"] == "active", "chapter 3 unlocks")
	_check(QuestSystem.current_objective_text().contains("白鹿镇码头"), "chapter 3 points to the playable dock")

	QuestSystem.notify_area_entered("ember_crown_island")
	QuestSystem.notify_area_entered("dragon_nest")
	QuestSystem.notify_final_boss_phase(2)
	_check(QuestSystem.promotion_target_id() == "gold", "thirteen tasks and three oathstones unlock gold promotion")
	_check(QuestSystem.promote_adventure_rank(), "gold promotion succeeds")
	_check(QuestSystem.skill_slot_capacity() == 4, "gold rank unlocks the fourth active skill slot")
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
