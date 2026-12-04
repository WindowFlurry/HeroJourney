extends "res://scenes/prologue/prologue_scene_base.gd"

const SPAWN := Vector2(520, 1500)
const ISLAND_CENTER := Vector2(520, 1200)
const ISLAND_RX := 700.0
const ISLAND_RY := 400.0
const FINAL_BOSS_NAME := "赤冠之龙 · 瓦洛斯"

const GROUND: Texture2D = preload("res://graphics/boss/final_island_ground.png")
const PILLAR: Texture2D = preload("res://graphics/boss/obsidian_pillar.png")
const SHARD: Texture2D = preload("res://graphics/boss/obsidian_shard.png")
const DRAGON_SKULL: Texture2D = preload("res://graphics/coast/dragon_skull.png")
const RIBCAGE: Texture2D = preload("res://graphics/coast/ribcage.png")
const LAVA_VENT: Texture2D = preload("res://graphics/coast/lava_vent.png")
const BRAZIER: Texture2D = preload("res://graphics/coast/brazier.png")
const DRAGONBONE: Texture2D = preload("res://graphics/coast/dragonbone.png")
const BONE_PILE: Texture2D = preload("res://graphics/coast/bone_pile.png")
const DEAD_TREE: Texture2D = preload("res://graphics/monastery/dead_tree.png")
const RUBBLE: Texture2D = preload("res://graphics/monastery/rubble.png")
const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")

var nest_notified := false


func on_scene_ready() -> void:
	QuestSystem.notify_area_entered("ember_crown_island")
	_build_island()
	resolve_spawn(SPAWN)
	player.set_spawn_position(SPAWN)
	set_objective("击败%s" % FINAL_BOSS_NAME)
	set_tutorial("最终决战 · 借黑曜石柱躲避爪击与龙焰")
	hud.call("show_banner", "烬冠岛 · 龙巢", "赤冠之龙瓦洛斯的最后一战", 3.0)
	hud.call("show_notice", "龙骨上的余温还没散。瓦洛斯就在黑曜石祭坛前。", 4.0)
	show_tip_later("最终决战", "利用黑曜石柱躲避爪击、龙焰和根刺。岛屿边缘有空气墙，瓦洛斯不会因距离回血。", 3.2)
	SaveGame.save_game("烬冠岛")


func on_scene_process(_delta: float) -> void:
	if not nest_notified and player != null and player.global_position.y >= 1300.0:
		nest_notified = true
		QuestSystem.notify_area_entered("dragon_nest")


func on_after_revive() -> void:
	player.global_position = SPAWN


func _build_island() -> void:
	var layers := get_node_or_null("Layers")
	if layers == null:
		layers = self
	var ground := Sprite2D.new()
	ground.texture = GROUND
	ground.position = ISLAND_CENTER
	ground.z_index = -2
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layers.add_child(ground)
	_build_outline_walls(layers)
	_build_cover(layers)
	_build_props(layers)


func _island_points(count: int = 72) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		var a := TAU * float(i) / float(count)
		var rx := ISLAND_RX + sin(a * 5.0) * 38.0
		var ry := ISLAND_RY + cos(a * 3.0) * 28.0
		points.append(ISLAND_CENTER + Vector2(cos(a) * rx, sin(a) * ry))
	return points


func _build_outline_walls(parent: Node) -> void:
	var points := _island_points()
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(a.distance_to(b) + 12.0, 16.0)
		shape.shape = rect
		body.add_child(shape)
		body.position = (a + b) * 0.5
		body.rotation = (b - a).angle()
		parent.add_child(body)


func _build_cover(parent: Node) -> void:
	for data in [
		[Vector2(255, 1360), PILLAR, 1.5],
		[Vector2(785, 1340), PILLAR, 1.45],
		[Vector2(330, 1040), PILLAR, 1.35],
		[Vector2(720, 1010), PILLAR, 1.4],
		[Vector2(185, 1190), SHARD, 1.4],
		[Vector2(855, 1210), SHARD, 1.5],
		[Vector2(405, 1470), SHARD, 1.2],
		[Vector2(640, 1450), SHARD, 1.25],
	]:
		_add_cover(parent, data[0], data[1], data[2])


func _add_cover(parent: Node, pos: Vector2, texture: Texture2D, sprite_scale: float) -> void:
	var size: Vector2 = texture.get_size() * sprite_scale * 0.9
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size.x, maxf(size.y * 0.45, 26.0))
	shape.shape = rect
	body.add_child(shape)
	body.position = pos
	parent.add_child(body)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.position = pos
	sprite.z_index = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)


func _build_props(parent: Node) -> void:
	_prop(parent, DRAGON_SKULL, Vector2(690, 1280), 1.25, false, Color(0.55, 0.42, 0.62))
	_prop(parent, RIBCAGE, Vector2(300, 1260), 1.2, true, Color(0.48, 0.38, 0.56))
	_prop(parent, DEAD_TREE, Vector2(155, 1050), 1.5, false, Color(0.55, 0.35, 0.55))
	_prop(parent, DEAD_TREE, Vector2(910, 1080), 1.3, true, Color(0.55, 0.35, 0.55))
	_prop(parent, BRAZIER, Vector2(395, 1050), 1.1, false, Color(1.0, 0.55, 0.3))
	_prop(parent, BRAZIER, Vector2(650, 1035), 1.1, true, Color(1.0, 0.55, 0.3))
	_prop(parent, LAVA_VENT, Vector2(255, 1500), 1.3, false, Color(0.8, 0.35, 0.3))
	_prop(parent, LAVA_VENT, Vector2(785, 1510), 1.2, true, Color(0.8, 0.35, 0.3))
	_prop(parent, DRAGONBONE, Vector2(610, 1530), 1.2, false, Color(0.5, 0.4, 0.55))
	_prop(parent, BONE_PILE, Vector2(430, 1540), 1.0, true, Color(0.5, 0.4, 0.55))
	_prop(parent, RUBBLE, Vector2(850, 1260), 1.1, false, Color(0.4, 0.32, 0.45))
	_prop(parent, DRAGONBONE, Vector2(700, 1460), 1.0, true, Color(0.5, 0.4, 0.55))
	_prop(parent, BONE_PILE, Vector2(300, 1510), 0.9, false, Color(0.5, 0.4, 0.55))
	_prop(parent, DEAD_TREE, Vector2(145, 1460), 1.1, true, Color(0.55, 0.35, 0.55))
	_prop(parent, RUBBLE, Vector2(900, 1450), 1.0, true, Color(0.4, 0.32, 0.45))
	_prop(parent, BRAZIER, Vector2(385, 1530), 1.0, false, Color(1.0, 0.55, 0.3))
	_prop(parent, BRAZIER, Vector2(655, 1530), 1.0, true, Color(1.0, 0.55, 0.3))
	var center_glow := Sprite2D.new()
	center_glow.texture = GLOW
	center_glow.modulate = Color(1.0, 0.18, 0.05, 0.22)
	center_glow.scale = Vector2(8.0, 5.0)
	center_glow.position = Vector2(520, 1200)
	center_glow.z_index = 1
	parent.add_child(center_glow)
	for pos in [Vector2(395, 1050), Vector2(650, 1035), Vector2(255, 1500), Vector2(785, 1510), Vector2(385, 1530), Vector2(655, 1530)]:
		var glow := Sprite2D.new()
		glow.texture = GLOW
		glow.modulate = Color(1.0, 0.28, 0.1, 0.28)
		glow.scale = Vector2(2.0, 2.0)
		glow.position = pos + Vector2(0, -12)
		glow.z_index = 1
		parent.add_child(glow)


func _prop(parent: Node, texture: Texture2D, pos: Vector2, sprite_scale: float, flip: bool, tint: Color = Color.WHITE) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = pos
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.flip_h = flip
	sprite.modulate = tint
	sprite.z_index = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
