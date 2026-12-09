extends Node


func _ready() -> void:
	await get_tree().process_frame
	Global.reset_state()
	Global.set_profession("mage", true)
	for skill_id in SkillCatalog.profession_skills("mage"):
		Global.learn_skill(skill_id, true)
	Global.set_skill_slot("mage", 0, "mage_blink")
	Global.set_skill_slot("mage", 1, "mage_charged_orb")
	Global.set_skill_slot("mage", 2, "mage_frost_nova")
	Global.set_skill_slot("mage", 3, "mage_fire_wall")
	var map := (load("res://scenes/maps/sacred_valley_overworld.tscn") as PackedScene).instantiate()
	add_child(map)
	await get_tree().create_timer(0.6).timeout
	var player := get_tree().get_first_node_in_group("Player")
	if player == null:
		push_error("SKILL_SCENE_SMOKE_FAIL player missing")
		get_tree().quit(1)
		return
	player.set("dead", false)
	player.set("input_locked", false)
	player.set("sailing_mode", false)
	var runtime = player.get_node_or_null("SkillRuntime")
	if runtime == null:
		push_error("SKILL_SCENE_SMOKE_FAIL runtime missing")
		get_tree().quit(1)
		return
	runtime.set("cast_pause_remaining", 0.0)
	runtime.get("cooldowns")[0] = 0.0
	if not bool(runtime.call("cast_slot", 0)):
		push_error("SKILL_SCENE_SMOKE_FAIL blink cast")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	print("SKILL_SCENE_SMOKE_OK")
	get_tree().quit()
