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
const WEAPON_FORGE_UI_SCENE: PackedScene = preload("res://scenes/ui/weapon_forge_ui.tscn")
# 铁匠铺建筑及其四周可达边缘：无论从道路侧、侧边还是码头侧接近都能交互。
const FORGE_INTERACT_ZONE := Rect2(640.0, 340.0, 200.0, 112.0)
# 四向出口扩大到路面及门楼附近，并保持到达点在感应区外。
const WEST_EXIT_ZONE := Rect2(0.0, 252.0, 38.0, 98.0)
const NORTH_EXIT_ZONE := Rect2(425.0, 0.0, 92.0, 40.0)
const SOUTH_EXIT_ZONE := Rect2(425.0, 500.0, 92.0, 40.0)
const EAST_EXIT_ZONE := Rect2(924.0, 252.0, 36.0, 98.0)

var exit_prompt_active := false
var exit_zone_name := ""
var _guild_player_inside := false
var weapon_forge_ui: Control
var forge_prompt_active := false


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
	show_map_title("白鹿镇")
	var forge_notice := WeaponForge.consume_rank_up_notice()
	if not forge_notice.is_empty():
		hud.call("show_notice", forge_notice, 5.0)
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


func on_scene_process(_delta: float) -> void:
	# 四向出口都需要按交互键确认；西侧 110 回灰杉村不受公会登记限制。
	if player_in_zone(WEST_EXIT_ZONE):
		_clear_exit_prompt()
		hud.call("show_interaction", "[%s] 前往灰杉村" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			hud.call("clear_interaction")
			travel_to(ROUTE_110, "white_deer")
		return

	if _guild_player_inside:
		_clear_exit_prompt()
		hud.call("show_interaction", "[%s] 进入冒险者公会" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			hud.call("clear_interaction")
			travel_to(GUILD_INTERIOR, "entrance")
		return

	if player_in_zone(FORGE_INTERACT_ZONE):
		_clear_exit_prompt()
		forge_prompt_active = true
		hud.call("show_interaction", "[%s] 白鹿镇铁匠铺 · 誓火锻魂" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			hud.call("clear_interaction")
			forge_prompt_active = false
			_open_weapon_forge()
		return

	if forge_prompt_active:
		hud.call("clear_interaction")
		forge_prompt_active = false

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
	if player_in_zone(NORTH_EXIT_ZONE):
		return "monastery"
	if player_in_zone(SOUTH_EXIT_ZONE):
		return "birch"
	if player_in_zone(EAST_EXIT_ZONE):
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


func _open_weapon_forge() -> void:
	if weapon_forge_ui == null or not is_instance_valid(weapon_forge_ui):
		weapon_forge_ui = WEAPON_FORGE_UI_SCENE.instantiate() as Control
		weapon_forge_ui.z_index = 70
		if hud is CanvasLayer:
			hud.add_child(weapon_forge_ui)
		else:
			add_child(weapon_forge_ui)
	weapon_forge_ui.call("open", player)


func on_after_revive() -> void:
	player.global_position = DEFAULT_SPAWN
