extends Node

const LEVEL_NAMES := ["I", "II", "III", "IV", "V", "VI"]
const LEVEL_TITLES := ["见习委托", "青铜委托", "白银委托", "黄金委托", "秘银委托", "龙冠委托"]

const REWARDS := {
	0: {"normal": 18, "elite": 35},
	1: {"normal": 24, "elite": 45},
	2: {"normal": 32, "elite": 58},
	3: {"normal": 40, "elite": 70},
	4: {"normal": 50, "elite": 85},
	5: {"normal": 62, "elite": 100},
}

const REGIONS := {
	"route_101": {"name": "101 神谕山径", "scene": "res://scenes/maps/route_101_overworld.tscn"},
	"route_110": {"name": "110 灰鹿古道", "scene": "res://scenes/maps/route_110_overworld.tscn"},
	"route_120": {"name": "120 白桦径", "scene": "res://scenes/maps/route_120_overworld.tscn"},
	"route_130": {"name": "130 失誓朝圣路", "scene": "res://scenes/maps/route_130_overworld.tscn"},
	"route_140": {"name": "140 赤烬驿道", "scene": "res://scenes/maps/route_140_overworld.tscn"},
}

const TEMPLATES := {
	"R110_BOAR_N": {
		"title": "草甸拱猪清剿",
		"region_id": "route_110",
		"target_id": "road_boar",
		"kind": "normal",
		"level_index": 0,
		"normal_kills": 4,
		"elite_id": "",
		"reward": 18,
		"min_region_unlock": "route_110",
		"enabled": true,
	},
	"R110_HEN_N": {
		"title": "麦穗地驱赶",
		"region_id": "route_110",
		"target_id": "road_hen",
		"kind": "normal",
		"level_index": 0,
		"normal_kills": 3,
		"elite_id": "",
		"reward": 18,
		"min_region_unlock": "route_110",
		"enabled": true,
	},
	"R110_HARE_N": {
		"title": "旧鹿道追兔",
		"region_id": "route_110",
		"target_id": "road_hare",
		"kind": "normal",
		"level_index": 1,
		"normal_kills": 4,
		"elite_id": "",
		"reward": 24,
		"min_region_unlock": "route_110",
		"enabled": true,
	},
	"R101_RUBBLE_N": {
		"title": "山径碎石清理",
		"region_id": "route_101",
		"target_id": "road_rubble",
		"kind": "normal",
		"level_index": 1,
		"normal_kills": 4,
		"elite_id": "",
		"reward": 24,
		"min_region_unlock": "route_101",
		"enabled": true,
	},
	"R101_SNAIL_N": {
		"title": "碑苔蜗驱除",
		"region_id": "route_101",
		"target_id": "road_snail",
		"kind": "normal",
		"level_index": 1,
		"normal_kills": 3,
		"elite_id": "",
		"reward": 24,
		"min_region_unlock": "route_101",
		"enabled": true,
	},
	"R101_GOAT_E": {
		"title": "岩脊山羊猎杀",
		"region_id": "route_101",
		"target_id": "road_goat",
		"kind": "elite",
		"level_index": 2,
		"normal_kills": 7,
		"elite_id": "road_goat_elite",
		"reward": 58,
		"min_region_unlock": "route_101",
		"enabled": true,
	},
	"R120_SHROOM_N": {
		"title": "林下孢伞清理",
		"region_id": "route_120",
		"target_id": "road_shroom",
		"kind": "normal",
		"level_index": 1,
		"normal_kills": 4,
		"elite_id": "",
		"reward": 24,
		"min_region_unlock": "route_120",
		"enabled": true,
	},
	"R120_CHAMELEON_N": {
		"title": "苔背变色蜥追踪",
		"region_id": "route_120",
		"target_id": "road_chameleon",
		"kind": "normal",
		"level_index": 2,
		"normal_kills": 3,
		"elite_id": "",
		"reward": 32,
		"min_region_unlock": "route_120",
		"enabled": true,
	},
	"R120_STUMP_E": {
		"title": "桦桩精英讨伐",
		"region_id": "route_120",
		"target_id": "road_stump",
		"kind": "elite",
		"level_index": 3,
		"normal_kills": 7,
		"elite_id": "road_stump_elite",
		"reward": 70,
		"min_region_unlock": "route_120",
		"enabled": true,
	},
	"R130_SKULL_N": {
		"title": "弃誓头骨清扫",
		"region_id": "route_130",
		"target_id": "road_skull",
		"kind": "normal",
		"level_index": 2,
		"normal_kills": 4,
		"elite_id": "",
		"reward": 32,
		"min_region_unlock": "route_130",
		"enabled": true,
	},
	"R130_GHOST_N": {
		"title": "破誓游魂调查",
		"region_id": "route_130",
		"target_id": "road_ghost",
		"kind": "normal",
		"level_index": 3,
		"normal_kills": 3,
		"elite_id": "",
		"reward": 40,
		"min_region_unlock": "route_130",
		"enabled": true,
	},
	"R130_CAT_N": {
		"title": "圣像黑猫目击",
		"region_id": "route_130",
		"target_id": "road_cat",
		"kind": "normal",
		"level_index": 3,
		"normal_kills": 3,
		"elite_id": "",
		"reward": 40,
		"min_region_unlock": "route_130",
		"enabled": true,
	},
	"R140_BEE_N": {
		"title": "烬花蜂群驱散",
		"region_id": "route_140",
		"target_id": "road_bee",
		"kind": "normal",
		"level_index": 3,
		"normal_kills": 4,
		"elite_id": "",
		"reward": 40,
		"min_region_unlock": "route_140",
		"enabled": true,
	},
	"R140_DRAKELET_N": {
		"title": "烬巢幼龙警戒",
		"region_id": "route_140",
		"target_id": "road_drakelet",
		"kind": "normal",
		"level_index": 4,
		"normal_kills": 3,
		"elite_id": "",
		"reward": 50,
		"min_region_unlock": "route_140",
		"enabled": true,
	},
	"R140_RHINO_E": {
		"title": "烬皮犀围猎",
		"region_id": "route_140",
		"target_id": "road_rhino",
		"kind": "elite",
		"level_index": 5,
		"normal_kills": 7,
		"elite_id": "road_rhino_elite",
		"reward": 100,
		"min_region_unlock": "route_140",
		"enabled": true,
	},
}

const TARGET_PROFILES := {
	"road_boar": {"name": "草鬃拱猪", "role": "melee", "health": 55, "damage": 10, "speed": 78.0, "attack_range": 34.0, "aggro_radius": 64.0, "activity_radius": 72.0, "scale": 1.15, "tint": Color(0.58, 0.45, 0.34)},
	"road_hen": {"name": "拾穗小冠", "role": "melee", "health": 18, "damage": 2, "speed": 60.0, "attack_range": 18.0, "aggro_radius": 42.0, "activity_radius": 64.0, "scale": 0.8, "tint": Color(0.9, 0.84, 0.68)},
	"road_hare": {"name": "蹬腿跳兔", "role": "melee", "health": 26, "damage": 6, "speed": 112.0, "attack_range": 28.0, "aggro_radius": 72.0, "activity_radius": 88.0, "scale": 0.82, "tint": Color(0.62, 0.54, 0.44)},
	"road_rubble": {"name": "碎石滚灵", "role": "melee", "health": 48, "damage": 9, "speed": 70.0, "attack_range": 30.0, "aggro_radius": 56.0, "activity_radius": 72.0, "scale": 1.0, "tint": Color(0.58, 0.6, 0.63)},
	"road_snail": {"name": "碑苔蜗", "role": "melee", "health": 110, "damage": 8, "speed": 28.0, "attack_range": 30.0, "aggro_radius": 48.0, "activity_radius": 64.0, "scale": 1.05, "tint": Color(0.66, 0.6, 0.5)},
	"road_goat": {"name": "岩脊山羊", "role": "melee", "health": 210, "damage": 16, "speed": 62.0, "attack_range": 42.0, "aggro_radius": 90.0, "activity_radius": 72.0, "scale": 1.3, "tint": Color(0.7, 0.68, 0.62)},
	"road_shroom": {"name": "桦菇小伞", "role": "ranged", "health": 40, "damage": 7, "speed": 40.0, "attack_range": 170.0, "aggro_radius": 112.0, "activity_radius": 72.0, "scale": 0.95, "tint": Color(0.72, 0.42, 0.34)},
	"road_chameleon": {"name": "苔背变色蜥", "role": "ranged", "health": 46, "damage": 9, "speed": 66.0, "attack_range": 120.0, "aggro_radius": 76.0, "activity_radius": 88.0, "scale": 1.0, "tint": Color(0.48, 0.58, 0.4)},
	"road_stump": {"name": "桦桩树精", "role": "melee", "health": 260, "damage": 15, "speed": 46.0, "attack_range": 60.0, "aggro_radius": 120.0, "activity_radius": 72.0, "scale": 1.45, "tint": Color(0.86, 0.82, 0.7)},
	"road_skull": {"name": "弃誓头骨", "role": "melee", "health": 38, "damage": 9, "speed": 96.0, "attack_range": 30.0, "aggro_radius": 68.0, "activity_radius": 88.0, "scale": 0.9, "tint": Color(0.86, 0.82, 0.73)},
	"road_ghost": {"name": "破誓游魂", "role": "ranged", "health": 44, "damage": 8, "speed": 58.0, "attack_range": 160.0, "aggro_radius": 104.0, "activity_radius": 72.0, "scale": 1.0, "tint": Color(0.58, 0.51, 0.7)},
	"road_cat": {"name": "圣像黑猫", "role": "melee", "health": 30, "damage": 4, "speed": 118.0, "attack_range": 22.0, "aggro_radius": 64.0, "activity_radius": 88.0, "scale": 0.8, "tint": Color(0.22, 0.2, 0.24)},
	"road_bee": {"name": "烬花蜂", "role": "melee", "health": 20, "damage": 5, "speed": 110.0, "attack_range": 26.0, "aggro_radius": 72.0, "activity_radius": 88.0, "scale": 0.72, "tint": Color(0.76, 0.56, 0.2)},
	"road_drakelet": {"name": "烬巢幼龙", "role": "ranged", "health": 52, "damage": 10, "speed": 52.0, "attack_range": 180.0, "aggro_radius": 112.0, "activity_radius": 72.0, "scale": 1.1, "tint": Color(0.38, 0.34, 0.3)},
	"road_rhino": {"name": "烬皮犀", "role": "melee", "health": 240, "damage": 18, "speed": 70.0, "attack_range": 44.0, "aggro_radius": 96.0, "activity_radius": 72.0, "scale": 1.4, "tint": Color(0.3, 0.26, 0.24)},
}


func _ready() -> void:
	_validate()


func get_template(template_id: String) -> Dictionary:
	return (TEMPLATES.get(template_id, {}) as Dictionary).duplicate(true)


func templates_for_region(region_id: String) -> Array[String]:
	var result: Array[String] = []
	for template_id in TEMPLATES:
		var data: Dictionary = TEMPLATES[template_id]
		if bool(data.get("enabled", true)) and str(data.get("region_id", "")) == region_id:
			result.append(str(template_id))
	return result


func target_profile(target_id: String) -> Dictionary:
	return (TARGET_PROFILES.get(target_id, {}) as Dictionary).duplicate(true)


func elite_profile(target_id: String) -> Dictionary:
	var profile := target_profile(target_id)
	if profile.is_empty():
		return profile
	profile["name"] = str(profile.get("name", target_id)) + " · 精英"
	profile["health"] = int(round(float(profile.get("health", 1)) * 1.8))
	profile["damage"] = int(round(float(profile.get("damage", 1)) * 1.35))
	profile["speed"] = float(profile.get("speed", 60.0)) * 1.08
	profile["scale"] = float(profile.get("scale", 1.0)) * 1.35
	profile["elite"] = true
	return profile


func level_name(level_index: int) -> String:
	return LEVEL_NAMES[clampi(level_index, 0, LEVEL_NAMES.size() - 1)]


func level_title(level_index: int) -> String:
	return LEVEL_TITLES[clampi(level_index, 0, LEVEL_TITLES.size() - 1)]


func region_name(region_id: String) -> String:
	return str((REGIONS.get(region_id, {}) as Dictionary).get("name", region_id))


func _validate() -> void:
	for template_id in TEMPLATES:
		var data: Dictionary = TEMPLATES[template_id]
		if not REGIONS.has(str(data.get("region_id", ""))):
			push_error("BountyCatalog: invalid region in " + str(template_id))
		if target_profile(str(data.get("target_id", ""))).is_empty():
			push_error("BountyCatalog: invalid target in " + str(template_id))
		if int(data.get("level_index", -1)) < 0 or int(data.get("level_index", -1)) > 5:
			push_error("BountyCatalog: invalid level in " + str(template_id))
