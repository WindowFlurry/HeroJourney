extends Node2D

## 临时验证入口：加载镇场景，交给 root 上的 _door_driver 驱动。
## 用法：godot --path . res://tests/guild_door_shot.tscn

func _ready() -> void:
	var town := (load("res://scenes/maps/white_deer_town_overworld.tscn") as PackedScene).instantiate()
	add_child(town)
	var driver := Node.new()
	driver.set_script(load("res://tests/_door_driver.gd"))
	get_tree().root.add_child.call_deferred(driver)
	driver.call_deferred("run", town)
