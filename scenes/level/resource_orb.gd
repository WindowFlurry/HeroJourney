extends Node2D

const MANA_ORB_TEX: Texture2D = preload("res://graphics/items/mana_orb.png")
const HEALTH_ORB_TEX: Texture2D = preload("res://graphics/items/health_orb.png")
const MANA_GLOW := Color(0.32, 0.78, 1.0, 0.9)
const HEALTH_GLOW := Color(1.0, 0.42, 0.32, 0.9)

@export var pickup_radius := 20.0
@export var magnet_radius := 72.0
@export var magnet_speed := 190.0
@export var spawn_grace := 0.18

var orb_kind := "mana"
var restore_amount := 2
var player: Node2D
var _clock := 0.0
var _grace := 0.0
var _absorbing := false

@onready var glow: Sprite2D = $Glow
@onready var icon: Sprite2D = $Icon


func _ready() -> void:
	add_to_group("ResourceOrbs")
	_grace = spawn_grace
	player = get_tree().get_first_node_in_group("Player") as Node2D
	_apply_visual()


func setup(kind: String, amount: int) -> void:
	orb_kind = kind
	restore_amount = maxi(amount, 1)
	if is_node_ready():
		_apply_visual()


func _apply_visual() -> void:
	if glow == null or icon == null:
		return
	var is_health := orb_kind == "health"
	icon.texture = HEALTH_ORB_TEX if is_health else MANA_ORB_TEX
	glow.modulate = HEALTH_GLOW if is_health else MANA_GLOW
	glow.scale = Vector2(0.38, 0.38)


func _process(delta: float) -> void:
	_clock += delta
	_grace = maxf(0.0, _grace - delta)
	icon.position.y = sin(_clock * 4.2) * 1.2
	var glow_color := HEALTH_GLOW if orb_kind == "health" else MANA_GLOW
	var pulse := 0.5 + 0.5 * sin(_clock * 5.0)
	glow.modulate = Color(glow_color.r, glow_color.g, glow_color.b, 0.72 + pulse * 0.22)
	glow.scale = Vector2.ONE * (0.36 + pulse * 0.05)
	if _absorbing:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if player == null or bool(player.get("dead")) or _grace > 0.0:
		return
	var target := player.global_position + Vector2(0, -10)
	var distance := global_position.distance_to(target)
	if distance <= pickup_radius:
		_absorb()
	elif distance <= magnet_radius:
		var pull := clampf(1.25 - distance / magnet_radius, 0.35, 1.0)
		global_position = global_position.move_toward(target, magnet_speed * pull * delta)


func _absorb() -> void:
	if _absorbing or player == null or not is_instance_valid(player):
		return
	_absorbing = true
	var restored := 0.0
	if orb_kind == "health":
		var before := int(player.get("health"))
		player.call("heal_by", restore_amount)
		restored = float(int(player.get("health")) - before)
		if restored > 0.0:
			Global.spawn_float_text(global_position + Vector2(0, -22), "+%d" % int(restored), Color(0.5, 1.0, 0.6), 9, 16.0, 0.6)
	else:
		var runtime = player.get_node_or_null("SkillRuntime")
		if runtime != null and runtime.has_method("restore_mana"):
			restored = float(runtime.call("restore_mana", float(restore_amount)))
			if restored > 0.5:
				Global.spawn_float_text(global_position + Vector2(0, -22), "+%d" % int(round(restored)), Color(0.45, 0.72, 1.0), 9, 16.0, 0.6)
	Sfx.play("pickup", 1.35 if orb_kind == "mana" else 1.05, -8.0)
	_maybe_show_intro()
	set_process(false)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.35, 1.35), 0.16)
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	tween.chain().tween_callback(queue_free)


func _maybe_show_intro() -> void:
	if Global.orb_intro_seen:
		return
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null or not hud.has_method("show_dialog"):
		return
	Global.orb_intro_seen = true
	hud.call(
		"show_dialog",
		"旁白",
		"击败怪物会掉落资源球，靠近即可自动吸收：\n蓝色法力球恢复 2 点法力，红色生命球恢复 2 点生命。\n普通怪必掉法力球，精英怪还会额外掉落生命球。",
	)
