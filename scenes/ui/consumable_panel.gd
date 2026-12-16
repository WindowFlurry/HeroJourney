extends Panel

const ICON_RED: Texture2D = preload("res://graphics/items/potion_red.png")
const ICON_BLUE: Texture2D = preload("res://graphics/items/potion_blue.png")
const ICON_HERB: Texture2D = preload("res://graphics/items/herb.png")
const CONSUMABLE_COUNT := 2

var player
var selected_index := 0
var _refresh_clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_refresh()


func _process(delta: float) -> void:
	_refresh_clock -= delta
	if _refresh_clock > 0.0:
		return
	_refresh_clock = 0.05
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _modal_open() or get_tree().paused:
		return
	if event.is_action_pressed("consumable_prev"):
		_cycle_consumable(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("consumable_next"):
		_cycle_consumable(1)
		get_viewport().set_input_as_handled()


func _cycle_consumable(step: int) -> void:
	selected_index = posmod(selected_index + step, CONSUMABLE_COUNT)
	_refresh()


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

	var has_profession := not str(player.get("profession")).is_empty()
	var item_id := "mana_potion"
	var texture: Texture2D = ICON_BLUE
	if selected_index == 0:
		item_id = "potion" if has_profession else "herb"
		texture = ICON_RED if has_profession else ICON_HERB
	var count := Global.owned_item_count(item_id)
	var icon := get_node("Icon") as TextureRect
	var count_label := get_node("Count") as Label
	icon.texture = texture
	count_label.text = "×%d" % count

	var dead := bool(player.get("dead")) or bool(player.get("input_locked"))
	var cooldown := float(player.get("potion_cooldown_timer"))
	var usable := false
	if selected_index == 0:
		var health_full := int(player.get("health")) >= int(player.get("max_health"))
		usable = count > 0 and not dead and not health_full and (not has_profession or cooldown <= 0.0)
	else:
		var runtime = player.get_node_or_null("SkillRuntime")
		var mana_full := true
		if runtime != null:
			mana_full = float(runtime.get("mana")) >= float(runtime.get("max_mana")) - 0.01
		usable = has_profession and count > 0 and not dead and not mana_full and cooldown <= 0.0
	modulate = Color.WHITE if usable else Color(0.55, 0.55, 0.55, 0.76)


func _modal_open() -> bool:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null:
		return false
	for property_name in ["dialog_active", "select_active", "character_open", "diary_open", "crafting_open", "death_open"]:
		if hud.get(property_name) == true:
			return true
	return false
