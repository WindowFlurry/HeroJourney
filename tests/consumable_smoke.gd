extends Node

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const PANEL_SCENE: PackedScene = preload("res://scenes/ui/consumable_panel.tscn")
const CRAFTING_SCENE: PackedScene = preload("res://scenes/level/crafting_ui.tscn")
const PROLOGUE_HUD_SCENE: PackedScene = preload("res://scenes/prologue/prologue_hud.tscn")
const BLACKSMITH_SCRIPT: Script = preload("res://scenes/prologue/blacksmith.gd")

var failures: Array[String] = []
var player


func _ready() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame

	Global.reset_state()
	_check(Global.ITEM_NAMES.has("mana_potion"), "mana potion has display name")
	_check(Global.inventory.has("mana_potion"), "mana potion exists in inventory")
	_check(int(Global.ITEM_CAPS.get("potion", 0)) == 5, "health potion cap is five")
	_check(int(Global.ITEM_CAPS.get("mana_potion", 0)) == 3, "mana potion cap is three")
	Global.add_item("potion", 10)
	Global.add_item("mana_potion", 10)
	_check(int(Global.inventory["potion"]) == 5, "health potion count clamps to cap")
	_check(int(Global.inventory["mana_potion"]) == 3, "mana potion count clamps to cap")

	_prepare("warrior")
	player.set("health", 1)
	Global.inventory["potion"] = 1
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_potion", false)
	_check(int(player.get("health")) == 31, "red potion restores thirty health")
	_check(float(player.get("potion_cooldown_timer")) > 0.0, "red potion starts shared cooldown")

	_prepare("warrior")
	Global.add_oath("ska_survival")
	player.set("health", 1)
	Global.inventory["potion"] = 1
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_potion", false)
	_check(int(player.get("health")) == 37, "survival oath boosts red potion to thirty-six")
	Global.oaths.clear()

	var expected_mana := {"warrior": 24, "ranger": 36, "mage": 52}
	var expected_survival := {"warrior": 29, "ranger": 43, "mage": 62}
	for profession in ["warrior", "ranger", "mage"]:
		_prepare(profession)
		var runtime = player.get_node("SkillRuntime")
		runtime.set("mana", 0.0)
		Global.inventory["mana_potion"] = 1
		player.set("potion_cooldown_timer", 0.0)
		player.call("_use_mana_potion")
		_check(int(round(float(runtime.get("mana")))) == int(expected_mana[profession]), "%s blue potion restores correct mana" % profession)
		_prepare(profession)
		Global.add_oath("ska_survival")
		runtime = player.get_node("SkillRuntime")
		runtime.set("mana", 0.0)
		Global.inventory["mana_potion"] = 1
		player.set("potion_cooldown_timer", 0.0)
		player.call("_use_mana_potion")
		_check(int(round(float(runtime.get("mana")))) == int(expected_survival[profession]), "%s survival oath boosts blue potion" % profession)
		Global.oaths.clear()

	_prepare("warrior")
	player.set("health", int(player.get("max_health")))
	Global.inventory["potion"] = 2
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_potion", false)
	_check(int(Global.inventory["potion"]) == 2 and float(player.get("potion_cooldown_timer")) == 0.0, "full health does not consume or trigger cooldown")

	_prepare("mage")
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", float(runtime.get("max_mana")))
	Global.inventory["mana_potion"] = 2
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_mana_potion")
	_check(int(Global.inventory["mana_potion"]) == 2 and float(player.get("potion_cooldown_timer")) == 0.0, "full mana does not consume blue potion")

	_prepare("warrior")
	runtime = player.get_node("SkillRuntime")
	player.set("health", 40)
	runtime.set("mana", 0.0)
	Global.inventory["potion"] = 1
	Global.inventory["mana_potion"] = 1
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_potion", false)
	player.call("_use_mana_potion")
	_check(int(Global.inventory["mana_potion"]) == 1, "shared cooldown blocks blue potion")
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_mana_potion")
	_check(int(Global.inventory["mana_potion"]) == 0, "blue potion works after cooldown ends")

	_prepare("warrior")
	Global.inventory["potion"] = 0
	Global.hotbar[0] = "potion"
	Global.hotbar_counts[0] = 1
	player.set("health", 1)
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_potion", false)
	_check(int(Global.hotbar_counts[0]) == 0 and int(player.get("health")) == 31, "backpack use falls back to legacy hotbar potion")

	_prepare("warrior")
	Global.inventory["potion"] = 0
	Global.hotbar[0] = "potion"
	Global.hotbar_counts[0] = 1
	player.set("selected_quick_slot", 0)
	player.set("health", 1)
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_potion", true)
	_check(int(Global.hotbar_counts[0]) == 0 and int(player.get("health")) == 31, "legacy _use_potion(true) remains compatible")

	Global.reset_state()
	Global.hotbar[0] = "potion"
	Global.hotbar_counts[0] = 5
	Global.add_item("potion", 2)
	_check(Global.owned_item_count("potion") == 5 and int(Global.inventory["potion"]) == 0, "legacy hotbar potions count against the shared cap")
	_check(Global.is_item_full("potion"), "legacy hotbar full state blocks further acquisitions")

	Global.reset_state()
	player.set("profession", "")
	player.set("dead", false)
	player.set("input_locked", false)
	Global.inventory["mana_potion"] = 3
	player.set("potion_cooldown_timer", 0.0)
	player.call("_use_mana_potion")
	_check(int(Global.inventory["mana_potion"]) == 3 and float(player.get("potion_cooldown_timer")) == 0.0, "unprofessed player cannot consume blue potion")

	Global.apply_save_data({"inventory": {"herb": 2}})
	_check(int(Global.inventory.get("mana_potion", -1)) == 0, "old save loads missing mana potion as zero")
	_check(InputMap.has_action("use_mana_potion"), "mana potion input action exists")
	_check(InputMap.has_action("consumable_prev"), "previous consumable input action exists")
	_check(InputMap.has_action("consumable_next"), "next consumable input action exists")
	var prev_is_ctrl_left := false
	for event in InputMap.action_get_events("consumable_prev"):
		if event is InputEventKey:
			var key := event as InputEventKey
			prev_is_ctrl_left = key.ctrl_pressed and key.physical_keycode == KEY_LEFT
	_check(prev_is_ctrl_left, "previous consumable is bound to Ctrl+Left")
	var next_is_ctrl_right := false
	for event in InputMap.action_get_events("consumable_next"):
		if event is InputEventKey:
			var key := event as InputEventKey
			next_is_ctrl_right = key.ctrl_pressed and key.physical_keycode == KEY_RIGHT
	_check(next_is_ctrl_right, "next consumable is bound to Ctrl+Right")
	var action_found := false
	for entry in Settings.ACTIONS:
		if str(entry["action"]) == "use_mana_potion":
			action_found = true
	_check(action_found, "mana potion binding is configurable")

	_prepare("warrior")
	Global.inventory["herb"] = 3
	Global.inventory["vine"] = 1
	var crafting := CRAFTING_SCENE.instantiate() as Control
	add_child(crafting)
	await get_tree().process_frame
	crafting.call("_craft", {"page": 0, "type": "potion_red", "req": {"herb": 2}})
	_check(int(Global.inventory["potion"]) == 1, "crafting turns two herbs into a health potion")
	crafting.call("_craft", {"page": 0, "type": "potion_blue", "req": {"herb": 1, "vine": 1}})
	_check(int(Global.inventory["mana_potion"]) == 1, "crafting turns herb and vine into a mana potion")
	crafting.queue_free()

	_prepare("warrior")
	Global.tutorial_weapon_skill_done = true
	Global.prologue_chest_opened = false
	var prologue_hud := PROLOGUE_HUD_SCENE.instantiate()
	add_child(prologue_hud)
	await get_tree().process_frame
	var smith: Node = BLACKSMITH_SCRIPT.new()
	smith.set("player", player)
	smith.set("hud", prologue_hud)
	smith.call("_open_chest")
	_check(int(Global.inventory["potion"]) == 2, "blacksmith supply chest grants two health potions")
	_check(int(Global.inventory["mana_potion"]) == 2, "blacksmith supply chest grants two mana potions")
	prologue_hud.queue_free()
	smith.free()

	_prepare("warrior")
	player.set("health", int(player.get("max_health")) - 20)
	Global.inventory["potion"] = 2
	Global.inventory["mana_potion"] = 3
	player.set("potion_cooldown_timer", 0.0)
	var panel := PANEL_SCENE.instantiate() as Control
	add_child(panel)
	await get_tree().process_frame
	panel.call("_refresh")
	_check(panel.anchor_left == 1.0 and panel.anchor_top == 1.0, "consumable slot is anchored to bottom-right")
	_check(panel.get_node_or_null("Icon") != null and panel.get_node_or_null("Count") != null, "consumable slot only contains icon and count")
	_check(panel.get_node_or_null("RedSlot") == null and panel.get_node_or_null("BlueSlot") == null, "old two-slot panel layout is removed")
	_check((panel.get_node("Count") as Label).text == "×2", "circular slot starts with red potion count")
	var switch_right := InputEventKey.new()
	switch_right.physical_keycode = KEY_RIGHT
	switch_right.ctrl_pressed = true
	switch_right.pressed = true
	Input.parse_input_event(switch_right)
	await get_tree().process_frame
	_check(int(panel.get("selected_index")) == 1, "next consumable switches selection")
	_check((panel.get_node("Count") as Label).text == "×3", "circular slot shows blue potion count after switching")
	switch_right.pressed = false
	Input.parse_input_event(switch_right)
	await get_tree().process_frame
	var switch_left := InputEventKey.new()
	switch_left.physical_keycode = KEY_LEFT
	switch_left.ctrl_pressed = true
	switch_left.pressed = true
	Input.parse_input_event(switch_left)
	await get_tree().process_frame
	_check(int(panel.get("selected_index")) == 0, "previous consumable switches back")
	panel.call("_refresh")
	_check((panel.get_node("Count") as Label).text == "×2", "circular slot returns to red potion")
	switch_left.pressed = false
	Input.parse_input_event(switch_left)

	if failures.is_empty():
		print("CONSUMABLE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("CONSUMABLE_SMOKE_FAIL: " + failure)
		print("CONSUMABLE_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)


func _prepare(profession: String) -> void:
	Global.oaths.clear()
	Global.reset_state()
	Global.set_profession(profession, true)
	player.call("setup_profession", profession)
	player.set("dead", false)
	player.set("input_locked", false)
	player.set("health", int(player.get("max_health")))
	player.set("potion_cooldown_timer", 0.0)
	for i in Global.HOTBAR_SIZE:
		Global.hotbar[i] = ""
		Global.hotbar_counts[i] = 0
	Global.inventory["potion"] = 0
	Global.inventory["mana_potion"] = 0


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
