extends Node2D

# 所有小怪共用的头顶血条：24×3 深色底 + 红色填充，样式全局统一。
# 用法：在怪物脚本里创建后加到怪物节点下，扣血时调用 set_ratio()。

const BAR_WIDTH := 24.0
const BAR_HEIGHT := 3.0
const BACKGROUND_COLOR := Color(0.05, 0.05, 0.05, 0.8)
const FILL_COLOR := Color(0.9, 0.15, 0.15, 1.0)
const Z_INDEX := 5

var background: ColorRect
var fill: ColorRect


func _init(bar_y: float = -28.0) -> void:
	name = "HealthBar"
	z_index = Z_INDEX
	position = Vector2(0.0, bar_y)
	var origin := Vector2(-BAR_WIDTH * 0.5, 1.0 - BAR_HEIGHT)
	background = ColorRect.new()
	background.name = "Background"
	background.position = origin
	background.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	background.color = BACKGROUND_COLOR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	fill = ColorRect.new()
	fill.name = "Fill"
	fill.position = origin
	fill.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	fill.color = FILL_COLOR
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)


func set_ratio(ratio: float) -> void:
	if fill == null:
		return
	fill.size.x = BAR_WIDTH * clampf(ratio, 0.0, 1.0)
