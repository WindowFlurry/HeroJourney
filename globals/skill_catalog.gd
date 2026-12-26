extends Node

const RESOURCE_PASSIVES := {
	"warrior": "warrior_war_intent",
	"ranger": "ranger_focus",
	"mage": "mage_ember_sigil",
}

const STARTER_WEAPON_ITEMS := [
	"warrior_weapon",
	"ranger_weapon",
	"mage_weapon",
]

# 武器技能只来自具体高阶武器，不按职业默认授予。
const WEAPON_SKILLS := {
	"oathforged_sword": "weapon_sword_focus",
	"windstring_bow": "weapon_bow_gale",
	"ember_arch_staff": "weapon_staff_ember",
}

const SKILLS := {
	"warrior_breach_charge": {
		"name": "破阵冲锋", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["位移", "控制"], "cooldown": 6.0, "mana_cost": 10,
		"resource_rule": "无", "contribution_cost": 6,
		"description": "朝鼠标方向冲锋，击退沿途敌人并造成伤害。冲锋结束时获得 1 点临时护甲。",
	},
	"warrior_horizontal_slash": {
		"name": "横斩", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["输出", "范围"], "cooldown": 4.0, "mana_cost": 8,
		"resource_rule": "无", "contribution_cost": 6,
		"description": "朝鼠标方向挥出扇形斩击。普通敌人短暂硬直，Boss 只承受伤害与稳定值削减。",
	},
	"warrior_shield_shock": {
		"name": "盾震", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["控制", "范围"], "cooldown": 8.0, "mana_cost": 15,
		"resource_rule": "可额外消耗 1 点护甲扩大范围", "contribution_cost": 8,
		"description": "向前震荡并造成伤害。普通敌人被眩晕；消耗 1 点护甲可扩大范围，Boss 改为削减稳定值。",
	},
	"warrior_counter_stance": {
		"name": "反击架势", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["防御", "反击"], "cooldown": 10.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "进入 2.5 秒架势，格挡下一次伤害且不扣血，优先于护甲判定。格挡成功后反击周围敌人。",
	},
	"warrior_war_intent": {
		"name": "战意凝聚", "profession": "战士", "profession_id": "warrior",
		"type": "passive", "tags": ["资源"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "启用战意（0~100）", "contribution_cost": 0,
		"description": "启用战意。造成或承受伤害时积累，脱战缓慢衰减；战意过半时攻击加快，接近满值获得减伤。",
	},

	"ranger_evasive_roll": {
		"name": "战术翻滚", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["位移", "防御"], "cooldown": 5.0, "mana_cost": 10,
		"resource_rule": "无", "contribution_cost": 6,
		"description": "朝移动方向翻滚，翻滚期间免疫伤害；结束后短暂提高移动速度。",
	},
	"ranger_triple_shot": {
		"name": "三连射", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["输出", "扇形"], "cooldown": 3.5, "mana_cost": 8,
		"resource_rule": "无", "contribution_cost": 6,
		"description": "朝鼠标方向同时射出三支扇形箭矢，每支箭独立判定命中与伤害。",
	},
	"ranger_cloud_piercer": {
		"name": "穿云箭", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["输出", "穿透"], "cooldown": 8.0, "mana_cost": 18,
		"resource_rule": "无", "contribution_cost": 12,
		"description": "射出高速穿透箭，可命中多个敌人；目标距离越远，伤害越高。",
	},
	"ranger_bear_trap": {
		"name": "捕兽夹", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["控制", "陷阱"], "cooldown": 12.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "在鼠标位置布置捕兽夹，敌人触发后受到伤害并定身；Boss 触发只减速。",
	},
	"ranger_focus": {
		"name": "专注凝神", "profession": "游侠", "profession_id": "ranger",
		"type": "passive", "tags": ["资源"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "启用专注（0~100）", "contribution_cost": 0,
		"description": "启用专注。移动、远距离命中、陷阱触发时积累，受击损失 20。专注过六成时远程伤害提高，满值时下一箭穿透。",
	},

	"mage_blink": {
		"name": "闪现", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["位移", "奥术"], "cooldown": 6.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 6,
		"description": "朝鼠标方向瞬移一段距离，位移期间免疫伤害；落点产生小范围爆炸。",
	},
	"mage_charged_orb": {
		"name": "蓄力法球", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["输出", "奥术"], "cooldown": 6.0, "mana_cost": 15,
		"resource_rule": "无", "contribution_cost": 6,
		"description": "蓄力后发射爆炸法球，直击与爆炸均造成伤害；蓄力每多持续 0.5 秒额外消耗 6 点法力，蓄满时爆炸范围更大。",
	},
	"mage_frost_nova": {
		"name": "霜环", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["控制", "冰霜"], "cooldown": 12.0, "mana_cost": 20,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "以自身为中心释放寒气，造成伤害并使敌人减速；普通敌人被冻结 1 秒，Boss 改为减速上限并削减稳定值。",
	},
	"mage_meteor": {
		"name": "陨星禁咒", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["输出", "火焰", "禁咒"], "cooldown": 24.0, "mana_cost": 45,
		"resource_rule": "无", "contribution_cost": 18,
		"description": "在鼠标区域显示 1.2 秒预警，随后召唤陨星造成大范围伤害并施加燃烧。",
	},
	"mage_ember_sigil": {
		"name": "奥能共鸣", "profession": "法师", "profession_id": "mage",
		"type": "passive", "tags": ["资源"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "启用奥能（0~100）", "contribution_cost": 0,
		"description": "启用奥能。法术命中时积累，受击时损失。奥能越高，技能法力消耗越低，最高降低 20%；满值进入 3 秒充盈，技能法力消耗降低 35%，随后清零。",
	},

	"weapon_sword_focus": {
		"name": "剑·锐意", "profession": "武器", "profession_id": "weapon",
		"type": "active", "tags": ["剑", "武器特技", "增益"], "cooldown": 18.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 0, "weapon": "sword",
		"description": "激活后普通攻击附带破甲，并获得 1 点临时护甲。阶段越高，持续时间越长并追加剑气。",
	},
	"weapon_bow_gale": {
		"name": "弓·风矢", "profession": "武器", "profession_id": "weapon",
		"type": "active", "tags": ["弓", "武器特技"], "cooldown": 10.0, "mana_cost": 10,
		"resource_rule": "无", "contribution_cost": 0, "weapon": "bow",
		"description": "朝鼠标方向射出高速贯穿箭；命中敌人或障碍后返还 5 点法力。",
	},
	"weapon_staff_ember": {
		"name": "法杖·余烬回响", "profession": "武器", "profession_id": "weapon",
		"type": "passive", "tags": ["法杖", "武器特技", "火焰"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 0, "weapon": "staff",
		"description": "火焰技能命中时触发余烬爆炸与燃烧；阶段越高，爆炸范围、燃烧持续时间与连锁爆燃越强。",
	},
}

## 旧版技能目录中已下线的技能及兑换成本。读档时按已学记录返还贡献点。
const LEGACY_REFUND_COSTS := {
	"warrior_guard_step": 6,
	"warrior_shield_wall": 10,
	"warrior_earthshaker_roar": 12,
	"warrior_whirlwind": 14,
	"warrior_execution": 16,
	"warrior_blood_fury": 14,
	"warrior_unyielding": 14,
	"warrior_armor_breaker": 12,
	"warrior_battle_rhythm": 12,
	"ranger_binding_arrow": 8,
	"ranger_tar_trap": 10,
	"ranger_decoy": 12,
	"ranger_hunters_mark": 12,
	"ranger_arrow_rain": 16,
	"ranger_backstep_shot": 8,
	"ranger_steady_aim": 12,
	"ranger_trap_mastery": 12,
	"ranger_predator_instinct": 14,
	"mage_arcane_bolt": 4,
	"mage_ice_lance": 10,
	"mage_chain_lightning": 12,
	"mage_fire_wall": 14,
	"mage_time_prison": 14,
	"mage_ward": 10,
	"mage_spell_echo": 14,
	"mage_forbidden_mastery": 14,
	"mage_elemental_affinity": 14,
}


func _ready() -> void:
	validate_catalog()


func get_skill(skill_id: String) -> Dictionary:
	var data := (SKILLS.get(skill_id, {}) as Dictionary).duplicate(true)
	if not data.is_empty():
		data["id"] = skill_id
	return data


func has_skill(skill_id: String) -> bool:
	return SKILLS.has(skill_id)


func profession_skills(profession_id: String) -> Array[String]:
	var result: Array[String] = []
	for skill_id in SKILLS:
		if str(SKILLS[skill_id].get("profession_id", "")) == profession_id:
			result.append(str(skill_id))
	return result


func active_skills(profession_id: String) -> Array[String]:
	var result: Array[String] = []
	for skill_id in profession_skills(profession_id):
		if str(SKILLS[skill_id].get("type", "")) == "active":
			result.append(skill_id)
	return result


func passive_skills(profession_id: String) -> Array[String]:
	var result: Array[String] = []
	for skill_id in profession_skills(profession_id):
		if str(SKILLS[skill_id].get("type", "")) == "passive":
			result.append(skill_id)
	return result


func weapon_skill_for(weapon_item_id: String) -> String:
	return str(WEAPON_SKILLS.get(weapon_item_id, ""))


func weapon_special_hint(skill_id: String) -> String:
	if skill_id.is_empty():
		return "无"
	if SKILLS[skill_id]["type"] == "passive":
		return "%s（被动生效）" % skill_name(skill_id)
	return "[%s] %s" % [Settings.binding_text("weapon_skill"), skill_name(skill_id)]


func is_known_weapon_item(weapon_item_id: String) -> bool:
	return weapon_item_id in STARTER_WEAPON_ITEMS or WEAPON_SKILLS.has(weapon_item_id)


func has_weapon_skill(weapon_item_id: String) -> bool:
	return not weapon_skill_for(weapon_item_id).is_empty()


func resource_passive_for(profession_id: String) -> String:
	return str(RESOURCE_PASSIVES.get(profession_id, ""))


func is_active_skill(skill_id: String) -> bool:
	return str(SKILLS.get(skill_id, {}).get("type", "")) == "active"


func is_passive_skill(skill_id: String) -> bool:
	return str(SKILLS.get(skill_id, {}).get("type", "")) == "passive"


func skill_name(skill_id: String) -> String:
	return str(SKILLS.get(skill_id, {}).get("name", skill_id))


func legacy_refund_for(skill_id: String) -> int:
	return int(LEGACY_REFUND_COSTS.get(skill_id, 0))


func validate_catalog() -> bool:
	var ok := true
	if SKILLS.size() != 18:
		push_error("SkillCatalog expected 18 entries, found %d" % SKILLS.size())
		ok = false
	for skill_id in SKILLS:
		var data: Dictionary = SKILLS[skill_id]
		for field in ["id", "name", "profession", "type", "tags", "cooldown", "mana_cost", "resource_rule", "contribution_cost", "description"]:
			if field != "id" and not data.has(field):
				push_error("SkillCatalog %s missing %s" % [skill_id, field])
				ok = false
		if str(data.get("description", "")).strip_edges().is_empty():
			push_error("SkillCatalog %s has empty description" % skill_id)
			ok = false
		var profession_id := str(data.get("profession_id", ""))
		var skill_type := str(data.get("type", ""))
		if skill_type == "active":
			if float(data.get("cooldown", 0.0)) <= 0.0:
				push_error("SkillCatalog %s active cooldown must be > 0" % skill_id)
				ok = false
			if int(data.get("mana_cost", 0)) <= 0:
				push_error("SkillCatalog %s active mana cost must be > 0" % skill_id)
				ok = false
			if profession_id != "weapon" and int(data.get("contribution_cost", 0)) <= 0:
				push_error("SkillCatalog %s active contribution cost must be > 0" % skill_id)
				ok = false
		elif skill_type == "passive" and int(data.get("contribution_cost", 0)) != 0:
			push_error("SkillCatalog %s passive contribution cost must be 0" % skill_id)
			ok = false
	return ok
