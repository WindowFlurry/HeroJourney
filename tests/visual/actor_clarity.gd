extends "res://tests/visual/capture_scene.gd"

# Fixed world-space cast on an existing map. Pass -- before for baseline capture.
const OUT := "res://docs/visual/captures/actors/"
const SETS := {
	"field": ["res://scenes/enemy/enemy.tscn", [0, 1, 2]],
	"gate": ["res://scenes/prologue/prologue_enemy.tscn", ["melee", "ranged", "elite"]],
	"abbey": ["res://scenes/monastery/monastery_enemy.tscn", ["mourner", "bone_gleaner", "ember_crown"]],
	"coast": ["res://scenes/coast/coast_enemy.tscn", ["ash_feather", "dragonfire_digger", "slag_skink", "ferry_strangler", "gamehound", "menhir_golem", "lava_span_basilisk", "cinder_falcon"]],
}
const BOSSES := ["boss/birch_mage", "monastery/still_sworn", "coast/ska", "boss/valos"]
var folder: String
var stage: Node2D
var failed := false
var geometry := {}


func _run() -> void:
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	folder = OUT + ("before/" if args.has("before") else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var g := root.get_node("Global")
	g.reset_state()
	g.birch_intro_seen = true
	g.profession = ""
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file("res://scenes/maps/birch_woodland_overworld.tscn") != OK:
		_restore_save()
		quit(1)
		return
	await scene_changed
	await create_timer(1.0).timeout
	var player := get_first_node_in_group("Player") as Node2D
	player.global_position = Vector2(85, -36)
	player.set_process(false)
	player.set_physics_process(false)
	var camera := player.get_node("Camera2D") as Camera2D
	camera.position_smoothing_enabled = false
	player.visible = false
	stage = Node2D.new()
	stage.position = player.global_position - Vector2(240, 135)
	stage.z_index = 35
	current_scene.add_child(stage)
	await process_frame
	for role in ["warrior", "ranger", "mage"]:
		player.call("setup_profession", role)
		var model := player.get_node("ClassSprite") as Sprite2D
		var row := ["warrior", "ranger", "mage"].find(role)
		for i in 8:
			var pose := model.duplicate() as Sprite2D
			pose.position += Vector2(62 + i * 51, 89 + row * 52)
			pose.frame = [0, 4, 5, 6, 2, 12, 14, 1][i]
			stage.add_child(pose)
	await _shot("classes")
	_clear_stage()
	if not args.has("classes"):
		player.visible = true
		player.call("_flash_damage")
		var active := player.get_node("ClassSprite") as Sprite2D
		failed = failed or active.modulate.g > 0.4
		await create_timer(0.3).timeout
		failed = failed or not active.modulate.is_equal_approx(Color.WHITE)
		print("DAMAGE_FLASH restored=", active.modulate.is_equal_approx(Color.WHITE))
		player.visible = false
		for group in SETS:
			var info: Array = SETS[group]
			var row := ["field", "gate", "abbey", "coast"].find(group)
			var index := 0
			for kind in info[1]:
				var unit := (load(info[0]) as PackedScene).instantiate() as Node2D
				if group == "field":
					unit.set("enemy_type", kind)
					unit.set("region_tier", index)
				else:
					unit.call("configure", kind)
				unit.position = Vector2(48 + index * 55, 45 + row * 62)
				if group == "abbey":
					unit.position = Vector2(278 + index * 64, 107)
				elif group == "coast":
					unit.position = Vector2(53 + (index % 4) * 117, 171 + (index / 4) * 79)
				_place(unit, group + str(index))
				index += 1
		await _shot("enemies")
		_clear_stage()
		for i in BOSSES.size():
			var unit := (load("res://scenes/" + BOSSES[i] + ".tscn") as PackedScene).instantiate() as Node2D
			unit.position = Vector2(127 + (i % 2) * 220, 204)
			_place(unit, BOSSES[i])
			if i == 0:
				unit.visible = true
			if i % 2 == 1:
				await _shot("boss_" + str(i))
				_clear_stage()
		var file := FileAccess.open(folder + "geometry.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(geometry, "\t", true, true))
		file.close()
		if not args.has("before") and FileAccess.file_exists(OUT + "before/geometry.json"):
			var same := FileAccess.get_sha256(OUT + "before/geometry.json") == FileAccess.get_sha256(folder + "geometry.json")
			print("GEOMETRY_IDENTICAL ", same, " actors=", geometry.size())
			failed = failed or not same
		await _npc_scenes()
	_restore_save()
	print("ACTOR_CAPTURE_FAILED" if failed else "ACTOR_CAPTURE_OK")
	quit(1 if failed else 0)


func _place(unit: Node2D, key: String) -> void:
	# Make random speed/tint variants reproducible without changing live actor stats.
	seed(1742)
	unit.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(unit)
	var body := []
	for node in unit.find_children("*", "CollisionShape2D", true, false):
		var collider := node as CollisionShape2D
		body.append([collider.position, collider.shape.get_rect(), collider.disabled])
	geometry[key] = [body, unit.call("get_hit_boxes") if unit.has_method("get_hit_boxes") else []]


func _npc_scenes() -> void:
	var g := root.get_node("Global")
	var samples := {
		"gareth": ["maps/grayfir_village_overworld", Vector2(426, 278), "npc_gareth.png"],
		"mira": ["town/guild_interior", Vector2(272, 178), "npc_mira.png"],
		"elaine": ["maps/oathbreak_abbey_overworld", Vector2(-166, 680), "npc_elaine_sheet.png"],
		"pilgrim": ["maps/red_ash_coast_overworld", Vector2(243, 1494), "pilgrim.png"],
	}
	for key in samples:
		var data: Array = samples[key]
		g.reset_state()
		g.prologue_intro_seen = true
		g.coast_intro_seen = true
		g.monastery_chest_opened = true
		g.monastery_right_seal = true
		g.profession = "" if key == "gareth" else "warrior"
		root.get_node("SaveGame").pending_player_data = {}
		if change_scene_to_file("res://scenes/" + str(data[0]) + ".tscn") != OK:
			failed = true
			return
		await scene_changed
		await create_timer(0.4).timeout
		var player := get_first_node_in_group("Player") as Node2D
		player.global_position = data[1]
		await create_timer(0.12).timeout
		var found := false
		for node in current_scene.find_children("*", "Sprite2D", true, false):
			var spr := node as Sprite2D
			if spr.is_visible_in_tree() and spr.texture != null and spr.texture.resource_path.get_file() == data[2]:
				found = true
				if folder.ends_with("after/"):
					failed = failed or spr.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST
					if key == "pilgrim":
						failed = failed or not spr.texture.resource_path.contains("assets/actors/")
					else:
						failed = failed or spr.material == null
		print("NPC_VISIBLE ", key, " ", found)
		failed = failed or not found
		await _shot(str(key))


func _clear_stage() -> void:
	for actor in stage.get_children():
		actor.free()


func _shot(label: String) -> void:
	_hide_game_ui()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := image.save_png(folder + label + ".png")
	print("ACTOR_SHOT ", label, " ", image.get_size(), " ", error_string(err))
	failed = failed or err != OK or image.get_size() != Vector2i(1920, 1080)
