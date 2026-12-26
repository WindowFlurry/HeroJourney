extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died
signal training_action(action_name: String)
@warning_ignore("unused_signal")
signal profession_skill_unlocked

const WEAPON_DATA := {
	"fist": {"name": "拳头", "damage": 4, "interval": 0.28, "reach": 20.0},
	"axe": {"name": "斧头", "damage": 10, "interval": 0.60, "reach": 36.0},
	"sword": {"name": "剑", "damage": 6, "interval": 0.45, "reach": 28.0},
}
const LEGACY_FOOTSTEP_ENABLED := false  # 暂时隐藏旧版单声脚步；step.mp3 与节点保留，可改回 true 回退。
const FOOTSTEP_AUDIO_SCRIPT: Script = preload("res://scenes/player/footstep_audio.gd")
const ATTACK_UPGRADE_CAP := 8
const SLOT_COUNT := 3
const CAMPFIRE_HEAL_RATE := 10.0
# 全局玩家基准数值：所有地图共用，场景不得各自覆写。
const BASE_MOVE_SPEED := 156.0
const RUN_SPEED_MULTIPLIER := 2.0
const BASE_DASH_SPEED := 390.0
const BASE_DASH_DURATION := 0.16
const BASE_DASH_DAMAGE := 6
const PROLOGUE_PROJECTILE: PackedScene = preload("res://scenes/prologue/prologue_projectile.tscn")
const OATH_FIRE_TRAIL_SCENE: PackedScene = preload("res://scenes/level/oath_fire_trail.tscn")
const OATH_BURST_SCENE: PackedScene = preload("res://scenes/level/oath_burst.tscn")
const CLASS_MODEL_SHEETS := {
	"warrior": preload("res://graphics/characters/player_warrior.png"),
	"ranger": preload("res://graphics/characters/player_ranger.png"),
	"mage": preload("res://graphics/characters/player_mage.png"),
}
const ACTOR_INK := preload("res://scenes/visual/actor_ink.tres")
const CLASS_FRAME_STAND_RIGHT := 0
const CLASS_FRAME_STAND_LEFT := 1
const CLASS_FRAME_ATTACK_RIGHT := 2
const CLASS_FRAME_ATTACK_LEFT := 3
const CLASS_FRAME_WALK_RIGHT_BASE := 4   # 4=左脚在前 5=过渡(并脚上浮) 6=右脚在前
const CLASS_FRAME_WALK_LEFT_BASE := 7    # 7=左脚在前 8=过渡(并脚上浮) 9=右脚在前（右朝向镜像）
const CLASS_FRAME_IDLE_BOB_RIGHT := 10   # 待机呼吸帧（参考原主角：脚不动，上半身下沉 1px）
const CLASS_FRAME_IDLE_BOB_LEFT := 11
const CLASS_FRAME_ATTACK2_RIGHT := 12    # 攻击第 2 帧：战士挥砍月牙 / 游侠松弦箭风 / 法师挥杖奥术弧
const CLASS_FRAME_ATTACK2_LEFT := 13
const CLASS_FRAME_ATTACK3_RIGHT := 14    # 攻击第 3 帧：三职业收势
const CLASS_FRAME_ATTACK3_LEFT := 15
const CLASS_FRAME_COUNT := 16
const CLASS_ATTACK_POSE_TIME := 0.32     # 无三帧时序配置时的兜底总时长
# 三职业攻击三帧时序（秒）：pose2=切入第 2 帧，pose3=切入第 3 帧，total=攻击姿态总时长。
const CLASS_ATTACK_TIMINGS := {
	"warrior": {"pose2": 0.12, "pose3": 0.32, "total": 0.40},
	"ranger": {"pose2": 0.10, "pose3": 0.26, "total": 0.34},
	"mage": {"pose2": 0.16, "pose3": 0.38, "total": 0.48},
}
const CLASS_WALK_STEP_TIME := 0.20
const CLASS_WALK_CYCLE := [0, 1, 2, 1]
const CLASS_IDLE_BOB_TIME := 0.30

const PROFESSION_DATA := {
	"warrior": {
		"name": "战士",
		"position": "近战、正面承伤与击退",
		"max_health": 12,
		"defense": 3,
		"weapon": "旧铁长剑",
		"weapon_item": "warrior_weapon",
		"damage": 11,
		"reach": 34.0,
		"attack_interval": 0.42,
		"skill": "破阵冲锋",
		"skill_cooldown": 5.0,
		"weapon_skill": "横斩",
		"ranged": false,
	},
	"ranger": {
		"name": "游侠",
		"position": "中距离、机动与持续输出",
		"max_health": 9,
		"defense": 2,
		"weapon": "猎弓",
		"weapon_item": "ranger_weapon",
		"damage": 7,
		"reach": 170.0,
		"attack_interval": 0.34,
		"skill": "战术翻滚",
		"skill_cooldown": 4.5,
		"weapon_skill": "三连射",
		"ranged": true,
	},
	"mage": {
		"name": "法师",
		"position": "远程、爆发与位移",
		"max_health": 8,
		"defense": 1,
		"weapon": "见习法杖",
		"weapon_item": "mage_weapon",
		"damage": 9,
		"reach": 150.0,
		"attack_interval": 0.52,
		"skill": "闪现",
		"skill_cooldown": 5.0,
		"weapon_skill": "蓄力法球",
		"ranged": true,
	},
}

@export var max_health := 3
@export var invulnerable_time := 0.5
@export var pickup_radius := 40.0
@export var consumable_hold_time := 0.5
@export var potion_cooldown_time := 3.0
@export var mana_potion_cooldown_time := 3.0
@export var health_potion_restore := 5
@export var mana_potion_restore := 5.0
@export var dash_speed := BASE_DASH_SPEED
@export var dash_duration := BASE_DASH_DURATION
@export var dash_cooldown := 5.0
@export var dash_damage := BASE_DASH_DAMAGE
@export var dash_hit_radius := 16.0

@onready var move_state_machine: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/MoveStateMachine/playback")
@onready var tool_state_machine: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/ToolStateMachine/playback")
@onready var sprite: Sprite2D = $Sprite2D
@onready var class_sprite: Sprite2D = $ClassSprite
@onready var heal_aura: Sprite2D = $HealAura
@onready var heal_plus: Sprite2D = $HealPlus
@onready var skill_runtime: Node = $SkillRuntime

var direction: Vector2
var last_direction := Vector2.DOWN
var aim_direction := Vector2.DOWN
var ritual_direction := Vector2.ZERO
var ritual_offset := Vector2.ZERO
var mouse_direction := Vector2.DOWN
var speed := BASE_MOVE_SPEED
var health := 3
var attack_cooldown := 0.0
var invulnerable_timer := 0.0
var spawn_position: Vector2
var dead := false
var has_camp_key := false
var camp_key_granted := false
var attack_upgrades := 0
var defense := 1
var defense_cap := 5
var defense_step := 2
var defense_upgrades := 0
var armor_tier := 1
var has_axe := false
var has_sword := false
var current_weapon := "fist"
var equipped_weapon_item := ""
var selected_slot := 0
var slot_action_armed := true
var slot_hold_elapsed := 0.0
var slot_hold_consumed := false
var potion_cooldown_timer := 0.0
var mana_potion_cooldown_timer := 0.0
var knockback_timer := 0.0
var knockback_dir := Vector2.ZERO
var knockback_speed := 260.0
var shake_time := 0.0
var shake_strength := 0.0
var hitstop_active := false
var dash_timer := 0.0
var dash_cd_timer := 0.0
var dash_dir := Vector2.ZERO
var dash_hit := {}
var normal_collision_mask := 5
var normal_collision_layer := 2
var dash_trail_timer := 0.0
var heavy_timer := 0.0
var heavy_struck := false
var combo_timer := 0.0
var combo_strike_timer := 0.0
var combo_hits := 0
var profession := ""
var class_attack_pose_timer := 0.0
var class_attack_pose_total := 0.0
var class_attack_pose_right := true
var class_facing_right := true
var class_walk_timer := 0.0
var class_walk_step := -1
var class_idle_timer := 0.0
var class_idle_bob := false
var prologue_mode := false
var sailing_mode := false
var footstep_audio: Node
var warrior_fx := preload("res://scenes/player/warrior_skill_visuals.gd").new()
var ranged_fx := preload("res://scenes/player/ranged_skill_visuals.gd").new()
var input_locked := false
var weapon_skill_cd_timer := 0.0
var selected_quick_slot := 0
var base_armor_equipped := false
var mage_charge_timer := 0.0
var campfire_heal_accum := 0.0
var campfire_plus_timer := 0.0
var last_hit_from_boss := false
var holy_blessing_timer := 0.0
var holy_blessing_bonus := 0
var oath_next_arrow_pierce := 0.0
var oath_haste_timer := 0.0
var oath_counter_timer := 0.0
var oath_shield := 0
var oath_shield_cd := 0.0
var oath_kill_count := 0
var oath_next_fireball_bonus := false
var oath_fire_trail: Node2D


func _ready() -> void:
	normal_collision_mask = collision_mask
	normal_collision_layer = collision_layer
	health = max_health
	spawn_position = global_position
	aim_direction = last_direction
	mouse_direction = last_direction
	_reset_slot_selection()
	for node_name in ["AxeSound", "WalkSound"]:
		var snd := get_node_or_null("Sounds/" + node_name) as AudioStreamPlayer
		if snd != null:
			snd.bus = "SFX"
	footstep_audio = FOOTSTEP_AUDIO_SCRIPT.new()
	footstep_audio.name = "FootstepAudio"
	add_child(footstep_audio)
	warrior_fx.name = "WarriorSkills"
	add_child(warrior_fx)
	skill_runtime.connect("warrior_action", warrior_fx.play)
	ranged_fx.name = "RangedSkills"
	add_child(ranged_fx)
	skill_runtime.connect("ranged_action", ranged_fx.play)
	health_changed.emit(health, max_health)
	Global.enemy_killed.connect(_on_enemy_killed)
	Global.skill_state_changed.connect(_on_skill_state_changed)
	_apply_weapon_animations()
	var had_pending_save := not SaveGame.pending_player_data.is_empty()
	if had_pending_save:
		apply_save_data(SaveGame.pending_player_data)
		SaveGame.pending_player_data = {}
	if profession.is_empty() and not Global.profession.is_empty():
		profession = Global.profession
		_apply_profession_weapon()
		if not had_pending_save and PROFESSION_DATA.has(profession):
			var data: Dictionary = PROFESSION_DATA[profession]
			max_health = int(data["max_health"])
			health = max_health
			defense = int(data["defense"])
	if not profession.is_empty():
		Global.set_profession(profession, true)
		skill_runtime.call("initialize", profession)
	_apply_class_model()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_cancel_slot_hold()
		slot_action_armed = false


func _process(delta: float) -> void:
	if dead:
		return
	var to_mouse := get_global_mouse_position() - global_position
	if to_mouse.length() > 1.0:
		mouse_direction = to_mouse.normalized()
		aim_direction = _cardinal(mouse_direction)
	if input_locked and ritual_direction != Vector2.ZERO:
		aim_direction = ritual_direction
	_update_class_model(delta)
	if shake_time > 0.0:
		shake_time -= delta
		$Camera2D.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_strength
	elif $Camera2D.offset != Vector2.ZERO:
		$Camera2D.offset = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if dead:
		return
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
	if weapon_skill_cd_timer > 0.0:
		weapon_skill_cd_timer -= delta
	if holy_blessing_timer > 0.0:
		holy_blessing_timer = maxf(0.0, holy_blessing_timer - delta)
	if oath_next_arrow_pierce > 0.0:
		oath_next_arrow_pierce = maxf(0.0, oath_next_arrow_pierce - delta)
	if oath_haste_timer > 0.0:
		oath_haste_timer = maxf(0.0, oath_haste_timer - delta)
	if oath_counter_timer > 0.0:
		oath_counter_timer = maxf(0.0, oath_counter_timer - delta)
	if oath_shield_cd > 0.0:
		oath_shield_cd = maxf(0.0, oath_shield_cd - delta)
	if potion_cooldown_timer > 0.0:
		potion_cooldown_timer = maxf(0.0, potion_cooldown_timer - delta)
	if mana_potion_cooldown_timer > 0.0:
		mana_potion_cooldown_timer = maxf(0.0, mana_potion_cooldown_timer - delta)

	if input_locked:
		_cancel_slot_hold()
		slot_action_armed = false
		direction = Vector2.ZERO
		velocity = Vector2.ZERO
		animation()
		return
	if knockback_timer > 0.0:
		_cancel_slot_hold()
		knockback_timer -= delta
		velocity = knockback_dir * knockback_speed
		move_and_slide()
		animation()
		return
	if mage_charge_timer > 0.0:
		_cancel_slot_hold()
		mage_charge_timer -= delta
		direction = Vector2.ZERO
		velocity = Vector2.ZERO
		_set_model_modulate(Color(1.0, 0.5 + 0.3 * absf(sin(mage_charge_timer * 18.0)), 0.18))
		if mage_charge_timer <= 0.0:
			mage_charge_timer = 0.0
			_set_model_modulate(Color.WHITE)
			var fire_area := 1.20 if oath_next_fireball_bonus else 1.0
			_fire_prologue_projectile(
				mouse_direction, 24, 155.0, Color(1.0, 0.48, 0.16), 8.0, true, "orb",
				false, Global.has_oath("roland_mage"), fire_area
			)
			oath_next_fireball_bonus = false
			_shake_screen(2.0, 0.12)
		move_and_slide()
		animation()
		return

	direction = Input.get_vector("left", "right", "up", "down")
	if direction != Vector2.ZERO:
		last_direction = _cardinal(direction)

	if not profession.is_empty():
		if Input.is_action_just_pressed("weapon_1"):
			select_quick_slot(0)
		if Input.is_action_just_pressed("weapon_2"):
			select_quick_slot(1)
		if Input.is_action_just_pressed("weapon_3"):
			select_quick_slot(2)
		if Input.is_action_just_pressed("weapon_4"):
			select_quick_slot(3)
	else:
		if Input.is_action_just_pressed("weapon_1"):
			switch_weapon("fist")
		if Input.is_action_just_pressed("weapon_2"):
			switch_weapon("axe")
		if Input.is_action_just_pressed("weapon_3"):
			switch_weapon("sword")

	if dash_cd_timer > 0.0:
		dash_cd_timer -= delta
	for i in Global.SKILL_SLOT_COUNT:
		if Input.is_action_just_pressed("skill_%d" % (i + 1)):
			skill_runtime.call("cast_slot", i)
	if Input.is_action_just_pressed("dash"):
		_trigger_skill()
	if not profession.is_empty() and Input.is_action_just_pressed("weapon_skill"):
		skill_runtime.call("use_weapon_skill")
	if heavy_timer > 0.0:
		_cancel_slot_hold()
		_process_heavy(delta)
		move_and_slide()
		animation()
		return
	if combo_timer > 0.0:
		_cancel_slot_hold()
		_process_combo(delta)
		move_and_slide()
		animation()
		return
	if dash_timer > 0.0:
		_cancel_slot_hold()
		_process_dash(delta)
		move_and_slide()
		animation()
		return

	if Input.is_action_just_pressed("interact"):
		_pickup_nearby()
	_process_slot_action(delta)

	if LEGACY_FOOTSTEP_ENABLED:
		if direction and not sailing_mode:
			if not $Sounds/WalkSoundTimer.time_left:
				$Sounds/WalkSoundTimer.start()
		else:
			$Sounds/WalkSoundTimer.stop()
	elif footstep_audio != null:
		footstep_audio.call("update", delta, direction, Input.is_action_pressed("run"), global_position, sailing_mode)

	var current_speed := speed if sailing_mode else (speed * (RUN_SPEED_MULTIPLIER if Input.is_action_pressed("run") else 1.0))
	current_speed *= float(skill_runtime.call("get_move_speed_multiplier"))
	velocity = direction * current_speed
	move_and_slide()
	animation()


func animation() -> void:
	$AnimationTree.set("parameters/MoveStateMachine/move/blend_position", aim_direction)
	$AnimationTree.set("parameters/MoveStateMachine/idle/blend_position", aim_direction)
	if sailing_mode:
		move_state_machine.travel("idle")
		return
	if direction:
		move_state_machine.travel("move")
	else:
		move_state_machine.travel("idle")


func _attack() -> void:
	if sailing_mode:
		return
	if float(skill_runtime.get("cast_pause_remaining")) > 0.0:
		return
	if not profession.is_empty():
		_attack_as_profession()
		return
	var data: Dictionary = WEAPON_DATA[current_weapon]
	attack_cooldown = float(data["interval"])
	skill_runtime.call("note_combat_action")
	var reach := float(data["reach"])
	var damage := get_weapon_damage()
	var attack_dir := mouse_direction
	var visual_dir := aim_direction

	if current_weapon == "fist":
		# 无武器：用原“锄头”动画槽位承载拳头动作（14-15 帧）
		$AnimationTree.set("parameters/ToolStateMachine/hoe/blend_position", visual_dir)
		tool_state_machine.start("hoe")
	else:
		$AnimationTree.set("parameters/ToolStateMachine/axe/blend_position", visual_dir)
		tool_state_machine.start("axe")
	$AnimationTree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

	var hit_any := false
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		var enemy_node := enemy as Node2D
		if enemy_node == null or enemy_node.is_queued_for_deletion():
			continue
		var hit := false
		if enemy_node.has_method("is_hit_by_attack"):
			hit = bool(enemy_node.call("is_hit_by_attack", global_position, attack_dir, reach))
		else:
			var to_enemy: Vector2 = enemy_node.global_position - global_position
			hit = to_enemy.length() <= reach and to_enemy.dot(attack_dir) > 0.0
		if hit:
			hit = _has_attack_line_of_sight(global_position, _enemy_los_point(enemy_node))
		if hit:
			hit_any = true
			if enemy_node.has_method("take_damage_from"):
				enemy_node.call("take_damage_from", damage, global_position)
			else:
				enemy_node.call("take_damage", damage)

	# 命中优先：命中时挥击压低，挥空时保持正常音量。
	var swing_offset := -8.0 if hit_any else 0.0
	if current_weapon == "fist":
		Sfx.play("swing_fist", 1.0, swing_offset)
	elif current_weapon == "sword":
		Sfx.play("swing_sword", 1.0, swing_offset)
	else:
		Sfx.play("swing_axe", 1.0, swing_offset)
	if hit_any:
		var hit_id := "hit_blade"
		if current_weapon == "fist":
			hit_id = "hit_fist"
		elif current_weapon == "axe":
			hit_id = "hit_blunt"
		Sfx.play(hit_id)
		_shake_screen(1.7, 0.11)
		_hit_stop(0.05)


func _attack_as_profession() -> void:
	if sailing_mode:
		return
	var data: Dictionary = PROFESSION_DATA[profession]
	if profession == "mage" and not bool(skill_runtime.call("spend_mana", 1.0)):
		attack_cooldown = maxf(float(data["attack_interval"]), 0.3)
		_notice("法力不足")
		return
	var attack_damage := get_weapon_damage()
	var interval := float(data["attack_interval"]) * float(skill_runtime.call("get_attack_interval_multiplier"))
	if profession == "ranger" and Global.has_oath("ska_ranger") and oath_haste_timer > 0.0:
		interval *= 0.88
	attack_cooldown = interval
	skill_runtime.call("note_combat_action")
	_play_profession_attack_animation()
	training_action.emit("attack")
	if bool(data["ranged"]):
		var projectile_speed := 245.0 if profession == "ranger" else 185.0
		var color := Color(0.95, 0.82, 0.38) if profession == "ranger" else Color(0.55, 0.8, 1.0)
		var pierce := profession == "ranger" and oath_next_arrow_pierce > 0.0
		if profession == "ranger":
			pierce = pierce or bool(skill_runtime.call("consume_focus_full_pierce"))
		var area := 1.20 if oath_next_fireball_bonus else 1.0
		# 发射音与命中音由弹道负责，这里只播起手。
		Sfx.play("bow_release" if profession == "ranger" else "staff_cast")
		_fire_prologue_projectile(
			mouse_direction,
			attack_damage,
			projectile_speed,
			color,
			3.0,
			false,
			"arrow" if profession == "ranger" else "orb",
			pierce,
			false,
			area,
			"normal_attack",
		)
		if pierce:
			oath_next_arrow_pierce = 0.0
		oath_next_fireball_bonus = false
		return
	var counter := Global.has_oath("roland_warrior") and oath_counter_timer > 0.0
	var hit_any := _hit_enemies(float(data["reach"]), attack_damage, mouse_direction, 0.4 if counter else 0.0)
	skill_runtime.call("on_normal_attack", hit_any)
	Sfx.play("swing_sword", 1.0, -8.0 if hit_any else 0.0)
	if hit_any:
		Sfx.play("hit_blade")
		_shake_screen(2.0, 0.12)
		_hit_stop(0.05)
	if counter:
		oath_counter_timer = 0.0


func _play_profession_attack_animation() -> void:
	if profession in ["ranger", "mage"]:
		ranged_fx.action = &""
	if profession == "warrior" and warrior_fx.action == &"focus":
		warrior_fx.action = &""
	# 职业模型：攻击姿态朝向跟随实际攻击方向（左右二选一），与概念图一致。
	if absf(mouse_direction.x) > 0.01:
		class_attack_pose_right = mouse_direction.x > 0.0
	else:
		class_attack_pose_right = class_facing_right
	var timing: Dictionary = CLASS_ATTACK_TIMINGS.get(profession, {})
	var attack_total := float(timing.get("total", CLASS_ATTACK_POSE_TIME))
	class_attack_pose_timer = maxf(class_attack_pose_timer, attack_total)
	class_attack_pose_total = class_attack_pose_timer
	class_idle_timer = 0.0
	class_idle_bob = false
	_update_class_model_frame()
	if profession == "warrior":
		$AnimationTree.set("parameters/ToolStateMachine/axe/blend_position", aim_direction)
		tool_state_machine.start("axe")
	else:
		$AnimationTree.set("parameters/ToolStateMachine/hoe/blend_position", aim_direction)
		tool_state_machine.start("hoe")
	$AnimationTree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _fire_prologue_projectile(
	direction_value: Vector2,
	damage_value: int,
	speed_value: float,
	color: Color,
	radius: float,
	explode: bool = false,
	style: String = "orb",
	pierce: bool = false,
	split_on_impact: bool = false,
	area_scale: float = 1.0,
	source_skill_id: String = "",
) -> void:
	var projectile := PROLOGUE_PROJECTILE.instantiate() as Node2D
	if projectile == null:
		return
	get_parent().add_child(projectile)
	projectile.global_position = global_position + direction_value * 12.0
	projectile.call(
		"setup_friendly", direction_value, speed_value, damage_value, color, radius,
		explode, style, pierce, split_on_impact, area_scale
	)
	if not source_skill_id.is_empty() and skill_runtime != null:
		projectile.set_meta("skill_runtime", skill_runtime)
		projectile.set_meta("source_skill_id", source_skill_id)


func _use_selected_quick_action() -> void:
	var item_id := Global.hotbar[selected_quick_slot]
	if item_id.is_empty() or int(Global.hotbar_counts[selected_quick_slot]) <= 0:
		return
	if item_id == get_profession_weapon_item():
		_use_profession_weapon_skill()
	elif item_id == "potion":
		_use_potion(true)
	else:
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_notice", "%s不能直接使用" % str(Global.ITEM_NAMES.get(item_id, item_id)))


func cycle_slot(step: int) -> void:
	selected_slot = posmod(selected_slot + step, SLOT_COUNT)
	_cancel_slot_hold()
	if Input.is_action_pressed("action"):
		slot_action_armed = false


func _cancel_slot_hold() -> void:
	slot_hold_elapsed = 0.0
	slot_hold_consumed = false


func _reset_slot_selection() -> void:
	selected_slot = 0
	_cancel_slot_hold()
	slot_action_armed = not Input.is_action_pressed("action")


func get_consumable_hold_time() -> float:
	return consumable_hold_time * (0.85 if Global.has_oath("ska_survival") else 1.0)


func _use_selected_consumable() -> void:
	if selected_slot == 1:
		_use_potion(false)
	elif selected_slot == 2:
		_use_mana_potion()


func _slot_action_blocked() -> bool:
	if get_tree().paused:
		return true
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null:
		return false
	for property_name in ["dialog_active", "select_active", "character_open", "diary_open", "crafting_open", "death_open"]:
		if hud.get(property_name) == true:
			return true
	return false


func _process_slot_action(delta: float) -> void:
	if not Input.is_action_pressed("action"):
		slot_action_armed = true
		_cancel_slot_hold()
		return
	if _slot_action_blocked():
		slot_action_armed = false
		_cancel_slot_hold()
		return
	if not slot_action_armed:
		return
	if selected_slot == 0:
		if attack_cooldown <= 0.0:
			_attack()
		return
	if slot_hold_consumed:
		return
	slot_hold_elapsed += delta
	if slot_hold_elapsed >= get_consumable_hold_time():
		slot_hold_consumed = true
		_use_selected_consumable()


func _use_profession_weapon_skill() -> void:
	if sailing_mode:
		return
	if weapon_skill_cd_timer > 0.0 or dead or input_locked:
		return
	skill_runtime.call("note_combat_action")
	training_action.emit("weapon_skill")
	_play_profession_attack_animation()
	match profession:
		"warrior":
			weapon_skill_cd_timer = 4.2
			if _hit_enemies(46.0, 18, mouse_direction, 0.5):
				Sfx.play("hit_blade")
				_shake_screen(3.0, 0.18)
				_hit_stop(0.07)
		"ranger":
			weapon_skill_cd_timer = 3.5
			if Global.has_oath("roland_ranger"):
				for offset in [-0.24, -0.12, 0.0, 0.12, 0.24]:
					_fire_prologue_projectile(
						mouse_direction.rotated(offset),
						4,
						270.0,
						Color(0.95, 0.82, 0.38),
						3.0,
						false,
						"arrow",
					)
			else:
				for offset in [-0.16, 0.0, 0.16]:
					_fire_prologue_projectile(
						mouse_direction.rotated(offset),
						7,
						270.0,
						Color(0.95, 0.82, 0.38),
						3.0,
						false,
						"arrow",
					)
		"mage":
			weapon_skill_cd_timer = 5.0
			mage_charge_timer = 0.55
			class_attack_pose_timer = maxf(class_attack_pose_timer, 0.62)
			class_attack_pose_total = maxf(class_attack_pose_total, class_attack_pose_timer)
			Sfx.play("charge")
	if profession == "warrior":
		Sfx.play("swing_sword", 0.9)
	elif profession == "ranger":
		Sfx.play("bow_release", 0.9)
	else:
		Sfx.play("staff_cast", 0.9)
	_shake_screen(1.5, 0.1)


func _on_enemy_killed() -> void:
	dash_cd_timer = 0.0
	if Global.has_oath("moir_survival"):
		oath_kill_count += 1
		if oath_kill_count >= 6:
			oath_kill_count = 0
			heal_by(5)


func _on_skill_state_changed() -> void:
	if skill_runtime != null and not profession.is_empty():
		skill_runtime.call("refresh_loadout")


func _shake_screen(strength: float, duration: float) -> void:
	shake_strength = maxf(shake_strength, strength)
	shake_time = maxf(shake_time, duration)


func _hit_stop(duration: float) -> void:
	if hitstop_active:
		return
	hitstop_active = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	hitstop_active = false


func _start_dash() -> void:
	# 朝角色当前面朝的方向冲刺（面朝方向跟随鼠标），而不是移动输入方向
	dash_dir = mouse_direction
	if dash_dir == Vector2.ZERO:
		dash_dir = last_direction
	dash_timer = dash_duration
	dash_cd_timer = dash_cooldown
	dash_trail_timer = 0.0
	dash_hit.clear()
	# 冲刺期间只与墙体碰撞，穿过敌人。
	collision_layer = 0
	collision_mask = 1
	Sfx.play("dash")


func _trigger_skill() -> void:
	if not Global.profession_skill_unlocked:
		return
	if sailing_mode or dead or dash_cd_timer > 0.0 or dash_timer > 0.0 or heavy_timer > 0.0 or combo_timer > 0.0:
		return
	# 技能位移会临时改写 dash_speed；每次 Z 冲刺前恢复基础值，避免残留到下一次冲刺。
	dash_speed = BASE_DASH_SPEED
	dash_duration = BASE_DASH_DURATION
	dash_damage = BASE_DASH_DAMAGE
	if not profession.is_empty():
		match profession:
			"warrior":
				dash_damage = 15
				if Global.has_oath("ska_warrior"):
					dash_damage += 2
				dash_duration = 0.22
			"ranger":
				dash_damage = 0
				dash_duration = 0.26
			"mage":
				dash_damage = 0
				dash_duration = 0.13
		_start_dash()
		dash_cd_timer = get_skill_cooldown()
		if profession == "warrior" and Global.has_oath("moir_warrior"):
			_spawn_fire_trail()
		if profession == "ranger" and Global.has_oath("moir_ranger"):
			oath_next_arrow_pierce = 1.5
		if profession == "ranger" and Global.has_oath("ska_ranger"):
			oath_haste_timer = 1.5
		if profession == "mage" and Global.has_oath("ska_mage"):
			oath_next_fireball_bonus = true
		training_action.emit("skill")
		return
	match current_weapon:
		"fist":
			_start_dash()
		"axe":
			_start_heavy()
		"sword":
			_start_combo()


func get_skill_name() -> String:
	if not profession.is_empty():
		var skill_id := str(skill_runtime.call("get_slot_skill", 0))
		return SkillCatalog.skill_name(skill_id) if not skill_id.is_empty() else "空槽"
	match current_weapon:
		"axe":
			return "重击"
		"sword":
			return "连击"
	return "冲刺"


func get_weapon_skill_name() -> String:
	if not profession.is_empty():
		var skill_id := SkillCatalog.weapon_skill_for(get_equipped_weapon_item())
		return SkillCatalog.skill_name(skill_id) if not skill_id.is_empty() else ""
	return ""


func get_skill_cooldown() -> float:
	if not profession.is_empty():
		var cooldown := float(PROFESSION_DATA[profession]["skill_cooldown"])
		if profession == "warrior" and Global.has_oath("ska_warrior"):
			cooldown *= 0.88
		elif profession == "ranger" and Global.has_oath("ska_ranger"):
			cooldown *= 0.88
		elif profession == "mage" and Global.has_oath("ska_mage"):
			cooldown *= 0.88
		return cooldown
	return dash_cooldown if current_weapon == "fist" else 6.5


func _start_heavy() -> void:
	dash_cd_timer = get_skill_cooldown()
	heavy_timer = 0.45
	heavy_struck = false
	velocity = Vector2.ZERO
	Sfx.play("charge")


func _process_heavy(delta: float) -> void:
	heavy_timer -= delta
	velocity = Vector2.ZERO
	_set_model_modulate(Color(1.0, 0.65 + 0.25 * sin((0.45 - heavy_timer) * 18.0), 0.3))
	if heavy_timer <= 0.0:
		heavy_timer = 0.0
		_set_model_modulate(Color.WHITE)
		if not heavy_struck:
			heavy_struck = true
			_heavy_strike()


func _heavy_strike() -> void:
	move_and_collide(mouse_direction * 10.0)
	var data: Dictionary = WEAPON_DATA["axe"]
	var reach := float(data["reach"]) + 6.0
	var damage := maxi(1, int(round(get_weapon_damage() * 1.3)))
	_play_tool_attack()
	var hit_any := _hit_enemies(reach, damage, mouse_direction, 0.5)
	Sfx.play("swing_axe", 1.0, -8.0 if hit_any else 0.0)
	if hit_any:
		Sfx.play("hit_blunt")
		_shake_screen(3.5, 0.2)
		_hit_stop(0.09)


func _start_combo() -> void:
	dash_cd_timer = get_skill_cooldown()
	combo_timer = 0.78
	combo_strike_timer = 0.0
	combo_hits = 0
	velocity = Vector2.ZERO


func _process_combo(delta: float) -> void:
	combo_timer -= delta
	combo_strike_timer -= delta
	velocity = Vector2.ZERO
	if combo_strike_timer <= 0.0 and combo_hits < 3:
		combo_strike_timer = 0.22
		combo_hits += 1
		_combo_strike(combo_hits)
	if combo_timer <= 0.0:
		combo_timer = 0.0


func _combo_strike(index: int) -> void:
	move_and_collide(mouse_direction * 5.0)
	var data: Dictionary = WEAPON_DATA["sword"]
	var reach := float(data["reach"]) + (4.0 if index == 3 else 0.0)
	var mult := 1.0 if index == 3 else 0.7
	var damage := maxi(1, int(round(get_weapon_damage() * mult)))
	_play_tool_attack()
	var hit_any := _hit_enemies(reach, damage, mouse_direction)
	Sfx.play("swing_sword", 1.0, -8.0 if hit_any else 0.0)
	if hit_any:
		Sfx.play("hit_blade")
		_shake_screen(1.6, 0.08)
		_hit_stop(0.04)


func _play_tool_attack() -> void:
	$AnimationTree.set("parameters/ToolStateMachine/axe/blend_position", aim_direction)
	tool_state_machine.start("axe")
	$AnimationTree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _has_attack_line_of_sight(from: Vector2, to: Vector2) -> bool:
	if not is_inside_tree():
		return true
	var world := get_world_2d()
	if world == null:
		return true
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.collide_with_areas = false
	return world.direct_space_state.intersect_ray(query).is_empty()


func _enemy_los_point(enemy: Node2D) -> Vector2:
	if enemy.has_method("get_hit_boxes"):
		var boxes = enemy.call("get_hit_boxes")
		if boxes is Array and not boxes.is_empty():
			var idx: int = mini(1, boxes.size() - 1)
			var box = boxes[idx]
			if box is Dictionary:
				var rect = box.get("rect", null)
				if rect is Rect2 and (rect as Rect2).size != Vector2.ZERO:
					return (rect as Rect2).get_center()
	if enemy.get("is_boss") == true:
		return enemy.global_position + Vector2(0, -62)
	return enemy.global_position + Vector2(0, -12)


func _hit_enemies(reach: float, damage: int, dir: Vector2, stagger: float = 0.0) -> bool:
	var hit_any := false
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		var enemy_node := enemy as Node2D
		if enemy_node == null or enemy_node.is_queued_for_deletion():
			continue
		var hit := false
		var multiplier := 1.0
		if enemy_node.has_method("get_hit_info"):
			var info = enemy_node.call("get_hit_info", global_position, dir, reach)
			hit = bool(info.get("hit", false))
			multiplier = float(info.get("multiplier", 1.0))
		elif enemy_node.has_method("is_hit_by_attack"):
			hit = bool(enemy_node.call("is_hit_by_attack", global_position, dir, reach))
		else:
			var to_enemy: Vector2 = enemy_node.global_position - global_position
			hit = to_enemy.length() <= reach and to_enemy.dot(dir) > 0.0
		if hit and not _has_attack_line_of_sight(global_position, _enemy_los_point(enemy_node)):
			hit = false
		if hit:
			hit_any = true
			var final_damage := maxi(1, int(round(float(damage) * multiplier)))
			final_damage = int(skill_runtime.call("get_projectile_damage", "normal_attack", enemy_node, final_damage))
			if enemy_node.has_method("take_damage_from"):
				enemy_node.call("take_damage_from", final_damage, global_position)
			else:
				enemy_node.call("take_damage", final_damage)
			if stagger > 0.0 and enemy_node.has_method("apply_stagger"):
				enemy_node.call("apply_stagger", stagger)
	return hit_any


func _spawn_fire_trail() -> void:
	if oath_fire_trail != null and is_instance_valid(oath_fire_trail):
		oath_fire_trail.queue_free()
	var trail := OATH_FIRE_TRAIL_SCENE.instantiate() as Node2D
	if trail == null:
		return
	var host := get_tree().current_scene
	if host == null:
		host = get_parent()
	host.add_child(trail)
	trail.global_position = Vector2.ZERO
	trail.call("start", global_position)
	oath_fire_trail = trail


func _spawn_oath_burst(center: Vector2, radius: float, color: Color) -> void:
	var burst := OATH_BURST_SCENE.instantiate() as Node2D
	if burst == null:
		return
	var host := get_tree().current_scene
	if host == null:
		host = get_parent()
	host.add_child(burst)
	burst.global_position = center
	burst.call("setup", radius, color)


func _oath_area_damage(center: Vector2, amount: int, radius: float) -> void:
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		var enemy_node := enemy as Node2D
		if enemy_node == null or enemy_node.is_queued_for_deletion():
			continue
		var hit_center := enemy_node.global_position
		if enemy_node.get("is_boss") == true:
			hit_center += Vector2(0, -66)
		elif enemy_node.is_in_group("TrainingDummies"):
			hit_center += Vector2(0, -16)
		else:
			hit_center += Vector2(0, -11)
		if hit_center.distance_to(center) > radius + (24.0 if enemy_node.get("is_boss") == true else 4.0):
			continue
		if not _has_attack_line_of_sight(global_position, hit_center) or not _has_attack_line_of_sight(center, hit_center):
			continue
		if enemy_node.has_method("take_damage_from"):
			enemy_node.call("take_damage_from", amount, center)
		else:
			enemy_node.call("take_damage", amount)


func _process_dash(delta: float) -> void:
	dash_timer -= delta
	velocity = dash_dir * dash_speed
	dash_trail_timer -= delta
	if dash_trail_timer <= 0.0 and ranged_fx.action != &"roll":
		dash_trail_timer = 0.08 if warrior_fx.action == &"charge" else 0.035
		_spawn_dash_ghost()
	if oath_fire_trail != null and is_instance_valid(oath_fire_trail):
		oath_fire_trail.call("add_point", global_position)
	_dash_damage()
	if dash_timer <= 0.0:
		velocity = Vector2.ZERO
		collision_layer = normal_collision_layer
		collision_mask = normal_collision_mask
		dash_speed = BASE_DASH_SPEED
		dash_duration = BASE_DASH_DURATION
		dash_damage = BASE_DASH_DAMAGE
		invulnerable_timer = maxf(invulnerable_timer, 0.12)
		if profession == "mage" and Global.has_oath("moir_mage"):
			_oath_area_damage(global_position, 5, 34.0)
			_spawn_oath_burst(global_position, 34.0, Color(0.55, 0.8, 1.0, 0.9))


func _dash_damage() -> void:
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		var enemy_node := enemy as Node2D
		if enemy_node == null or enemy_node.is_queued_for_deletion():
			continue
		var id := enemy_node.get_instance_id()
		if dash_hit.has(id):
			continue
		var hit_center := enemy_node.global_position
		var is_boss_target: bool = enemy_node.get("is_boss") == true
		if enemy_node.is_in_group("TrainingDummies"):
			hit_center += Vector2(0, -16)
		elif is_boss_target:
			hit_center += Vector2(0, -66)
		else:
			hit_center += Vector2(0, -11)
		if hit_center.distance_to(global_position) > dash_hit_radius + (24.0 if is_boss_target else 3.0):
			continue
		if not _has_attack_line_of_sight(global_position, hit_center):
			continue
		dash_hit[id] = true
		if enemy_node.has_method("take_damage_from"):
			enemy_node.call("take_damage_from", dash_damage, global_position)
		else:
			enemy_node.call("take_damage", dash_damage)
		if dash_damage > 0:
			skill_runtime.call("note_combat_action")
		if profession == "warrior" and enemy_node.has_method("apply_stagger"):
			enemy_node.call("apply_stagger", 0.45)


func _spawn_dash_ghost() -> void:
	var source := _active_display_sprite()
	var ghost := source.duplicate() as Sprite2D
	if ghost == null:
		return
	var charging := warrior_fx.action == &"charge"
	ghost.modulate = Color(0.94, 0.84, 0.72, 0.23) if charging else Color(0.55, 0.8, 1.0, 0.45)
	ghost.z_index = source.z_index - 1 + (z_index if charging else 0)
	get_parent().add_child(ghost)
	ghost.global_position = source.global_position
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.12 if charging else 0.2)
	tween.tween_callback(ghost.queue_free)


func take_damage(amount: int, from_boss: bool = false) -> void:
	if dead or invulnerable_timer > 0.0 or dash_timer > 0.0 or _in_safe_zone():
		return
	skill_runtime.call("note_combat_action")
	if bool(skill_runtime.call("try_counter_block")):
		return
	last_hit_from_boss = from_boss
	# 固定点数伤害：普通攻击 1 点，Boss 重击 2 点；不再先减防御力，
	# 避免 2 点技能被防御削成 1 点。减伤被动按整数点向下取整（保底 1 点）。
	var multiplier := float(skill_runtime.call("get_damage_taken_multiplier"))
	var points := maxi(1, int(floor(float(amount) * multiplier)))
	var absorbed := 0
	if oath_shield > 0:
		absorbed = mini(oath_shield, points)
		oath_shield -= absorbed
		points -= absorbed
	var armor_absorbed := 0.0
	if points > 0:
		var armor_result: Dictionary = skill_runtime.call("absorb_player_damage", float(points))
		points = int(armor_result.get("hp", points))
		armor_absorbed = float(armor_result.get("absorbed", 0.0))
	if points <= 0:
		invulnerable_timer = invulnerable_time
		Sfx.play("hurt", 0.6, -4.0)
		Global.spawn_float_text(global_position + Vector2(0, -30), "护甲 -%d" % int(absorbed + armor_absorbed), Color(0.55, 0.82, 1.0), 8, 16.0, 0.6)
		_trigger_survival_oath()
		return
	var hp_damage := maxi(1, points)
	skill_runtime.call("on_player_damaged", hp_damage)
	health = maxi(health - hp_damage, 0)
	health_changed.emit(health, max_health)
	invulnerable_timer = invulnerable_time
	_flash_damage()
	Sfx.play("hurt", 1.0, -3.0)
	_shake_screen(2.2, 0.16)
	Global.spawn_float_text(global_position + Vector2(0, -30), "-%d  护甲-%d" % [hp_damage, int(armor_absorbed)], Color(0.62, 0.82, 1.0), 8, 16.0, 0.6)
	if Global.has_oath("roland_warrior") and health > 0:
		oath_counter_timer = 1.5
		_spawn_oath_burst(global_position, 22.0, Color(1.0, 0.38, 0.18, 0.9))
	_trigger_survival_oath()
	if health <= 0:
		_die()


func _trigger_survival_oath() -> void:
	var threshold := maxi(1, int(float(max_health) * 0.3))
	if Global.has_oath("roland_survival") and health > 0 and oath_shield_cd <= 0.0 and health <= threshold:
		oath_shield = 2
		oath_shield_cd = 60.0
		_spawn_oath_burst(global_position, 28.0, Color(0.55, 0.82, 1.0, 0.9))
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_notice", "铁壁触发：获得 2 点护盾", 1.8)


func _die() -> void:
	dead = true
	warrior_fx.reset()
	ranged_fx.reset()
	mage_charge_timer = 0.0
	knockback_timer = 0.0
	potion_cooldown_timer = 0.0
	mana_potion_cooldown_timer = 0.0
	_cancel_slot_hold()
	slot_action_armed = false
	oath_shield = 0
	oath_shield_cd = 0.0
	oath_counter_timer = 0.0
	oath_haste_timer = 0.0
	oath_next_arrow_pierce = 0.0
	oath_next_fireball_bonus = false
	if oath_fire_trail != null and is_instance_valid(oath_fire_trail):
		oath_fire_trail.queue_free()
	oath_fire_trail = null
	collision_layer = normal_collision_layer
	collision_mask = normal_collision_mask
	velocity = Vector2.ZERO
	shake_time = 0.0
	shake_strength = 0.0
	$Camera2D.offset = Vector2.ZERO
	died.emit()


func set_spawn_position(pos: Vector2) -> void:
	spawn_position = pos


func give_camp_key() -> void:
	has_camp_key = true
	camp_key_granted = true


func consume_camp_key() -> void:
	has_camp_key = false


func upgrade_attack() -> bool:
	if attack_upgrades >= ATTACK_UPGRADE_CAP:
		return false
	attack_upgrades += 1
	return true


func upgrade_defense() -> bool:
	if defense >= defense_cap:
		return false
	defense = mini(defense + defense_step, defense_cap)
	defense_upgrades += 1
	return true


func equip_axe() -> bool:
	if has_axe:
		return false
	has_axe = true
	switch_weapon("axe")
	return true


func equip_sword() -> bool:
	if has_sword:
		return false
	has_sword = true
	switch_weapon("sword")
	return true


func has_weapon(weapon: String) -> bool:
	match weapon:
		"fist":
			return true
		"axe":
			return has_axe
		"sword":
			return has_sword
	return false


func switch_weapon(weapon: String) -> bool:
	if heavy_timer > 0.0 or combo_timer > 0.0 or dash_timer > 0.0:
		return false
	if not WEAPON_DATA.has(weapon):
		return false
	var hud := get_tree().get_first_node_in_group("HUD")
	if not has_weapon(weapon):
		if hud != null:
			hud.call("show_notice", "还没有%s" % WEAPON_DATA[weapon]["name"])
		return false
	current_weapon = weapon
	_apply_weapon_animations()
	if hud != null:
		hud.call("_refresh_weapon_bar")
		hud.call("_refresh_stats")
	return true


func setup_profession(id: String, apply_stats: bool = true) -> bool:
	if not PROFESSION_DATA.has(id):
		return false
	profession = id
	mage_charge_timer = 0.0
	_reset_slot_selection()
	Global.set_profession(id, true)
	var data: Dictionary = PROFESSION_DATA[id]
	if apply_stats:
		max_health = int(data["max_health"])
		health = max_health
		defense = int(data["defense"])
		if base_armor_equipped:
			defense += 1
	current_weapon = "sword" if id == "warrior" else "axe"
	has_sword = id == "warrior"
	has_axe = id != "warrior"
	# 首次选职业/重选时优先装备已领取的本职业高阶武器；场景重入保留存档里已装备的武器与武器技能。
	var weapon_matches_profession := (
		SkillCatalog.is_known_weapon_item(equipped_weapon_item)
		and (
			equipped_weapon_item == get_profession_weapon_item()
			or WeaponForge.item_matches_profession(equipped_weapon_item, id)
		)
	)
	if apply_stats or not weapon_matches_profession:
		var forged_weapon := WeaponForge.get_owned_weapon_for_profession(id)
		equipped_weapon_item = forged_weapon if not forged_weapon.is_empty() else get_profession_weapon_item()
	skill_runtime.call("initialize", id)
	skill_runtime.call("refresh_weapon_skill")
	# 新手武器没有武器技能，序章不再要求无法执行的武器特技训练。
	if not has_weapon_skill():
		Global.tutorial_weapon_skill_done = true
	_apply_weapon_animations()
	_apply_class_model()
	health_changed.emit(health, max_health)
	return true


func _apply_profession_weapon() -> void:
	current_weapon = "sword" if profession == "warrior" else "axe"
	has_sword = profession == "warrior"
	has_axe = profession != "warrior"
	if equipped_weapon_item.is_empty():
		equipped_weapon_item = get_profession_weapon_item()
	_apply_weapon_animations()
	_apply_class_model()


func get_profession_name() -> String:
	if profession.is_empty() or not PROFESSION_DATA.has(profession):
		return "见习冒险者"
	return str(PROFESSION_DATA[profession]["name"])


func get_profession_weapon_item() -> String:
	if profession.is_empty() or not PROFESSION_DATA.has(profession):
		return ""
	return str(PROFESSION_DATA[profession]["weapon_item"])


func get_equipped_weapon_item() -> String:
	if not equipped_weapon_item.is_empty():
		return equipped_weapon_item
	return get_profession_weapon_item()


func set_equipped_weapon_item(item_id: String) -> bool:
	if not SkillCatalog.is_known_weapon_item(item_id):
		return false
	equipped_weapon_item = item_id
	skill_runtime.call("refresh_weapon_skill")
	return true


func has_weapon_skill() -> bool:
	return SkillCatalog.has_weapon_skill(get_equipped_weapon_item())


func apply_oath_stats(oath_id: String) -> void:
	if oath_id == "moir_risk":
		var reduction := maxi(1, int(round(float(max_health) * 0.08)))
		max_health = maxi(1, max_health - reduction)
		health = mini(health, max_health)
		health_changed.emit(health, max_health)
	elif oath_id == "ska_risk":
		defense = maxi(1, defense - 1)


func equip_base_armor() -> void:
	if base_armor_equipped:
		return
	base_armor_equipped = true
	defense += 1


func set_sailing_mode(enabled: bool) -> void:
	sailing_mode = enabled
	if enabled:
		$Sounds/WalkSoundTimer.stop()
		$Sounds/WalkSound.stop()
		$Sounds/AxeSound.stop()
		if footstep_audio != null:
			footstep_audio.call("reset")
		attack_cooldown = 0.0


func select_quick_slot(index: int) -> void:
	selected_quick_slot = clampi(index, 0, Global.HOTBAR_SIZE - 1)
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null and hud.has_method("refresh_quick_slots"):
		hud.call("refresh_quick_slots")


func cycle_quick_slot(direction_value: int) -> void:
	if profession.is_empty() or input_locked:
		return
	selected_quick_slot = posmod(selected_quick_slot + direction_value, Global.HOTBAR_SIZE)
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null and hud.has_method("refresh_quick_slots"):
		hud.call("refresh_quick_slots")


func _unhandled_input(event: InputEvent) -> void:
	if profession.is_empty() or input_locked or not event is InputEventMouseButton:
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
		cycle_quick_slot(-1)
		get_viewport().set_input_as_handled()
	elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		cycle_quick_slot(1)
		get_viewport().set_input_as_handled()


func get_weapon_damage() -> int:
	var blessing_bonus := holy_blessing_bonus if holy_blessing_timer > 0.0 else 0
	var oath_multiplier := 1.0
	if Global.has_oath("moir_risk"):
		oath_multiplier *= 1.10
	if Global.has_oath("ska_risk"):
		oath_multiplier *= 1.08
	if Global.has_oath("roland_risk") and health >= max_health:
		oath_multiplier *= 1.12
	if Global.has_oath("roland_warrior") and oath_counter_timer > 0.0:
		oath_multiplier *= 1.25
	if not profession.is_empty():
		var base := float(PROFESSION_DATA[profession]["damage"])
		return maxi(1, int(round(base * (1.0 + attack_upgrades * 0.1) * oath_multiplier)) + blessing_bonus)
	return maxi(1, int(round(float(get_weapon_damage_for_upgrades(attack_upgrades)) * oath_multiplier)) + blessing_bonus)


func apply_holy_blessing(duration: float = 60.0, bonus: int = 3) -> void:
	holy_blessing_timer = maxf(holy_blessing_timer, duration)
	holy_blessing_bonus = maxi(holy_blessing_bonus, bonus)


func get_weapon_damage_for_upgrades(upgrades: int) -> int:
	var base := float(WEAPON_DATA[current_weapon]["damage"])
	var raw := base * (1.0 + upgrades * 0.1)
	if current_weapon == "fist":
		return maxi(1, int(ceil(raw)))
	return maxi(1, int(round(raw)))


func get_weapon_base_damage() -> int:
	if not profession.is_empty():
		return int(PROFESSION_DATA[profession]["damage"])
	return int(WEAPON_DATA[current_weapon]["damage"])


func get_weapon_name() -> String:
	var equipped_item := get_equipped_weapon_item()
	if not equipped_item.is_empty() and Global.ITEM_NAMES.has(equipped_item):
		return str(Global.ITEM_NAMES[equipped_item])
	if not profession.is_empty():
		return str(PROFESSION_DATA[profession]["weapon"])
	return str(WEAPON_DATA[current_weapon]["name"])


func get_attack_upgrade_cap() -> int:
	return ATTACK_UPGRADE_CAP


func _apply_weapon_animations() -> void:
	var root := $AnimationTree.tree_root as AnimationNodeBlendTree
	if root == null:
		return
	var sm := root.get_node("ToolStateMachine") as AnimationNodeStateMachine
	if sm == null:
		return
	var bs := sm.get_node("axe") as AnimationNodeBlendSpace2D
	if bs == null:
		return
	var suffix := "sword" if current_weapon == "sword" else "axe"
	var names := [
		"%s_left" % suffix, "%s_down" % suffix, "%s_up" % suffix,
		"%s_left" % suffix, "%s_left" % suffix,
		"%s_right" % suffix, "%s_right" % suffix, "%s_right" % suffix,
	]
	for i in names.size():
		var node := bs.get_blend_point_node(i) as AnimationNodeAnimation
		if node != null:
			node.animation = StringName(names[i])


func equip_tier2_armor() -> bool:
	if armor_tier >= 2:
		return false
	armor_tier = 2
	defense_cap = 9
	defense = maxi(defense, 7)
	defense_upgrades = maxi(defense_upgrades, 2)
	return true


func _pickup_nearby() -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	for node in get_tree().get_nodes_in_group("Pickups"):
		var item := node as Node2D
		if item == null or item.global_position.distance_to(global_position) > pickup_radius:
			continue
		var item_id = item.get("item_id")
		if item_id != null and Global.is_item_full(str(item_id)):
			if hud != null:
				hud.call("show_notice", "%s已满（%d/%d）" % [Global.ITEM_NAMES.get(str(item_id), "道具"), Global.owned_item_count(str(item_id)), Global.item_cap(str(item_id))])
			continue
		item.call("collect")


func campfire_heal(delta: float) -> void:
	if dead:
		return
	if health >= max_health:
		campfire_heal_accum = 0.0
		return
	campfire_heal_accum += delta * CAMPFIRE_HEAL_RATE
	var amount := int(campfire_heal_accum)
	if amount > 0:
		campfire_heal_accum -= float(amount)
		health = mini(health + amount, max_health)
		health_changed.emit(health, max_health)
	campfire_plus_timer -= delta
	if campfire_plus_timer <= 0.0:
		campfire_plus_timer = 0.6
		_spawn_campfire_plus()


func campfire_heal_stop() -> void:
	campfire_heal_accum = 0.0
	campfire_plus_timer = 0.0


func _spawn_campfire_plus() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var plus := Sprite2D.new()
	plus.texture = heal_plus.texture
	plus.modulate = Color(0.45, 1.0, 0.55, 1.0)
	plus.z_index = 3
	get_parent().add_child(plus)
	plus.global_position = global_position + Vector2(randf_range(-6.0, 6.0), -16.0)
	var tween := plus.create_tween()
	tween.set_parallel(true)
	tween.tween_property(plus, "position:y", plus.position.y - 18.0, 0.7)
	tween.tween_property(plus, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(plus.queue_free)


func _use_potion(from_hotbar: bool = false) -> void:
	if dead or input_locked:
		return
	if health >= max_health:
		_notice("生命已满")
		return
	if potion_cooldown_timer > 0.0:
		_notice("血药冷却中 %.1f 秒" % potion_cooldown_timer)
		return
	if from_hotbar:
		if str(Global.hotbar[selected_quick_slot]) != "potion" or not Global.consume_hotbar_item(selected_quick_slot, 1):
			_notice("没有血药")
			return
	elif not _consume_potion_item("potion"):
		_notice("没有血药")
		return
	var potion_heal := health_potion_restore
	if Global.has_oath("ska_survival"):
		potion_heal = int(round(float(potion_heal) * 1.20))
	var healed := mini(health + potion_heal, max_health) - health
	health = mini(health + potion_heal, max_health)
	health_changed.emit(health, max_health)
	potion_cooldown_timer = potion_cooldown_time
	Global.spawn_float_text(global_position + Vector2(0, -30), "+%d" % healed, Color(0.5, 1.0, 0.6), 9, 16.0, 0.6)
	Sfx.play("heal")
	_show_heal_effect()


func _use_mana_potion() -> void:
	if dead or input_locked:
		return
	if profession.is_empty() or skill_runtime == null:
		_notice("尚未选择职业，无法使用法力药水")
		return
	var mana_max := float(skill_runtime.get("max_mana"))
	if mana_max <= 0.0:
		_notice("尚未选择职业，无法使用法力药水")
		return
	if float(skill_runtime.get("mana")) >= mana_max - 0.01:
		_notice("法力已满")
		return
	if mana_potion_cooldown_timer > 0.0:
		_notice("法力药水冷却中 %.1f 秒" % mana_potion_cooldown_timer)
		return
	if not _consume_potion_item("mana_potion"):
		_notice("没有法力药水")
		return
	var restore_amount := float(round(mana_potion_restore * (1.2 if Global.has_oath("ska_survival") else 1.0)))
	var restored := float(skill_runtime.call("restore_mana", restore_amount))
	mana_potion_cooldown_timer = mana_potion_cooldown_time
	Global.spawn_float_text(global_position + Vector2(0, -30), "+%d" % int(round(restored)), Color(0.45, 0.72, 1.0), 9, 16.0, 0.6)
	Sfx.play("heal", 1.35)
	_show_heal_effect(Color(0.35, 0.62, 1.0, 0.9), Color(0.6, 0.8, 1.0, 1.0))


func _consume_potion_item(item_id: String) -> bool:
	if item_id.is_empty():
		return false
	if int(Global.inventory.get(item_id, 0)) > 0:
		Global.remove_items({item_id: 1})
		return true
	for i in Global.HOTBAR_SIZE:
		if str(Global.hotbar[i]) == item_id and int(Global.hotbar_counts[i]) > 0:
			return Global.consume_hotbar_item(i, 1)
	return false


func _notice(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null and hud.has_method("show_notice"):
		hud.call("show_notice", text, 1.6)


func heal_by(amount: int) -> void:
	if dead or amount <= 0:
		return
	var before := health
	health = mini(health + amount, max_health)
	var healed := health - before
	if healed <= 0:
		return
	health_changed.emit(health, max_health)
	Global.spawn_float_text(
		global_position + Vector2(0, -30),
		"+%d" % healed,
		Color(0.5, 1.0, 0.6),
		9,
		16.0,
		0.6,
	)
	Sfx.play("heal")
	_show_heal_effect()


func _show_heal_effect(aura_color: Color = Color(0.35, 1.0, 0.45, 0.9), plus_color: Color = Color(0.55, 1.0, 0.55, 1.0)) -> void:
	heal_aura.visible = true
	heal_plus.visible = true
	heal_aura.modulate = aura_color
	heal_aura.scale = Vector2(1.8, 1.8)
	heal_plus.modulate = plus_color
	heal_plus.position = Vector2(0, -26)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(heal_aura, "modulate:a", 0.0, 0.8)
	tween.tween_property(heal_aura, "scale", Vector2(2.6, 2.6), 0.8)
	tween.tween_property(heal_plus, "position:y", -40.0, 0.8)
	tween.tween_property(heal_plus, "modulate:a", 0.0, 0.8)
	tween.chain().tween_callback(_hide_heal_effect)


func _hide_heal_effect() -> void:
	heal_aura.visible = false
	heal_plus.visible = false


func revive_at_camp() -> void:
	health = max_health
	mage_charge_timer = 0.0
	knockback_timer = 0.0
	potion_cooldown_timer = 0.0
	mana_potion_cooldown_timer = 0.0
	campfire_heal_stop()
	last_hit_from_boss = false
	global_position = spawn_position
	velocity = Vector2.ZERO
	invulnerable_timer = invulnerable_time
	dead = false
	health_changed.emit(health, max_health)
	skill_runtime.call("reset_combat_resources")
	selected_slot = 0
	_cancel_slot_hold()
	slot_action_armed = true
	if not prologue_mode:
		SaveGame.save_game("营地")


func ritual_pose(focus: Vector2, bow: float, lift: float) -> void:
	var side := signf(focus.x - global_position.x)
	ritual_direction = Vector2(side, 0) if side != 0 else _cardinal(focus - global_position)
	# Apply only the visual delta so changing class mid-ritual keeps both models aligned.
	var shift := Vector2(side * bow * 2, bow * 3 - lift * 5).round()
	for model in [sprite, class_sprite]:
		model.position += shift - ritual_offset
	ritual_offset = shift


func end_ritual_pose() -> void:
	for model in [sprite, class_sprite]:
		model.position -= ritual_offset
	ritual_offset = Vector2.ZERO
	ritual_direction = Vector2.ZERO


func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if locked:
		_cancel_slot_hold()
		slot_action_armed = false
		direction = Vector2.ZERO
		velocity = Vector2.ZERO


func apply_knockback(dir: Vector2, force_speed: float = 260.0, duration: float = 0.28) -> void:
	if dead or input_locked or dash_timer > 0.0 or dir == Vector2.ZERO:
		return
	knockback_dir = dir.normalized()
	knockback_speed = force_speed
	knockback_timer = duration


func get_save_data() -> Dictionary:
	return {
		"position": [spawn_position.x, spawn_position.y],
		"health": health,
		"max_health": max_health,
		"mana": float(skill_runtime.get("mana")),
		"has_axe": has_axe,
		"has_sword": has_sword,
		"current_weapon": current_weapon,
		"equipped_weapon_item": equipped_weapon_item,
		"attack_upgrades": attack_upgrades,
		"defense": defense,
		"defense_upgrades": defense_upgrades,
		"armor_tier": armor_tier,
		"has_camp_key": has_camp_key,
		"camp_key_granted": camp_key_granted,
		"profession": profession,
		"base_armor_equipped": base_armor_equipped,
		"selected_quick_slot": selected_quick_slot,
	}


func apply_save_data(data: Dictionary) -> void:
	var pos = data.get("position", [spawn_position.x, spawn_position.y])
	spawn_position = Vector2(float(pos[0]), float(pos[1]))
	global_position = spawn_position
	var saved_max_health := maxi(int(data.get("max_health", max_health)), 1)
	var saved_health := clampi(int(data.get("health", saved_max_health)), 1, saved_max_health)
	max_health = saved_max_health
	health = saved_health
	has_axe = bool(data.get("has_axe", false))
	has_sword = bool(data.get("has_sword", false))
	current_weapon = str(data.get("current_weapon", "fist"))
	var saved_weapon_item := str(data.get("equipped_weapon_item", ""))
	attack_upgrades = int(data.get("attack_upgrades", 0))
	defense = int(data.get("defense", 1))
	defense_upgrades = int(data.get("defense_upgrades", 0))
	armor_tier = int(data.get("armor_tier", 1))
	has_camp_key = bool(data.get("has_camp_key", false))
	camp_key_granted = bool(data.get("camp_key_granted", false))
	profession = str(data.get("profession", Global.profession))
	base_armor_equipped = bool(data.get("base_armor_equipped", false))
	selected_quick_slot = clampi(int(data.get("selected_quick_slot", 0)), 0, Global.HOTBAR_SIZE - 1)
	defense_cap = 9 if armor_tier >= 2 else 5
	if not profession.is_empty() and PROFESSION_DATA.has(profession):
		_apply_profession_weapon()
		# 迁移旧版本中被统一压成 3 血的职业存档，并保留已损失的生命点数。
		if saved_max_health <= 3:
			var target_max_health := int(PROFESSION_DATA[profession]["max_health"])
			if Global.has_oath("moir_risk"):
				var reduction := maxi(1, int(round(float(target_max_health) * 0.08)))
				target_max_health = maxi(1, target_max_health - reduction)
			var missing_health := maxi(saved_max_health - saved_health, 0)
			max_health = target_max_health
			health = maxi(1, target_max_health - missing_health)
	equipped_weapon_item = saved_weapon_item if SkillCatalog.is_known_weapon_item(saved_weapon_item) else get_profession_weapon_item()
	if not profession.is_empty():
		skill_runtime.call("initialize", profession)
		if data.has("mana"):
			var mana_max := float(skill_runtime.get("max_mana"))
			var saved_mana := clampf(float(data.get("mana", mana_max)), 0.0, mana_max)
			skill_runtime.set("mana", saved_mana)
			skill_runtime.emit_signal("mana_changed", saved_mana, mana_max)
		if not has_weapon_skill():
			Global.tutorial_weapon_skill_done = true
	if not has_weapon(current_weapon):
		current_weapon = "fist"
	_apply_weapon_animations()
	_reset_slot_selection()
	health_changed.emit(health, max_health)


func _heal_to_full() -> void:
	if dead:
		return
	health = max_health
	health_changed.emit(health, max_health)


func debug_set_health(value: int) -> void:
	if dead:
		return
	health = clampi(value, 1, max_health)
	health_changed.emit(health, max_health)


func _flash_damage() -> void:
	_set_model_modulate(Color(1.0, 0.35, 0.35))
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	tween.parallel().tween_property(class_sprite, "modulate", Color.WHITE, 0.2)


func _in_safe_zone() -> bool:
	for zone in get_tree().get_nodes_in_group("SafeZones"):
		if zone.has_method("contains_point") and bool(zone.call("contains_point", global_position)):
			return true
	return false


func _apply_class_model() -> void:
	warrior_fx.reset()
	ranged_fx.reset()
	if class_sprite == null:
		return
	if profession.is_empty() or not CLASS_MODEL_SHEETS.has(profession):
		class_sprite.visible = false
		class_sprite.texture = null
		class_attack_pose_timer = 0.0
		class_attack_pose_total = 0.0
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.material = ACTOR_INK
		sprite.visible = true
		return
	class_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	class_sprite.material = ACTOR_INK
	class_sprite.texture = CLASS_MODEL_SHEETS[profession]
	class_sprite.hframes = CLASS_FRAME_COUNT
	class_sprite.vframes = 1
	class_sprite.flip_h = false
	class_sprite.modulate = sprite.modulate
	class_sprite.visible = true
	sprite.visible = false
	class_attack_pose_timer = 0.0
	class_attack_pose_total = 0.0
	class_walk_timer = 0.0
	class_walk_step = -1
	class_idle_timer = 0.0
	class_idle_bob = false
	_update_class_model_frame()


func _update_class_model(delta: float) -> void:
	if class_sprite == null or not class_sprite.visible:
		return
	if profession == "warrior":
		warrior_fx.advance(delta, skill_runtime)
	elif profession in ["ranger", "mage"]:
		ranged_fx.advance(delta, skill_runtime)
	var attacking := class_attack_pose_timer > 0.0
	if attacking:
		class_attack_pose_timer = maxf(0.0, class_attack_pose_timer - delta)
	if aim_direction.x > 0.05:
		class_facing_right = true
	elif aim_direction.x < -0.05:
		class_facing_right = false
	elif absf(direction.x) > 0.05:
		class_facing_right = direction.x > 0.0
	if attacking:
		class_walk_step = -1
		class_walk_timer = 0.0
		class_idle_timer = 0.0
		class_idle_bob = false
	else:
		var moving := direction.length_squared() > 0.01 and not sailing_mode
		if moving:
			if class_walk_step < 0:
				class_walk_step = 0
			class_walk_timer += delta * (1.4 if Input.is_action_pressed("run") else 1.0)
			while class_walk_timer >= CLASS_WALK_STEP_TIME:
				class_walk_timer -= CLASS_WALK_STEP_TIME
				class_walk_step = (class_walk_step + 1) % CLASS_WALK_CYCLE.size()
			class_idle_timer = 0.0
			class_idle_bob = false
		else:
			class_walk_step = -1
			class_walk_timer = 0.0
			class_idle_timer += delta
			class_idle_bob = int(class_idle_timer / CLASS_IDLE_BOB_TIME) % 2 == 1
	_update_class_model_frame()


func _update_class_model_frame() -> void:
	if class_sprite == null or not class_sprite.visible:
		return
	if profession == "warrior":
		if warrior_fx.apply_pose():
			return
		if class_sprite.texture == warrior_fx.SHEET:
			class_sprite.texture = CLASS_MODEL_SHEETS[profession]
	elif profession in ["ranger", "mage"]:
		if ranged_fx.apply_pose():
			return
		if class_sprite.texture == ranged_fx.sheet:
			class_sprite.texture = CLASS_MODEL_SHEETS[profession]
	var frame_index := CLASS_FRAME_STAND_RIGHT if class_facing_right else CLASS_FRAME_STAND_LEFT
	if class_attack_pose_timer > 0.0:
		var timing: Dictionary = CLASS_ATTACK_TIMINGS.get(profession, {})
		if not timing.is_empty():
			var elapsed := class_attack_pose_total - class_attack_pose_timer
			if elapsed >= float(timing["pose3"]):
				frame_index = CLASS_FRAME_ATTACK3_RIGHT if class_attack_pose_right else CLASS_FRAME_ATTACK3_LEFT
			elif elapsed >= float(timing["pose2"]):
				frame_index = CLASS_FRAME_ATTACK2_RIGHT if class_attack_pose_right else CLASS_FRAME_ATTACK2_LEFT
			else:
				frame_index = CLASS_FRAME_ATTACK_RIGHT if class_attack_pose_right else CLASS_FRAME_ATTACK_LEFT
		else:
			frame_index = CLASS_FRAME_ATTACK_RIGHT if class_attack_pose_right else CLASS_FRAME_ATTACK_LEFT
	elif class_walk_step >= 0:
		var phase: int = int(CLASS_WALK_CYCLE[class_walk_step])
		frame_index = (CLASS_FRAME_WALK_RIGHT_BASE if class_facing_right else CLASS_FRAME_WALK_LEFT_BASE) + phase
	elif class_idle_bob:
		frame_index = CLASS_FRAME_IDLE_BOB_RIGHT if class_facing_right else CLASS_FRAME_IDLE_BOB_LEFT
	if class_sprite.frame != frame_index:
		class_sprite.frame = frame_index


func _set_model_modulate(color: Color) -> void:
	sprite.modulate = color
	if class_sprite != null:
		class_sprite.modulate = color


func _active_display_sprite() -> Sprite2D:
	if class_sprite != null and class_sprite.visible:
		return class_sprite
	return sprite


func get_class_model_texture() -> Texture2D:
	if not profession.is_empty() and CLASS_MODEL_SHEETS.has(profession):
		return CLASS_MODEL_SHEETS[profession]
	return null


func _cardinal(v: Vector2) -> Vector2:
	if v == Vector2.ZERO:
		return last_direction
	if absf(v.x) > absf(v.y):
		return Vector2(signf(v.x), 0.0)
	return Vector2(0.0, signf(v.y))


func _on_walk_sound_timer_timeout() -> void:
	if not LEGACY_FOOTSTEP_ENABLED or sailing_mode:
		return
	$Sounds/WalkSound.play()
