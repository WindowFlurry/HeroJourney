extends SceneTree

# 地图进入标题与场景文字标签冒烟测试：
# 1. 进入每张地图后中央显示当前地图名称，几秒后消失；
# 2. 横幅在快速连续切换时平滑替换，不会被旧动画提前隐藏或互相打架；
# 3. 无道具支撑的说明性文字已移除，路牌/道具标签保留。

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://map_banner_labels_smoke_save_backup.json"

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(180.0).timeout.connect(func() -> void:
		_finish("timeout after 180s")
	)
	await _test_map_titles_and_labels()
	await _test_banner_replacement()
	_finish()


func _test_map_titles_and_labels() -> void:
	# 灰杉村
	_prepare()
	await _load("res://scenes/level/game.tscn", "灰杉村")
	_check_labels("grayfir", ["灰杉村", "主角住宅", "加雷斯宅", "铁匠铺", "村庄商店"], ["101 · 神谕山径", "110 · 灰鹿古道", "新手补给", "加雷斯爵士", "训练木桩"])

	# 灰杉村东门
	_prepare()
	await _load("res://scenes/prologue/east_gate.tscn", "灰杉村东门")
	_check_labels("east_gate", ["灰杉村东门"], ["← 灰杉村", "白鹿镇 →"])

	# 神谕山径
	_prepare()
	await _load("res://scenes/maps/route_101_overworld.tscn", "101 · 神谕山径")
	_check_labels("route_101", ["101 · 神谕山径", "↓ 灰杉村", "↑ 神谕山谷"], ["101"])

	# 神谕山谷
	_prepare()
	await _load("res://scenes/maps/sacred_valley_overworld.tscn", "神谕山谷")
	_check_labels("sacred_valley", ["神谕山谷", "↓ 101 · 神谕山径"], ["战士职业石碑", "游侠职业石碑", "法师职业石碑"])

	# 灰鹿古道
	_prepare()
	await _load("res://scenes/maps/route_110_overworld.tscn", "110 · 灰鹿古道")
	_check_labels("route_110", ["110 · 灰鹿古道", "白鹿镇 2里"], ["← 灰杉村", "白鹿镇 →"])
	_check_center_sign("route_110", ["← 灰杉村", "白鹿镇 →"])

	# 白鹿镇
	_prepare()
	await _load("res://scenes/maps/white_deer_town_overworld.tscn", "白鹿镇")
	_check_labels("white_deer", ["白鹿镇", "教会"], ["旅馆", "冒险者公会", "商店", "铁匠铺", "↑ 失誓修道院", "↓ 白桦林地", "赤烬海岸 →", "白鹿镇码头", "← 110 · 灰鹿古道"])

	# 白桦径
	_prepare()
	await _load("res://scenes/maps/route_120_overworld.tscn", "120 · 白桦径")
	_check_labels("route_120", ["120 · 白桦径"], ["↑ 白鹿镇", "↓ 白桦林地", "120"])
	_check_center_sign("route_120", ["↑ 白鹿镇", "↓ 白桦林地"])

	# 白桦林地
	_prepare()
	await _load("res://scenes/maps/birch_woodland_overworld.tscn", "白桦林地")
	_check_labels("birch", ["东侧林地", "白桦林地"], [])

	# 失誓朝圣路
	_prepare()
	await _load("res://scenes/maps/route_130_overworld.tscn", "130 · 失誓朝圣路")
	_check_labels("route_130", ["130 · 失誓朝圣路"], ["↓ 白鹿镇", "↑ 失誓修道院"])
	_check_center_sign("route_130", ["↓ 白鹿镇", "↑ 失誓修道院"])

	# 失誓修道院
	_prepare()
	await _load("res://scenes/maps/oathbreak_abbey_overworld.tscn", "失誓修道院")
	_check_labels("monastery", ["礼拜堂", "圣物室", "钟楼", "回廊花园", "钟楼庭院", "塔窗"], ["← 圣物室", "钟楼 →", "补给", "老骑士手记", "存档点", "彩窗：中 → 左 → 右"])

	# 赤烬驿道
	_prepare()
	await _load("res://scenes/maps/route_140_overworld.tscn", "140 · 赤烬驿道")
	_check_labels("route_140", ["140 · 赤烬驿道"], ["← 白鹿镇", "赤烬海岸 →"])
	_check_center_sign("route_140", ["← 白鹿镇", "赤烬海岸 →"])

	# 赤烬海岸
	_prepare()
	await _load("res://scenes/maps/red_ash_coast_overworld.tscn", "赤烬海岸")
	_check_labels("coast", ["灰烬崖", "鲸骨地", "玄武岩高台", "赤潮浅滩", "海滩营地", "沉船湾", "沉船宝库", "龙骨祭坛", "守塔人小屋", "潮门钥匙", "击败熔岩蛇蜥后解锁", "守关：熔岩蛇蜥", "只有击败它才能取得潮门钥匙", "潮门", "灯塔", "灯塔营地", "海蚀洞", "守卫镇守 · 击败后才能转动"], ["迷途的朝圣者", "沉船湾 →", "灯塔 ↑", "沉船入口", "海蚀洞宝箱", "守夜人残记"])

	# 室内与海路 / 最终岛
	_prepare()
	await _load("res://scenes/town/guild_interior.tscn", "冒险者公会")
	_prepare()
	await _load("res://scenes/coast/wreck_interior.tscn", "沉船内部")
	_prepare()
	await _load("res://scenes/coast/lighthouse_interior.tscn", "灯塔灯室")
	_prepare()
	await _load("res://scenes/coast/sea_route.tscn", "外海")
	_prepare()
	await _load("res://scenes/coast/final_island.tscn", "烬冠岛")


func _test_banner_replacement() -> void:
	_prepare()
	await _load("res://scenes/maps/white_deer_town_overworld.tscn", "白鹿镇")
	var hud := get_first_node_in_group("HUD")
	_check(hud != null, "HUD exists for banner replacement test")
	if hud == null:
		return
	# 等地图进入标题（2.4s 锁定 + 淡出）结束后再测普通横幅替换。
	await create_timer(3.2).timeout
	var title_label: Label = hud.get("banner_label")
	var subtitle_label: Label = hud.get("banner_subtitle")
	_check(title_label != null and subtitle_label != null, "banner labels exist")
	if title_label == null or subtitle_label == null:
		return

	# 旧横幅还在淡出时立刻切到新标题：旧动画不能把新横幅隐藏。
	hud.call("show_banner", "旧标题", "", 0.2)
	await create_timer(0.3).timeout
	hud.call("show_banner", "新标题", "", 0.6)
	await create_timer(0.6).timeout
	_check(title_label.text == "新标题", "new banner text replaces old banner")
	_check(title_label.visible and title_label.modulate.a > 0.8, "new banner stays visible after old tween time")
	_check(not subtitle_label.visible, "empty subtitle stays hidden")

	# 连续快速切换：最终只显示最后一个标题。
	hud.call("show_banner", "标题A", "", 0.4)
	await create_timer(0.05).timeout
	hud.call("show_banner", "标题B", "", 0.4)
	await create_timer(0.05).timeout
	hud.call("show_banner", "标题C", "", 0.4)
	await create_timer(0.6).timeout
	_check(title_label.text == "标题C", "rapid banner switching ends on last title")
	_check(title_label.visible and title_label.modulate.a > 0.8, "rapid switching leaves last banner visible")
	await create_timer(1.6).timeout
	_check(not title_label.visible, "banner hides after its duration")


# ---------------------------------------------------------------- helpers
func _prepare() -> void:
	var g := _global()
	g.reset_state()
	g.prologue_intro_seen = true
	g.white_deer_intro_seen = true
	g.coast_intro_seen = true
	g.birch_intro_seen = true
	g.sea_route_intro_seen = true
	g.sacred_valley_intro_seen = true
	g.profession = "warrior"
	g.prologue_completed = true
	g.prologue_travel = false
	g.prologue_scene_spawn = ""
	g.town_return_pending = false
	root.get_node("SaveGame").pending_player_data = {}


func _global() -> Node:
	return root.get_node_or_null("Global")


func _load(path: String, expected_title: String) -> void:
	var err := change_scene_to_file(path)
	_check(err == OK, "cannot load scene %s: %s" % [path, error_string(err)])
	var loaded := false
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			loaded = true
			break
	_check(loaded, "scene did not load: %s" % path)
	if not loaded:
		return
	for i in 6:
		await physics_frame
	await _dismiss_dialogs()
	await create_timer(0.35).timeout
	var hud := get_first_node_in_group("HUD")
	_check(hud != null, "%s has HUD" % expected_title)
	if hud == null:
		return
	var title_label = hud.get("banner_label")
	var subtitle_label = hud.get("banner_subtitle")
	_check(title_label is Label and (title_label as Label).visible, "%s shows map title banner" % expected_title)
	if title_label is Label:
		_check((title_label as Label).text == expected_title, "%s banner title matches (got %s)" % [expected_title, (title_label as Label).text])
		_check((title_label as Label).modulate.a > 0.5, "%s banner visible alpha" % expected_title)
	if subtitle_label is Label:
		_check(not (subtitle_label as Label).visible, "%s map title has no subtitle" % expected_title)


func _dismiss_dialogs() -> void:
	for i in 12:
		var hud := get_first_node_in_group("HUD")
		if hud == null:
			return
		if not bool(hud.get("dialog_active")):
			return
		if hud.has_method("close_dialog"):
			hud.call("close_dialog")
		await process_frame
		await process_frame


func _check_labels(scene_key: String, removed: Array, kept: Array) -> void:
	if current_scene == null:
		return
	var texts: Array[String] = []
	_collect_label_texts(current_scene, texts)
	for text in removed:
		_check(not texts.has(str(text)), "%s label '%s' should be removed" % [scene_key, str(text)])
	for text in kept:
		_check(texts.has(str(text)), "%s label '%s' should be kept" % [scene_key, str(text)])


func _check_center_sign(scene_key: String, texts: Array) -> void:
	if current_scene == null:
		return
	var center_band := Rect2(300.0, 140.0, 360.0, 260.0)
	var found := {}
	_collect_label_positions(current_scene, found)
	for text in texts:
		var positions: Array = found.get(str(text), [])
		_check(positions.size() == 1, "%s center sign text '%s' should appear once (got %d)" % [scene_key, str(text), positions.size()])
		for pos in positions:
			_check(center_band.has_point(pos), "%s center sign text '%s' should sit in mid-road (got %s)" % [scene_key, str(text), str(pos)])


func _collect_label_positions(node: Node, found: Dictionary) -> void:
	if node is CanvasLayer:
		return
	if node is Label:
		var label := node as Label
		if label.text.strip_edges() != "":
			if not found.has(label.text):
				found[label.text] = []
			found[label.text].append(label.get_global_rect().get_center())
	for child in node.get_children():
		_collect_label_positions(child, found)


func _collect_label_texts(node: Node, out: Array[String]) -> void:
	if node is CanvasLayer:
		return
	if node is Label:
		var label := node as Label
		if label.text.strip_edges() != "":
			out.append(label.text)
	for child in node.get_children():
		_collect_label_texts(child, out)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		print("MAP_BANNER_CHECK_FAIL: " + message)


func _finish(extra: String = "") -> void:
	if finished:
		return
	finished = true
	if not extra.is_empty():
		failures.append(extra)
	if failures.is_empty():
		print("MAP_BANNER_LABELS_SMOKE_OK")
	else:
		for failure in failures:
			push_error("MAP_BANNER_LABELS_SMOKE_FAIL: " + failure)
		print("MAP_BANNER_LABELS_SMOKE_FAILED count=%d" % failures.size())
	_restore_save()
	quit(0 if failures.is_empty() else 1)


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
