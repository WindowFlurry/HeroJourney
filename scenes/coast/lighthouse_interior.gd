extends "res://scenes/prologue/prologue_scene_base.gd"

const FLOOR_ART := preload("res://scenes/visual/assets/tide/chamber.png")
const BEACON := preload("res://scenes/visual/assets/tide/chamber_light.png")
const FENCE_GATE_SCENE: PackedScene = preload("res://scenes/coast/fence_gate.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/coast/coast_enemy.tscn")

const ENTRANCE := Vector2(320, 322)
const PEDESTAL_POS := Vector2(320, 150)
const EXIT_POS := Vector2(320, 386)
# South threshold and its two lanterns share the existing exit zone.
const EXIT_ZONE := Rect2(284.0, 330.0, 72.0, 72.0)

var beam: Sprite2D
var fence_gate: Node2D
var guards: Array = []
var guards_remaining := 0


func on_scene_ready() -> void:
	build_room()
	resolve_spawn(ENTRANCE, {"entrance": ENTRANCE})
	player.set_spawn_position(player.global_position)
	show_map_title("灯塔灯室")
	_build_props()
	_build_guards()
	_refresh_objective()


func _draw() -> void:
	draw_rect(Rect2(-120, -120, 880, 680), Color("0c111d"))


func build_room() -> void:
	add_sprite(FLOOR_ART, Vector2(320, 205))
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_left = 80
	camera.limit_right = 560
	camera.limit_top = 0
	camera.limit_bottom = 458
	add_blocker(Rect2(100, 80, 440, 20))
	add_blocker(Rect2(100, 100, 20, 280))
	add_blocker(Rect2(520, 100, 20, 280))
	add_blocker(Rect2(100, 380, 200, 20))
	add_blocker(Rect2(340, 380, 200, 20))
	add_blocker(Rect2(300, 400, 40, 20))


func _build_props() -> void:
	beam = add_sprite(BEACON, Vector2(320, 75))
	beam.z_index = 1
	beam.visible = Global.coast_lighthouse_lit
	fence_gate = FENCE_GATE_SCENE.instantiate() as Node2D
	objects.add_child(fence_gate)
	fence_gate.call("setup", Vector2(320, 200), 400.0, 44.0,
		Global.coast_lighthouse_guards_defeated or Global.coast_lighthouse_lit, 0.0, true)


func _build_guards() -> void:
	if Global.coast_lighthouse_guards_defeated or Global.coast_lighthouse_lit:
		return
	for entry in [
		["ash_feather", Vector2(230, 280)],
		["ash_feather", Vector2(410, 280)],
		["slag_skink", Vector2(320, 305)],
	]:
		var guard := ENEMY_SCENE.instantiate() as Node2D
		guard.call("configure", str(entry[0]))
		guard.position = entry[1]
		objects.add_child(guard)
		guard.call("set_leash_rect", Rect2(120, 260, 400, 120))
		guard.connect("died", _on_guard_died)
		guards.append(guard)
	guards_remaining = guards.size()


func _on_guard_died() -> void:
	guards_remaining -= 1
	if guards_remaining > 0:
		return
	Global.coast_lighthouse_guards_defeated = true
	SaveGame.save_game("灯塔灯室")
	if fence_gate != null and is_instance_valid(fence_gate):
		fence_gate.call("open")
	hud.call("show_notice", "灯室守卫倒下了，围栏打开，可以操作灯座了")
	_refresh_objective()
	Sfx.play("craft", 1.0, 1.5)


func _refresh_objective() -> void:
	if not Global.coast_lighthouse_guards_defeated and not Global.coast_lighthouse_lit:
		set_objective("击败灯室守卫")
		set_tutorial("灯座就在围栏后面，只有击败全部灯室守卫才能打开围栏")
	elif not Global.coast_lens_found:
		set_objective("灯塔缺少透镜")
		set_tutorial("透镜还在沉船里，先回海岸去沉船")
	elif not Global.coast_lighthouse_lit:
		set_objective("点亮灯塔")
		set_tutorial("走到灯室中央，把透镜放回灯座")
	elif not Global.coast_beam_aligned:
		set_objective("返回海岸，校准三面铜镜")
		set_tutorial("崖顶、海蚀洞、沉船桅杆各有一面铜镜，只有击败守卫才能转动铜镜")
	elif not Global.coast_tide_key:
		set_objective("返回海岸，取得潮门钥匙")
		set_tutorial("只有击败高台上的守关怪物熔岩蛇蜥，才能取得潮门钥匙")
	else:
		set_objective("灯塔已点亮")
		set_tutorial("返回海岸，潮门已经打开")


func on_scene_process(_delta: float) -> void:
	if player == null:
		return
	var interact_text := "[%s]" % Settings.binding_text("interact")
	if player_in_zone(EXIT_ZONE):
		hud.call("show_interaction", "%s 离开灯塔" % interact_text)
		if Input.is_action_just_pressed("interact"):
			travel_to("res://scenes/maps/red_ash_coast_overworld.tscn", "lighthouse_exit")
		return
	if not Global.coast_lighthouse_guards_defeated and not Global.coast_lighthouse_lit and player.global_position.distance_to(Vector2(320, 200)) <= 46.0:
		hud.call("show_interaction", "围栏锁着：只有击败全部灯室守卫才能开启围栏")
		return

	if player.global_position.distance_to(PEDESTAL_POS) <= 48.0 and (Global.coast_lighthouse_guards_defeated or Global.coast_lighthouse_lit):
		if not Global.coast_lens_found:
			hud.call("show_interaction", "%s 检查灯室" % interact_text)
			if Input.is_action_just_pressed("interact"):
				hud.call("show_notice", "灯室里没有透镜，去沉船里找找")
			return
		if not Global.coast_lighthouse_lit:
			hud.call("show_interaction", "%s 放置透镜并点亮灯塔" % interact_text)
			if Input.is_action_just_pressed("interact"):
				_light_lighthouse()
			return
		hud.call("show_interaction", "灯塔已经点亮")
		return
	hud.call("clear_interaction")


func _light_lighthouse() -> void:
	if not Global.coast_lens_found or Global.coast_lighthouse_lit:
		return
	Global.coast_lighthouse_lit = true
	SaveGame.save_game("灯塔灯室")
	beam.visible = true
	beam.create_tween().tween_property(beam, "modulate:a", 1.0, 0.45).from(0.0)
	hud.call("show_dialog", "旁白", "灯塔重新亮起。海岸上还有三面铜镜需要校准，才能让光束贯通潮门。")
	_refresh_objective()
	Sfx.play("craft", 1.0, 1.5)


func on_after_revive() -> void:
	player.global_position = ENTRANCE
	_refresh_objective()
