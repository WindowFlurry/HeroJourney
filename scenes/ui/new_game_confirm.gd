extends Control

# 「新的旅程」确认弹窗：已有存档时覆盖前必须二次确认。
# 480x270 基准坐标系，挂在主菜单 Stage 下；默认焦点在「返回」，避免误覆盖存档。
# 2026-12-26：按 A 方案（白桦木框 + 羊皮纸）实现，素材见 graphics/ui/ui_confirm_*.png

signal confirmed
signal closed

const CURSOR_GAP := 11.0
const BOX_POS := Vector2(124.0, 68.0)

@onready var _dim: ColorRect = $Dim
@onready var _shadow: Panel = $Shadow
@onready var _box: Panel = $Box
@onready var _title: Label = $Box/TitleBar/Title
@onready var _line1: Label = $Box/Line1
@onready var _line2: Label = $Box/Line2
@onready var _info_line: Label = $Box/InfoLine
@onready var _btn_overwrite: Button = $Box/BtnOverwrite
@onready var _btn_back: Button = $Box/BtnBack
@onready var _cursor: TextureRect = $Box/Cursor

var _closing := false
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_btn_overwrite.pressed.connect(_on_overwrite)
	_btn_back.pressed.connect(close)
	for button in [_btn_overwrite, _btn_back]:
		button.focus_entered.connect(_follow.bind(button))
		button.mouse_entered.connect(_hover.bind(button))
	_follow(_btn_back)


func open(
	info_text: String = "",
	title_text: String = "新的旅程",
	heading_text: String = "发现已有存档",
	detail_text: String = "覆盖当前进度，无法恢复。",
	confirm_text: String = "覆盖存档"
) -> void:
	_title.text = title_text
	_line1.text = heading_text
	_line2.text = detail_text
	_btn_overwrite.text = confirm_text
	_info_line.text = info_text
	_info_line.visible = not info_text.is_empty()
	_closing = false
	visible = true
	_pop_in()
	_btn_back.grab_focus()


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	_kill_tween()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_box, "position:y", _box.position.y + 4.0, 0.10)
	_tween.tween_property(_box, "modulate:a", 0.0, 0.10)
	_tween.tween_property(_shadow, "modulate:a", 0.0, 0.10)
	_tween.tween_property(_dim, "color:a", 0.0, 0.10)
	await _tween.finished
	visible = false
	_closing = false
	closed.emit()


func _on_overwrite() -> void:
	# 交给主菜单立即切场景，这里不再做退场动画。
	_closing = true
	_kill_tween()
	visible = false
	confirmed.emit()


func _pop_in() -> void:
	_kill_tween()
	_box.pivot_offset = _box.size * 0.5
	_box.scale = Vector2(0.94, 0.94)
	_box.position = BOX_POS - Vector2(0.0, 4.0)
	_box.modulate.a = 0.0
	_shadow.modulate.a = 0.0
	_dim.color.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_box, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_box, "position", BOX_POS, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_box, "modulate:a", 1.0, 0.10)
	_tween.tween_property(_shadow, "modulate:a", 1.0, 0.10)
	_tween.tween_property(_dim, "color:a", 0.60, 0.10)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _hover(button: Button) -> void:
	if visible and not button.disabled:
		button.grab_focus()


func _follow(button: Button) -> void:
	var target := Vector2(
		button.position.x - CURSOR_GAP,
		button.position.y + roundf((button.size.y - _cursor.size.y) * 0.5)
	)
	if _cursor.position == target:
		return
	if visible:
		create_tween().tween_property(_cursor, "position", target, 0.08)
	else:
		_cursor.position = target


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
