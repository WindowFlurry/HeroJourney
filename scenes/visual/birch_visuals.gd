extends Node2D

# 林地整图只替换显示，地块和碰撞继续用于寻路与交互。

const LIGHT_TEX: Texture2D = preload("res://graphics/camp/light_radial.png")
const POND_TEX := preload("res://scenes/visual/assets/birch/pond.png")
const FOG_TEX: Texture2D = preload("res://graphics/fx/fog_particle_light.png")
const GLOW_TEX: Texture2D = preload("res://graphics/fx/glow_white.png")
const DECOR_TEX: Texture2D = preload("res://graphics/tilesets/decoration.png")
const BIRCH_A := preload("res://scenes/visual/assets/birch/tree_0.png")
const BIRCH_B := preload("res://scenes/visual/assets/birch/tree_1.png")
const BIRCH_C := preload("res://scenes/visual/assets/birch/tree_2.png")
const BIRCH_D := preload("res://scenes/visual/assets/birch/tree_3.png")
const BIRCH_E := preload("res://scenes/visual/assets/birch/tree_4.png")
const STYLES := [BIRCH_A, BIRCH_B, BIRCH_C, BIRCH_D, BIRCH_E]
const FIRE := preload("res://scenes/visual/assets/birch/fire.png")
const KIT := preload("res://scenes/visual/atmosphere_kit.gd")
const BROKEN := preload("res://scenes/visual/assets/birch/bridge_broken.png")
const WHOLE := preload("res://scenes/visual/assets/birch/bridge_whole.png")
const WATER_GLINT := preload("res://scenes/visual/shaders/shore_glint.gdshader")
const FERN: Texture2D = preload("res://graphics/trees/white_birch/white_birch_fern.png")
const FLOWER: Texture2D = preload("res://graphics/trees/white_birch/white_birch_flower.png")
const SIGN: Texture2D = preload("res://graphics/trees/white_birch/white_birch_sign.png")
const TENT := preload("res://scenes/visual/assets/birch/tent.png")
const BARREL: Texture2D = preload("res://graphics/coast/barrel.png")
const CRATE := preload("res://scenes/visual/assets/birch/crate.png")
const LANTERN := preload("res://scenes/visual/assets/birch/lamp.png")
const SEA_ROCK: Texture2D = preload("res://graphics/coast/sea_rock.png")
const MOSSY_ROCK := preload("res://scenes/visual/assets/route_120/mossy_roadside_rock.png")
const DIRT_PATCH: Texture2D = preload("res://scenes/visual/assets/dirt_patch.png")
const SHORELINE: Texture2D = preload("res://scenes/visual/assets/shoreline.png")
const SPAWN_GROUND := preload("res://scenes/visual/assets/birch/woodland.png")
const GATE_CLOSED: Texture2D = preload("res://scenes/visual/assets/gate_birch_closed.png")
const GATE_OPEN: Texture2D = preload("res://scenes/visual/assets/gate_birch_open.png")
const COAST_BANK := preload("res://scenes/visual/assets/birch/bank.png")
const WATER_SHADER: Shader = preload("res://scenes/visual/shaders/water.gdshader")
const WATER_FLAT_SHADER: Shader = preload("res://scenes/visual/shaders/water_flat.gdshader")
const WATER_SURFACE_SHADER: Shader = preload("res://scenes/visual/shaders/water_surface.gdshader")
const WATER_SHEET: Texture2D = preload("res://scenes/visual/assets/water_sheet.png")

var layers: Node2D
var player: Node2D
var campfire_light: PointLight2D
var canopies: Array[Sprite2D] = []
var elapsed := 0.0


func _ready() -> void:
	layers = get_parent().get_node_or_null("Layers")
	player = get_tree().get_first_node_in_group("Player")
	_hide_brick_camp_floor()
	_clear_spawn_water()
	_remove_camp_gate()
	get_parent().get_node("Objects").child_entered_tree.connect(_tree_entered)
	call_deferred("_finish_forest")
	_add_spawn_ground()
	_add_spawn_pond()
	_add_campfire_light()
	_add_occluders()
	_add_camp_decor()
	_add_wild_decor()
	_build_camp_boundary()
	_add_air_walls()
	_add_coast_edge_details()
	_add_coast_bank()
	_add_atmosphere()
	_restyle_camp_gate()
	# The map script builds the return gate in its own _ready, after child
	# _ready; defer so the label exists when we restyle it.
	call_deferred("_dim_gate_label")


func _process(delta: float) -> void:
	elapsed += delta
	if is_instance_valid(player):
		var focus := player.global_position - Vector2(0, 10)
		for canopy in canopies:
			if not is_instance_valid(canopy):
				continue
			var local := focus - canopy.global_position
			var behind := absf(local.x) < 35 and local.y > -55 and local.y < 44
			canopy.self_modulate.a = move_toward(canopy.self_modulate.a, 0.32 if behind else 1.0, delta * 6.0)
	if campfire_light != null:
		campfire_light.energy = 1.55 * (0.93 + sin(elapsed * 11.0) * 0.045 + sin(elapsed * 17.0) * 0.025)


func _hide_brick_camp_floor() -> void:
	# 出生点地表由整张林地底图提供，原砖地的碰撞保持不变。
	if layers == null:
		return
	var camp_floor := layers.get_node_or_null("CampFloor")
	if camp_floor != null:
		camp_floor.visible = false


func _clear_spawn_water() -> void:
	# The rebuilt ground turns the old sea band into land. Remove the old water
	# cells (visual + collision) only inside the overlay so no invisible wall is
	# left in the middle of the new grass.
	if layers == null:
		return
	var rect := Rect2(-300, -350, 800, 500)
	for layer_name in ["WaterWorld", "CampMoat"]:
		var layer := layers.get_node_or_null(layer_name) as TileMapLayer
		if layer == null:
			continue
		for cell in layer.get_used_cells():
			if rect.has_point(layer.to_global(layer.map_to_local(cell))):
				layer.erase_cell(cell)


func _remove_camp_gate() -> void:
	var gate := get_parent().get_node_or_null("Objects/CampGate")
	if gate != null:
		gate.queue_free()
	var fence := layers.get_node_or_null("CampFence") as TileMapLayer
	if fence != null:
		fence.visible = false
		fence.collision_enabled = false


func _build_camp_boundary() -> void:
	if layers == null:
		return
	var boundary := Node2D.new()
	boundary.name = "CampBoundary"
	layers.add_child(boundary)
	var spots: Array[Vector2] = []
	for x in range(-170, 251, 32):
		spots.append(Vector2(x, -145))
	for y in range(-140, 31, 32):
		spots.append(Vector2(-175, y))
		spots.append(Vector2(255, y))
	# South posts frame the wide opening without blocking it.
	spots.append(Vector2(-165, 40))
	spots.append(Vector2(245, 40))
	for i in spots.size():
		var tex: Texture2D = STYLES[i % STYLES.size()]
		var p: Vector2 = spots[i]
		_contact_shadow(boundary, p, 1.4, 0.34)
		var tree := _sprite(tex, p + Vector2(0, 6), 1.0, 0)
		boundary.add_child(tree)
	# One continuous collision wall per side, hidden inside the tree line.
	_boundary_wall(boundary, Vector2(42, -145), Vector2(440, 10))
	_boundary_wall(boundary, Vector2(-175, -55), Vector2(10, 190))
	_boundary_wall(boundary, Vector2(255, -55), Vector2(10, 190))


func _add_air_walls() -> void:
	if layers == null:
		return
	var wall := Node2D.new()
	wall.name = "CampAirWalls"
	layers.add_child(wall)
	# Keep the player south of the camp; no looping around the tree line.
	_boundary_wall(wall, Vector2(100, -165), Vector2(3000, 20))
	_boundary_wall(wall, Vector2(-210, -55), Vector2(20, 220))
	_boundary_wall(wall, Vector2(300, -55), Vector2(20, 220))


func _boundary_wall(parent: Node2D, pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = pos
	body.add_child(shape)
	parent.add_child(body)


# Mirrors scenes/level/game.gd: EastLand is built in the parent's _ready, after
# this visual layer runs. Cells in EAST_RECT become land (except carve water).
const EAST_LAND_RECT := Rect2(560, 470, 760, 720)
const EAST_CARVE_COLS := [35, 36, 37]
const EAST_CARVE_ROWS := [29, 30, 31, 32, 33, 34, 41, 42, 43, 44, 60, 61, 62, 69, 70, 71, 72, 73]


func _in_east_carve(cell: Vector2i) -> bool:
	return EAST_CARVE_COLS.has(cell.x) and EAST_CARVE_ROWS.has(cell.y)


func _east_future_land(cell: Vector2i, water: TileMapLayer) -> bool:
	var start: Vector2i = water.local_to_map(EAST_LAND_RECT.position)
	var end: Vector2i = water.local_to_map(EAST_LAND_RECT.position + EAST_LAND_RECT.size)
	if cell.x < start.x or cell.x >= end.x or cell.y < start.y or cell.y >= end.y:
		return false
	return not _in_east_carve(cell)


func _add_coast_edge_details() -> void:
	if layers == null:
		return
	var water := layers.get_node_or_null("WaterWorld") as TileMapLayer
	var grass := layers.get_node_or_null("GrassLayer") as TileMapLayer
	var land := layers.get_node_or_null("LandExtension") as TileMapLayer
	if water == null or grass == null:
		return
	var coast := Node2D.new()
	coast.name = "CoastDetails"
	coast.z_index = 1
	add_child(coast)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var cells := water.get_used_cells()
	var placed := 0
	for i in range(0, cells.size(), 5):
		if placed >= 260:
			break
		var cell: Vector2i = cells[i]
		if _east_future_land(cell, water) or _in_east_carve(cell):
			continue
		var edge := false
		for d in dirs:
			if grass.get_cell_source_id(cell + d) != -1:
				edge = true
				break
			if land != null and land.get_cell_source_id(cell + d) != -1:
				edge = true
				break
		if not edge:
			continue
		var p: Vector2 = water.to_global(water.map_to_local(cell)) + Vector2(rng.randf_range(-10, 10), rng.randf_range(-6, 6))
		if rng.randf() < 0.55:
			coast.add_child(_sprite(SEA_ROCK, p, rng.randf_range(0.45, 0.75), 1))
		elif rng.randf() < 0.6:
			coast.add_child(_sprite(FERN, p, rng.randf_range(0.5, 0.8), 1))
		else:
			coast.add_child(_atlas_sprite(DECOR_TEX, Rect2(0, 16, 16, 16), p, rng.randf_range(0.5, 0.8)))
		placed += 1


func _add_coast_bank() -> void:
	if layers == null:
		return
	var water := layers.get_node_or_null("WaterWorld") as TileMapLayer
	var grass := layers.get_node_or_null("GrassLayer") as TileMapLayer
	var land := layers.get_node_or_null("LandExtension") as TileMapLayer
	var barren := layers.get_node_or_null("BarrenGround") as TileMapLayer
	var seam := layers.get_node_or_null("SeamCover") as TileMapLayer
	if water == null:
		return
	var bank := Node2D.new()
	bank.name = "CoastBank"
	bank.z_index = 1
	add_child(bank)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261211
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var placed := 0
	var bank_cells := {}
	for layer in [grass, land, barren, seam]:
		if layer == null:
			continue
		for cell in layer.get_used_cells():
			if placed >= 2600:
				break
			if _in_east_carve(cell):
				continue
			for d in dirs:
				var water_cell: Vector2i = cell + d
				if _east_future_land(water_cell, water):
					continue
				if not _in_east_carve(water_cell) and water.get_cell_source_id(water_cell) == -1:
					continue
				var p: Vector2 = layer.to_global(layer.map_to_local(cell))
				var tile := Sprite2D.new()
				tile.texture = COAST_BANK
				tile.centered = true
				tile.position = p
				tile.z_index = 1
				tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				bank.add_child(tile)
				bank_cells[cell] = true
				if rng.randf() < 0.55:
					var foam := Sprite2D.new()
					foam.texture = GLOW_TEX
					foam.centered = true
					foam.position = water.to_global(water.map_to_local(water_cell))
					foam.scale = Vector2(0.45, 0.45)
					foam.modulate = Color(0.68, 0.92, 0.96, 0.26)
					foam.z_index = 1
					bank.add_child(foam)
				placed += 1
				break
	# EastLand is created later by game.gd; still give the carved water inlets
	# a bank border on their eastern/southern land side.
	var start: Vector2i = water.local_to_map(EAST_LAND_RECT.position)
	var end: Vector2i = water.local_to_map(EAST_LAND_RECT.position + EAST_LAND_RECT.size)
	var east_bank := {}
	for y in range(start.y, end.y):
		for x in range(start.x, end.x):
			var c := Vector2i(x, y)
			if _in_east_carve(c) or bank_cells.has(c):
				continue
			for d in dirs:
				var nc: Vector2i = c + d
				if _in_east_carve(nc):
					east_bank[c] = nc
					break
	for c in east_bank.keys():
		var p: Vector2 = water.to_global(water.map_to_local(c))
		var tile := Sprite2D.new()
		tile.texture = COAST_BANK
		tile.centered = true
		tile.position = p
		tile.z_index = 1
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bank.add_child(tile)
		bank_cells[c] = true
		if rng.randf() < 0.55:
			var foam := Sprite2D.new()
			foam.texture = GLOW_TEX
			foam.centered = true
			foam.position = water.to_global(water.map_to_local(east_bank[c]))
			foam.scale = Vector2(0.45, 0.45)
			foam.modulate = Color(0.68, 0.92, 0.96, 0.26)
			foam.z_index = 1
			bank.add_child(foam)
	_add_coast_bank_walls(bank, bank_cells, water)


func _add_coast_bank_walls(bank: Node2D, cells: Dictionary, grid: TileMapLayer) -> void:
	# Boundary bank tiles are solid: the player stops at the inner edge of the
	# brown border instead of standing inside/under boundary blocks.
	if cells.is_empty():
		return
	var rows := {}
	for cell in cells.keys():
		var c: Vector2i = cell
		if not rows.has(c.y):
			rows[c.y] = []
		rows[c.y].append(c.x)
	var body := StaticBody2D.new()
	body.name = "CoastBankWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	bank.add_child(body)
	var cell_w: float = grid.tile_set.tile_size.x
	for y in rows.keys():
		var xs: Array = rows[y]
		xs.sort()
		var start: int = xs[0]
		var prev: int = xs[0]
		var idx := 1
		while idx <= xs.size():
			var cur: int = xs[idx] if idx < xs.size() else prev + 2
			if cur == prev + 1:
				prev = cur
				idx += 1
				continue
			var count := prev - start + 1
			var first_center: Vector2 = grid.to_global(grid.map_to_local(Vector2i(start, y)))
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(count * cell_w, cell_w)
			shape.shape = rect
			shape.position = first_center + Vector2((count - 1) * cell_w * 0.5, 0.0)
			body.add_child(shape)
			start = cur
			prev = cur
			idx += 1


func _add_spawn_ground() -> void:
	if layers == null:
		return
	var ground := Sprite2D.new()
	ground.name = "SpawnGround"
	ground.texture = SPAWN_GROUND
	ground.centered = false
	ground.position = Vector2(-656, -368)
	ground.z_index = -1
	var material := ShaderMaterial.new()
	material.shader = WATER_GLINT
	ground.material = material
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layers.add_child(ground)


func _add_spawn_pond() -> void:
	if layers == null:
		return
	var pond := Sprite2D.new()
	pond.name = "SpawnPond"
	pond.texture = POND_TEX
	pond.centered = true
	pond.position = Vector2(300, -130)
	pond.scale = Vector2(126.0 / POND_TEX.get_width(), 96.0 / POND_TEX.get_height())
	pond.z_index = 3
	pond.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("shimmer", 0.42)
	pond.material = mat
	layers.add_child(pond)

	# Visible pond edge doubles as a clear collision boundary.
	var body := StaticBody2D.new()
	body.name = "SpawnPondBank"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 56.0
	shape.shape = circle
	shape.position = Vector2(300, -130)
	body.add_child(shape)
	layers.add_child(body)


func _add_camp_ground() -> void:
	if layers == null:
		return
	var patch := Sprite2D.new()
	patch.name = "CampDirtPatch"
	patch.texture = DIRT_PATCH
	patch.centered = true
	patch.position = Vector2(120, -48)
	patch.scale = Vector2(0.9, 0.9)
	patch.modulate = Color(1.25, 1.15, 1.0, 0.85)
	patch.z_index = 0
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layers.add_child(patch)
	_contact_shadow(layers, Vector2(120, -49), 2.0, 0.42)


func _add_shoreline() -> void:
	if layers == null:
		return
	var shore := Sprite2D.new()
	shore.name = "CampShoreline"
	shore.texture = SHORELINE
	shore.centered = false
	shore.position = Vector2(-152, -98)
	shore.z_index = 0
	shore.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layers.add_child(shore)


func _add_water_sheet() -> void:
	if layers == null:
		return
	var sheet := Sprite2D.new()
	sheet.name = "CampWaterSheet"
	sheet.texture = WATER_SHEET
	sheet.centered = false
	sheet.position = Vector2(-160, -276)
	sheet.z_index = 1
	sheet.modulate = Color(1.25, 1.22, 1.15)
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SURFACE_SHADER
	sheet.material = mat
	layers.add_child(sheet)

	var moon := Sprite2D.new()
	moon.name = "MoonReflection"
	moon.texture = GLOW_TEX
	moon.centered = true
	moon.position = Vector2(160, -180)
	moon.scale = Vector2(1.1, 4.2)
	moon.modulate = Color(0.55, 0.72, 0.92, 0.12)
	moon.z_index = 2
	var moon_mat := CanvasItemMaterial.new()
	moon_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	moon.material = moon_mat
	layers.add_child(moon)

	var horizon := Sprite2D.new()
	horizon.name = "HorizonWarmth"
	horizon.texture = GLOW_TEX
	horizon.centered = true
	horizon.position = Vector2(110, -104)
	horizon.scale = Vector2(5.5, 0.55)
	horizon.modulate = Color(1.0, 0.58, 0.28, 0.10)
	horizon.z_index = 2
	var horizon_mat := CanvasItemMaterial.new()
	horizon_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	horizon.material = horizon_mat
	layers.add_child(horizon)


func _add_horizon_trees() -> void:
	if layers == null:
		return
	var i := 0
	for x in range(-150, 340, 42):
		var tex: Texture2D = [BIRCH_C, BIRCH_A, BIRCH_B][i % 3]
		var tree := _sprite(tex, Vector2(x, -93 + (i % 2) * 3), 0.72, 2)
		tree.modulate = Color(0.28, 0.35, 0.42)
		layers.add_child(tree)
		i += 1
	for x in [-140.0, -90.0, -20.0, 50.0, 110.0, 180.0, 240.0, 310.0]:
		var reed := _sprite(FERN, Vector2(x, -90.0), 0.85, 2)
		reed.modulate = Color(0.50, 0.60, 0.55)
		layers.add_child(reed)


func _finish_forest() -> void:
	# Keep the tile data and physics alive for pathfinding and interaction checks.
	for path in ["WaterWorld", "GrassLayer", "LandExtension", "BarrenGround", "EastLand", "DirtPath",
			"Pond", "SeamCover", "BossIsland/Ground", "SecondSafeHouse/Platform", "SecondSafeHouse/CampFloor"]:
		var layer := layers.get_node_or_null(path) as TileMapLayer
		if layer != null:
			layer.visible = false
	var rocks := layers.get_node("RockOutcrops") as TileMapLayer
	rocks.visible = false
	# Atlas (3, 0) starts each 2x2 outcrop; its solid footprint ends 6 px into the lower row.
	for cell in rocks.get_used_cells_by_id(0, Vector2i(3, 0)):
		var foot := rocks.to_global(rocks.map_to_local(cell) + Vector2(8, 14))
		layers.add_child(_sprite(MOSSY_ROCK, layers.to_local(foot), 1.0, 2))
	layers.get_node("BrokenBridge/Broken").texture = BROKEN
	layers.get_node("BrokenBridge/Repaired").texture = WHOLE
	for node in get_parent().get_node("Objects").get_children():
		if node.is_in_group("Trees") and not node.is_queued_for_deletion():
			_skin_tree(node, BIRCH_E, 13.0)


func _tree_entered(node: Node) -> void:
	if node.is_in_group("WhiteBirches"):
		call_deferred("_skin_tree", node, STYLES[clampi(node.get("style_index"), 0, 4)], 0.0)


func _skin_tree(tree: Node2D, texture: Texture2D, foot: float) -> void:
	if not is_instance_valid(tree) or tree.is_queued_for_deletion():
		return
	var sprite := tree.get_node("Sprite2D") as Sprite2D
	sprite.hframes = 1
	sprite.texture = texture
	# Cancel the visual scale only. The body retains its original collision transform.
	sprite.scale = Vector2.ONE / tree.scale
	sprite.position = Vector2(0, foot - 50.0 / tree.scale.y)
	canopies.append(sprite)


func _add_campfire_light() -> void:
	var campfire := get_parent().get_node_or_null("Objects/Campfire") as Node2D
	if campfire == null:
		return
	for path in ["Objects/Campfire/Sprite2D", "Objects/CraftCampfire/Sprite2D"]:
		var fire_sprite := get_parent().get_node(path) as Sprite2D
		fire_sprite.texture = FIRE
		fire_sprite.offset = Vector2(0, -13)
		fire_sprite.z_index = 5
	campfire_light = PointLight2D.new()
	campfire_light.name = "CampfireLight"
	campfire_light.texture = LIGHT_TEX
	campfire_light.texture_scale = 1.8
	campfire_light.color = Color(1.0, 0.32, 0.05)
	campfire_light.energy = 1.20
	campfire_light.shadow_enabled = true
	campfire_light.position = campfire.global_position + Vector2(0, -18)
	add_child(campfire_light)

	for pos in [Vector2(120, -59), Vector2(200, 1039)]:
		KIT.make_glow(self, pos, Color(2.3, 0.95, 0.12, 0.68), Vector2(3.2, 2.8), 6)
		KIT.make_glow(self, pos, Color(2.0, 1.3, 0.22, 0.64), Vector2(1.2, 1.3), 6)
	for pos in [Vector2(34, -103), Vector2(358, 1114), Vector2(153, 1005)]:
		KIT.make_glow(self, pos, Color(2.0, 1.0, 0.28, 0.45), Vector2(1.4, 1.2), 8)



func _add_occluders() -> void:
	if player != null:
		var player_occ := LightOccluder2D.new()
		player_occ.name = "PlayerOccluder"
		player_occ.position = Vector2(0, -13)
		player_occ.occluder = _rect_occluder(Vector2(10, 26))
		player.add_child(player_occ)
	# 只给营地篝火光照影响范围内最近的树挂遮挡体；玩家 1 + 树最多 19，总遮挡体 ≤20，
	# 与修道院 / 赤烬海岸保持同一性能预算。
	var campfire := get_parent().get_node_or_null("Objects/Campfire") as Node2D
	var focus_pos := campfire.global_position if campfire != null else Vector2(120, -48)
	var trees: Array[Node2D] = []
	for tree in get_tree().get_nodes_in_group("Trees"):
		if is_instance_valid(tree) and tree is Node2D:
			trees.append(tree as Node2D)
	trees.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(focus_pos) < b.global_position.distance_squared_to(focus_pos)
	)
	for i in mini(trees.size(), 19):
		var node := trees[i]
		var occ := LightOccluder2D.new()
		occ.position = Vector2(0, -19)
		occ.occluder = _rect_occluder(Vector2(7, 38))
		node.add_child(occ)


func _rect_occluder(size: Vector2) -> OccluderPolygon2D:
	var poly := OccluderPolygon2D.new()
	var hw := size.x * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, -size.y), Vector2(-hw, -size.y)
	])
	return poly


func _add_camp_decor() -> void:
	var camp := Node2D.new()
	camp.name = "CampDecor"
	camp.z_index = 2
	add_child(camp)
	camp.add_child(_sprite(TENT, Vector2(-97, 12), 1.0, 5))
	camp.add_child(_sprite(CRATE, Vector2(-16, 30), 1.0, 5))
	camp.add_child(_sprite(LANTERN, Vector2(352, 1149), 1.0, 4))
	camp.add_child(_sprite(LANTERN, Vector2(147, 1040), 1.0, 4))
	camp.add_child(_sprite(TENT, Vector2(1244, 1067), 1.0, 3))
	camp.add_child(_sprite(BARREL, Vector2(-52, 30), 1.0, 5))
	camp.add_child(_sprite(CRATE, Vector2(-32, 32), 1.0, 5))
	camp.add_child(_sprite(LANTERN, Vector2(28, -68), 1.0, 5))
	_contact_shadow(layers, Vector2(-112, 14), 1.8, 0.32)
	_contact_shadow(layers, Vector2(-42, 31), 1.0, 0.30)

	var lantern_light := PointLight2D.new()
	lantern_light.name = "LanternLight"
	lantern_light.texture = LIGHT_TEX
	lantern_light.texture_scale = 1.2
	lantern_light.position = Vector2(28, -82)
	lantern_light.color = Color(1.0, 0.62, 0.24)
	lantern_light.energy = 0.35
	lantern_light.shadow_enabled = false
	add_child(lantern_light)


func _add_wild_decor() -> void:
	var wild := Node2D.new()
	wild.name = "WildDecor"
	wild.z_index = 1
	add_child(wild)

	var camp_tree_spots := [
		Vector2(-150, -150), Vector2(-120, -90), Vector2(-175, -40),
		Vector2(-140, 10), Vector2(-95, 50), Vector2(-185, 55),
		Vector2(190, -150), Vector2(190, -90), Vector2(300, -205), Vector2(300, -40),
		Vector2(405, -160), Vector2(420, -95), Vector2(400, -30),
		Vector2(350, 20), Vector2(300, 45),
		Vector2(0, -185), Vector2(75, -195), Vector2(155, -180),
		Vector2(-220, -160), Vector2(-210, -70), Vector2(-230, 20), Vector2(-200, 80),
		Vector2(-100, -200), Vector2(-30, -205), Vector2(45, -200), Vector2(120, -195),
		Vector2(200, -200), Vector2(260, -200), Vector2(330, -200),
		Vector2(440, -120), Vector2(455, -30), Vector2(430, 60),
	]
	for i in camp_tree_spots.size():
		var tex: Texture2D = [BIRCH_D, BIRCH_B, BIRCH_A, BIRCH_C][i % 4]
		var pos: Vector2 = camp_tree_spots[i]
		_contact_shadow(layers, pos, 1.5, 0.38)
		var tree := _sprite(tex, pos, 1.0, 0)
		if pos.y < -190.0:
			tree.modulate = Color(0.50, 0.58, 0.62)
		elif pos.y < -160.0:
			tree.modulate = Color(0.70, 0.76, 0.76)
		wild.add_child(tree)

	var tree_spots := [
		Vector2(-250, 230), Vector2(310, 245), Vector2(500, 340),
		Vector2(250, 470), Vector2(520, 590), Vector2(700, 690),
		Vector2(920, 760), Vector2(1120, 900), Vector2(760, 1010),
		Vector2(-300, 430), Vector2(70, 520), Vector2(430, 760),
		Vector2(980, 610), Vector2(1200, 680), Vector2(540, 1080),
		Vector2(370, 560), Vector2(760, 600), Vector2(330, 740), Vector2(790, 750),
	]
	for i in tree_spots.size():
		var tex: Texture2D = [BIRCH_D, BIRCH_B, BIRCH_A, BIRCH_C][i % 4]
		_contact_shadow(layers, tree_spots[i], 1.4, 0.34)
		wild.add_child(_sprite(tex, tree_spots[i], 1.0, 1))

	var fern_spots := [
		Vector2(-190, 260), Vector2(380, 300), Vector2(570, 420),
		Vector2(330, 540), Vector2(620, 650), Vector2(820, 720),
		Vector2(1010, 840), Vector2(1180, 980), Vector2(700, 940),
		Vector2(-250, 360), Vector2(140, 440), Vector2(380, 680),
		Vector2(860, 620), Vector2(1080, 760), Vector2(520, 980),
	]
	for pos in fern_spots:
		wild.add_child(_sprite(FERN, pos, 1.0, 1))
	for pos in [Vector2(-90, 250), Vector2(440, 460), Vector2(660, 620), Vector2(1040, 930), Vector2(100, 380), Vector2(600, 820)]:
		wild.add_child(_sprite(FLOWER, pos, 1.0, 1))

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var tufts := [Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16), Rect2(32, 0, 16, 16)]
	for i in 22:
		var pos := Vector2(rng.randf_range(-300.0, 1250.0), rng.randf_range(190.0, 1100.0))
		if _in_pond(pos):
			continue
		wild.add_child(_atlas_sprite(DECOR_TEX, tufts[rng.randi_range(0, tufts.size() - 1)], pos, rng.randf_range(0.7, 1.0)))
	_add_camp_details(wild)
	_add_wild_scatter(wild)
	_add_path_fringe(wild)


func _add_camp_details(parent: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261205
	var tuft_regions := [Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16), Rect2(32, 0, 16, 16), Rect2(48, 0, 16, 16)]
	var placed := 0
	while placed < 44:
		var p := Vector2(rng.randf_range(-145.0, 320.0), rng.randf_range(-92.0, 48.0))
		if p.distance_to(Vector2(120, -48)) < 42.0:
			continue
		if p.x > 165.0 and p.x < 245.0 and p.y > -95.0 and p.y < -20.0:
			continue
		if p.x > -150.0 and p.x < -55.0 and p.y > -25.0 and p.y < 45.0:
			continue
		if p.distance_to(Vector2(88, -80)) < 22.0:
			continue
		if _in_spawn_pond(p):
			continue
		parent.add_child(_atlas_sprite(DECOR_TEX, tuft_regions[rng.randi_range(0, 3)], p, rng.randf_range(0.62, 0.92)))
		placed += 1
	for p in [Vector2(-130, -60), Vector2(-120, 0), Vector2(-80, 30), Vector2(-40, 10),
			Vector2(20, 20), Vector2(60, 25), Vector2(160, 30), Vector2(200, 15),
			Vector2(250, 20), Vector2(290, -10), Vector2(310, 30), Vector2(10, -70),
			Vector2(40, -60), Vector2(220, -75), Vector2(280, -70), Vector2(150, -85)]:
		parent.add_child(_atlas_sprite(DECOR_TEX, tuft_regions[rng.randi_range(0, 3)], p, rng.randf_range(0.65, 0.90)))
	for p in [Vector2(-60, -55), Vector2(35, -35), Vector2(190, 10), Vector2(275, -55), Vector2(260, 30)]:
		parent.add_child(_sprite(FERN, p, 1.0, 0))
	for p in [Vector2(-70, -60), Vector2(55, -45), Vector2(210, -70), Vector2(285, 15)]:
		parent.add_child(_sprite(FLOWER, p, 1.0, 0))
	for p in [Vector2(230, -55), Vector2(300, -60)]:
		parent.add_child(_sprite(SEA_ROCK, p, 0.8, 0))
	# Pond edge: reeds and wet rocks.
	for p in [Vector2(220, -130), Vector2(230, -170), Vector2(370, -170),
			Vector2(380, -120), Vector2(350, -70), Vector2(250, -72), Vector2(300, -195)]:
		parent.add_child(_sprite(FERN, p, 0.9, 0))
	for p in [Vector2(212, -100), Vector2(386, -145), Vector2(320, -72)]:
		parent.add_child(_sprite(SEA_ROCK, p, 0.75, 0))

	# 前景树冠：只露出底部一截，压住画面边缘。
	var fg1 := _sprite(BIRCH_D, Vector2(-108, 119), 1.0, 5)
	fg1.modulate = Color(0.50, 0.55, 0.58)
	parent.add_child(fg1)
	var fg2 := _sprite(BIRCH_B, Vector2(217, 123), 1.0, 5)
	fg2.modulate = Color(0.50, 0.55, 0.58)
	parent.add_child(fg2)


func _contact_shadow(parent: Node2D, pos: Vector2, shadow_scale: float, alpha: float) -> void:
	if parent == null:
		return
	var shadow := Sprite2D.new()
	shadow.texture = GLOW_TEX
	shadow.centered = true
	shadow.position = pos + Vector2(0, -2)
	shadow.scale = Vector2(1.6 * shadow_scale, 0.38)
	shadow.modulate = Color(0.0, 0.0, 0.0, alpha)
	shadow.z_index = 0
	parent.add_child(shadow)


func _add_water_overlay() -> void:
	if layers == null:
		return
	var pond := layers.get_node_or_null("Pond") as TileMapLayer
	if pond == null:
		return
	var used := pond.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return
	var start := pond.map_to_local(used.position)
	var end := pond.map_to_local(used.end)
	var rect := Rect2(start, end - start)
	var center := rect.get_center()
	pond.visible = false
	var shore := Polygon2D.new()
	shore.name = "PondShore"
	var shore_points := PackedVector2Array()
	for i in 30:
		var a := TAU * float(i) / 30.0
		var wobble := 1.10 + sin(a * 3.0) * 0.08 + sin(a * 5.0 + 1.2) * 0.04
		shore_points.append(center + Vector2(rect.size.x * 0.5 * wobble, rect.size.y * 0.5 * wobble * 1.08))
	shore.polygon = shore_points
	shore.color = Color(0.24, 0.20, 0.14, 0.92)
	shore.z_index = 1
	layers.add_child(shore)
	var water := Sprite2D.new()
	water.name = "PondIrregularWater"
	water.texture = POND_TEX
	water.centered = true
	water.position = center
	water.scale = Vector2(rect.size.x / POND_TEX.get_width() * 1.02, rect.size.y / POND_TEX.get_height() * 1.02)
	water.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	water.z_index = 2
	var water_material := ShaderMaterial.new()
	water_material.shader = WATER_SHADER
	water_material.set_shader_parameter("shimmer", 0.8)
	water.material = water_material
	layers.add_child(water)


func _add_atmosphere() -> void:
	_add_particles(FOG_TEX, 10, 16.0, Vector2(520, 650), Vector2(520, 360), Vector2(1.0, 4.0), 1.4, 2.4, Color(0.72, 0.82, 1.0, 0.09), false, 30)
	_add_particles(GLOW_TEX, 18, 7.0, Vector2(560, 650), Vector2(480, 320), Vector2(1.0, 4.0), 0.05, 0.10, Color(1.0, 0.82, 0.38, 0.85), true, 25)
	_add_particles(GLOW_TEX, 14, 3.8, Vector2(120, -48), Vector2(70, 50), Vector2(3.0, 9.0), 0.06, 0.12, Color(1.0, 0.48, 0.12, 0.85), true, 10)
	# 出生点营地也补一层薄雾和萤火，避免只有远处有气氛。
	_add_particles(FOG_TEX, 8, 16.0, Vector2(88, -40), Vector2(300, 120), Vector2(1.0, 3.0), 1.2, 2.0, Color(0.72, 0.82, 1.0, 0.08), false, 30)
	_add_particles(GLOW_TEX, 16, 7.0, Vector2(88, -40), Vector2(260, 120), Vector2(1.0, 3.0), 0.05, 0.10, Color(1.0, 0.82, 0.38, 0.85), true, 25)


func _add_particles(texture: Texture2D, amount: int, life: float, pos: Vector2, box: Vector2, vel: Vector2, s_min: float, s_max: float, color: Color, additive: bool, z: int) -> void:
	var particles := GPUParticles2D.new()
	particles.texture = texture
	particles.amount = amount
	particles.lifetime = life
	particles.preprocess = life
	particles.position = pos
	particles.local_coords = false
	particles.visibility_rect = Rect2(-800, -500, 1800, 1500)
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	particles.z_index = z
	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(box.x, box.y, 1.0)
	particle_material.direction = Vector3(0, -1, 0)
	particle_material.spread = 35.0
	particle_material.initial_velocity_min = vel.x
	particle_material.initial_velocity_max = vel.y
	particle_material.gravity = Vector3(0, 0, 0)
	particle_material.scale_min = s_min
	particle_material.scale_max = s_max
	particle_material.color = color
	particles.process_material = particle_material
	if additive:
		var canvas_material := CanvasItemMaterial.new()
		canvas_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		particles.material = canvas_material
	add_child(particles)


func _restyle_camp_gate() -> void:
	var gate := get_parent().get_node_or_null("Objects/CampGate")
	if gate == null:
		return
	var closed := gate.get_node_or_null("Closed") as Sprite2D
	var open := gate.get_node_or_null("Open") as Sprite2D
	if closed != null:
		closed.texture = GATE_CLOSED
		closed.position = Vector2(0, -2)
	if open != null:
		open.texture = GATE_OPEN
		open.position = Vector2(0, -2)


func _dim_gate_label() -> void:
	# Keep the return gate visible so the player can see where to leave Birch.
	# Slightly enlarge its label; the gate node still owns the proximity hint.
	for node in get_tree().root.find_children("*", "Label", true, false):
		var label := node as Label
		if label != null and label.text.contains("返回白鹿镇"):
			label.add_theme_font_size_override("font_size", 8)


func _add_wild_scatter(parent: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	var tuft_regions := [Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16), Rect2(32, 0, 16, 16), Rect2(48, 0, 16, 16)]
	var rock_regions := [Rect2(0, 16, 16, 16), Rect2(16, 16, 16, 16), Rect2(32, 16, 16, 16), Rect2(48, 16, 16, 16)]
	var placed := 0
	while placed < 160:
		var p := Vector2(rng.randf_range(-360.0, 1320.0), rng.randf_range(120.0, 1220.0))
		if _is_water(p) or _is_path(p):
			continue
		var region: Rect2 = tuft_regions[rng.randi_range(0, 3)] if rng.randf() < 0.86 else rock_regions[rng.randi_range(0, 3)]
		parent.add_child(_atlas_sprite(DECOR_TEX, region, p, rng.randf_range(0.55, 0.92)))
		placed += 1
	for _i in 26:
		var p := Vector2(rng.randf_range(-340.0, 1300.0), rng.randf_range(140.0, 1200.0))
		if not _is_water(p) and not _is_path(p):
			parent.add_child(_sprite(FERN, p, rng.randf_range(0.7, 1.0), 1))
	for _i in 24:
		var p := Vector2(rng.randf_range(-340.0, 1300.0), rng.randf_range(140.0, 1200.0))
		if not _is_water(p) and not _is_path(p):
			parent.add_child(_sprite(FLOWER, p, rng.randf_range(0.7, 1.0), 1))
	for _i in 18:
		var p := Vector2(rng.randf_range(-340.0, 1300.0), rng.randf_range(140.0, 1200.0))
		if not _is_water(p):
			parent.add_child(_sprite(SEA_ROCK, p, rng.randf_range(0.55, 0.85), 1))


func _add_path_fringe(parent: Node2D) -> void:
	if layers == null:
		return
	var path := layers.get_node_or_null("DirtPath") as TileMapLayer
	if path == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261208
	var regions := [Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16), Rect2(32, 0, 16, 16)]
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for cell in path.get_used_cells():
		if rng.randf() > 0.42:
			continue
		for d in dirs:
			var neigh: Vector2i = cell + d
			if path.get_cell_source_id(neigh) != -1:
				continue
			var p: Vector2 = path.to_global(path.map_to_local(neigh))
			if _is_water(p):
				continue
			parent.add_child(_atlas_sprite(DECOR_TEX, regions[rng.randi_range(0, 2)], p + Vector2(rng.randf_range(-6, 6), rng.randf_range(-4, 4)), rng.randf_range(0.55, 0.85)))
			break


func _is_water(pos: Vector2) -> bool:
	if layers == null:
		return false
	for layer_name in ["WaterWorld", "CampMoat"]:
		var layer := layers.get_node_or_null(layer_name) as TileMapLayer
		if layer == null:
			continue
		var cell := layer.local_to_map(layer.to_local(pos))
		if layer.get_cell_source_id(cell) != -1:
			return true
	return false


func _is_path(pos: Vector2) -> bool:
	if layers == null:
		return false
	var path := layers.get_node_or_null("DirtPath") as TileMapLayer
	if path == null:
		return false
	var cell := path.local_to_map(path.to_local(pos))
	return path.get_cell_source_id(cell) != -1


func _in_pond(pos: Vector2) -> bool:
	return pos.x >= -170.0 and pos.x <= -22.0 and pos.y >= 310.0 and pos.y <= 410.0


func _in_spawn_pond(pos: Vector2) -> bool:
	var d := (pos - Vector2(300, -130)) / Vector2(70.0, 55.0)
	return d.length() < 1.0


func _sprite(texture: Texture2D, pos: Vector2, sprite_scale: float, z: int = 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = pos
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.z_index = z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func _atlas_sprite(texture: Texture2D, region: Rect2, pos: Vector2, sprite_scale: float) -> Sprite2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.centered = false
	sprite.offset = Vector2(-region.size.x * 0.5, -region.size.y)
	sprite.position = pos
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.modulate = Color(0.82, 0.88, 0.78)
	sprite.z_index = 1
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite
