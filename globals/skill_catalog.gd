extends Node

const INITIAL_SKILLS := {
	"warrior": ["warrior_breach_charge", "warrior_horizontal_slash"],
	"ranger": ["ranger_evasive_roll", "ranger_triple_shot"],
	"mage": ["mage_blink", "mage_charged_orb"],
}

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
		"resource_rule": "无", "contribution_cost": 0,
		"description": "朝鼠标方向冲锋，击退沿途敌人并造成伤害。冲锋结束时获得 15 点临时护甲。",
	},
	"warrior_horizontal_slash": {
		"name": "横斩", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["输出", "范围"], "cooldown": 4.0, "mana_cost": 8,
		"resource_rule": "无", "contribution_cost": 0,
		"description": "朝鼠标方向挥出扇形斩击。普通敌人短暂硬直，Boss 只承受伤害与稳定值削减。",
	},
	"warrior_guard_step": {
		"name": "铁卫步", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["位移", "防御"], "cooldown": 5.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 6,
		"description": "朝移动方向快速侧步，期间免疫伤害；动作结束后获得 12 点临时护甲。",
	},
	"warrior_shield_wall": {
		"name": "盾墙", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["防御", "增益"], "cooldown": 14.0, "mana_cost": 20,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "获得 30 点临时护甲并持续 6 秒；期间盾震的范围扩大。",
	},
	"warrior_shield_shock": {
		"name": "盾震", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["控制", "范围"], "cooldown": 8.0, "mana_cost": 15,
		"resource_rule": "可额外消耗 10 点护甲扩大范围", "contribution_cost": 8,
		"description": "向前震荡并造成伤害。普通敌人被眩晕；消耗 10 点护甲可扩大范围，Boss 改为削减稳定值。",
	},
	"warrior_counter_stance": {
		"name": "反击架势", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["防御", "反击"], "cooldown": 10.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "进入 2.5 秒架势，格挡下一次伤害且不扣血，优先于护甲判定。格挡成功后反击周围敌人。",
	},
	"warrior_earthshaker_roar": {
		"name": "震地战吼", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["控制", "聚怪"], "cooldown": 12.0, "mana_cost": 18,
		"resource_rule": "无", "contribution_cost": 12,
		"description": "重击地面，强制周围普通敌人转向并靠近自己，造成伤害和减速；Boss 改为削减稳定值。",
	},
	"warrior_whirlwind": {
		"name": "旋风斩", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["输出", "持续"], "cooldown": 10.0, "mana_cost": 22,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "持续旋转 2 秒，可缓慢移动，对周围敌人造成五段伤害；期间护甲恢复不中断。",
	},
	"warrior_execution": {
		"name": "处决", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["输出", "单体"], "cooldown": 16.0, "mana_cost": 25,
		"resource_rule": "无", "contribution_cost": 16,
		"description": "对前方单体目标造成高额伤害；目标当前生命越低伤害越高。击杀目标返还一半法力。",
	},
	"warrior_blood_fury": {
		"name": "嗜血", "profession": "战士", "profession_id": "warrior",
		"type": "active", "tags": ["增益", "吸血"], "cooldown": 14.0, "mana_cost": 15,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "消耗不超过当前生命 20% 的生命值（至少保留 10% 或 1 点），短时提高攻击速度并获得吸血。",
	},
	"warrior_war_intent": {
		"name": "战意凝聚", "profession": "战士", "profession_id": "warrior",
		"type": "passive", "tags": ["资源"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "启用战意（0~100）", "contribution_cost": 12,
		"description": "启用战意。造成或承受伤害时积累，脱战缓慢衰减；战意过半时攻击加快，接近满值获得减伤。",
	},
	"warrior_unyielding": {
		"name": "不屈意志", "profession": "战士", "profession_id": "warrior",
		"type": "passive", "tags": ["生存"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "生命低于 35% 时获得减伤并加快护甲恢复；首次触发后进入 30 秒触发冷却。",
	},
	"warrior_armor_breaker": {
		"name": "破甲本能", "profession": "战士", "profession_id": "warrior",
		"type": "passive", "tags": ["削弱"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 12,
		"description": "近战或控制技能命中时，额外降低敌人防御并削减 Boss 稳定值。",
	},
	"warrior_battle_rhythm": {
		"name": "战斗节奏", "profession": "战士", "profession_id": "warrior",
		"type": "passive", "tags": ["输出"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "装配战意凝聚时与战意联动", "contribution_cost": 12,
		"description": "普通攻击第三段附带破甲；装配战意凝聚时，普通攻击命中额外积累战意。",
	},

	"ranger_evasive_roll": {
		"name": "战术翻滚", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["位移", "防御"], "cooldown": 5.0, "mana_cost": 10,
		"resource_rule": "无", "contribution_cost": 0,
		"description": "朝移动方向翻滚，翻滚期间免疫伤害；结束后短暂提高移动速度。",
	},
	"ranger_triple_shot": {
		"name": "三连射", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["输出", "扇形"], "cooldown": 3.5, "mana_cost": 8,
		"resource_rule": "无", "contribution_cost": 0,
		"description": "朝鼠标方向同时射出三支扇形箭矢，每支箭独立判定命中与伤害。",
	},
	"ranger_binding_arrow": {
		"name": "束缚箭", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["控制", "减速"], "cooldown": 9.0, "mana_cost": 15,
		"resource_rule": "无", "contribution_cost": 8,
		"description": "射出束缚箭，对落点区域造成伤害与减速；中心命中的普通敌人短暂定身，Boss 只减速。",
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
	"ranger_tar_trap": {
		"name": "焦油陷阱", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["控制", "区域"], "cooldown": 14.0, "mana_cost": 14,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "布置持续数秒的焦油区域，使其中敌人减速、燃烧并持续受伤；Boss 只受有限减速。",
	},
	"ranger_decoy": {
		"name": "诱饵", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["召唤", "诱导"], "cooldown": 18.0, "mana_cost": 15,
		"resource_rule": "无", "contribution_cost": 12,
		"description": "放置诱饵吸引普通敌人；持续时间结束或被击破时爆炸。Boss 不受诱导。",
	},
	"ranger_hunters_mark": {
		"name": "猎杀印记", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["标记", "增伤"], "cooldown": 10.0, "mana_cost": 12,
		"resource_rule": "装配专注时可消耗 40 点延长并强化", "contribution_cost": 12,
		"description": "标记鼠标附近目标，使其受到的伤害提高。装配专注时可消耗 40 点专注，延长持续时间并提高易伤。",
	},
	"ranger_arrow_rain": {
		"name": "箭雨", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["输出", "区域"], "cooldown": 18.0, "mana_cost": 28,
		"resource_rule": "无", "contribution_cost": 16,
		"description": "标记鼠标区域，在 2 秒内落下五轮箭矢，对区域内敌人造成多段伤害。",
	},
	"ranger_backstep_shot": {
		"name": "后跃射击", "profession": "游侠", "profession_id": "ranger",
		"type": "active", "tags": ["位移", "回蓝"], "cooldown": 6.0, "mana_cost": 10,
		"resource_rule": "无", "contribution_cost": 8,
		"description": "向移动反方向跃开，并朝鼠标方向射出一箭；命中敌人返还 6 点法力。后跃无免伤。",
	},
	"ranger_focus": {
		"name": "专注凝神", "profession": "游侠", "profession_id": "ranger",
		"type": "passive", "tags": ["资源"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "启用专注（0~100）", "contribution_cost": 12,
		"description": "启用专注。移动、远距离命中、陷阱触发时积累，受击损失 20。专注过六成时远程伤害提高，满值时下一箭穿透。",
	},
	"ranger_steady_aim": {
		"name": "静息瞄准", "profession": "游侠", "profession_id": "ranger",
		"type": "passive", "tags": ["输出"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "装配专注凝神时瞄准命中额外获得专注", "contribution_cost": 12,
		"description": "停止移动 1 秒后进入瞄准，下一次远程攻击伤害提高并穿透一个目标；装配专注时命中额外获得专注。",
	},
	"ranger_trap_mastery": {
		"name": "陷阱大师", "profession": "游侠", "profession_id": "ranger",
		"type": "passive", "tags": ["陷阱"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 12,
		"description": "陷阱冷却缩短 20%；陷阱触发时缩短其他陷阱技能的剩余冷却。",
	},
	"ranger_predator_instinct": {
		"name": "猎手本能", "profession": "游侠", "profession_id": "ranger",
		"type": "passive", "tags": ["连击"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "连续远程命中叠加增伤层数，最多 5 层；层数达到上限时攻击附带少量吸血。",
	},

	"mage_blink": {
		"name": "闪现", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["位移", "奥术"], "cooldown": 6.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 0,
		"description": "朝鼠标方向瞬移一段距离，位移期间免疫伤害；落点产生小范围爆炸。",
	},
	"mage_arcane_bolt": {
		"name": "奥术飞弹", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["输出", "奥术"], "cooldown": 2.0, "mana_cost": 8,
		"resource_rule": "无", "contribution_cost": 4,
		"description": "朝鼠标方向发射快速奥术飞弹，命中造成伤害；耗蓝低、冷却短，是法师的填充技能。",
	},
	"mage_charged_orb": {
		"name": "蓄力法球", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["输出", "奥术"], "cooldown": 6.0, "mana_cost": 15,
		"resource_rule": "无", "contribution_cost": 0,
		"description": "蓄力后发射爆炸法球，直击与爆炸均造成伤害；蓄力每多持续 0.5 秒额外消耗 6 点法力，蓄满时爆炸范围更大。",
	},
	"mage_frost_nova": {
		"name": "霜环", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["控制", "冰霜"], "cooldown": 12.0, "mana_cost": 20,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "以自身为中心释放寒气，造成伤害并使敌人减速；普通敌人被冻结 1 秒，Boss 改为减速上限并削减稳定值。",
	},
	"mage_ice_lance": {
		"name": "寒冰枪", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["输出", "冰霜"], "cooldown": 8.0, "mana_cost": 18,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "朝鼠标方向射出高速穿透冰枪；对冻结目标造成额外伤害并解除冻结。",
	},
	"mage_chain_lightning": {
		"name": "连锁闪电", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["输出", "雷电"], "cooldown": 10.0, "mana_cost": 20,
		"resource_rule": "无", "contribution_cost": 12,
		"description": "释放闪电，在最多 3 个敌人之间弹跳，每次弹跳伤害递减；普通敌人短暂麻痹，Boss 改为削减稳定值。",
	},
	"mage_fire_wall": {
		"name": "火墙", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["控制", "火焰"], "cooldown": 12.0, "mana_cost": 25,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "在鼠标方向生成持续 4 秒的灼热火墙，敌人穿行时受到持续伤害并叠加燃烧；Boss 仍会受到燃烧和稳定值削减。",
	},
	"mage_meteor": {
		"name": "陨星禁咒", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["输出", "火焰", "禁咒"], "cooldown": 24.0, "mana_cost": 45,
		"resource_rule": "无", "contribution_cost": 18,
		"description": "在鼠标区域显示 1.2 秒预警，随后召唤陨星造成大范围伤害并施加燃烧；禁咒精通的读条缩短与法力返还只影响此技能。",
	},
	"mage_time_prison": {
		"name": "时滞领域", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["控制", "时空"], "cooldown": 16.0, "mana_cost": 22,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "在鼠标位置生成持续 3 秒的时滞场，降低其中敌人的移动与攻击速度；普通敌人额外减速，Boss 的减速有上限并削减稳定值。",
	},
	"mage_ward": {
		"name": "护咒", "profession": "法师", "profession_id": "mage",
		"type": "active", "tags": ["防御", "奥术"], "cooldown": 14.0, "mana_cost": 18,
		"resource_rule": "无", "contribution_cost": 10,
		"description": "获得 25 点临时护甲；护甲存在期间，下一次带“禁咒”标签的技能不会被普通攻击打断。",
	},
	"mage_ember_sigil": {
		"name": "奥能共鸣", "profession": "法师", "profession_id": "mage",
		"type": "passive", "tags": ["资源"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "启用奥能（0~100）", "contribution_cost": 12,
		"description": "启用奥能。法术命中时积累，受击时损失。奥能越高法力回复越快，最高提高 80%；满值进入 3 秒充盈并双倍回蓝，随后清零。",
	},
	"mage_spell_echo": {
		"name": "咒文回响", "profession": "法师", "profession_id": "mage",
		"type": "passive", "tags": ["连招"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "短时间内连续施放不同元素或不同法术时，后续法术追加一次对应元素的较低伤害回响。",
	},
	"mage_forbidden_mastery": {
		"name": "禁咒精通", "profession": "法师", "profession_id": "mage",
		"type": "passive", "tags": ["禁咒"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "陨星禁咒的预警时间缩短 30%；施放禁咒后返还 15% 法力，触发后进入 20 秒触发冷却。",
	},
	"mage_elemental_affinity": {
		"name": "元素亲和", "profession": "法师", "profession_id": "mage",
		"type": "passive", "tags": ["元素"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 14,
		"description": "燃烧上限提高到 3 层；冻结与麻痹持续时间延长 30%；满层燃烧目标再次受到火焰技能时触发余烬爆炸。",
	},

	"weapon_sword_focus": {
		"name": "剑·锐意", "profession": "武器", "profession_id": "weapon",
		"type": "active", "tags": ["剑", "武器技能", "增益"], "cooldown": 18.0, "mana_cost": 12,
		"resource_rule": "无", "contribution_cost": 0, "weapon": "sword",
		"description": "激活后 5 秒内普通攻击附带破甲，并获得 10 点临时护甲。",
	},
	"weapon_bow_gale": {
		"name": "弓·风矢", "profession": "武器", "profession_id": "weapon",
		"type": "active", "tags": ["弓", "武器技能"], "cooldown": 10.0, "mana_cost": 10,
		"resource_rule": "无", "contribution_cost": 0, "weapon": "bow",
		"description": "朝鼠标方向射出高速贯穿箭；命中敌人或障碍后返还 5 点法力。",
	},
	"weapon_staff_ember": {
		"name": "法杖·余烬回响", "profession": "武器", "profession_id": "weapon",
		"type": "passive", "tags": ["法杖", "武器技能", "火焰"], "cooldown": 0.0, "mana_cost": 0,
		"resource_rule": "无", "contribution_cost": 0, "weapon": "staff",
		"description": "火焰技能命中时追加一次小范围余烬爆炸，并额外施加一层燃烧。",
	},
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


func initial_skills(profession_id: String) -> Array[String]:
	var result: Array[String] = []
	for skill_id in INITIAL_SKILLS.get(profession_id, []):
		result.append(str(skill_id))
	return result


func weapon_skill_for(weapon_item_id: String) -> String:
	return str(WEAPON_SKILLS.get(weapon_item_id, ""))


func is_known_weapon_item(weapon_item_id: String) -> bool:
	return weapon_item_id in STARTER_WEAPON_ITEMS or WEAPON_SKILLS.has(weapon_item_id)


func has_weapon_skill(weapon_item_id: String) -> bool:
	return not weapon_skill_for(weapon_item_id).is_empty()


func resource_passive_for(profession_id: String) -> String:
	return str(RESOURCE_PASSIVES.get(profession_id, ""))


func skill_name(skill_id: String) -> String:
	return str(SKILLS.get(skill_id, {}).get("name", skill_id))


func validate_catalog() -> bool:
	var ok := true
	if SKILLS.size() != 45:
		push_error("SkillCatalog expected 45 entries, found %d" % SKILLS.size())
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
		if str(data.get("type", "")) == "active":
			if float(data.get("cooldown", 0.0)) <= 0.0:
				push_error("SkillCatalog %s active cooldown must be > 0" % skill_id)
				ok = false
			if int(data.get("mana_cost", 0)) <= 0:
				push_error("SkillCatalog %s active mana cost must be > 0" % skill_id)
				ok = false
	return ok
