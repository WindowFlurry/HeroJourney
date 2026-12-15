extends Node2D

## 临时验证：公会室内 → 门洞 → 自动回到镇里。
## 用法：godot --path . res://tests/guild_exit_shot.tscn

func _ready() -> void:
	var guild := (load("res://scenes/town/guild_interior.tscn") as PackedScene).instantiate()
	add_child(guild)
	var driver := Node.new()
	driver.set_script(load("res://tests/_exit_driver.gd"))
	get_tree().root.add_child.call_deferred(driver)
	driver.call_deferred("run", guild)
