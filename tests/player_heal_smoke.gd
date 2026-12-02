extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")


func _ready() -> void:
	var player := PLAYER_SCENE.instantiate() as CharacterBody2D
	add_child(player)
	await get_tree().process_frame
	player.call("debug_set_health", 1)
	player.call("heal_by", 20)
	var heal_ok := int(player.get("health")) > 1
	player.call("debug_set_health", 40)
	player.call("campfire_heal", 0.5)
	var campfire_ok := int(player.get("health")) > 40
	player.call("apply_holy_blessing", 2.0, 3)
	var blessing_ok := float(player.get("holy_blessing_timer")) > 0.0
	player.call("apply_knockback", Vector2.RIGHT, 180.0, 0.12)
	var knockback_ok := float(player.get("knockback_timer")) > 0.0
	player.set("holy_blessing_timer", 0.0)
	player.set("holy_blessing_bonus", 0)
	player.call("setup_profession", "warrior", false)
	var base_damage := int(player.call("get_weapon_damage"))
	player.set("attack_upgrades", 2)
	var upgraded_damage := int(player.call("get_weapon_damage"))
	player.call("apply_holy_blessing", 2.0, 3)
	var blessed_damage := int(player.call("get_weapon_damage"))
	var scaling_ok := upgraded_damage > base_damage and blessed_damage > upgraded_damage
	Global.inventory["gland"] = 3
	player.set("prologue_mode", false)
	player.set("last_hit_from_boss", false)
	player.call("_die")
	var normal_drop_ok := int(Global.inventory.get("gland", 0)) == 2
	Global.inventory["gland"] = 3
	player.set("dead", false)
	player.set("last_hit_from_boss", true)
	player.call("_die")
	var boss_drop_ok := int(Global.inventory.get("gland", 0)) == 3
	if heal_ok and campfire_ok and blessing_ok and knockback_ok and scaling_ok and normal_drop_ok and boss_drop_ok:
		print("PLAYER_HEAL_AND_COMBAT_SMOKE_OK")
	else:
		push_error("PLAYER_HEAL_AND_COMBAT_SMOKE_FAIL heal=%s campfire=%s blessing=%s knockback=%s scaling=%s normal_drop=%s boss_drop=%s" % [
			heal_ok,
			campfire_ok,
			blessing_ok,
			knockback_ok,
			scaling_ok,
			normal_drop_ok,
			boss_drop_ok,
		])
	get_tree().quit()
