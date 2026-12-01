extends Node2D

const ENTRANCE := Vector2(62, 154)

@onready var player = $Objects/Player
@onready var hud = $HUD


func _ready() -> void:
	Global.prologue_completed = true
	player.prologue_mode = true
	player.speed = 78.0
	if not Global.profession.is_empty():
		player.call("setup_profession", Global.profession, false)
	player.global_position = ENTRANCE
	player.set_spawn_position(ENTRANCE)
	hud.revive_requested.connect(_on_revive_requested)
	hud.call("show_banner", "白鹿镇", "序章 · 灰杉村的黎明 已完成", 2.8)
	hud.call("set_objective", "序章完成 · 白鹿镇已解锁")
	hud.call("show_tutorial", "存档点：白鹿镇")
	SaveGame.save_game("白鹿镇")


func _on_revive_requested() -> void:
	player.call("revive_at_camp")
	player.call("set_input_locked", false)
	SaveGame.save_game("白鹿镇")


