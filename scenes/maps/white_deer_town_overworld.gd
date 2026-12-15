extends "res://scenes/prologue/prologue_scene_base.gd"

const ROUTE_110 := "res://scenes/maps/route_110_overworld.tscn"
const ROUTE_120 := "res://scenes/maps/route_120_overworld.tscn"
const ROUTE_130 := "res://scenes/maps/route_130_overworld.tscn"
const ROUTE_140 := "res://scenes/maps/route_140_overworld.tscn"
const DEFAULT_SPAWN := Vector2(86, 300)
const FROM_BIRCH := Vector2(470, 450)
const FROM_MONASTERY := Vector2(550, 60)
const FROM_COAST := Vector2(870, 300)
const TOWN_DOCK_SCRIPT: Script = preload("res://scenes/maps/town_dock.gd")
const GUILD_INTERIOR := "res://scenes/town/guild_interior.tscn"

var exit_prompt_active := false
var exit_zone_name := ""
var _guild_player_inside := false


func on_scene_ready() -> void:
	QuestSystem.notify_area_entered("white_deer_town")
	Global.prologue_completed = true
	QuestSystem.sync_from_flags()
	resolve_spawn(DEFAULT_SPAWN, {
		"route_110": Vector2(86, 300),
		"route_120": FROM_BIRCH,
		"route_130": FROM_MONASTERY,
		"route_140": FROM_COAST,
		"from_birch": FROM_BIRCH,
		"from_monastery": FROM_MONASTERY,
		"from_coast": FROM_COAST,
		"guild_door": Vector2(690, 214),
	})
	player.set_spawn_position(DEFAULT_SPAWN)
	# 公会门口：进入感应区后按交互键（默认 F）才进入，不再自动传送。
	var guild_area := get_node_or_null("GuildDoorArea") as Area2D
	if guild_area != null:
		guild_area.body_entered.connect(_on_guild_door_entered)
		guild_area.body_exited.connect(_on_guild_door_exited)
	_build_road_labels()
	_build_town_dock()
	if Global.guild_registered and QuestSystem.chapter_states.get("chapter_2", "locked") == "active":
		if QuestSystem.guardian_completed_count() < 3:
			set_objective("沿道路前往三处誓火")
			set_tutorial("向下：白桦林地  ·  向上：失誓修道院  ·  向右：赤烬海岸")
		elif Global.final_route_unlocked:
			set_objective("前往白鹿镇码头，乘船前往最终岛")
			set_tutorial("雷达已选中：航行时按 F 扫描主岛与最终岛")
		else:
			set_objective("回公会向米拉复命")
			set_tutorial("三座誓火已经共鸣")
	else:
		set_objective("前往冒险者公会，与米拉交谈")
		set_tutorial("")
	hud.call("show_banner", "白鹿镇", "序章 · 灰杉村的黎明 已完成", 3.0)
	if not Global.guild_registered and not Global.white_deer_intro_seen:
		Global.white_deer_intro_seen = true
		hud.call("show_dialog", "旁白", "白鹿镇是白鹿地区的冒险者枢纽。先去镇中的公会找米拉登记，再选择三处誓火。")
	SaveGame.save_game("白鹿镇")


func _build_town_dock() -> void:
	var dock := Node2D.new()
	dock.name = "TownDock"
	dock.set_script(TOWN_DOCK_SCRIPT)
	dock.position = Vector2(860, 455)
	var parent: Node = get_node_or_null("World")
	if parent == null:
		parent = self
	parent.add_child(dock)


func _build_road_labels() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	var entries := [
		{"text": "↑ 失誓修道院", "pos": Vector2(430, 34)},
		{"text": "↓ 白桦林地", "pos": Vector2(430, 492)},
		{"text": "赤烬海岸 →", "pos": Vector2(838, 286)},
	]
	var parent: Node = get_node_or_null("World")
	if parent == null:
		parent = self
	for entry in entries:
		var label := Label.new()
		label.text = str(entry["text"])
		label.position = entry["pos"]
		label.size = Vector2(120, 16)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.43))
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.015, 0.95))
		label.add_theme_constant_override("outline_size", 3)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.z_index = 20
		parent.add_child(label)


func on_scene_process(_delta: float) -> void:
	# 110 is still a direct return road; the three oath stages require a
	# deliberate F confirmation (and Mira must have registered the guild first).
	if player.global_position.x <= 22.0:
		_clear_exit_prompt()
		travel_to(ROUTE_110, "white_deer")
		return

	if _guild_player_inside:
		_clear_exit_prompt()
		hud.call("show_interaction", "[%s] 进入冒险者公会" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			hud.call("clear_interaction")
			travel_to(GUILD_INTERIOR, "entrance")
		return

	var zone := _stage_exit_zone()
	if zone.is_empty():
		_clear_exit_prompt()
		return
	if zone != exit_zone_name:
		exit_zone_name = zone
		exit_prompt_active = false

	if not Global.guild_registered:
		if not exit_prompt_active:
			hud.call("show_interaction", "先与公会接待员米拉交谈")
			exit_prompt_active = true
		if Input.is_action_just_pressed("interact"):
			hud.call("show_notice", "先与公会接待员米拉交谈，才能进入三关", 2.6)
		return

	var target := _stage_target(zone)
	if target.is_empty():
		return
	if not exit_prompt_active:
		hud.call("show_interaction", "[%s] 前往%s" % [Settings.binding_text("interact"), str(target["name"])])
		exit_prompt_active = true
	if Input.is_action_just_pressed("interact"):
		_clear_exit_prompt()
		travel_to(str(target["scene"]))


func _on_guild_door_entered(body: Node2D) -> void:
	if body != player:
		return
	_guild_player_inside = true


func _on_guild_door_exited(body: Node2D) -> void:
	if body != player:
		return
	_guild_player_inside = false
	hud.call("clear_interaction")


func _stage_exit_zone() -> String:
	var p: Vector2 = player.global_position
	if p.y <= 54.0 and absf(p.x - 470.0) <= 70.0:
		return "monastery"
	if p.y >= 486.0 and absf(p.x - 470.0) <= 70.0:
		return "birch"
	if p.x >= 900.0 and absf(p.y - 300.0) <= 52.0:
		return "coast"
	return ""


func _stage_target(zone: String) -> Dictionary:
	match zone:
		"monastery":
			return {"scene": ROUTE_130, "name": "失誓修道院"}
		"birch":
			return {"scene": ROUTE_120, "name": "白桦林地"}
		"coast":
			return {"scene": ROUTE_140, "name": "赤烬海岸"}
	return {}


func _clear_exit_prompt() -> void:
	if exit_prompt_active:
		hud.call("clear_interaction")
		exit_prompt_active = false
	exit_zone_name = ""


func on_after_revive() -> void:
	player.global_position = DEFAULT_SPAWN
