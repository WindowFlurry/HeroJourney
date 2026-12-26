extends Control

const Growth := preload("res://scenes/ui/growth_skin.gd")

signal closed

const WEAPON_ICONS := {
	"warrior": preload("res://graphics/ui/weapon_sword.png"),
	"ranger": preload("res://graphics/ui/weapon_bow.png"),
	"mage": preload("res://graphics/ui/weapon_staff.png"),
}
const SLOT_COUNT := 3

var player
var status_label: Label
var result_label: Label
var detail_title: Label
var detail_type: Label
var detail_body: Label
var action_button: Button
var weapon_buttons: Dictionary = {}
var weapon_button_order: Array[String] = []
var selected_item_id := ""
var _slot_buttons: Array[Button] = []
var _visible_items: Array[String] = []
var _was_paused := false
var _player_was_locked := false
var _result_text := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	if not WeaponForge.state_changed.is_connected(_on_forge_state_changed):
		WeaponForge.state_changed.connect(_on_forge_state_changed)
	if not Global.inventory_changed.is_connected(_on_inventory_changed):
		Global.inventory_changed.connect(_on_inventory_changed)


func open(player_node: Node) -> void:
	player = player_node
	_was_paused = get_tree().paused
	_player_was_locked = bool(player.get("input_locked")) if player != null else false
	WeaponForge.sync_rank_from_guardians()
	_result_text = ""
	visible = true
	var current_profession := WeaponForge.current_profession()
	selected_item_id = WeaponForge.profession_item(current_profession)
	if selected_item_id.is_empty():
		selected_item_id = WeaponForge.WEAPON_ORDER[0]
	_refresh()
	if player != null:
		player.call("set_input_locked", true)
	get_tree().paused = true
	if weapon_buttons.has(selected_item_id):
		var button: Button = weapon_buttons[selected_item_id]
		button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = _was_paused
	if player != null and is_instance_valid(player):
		player.call("set_input_locked", _player_was_locked)
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var frame := Growth.frame(self)
	Growth.label(frame, "誓火锻魂", Rect2(16, 6, 120, 19), 11, Growth.TITLE)
	status_label = Growth.label(frame, "", Rect2(140, 7, 206, 17), 7, Growth.DIM)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Growth.close_button(frame, close)
	Growth.line(frame, 161, 43, 1, 156)
	for i in SLOT_COUNT:
		var button := Growth.button(frame, "", Rect2(16, 45 + i * 48, 134, 40), _select_slot.bind(i))
		button.name = "WeaponSlot%d" % i
		Growth.icon(button, null, Rect2(6, 7, 26, 26)).name = "Icon"
		Growth.label(button, "", Rect2(38, 4, 94, 16), 8).name = "WeaponName"
		Growth.label(button, "", Rect2(38, 20, 94, 14), 6, Growth.DIM).name = "Status"
		_slot_buttons.append(button)
	detail_title = Growth.label(frame, "", Rect2(178, 45, 192, 18), 10, Growth.TITLE)
	detail_type = Growth.label(frame, "", Rect2(178, 65, 192, 16), 6, Growth.MINT)
	detail_type.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Growth.line(frame, 178, 87, 192)
	detail_body = Growth.label(frame, "", Rect2(178, 94, 192, 75), 7)
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_body.add_theme_constant_override("line_spacing", 2)
	action_button = Growth.button(frame, "", Rect2(284, 177, 86, 20), claim_selected)
	result_label = Growth.label(frame, "", Rect2(16, 199, 354, 17), 6, Growth.TITLE)
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _refresh() -> void:
	if player == null:
		return
	var current_profession := WeaponForge.current_profession()
	var current_item := WeaponForge.profession_item(current_profession)
	status_label.text = "誓火锻魂 %s · 当前职业：%s" % [
		WeaponForge.rank_text(),
		WeaponForge.profession_name(current_profession),
	]
	_visible_items.clear()
	weapon_buttons.clear()
	weapon_button_order.clear()
	if not current_item.is_empty():
		_visible_items.append(current_item)
	for item_id in WeaponForge.WEAPON_ORDER:
		if item_id != current_item:
			_visible_items.append(item_id)
	for i in SLOT_COUNT:
		var button := _slot_buttons[i]
		if i >= _visible_items.size():
			button.visible = false
			continue
		var item_id := _visible_items[i]
		var info := WeaponForge.get_weapon_info(item_id)
		var item_profession := str(info.get("profession", ""))
		button.visible = true
		button.get_node("Icon").texture = WEAPON_ICONS.get(item_profession)
		button.get_node("WeaponName").text = str(info.get("name", item_id))
		var status := button.get_node("Status") as Label
		status.text = "%s · %s" % [WeaponForge.profession_name(item_profession), _row_status(item_id, current_item)]
		status.add_theme_color_override("font_color", Growth.MINT if item_id == current_item else Growth.DIM)
		Growth.row(button, item_id == selected_item_id)
		weapon_buttons[item_id] = button
		weapon_button_order.append(item_id)
	result_label.text = _result_text
	_show_detail(selected_item_id)


func _row_status(item_id: String, current_item: String) -> String:
	var tier := WeaponForge.get_tier(item_id)
	if item_id == current_item:
		if WeaponForge.can_claim(item_id):
			return ("可领取 %s" if tier <= 0 else "可升级 %s") % WeaponForge.roman_tier(WeaponForge.oath_forge_rank)
		if tier > 0:
			return "已拥有 %s" % WeaponForge.roman_tier(tier)
		return "未解锁"
	if tier > 0:
		return "已拥有 %s" % WeaponForge.roman_tier(tier)
	return "未领取"


func _select_slot(index: int) -> void:
	if index < 0 or index >= _visible_items.size():
		return
	selected_item_id = _visible_items[index]
	_result_text = ""
	_refresh()


func _show_detail(item_id: String) -> void:
	if item_id.is_empty():
		return
	var info := WeaponForge.get_weapon_info(item_id)
	var profession := str(info.get("profession", ""))
	var tier := WeaponForge.get_tier(item_id)
	var rank_value := WeaponForge.oath_forge_rank
	var special := SkillCatalog.weapon_special_hint(SkillCatalog.weapon_skill_for(item_id))
	var stage_text := WeaponForge.roman_tier(tier) if tier > 0 else "初始"
	detail_title.text = "%s · %s" % [str(info.get("name", item_id)), WeaponForge.profession_name(profession)]
	detail_type.text = "阶段 %s / III · 武器特技：%s" % [stage_text, special]
	var lines: Array[String] = []
	if tier > 0:
		lines.append("当前：%s" % WeaponForge.tier_description(item_id, tier))
	else:
		lines.append("尚未领取高阶武器。")
	if rank_value > tier:
		if tier == 0:
			lines.append("可领取阶段 %s：%s" % [WeaponForge.roman_tier(rank_value), WeaponForge.tier_description(item_id, rank_value)])
		else:
			lines.append("可升级至阶段 %s：%s" % [WeaponForge.roman_tier(rank_value), WeaponForge.tier_description(item_id, rank_value)])
		if rank_value > tier + 1:
			lines.append("领取后直接生效至当前锻魂等级。")
	elif tier >= WeaponForge.MAX_TIER:
		lines.append("已达到当前锻魂上限。")
	elif rank_value <= 0:
		lines.append("完成任意守护者并点燃其誓火后解锁。")
	else:
		lines.append("下一阶段：完成更多守护者解锁。")
	detail_body.text = "\n".join(lines)
	_update_action_button(item_id, profession, tier, rank_value)


func _update_action_button(item_id: String, profession: String, tier: int, rank_value: int) -> void:
	var current_profession := WeaponForge.current_profession()
	var is_current := profession == current_profession
	action_button.disabled = true
	if not is_current:
		action_button.text = "转职后领取" if WeaponForge.can_claim(item_id) else ("已拥有" if tier > 0 else "不可领取")
		return
	if WeaponForge.can_claim(item_id):
		action_button.disabled = false
		action_button.text = ("领取 %s" if tier <= 0 else "升级 %s") % WeaponForge.roman_tier(rank_value)
	elif tier >= WeaponForge.MAX_TIER:
		action_button.text = "已达上限"
	elif tier > 0:
		action_button.text = "已拥有"
	else:
		action_button.text = "未解锁"


func claim_selected() -> bool:
	if selected_item_id.is_empty():
		return false
	var info := WeaponForge.get_weapon_info(selected_item_id)
	var current_profession := WeaponForge.current_profession()
	if str(info.get("profession", "")) != current_profession:
		_result_text = "转职为%s后才能领取该武器。" % WeaponForge.profession_name(str(info.get("profession", "")))
		result_label.text = _result_text
		return false
	var result := WeaponForge.claim_weapon(selected_item_id)
	if not bool(result.get("ok", false)):
		_result_text = str(result.get("reason", "无法领取"))
		result_label.text = _result_text
		return false
	var equipped := bool(result.get("equipped", false))
	_result_text = "获得 %s %s · %s · %s" % [
		str(result.get("name", selected_item_id)),
		WeaponForge.roman_tier(int(result.get("tier", 0))),
		str(info.get("skill_name", "")),
		"已自动装备" if equipped else "已存入武器库",
	]
	SaveGame.save_game("白鹿镇铁匠铺")
	Sfx.play("craft", 1.0, 2.0)
	_refresh()
	result_label.text = _result_text
	return true


func _on_forge_state_changed() -> void:
	if visible:
		_refresh()


func _on_inventory_changed() -> void:
	if visible:
		_refresh()
