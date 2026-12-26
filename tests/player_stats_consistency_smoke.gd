extends SceneTree

# 全局玩家数值一致性冒烟测试：
# 1. 所有可游玩地图使用同一份存档数据进入时，玩家行走/奔跑速度、生命、防御、
#    攻击、武器、职业属性、技能槽、武器技能、法力/护甲与冲刺数值完全一致。
# 2. 白桦林地与烬冠岛也必须与其他地图一致（基础速度 156、疾跑 312）。
# 3. 重进地图（setup_profession(..., false)）保留已装备武器与武器技能。
# 4. 位移技能结束后 dash_speed / dash_duration / dash_damage 恢复基础值。

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://player_stats_consistency_smoke_backup.json"
const PLAYER_SCENE := "res://scenes/player/player.tscn"

const MAPS := [
	{"key": "grayfir", "scene": "res://scenes/level/game.tscn", "pos": Vector2(168, 330)},
	{"key": "route_101", "scene": "res://scenes/maps/route_101_overworld.tscn", "pos": Vector2(480, 380)},
	{"key": "sacred_valley", "scene": "res://scenes/maps/sacred_valley_overworld.tscn", "pos": Vector2(470, 500)},
	{"key": "route_110", "scene": "res://scenes/maps/route_110_overworld.tscn", "pos": Vector2(76, 300)},
	{"key": "white_deer", "scene": "res://scenes/maps/white_deer_town_overworld.tscn", "pos": Vector2(86, 300)},
	{"key": "route_120", "scene": "res://scenes/maps/route_120_overworld.tscn", "pos": Vector2(470, 130)},
	{"key": "birch", "scene": "res://scenes/maps/birch_woodland_overworld.tscn", "pos": Vector2(88, -80)},
	{"key": "route_130", "scene": "res://scenes/maps/route_130_overworld.tscn", "pos": Vector2(470, 490)},
	{"key": "abbey", "scene": "res://scenes/maps/oathbreak_abbey_overworld.tscn", "pos": Vector2(888, 1270)},
	{"key": "route_140", "scene": "res://scenes/maps/route_140_overworld.tscn", "pos": Vector2(76, 290)},
	{"key": "coast", "scene": "res://scenes/maps/red_ash_coast_overworld.tscn", "pos": Vector2(240, 1500)},
	{"key": "final_island", "scene": "res://scenes/coast/final_island.tscn", "pos": Vector2(520, 1410)},
	{"key": "ember_overworld", "scene": "res://scenes/maps/ember_crown_island_overworld.tscn", "pos": Vector2(88, -80)},
]

const EXPECTED := {
	"speed": 156.0,
	"max_health": 9,
	"health": 9,
	"defense": 5,
	"attack_upgrades": 3,
	"armor_tier": 2,
	"base_armor_equipped": true,
	"weapon_damage": 9,
	"weapon_base_damage": 7,
	"weapon_name": "风弦猎弓",
	"equipped_weapon_item": "windstring_bow",
	"weapon_skill_id": "weapon_bow_gale",
	"weapon_skill_name": "弓·风矢",
	"has_weapon_skill": true,
	"skill_name": "战术翻滚",
	"skill_cooldown": 4.5,
	"skill_slots": ["ranger_evasive_roll", "ranger_triple_shot", ""],
	"weapon_damage_runtime": 9,
	"max_mana": 90.0,
	"cast_pause": 0.6,
	"armor_max": 4.0,
	"armor": 4.0,
	"armor_regen_rate": 1.0,
	"armor_regen_delay": 5.0,
	"dash_speed": 390.0,
	"dash_duration": 0.16,
	"dash_damage": 6,
	"dash_cooldown": 5.0,
	"dash_hit_radius": 16.0,
	"invulnerable_time": 0.5,
	"potion_cooldown_time": 3.0,
	"health_potion_restore": 5.0,
	"mana_potion_restore": 5.0,
	"consumable_hold_time": 0.5,
	"pickup_radius": 40.0,
}

const CANONICAL_WALK_SPEED := 156.0
const CANONICAL_RUN_SPEED := 312.0
const CANONICAL_DASH_SPEED := 390.0
const CANONICAL_DASH_DURATION := 0.16
const CANONICAL_DASH_DAMAGE := 6

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(240.0).timeout.connect(func() -> void:
		_finish("timeout after 240s")
	)
	for entry in MAPS:
		await _check_map(entry)
	await _check_sea_route_boat()
	await _check_weapon_and_dash_preservation()
	_finish()


func _finish(reason: String = "") -> void:
	if finished:
		return
	finished = true
	if not reason.is_empty():
		failures.append(reason)
	Input.action_release("right")
	Input.action_release("run")
	paused = false
	_restore_save()
	if failures.is_empty():
		print("PLAYER_STATS_CONSISTENCY_SMOKE_OK")
	else:
		for failure in failures:
			push_error("PLAYER_STATS_FAIL: " + failure)
		print("PLAYER_STATS_CONSISTENCY_SMOKE_FAILED count=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))
	if source != null:
		source.close()
	if target != null:
		target.close()


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		if source != null:
			source.close()
		if target != null:
			target.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	elif not had_save and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _prepare_profile(pos: Vector2) -> void:
	var g := root.get_node_or_null("Global")
	if g == null:
		return
	g.reset_state()
	g.prologue_intro_seen = true
	g.white_deer_intro_seen = true
	g.coast_intro_seen = true
	g.birch_intro_seen = true
	g.sea_route_intro_seen = true
	g.sacred_valley_intro_seen = true
	g.gareth_talked = true
	g.prologue_completed = true
	g.prologue_travel = false
	g.prologue_scene_spawn = ""
	g.town_return_pending = false
	g.tutorial_attack_done = true
	g.tutorial_skill_done = true
	g.tutorial_weapon_skill_done = true
	g.prologue_chest_opened = true
	g.profession_skill_unlocked = true
	g.guild_registered = true
	g.profession = "ranger"
	g.set_profession("ranger", true)
	g.learn_skill("ranger_evasive_roll", true)
	g.learn_skill("ranger_triple_shot", true)
	root.get_node("SaveGame").pending_player_data = {
		"position": [pos.x, pos.y],
		"health": 9,
		"max_health": 9,
		"has_axe": true,
		"has_sword": false,
		"current_weapon": "axe",
		"equipped_weapon_item": "windstring_bow",
		"attack_upgrades": 3,
		"defense": 5,
		"defense_upgrades": 2,
		"armor_tier": 2,
		"has_camp_key": true,
		"camp_key_granted": true,
		"profession": "ranger",
		"base_armor_equipped": true,
		"selected_quick_slot": 0,
	}
	paused = false


func _check_map(entry: Dictionary) -> void:
	var key := str(entry["key"])
	var path := str(entry["scene"])
	_prepare_profile(entry["pos"] as Vector2)
	var err := change_scene_to_file(path)
	_check(err == OK, "%s: scene can load" % key)
	if err != OK:
		return
	var loaded := false
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			loaded = true
			break
	_check(loaded, "%s: scene loaded" % key)
	if not loaded:
		return
	var player := get_first_node_in_group("Player") as CharacterBody2D
	_check(player != null, "%s: player exists" % key)
	if player == null:
		return
	# 防止加载等待期间被场景怪物摸到影响生命值快照。
	player.set("invulnerable_timer", 999.0)
	for i in 4:
		await physics_frame
	await _dismiss_dialogs()
	await process_frame
	_check(not paused, "%s: scene unpaused after dialogs" % key)

	var snap := _snapshot(player)
	for stat_key in EXPECTED.keys():
		var expected = EXPECTED[stat_key]
		var actual = snap.get(stat_key)
		if expected is float:
			_check(absf(float(actual) - float(expected)) < 0.001, "%s: %s = %s (got %s)" % [key, stat_key, str(expected), str(actual)])
		elif expected is Array:
			_check(str(actual) == str(expected), "%s: %s = %s (got %s)" % [key, stat_key, str(expected), str(actual)])
		else:
			_check(actual == expected, "%s: %s = %s (got %s)" % [key, stat_key, str(expected), str(actual)])

	# 暂停地图脚本与怪物，仅让玩家自身继续物理帧，测真实行走/奔跑速度。
	player.set_process_mode(Node.PROCESS_MODE_ALWAYS)
	paused = true
	player.call("set_input_locked", false)
	player.set("dead", false)
	player.set("velocity", Vector2.ZERO)
	player.set("knockback_timer", 0.0)
	var original_layer := int(player.get("collision_layer"))
	var original_mask := int(player.get("collision_mask"))
	player.set("collision_layer", 0)
	player.set("collision_mask", 0)
	await physics_frame

	Input.action_press("right")
	await physics_frame
	await physics_frame
	var walk_velocity := float(player.velocity.x)
	var walk_start := player.global_position.x
	for i in 3:
		await physics_frame
	var walk_distance := player.global_position.x - walk_start

	Input.action_press("run")
	await physics_frame
	await physics_frame
	var run_velocity := float(player.velocity.x)
	var run_start := player.global_position.x
	for i in 3:
		await physics_frame
	var run_distance := player.global_position.x - run_start
	Input.action_release("run")
	Input.action_release("right")
	await physics_frame

	_check(absf(walk_velocity - CANONICAL_WALK_SPEED) < 0.01, "%s: walk velocity = %.0f (got %.2f)" % [key, CANONICAL_WALK_SPEED, walk_velocity])
	_check(absf(run_velocity - CANONICAL_RUN_SPEED) < 0.01, "%s: run velocity = %.0f (got %.2f)" % [key, CANONICAL_RUN_SPEED, run_velocity])
	_check(walk_distance > 1.0, "%s: walk actually moves (dx=%.2f)" % [key, walk_distance])
	_check(run_distance > walk_distance * 1.5, "%s: run is clearly faster than walk (walk=%.2f run=%.2f)" % [key, walk_distance, run_distance])

	player.set("collision_layer", original_layer)
	player.set("collision_mask", original_mask)
	player.set("velocity", Vector2.ZERO)
	player.set_process_mode(Node.PROCESS_MODE_INHERIT)
	paused = false


func _snapshot(player: CharacterBody2D) -> Dictionary:
	var runtime: Node = player.get_node_or_null("SkillRuntime")
	if runtime == null:
		return {}
	var slots: Array = []
	for i in 3:
		slots.append(str(runtime.call("get_slot_skill", i)))
	return {
		"speed": float(player.get("speed")),
		"max_health": int(player.get("max_health")),
		"health": int(player.get("health")),
		"defense": int(player.get("defense")),
		"attack_upgrades": int(player.get("attack_upgrades")),
		"armor_tier": int(player.get("armor_tier")),
		"base_armor_equipped": bool(player.get("base_armor_equipped")),
		"weapon_damage": int(player.call("get_weapon_damage")),
		"weapon_base_damage": int(player.call("get_weapon_base_damage")),
		"weapon_name": str(player.call("get_weapon_name")),
		"equipped_weapon_item": str(player.call("get_equipped_weapon_item")),
		"weapon_skill_id": str(runtime.call("get_weapon_skill_id")),
		"weapon_skill_name": str(player.call("get_weapon_skill_name")),
		"has_weapon_skill": bool(player.call("has_weapon_skill")),
		"skill_name": str(player.call("get_skill_name")),
		"skill_cooldown": float(player.call("get_skill_cooldown")),
		"skill_slots": slots,
		"weapon_damage_runtime": int(runtime.call("_weapon_damage")),
		"max_mana": float(runtime.get("max_mana")),
		"cast_pause": float(runtime.get("cast_pause")),
		"armor_max": float(runtime.get("base_armor_max")),
		"armor": float(runtime.get("base_armor")),
		"armor_regen_rate": float(runtime.get("armor_regen_rate")),
		"armor_regen_delay": float(runtime.get("armor_regen_delay")),
		"dash_speed": float(player.get("dash_speed")),
		"dash_duration": float(player.get("dash_duration")),
		"dash_damage": int(player.get("dash_damage")),
		"dash_cooldown": float(player.get("dash_cooldown")),
		"dash_hit_radius": float(player.get("dash_hit_radius")),
		"invulnerable_time": float(player.get("invulnerable_time")),
		"potion_cooldown_time": float(player.get("potion_cooldown_time")),
		"health_potion_restore": float(player.get("health_potion_restore")),
		"mana_potion_restore": float(player.get("mana_potion_restore")),
		"consumable_hold_time": float(player.get("consumable_hold_time")),
		"pickup_radius": float(player.get("pickup_radius")),
	}


func _check_sea_route_boat() -> void:
	# 外海是坐船场景：其余玩家数值一致，速度按船只 230 且不吃奔跑倍率（有意例外）。
	var path := "res://scenes/coast/sea_route.tscn"
	_prepare_profile(Vector2(300, 1500))
	var err := change_scene_to_file(path)
	_check(err == OK, "sea_route: scene can load")
	if err != OK:
		return
	var loaded := false
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			loaded = true
			break
	_check(loaded, "sea_route: scene loaded")
	if not loaded:
		return
	var player := get_first_node_in_group("Player") as CharacterBody2D
	_check(player != null, "sea_route: player exists")
	if player == null:
		return
	player.set("invulnerable_timer", 999.0)
	for i in 4:
		await physics_frame
	await _dismiss_dialogs()
	await process_frame
	_check(not paused, "sea_route: scene unpaused after dialogs")
	_check(bool(player.get("sailing_mode")), "sea_route: sailing mode enabled")
	var snap := _snapshot(player)
	for stat_key in EXPECTED.keys():
		if stat_key == "speed":
			continue
		var expected = EXPECTED[stat_key]
		var actual = snap.get(stat_key)
		if expected is float:
			_check(absf(float(actual) - float(expected)) < 0.001, "sea_route: %s = %s (got %s)" % [stat_key, str(expected), str(actual)])
		elif expected is Array:
			_check(str(actual) == str(expected), "sea_route: %s matches land maps (got %s)" % [stat_key, str(actual)])
		else:
			_check(actual == expected, "sea_route: %s = %s (got %s)" % [stat_key, str(expected), str(actual)])
	_check(absf(float(player.get("speed")) - 230.0) < 0.01, "sea_route: boat speed = 230 (got %s)" % str(player.get("speed")))

	player.set_process_mode(Node.PROCESS_MODE_ALWAYS)
	paused = true
	player.call("set_input_locked", false)
	player.set("dead", false)
	player.set("velocity", Vector2.ZERO)
	var original_layer := int(player.get("collision_layer"))
	var original_mask := int(player.get("collision_mask"))
	player.set("collision_layer", 0)
	player.set("collision_mask", 0)
	await physics_frame
	Input.action_press("right")
	await physics_frame
	await physics_frame
	var sail_velocity := float(player.velocity.x)
	Input.action_press("run")
	await physics_frame
	await physics_frame
	var sail_run_velocity := float(player.velocity.x)
	Input.action_release("run")
	Input.action_release("right")
	await physics_frame
	_check(absf(sail_velocity - 230.0) < 0.01, "sea_route: boat sail velocity = 230 (got %.2f)" % sail_velocity)
	_check(absf(sail_run_velocity - 230.0) < 0.01, "sea_route: run key does not boost boat (got %.2f)" % sail_run_velocity)
	player.set("collision_layer", original_layer)
	player.set("collision_mask", original_mask)
	player.set("velocity", Vector2.ZERO)
	player.set_process_mode(Node.PROCESS_MODE_INHERIT)
	paused = false


func _check_weapon_and_dash_preservation() -> void:
	_prepare_profile(Vector2.ZERO)
	var err := change_scene_to_file(PLAYER_SCENE)
	_check(err == OK, "standalone player scene can load")
	if err != OK:
		return
	var loaded := false
	for i in 120:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == PLAYER_SCENE:
			loaded = true
			break
	if not loaded:
		failures.append("standalone player scene loaded")
		return
	await physics_frame
	var player := current_scene as CharacterBody2D
	if player == null:
		player = get_first_node_in_group("Player") as CharacterBody2D
	if player == null:
		failures.append("standalone player node exists")
		return
	var runtime: Node = player.get_node("SkillRuntime")

	# 场景重入保留已装备的高阶武器与武器技能；主动重选职业仍回到初始武器。
	var weapon_cases := [
		{"profession": "warrior", "starter": "warrior_weapon", "weapon": "oathforged_sword", "skill": "weapon_sword_focus"},
		{"profession": "ranger", "starter": "ranger_weapon", "weapon": "windstring_bow", "skill": "weapon_bow_gale"},
		{"profession": "mage", "starter": "mage_weapon", "weapon": "ember_arch_staff", "skill": "weapon_staff_ember"},
	]
	for entry in weapon_cases:
		var profession := str(entry["profession"])
		root.get_node("Global").reset_state()
		player.set("dead", false)
		player.set("input_locked", false)
		player.set("sailing_mode", false)
		player.call("setup_profession", profession, true)
		_check(str(player.get("equipped_weapon_item")) == str(entry["starter"]), "%s: profession select equips starter weapon" % profession)
		player.set("equipped_weapon_item", str(entry["weapon"]))
		var max_health_before := int(player.get("max_health"))
		var defense_before := int(player.get("defense"))
		player.call("setup_profession", profession, false)
		_check(str(player.get("equipped_weapon_item")) == str(entry["weapon"]), "%s: scene re-entry preserves equipped weapon" % profession)
		_check(str(runtime.call("get_weapon_skill_id")) == str(entry["skill"]), "%s: scene re-entry preserves weapon skill" % profession)
		_check(int(player.get("max_health")) == max_health_before and int(player.get("defense")) == defense_before, "%s: scene re-entry preserves vitals" % profession)
		player.call("setup_profession", profession, true)
		_check(str(player.get("equipped_weapon_item")) == str(entry["starter"]), "%s: profession reselect restores starter weapon" % profession)

	# 闪现等位移技能结束后，Z 基础冲刺数值恢复，不继承技能位移速度。
	root.get_node("Global").reset_state()
	var g := root.get_node("Global")
	g.profession = "mage"
	g.profession_skill_unlocked = true
	player.set("dead", false)
	player.set("input_locked", false)
	player.set("sailing_mode", false)
	player.set("dash_timer", 0.0)
	player.set("dash_cd_timer", 0.0)
	player.call("setup_profession", "mage", true)
	runtime.set("mana", runtime.get("max_mana"))
	runtime.set("cast_pause_remaining", 0.0)
	runtime.call("_move_player", Vector2.RIGHT, 118.0, 0.1)
	_check(absf(float(player.get("dash_speed")) - 1180.0) < 0.01, "blink dash uses its own speed while active")
	await create_timer(0.25).timeout
	_check(absf(float(player.get("dash_speed")) - CANONICAL_DASH_SPEED) < 0.01, "dash speed restored after blink")
	_check(absf(float(player.get("dash_duration")) - CANONICAL_DASH_DURATION) < 0.01, "dash duration restored after blink")
	_check(int(player.get("dash_damage")) == CANONICAL_DASH_DAMAGE, "dash damage restored after blink")
	_check(int(player.get("collision_layer")) == 2 and int(player.get("collision_mask")) == 5, "blink restores collisions")

	player.set("dash_timer", 0.0)
	player.set("dash_cd_timer", 0.0)
	player.set("attack_cooldown", 0.0)
	player.call("_trigger_skill")
	_check(absf(float(player.get("dash_speed")) - CANONICAL_DASH_SPEED) < 0.01, "mage Z dash uses base speed after blink")
	_check(absf(float(player.get("dash_duration")) - 0.13) < 0.01, "mage Z dash keeps its own duration")
	await create_timer(0.25).timeout
	_check(absf(float(player.get("dash_duration")) - CANONICAL_DASH_DURATION) < 0.01, "dash duration restored after Z dash")


func _dismiss_dialogs() -> void:
	for i in 30:
		var hud := get_first_node_in_group("HUD")
		if hud == null:
			return
		if not bool(hud.get("dialog_active")):
			return
		if hud.has_method("close_dialog"):
			hud.call("close_dialog")
		else:
			hud.call("_advance_dialog")
		await process_frame
		await process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		print("FAIL: ", label)
