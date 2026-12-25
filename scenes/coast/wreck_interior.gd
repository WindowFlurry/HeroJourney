extends "res://scenes/prologue/prologue_scene_base.gd"

const FLOOR_ART := preload("res://scenes/visual/assets/tide/hold.png")
const LENS := preload("res://scenes/visual/assets/tide/hold_light.png")
const ENEMY_SCENE: PackedScene = preload("res://scenes/coast/coast_enemy.tscn")
const FENCE_GATE_SCENE: PackedScene = preload("res://scenes/coast/fence_gate.tscn")

const ENTRANCE := Vector2(320, 322)
const LENS_POS := Vector2(320, 140)
const EXIT_POS := Vector2(320, 386)
# South threshold and its two lanterns share the existing exit zone.
const EXIT_ZONE := Rect2(284.0, 330.0, 72.0, 72.0)

var lens_sprite: Sprite2D
var lens_gate: Node2D


func on_scene_ready() -> void:
	build_room()
	resolve_spawn(ENTRANCE, {"entrance": ENTRANCE})
	player.set_spawn_position(player.global_position)
	show_map_title("沉船内部")
	_build_props()
	_build_falcon()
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
	add_blocker(Rect2(80, 80, 480, 20))
	add_blocker(Rect2(80, 100, 20, 280))
	add_blocker(Rect2(540, 100, 20, 280))
	add_blocker(Rect2(80, 380, 220, 20))
	add_blocker(Rect2(340, 380, 220, 20))


func _build_props() -> void:
	lens_sprite = add_sprite(LENS, Vector2(320, 75))
	lens_sprite.z_index = 1
	lens_sprite.visible = not Global.coast_lens_found
	lens_gate = FENCE_GATE_SCENE.instantiate() as Node2D
	objects.add_child(lens_gate)
	lens_gate.call("setup", Vector2(320, 190), 440.0, 44.0, Global.coast_falcon_defeated, 0.0, true)


func _build_falcon() -> void:
	if Global.coast_lens_found or Global.coast_falcon_defeated:
		return
	var falcon := ENEMY_SCENE.instantiate() as Node2D
	falcon.call("configure", "cinder_falcon")
	falcon.position = Vector2(320, 300)
	objects.add_child(falcon)
	falcon.call("set_leash_rect", Rect2(120, 270, 400, 110))
	falcon.connect("died", _on_falcon_died)


func _on_falcon_died() -> void:
	if Global.coast_falcon_defeated:
		return
	Global.coast_falcon_defeated = true
	SaveGame.save_game("沉船内部")
	if lens_gate != null and is_instance_valid(lens_gate):
		lens_gate.call("open")
	hud.call("show_notice", "烬隼倒下了，透镜围栏打开，可以取得灯塔透镜了")
	_refresh_objective()
	Sfx.play("craft", 1.0, 1.5)


func _refresh_objective() -> void:
	if Global.coast_lens_found:
		set_objective("离开沉船")
		set_tutorial("透镜已经取走，从船尾的门返回海岸")
	elif Global.coast_falcon_defeated:
		set_objective("拾取灯塔透镜")
		set_tutorial("围栏已经打开，走进围栏拿取灯塔透镜")
	else:
		set_objective("击败船舱里的烬隼")
		set_tutorial("灯塔透镜就在围栏后面，只有击败守关怪物烬隼才能打开围栏并取得")


func on_scene_process(_delta: float) -> void:
	if player == null:
		return
	var interact_text := "[%s]" % Settings.binding_text("interact")
	if not Global.coast_lens_found and not Global.coast_falcon_defeated and player.global_position.distance_to(Vector2(320, 190)) <= 58.0:
		hud.call("show_interaction", "围栏锁着：只有击败守关怪物烬隼才能取得灯塔透镜")
		return
	if not Global.coast_lens_found and Global.coast_falcon_defeated and player.global_position.distance_to(LENS_POS) <= 38.0:
		hud.call("show_interaction", "%s 拾取灯塔透镜" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_pick_lens()
		return
	if player_in_zone(EXIT_ZONE):
		hud.call("show_interaction", "%s 离开沉船" % interact_text)
		if Input.is_action_just_pressed("interact"):
			travel_to("res://scenes/maps/red_ash_coast_overworld.tscn", "wreck_exit")
		return
	hud.call("clear_interaction")


func _pick_lens() -> void:
	if Global.coast_lens_found:
		return
	Global.coast_lens_found = true
	SaveGame.save_game("沉船内部")
	lens_sprite.visible = false
	hud.call("show_notice", "获得灯塔透镜，从船尾的门返回海岸")
	_refresh_objective()
	Sfx.play("craft", 1.0, 1.5)


func on_after_revive() -> void:
	player.global_position = ENTRANCE
	_refresh_objective()
