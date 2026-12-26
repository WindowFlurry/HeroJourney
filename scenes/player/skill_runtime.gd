extends Node

signal mana_changed(current: float, maximum: float)
signal armor_changed(current: float, maximum: float)
signal resource_changed(current: float, maximum: float)
signal skill_cast(slot_index: int, skill_id: String)
signal warrior_action(kind: StringName, direction: Vector2, point: Vector2, radius: float, empowered: bool)
signal ranged_action(kind: StringName, direction: Vector2, point: Vector2)

const RangedMarker := preload("res://scenes/player/ranged_marker.gd")
const HUD_LAYOUT := preload("res://scenes/ui/hud_layout.gd")

const SLOT_COUNT := 3
const ARMOR_CAP_RATIO := 1.5
const BOSS_STABILITY_MAX := 100.0
const BOSS_STABILITY_REGEN := 8.0
const BOSS_BREAK_DURATION := 2.0
const BOSS_BREAK_VULNERABILITY := 0.15
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/prologue/prologue_projectile.tscn")
const ARMOR_REGEN_DELAY := 5.0
const ARMOR_REGEN_RATE := 1.0

const PROFESSION_STATS := {
	"warrior": {
		"mana": 60.0, "armor": 6.0, "cast_pause": 0.8,
	},
	"ranger": {
		"mana": 90.0, "armor": 4.0, "cast_pause": 0.6,
	},
	"mage": {
		"mana": 130.0, "armor": 2.0, "cast_pause": 0.5,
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
var cast_pause := 0.8
var base_armor_max := 60.0
var base_armor := 60.0
var temporary_armor := 0.0
var temporary_armor_time := 0.0
var armor_regen_rate := ARMOR_REGEN_RATE
var armor_regen_delay := ARMOR_REGEN_DELAY
var armor_regen_wait := 0.0
var _armor_regen_progress := 0.0

var cooldowns: Array[float] = [0.0, 0.0, 0.0]
var cooldown_totals: Array[float] = [1.0, 1.0, 1.0]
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
var sword_focus_time := 0.0
var roll_haste_time := 0.0
var bow_gale_first_hit := false
var shield_shock_empowered := false

var statuses: Dictionary = {}
var boss_stability: Dictionary = {}
var traps: Array[Dictionary] = []
var pending_casts: Array[Dictionary] = []
var _status_clock := 0.0
var _hud_clock := 0.0
var _hud_root: Control
var _hud_layer: CanvasLayer
var _slot_panels: Array[Panel] = []
var _slot_names: Array[Label] = []
var _slot_keys: Array[Label] = []
var _slot_cooldowns: Array[Label] = []
var _weapon_panel: Panel
var _weapon_label: Label
var _weapon_fill: ColorRect
var _config_hint: Label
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
	cast_pause = float(stats["cast_pause"])
	base_armor_max = float(stats["armor"])
	base_armor = base_armor_max
	armor_regen_rate = ARMOR_REGEN_RATE
	armor_regen_delay = ARMOR_REGEN_DELAY
	armor_regen_wait = 0.0
	_armor_regen_progress = 0.0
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
	has_war_intent = _passive_active("warrior_war_intent")
	has_focus = _passive_active("ranger_focus")
	has_arcane = _passive_active("mage_ember_sigil")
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
	var result: Array = []
	var saved = Global.skill_slots.get(profession_id, [])
	for i in SLOT_COUNT:
		result.append(str(saved[i]) if i < saved.size() else "")
	return result


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_tick_timers(delta)
	_tick_vitals(delta)
	_tick_passives(delta)
	_tick_statuses(delta)
	_tick_traps_and_zones(delta)
	_tick_pending_casts(delta)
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
	if sword_focus_time > 0.0:
		sword_focus_time = maxf(0.0, sword_focus_time - delta)
		if sword_focus_time <= 0.0:
			_on_sword_focus_expired()
	roll_haste_time = maxf(0.0, roll_haste_time - delta)
	resource_surge_time = maxf(0.0, resource_surge_time - delta)
	if temporary_armor_time > 0.0:
		temporary_armor_time = maxf(0.0, temporary_armor_time - delta)
		if temporary_armor_time <= 0.0:
			temporary_armor = 0.0


func _tick_vitals(delta: float) -> void:
	if bool(player.get("dead")):
		return
	var regen_delta := delta
	if armor_regen_wait > 0.0:
		var wait_used := minf(armor_regen_wait, delta)
		armor_regen_wait = maxf(0.0, armor_regen_wait - delta)
		regen_delta = maxf(0.0, delta - wait_used)
	if armor_regen_wait <= 0.0 and base_armor < base_armor_max and regen_delta > 0.0:
		# 脱战 5 秒后每秒恢复 1 格护甲，避免半格护甲导致一次攻击同时扣护甲和血量。
		_armor_regen_progress += armor_regen_rate * regen_delta
		var regained := false
		while _armor_regen_progress >= 1.0 and base_armor < base_armor_max:
			_armor_regen_progress -= 1.0
			base_armor = minf(base_armor_max, base_armor + 1.0)
			regained = true
		if base_armor >= base_armor_max:
			_armor_regen_progress = 0.0
		if regained:
			var armor_cap := base_armor_max * ARMOR_CAP_RATIO
			if base_armor + temporary_armor > armor_cap:
				temporary_armor = maxf(0.0, armor_cap - base_armor)
			armor_changed.emit(get_total_armor(), base_armor_max)


func _tick_passives(delta: float) -> void:
	combat_time = maxf(0.0, combat_time - delta)
	if combat_time <= 0.0:
		if has_war_intent:
			resource_value = maxf(0.0, resource_value - 8.0 * delta)
		if has_focus:
			resource_value = maxf(0.0, resource_value - 5.0 * delta)
	if has_focus and float(player.velocity.length()) > 2.0:
		_gain_focus(1.5 * delta)
	if has_arcane and resource_value >= 100.0 and resource_surge_time <= 0.0:
		resource_surge_time = 3.0
		resource_value = 0.0
		_show_resource_notice("奥能充盈：技能耗蓝降低 35%")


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


func _tick_pending_casts(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in range(pending_casts.size() - 1, -1, -1):
		var entry: Dictionary = pending_casts[i]
		entry["time"] = float(entry.get("time", 0.0)) - delta
		if entry.has("marker") and is_instance_valid(entry.marker):
			var marker: RangedMarker = entry.marker
			if marker.remaining > 0.52 and entry.time <= 0.52:
				ranged_action.emit(&"fall", Vector2.ZERO, entry.position)
			marker.remaining = maxf(0.0, entry.time)
			marker.queue_redraw()
		if float(entry["time"]) > 0.0:
			pending_casts[i] = entry
			continue
		pending_casts.remove_at(i)
		match str(entry.get("skill_id", "")):
			"mage_charged_orb":
				ranged_action.emit(&"release", entry.direction, player.global_position)
				var extra_cost := _effective_mana_cost(6)
				if mana >= extra_cost:
					mana -= extra_cost
					entry["area"] = 1.45
				else:
					entry["area"] = 1.0
				_fire_projectile(entry["direction"], maxi(1, int(round(_weapon_damage() * 2.0))), 180.0, ELEMENT_COLORS["arcane"], 8.0, true, "orb", false, false, float(entry.get("area", 1.0)), "mage_charged_orb")
			"mage_meteor":
				if is_instance_valid(entry.get("marker")):
					entry.marker.queue_free()
				_cast_meteor(entry["position"])
		entry["executed_at"] = now


func _passive_active(skill_id: String) -> bool:
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty() or str(data.get("type", "")) != "passive":
		return false
	var owner_id := str(data.get("profession_id", ""))
	return owner_id == profession_id and Global.has_learned_skill(skill_id, owner_id)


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


func restore_mana(amount: float) -> float:
	if amount <= 0.0 or max_mana <= 0.0:
		return 0.0
	var before := mana
	mana = minf(max_mana, mana + amount)
	mana_changed.emit(mana, max_mana)
	return mana - before


func spend_mana(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if mana + 0.001 < amount:
		return false
	mana = maxf(0.0, mana - amount)
	mana_changed.emit(mana, max_mana)
	return true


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
		_notice("%s 是被动技能，已自动生效" % str(data.get("name", skill_id)))
		return false
	if cooldowns[slot_index] > 0.0:
		return false
	var cost := _effective_mana_cost(int(data.get("mana_cost", 0)))
	if mana + 0.001 < float(cost):
		_notice("法力不足")
		return false
	mana -= float(cost)
	var total_cooldown := _modified_cooldown(skill_id, float(data.get("cooldown", 1.0)))
	cooldown_totals[slot_index] = total_cooldown
	cooldowns[slot_index] = total_cooldown
	cast_pause_remaining = cast_pause
	combat_time = 6.0
	var ok := _execute_active(skill_id)
	if ok:
		note_combat_action()
		skill_cast.emit(slot_index, skill_id)
		player.emit_signal("training_action", "skill")
	return ok


func use_weapon_skill() -> bool:
	if player == null or bool(player.get("dead")) or bool(player.get("sailing_mode")) or bool(player.get("input_locked")):
		return false
	var skill_id := get_weapon_skill_id()
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty():
		_notice("当前武器没有武器特技")
		return false
	if str(data.get("type", "")) == "passive":
		_notice("%s 是被动效果，已随武器自动生效" % str(data.get("name", skill_id)))
		player.emit_signal("training_action", "weapon_skill")
		return true
	if weapon_cooldown > 0.0:
		return false
	if cast_pause_remaining > 0.0:
		return false
	var cost := _effective_mana_cost(int(data.get("mana_cost", 0)))
	if mana + 0.001 < float(cost):
		_notice("法力不足")
		return false
	mana -= float(cost)
	weapon_cooldown_total = float(data.get("cooldown", 1.0))
	weapon_cooldown = weapon_cooldown_total
	combat_time = 6.0
	match skill_id:
		"weapon_sword_focus":
			sword_focus_time = 7.0 if _equipped_weapon_tier("oathforged_sword") >= 2 else 5.0
			add_temporary_armor(1.0, 6.0)
			_warrior_feedback(&"focus")
		"weapon_bow_gale":
			bow_gale_first_hit = true
			ranged_action.emit(&"gale", _aim(), player.global_position)
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 1.6))), 330.0, Color(0.75, 1.0, 0.55), 3.5, false, "arrow", true, false, 1.0, skill_id)
	note_combat_action()
	_notice(str(data.get("name", skill_id)))
	return true


func _modified_cooldown(_skill_id: String, base: float) -> float:
	return maxf(0.1, base)


func _effective_mana_cost(base_cost: int) -> int:
	if base_cost <= 0 or not has_arcane:
		return base_cost
	var reduction := clampf(resource_value / 100.0 * 0.20, 0.0, 0.20)
	if resource_surge_time > 0.0:
		reduction = 0.35
	return maxi(1, int(round(float(base_cost) * (1.0 - reduction))))


func _execute_active(skill_id: String) -> bool:
	match skill_id:
		"warrior_breach_charge":
			_cast_breach_charge()
		"warrior_horizontal_slash":
			_cast_horizontal_slash()
		"warrior_shield_shock":
			_cast_shield_shock()
		"warrior_counter_stance":
			counter_stance_time = 2.5
			_warrior_feedback(&"guard")
			_notice("反击架势")
		"ranger_evasive_roll":
			_move_player(_movement_aim(), 112.0, 0.28)
			ranged_action.emit(&"roll", _movement_aim(), player.global_position)
			roll_haste_time = 1.2
		"ranger_triple_shot":
			ranged_action.emit(&"triple", _aim(), player.global_position)
			for angle in [-0.17, 0.0, 0.17]:
				_fire_projectile(_aim().rotated(float(angle)), maxi(1, int(round(_weapon_damage() * 1.05))), 280.0, Color(0.92, 0.82, 0.38), 3.0, false, "arrow", false, false, 1.0, skill_id)
		"ranger_cloud_piercer":
			ranged_action.emit(&"pierce", _aim(), player.global_position)
			_fire_projectile(_aim(), maxi(1, int(round(_weapon_damage() * 1.45))), 360.0, Color(0.76, 1.0, 0.72), 4.0, false, "arrow", true, false, 1.0, skill_id)
		"ranger_bear_trap":
			ranged_action.emit(&"trap", _aim(), player.global_position)
			_place_trap("bear", player.get_global_mouse_position(), 18.0, 35.0)
		"mage_blink":
			_move_player(_aim(), 118.0, 0.1)
			ranged_action.emit(&"blink", _aim(), player.global_position)
			get_tree().create_timer(0.11, false).timeout.connect(_finish_blink)
		"mage_charged_orb":
			pending_casts.append({"skill_id": skill_id, "time": 0.65, "direction": _aim(), "area": 1.0})
			ranged_action.emit(&"charge", _aim(), player.global_position)
		"mage_frost_nova":
			_area_damage(player.global_position, 88.0, maxi(1, int(round(_weapon_damage() * 1.3))), skill_id, ["冰霜"])
			for target in _enemies_in_radius(player.global_position, 88.0):
				_apply_control(target, "freeze", 1.0, 18.0)
				_apply_element(target, "frost", 3.0)
			ranged_action.emit(&"frost", _aim(), player.global_position)
		"mage_meteor":
			var point := player.get_global_mouse_position()
			var marker := RangedMarker.new(112.0, true)
			_host().add_child(marker)
			marker.global_position = point
			pending_casts.append({"skill_id": skill_id, "time": 1.2, "position": point, "marker": marker})
			ranged_action.emit(&"meteor", _aim(), point)
		_:
			return false
	return true


func _warrior_feedback(kind: StringName, point := Vector2.INF, radius := 0.0, empowered := false) -> void:
	warrior_action.emit(kind, _aim(), point, radius, empowered)


func _cast_breach_charge() -> void:
	var start := player.global_position
	_move_player(_aim(), 112.0, 0.22)
	_warrior_feedback(&"charge")
	get_tree().create_timer(0.23, false).timeout.connect(_finish_breach_charge.bind(start))
	get_tree().create_timer(0.24, false).timeout.connect(add_temporary_armor.bind(1.0, 6.0))


func _finish_breach_charge(start: Vector2) -> void:
	if bool(player.get("dead")):
		return
	var end := player.global_position
	var targets := _enemies_in_corridor(start, end, 28.0)
	_warrior_feedback(&"stop", _target_center(targets[0]) if not targets.is_empty() else Vector2.INF)
	for target in targets:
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
	var targets := _enemies_in_cone(70.0, deg_to_rad(58.0))
	_warrior_feedback(&"slash", _target_center(targets[0]) if not targets.is_empty() else Vector2.INF)
	for target in targets:
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.85))), "warrior_horizontal_slash", ["近战", "控制"])
		_apply_control(target, "stun", 0.55, 15.0)


func _cast_shield_shock() -> void:
	var empowered := shield_shock_empowered
	shield_shock_empowered = false
	var expanded := false
	if get_total_armor() >= 1.0:
		expanded = _consume_armor(1.0)
	var radius := 90.0 if expanded else 62.0
	var center: Vector2 = player.global_position + _aim() * 24.0
	var stability_damage := 30.0 if empowered else 18.0
	for target in _enemies_in_radius(center, radius):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.5))), "warrior_shield_shock", ["范围", "控制"])
		_apply_control(target, "stun", 0.9, stability_damage)
	_warrior_feedback(&"shock", Vector2.INF, radius, empowered)
	if empowered:
		_notice("强化盾震")


func _cast_meteor(position: Vector2) -> void:
	_area_damage(position, 112.0, maxi(1, int(round(_weapon_damage() * 3.2))), "mage_meteor", ["火焰", "禁咒"])
	var burn_duration := 6.0 if _equipped_weapon_tier("ember_arch_staff") >= 2 else 4.0
	for target in _enemies_in_radius(position, 112.0):
		_apply_burn(target, burn_duration, ["火焰", "禁咒"], 2)
		if _is_boss(target):
			_damage_boss_stability(target, 25.0, "mage_meteor")
	ranged_action.emit(&"impact", Vector2.ZERO, position)
	player.call("_shake_screen", 5.0, 0.35)


func _finish_blink() -> void:
	if bool(player.get("dead")):
		return
	_area_damage(player.global_position, 26.0, maxi(1, int(round(_weapon_damage() * 0.9))), "mage_blink", ["奥术"])
	ranged_action.emit(&"land", player.get("dash_dir"), player.global_position)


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
	if profession_id == "warrior":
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


func _has_attack_line_of_sight(from: Vector2, to: Vector2) -> bool:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return true
	var world := player.get_world_2d()
	if world == null:
		return true
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.collide_with_areas = false
	return world.direct_space_state.intersect_ray(query).is_empty()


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
		var target_center := _target_center(target)
		if target_center.distance_to(center) <= radius + (22.0 if _is_boss(target) else 4.0) and _has_attack_line_of_sight(player.global_position, target_center):
			result.append(target)
	return result


func _enemies_in_cone(reach: float, half_angle: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	var facing := _aim()
	for node in get_tree().get_nodes_in_group("Enemies"):
		var target := node as Node2D
		if not _is_damageable_enemy(target):
			continue
		var target_center := _target_center(target)
		var offset := target_center - player.global_position
		if offset.length() <= reach + (20.0 if _is_boss(target) else 4.0) and (offset.length() < 1.0 or absf(facing.angle_to(offset)) <= half_angle) and _has_attack_line_of_sight(player.global_position, target_center):
			result.append(target)
	return result


func _enemies_in_corridor(start: Vector2, end: Vector2, width: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("Enemies"):
		var target := node as Node2D
		if not _is_damageable_enemy(target):
			continue
		var target_center := _target_center(target)
		var closest := Geometry2D.get_closest_point_to_segment(target_center, start, end)
		if closest.distance_to(target_center) <= width + (20.0 if _is_boss(target) else 4.0) and _has_attack_line_of_sight(player.global_position, target_center):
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


func _area_damage_except(center: Vector2, radius: float, damage: int, source: String, tags: Array, excluded: Array) -> void:
	for target in _enemies_in_radius(center, radius):
		if target in excluded:
			continue
		_deal_damage(target, damage, source, tags)


func _deal_damage(target: Node2D, base_damage: int, source_id: String, tags: Array) -> int:
	if target == null or not is_instance_valid(target) or _target_flag(target, "dead", false):
		return 0
	if not _has_attack_line_of_sight(player.global_position, _target_center(target)):
		return 0
	var entry := _status_entry(target)
	var multiplier := 1.0 + float(entry.get("mark_vulnerability", 0.0)) + float(entry.get("defense_break", 0.0))
	multiplier *= _boss_vulnerability_multiplier(target)
	if source_id.begins_with("ranger_") and _passive_active("ranger_focus") and resource_value >= 60.0:
		multiplier *= 1.15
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
		if has_focus and resource_value >= 100.0:
			multiplier *= 1.1
	if source_id == "ranger_cloud_piercer":
		var distance := player.global_position.distance_to(target.global_position)
		multiplier *= 1.0 + clampf(distance / 500.0, 0.0, 0.6)
	return maxi(1, int(round(float(damage) * multiplier)))


func on_projectile_hit(source_id: String, target: Node2D, damage: int) -> void:
	if target == null or not is_instance_valid(target):
		return
	_after_hit(target, damage, source_id, [])
	if source_id == "weapon_bow_gale":
		_on_bow_gale_hit(target)
		return
	match source_id:
		"ranger_triple_shot", "ranger_cloud_piercer":
			_gain_focus(5.0)
		"mage_charged_orb":
			_apply_element(target, "arcane", 2.0)
	if source_id.begins_with("mage_"):
		_gain_arcane(12.0)


func on_projectile_wall(source_id: String) -> void:
	if source_id == "weapon_bow_gale":
		restore_mana(5.0)


func _after_hit(target: Node2D, damage: int, source_id: String, tags: Array) -> void:
	if damage <= 0 or target == null or not is_instance_valid(target):
		return
	note_combat_action()
	combat_time = 6.0
	if source_id == "normal_attack":
		if profession_id == "warrior":
			_gain_war_intent(4.0)
		elif profession_id == "ranger":
			_ranger_projectile_hit(target)
	if source_id == "warrior_breach_charge":
		_gain_war_intent(8.0)
	elif source_id.begins_with("warrior_"):
		_gain_war_intent(5.0)
	if source_id.begins_with("ranger_"):
		_gain_focus(3.0)
	if source_id.begins_with("mage_"):
		_gain_arcane(12.0)
		if _is_fire_hit(source_id, tags):
			var was_burning := _is_burning(target)
			var staff_tier := _equipped_weapon_tier("ember_arch_staff")
			_apply_burn(target, 3.0, tags)
			if staff_tier >= 1:
				var explosion_radius := 56.0 if staff_tier >= 2 else 38.0
				_area_damage(target.global_position, explosion_radius, maxi(1, int(round(damage * 0.2))), "weapon_staff_ember", ["火焰"])
				ranged_action.emit(&"ember", Vector2.ZERO, target.global_position)
			if staff_tier >= 3 and was_burning:
				_area_damage_except(target.global_position, 68.0, maxi(1, int(round(damage * 0.35))), "weapon_staff_ember_chain", ["火焰"], [target])
				ranged_action.emit(&"ember", Vector2.ZERO, target.global_position)


func _ranger_projectile_hit(_target: Node2D) -> void:
	_gain_focus(7.0)


func _is_fire_hit(source_id: String, tags: Array) -> bool:
	var data := SkillCatalog.get_skill(source_id)
	var skill_tags: Array = data.get("tags", [])
	return "火焰" in skill_tags or "火焰" in tags


func _is_burning(target: Node2D) -> bool:
	if target == null or not statuses.has(target.get_instance_id()):
		return false
	var entry: Dictionary = statuses[target.get_instance_id()]
	return int(entry.get("burn_stacks", 0)) > 0 and float(entry.get("burn_until", 0.0)) > Time.get_ticks_msec() / 1000.0


func _apply_burn(target: Node2D, duration: float, _tags: Array, amount: int = 1) -> void:
	if target == null or not is_instance_valid(target):
		return
	var entry := _status_entry(target)
	var now := Time.get_ticks_msec() / 1000.0
	if float(entry.get("freeze_until", 0.0)) > now:
		entry["freeze_until"] = 0.0
		_safe_damage(target, maxi(2, int(round(_weapon_damage() * 0.65))), "melt", ["火焰"])
	var max_stacks := 1
	var old_stacks := int(entry.get("burn_stacks", 0))
	entry["burn_stacks"] = mini(max_stacks, old_stacks + amount)
	entry["burn_until"] = maxf(float(entry.get("burn_until", 0.0)), now + duration)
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
	var visual := RangedMarker.new(radius)
	_host().add_child(visual)
	visual.global_position = position
	traps.append({
		"kind": kind, "position": position, "radius": radius, "remaining": 12.0,
		"triggered": false, "damage": maxi(1, int(round(_weapon_damage() * damage_mult))),
		"visual": visual,
	})


func _trigger_trap(trap: Dictionary, target: Node2D) -> void:
	var dealt := _deal_damage(target, int(trap.get("damage", 1)), "ranger_bear_trap", ["控制", "陷阱"])
	if dealt <= 0:
		return
	ranged_action.emit(&"snap", Vector2.ZERO, trap.position)
	_apply_control(target, "root", 1.3, 15.0)
	_remove_trap_visual(trap)


func _remove_trap_visual(trap: Dictionary) -> void:
	var visual = trap.get("visual")
	if visual != null and is_instance_valid(visual):
		visual.queue_free()


func _equipped_weapon_item_id() -> String:
	if player != null and player.has_method("get_equipped_weapon_item"):
		return str(player.call("get_equipped_weapon_item"))
	return ""


func _equipped_weapon_tier(item_id: String) -> int:
	if _equipped_weapon_item_id() != item_id:
		return 0
	return maxi(1, WeaponForge.get_tier(item_id))


func _on_sword_focus_expired() -> void:
	if _equipped_weapon_tier("oathforged_sword") >= 3:
		_release_sword_wave(1.1, true)


func _release_sword_wave(damage_multiplier: float, empower_shield_shock: bool) -> int:
	var hits := 0
	for target in _enemies_in_cone(120.0, deg_to_rad(68.0)):
		var dealt := _deal_damage(
			target,
			maxi(1, int(round(_weapon_damage() * damage_multiplier))),
			"warrior_sword_wave",
			["剑", "剑气"]
		)
		if dealt > 0:
			hits += 1
	_warrior_feedback(&"wave")
	if empower_shield_shock and hits >= 2:
		shield_shock_empowered = true
		_notice("剑气共鸣：下一次盾震强化")
	return hits


func _on_bow_gale_hit(target: Node2D) -> void:
	restore_mana(5.0)
	if not bow_gale_first_hit:
		return
	bow_gale_first_hit = false
	var tier := _equipped_weapon_tier("windstring_bow")
	if tier >= 2:
		_apply_defense_break(target, 0.20, 3.0)
		_reduce_skill_cooldown("ranger_evasive_roll", 1.5)
	if tier >= 3:
		_spawn_bow_gale_split(target)


func _reduce_skill_cooldown(skill_id: String, amount: float) -> bool:
	var slots := _slots()
	for i in mini(slots.size(), SLOT_COUNT):
		if str(slots[i]) == skill_id:
			cooldowns[i] = maxf(0.0, cooldowns[i] - amount)
			return true
	return false


func _spawn_bow_gale_split(target: Node2D) -> void:
	var other := _nearest_to_point(target.global_position, 240.0, [target])
	if other == null:
		return
	var origin := _target_center(target)
	var direction := _target_center(other) - origin
	if direction.length_squared() < 0.01:
		return
	_fire_projectile_from(
		origin,
		direction.normalized(),
		maxi(1, int(round(_weapon_damage() * 0.65))),
		300.0,
		Color(0.72, 0.96, 0.6),
		2.5,
		false,
		"arrow",
		false,
		false,
		1.0,
		"weapon_bow_gale_split"
	)


func _fire_projectile_from(
	origin: Vector2,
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
) -> Node2D:
	var host := _host()
	if host == null:
		return null
	var projectile := PROJECTILE_SCENE.instantiate() as Node2D
	if projectile == null:
		return null
	host.add_child(projectile)
	projectile.global_position = origin
	projectile.call("setup_friendly", direction_value.normalized(), speed, damage, color, radius, explode, style, pierce, split, area)
	projectile.set_meta("skill_runtime", self)
	projectile.set_meta("source_skill_id", source)
	return projectile


func try_counter_block() -> bool:
	if counter_stance_time <= 0.0:
		return false
	counter_stance_time = 0.0
	_warrior_feedback(&"counter")
	for target in _enemies_in_radius(player.global_position, 78.0):
		_deal_damage(target, maxi(1, int(round(_weapon_damage() * 1.8))), "warrior_counter_stance", ["反击"])
		_apply_control(target, "stun", 0.65, 18.0)
	if _equipped_weapon_tier("oathforged_sword") >= 2:
		_release_sword_wave(1.35, false)
	player.set("invulnerable_timer", 0.5)
	_notice("反击成功")
	return true


func absorb_player_damage(amount: float) -> Dictionary:
	if amount <= 0.0:
		return {"hp": 0.0, "absorbed": 0.0}
	note_combat_action()
	# 按整点结算：每 1 点伤害最多消耗 1 点护甲，护甲耗尽后剩余点数才进入血量。
	var remaining := int(ceil(amount))
	var absorbed := 0.0
	while remaining > 0:
		if temporary_armor > 0.0:
			temporary_armor = maxf(0.0, temporary_armor - 1.0)
			absorbed += 1.0
			remaining -= 1
		elif base_armor > 0.0:
			base_armor = maxf(0.0, base_armor - 1.0)
			absorbed += 1.0
			remaining -= 1
		else:
			break
	if absorbed > 0.0:
		player.set("invulnerable_timer", maxf(float(player.get("invulnerable_timer")), 0.5))
		armor_changed.emit(get_total_armor(), base_armor_max)
	return {"hp": float(remaining), "absorbed": absorbed}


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
	note_combat_action()
	combat_time = 6.0
	if has_war_intent:
		_gain_war_intent(8.0)
	if has_focus:
		resource_value = maxf(0.0, resource_value - 20.0)
	if has_arcane:
		resource_value = maxf(0.0, resource_value - 15.0)


func get_damage_taken_multiplier() -> float:
	var multiplier := 1.0
	if has_war_intent and resource_value >= 85.0:
		multiplier *= 0.9
	return multiplier


func get_attack_interval_multiplier() -> float:
	var multiplier := 1.0
	if has_war_intent and resource_value >= 50.0:
		multiplier *= 0.88
	if sword_focus_time > 0.0:
		multiplier *= 0.94
	return multiplier


func get_move_speed_multiplier() -> float:
	var multiplier := 1.0
	if roll_haste_time > 0.0:
		multiplier *= 1.22
	return multiplier


func on_normal_attack(hit_any: bool) -> void:
	note_combat_action()
	if not hit_any:
		return
	combat_time = 6.0
	if profession_id == "warrior":
		_gain_war_intent(4.0)
		if sword_focus_time > 0.0:
			for target in _enemies_in_cone(72.0, deg_to_rad(55.0)):
				_apply_defense_break(target, 0.18, 4.0)
	if profession_id == "ranger":
		_gain_focus(4.0)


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


func note_combat_action() -> void:
	armor_regen_wait = armor_regen_delay
	_armor_regen_progress = 0.0


func reset_combat_resources() -> void:
	clear_skill_effects()
	mana = max_mana
	base_armor = base_armor_max
	_armor_regen_progress = 0.0
	armor_regen_wait = 0.0
	temporary_armor = 0.0
	temporary_armor_time = 0.0
	resource_value = 0.0
	resource_surge_time = 0.0
	counter_stance_time = 0.0
	sword_focus_time = 0.0
	roll_haste_time = 0.0
	bow_gale_first_hit = false
	shield_shock_empowered = false
	pending_casts.clear()
	_emit_vitals()


func clear_skill_effects() -> void:
	for entry in statuses.values():
		var target = entry.get("target")
		if target != null and is_instance_valid(target):
			_apply_target_move_multiplier(target, 1.0)
	for trap in traps:
		_remove_trap_visual(trap)
	for entry in pending_casts:
		if is_instance_valid(entry.get("marker")):
			entry.marker.queue_free()
	statuses.clear()
	boss_stability.clear()
	traps.clear()
	pending_casts.clear()
	bow_gale_first_hit = false
	shield_shock_empowered = false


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

	var slots_panel := Panel.new()
	slots_panel.anchor_left = 0.5
	slots_panel.anchor_right = 0.5
	slots_panel.anchor_top = 1.0
	slots_panel.anchor_bottom = 1.0
	slots_panel.offset_left = HUD_LAYOUT.SKILL_BAR_RECT.position.x - HUD_LAYOUT.SCREEN_CENTER.x
	slots_panel.offset_right = HUD_LAYOUT.SKILL_BAR_RECT.end.x - HUD_LAYOUT.SCREEN_CENTER.x
	slots_panel.offset_top = HUD_LAYOUT.SKILL_BAR_RECT.position.y - HUD_LAYOUT.SCREEN_SIZE.y
	slots_panel.offset_bottom = HUD_LAYOUT.SKILL_BAR_RECT.end.y - HUD_LAYOUT.SCREEN_SIZE.y
	slots_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.04, 0.032, 0.025, 0.9), Color(0.58, 0.44, 0.24, 0.82)))
	_hud_root.add_child(slots_panel)
	var row := HBoxContainer.new()
	row.position = Vector2(5, 3)
	row.size = Vector2(138, 27)
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_panel.add_child(row)
	for i in SLOT_COUNT:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(44, 27)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", _hud_style(Color(0.08, 0.06, 0.04, 0.96), Color(0.34, 0.27, 0.18)))
		row.add_child(slot)
		var key := _make_hud_label("", Vector2(2, 0), Vector2(40, 8), 5, Color(1.0, 0.82, 0.46))
		key.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		slot.add_child(key)
		var skill_name := _make_hud_label("", Vector2(11, 0), Vector2(31, 16), 5, Color(0.95, 0.9, 0.78))
		skill_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skill_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skill_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(skill_name)
		var cooldown := _make_hud_label("", Vector2(15, 15), Vector2(26, 10), 5, Color(0.55, 0.64, 0.72))
		cooldown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(cooldown)
		_slot_panels.append(slot)
		_slot_keys.append(key)
		_slot_names.append(skill_name)
		_slot_cooldowns.append(cooldown)

	_weapon_panel = Panel.new()
	_weapon_panel.anchor_left = 1.0
	_weapon_panel.anchor_right = 1.0
	_weapon_panel.anchor_top = 1.0
	_weapon_panel.anchor_bottom = 1.0
	_weapon_panel.offset_left = -100.0
	_weapon_panel.offset_right = -8.0
	_weapon_panel.offset_top = -83.0
	_weapon_panel.offset_bottom = -59.0
	_weapon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.045, 0.035, 0.025, 0.92), Color(0.62, 0.47, 0.24, 0.85)))
	_hud_root.add_child(_weapon_panel)
	_weapon_label = _make_hud_label("", Vector2(3, 2), Vector2(86, 15), 5, Color(1.0, 0.82, 0.46))
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_panel.add_child(_weapon_label)
	_weapon_fill = _make_bar(_weapon_panel, Vector2(3, 20), Vector2(86, 3), Color(0.82, 0.56, 0.22))

	_config_hint = _make_hud_label("", Vector2.ZERO, Vector2(196, 9), 5, Color(0.66, 0.62, 0.54))
	_config_hint.anchor_left = 0.5
	_config_hint.anchor_right = 0.5
	_config_hint.anchor_top = 1.0
	_config_hint.anchor_bottom = 1.0
	_config_hint.offset_left = -98.0
	_config_hint.offset_right = 98.0
	_config_hint.offset_top = -13.0
	_config_hint.offset_bottom = -4.0
	_config_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_config_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_root.add_child(_config_hint)
	_update_hud()


func _update_hud() -> void:
	if _hud_root == null:
		return
	_hud_root.visible = _should_show_hud()
	if profession_id.is_empty():
		return
	if _config_hint != null:
		var hint := "按 %s 进入技能配置" % Settings.binding_text("character_menu")
		if _config_hint.text != hint:
			_config_hint.text = hint
	for i in SLOT_COUNT:
		var skill_id := get_slot_skill(i)
		var key_text := Settings.binding_text("skill_%d" % (i + 1))
		if _slot_keys[i].text != key_text:
			_slot_keys[i].text = key_text
			var wide := key_text.length() > 2
			_slot_names[i].position = Vector2(1, 8) if wide else Vector2(11, 0)
			_slot_names[i].size = Vector2(42, 9) if wide else Vector2(31, 16)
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
		var item_id := _equipped_weapon_item_id()
		var tier := _equipped_weapon_tier(item_id) if WeaponForge.is_forged_item(item_id) else 0
		var stage_text := " %s" % WeaponForge.roman_tier(tier) if tier > 0 else ""
		_weapon_label.text = SkillCatalog.weapon_special_hint(weapon_id) + stage_text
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
