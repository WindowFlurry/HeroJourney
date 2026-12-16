extends RefCounted

# 怪物不再掉落素材：普通怪必掉 1 个法力球，精英额外掉 1 个生命球。
# 法力球与生命球为自动吸收资源，不进入背包。

const RESOURCE_ORB_SCENE: PackedScene = preload("res://scenes/level/resource_orb.tscn")
const MANA_ORB_AMOUNT := 10
const HEALTH_ORB_AMOUNT := 10
const MANA_ORB_OFFSET := Vector2(-8.0, -4.0)
const HEALTH_ORB_OFFSET := Vector2(8.0, -4.0)


static func spawn(parent: Node, origin: Vector2, _tier: int, elite: bool) -> void:
	if parent == null:
		return
	_spawn_orb(parent, origin + MANA_ORB_OFFSET, "mana", MANA_ORB_AMOUNT)
	if elite:
		_spawn_orb(parent, origin + HEALTH_ORB_OFFSET, "health", HEALTH_ORB_AMOUNT)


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
