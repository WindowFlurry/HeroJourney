extends Panel

const ICON_HERB: Texture2D = preload("res://graphics/items/herb.png")
const ICON_RED: Texture2D = preload("res://graphics/items/potion_red.png")
const ICON_BLUE: Texture2D = preload("res://graphics/items/potion_blue.png")
const ICON_FIST: Texture2D = preload("res://graphics/ui/weapon_fist.png")
const ICON_AXE: Texture2D = preload("res://graphics/ui/weapon_axe.png")
const ICON_SWORD: Texture2D = preload("res://graphics/ui/weapon_sword.png")
const ICON_BOW: Texture2D = preload("res://graphics/ui/weapon_bow.png")
const ICON_STAFF: Texture2D = preload("res://graphics/ui/weapon_staff.png")

const SLOT_COUNT := 3
const RING := preload("res://scenes/visual/assets/hud/item_ring.png")
const FieldSkin := preload("res://scenes/ui/field_skin.gd")
var _timer: Label

var player
var _refresh_clock := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_timer = FieldSkin.label($Icon, Rect2(-7, 6, 40, 16), 9)
	_timer.add_theme_constant_override("outline_size", 3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_refresh()


func _process(delta: float) -> void:
	_refresh_clock -= delta
	if _refresh_clock <= 0.0:
		_refresh_clock = 0.05
		_refresh()
	if _should_draw_ring():
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _modal_open() or get_tree().paused:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player == null:
		return
	if event.is_action_pressed("slot_prev"):
		player.call("cycle_slot", -1)
		_refresh()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("slot_next"):
		player.call("cycle_slot", 1)
		_refresh()
		queue_redraw()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player == null:
		visible = false
		return
	var modal := _modal_open()
	visible = not modal
	if modal:
		return

	var selected_slot := clampi(int(player.get("selected_slot")), 0, SLOT_COUNT - 1)
	var icon := get_node("Icon") as TextureRect
	var count_label := get_node("Count") as Label
	var dead := bool(player.get("dead")) or bool(player.get("input_locked"))
	var has_profession := not str(player.get("profession")).is_empty()
	var highlighted := not dead

	count_label.visible = selected_slot != 0
	icon.position.y = 12 if selected_slot == 0 else 8
	var cooldown := _selected_cooldown()
	_timer.visible = cooldown > 0 and (player.slot_hold_elapsed <= 0 or player.slot_hold_consumed)
	icon.self_modulate = Color("838383") if _timer.visible else Color.WHITE
	if _timer.visible:
		_timer.text = "%.1f" % maxf(0.1, cooldown)
	if selected_slot == 0:
		icon.texture = _weapon_icon(player)
		count_label.text = ""
	elif selected_slot == 1:
		var item_id := "potion" if has_profession else "herb"
		icon.texture = ICON_RED if has_profession else ICON_HERB
		var count := Global.owned_item_count(item_id)
		count_label.text = "×%d" % count
		highlighted = not dead and count > 0
	else:
		icon.texture = ICON_BLUE
		var mana_count := Global.owned_item_count("mana_potion")
		count_label.text = "×%d" % mana_count
		highlighted = not dead and mana_count > 0

	modulate = Color.WHITE if highlighted else Color(0.55, 0.55, 0.55, 0.76)
	queue_redraw()


func _weapon_icon(player_node: Node) -> Texture2D:
	if str(player_node.get("profession")).is_empty():
		match str(player_node.get("current_weapon")):
			"axe":
				return ICON_AXE
			"sword":
				return ICON_SWORD
			_:
				return ICON_FIST
	if player_node.has_method("get_equipped_weapon_item"):
		var weapon_id := str(player_node.call("get_equipped_weapon_item"))
		if weapon_id in ["ranger_weapon", "windstring_bow"] or weapon_id.contains("bow"):
			return ICON_BOW
		if weapon_id in ["mage_weapon", "ember_arch_staff"] or weapon_id.contains("staff"):
			return ICON_STAFF
		if weapon_id in ["warrior_weapon", "oathforged_sword"] or weapon_id.contains("sword"):
			return ICON_SWORD
	match str(player_node.get("profession")):
		"ranger":
			return ICON_BOW
		"mage":
			return ICON_STAFF
		_:
			return ICON_SWORD


func _selected_cooldown() -> float:
	if player == null or not is_instance_valid(player):
		return 0.0
	match int(player.get("selected_slot")):
		1:
			if str(player.get("profession")).is_empty():
				return 0.0
			return float(player.get("potion_cooldown_timer"))
		2:
			return float(player.get("mana_potion_cooldown_timer"))
	return 0.0


func _selected_cooldown_time() -> float:
	if player == null or not is_instance_valid(player):
		return 0.01
	if int(player.get("selected_slot")) == 2:
		return maxf(float(player.get("mana_potion_cooldown_time")), 0.01)
	return maxf(float(player.get("potion_cooldown_time")), 0.01)


func _should_draw_ring() -> bool:
	if not visible or player == null or not is_instance_valid(player):
		return false
	if int(player.get("selected_slot")) not in [1, 2]:
		return false
	if float(player.get("slot_hold_elapsed")) > 0.0 and not bool(player.get("slot_hold_consumed")):
		return true
	return _selected_cooldown() > 0.0


func _draw() -> void:
	draw_texture(RING, Vector2.ZERO)
	if not _should_draw_ring():
		return
	var center := Vector2(30, 25)
	var radius := 20.0
	var hold_elapsed := float(player.get("slot_hold_elapsed"))
	if hold_elapsed > 0.0 and not bool(player.get("slot_hold_consumed")):
		var hold_total := maxf(float(player.call("get_consumable_hold_time")), 0.01)
		var hold_progress := clampf(hold_elapsed / hold_total, 0.0, 1.0)
		draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * hold_progress, 24, Color(0.98, 0.82, 0.42, 0.95), 2.0)
		return
	var cooldown := _selected_cooldown()
	if cooldown > 0.0:
		var cooldown_progress := clampf(cooldown / _selected_cooldown_time(), 0.0, 1.0)
		draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * cooldown_progress, 32, Color("96dcec"), 2.0)


func _modal_open() -> bool:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null:
		return false
	for property_name in ["dialog_active", "select_active", "character_open", "diary_open", "crafting_open", "death_open"]:
		if hud.get(property_name) == true:
			return true
	return false
