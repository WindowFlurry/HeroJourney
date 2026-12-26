extends Node

# 小地图区域数据：只保存导航需要的简化地形、道路、出口、补给点与关键目标。
# 这里不读取 TileMap 装饰，也不包含普通敌人、隐藏宝箱或解谜答案。

const SCENE_REGIONS := {
	"res://scenes/level/game.tscn": "grayfir_village",
	"res://scenes/maps/grayfir_village_overworld.tscn": "grayfir_village",
	"res://scenes/prologue/grayfir_village.tscn": "grayfir_hub",
	"res://scenes/prologue/player_house.tscn": "player_house",
	"res://scenes/prologue/gareth_house.tscn": "gareth_house",
	"res://scenes/prologue/blacksmith.tscn": "blacksmith",
	"res://scenes/prologue/plaza.tscn": "plaza",
	"res://scenes/prologue/east_gate.tscn": "east_gate",
	"res://scenes/maps/route_101_overworld.tscn": "route_101",
	"res://scenes/maps/sacred_valley_overworld.tscn": "sacred_valley",
	"res://scenes/maps/route_110_overworld.tscn": "route_110",
	"res://scenes/maps/white_deer_town_overworld.tscn": "white_deer_town",
	"res://scenes/prologue/white_deer_town.tscn": "white_deer_town",
	"res://scenes/town/guild_interior.tscn": "guild_interior",
	"res://scenes/maps/route_120_overworld.tscn": "route_120",
	"res://scenes/maps/birch_woodland_overworld.tscn": "birch_woodland",
	"res://scenes/maps/route_130_overworld.tscn": "route_130",
	"res://scenes/monastery/monastery.tscn": "monastery",
	"res://scenes/maps/oathbreak_abbey_overworld.tscn": "monastery",
	"res://scenes/maps/route_140_overworld.tscn": "route_140",
	"res://scenes/coast/coast.tscn": "coast",
	"res://scenes/maps/red_ash_coast_overworld.tscn": "coast",
	"res://scenes/coast/lighthouse_interior.tscn": "lighthouse_interior",
	"res://scenes/coast/wreck_interior.tscn": "wreck_interior",
	"res://scenes/coast/sea_route.tscn": "sea_route",
	"res://scenes/coast/final_island.tscn": "final_island",
	"res://scenes/maps/ember_crown_island_overworld.tscn": "ember_crown_island",
}

const REGION_SCENE_PATHS := {
	"grayfir_village": "res://scenes/maps/grayfir_village_overworld.tscn",
	"grayfir_hub": "res://scenes/prologue/grayfir_village.tscn",
	"player_house": "res://scenes/prologue/player_house.tscn",
	"gareth_house": "res://scenes/prologue/gareth_house.tscn",
	"blacksmith": "res://scenes/prologue/blacksmith.tscn",
	"plaza": "res://scenes/prologue/plaza.tscn",
	"east_gate": "res://scenes/prologue/east_gate.tscn",
	"route_101": "res://scenes/maps/route_101_overworld.tscn",
	"sacred_valley": "res://scenes/maps/sacred_valley_overworld.tscn",
	"route_110": "res://scenes/maps/route_110_overworld.tscn",
	"white_deer_town": "res://scenes/maps/white_deer_town_overworld.tscn",
	"guild_interior": "res://scenes/town/guild_interior.tscn",
	"route_120": "res://scenes/maps/route_120_overworld.tscn",
	"birch_woodland": "res://scenes/maps/birch_woodland_overworld.tscn",
	"route_130": "res://scenes/maps/route_130_overworld.tscn",
	"monastery": "res://scenes/maps/oathbreak_abbey_overworld.tscn",
	"route_140": "res://scenes/maps/route_140_overworld.tscn",
	"coast": "res://scenes/maps/red_ash_coast_overworld.tscn",
	"lighthouse_interior": "res://scenes/coast/lighthouse_interior.tscn",
	"wreck_interior": "res://scenes/coast/wreck_interior.tscn",
	"sea_route": "res://scenes/coast/sea_route.tscn",
	"final_island": "res://scenes/coast/final_island.tscn",
	"ember_crown_island": "res://scenes/maps/ember_crown_island_overworld.tscn",
}

const SAFE_REGIONS := [
	"grayfir_village", "grayfir_hub", "player_house", "gareth_house",
	"blacksmith", "plaza", "east_gate", "sacred_valley",
	"white_deer_town", "guild_interior", "final_island",
]

const WORLD_AREAS := [
	{
		"id": "grayfir",
		"name": "灰杉村",
		"local_regions": [
			"grayfir_village", "grayfir_hub", "player_house", "gareth_house",
			"blacksmith", "plaza", "east_gate",
		],
		"detail_region": "grayfir_village",
		"pos": Vector2(200, 300),
	},
	{
		"id": "sacred_valley",
		"name": "神谕山谷",
		"local_regions": ["sacred_valley"],
		"detail_region": "sacred_valley",
		"pos": Vector2(200, 140),
	},
	{
		"id": "white_deer",
		"name": "白鹿镇",
		"local_regions": ["white_deer_town", "guild_interior"],
		"detail_region": "white_deer_town",
		"pos": Vector2(540, 300),
	},
	{
		"id": "birch_woodland",
		"name": "白桦林地",
		"local_regions": ["birch_woodland"],
		"detail_region": "birch_woodland",
		"pos": Vector2(540, 445),
	},
	{
		"id": "monastery",
		"name": "失誓修道院",
		"local_regions": ["monastery"],
		"detail_region": "monastery",
		"pos": Vector2(540, 130),
	},
	{
		"id": "coast",
		"name": "赤烬海岸",
		"local_regions": ["coast", "lighthouse_interior", "wreck_interior"],
		"detail_region": "coast",
		"pos": Vector2(880, 300),
	},
	{
		"id": "final_island",
		"name": "烬冠岛",
		"local_regions": ["final_island", "ember_crown_island"],
		"detail_region": "final_island",
		"pos": Vector2(1060, 425),
	},
]

const WORLD_ROUTES := [
	{
		"id": "route_101",
		"label": "101 · 神谕山径",
		"from": "grayfir",
		"to": "sacred_valley",
		"kind": "land",
		"via": [],
		"unlock_condition": "",
	},
	{
		"id": "route_110",
		"label": "110 · 灰鹿古道",
		"from": "grayfir",
		"to": "white_deer",
		"kind": "land",
		"via": [],
		"unlock_condition": "",
	},
	{
		"id": "route_120",
		"label": "120 · 白桦径",
		"from": "white_deer",
		"to": "birch_woodland",
		"kind": "land",
		"via": [],
		"unlock_condition": "",
	},
	{
		"id": "route_130",
		"label": "130 · 失誓朝圣路",
		"from": "white_deer",
		"to": "monastery",
		"kind": "land",
		"via": [],
		"unlock_condition": "",
	},
	{
		"id": "route_140",
		"label": "140 · 赤烬驿道",
		"from": "white_deer",
		"to": "coast",
		"kind": "land",
		"via": [],
		"unlock_condition": "",
	},
	{
		"id": "sea_route",
		"label": "白鹿镇码头 · 海路",
		"from": "white_deer",
		"to": "final_island",
		"kind": "sea",
		"via": [Vector2(730, 365), Vector2(875, 392), Vector2(980, 425)],
		"unlock_condition": "dock_unlocked",
	},
]

var _regions: Dictionary = {}


func _init() -> void:
	_regions = _build_regions()


func region_id_for_scene(scene_path: String, scene: Node = null) -> String:
	if SCENE_REGIONS.has(scene_path):
		return str(SCENE_REGIONS[scene_path])
	if scene != null:
		var map_id_value = scene.get("map_id")
		if map_id_value != null:
			var map_id := str(map_id_value)
			if _regions.has(map_id):
				return map_id
	return ""


func get_region(region_id: String) -> Dictionary:
	return _regions.get(region_id, {})


func scene_path_for_region(region_id: String) -> String:
	var path := str(REGION_SCENE_PATHS.get(region_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return ""
	return path


func get_safe_marker(region_id: String, safe_id: String) -> Dictionary:
	var region := get_region(region_id)
	for raw in region.get("safes", []):
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == safe_id:
			return (raw as Dictionary).duplicate(true)
	return {}


func rest_point_arrival_position(region_id: String, safe_id: String) -> Vector2:
	var safe := get_safe_marker(region_id, safe_id)
	if safe.is_empty():
		return Vector2.INF
	var arrival = safe.get("arrival", safe.get("pos", Vector2.INF))
	if arrival is Vector2:
		return arrival
	return Vector2.INF


func has_region(region_id: String) -> bool:
	return _regions.has(region_id)


func all_region_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in _regions.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func all_world_area_ids() -> Array[String]:
	var ids: Array[String] = []
	for raw in WORLD_AREAS:
		if raw is Dictionary:
			ids.append(str((raw as Dictionary).get("id", "")))
	return ids


func all_world_route_ids() -> Array[String]:
	var ids: Array[String] = []
	for raw in WORLD_ROUTES:
		if raw is Dictionary:
			ids.append(str((raw as Dictionary).get("id", "")))
	return ids


func get_world_area(world_id: String) -> Dictionary:
	for raw in WORLD_AREAS:
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == world_id:
			return raw
	return {}


func get_world_route(route_id: String) -> Dictionary:
	for raw in WORLD_ROUTES:
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == route_id:
			return raw
	return {}


func is_world_route_unlocked(route_id: String) -> bool:
	var route := get_world_route(route_id)
	if route.is_empty():
		return false
	return _world_route_unlocked(route)


func world_area_name(world_id: String) -> String:
	return str(get_world_area(world_id).get("name", ""))


func world_area_id_for_region(region_id: String) -> String:
	for raw in WORLD_AREAS:
		if not (raw is Dictionary):
			continue
		var area: Dictionary = raw
		var local_regions = area.get("local_regions", [])
		if local_regions is Array and (local_regions as Array).has(region_id):
			return str(area.get("id", ""))
	return ""


func route_id_for_region(region_id: String) -> String:
	for raw in WORLD_ROUTES:
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == region_id:
			return region_id
	return ""


func detail_region_for_world(world_id: String, current_region_id: String) -> String:
	var area := get_world_area(world_id)
	if area.is_empty():
		return ""
	if world_area_id_for_region(current_region_id) == world_id:
		return current_region_id
	return str(area.get("detail_region", ""))


func is_world_area_visited(world_id: String) -> bool:
	var area := get_world_area(world_id)
	if area.is_empty():
		return false
	var local_regions = area.get("local_regions", [])
	if local_regions is Array:
		for raw in local_regions:
			if Global.explored_regions.has(str(raw)):
				return true
	return false


func is_world_area_unlocked(world_id: String) -> bool:
	if get_world_area(world_id).is_empty():
		return false
	if world_id == "final_island":
		return dock_unlocked()
	return true


func build_world_overview_state(current_region_id: String, objective: Dictionary = {}) -> Dictionary:
	var current_world_id := world_area_id_for_region(current_region_id)
	var current_route_id := route_id_for_region(current_region_id)
	var goal_world_id := ""
	if objective is Dictionary:
		var objective_dict: Dictionary = objective
		goal_world_id = str(objective_dict.get("target_world_id", ""))
		if not goal_world_id.is_empty() and get_world_area(goal_world_id).is_empty():
			goal_world_id = ""

	var areas: Array[Dictionary] = []
	for raw in WORLD_AREAS:
		if not (raw is Dictionary):
			continue
		var area: Dictionary = (raw as Dictionary).duplicate(true)
		var area_id := str(area.get("id", ""))
		var current := area_id == current_world_id
		var unlocked := is_world_area_unlocked(area_id)
		var visited := is_world_area_visited(area_id) or current
		area["current"] = current
		area["unlocked"] = unlocked
		area["visited"] = visited
		area["goal"] = area_id == goal_world_id
		area["clickable"] = (unlocked or current) and visited
		areas.append(area)

	var routes: Array[Dictionary] = []
	for raw in WORLD_ROUTES:
		if not (raw is Dictionary):
			continue
		var route: Dictionary = (raw as Dictionary).duplicate(true)
		var route_id := str(route.get("id", ""))
		var current := route_id == current_route_id
		var unlocked := _world_route_unlocked(route) or current
		route["current"] = current
		route["unlocked"] = unlocked
		route["clickable"] = unlocked
		route["pts"] = _world_route_points(route)
		routes.append(route)

	var player_pos := Vector2.ZERO
	if not current_world_id.is_empty():
		player_pos = get_world_area(current_world_id).get("pos", Vector2.ZERO)
	elif not current_route_id.is_empty():
		var current_route := get_world_route(current_route_id)
		if not current_route.is_empty():
			var route_pts := _world_route_points(current_route)
			if route_pts.size() > 0:
				player_pos = _polyline_midpoint(route_pts)

	return {
		"level": "overview",
		"areas": areas,
		"routes": routes,
		"current_world_id": current_world_id,
		"current_route_id": current_route_id,
		"goal_world_id": goal_world_id,
		"player_pos": player_pos,
	}


func build_region_detail_state(region_id: String, current_state: Dictionary = {}) -> Dictionary:
	var region := get_region(region_id)
	if region.is_empty():
		return {}
	var current_region_id := str(current_state.get("region_id", ""))
	var is_current := region_id == current_region_id
	var world_id := world_area_id_for_region(region_id)
	var objective := {}
	var current_objective = current_state.get("objective", {})
	if current_objective is Dictionary and not (current_objective as Dictionary).is_empty():
		var objective_dict: Dictionary = (current_objective as Dictionary).duplicate(true)
		var target_world_id := str(objective_dict.get("target_world_id", ""))
		if is_current:
			if target_world_id.is_empty():
				target_world_id = world_id
			objective_dict["target_world_id"] = target_world_id
			objective = objective_dict
		elif not world_id.is_empty() and target_world_id == world_id:
			objective = objective_dict

	if is_current:
		var current_copy: Dictionary = current_state.duplicate(true)
		current_copy.erase("fixed_view")
		current_copy.erase("mode")
		current_copy["level"] = "detail"
		current_copy["region_id"] = region_id
		current_copy["region"] = region
		current_copy["objective"] = objective
		current_copy["player_visible"] = bool(current_state.get("player_visible", true))
		current_copy["is_current_region"] = true
		return current_copy

	var markers: Array[Dictionary] = build_markers(region_id, {"active": false, "phase": 1})
	var boss_present := false
	for marker in markers:
		if str(marker.get("kind", "")) == "boss":
			boss_present = true
			break
	var bounds: Rect2 = region.get("bounds", Rect2())
	return {
		"level": "detail",
		"is_current_region": false,
		"region_id": region_id,
		"region": region,
		"player_pos": bounds.get_center(),
		"player_dir": Vector2.DOWN,
		"player_visible": false,
		"player_dead": false,
		"markers": markers,
		"objective": objective,
		"boss_active": false,
		"boss_present": boss_present,
		"boss_phase": 1,
		"danger_rects": _static_danger_rects(region),
		"danger_border": false,
		"encounter_locked": false,
		"explored": explored_lookup(region_id),
		"escort_active": false,
		"escort_complete": bool(Global.monastery_escort_complete),
		"safe_zone": is_safe_region(region_id),
		"footer_exit": str(region.get("name", "")),
	}


func explored_lookup(region_id: String) -> Dictionary:
	var lookup := {}
	var cells = Global.explored_regions.get(region_id, [])
	if cells is Array:
		for value in cells:
			lookup[int(value)] = true
	return lookup


func _world_route_unlocked(route: Dictionary) -> bool:
	if str(route.get("unlock_condition", "")) == "dock_unlocked":
		return dock_unlocked()
	return true


func _world_route_points(route: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	var from_area := get_world_area(str(route.get("from", "")))
	var to_area := get_world_area(str(route.get("to", "")))
	if from_area.is_empty() or to_area.is_empty():
		return points
	points.append(from_area.get("pos", Vector2.ZERO))
	var via = route.get("via", [])
	if via is Array:
		for raw in via:
			if raw is Vector2:
				points.append(raw)
	points.append(to_area.get("pos", Vector2.ZERO))
	return points


func _static_danger_rects(region: Dictionary) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for raw in region.get("danger_rects", []):
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		var required_flag := str(entry.get("flag", ""))
		var clear_flag := str(entry.get("clear_flag", ""))
		if (required_flag.is_empty() or _flag_value(required_flag)) and (clear_flag.is_empty() or not _flag_value(clear_flag)):
			var value = entry.get("rect", null)
			if value is Rect2:
				rects.append(value)
	return rects


func _polyline_midpoint(points: PackedVector2Array) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	if total <= 0.001:
		return points[0]
	var target := total * 0.5
	var walked := 0.0
	for index in range(points.size() - 1):
		var segment_length := points[index].distance_to(points[index + 1])
		if walked + segment_length >= target:
			if segment_length <= 0.001:
				return points[index]
			return points[index].lerp(points[index + 1], (target - walked) / segment_length)
		walked += segment_length
	return points[points.size() - 1]


func region_name(region_id: String) -> String:
	return str(get_region(region_id).get("name", "未知区域"))


func is_safe_region(region_id: String) -> bool:
	return region_id in SAFE_REGIONS


func dock_unlocked() -> bool:
	if Global.final_route_unlocked or Global.all_main_completed or Global.valos_defeated:
		return true
	return QuestSystem.guardian_completed_count() >= 3


func build_markers(region_id: String, boss_info: Dictionary) -> Array[Dictionary]:
	var region := get_region(region_id)
	var markers: Array[Dictionary] = []
	if region.is_empty():
		return markers
	var boss_active := bool(boss_info.get("active", false))
	for source_key in ["exits", "safes", "facilities"]:
		for raw in region.get(source_key, []):
			if not (raw is Dictionary):
				continue
			var marker: Dictionary = (raw as Dictionary).duplicate(true)
			if _marker_condition_ok(marker):
				if marker.has("flag"):
					var flag_value := _flag_value(str(marker["flag"]))
					marker["active"] = flag_value
					marker["completed"] = flag_value
					marker["has_state"] = true
				if marker.has("complete_flag"):
					marker["completed"] = _flag_value(str(marker["complete_flag"]))
					marker["has_state"] = true
				if str(marker.get("kind", "")) in ["mirror", "key"]:
					marker["has_state"] = true
					if not marker.has("completed"):
						marker["completed"] = bool(marker.get("active", false))
				if region_id == "white_deer_town" and str(marker.get("id", "")) == "forge":
					var claimable := WeaponForge.has_claimable_weapon(WeaponForge.current_profession())
					var flashing := WeaponForge.is_forge_marker_flashing()
					marker["active"] = claimable
					marker["highlight"] = claimable or flashing
					marker["flash"] = flashing and not claimable
				if str(marker.get("kind", "")) == "dock":
					marker["active"] = dock_unlocked()
				if boss_active and str(marker.get("kind", "")) in ["facility", "profession", "mirror", "dock", "key"]:
					continue
				markers.append(marker)
	if not boss_active:
		for raw in region.get("unknowns", []):
			if not (raw is Dictionary):
				continue
			var unknown: Dictionary = (raw as Dictionary).duplicate(true)
			unknown["kind"] = "unknown"
			unknown["name"] = "未知地点"
			unknown["category"] = "未探索"
			markers.append(unknown)
	var boss_raw = region.get("boss", {})
	if boss_raw is Dictionary and not (boss_raw as Dictionary).is_empty():
		var boss: Dictionary = (boss_raw as Dictionary).duplicate(true)
		var defeat_flag := str(boss.get("defeat_flag", ""))
		var defeated := not defeat_flag.is_empty() and _flag_value(defeat_flag)
		boss["kind"] = "boss"
		boss["active"] = boss_active and not defeated
		boss["completed"] = defeated
		boss["has_state"] = true
		boss["phase"] = int(boss_info.get("phase", 1))
		boss["category"] = "已击败" if defeated else "Boss / 危险区"
		markers.append(boss)
	_append_bounty_markers(region_id, region, markers, boss_active)
	_apply_last_safe_marker(region_id, markers)
	return markers


func _append_bounty_markers(
	region_id: String,
	region: Dictionary,
	markers: Array[Dictionary],
	boss_active: bool,
) -> void:
	if boss_active or BountySystem == null:
		return
	var candidates: Array[Dictionary] = []
	for candidate_slot in BountySystem.get_slots():
		if not (candidate_slot is Dictionary):
			continue
		var slot_state := str(candidate_slot.get("state", ""))
		if slot_state != BountySystem.STATE_ACTIVE and slot_state != BountySystem.STATE_READY:
			continue
		if str(candidate_slot.get("region_id", "")) != region_id:
			continue
		candidates.append(candidate_slot)
		if candidates.size() >= 2:
			break
	if candidates.is_empty():
		return
	var bounds: Rect2 = region.get("bounds", Rect2())
	var anchor: Vector2 = region.get("encounter_anchor", bounds.get_center())
	for index in candidates.size():
		var bounty_slot: Dictionary = candidates[index]
		var offset := Vector2(-14.0 if index == 0 else 14.0, 0.0)
		var bounty_state := str(bounty_slot.get("state", ""))
		markers.append({
			"id": "bounty:%d" % int(bounty_slot.get("slot_index", index)),
			"kind": "optional",
			"pos": anchor + offset,
			"name": str(bounty_slot.get("title", "悬赏")),
			"category": "悬赏 · %s" % BountySystem.state_text(bounty_state),
			"tracked": int(bounty_slot.get("slot_index", -1)) == BountySystem.tracked_slot,
			"active": true,
		})


func _apply_last_safe_marker(region_id: String, markers: Array[Dictionary]) -> void:
	var prefix := region_id + ":"
	for marker in markers:
		if str(marker.get("kind", "")) != "safe":
			continue
		var safe_id := str(marker.get("id", ""))
		var marker_key := prefix + safe_id
		marker["is_last_safe"] = Global.last_safe_marker == marker_key
		marker["unlocked"] = Global.is_rest_point_unlocked(region_id, safe_id)


func _marker_condition_ok(marker: Dictionary) -> bool:
	var condition := str(marker.get("require", ""))
	match condition:
		"":
			return true
		"not_guild_registered":
			return not Global.guild_registered
		"guild_registered":
			return Global.guild_registered
		"not_dock":
			return not dock_unlocked()
	return true


func _flag_value(flag_name: String) -> bool:
	if flag_name.is_empty():
		return false
	var value = Global.get(flag_name)
	return value != null and bool(value)


func objective_for(region_id: String, player_pos: Vector2) -> Dictionary:
	var objective := _region_objective_for(region_id, player_pos)
	if objective.is_empty():
		return {}
	var target_world_id := str(objective.get("target_world_id", ""))
	if target_world_id.is_empty():
		target_world_id = world_area_id_for_region(region_id)
	objective["target_world_id"] = target_world_id
	return objective


func _region_objective_for(region_id: String, _player_pos: Vector2) -> Dictionary:
	if QuestSystem.story_finished():
		return {}
	match region_id:
		"grayfir_village":
			if not Global.gareth_talked:
				return _objective(Vector2(385, 270), "加雷斯爵士")
			if Global.profession.is_empty():
				return _objective(Vector2(300, 24), "北门 · 101 · 神谕山径", "sacred_valley")
			if not Global.tutorial_attack_done or not Global.tutorial_weapon_skill_done:
				return _objective(Vector2(646, 318), "训练木桩")
			if not Global.prologue_chest_opened:
				return _objective(Vector2(760, 300), "新手补给箱")
			if not Global.east_gate_cleared:
				return _objective(Vector2(910, 304), "灰杉村东门")
			return _objective(Vector2(910, 304), "110 · 灰鹿古道", "white_deer")
		"grayfir_hub":
			if not Global.gareth_talked:
				return _objective(Vector2(560, 224), "加雷斯的屋子")
			if Global.profession.is_empty() or not Global.tutorial_attack_done or not Global.tutorial_weapon_skill_done:
				return _objective(Vector2(350, 92), "中央广场")
			if not Global.prologue_chest_opened:
				return _objective(Vector2(165, 390), "铁匠铺")
			return _objective(Vector2(665, 330), "东门")
		"player_house":
			return _objective(Vector2(330, 318), "离开玩家住宅")
		"gareth_house":
			if not Global.gareth_talked:
				return _objective(Vector2(238, 155), "加雷斯爵士")
			return _objective(Vector2(330, 318), "返回灰杉村")
		"blacksmith":
			if not Global.prologue_chest_opened:
				return _objective(Vector2(295, 206), "补给宝箱")
			return _objective(Vector2(425, 318), "返回灰杉村")
		"plaza":
			if Global.profession.is_empty():
				return _objective(Vector2(300, 153), "职业石碑")
			if not Global.tutorial_attack_done or not Global.tutorial_weapon_skill_done:
				return _objective(Vector2(300, 205), "训练木桩")
			return _objective(Vector2(300, 330), "铁匠铺方向")
		"east_gate":
			if Global.east_gate_cleared:
				return _objective(Vector2(705, 180), "110 · 灰鹿古道", "white_deer")
			return _objective(Vector2(735, 180), "东门防线")
		"route_101":
			if not Global.profession.is_empty():
				return _objective(Vector2(480, 440), "灰杉村", "grayfir")
			return _objective(Vector2(480, 88), "神谕山谷", "sacred_valley")
		"sacred_valley":
			if Global.profession.is_empty():
				return _objective(Vector2(590, 286), "职业石碑")
			return _objective(Vector2(470, 520), "101 · 神谕山径", "grayfir")
		"route_110":
			return _objective(Vector2(915, 300), "白鹿镇", "white_deer")
		"white_deer_town":
			return _white_deer_objective()
		"guild_interior":
			if QuestSystem.town_goal() in [QuestSystem.TownGoal.REGISTER, QuestSystem.TownGoal.REPORT, QuestSystem.TownGoal.EPILOGUE]:
				return _objective(Vector2(292, 126), "公会接待员 · 米拉")
			return _objective(Vector2(240, 230), "离开冒险者公会")
		"route_120":
			if Global.first_stele_lit:
				return _objective(Vector2(470, 24), "白鹿镇", "white_deer")
			return _objective(Vector2(470, 516), "白桦林地", "birch_woodland")
		"birch_woodland":
			return _birch_objective()
		"route_130":
			if Global.second_stele_lit:
				return _objective(Vector2(470, 500), "白鹿镇", "white_deer")
			return _objective(Vector2(470, 64), "失誓修道院", "monastery")
		"monastery":
			return _monastery_objective()
		"route_140":
			if Global.third_stele_lit:
				return _objective(Vector2(24, 290), "白鹿镇", "white_deer")
			return _objective(Vector2(936, 290), "赤烬海岸", "coast")
		"coast":
			return _coast_objective()
		"lighthouse_interior":
			if Global.coast_lighthouse_lit:
				return _objective(Vector2(320, 386), "返回赤烬海岸")
			return _objective(Vector2(320, 150), "点亮灯塔灯室")
		"wreck_interior":
			if Global.coast_lens_found:
				return _objective(Vector2(320, 386), "返回赤烬海岸")
			return _objective(Vector2(320, 140), "寻找灯塔透镜")
		"sea_route":
			return _objective(Vector2(6600, 2450), "烬冠岛", "final_island", false)
		"final_island":
			if not Global.valos_defeated:
				return _objective(Vector2(520, 1340), "赤冠之龙 · 瓦洛斯")
			return {}
		"ember_crown_island":
			if Global.valos_defeated:
				return _objective(Vector2(200, -60), "返回赤烬海岸", "coast")
			if not Global.bridge_repaired:
				return _objective(Vector2(466, 1122), "前哨木桥")
			return _objective(Vector2(520, 1400), "赤冠之龙 · 瓦洛斯")
	return {}


func _white_deer_objective() -> Dictionary:
	match QuestSystem.town_goal():
		QuestSystem.TownGoal.REGISTER, QuestSystem.TownGoal.REPORT, QuestSystem.TownGoal.EPILOGUE:
			return _objective(Vector2(690, 214), "冒险者公会 · 米拉")
		QuestSystem.TownGoal.SAIL:
			return _objective(Vector2(860, 455), "白鹿镇码头", "final_island")
	if not Global.first_stele_lit:
		return _objective(Vector2(470, 516), "南门 · 白桦林地", "birch_woodland")
	if not Global.second_stele_lit:
		return _objective(Vector2(470, 24), "北门 · 失誓修道院", "monastery")
	if not Global.third_stele_lit:
		return _objective(Vector2(936, 300), "东门 · 赤烬海岸", "coast")
	return {}


func _birch_objective() -> Dictionary:
	if not Global.bridge_repaired:
		if not Global.bridge_crate_west:
			return _objective(Vector2(-140, 900), "西侧建材")
		if not Global.bridge_crate_east:
			return _objective(Vector2(500, 780), "东侧建材")
		if not Global.bridge_tracking_done:
			return _objective(Vector2(650, 780), "追踪伐木队")
		return _objective(Vector2(466, 1122), "前哨木桥")
	if not Global.boss_defeated:
		return _objective(Vector2(520, 1400), "灰袍守林人 · 莫尔")
	if not Global.first_stele_lit:
		return _objective(Vector2(420, 1370), "林地誓火")
	return _objective(Vector2(88, -128), "返回 120 · 白桦径", "white_deer")


func _monastery_objective() -> Dictionary:
	if not Global.monastery_chest_opened:
		return _objective(Vector2(330, 650), "打开圣物室与钟楼的封印")
	if not Global.monastery_right_seal:
		return _objective(Vector2(1440, 650), "东侧钟楼")
	if not Global.monastery_escort_complete:
		return _objective(Vector2(-220, 680), "护送守墓人伊莲")
	if not Global.roland_defeated:
		return _objective(Vector2(888, 230), "失誓骑士 · 罗兰")
	if not Global.second_stele_lit:
		return _objective(Vector2(888, 110), "誓约誓火")
	return _objective(Vector2(888, 1300), "返回 130 · 失誓朝圣路", "white_deer")


func _coast_objective() -> Dictionary:
	if not Global.coast_lens_found:
		return _objective(Vector2(950, 1455), "沉船入口")
	if not Global.coast_lighthouse_lit:
		return _objective(Vector2(700, 806), "灯塔灯室")
	if not Global.coast_beam_aligned:
		for entry in [
			{"flag": "coast_mirror_cliff", "pos": Vector2(1150, 260), "name": "崖顶铜镜"},
			{"flag": "coast_mirror_cave", "pos": Vector2(360, 580), "name": "海蚀洞铜镜"},
			{"flag": "coast_mirror_wreck", "pos": Vector2(1035, 1230), "name": "沉船桅杆铜镜"},
		]:
			if not _flag_value(str(entry["flag"])):
				return _objective(entry["pos"], str(entry["name"]))
	if not Global.coast_tide_key:
		return _objective(Vector2(1450, 850), "潮门钥匙")
	if not Global.ska_defeated:
		return _objective(Vector2(2040, 720), "赤烬龙裔 · 斯卡")
	if not Global.third_stele_lit:
		return _objective(Vector2(2040, 470), "海潮誓火")
	return _objective(Vector2(152, 1531), "返回 140 · 赤烬驿道", "white_deer")


func _objective(pos: Vector2, label: String, target_world_id: String = "", clamp_to_edge: bool = true) -> Dictionary:
	return {
		"id": "objective",
		"kind": "objective",
		"pos": pos,
		"name": label,
		"category": "主线目标",
		"target_world_id": target_world_id,
		"clamp_to_edge": clamp_to_edge,
	}


func _build_regions() -> Dictionary:
	var regions := {}
	regions["grayfir_village"] = {
		"id": "grayfir_village",
		"name": "灰杉村",
		"bounds": Rect2(0, 0, 960, 540),
		"local_width": 360.0,
		"base": "land",
		"terrain_texture": "res://graphics/ui/minimap/grayfir_village.png",
		"land": [
			PackedVector2Array([Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532)]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(300, 38), Vector2(385, 270), Vector2(902, 308)]), "width": 20.0},
		],
		"blocks": [],
		"exits": [
			{"id": "north", "kind": "exit", "pos": Vector2(300, 38), "name": "北门 · 101 · 神谕山径", "category": "区域出口"},
			{"id": "east", "kind": "exit", "pos": Vector2(902, 308), "name": "东门 · 110 · 灰鹿古道", "category": "区域出口"},
		],
		"safes": [
			{"id": "home", "kind": "safe", "pos": Vector2(167, 246), "arrival": Vector2(168, 304), "name": "主角住宅", "category": "存档 / 休整", "radius": 95.0},
			{"id": "plaza_fire", "kind": "safe", "pos": Vector2(560, 249), "name": "广场篝火", "category": "存档 / 休整", "radius": 28.0},
		],
		"facilities": [
			{"id": "gareth", "kind": "facility", "pos": Vector2(385, 270), "name": "加雷斯爵士", "category": "任务", "complete_flag": "gareth_talked"},
			{"id": "smith", "kind": "facility", "pos": Vector2(435, 419), "name": "铁匠铺 · 奥托", "category": "补给"},
			{"id": "shop", "kind": "facility", "pos": Vector2(739, 208), "name": "村庄商店", "category": "补给"},
			{"id": "dummy", "kind": "facility", "pos": Vector2(646, 318), "name": "训练木桩", "category": "训练"},
			{"id": "chest", "kind": "facility", "pos": Vector2(760, 300), "name": "新手补给箱", "category": "补给", "complete_flag": "prologue_chest_opened"},
		],
		"unknowns": [
			{"pos": Vector2(806, 444), "name": "未知地点"},
		],
		"danger_rects": [
			{"rect": Rect2(846, 244, 118, 120), "flag": "village_attack_started", "clear_flag": "east_gate_cleared"},
		],
		"encounter_anchor": Vector2(480, 360),
	}

	regions["grayfir_hub"] = {
		"id": "grayfir_hub",
		"name": "灰杉村 · 旧街区",
		"bounds": Rect2(0, 0, 700, 450),
		"local_width": 360.0,
		"base": "land",
		"terrain_texture": "res://graphics/ui/minimap/grayfir_hub.png",
		"land": [
			PackedVector2Array([Vector2(8, 8), Vector2(692, 8), Vector2(692, 442), Vector2(8, 442)]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(125, 218), Vector2(305, 255), Vector2(586, 218), Vector2(665, 330)]), "width": 18.0},
		],
		"blocks": [],
		"exits": [
			{"id": "home", "kind": "exit", "pos": Vector2(125, 218), "name": "玩家住宅", "category": "区域出口"},
			{"id": "gareth", "kind": "exit", "pos": Vector2(586, 218), "name": "加雷斯的屋子", "category": "区域出口"},
			{"id": "plaza", "kind": "exit", "pos": Vector2(354, 92), "name": "中央广场", "category": "区域出口"},
			{"id": "smith", "kind": "exit", "pos": Vector2(128, 392), "name": "铁匠铺", "category": "区域出口"},
			{"id": "gate", "kind": "exit", "pos": Vector2(665, 330), "name": "东门", "category": "区域出口"},
		],
		"safes": [
			{"id": "hub", "kind": "safe", "pos": Vector2(305, 255), "name": "灰杉村中央道路", "category": "存档 / 休整", "radius": 28.0},
		],
	}

	regions["player_house"] = _interior_region(
		"player_house", "玩家住宅", Rect2(0, 0, 576, 360), Vector2(330, 318), Vector2(330, 276), "住宅休整点"
	)
	regions["gareth_house"] = _interior_region(
		"gareth_house", "加雷斯的屋子", Rect2(0, 0, 576, 360), Vector2(330, 318), Vector2(330, 276), "加雷斯宅休整点"
	)
	regions["gareth_house"]["facilities"] = [
		{"id": "gareth", "kind": "facility", "pos": Vector2(238, 155), "name": "加雷斯爵士", "category": "任务", "complete_flag": "gareth_talked"},
	]
	regions["blacksmith"] = _interior_region(
		"blacksmith", "铁匠铺", Rect2(0, 0, 576, 360), Vector2(425, 318), Vector2(295, 206), "铁匠铺补给点"
	)
	regions["blacksmith"]["safes"] = []
	regions["blacksmith"]["facilities"] = [
		{"id": "otto", "kind": "facility", "pos": Vector2(180, 150), "name": "铁匠 · 奥托", "category": "补给"},
		{"id": "chest", "kind": "facility", "pos": Vector2(295, 206), "name": "补给箱", "category": "补给", "complete_flag": "prologue_chest_opened"},
	]

	regions["plaza"] = {
		"id": "plaza",
		"name": "中央广场",
		"bounds": Rect2(0, 0, 600, 360),
		"local_width": 360.0,
		"base": "interior",
		"terrain_texture": "res://graphics/ui/minimap/plaza.png",
		"land_rects": [],
		"roads": [],
		"exits": [
			{"id": "village", "kind": "exit", "pos": Vector2(300, 330), "name": "返回灰杉村", "category": "区域出口"},
		],
		"safes": [],
		"facilities": [
			{"id": "warrior", "kind": "profession", "pos": Vector2(185, 125), "name": "战士职业石碑", "category": "职业石碑", "color": Color(0.85, 0.38, 0.25)},
			{"id": "ranger", "kind": "profession", "pos": Vector2(300, 153), "name": "游侠职业石碑", "category": "职业石碑", "color": Color(0.41, 0.67, 0.36)},
			{"id": "mage", "kind": "profession", "pos": Vector2(415, 125), "name": "法师职业石碑", "category": "职业石碑", "color": Color(0.43, 0.52, 0.82)},
			{"id": "dummy", "kind": "facility", "pos": Vector2(300, 205), "name": "训练木桩", "category": "训练"},
		],
		"unknowns": [],
	}

	regions["east_gate"] = {
		"id": "east_gate",
		"name": "灰杉村东门",
		"bounds": Rect2(0, 0, 800, 360),
		"local_width": 400.0,
		"base": "land",
		"terrain_texture": "res://graphics/ui/minimap/east_gate.png",
		"land": [
			PackedVector2Array([Vector2(8, 8), Vector2(792, 8), Vector2(792, 352), Vector2(8, 352)]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(55, 180), Vector2(735, 180)]), "width": 22.0},
		],
		"blocks": [],
		"exits": [
			{"id": "village", "kind": "exit", "pos": Vector2(55, 180), "name": "返回灰杉村", "category": "区域出口"},
			{"id": "route_110", "kind": "exit", "pos": Vector2(735, 180), "name": "110 · 灰鹿古道", "category": "区域出口"},
		],
		"safes": [
			{"id": "gate", "kind": "safe", "pos": Vector2(105, 180), "name": "东门集结处", "category": "存档 / 休整", "radius": 30.0},
		],
		"danger_rects": [
			{"rect": Rect2(590, 50, 190, 260), "flag": "village_attack_started", "clear_flag": "east_gate_cleared"},
		],
	}

	regions["route_101"] = _road_region(
		"route_101", "101 · 神谕山径", Rect2(0, 0, 960, 540),
		[{"pts": PackedVector2Array([Vector2(480, 0), Vector2(480, 540)]), "width": 28.0}],
		[
			{"id": "south", "kind": "exit", "pos": Vector2(480, 516), "name": "灰杉村", "category": "区域出口"},
			{"id": "north", "kind": "exit", "pos": Vector2(480, 24), "name": "神谕山谷", "category": "区域出口"},
		],
		Vector2(480, 210),
		"山径歇脚处",
		[{"id": "stele", "kind": "facility", "pos": Vector2(558, 300), "name": "山径石碑", "category": "设施"}],
		[{"pos": Vector2(345, 82), "name": "未知地点"}],
	)
	regions["route_101"]["terrain_texture"] = "res://graphics/ui/minimap/route_101.png"
	regions["route_101"]["land"] = [
		PackedVector2Array([Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532)]),
	]
	regions["route_101"]["water"] = [
		PackedVector2Array([Vector2(20, 200), Vector2(462, 200), Vector2(462, 340), Vector2(20, 340)]),
	]
	regions["route_101"]["roads"] = [
		{"pts": PackedVector2Array([Vector2(480, 0), Vector2(480, 540)]), "width": 26.0},
	]
	regions["route_101"]["blocks"] = []
	regions["route_101"]["exits"] = [
		{"id": "south", "kind": "exit", "pos": Vector2(480, 440), "name": "灰杉村", "category": "区域出口"},
		{"id": "north", "kind": "exit", "pos": Vector2(480, 88), "name": "神谕山谷", "category": "区域出口"},
	]

	regions["sacred_valley"] = {
		"id": "sacred_valley",
		"name": "神谕山谷",
		"bounds": Rect2(0, 0, 960, 540),
		"local_width": 380.0,
		"base": "land",
		"terrain_texture": "res://graphics/ui/minimap/sacred_valley.png",
		"land": [
			PackedVector2Array([
				Vector2(8, 120), Vector2(200, 60), Vector2(500, 60), Vector2(700, 120),
				Vector2(952, 120), Vector2(952, 420), Vector2(700, 480), Vector2(300, 480), Vector2(8, 420),
			]),
		],
		"water": [
			PackedVector2Array([Vector2(560, 150), Vector2(860, 150), Vector2(860, 360), Vector2(560, 360)]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(470, 520), Vector2(480, 300), Vector2(700, 280)]), "width": 18.0},
		],
		"blocks": [],
		"exits": [
			{"id": "south", "kind": "exit", "pos": Vector2(470, 520), "name": "南门 · 101 · 神谕山径", "category": "区域出口"},
		],
		"safes": [],
		"facilities": [
			{"id": "warrior", "kind": "profession", "pos": Vector2(480, 300), "name": "战士职业石碑", "category": "职业石碑", "color": Color(0.85, 0.38, 0.25)},
			{"id": "ranger", "kind": "profession", "pos": Vector2(700, 180), "name": "游侠职业石碑", "category": "职业石碑", "color": Color(0.41, 0.67, 0.36)},
			{"id": "mage", "kind": "profession", "pos": Vector2(700, 370), "name": "法师职业石碑", "category": "职业石碑", "color": Color(0.43, 0.52, 0.82)},
			{"id": "altar", "kind": "facility", "pos": Vector2(760, 296), "name": "山谷祭坛", "category": "设施"},
		],
		"unknowns": [
			{"pos": Vector2(230, 432), "name": "未知地点"},
		],
		"encounter_anchor": Vector2(480, 280),
	}

	regions["route_110"] = _road_region(
		"route_110", "110 · 灰鹿古道", Rect2(0, 0, 960, 540),
		[{"pts": PackedVector2Array([Vector2(0, 300), Vector2(960, 300)]), "width": 30.0}],
		[
			{"id": "west", "kind": "exit", "pos": Vector2(24, 300), "name": "灰杉村", "category": "区域出口"},
			{"id": "east", "kind": "exit", "pos": Vector2(936, 300), "name": "白鹿镇", "category": "区域出口"},
		],
		Vector2(560, 140),
		"古道休整点",
		[
			{"id": "deer_stone", "kind": "facility", "pos": Vector2(220, 126), "name": "古道鹿石", "category": "地标"},
			{"id": "rest_stop", "kind": "facility", "pos": Vector2(550, 120), "name": "古道歇脚亭", "category": "补给"},
		],
		[{"pos": Vector2(760, 116), "name": "未知地点"}],
	)
	regions["route_110"]["terrain_texture"] = "res://graphics/ui/minimap/route_110.png"
	regions["route_110"]["land"] = [
		PackedVector2Array([Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532)]),
	]
	regions["route_110"]["water"] = [
		PackedVector2Array([Vector2(450, 0), Vector2(506, 0), Vector2(506, 248), Vector2(450, 248)]),
		PackedVector2Array([Vector2(450, 352), Vector2(506, 352), Vector2(506, 540), Vector2(450, 540)]),
	]
	regions["route_110"]["roads"] = [
		{"pts": PackedVector2Array([Vector2(0, 300), Vector2(960, 300)]), "width": 28.0},
	]
	regions["route_110"]["blocks"] = []
	regions["route_110"]["encounter_anchor"] = Vector2(610, 316)

	regions["white_deer_town"] = {
		"id": "white_deer_town",
		"name": "白鹿镇",
		"bounds": Rect2(0, 0, 960, 540),
		"local_width": 360.0,
		"base": "land",
		"terrain_texture": "res://graphics/ui/minimap/white_deer_town.png",
		"land": [
			PackedVector2Array([Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532)]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(0, 300), Vector2(960, 300)]), "width": 24.0},
			{"pts": PackedVector2Array([Vector2(470, 0), Vector2(470, 540)]), "width": 24.0},
		],
		"blocks": [],
		"exits": [
			{"id": "west", "kind": "exit", "pos": Vector2(24, 300), "name": "110 · 灰鹿古道", "category": "区域出口"},
			{"id": "north", "kind": "exit", "pos": Vector2(470, 24), "name": "130 · 失誓朝圣路", "category": "区域出口"},
			{"id": "south", "kind": "exit", "pos": Vector2(470, 516), "name": "120 · 白桦径", "category": "区域出口"},
			{"id": "east", "kind": "exit", "pos": Vector2(936, 300), "name": "140 · 赤烬驿道", "category": "区域出口"},
		],
		"safes": [
			{"id": "inn", "kind": "safe", "pos": Vector2(188, 122), "arrival": Vector2(188, 166), "name": "白鹿旅店", "category": "存档 / 休整", "radius": 32.0},
			{"id": "plaza", "kind": "safe", "pos": Vector2(470, 300), "name": "白鹿镇广场", "category": "存档 / 休整", "radius": 24.0},
		],
		"facilities": [
			{"id": "guild", "kind": "facility", "pos": Vector2(690, 214), "name": "冒险者公会", "category": "任务 / 转职", "complete_flag": "guild_registered"},
			{"id": "forge", "kind": "facility", "pos": Vector2(740, 379), "name": "白鹿铁匠铺", "category": "锻造 / 补给"},
			{"id": "shop", "kind": "facility", "pos": Vector2(205, 379), "name": "白鹿药铺", "category": "补给"},
			{"id": "dock", "kind": "dock", "pos": Vector2(860, 455), "name": "白鹿镇码头", "category": "航线"},
		],
		"unknowns": [],
	}

	regions["guild_interior"] = {
		"id": "guild_interior",
		"name": "冒险者公会",
		"bounds": Rect2(0, 0, 480, 272),
		"local_width": 320.0,
		"base": "interior",
		"land_rects": [
			Rect2(16, 80, 448, 160),
			Rect2(228, 240, 24, 30),
		],
		"roads": [],
		"blocks": [
			Rect2(224, 112, 112, 32), Rect2(224, 80, 32, 32), Rect2(256, 64, 32, 32),
			Rect2(60, 86, 48, 10), Rect2(110, 84, 64, 20), Rect2(400, 74, 64, 34),
			Rect2(172, 182, 48, 36),
		],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(240, 246), "name": "白鹿镇", "category": "区域出口"},
		],
		"safes": [
			{"id": "supply", "kind": "safe", "pos": Vector2(440, 212), "name": "补给角", "category": "存档 / 休整", "radius": 28.0},
		],
		"facilities": [
			{"id": "mira", "kind": "facility", "pos": Vector2(292, 126), "name": "公会接待员 · 米拉", "category": "任务 / 转职", "complete_flag": "guild_registered"},
			{"id": "board", "kind": "facility", "pos": Vector2(176, 76), "name": "委托板", "category": "悬赏"},
		],
		"unknowns": [],
	}

	regions["route_120"] = _road_region(
		"route_120", "120 · 白桦径", Rect2(0, 0, 960, 540),
		[{"pts": PackedVector2Array([Vector2(470, 0), Vector2(470, 540)]), "width": 28.0}],
		[
			{"id": "north", "kind": "exit", "pos": Vector2(470, 24), "name": "白鹿镇", "category": "区域出口"},
			{"id": "south", "kind": "exit", "pos": Vector2(470, 516), "name": "白桦林地", "category": "区域出口"},
		],
		Vector2(720, 300),
		"白桦径营地",
		[
			{"id": "sign", "kind": "facility", "pos": Vector2(560, 270), "name": "白桦径路牌", "category": "设施"},
		],
		[{"pos": Vector2(720, 150), "name": "未知地点"}],
	)
	regions["route_120"]["terrain_texture"] = "res://graphics/ui/minimap/route_120.png"
	regions["route_120"]["land"] = [
		PackedVector2Array([Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532)]),
	]
	regions["route_120"]["water"] = [
		PackedVector2Array([Vector2(177, 0), Vector2(233, 0), Vector2(233, 540), Vector2(177, 540)]),
	]
	regions["route_120"]["roads"] = [
		{"pts": PackedVector2Array([Vector2(470, 0), Vector2(470, 540)]), "width": 26.0},
	]
	regions["route_120"]["blocks"] = []
	regions["route_120"]["encounter_anchor"] = Vector2(470, 270)

	regions["birch_woodland"] = {
		"id": "birch_woodland",
		"name": "白桦林地",
		"bounds": Rect2(-340, -240, 1680, 1820),
		"local_width": 430.0,
		"base": "water",
		"terrain_texture": "res://graphics/ui/minimap/birch_woodland.png",
		"land": [
			PackedVector2Array([
				Vector2(-340, -240), Vector2(880, -240), Vector2(880, 200),
				Vector2(1100, 200), Vector2(1100, 1100), Vector2(820, 1100),
				Vector2(820, 1580), Vector2(120, 1580), Vector2(120, 1300), Vector2(-340, 1300),
			]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(40, 90), Vector2(88, -80), Vector2(300, 300), Vector2(466, 1122), Vector2(520, 1400)]), "width": 22.0},
		],
		"blocks": [Rect2(160, -82, 86, 72), Rect2(164, 1032, 86, 70)],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(88, -128), "name": "返回 120 · 白桦径", "category": "区域出口"},
		],
		"safes": [
			{"id": "camp", "kind": "safe", "pos": Vector2(88, -80), "name": "白桦营地", "category": "存档 / 休整", "radius": 34.0},
			{"id": "outpost", "kind": "safe", "pos": Vector2(200, 1064), "name": "前哨营地", "category": "存档 / 休整", "radius": 34.0},
		],
		"facilities": [
			{"id": "bridge", "kind": "facility", "pos": Vector2(466, 1122), "name": "前哨木桥", "category": "主线设施", "complete_flag": "bridge_repaired"},
			{"id": "stele", "kind": "facility", "pos": Vector2(420, 1370), "name": "林地誓火", "category": "誓火石碑 · 击败莫尔并点燃后锻魂 +1", "flag": "first_stele_lit"},
		],
		"boss": {
			"id": "birch_boss", "pos": Vector2(520, 1400),
			"name": "灰袍守林人 · 莫尔", "defeat_flag": "boss_defeated", "radius": 240.0,
		},
		"arena": Rect2(244, 1274, 556, 302),
		"unknowns": [
			{"pos": Vector2(1180, 1030), "name": "未知地点"},
			{"pos": Vector2(-250, 728), "name": "未知地点"},
		],
		"encounter_anchor": Vector2(280, 480),
	}

	regions["route_130"] = _road_region(
		"route_130", "130 · 失誓朝圣路", Rect2(0, 0, 960, 540),
		[{"pts": PackedVector2Array([Vector2(470, 0), Vector2(470, 540)]), "width": 28.0}],
		[
			{"id": "south", "kind": "exit", "pos": Vector2(470, 516), "name": "白鹿镇", "category": "区域出口"},
			{"id": "north", "kind": "exit", "pos": Vector2(470, 24), "name": "失誓修道院", "category": "区域出口"},
		],
		Vector2(700, 270),
		"朝圣路歇脚处",
		[
			{"id": "waystation", "kind": "facility", "pos": Vector2(670, 262), "name": "朝圣驿站", "category": "设施"},
		],
		[{"pos": Vector2(310, 150), "name": "未知地点"}],
	)
	regions["route_130"]["terrain_texture"] = "res://graphics/ui/minimap/route_130.png"
	regions["route_130"]["land"] = [
		PackedVector2Array([Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532)]),
	]
	regions["route_130"]["roads"] = [
		{"pts": PackedVector2Array([Vector2(470, 0), Vector2(470, 540)]), "width": 26.0},
	]
	regions["route_130"]["blocks"] = []
	regions["route_130"]["exits"] = [
		{"id": "south", "kind": "exit", "pos": Vector2(470, 516), "name": "白鹿镇", "category": "区域出口"},
		{"id": "north", "kind": "exit", "pos": Vector2(470, 82), "name": "失誓修道院", "category": "区域出口"},
	]
	regions["route_130"]["encounter_anchor"] = Vector2(470, 270)

	regions["monastery"] = {
		"id": "monastery",
		"name": "失誓修道院",
		"bounds": Rect2(-300, 0, 2700, 1400),
		"local_width": 680.0,
		"base": "interior",
		"land_rects": [
			Rect2(-300, 384, 348, 960),
			Rect2(376, 64, 1024, 288), Rect2(504, 384, 768, 512),
			Rect2(184, 512, 288, 288), Rect2(1304, 440, 456, 420),
			Rect2(1792, 512, 608, 384), Rect2(288, 928, 1200, 256),
			Rect2(608, 1216, 560, 112),
			Rect2(848, 352, 80, 32), Rect2(848, 896, 80, 32),
			Rect2(848, 1184, 80, 32), Rect2(472, 608, 32, 64),
			Rect2(48, 600, 136, 140), Rect2(1272, 608, 32, 64),
			Rect2(1760, 600, 32, 140),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(888, 96), Vector2(888, 896)]), "width": 10.0, "kind": "carpet"},
			{"pts": PackedVector2Array([Vector2(-280, 680), Vector2(80, 670), Vector2(500, 640), Vector2(888, 640), Vector2(1440, 650), Vector2(1900, 690), Vector2(2100, 720)]), "width": 12.0, "kind": "escort"},
		],
		"water_circles": [
			{"center": Vector2(-160, 820), "radii": Vector2(90, 72)},
		],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(888, 1300), "name": "返回 130 · 失誓朝圣路", "category": "区域出口"},
		],
		"safes": [
			{"id": "checkpoint", "kind": "safe", "pos": Vector2(888, 850), "name": "中殿休整点", "category": "存档 / 休整", "radius": 38.0},
		],
		"facilities": [
			{"id": "chest", "kind": "facility", "pos": Vector2(330, 650), "name": "圣物室", "category": "探索", "visibility": "explored", "complete_flag": "monastery_chest_opened"},
			{"id": "bell", "kind": "facility", "pos": Vector2(1440, 650), "name": "东侧钟楼", "category": "机关", "complete_flag": "monastery_right_seal"},
			{"id": "ilyne", "kind": "facility", "pos": Vector2(-220, 680), "name": "守墓人伊莲", "category": "护送", "complete_flag": "monastery_escort_complete"},
			{"id": "escort_end", "kind": "facility", "pos": Vector2(2100, 720), "name": "钟楼庭院", "category": "护送终点", "complete_flag": "monastery_escort_complete"},
			{"id": "stele", "kind": "facility", "pos": Vector2(888, 110), "name": "誓约誓火", "category": "誓火石碑 · 击败罗兰并点燃后锻魂 +1", "flag": "second_stele_lit"},
		],
		"boss": {
			"id": "roland", "pos": Vector2(888, 230),
			"name": "失誓骑士 · 罗兰", "defeat_flag": "roland_defeated", "radius": 170.0,
		},
		"arena": Rect2(344, 52, 1088, 300),
		"unknowns": [
			{"pos": Vector2(230, 570), "name": "未知地点"},
		],
		"escort_end": Vector2(2100, 720),
	}

	regions["route_140"] = _road_region(
		"route_140", "140 · 赤烬驿道", Rect2(0, 0, 960, 540),
		[{"pts": PackedVector2Array([Vector2(0, 290), Vector2(960, 290)]), "width": 30.0}],
		[
			{"id": "west", "kind": "exit", "pos": Vector2(24, 290), "name": "白鹿镇", "category": "区域出口"},
			{"id": "east", "kind": "exit", "pos": Vector2(936, 290), "name": "赤烬海岸", "category": "区域出口"},
		],
		Vector2(480, 290),
		"驿道歇脚处",
		[
			{"id": "sign", "kind": "facility", "pos": Vector2(330, 250), "name": "赤烬路牌", "category": "设施"},
		],
		[{"pos": Vector2(700, 110), "name": "未知地点"}],
	)
	regions["route_140"]["base"] = "volcano"
	regions["route_140"]["terrain_texture"] = "res://graphics/ui/minimap/route_140.png"
	regions["route_140"]["land"] = [
		PackedVector2Array([Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532)]),
	]
	regions["route_140"]["roads"] = [
		{"pts": PackedVector2Array([Vector2(0, 290), Vector2(960, 290)]), "width": 28.0},
	]
	regions["route_140"]["blocks"] = []
	regions["route_140"]["hazards"] = [
		Rect2(228, 168, 64, 24), Rect2(668, 368, 64, 24),
		Rect2(458, 408, 64, 24), Rect2(768, 168, 64, 24),
	]
	regions["route_140"]["encounter_anchor"] = Vector2(480, 270)

	regions["coast"] = {
		"id": "coast",
		"name": "赤烬海岸",
		"bounds": Rect2(64, 48, 2272, 1728),
		"local_width": 760.0,
		"base": "water",
		"terrain_texture": "res://graphics/ui/minimap/coast.png",
		"land": [
			PackedVector2Array([
				Vector2(64, 48), Vector2(2336, 48), Vector2(2336, 900),
				Vector2(1900, 900), Vector2(1700, 1080), Vector2(1200, 1080),
				Vector2(1000, 1240), Vector2(500, 1240), Vector2(300, 1400), Vector2(64, 1400),
			]),
		],
		"water": [
			PackedVector2Array([Vector2(64, 1400), Vector2(2336, 1400), Vector2(2336, 1776), Vector2(64, 1776)]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(130, 1500), Vector2(240, 1500), Vector2(500, 1300), Vector2(780, 860), Vector2(1150, 700), Vector2(1735, 700), Vector2(2040, 720)]), "width": 22.0},
		],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(152, 1531), "name": "返回 140 · 赤烬驿道", "category": "区域出口"},
			{"id": "wreck", "kind": "exit", "pos": Vector2(950, 1455), "name": "沉船内部", "category": "区域出口"},
			{"id": "lighthouse", "kind": "exit", "pos": Vector2(700, 806), "name": "灯塔灯室", "category": "区域出口"},
		],
		"safes": [
			{"id": "landing", "kind": "safe", "pos": Vector2(240, 1500), "name": "登岸点", "category": "存档 / 休整", "radius": 36.0},
			{"id": "checkpoint", "kind": "safe", "pos": Vector2(780, 860), "name": "海岸中转营地", "category": "存档 / 休整", "radius": 36.0},
		],
		"facilities": [
			{"id": "lighthouse", "kind": "facility", "pos": Vector2(700, 800), "name": "赤烬灯塔", "category": "灯塔", "complete_flag": "coast_lighthouse_lit"},
			{"id": "mirror_cliff", "kind": "mirror", "pos": Vector2(1150, 260), "name": "崖顶铜镜", "category": "镜面机关", "flag": "coast_mirror_cliff"},
			{"id": "mirror_cave", "kind": "mirror", "pos": Vector2(360, 580), "name": "海蚀洞铜镜", "category": "镜面机关", "flag": "coast_mirror_cave"},
			{"id": "mirror_wreck", "kind": "mirror", "pos": Vector2(1035, 1230), "name": "沉船桅杆铜镜", "category": "镜面机关", "flag": "coast_mirror_wreck"},
			{"id": "tide_key", "kind": "key", "pos": Vector2(1450, 850), "name": "潮门钥匙守卫", "category": "机关", "flag": "coast_tide_key"},
			{"id": "tide_gate", "kind": "facility", "pos": Vector2(1735, 700), "name": "龙骨祭坛潮门", "category": "机关"},
			{"id": "stele", "kind": "facility", "pos": Vector2(2040, 470), "name": "海潮誓火", "category": "誓火石碑 · 击败斯卡并点燃后锻魂 +1", "flag": "third_stele_lit"},
		],
		"boss": {
			"id": "ska", "pos": Vector2(2040, 720),
			"name": "赤烬龙裔 · 斯卡", "defeat_flag": "ska_defeated", "radius": 280.0,
		},
		"arena": Rect2(1760, 400, 540, 600),
		"unknowns": [
			{"pos": Vector2(1200, 340), "name": "未知地点"},
		],
	}

	regions["lighthouse_interior"] = {
		"id": "lighthouse_interior",
		"name": "灯塔灯室",
		"bounds": Rect2(80, 80, 480, 340),
		"local_width": 320.0,
		"base": "interior",
		"land_rects": [Rect2(120, 100, 400, 280)],
		"exits": [
			{"id": "coast", "kind": "exit", "pos": Vector2(320, 386), "name": "返回赤烬海岸", "category": "区域出口"},
		],
		"safes": [],
		"facilities": [
			{"id": "lens", "kind": "facility", "pos": Vector2(320, 150), "name": "灯塔透镜灯座", "category": "灯塔", "complete_flag": "coast_lighthouse_lit"},
		],
		"unknowns": [],
	}

	regions["wreck_interior"] = {
		"id": "wreck_interior",
		"name": "沉船内部",
		"bounds": Rect2(80, 80, 480, 340),
		"local_width": 320.0,
		"base": "interior",
		"land_rects": [Rect2(100, 100, 440, 280)],
		"exits": [
			{"id": "coast", "kind": "exit", "pos": Vector2(320, 386), "name": "返回赤烬海岸", "category": "区域出口"},
		],
		"safes": [],
		"facilities": [
			{"id": "lens", "kind": "facility", "pos": Vector2(320, 140), "name": "灯塔透镜", "category": "任务物品", "complete_flag": "coast_lens_found"},
		],
		"unknowns": [],
	}

	regions["sea_route"] = {
		"id": "sea_route",
		"name": "外海",
		"bounds": Rect2(0, 0, 7800, 3000),
		"local_width": 1500.0,
		"fog_cell": 128.0,
		"base": "water",
		"land": [],
		"land_circles": [
			{"center": Vector2(300, 1500), "radii": Vector2(190, 118)},
			{"center": Vector2(6600, 2450), "radii": Vector2(250, 155)},
		],
		"reefs": [
			{"center": Vector2(1250, 1650), "radius": 185.0},
			{"center": Vector2(2050, 2210), "radius": 215.0},
			{"center": Vector2(2650, 1040), "radius": 220.0},
			{"center": Vector2(3050, 2240), "radius": 205.0},
			{"center": Vector2(3800, 1540), "radius": 210.0},
			{"center": Vector2(4460, 840), "radius": 195.0},
			{"center": Vector2(4700, 2130), "radius": 220.0},
			{"center": Vector2(5380, 1310), "radius": 205.0},
			{"center": Vector2(5750, 2260), "radius": 215.0},
			{"center": Vector2(6120, 1760), "radius": 160.0},
		],
		"roads": [],
		"exits": [],
		"safes": [],
		"facilities": [],
		"unknowns": [],
	}

	regions["final_island"] = {
		"id": "final_island",
		"name": "烬冠岛",
		"bounds": Rect2(0, 880, 1040, 620),
		"local_width": 620.0,
		"base": "water",
		"land": [],
		"land_circles": [
			{"center": Vector2(520, 1200), "radii": Vector2(490, 280)},
		],
		"blocks": [
			Rect2(306, 1281, 57, 62), Rect2(678, 1267, 55, 62),
			Rect2(359, 1057, 56, 62), Rect2(632, 1036, 56, 62),
			Rect2(262, 1179, 47, 28), Rect2(731, 1193, 47, 28),
			Rect2(416, 1375, 47, 28), Rect2(581, 1361, 47, 28),
		],
		"exits": [],
		"safes": [
			{"id": "landing", "kind": "safe", "pos": Vector2(520, 1410), "name": "登岛点", "category": "存档 / 休整", "radius": 50.0},
		],
		"facilities": [],
		"boss": {
			"id": "valos", "pos": Vector2(520, 1340),
			"name": "赤冠之龙 · 瓦洛斯", "defeat_flag": "valos_defeated", "radius": 220.0,
		},
		"arena": Rect2(60, 960, 920, 500),
		"danger_border": true,
		"unknowns": [],
	}

	var ember: Dictionary = (regions["birch_woodland"] as Dictionary).duplicate(true)
	ember["terrain_texture"] = "res://graphics/ui/minimap/ember_crown_island.png"
	ember["land"] = []
	ember["roads"] = []
	ember["blocks"] = []
	ember["id"] = "ember_crown_island"
	ember["name"] = "烬冠岛"
	ember["base"] = "volcano"
	ember["land_color"] = Color(0.25, 0.16, 0.13)
	ember["exits"] = [
		{"id": "coast", "kind": "exit", "pos": Vector2(200, -60), "name": "返回赤烬海岸", "category": "区域出口"},
	]
	ember["safes"] = [
		{"id": "camp", "kind": "safe", "pos": Vector2(88, -80), "name": "白桦旧营地", "category": "存档 / 休整", "radius": 34.0},
		{"id": "outpost", "kind": "safe", "pos": Vector2(200, 1064), "name": "前哨营地", "category": "存档 / 休整", "radius": 34.0},
	]
	ember["facilities"] = [
		{"id": "bridge", "kind": "facility", "pos": Vector2(466, 1122), "name": "旧誓残碑", "category": "主线设施"},
		{"id": "stele", "kind": "facility", "pos": Vector2(420, 1370), "name": "誓火大门", "category": "主线设施"},
	]
	ember["boss"] = {
		"id": "valos", "pos": Vector2(520, 1400),
		"name": "赤冠之龙 · 瓦洛斯", "defeat_flag": "valos_defeated", "radius": 240.0,
	}
	ember["arena"] = Rect2(244, 1274, 556, 302)
	ember["danger_border"] = true
	ember["unknowns"] = [
		{"pos": Vector2(1180, 1030), "name": "未知地点"},
	]
	regions["ember_crown_island"] = ember
	return regions


func _interior_region(
	region_id: String,
	region_name_value: String,
	bounds: Rect2,
	exit_pos: Vector2,
	safe_pos: Vector2,
	safe_name: String,
) -> Dictionary:
	return {
		"id": region_id,
		"name": region_name_value,
		"bounds": bounds,
		"local_width": 360.0,
		"base": "interior",
		"land_rects": [Rect2(48, 55, 480, 250)],
		"roads": [],
		"blocks": [Rect2(104, 108, 100, 72), Rect2(384, 108, 90, 78)],
		"exits": [
			{"id": "village", "kind": "exit", "pos": exit_pos, "name": "返回灰杉村", "category": "区域出口"},
		],
		"safes": [
			{"id": "rest", "kind": "safe", "pos": safe_pos, "name": safe_name, "category": "存档 / 休整", "radius": 28.0},
		],
		"facilities": [],
		"unknowns": [],
	}


func _road_region(
	region_id: String,
	region_name_value: String,
	bounds: Rect2,
	roads: Array,
	exits: Array,
	safe_pos: Vector2,
	safe_name: String,
	facilities: Array,
	unknowns: Array,
) -> Dictionary:
	return {
		"id": region_id,
		"name": region_name_value,
		"bounds": bounds,
		"local_width": 380.0,
		"base": "land",
		"land": [PackedVector2Array([
			Vector2(8, 8), Vector2(bounds.size.x - 8.0, 8),
			Vector2(bounds.size.x - 8.0, bounds.size.y - 8.0), Vector2(8, bounds.size.y - 8.0),
		])],
		"roads": roads,
		"blocks": [],
		"exits": exits,
		"safes": [
			{"id": "rest", "kind": "safe", "pos": safe_pos, "name": safe_name, "category": "存档 / 休整", "radius": 30.0},
		],
		"facilities": facilities,
		"unknowns": unknowns,
		"encounter_rect": Rect2(32, 32, bounds.size.x - 64.0, bounds.size.y - 64.0),
	}
