extends Node2D

# 灰杉村视觉层：只负责画面，不改碰撞、任务、交互和存档。
# 旧的占位砖块/纯色道路/浮空标签会在 _ready 里隐藏，新视觉全部由本节点绘制。

const GROUND := preload("res://scenes/visual/assets/grayfir/grayfir_ground.png")

const HOUSE_PLAYER := preload("res://scenes/visual/assets/grayfir/house_player.png")
const HOUSE_GARETH := preload("res://scenes/visual/assets/grayfir/house_gareth.png")
const HOUSE_FORGE := preload("res://scenes/visual/assets/grayfir/house_forge.png")
const HOUSE_SHOP := preload("res://scenes/visual/assets/grayfir/house_shop.png")

const FIR_A := preload("res://scenes/visual/assets/grayfir/fir_a.png")
const FIR_B := preload("res://scenes/visual/assets/grayfir/fir_b.png")
const FIR_C := preload("res://scenes/visual/assets/grayfir/fir_c.png")
const FIR_ELDER := preload("res://scenes/visual/assets/grayfir/fir_elder.png")
const ORCHARD_A := preload("res://scenes/visual/assets/grayfir/orchard_a.png")
const ORCHARD_B := preload("res://scenes/visual/assets/grayfir/orchard_b.png")
const ORCHARD_C := preload("res://scenes/visual/assets/grayfir/orchard_c.png")

const WELL := preload("res://scenes/visual/assets/grayfir/well.png")
const HAY := preload("res://scenes/visual/assets/grayfir/hay.png")
const SCARECROW := preload("res://scenes/visual/assets/grayfir/scarecrow.png")
const HANDCART := preload("res://scenes/visual/assets/grayfir/handcart.png")
const NOTICE_BOARD := preload("res://scenes/visual/assets/grayfir/notice_board.png")
const FIREWOOD := preload("res://scenes/visual/assets/grayfir/firewood.png")
const TRAINING_DUMMY := preload("res://scenes/visual/assets/grayfir/training_dummy.png")
const WOODSHED := preload("res://scenes/visual/assets/grayfir/woodshed.png")
const VILLAGE_SIGN := preload("res://scenes/visual/assets/grayfir/village_sign.png")
const NORTH_GATE := preload("res://scenes/visual/assets/grayfir/north_gate.png")
const EAST_GATE := preload("res://scenes/visual/assets/grayfir/east_gate.png")
const BENCH := preload("res://scenes/visual/assets/grayfir/bench.png")
const TRESTLE := preload("res://scenes/visual/assets/grayfir/trestle_table.png")
const STALL := preload("res://scenes/visual/assets/grayfir/festival_stall.png")
const SACK := preload("res://scenes/visual/assets/grayfir/sack.png")

const BIRCH_A := preload("res://graphics/trees/white_birch/white_birch_a_single.png")
const BIRCH_B := preload("res://graphics/trees/white_birch/white_birch_b_twin.png")
const BIRCH_C := preload("res://graphics/trees/white_birch/white_birch_c_young.png")
const BIRCH_D := preload("res://graphics/trees/white_birch/white_birch_d_broad.png")
const BIRCH_E := preload("res://graphics/trees/white_birch/white_birch_e_gold.png")

const BARREL := preload("res://graphics/coast/barrel.png")
const CRATE := preload("res://graphics/coast/crate.png")
const LANTERN := preload("res://graphics/coast/lantern_post.png")
const CHEST := preload("res://graphics/coast/chest.png")
const BANNER := preload("res://graphics/monastery/banner.png")
const PUMPKIN := preload("res://graphics/plants/pumpkin.png")
const CAMPFIRE := preload("res://graphics/camp/campfire.png")

const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")
const FOG_CLOUD := preload("res://scenes/visual/assets/fog_cloud.png")

var elapsed := 0.0
var rng := RandomNumberGenerator.new()
var _world: Node2D
var fire_light: PointLight2D
var forge_light: PointLight2D
var training_marker: Panel
var mist_nodes: Array[Sprite2D] = []
var mist_bases: Array[Vector2] = []

const FIRS := [FIR_A, FIR_B, FIR_C]
const BIRCHES := [BIRCH_A, BIRCH_B, BIRCH_C, BIRCH_D, BIRCH_E]


func _ready() -> void:
	rng.seed = 20261205
	_world = get_parent().get_node_or_null("World") as Node2D
	if _world == null:
		return
	_hide_npc_labels(_world)
	_add_ground()
	_add_border()
	_add_interior_trees()
	_add_houses()
	_add_orchards()
	_add_props()
	_add_plaza()
	_add_gates()
	_replace_dummy(_world)
	_replace_chest(_world)
	_add_nameplates()
	_add_lights()
	_add_atmosphere()
	_add_actor_shadows(_world)


func _process(delta: float) -> void:
	elapsed += delta
	if training_marker != null:
		training_marker.modulate.a = 0.86 + 0.14 * sin(elapsed * 3.6)
	if fire_light != null:
		fire_light.energy = 1.28 * (0.93 + sin(elapsed * 11.0) * 0.05 + sin(elapsed * 17.0) * 0.03)
	if forge_light != null:
		forge_light.energy = 1.02 * (0.94 + sin(elapsed * 9.0 + 2.0) * 0.05)
	for i in mist_nodes.size():
		if i < mist_bases.size():
			mist_nodes[i].position = mist_bases[i] + Vector2(sin(elapsed * 0.08 + i * 1.7) * 14.0, 0)


# ---------------------------------------------------------------- legacy
func _hide_npc_labels(world: Node) -> void:
	for child in world.get_children():
		# 加雷斯保留 quest_npc 自带的头顶名称标识，其余旧标签隐藏。
		if child.name == "GarethQuestNPC":
			continue
		if child is Node2D:
			for sub in child.get_children():
				if sub is Label:
					sub.visible = false


# ---------------------------------------------------------------- ground
func _add_ground() -> void:
	var ground := Sprite2D.new()
	ground.name = "GrayfirGround"
	ground.texture = GROUND
	ground.centered = false
	ground.position = Vector2(-320, -230)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)


# ---------------------------------------------------------------- trees
func _place_fir(pos: Vector2, z: int) -> void:
	var tex: Texture2D = FIRS[rng.randi_range(0, FIRS.size() - 1)]
	var anchor := Vector2(tex.get_width() * 0.5, tex.get_height() - 10.0)
	if z >= 20:
		_place_texture(tex, pos, anchor, z)
	else:
		_place_ysorted_texture(tex, pos, anchor, "YsortedTrees")


func _place_birch(pos: Vector2, z: int) -> void:
	var tex: Texture2D = BIRCHES[rng.randi_range(0, BIRCHES.size() - 1)]
	var anchor := Vector2(tex.get_width() * 0.5, tex.get_height())
	if z >= 20:
		_place_texture(tex, pos, anchor, z)
	else:
		_place_ysorted_texture(tex, pos, anchor, "YsortedTrees")


func _add_border() -> void:
	# North band, with the 101 road kept clear.
	var x := -130.0
	while x < 1100.0:
		if not (255.0 < x and x < 370.0):
			_place_fir(Vector2(x, rng.randf_range(-70.0, 54.0)), 1)
			if rng.randf() < 0.30:
				_place_birch(Vector2(x + rng.randf_range(-8.0, 8.0), rng.randf_range(6.0, 56.0)), 1)
		x += rng.randf_range(20.0, 34.0)

	# West band, swallowing the old road at the map boundary.
	var y := 18.0
	while y < 610.0:
		if not (285.0 < y and y < 345.0):
			_place_fir(Vector2(rng.randf_range(-128.0, 24.0), y), 1)
			if rng.randf() < 0.25:
				_place_birch(Vector2(rng.randf_range(-90.0, 18.0), y + rng.randf_range(-8.0, 8.0)), 1)
		y += rng.randf_range(22.0, 32.0)
	_place_fir(Vector2(2, 318), 1)

	# East band, leaving the 110 gate and road clear.
	y = 18.0
	while y < 610.0:
		if not (286.0 < y and y < 346.0):
			_place_fir(Vector2(rng.randf_range(938.0, 1120.0), y), 1)
			if rng.randf() < 0.25:
				_place_birch(Vector2(rng.randf_range(950.0, 1120.0), y + rng.randf_range(-8.0, 8.0)), 1)
		y += rng.randf_range(22.0, 32.0)

	# South band and a little foreground depth.
	x = -130.0
	while x < 1100.0:
		_place_fir(Vector2(x, rng.randf_range(500.0, 630.0)), 1)
		if rng.randf() < 0.28:
			_place_birch(Vector2(x + rng.randf_range(-8.0, 8.0), rng.randf_range(510.0, 620.0)), 1)
		x += rng.randf_range(22.0, 34.0)
	_place_fir(Vector2(54, 646), 20)
	_place_fir(Vector2(904, 650), 20)


func _add_interior_trees() -> void:
	for p in [
		Vector2(276, 132), Vector2(292, 122), Vector2(486, 128), Vector2(512, 138),
		Vector2(636, 132), Vector2(846, 132), Vector2(862, 146),
		Vector2(320, 462), Vector2(550, 474), Vector2(640, 486), Vector2(700, 470),
		Vector2(880, 386), Vector2(268, 398),
	]:
		_place_fir(p, 2)
	_place_ysorted_texture(FIR_ELDER, Vector2(536, 448), Vector2(FIR_ELDER.get_width() * 0.5, FIR_ELDER.get_height() - 22.0), "YsortedTrees", 0.92)
	for p in [
		Vector2(498, 276), Vector2(676, 278), Vector2(262, 252), Vector2(820, 372),
		Vector2(640, 452), Vector2(120, 406),
	]:
		_place_birch(p, 2)



# ---------------------------------------------------------------- buildings
func _add_houses() -> void:
	_place_ysorted_texture(HOUSE_PLAYER, Vector2(92, 196), Vector2(24, 14), "YsortedBuildings")
	_place_ysorted_texture(HOUSE_GARETH, Vector2(300, 150), Vector2(24, 14), "YsortedBuildings")
	_place_ysorted_texture(HOUSE_FORGE, Vector2(360, 374), Vector2(24, 14), "YsortedBuildings")
	_place_ysorted_texture(HOUSE_SHOP, Vector2(650, 160), Vector2(24, 14), "YsortedBuildings")


func _add_orchards() -> void:
	var nw := [Vector2(58, 130), Vector2(102, 121), Vector2(146, 131), Vector2(190, 120), Vector2(234, 129)]
	var ne := [Vector2(624, 122), Vector2(670, 112), Vector2(716, 123), Vector2(762, 113), Vector2(808, 121)]
	var se := [Vector2(714, 430), Vector2(756, 447), Vector2(798, 429), Vector2(840, 446)]
	for i in nw.size():
		_place_ysorted_texture([ORCHARD_A, ORCHARD_B, ORCHARD_C][i % 3], nw[i], Vector2(22, 58), "YsortedTrees")
	for i in ne.size():
		_place_ysorted_texture([ORCHARD_B, ORCHARD_C, ORCHARD_A][i % 3], ne[i], Vector2(22, 58), "YsortedTrees")
	for i in se.size():
		_place_ysorted_texture([ORCHARD_C, ORCHARD_A, ORCHARD_B][i % 3], se[i], Vector2(22, 58), "YsortedTrees")


# ---------------------------------------------------------------- props
func _add_props() -> void:
	# Player house yard
	_place_texture(WOODSHED, Vector2(272, 292), Vector2(30, 42), 4)
	_place_texture(FIREWOOD, Vector2(270, 288), Vector2(21, 28), 4)
	_place_texture(BARREL, Vector2(78, 292), Vector2(8, 20), 4)
	_place_texture(BENCH, Vector2(110, 302), Vector2(16, 14), 3)

	# Gareth's dooryard
	_place_banner(Vector2(306, 202), Vector2(306, 252))
	_place_banner(Vector2(458, 202), Vector2(458, 252))
	_place_texture(BENCH, Vector2(322, 284), Vector2(16, 14), 3)
	_place_texture(BENCH, Vector2(448, 284), Vector2(16, 14), 3)

	# Blacksmith yard
	_place_texture(FIREWOOD, Vector2(338, 458), Vector2(21, 28), 4)
	_place_texture(BARREL, Vector2(528, 462), Vector2(8, 20), 4)
	_place_texture(CRATE, Vector2(346, 462), Vector2(10, 18), 4)

	# Shop front
	_place_texture(BARREL, Vector2(644, 268), Vector2(8, 20), 4)
	_place_texture(CRATE, Vector2(630, 276), Vector2(10, 18), 4)
	_place_texture(CRATE, Vector2(866, 272), Vector2(10, 18), 4)
	_place_sack(Vector2(884, 268))
	_place_sack(Vector2(896, 262))

	# Fields and farm yard
	for p in [Vector2(88, 144), Vector2(212, 146), Vector2(856, 146), Vector2(878, 146), Vector2(866, 132), Vector2(252, 456), Vector2(252, 474), Vector2(266, 466), Vector2(736, 470), Vector2(752, 470), Vector2(560, 470)]:
		_place_texture(HAY, p, Vector2(16, 20), 4)
	_place_texture(SCARECROW, Vector2(134, 436), Vector2(18, 50), 4)
	_place_texture(HANDCART, Vector2(824, 326), Vector2(28, 26), 4)
	_place_sack(Vector2(850, 310))
	_place_sack(Vector2(864, 312))
	_place_sack(Vector2(700, 458))
	_place_texture(NOTICE_BOARD, Vector2(470, 332), Vector2(18, 34), 4)

	# Gate-side clutter
	_place_texture(CRATE, Vector2(550, 420), Vector2(10, 18), 4)


func _add_plaza() -> void:
	# Fire
	var fire := AnimatedSprite2D.new()
	fire.name = "GrayfirCampfire"
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 8.0)
	for i in 3:
		var at := AtlasTexture.new()
		at.atlas = CAMPFIRE
		at.region = Rect2(i * 32, 0, 32, 32)
		frames.add_frame("default", at)
	fire.sprite_frames = frames
	fire.centered = false
	fire.position = Vector2(560, 249)
	fire.scale = Vector2(1.6, 1.6)
	fire.z_index = 5
	fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(fire)
	fire.play("default")
	_glow(Vector2(585, 282), Vector2(2.6, 2.0), Color(1.0, 0.48, 0.12, 0.32))

	_place_texture(BENCH, Vector2(538, 332), Vector2(16, 14), 4)
	_place_texture(BENCH, Vector2(632, 332), Vector2(16, 14), 4)
	_place_texture(TRESTLE, Vector2(592, 368), Vector2(21, 22), 4)
	_place_texture(STALL, Vector2(656, 368), Vector2(31, 38), 4)
	_place_texture(CRATE, Vector2(530, 366), Vector2(10, 18), 4)
	_place_texture(CRATE, Vector2(704, 362), Vector2(10, 18), 4)
	_place_pumpkin(Vector2(538, 360))
	_place_pumpkin(Vector2(712, 356))
	_place_pumpkin(Vector2(508, 418))
	_place_texture(CRATE, Vector2(550, 420), Vector2(10, 18), 4)

	_place_texture(WELL, Vector2(612, 250), Vector2(28, 52), 4)
	_place_texture(LANTERN, Vector2(520, 290), Vector2(8, 48), 5)
	_place_texture(LANTERN, Vector2(672, 290), Vector2(8, 48), 5)
	_place_texture(LANTERN, Vector2(246, 306), Vector2(8, 48), 5)


func _add_gates() -> void:
	_place_texture(NORTH_GATE, Vector2(300, 58), Vector2(42, 54), 4)
	_place_texture(EAST_GATE, Vector2(912, 318), Vector2(52, 66), 4)
	_place_texture(VILLAGE_SIGN, Vector2(342, 124), Vector2(36, 36), 4)


func _replace_dummy(world: Node) -> void:
	var dummy := world.get_node_or_null("TrainingDummy") as Node2D
	if dummy == null:
		return
	dummy.position = Vector2(646, 318)
	dummy.set("base_position", Vector2(646, 318))
	for child in dummy.get_children():
		if child is Polygon2D:
			child.visible = false
	var spr := Sprite2D.new()
	spr.texture = TRAINING_DUMMY
	spr.centered = false
	spr.offset = Vector2(-15, -42)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dummy.add_child(spr)


func _replace_chest(world: Node) -> void:
	var chest := world.get_node_or_null("SupplyChest") as Node2D
	if chest != null:
		chest.visible = false
	_soft_shadow(Vector2(760, 306), Vector2(1.4, 0.42), 0.30)
	_place_texture(CHEST, Vector2(760, 306), Vector2(12, 20), 9)
	_glow(Vector2(760, 296), Vector2(1.5, 1.1), Color(1.0, 0.78, 0.32, 0.28))


# ---------------------------------------------------------------- nameplates
func _add_nameplates() -> void:
	_nameplate("101 · 神谕山径", Vector2(300, 30), 92, 9)
	_nameplate("110 · 灰鹿古道", Vector2(912, 286), 92, 9)
	_nameplate("新手补给", Vector2(760, 320), 48, 8)
	_add_training_marker()


func _add_training_marker() -> void:
	# 训练木桩头顶的醒目引导牌：亮金粗边 + 呼吸亮度，和其他路牌区分开。
	var centered := Panel.new()
	centered.name = "TrainingDummyMarker"
	centered.position = Vector2(646 - 40, 244)
	centered.size = Vector2(80, 15)
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.z_index = 31
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.30, 0.18, 0.05, 0.97)
	style.border_color = Color(1.0, 0.82, 0.32, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	centered.add_theme_stylebox_override("panel", style)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	var label := Label.new()
	label.text = "训练木桩"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.66))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arrow := Label.new()
	arrow.text = "▼"
	arrow.position = Vector2(30, 13)
	arrow.size = Vector2(20, 10)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.add_theme_font_override("font", font)
	arrow.add_theme_font_size_override("font_size", 8)
	arrow.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	arrow.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01))
	arrow.add_theme_constant_override("outline_size", 2)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.add_child(arrow)
	add_child(centered)
	training_marker = centered


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 7.5)
	panel.size = Vector2(width, 15.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.23, 0.16, 0.10, 0.94)
	style.border_color = Color(0.68, 0.50, 0.30, 1.0)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.97, 0.89, 0.69))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)


# ---------------------------------------------------------------- lighting
func _add_lights() -> void:
	# 2 mood lights (sun + fill) + these 6 = 8 point/directional lights total.
	fire_light = _point_light(Vector2(585, 286), Color(1.0, 0.48, 0.14), 1.28, 2.4)
	forge_light = _point_light(Vector2(486, 436), Color(1.0, 0.46, 0.12), 1.02, 1.8)
	_point_light(Vector2(385, 228), Color(1.0, 0.80, 0.42), 0.66, 1.15)
	_point_light(Vector2(739, 216), Color(1.0, 0.80, 0.42), 0.66, 1.15)
	_point_light(Vector2(520, 252), Color(1.0, 0.70, 0.32), 0.42, 0.95)
	_point_light(Vector2(672, 252), Color(1.0, 0.70, 0.32), 0.42, 0.95)

	_glow(Vector2(486, 430), Vector2(1.9, 1.3), Color(1.0, 0.42, 0.10, 0.26))
	_glow(Vector2(385, 228), Vector2(1.1, 0.9), Color(1.0, 0.76, 0.38, 0.22))
	_glow(Vector2(739, 216), Vector2(1.1, 0.9), Color(1.0, 0.76, 0.38, 0.22))


func _point_light(pos: Vector2, color: Color, energy: float, tex_scale: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = tex_scale
	light.shadow_enabled = false
	light.position = pos
	add_child(light)
	return light


func _glow(pos: Vector2, size: Vector2, color: Color) -> void:
	var glow := Sprite2D.new()
	glow.texture = GLOW_TEX
	glow.centered = true
	glow.position = pos
	glow.scale = size
	glow.modulate = color
	glow.z_index = 6
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(glow)


# ---------------------------------------------------------------- atmosphere
func _add_atmosphere() -> void:
	_add_smoke(Vector2(217, 198))
	_add_smoke(Vector2(446, 154))
	_add_smoke(Vector2(814, 164))
	_add_smoke(Vector2(494, 378))
	_add_embers(Vector2(585, 288))
	_add_smoke(Vector2(585, 266))
	_add_pollen()
	for i in 3:
		var mist := Sprite2D.new()
		mist.texture = FOG_CLOUD
		mist.centered = true
		mist.position = [Vector2(-80, 120), Vector2(1040, 430), Vector2(480, 620)][i]
		mist.scale = Vector2(1.05, 0.38)
		mist.modulate = Color(0.92, 0.92, 0.86, 0.075)
		mist.z_index = 6
		mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(mist)
		mist_nodes.append(mist)
		mist_bases.append(mist.position)


func _add_smoke(pos: Vector2) -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = 10
	p.lifetime = 6.5
	p.preprocess = 6.5
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1200)
	p.z_index = 6
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(4, 1, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 18.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 8.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.16
	m.scale_max = 0.40
	m.color = Color(0.60, 0.60, 0.56, 0.34)
	var smoke_ramp := GradientTexture1D.new()
	smoke_ramp.gradient = _fade_gradient(Color(0.60, 0.60, 0.56, 0.34))
	m.color_ramp = smoke_ramp
	p.process_material = m
	add_child(p)


func _add_embers(pos: Vector2) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 12
	p.lifetime = 2.2
	p.preprocess = 2.2
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(12, 4, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 30.0
	m.initial_velocity_min = 5.0
	m.initial_velocity_max = 12.0
	m.gravity = Vector3(0, 3, 0)
	m.scale_min = 0.08
	m.scale_max = 0.18
	m.color = Color(1.0, 0.58, 0.18, 0.85)
	var ember_ramp := GradientTexture1D.new()
	ember_ramp.gradient = _fade_gradient(Color(1.0, 0.58, 0.18, 0.85))
	m.color_ramp = ember_ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_pollen() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 36
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.position = Vector2(480, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(480, 270, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.6
	m.gravity = Vector3.ZERO
	m.scale_min = 0.03
	m.scale_max = 0.07
	m.color = Color(1.0, 0.90, 0.60, 0.55)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _fade_gradient(color: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	g.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 0.0),
		color,
		Color(color.r, color.g, color.b, 0.0),
	])
	return g


func _add_actor_shadows(world: Node) -> void:
	var player := get_tree().get_first_node_in_group("Player")
	if player != null:
		_actor_shadow(player as Node2D, Vector2(0, 5), Vector2(0.34, 0.11))
	var gareth := world.get_node_or_null("GarethQuestNPC") as Node2D
	if gareth != null:
		_actor_shadow(gareth, Vector2(0, 4), Vector2(0.30, 0.10))


func _actor_shadow(parent: Node2D, offset: Vector2, size: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = offset
	s.scale = size
	s.modulate = Color(0, 0, 0, 0.34)
	s.z_index = -1
	s.show_behind_parent = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(s)


func _soft_shadow(pos: Vector2, size: Vector2, alpha: float) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = pos
	s.scale = size
	s.modulate = Color(0, 0, 0, alpha)
	s.z_index = -1
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(s)


# ---------------------------------------------------------------- helpers
func _place_texture(tex: Texture2D, base: Vector2, anchor: Vector2, z: int, sprite_scale: float = 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = -anchor
	s.position = base
	s.scale = Vector2(sprite_scale, sprite_scale)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


func _place_ysorted_texture(
	tex: Texture2D,
	base: Vector2,
	anchor: Vector2,
	group_name: String,
	sprite_scale: float = 1.0,
) -> Sprite2D:
	var s := _place_texture(tex, base, anchor, 10, sprite_scale)
	if _world != null:
		s.reparent(_world, false)
		s.z_index = 10
		s.add_to_group(group_name)
	return s


func _place_banner(top: Vector2, bottom: Vector2) -> void:
	var pole := Line2D.new()
	pole.points = PackedVector2Array([bottom, top])
	pole.width = 2.0
	pole.default_color = Color(0.34, 0.24, 0.16)
	pole.z_index = 4
	add_child(pole)
	var s := Sprite2D.new()
	s.texture = BANNER
	s.centered = false
	s.offset = Vector2(-BANNER.get_width() * 0.5, 0)
	s.position = top
	s.z_index = 5
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)


func _place_sack(pos: Vector2) -> void:
	_place_texture(SACK, pos, Vector2(8, 16), 4)


func _place_pumpkin(pos: Vector2) -> void:
	var at := AtlasTexture.new()
	at.atlas = PUMPKIN
	at.region = Rect2(0, 0, 16, 32)
	var s := Sprite2D.new()
	s.texture = at
	s.centered = false
	s.offset = Vector2(-6, -16)
	s.position = pos
	s.scale = Vector2(0.75, 0.75)
	s.z_index = 5
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
