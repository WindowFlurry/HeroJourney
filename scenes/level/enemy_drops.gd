extends RefCounted

# 怪物不掉落素材和药水：普通怪必掉 1 个法力球并概率掉落生命球，精英必掉双球。
# 法力球与生命球为自动吸收资源，不进入背包。

const RESOURCE_ORB_SCENE: PackedScene = preload("res://scenes/level/resource_orb.tscn")
const MANA_ORB_AMOUNT := 10
const HEALTH_ORB_AMOUNT := 10
const MANA_ORB_OFFSET := Vector2(-8.0, -4.0)
const HEALTH_ORB_OFFSET := Vector2(8.0, -4.0)
const NORMAL_HEALTH_ORB_CHANCE := 0.10


static func spawn(parent: Node, origin: Vector2, _tier: int, elite: bool, normal_health_roll: float = -1.0) -> void:
	if parent == null:
		return
	_spawn_orb(parent, origin + MANA_ORB_OFFSET, "mana", MANA_ORB_AMOUNT)
	if elite:
		_spawn_orb(parent, origin + HEALTH_ORB_OFFSET, "health", HEALTH_ORB_AMOUNT)
		return
	var roll := normal_health_roll if normal_health_roll >= 0.0 else randf()
	if should_drop_normal_health_orb(roll):
		_spawn_orb(parent, origin + HEALTH_ORB_OFFSET, "health", HEALTH_ORB_AMOUNT)


static func should_drop_normal_health_orb(roll: float) -> bool:
	return roll >= 0.0 and roll < NORMAL_HEALTH_ORB_CHANCE


static func _spawn_orb(parent: Node, target: Vector2, kind: String, amount: int) -> void:
	var drop_pos := target
	if not is_finite(drop_pos.x) or not is_finite(drop_pos.y):
		return
	var reachable := Global.find_reachable_position(target, 24.0)
	if is_finite(reachable.x):
		drop_pos = reachable
	var orb := RESOURCE_ORB_SCENE.instantiate() as Node2D
	if orb == null:
		return
	parent.add_child(orb)
	orb.global_position = drop_pos
	orb.call("setup", kind, amount)
