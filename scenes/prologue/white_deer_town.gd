extends Node2D

const ENTRANCE := Vector2(62, 154)

@onready var player = $Objects/Player
@onready var hud = $HUD


func _ready() -> void:
	Global.prologue_completed = true
	player.prologue_mode = true
	if not Global.profession.is_empty():
		player.call("setup_profession", Global.profession, false)
	player.global_position = ENTRANCE
	player.set_spawn_position(ENTRANCE)
	hud.revive_requested.connect(_on_revive_requested)
	hud.call("show_map_title", "白鹿镇", 2.4)
	hud.call("set_objective", "序章完成 · 白鹿镇已解锁")
	hud.call("show_tutorial", "可在暂停菜单中手动保存")


func _on_revive_requested() -> void:
	player.call("revive_at_camp")
	player.call("set_input_locked", false)


