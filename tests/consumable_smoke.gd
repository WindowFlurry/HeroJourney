extends Node

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const PANEL_SCENE: PackedScene = preload("res://scenes/ui/consumable_panel.tscn")
const CRAFTING_SCENE: PackedScene = preload("res://scenes/level/crafting_ui.tscn")
const PROLOGUE_HUD_SCENE: PackedScene = preload("res://scenes/prologue/prologue_hud.tscn")
const BLACKSMITH_SCRIPT: Script = preload("res://scenes/prologue/blacksmith.gd")
const ICON_RED: Texture2D = preload("res://graphics/items/potion_red.png")
const ICON_BLUE: Texture2D = preload("res://graphics/items/potion_blue.png")
const ICON_FIST: Texture2D = preload("res://graphics/ui/weapon_fist.png")
const ICON_AXE: Texture2D = preload("res://graphics/ui/weapon_axe.png")
const ICON_SWORD: Texture2D = preload("res://graphics/ui/weapon_sword.png")
const ICON_BOW: Texture2D = preload("res://graphics/ui/weapon_bow.png")
const ICON_STAFF: Texture2D = preload("res://graphics/ui/weapon_staff.png")
const FRAME := 0.05

var failures: Array[String] = []
var player


class TestHud extends Node:
	var dialog_active := false
	var select_active := false
	var character_open := false
	var diary_open := false
	var crafting_open := false
	var death_open := false
	var notice_text := ""

	func show_notice(text: String, _duration: float = 2.0) -> void:
		notice_text = text


func _ready() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	player.set_physics_process(false)

	_test_data_and_direct_settlement()
	_test_hidden_slot_ring()
	_test_consumable_hold()
	_test_independent_cooldowns()
	_test_revive_and_chapter_supply()
	_test_coast_checkpoint_without_restock()
	_test_input_bindings()
	await _test_panel_states_and_input()
	await _test_recipe_cleanup()
	_test_starter_supply_grant()
	await _test_blacksmith_supply_chest_without_restock()
	_finish()


func _test_data_and_direct_settlement() -> void:
	Global.reset_state()
	_check(Global.ITEM_NAMES.has("mana_potion"), "mana potion has display name")
	_check(Global.inventory.has("mana_potion"), "mana potion exists in inventory")
	_check(not Global.has_item_cap("potion"), "health potion has no cap")
	_check(not Global.has_item_cap("mana_potion"), "mana potion has no cap")
	Global.add_item("potion", 10)
	Global.add_item("mana_potion", 10)
	Global.add_item("potion", 2)
	_check(int(Global.inventory["potion"]) == 12, "health potion accumulates above old cap")
	_check(int(Global.inventory["mana_potion"]) == 10, "mana potion accumulates above old cap")

	_prepare("warrior")
	player.set("health", 1)
	Global.inventory["potion"] = 1
	player.call("_use_potion", false)
	_check(int(player.get("health")) == 6, "red potion restores five health")
	_check(float(player.get("potion_cooldown_timer")) > 0.0, "red potion starts its own cooldown")
	_check(float(player.get("mana_potion_cooldown_timer")) == 0.0, "red potion does not start blue potion cooldown")

	_prepare("warrior")
	Global.add_oath("ska_survival")
	player.set("health", 1)
	Global.inventory["potion"] = 1
	player.call("_use_potion", false)
	_check(int(player.get("health")) == 7, "survival oath boosts red potion to six health")
	Global.oaths.clear()

	var expected_mana := {"warrior": 5, "ranger": 5, "mage": 5}
	var expected_survival := {"warrior": 6, "ranger": 6, "mage": 6}
	for profession in ["warrior", "ranger", "mage"]:
		_prepare(profession)
		var runtime = player.get_node("SkillRuntime")
		runtime.set("mana", 0.0)
		Global.inventory["mana_potion"] = 1
		player.call("_use_mana_potion")
		_check(int(round(float(runtime.get("mana")))) == int(expected_mana[profession]), "%s blue potion restores correct mana" % profession)
		_prepare(profession)
		Global.add_oath("ska_survival")
		runtime = player.get_node("SkillRuntime")
		runtime.set("mana", 0.0)
		Global.inventory["mana_potion"] = 1
		player.call("_use_mana_potion")
		_check(int(round(float(runtime.get("mana")))) == int(expected_survival[profession]), "%s survival oath boosts blue potion" % profession)
		Global.oaths.clear()

	_prepare("warrior")
	player.set("health", int(player.get("max_health")))
	Global.inventory["potion"] = 2
	player.call("_use_potion", false)
	_check(int(Global.inventory["potion"]) == 2 and float(player.get("potion_cooldown_timer")) == 0.0, "full health does not consume or trigger cooldown")

	_prepare("mage")
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", float(runtime.get("max_mana")))
	Global.inventory["mana_potion"] = 2
	player.call("_use_mana_potion")
	_check(int(Global.inventory["mana_potion"]) == 2 and float(player.get("mana_potion_cooldown_timer")) == 0.0, "full mana does not consume blue potion")

	_prepare("warrior")
	Global.inventory["potion"] = 0
	Global.hotbar[0] = "potion"
	Global.hotbar_counts[0] = 1
	player.set("health", 1)
	player.call("_use_potion", false)
	_check(int(Global.hotbar_counts[0]) == 0 and int(player.get("health")) == 6, "backpack use falls back to legacy hotbar potion")

	_prepare("warrior")
	Global.inventory["potion"] = 0
	Global.hotbar[0] = "potion"
	Global.hotbar_counts[0] = 1
	player.set("selected_quick_slot", 0)
	player.set("health", 1)
	player.call("_use_potion", true)
	_check(int(Global.hotbar_counts[0]) == 0 and int(player.get("health")) == 6, "legacy _use_potion(true) remains compatible")

	Global.reset_state()
	Global.hotbar[0] = "potion"
	Global.hotbar_counts[0] = 5
	Global.add_item("potion", 2)
	_check(Global.owned_item_count("potion") == 7 and int(Global.inventory["potion"]) == 2, "uncapped potion adds alongside legacy hotbar")
	_check(not Global.is_item_full("potion"), "uncapped potion never reports full")

	Global.reset_state()
	player.set("profession", "")
	player.set("dead", false)
	player.set("input_locked", false)
	Global.inventory["mana_potion"] = 3
	player.call("_use_mana_potion")
	_check(int(Global.inventory["mana_potion"]) == 3 and float(player.get("mana_potion_cooldown_timer")) == 0.0, "unprofessed player cannot consume blue potion")

	Global.apply_save_data({"inventory": {"herb": 2}})
	_check(int(Global.inventory.get("mana_potion", -1)) == 0, "old save loads missing mana potion as zero")
	_check(int(Global.inventory.get("potion", 0)) == 2, "old save converts herbs into blood potions")
	Global.apply_save_data({"inventory": {"potion": 9, "mana_potion": 7}})
	_check(int(Global.inventory["potion"]) == 9 and int(Global.inventory["mana_potion"]) == 7, "old save preserves over-cap potion counts")


func _test_hidden_slot_ring() -> void:
	_prepare("warrior")
	_check(int(player.get("selected_slot")) == 0, "default selected slot is weapon")
	player.call("cycle_slot", 1)
	_check(int(player.get("selected_slot")) == 1, "next slot moves weapon to health")
	player.call("cycle_slot", 1)
	_check(int(player.get("selected_slot")) == 2, "next slot moves health to mana")
	player.call("cycle_slot", 1)
	_check(int(player.get("selected_slot")) == 0, "next slot wraps mana back to weapon")
	player.call("cycle_slot", -1)
	_check(int(player.get("selected_slot")) == 2, "previous slot wraps weapon to mana")
	player.call("cycle_slot", -1)
	_check(int(player.get("selected_slot")) == 1, "previous slot moves mana to health")
	player.call("cycle_slot", -1)
	_check(int(player.get("selected_slot")) == 0, "previous slot moves health to weapon")

	_prepare("warrior")
	Input.action_press("action")
	_step_physics(FRAME)
	_check(float(player.get("attack_cooldown")) > 0.0, "selected weapon attacks with left button")
	Input.action_release("action")
	_step_physics(FRAME)

	for slot in [1, 2]:
		_prepare("warrior")
		player.set("selected_slot", slot)
		Input.action_press("action")
		_step_physics(0.2)
		_check(float(player.get("attack_cooldown")) == 0.0, "selected slot %d does not attack" % slot)
		Input.action_release("action")
		_step_physics(FRAME)

	_prepare("warrior")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	Global.inventory["mana_potion"] = 1
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 0.0)
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.2)
	_check(float(player.get("slot_hold_elapsed")) > 0.0, "health slot accumulates hold progress")
	player.call("cycle_slot", 1)
	_check(int(player.get("selected_slot")) == 2, "hold switch selects mana slot")
	_check(float(player.get("slot_hold_elapsed")) == 0.0 and not bool(player.get("slot_hold_consumed")), "switching cancels active hold")
	_step_physics(0.6)
	_check(int(Global.inventory["mana_potion"]) == 1 and not bool(player.get("slot_action_armed")), "switch while held waits for release")
	Input.action_release("action")
	_step_physics(FRAME)
	_check(bool(player.get("slot_action_armed")), "releasing left button rearms slot action")

	_prepare("warrior")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	player.set("selected_slot", 0)
	Input.action_press("action")
	_step_physics(FRAME)
	player.call("cycle_slot", 1)
	_step_physics(0.6)
	_check(int(Global.inventory["potion"]) == 1, "switching from held weapon does not start consumable hold")
	Input.action_release("action")
	_step_physics(FRAME)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["potion"]) == 0, "new hold after release consumes health potion")
	Input.action_release("action")
	_step_physics(FRAME)

	_prepare("warrior")
	var hud := TestHud.new()
	hud.add_to_group("HUD")
	add_child(hud)
	player.set("health", 40)
	Global.inventory["potion"] = 1
	player.set("selected_slot", 1)
	hud.dialog_active = true
	Input.action_press("action")
	_step_physics(0.6)
	_check(int(Global.inventory["potion"]) == 1 and float(player.get("slot_hold_elapsed")) == 0.0, "dialog blocks consumable hold")
	Input.action_release("action")
	_step_physics(FRAME)
	hud.dialog_active = false
	remove_child(hud)
	hud.free()

	_prepare("warrior")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	player.set("selected_slot", 1)
	get_tree().paused = true
	Input.action_press("action")
	player.call("_physics_process", 0.6)
	_check(int(Global.inventory["potion"]) == 1, "paused game blocks consumable hold")
	Input.action_release("action")
	get_tree().paused = false
	_step_physics(FRAME)

	_prepare("warrior")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.2)
	player.call("_die")
	_check(float(player.get("slot_hold_elapsed")) == 0.0 and not bool(player.get("slot_hold_consumed")) and not bool(player.get("slot_action_armed")), "death cancels slot hold and disarms action")
	Input.action_release("action")


func _test_consumable_hold() -> void:
	_prepare("warrior")
	player.set("health", 40)
	Global.inventory["potion"] = 2
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.45)
	_check(int(Global.inventory["potion"]) == 2, "health hold does not trigger before 0.5 seconds")
	_step_physics(0.06)
	_check(int(Global.inventory["potion"]) == 1 and int(player.get("health")) == 45, "health hold consumes one red potion at 0.5 seconds")
	_check(float(player.get("potion_cooldown_timer")) > 0.0 and float(player.get("mana_potion_cooldown_timer")) == 0.0, "health hold starts only red cooldown")
	_step_physics(1.5)
	_check(int(Global.inventory["potion"]) == 1, "holding action triggers at most once per press")
	Input.action_release("action")
	_step_physics(FRAME)
	player.set("potion_cooldown_timer", 0.0)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["potion"]) == 0 and int(player.get("health")) == 50, "releasing and holding again consumes another potion")
	Input.action_release("action")
	_step_physics(FRAME)

	_prepare("warrior")
	Global.add_oath("ska_survival")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.40)
	_check(int(Global.inventory["potion"]) == 1, "survival hold does not trigger at 0.40 seconds")
	_step_physics(0.03)
	_check(int(Global.inventory["potion"]) == 0 and int(player.get("health")) == 46, "survival hold triggers at 0.425 seconds for six health")
	Input.action_release("action")
	_step_physics(FRAME)
	Global.oaths.clear()

	_prepare("warrior")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.3)
	Input.action_release("action")
	_step_physics(FRAME)
	_check(int(Global.inventory["potion"]) == 1 and float(player.get("potion_cooldown_timer")) == 0.0, "short press cancels without consuming or cooldown")
	_check(float(player.get("attack_cooldown")) == 0.0, "short press on consumable does not attack")

	_prepare("warrior")
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 0.0)
	Global.inventory["mana_potion"] = 1
	player.set("selected_slot", 2)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["mana_potion"]) == 0 and int(round(float(runtime.get("mana")))) == 5, "mana slot hold restores five mana")
	_check(float(player.get("mana_potion_cooldown_timer")) > 0.0 and float(player.get("potion_cooldown_timer")) == 0.0, "mana hold starts only blue cooldown")
	Input.action_release("action")
	_step_physics(FRAME)

	_prepare("")
	Global.inventory["mana_potion"] = 3
	player.set("selected_slot", 2)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["mana_potion"]) == 3 and float(player.get("mana_potion_cooldown_timer")) == 0.0, "unprofessed player cannot hold-use mana potion")
	Input.action_release("action")
	_step_physics(FRAME)

	_prepare("")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["potion"]) == 0 and int(player.get("health")) == 45, "unprofessed health slot consumes blood potion")
	Input.action_release("action")
	_step_physics(FRAME)

	_prepare("warrior")
	player.set("health", int(player.get("max_health")))
	Global.inventory["potion"] = 2
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["potion"]) == 2 and float(player.get("potion_cooldown_timer")) == 0.0, "full health hold does not consume or cooldown")
	Input.action_release("action")
	_step_physics(FRAME)

	_prepare("warrior")
	var runtime2 = player.get_node("SkillRuntime")
	runtime2.set("mana", float(runtime2.get("max_mana")))
	Global.inventory["mana_potion"] = 2
	player.set("selected_slot", 2)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["mana_potion"]) == 2 and float(player.get("mana_potion_cooldown_timer")) == 0.0, "full mana hold does not consume or cooldown")
	Input.action_release("action")
	_step_physics(FRAME)


func _test_independent_cooldowns() -> void:
	_prepare("warrior")
	var runtime = player.get_node("SkillRuntime")
	player.set("health", 40)
	runtime.set("mana", 0.0)
	Global.inventory["potion"] = 2
	Global.inventory["mana_potion"] = 2

	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.52)
	Input.action_release("action")
	_step_physics(FRAME)
	_check(float(player.get("potion_cooldown_timer")) > 0.0, "red potion starts red cooldown")
	_check(float(player.get("mana_potion_cooldown_timer")) == 0.0, "red potion leaves blue cooldown ready")

	player.set("selected_slot", 2)
	Input.action_press("action")
	_step_physics(0.52)
	Input.action_release("action")
	_step_physics(FRAME)
	_check(int(Global.inventory["mana_potion"]) == 1, "blue potion works while red potion is cooling down")
	_check(float(player.get("mana_potion_cooldown_timer")) > 0.0, "blue potion starts blue cooldown")

	Global.inventory["potion"] = 2
	Global.inventory["mana_potion"] = 2
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["potion"]) == 2, "red cooldown blocks another red potion")
	Input.action_release("action")
	_step_physics(FRAME)
	player.set("selected_slot", 2)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["mana_potion"]) == 2, "blue cooldown blocks another blue potion")
	Input.action_release("action")
	_step_physics(FRAME)

	player.set("potion_cooldown_timer", 0.0)
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.52)
	_check(int(Global.inventory["potion"]) == 1, "red potion becomes usable when red cooldown ends")
	_check(float(player.get("mana_potion_cooldown_timer")) > 0.0, "red use does not reset blue cooldown")
	Input.action_release("action")
	_step_physics(FRAME)


func _test_revive_and_chapter_supply() -> void:
	_check(not Global.has_method("restock_consumables"), "infinite consumable restock API is removed")
	_prepare("warrior")
	player.set("prologue_mode", false)
	player.set("health", 1)
	Global.inventory["potion"] = 4
	Global.inventory["mana_potion"] = 2
	player.set("selected_slot", 2)
	player.set("slot_action_armed", false)
	player.call("revive_at_camp")
	_check(Global.owned_item_count("potion") == 4 and Global.owned_item_count("mana_potion") == 2, "mainline revive does not restock potions")
	_check(int(player.get("health")) == int(player.get("max_health")), "mainline revive restores health")
	_check(int(player.get("selected_slot")) == 0 and bool(player.get("slot_action_armed")), "mainline revive selects weapon and rearms action")

	_prepare("warrior")
	player.set("prologue_mode", true)
	Global.inventory["potion"] = 1
	Global.inventory["mana_potion"] = 1
	player.set("selected_slot", 2)
	player.call("revive_at_camp")
	_check(Global.owned_item_count("potion") == 1 and Global.owned_item_count("mana_potion") == 1, "prologue revive does not restock potions")
	_check(int(player.get("selected_slot")) == 0, "prologue revive selects weapon")
	player.set("prologue_mode", false)

	Global.reset_state()
	QuestSystem.reset_state(false)
	Global.inventory["potion"] = 1
	Global.inventory["mana_potion"] = 1
	_check(not QuestSystem.has_pending_chapter_supply(), "new game has no pending chapter supply")
	QuestSystem._complete_chapter("chapter_1")
	_check(QuestSystem.pending_chapter_supply_id() == "chapter_1", "chapter 1 creates pending supply")
	var claimed := QuestSystem.claim_chapter_supply()
	_check(bool(claimed.get("ok", false)) and int(claimed.get("number", 0)) == 1, "chapter 1 supply can be claimed")
	_check(int(Global.inventory["potion"]) == 3 and int(Global.inventory["mana_potion"]) == 3, "chapter supply adds two of each potion")
	_check(QuestSystem.claimed_chapter_supply_id == "chapter_1" and not QuestSystem.has_pending_chapter_supply(), "claimed chapter supply is recorded")
	_check(not bool(QuestSystem.claim_chapter_supply().get("ok", true)), "chapter supply cannot be claimed twice")
	_check(int(Global.inventory["potion"]) == 3 and int(Global.inventory["mana_potion"]) == 3, "duplicate chapter claim adds no potions")

	QuestSystem.reset_state(false)
	Global.inventory["potion"] = 0
	Global.inventory["mana_potion"] = 0
	QuestSystem._complete_chapter("chapter_1")
	QuestSystem._complete_chapter("chapter_2")
	_check(QuestSystem.pending_chapter_supply_id() == "chapter_2", "newer chapter overwrites unclaimed supply")
	var overwritten := QuestSystem.claim_chapter_supply()
	_check(int(overwritten.get("number", 0)) == 2, "overwritten supply reports chapter 2")
	_check(int(Global.inventory["potion"]) == 2 and int(Global.inventory["mana_potion"]) == 2, "overwritten supply does not stack potions")


func _test_coast_checkpoint_without_restock() -> void:
	_prepare("warrior")
	Global.inventory["potion"] = 3
	Global.inventory["mana_potion"] = 2
	var coast = load("res://scenes/coast/coast.gd").new()
	var hud := TestHud.new()
	add_child(hud)
	coast.player = player
	coast.hud = hud
	coast.checkpoint_pos = Vector2.ZERO
	coast.call("_set_checkpoint")
	_check(int(Global.inventory["potion"]) == 3 and int(Global.inventory["mana_potion"]) == 2, "coast checkpoint does not restock potions")
	_check(hud.notice_text == "已记录检查点", "coast checkpoint only reports checkpoint saved")
	coast.free()
	hud.free()


func _test_input_bindings() -> void:
	_check(InputMap.has_action("slot_prev") and InputMap.has_action("slot_next"), "slot switching actions exist")
	_check(not InputMap.has_action("use_herb"), "legacy herb action is removed")
	_check(not InputMap.has_action("use_mana_potion"), "legacy mana potion action is removed")
	_check(not InputMap.has_action("consumable_prev") and not InputMap.has_action("consumable_next"), "legacy Ctrl consumable actions are removed")

	_check(_action_has_ctrl_key("slot_prev", KEY_LEFT, false), "previous slot binds to plain Left")
	_check(_action_has_ctrl_key("slot_next", KEY_RIGHT, false), "next slot binds to plain Right")

	var action_ids: Array[String] = []
	for entry in Settings.ACTIONS:
		action_ids.append(str(entry.get("action", "")))
	_check(action_ids.has("slot_prev") and action_ids.has("slot_next"), "slot actions are configurable")
	for legacy in ["use_herb", "use_mana_potion", "consumable_prev", "consumable_next"]:
		_check(not action_ids.has(legacy), "legacy action %s is absent from settings" % legacy)

	var movement_has_arrow := false
	for movement in ["left", "right", "up", "down"]:
		for event in InputMap.action_get_events(movement):
			if event is InputEventKey:
				var key := event as InputEventKey
				if key.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
					movement_has_arrow = true
	_check(not movement_has_arrow, "movement remains WASD-only without arrow conflicts")


func _test_panel_states_and_input() -> void:
	var panel := PANEL_SCENE.instantiate() as Control
	add_child(panel)
	await get_tree().process_frame
	_check(panel.anchor_left == 1.0 and panel.anchor_top == 1.0, "circular slot is anchored bottom-right")
	_check(panel.get_child_count() == 2 and panel.get_node_or_null("Icon") != null and panel.get_node_or_null("Count") != null, "circular slot only contains Icon and Count")
	_check(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "circular slot ignores mouse input")
	_check(not panel.has_method("_cycle_consumable") and panel.get("selected_index") == null, "legacy panel selection is removed")

	_prepare("")
	player.set("current_weapon", "fist")
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_FIST and not (panel.get_node("Count") as Label).visible, "unprofessed weapon slot shows fist without count")
	player.set("current_weapon", "axe")
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_AXE, "unprofessed axe icon matches current weapon")
	player.set("current_weapon", "sword")
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_SWORD, "unprofessed sword icon matches current weapon")

	var profession_icons := {"warrior": ICON_SWORD, "ranger": ICON_BOW, "mage": ICON_STAFF}
	for profession in profession_icons:
		_prepare(profession)
		panel.call("_refresh")
		_check((panel.get_node("Icon") as TextureRect).texture == profession_icons[profession] and not (panel.get_node("Count") as Label).visible, "%s weapon slot shows correct icon" % profession)

	_prepare("ranger")
	player.set("equipped_weapon_item", "windstring_bow")
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_BOW, "advanced bow shares bow icon")
	_prepare("mage")
	player.set("equipped_weapon_item", "ember_arch_staff")
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_STAFF, "advanced staff shares staff icon")

	_prepare("")
	Global.inventory["potion"] = 4
	Global.inventory["mana_potion"] = 1
	player.set("selected_slot", 1)
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_RED and (panel.get_node("Count") as Label).text == "×4", "unprofessed health slot shows blood potion count")
	player.set("selected_slot", 2)
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_BLUE and (panel.get_node("Count") as Label).text == "×1", "unprofessed mana slot shows blue count")

	_prepare("warrior")
	Global.inventory["potion"] = 2
	Global.inventory["mana_potion"] = 3
	player.set("selected_slot", 1)
	player.set("potion_cooldown_timer", 1.5)
	player.set("mana_potion_cooldown_timer", 0.0)
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 0.0)
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_RED and (panel.get_node("Count") as Label).text == "×2", "professed health slot shows red potion count")
	_check(panel.modulate == Color.WHITE, "red slot stays bright while potions are owned")
	player.set("selected_slot", 2)
	panel.call("_refresh")
	_check((panel.get_node("Icon") as TextureRect).texture == ICON_BLUE and (panel.get_node("Count") as Label).text == "×3", "mana slot shows blue potion count")
	_check(panel.modulate == Color.WHITE, "blue slot ignores red cooldown")
	Global.inventory["potion"] = 0
	player.set("selected_slot", 1)
	panel.call("_refresh")
	_check(panel.modulate != Color.WHITE, "red slot dims when no potions remain")

	player.set("selected_slot", 0)
	panel.call("_refresh")
	var right_event := InputEventKey.new()
	right_event.physical_keycode = KEY_RIGHT
	right_event.pressed = true
	Input.parse_input_event(right_event)
	await get_tree().process_frame
	_check(int(player.get("selected_slot")) == 1, "right arrow cycles to health")
	right_event.pressed = false
	Input.parse_input_event(right_event)
	await get_tree().process_frame
	var left_event := InputEventKey.new()
	left_event.physical_keycode = KEY_LEFT
	left_event.pressed = true
	Input.parse_input_event(left_event)
	await get_tree().process_frame
	_check(int(player.get("selected_slot")) == 0, "left arrow cycles back to weapon")
	left_event.pressed = false
	Input.parse_input_event(left_event)
	await get_tree().process_frame

	_prepare("warrior")
	player.set("health", 40)
	Global.inventory["potion"] = 1
	Global.inventory["mana_potion"] = 1
	player.set("selected_slot", 1)
	Input.action_press("action")
	_step_physics(0.2)
	panel.call("_refresh")
	_check(bool(panel.call("_should_draw_ring")), "circular slot draws ring during hold")
	Input.action_release("action")
	_step_physics(FRAME)
	player.call("_use_potion", false)
	player.set("selected_slot", 1)
	panel.call("_refresh")
	_check(bool(panel.call("_should_draw_ring")), "health slot draws ring during red cooldown")
	player.set("selected_slot", 2)
	panel.call("_refresh")
	_check(not bool(panel.call("_should_draw_ring")), "mana slot has no ring during red-only cooldown")
	panel.queue_free()
	await get_tree().process_frame


func _test_recipe_cleanup() -> void:
	_prepare("warrior")
	var crafting := CRAFTING_SCENE.instantiate() as Control
	add_child(crafting)
	await get_tree().process_frame
	var constants: Dictionary = crafting.get_script().get_script_constant_map()
	var types: Array[String] = []
	for recipe in constants.get("RECIPES", []):
		types.append(str(recipe.get("type", "")))
	_check(not types.has("potion_red") and not types.has("potion_blue"), "red and blue potion recipes are removed")
	_check(types.is_empty(), "legacy material crafting recipes are removed")
	crafting.queue_free()
	await get_tree().process_frame


func _test_blacksmith_supply_chest_without_restock() -> void:
	_prepare("warrior")
	Global.tutorial_weapon_skill_done = true
	Global.prologue_chest_opened = false
	var equipment_before := str(Global.equipment["chest"].get("id", ""))
	var base_armor_before := bool(player.get("base_armor_equipped"))
	var prologue_hud := PROLOGUE_HUD_SCENE.instantiate()
	add_child(prologue_hud)
	await get_tree().process_frame
	var smith: Node = BLACKSMITH_SCRIPT.new()
	smith.set("player", player)
	smith.set("hud", prologue_hud)
	smith.call("_open_chest")
	_check(int(Global.inventory["potion"]) == 2, "blacksmith supply chest grants two health potions")
	_check(int(Global.inventory["mana_potion"]) == 2, "blacksmith supply chest grants two mana potions")
	_check(int(Global.owned_item_count("warrior_weapon")) == 0, "blacksmith supply chest does not grant the profession weapon")
	_check(int(Global.owned_item_count("recruit_armor")) == 0, "blacksmith supply chest does not grant recruit armor")
	_check(int(Global.owned_item_count("silver_oath_sigil")) == 0, "blacksmith supply chest does not grant the silver oath sigil")
	_check(str(Global.equipment["chest"].get("id", "")) == equipment_before, "blacksmith supply chest does not change equipment")
	_check(bool(player.get("base_armor_equipped")) == base_armor_before, "blacksmith supply chest does not activate base armor")
	_check(not smith.has_method("_restock"), "blacksmith no longer restocks potions")
	smith.free()
	prologue_hud.queue_free()
	await get_tree().process_frame


func _test_starter_supply_grant() -> void:
	_prepare("warrior")
	Global.prologue_chest_opened = false
	var equipment_before := str(Global.equipment["chest"].get("id", ""))
	var base_armor_before := bool(player.get("base_armor_equipped"))
	QuestSystem.grant_starter_supply(player)
	_check(int(Global.inventory.get("potion", 0)) == 2, "starter supply grants two blood potions")
	_check(int(Global.inventory.get("mana_potion", 0)) == 2, "starter supply grants two mana potions")
	_check(int(Global.owned_item_count("warrior_weapon")) == 0, "starter supply does not grant the profession weapon")
	_check(int(Global.owned_item_count("recruit_armor")) == 0, "starter supply does not grant recruit armor")
	_check(int(Global.owned_item_count("silver_oath_sigil")) == 0, "starter supply does not grant the silver oath sigil")
	_check(not Global.ITEM_NAMES.has("herb"), "legacy herb item is removed")
	_check(str(Global.equipment["chest"].get("id", "")) == equipment_before, "starter supply does not equip armor")
	_check(bool(player.get("base_armor_equipped")) == base_armor_before, "starter supply does not activate base armor")


func _prepare(profession: String) -> void:
	Input.action_release("action")
	Global.oaths.clear()
	Global.reset_state()
	if profession.is_empty():
		player.set("profession", "")
		player.set("current_weapon", "fist")
		player.set("has_axe", false)
		player.set("has_sword", false)
		player.set("equipped_weapon_item", "")
		player.set("max_health", 100)
		player.set("health", 100)
	else:
		Global.set_profession(profession, true)
		player.call("setup_profession", profession)
		# 消耗品数值测试使用固定 120 上限验证 5/6 点回复，不改变游戏内职业平衡。
		player.set("max_health", 120)
	player.set("dead", false)
	player.set("prologue_mode", false)
	player.set("input_locked", false)
	player.set("health", int(player.get("max_health")))
	player.set("attack_cooldown", 0.0)
	player.set("invulnerable_timer", 0.0)
	player.set("weapon_skill_cd_timer", 0.0)
	player.set("knockback_timer", 0.0)
	player.set("mage_charge_timer", 0.0)
	player.set("heavy_timer", 0.0)
	player.set("combo_timer", 0.0)
	player.set("dash_timer", 0.0)
	player.set("potion_cooldown_timer", 0.0)
	player.set("mana_potion_cooldown_timer", 0.0)
	player.set("selected_slot", 0)
	player.call("_cancel_slot_hold")
	Input.action_release("action")
	player.set("slot_action_armed", true)
	for i in Global.HOTBAR_SIZE:
		Global.hotbar[i] = ""
		Global.hotbar_counts[i] = 0
	Global.inventory["potion"] = 0
	Global.inventory["mana_potion"] = 0
	player.set_physics_process(false)


func _step_physics(seconds: float) -> void:
	var remaining := seconds
	while remaining > 0.0001:
		var dt := minf(FRAME, remaining)
		player.call("_physics_process", dt)
		remaining -= dt


func _action_has_ctrl_key(action: String, keycode: Key, require_ctrl: bool) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event as InputEventKey
			if key.physical_keycode == keycode and key.ctrl_pressed == require_ctrl:
				return true
	return false


func _finish() -> void:
	Input.action_release("action")
	if failures.is_empty():
		print("CONSUMABLE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("CONSUMABLE_SMOKE_FAIL: " + failure)
		print("CONSUMABLE_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
