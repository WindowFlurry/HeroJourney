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

const SAFE_REGIONS := [
	"grayfir_village", "grayfir_hub", "player_house", "gareth_house",
	"blacksmith", "plaza", "east_gate", "sacred_valley",
	"white_deer_town", "guild_interior", "final_island",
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


func has_region(region_id: String) -> bool:
	return _regions.has(region_id)


func all_region_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in _regions.keys():
		ids.append(str(key))
	ids.sort()
	return ids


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
					marker["active"] = _flag_value(str(marker["flag"]))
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
		if defeat_flag.is_empty() or not _flag_value(defeat_flag):
			boss["kind"] = "boss"
			boss["active"] = boss_active
			boss["phase"] = int(boss_info.get("phase", 1))
			boss["category"] = "Boss / 危险区"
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
		var marker_key := prefix + str(marker.get("id", ""))
		marker["is_last_safe"] = Global.last_safe_marker == marker_key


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


func objective_for(region_id: String, _player_pos: Vector2) -> Dictionary:
	match region_id:
		"grayfir_village":
			if not Global.gareth_talked:
				return _objective(Vector2(385, 270), "加雷斯爵士")
			if Global.profession.is_empty():
				return _objective(Vector2(300, 24), "北门 · 101 神谕山径")
			if not Global.tutorial_attack_done or not Global.tutorial_weapon_skill_done:
				return _objective(Vector2(646, 318), "训练木桩")
			if not Global.prologue_chest_opened:
				return _objective(Vector2(760, 300), "新手补给箱")
			return _objective(Vector2(910, 304), "东门 · 110 灰鹿古道")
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
				return _objective(Vector2(705, 180), "110 灰鹿古道")
			return _objective(Vector2(735, 180), "东门防线")
		"route_101":
			return _objective(Vector2(480, 40), "神谕山谷")
		"sacred_valley":
			if Global.profession.is_empty():
				return _objective(Vector2(590, 286), "职业石碑")
			return _objective(Vector2(470, 520), "101 神谕山径")
		"route_110":
			return _objective(Vector2(915, 300), "白鹿镇")
		"white_deer_town":
			return _white_deer_objective()
		"guild_interior":
			if not Global.guild_registered:
				return _objective(Vector2(292, 126), "公会接待员 · 米拉")
			if QuestSystem.guardian_completed_count() >= 3 and not Global.final_route_unlocked:
				return _objective(Vector2(292, 126), "公会接待员 · 米拉")
			return _objective(Vector2(240, 230), "离开冒险者公会")
		"route_120":
			if Global.first_stele_lit:
				return _objective(Vector2(470, 24), "白鹿镇")
			return _objective(Vector2(470, 516), "白桦林地")
		"birch_woodland":
			return _birch_objective()
		"route_130":
			if Global.second_stele_lit:
				return _objective(Vector2(470, 500), "白鹿镇")
			return _objective(Vector2(470, 64), "失誓修道院")
		"monastery":
			return _monastery_objective()
		"route_140":
			if Global.third_stele_lit:
				return _objective(Vector2(24, 290), "白鹿镇")
			return _objective(Vector2(936, 290), "赤烬海岸")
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
			return _objective(Vector2(6600, 2450), "最终岛")
		"final_island":
			if not Global.valos_defeated:
				return _objective(Vector2(520, 1340), "赤冠之龙 · 瓦洛斯")
			return _objective(Vector2(520, 1410), "登岛点")
		"ember_crown_island":
			if Global.valos_defeated:
				return _objective(Vector2(200, -60), "返回赤烬海岸")
			if not Global.bridge_repaired:
				return _objective(Vector2(466, 1122), "前哨木桥")
			return _objective(Vector2(520, 1400), "赤冠之龙 · 瓦洛斯")
	return {}


func _white_deer_objective() -> Dictionary:
	if not Global.guild_registered:
		return _objective(Vector2(690, 214), "冒险者公会 · 米拉")
	if Global.valos_defeated or Global.all_main_completed:
		return _objective(Vector2(690, 214), "冒险者公会 · 米拉")
	if not Global.first_stele_lit:
		return _objective(Vector2(470, 516), "南门 · 白桦林地")
	if not Global.second_stele_lit:
		return _objective(Vector2(470, 24), "北门 · 失誓修道院")
	if not Global.third_stele_lit:
		return _objective(Vector2(936, 300), "东门 · 赤烬海岸")
	if not Global.final_route_unlocked:
		return _objective(Vector2(690, 214), "冒险者公会 · 米拉")
	return _objective(Vector2(860, 455), "白鹿镇码头")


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
	return _objective(Vector2(40, 90), "返回白鹿镇")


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
	return _objective(Vector2(630, 1240), "返回白鹿镇")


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
	return _objective(Vector2(130, 1500), "返回白鹿镇")


func _objective(pos: Vector2, label: String) -> Dictionary:
	return {
		"id": "objective",
		"kind": "objective",
		"pos": pos,
		"name": label,
		"category": "主线目标",
	}


func _build_regions() -> Dictionary:
	var regions := {}
	regions["grayfir_village"] = {
		"id": "grayfir_village",
		"name": "灰杉村",
		"bounds": Rect2(0, 0, 960, 540),
		"local_width": 360.0,
		"base": "land",
		"land": [PackedVector2Array([
			Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532),
		])],
		"roads": [
			{"pts": PackedVector2Array([Vector2(300, 20), Vector2(300, 140), Vector2(360, 250), Vector2(700, 300), Vector2(946, 304)]), "width": 22.0},
			{"pts": PackedVector2Array([Vector2(360, 250), Vector2(168, 250), Vector2(168, 302)]), "width": 15.0},
			{"pts": PackedVector2Array([Vector2(360, 250), Vector2(420, 370), Vector2(435, 406)]), "width": 15.0},
			{"pts": PackedVector2Array([Vector2(360, 250), Vector2(560, 250), Vector2(740, 215)]), "width": 14.0},
			{"pts": PackedVector2Array([Vector2(560, 250), Vector2(620, 305)]), "width": 12.0},
		],
		"blocks": [
			Rect2(92, 200, 150, 92),
			Rect2(300, 150, 170, 91),
			Rect2(360, 374, 150, 82),
			Rect2(650, 160, 178, 96),
		],
		"exits": [
			{"id": "north", "kind": "exit", "pos": Vector2(300, 24), "name": "北门 · 101 神谕山径", "category": "区域出口"},
			{"id": "east", "kind": "exit", "pos": Vector2(946, 304), "name": "东门 · 110 灰鹿古道", "category": "区域出口"},
		],
		"safes": [
			{"id": "home", "kind": "safe", "pos": Vector2(167, 246), "name": "主角住宅", "category": "存档 / 休整", "radius": 95.0},
			{"id": "plaza_fire", "kind": "safe", "pos": Vector2(560, 249), "name": "广场篝火", "category": "存档 / 休整", "radius": 28.0},
		],
		"facilities": [
			{"id": "gareth", "kind": "facility", "pos": Vector2(385, 270), "name": "加雷斯爵士", "category": "任务"},
			{"id": "smith", "kind": "facility", "pos": Vector2(435, 419), "name": "铁匠铺 · 奥托", "category": "补给"},
			{"id": "shop", "kind": "facility", "pos": Vector2(739, 208), "name": "村庄商店", "category": "补给"},
			{"id": "dummy", "kind": "facility", "pos": Vector2(646, 318), "name": "训练木桩", "category": "训练"},
			{"id": "chest", "kind": "facility", "pos": Vector2(760, 300), "name": "新手补给箱", "category": "补给"},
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
		"land": [PackedVector2Array([
			Vector2(8, 8), Vector2(692, 8), Vector2(692, 442), Vector2(8, 442),
		])],
		"roads": [
			{"pts": PackedVector2Array([Vector2(160, 400), Vector2(305, 300), Vector2(350, 120), Vector2(555, 240), Vector2(660, 330)]), "width": 22.0},
		],
		"blocks": [
			Rect2(70, 110, 150, 120), Rect2(520, 100, 110, 120),
			Rect2(290, 30, 120, 78), Rect2(70, 300, 100, 100),
		],
		"exits": [
			{"id": "home", "kind": "exit", "pos": Vector2(145, 240), "name": "玩家住宅", "category": "区域出口"},
			{"id": "gareth", "kind": "exit", "pos": Vector2(560, 240), "name": "加雷斯的屋子", "category": "区域出口"},
			{"id": "plaza", "kind": "exit", "pos": Vector2(350, 90), "name": "中央广场", "category": "区域出口"},
			{"id": "smith", "kind": "exit", "pos": Vector2(165, 390), "name": "铁匠铺", "category": "区域出口"},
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
		{"id": "gareth", "kind": "facility", "pos": Vector2(238, 155), "name": "加雷斯爵士", "category": "任务"},
	]
	regions["blacksmith"] = _interior_region(
		"blacksmith", "铁匠铺", Rect2(0, 0, 576, 360), Vector2(425, 318), Vector2(295, 206), "铁匠铺补给点"
	)
	regions["blacksmith"]["facilities"] = [
		{"id": "otto", "kind": "facility", "pos": Vector2(180, 150), "name": "铁匠 · 奥托", "category": "补给"},
		{"id": "chest", "kind": "facility", "pos": Vector2(295, 206), "name": "补给箱", "category": "补给"},
	]

	regions["plaza"] = {
		"id": "plaza",
		"name": "中央广场",
		"bounds": Rect2(0, 0, 600, 360),
		"local_width": 360.0,
		"base": "interior",
		"land_rects": [Rect2(28, 26, 544, 286)],
		"roads": [
			{"pts": PackedVector2Array([Vector2(300, 330), Vector2(300, 210), Vector2(300, 120)]), "width": 24.0},
			{"pts": PackedVector2Array([Vector2(185, 125), Vector2(300, 153), Vector2(415, 125)]), "width": 12.0},
		],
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
		"land": [PackedVector2Array([
			Vector2(8, 8), Vector2(792, 8), Vector2(792, 352), Vector2(8, 352),
		])],
		"roads": [
			{"pts": PackedVector2Array([Vector2(55, 180), Vector2(420, 180), Vector2(750, 180)]), "width": 28.0},
		],
		"blocks": [Rect2(650, 40, 26, 280)],
		"exits": [
			{"id": "village", "kind": "exit", "pos": Vector2(55, 180), "name": "返回灰杉村", "category": "区域出口"},
			{"id": "route_110", "kind": "exit", "pos": Vector2(745, 180), "name": "110 灰鹿古道", "category": "区域出口"},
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
	regions["route_101"]["roads"].append(
		{"pts": PackedVector2Array([Vector2(480, 220), Vector2(558, 300)]), "width": 12.0}
	)

	regions["sacred_valley"] = {
		"id": "sacred_valley",
		"name": "神谕山谷",
		"bounds": Rect2(0, 0, 960, 540),
		"local_width": 380.0,
		"base": "land",
		"land": [PackedVector2Array([
			Vector2(40, 34), Vector2(280, 18), Vector2(520, 40), Vector2(760, 22),
			Vector2(926, 82), Vector2(940, 260), Vector2(910, 430), Vector2(760, 520),
			Vector2(520, 532), Vector2(250, 516), Vector2(72, 446), Vector2(24, 260),
		])],
		"water": [PackedVector2Array([
			Vector2(570, 274), Vector2(610, 254), Vector2(658, 260), Vector2(688, 286),
			Vector2(686, 318), Vector2(650, 340), Vector2(600, 336), Vector2(570, 312),
		])],
		"roads": [
			{"pts": PackedVector2Array([Vector2(470, 534), Vector2(470, 360), Vector2(480, 300), Vector2(700, 180)]), "width": 24.0},
			{"pts": PackedVector2Array([Vector2(480, 300), Vector2(600, 288), Vector2(700, 370)]), "width": 18.0},
			{"pts": PackedVector2Array([Vector2(480, 300), Vector2(760, 296)]), "width": 18.0},
			{"pts": PackedVector2Array([Vector2(835, 40), Vector2(825, 250), Vector2(835, 520)]), "width": 20.0, "kind": "water"},
		],
		"blocks": [Rect2(760, 250, 90, 88), Rect2(540, 166, 20, 180)],
		"exits": [
			{"id": "south", "kind": "exit", "pos": Vector2(470, 520), "name": "南门 · 101 神谕山径", "category": "区域出口"},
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
	regions["route_110"]["roads"].append_array([
		{"pts": PackedVector2Array([Vector2(478, 0), Vector2(478, 248)]), "width": 54.0, "kind": "water"},
		{"pts": PackedVector2Array([Vector2(478, 352), Vector2(478, 540)]), "width": 54.0, "kind": "water"},
	])
	regions["route_110"]["encounter_anchor"] = Vector2(610, 316)

	regions["white_deer_town"] = {
		"id": "white_deer_town",
		"name": "白鹿镇",
		"bounds": Rect2(0, 0, 960, 540),
		"local_width": 360.0,
		"base": "land",
		"land": [PackedVector2Array([
			Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532),
		])],
		"roads": [
			{"pts": PackedVector2Array([Vector2(0, 300), Vector2(470, 300), Vector2(960, 300)]), "width": 30.0},
			{"pts": PackedVector2Array([Vector2(470, 0), Vector2(470, 540)]), "width": 28.0},
			{"pts": PackedVector2Array([Vector2(470, 300), Vector2(690, 214)]), "width": 16.0},
			{"pts": PackedVector2Array([Vector2(470, 300), Vector2(860, 455)]), "width": 16.0},
		],
		"blocks": [
			Rect2(100, 82, 175, 69), Rect2(335, 80, 160, 72), Rect2(610, 82, 220, 72),
			Rect2(120, 350, 170, 58), Rect2(650, 350, 180, 58),
		],
		"exits": [
			{"id": "west", "kind": "exit", "pos": Vector2(24, 300), "name": "110 灰鹿古道", "category": "区域出口"},
			{"id": "north", "kind": "exit", "pos": Vector2(470, 24), "name": "130 失誓朝圣路", "category": "区域出口"},
			{"id": "south", "kind": "exit", "pos": Vector2(470, 516), "name": "120 白桦径", "category": "区域出口"},
			{"id": "east", "kind": "exit", "pos": Vector2(936, 300), "name": "140 赤烬驿道", "category": "区域出口"},
		],
		"safes": [
			{"id": "inn", "kind": "safe", "pos": Vector2(188, 122), "name": "白鹿旅店", "category": "存档 / 休整", "radius": 32.0},
			{"id": "plaza", "kind": "safe", "pos": Vector2(470, 300), "name": "白鹿镇广场", "category": "存档 / 休整", "radius": 24.0},
		],
		"facilities": [
			{"id": "guild", "kind": "facility", "pos": Vector2(690, 214), "name": "冒险者公会", "category": "任务 / 转职"},
			{"id": "forge", "kind": "facility", "pos": Vector2(740, 379), "name": "白鹿铁匠铺", "category": "锻造 / 补给"},
			{"id": "shop", "kind": "facility", "pos": Vector2(205, 379), "name": "白鹿药铺", "category": "补给"},
			{"id": "church", "kind": "facility", "pos": Vector2(415, 154), "name": "白鹿教堂", "category": "设施"},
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
		"land_rects": [Rect2(20, 34, 440, 214)],
		"roads": [
			{"pts": PackedVector2Array([Vector2(240, 248), Vector2(240, 178), Vector2(292, 126)]), "width": 18.0},
		],
		"blocks": [Rect2(34, 86, 210, 96), Rect2(366, 166, 94, 72)],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(240, 246), "name": "白鹿镇", "category": "区域出口"},
		],
		"safes": [
			{"id": "supply", "kind": "safe", "pos": Vector2(440, 212), "name": "补给角", "category": "存档 / 休整", "radius": 28.0},
		],
		"facilities": [
			{"id": "mira", "kind": "facility", "pos": Vector2(292, 126), "name": "公会接待员 · 米拉", "category": "任务 / 转职"},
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
	regions["route_120"]["roads"].append(
		{"pts": PackedVector2Array([Vector2(205, 0), Vector2(205, 540)]), "width": 54.0, "kind": "water"}
	)
	regions["route_120"]["encounter_anchor"] = Vector2(470, 270)

	regions["birch_woodland"] = {
		"id": "birch_woodland",
		"name": "白桦林地",
		"bounds": Rect2(-340, -240, 1680, 1820),
		"local_width": 430.0,
		"base": "water",
		"land": [
			PackedVector2Array([
				Vector2(-330, -230), Vector2(540, -230), Vector2(558, 424),
				Vector2(690, 460), Vector2(584, 628), Vector2(560, 1228),
				Vector2(-40, 1228), Vector2(-158, 820), Vector2(-330, 560),
			]),
			PackedVector2Array([
				Vector2(560, 470), Vector2(1330, 470), Vector2(1330, 1230), Vector2(560, 1230),
			]),
			PackedVector2Array([
				Vector2(246, 1384), Vector2(302, 1316), Vector2(430, 1276),
				Vector2(610, 1276), Vector2(738, 1316), Vector2(798, 1408),
				Vector2(748, 1512), Vector2(612, 1564), Vector2(430, 1564),
				Vector2(292, 1512),
			]),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(88, -80), Vector2(190, 115), Vector2(395, 300), Vector2(520, 520), Vector2(520, 900), Vector2(466, 1122)]), "width": 28.0},
			{"pts": PackedVector2Array([Vector2(466, 1122), Vector2(466, 1300)]), "width": 18.0, "kind": "bridge"},
			{"pts": PackedVector2Array([Vector2(466, 1300), Vector2(520, 1400)]), "width": 16.0},
			{"pts": PackedVector2Array([Vector2(600, 640), Vector2(800, 840), Vector2(1000, 930), Vector2(1180, 1030)]), "width": 20.0},
		],
		"blocks": [Rect2(160, -82, 86, 72), Rect2(164, 1032, 86, 70)],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(40, 90), "name": "返回白鹿镇 · 120 白桦径", "category": "区域出口"},
		],
		"safes": [
			{"id": "camp", "kind": "safe", "pos": Vector2(88, -80), "name": "白桦营地", "category": "存档 / 休整", "radius": 34.0},
			{"id": "outpost", "kind": "safe", "pos": Vector2(200, 1064), "name": "前哨营地", "category": "存档 / 休整", "radius": 34.0},
		],
		"facilities": [
			{"id": "bridge", "kind": "facility", "pos": Vector2(466, 1122), "name": "前哨木桥", "category": "主线设施"},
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
	regions["route_130"]["encounter_anchor"] = Vector2(470, 270)

	regions["monastery"] = {
		"id": "monastery",
		"name": "失誓修道院",
		"bounds": Rect2(-300, 0, 2700, 1400),
		"local_width": 680.0,
		"base": "interior",
		"land_rects": [
			Rect2(608, 1216, 560, 112), Rect2(288, 928, 1200, 256),
			Rect2(376, 64, 1024, 288), Rect2(504, 384, 768, 512),
			Rect2(184, 512, 288, 288), Rect2(1304, 512, 288, 288),
			Rect2(1272, 440, 520, 420), Rect2(-300, 384, 348, 960),
			Rect2(1792, 384, 608, 800),
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(888, 1230), Vector2(888, 850), Vector2(888, 368), Vector2(888, 110)]), "width": 26.0},
			{"pts": PackedVector2Array([Vector2(-280, 680), Vector2(80, 670), Vector2(500, 640), Vector2(888, 640), Vector2(1440, 650), Vector2(1900, 690), Vector2(2100, 720)]), "width": 12.0, "kind": "escort"},
		],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(630, 1240), "name": "返回白鹿镇 · 130 失誓朝圣路", "category": "区域出口"},
		],
		"safes": [
			{"id": "checkpoint", "kind": "safe", "pos": Vector2(888, 850), "name": "中殿休整点", "category": "存档 / 休整", "radius": 38.0},
		],
		"facilities": [
			{"id": "chest", "kind": "facility", "pos": Vector2(330, 650), "name": "圣物室", "category": "探索", "visibility": "explored"},
			{"id": "bell", "kind": "facility", "pos": Vector2(1440, 650), "name": "东侧钟楼", "category": "机关"},
			{"id": "ilyne", "kind": "facility", "pos": Vector2(-220, 680), "name": "守墓人伊莲", "category": "护送"},
			{"id": "escort_end", "kind": "facility", "pos": Vector2(2100, 720), "name": "钟楼庭院", "category": "护送终点"},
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
	regions["route_140"]["land"] = [PackedVector2Array([
		Vector2(8, 8), Vector2(952, 8), Vector2(952, 532), Vector2(8, 532),
	])]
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
		"land": [PackedVector2Array([
			Vector2(64, 48), Vector2(2336, 48), Vector2(2336, 1380),
			Vector2(2040, 1420), Vector2(1760, 1460), Vector2(1260, 1460),
			Vector2(920, 1560), Vector2(520, 1580), Vector2(64, 1580),
		])],
		"water": [PackedVector2Array([
			Vector2(64, 1580), Vector2(2336, 1580), Vector2(2336, 1776), Vector2(64, 1776),
		])],
		"roads": [
			{"pts": PackedVector2Array([Vector2(240, 1500), Vector2(500, 1080), Vector2(780, 860), Vector2(1100, 740), Vector2(1450, 850), Vector2(1730, 700), Vector2(2040, 720)]), "width": 24.0},
			{"pts": PackedVector2Array([Vector2(780, 860), Vector2(700, 806)]), "width": 16.0},
			{"pts": PackedVector2Array([Vector2(1100, 740), Vector2(1150, 260)]), "width": 18.0},
			{"pts": PackedVector2Array([Vector2(780, 860), Vector2(360, 580)]), "width": 16.0},
			{"pts": PackedVector2Array([Vector2(780, 860), Vector2(950, 1230), Vector2(950, 1455)]), "width": 18.0},
		],
		"exits": [
			{"id": "town", "kind": "exit", "pos": Vector2(130, 1500), "name": "返回白鹿镇 · 140 赤烬驿道", "category": "区域出口"},
			{"id": "wreck", "kind": "exit", "pos": Vector2(950, 1455), "name": "沉船内部", "category": "区域出口"},
			{"id": "lighthouse", "kind": "exit", "pos": Vector2(700, 806), "name": "灯塔灯室", "category": "区域出口"},
		],
		"safes": [
			{"id": "landing", "kind": "safe", "pos": Vector2(240, 1500), "name": "登岸点", "category": "存档 / 休整", "radius": 36.0},
			{"id": "checkpoint", "kind": "safe", "pos": Vector2(780, 860), "name": "海岸中转营地", "category": "存档 / 休整", "radius": 36.0},
		],
		"facilities": [
			{"id": "lighthouse", "kind": "facility", "pos": Vector2(700, 800), "name": "赤烬灯塔", "category": "灯塔"},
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
			{"id": "lens", "kind": "facility", "pos": Vector2(320, 150), "name": "灯塔透镜灯座", "category": "灯塔"},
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
			{"id": "lens", "kind": "facility", "pos": Vector2(320, 140), "name": "灯塔透镜", "category": "任务物品"},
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
			{"center": Vector2(300, 1500), "radii": Vector2(190, 140)},
			{"center": Vector2(6600, 2450), "radii": Vector2(250, 155)},
		],
		"reefs": [
			{"center": Vector2(1250, 1650), "radius": 110.0},
			{"center": Vector2(2050, 2210), "radius": 125.0},
			{"center": Vector2(2650, 1040), "radius": 125.0},
			{"center": Vector2(3050, 2240), "radius": 118.0},
			{"center": Vector2(3800, 1540), "radius": 122.0},
			{"center": Vector2(4460, 840), "radius": 112.0},
			{"center": Vector2(4700, 2130), "radius": 126.0},
			{"center": Vector2(5380, 1310), "radius": 118.0},
			{"center": Vector2(5750, 2260), "radius": 124.0},
			{"center": Vector2(6120, 1760), "radius": 96.0},
		],
		"roads": [
			{"pts": PackedVector2Array([Vector2(300, 1500), Vector2(6600, 2450)]), "width": 10.0, "kind": "route"},
		],
		"exits": [
			{"id": "start", "kind": "exit", "pos": Vector2(300, 1500), "name": "主岛码头", "category": "航路起点"},
			{"id": "final", "kind": "exit", "pos": Vector2(6600, 2450), "name": "最终岛", "category": "航路终点"},
		],
		"safes": [
			{"id": "start", "kind": "safe", "pos": Vector2(300, 1500), "name": "航行起点", "category": "存档 / 休整", "radius": 120.0},
		],
		"facilities": [],
		"unknowns": [],
	}

	regions["final_island"] = {
		"id": "final_island",
		"name": "最终岛",
		"bounds": Rect2(0, 880, 1040, 620),
		"local_width": 620.0,
		"base": "water",
		"land": [],
		"land_circles": [
			{"center": Vector2(520, 1200), "radii": Vector2(490, 280)},
		],
		"blocks": [
			Rect2(250, 1128, 56, 54), Rect2(700, 1112, 56, 54),
			Rect2(360, 1030, 48, 46), Rect2(704, 1010, 48, 46),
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
		"roads": [
			{"pts": PackedVector2Array([exit_pos, Vector2(safe_pos.x, safe_pos.y + 36.0)]), "width": 18.0},
		],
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
