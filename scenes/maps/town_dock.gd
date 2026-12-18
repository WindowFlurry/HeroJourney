extends Node2D

# 白鹿镇码头：三碑完成并拿到雷达后，从这里手动开船前往最终岛。

const SEA_ROUTE_SCENE := "res://scenes/coast/sea_route.tscn"
# 与 _draw() 中栈桥和小舟的实际显示范围一致。
const BOARD_ZONE := Rect2(-38.0, -62.0, 72.0, 84.0)

var player: Node2D
var hud: Node
var was_near := false
var notified := false


func _ready() -> void:
	z_index = 2
	_build_label()
	queue_redraw()


func _build_label() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	var label := Label.new()
	label.text = "白鹿镇码头"
	label.position = Vector2(-62, -84)
	label.size = Vector2(124, 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 20
	add_child(label)


func _draw() -> void:
	# 河水
	draw_rect(Rect2(-74, -38, 150, 82), Color(0.07, 0.2, 0.28, 0.92))
	draw_rect(Rect2(-74, -38, 150, 10), Color(0.15, 0.36, 0.46, 0.8))
	for i in 4:
		var y := -22.0 + i * 16.0
		draw_line(Vector2(-62, y), Vector2(64, y), Color(0.35, 0.65, 0.75, 0.22), 2.0)
	# 木栈桥
	draw_rect(Rect2(-18, -62, 36, 64), Color(0.38, 0.26, 0.15))
	for i in 4:
		draw_rect(Rect2(-20, -58 + i * 15, 40, 5), Color(0.55, 0.4, 0.24))
	draw_rect(Rect2(-20, -64, 4, 68), Color(0.22, 0.15, 0.1))
	draw_rect(Rect2(16, -64, 4, 68), Color(0.22, 0.15, 0.1))
	# 小舟
	draw_polygon(PackedVector2Array([
		Vector2(-38, 4), Vector2(34, 4), Vector2(24, 22), Vector2(-28, 22)
	]), PackedColorArray([Color(0.3, 0.2, 0.12)]))
	draw_line(Vector2(-4, -2), Vector2(4, 16), Color(0.24, 0.16, 0.1), 3.0)
	draw_line(Vector2(0, -4), Vector2(18, 10), Color(0.8, 0.72, 0.55), 2.0)


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if hud == null or not is_instance_valid(hud):
		hud = get_tree().get_first_node_in_group("HUD")
	if player == null or hud == null:
		return
	if bool(player.get("dead")):
		return
	if _modal_open():
		if was_near:
			hud.call("clear_interaction")
			was_near = false
		return
	if BOARD_ZONE.has_point(to_local(player.global_position)):
		was_near = true
		if not notified:
			notified = true
			QuestSystem.notify_area_entered("white_deer_dock")
		if Global.final_route_unlocked:
			hud.call("show_interaction", "[%s] 上船，前往最终海域" % Settings.binding_text("interact"))
			if Input.is_action_just_pressed("interact"):
				_board()
		else:
			hud.call("show_interaction", "码头未开放：先完成三碑并从米拉处取得龙潮雷达")
	elif was_near:
		was_near = false
		hud.call("clear_interaction")


func _modal_open() -> bool:
	for property_name in [
		"dialog_active",
		"select_active",
		"character_open",
		"death_open",
		"crafting_open",
		"test_menu_open",
	]:
		if hud.get(property_name) == true:
			return true
	return QuestSystem.log_open or QuestSystem.promotion_open


func _board() -> void:
	QuestSystem.notify_area_entered("white_deer_dock")
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("travel_to"):
		return
	scene.call("travel_to", SEA_ROUTE_SCENE)
