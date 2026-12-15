extends SceneTree

## 一次性烘焙工具：把运行时程序化搭的房间拍平进 scenes/town/guild_interior.tscn，
## 让编辑器 2D 视图里能直接拖节点。
##
## 用法：
##   1. 如需保留手调版本，先自行备份
##   2. Copy-Item scenes/town/guild_interior_skeleton.tscn scenes/town/guild_interior.tscn
##   3. godot --headless --path . -s res://tools/bake_guild_interior.gd
## 脚本会 build_room/_build_props/_build_lights，给节点起可读名字，再把 Objects 写进场景。

const TARGET := "res://scenes/town/guild_interior.tscn"

func _initialize() -> void:
	var scene := (load(TARGET) as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame

	var old_objects := scene.get_node_or_null("Objects") as Node2D
	if old_objects == null:
		push_error("没找到 Objects")
		quit(1)
		return
	if old_objects.get_child_count() <= 1:
		# 只有 Player 时说明是骨架场景，需要现搭
		scene.call("build_room")
		scene.call("_build_props")
		scene.call("_build_lights")
		await process_frame
		await process_frame

	# 搭建时挂在根上的 CanvasModulate 会被搬进 Objects 统一管理
	for child in scene.get_children():
		if child is CanvasModulate:
			scene.remove_child(child)
			child.queue_free()

	old_objects.name = "OldObjects"
	var objects := Node2D.new()
	objects.name = "Objects"
	objects.y_sort_enabled = true
	scene.add_child(objects)
	objects.owner = scene

	var skip := 0
	for child in old_objects.get_children():
		if child.name == "Player" or child.name == "RoomCamera":
			skip += 1
			continue
		var script := child.get_script() as Script
		if script != null and script.resource_path.ends_with("quest_npc.gd"):
			skip += 1
			continue
		old_objects.remove_child(child)
		objects.add_child(child)
		_set_owner(child, scene)

	var counts := {}
	for child in objects.get_children():
		child.name = _nice_name(child, counts)

	if objects.get_node_or_null("RoomTint") == null:
		var tint := CanvasModulate.new()
		tint.name = "RoomTint"
		tint.color = Color(0.94, 0.90, 0.83)
		objects.add_child(tint)
		tint.owner = scene

	for child in objects.get_children():
		if child is StaticBody2D:
			for sub in child.get_children():
				sub.name = "Shape"

	# 米拉：运行时会被 reparent 进 Objects，烘焙时会跳过，这里补回根节点
	if scene.get_node_or_null("MiraQuestNPC") == null:
		var mira := (load("res://scenes/quests/quest_npc.tscn") as PackedScene).instantiate()
		mira.name = "MiraQuestNPC"
		mira.set("position", Vector2(292, 126))
		mira.set("npc_id", "mira")
		mira.set("display_name", "米拉")
		mira.set("label_text", "公会接待员 米拉")
		mira.set("sprite_texture", load("res://graphics/characters/npc_mira.png"))
		mira.set("interact_range", 64.0)
		scene.add_child(mira)
		mira.owner = scene

	# 标记：场景里已有烘焙好的房间，运行时不再重复搭建
	if scene.get_node_or_null("BakedRoom") == null:
		var marker := Node.new()
		marker.name = "BakedRoom"
		scene.add_child(marker)
		marker.owner = scene

	old_objects.get_parent().remove_child(old_objects)
	old_objects.free()

	var packed := PackedScene.new()
	var err := packed.pack(scene)
	if err != OK:
		push_error("pack 失败: %s" % error_string(err))
		quit(1)
		return
	err = ResourceSaver.save(packed, TARGET)
	print("[bake] %s children=%d skip=%d" % [error_string(err), objects.get_child_count(), skip])
	print("[bake] names=", counts)
	quit()


func _nice_name(node: Node, counts: Dictionary) -> String:
	if node is PointLight2D and node.name != "":
		return node.name
	if node is CanvasModulate:
		return "RoomTint"
	var base := "Node"
	if node is ColorRect:
		base = "Backdrop" if (node as ColorRect).size == Vector2(640, 432) else "Band"
	elif node is Sprite2D:
		base = _tex_name((node as Sprite2D).texture)
		if base == "FloorRoom":
			base = "Floor"
		elif base == "Timber":
			base = "Beam"
	elif node is TileMapLayer:
		base = "Wall"
		var p := (node as TileMapLayer).position
		if p.y < 40.0:
			base = "WallTop"
		elif p.y > 200.0:
			base = "WallBottom"
		elif p.x < 20.0:
			base = "WallLeft"
		elif p.x > 400.0:
			base = "WallRight"
	elif node is StaticBody2D:
		base = "Blocker"
	elif node is Label:
		base = "Label_" + (node as Label).text.left(4)
	counts[base] = int(counts.get(base, 0)) + 1
	return "%s_%02d" % [base, counts[base]]


func _tex_name(tex: Texture2D) -> String:
	if tex == null:
		return "Sprite"
	return tex.resource_path.get_file().get_basename().to_pascal_case()


func _set_owner(node: Node, owner_node: Node) -> void:
	node.owner = owner_node
	for child in node.get_children():
		_set_owner(child, owner_node)
