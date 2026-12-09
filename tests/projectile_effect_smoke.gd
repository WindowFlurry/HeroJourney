extends Node2D

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/prologue/prologue_projectile.tscn")

var failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	var arrow := PROJECTILE_SCENE.instantiate() as Node2D
	add_child(arrow)
	arrow.global_position = Vector2(100, 100)
	arrow.call("setup_friendly", Vector2.RIGHT, 245.0, 7, Color(0.95, 0.82, 0.38), 3.0, false, "arrow")
	_check(str(arrow.get("projectile_style")) == "arrow", "wfz projectile configures arrow style")
	_check(is_equal_approx(float(arrow.rotation), -PI * 0.5), "wfz arrow faces its travel direction")
	_check(arrow.call("_get_skill_runtime") == null, "projectile safely handles missing skill runtime metadata")
	_check(str(arrow.call("_get_source_skill_id")).is_empty(), "projectile safely handles missing source skill metadata")
	arrow.queue_free()

	var orb := PROJECTILE_SCENE.instantiate() as Node2D
	add_child(orb)
	orb.global_position = Vector2(100, 140)
	orb.call("setup_friendly", Vector2.RIGHT, 185.0, 9, Color(0.55, 0.8, 1.0), 3.0, false, "orb")
	_check(str(orb.get("projectile_style")) == "orb", "wfz projectile configures orb style")
	_check((orb.get("projectile_color") as Color).b > 0.75, "wfz orb keeps mage color")
	await get_tree().process_frame

	if failures.is_empty():
		print("WFZ_PROJECTILE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("WFZ_PROJECTILE_SMOKE_FAIL: " + failure)
		print("WFZ_PROJECTILE_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
