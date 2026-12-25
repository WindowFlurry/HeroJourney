extends Node

# 任务日志界面截图：主线页 / 悬赏页，复用现有 QuestSystem 状态。
const OUT_MAIN := "res://docs/visual/captures/quest_ui_main.png"
const OUT_BOUNTY := "res://docs/visual/captures/quest_ui_bounty.png"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	Global.reset_state()
	QuestSystem.reset_state(false)
	Global.guild_registered = true
	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.east_gate_cleared = true
	QuestSystem._initialize_adventure_rank("gold")
	BountySystem.reset_state(false)
	BountySystem.ensure_slots()

	Global.wave1_cleared = true
	Global.wave2_cleared = true
	Global.prologue_chest_opened = true
	QuestSystem.sync_from_flags()
	QuestSystem.notify_area_entered("white_deer_town")
	QuestSystem.sync_from_flags()
	Global.boss_defeated = true
	Global.first_stele_lit = true
	QuestSystem.sync_from_flags()

	QuestSystem._hide_stamp_label()
	QuestSystem.log_open = true
	QuestSystem._sync_chapter_dropdown_default(true)
	QuestSystem._refresh_ui()
	QuestSystem._switch_log_tab("main")
	QuestSystem._ui_root.visible = true

	await get_tree().create_timer(0.35).timeout
	_save(OUT_MAIN)

	QuestSystem._switch_log_tab("bounty")
	await get_tree().create_timer(0.25).timeout
	_save(OUT_BOUNTY)

	QuestSystem._ui_root.visible = false
	QuestSystem.log_open = false
	print("QUEST_LOG_CAPTURE_OK")
	get_tree().quit()


func _save(path: String) -> void:
	var texture := get_viewport().get_texture()
	if texture == null:
		push_error("QUEST_LOG_CAPTURE_FAIL null texture " + path)
		return
	var image := texture.get_image()
	var absolute := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var result := image.save_png(absolute)
	if result != OK:
		push_error("QUEST_LOG_CAPTURE_FAIL %s %d" % [path, result])
	else:
		print("QUEST_LOG_CAPTURE_SAVED ", path)
