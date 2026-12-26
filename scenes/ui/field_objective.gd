extends RefCounted

# The map supplies the local waypoint; the quest system owns all story transitions.
static func describe(region: String, marker: Dictionary, hint: String, scene: Node, phase: int) -> PackedStringArray:
	if QuestSystem.story_finished():
		return ["", ""]
	var target := str(marker.get("name", ""))
	if Global.valos_defeated:
		return ["灰烬之后", "与米拉完成最后的誓约" if region == "guild_interior" else "返回白鹿镇公会，与米拉交谈"]
	match region:
		"grayfir_village":
			if not Global.gareth_talked:
				return ["黎明之前", "在村中房屋旁找加雷斯爵士"]
			if Global.profession.is_empty():
				return ["神的注视", "出北门，沿%s前往神谕山谷" % MinimapData.region_name("route_101")]
			if not Global.tutorial_attack_done:
				return ["初次握剑", "训练木桩旁按 [%s] 普攻两次" % Settings.binding_text("action")]
			if not Global.prologue_chest_opened:
				return ["领取补给", "打开训练场东侧的新手补给箱"]
			if not Global.east_gate_cleared:
				return ["翼兽来袭", "前往灰杉村东门，击退翼蜥"]
			return ["前往白鹿镇", "出东门，沿灰鹿古道向东走"]
		"route_101", "sacred_valley":
			if Global.profession.is_empty():
				return ["选择职业", "触摸职业石碑，选择职业" if region == "sacred_valley" else "沿山径向北进入神谕山谷"]
			return ["返回灰杉村", "向南沿神谕山径返回灰杉村"]
		"east_gate":
			if Global.east_gate_cleared:
				return ["前往白鹿镇", "沿东侧道路进入灰鹿古道"]
			return ["翼兽来袭", hint if not hint.is_empty() else "守住灰杉村东门"]
		"route_110":
			return ["前往白鹿镇", "沿灰鹿古道向东进入白鹿镇"]
		"white_deer_town", "guild_interior":
			return _town(region == "guild_interior")
		"route_120", "route_130", "route_140":
			if marker.get("target_world_id") == "white_deer":
				return ["返回白鹿镇", hint if hint.contains("返回") else "沿原路返回白鹿镇"]
			var direction := "南" if region == "route_120" else ("北" if region == "route_130" else "东")
			return ["寻找誓火", "沿道路向%s进入%s" % [direction, target]]
		"birch_woodland":
			if Global.first_stele_lit:
				return ["林地誓火已燃", target]
			if Global.boss_defeated:
				return ["林地誓火", "在莫尔身后的石碑点燃誓火"]
			if Global.bridge_repaired:
				return ["林地守护者", "过桥击败灰袍守林人莫尔"]
			var stage := Global.bridge_repair_stage
			var found := stage + int(Global.inventory.get("material", 0))
			if found >= 3 or target == "前哨木桥":
				return ["修复前哨木桥", "已修 %d/3 · 长按 [%s] 修桥" % [stage, Settings.binding_text("interact")]]
			var next := "沿血迹追踪伐木队" if target == "追踪伐木队" else "寻找" + target
			if target == "营地建材":
				next = "拾取营地建材"
			return ["修复前哨木桥", "建材 %d/3 · %s" % [found, next]]
		"monastery":
			if Global.second_stele_lit:
				return ["誓约誓火已燃", target]
			if Global.roland_defeated:
				return ["誓约誓火", "在礼拜堂祭坛前点燃誓火"]
			if scene != null and scene.get("bell_defense_active") == true:
				var action := "返回钟楼" if scene.bell_leave_timer > 0 else "守住钟楼"
				return [action, "剩余 %d 秒，留在守钟区域" % ceili(scene.bell_defense_timer)]
			if scene != null and scene.get("escort_active") == true and not Global.monastery_escort_complete:
				return ["护送伊莲", "跟紧伊莲，护送她到钟楼庭院"]
			return ["失誓修道院", hint if not hint.is_empty() else target]
		"coast":
			if Global.third_stele_lit:
				return ["海潮誓火已燃", target]
			if Global.ska_defeated:
				return ["海潮誓火", "在龙骨祭坛后方点燃誓火"]
			if Global.coast_lighthouse_lit and not Global.coast_beam_aligned and target.ends_with("铜镜"):
				var count := int(Global.coast_mirror_cliff) + int(Global.coast_mirror_cave) + int(Global.coast_mirror_wreck)
				var guarded := not Global.coast_mirror_cliff_guard
				if Global.coast_mirror_cliff:
					guarded = not Global.coast_mirror_wreck_guard if Global.coast_mirror_cave else not Global.coast_mirror_cave_guard
				return ["校准铜镜 %d/3" % count, ("击败守卫后转动" if guarded else "转动") + target]
			if Global.coast_beam_aligned and not Global.coast_tide_key:
				return ["打开潮门", "拾取潮门钥匙" if Global.coast_tide_guardian_defeated else "击败高台守卫，取得潮门钥匙"]
			return ["赤烬海岸", hint if not hint.is_empty() else target]
		"sea_route":
			return ["烬潮航线", "避开黑礁和沉船，驶向烬冠岛"]
		"final_island":
			return ["誓约终结", "躲避俯冲，趁瓦洛斯落地反击"] if phase >= 2 else ["赤冠之龙", "击败瓦洛斯的第一阶段"]
	var text := hint if not hint.is_empty() else target
	return ["当前目标", text if not text.is_empty() else QuestSystem.current_objective_text()]


static func _town(inside: bool) -> PackedStringArray:
	match QuestSystem.town_goal():
		QuestSystem.TownGoal.REGISTER:
			return ["公会登记", "与接待员米拉交谈" if inside else "前往冒险者公会找米拉登记"]
		QuestSystem.TownGoal.GUARDIANS:
			var routes: PackedStringArray = []
			if not Global.first_stele_lit:
				routes.append("南·林地")
			if not Global.second_stele_lit:
				routes.append("北·修道院")
			if not Global.third_stele_lit:
				routes.append("东·海岸")
			return ["点燃誓火 %d/3" % QuestSystem.guardian_completed_count(), "离开公会，任选一处誓火" if inside else "  ".join(routes)]
		QuestSystem.TownGoal.REPORT:
			return ["三碑共鸣", "向米拉汇报三碑调查结果" if inside else "返回冒险者公会向米拉复命"]
		QuestSystem.TownGoal.SAIL:
			return ["向烬冠岛进发", "离开公会，前往镇东南码头" if inside else "从东南码头乘船前往烬冠岛"]
	return ["", ""]
