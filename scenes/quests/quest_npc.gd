extends Node2D

@export var npc_id := ""
@export var display_name := ""
@export var label_text := ""
@export var tint := Color.WHITE
@export var sprite_texture: Texture2D
@export var interact_range := 44.0

var player
var hud
var was_near := false
var was_promotable := false
var marker: Label
var skill_exchange: Control

const SKILL_EXCHANGE_SCENE: PackedScene = preload("res://scenes/ui/skill_exchange.tscn")


func _ready() -> void:
	add_to_group("QuestNPCs")
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		if sprite_texture != null:
			sprite.texture = sprite_texture
		sprite.modulate = tint
		sprite.visible = npc_id not in ["profession_stone", "supply_chest"]
		if sprite.visible and sprite_texture != null:
			sprite.material = preload("res://scenes/visual/actor_ink.tres")
	marker = Label.new()
	marker.text = label_text if not label_text.is_empty() else display_name
	marker.position = Vector2(-58, -58)
	marker.size = Vector2(116, 16)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	marker.add_theme_font_override("font", font)
	marker.add_theme_font_size_override("font_size", 8)
	marker.add_theme_color_override("font_color", Color(1.0, 0.86, 0.52))
	marker.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.015))
	marker.add_theme_constant_override("outline_size", 3)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 20
	add_child(marker)
	queue_redraw()


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if hud == null or not is_instance_valid(hud):
		hud = get_tree().get_first_node_in_group("HUD")
	if player == null or hud == null:
		return
	var dialog_blocking := false
	if hud != null:
		if hud.has_method("dialog_blocks_input"):
			dialog_blocking = bool(hud.call("dialog_blocks_input"))
		else:
			dialog_blocking = bool(hud.get("dialog_active"))
	if dialog_blocking:
		if was_near:
			hud.call("clear_interaction")
			was_near = false
		return
	var story_turn_in := npc_id == "mira" and QuestSystem.town_goal() in [
		QuestSystem.TownGoal.REGISTER, QuestSystem.TownGoal.REPORT, QuestSystem.TownGoal.EPILOGUE,
	]
	var promotable := npc_id == "mira" and not story_turn_in and QuestSystem.is_promotion_available()
	if promotable != was_promotable:
		was_promotable = promotable
		if npc_id == "mira":
			marker.text = "★ 可晋升 · 公会接待员 米拉" if promotable else (label_text if not label_text.is_empty() else display_name)
			marker.add_theme_color_override("font_color", Color(1.0, 0.68, 0.16) if promotable else Color(1.0, 0.86, 0.52))
	var near: bool = player.global_position.distance_to(global_position) <= interact_range
	if near:
		var prompt := "与%s交谈" % display_name
		if npc_id == "profession_stone":
			prompt = "触摸职业石碑"
		elif npc_id == "supply_chest":
			prompt = "查看补给箱" if Global.prologue_chest_opened else "打开补给箱"
		elif npc_id == "mira" and promotable:
			prompt = "完成冒险者阶级晋升"
		elif npc_id == "mira" and Global.guild_registered:
			prompt = "交谈 · [%s] 技能兑换" % Settings.binding_text("skill_exchange")
		hud.call("show_interaction", "[%s] %s" % [Settings.binding_text("interact"), prompt])
		if npc_id == "mira" and Global.guild_registered and Input.is_action_just_pressed("skill_exchange"):
			_open_skill_exchange()
			was_near = true
			return
		if Input.is_action_just_pressed("interact"):
			QuestSystem.interact_with_npc(npc_id, hud)
		was_near = true
	elif was_near:
		hud.call("clear_interaction")
		was_near = false


func _open_skill_exchange() -> void:
	if skill_exchange == null or not is_instance_valid(skill_exchange):
		skill_exchange = SKILL_EXCHANGE_SCENE.instantiate()
		skill_exchange.z_index = 50
		if hud != null and is_instance_valid(hud):
			hud.add_child(skill_exchange)
		else:
			var scene := get_tree().current_scene
			if scene == null:
				scene = get_parent()
			scene.add_child(skill_exchange)
	skill_exchange.call("open", player)


func _draw() -> void:
	if npc_id == "profession_stone":
		draw_rect(Rect2(-17, -35, 34, 35), Color(0.34, 0.36, 0.4))
		draw_rect(Rect2(-21, -5, 42, 7), Color(0.2, 0.21, 0.24))
		draw_circle(Vector2(0, -21), 7.0, Color(0.45, 0.72, 1.0))
		draw_line(Vector2(-9, -21), Vector2(9, -21), Color(0.78, 0.9, 1.0), 2.0)
	elif npc_id == "supply_chest":
		draw_rect(Rect2(-20, -25, 40, 25), Color(0.42, 0.27, 0.12))
		draw_rect(Rect2(-22, -10, 44, 5), Color(0.85, 0.62, 0.2))
		draw_rect(Rect2(-4, -18, 8, 8), Color(1.0, 0.82, 0.35))
