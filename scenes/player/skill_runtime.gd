extends Node

signal mana_changed(current: float, maximum: float)
signal armor_changed(current: float, maximum: float)
signal resource_changed(current: float, maximum: float)
signal skill_cast(slot_index: int, skill_id: String)

const SLOT_COUNT := 4
const ARMOR_CAP_RATIO := 1.5
const BOSS_STABILITY_MAX := 100.0
const BOSS_STABILITY_REGEN := 8.0
const BOSS_BREAK_DURATION := 2.0
const BOSS_BREAK_VULNERABILITY := 0.15

const PROFESSION_STATS := {
	"warrior": {
		"mana": 60.0, "armor": 60.0, "mana_regen": 3.0, "cast_pause": 0.8,
		"armor_regen": 12.0, "armor_delay": 3.0,
	},
	"ranger": {
		"mana": 90.0, "armor": 40.0, "mana_regen": 4.0, "cast_pause": 0.6,
		"armor_regen": 10.0, "armor_delay": 3.3,
	},
	"mage": {
		"mana": 130.0, "armor": 28.0, "mana_regen": 5.0, "cast_pause": 0.5,
		"armor_regen": 8.0, "armor_delay": 3.6,
	},
}

const ELEMENT_COLORS := {
	"fire": Color(1.0, 0.38, 0.12),
	"frost": Color(0.45, 0.82, 1.0),
	"lightning": Color(0.82, 0.68, 1.0),
	"arcane": Color(0.48, 0.68, 1.0),
	"time": Color(0.82, 0.72, 0.3),
	"physical": Color(0.96, 0.78, 0.42),
}

var player: CharacterBody2D
var profession_id := ""
var max_mana := 60.0
var mana := 60.0
var mana_regen := 3.0
var cast_pause := 0.8
var base_armor_max := 60.0
var base_armor := 60.0
var temporary_armor := 0.0
var temporary_armor_time := 0.0
var armor_regen_rate := 12.0
var armor_regen_delay := 3.0
var armor_regen_wait := 0.0

var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var cooldown_totals: Array[float] = [1.0, 1.0, 1.0, 1.0]
var weapon_cooldown := 0.0
var weapon_cooldown_total := 1.0
var cast_pause_remaining := 0.0

var resource_value := 0.0
var resource_surge_time := 0.0
var combat_time := 0.0
var has_war_intent := false
var has_focus := false
var has_arcane := false

var counter_stance_time := 0.0
var shield_wall_time := 0.0
var blood_fury_time := 0.0
var ward_time := 0.0
var ward_forbidden_ready := false
var sword_focus_time := 0.0
var roll_haste_time := 0.0
var whirlwind_time := 0.0
var unyielding_cooldown := 0.0
var forbidden_cooldown := 0.0
var steady_aim_time := 0.0
var steady_aim_ready := false
var steady_aim_shot_pending := false
var predator_stacks := 0
var predator_timeout := 0.0
var normal_attack_chain := 0
var normal_chain_timeout := 0.0

var last_spell_id := ""
var last_spell_element := ""
var last_spell_time := -99.0
var pending_echo_source := ""
var pending_echo_element := ""
var pending_echo_damage := 0

var statuses: Dictionary = {}
var boss_stability: Dictionary = {}
var traps: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var pending_casts: Array[Dictionary] = []
var decoys: Array[Dictionary] = []
var _status_clock := 0.0
var _hud_clock := 0.0
var _hud_root: Control
var _hud_layer: CanvasLayer
var _mana_fill: ColorRect
var _armor_fill: ColorRect
var _resource_fill: ColorRect
var _resource_panel: Panel
var _resource_label: Label
var _slot_panels: Array[Panel] = []
var _slot_names: Array[Label] = []
var _slot_keys: Array[Label] = []
var _slot_cooldowns: Array[Label] = []
var _weapon_panel: Panel
var _weapon_label: Label
var _weapon_fill: ColorRect
var _hud_font: SystemFont
var _hud_visibility_timer: Timer


func _ready() -> void:
	player = get_parent() as CharacterBody2D
	set_process(true)
	initialize(str(player.get("profession")))
	call_deferred("_build_hud")


func initialize(profession_value: String) -> void:
	if not PROFESSION_STATS.has(profession_value):
		profession_id = ""
		return
	if profession_id == profession_value and max_mana > 0.0:
		_refresh_passives()
		return
	profession_id = profession_value
	var stats: Dictionary = PROFESSION_STATS[profession_id]
	max_mana = float(stats["mana"])
	mana = max_mana
	mana_regen = float(stats["mana_regen"])
	cast_pause = float(stats["cast_pause"])
	base_armor_max = float(stats["armor"])
	base_armor = base_armor_max
	armor_regen_rate = float(stats["armor_regen"])
	armor_regen_delay = float(stats["armor_delay"])
	temporary_armor = 0.0
	temporary_armor_time = 0.0
	resource_value = 0.0
	resource_surge_time = 0.0
	for i in SLOT_COUNT:
		cooldowns[i] = 0.0
		cooldown_totals[i] = 1.0
	weapon_cooldown = 0.0
	cast_pause_remaining = 0.0
	_refresh_passives()
	_emit_vitals()


func _refresh_passives() -> void:
	var slots := _slots()
	has_war_intent = "warrior_war_intent" in slots
	has_focus = "ranger_focus" in slots
	has_arcane = "mage_ember_sigil" in slots
	if not has_war_intent and profession_id == "warrior":
		resource_value = 0.0
	if not has_focus and profession_id == "ranger":
		resource_value = 0.0
	if not has_arcane and profession_id == "mage":
		resource_value = 0.0
		resource_surge_time = 0.0


func refresh_loadout() -> void:
	for i in SLOT_COUNT:
		cooldowns[i] = 0.0
		cooldown_totals[i] = 1.0
	_refresh_passives()
	_update_hud()


func _slots() -> Array:
	if not Global.skill_slots.has(profession_id):
		return ["", "", "", ""]
	return Global.skill_slots[profession_id]


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_tick_timers(delta)
	_tick_vitals(delta)
	_tick_passives(delta)
	_tick_statuses(delta)
	_tick_traps_and_zones(delta)
	_tick_pending_casts(delta)
	_tick_decoys(delta)
	_hud_clock -= delta
	if _hud_clock <= 0.0:
		_hud_clock = 0.08
		_update_hud()


func _tick_timers(delta: float) -> void:
	for i in SLOT_COUNT:
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	weapon_cooldown = maxf(0.0, weapon_cooldown - delta)
	cast_pause_remaining = maxf(0.0, cast_pause_remaining - delta)
	counter_stance_time = maxf(0.0, counter_stance_time - delta)
	shield_wall_time = maxf(0.0, shield_wall_time - delta)
	blood_fury_time = maxf(0.0, blood_fury_time - delta)
	ward_time = maxf(0.0, ward_time - delta)
	sword_focus_time = maxf(0.0, sword_focus_time - delta)
	roll_haste_time = maxf(0.0, roll_haste_time - delta)
	whirlwind_time = maxf(0.0, whirlwind_time - delta)
	unyielding_cooldown = maxf(0.0, unyielding_cooldown - delta)
	forbidden_cooldown = maxf(0.0, forbidden_cooldown - delta)
	resource_surge_time = maxf(0.0, resource_surge_time - delta)
	if temporary_armor_time > 0.0:
		temporary_armor_time = maxf(0.0, temporary_armor_time - delta)
		if temporary_armor_time <= 0.0:
			temporary_armor = 0.0
	if predator_timeout > 0.0:
		predator_timeout = maxf(0.0, predator_timeout - delta)
		if predator_timeout <= 0.0:
			predator_stacks = 0
	if normal_chain_timeout > 0.0:
		normal_chain_timeout = maxf(0.0, normal_chain_timeout - delta)
		if normal_chain_timeout <= 0.0:
			normal_attack_chain = 0


func _tick_vitals(delta: float) -> void:
	if bool(player.get("dead")):
		return
	var regen_mult := 1.0
	if has_arcane:
		regen_mult += clampf(resource_value / 100.0 * 0.8, 0.0, 0.8)
		if resource_surge_time > 0.0:
			regen_mult *= 2.0
	var mana_gain := mana_regen * regen_mult * delta
	if mana < max_mana:
		mana = minf(max_mana, mana + mana_gain)
	armor_regen_wait = maxf(0.0, armor_regen_wait - delta)
	if armor_regen_wait <= 0.0 and base_armor < base_armor_max:
		var armor_mult := 1.5 if _passive_equipped("warrior_unyielding") and _health_ratio() < 0.35 else 1.0
		base_armor = minf(base_armor_max, base_armor + armor_regen_rate * armor_mult * delta)
		var armor_cap := base_armor_max * ARMOR_CAP_RATIO
		if base_armor + temporary_armor > armor_cap:
			temporary_armor = maxf(0.0, armor_cap - base_armor)


func _tick_passives(delta: float) -> void:
	combat_time = maxf(0.0, combat_time - delta)
	if combat_time <= 0.0:
		if has_war_intent:
			resource_value = maxf(0.0, resource_value - 8.0 * delta)
		if has_focus:
			resource_value = maxf(0.0, resource_value - 5.0 * delta)
	if _passive_equipped("ranger_steady_aim") and not bool(player.get("dead")):
		if float(player.velocity.length()) <= 2.0 and not bool(player.get("input_locked")):
			steady_aim_time += delta
			if steady_aim_time >= 1.0:
				steady_aim_ready = true
		else:
			steady_aim_time = 0.0
			steady_aim_ready = false
	if has_focus and float(player.velocity.length()) > 2.0:
		_gain_focus(1.5 * delta)
	if has_arcane and resource_value >= 100.0 and resource_surge_time <= 0.0:
		resource_surge_time = 3.0
		resource_value = 0.0
		_show_resource_notice("奥能充盈：法力回复翻倍")


func _tick_statuses(delta: float) -> void:
	_status_clock -= delta
	if _status_clock > 0.0:
		return
	_status_clock = 0.1
	var now := Time.get_ticks_msec() / 1000.0
	for id in statuses.keys():
		var entry: Dictionary = statuses[id]
		var target = entry.get("target")
		if target == null or not is_instance_valid(target) or _target_flag(target, "dead", false):
			statuses.erase(id)
			continue
		var move_mult := 1.0
		var attack_locked := false
		if float(entry.get("freeze_until", 0.0)) > now or float(entry.get("root_until", 0.0)) > now or float(entry.get("paralyze_until", 0.0)) > now:
			if _is_boss(target):
				move_mult = 0.62
			else:
				move_mult = 0.0
				attack_locked = true
		elif float(entry.get("slow_until", 0.0)) > now:
			move_mult *= float(entry.get("slow_mult", 0.55))
		elif float(entry.get("time_slow_until", 0.0)) > now:
			move_mult *= 0.35 if _is_boss(target) else 0.6
			attack_locked = true
		_apply_target_move_multiplier(target, move_mult)
		if attack_locked and target.has_method("apply_stagger"):
			target.call("apply_stagger", 0.12)
		if attack_locked and target.get("windup_time") != null:
			target.set("windup_time", maxf(_target_number(target, "windup_time", 0.0), 0.1))
		var burn_until := float(entry.get("burn_until", 0.0))
		var stacks := int(entry.get("burn_stacks", 0))
		if stacks > 0 and burn_until > now:
			var next_tick := float(entry.get("next_burn_tick", 0.0))
			if now >= next_tick:
				entry["next_burn_tick"] = now + 0.5
				var damage := maxi(1, int(round(float(stacks) * 1.5)))
				_safe_damage(target, damage, "burn_tick", ["火焰"])
		if burn_until <= now:
			entry["burn_stacks"] = 0
		if float(entry.get("mark_until", 0.0)) <= now:
			entry["mark_vulnerability"] = 0.0
		if float(entry.get("defense_break_until", 0.0)) <= now:
			entry["defense_break"] = 0.0
		statuses[id] = entry
	_tick_boss_stability(delta)


func _tick_boss_stability(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for id in boss_stability.keys():
		var entry: Dictionary = boss_stability[id]
		var target = entry.get("target")
		if target == null or not is_instance_valid(target) or _target_flag(target, "dead", false):
			boss_stability.erase(id)
			continue
		if float(entry.get("broken_until", 0.0)) > now:
			continue
		if float(entry.get("last_control_at", 0.0)) + 2.0 < now:
			entry["value"] = minf(BOSS_STABILITY_MAX, float(entry.get("value", BOSS_STABILITY_MAX)) + BOSS_STABILITY_REGEN * delta)
		boss_stability[id] = entry


func _tick_traps_and_zones(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in range(traps.size() - 1, -1, -1):
		var trap: Dictionary = traps[i]
		trap["remaining"] = float(trap.get("remaining", 0.0)) - delta
		if float(trap["remaining"]) <= 0.0:
			_remove_trap_visual(trap)
			traps.remove_at(i)
			continue
		if bool(trap.get("triggered", false)):
			continue
		for target in _enemies_in_radius(trap["position"], float(trap.get("radius", 35.0))):
			trap["triggered"] = true
			_trigger_trap(trap, target)
			break
		traps[i] = trap
	for zone in zones:
		var target_pos: Vector2 = zone["position"]
		var radius: float = float(zone.get("radius", 45.0))
		var next_tick: float = float(zone.get("next_tick", 0.0))
		for target in _enemies_in_radius(target_pos, radius):
			if zone.get("kind", "") == "time":
				_apply_time_slow(target, 0.25)
			elif zone.get("kind", "") in ["fire", "tar", "arrow_rain"] and now >= next_tick:
				_deal_damage(target, int(zone.get("damage", 2)), str(zone.get("source", "")), zone.get("tags", []))
				if zone.get("kind", "") == "fire":
					_apply_burn(target, 2.5, ["火焰"])
					if str(zone.get("source", "")) == "mage_fire_wall" and _is_boss(target):
						_damage_boss_stability(target, 4.0, "mage_fire_wall")
				elif zone.get("kind", "") == "arrow_rain":
					_refresh_predator(target)
		if now >= next_tick:
			zone["next_tick"] = now + float(zone.get("tick", 0.4))


func _tick_pending_casts(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in range(pending_casts.size() - 1, -1, -1):
		var entry: Dictionary = pending_casts[i]
		entry["time"] = float(entry.get("time", 0.0)) - delta
		if float(entry["time"]) > 0.0:
			pending_casts[i] = entry
			continue
		pending_casts.remove_at(i)
		match str(entry.get("skill_id", "")):
			"mage_charged_orb":
				var extra_cost := 6
				if mana >= extra_cost:
					mana -= extra_cost
					entry["area"] = 1.45
				else:
					entry["area"] = 1.0
				_fire_projectile(entry["direction"], maxi(1, int(round(_weapon_damage() * 2.0))), 180.0, ELEMENT_COLORS["arcane"], 8.0, true, "orb", false, false, float(entry.get("area", 1.0)), "mage_charged_orb")
			"mage_meteor":
				_cast_meteor(entry["position"])
		entry["executed_at"] = now


func _tick_decoys(delta: float) -> void:
	for i in range(decoys.size() - 1, -1, -1):
		var decoy: Dictionary = decoys[i]
		decoy["remaining"] = float(decoy.get("remaining", 0.0)) - delta
		var node = decoy.get("node")
		if node != null and is_instance_valid(node):
			decoy["health"] = int(node.get("health"))
		if float(decoy["remaining"]) <= 0.0 or node == null or not is_instance_valid(node) or int(decoy.get("health", 1)) <= 0:
			if node != null and is_instance_valid(node):
				_explode_decoy(decoy)
			decoys.remove_at(i)


func _passive_equipped(skill_id: String) -> bool:
	return skill_id in _slots()


func _health_ratio() -> float:
	return float(player.get("health")) / maxf(float(player.get("max_health")), 1.0)


func _weapon_damage() -> int:
	return int(player.call("get_weapon_damage"))


func get_slot_skill(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= SLOT_COUNT:
		return ""
	return str(_slots()[slot_index])


func get_slot_cooldown(slot_index: int) -> float:
	if slot_index < 0 or slot_index >= SLOT_COUNT:
		return 0.0
	return cooldowns[slot_index]


func get_slot_cooldown_total(slot_index: int) -> float:
	if slot_index < 0 or slot_index >= SLOT_COUNT:
		return 1.0
	return cooldown_totals[slot_index]


func get_weapon_skill_id() -> String:
	var weapon_item_id := ""
	if player != null and player.has_method("get_equipped_weapon_item"):
		weapon_item_id = str(player.call("get_equipped_weapon_item"))
	return SkillCatalog.weapon_skill_for(weapon_item_id)


func refresh_weapon_skill() -> void:
	weapon_cooldown = 0.0
	weapon_cooldown_total = 1.0
	_update_hud()


func get_weapon_cooldown() -> float:
	return weapon_cooldown


func get_weapon_cooldown_total() -> float:
	return weapon_cooldown_total


func get_total_armor() -> float:
	return base_armor + temporary_armor


func get_resource_name() -> String:
	match profession_id:
		"warrior":
			return "战意"
		"ranger":
			return "专注"
		"mage":
			return "奥能"
	return ""


func has_resource() -> bool:
	return has_war_intent or has_focus or has_arcane


func can_configure_skills() -> bool:
	if profession_id.is_empty() or player == null:
		return false
	if bool(player.get("dead")) or bool(player.get("sailing_mode")):
		return false
	return true


func cast_slot(slot_index: int) -> bool:
	if player == null or bool(player.get("dead")) or bool(player.get("sailing_mode")) or bool(player.get("input_locked")):
		return false
	if cast_pause_remaining > 0.0:
		return false
	var skill_id := get_slot_skill(slot_index)
	if skill_id.is_empty():
		_notice("技能槽 %d 为空" % (slot_index + 1))
		return false
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty():
		return false
	if not Global.has_learned_skill(skill_id, profession_id):
		_notice("该技能尚未获得")
		return false
	if str(data.get("type", "")) == "passive":
		_notice("%s 是被动技能，装配后自动生效" % str(data.get("name", skill_id)))
		return false
	if cooldowns[slot_index] > 0.0:
		return false
	if skill_id == "warrior_blood_fury":
		var current_health := int(player.get("health"))
		var minimum_health := maxi(1, int(float(player.get("max_health")) * 0.1))
		if current_health <= minimum_health:
			_notice("生命过低，无法进入嗜血")
			return false
	var cost := int(data.get("mana_cost", 0))
	if mana + 0.001 < float(cost):
		_notice("法力不足")
		return false
	mana -= float(cost)
	var total_cooldown := _modified_cooldown(skill_id, float(data.get("cooldown", 1.0)))
	cooldown_totals[slot_index] = total_cooldown
	cooldowns[slot_index] = total_cooldown
	cast_pause_remaining = cast_pause
	combat_time = 6.0
	_prepare_spell_echo(skill_id, data)
	var ok := _execute_active(skill_id)
	if ok:
		skill_cast.emit(slot_index, skill_id)
		player.emit_signal("training_action", "skill")
	return ok


func use_weapon_skill() -> bool:
	if player == null or bool(player.get("dead")) or bool(player.get("sailing_mode")) or bool(player.get("input_locked")):
		return false
	var skill_id := get_weapon_skill_id()
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty():
		_notice("当前武器没有武器技能")
		return false
	if str(data.get("type", "")) == "passive":
		_notice("%s 是被动效果，已随武器自动生效" % str(data.get("name", skill_id)))
		player.emit_signal("training_action", "weapon_skill")
		return true
	if weapon_cooldown > 0.0:
		return false
	if cast_pause_remaining > 0.0:
		return false
	var cost := int(data.get("mana_cost", 0))
	if mana + 0.001 < float(cost):
		_notice("法力不足")
		return false
	mana -= float(cost)
	weapon_cooldown_total = float(data.get("cooldown", 1.0))
	weapon_cooldown = weapon_cooldown_total
	combat_time = 6.0
	match skill_id:
		"weapon_sword_focus":
			sword_focus_time = 5.0
			add_temporary_armor(10.0, 6.0)
			_burst(player.global_position, Color(1.0, 0.82, 0.34), 44.0)
		"weapon_bow_gale":
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 1.6))), 330.0, Color(0.75, 1.0, 0.55), 3.5, false, "arrow", true, false, 1.0, skill_id)
	_notice(str(data.get("name", skill_id)))
	return true


func _modified_cooldown(skill_id: String, base: float) -> float:
	var data := SkillCatalog.get_skill(skill_id)
	var tags: Array = data.get("tags", [])
	if "陷阱" in tags and _passive_equipped("ranger_trap_mastery"):
		base *= 0.8
	return maxf(0.1, base)


func _execute_active(skill_id: String) -> bool:
	match skill_id:
		"warrior_breach_charge":
			_cast_breach_charge()
		"warrior_horizontal_slash":
			_cast_horizontal_slash()
		"warrior_guard_step":
			_cast_guard_step()
		"warrior_shield_wall":
			shield_wall_time = 6.0
			add_temporary_armor(30.0, 6.0)
			_burst(player.global_position, Color(0.65, 0.78, 1.0), 50.0)
		"warrior_shield_shock":
			_cast_shield_shock()
		"warrior_counter_stance":
			counter_stance_time = 2.5
			_burst(player.global_position, Color(1.0, 0.56, 0.24), 38.0)
			_notice("反击架势")
		"warrior_earthshaker_roar":
			_cast_earthshaker()
		"warrior_whirlwind":
			_start_whirlwind()
		"warrior_execution":
			_cast_execution()
		"warrior_blood_fury":
			return _cast_blood_fury()
		"ranger_evasive_roll":
			_move_player(_movement_aim(), 112.0, 0.28)
			roll_haste_time = 1.2
		"ranger_triple_shot":
			for angle in [-0.17, 0.0, 0.17]:
				_fire_projectile(_aim().rotated(float(angle)), maxi(1, int(round(_weapon_damage() * 1.05))), 280.0, Color(0.92, 0.82, 0.38), 3.0, false, "arrow", false, false, 1.0, skill_id)
		"ranger_binding_arrow":
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 1.35))), 250.0, Color(0.58, 0.88, 0.45), 4.0, false, "arrow", false, false, 1.0, skill_id)
		"ranger_cloud_piercer":
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 1.45))), 360.0, Color(0.76, 1.0, 0.72), 4.0, false, "arrow", true, false, 1.0, skill_id)
		"ranger_bear_trap":
			_place_trap("bear", player.get_global_mouse_position(), 18.0, 35.0)
		"ranger_tar_trap":
			_place_trap("tar", player.get_global_mouse_position(), 8.0, 52.0)
		"ranger_decoy":
			_place_decoy(player.global_position + _aim() * 38.0)
		"ranger_hunters_mark":
			_cast_hunters_mark()
		"ranger_arrow_rain":
			_add_zone("arrow_rain", player.get_global_mouse_position(), 58.0, 2.0, 0.32, maxi(2, int(round(_weapon_damage() * 0.55))), "ranger_arrow_rain", ["输出"])
		"ranger_backstep_shot":
			var back := _movement_aim() * -1.0
			if back == Vector2.ZERO:
				back = -_aim()
			_move_player(back, 86.0, 0.18)
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 1.2))), 300.0, Color(0.92, 0.82, 0.38), 3.0, false, "arrow", false, false, 1.0, skill_id)
		"mage_blink":
			_move_player(_aim(), 118.0, 0.1)
			get_tree().create_timer(0.11).timeout.connect(_finish_blink)
		"mage_arcane_bolt":
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 0.82))), 220.0, ELEMENT_COLORS["arcane"], 5.0, false, "orb", false, false, 1.0, skill_id)
		"mage_charged_orb":
			pending_casts.append({"skill_id": skill_id, "time": 0.65, "direction": _aim(), "area": 1.0})
			_mage_cast_signal()
		"mage_frost_nova":
			_area_damage(player.global_position, 88.0, maxi(1, int(round(_weapon_damage() * 1.3))), skill_id, ["冰霜"])
			for target in _enemies_in_radius(player.global_position, 88.0):
				_apply_control(target, "freeze", 1.0, 18.0)
				_apply_element(target, "frost", 3.0)
			_burst(player.global_position, ELEMENT_COLORS["frost"], 92.0)
		"mage_ice_lance":
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 1.45))), 300.0, ELEMENT_COLORS["frost"], 5.0, false, "orb", true, false, 1.0, skill_id)
		"mage_chain_lightning":
			_cast_chain_lightning()
		"mage_fire_wall":
			_cast_fire_wall()
		"mage_meteor":
			var delay := 1.2
			if _passive_equipped("mage_forbidden_mastery") and forbidden_cooldown <= 0.0:
				delay *= 0.7
				forbidden_cooldown = 20.0
				mana = minf(max_mana, mana + float(int(round(float(SkillCatalog.get_skill(skill_id).get("mana_cost", 45)) * 0.15))))
			pending_casts.append({"skill_id": skill_id, "time": delay, "position": player.get_global_mouse_position()})
			_show_forbidden_warning(player.get_global_mouse_position(), 1.0)
		"mage_time_prison":
			_add_zone("time", player.get_global_mouse_position(), 64.0, 3.0, 0.2, 0, skill_id, ["时空"])
			for target in _enemies_in_radius(player.get_global_mouse_position(), 64.0):
				_apply_time_slow(target, 3.0)
				if _is_boss(target):
					_damage_boss_stability(target, 12.0, skill_id)
		"mage_ward":
			add_temporary_armor(25.0, 8.0)
			ward_time = 10.0
			ward_forbidden_ready = true
			_burst(player.global_position, ELEMENT_COLORS["arcane"], 44.0)
		_:
			return false
	return true


func _cast_breach_charge() -> void:
	var start := player.global_position
	_move_player(_aim(), 112.0, 0.22)
	get_tree().create_timer(0.23).timeout.connect(_finish_breach_charge.bind(start))
	get_tree().create_timer(0.24).timeout.connect(add_temporary_armor.bind(15.0, 6.0))


func _finish_breach_charge(start: Vector2) -> void:
	if bool(player.get("dead")):
		return
	var end := player.global_position
	for target in _enemies_in_corridor(start, end, 28.0):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.5))), "warrior_breach_charge", ["近战", "控制"])
		var away: Vector2 = target.global_position - player.global_position
		if away == Vector2.ZERO:
			away = _aim()
		if target.has_method("apply_knockback"):
			target.call("apply_knockback", away.normalized(), 220.0, 0.22)
		else:
			target.set("velocity", away.normalized() * 220.0)
		_apply_control(target, "stagger", 0.45, 10.0)


func _cast_horizontal_slash() -> void:
	player.call("_play_profession_attack_animation")
	for target in _enemies_in_cone(70.0, deg_to_rad(58.0)):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.85))), "warrior_horizontal_slash", ["近战", "控制"])
		_apply_control(target, "stun", 0.55, 15.0)
	_burst(player.global_position + _aim() * 30.0, Color(1.0, 0.72, 0.28), 50.0)


func _cast_guard_step() -> void:
	var direction := _movement_aim()
	if direction == Vector2.ZERO:
		direction = _aim().orthogonal()
	_move_player(direction, 74.0, 0.18)
	get_tree().create_timer(0.2).timeout.connect(add_temporary_armor.bind(12.0, 6.0))


func _cast_shield_shock() -> void:
	var expanded := false
	if get_total_armor() >= 10.0:
		expanded = _consume_armor(10.0)
	var radius := 90.0 if expanded or shield_wall_time > 0.0 else 62.0
	var center: Vector2 = player.global_position + _aim() * 24.0
	for target in _enemies_in_radius(center, radius):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.5))), "warrior_shield_shock", ["范围", "控制"])
		_apply_control(target, "stun", 0.9, 18.0)
	_burst(center, Color(0.72, 0.82, 1.0), radius)


func _cast_earthshaker() -> void:
	for target in _enemies_in_radius(player.global_position, 92.0):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.4))), "warrior_earthshaker_roar", ["控制", "聚怪"])
		if not _is_boss(target):
			var to_player: Vector2 = player.global_position - target.global_position
			target.global_position = target.global_position + to_player.normalized() * 24.0
			_apply_control(target, "slow", 2.0, 12.0)
			if target.get("player") != null:
				target.set("aggro_timer", 3.0)
		else:
			_apply_control(target, "slow", 1.2, 18.0)
	_burst(player.global_position, Color(1.0, 0.54, 0.2), 96.0)
	player.call("_shake_screen", 4.0, 0.22)


func _start_whirlwind() -> void:
	whirlwind_time = 1.8
	pending_casts.append({"skill_id": "warrior_whirlwind_control", "time": 1.8, "tick_at": 0.0})
	get_tree().create_timer(0.01).timeout.connect(_whirlwind_tick.bind(5))


func _whirlwind_tick(remaining: int) -> void:
	if remaining <= 0 or bool(player.get("dead")):
		return
	for target in _enemies_in_radius(player.global_position, 62.0):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 0.7))), "warrior_whirlwind", ["近战", "持续"])
	_burst(player.global_position, Color(1.0, 0.66, 0.28), 48.0)
	get_tree().create_timer(0.34).timeout.connect(_whirlwind_tick.bind(remaining - 1))


func _cast_execution() -> void:
	var target := _nearest_to_point(player.get_global_mouse_position(), 130.0)
	if target == null:
		return
	var max_health := _target_number(target, "max_health", 1.0)
	var health := _target_number(target, "health", max_health)
	var multiplier := 2.2 + clampf(1.0 - health / maxf(max_health, 1.0), 0.0, 1.0) * 1.4
	_deal_damage(target, maxi(1, int(round(_weapon_damage() * multiplier))), "warrior_execution", ["单体", "输出"])
	if _target_flag(target, "dead", false):
		mana = minf(max_mana, mana + ceil(float(SkillCatalog.get_skill("warrior_execution").get("mana_cost", 25)) * 0.5))
	_burst(target.global_position, Color(1.0, 0.32, 0.12), 46.0)


func _cast_blood_fury() -> bool:
	var health := int(player.get("health"))
	var max_health := int(player.get("max_health"))
	var minimum := maxi(1, int(float(max_health) * 0.1))
	var cost := mini(int(float(health) * 0.2), maxi(0, health - minimum))
	if cost <= 0:
		_notice("生命过低，无法进入嗜血")
		return false
	player.set("health", health - cost)
	player.emit_signal("health_changed", health - cost, max_health)
	blood_fury_time = 5.0
	return true


func _cast_hunters_mark() -> void:
	var target := _nearest_to_point(player.get_global_mouse_position(), 240.0)
	if target == null:
		return
	var duration := 6.0
	var vulnerability := 0.15
	if has_focus and resource_value >= 40.0:
		resource_value -= 40.0
		duration = 10.0
		vulnerability = 0.25
	var entry := _status_entry(target)
	var now := Time.get_ticks_msec() / 1000.0
	entry["mark_until"] = now + duration
	entry["mark_vulnerability"] = vulnerability
	statuses[target.get_instance_id()] = entry
	_burst(target.global_position, Color(1.0, 0.58, 0.2), 40.0)


func _cast_chain_lightning() -> void:
	var targets: Array[Node2D] = []
	var first := _nearest_to_point(player.get_global_mouse_position(), 220.0)
	if first == null:
		return
	targets.append(first)
	var current := first
	while targets.size() < 3:
		var next := _nearest_to_point(current.global_position, 105.0, targets)
		if next == null:
			break
		targets.append(next)
		current = next
	var previous := player.global_position + Vector2(0, -14)
	for i in targets.size():
		var target := targets[i]
		var line := Line2D.new()
		line.width = 3.0
		line.default_color = Color(0.76, 0.58, 1.0, 0.9)
		line.points = PackedVector2Array([previous, _target_center(target)])
		_host().add_child(line)
		line.z_index = 6
		var line_tween := line.create_tween()
		line_tween.tween_property(line, "modulate:a", 0.0, 0.22)
		line_tween.tween_callback(line.queue_free)
		var damage := maxi(1, int(round(_weapon_damage() * (1.25 - i * 0.22))))
		_deal_damage(target, damage, "mage_chain_lightning", ["雷电"])
		_apply_control(target, "paralyze", 0.8, 15.0)
		previous = _target_center(target)


func _cast_fire_wall() -> void:
	var center: Vector2 = player.get_global_mouse_position()
	var tangent := _aim().orthogonal()
	for i in 5:
		var point := center + tangent * float(i - 2) * 22.0
		_add_zone("fire", point, 22.0, 4.0, 0.45, maxi(1, int(round(_weapon_damage() * 0.55))), "mage_fire_wall", ["火焰"])


func _cast_meteor(position: Vector2) -> void:
	_area_damage(position, 112.0, maxi(1, int(round(_weapon_damage() * 3.2))), "mage_meteor", ["火焰", "禁咒"])
	for target in _enemies_in_radius(position, 112.0):
		_apply_burn(target, 4.0, ["火焰", "禁咒"], 2)
		if _is_boss(target):
			_damage_boss_stability(target, 25.0, "mage_meteor")
	_burst(position, Color(1.0, 0.28, 0.05), 122.0)
	player.call("_shake_screen", 5.0, 0.35)


func _finish_blink() -> void:
	if bool(player.get("dead")):
		return
	_area_damage(player.global_position, 26.0, maxi(1, int(round(_weapon_damage() * 0.9))), "mage_blink", ["奥术"])
	_burst(player.global_position, ELEMENT_COLORS["arcane"], 40.0)


func _move_player(direction_value: Vector2, distance: float, duration: float) -> void:
	var direction := direction_value.normalized()
	if direction == Vector2.ZERO:
		direction = _aim()
	player.set("dash_dir", direction)
	player.set("dash_speed", distance / maxf(duration, 0.01))
	player.set("dash_duration", duration)
	player.set("dash_damage", 0)
	player.set("dash_timer", duration)
	player.set("dash_trail_timer", 0.0)
	player.set("dash_hit", {})
	player.set("collision_layer", 0)
	player.set("collision_mask", 1)
	Sfx.play("dash")


func _aim() -> Vector2:
	var value: Vector2 = player.get("mouse_direction")
	if value == Vector2.ZERO:
		value = player.get("last_direction")
	return value.normalized()


func _movement_aim() -> Vector2:
	var value: Vector2 = player.get("direction")
	if value == Vector2.ZERO:
		value = player.get("last_direction")
	return value.normalized()


func _fire_projectile(
	direction_value: Vector2,
	damage: int,
	speed: float,
	color: Color,
	radius: float,
	explode: bool,
	style: String,
	pierce: bool,
	split: bool,
	area: float,
	source: String
) -> void:
	player.call(
		"_fire_prologue_projectile", direction_value, damage, speed, color, radius,
		explode, style, pierce, split, area, source
	)


func _host() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null else player.get_parent()


func _target_center(target: Node2D) -> Vector2:
	if target.get("is_boss") == true or _target_number(target, "max_health", 0.0) >= 150.0:
		return target.global_position + Vector2(0, -62)
	if target.is_in_group("TrainingDummies"):
		return target.global_position + Vector2(0, -16)
	return target.global_position + Vector2(0, -11)


func _enemies_in_radius(center: Vector2, radius: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("Enemies"):
		var target := node as Node2D
		if not _is_damageable_enemy(target):
			continue
		if _target_center(target).distance_to(center) <= radius + (22.0 if _is_boss(target) else 4.0):
			result.append(target)
	return result


func _enemies_in_cone(reach: float, half_angle: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	var facing := _aim()
	for node in get_tree().get_nodes_in_group("Enemies"):
		var target := node as Node2D
		if not _is_damageable_enemy(target):
			continue
		var offset := _target_center(target) - player.global_position
		if offset.length() <= reach + (20.0 if _is_boss(target) else 4.0) and (offset.length() < 1.0 or absf(facing.angle_to(offset)) <= half_angle):
			result.append(target)
	return result


func _enemies_in_corridor(start: Vector2, end: Vector2, width: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("Enemies"):
		var target := node as Node2D
		if not _is_damageable_enemy(target):
			continue
		var closest := Geometry2D.get_closest_point_to_segment(_target_center(target), start, end)
		if closest.distance_to(_target_center(target)) <= width + (20.0 if _is_boss(target) else 4.0):
			result.append(target)
	return result


func _nearest_to_point(point: Vector2, radius: float, exclude: Array = []) -> Node2D:
	var best: Node2D
	var best_distance := radius
	for node in get_tree().get_nodes_in_group("Enemies"):
		var target := node as Node2D
		if not _is_damageable_enemy(target) or target in exclude:
			continue
		var distance := _target_center(target).distance_to(point)
		if distance <= best_distance:
			best_distance = distance
			best = target
	return best


func _area_damage(center: Vector2, radius: float, damage: int, source: String, tags: Array) -> void:
	for target in _enemies_in_radius(center, radius):
		_deal_damage(target, damage, source, tags)


func _deal_damage(target: Node2D, base_damage: int, source_id: String, tags: Array) -> int:
	if target == null or not is_instance_valid(target) or _target_flag(target, "dead", false):
		return 0
	var entry := _status_entry(target)
	var multiplier := 1.0 + float(entry.get("mark_vulnerability", 0.0)) + float(entry.get("defense_break", 0.0))
	multiplier *= _boss_vulnerability_multiplier(target)
	if source_id.begins_with("ranger_") and _passive_equipped("ranger_focus") and resource_value >= 60.0:
		multiplier *= 1.15
	if source_id.begins_with("ranger_") and predator_stacks > 0:
		multiplier *= 1.0 + predator_stacks * 0.03
	if source_id == "mage_ice_lance" and float(entry.get("freeze_until", 0.0)) > Time.get_ticks_msec() / 1000.0:
		multiplier *= 1.4
		entry["freeze_until"] = 0.0
		statuses[target.get_instance_id()] = entry
	var final_damage := maxi(1, int(round(float(base_damage) * multiplier)))
	if target.has_method("take_damage_from"):
		target.call("take_damage_from", final_damage, player.global_position)
	elif target.has_method("take_damage"):
		target.call("take_damage", final_damage)
	_after_hit(target, final_damage, source_id, tags)
	return final_damage


func _safe_damage(target: Node2D, amount: int, source_id: String, tags: Array) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.has_method("take_damage_from"):
		target.call("take_damage_from", amount, player.global_position)
	elif target.has_method("take_damage"):
		target.call("take_damage", amount)
	if source_id != "burn_tick":
		_after_hit(target, amount, source_id, tags)


func get_projectile_damage(source_id: String, target: Node2D, damage: int) -> int:
	if source_id.is_empty():
		return damage
	var multiplier := 1.0
	var entry := _status_entry(target)
	multiplier += float(entry.get("mark_vulnerability", 0.0)) + float(entry.get("defense_break", 0.0))
	multiplier *= _boss_vulnerability_multiplier(target)
	if source_id == "normal_attack" and profession_id == "ranger":
		if has_focus and resource_value >= 60.0:
			multiplier *= 1.15
		if steady_aim_shot_pending:
			multiplier *= 1.25
		if has_focus and resource_value >= 100.0:
			multiplier *= 1.1
		multiplier *= 1.0 + predator_stacks * 0.03
	if source_id == "ranger_cloud_piercer":
		var distance := player.global_position.distance_to(target.global_position)
		multiplier *= 1.0 + clampf(distance / 500.0, 0.0, 0.6)
	if source_id == "mage_ice_lance" and float(entry.get("freeze_until", 0.0)) > Time.get_ticks_msec() / 1000.0:
		multiplier *= 1.4
		entry["freeze_until"] = 0.0
		statuses[target.get_instance_id()] = entry
	return maxi(1, int(round(float(damage) * multiplier)))


func on_projectile_hit(source_id: String, target: Node2D, damage: int) -> void:
	if target == null or not is_instance_valid(target):
		return
	_after_hit(target, damage, source_id, [])
	if source_id == "normal_attack":
		steady_aim_shot_pending = false
	match source_id:
		"ranger_triple_shot", "ranger_cloud_piercer", "ranger_backstep_shot":
			_gain_focus(5.0)
			_refresh_predator(target)
			if source_id == "ranger_backstep_shot":
				mana = minf(max_mana, mana + 6.0)
		"ranger_binding_arrow":
			_apply_control(target, "root", 1.0, 14.0)
			_apply_control(target, "slow", 2.0, 0.0)
			for nearby in _enemies_in_radius(target.global_position, 45.0):
				_apply_control(nearby, "slow", 2.0, 8.0)
			_gain_focus(4.0)
		"weapon_bow_gale":
			mana = minf(max_mana, mana + 5.0)
		"mage_arcane_bolt":
			_apply_element(target, "arcane", 2.0)
		"mage_charged_orb":
			_apply_element(target, "arcane", 2.0)
		"mage_ice_lance":
			_apply_element(target, "frost", 2.5)
	if source_id.begins_with("mage_"):
		_gain_arcane(12.0)


func on_projectile_wall(source_id: String) -> void:
	if source_id == "weapon_bow_gale":
		mana = minf(max_mana, mana + 5.0)
	elif source_id == "normal_attack":
		steady_aim_shot_pending = false


func _after_hit(target: Node2D, damage: int, source_id: String, tags: Array) -> void:
	if damage <= 0 or target == null or not is_instance_valid(target):
		return
	combat_time = 6.0
	if source_id == "normal_attack":
		if profession_id == "warrior":
			_gain_war_intent(4.0)
			normal_attack_chain += 1
			normal_chain_timeout = 1.6
			if normal_attack_chain >= 3 and _passive_equipped("warrior_battle_rhythm"):
				normal_attack_chain = 0
				_apply_defense_break(target, 0.18, 4.0)
				if _is_boss(target):
					_damage_boss_stability(target, 10.0, source_id)
		elif profession_id == "ranger":
			_ranger_projectile_hit(target)
	if _passive_equipped("warrior_armor_breaker") and source_id.begins_with("warrior_"):
		var breaker_data := SkillCatalog.get_skill(source_id)
		var breaker_tags: Array = breaker_data.get("tags", [])
		if "近战" in breaker_tags or "控制" in breaker_tags:
			_apply_defense_break(target, 0.15, 4.0)
			if _is_boss(target):
				_damage_boss_stability(target, 8.0, source_id)
	if source_id == "warrior_breach_charge":
		_gain_war_intent(8.0)
	elif source_id.begins_with("warrior_"):
		_gain_war_intent(5.0)
	if source_id.begins_with("ranger_"):
		_gain_focus(3.0)
	if source_id == "ranger_bear_trap" or source_id == "ranger_tar_trap":
		_trigger_trap_mastery_cooldowns()
	if source_id.begins_with("mage_"):
		_gain_arcane(12.0)
		if _should_echo_projectile(source_id):
			_trigger_echo(target, pending_echo_damage, pending_echo_element)
		var data := SkillCatalog.get_skill(source_id)
		var skill_tags: Array = data.get("tags", [])
		if "火焰" in skill_tags or "火焰" in tags:
			_apply_burn(target, 3.0, tags)
			if profession_id == "mage" and source_id != "weapon_staff_ember":
				_area_damage(target.global_position, 38.0, maxi(1, int(round(damage * 0.2))), "weapon_staff_ember", ["火焰"])
				_apply_burn(target, 2.5, ["火焰"], 1)
	if blood_fury_time > 0.0 and (source_id == "normal_attack" or source_id.begins_with("warrior_")):
		player.call("heal_by", maxi(1, int(round(damage * 0.08))))
	if predator_stacks >= 5 and source_id.begins_with("ranger_"):
		player.call("heal_by", maxi(1, int(round(damage * 0.04))))


func _ranger_projectile_hit(_target: Node2D) -> void:
	_gain_focus(7.0)
	_refresh_predator(_target)
	if steady_aim_ready:
		steady_aim_ready = false
		steady_aim_time = 0.0
		if has_focus:
			_gain_focus(10.0)


func _refresh_predator(_target: Node2D) -> void:
	if not _passive_equipped("ranger_predator_instinct"):
		return
	predator_stacks = mini(5, predator_stacks + 1)
	predator_timeout = 3.0


func _prepare_spell_echo(skill_id: String, data: Dictionary) -> void:
	pending_echo_source = ""
	pending_echo_element = ""
	pending_echo_damage = 0
	if not _passive_equipped("mage_spell_echo") or profession_id != "mage":
		return
	var element := _element_for_tags(data.get("tags", []))
	var now := Time.get_ticks_msec() / 1000.0
	if not last_spell_id.is_empty() and last_spell_id != skill_id and now - last_spell_time <= 2.4:
		pending_echo_source = skill_id
		pending_echo_element = element
		pending_echo_damage = maxi(1, int(round(float(data.get("mana_cost", 1)) * 0.55)))
	last_spell_id = skill_id
	last_spell_element = element
	last_spell_time = now


func _should_echo_projectile(skill_id: String) -> bool:
	return pending_echo_source == skill_id and not pending_echo_element.is_empty()


func _trigger_echo(target: Node2D, amount: int, element: String) -> void:
	pending_echo_source = ""
	pending_echo_element = ""
	_safe_damage(target, amount, "mage_spell_echo", [element])
	_burst(target.global_position, ELEMENT_COLORS.get(element, ELEMENT_COLORS["arcane"]), 30.0)


func _element_for_tags(tags: Array) -> String:
	for element in ["fire", "frost", "lightning", "arcane", "time"]:
		var local_name: String = str({
			"fire": "火焰", "frost": "冰霜", "lightning": "雷电",
			"arcane": "奥术", "time": "时空",
		}.get(element, ""))
		if local_name in tags:
			return str(element)
	return ""


func _apply_burn(target: Node2D, duration: float, tags: Array, amount: int = 1) -> void:
	if target == null or not is_instance_valid(target):
		return
	var entry := _status_entry(target)
	var now := Time.get_ticks_msec() / 1000.0
	if float(entry.get("freeze_until", 0.0)) > now:
		entry["freeze_until"] = 0.0
		_safe_damage(target, maxi(2, int(round(_weapon_damage() * 0.65))), "melt", ["火焰"])
	var max_stacks := 3 if profession_id == "mage" and _passive_equipped("mage_elemental_affinity") else 1
	var old_stacks := int(entry.get("burn_stacks", 0))
	if old_stacks >= max_stacks and (_passive_equipped("mage_elemental_affinity") or _passive_equipped("weapon_staff_ember")):
		_area_damage(target.global_position, 34.0, maxi(1, int(round(_weapon_damage() * 0.55))), "ember_detonation", ["火焰"])
		entry["burn_stacks"] = 0
		old_stacks = 0
	entry["burn_stacks"] = mini(max_stacks, old_stacks + amount)
	entry["burn_until"] = now + duration
	entry["next_burn_tick"] = now + 0.25
	statuses[target.get_instance_id()] = entry


func _apply_element(target: Node2D, element: String, duration: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var entry := _status_entry(target)
	var now := Time.get_ticks_msec() / 1000.0
	if element == "frost":
		entry["slow_until"] = maxf(float(entry.get("slow_until", 0.0)), now + duration)
		entry["slow_mult"] = minf(float(entry.get("slow_mult", 0.55)), 0.62)
	if element == "fire":
		_apply_burn(target, duration, ["火焰"])
	statuses[target.get_instance_id()] = entry


func _apply_control(target: Node2D, kind: String, duration: float, stability_damage: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var actual_duration := duration
	if profession_id == "mage" and _passive_equipped("mage_elemental_affinity") and kind in ["freeze", "paralyze"]:
		actual_duration *= 1.3
	var now := Time.get_ticks_msec() / 1000.0
	var entry := _status_entry(target)
	var boss := _is_boss(target)
	match kind:
		"freeze":
			if boss:
				entry["slow_until"] = maxf(float(entry.get("slow_until", 0.0)), now + actual_duration)
				entry["slow_mult"] = 0.62
			else:
				entry["freeze_until"] = maxf(float(entry.get("freeze_until", 0.0)), now + actual_duration)
		"stun", "stagger":
			if boss:
				stability_damage = maxf(stability_damage, 10.0)
			else:
				entry["paralyze_until"] = maxf(float(entry.get("paralyze_until", 0.0)), now + actual_duration)
		"root":
			if boss:
				entry["slow_until"] = maxf(float(entry.get("slow_until", 0.0)), now + actual_duration)
				entry["slow_mult"] = 0.62
			else:
				entry["root_until"] = maxf(float(entry.get("root_until", 0.0)), now + actual_duration)
		"paralyze":
			if not boss:
				entry["paralyze_until"] = maxf(float(entry.get("paralyze_until", 0.0)), now + actual_duration)
		"slow":
			entry["slow_until"] = maxf(float(entry.get("slow_until", 0.0)), now + actual_duration)
			entry["slow_mult"] = minf(float(entry.get("slow_mult", 1.0)), 0.55 if boss else 0.45)
	statuses[target.get_instance_id()] = entry
	if boss and stability_damage > 0.0:
		_damage_boss_stability(target, stability_damage, kind)


func _apply_time_slow(target: Node2D, duration: float) -> void:
	var entry := _status_entry(target)
	var now := Time.get_ticks_msec() / 1000.0
	entry["time_slow_until"] = maxf(float(entry.get("time_slow_until", 0.0)), now + duration)
	statuses[target.get_instance_id()] = entry


func _apply_defense_break(target: Node2D, amount: float, duration: float) -> void:
	var entry := _status_entry(target)
	entry["defense_break"] = maxf(float(entry.get("defense_break", 0.0)), amount)
	entry["defense_break_until"] = maxf(float(entry.get("defense_break_until", 0.0)), Time.get_ticks_msec() / 1000.0 + duration)
	statuses[target.get_instance_id()] = entry


func _status_entry(target: Node2D) -> Dictionary:
	var id := target.get_instance_id()
	var entry: Dictionary = statuses.get(id, {})
	entry["target"] = target
	return entry


func _apply_target_move_multiplier(target: Node2D, multiplier: float) -> void:
	if target.get("move_speed") == null:
		return
	if not target.has_meta("_skill_base_move_speed"):
		target.set_meta("_skill_base_move_speed", _target_number(target, "move_speed", 1.0))
	var base := float(target.get_meta("_skill_base_move_speed"))
	if is_equal_approx(multiplier, 1.0):
		target.set("move_speed", base)
		target.remove_meta("_skill_base_move_speed")
	else:
		target.set("move_speed", base * clampf(multiplier, 0.0, 1.0))


func _is_boss(target: Node) -> bool:
	if target == null:
		return false
	if target.get("is_boss") == true:
		return true
	if _target_number(target, "max_health", 0.0) >= 150.0:
		return true
	return target.name.to_lower().contains("boss") or target.name.to_lower().contains("mage") or target.name.to_lower().contains("valos") or target.name.to_lower().contains("ska") or target.name.to_lower().contains("sworn")


func _is_damageable_enemy(target: Node2D) -> bool:
	if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if _target_flag(target, "dead", false):
		return false
	return target.has_method("take_damage") or target.has_method("take_damage_from")


func _target_number(target: Node, property_name: String, default_value: float) -> float:
	if target == null:
		return default_value
	var value = target.get(property_name)
	var value_type := typeof(value)
	if value_type == TYPE_INT or value_type == TYPE_FLOAT:
		return float(value)
	return default_value


func _target_flag(target: Node, property_name: String, default_value: bool) -> bool:
	if target == null:
		return default_value
	var value = target.get(property_name)
	return bool(value) if value is bool else default_value


func _damage_boss_stability(target: Node2D, amount: float, source_id: String) -> void:
	var id := target.get_instance_id()
	var now := Time.get_ticks_msec() / 1000.0
	var entry: Dictionary = boss_stability.get(id, {
		"target": target, "value": BOSS_STABILITY_MAX, "last_control_at": 0.0, "broken_until": 0.0,
	})
	if float(entry.get("broken_until", 0.0)) > now:
		return
	if float(entry.get("last_control_at", 0.0)) + 0.75 > now:
		return
	entry["value"] = maxf(0.0, float(entry.get("value", BOSS_STABILITY_MAX)) - amount)
	entry["last_control_at"] = now
	if float(entry["value"]) <= 0.0:
		entry["broken_until"] = now + BOSS_BREAK_DURATION
		entry["value"] = BOSS_STABILITY_MAX
		_break_boss(target, source_id)
	boss_stability[id] = entry


func _break_boss(target: Node2D, _source_id: String) -> void:
	if target == null or not is_instance_valid(target):
		return
	target.set("velocity", Vector2.ZERO)
	if target.get("state") != null:
		target.set("state", "recover")
	if target.get("recover_timer") != null:
		target.set("recover_timer", BOSS_BREAK_DURATION)
	if target.has_method("apply_stagger"):
		target.call("apply_stagger", BOSS_BREAK_DURATION)
	target.set_physics_process(false)
	Global.spawn_float_text(target.global_position + Vector2(0, -92), "失衡！", Color(1.0, 0.78, 0.22), 12, 18.0, 0.9)
	await get_tree().create_timer(BOSS_BREAK_DURATION, false).timeout
	if is_instance_valid(target) and not _target_flag(target, "dead", false):
		target.set_physics_process(true)
		var id := target.get_instance_id()
		if boss_stability.has(id):
			boss_stability[id]["value"] = BOSS_STABILITY_MAX


func _boss_vulnerability_multiplier(target: Node2D) -> float:
	var id := target.get_instance_id()
	if not boss_stability.has(id):
		return 1.0
	var entry: Dictionary = boss_stability[id]
	if float(entry.get("broken_until", 0.0)) > Time.get_ticks_msec() / 1000.0:
		return 1.0 + BOSS_BREAK_VULNERABILITY
	return 1.0


func _place_trap(kind: String, position: Vector2, damage_mult: float, radius: float) -> void:
	var visual := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 16:
		points.append(Vector2.from_angle(TAU * i / 16.0) * radius)
	visual.polygon = points
	visual.color = Color(0.9, 0.58, 0.18, 0.24) if kind == "bear" else Color(0.16, 0.13, 0.1, 0.55)
	visual.z_index = 1
	_host().add_child(visual)
	visual.global_position = position
	traps.append({
		"kind": kind, "position": position, "radius": radius, "remaining": 12.0,
		"triggered": false, "damage": maxi(1, int(round(_weapon_damage() * damage_mult))),
		"visual": visual,
	})


func _trigger_trap(trap: Dictionary, target: Node2D) -> void:
	if trap.get("kind", "") == "bear":
		_deal_damage(target, int(trap.get("damage", 1)), "ranger_bear_trap", ["控制", "陷阱"])
		_apply_control(target, "root", 1.3, 15.0)
	else:
		_add_zone("tar", trap["position"], float(trap.get("radius", 52.0)), 4.0, 0.5, int(trap.get("damage", 1)), "ranger_tar_trap", ["火焰", "陷阱"])
		for enemy in _enemies_in_radius(trap["position"], float(trap.get("radius", 52.0))):
			_apply_control(enemy, "slow", 3.0, 10.0)
			_apply_burn(enemy, 4.0, ["火焰"])
	_trigger_trap_mastery_cooldowns()
	_remove_trap_visual(trap)


func _remove_trap_visual(trap: Dictionary) -> void:
	var visual = trap.get("visual")
	if visual != null and is_instance_valid(visual):
		visual.queue_free()


func _trigger_trap_mastery_cooldowns() -> void:
	if not _passive_equipped("ranger_trap_mastery"):
		return
	for i in SLOT_COUNT:
		var id := get_slot_skill(i)
		var data := SkillCatalog.get_skill(id)
		if "陷阱" in data.get("tags", []):
			cooldowns[i] = maxf(0.0, cooldowns[i] - 1.5)


func _place_decoy(position: Vector2) -> void:
	var decoy := Node2D.new()
	decoy.name = "SkillDecoy"
	decoy.set_script(load("res://scenes/combat/skill_decoy.gd"))
	_host().add_child(decoy)
	decoy.global_position = position
	var entry := {"node": decoy, "remaining": 5.0, "health": 10, "position": position}
	decoys.append(entry)
	for target in _enemies_in_radius(position, 140.0):
		if not _is_boss(target) and target.get("player") != null:
			target.set("player", decoy)
	call_deferred("_tick_decoys", 0.0)


func _explode_decoy(decoy: Dictionary) -> void:
	var position: Vector2 = decoy.get("position", player.global_position)
	_area_damage(position, 72.0, maxi(4, int(round(_weapon_damage() * 1.6))), "ranger_decoy", ["输出"])
	_burst(position, Color(0.94, 0.62, 0.24), 76.0)


func _add_zone(kind: String, position: Vector2, radius: float, duration: float, tick: float, damage: int, source: String, tags: Array) -> void:
	var visual := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 24:
		points.append(Vector2.from_angle(TAU * i / 24.0) * radius)
	visual.polygon = points
	var color := Color(0.3, 0.64, 1.0, 0.16)
	if kind == "fire":
		color = Color(1.0, 0.3, 0.06, 0.22)
	elif kind == "tar":
		color = Color(0.12, 0.09, 0.06, 0.6)
	elif kind == "arrow_rain":
		color = Color(0.84, 0.72, 0.28, 0.16)
	elif kind == "time":
		color = Color(0.3, 0.7, 1.0, 0.18)
	visual.color = color
	visual.z_index = 1
	_host().add_child(visual)
	visual.global_position = position
	zones.append({
		"kind": kind, "position": position, "radius": radius, "duration": duration,
		"remaining": duration, "tick": tick, "next_tick": 0.0, "damage": damage,
		"source": source, "tags": tags, "visual": visual,
	})
	get_tree().create_timer(duration).timeout.connect(_expire_zone.bind(visual))


func _expire_zone(visual: Node) -> void:
	if visual != null and is_instance_valid(visual):
		visual.queue_free()
	for i in range(zones.size() - 1, -1, -1):
		if zones[i].get("visual") == visual:
			zones.remove_at(i)


func _show_forbidden_warning(position: Vector2, duration: float) -> void:
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 32:
		points.append(Vector2.from_angle(TAU * i / 32.0) * 112.0)
	ring.polygon = points
	ring.color = Color(1.0, 0.18, 0.04, 0.28)
	ring.z_index = 1
	_host().add_child(ring)
	ring.global_position = position
	var tween := ring.create_tween()
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.tween_callback(ring.queue_free)


func _mage_cast_signal() -> void:
	player.call("_play_profession_attack_animation")
	Sfx.play("charge")


func _burst(position: Vector2, color: Color, radius: float) -> void:
	if player.has_method("_spawn_oath_burst"):
		player.call("_spawn_oath_burst", position, radius, color)


func try_counter_block() -> bool:
	if counter_stance_time <= 0.0:
		return false
	counter_stance_time = 0.0
	for target in _enemies_in_radius(player.global_position, 78.0):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.8))), "warrior_counter_stance", ["反击"])
		_apply_control(target, "stun", 0.65, 18.0)
	_burst(player.global_position, Color(1.0, 0.62, 0.22), 82.0)
	player.set("invulnerable_timer", 0.5)
	_notice("反击成功")
	return true


func absorb_player_damage(amount: float) -> Dictionary:
	if amount <= 0.0:
		return {"hp": 0.0, "absorbed": 0.0}
	var remaining := amount
	var absorbed := 0.0
	if temporary_armor > 0.0:
		var used := minf(temporary_armor, remaining)
		temporary_armor -= used
		remaining -= used
		absorbed += used
	if remaining > 0.0 and base_armor > 0.0:
		var used := minf(base_armor, remaining)
		base_armor -= used
		remaining -= used
		absorbed += used
	if whirlwind_time <= 0.0:
		armor_regen_wait = armor_regen_delay
	if absorbed > 0.0:
		player.set("invulnerable_timer", maxf(float(player.get("invulnerable_timer")), 0.5))
	return {"hp": remaining, "absorbed": absorbed}


func add_temporary_armor(amount: float, duration: float) -> float:
	var cap := base_armor_max * ARMOR_CAP_RATIO - base_armor
	temporary_armor = minf(maxf(temporary_armor, temporary_armor + amount), maxf(cap, 0.0))
	temporary_armor_time = maxf(temporary_armor_time, duration)
	armor_changed.emit(get_total_armor(), base_armor_max)
	return temporary_armor


func _consume_armor(amount: float) -> bool:
	if get_total_armor() < amount:
		return false
	var left := amount
	if temporary_armor > 0.0:
		var used := minf(temporary_armor, left)
		temporary_armor -= used
		left -= used
	if left > 0.0:
		base_armor = maxf(0.0, base_armor - left)
	return true


func on_player_damaged(hp_damage: float) -> void:
	if hp_damage <= 0.0:
		return
	combat_time = 6.0
	if has_war_intent:
		_gain_war_intent(8.0)
	if has_focus:
		resource_value = maxf(0.0, resource_value - 20.0)
	if has_arcane:
		resource_value = maxf(0.0, resource_value - 15.0)
	if _passive_equipped("warrior_unyielding") and _health_ratio() < 0.35 and unyielding_cooldown <= 0.0:
		unyielding_cooldown = 30.0
		base_armor = minf(base_armor_max, base_armor + 8.0)
		_notice("不屈意志：减伤并加速护甲恢复")


func get_damage_taken_multiplier() -> float:
	var multiplier := 1.0
	if has_war_intent and resource_value >= 85.0:
		multiplier *= 0.9
	if _passive_equipped("warrior_unyielding") and _health_ratio() < 0.35:
		multiplier *= 0.8
	return multiplier


func get_attack_interval_multiplier() -> float:
	var multiplier := 1.0
	if has_war_intent and resource_value >= 50.0:
		multiplier *= 0.88
	if blood_fury_time > 0.0:
		multiplier *= 0.72
	if sword_focus_time > 0.0:
		multiplier *= 0.94
	return multiplier


func get_move_speed_multiplier() -> float:
	var multiplier := 1.0
	if roll_haste_time > 0.0:
		multiplier *= 1.22
	if whirlwind_time > 0.0:
		multiplier *= 0.55
	return multiplier


func on_normal_attack(hit_any: bool) -> void:
	if not hit_any:
		return
	combat_time = 6.0
	if profession_id == "warrior":
		_gain_war_intent(4.0)
		normal_attack_chain += 1
		normal_chain_timeout = 1.6
		if normal_attack_chain >= 3:
			normal_attack_chain = 0
			if _passive_equipped("warrior_battle_rhythm"):
				for target in _enemies_in_cone(float(player.call("get_weapon_base_damage")) + 38.0, deg_to_rad(55.0)):
					_apply_defense_break(target, 0.18, 4.0)
					if _is_boss(target):
						_damage_boss_stability(target, 10.0, "normal_attack")
		if sword_focus_time > 0.0:
			for target in _enemies_in_cone(72.0, deg_to_rad(55.0)):
				_apply_defense_break(target, 0.18, 4.0)
	if profession_id == "ranger":
		_gain_focus(4.0)


func consume_steady_aim_pierce() -> bool:
	if steady_aim_ready:
		steady_aim_ready = false
		steady_aim_time = 0.0
		steady_aim_shot_pending = true
		return true
	return false


func consume_focus_full_pierce() -> bool:
	if has_focus and resource_value >= 100.0:
		resource_value = 0.0
		return true
	return false


func _gain_war_intent(amount: float) -> void:
	if has_war_intent:
		resource_value = minf(100.0, resource_value + amount)


func _gain_focus(amount: float) -> void:
	if has_focus:
		resource_value = minf(100.0, resource_value + amount)


func _gain_arcane(amount: float) -> void:
	if has_arcane:
		resource_value = minf(100.0, resource_value + amount)


func reset_combat_resources() -> void:
	clear_skill_effects()
	mana = max_mana
	base_armor = base_armor_max
	temporary_armor = 0.0
	temporary_armor_time = 0.0
	resource_value = 0.0
	resource_surge_time = 0.0
	counter_stance_time = 0.0
	shield_wall_time = 0.0
	blood_fury_time = 0.0
	ward_time = 0.0
	ward_forbidden_ready = false
	steady_aim_ready = false
	steady_aim_shot_pending = false
	steady_aim_time = 0.0
	predator_stacks = 0
	normal_attack_chain = 0
	pending_casts.clear()
	_emit_vitals()


func clear_skill_effects() -> void:
	for entry in statuses.values():
		var target = entry.get("target")
		if target != null and is_instance_valid(target):
			_apply_target_move_multiplier(target, 1.0)
	for trap in traps:
		_remove_trap_visual(trap)
	for zone in zones:
		var visual = zone.get("visual")
		if visual != null and is_instance_valid(visual):
			visual.queue_free()
	for decoy in decoys:
		var node = decoy.get("node")
		if node != null and is_instance_valid(node):
			node.queue_free()
	statuses.clear()
	boss_stability.clear()
	traps.clear()
	zones.clear()
	pending_casts.clear()
	decoys.clear()


func _emit_vitals() -> void:
	mana_changed.emit(mana, max_mana)
	armor_changed.emit(get_total_armor(), base_armor_max)
	resource_changed.emit(resource_value, 100.0)


func _notice(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null and hud.has_method("show_notice"):
		hud.call("show_notice", text, 1.8)


func _show_resource_notice(text: String) -> void:
	_notice(text)


func _build_hud() -> void:
	if _hud_root != null:
		return
	_hud_font = SystemFont.new()
	_hud_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "SkillHUD"
	_hud_layer.layer = 24
	add_child(_hud_layer)
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)
	_hud_visibility_timer = Timer.new()
	_hud_visibility_timer.name = "HudVisibilityTimer"
	_hud_visibility_timer.wait_time = 0.05
	_hud_visibility_timer.autostart = true
	_hud_visibility_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_hud_visibility_timer.timeout.connect(_sync_hud_visibility)
	_hud_layer.add_child(_hud_visibility_timer)

	var vitals := Panel.new()
	vitals.position = Vector2(8, 58)
	vitals.size = Vector2(118, 38)
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals.add_theme_stylebox_override("panel", _hud_style(Color(0.035, 0.045, 0.065, 0.9), Color(0.35, 0.54, 0.82, 0.8)))
	_hud_root.add_child(vitals)
	vitals.add_child(_make_hud_label("法力", Vector2(4, 1), Vector2(30, 8), 5, Color(0.62, 0.78, 1.0)))
	vitals.add_child(_make_hud_label("护甲", Vector2(4, 13), Vector2(30, 8), 5, Color(0.72, 0.82, 0.9)))
	_mana_fill = _make_bar(vitals, Vector2(35, 2), Vector2(78, 7), Color(0.24, 0.46, 0.88))
	_armor_fill = _make_bar(vitals, Vector2(35, 14), Vector2(78, 7), Color(0.48, 0.68, 0.82))

	_resource_panel = Panel.new()
	_resource_panel.position = Vector2(8, 99)
	_resource_panel.size = Vector2(118, 18)
	_resource_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resource_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.045, 0.035, 0.025, 0.9), Color(0.64, 0.48, 0.24, 0.8)))
	_hud_root.add_child(_resource_panel)
	_resource_label = _make_hud_label("", Vector2(4, 1), Vector2(44, 8), 5, Color(1.0, 0.82, 0.46))
	_resource_panel.add_child(_resource_label)
	_resource_fill = _make_bar(_resource_panel, Vector2(4, 11), Vector2(110, 4), Color(0.92, 0.58, 0.2))

	var slots_panel := Panel.new()
	slots_panel.anchor_left = 0.5
	slots_panel.anchor_right = 0.5
	slots_panel.anchor_top = 1.0
	slots_panel.anchor_bottom = 1.0
	slots_panel.offset_left = -98.0
	slots_panel.offset_right = 98.0
	slots_panel.offset_top = -87.0
	slots_panel.offset_bottom = -56.0
	slots_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.04, 0.032, 0.025, 0.9), Color(0.58, 0.44, 0.24, 0.82)))
	_hud_root.add_child(slots_panel)
	var row := HBoxContainer.new()
	row.position = Vector2(4, 3)
	row.size = Vector2(188, 27)
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_panel.add_child(row)
	for i in SLOT_COUNT:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(44, 27)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", _hud_style(Color(0.08, 0.06, 0.04, 0.96), Color(0.34, 0.27, 0.18)))
		row.add_child(slot)
		var key := _make_hud_label("", Vector2(2, 0), Vector2(10, 8), 5, Color(1.0, 0.82, 0.46))
		slot.add_child(key)
		var name := _make_hud_label("", Vector2(11, 0), Vector2(31, 16), 5, Color(0.95, 0.9, 0.78))
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(name)
		var cooldown := _make_hud_label("", Vector2(15, 15), Vector2(26, 10), 5, Color(0.55, 0.64, 0.72))
		cooldown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(cooldown)
		_slot_panels.append(slot)
		_slot_keys.append(key)
		_slot_names.append(name)
		_slot_cooldowns.append(cooldown)

	_weapon_panel = Panel.new()
	_weapon_panel.anchor_left = 1.0
	_weapon_panel.anchor_right = 1.0
	_weapon_panel.anchor_top = 1.0
	_weapon_panel.anchor_bottom = 1.0
	_weapon_panel.offset_left = -100.0
	_weapon_panel.offset_right = -8.0
	_weapon_panel.offset_top = -65.0
	_weapon_panel.offset_bottom = -41.0
	_weapon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.045, 0.035, 0.025, 0.92), Color(0.62, 0.47, 0.24, 0.85)))
	_hud_root.add_child(_weapon_panel)
	_weapon_label = _make_hud_label("", Vector2(3, 2), Vector2(86, 15), 5, Color(1.0, 0.82, 0.46))
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_panel.add_child(_weapon_label)
	_weapon_fill = _make_bar(_weapon_panel, Vector2(3, 20), Vector2(86, 3), Color(0.82, 0.56, 0.22))
	_update_hud()


func _update_hud() -> void:
	if _hud_root == null:
		return
	_hud_root.visible = _should_show_hud()
	if profession_id.is_empty():
		return
	_mana_fill.size.x = 78.0 * clampf(mana / maxf(max_mana, 1.0), 0.0, 1.0)
	_armor_fill.size.x = 78.0 * clampf(get_total_armor() / maxf(base_armor_max, 1.0), 0.0, 1.0)
	_resource_panel.visible = has_resource()
	if has_resource():
		_resource_label.text = "%s %d" % [get_resource_name(), int(resource_value)]
		_resource_fill.size.x = 110.0 * clampf(resource_value / 100.0, 0.0, 1.0)
	for i in SLOT_COUNT:
		var skill_id := get_slot_skill(i)
		_slot_keys[i].text = Settings.binding_text("skill_%d" % (i + 1))
		if skill_id.is_empty():
			_slot_names[i].text = "空"
			_slot_cooldowns[i].text = ""
			_slot_panels[i].modulate = Color(0.6, 0.6, 0.6, 0.7)
			continue
		var data := SkillCatalog.get_skill(skill_id)
		var passive := str(data.get("type", "")) == "passive"
		_slot_names[i].text = str(data.get("name", skill_id))
		_slot_cooldowns[i].text = "被动" if passive else ("%.1f" % cooldowns[i] if cooldowns[i] > 0.0 else "")
		_slot_panels[i].modulate = Color.WHITE
	var weapon_id := get_weapon_skill_id()
	if weapon_id.is_empty():
		_weapon_panel.visible = false
	else:
		_weapon_panel.visible = true
		var weapon_data := SkillCatalog.get_skill(weapon_id)
		var passive := str(weapon_data.get("type", "")) == "passive"
		_weapon_label.text = "右键 %s%s" % [str(weapon_data.get("name", weapon_id)), " · 被动" if passive else ""]
		_weapon_fill.visible = not passive
		_weapon_fill.size.x = 86.0 * (1.0 - weapon_cooldown / maxf(weapon_cooldown_total, 0.01)) if not passive else 0.0


func _sync_hud_visibility() -> void:
	if _hud_root != null:
		_hud_root.visible = _should_show_hud()


func _should_show_hud() -> bool:
	if profession_id.is_empty():
		return false
	if player == null or bool(player.get("dead")):
		return false
	if get_tree().paused:
		return false
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null:
		return true
	for property_name in [
		"character_open",
		"crafting_open",
		"diary_open",
		"dialog_active",
		"select_active",
		"death_open",
		"test_menu_open",
	]:
		var value = hud.get(property_name)
		if value != null and bool(value):
			return false
	var death_panel = hud.get("death_panel")
	if death_panel is Control and (death_panel as Control).visible:
		return false
	return true


func _make_hud_label(text: String, position: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = size
	label.add_theme_font_override("font", _hud_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_bar(parent: Node, position: Vector2, size: Vector2, color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.position = position
	bg.size = size
	bg.color = Color(0.03, 0.035, 0.045, 0.95)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.position = Vector2(1, 1)
	fill.size = Vector2(size.x - 2.0, size.y - 2.0)
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(fill)
	return fill


func _hud_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style
