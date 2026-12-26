extends "res://scenes/prologue/prologue_scene_base.gd"

const ENEMY_SCENE: PackedScene = preload("res://scenes/prologue/prologue_enemy.tscn")
const VILLAGE_SCENE := "res://scenes/level/game.tscn"
const TOWN_SCENE := "res://scenes/maps/route_110_overworld.tscn"

var gate_position := Vector2(735, 180)
var return_position := Vector2(55, 180)
# 与 east_gate_visuals 里返回门贴图的实际可见范围、城门的通行通道对齐。
const RETURN_GATE_ZONE := Rect2(4.0, 104.0, 96.0, 100.0)
const EAST_PASSAGE_ZONE := Rect2(650.0, 44.0, 132.0, 256.0)
var generation := 0
var current_wave := ""
var wave_remaining := 0
var dialog_context := ""
var gate_body: StaticBody2D


func on_scene_ready() -> void:
	show_map_title("灰杉村东门")
	for node in find_children("*", "StaticBody2D", true, false):
		var body := node as StaticBody2D
		if absf(body.position.x - 735.0) < 2.0 and body.position.y > 80.0 and body.position.y < 290.0:
			gate_body = body
			break
	resolve_spawn(Vector2(105, 180))
	player.set_spawn_position(Vector2(105, 180))
	hud.dialog_finished.connect(_on_dialog_finished)
	if Global.east_gate_cleared:
		open_gate()
		set_objective("前往白鹿镇")
		set_tutorial("沿东侧道路离开灰杉村")
	elif Global.village_attack_started:
		resume_assault()
	else:
		refresh_ready_objective()


func can_start_assault() -> bool:
	return (
		Global.gareth_talked
		and not Global.profession.is_empty()
		and Global.tutorial_weapon_skill_done
		and Global.prologue_chest_opened
	)


func refresh_ready_objective() -> void:
	if can_start_assault():
		set_objective("前往东门")
		set_tutorial("检查东门，准备迎击翼蜥")
	elif not Global.gareth_talked:
		set_objective("返回村庄，拜访加雷斯")
		set_tutorial("尚未获得出征许可")
	elif Global.profession.is_empty():
		set_objective("前往神谕山谷选择职业")
		set_tutorial("从灰杉村北门沿 101 · 神谕山径前往山谷")
	elif not Global.tutorial_weapon_skill_done:
		set_objective("返回灰杉村训练场")
		set_tutorial("在训练木桩旁完成普通攻击训练")
	else:
		set_objective("打开训练场东侧的新手补给箱")
		set_tutorial("补给尚未领取")


func start_assault() -> void:
	if Global.village_attack_started or not can_start_assault():
		return
	Global.village_attack_started = true
	generation += 1
	var active_generation := generation
	player.call("set_input_locked", true)
	hud.call("set_attack_tint", true)
	hud.call("show_banner", "灰杉村遇袭", "赤色龙焰照亮了东门", 1.7)
	show_tip_later("守村战", "两波翼蜥；第二波会出现精英。观察红橙色预警，及时走位，用普攻与职业被动反击。", 1.9)
	Sfx.play("danger", 0.7, 0.0)
	set_objective("击退第一波翼蜥")
	set_tutorial("观察红橙色预警，及时走位；用普攻与职业被动反击")
	await get_tree().create_timer(1.7, false).timeout
	if active_generation != generation or transitioning:
		return
	player.call("set_input_locked", false)
	spawn_wave_one(active_generation)


func resume_assault() -> void:
	generation += 1
	var active_generation := generation
	hud.call("set_attack_tint", true)
	if not Global.wave1_cleared:
		spawn_wave_one(active_generation)
	elif not Global.wave2_cleared:
		spawn_wave_two(active_generation)
	else:
		_finish_assault()


func spawn_wave_one(active_generation: int) -> void:
	current_wave = "wave1"
	wave_remaining = 3
	spawn_enemy("melee", Vector2(470, 115), active_generation)
	spawn_enemy("melee", Vector2(535, 247), active_generation)
	spawn_enemy("ranged", Vector2(575, 145), active_generation)
	set_objective("击退第一波翼蜥")
	set_tutorial("观察红橙色预警，及时走位；用普攻与职业被动反击")


func spawn_wave_two(active_generation: int) -> void:
	current_wave = "wave2"
	wave_remaining = 3
	spawn_enemy("melee", Vector2(455, 95), active_generation)
	spawn_enemy("melee", Vector2(590, 260), active_generation)
	spawn_enemy("elite", Vector2(605, 155), active_generation)
	set_objective("击退第二波翼蜥与精英")
	set_tutorial("精英翼蜥攻击前摇更长，注意闪避")


func spawn_enemy(kind: String, pos: Vector2, active_generation: int) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	enemy.call("configure", kind)
	enemy.position = pos
	enemy.add_to_group("PrologueCombatant")
	enemy.connect("died", _on_wave_enemy_died.bind(active_generation))
	objects.add_child(enemy)


func _on_wave_enemy_died(active_generation: int) -> void:
	if active_generation != generation or transitioning:
		return
	wave_remaining = maxi(wave_remaining - 1, 0)
	if wave_remaining > 0:
		return
	if current_wave == "wave1":
		Global.wave1_cleared = true
		if not bool(player.get("dead")):
			player.call("heal_by", maxi(1, ceili(float(player.get("max_health")) * 0.25)))
			SaveGame.save_game("灰杉村东门")
			hud.call("show_notice", "第一波已击退，恢复部分生命并自动保存", 2.4)
			hud.call("show_dialog", "旁白", "操作有问题按esc查看操作说明")
		current_wave = "transition"
		await get_tree().create_timer(0.9, false).timeout
		if active_generation == generation:
			spawn_wave_two(active_generation)
	elif current_wave == "wave2":
		Global.wave2_cleared = true
		current_wave = "transition"
		await get_tree().create_timer(1.1, false).timeout
		if active_generation == generation:
			_finish_assault()


func _finish_assault() -> void:
	if transitioning or Global.east_gate_cleared:
		return
	Global.east_gate_cleared = true
	Global.prologue_completed = true
	Global.profession_skill_unlocked = true
	Global.player_title = "初出茅庐"
	QuestSystem.sync_from_flags()
	player.call("set_input_locked", true)
	player.emit_signal("profession_skill_unlocked")
	if int(Global.inventory.get("silver_oath_sigil", 0)) <= 0:
		Global.add_item("silver_oath_sigil", 1)
	if int(Global.inventory.get("white_deer_letter", 0)) <= 0:
		Global.add_item("white_deer_letter", 1)
	Global.add_item("herb", 1)
	hud.call("show_banner", "东门守住了 · 职业试炼完成", "职业被动已生效；前往白鹿镇公会兑换主动技能", 2.8)
	Sfx.play("danger", 0.42, 0.0)
	open_gate()
	SaveGame.save_game("灰杉村东门")
	set_objective("前往白鹿镇")
	set_tutorial("沿东侧道路离开灰杉村")
	await get_tree().create_timer(2.8, false).timeout
	if transitioning:
		return
	hud.call("show_banner", "序章完成 · 初出茅庐", "银誓徽记与白鹿镇推荐信已收入行囊", 3.0)
	dialog_context = "victory"
	hud.call(
		"show_dialog",
		"加雷斯爵士",
		"这些翼蜥不是普通野兽。它们只是赤冠之龙的眼睛和爪牙。\n去白鹿镇找冒险者公会。告诉他们，银誓的封印已经破了。",
	)


func open_gate() -> void:
	if gate_body != null:
		for child in gate_body.get_children():
			if child is CollisionShape2D:
				child.set_deferred("disabled", true)


func _on_dialog_finished() -> void:
	if dialog_context == "victory":
		dialog_context = ""
		player.call("set_input_locked", false)
		if Global.east_gate_cleared:
			set_tutorial("沿东侧道路离开灰杉村，前往白鹿镇")


func on_scene_process(_delta: float) -> void:
	if Global.east_gate_cleared and player_in_zone(EAST_PASSAGE_ZONE):
		travel_to(TOWN_SCENE)
		return
	if can_start_assault() and not Global.village_attack_started and player.global_position.x >= 340.0:
		start_assault()
		return
	var can_return := not Global.village_attack_started or Global.east_gate_cleared
	if can_return and player_in_zone(RETURN_GATE_ZONE):
		hud.call("show_interaction", "[%s] 返回灰杉村" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			travel_to(VILLAGE_SCENE, "east_gate")
	else:
		hud.call("clear_interaction")


func _clear_combatants() -> void:
	for node in get_tree().get_nodes_in_group("PrologueCombatant"):
		if is_instance_valid(node):
			node.queue_free()


func on_after_revive() -> void:
	generation += 1
	_clear_combatants()
	player.global_position = Vector2(105, 180)
	if Global.village_attack_started and not Global.east_gate_cleared:
		var active_generation := generation
		if not Global.wave1_cleared:
			spawn_wave_one(active_generation)
		elif not Global.wave2_cleared:
			spawn_wave_two(active_generation)
		else:
			_finish_assault()
	else:
		refresh_ready_objective()

