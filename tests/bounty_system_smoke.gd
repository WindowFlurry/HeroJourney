extends Node

const BOARD_SCENE: PackedScene = preload("res://scenes/bounty/bounty_board.tscn")

var failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check(BountyCatalog.TEMPLATES.size() == 12, "catalog contains all twelve road species")
	_check(BountyCatalog.REGIONS.size() == 4, "catalog contains four road encounter regions")
	var elite_count := 0
	for template_id in BountyCatalog.TEMPLATES:
		if str(BountyCatalog.get_template(template_id).get("kind", "normal")) == "elite":
			elite_count += 1
	_check(elite_count == 2, "catalog provides two elite bounties")
	_setup_world("silver")
	_check(BountySystem.can_accept_level(3), "silver can accept level IV")
	_check(not BountySystem.can_accept_level(4), "silver cannot accept level V")
	_setup_world("bronze")
	_check(BountySystem.can_accept_level(2), "bronze can accept level III")
	_check(not BountySystem.can_accept_level(3), "bronze cannot accept level IV")

	_setup_world("gold")
	BountySystem.reset_state(false)
	BountySystem.ensure_slots()
	_check(BountySystem.slots.size() == 3, "board always has three slots")
	var empty_bounty_log := str(QuestSystem.call("_build_bounty_log_text"))
	_check(empty_bounty_log.contains("当前没有已接悬赏"), "empty accepted bounty page shows empty state")
	_check(empty_bounty_log.contains("可前往白鹿镇冒险者公会委托板接取。"), "empty accepted bounty page points to guild board")
	for slot in BountySystem.get_slots():
		_check(not empty_bounty_log.contains(str(slot.get("title", ""))), "available bounty is excluded from accepted page")
	_check(_unique_targets(), "generated slots have unique targets")
	_check(_at_least_one_on_level(), "generation guarantees one on-level bounty")
	_check(_max_one_over_level(), "generation has at most one over-level bounty")
	var generated_snapshot := BountySystem.get_slots()
	BountySystem.ensure_slots()
	_check(BountySystem.get_slots() == generated_snapshot, "reopening does not reroll an all-available board")
	for i in 6:
		BountySystem.refresh_available()
		_check(_unique_targets(), "refresh keeps unique targets")
		_check(_at_least_one_on_level(), "refresh keeps one on-level bounty")
		_check(_max_one_over_level(), "refresh keeps at most one over-level bounty")

	var boar_slot := BountySystem._slot_from_template(0, "R110_BOAR_N")
	var shroom_slot := BountySystem._slot_from_template(1, "R120_SHROOM_N")
	var skull_slot := BountySystem._slot_from_template(2, "R130_SKULL_N")
	BountySystem.import_state({"slots": [boar_slot, shroom_slot, skull_slot], "tracked_slot": -1})
	var first := 0
	_check(BountySystem.is_slot_acceptable(first), "deterministic level-I bounty is acceptable")
	if first >= 0:
		var before_active := BountySystem.get_slot(first)
		var accepted := BountySystem.accept_slot(first)
		_check(bool(accepted.get("ok", false)), "acceptable slot can be accepted")
		_check(str(BountySystem.get_slot(first).get("state", "")) == "active", "accepted slot becomes active")
		var active_bounty_log := str(QuestSystem.call("_build_bounty_log_text"))
		_check(active_bounty_log.contains(str(before_active.get("title", ""))), "bounty page lists accepted bounty title")
		_check(active_bounty_log.contains("普通讨伐"), "bounty page shows normal bounty type")
		_check(active_bounty_log.contains(BountyCatalog.region_name(str(before_active.get("region_id", "")))), "bounty page shows target region")
		var target_profile := BountyCatalog.target_profile(str(before_active.get("target_id", "")))
		_check(active_bounty_log.contains(str(target_profile.get("name", ""))), "bounty page shows target name")
		_check(active_bounty_log.contains(BountySystem.progress_text(before_active)), "bounty page shows kill progress")
		_check(active_bounty_log.contains("奖励：%d 贡献点" % int(before_active.get("reward", 0))), "bounty page shows contribution reward")
		_check(active_bounty_log.contains("进行中"), "bounty page shows accepted status")
		_check(active_bounty_log.contains("前往目标地区 → 击败指定目标 → 返回白鹿镇公会提交"), "normal bounty shows next-step hint")
		for i in 3:
			if i == first:
				continue
			var other_slot := BountySystem.get_slot(i)
			if str(other_slot.get("state", "")) == BountySystem.STATE_AVAILABLE:
				_check(not active_bounty_log.contains(str(other_slot.get("title", ""))), "available bounty stays hidden while another is accepted")
		var active_before_refresh := BountySystem.get_slot(first)
		BountySystem.refresh_available()
		_check(BountySystem.get_slot(first) == active_before_refresh, "refresh preserves active slot")
		_check(str(BountySystem.get_slot(first).get("template_id", "")) == str(active_before_refresh.get("template_id", "")), "active template is unchanged by refresh")

		# 同区域第二张必须被拒绝。
		var same_region_template := _template_for_region_excluding(str(before_active.get("region_id", "")), str(before_active.get("target_id", "")))
		if not same_region_template.is_empty():
			BountySystem.slots[1] = BountySystem._slot_from_template(1, same_region_template)
			_check(not BountySystem.is_slot_acceptable(1), "same region cannot accept a second bounty")

		# 完成并提交，确认只替换本栏。
		var other_before := BountySystem.get_slot(2)
		var required := int(BountySystem.get_slot(first).get("required_kills", 1))
		var target := str(BountySystem.get_slot(first).get("target_id", ""))
		for i in required:
			BountySystem.report_kill(str(before_active.get("region_id", "")), target, false)
		_check(str(BountySystem.get_slot(first).get("state", "")) == "ready", "normal bounty becomes ready at required kills")
		var ready_bounty_log := str(QuestSystem.call("_build_bounty_log_text"))
		_check(ready_bounty_log.contains("待提交"), "bounty page marks ready bounty as pending turn-in")
		_check(ready_bounty_log.contains("返回白鹿镇公会委托板 → 提交悬赏"), "ready bounty shows turn-in hint")
		var points_before := Global.guild_contribution_points
		var reward := int(BountySystem.get_slot(first).get("reward", 0))
		var submitted := BountySystem.submit_slot(first)
		_check(bool(submitted.get("ok", false)), "ready bounty can be submitted")
		_check(Global.guild_contribution_points == points_before + reward, "submission grants template reward")
		var after_submit_log := str(QuestSystem.call("_build_bounty_log_text"))
		_check(not after_submit_log.contains(str(before_active.get("title", ""))), "submitted bounty disappears from accepted page")
		_check(BountySystem.get_slot(2) == other_before, "submission only replaces the submitted slot")
		var after_points := Global.guild_contribution_points
		_check(not bool(BountySystem.submit_slot(first).get("ok", false)), "repeat submit is rejected")
		_check(Global.guild_contribution_points == after_points, "repeat submit cannot duplicate reward")

	var saved := BountySystem.export_state()
	BountySystem.import_state(saved)
	_check(BountySystem.slots.size() == 3, "bounty state round-trip keeps three slots")
	_check(_unique_targets(), "imported state rejects duplicate targets")
	_check(int(SaveGame.CURRENT_VERSION) == 6, "save version is 6")
	BountySystem.import_state({})
	_check(BountySystem.slots.size() == 3, "old saves without bounty data receive initial slots")
	_check(_unique_targets(), "old-save migration generates legal slots")
	BountySystem.import_state({
		"slots": [{"slot_index": 0, "state": "active", "template_id": "R101_RUBBLE_N", "region_id": "route_101"}],
		"tracked_slot": 0,
	})
	var stale_route_101 := false
	for slot in BountySystem.get_slots():
		if str(slot.get("region_id", "")) == "route_101":
			stale_route_101 = true
	_check(not stale_route_101, "old route_101 bounty is discarded during load")

	var elite_slot := BountySystem._slot_from_template(0, "R120_STUMP_E")
	elite_slot["state"] = "active"
	elite_slot["elite_required"] = 7
	BountySystem.import_state({"slots": [elite_slot], "tracked_slot": 0})
	var elite_charge_log := str(QuestSystem.call("_build_bounty_log_text"))
	_check(elite_charge_log.contains("精英讨伐"), "bounty page identifies elite bounty type")
	_check(elite_charge_log.contains("在目标地区继续击杀 → 累计七杀后追猎精英 → 返回公会提交"), "elite charge stage shows next-step hint")
	var elite_points_before := Global.guild_contribution_points
	var triggered := false
	for i in 7:
		var result := BountySystem.report_kill("route_120", "road_stump", false)
		triggered = bool(result.get("elite_triggered", false))
		if i < 6:
			_check(not triggered, "elite does not trigger before seven kills")
	_check(triggered, "elite triggers on seventh matching normal kill")
	var elite_hunt_log := str(QuestSystem.call("_build_bounty_log_text"))
	_check(elite_hunt_log.contains("精英目标已出现 → 击败精英 → 返回公会提交"), "elite hunt stage shows next-step hint")
	_check(Global.guild_contribution_points == elite_points_before, "kills never grant contribution before submission")
	BountySystem.set_elite_present("route_120", true)
	var charge_before := int(BountySystem.accepted_for_region("route_120").get("elite_charge", 0))
	var blocked_result := BountySystem.report_kill("route_120", "road_stump", false)
	_check(not bool(blocked_result.get("counted", true)), "normal kills stop counting while elite is present")
	_check(int(BountySystem.accepted_for_region("route_120").get("elite_charge", 0)) == charge_before, "elite presence preserves elite charge")
	BountySystem.set_elite_present("route_120", false)

	var board := BOARD_SCENE.instantiate() as Control
	add_child(board)
	await get_tree().process_frame
	var board_snapshot := BountySystem.get_slots()
	board.call("open", null)
	_check(bool(board.visible), "bounty board opens")
	_check(board.get("row_panels").size() == 3, "bounty board renders three rows")
	_check(BountySystem.get_slots() == board_snapshot, "opening board preserves current cards")
	board.call("_request_abandon", 0)
	_check(bool(board.get("confirm_blocker").visible), "abandon confirmation blocks underlying board controls")
	board.call("_cancel_abandon")
	board.call("close")
	_check(not get_tree().paused, "bounty board closes without leaving the game paused")
	board.queue_free()

	_finish()


func _setup_world(rank_id: String) -> void:
	Global.reset_state()
	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.guild_registered = true
	Global.east_gate_cleared = true
	QuestSystem._initialize_adventure_rank(rank_id)
	BountySystem.reset_state(false)
	BountySystem.ensure_slots()


func _first_acceptable_slot() -> int:
	for i in 3:
		if BountySystem.is_slot_acceptable(i):
			return i
	return -1


func _unique_targets() -> bool:
	var targets: Array[String] = []
	for slot in BountySystem.slots:
		var target := str(slot.get("target_id", ""))
		if not target.is_empty():
			if target in targets:
				return false
			targets.append(target)
	return true


func _at_least_one_on_level() -> bool:
	var rank := BountySystem.player_rank_index()
	for slot in BountySystem.slots:
		if int(slot.get("level_index", 99)) <= rank:
			return true
	return false


func _max_one_over_level() -> bool:
	var rank := BountySystem.player_rank_index()
	var count := 0
	for slot in BountySystem.slots:
		if int(slot.get("level_index", 0)) == rank + 1:
			count += 1
	return count <= 1


func _template_for_region_excluding(region_id: String, excluded_target: String) -> String:
	for template_id in BountyCatalog.templates_for_region(region_id):
		var data := BountyCatalog.get_template(template_id)
		if str(data.get("target_id", "")) != excluded_target:
			return template_id
	return ""


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _finish() -> void:
	if failures.is_empty():
		print("BOUNTY_SYSTEM_SMOKE_OK")
	else:
		for failure in failures:
			push_error("BOUNTY_SYSTEM_SMOKE_FAIL: " + failure)
		print("BOUNTY_SYSTEM_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
