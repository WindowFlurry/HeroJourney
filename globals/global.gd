extends Node

enum Seeds {CORN, TOMATO, PUMPKIN}

signal inventory_changed
@warning_ignore("unused_signal")
signal enemy_killed
signal skill_state_changed

const ITEM_NAMES := {
	"material": "建材",
	"potion": "血药",
	"mana_potion": "法力药水",
	"warrior_weapon": "旧铁长剑",
	"ranger_weapon": "猎弓",
	"mage_weapon": "见习法杖",
	"oathforged_sword": "誓钢长剑",
	"windstring_bow": "风弦猎弓",
	"ember_arch_staff": "烬语法杖",
	"recruit_armor": "见习者皮甲",
	"silver_oath_sigil": "银誓徽记",
	"white_deer_letter": "白鹿镇推荐信",
}

# 有携带上限的道具
const ITEM_CAPS := {}
const HOTBAR_SIZE := 4
const EQUIPMENT_SLOTS := ["helmet", "chest", "pants", "shoes"]
const SKILL_SLOT_COUNT := 3
const PROFESSION_IDS := ["warrior", "ranger", "mage"]

var inventory := {
	"material": 0,
	"potion": 0,
	"mana_potion": 0,
	"warrior_weapon": 0,
	"ranger_weapon": 0,
	"mage_weapon": 0,
	"oathforged_sword": 0,
	"windstring_bow": 0,
	"ember_arch_staff": 0,
	"recruit_armor": 0,
	"silver_oath_sigil": 0,
	"white_deer_letter": 0,
}
var hotbar: Array[String] = ["", "", "", ""]
var hotbar_counts: Array[int] = [0, 0, 0, 0]
var equipment := {
	"helmet": {"id": "", "count": 0},
	"chest": {"id": "", "count": 0},
	"pants": {"id": "", "count": 0},
	"shoes": {"id": "", "count": 0},
}

var bridge_repaired := false
var bridge_repair_stage := 0
var bridge_tracking_done := false
var bridge_crate_west := false
var bridge_crate_east := false
var material_crafted := false
var camp_gate_open := false
var boss_defeated := false

# 《赤冠之龙》序章状态。旧剧情字段继续保留，只用于兼容旧玩法模块。
var prologue_started := false
var prologue_completed := false
var prologue_intro_seen := false
var white_deer_intro_seen := false
var birch_intro_seen := false
var sea_route_intro_seen := false
var coast_intro_seen := false
var sacred_valley_intro_seen := false
var orb_intro_seen := false
var player_title := ""
var gareth_talked := false
var profession := ""
var profession_reselects := 0
var tutorial_attack_done := false
var tutorial_skill_done := false
var tutorial_weapon_skill_done := false
var profession_skill_unlocked := false
var oaths: Array[String] = []
var pending_oath_boss := ""
var pending_oath_cards: Array[String] = []
var prologue_chest_opened := false
var village_attack_started := false
var wave1_cleared := false
var wave2_cleared := false
var east_gate_cleared := false
var prologue_scene_spawn := ""
var prologue_travel := false
var guild_registered := false
var skill_points := 0
var guild_contribution_points := 0
var learned_skills := {
	"warrior": [],
	"ranger": [],
	"mage": [],
}
var skill_slots := {
	"warrior": ["", "", ""],
	"ranger": ["", "", ""],
	"mage": ["", "", ""],
}
var first_stele_lit := false
var roland_defeated := false
var second_stele_lit := false
var monastery_chest_opened := false
var monastery_chapel_open := false
var monastery_right_seal := false
var monastery_bell_solved := false
var monastery_escort_complete := false
var monastery_candles_lit := 0
var coast_lens_found := false
var coast_falcon_defeated := false
var coast_tide_guardian_defeated := false
var coast_tide_key := false
var coast_tide_fence_hint_seen := false
var coast_lighthouse_guards_defeated := false
var coast_lighthouse_lit := false
var coast_mirror_cliff_guard := false
var coast_mirror_cave_guard := false
var coast_mirror_wreck_guard := false
var coast_mirror_cliff := false
var coast_mirror_cave := false
var coast_mirror_wreck := false
var coast_beam_aligned := false
var coast_chest_opened := false
var coast_vault_opened := false
var ska_defeated := false
var third_stele_lit := false
var valos_phase := 0
var valos_defeated := false
var all_main_completed := false
var final_route_unlocked := false
var town_return_pending := false
var explored_regions: Dictionary = {}
var minimap_mode := "local"
var last_safe_marker := ""
var unlocked_rest_points: Array[String] = []
var play_seconds := 0.0
var defeated_enemies := 0
var partial_stats := false


func _ready() -> void:
	_disable_ime()
	_show_mouse()


func _process(delta: float) -> void:
	if get_tree().has_group("Player"):
		play_seconds += delta


func record_defeat() -> void:
	# Count before death listeners can autosave, independently of combat bonuses.
	defeated_enemies += 1


func quit_game() -> void:
	# 先停掉正在播放的音频，释放环境音节点，等两帧再退出，避免音频资源在退出时残留。
	for node in get_tree().get_nodes_in_group("Ambience"):
		node.queue_free()
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		var p := node as AudioStreamPlayer
		if p != null and p.playing:
			p.stop()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()


func return_to_white_deer_town() -> void:
	if town_return_pending:
		return
	if BountySystem != null and not BountySystem.can_change_scene():
		var locked_hud := get_tree().get_first_node_in_group("HUD")
		if locked_hud != null:
			locked_hud.call("show_notice", "精英仍在追猎，无法离开此区域。", 2.4)
		return
	var target := "res://scenes/maps/white_deer_town_overworld.tscn"
	var spawn_id := ""
	var current_path := ""
	if get_tree().current_scene != null:
		current_path = get_tree().current_scene.scene_file_path
	match current_path:
		"res://scenes/maps/birch_woodland_overworld.tscn":
			target = "res://scenes/maps/route_120_overworld.tscn"
			spawn_id = "south"
		"res://scenes/maps/oathbreak_abbey_overworld.tscn", "res://scenes/monastery/monastery.tscn":
			target = "res://scenes/maps/route_130_overworld.tscn"
			spawn_id = "north"
		"res://scenes/maps/red_ash_coast_overworld.tscn", "res://scenes/coast/coast.tscn":
			target = "res://scenes/maps/route_140_overworld.tscn"
			spawn_id = "east"
		"res://scenes/maps/ember_crown_island_overworld.tscn":
			target = "res://scenes/maps/red_ash_coast_overworld.tscn"
			spawn_id = "east"
	# 入口场景被改名或旧存档指向独立关卡场景时，保证仍能回到白鹿镇而不是卡住。
	if target.is_empty() or not ResourceLoader.exists(target):
		target = "res://scenes/maps/white_deer_town_overworld.tscn"
		spawn_id = ""
	if current_path == target:
		return
	var player := get_tree().get_first_node_in_group("Player")
	if player == null:
		return
	town_return_pending = true
	SaveGame.pending_player_data = player.call("get_save_data")
	prologue_scene_spawn = spawn_id
	prologue_travel = true
	# 转场内部负责黑场扫过、切场与失败复位；这里不再同步判断返回值。
	TransitionController.play_to_scene(target)


func rest_point_key(region_id: String, safe_id: String) -> String:
	if region_id.is_empty() or safe_id.is_empty():
		return ""
	return "%s:%s" % [region_id, safe_id]


func is_rest_point_unlocked(region_id: String, safe_id: String) -> bool:
	var key := rest_point_key(region_id, safe_id)
	if key.is_empty():
		return false
	return unlocked_rest_points.has(key) or last_safe_marker == key


func unlock_rest_point(region_id: String, safe_id: String) -> bool:
	var key := rest_point_key(region_id, safe_id)
	if key.is_empty() or unlocked_rest_points.has(key):
		return false
	unlocked_rest_points.append(key)
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_disable_ime()
		_show_mouse()


func _show_mouse() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _disable_ime() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# 游戏不需要输入法，关闭它避免中文输入法吞掉 Esc 等按键
	DisplayServer.window_set_ime_active(false)


func has_oath(oath_id: String) -> bool:
	return oath_id in oaths


func set_profession(profession_id: String, grant_initial: bool = true) -> bool:
	if not PROFESSION_IDS.has(profession_id):
		return false
	profession = profession_id
	if grant_initial:
		grant_profession_passive(profession_id)
	skill_state_changed.emit()
	return true


func grant_profession_passive(profession_id: String) -> bool:
	if not PROFESSION_IDS.has(profession_id):
		return false
	var passive_id := SkillCatalog.resource_passive_for(profession_id)
	if passive_id.is_empty():
		return false
	return learn_skill(passive_id, false)


func has_learned_skill(skill_id: String, profession_id: String = "") -> bool:
	var owner_id := profession_id if not profession_id.is_empty() else str(SkillCatalog.get_skill(skill_id).get("profession_id", ""))
	if not learned_skills.has(owner_id):
		return false
	return skill_id in learned_skills[owner_id]


func learn_skill(skill_id: String, auto_equip: bool = true) -> bool:
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty():
		return false
	var owner_id := str(data.get("profession_id", ""))
	if not learned_skills.has(owner_id) or has_learned_skill(skill_id, owner_id):
		return false
	learned_skills[owner_id].append(skill_id)
	if auto_equip and SkillCatalog.is_active_skill(skill_id):
		var slots: Array = skill_slots[owner_id]
		for i in SKILL_SLOT_COUNT:
			if str(slots[i]).is_empty():
				slots[i] = skill_id
				break
	skill_state_changed.emit()
	return true


func set_skill_slot(profession_id: String, slot_index: int, skill_id: String) -> bool:
	if not PROFESSION_IDS.has(profession_id) or slot_index < 0 or slot_index >= SKILL_SLOT_COUNT:
		return false
	if not skill_id.is_empty():
		var data := SkillCatalog.get_skill(skill_id)
		if data.is_empty() or str(data.get("profession_id", "")) != profession_id or not SkillCatalog.is_active_skill(skill_id):
			return false
		if not has_learned_skill(skill_id, profession_id):
			return false
		for i in SKILL_SLOT_COUNT:
			if i != slot_index and str(skill_slots[profession_id][i]) == skill_id:
				skill_slots[profession_id][i] = ""
	skill_slots[profession_id][slot_index] = skill_id
	skill_state_changed.emit()
	return true


func purchase_skill(skill_id: String) -> bool:
	if not guild_registered:
		return false
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty() or str(data.get("profession_id", "")) != profession or not SkillCatalog.is_active_skill(skill_id):
		return false
	if has_learned_skill(skill_id, profession):
		return false
	var cost := int(data.get("contribution_cost", 0))
	if cost <= 0 or guild_contribution_points < cost:
		return false
	guild_contribution_points -= cost
	return learn_skill(skill_id, true)


func export_skill_state() -> Dictionary:
	return {
		"learned": learned_skills.duplicate(true),
		"slots": skill_slots.duplicate(true),
		"contribution_points": guild_contribution_points,
	}


func import_skill_state(data: Dictionary, fallback_profession: String = "") -> void:
	_reset_skill_state_only()
	if data.is_empty():
		if not fallback_profession.is_empty():
			set_profession(fallback_profession, true)
		return
	var legacy_refund := 0
	var saved_learned = data.get("learned", {})
	if saved_learned is Dictionary:
		for profession_id in PROFESSION_IDS:
			var entries = saved_learned.get(profession_id, [])
			if entries is Array:
				for value in entries:
					var skill_id := str(value)
					var info := SkillCatalog.get_skill(skill_id)
					if info.is_empty():
						legacy_refund += SkillCatalog.legacy_refund_for(skill_id)
					elif str(info.get("profession_id", "")) == profession_id and not has_learned_skill(skill_id, profession_id):
						learned_skills[profession_id].append(skill_id)
	var saved_slots = data.get("slots", {})
	if saved_slots is Dictionary:
		for profession_id in PROFESSION_IDS:
			var entries = saved_slots.get(profession_id, [])
			if entries is Array:
				for i in mini(entries.size(), SKILL_SLOT_COUNT):
					var skill_id := str(entries[i])
					if skill_id.is_empty() or (SkillCatalog.is_active_skill(skill_id) and has_learned_skill(skill_id, profession_id)):
						skill_slots[profession_id][i] = skill_id
	guild_contribution_points = maxi(int(data.get("contribution_points", 0)), 0) + legacy_refund
	if not fallback_profession.is_empty():
		set_profession(fallback_profession, true)
	else:
		skill_state_changed.emit()


func _reset_skill_state_only() -> void:
	for profession_id in PROFESSION_IDS:
		learned_skills[profession_id] = []
		skill_slots[profession_id] = ["", "", ""]
	guild_contribution_points = 0


func add_oath(oath_id: String) -> bool:
	if oath_id.is_empty() or has_oath(oath_id):
		return false
	oaths.append(oath_id)
	return true


func oath_count_for_boss(boss_id: String) -> int:
	var count := 0
	for oath_id in oaths:
		if str(OathData.card(oath_id).get("boss", "")) == boss_id:
			count += 1
	return count


func has_item_cap(id: String) -> bool:
	return ITEM_CAPS.has(id)


func item_cap(id: String) -> int:
	return int(ITEM_CAPS.get(id, 0))


func owned_item_count(id: String) -> int:
	var total := int(inventory.get(id, 0))
	for i in HOTBAR_SIZE:
		if str(hotbar[i]) == id:
			total += maxi(int(hotbar_counts[i]), 0)
	return total


func is_item_full(id: String) -> bool:
	if not has_item_cap(id):
		return false
	return owned_item_count(id) >= item_cap(id)


func add_item(id: String, amount: int = 1, ignore_cap: bool = false) -> void:
	var current := int(inventory.get(id, 0))
	var target := current + amount
	if not ignore_cap and has_item_cap(id):
		var remaining := maxi(item_cap(id) - owned_item_count(id), 0)
		target = current + mini(amount, remaining)
	inventory[id] = target
	inventory_changed.emit()


func spawn_damage_number(pos: Vector2, amount: int, color: Color = Color(0, 0, 0, 0)) -> void:
	var size := 9
	var col := color
	if color.a <= 0.0:
		if amount >= 11:
			size = 12
			col = Color("ffbf51")
		elif amount >= 8:
			size = 10
			col = Color(1.0, 0.84, 0.3)
		elif amount >= 6:
			size = 9
			col = Color(1.0, 0.95, 0.7)
		else:
			size = 8
			col = Color(0.92, 0.92, 0.88)
	spawn_float_text(pos, str(amount), col, size, 14.0, 0.55)


func spawn_float_text(pos: Vector2, text: String, color: Color, size: int = 9, rise: float = 14.0, duration: float = 0.55) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var root := get_tree().current_scene
	if root == null:
		return
	var label := Label.new()
	label.text = text
	label.z_index = 30
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("141116"))
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(52.0, 14.0)
	label.position = pos + Vector2(-26.0, -20.0)
	root.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - rise, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration * 0.6).set_delay(duration * 0.4)
	tween.chain().tween_callback(label.queue_free)


func has_items(req: Dictionary) -> bool:
	for id in req:
		if int(inventory.get(id, 0)) < int(req[id]):
			return false
	return true


func remove_items(req: Dictionary) -> void:
	for id in req:
		inventory[id] = maxi(int(inventory.get(id, 0)) - int(req[id]), 0)
	inventory_changed.emit()


func move_item_to_hotbar(target: int, drag_data: Dictionary) -> void:
	if target < 0 or target >= HOTBAR_SIZE:
		return
	match str(drag_data.get("kind", "")):
		"inventory_item":
			var item_id := str(drag_data.get("item_id", ""))
			if int(inventory.get(item_id, 0)) <= 0:
				return
			_take_inventory_item(item_id)
			if hotbar[target] != item_id:
				_return_slot_item(hotbar[target], hotbar_counts[target])
				hotbar[target] = item_id
				hotbar_counts[target] = 1
			else:
				hotbar_counts[target] += 1
		"hotbar_item":
			var source := int(drag_data.get("slot_index", -1))
			if source < 0 or source >= HOTBAR_SIZE or source == target:
				return
			var source_id := hotbar[source]
			var source_count := hotbar_counts[source]
			hotbar[source] = hotbar[target]
			hotbar_counts[source] = hotbar_counts[target]
			hotbar[target] = source_id
			hotbar_counts[target] = source_count
		"equipment_item":
			var source_slot := str(drag_data.get("slot", ""))
			if not equipment.has(source_slot):
				return
			var source_data: Dictionary = equipment[source_slot]
			var source_id := str(source_data.get("id", ""))
			if source_id.is_empty():
				return
			_return_slot_item(hotbar[target], hotbar_counts[target])
			hotbar[target] = source_id
			hotbar_counts[target] = 1
			_clear_equipment(source_slot, false)
	inventory_changed.emit()


func clear_hotbar_slot(index: int) -> void:
	if index < 0 or index >= HOTBAR_SIZE:
		return
	_return_slot_item(hotbar[index], hotbar_counts[index])
	hotbar[index] = ""
	hotbar_counts[index] = 0
	inventory_changed.emit()


func move_item_to_equipment(target_slot: String, drag_data: Dictionary) -> void:
	if not equipment.has(target_slot):
		return
	var item_id := str(drag_data.get("item_id", ""))
	if not can_equip(target_slot, item_id):
		return
	var source_kind := str(drag_data.get("kind", ""))
	if source_kind == "inventory_item":
		if int(inventory.get(item_id, 0)) <= 0:
			return
		_take_inventory_item(item_id)
	elif source_kind == "hotbar_item":
		var source := int(drag_data.get("slot_index", -1))
		if source < 0 or source >= HOTBAR_SIZE or hotbar[source] != item_id or hotbar_counts[source] <= 0:
			return
		hotbar_counts[source] -= 1
		if hotbar_counts[source] <= 0:
			hotbar[source] = ""
	elif source_kind == "equipment_item":
		var source_slot := str(drag_data.get("slot", ""))
		if not equipment.has(source_slot) or source_slot == target_slot or str(equipment[source_slot].get("id", "")) != item_id:
			return
		_clear_equipment(source_slot, false)
	else:
		return
	_clear_equipment(target_slot, true)
	equipment[target_slot] = {"id": item_id, "count": 1}
	inventory_changed.emit()


func clear_equipment_slot(slot: String) -> void:
	if not equipment.has(slot):
		return
	_clear_equipment(slot, true)
	inventory_changed.emit()


func consume_hotbar_item(index: int, amount: int = 1) -> bool:
	if index < 0 or index >= HOTBAR_SIZE or hotbar_counts[index] < amount:
		return false
	hotbar_counts[index] -= amount
	if hotbar_counts[index] <= 0:
		hotbar[index] = ""
		hotbar_counts[index] = 0
	inventory_changed.emit()
	return true


func can_equip(slot: String, item_id: String) -> bool:
	match slot:
		"chest":
			return item_id == "recruit_armor" or item_id.contains("armor")
		"helmet":
			return item_id.contains("helmet")
		"pants":
			return item_id.contains("pants")
		"shoes":
			return item_id.contains("shoes")
	return false


func ensure_hotbar_defaults(fill_empty: bool = true) -> void:
	var defaults := [
		{
			"warrior": "warrior_weapon",
			"ranger": "ranger_weapon",
			"mage": "mage_weapon",
		}.get(profession, ""),
		"recruit_armor",
		"",
		"silver_oath_sigil",
	]
	if fill_empty:
		for i in HOTBAR_SIZE:
			var default_id := str(defaults[i])
			if hotbar[i].is_empty() and int(inventory.get(default_id, 0)) > 0:
				_take_inventory_item(default_id)
				hotbar[i] = str(defaults[i])
				hotbar_counts[i] = 1
	for i in HOTBAR_SIZE:
		if hotbar_counts[i] <= 0:
			hotbar[i] = ""
			hotbar_counts[i] = 0


func ensure_equipment_defaults() -> void:
	if str(equipment["chest"].get("id", "")).is_empty() and int(inventory.get("recruit_armor", 0)) > 0:
		_take_inventory_item("recruit_armor")
		equipment["chest"] = {"id": "recruit_armor", "count": 1}


func _take_inventory_item(item_id: String) -> void:
	inventory[item_id] = maxi(int(inventory.get(item_id, 0)) - 1, 0)


func _return_slot_item(item_id: String, count: int) -> void:
	if not item_id.is_empty() and count > 0:
		inventory[item_id] = int(inventory.get(item_id, 0)) + count


func _clear_equipment(slot: String, return_to_inventory: bool) -> void:
	var data: Dictionary = equipment.get(slot, {})
	if return_to_inventory:
		_return_slot_item(str(data.get("id", "")), int(data.get("count", 0)))
	equipment[slot] = {"id": "", "count": 0}


func apply_save_data(data: Dictionary) -> void:
	var stats = data.get("journey_stats", {})
	if not stats is Dictionary:
		stats = {}
	play_seconds = maxf(0.0, float(stats.get("play_seconds", 0.0)))
	defeated_enemies = maxi(0, int(stats.get("defeated_enemies", 0)))
	partial_stats = bool(stats.get("partial", stats.is_empty()))
	explored_regions = {}
	var saved_explored = data.get("explored_regions", {})
	if saved_explored is Dictionary:
		for region_key in saved_explored:
			var saved_cells = saved_explored[region_key]
			if saved_cells is Array:
				var cells: Array[int] = []
				for cell in saved_cells:
					var index := int(cell)
					if index >= 0:
						cells.append(index)
				explored_regions[str(region_key)] = cells
	# 旧存档里的 fixed/local 字段只保留兼容读取，不再驱动 HUD 行为。
	minimap_mode = "local"
	unlocked_rest_points.clear()
	var saved_rest_points = data.get("unlocked_rest_points", [])
	if saved_rest_points is Array:
		for raw in saved_rest_points:
			var key := str(raw).strip_edges()
			if not key.is_empty() and not unlocked_rest_points.has(key):
				unlocked_rest_points.append(key)
	last_safe_marker = str(data.get("last_safe_marker", ""))
	if not last_safe_marker.is_empty() and not unlocked_rest_points.has(last_safe_marker):
		unlocked_rest_points.append(last_safe_marker)
	var saved_inventory = data.get("inventory", {})
	if saved_inventory is Dictionary:
		for id in inventory:
			inventory[id] = int(saved_inventory.get(id, 0))
		var legacy_herb := maxi(int(saved_inventory.get("herb", 0)), 0)
		if legacy_herb > 0:
			inventory["potion"] = int(inventory.get("potion", 0)) + legacy_herb
	var flags = data.get("flags", {})
	if flags is Dictionary:
		bridge_repaired = bool(flags.get("bridge_repaired", false))
		bridge_repair_stage = int(flags.get("bridge_repair_stage", 3 if bridge_repaired else 0))
		bridge_tracking_done = bool(flags.get("bridge_tracking_done", false))
		bridge_crate_west = bool(flags.get("bridge_crate_west", false))
		bridge_crate_east = bool(flags.get("bridge_crate_east", false))
		if bridge_repaired:
			bridge_repair_stage = 3
		elif bridge_repair_stage >= 3:
			bridge_repaired = true
		material_crafted = bool(flags.get("material_crafted", false))
		camp_gate_open = bool(flags.get("camp_gate_open", false))
		boss_defeated = bool(flags.get("boss_defeated", false))
		prologue_started = bool(flags.get("prologue_started", false))
		prologue_completed = bool(flags.get("prologue_completed", false))
		prologue_intro_seen = bool(flags.get("prologue_intro_seen", false))
		white_deer_intro_seen = bool(flags.get("white_deer_intro_seen", false))
		birch_intro_seen = bool(flags.get("birch_intro_seen", false))
		sea_route_intro_seen = bool(flags.get("sea_route_intro_seen", false))
		coast_intro_seen = bool(flags.get("coast_intro_seen", false))
		sacred_valley_intro_seen = bool(flags.get("sacred_valley_intro_seen", false))
		orb_intro_seen = bool(flags.get("orb_intro_seen", false))
		player_title = str(flags.get("player_title", ""))
		gareth_talked = bool(flags.get("gareth_talked", false))
		profession = str(flags.get("profession", ""))
		profession_reselects = int(flags.get("profession_reselects", 0))
		tutorial_attack_done = bool(flags.get("tutorial_attack_done", false))
		tutorial_skill_done = bool(flags.get("tutorial_skill_done", false))
		tutorial_weapon_skill_done = bool(flags.get("tutorial_weapon_skill_done", false))
		prologue_chest_opened = bool(flags.get("prologue_chest_opened", false))
		profession_skill_unlocked = bool(flags.get("profession_skill_unlocked", false))
		var saved_east_clear := bool(flags.get("east_gate_cleared", flags.get("riftwing_defeated", false)))
		# 旧存档兼容：已经过了东门或完成过旧 Z 教学的玩家，不收回已有能力。
		if not profession_skill_unlocked and (saved_east_clear or tutorial_skill_done or prologue_completed):
			profession_skill_unlocked = true
		oaths.clear()
		var saved_oaths = flags.get("oaths", [])
		if saved_oaths is Array:
			for oath_id in saved_oaths:
				var id := str(oath_id)
				if not id.is_empty() and not has_oath(id):
					oaths.append(id)
		pending_oath_boss = str(flags.get("pending_oath_boss", ""))
		pending_oath_cards.clear()
		var saved_offer = flags.get("pending_oath_cards", [])
		if saved_offer is Array:
			for card_id in saved_offer:
				var offer_id := str(card_id)
				if not offer_id.is_empty():
					pending_oath_cards.append(offer_id)
		village_attack_started = bool(flags.get("village_attack_started", false))
		wave1_cleared = bool(flags.get("wave1_cleared", false))
		wave2_cleared = bool(flags.get("wave2_cleared", false))
		east_gate_cleared = bool(flags.get("east_gate_cleared", flags.get("riftwing_defeated", false)))
		guild_registered = bool(flags.get("guild_registered", false))
		skill_points = int(flags.get("skill_points", 0))
		guild_contribution_points = maxi(int(flags.get("guild_contribution_points", 0)), 0)
		first_stele_lit = bool(flags.get("first_stele_lit", false))
		roland_defeated = bool(flags.get("roland_defeated", false))
		second_stele_lit = bool(flags.get("second_stele_lit", false))
		monastery_chest_opened = bool(flags.get("monastery_chest_opened", false))
		monastery_chapel_open = bool(flags.get("monastery_chapel_open", false))
		monastery_right_seal = bool(flags.get("monastery_right_seal", false))
		monastery_bell_solved = bool(flags.get("monastery_bell_solved", false))
		monastery_escort_complete = bool(flags.get("monastery_escort_complete", false))
		monastery_candles_lit = int(flags.get("monastery_candles_lit", 0))
		coast_lens_found = bool(flags.get("coast_lens_found", false))
		coast_falcon_defeated = bool(flags.get("coast_falcon_defeated", false))
		coast_tide_guardian_defeated = bool(flags.get("coast_tide_guardian_defeated", false))
		coast_tide_key = bool(flags.get("coast_tide_key", false))
		coast_lighthouse_guards_defeated = bool(flags.get("coast_lighthouse_guards_defeated", false))
		coast_lighthouse_lit = bool(flags.get("coast_lighthouse_lit", false))
		coast_mirror_cliff_guard = bool(flags.get("coast_mirror_cliff_guard", false))
		coast_mirror_cave_guard = bool(flags.get("coast_mirror_cave_guard", false))
		coast_mirror_wreck_guard = bool(flags.get("coast_mirror_wreck_guard", false))
		coast_mirror_cliff = bool(flags.get("coast_mirror_cliff", false))
		coast_mirror_cave = bool(flags.get("coast_mirror_cave", false))
		coast_mirror_wreck = bool(flags.get("coast_mirror_wreck", false))
		coast_beam_aligned = bool(flags.get("coast_beam_aligned", false))
		coast_chest_opened = bool(flags.get("coast_chest_opened", false))
		coast_vault_opened = bool(flags.get("coast_vault_opened", false))
		ska_defeated = bool(flags.get("ska_defeated", false))
		third_stele_lit = bool(flags.get("third_stele_lit", false))
		valos_phase = int(flags.get("valos_phase", 0))
		valos_defeated = bool(flags.get("valos_defeated", false))
		all_main_completed = bool(flags.get("all_main_completed", false))
		final_route_unlocked = bool(flags.get("final_route_unlocked", false))
		if monastery_chapel_open and not monastery_chest_opened:
			monastery_chapel_open = false
	var skill_data = data.get("skills", {})
	if skill_data is Dictionary and not (skill_data as Dictionary).is_empty():
		import_skill_state(skill_data, profession)
	elif PROFESSION_IDS.has(profession):
		set_profession(profession, true)
	else:
		_reset_skill_state_only()
	var saved_hotbar = data.get("hotbar", [])
	hotbar = ["", "", "", ""]
	hotbar_counts = [0, 0, 0, 0]
	var has_saved_hotbar := false
	if saved_hotbar is Array:
		has_saved_hotbar = saved_hotbar.size() > 0
	if has_saved_hotbar:
		for i in mini(saved_hotbar.size(), HOTBAR_SIZE):
			var saved_id := str(saved_hotbar[i])
			if saved_id == "herb":
				saved_id = "potion"
			if not saved_id.is_empty() and not ITEM_NAMES.has(saved_id):
				saved_id = ""
			hotbar[i] = saved_id
		var saved_counts = data.get("hotbar_counts", [])
		if saved_counts is Array and not saved_counts.is_empty():
			for i in mini(saved_counts.size(), HOTBAR_SIZE):
				hotbar_counts[i] = int(saved_counts[i]) if not hotbar[i].is_empty() else 0
		else:
			for i in HOTBAR_SIZE:
				if not hotbar[i].is_empty() and int(inventory.get(hotbar[i], 0)) > 0:
					_take_inventory_item(hotbar[i])
					hotbar_counts[i] = 1
	ensure_hotbar_defaults(not has_saved_hotbar)
	equipment = {
		"helmet": {"id": "", "count": 0},
		"chest": {"id": "", "count": 0},
		"pants": {"id": "", "count": 0},
		"shoes": {"id": "", "count": 0},
	}
	var saved_equipment = data.get("equipment", {})
	if saved_equipment is Dictionary and not saved_equipment.is_empty():
		for slot in EQUIPMENT_SLOTS:
			var saved_slot = saved_equipment.get(slot, {})
			if saved_slot is Dictionary:
				equipment[slot] = {
					"id": str(saved_slot.get("id", "")),
					"count": int(saved_slot.get("count", 0)),
				}
	else:
		ensure_equipment_defaults()
	inventory_changed.emit()


func reset_state() -> void:
	play_seconds = 0.0
	defeated_enemies = 0
	partial_stats = false
	for id in inventory:
		inventory[id] = 0
	for i in HOTBAR_SIZE:
		hotbar[i] = ""
		hotbar_counts[i] = 0
	for slot in EQUIPMENT_SLOTS:
		equipment[slot] = {"id": "", "count": 0}
	bridge_repaired = false
	bridge_repair_stage = 0
	bridge_tracking_done = false
	bridge_crate_west = false
	bridge_crate_east = false
	material_crafted = false
	camp_gate_open = false
	boss_defeated = false
	prologue_started = false
	prologue_completed = false
	prologue_intro_seen = false
	white_deer_intro_seen = false
	birch_intro_seen = false
	sea_route_intro_seen = false
	coast_intro_seen = false
	sacred_valley_intro_seen = false
	orb_intro_seen = false
	player_title = ""
	gareth_talked = false
	profession = ""
	profession_reselects = 0
	tutorial_attack_done = false
	tutorial_skill_done = false
	tutorial_weapon_skill_done = false
	profession_skill_unlocked = false
	oaths.clear()
	pending_oath_boss = ""
	pending_oath_cards.clear()
	prologue_chest_opened = false
	village_attack_started = false
	wave1_cleared = false
	wave2_cleared = false
	east_gate_cleared = false
	prologue_scene_spawn = ""
	prologue_travel = false
	guild_registered = false
	skill_points = 0
	_reset_skill_state_only()
	first_stele_lit = false
	roland_defeated = false
	second_stele_lit = false
	monastery_chest_opened = false
	monastery_chapel_open = false
	monastery_right_seal = false
	monastery_bell_solved = false
	monastery_escort_complete = false
	monastery_candles_lit = 0
	coast_lens_found = false
	coast_falcon_defeated = false
	coast_tide_guardian_defeated = false
	coast_tide_key = false
	coast_tide_fence_hint_seen = false
	coast_lighthouse_guards_defeated = false
	coast_lighthouse_lit = false
	coast_mirror_cliff_guard = false
	coast_mirror_cave_guard = false
	coast_mirror_wreck_guard = false
	coast_mirror_cliff = false
	coast_mirror_cave = false
	coast_mirror_wreck = false
	coast_beam_aligned = false
	coast_chest_opened = false
	coast_vault_opened = false
	ska_defeated = false
	third_stele_lit = false
	valos_phase = 0
	valos_defeated = false
	all_main_completed = false
	final_route_unlocked = false
	town_return_pending = false
	explored_regions.clear()
	minimap_mode = "local"
	last_safe_marker = ""
	unlocked_rest_points.clear()
	if BountySystem != null:
		BountySystem.reset_state(false)
	var forge := get_node_or_null("/root/WeaponForge")
	if forge != null:
		forge.call("reset_state")
	inventory_changed.emit()

func find_reachable_position(pos: Vector2, max_radius: float = 32.0) -> Vector2:
	var space := get_tree().root.world_2d.direct_space_state
	if _is_position_walkable(space, pos):
		return pos
	for ring in range(1, 5):
		var radius := max_radius * float(ring) / 4.0
		for i in 8:
			var angle := TAU * float(i) / 8.0 + float(ring) * 0.31
			var candidate := pos + Vector2(cos(angle), sin(angle)) * radius
			if _is_position_walkable(space, candidate):
				return candidate
	return Vector2(INF, INF)


func _is_position_walkable(space: PhysicsDirectSpaceState2D, pos: Vector2) -> bool:
	var params := PhysicsPointQueryParameters2D.new()
	params.position = pos
	params.collision_mask = 1
	params.collide_with_areas = false
	params.collide_with_bodies = true
	return space.intersect_point(params, 1).is_empty()
