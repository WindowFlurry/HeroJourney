extends Node

# 多存档：最多 3 个槽位，槽位 1 兼容旧版 user://savegame.json。

const SLOT_COUNT := 3
const PATH := "user://savegame.json"
const SLOT_PATHS := {
	1: PATH,
	2: "user://savegame_slot_2.json",
	3: "user://savegame_slot_3.json",
}
const CURRENT_VERSION := 6
const DEFAULT_SCENE := "res://scenes/level/game.tscn"
const LEGACY_SCENE_ALIASES := {
	"res://scenes/maps/grayfir_region.tscn": "res://scenes/level/game.tscn",
	"res://scenes/maps/road_101_sacred_path.tscn": "res://scenes/maps/route_101_overworld.tscn",
	"res://scenes/maps/road_110_graydeer_way.tscn": "res://scenes/maps/route_110_overworld.tscn",
	"res://scenes/maps/road_120_birch_trail.tscn": "res://scenes/maps/route_120_overworld.tscn",
	"res://scenes/maps/road_130_oath_way.tscn": "res://scenes/maps/route_130_overworld.tscn",
	"res://scenes/maps/road_140_ash_way.tscn": "res://scenes/maps/route_140_overworld.tscn",
	"res://scenes/maps/white_deer_town_map.tscn": "res://scenes/maps/white_deer_town_overworld.tscn",
	"res://scenes/maps/white_deer_town.tscn": "res://scenes/maps/white_deer_town_overworld.tscn",
	"res://scenes/maps/birch_woodland.tscn": "res://scenes/maps/birch_woodland_overworld.tscn",
	"res://scenes/maps/oathbreak_abbey.tscn": "res://scenes/maps/oathbreak_abbey_overworld.tscn",
	"res://scenes/maps/red_ash_coast.tscn": "res://scenes/maps/red_ash_coast_overworld.tscn",
	"res://scenes/maps/ember_crown_island.tscn": "res://scenes/maps/ember_crown_island_overworld.tscn",
	"res://scenes/maps/sacred_valley.tscn": "res://scenes/maps/sacred_valley_overworld.tscn",
	"res://scenes/prologue/white_deer_town.tscn": "res://scenes/maps/white_deer_town_overworld.tscn",
}
const CONTINUE_SCENES := {
	"res://scenes/level/game.tscn": true,
	"res://scenes/maps/grayfir_village_overworld.tscn": true,
	"res://scenes/maps/route_101_overworld.tscn": true,
	"res://scenes/maps/sacred_valley_overworld.tscn": true,
	"res://scenes/maps/route_110_overworld.tscn": true,
	"res://scenes/maps/white_deer_town_overworld.tscn": true,
	"res://scenes/town/guild_interior.tscn": true,
	"res://scenes/maps/route_120_overworld.tscn": true,
	"res://scenes/maps/birch_woodland_overworld.tscn": true,
	"res://scenes/maps/route_130_overworld.tscn": true,
	"res://scenes/maps/oathbreak_abbey_overworld.tscn": true,
	"res://scenes/monastery/monastery.tscn": true,
	"res://scenes/maps/route_140_overworld.tscn": true,
	"res://scenes/maps/red_ash_coast_overworld.tscn": true,
	"res://scenes/coast/coast.tscn": true,
	"res://scenes/coast/lighthouse_interior.tscn": true,
	"res://scenes/coast/wreck_interior.tscn": true,
	"res://scenes/coast/sea_route.tscn": true,
	"res://scenes/coast/final_island.tscn": true,
	"res://scenes/maps/ember_crown_island_overworld.tscn": true,
}

var pending_player_data: Dictionary = {}
var pending_scene_path := ""
var active_slot := 1


func resolve_slot(slot: int = -1) -> int:
	var target := active_slot if slot < 0 else slot
	return clampi(target, 1, SLOT_COUNT)


func slot_path(slot: int = -1) -> String:
	return str(SLOT_PATHS.get(resolve_slot(slot), PATH))


func set_active_slot(slot: int) -> bool:
	if slot < 1 or slot > SLOT_COUNT:
		return false
	active_slot = slot
	return true


func has_save(slot: int = -1) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func has_any_save() -> bool:
	for slot in range(1, SLOT_COUNT + 1):
		if has_save(slot):
			return true
	return false


func has_valid_save(slot: int = -1) -> bool:
	return has_save(slot) and not is_outdated(slot)


func has_any_valid_save() -> bool:
	for slot in range(1, SLOT_COUNT + 1):
		if has_valid_save(slot):
			return true
	return false


func get_save_info(slot: int = -1) -> Dictionary:
	var resolved_slot := resolve_slot(slot)
	var data := _read_save(resolved_slot)
	if data.is_empty():
		return {}
	var quest_data = data.get("quests", {})
	var rank_data = quest_data.get("adventure_rank", {}) if quest_data is Dictionary else {}
	var rank_id := str(rank_data.get("rank_id", "")) if rank_data is Dictionary else ""
	var journey_data = data.get("journey_stats", {})
	var rank_names: Dictionary = {
		"novice": "见习冒险者",
		"bronze": "青铜级冒险者",
		"silver": "白银级冒险者",
		"gold": "黄金级冒险者",
		"mythril": "秘银级冒险者",
		"dragoncrown": "龙冠级冒险者",
	}
	var rank_name: String = str(rank_names.get(rank_id, "青铜级冒险者"))
	return {
		"slot": resolved_slot,
		"version": int(data.get("version", 1)),
		"location": str(data.get("location", "未知")),
		"timestamp": str(data.get("timestamp", "")),
		"scene": str(data.get("scene", "")),
		"adventure_rank": rank_name,
		"adventure_tasks": int(rank_data.get("completed_count", 0)) if rank_data is Dictionary else 0,
		"play_seconds": int(journey_data.get("play_seconds", 0)) if journey_data is Dictionary else 0,
	}


func get_slot_list() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for slot in range(1, SLOT_COUNT + 1):
		if not has_save(slot):
			slots.append({"slot": slot, "exists": false, "valid": false, "status": "empty"})
			continue
		var info := get_save_info(slot)
		if info.is_empty():
			slots.append({"slot": slot, "exists": true, "valid": false, "status": "invalid"})
			continue
		info["exists"] = true
		info["valid"] = true
		info["status"] = "valid"
		slots.append(info)
	return slots


func is_outdated(slot: int = -1) -> bool:
	var data := _read_save(slot)
	return data.is_empty()


func save_game(location: String, slot: int = -1) -> bool:
	var player = get_tree().get_first_node_in_group("Player")
	if player == null:
		return false
	var target_slot := resolve_slot(slot)
	var target_path := slot_path(target_slot)
	var scene_path := ""
	if get_tree().current_scene != null:
		scene_path = get_tree().current_scene.scene_file_path
	var data := {
		"version": CURRENT_VERSION,
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"location": location,
		"scene": scene_path,
		"player": player.call("get_save_data"),
		"journey_stats": {
			"play_seconds": Global.play_seconds,
			"defeated_enemies": Global.defeated_enemies,
			"partial": Global.partial_stats,
		},
		"inventory": Global.inventory.duplicate(),
		"hotbar": Global.hotbar.duplicate(),
		"hotbar_counts": Global.hotbar_counts.duplicate(),
		"equipment": Global.equipment.duplicate(true),
		"skills": Global.export_skill_state(),
		"weapon_forge": WeaponForge.export_state(),
		"bounties": BountySystem.export_state(),
		"explored_regions": Global.explored_regions.duplicate(true),
		"minimap_mode": "local",
		"last_safe_marker": Global.last_safe_marker,
		"unlocked_rest_points": Global.unlocked_rest_points.duplicate(),
		"flags": {
			"bridge_repaired": Global.bridge_repaired,
			"bridge_repair_stage": Global.bridge_repair_stage,
			"bridge_tracking_done": Global.bridge_tracking_done,
			"bridge_crate_west": Global.bridge_crate_west,
			"bridge_crate_east": Global.bridge_crate_east,
			"material_crafted": Global.material_crafted,
			"camp_gate_open": Global.camp_gate_open,
			"boss_defeated": Global.boss_defeated,
			"prologue_started": Global.prologue_started,
			"prologue_completed": Global.prologue_completed,
			"prologue_intro_seen": Global.prologue_intro_seen,
			"white_deer_intro_seen": Global.white_deer_intro_seen,
			"birch_intro_seen": Global.birch_intro_seen,
			"sea_route_intro_seen": Global.sea_route_intro_seen,
			"coast_intro_seen": Global.coast_intro_seen,
			"sacred_valley_intro_seen": Global.sacred_valley_intro_seen,
			"orb_intro_seen": Global.orb_intro_seen,
			"player_title": Global.player_title,
			"gareth_talked": Global.gareth_talked,
			"profession": Global.profession,
			"profession_reselects": Global.profession_reselects,
			"tutorial_attack_done": Global.tutorial_attack_done,
			"tutorial_skill_done": Global.tutorial_skill_done,
			"tutorial_weapon_skill_done": Global.tutorial_weapon_skill_done,
			"profession_skill_unlocked": Global.profession_skill_unlocked,
			"oaths": Global.oaths.duplicate(),
			"pending_oath_boss": Global.pending_oath_boss,
			"pending_oath_cards": Global.pending_oath_cards.duplicate(),
			"prologue_chest_opened": Global.prologue_chest_opened,
			"village_attack_started": Global.village_attack_started,
			"wave1_cleared": Global.wave1_cleared,
			"wave2_cleared": Global.wave2_cleared,
			"east_gate_cleared": Global.east_gate_cleared,
			"guild_registered": Global.guild_registered,
			"skill_points": Global.skill_points,
			"guild_contribution_points": Global.guild_contribution_points,
			"first_stele_lit": Global.first_stele_lit,
			"roland_defeated": Global.roland_defeated,
			"second_stele_lit": Global.second_stele_lit,
			"monastery_chest_opened": Global.monastery_chest_opened,
			"monastery_chapel_open": Global.monastery_chapel_open,
			"monastery_right_seal": Global.monastery_right_seal,
			"monastery_bell_solved": Global.monastery_bell_solved,
			"monastery_escort_complete": Global.monastery_escort_complete,
			"monastery_candles_lit": Global.monastery_candles_lit,
			"coast_lens_found": Global.coast_lens_found,
			"coast_falcon_defeated": Global.coast_falcon_defeated,
			"coast_tide_guardian_defeated": Global.coast_tide_guardian_defeated,
			"coast_tide_key": Global.coast_tide_key,
			"coast_lighthouse_guards_defeated": Global.coast_lighthouse_guards_defeated,
			"coast_lighthouse_lit": Global.coast_lighthouse_lit,
			"coast_mirror_cliff_guard": Global.coast_mirror_cliff_guard,
			"coast_mirror_cave_guard": Global.coast_mirror_cave_guard,
			"coast_mirror_wreck_guard": Global.coast_mirror_wreck_guard,
			"coast_mirror_cliff": Global.coast_mirror_cliff,
			"coast_mirror_cave": Global.coast_mirror_cave,
			"coast_mirror_wreck": Global.coast_mirror_wreck,
			"coast_beam_aligned": Global.coast_beam_aligned,
			"coast_chest_opened": Global.coast_chest_opened,
			"coast_vault_opened": Global.coast_vault_opened,
			"ska_defeated": Global.ska_defeated,
			"third_stele_lit": Global.third_stele_lit,
			"valos_phase": Global.valos_phase,
			"valos_defeated": Global.valos_defeated,
			"all_main_completed": Global.all_main_completed,
			"final_route_unlocked": Global.final_route_unlocked,
		},
	}
	var quest_state := QuestSystem.export_state()
	data["quests"] = quest_state
	data["chapters"] = quest_state["chapters"]
	data["chapter_2"] = quest_state["chapter_2"]
	# Only replace the previous save after the entire new record is on disk.
	var temp := target_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(data))
	file.flush()
	var success := written and file.get_error() == OK
	file.close()
	if success and DirAccess.rename_absolute(temp, target_path) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false


func delete_save(slot: int = -1) -> void:
	pending_player_data = {}
	pending_scene_path = ""
	var target_path := slot_path(slot)
	for path in [target_path, target_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func load_into_global(slot: int = -1) -> bool:
	var target_slot := resolve_slot(slot)
	var data := _read_save(target_slot)
	if data.is_empty():
		return false
	active_slot = target_slot
	Global.apply_save_data(data)
	var saved_quests: Dictionary = data.get("quests", {})
	QuestSystem.import_state(saved_quests)
	WeaponForge.import_state(data.get("weapon_forge", {}), data.get("player", {}))
	BountySystem.import_state(data.get("bounties", {}))
	Global.town_return_pending = false
	pending_player_data = data.get("player", {})
	var saved_scene := str(data.get("scene", DEFAULT_SCENE))
	pending_scene_path = resolve_continue_scene(saved_scene)
	# The final arena has no exit once Valos is gone. Resume after the return trip.
	if Global.valos_defeated and pending_scene_path == "res://scenes/coast/final_island.tscn":
		pending_scene_path = "res://scenes/maps/white_deer_town_overworld.tscn"
	Global.prologue_travel = pending_scene_path != saved_scene
	Global.prologue_scene_spawn = ""
	return true


func resolve_continue_scene(scene_path: String) -> String:
	var path := scene_path.strip_edges()
	if LEGACY_SCENE_ALIASES.has(path):
		path = str(LEGACY_SCENE_ALIASES[path])
	elif path.begins_with("res://scenes/prologue/"):
		path = DEFAULT_SCENE
	if path.is_empty() or not CONTINUE_SCENES.has(path) or not ResourceLoader.exists(path):
		return DEFAULT_SCENE
	return path


func _read_save(slot: int = -1) -> Dictionary:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	return {}
