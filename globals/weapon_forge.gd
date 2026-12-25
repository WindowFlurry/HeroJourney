extends Node

signal state_changed
signal forge_rank_changed(rank_value: int)
signal weapon_forged(item_id: String, tier: int)

const MAX_TIER := 3
const FLASH_DURATION := 8.0
const WEAPON_ORDER: Array[String] = [
	"oathforged_sword",
	"windstring_bow",
	"ember_arch_staff",
]
const PROFESSION_TO_WEAPON := {
	"warrior": "oathforged_sword",
	"ranger": "windstring_bow",
	"mage": "ember_arch_staff",
}
const PROFESSION_NAMES := {
	"warrior": "战士",
	"ranger": "游侠",
	"mage": "法师",
}
const WEAPONS := {
	"oathforged_sword": {
		"profession": "warrior",
		"name": "誓钢长剑",
		"skill_id": "weapon_sword_focus",
		"skill_name": "剑·锐意",
		"icon": "res://graphics/ui/weapon_sword.png",
		"tiers": {
			1: "解锁武器特技「剑·锐意」：攻击附带破甲，并获得 1 点临时护甲。",
			2: "「剑·锐意」持续 7 秒；反击架势格挡成功后释放强化剑气。",
			3: "「剑·锐意」结束时释放范围剑气；命中多个敌人会强化下一次盾震的稳定削减。",
		},
		"tier_short": {
			1: "破甲与临时护甲",
			2: "持续延长、反击剑气",
			3: "终结剑气、强化盾震",
		},
	},
	"windstring_bow": {
		"profession": "ranger",
		"name": "风弦猎弓",
		"skill_id": "weapon_bow_gale",
		"skill_name": "弓·风矢",
		"icon": "res://graphics/ui/weapon_bow.png",
		"tiers": {
			1: "解锁武器特技「弓·风矢」：高速贯穿箭，命中敌人或障碍后返还 5 点法力。",
			2: "「弓·风矢」每轮首次命中施加 3 秒破防，并缩短战术翻滚 1.5 秒冷却。",
			3: "「弓·风矢」命中首个目标后分裂侧风箭，追击附近另一名敌人。",
		},
		"tier_short": {
			1: "贯穿并返还法力",
			2: "首次破防、缩短翻滚",
			3: "分裂侧风箭",
		},
	},
	"ember_arch_staff": {
		"profession": "mage",
		"name": "烬语法杖",
		"skill_id": "weapon_staff_ember",
		"skill_name": "法杖·余烬回响",
		"icon": "res://graphics/ui/weapon_staff.png",
		"tiers": {
			1: "替换见习法杖；火焰技能命中时追加余烬爆炸与燃烧。",
			2: "余烬爆炸范围扩大；「陨星禁咒」留下的燃烧延长至 6 秒。",
			3: "火焰命中已燃烧目标时触发连锁爆燃，波及附近敌人。",
		},
		"tier_short": {
			1: "余烬爆炸与燃烧",
			2: "爆炸扩大、燃烧延长",
			3: "燃烧连锁爆燃",
		},
	},
}
const GUARDIAN_FLAG_PAIRS := [
	{"boss": "boss_defeated", "oath": "first_stele_lit"},
	{"boss": "roland_defeated", "oath": "second_stele_lit"},
	{"boss": "ska_defeated", "oath": "third_stele_lit"},
]
const ROMAN := ["0", "I", "II", "III"]

var oath_forge_rank := 0
var forged_weapon_tiers: Dictionary = {
	"oathforged_sword": 0,
	"windstring_bow": 0,
	"ember_arch_staff": 0,
}
var weapon_reward_claimed: Array[String] = []
var _rank_up_notice := ""
var _forge_marker_flash_until := 0.0


func _ready() -> void:
	reset_state()
	if QuestSystem == null:
		return
	if not QuestSystem.guardian_progress_changed.is_connected(_on_guardian_flags_changed):
		QuestSystem.guardian_progress_changed.connect(_on_guardian_flags_changed)
	if not QuestSystem.state_changed.is_connected(_on_guardian_flags_changed):
		QuestSystem.state_changed.connect(_on_guardian_flags_changed)


func _on_guardian_flags_changed() -> void:
	sync_rank_from_guardians()


func reset_state() -> void:
	oath_forge_rank = 0
	forged_weapon_tiers = {
		"oathforged_sword": 0,
		"windstring_bow": 0,
		"ember_arch_staff": 0,
	}
	weapon_reward_claimed.clear()
	_rank_up_notice = ""
	_forge_marker_flash_until = 0.0


func sync_rank_from_guardians() -> int:
	var previous := oath_forge_rank
	oath_forge_rank = clampi(maxi(oath_forge_rank, _flags_completed_count()), 0, MAX_TIER)
	if oath_forge_rank > previous:
		_forge_marker_flash_until = Time.get_ticks_msec() / 1000.0 + FLASH_DURATION
		forge_rank_changed.emit(oath_forge_rank)
		state_changed.emit()
	return oath_forge_rank


func _flags_completed_count() -> int:
	var count := 0
	for pair in GUARDIAN_FLAG_PAIRS:
		if bool(Global.get(str(pair["boss"]))) and bool(Global.get(str(pair["oath"]))):
			count += 1
	return mini(count, MAX_TIER)


func import_state(data: Dictionary, legacy_player: Dictionary = {}) -> void:
	reset_state()
	oath_forge_rank = clampi(int(data.get("oath_forge_rank", 0)), 0, MAX_TIER)
	var saved_tiers = data.get("forged_weapon_tiers", {})
	if saved_tiers is Dictionary:
		for item_id in WEAPON_ORDER:
			forged_weapon_tiers[item_id] = clampi(int(saved_tiers.get(item_id, 0)), 0, MAX_TIER)
	var saved_claimed = data.get("weapon_reward_claimed", [])
	if saved_claimed is Array:
		for raw_key in saved_claimed:
			var key := str(raw_key)
			if not key.is_empty() and not weapon_reward_claimed.has(key):
				weapon_reward_claimed.append(key)
	oath_forge_rank = maxi(oath_forge_rank, _flags_completed_count())
	var legacy_equipped := str(legacy_player.get("equipped_weapon_item", ""))
	for item_id in WEAPON_ORDER:
		var owned := (
			int(Global.inventory.get(item_id, 0)) > 0
			or legacy_equipped == item_id
			or item_id in Global.hotbar
		)
		if owned:
			forged_weapon_tiers[item_id] = maxi(int(forged_weapon_tiers.get(item_id, 0)), 1)
		var tier := int(forged_weapon_tiers.get(item_id, 0))
		if tier > 0 and Global.owned_item_count(item_id) <= 0:
			Global.inventory[item_id] = 1
		for stage in range(1, tier + 1):
			_mark_claimed(item_id, stage)


func export_state() -> Dictionary:
	return {
		"oath_forge_rank": oath_forge_rank,
		"forged_weapon_tiers": forged_weapon_tiers.duplicate(true),
		"weapon_reward_claimed": weapon_reward_claimed.duplicate(),
	}


func _mark_claimed(item_id: String, tier: int) -> void:
	var key := "%s:%d" % [item_id, tier]
	if not weapon_reward_claimed.has(key):
		weapon_reward_claimed.append(key)


func current_profession() -> String:
	var player := get_tree().get_first_node_in_group("Player")
	if player != null:
		var player_profession := str(player.get("profession"))
		if not player_profession.is_empty():
			return player_profession
	return str(Global.profession)


func profession_item(profession: String) -> String:
	return str(PROFESSION_TO_WEAPON.get(profession, ""))


func profession_name(profession: String) -> String:
	return str(PROFESSION_NAMES.get(profession, "未选择"))


func item_profession(item_id: String) -> String:
	var info := get_weapon_info(item_id)
	return str(info.get("profession", ""))


func item_matches_profession(item_id: String, profession: String) -> bool:
	return not profession.is_empty() and item_profession(item_id) == profession


func is_forged_item(item_id: String) -> bool:
	return WEAPONS.has(item_id)


func get_weapon_info(item_id: String) -> Dictionary:
	return (WEAPONS.get(item_id, {}) as Dictionary).duplicate(true)


func get_tier(item_id: String) -> int:
	return clampi(int(forged_weapon_tiers.get(item_id, 0)), 0, MAX_TIER)


func get_profession_tier(profession: String) -> int:
	return get_tier(profession_item(profession))


func effective_tier(item_id: String) -> int:
	var tier := get_tier(item_id)
	if WEAPONS.has(item_id) and tier <= 0:
		return 1
	return tier


func roman_tier(value: int) -> String:
	return str(ROMAN[clampi(value, 0, MAX_TIER)])


func rank_text(value: int = -1) -> String:
	var resolved := oath_forge_rank if value < 0 else value
	return "未开启" if resolved <= 0 else roman_tier(resolved)


func tier_description(item_id: String, tier: int) -> String:
	var info := get_weapon_info(item_id)
	var tiers: Dictionary = info.get("tiers", {})
	return str(tiers.get(clampi(tier, 1, MAX_TIER), ""))


func tier_short_description(item_id: String, tier: int) -> String:
	var info := get_weapon_info(item_id)
	var tiers: Dictionary = info.get("tier_short", {})
	return str(tiers.get(clampi(tier, 1, MAX_TIER), ""))


func can_claim(item_id: String) -> bool:
	if not WEAPONS.has(item_id) or oath_forge_rank <= 0:
		return false
	return get_tier(item_id) < oath_forge_rank


func has_claimable_weapon(profession: String) -> bool:
	var item_id := profession_item(profession)
	return not item_id.is_empty() and can_claim(item_id)


func get_owned_weapon_for_profession(profession: String) -> String:
	var item_id := profession_item(profession)
	if item_id.is_empty():
		return ""
	if get_tier(item_id) >= 1 and Global.owned_item_count(item_id) > 0:
		return item_id
	return ""


func claim_weapon(item_id: String) -> Dictionary:
	if not WEAPONS.has(item_id):
		return {"ok": false, "reason": "未知武器"}
	if oath_forge_rank <= 0:
		return {"ok": false, "reason": "需先完成任意守护者并点燃其誓火"}
	var current_tier := get_tier(item_id)
	if current_tier >= oath_forge_rank:
		if current_tier >= MAX_TIER:
			return {"ok": false, "reason": "已达到当前锻魂上限"}
		return {"ok": false, "reason": "该阶段武器已领取"}
	var new_tier := oath_forge_rank
	forged_weapon_tiers[item_id] = new_tier
	for stage in range(1, new_tier + 1):
		_mark_claimed(item_id, stage)
	if Global.owned_item_count(item_id) <= 0:
		Global.add_item(item_id, 1)
	var info := get_weapon_info(item_id)
	var equipped := false
	if item_matches_profession(item_id, current_profession()):
		var player := get_tree().get_first_node_in_group("Player")
		if player != null and player.has_method("set_equipped_weapon_item"):
			equipped = bool(player.call("set_equipped_weapon_item", item_id))
	state_changed.emit()
	weapon_forged.emit(item_id, new_tier)
	return {
		"ok": true,
		"item_id": item_id,
		"name": str(info.get("name", item_id)),
		"tier": new_tier,
		"equipped": equipped,
	}


func next_stage_hint(profession: String, tier: int) -> String:
	var item_id := profession_item(profession)
	if item_id.is_empty():
		return ""
	if tier >= MAX_TIER:
		return "已达到当前锻魂上限"
	if oath_forge_rank > tier:
		return "可领取 %s：%s" % [roman_tier(oath_forge_rank), tier_short_description(item_id, oath_forge_rank)]
	if tier == 0:
		return "完成任意守护者并点燃其誓火后解锁"
	return "下一阶段：完成更多守护者解锁"


func build_rank_up_message(rank_value: int) -> String:
	var item_id := profession_item(current_profession())
	if not item_id.is_empty() and get_tier(item_id) >= MAX_TIER:
		return "誓火已点燃。誓火锻魂提升至 %s，当前职业武器已达到锻魂上限。" % roman_tier(rank_value)
	return "誓火已点燃。誓火锻魂提升至 %s。返回白鹿镇铁匠铺，为当前职业领取或升级武器。" % roman_tier(rank_value)


func queue_rank_up_notice(rank_value: int) -> void:
	_rank_up_notice = build_rank_up_message(rank_value)
	_forge_marker_flash_until = Time.get_ticks_msec() / 1000.0 + FLASH_DURATION


func consume_rank_up_notice() -> String:
	var notice := _rank_up_notice
	_rank_up_notice = ""
	if not notice.is_empty():
		_forge_marker_flash_until = Time.get_ticks_msec() / 1000.0 + FLASH_DURATION
	return notice


func is_forge_marker_flashing() -> bool:
	return Time.get_ticks_msec() / 1000.0 < _forge_marker_flash_until
