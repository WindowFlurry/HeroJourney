extends SceneTree

# 接入后实机校验：在真实白桦林地地图里实例化 4 个真实 player.tscn，
# 通过 setup_profession + 朝向/攻击入口驱动，展示某职业的 4 套姿态。
#
# 用法：
#   Godot --path . --resolution 1920x1080 --script res://tests/visual/capture_class_player.gd -- \
#       --class=warrior --out=res://docs/visual/captures/class_player_ingame_warrior.png

const MAP := "res://scenes/maps/birch_woodland_overworld.tscn"
const PLAYER_SCENE := "res://scenes/player/player.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://class_player_capture_backup.json"

const CLASS_INFO := {
	"warrior": {"label": "战士", "en": "WARRIOR", "accent": Color(0.90, 0.64, 0.34)},
	"ranger": {"label": "游侠", "en": "RANGER", "accent": Color(0.49, 0.78, 0.52)},
	"mage": {"label": "法师", "en": "MAGE", "accent": Color(0.46, 0.69, 0.90)},
}
const POSE_LABELS := ["站立 · 右", "站立 · 左", "攻击 · 右", "攻击 · 左"]
const STATES := [
	{"aim": Vector2(1, 0), "mouse": Vector2(1, 0), "attack": false},
	{"aim": Vector2(-1, 0), "mouse": Vector2(-1, 0), "attack": false},
	{"aim": Vector2(1, 0), "mouse": Vector2(1, 0), "attack": true},
	{"aim": Vector2(-1, 0), "mouse": Vector2(-1, 0), "attack": true},
]

var cls := "warrior"
var out_path := ""
var had_save := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--class="):
			cls = arg.trim_prefix("--class=")
		elif arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	if not CLASS_INFO.has(cls):
		push_error("unknown class: " + cls)
		quit(1)
		return
	if out_path.is_empty():
		out_path = "res://docs/visual/captures/class_player_ingame_%s.png" % cls

	_backup_save()
	var err := change_scene_to_file(MAP)
	if err != OK:
		push_error("cannot load map")
		_restore_save()
		quit(1)
		return
	await create_timer(1.5).timeout

	# 隐藏原有 UI 与南侧回程路牌。
	for layer in root.find_children("*", "CanvasLayer", true, false):
		if layer is CanvasLayer:
			layer.visible = false
	for node in root.find_children("*", "Node2D", true, false):
		var scr = node.get_script()
		if scr != null and str(scr.resource_path).ends_with("town_return_gate.gd"):
			node.visible = false

	# 地图自带玩家只当镜头锚点，隐藏它的显示与逻辑。
	var cam_player := get_first_node_in_group("Player") as Node2D
	if cam_player == null:
		push_error("player missing")
		_restore_save()
		quit(1)
		return
	var cam_world := Vector2(116.0, -74.0)
	cam_player.global_position = cam_world
	for child in cam_player.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	cam_player.set_physics_process(false)
	cam_player.set_process(false)
	await create_timer(0.35).timeout

	# 实例化 4 个真实玩家：站立右/左、攻击右/左。
	var logical_x := [172.0, 230.0, 288.0, 346.0]
	var logical_feet_y := 125.0
	var world_y: float = cam_world.y + (logical_feet_y - 135.0)
	var parent := cam_player.get_parent()
	var packed: PackedScene = load(PLAYER_SCENE)
	for i in 4:
		var copy := packed.instantiate()
		var cam := copy.get_node_or_null("Camera2D")
		if cam != null:
			copy.remove_child(cam)
			cam.free()
		parent.add_child(copy)
		copy.set_physics_process(false)
		copy.set_process(false)
		var st: Dictionary = STATES[i]
		copy.call("setup_profession", cls)
		copy.set("aim_direction", st["aim"])
		copy.set("mouse_direction", st["mouse"])
		copy.set("direction", Vector2.ZERO)
		var lx: float = float(logical_x[i])
		copy.global_position = Vector2(cam_world.x + (lx - 240.0), world_y)
		copy.call("_update_class_model", 0.0)
		if bool(st["attack"]):
			copy.call("_play_profession_attack_animation")

	_build_overlay(CLASS_INFO[cls], logical_x, logical_feet_y)

	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var absolute := ProjectSettings.globalize_path(out_path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var save_err := shot.save_png(absolute)
	_restore_save()
	if save_err != OK:
		push_error("save failed: " + absolute)
		quit(1)
		return
	print("CAPTURE_OK ", out_path, " ", shot.get_width(), "x", shot.get_height())
	quit()


func _make_label(text: String, size: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UISkin.title_font() if bold else UISkin.body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.92))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_overlay(info: Dictionary, logical_x: Array, feet_y: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.name = "ClassPlayerCaptureUI"
	current_scene.add_child(layer)

	var panel := Panel.new()
	panel.position = Vector2(8, 6)
	panel.size = Vector2(252, 36)
	UISkin.apply_panel(panel, "slim")
	layer.add_child(panel)

	var accent: Color = info["accent"]
	var title := _make_label("%s · 已接入玩家" % info["label"], 10, accent, true)
	title.position = Vector2(8, 5)
	panel.add_child(title)
	var sub := _make_label("%s · player.tscn 实机 · 480×270 / 4× · 左朝向为右朝向镜像" % info["en"], 6, UISkin.MUTED)
	sub.position = Vector2(9, 22)
	panel.add_child(sub)

	for i in logical_x.size():
		var lx: float = float(logical_x[i])
		var cap := _make_label(POSE_LABELS[i], 8, UISkin.TEXT, true)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.position = Vector2(lx - 26.0, feet_y + 6.0)
		cap.size = Vector2(52, 12)
		layer.add_child(cap)
		var idx := _make_label("0%d" % (i + 1), 6, accent if i < 2 else UISkin.GOLD_DIM, true)
		idx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		idx.position = Vector2(lx - 26.0, feet_y + 18.0)
		idx.size = Vector2(52, 10)
		layer.add_child(idx)

	var foot := _make_label("职业模型已接入 player.gd / player.tscn · 攻击帧随鼠标攻击方向左右切换 · 战斗/碰撞/存档逻辑未改动", 7, Color(0.86, 0.82, 0.72))
	foot.position = Vector2(12, 254)
	foot.size = Vector2(460, 12)
	layer.add_child(foot)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
