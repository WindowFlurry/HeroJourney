extends SceneTree

# 玩家三职业像素模型验收截图（预热 / 验收工具，不改动 player.tscn）。
# 在真实白桦林地营地里，以游戏真实比例 480x270 / 4x 展示某职业的 4 套立绘：
# 站立右、站立左、攻击右、攻击左（左朝向为右朝向精确镜像）。
#
# 用法：
#   Godot --path . --resolution 1920x1080 --script res://tests/visual/capture_class_models.gd -- \
#       --class=warrior --out=res://docs/visual/captures/class_model_warrior.png

const MAP := "res://scenes/maps/birch_woodland_overworld.tscn"
const SHEET_DIR := "res://pixel-art/player_classes/"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://class_model_capture_backup.json"
const FRAME := 48

const CLASS_INFO := {
	"warrior": {"label": "战士", "en": "WARRIOR", "accent": Color(0.90, 0.64, 0.34)},
	"ranger": {"label": "游侠", "en": "RANGER", "accent": Color(0.49, 0.78, 0.52)},
	"mage": {"label": "法师", "en": "MAGE", "accent": Color(0.46, 0.69, 0.90)},
}
const POSE_LABELS := ["站立 · 右", "站立 · 左", "攻击 · 右", "攻击 · 左"]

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
		out_path = "res://docs/visual/captures/class_model_%s.png" % cls

	_backup_save()
	var err := change_scene_to_file(MAP)
	if err != OK:
		push_error("cannot load map")
		_restore_save()
		quit(1)
		return
	await create_timer(1.5).timeout

	# 隐藏游戏原有 UI 以及南侧回程路牌（世界内 Label + 指示牌），给验收展示让位。
	for layer in root.find_children("*", "CanvasLayer", true, false):
		if layer is CanvasLayer:
			layer.visible = false
	for node in root.find_children("*", "Node2D", true, false):
		var scr = node.get_script()
		if scr != null and str(scr.resource_path).ends_with("town_return_gate.gd"):
			node.visible = false
	var global := root.get_node_or_null("Global")
	if global != null and global.has_method("reset_state"):
		pass  # 不改存档与全局进度

	# 让玩家（镜头）站到营地空地中央，但隐藏玩家本体。
	var player := get_first_node_in_group("Player") as Node2D
	if player == null:
		push_error("player missing")
		_restore_save()
		quit(1)
		return
	var cam_world := Vector2(116.0, -74.0)
	player.global_position = cam_world
	for child in player.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	if player.has_method("set_physics_process"):
		player.set_physics_process(false)
		player.set_process(false)
	await create_timer(0.35).timeout

	# 读取模型表（直接读 PNG，避免依赖 import 缓存）。
	var sheet_path := ProjectSettings.globalize_path(SHEET_DIR + cls + "_sheet.png")
	var img := Image.load_from_file(sheet_path)
	if img == null:
		push_error("cannot load sheet: " + sheet_path)
		_restore_save()
		quit(1)
		return
	var sheet_tex := ImageTexture.create_from_image(img)

	# 4 个姿态：逻辑坐标（480x270 基准）居中排开，脚底基线 y=125。
	var logical_x := [172.0, 230.0, 288.0, 346.0]
	var logical_feet_y := 125.0
	var showcase := Node2D.new()
	showcase.name = "ClassModelShowcase"
	showcase.z_index = 60
	current_scene.add_child(showcase)
	for i in 4:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet_tex
		atlas.region = Rect2(i * FRAME, 0, FRAME, FRAME)
		var spr := Sprite2D.new()
		spr.texture = atlas
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var lx: float = float(logical_x[i])
		var wx: float = cam_world.x + (lx - 240.0)
		var wy: float = cam_world.y + (logical_feet_y - 135.0) - (40.0 - 24.0)
		spr.position = Vector2(wx, wy)
		showcase.add_child(spr)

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
	layer.name = "ShowcaseUI"
	current_scene.add_child(layer)

	# 左上标题面板（沿用游戏 UISkin 边框与字体）。
	var panel := Panel.new()
	panel.position = Vector2(8, 6)
	panel.size = Vector2(238, 36)
	UISkin.apply_panel(panel, "slim")
	layer.add_child(panel)

	var accent: Color = info["accent"]
	var title := _make_label("%s · 玩家模型验收" % info["label"], 10, accent, true)
	title.position = Vector2(8, 5)
	panel.add_child(title)
	var sub := _make_label("%s · 480×270 / 4× 实机画面 · 左朝向为右朝向镜像" % info["en"], 6, UISkin.MUTED)
	sub.position = Vector2(9, 22)
	panel.add_child(sub)

	# 每个姿态下方的标签。
	for i in logical_x.size():
		var lx: float = float(logical_x[i])
		var cap := _make_label(POSE_LABELS[i], 8, UISkin.TEXT, true)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.position = Vector2(lx - 26.0, feet_y + 6.0)
		cap.size = Vector2(52, 12)
		layer.add_child(cap)
		# 姿态编号小徽标
		var idx := _make_label("0%d" % (i + 1), 6, accent if i < 2 else UISkin.GOLD_DIM, true)
		idx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		idx.position = Vector2(lx - 26.0, feet_y + 18.0)
		idx.size = Vector2(52, 10)
		layer.add_child(idx)

	# 右下角提示。
	var foot := _make_label("48×48 帧 · 右朝向绘制 / 左朝向镜像 · 验收预览，尚未写入 player.tscn", 7, Color(0.86, 0.82, 0.72))
	foot.position = Vector2(12, 254)
	foot.size = Vector2(300, 12)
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
