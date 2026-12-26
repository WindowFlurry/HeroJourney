extends SceneTree

# 冒险者公会流程冒烟测试：
# 1. 白鹿镇门口按 F 进入公会，公会门口按 F 回到白鹿镇。
# 2. 两个场景都使用 HOMELAND 背景音乐，切换时不重播。
# 3. 公会寄存补给角可领取章节补给。

const TOWN := "res://scenes/maps/white_deer_town_overworld.tscn"
const GUILD := "res://scenes/town/guild_interior.tscn"
const MUSIC_PATH := "res://audio/music/main/homeland_main.mp3"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://guild_flow_smoke_save_backup.json"

var failures: Array[String] = []
var had_save := false
var finished := false
var global
var music
var quests


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(30.0).timeout.connect(func() -> void:
		_finish("timeout after 30s")
	)
	global = root.get_node_or_null("Global")
	music = root.get_node_or_null("Music")
	quests = root.get_node_or_null("QuestSystem")
	if global == null or music == null or quests == null:
		_finish("autoloads missing (Global=%s Music=%s QuestSystem=%s)" % [global != null, music != null, quests != null])
		return
	global.white_deer_intro_seen = true
	global.prologue_completed = true
	global.prologue_travel = false
	global.prologue_scene_spawn = ""

	var err := change_scene_to_file(TOWN)
	if err != OK:
		_finish("cannot load town: %s" % error_string(err))
		return
	await _wait_scene(TOWN)
	await _dismiss_dialogs()
	if failures.size() > 0:
		_finish()
		return

	var player := _player()
	_check(player != null, "player missing in town")
	if player == null:
		_finish()
		return

	# --- 进入公会：走进门洞，提示出现，按 F 才传送 ---
	player.global_position = Vector2(720, 163)
	for i in 10:
		await physics_frame
	await process_frame
	_check(bool(current_scene.get("_guild_player_inside")), "guild door area not detected")
	var hud := get_first_node_in_group("HUD")
	var label: Label = null
	if hud != null:
		label = hud.get("interaction_label") as Label
	_check(label != null and label.visible and label.text.contains("进入冒险者公会"), "entry prompt missing")

	var music_before: Dictionary = music.debug_state()
	_check(str(music_before.get("stream_path", "")) == MUSIC_PATH, "town music is not homeland_main")
	var pos_before := float(music_before.get("position", 0.0))

	await _press_interact()
	await create_timer(0.7).timeout
	_check(current_scene != null and current_scene.scene_file_path == GUILD, "F did not enter guild")
	await _dismiss_dialogs()
	if failures.size() > 0:
		_finish()
		return

	var music_guild: Dictionary = music.debug_state()
	_check(str(music_guild.get("stream_path", "")) == MUSIC_PATH, "guild music is not homeland_main")
	_check(bool(music_guild.get("playing", false)), "guild music is not playing")
	var pos_guild := float(music_guild.get("position", 0.0))
	# 同一首曲子在换场景时应继续播放，而不是从 0 重来。
	_check(pos_guild >= pos_before - 1.0, "music restarted instead of continuing (%.2f -> %.2f)" % [pos_before, pos_guild])

	# --- 门口空气墙：一直向下走也不能离开可见房间 ---
	player = _player()
	_check(player != null, "player missing in guild")
	if player == null:
		_finish()
		return
	var board_label := current_scene.find_child("Label_委托板_01", true, false) as Label
	_check(board_label != null and board_label.text == "委托板", "guild bounty board has visible label")

	# --- 公会补给角：领取已完成章节奖励 ---
	quests.chapter_states["chapter_1"] = "completed"
	quests.claimed_chapter_supply_id = ""
	global.inventory["potion"] = 0
	global.inventory["mana_potion"] = 0
	player.global_position = Vector2(440, 212)
	for i in 10:
		await physics_frame
	await process_frame
	hud = get_first_node_in_group("HUD")
	label = null
	if hud != null:
		label = hud.get("interaction_label") as Label
	_check(label != null and label.visible and label.text.contains("领取第1章补给"), "chapter supply prompt missing")
	await _press_interact()
	await create_timer(0.2).timeout
	_check(int(global.inventory.get("potion", 0)) == 2 and int(global.inventory.get("mana_potion", 0)) == 2, "guild supply corner grants chapter potions")
	_check(not bool(quests.call("has_pending_chapter_supply")), "guild supply claim records chapter reward")

	player.global_position = Vector2(240, 198)
	Input.action_press("down")
	await create_timer(1.2).timeout
	Input.action_release("down")
	await physics_frame
	_check(player.global_position.y <= 252.0, "player walked below the visible guild room (y=%.1f)" % player.global_position.y)
	_check(bool(current_scene.get("_player_at_exit")), "door area not reachable before the air wall")

	# --- 离开公会：走进出口区域，提示出现，按 F 回到白鹿镇 ---
	player.global_position = Vector2(240, 230)
	for i in 10:
		await physics_frame
	await process_frame
	_check(bool(current_scene.get("_player_at_exit")), "guild exit area not detected")
	hud = get_first_node_in_group("HUD")
	label = null
	if hud != null:
		label = hud.get("interaction_label") as Label
	_check(label != null and label.visible and label.text.contains("离开公会"), "exit prompt missing")

	await _press_interact()
	await create_timer(0.7).timeout
	_check(current_scene != null and current_scene.scene_file_path == TOWN, "F did not exit guild")
	await _dismiss_dialogs()
	if failures.size() > 0:
		_finish()
		return

	_finish()


func _wait_scene(path: String) -> void:
	for i in 120:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await physics_frame
			return
	_check(false, "scene did not load: " + path)


func _dismiss_dialogs() -> void:
	await create_timer(0.3).timeout
	var hud := get_first_node_in_group("HUD")
	if hud == null:
		return
	for i in 12:
		if not bool(hud.get("dialog_active")):
			return
		hud.call("close_dialog")
		await process_frame
		await process_frame


func _player() -> Node:
	return get_first_node_in_group("Player")


func _press_interact() -> void:
	Input.action_press("interact")
	await process_frame
	await process_frame
	Input.action_release("interact")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func _finish(extra: String = "") -> void:
	if finished:
		return
	finished = true
	if not extra.is_empty():
		failures.append(extra)
	if failures.is_empty():
		print("GUILD_FLOW_SMOKE_OK")
	else:
		for failure in failures:
			push_error("GUILD_FLOW_SMOKE_FAIL: " + failure)
		print("GUILD_FLOW_SMOKE_FAILED count=%d" % failures.size())
	_restore_save()
	quit(0 if failures.is_empty() else 1)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
