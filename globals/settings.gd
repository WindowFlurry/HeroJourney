extends Node

signal bindings_changed

# 设置：音量、全屏、按键绑定。所有按键修改都会直接写入 InputMap 并持久化。

const PATH := "user://settings.cfg"
# 背景音乐总线在 MUSIC_DB 基准增益上再叠加用户设置的音乐音量，100% 时保持原混音不变。
const MUSIC_BASE_DB := -10.0

const ACTIONS := [
	{"action": "left", "label": "移动左"},
	{"action": "right", "label": "移动右"},
	{"action": "up", "label": "移动上"},
	{"action": "down", "label": "移动下"},
	{"action": "action", "label": "普通攻击 / 使用物品"},
	{"action": "run", "label": "疾跑"},
	{"action": "skill_1", "label": "职业技能 1"},
	{"action": "skill_2", "label": "职业技能 2"},
	{"action": "skill_3", "label": "职业技能 3"},
	{"action": "skill_4", "label": "职业技能 4"},
	{"action": "weapon_skill", "label": "武器特技"},
	{"action": "interact", "label": "交互 / 拾取"},
	{"action": "character_menu", "label": "技能配置"},
	{"action": "slot_prev", "label": "切换上一物品"},
	{"action": "slot_next", "label": "切换下一物品"},
	{"action": "quest_log", "label": "任务日志"},
	{"action": "skill_exchange", "label": "技能兑换"},
	{"action": "weapon_1", "label": "武器 1"},
	{"action": "weapon_2", "label": "武器 2"},
	{"action": "weapon_3", "label": "武器 3"},
	{"action": "weapon_4", "label": "武器 4"},
	{"action": "world_map", "label": "地图"},
	{"action": "pause", "label": "暂停"},
]

var master_volume := 1.0
var sfx_volume := 1.0
var music_volume := 1.0
var fullscreen := false

var _config := ConfigFile.new()


func _ready() -> void:
	_ensure_sfx_bus()
	_ensure_default_actions()
	_load_settings()


func _ensure_sfx_bus() -> void:
	if AudioServer.get_bus_index("SFX") != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, "SFX")
	AudioServer.set_bus_send(idx, "Master")


func _ensure_default_actions() -> void:
	_ensure_empty_action("dash")
	_ensure_key_action("pause", KEY_ESCAPE)
	_ensure_key_action("skill_1", KEY_Z)
	_ensure_key_action("skill_2", KEY_X)
	_ensure_key_action("skill_3", KEY_C)
	_ensure_key_action("skill_4", KEY_V)
	_ensure_key_action("character_menu", KEY_E)
	_ensure_key_action("quest_log", KEY_J)
	_ensure_key_action("skill_exchange", KEY_K)
	_ensure_key_action("world_map", KEY_M)
	_ensure_key_action("slot_prev", KEY_LEFT)
	_ensure_key_action("slot_next", KEY_RIGHT)
	_ensure_mouse_action("weapon_skill", MOUSE_BUTTON_RIGHT)


func _ensure_empty_action(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


func _ensure_key_action(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if not InputMap.action_get_events(action).is_empty():
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _ensure_mouse_action(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if not InputMap.action_get_events(action).is_empty():
		return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _load_settings() -> void:
	var err := _config.load(PATH)
	if err != OK:
		_apply_volumes()
		return
	master_volume = clampf(float(_config.get_value("audio", "master", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(_config.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(_config.get_value("audio", "music", 1.0)), 0.0, 1.0)
	fullscreen = bool(_config.get_value("video", "fullscreen", false))
	if fullscreen and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_apply_volumes()
	for entry in ACTIONS:
		var action := str(entry["action"])
		if not _config.has_section_key("bindings", action):
			continue
		var saved = _config.get_value("bindings", action, null)
		if saved is Dictionary:
			var ev := _deserialize_event(saved)
			if ev != null:
				InputMap.action_erase_events(action)
				InputMap.action_add_event(action, ev)


func _save_settings() -> void:
	_config.set_value("audio", "master", master_volume)
	_config.set_value("audio", "sfx", sfx_volume)
	_config.set_value("audio", "music", music_volume)
	_config.set_value("video", "fullscreen", fullscreen)
	for entry in ACTIONS:
		var action := str(entry["action"])
		var events := InputMap.action_get_events(action)
		if events.is_empty():
			continue
		var data := _serialize_event(events[0])
		if not data.is_empty():
			_config.set_value("bindings", action, data)
	_config.save(PATH)


func _apply_volumes() -> void:
	_apply_bus_volume("Master", master_volume)
	_apply_bus_volume("SFX", sfx_volume)
	_apply_bus_volume("Music", music_volume, MUSIC_BASE_DB)


func apply_audio_volumes() -> void:
	_apply_volumes()


func _apply_bus_volume(bus_name: String, linear: float, base_db: float = 0.0) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, base_db + linear_to_db(maxf(linear, 0.001)))


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_save_settings()


func label_for(action: String) -> String:
	for entry in ACTIONS:
		if str(entry["action"]) == action:
			return str(entry["label"])
	return action


func binding_text(action: String) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "未设置"
	var ev: InputEvent = events[0]
	if ev is InputEventKey:
		var key := ev as InputEventKey
		var code: int = key.keycode if key.keycode != 0 else key.physical_keycode
		var prefix := ""
		if key.ctrl_pressed:
			prefix += "Ctrl+"
		if key.alt_pressed:
			prefix += "Alt+"
		if key.shift_pressed:
			prefix += "Shift+"
		if key.meta_pressed:
			prefix += "Meta+"
		return prefix + OS.get_keycode_string(code)
	if ev is InputEventMouseButton:
		match (ev as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return "鼠标左键"
			MOUSE_BUTTON_RIGHT:
				return "鼠标右键"
			MOUSE_BUTTON_MIDDLE:
				return "鼠标中键"
			MOUSE_BUTTON_XBUTTON1:
				return "鼠标侧键1"
			MOUSE_BUTTON_XBUTTON2:
				return "鼠标侧键2"
	return "未设置"


func find_conflict(action: String, event: InputEvent) -> String:
	for entry in ACTIONS:
		var other := str(entry["action"])
		if other == action:
			continue
		for ev in InputMap.action_get_events(other):
			if _same_event(ev, event):
				return other
	return ""


func remove_event(action: String, event: InputEvent) -> void:
	InputMap.action_erase_event(action, event)
	_save_settings()
	bindings_changed.emit()


func rebind(action: String, event: InputEvent) -> void:
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	_save_settings()
	bindings_changed.emit()


func _same_event(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var left := a as InputEventKey
		var right := b as InputEventKey
		var ak: int = left.physical_keycode if left.physical_keycode != 0 else left.keycode
		var bk: int = right.physical_keycode if right.physical_keycode != 0 else right.keycode
		return ak == bk and left.ctrl_pressed == right.ctrl_pressed and left.alt_pressed == right.alt_pressed and left.shift_pressed == right.shift_pressed and left.meta_pressed == right.meta_pressed
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	return false


func _serialize_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key := event as InputEventKey
		return {
			"type": "key",
			"keycode": key.keycode,
			"physical": key.physical_keycode,
			"unicode": key.unicode,
			"ctrl": key.ctrl_pressed,
			"alt": key.alt_pressed,
			"shift": key.shift_pressed,
			"meta": key.meta_pressed,
		}
	if event is InputEventMouseButton:
		return {"type": "mouse", "button": (event as InputEventMouseButton).button_index}
	return {}


func _deserialize_event(data: Dictionary) -> InputEvent:
	match str(data.get("type", "")):
		"key":
			var key := InputEventKey.new()
			key.keycode = int(data.get("keycode", 0)) as Key
			key.physical_keycode = int(data.get("physical", 0)) as Key
			key.unicode = int(data.get("unicode", 0))
			key.ctrl_pressed = bool(data.get("ctrl", false))
			key.alt_pressed = bool(data.get("alt", false))
			key.shift_pressed = bool(data.get("shift", false))
			key.meta_pressed = bool(data.get("meta", false))
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(data.get("button", 1)) as MouseButton
			return mouse
	return null
