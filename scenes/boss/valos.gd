extends "res://scenes/boss/boss.gd"

var quest_phase := 0


func _ready() -> void:
	if Global.valos_defeated:
		queue_free()
		return
	add_to_group("Enemies")
	player = get_tree().get_first_node_in_group("Player")
	arena_curtain = get_parent().get_node_or_null("ArenaCurtain")
	health = max_health
	reset_on_leave = false
	move_bounds = Rect2(282, 1046, 490, 364)
	_build_ui()
	_hide_glows()
	_set_frame(F_IDLE_A)
	if player != null and not player_connected:
		player.died.connect(_on_player_died)
		player_connected = true
	for child in ui_panel.get_children():
		if child is Label and str(child.text).contains("裂牙格鲁姆"):
			child.text = "赤冠之龙 · 瓦洛斯"


func _player_on_island() -> bool:
	if player == null:
		return false
	var p: Vector2 = player.global_position
	return p.x > 219.0 and p.x < 821.0 and p.y > 976.0 and p.y < 1459.0


func _activate() -> void:
	super._activate()
	if active and quest_phase < 1:
		quest_phase = 1
		QuestSystem.notify_final_boss_phase(1)
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_banner", "赤冠之龙 · 瓦洛斯", "第一阶段 · 赤冠苏醒", 2.4)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if dead or not active:
		return
	if quest_phase < 2 and health <= int(max_health * 0.45):
		quest_phase = 2
		QuestSystem.notify_final_boss_phase(2)
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_banner", "瓦洛斯 · 飞空阶段", "赤冠展开，誓约进入终局", 2.4)


func _die() -> void:
	if dead:
		return
	dead = true
	active = false
	state = "dying"
	remove_from_group("Enemies")
	_clear_warnings()
	_clear_effects()
	_clear_summons()
	_hide_ui()
	velocity = Vector2.ZERO
	health = 0
	Global.enemy_killed.emit()
	QuestSystem.notify_final_boss_defeated()
	Sfx.play("danger", 0.35, 0.0)
	Sfx.play("boss_death", 1.0, 0.0)
	for glow in [glow1, glow2, glow3]:
		glow.visible = true
		glow.modulate.a = 1.0
	death_fog.emitting = true
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		hud.call("show_banner", "赤冠之龙 · 瓦洛斯倒下了", "银誓的最后一枚火印正在熄灭", 3.2)
	var player_node := get_tree().get_first_node_in_group("Player")
	if player_node != null and player_node.has_method("set_input_locked"):
		player_node.call("set_input_locked", false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 2.0)
	tween.tween_callback(_finish_final)


func _finish_final() -> void:
	# 最终 Boss 倒下后回到白鹿镇，由米拉完成终章对话。
	Global.return_to_white_deer_town()
	queue_free()
