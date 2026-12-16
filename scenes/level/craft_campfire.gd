extends Node2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var area: Area2D = $InteractArea

var player
var hud
var near := false
var t := 0.0


func _ready() -> void:
	hud = get_tree().get_first_node_in_group("HUD")
	player = get_tree().get_first_node_in_group("Player")
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		near = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		near = false
		if hud != null:
			hud.call("hide_hint")
		if player != null and player.has_method("campfire_heal_stop"):
			player.call("campfire_heal_stop")


func _process(delta: float) -> void:
	t += delta
	sprite.frame = int(t * 7.0) % 3
	if not near or get_tree().paused:
		return
	if player == null:
		player = get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("campfire_heal"):
		player.call("campfire_heal", delta)
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	if hud == null:
		return
	hud.call("show_hint", "按 %s 休整补给" % Settings.binding_text("interact"))
	if Input.is_action_just_pressed("interact"):
		_restock()


func _restock() -> void:
	var added := Global.restock_consumables()
	if int(added.get("potion", 0)) + int(added.get("mana_potion", 0)) > 0:
		hud.call("show_notice", "休整完毕：生命药水 ×%d、法力药水 ×%d" % [
			Global.owned_item_count("potion"),
			Global.owned_item_count("mana_potion"),
		], 2.2)
		Sfx.play("heal")
		SaveGame.save_game("营火休整")
	else:
		hud.call("show_notice", "药水已满", 1.6)
