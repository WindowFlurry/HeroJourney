extends Node

# 三个守护者的战后誓约。每个 Boss 固定三张：职业卡 + 生存卡 + 冒险卡。
# 数值刻意压低，作为玩法变化而不是纯数值滚雪球。

const BOSS_NAMES := {
	"moir": "灰袍守林人 · 莫尔",
	"roland": "失誓骑士 · 罗兰",
	"ska": "赤烬龙裔 · 斯卡",
}

const BOSS_ORDER: Array[String] = ["moir", "roland", "ska"]

const CARDS := {
	"moir_warrior": {
		"boss": "moir", "type": "职业", "profession": "warrior",
		"name": "余烬冲锋",
		"desc": "冲锋期间，身边的敌人受到 3 次 2 点灼烧伤害。",
	},
	"moir_ranger": {
		"boss": "moir", "type": "职业", "profession": "ranger",
		"name": "猎影",
		"desc": "翻滚后 1.5 秒内，下一箭穿透敌人。",
	},
	"moir_mage": {
		"boss": "moir", "type": "职业", "profession": "mage",
		"name": "闪现爆裂",
		"desc": "闪现落点造成 5 点范围伤害。",
	},
	"moir_survival": {
		"boss": "moir", "type": "生存", "profession": "",
		"name": "守夜",
		"desc": "每击杀 6 个敌人，回复 5 点生命。",
	},
	"moir_risk": {
		"boss": "moir", "type": "冒险", "profession": "",
		"name": "赌誓",
		"desc": "攻击 +10%，最大生命 -8%。",
	},

	"roland_warrior": {
		"boss": "roland", "type": "职业", "profession": "warrior",
		"name": "反击誓",
		"desc": "受击后 1.5 秒内，下一次攻击 +25% 并击退。",
	},
	"roland_ranger": {
		"boss": "roland", "type": "职业", "profession": "ranger",
		"name": "五连射",
		"desc": "三连射改为五连射，每箭伤害降低。",
	},
	"roland_mage": {
		"boss": "roland", "type": "职业", "profession": "mage",
		"name": "分裂火球",
		"desc": "蓄力火球命中后分裂成 3 个小火球，每个 25% 伤害。",
	},
	"roland_survival": {
		"boss": "roland", "type": "生存", "profession": "",
		"name": "铁壁",
		"desc": "生命低于 30% 时获得 8 点护盾，每 60 秒一次。",
	},
	"roland_risk": {
		"boss": "roland", "type": "冒险", "profession": "",
		"name": "满誓",
		"desc": "满血时攻击 +12%，受伤后失效。",
	},

	"ska_warrior": {
		"boss": "ska", "type": "职业", "profession": "warrior",
		"name": "破阵",
		"desc": "冲锋冷却 -12%，冲锋伤害 +2。",
	},
	"ska_ranger": {
		"boss": "ska", "type": "职业", "profession": "ranger",
		"name": "潮步",
		"desc": "翻滚冷却 -12%，翻滚后 1.5 秒攻速 +12%。",
	},
	"ska_mage": {
		"boss": "ska", "type": "职业", "profession": "mage",
		"name": "双焰",
		"desc": "闪现冷却 -12%，闪现后下一发火球范围 +20%。",
	},
	"ska_survival": {
		"boss": "ska", "type": "生存", "profession": "",
		"name": "药草",
		"desc": "药草与药水回复 +20%，使用速度 +15%。",
	},
	"ska_risk": {
		"boss": "ska", "type": "冒险", "profession": "",
		"name": "赤潮",
		"desc": "攻击 +8%，防御 -1。",
	},
}

const CLASS_CARDS := {
	"moir": {"warrior": "moir_warrior", "ranger": "moir_ranger", "mage": "moir_mage"},
	"roland": {"warrior": "roland_warrior", "ranger": "roland_ranger", "mage": "roland_mage"},
	"ska": {"warrior": "ska_warrior", "ranger": "ska_ranger", "mage": "ska_mage"},
}

const UNIVERSAL_CARDS := {
	"moir": ["moir_survival", "moir_risk"],
	"roland": ["roland_survival", "roland_risk"],
	"ska": ["ska_survival", "ska_risk"],
}


func offer_for(boss_id: String, profession: String) -> Array[String]:
	var result: Array[String] = []
	var class_map: Dictionary = CLASS_CARDS.get(boss_id, {})
	var class_id := str(class_map.get(profession, class_map.get("warrior", "")))
	if not class_id.is_empty():
		result.append(class_id)
	var universal = UNIVERSAL_CARDS.get(boss_id, [])
	if universal is Array:
		for card_id in universal:
			result.append(str(card_id))
	return result


func card(card_id: String) -> Dictionary:
	var data = CARDS.get(card_id, {})
	return data if data is Dictionary else {}


func card_name(card_id: String) -> String:
	return str(card(card_id).get("name", "未知誓约"))


func boss_name(boss_id: String) -> String:
	return str(BOSS_NAMES.get(boss_id, "守护者"))
