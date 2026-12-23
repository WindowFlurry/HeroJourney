extends Node

signal state_changed
signal slot_changed(slot_index: int)
signal bounty_completed(slot_index: int, reward: int)
signal elite_trigger_requested(region_id: String, slot_index: int)
signal encounter_lock_changed(locked: bool)

const SLOT_COUNT := 3
const STATE_AVAILABLE := "available"
const STATE_ACTIVE := "active"
const STATE_READY := "ready"
const RANK_ORDER := ["novice", "bronze", "silver", "gold", "mythril", "dragoncrown"]

var slots: Array[Dictionary] = []
var tracked_slot := -1
var _encounter_locks: Array[String] = []
var _elite_present_regions: Dictionary = {}
var _last_refresh_targets: Array[String] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	reset_state(false)


func reset_state(generate: bool = false) -> void:
	slots = [_empty_slot(0), _empty_slot(1), _empty_slot(2)]
	tracked_slot = -1
	_encounter_locks.clear()
	_elite_present_regions.clear()
	_last_refresh_targets.clear()
	if generate:
		ensure_slots()
	state_changed.emit()


func ensure_slots() -> void:
	if slots.size() != SLOT_COUNT:
		reset_state(false)
	var all_available_empty := true
	for slot in slots:
		if str(slot.get("state", "")) == STATE_AVAILABLE and not str(slot.get("template_id", "")).is_empty():
			all_available_empty = false
			break
	var filled_any := false
	if _available_count() == SLOT_COUNT and all_available_empty:
		_generate_initial_available()
		filled_any = true
	elif _available_count() > 0:
		filled_any = _fill_empty_available_slots()
	if filled_any:
		_enforce_level_distribution()
	if tracked_slot < 0:
		tracked_slot = _first_non_available_slot()
	state_changed.emit()


func player_rank_index() -> int:
	return maxi(RANK_ORDER.find(QuestSystem.rank_id()), 0)


func max_accept_level_index() -> int:
	return mini(5, player_rank_index() + 1)


func can_accept_level(level_index: int) -> bool:
	return level_index >= 0 and level_index <= max_accept_level_index()


func level_requirement_text(level_index: int) -> String:
	var required_index := clampi(level_index - 1, 0, RANK_ORDER.size() - 1)
	return str(QuestSystem.rank_name_for(RANK_ORDER[required_index]))


func region_unlocked(region_id: String) -> bool:
	match region_id:
		"route_101":
			return Global.gareth_talked and not Global.profession.is_empty()
		"route_110":
			return Global.east_gate_cleared or Global.guild_registered
		"route_120", "route_130":
			return Global.guild_registered
		"route_140":
			return Global.guild_registered
	return false


func get_slots() -> Array[Dictionary]:
	if slots.size() != SLOT_COUNT:
		ensure_slots()
	return slots.duplicate(true)


func get_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= slots.size():
		return {}
	return slots[slot_index].duplicate(true)


func is_slot_acceptable(slot_index: int) -> bool:
	var slot := get_slot(slot_index)
	if slot.is_empty() or str(slot.get("state", "")) != STATE_AVAILABLE:
		return false
	if not QuestSystem.can_use_guild_board():
		return false
	if not can_accept_level(int(slot.get("level_index", 99))):
		return false
	var region_id := str(slot.get("region_id", ""))
	if not region_unlocked(region_id):
		return false
	return not _region_has_accepted_bounty(region_id)


func accept_slot(slot_index: int) -> Dictionary:
	if not is_slot_acceptable(slot_index):
		return {"ok": false, "reason": _accept_failure_reason(slot_index)}
	var slot: Dictionary = slots[slot_index]
	var template := BountyCatalog.get_template(str(slot.get("template_id", "")))
	if template.is_empty():
		return {"ok": false, "reason": "悬赏已失效"}
	slot["state"] = STATE_ACTIVE
	slot["progress_kills"] = 0
	slot["elite_charge"] = 0
	slot["elite_required"] = 7 if str(template.get("kind", "normal")) == "elite" else 0
	slot["elite_defeated"] = false
	slots[slot_index] = slot
	tracked_slot = slot_index if tracked_slot < 0 else tracked_slot
	slot_changed.emit(slot_index)
	state_changed.emit()
	return {"ok": true, "slot": slot.duplicate(true)}


func abandon_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= slots.size():
		return false
	var state := str(slots[slot_index].get("state", ""))
	if state != STATE_ACTIVE and state != STATE_READY:
		return false
	slots[slot_index] = _pick_available_for_slot(slot_index, _occupied_targets(slot_index), _occupied_regions(slot_index))
	if tracked_slot == slot_index:
		tracked_slot = _first_non_available_slot()
	slot_changed.emit(slot_index)
	state_changed.emit()
	return true


func submit_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= slots.size():
		return {"ok": false, "reason": "无效栏位"}
	var slot: Dictionary = slots[slot_index]
	if str(slot.get("state", "")) != STATE_READY:
		return {"ok": false, "reason": "悬赏尚未完成"}
	var template := BountyCatalog.get_template(str(slot.get("template_id", "")))
	if template.is_empty():
		return {"ok": false, "reason": "悬赏模板已失效"}
	var reward := maxi(0, int(slot.get("reward", template.get("reward", 0))))
	Global.guild_contribution_points += reward
	slots[slot_index] = _pick_available_for_slot(slot_index, _occupied_targets(slot_index), _occupied_regions(slot_index))
	if tracked_slot == slot_index:
		tracked_slot = _first_non_available_slot()
	slot_changed.emit(slot_index)
	bounty_completed.emit(slot_index, reward)
	state_changed.emit()
	return {
		"ok": true,
		"reward": reward,
		"contribution_points": Global.guild_contribution_points,
		"replacement": slots[slot_index].duplicate(true),
	}


func refresh_available() -> bool:
	var available_indices: Array[int] = []
	for i in slots.size():
		if str(slots[i].get("state", "")) == STATE_AVAILABLE:
			available_indices.append(i)
	if available_indices.is_empty():
		return false
	var refreshed_targets: Array[String] = []
	for index in available_indices:
		var old_target := str(slots[index].get("target_id", ""))
		if not old_target.is_empty():
			_last_refresh_targets.append(old_target)
		var excluded_targets := _occupied_targets(index)
		for value in refreshed_targets:
			excluded_targets.append(value)
		for value in _last_refresh_targets:
			excluded_targets.append(value)
		var replacement := _pick_available_for_slot(index, excluded_targets, _occupied_regions(index))
		if not replacement.is_empty():
			slots[index] = replacement
			refreshed_targets.append(str(replacement.get("target_id", "")))
			slot_changed.emit(index)
	while _last_refresh_targets.size() > 8:
		_last_refresh_targets.pop_front()
	_enforce_level_distribution()
	state_changed.emit()
	return true


func can_refresh() -> bool:
	return _available_count() > 0


func active_for_region(region_id: String) -> Dictionary:
	for i in slots.size():
		if str(slots[i].get("state", "")) == STATE_ACTIVE and str(slots[i].get("region_id", "")) == region_id:
			var result := slots[i].duplicate(true)
			result["slot_index"] = i
			return result
	return {}


func accepted_for_region(region_id: String) -> Dictionary:
	for i in slots.size():
		var state := str(slots[i].get("state", ""))
		if (state == STATE_ACTIVE or state == STATE_READY) and str(slots[i].get("region_id", "")) == region_id:
			var result := slots[i].duplicate(true)
			result["slot_index"] = i
			return result
	return {}


func report_kill(region_id: String, target_id: String, is_elite: bool) -> Dictionary:
	var slot_index := -1
	for i in slots.size():
		var candidate: Dictionary = slots[i]
		if str(candidate.get("state", "")) != STATE_ACTIVE:
			continue
		if str(candidate.get("region_id", "")) != region_id:
			continue
		if str(candidate.get("target_id", "")) != target_id:
			continue
		slot_index = i
		break
	if slot_index < 0:
		return {"counted": false, "ready": false, "elite_triggered": false}
	var slot: Dictionary = slots[slot_index]
	var kind := str(slot.get("kind", "normal"))
	if kind == "normal":
		if is_elite:
			return {"counted": false, "ready": false, "elite_triggered": false}
		slot["progress_kills"] = mini(int(slot.get("required_kills", 1)), int(slot.get("progress_kills", 0)) + 1)
		if int(slot["progress_kills"]) >= int(slot.get("required_kills", 1)):
			slot["state"] = STATE_READY
		slots[slot_index] = slot
		slot_changed.emit(slot_index)
		state_changed.emit()
		_autosave_progress()
		return {
			"counted": true,
			"ready": str(slot.get("state", "")) == STATE_READY,
			"elite_triggered": false,
			"slot_index": slot_index,
		}
	if is_elite:
		if bool(slot.get("elite_defeated", false)):
			return {"counted": false, "ready": false, "elite_triggered": false}
		slot["elite_defeated"] = true
		slot["state"] = STATE_READY
		slots[slot_index] = slot
		slot_changed.emit(slot_index)
		state_changed.emit()
		_autosave_progress()
		return {"counted": true, "ready": true, "elite_triggered": false, "slot_index": slot_index}
	var charge := mini(int(slot.get("elite_required", 7)), int(slot.get("elite_charge", 0)) + 1)
	if bool(_elite_present_regions.get(region_id, false)) or int(slot.get("elite_charge", 0)) >= int(slot.get("elite_required", 7)):
		return {"counted": false, "ready": false, "elite_triggered": false, "elite_present": true}
	slot["elite_charge"] = charge
	slot["progress_kills"] = mini(int(slot.get("required_kills", 7)), charge)
	slots[slot_index] = slot
	slot_changed.emit(slot_index)
	state_changed.emit()
	_autosave_progress()
	var triggered := charge >= int(slot.get("elite_required", 7))
	if triggered:
		elite_trigger_requested.emit(region_id, slot_index)
	return {
		"counted": true,
		"ready": false,
		"elite_triggered": triggered,
		"slot_index": slot_index,
		"elite_charge": charge,
	}


func set_region_locked(region_id: String, locked: bool) -> void:
	var was_locked := not _encounter_locks.is_empty()
	if locked:
		if region_id not in _encounter_locks:
			_encounter_locks.append(region_id)
	else:
		_encounter_locks.erase(region_id)
	var now_locked := not _encounter_locks.is_empty()
	if was_locked != now_locked:
		encounter_lock_changed.emit(now_locked)


func set_elite_present(region_id: String, present: bool) -> void:
	if region_id.is_empty():
		return
	if present:
		_elite_present_regions[region_id] = true
	else:
		_elite_present_regions.erase(region_id)


func is_elite_present(region_id: String) -> bool:
	return bool(_elite_present_regions.get(region_id, false))


func has_encounter_lock() -> bool:
	return not _encounter_locks.is_empty()


func locked_regions() -> Array[String]:
	return _encounter_locks.duplicate()


func can_change_scene() -> bool:
	return not has_encounter_lock()


func set_tracked_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= slots.size():
		return
	if str(slots[slot_index].get("state", "")) == STATE_AVAILABLE:
		return
	tracked_slot = slot_index
	state_changed.emit()


func tracker_slot() -> Dictionary:
	if slots.size() != SLOT_COUNT:
		return {}
	if tracked_slot >= 0 and tracked_slot < slots.size():
		var state := str(slots[tracked_slot].get("state", ""))
		if state == STATE_ACTIVE or state == STATE_READY:
			var tracked_result := slots[tracked_slot].duplicate(true)
			tracked_result["slot_index"] = tracked_slot
			return tracked_result
	tracked_slot = _first_non_available_slot()
	if tracked_slot < 0:
		return {}
	var fallback_result := slots[tracked_slot].duplicate(true)
	fallback_result["slot_index"] = tracked_slot
	return fallback_result


func tracker_line() -> String:
	var slot := tracker_slot()
	if slot.is_empty():
		return ""
	var progress := _progress_text(slot)
	return "悬赏 %s · %s · %s · %s" % [
		BountyCatalog.level_name(int(slot.get("level_index", 0))),
		str(slot.get("title", "悬赏")),
		BountyCatalog.region_name(str(slot.get("region_id", ""))),
		progress,
	]


func progress_text(slot: Dictionary) -> String:
	return _progress_text(slot)


func state_text(state: String) -> String:
	match state:
		STATE_ACTIVE:
			return "进行中"
		STATE_READY:
			return "待提交"
		STATE_AVAILABLE:
			return "可接取"
	return state


func export_state() -> Dictionary:
	return {
		"slots": slots.duplicate(true),
		"tracked_slot": tracked_slot,
	}


func import_state(data: Dictionary) -> void:
	reset_state(false)
	if data.is_empty():
		ensure_slots()
		return
	var saved_slots = data.get("slots", [])
	if saved_slots is Array:
		for i in mini(saved_slots.size(), SLOT_COUNT):
			var saved = saved_slots[i]
			if saved is Dictionary:
				slots[i] = _normalize_saved_slot(i, saved)
	tracked_slot = int(data.get("tracked_slot", -1))
	_validate_loaded_slots()
	ensure_slots()
	state_changed.emit()


func _empty_slot(index: int) -> Dictionary:
	return {
		"slot_index": index,
		"state": STATE_AVAILABLE,
		"template_id": "",
		"title": "",
		"region_id": "",
		"target_id": "",
		"level_index": 0,
		"kind": "normal",
		"required_kills": 0,
		"progress_kills": 0,
		"reward": 0,
		"elite_charge": 0,
		"elite_required": 0,
		"elite_defeated": false,
	}


func _new_available(index: int) -> Dictionary:
	var data := _empty_slot(index)
	return _pick_available_for_slot(index, _occupied_targets(index), _occupied_regions(index), data)


func _slot_from_template(index: int, template_id: String) -> Dictionary:
	var template := BountyCatalog.get_template(template_id)
	if template.is_empty():
		return _empty_slot(index)
	return {
		"slot_index": index,
		"state": STATE_AVAILABLE,
		"template_id": template_id,
		"title": str(template.get("title", "悬赏")),
		"region_id": str(template.get("region_id", "")),
		"target_id": str(template.get("target_id", "")),
		"level_index": int(template.get("level_index", 0)),
		"kind": str(template.get("kind", "normal")),
		"required_kills": int(template.get("normal_kills", 3)),
		"progress_kills": 0,
		"reward": int(template.get("reward", 0)),
		"elite_charge": 0,
		"elite_required": 7 if str(template.get("kind", "normal")) == "elite" else 0,
		"elite_defeated": false,
		"target_name": str(BountyCatalog.target_profile(str(template.get("target_id", ""))).get("name", template.get("target_id", ""))),
	}


func _generate_initial_available() -> void:
	for i in SLOT_COUNT:
		slots[i] = _empty_slot(i)
	var rank := player_rank_index()
	var used_targets: Array[String] = []
	var used_regions: Array[String] = []
	var high_level_used := false
	for i in SLOT_COUNT:
		var candidates := _candidate_templates(used_targets, used_regions)
		if candidates.is_empty():
			break
		var preferred: Array[String] = []
		if i == 0:
			for template_id in candidates:
				if int(BountyCatalog.get_template(template_id).get("level_index", 99)) <= rank:
					preferred.append(template_id)
		elif i == 1 and not high_level_used:
			for template_id in candidates:
				if int(BountyCatalog.get_template(template_id).get("level_index", 99)) == rank + 1:
					preferred.append(template_id)
		if preferred.is_empty():
			preferred = candidates
		var chosen := str(preferred[_rng.randi_range(0, preferred.size() - 1)])
		var data := BountyCatalog.get_template(chosen)
		if int(data.get("level_index", 99)) == rank + 1:
			high_level_used = true
		slots[i] = _slot_from_template(i, chosen)
		used_targets.append(str(data.get("target_id", "")))
		used_regions.append(str(data.get("region_id", "")))
	# 保证至少一张不会越级。
	if slots[0].is_empty() or int(slots[0].get("level_index", 99)) > rank:
		var fallback := _pick_available_for_slot(0, used_targets, used_regions)
		if not fallback.is_empty():
			slots[0] = fallback
	_enforce_level_distribution()


func _fill_empty_available_slots() -> bool:
	var filled := false
	for i in slots.size():
		if str(slots[i].get("state", "")) == STATE_AVAILABLE and str(slots[i].get("template_id", "")).is_empty():
			slots[i] = _new_available(i)
			filled = true
	return filled


func _pick_available_for_slot(
	index: int,
	excluded_targets: Array[String],
	excluded_regions: Array[String],
	base: Dictionary = {}
) -> Dictionary:
	var candidates := _candidate_templates(excluded_targets, excluded_regions)
	if candidates.is_empty():
		candidates = _candidate_templates(excluded_targets, [])
	if candidates.is_empty():
		return base if not base.is_empty() else _empty_slot(index)
	var chosen := str(candidates[_rng.randi_range(0, candidates.size() - 1)])
	return _slot_from_template(index, chosen)


func _candidate_templates(excluded_targets: Array[String], excluded_regions: Array[String]) -> Array[String]:
	var all_candidates: Array[String] = []
	for region_id in BountyCatalog.REGIONS:
		if not region_unlocked(str(region_id)):
			continue
		if str(region_id) in excluded_regions:
			continue
		for template_id in BountyCatalog.templates_for_region(str(region_id)):
			var template := BountyCatalog.get_template(template_id)
			if str(template.get("target_id", "")) in excluded_targets:
				continue
			all_candidates.append(template_id)
	return all_candidates


func _occupied_targets(excluding_slot: int = -1) -> Array[String]:
	var result: Array[String] = []
	for i in slots.size():
		if i == excluding_slot:
			continue
		var target := str(slots[i].get("target_id", ""))
		if not target.is_empty():
			result.append(target)
	return result


func _occupied_regions(excluding_slot: int = -1) -> Array[String]:
	var result: Array[String] = []
	for i in slots.size():
		if i == excluding_slot:
			continue
		var region := str(slots[i].get("region_id", ""))
		if not region.is_empty():
			result.append(region)
	return result


func _region_has_accepted_bounty(region_id: String) -> bool:
	for slot in slots:
		var state := str(slot.get("state", ""))
		if (state == STATE_ACTIVE or state == STATE_READY) and str(slot.get("region_id", "")) == region_id:
			return true
	return false


func _available_count() -> int:
	var count := 0
	for slot in slots:
		if str(slot.get("state", "")) == STATE_AVAILABLE:
			count += 1
	return count


func _first_non_available_slot() -> int:
	for i in slots.size():
		var state := str(slots[i].get("state", ""))
		if state == STATE_ACTIVE or state == STATE_READY:
			return i
	return -1


func _accept_failure_reason(slot_index: int) -> String:
	var slot := get_slot(slot_index)
	if not QuestSystem.can_use_guild_board():
		return "需要青铜级冒险者资格"
	if not can_accept_level(int(slot.get("level_index", 99))):
		return "需要%s" % level_requirement_text(int(slot.get("level_index", 0)))
	if _region_has_accepted_bounty(str(slot.get("region_id", ""))):
		return "该区域已有委托"
	return "当前无法接取"


func _progress_text(slot: Dictionary) -> String:
	var progress := int(slot.get("progress_kills", 0))
	var required := int(slot.get("required_kills", 1))
	if str(slot.get("kind", "normal")) == "elite":
		if bool(slot.get("elite_defeated", false)):
			return "精英已击败，等待提交"
		if int(slot.get("elite_charge", 0)) >= int(slot.get("elite_required", 7)):
			return "精英已出现"
		return "普通目标 %d / %d" % [int(slot.get("elite_charge", 0)), int(slot.get("elite_required", 7))]
	if str(slot.get("state", "")) == STATE_READY:
		return "已完成，等待提交"
	return "进度 %d / %d" % [progress, required]


func _normalize_saved_slot(index: int, saved: Dictionary) -> Dictionary:
	var template_id := str(saved.get("template_id", ""))
	var template := BountyCatalog.get_template(template_id)
	if template.is_empty():
		return _empty_slot(index)
	var result := _slot_from_template(index, template_id)
	var state := str(saved.get("state", STATE_AVAILABLE))
	if state != STATE_AVAILABLE and state != STATE_ACTIVE and state != STATE_READY:
		state = STATE_AVAILABLE
	result["state"] = state
	result["progress_kills"] = clampi(int(saved.get("progress_kills", 0)), 0, int(result["required_kills"]))
	result["elite_charge"] = clampi(int(saved.get("elite_charge", 0)), 0, 7)
	result["elite_defeated"] = bool(saved.get("elite_defeated", false))
	if result["state"] == STATE_ACTIVE and not can_accept_level(int(result["level_index"])):
		result["state"] = STATE_AVAILABLE
		result["progress_kills"] = 0
		result["elite_charge"] = 0
		result["elite_defeated"] = false
	return result


func _validate_loaded_slots() -> void:
	var targets: Array[String] = []
	var accepted_regions: Array[String] = []
	for i in slots.size():
		var slot := slots[i]
		var target := str(slot.get("target_id", ""))
		if not target.is_empty() and target in targets:
			slots[i] = _empty_slot(i)
			continue
		if not target.is_empty():
			targets.append(target)
		var state := str(slot.get("state", ""))
		if state == STATE_ACTIVE or state == STATE_READY:
			var region := str(slot.get("region_id", ""))
			if region in accepted_regions:
				slots[i] = _empty_slot(i)
			else:
				accepted_regions.append(region)


func _autosave_progress() -> void:
	var player := get_tree().get_first_node_in_group("Player")
	if player == null or not player.has_method("get_save_data"):
		return
	if get_tree().current_scene == null:
		return
	SaveGame.save_game("悬赏进度")


func _enforce_level_distribution() -> void:
	var available_indices: Array[int] = []
	for i in slots.size():
		if str(slots[i].get("state", "")) == STATE_AVAILABLE and not str(slots[i].get("template_id", "")).is_empty():
			available_indices.append(i)
	if available_indices.is_empty():
		return
	var rank := player_rank_index()
	var on_level_count := 0
	var over_level_count := 0
	for index in available_indices:
		var level := int(slots[index].get("level_index", 99))
		if level <= rank:
			on_level_count += 1
		if level == rank + 1:
			over_level_count += 1
	if on_level_count == 0:
		var index := available_indices[0]
		var candidates := _candidate_templates(_occupied_targets(index), _occupied_regions(index))
		var preferred: Array[String] = []
		for template_id in candidates:
			if int(BountyCatalog.get_template(template_id).get("level_index", 99)) <= rank:
				preferred.append(template_id)
		if not preferred.is_empty():
			slots[index] = _slot_from_template(index, str(preferred[_rng.randi_range(0, preferred.size() - 1)]))
	if over_level_count > 1:
		for index in available_indices:
			if int(slots[index].get("level_index", 99)) != rank + 1:
				continue
			if over_level_count <= 1:
				break
			var candidates := _candidate_templates(_occupied_targets(index), _occupied_regions(index))
			var allowed: Array[String] = []
			for template_id in candidates:
				if int(BountyCatalog.get_template(template_id).get("level_index", 99)) != rank + 1:
					allowed.append(template_id)
			if not allowed.is_empty():
				slots[index] = _slot_from_template(index, str(allowed[_rng.randi_range(0, allowed.size() - 1)]))
				over_level_count -= 1
