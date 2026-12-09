extends Node

# 测试模式：任意游戏场景按 Tab 打开，可切换职业身份并跳转到任意区域。
# 只改变职业与位置，保留当前关卡的进度标记。

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const TOWN_SCENE := "res://scenes/maps/white_deer_town_overworld.tscn"
const PROFESSIONS := ["warrior", "ranger", "mage"]
const PROFESSION_NAMES := {"warrior": "战士", "ranger": "游侠", "mage": "法师"}
const PROFESSION_STATS := {
	"warrior": {"hp": 120, "weapon": "warrior_weapon", "current": "sword", "has_axe": false, "has_sword": true},
	"ranger": {"hp": 95, "weapon": "ranger_weapon", "current": "axe", "has_axe": true, "has_sword": false},
	"mage": {"hp": 85, "weapon": "mage_weapon", "current": "axe", "has_axe": true, "has_sword": false},
}
const MAPS := [
	{"id": "town", "label": "白鹿镇 · 公会", "scene": "res://scenes/maps/white_deer_town_overworld.tscn", "pos": Vector2(720, 320)},
	{"id": "birch", "label": "白桦林地", "scene": "res://scenes/maps/birch_woodland_overworld.tscn", "pos": Vector2(88, -80)},
	{"id": "monastery", "label": "失誓修道院", "scene": "res://scenes/maps/oathbreak_abbey_overworld.tscn", "pos": Vector2(888, 1270)},
	{"id": "coast", "label": "赤烬海岸", "scene": "res://scenes/maps/red_ash_coast_overworld.tscn", "pos": Vector2(240, 1500)},
	{"id": "village", "label": "灰杉村", "scene": "res://scenes/level/game.tscn", "pos": Vector2(168, 330)},
	{"id": "ember", "label": "烬冠岛", "scene": "res://scenes/coast/final_island.tscn", "pos": Vector2(520, 1250)},
]

var layer: CanvasLayer
var overlay: Control
var panel: Panel
var font: SystemFont
var profession_buttons := {}
var map_buttons := {}
var selected_profession := "warrior"
var reset_target := false
var is_open := false
var was_paused := false
var player_was_locked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	overlay.visible = false


func _build_ui() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	layer = CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	panel = Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -180
	panel.offset_right = 180
	panel.offset_top = -150
	panel.offset_bottom = 150
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.043, 0.032, 0.98), Color(0.72, 0.55, 0.28), 3))
	overlay.add_child(panel)

	var title := _label("测试模式", 13, Color(1.0, 0.84, 0.5))
	title.position = Vector2(0, 7)
	title.size = Vector2(360, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var sub := _label("选择职业身份与目的地，随时跳转", 6, Color(0.78, 0.72, 0.6))
	sub.position = Vector2(0, 25)
	sub.size = Vector2(360, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(sub)
	var note := _label("保留进度；可重置目标关卡；角色测试满配", 5, Color(0.6, 0.56, 0.48))
	note.position = Vector2(0, 37)
	note.size = Vector2(360, 10)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(note)

	var prof_label := _label("职业身份", 6, Color(0.82, 0.76, 0.64))
	prof_label.position = Vector2(14, 54)
	prof_label.size = Vector2(80, 12)
	panel.add_child(prof_label)
	for i in PROFESSIONS.size():
		var id: String = PROFESSIONS[i]
		var button := _button(PROFESSION_NAMES[id], 7)
		button.position = Vector2(14 + i * 112, 68)
		button.size = Vector2(104, 22)
		button.pressed.connect(_select_profession.bind(id))
		panel.add_child(button)
		profession_buttons[id] = button

	var map_label := _label("跳转到", 6, Color(0.82, 0.76, 0.64))
	map_label.position = Vector2(14, 96)
	map_label.size = Vector2(80, 12)
	panel.add_child(map_label)
	var map_y := 110
	for i in MAPS.size():
		var data: Dictionary = MAPS[i]
		var column := i % 2
		var row := i / 2
		var button := _button(str(data["label"]), 7)
		button.position = Vector2(14 + column * 172, map_y + row * 24)
		button.size = Vector2(160, 20)
		button.pressed.connect(_jump_to.bind(str(data["id"])))
		panel.add_child(button)
		map_buttons[str(data["id"])] = button

	var preset := _button("三关通关 · 尚未领取雷达（从主岛开始）", 6)
	preset.position = Vector2(14, 184)
	preset.size = Vector2(332, 20)
	preset.pressed.connect(_jump_three_guardians)
	panel.add_child(preset)
	var reset_button := _button("重置目标：关", 7)
	reset_button.position = Vector2(14, 212)
	reset_button.size = Vector2(160, 20)
	reset_button.pressed.connect(_toggle_reset)
	panel.add_child(reset_button)
	var close := _button("关闭", 7)
	close.position = Vector2(186, 212)
	close.size = Vector2(160, 20)
	close.pressed.connect(close_menu)
	panel.add_child(close)
	var hint := _label("Tab / Esc 关闭", 5, Color(0.6, 0.56, 0.48))
	hint.position = Vector2(0, 250)
	hint.size = Vector2(360, 10)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(hint)


func _style(bg: Color, border: Color, radius: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color(0.94, 0.9, 0.8))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.5))
	button.add_theme_color_override("font_focus_color", Color(1.0, 0.86, 0.5))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.8, 0.4))
	button.add_theme_stylebox_override("normal", _style(Color(0.09, 0.07, 0.045, 0.98), Color(0.55, 0.42, 0.23)))
	button.add_theme_stylebox_override("hover", _style(Color(0.18, 0.12, 0.055, 1.0), Color(1.0, 0.72, 0.28)))
	button.add_theme_stylebox_override("pressed", _style(Color(0.26, 0.16, 0.06, 1.0), Color(1.0, 0.8, 0.34)))
	var focus_style := _style(Color(0, 0, 0, 0), Color(1.0, 0.8, 0.4), 3)
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
	return button


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.physical_keycode == KEY_TAB or key.keycode == KEY_TAB:
			if is_open:
				close_menu()
			elif _can_open():
				open_menu()
			get_viewport().set_input_as_handled()
			return
		if is_open and (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE):
			close_menu()
			get_viewport().set_input_as_handled()


func _can_open() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	return scene.scene_file_path != MAIN_MENU


func _current_profession() -> String:
	var value := str(Global.profession)
	if value.is_empty():
		var player := get_tree().get_first_node_in_group("Player")
		if player != null:
			value = str(player.get("profession"))
	if value in PROFESSIONS:
		return value
	return "warrior"


func open_menu() -> void:
	if is_open:
		return
	is_open = true
	was_paused = get_tree().paused
	selected_profession = _current_profession()
	_refresh_profession_buttons()
	overlay.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	var player := get_tree().get_first_node_in_group("Player")
	player_was_locked = bool(player.get("input_locked")) if player != null else false
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", true)
	_set_hud_modal(true)
	if map_buttons.has("town"):
		map_buttons["town"].grab_focus()


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	overlay.visible = false
	get_tree().paused = was_paused
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", player_was_locked)
	_set_hud_modal(false)


func _set_hud_modal(modal: bool) -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null:
		return
	if hud.get("test_menu_open") != null:
		hud.set("test_menu_open", modal)


func _select_profession(id: String) -> void:
	if not id in PROFESSIONS:
		return
	selected_profession = id
	_refresh_profession_buttons()


func _toggle_reset() -> void:
	reset_target = not reset_target
	for child in panel.get_children():
		if child is Button and str(child.text).begins_with("重置目标"):
			child.text = "重置目标：%s" % ("开" if reset_target else "关")
			break


func _refresh_profession_buttons() -> void:
	for id in profession_buttons:
		var button: Button = profession_buttons[id]
		button.text = ("● " if id == selected_profession else "") + str(PROFESSION_NAMES[id])


func _jump_to(map_id: String) -> void:
	var entry: Dictionary = {}
	for data in MAPS:
		if str(data["id"]) == map_id:
			entry = data
			break
	if entry.is_empty():
		return
	close_menu()
	get_tree().paused = false
	_prepare_state(selected_profession, Vector2(entry["pos"]), map_id)
	get_tree().change_scene_to_file(str(entry["scene"]))


func _reset_level(map_id: String) -> void:
	match map_id:
		"village":
			Global.village_attack_started = false
			Global.wave1_cleared = false
			Global.wave2_cleared = false
			Global.east_gate_cleared = false
		"birch":
			Global.bridge_repaired = false
			Global.bridge_repair_stage = 0
			Global.bridge_tracking_done = false
			Global.bridge_crate_west = false
			Global.bridge_crate_east = false
			Global.boss_defeated = false
			Global.first_stele_lit = false
		"monastery":
			Global.roland_defeated = false
			Global.second_stele_lit = false
			Global.monastery_chest_opened = false
			Global.monastery_chapel_open = false
			Global.monastery_right_seal = false
			Global.monastery_bell_solved = false
			Global.monastery_candles_lit = 0
		"coast":
			Global.ska_defeated = false
			Global.third_stele_lit = false
			Global.coast_lens_found = false
			Global.coast_falcon_defeated = false
			Global.coast_tide_guardian_defeated = false
			Global.coast_tide_key = false
			Global.coast_lighthouse_guards_defeated = false
			Global.coast_lighthouse_lit = false
			Global.coast_mirror_cliff_guard = false
			Global.coast_mirror_cave_guard = false
			Global.coast_mirror_wreck_guard = false
			Global.coast_mirror_cliff = false
			Global.coast_mirror_cave = false
			Global.coast_mirror_wreck = false
			Global.coast_beam_aligned = false
			Global.coast_chest_opened = false
			Global.coast_vault_opened = false
		"ember":
			Global.valos_defeated = false
			Global.valos_phase = 0
			Global.all_main_completed = false


func _jump_three_guardians() -> void:
	close_menu()
	get_tree().paused = false
	_prepare_state(selected_profession, Vector2(720, 320), "town")
	Global.boss_defeated = true
	Global.first_stele_lit = true
	Global.roland_defeated = true
	Global.second_stele_lit = true
	Global.ska_defeated = true
	Global.third_stele_lit = true
	Global.final_route_unlocked = false
	Global.valos_defeated = false
	Global.all_main_completed = false
	Global.inventory["radar"] = 0
	for i in Global.HOTBAR_SIZE:
		if str(Global.hotbar[i]) == "radar":
			Global.hotbar[i] = ""
			Global.hotbar_counts[i] = 0
	QuestSystem.chapter_states["chapter_1"] = "completed"
	QuestSystem.chapter_states["chapter_2"] = "active"
	QuestSystem.chapter_states["chapter_3"] = "locked"
	QuestSystem.quest_states["C2-MQ01"] = "completed"
	QuestSystem.quest_states["C2-B01"] = "completed"
	QuestSystem.quest_states["C2-B02"] = "completed"
	QuestSystem.quest_states["C2-B03"] = "completed"
	QuestSystem.chapter2_reported = false
	QuestSystem.visited_areas["red_ash_dock"] = false
	QuestSystem.visited_areas["white_deer_dock"] = false
	QuestSystem.sync_from_flags()
	SaveGame.pending_player_data["position"] = [720.0, 320.0]
	Global.prologue_scene_spawn = ""
	Global.prologue_travel = false
	get_tree().change_scene_to_file(TOWN_SCENE)


func _prepare_state(profession: String, spawn: Vector2, map_id: String) -> void:
	if not profession in PROFESSIONS:
		profession = "warrior"
	if reset_target:
		_reset_level(map_id)
	Global.prologue_started = true
	Global.prologue_completed = true
	Global.prologue_intro_seen = true
	Global.white_deer_intro_seen = true
	Global.birch_intro_seen = true
	Global.sea_route_intro_seen = true
	Global.coast_intro_seen = true
	Global.sacred_valley_intro_seen = true
	Global.gareth_talked = true
	Global.tutorial_attack_done = true
	Global.tutorial_skill_done = true
	Global.tutorial_weapon_skill_done = true
	Global.profession_skill_unlocked = true
	Global.prologue_chest_opened = true
	Global.guild_registered = true
	Global.village_attack_started = true
	Global.wave1_cleared = true
	Global.wave2_cleared = true
	Global.east_gate_cleared = true
	Global.profession = profession
	Global.profession_reselects = 0
	QuestSystem.sync_from_flags()

	var stats: Dictionary = PROFESSION_STATS[profession]
	var weapon := str(stats["weapon"])
	Global.add_item(weapon, 1)
	Global.move_item_to_hotbar(0, {"kind": "inventory_item", "item_id": weapon})
	Global.add_item("recruit_armor", 1)
	Global.move_item_to_equipment("chest", {"kind": "inventory_item", "item_id": "recruit_armor"})
	Global.add_item("herb", 5)
	Global.add_item("potion", 5)
	Global.add_item("silver_oath_sigil", 1)
	Global.add_item("gland", 20)
	Global.add_item("shell", 20)
	Global.add_item("slime", 20)
	Global.add_item("vine", 20)
	Global.ensure_hotbar_defaults()

	SaveGame.pending_player_data = {
		"position": [spawn.x, spawn.y],
		"health": int(stats["hp"]),
		"max_health": int(stats["hp"]),
		"has_axe": bool(stats["has_axe"]),
		"has_sword": bool(stats["has_sword"]),
		"current_weapon": str(stats["current"]),
		"attack_upgrades": 8,
		"defense": 9,
		"defense_upgrades": 0,
		"armor_tier": 2,
		"has_camp_key": true,
		"camp_key_granted": true,
		"profession": profession,
		"base_armor_equipped": true,
		"selected_quick_slot": 0,
	}
	Global.prologue_scene_spawn = ""
	Global.prologue_travel = false
	Global.town_return_pending = false
