extends Control

signal slot_selected(slot: int)
signal closed

const SLOT_KEYS := ["Slot1", "Slot2", "Slot3"]

var _mode := "load"
var _slot_buttons: Array[Button] = []
var _slot_titles: Array[Label] = []
var _slot_infos: Array[Label] = []

@onready var _title: Label = $Box/TitleBar/Title
@onready var _paper: Panel = $Box/Paper
@onready var _back: Button = $Box/BtnBack


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	for index in SLOT_KEYS.size():
		var button := _paper.get_node(str(SLOT_KEYS[index])) as Button
		_slot_buttons.append(button)
		_slot_titles.append(button.get_node("Title") as Label)
		_slot_infos.append(button.get_node("Info") as Label)
		button.pressed.connect(_on_slot_pressed.bind(index + 1))
	_back.pressed.connect(close)


func get_mode() -> String:
	return _mode


func open(mode: String) -> void:
	_mode = mode if mode in ["load", "new", "save"] else "load"
	_refresh()
	visible = true
	_focus_first_available()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func dismiss() -> void:
	visible = false


func _focus_first_available() -> void:
	if _mode == "save":
		var current_index := SaveGame.active_slot - 1
		if current_index >= 0 and current_index < _slot_buttons.size() and not _slot_buttons[current_index].disabled:
			_slot_buttons[current_index].grab_focus()
			return
	for button in _slot_buttons:
		if not button.disabled:
			button.grab_focus()
			return
	_back.grab_focus()


func _refresh() -> void:
	if _mode == "save":
		_title.text = "保存到存档"
	elif _mode == "new":
		_title.text = "新的旅程"
	else:
		_title.text = "读取存档"
	var slots := SaveGame.get_slot_list()
	for index in _slot_buttons.size():
		var info: Dictionary = slots[index] if index < slots.size() else {}
		var exists := bool(info.get("exists", false))
		var valid := bool(info.get("valid", false))
		var load_mode := _mode == "load"
		var save_mode := _mode == "save"
		var slot_number := index + 1
		var button := _slot_buttons[index]
		button.disabled = load_mode and not valid
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.modulate = Color(1.0, 1.0, 1.0, 0.55) if button.disabled else Color.WHITE
		var current_mark := "（当前）" if save_mode and slot_number == SaveGame.active_slot else ""
		_slot_titles[index].text = "存档 %d%s" % [slot_number, current_mark]
		if not exists:
			_slot_infos[index].text = "空存档位"
		elif not valid:
			_slot_infos[index].text = "存档无法读取或版本不兼容"
		else:
			_slot_infos[index].text = _format_slot_info(info)


func _format_slot_info(info: Dictionary) -> String:
	var parts: Array[String] = []
	var location := str(info.get("location", "未知"))
	if not location.is_empty():
		parts.append(location)
	var rank := str(info.get("adventure_rank", ""))
	if not rank.is_empty():
		parts.append(rank)
	var time_text := _format_timestamp(str(info.get("timestamp", "")))
	if not time_text.is_empty():
		parts.append(time_text)
	var play_text := _format_duration(int(info.get("play_seconds", 0)))
	if not play_text.is_empty():
		parts.append("游玩 %s" % play_text)
	return " · ".join(parts)


func _format_timestamp(stamp: String) -> String:
	if stamp.length() >= 16:
		return stamp.substr(5, 11)
	return stamp


func _format_duration(seconds: int) -> String:
	var total := maxi(seconds, 0)
	return "%d:%02d:%02d" % [int(total / 3600.0), int((total % 3600) / 60.0), total % 60]


func _on_slot_pressed(slot: int) -> void:
	dismiss()
	slot_selected.emit(slot)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
