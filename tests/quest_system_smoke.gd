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

	QuestSystem.chapter2_reported = true
	QuestSystem.sync_from_flags()
	_check(QuestSystem.quest_state("C2-MQ03") == "active", "route task activates after Mira report")
	QuestSystem.notify_area_entered("red_ash_dock")
	_check(QuestSystem.chapter_states["chapter_2"] == "completed", "reaching dock completes chapter 2")
	_check(QuestSystem.chapter_states["chapter_3"] == "active", "chapter 3 unlocks")

	QuestSystem.notify_area_entered("ember_crown_island")
	QuestSystem.notify_area_entered("dragon_nest")
	QuestSystem.notify_final_boss_phase(2)
	Global.valos_defeated = true
	QuestSystem.sync_from_flags()
	QuestSystem.complete_ending()
	_check(QuestSystem.chapter_states["chapter_3"] == "completed", "chapter 3 reaches completed state")
	_check(QuestSystem.quest_state("C3-MQ05") == "completed", "epilogue completes after final boss")

	var saved := QuestSystem.export_state()
	QuestSystem.reset_state(false)
	QuestSystem.import_state(saved)
	_check(QuestSystem.chapter_states["chapter_3"] == "completed", "save round-trip keeps chapter state")
	_check(QuestSystem.guardian_completed_count() == 3, "save round-trip keeps guardian progress")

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
