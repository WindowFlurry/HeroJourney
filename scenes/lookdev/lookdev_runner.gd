extends Node2D

## Lookdev diorama for the HeroJourney visual direction.
## Uses only assets already in the project, plus two lookdev shaders.
## Run: godot --path . res://scenes/lookdev/lookdev_runner.tscn
## Captures docs/visual/lookdev/10_dusk.png, 11_overcast.png, 12_night.png

const OUT_DIR := "res://docs/visual/lookdev/"

const GROUND_TEX := preload("res://scenes/lookdev/assets/ground.png")
const POND_TEX := preload("res://scenes/lookdev/assets/pond_water.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")
const PLAYER_SHEET := preload("res://graphics/characters/player_animations.png")
const CAMPFIRE_TEX := preload("res://graphics/camp/campfire.png")
const DECOR_TEX := preload("res://graphics/tilesets/decoration.png")

const BIRCH_A := preload("res://graphics/trees/white_birch/white_birch_a_single.png")
const BIRCH_B := preload("res://graphics/trees/white_birch/white_birch_b_twin.png")
const BIRCH_C := preload("res://graphics/trees/white_birch/white_birch_c_young.png")
const BIRCH_D := preload("res://graphics/trees/white_birch/white_birch_d_broad.png")
const BIRCH_E := preload("res://graphics/trees/white_birch/white_birch_e_gold.png")
const FERN := preload("res://graphics/trees/white_birch/white_birch_fern.png")
const FLOWER := preload("res://graphics/trees/white_birch/white_birch_flower.png")
const STUMP := preload("res://graphics/trees/white_birch/white_birch_stump.png")
const SIGN := preload("res://graphics/trees/white_birch/white_birch_sign.png")
const FENCE := preload("res://graphics/camp/camp_fence.png")
const LANTERN := preload("res://graphics/coast/lantern_post.png")
const BARREL := preload("res://graphics/coast/barrel.png")
const CRATE := preload("res://graphics/coast/crate.png")
const DRIFTWOOD := preload("res://graphics/coast/driftwood.png")
const HERB := preload("res://graphics/items/herb.png")
const LOG := preload("res://graphics/trees/white_birch/white_birch_log.png")

const GRADE_SHADER := preload("res://scenes/lookdev/grade.gdshader")
const WATER_SHADER := preload("res://scenes/lookdev/water.gdshader")

const TREES := [
	{"tex": BIRCH_B, "pos": Vector2(38, 120)},
	{"tex": BIRCH_A, "pos": Vector2(82, 150)},
	{"tex": BIRCH_D, "pos": Vector2(55, 215)},
	{"tex": BIRCH_C, "pos": Vector2(120, 100)},
	{"tex": BIRCH_E, "pos": Vector2(165, 92)},
	{"tex": BIRCH_C, "pos": Vector2(258, 86)},
	{"tex": BIRCH_A, "pos": Vector2(308, 112)},
	{"tex": BIRCH_B, "pos": Vector2(430, 122)},
	{"tex": BIRCH_A, "pos": Vector2(458, 182)},
	{"tex": BIRCH_D, "pos": Vector2(396, 218)},
	{"tex": BIRCH_D, "pos": Vector2(300, 255), "z": 20, "mod": Color(0.78, 0.78, 0.78)},
	{"tex": BIRCH_D, "pos": Vector2(24, 302), "z": 20, "mod": Color(0.55, 0.58, 0.62)},
	{"tex": BIRCH_B, "pos": Vector2(474, 304), "z": 20, "mod": Color(0.55, 0.58, 0.62)},
	{"tex": BIRCH_C, "pos": Vector2(150, 58), "scale": 1.25},
	{"tex": BIRCH_A, "pos": Vector2(275, 52), "scale": 1.15},
	{"tex": BIRCH_C, "pos": Vector2(96, 48), "scale": 0.9},
	{"tex": BIRCH_B, "pos": Vector2(24, 168), "scale": 1.1},
	{"tex": BIRCH_C, "pos": Vector2(472, 150), "scale": 1.05},
]

var world: Node2D
var cam: Camera2D
var canvas_mod: CanvasModulate
var sun: DirectionalLight2D
var fire_light: PointLight2D
var fill_light: PointLight2D
var fog: GPUParticles2D
var fireflies: GPUParticles2D
var smoke: GPUParticles2D
var grade_mat: ShaderMaterial
var fire_glow: Sprite2D
var post_layer: CanvasLayer


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_build_world()
	_build_lighting()
	_build_atmosphere()
	_build_post()
	_hide_external_ui()

	await get_tree().create_timer(0.8).timeout
	_apply_preset("dusk")
	await get_tree().create_timer(0.5).timeout
	await _shot("10_dusk")

	_apply_preset("overcast")
	await get_tree().create_timer(0.5).timeout
	await _shot("11_overcast")

	_apply_preset("night")
	await get_tree().create_timer(0.5).timeout
	await _shot("12_night")

	get_tree().quit()


func _build_world() -> void:
	world = Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	add_child(world)

	var ground := Sprite2D.new()
	ground.texture = GROUND_TEX
	ground.centered = false
	ground.position = Vector2.ZERO
	ground.z_index = -10
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(ground)

	var pond := Sprite2D.new()
	pond.texture = POND_TEX
	pond.centered = false
	pond.offset = Vector2(-POND_TEX.get_width() / 2.0, -POND_TEX.get_height() / 2.0)
	pond.position = Vector2(400, 60)
	pond.z_index = -5
	pond.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var water_mat := ShaderMaterial.new()
	water_mat.shader = WATER_SHADER
	pond.material = water_mat
	world.add_child(pond)

	_place_decoration()
	_place_trees()
	_place_campfire()
	_place_player()

	cam = Camera2D.new()
	cam.position = Vector2(240, 135)
	cam.zoom = Vector2.ONE
	add_child(cam)
	cam.make_current()


func _place_trees() -> void:
	for data in TREES:
		var tex: Texture2D = data["tex"]
		var pos: Vector2 = data["pos"]
		var z: int = int(data.get("z", 0))
		var mod: Color = data.get("mod", Color.WHITE)
		var sc: float = float(data.get("scale", 1.0))
		_contact_shadow(pos, 1.4 * sc, 0.35)
		var spr := _sprite(tex, pos, z, mod)
		spr.scale = Vector2(sc, sc)
		if z == 0:
			_occluder(pos, Vector2(7, 38))


func _place_decoration() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var tuft_regions := [Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16), Rect2(32, 0, 16, 16), Rect2(48, 0, 16, 16)]
	var rock_regions := [Rect2(0, 16, 16, 16), Rect2(16, 16, 16, 16), Rect2(32, 16, 16, 16), Rect2(48, 16, 16, 16)]

	var placed := 0
	while placed < 86:
		var p := Vector2(rng.randf_range(14, 466), rng.randf_range(30, 258))
		if _near_path(p) or _in_pond(p):
			continue
		var region: Rect2 = tuft_regions[rng.randi_range(0, 3)] if rng.randf() < 0.90 else rock_regions[rng.randi_range(0, 3)]
		_atlas_sprite(DECOR_TEX, region, p, 0, rng.randf_range(0.70, 1.15))
		placed += 1

	# Structural details near the tree line and the camp.
	for p in [Vector2(105, 178), Vector2(210, 120), Vector2(360, 196), Vector2(300, 170)]:
		_sprite(FERN, p, 0)
	for p in [Vector2(135, 145), Vector2(250, 205), Vector2(395, 160)]:
		_sprite(FLOWER, p, 0)
	_sprite(STUMP, Vector2(70, 190), 0)
	_sprite(LOG, Vector2(345, 238), 0)
	_sprite(LOG, Vector2(230, 96), 0)
	_sprite(SIGN, Vector2(252, 188), 0)
	for i in 5:
		_sprite(FENCE, Vector2(96 + i * 16, 206), 0)
	_sprite(BARREL, Vector2(108, 192), 0)
	_sprite(CRATE, Vector2(126, 195), 0)
	_sprite(DRIFTWOOD, Vector2(424, 246), 0)
	_sprite(HERB, Vector2(330, 205), 0)
	_sprite(HERB, Vector2(72, 246), 0)
	_sprite(LANTERN, Vector2(228, 196), 0)
	for p in [Vector2(338, 116), Vector2(462, 118), Vector2(404, 122), Vector2(330, 58), Vector2(214, 132)]:
		_sprite(FERN, p, 0)
	for p in [Vector2(372, 72), Vector2(424, 86), Vector2(394, 96)]:
		_atlas_sprite(DECOR_TEX, tuft_regions[0], p, -4, 0.8)


func _place_campfire() -> void:
	var pos := Vector2(150, 172)
	_contact_shadow(pos, 2.2, 0.5)
	var fire := Sprite2D.new()
	fire.texture = CAMPFIRE_TEX
	fire.hframes = 3
	fire.frame = 1
	fire.centered = false
	fire.offset = Vector2(-16, -32)
	fire.position = pos
	fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(fire)
	_occluder(pos, Vector2(14, 10))

	var glow := Sprite2D.new()
	glow.texture = GLOW_TEX
	glow.position = pos + Vector2(0, -12)
	glow.scale = Vector2(2.1, 1.7)
	glow.modulate = Color(1.0, 0.26, 0.04, 0.55)
	glow.z_index = 3
	world.add_child(glow)
	fire_glow = glow


func _place_player() -> void:
	var pos := Vector2(190, 178)
	_contact_shadow(pos, 1.0, 0.32)
	var p := Sprite2D.new()
	p.texture = PLAYER_SHEET
	p.hframes = 26
	p.vframes = 4
	p.frame = 0
	p.centered = false
	p.offset = Vector2(-24, -48)
	p.position = pos
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(p)
	_occluder(pos, Vector2(10, 26))


func _build_lighting() -> void:
	canvas_mod = CanvasModulate.new()
	canvas_mod.color = Color(0.80, 0.72, 0.70)
	add_child(canvas_mod)

	# Soft directional wash; shadows stay off so tall occluders do not paint
	# hard diagonal bands across the diorama.
	sun = DirectionalLight2D.new()
	sun.rotation = deg_to_rad(-38.0)
	sun.color = Color(1.0, 0.82, 0.60)
	sun.energy = 0.80
	sun.shadow_enabled = false
	add_child(sun)

	fire_light = PointLight2D.new()
	fire_light.texture = LIGHT_TEX
	fire_light.texture_scale = 1.35
	fire_light.position = Vector2(150, 158)
	fire_light.color = Color(1.0, 0.28, 0.03)
	fire_light.energy = 1.10
	fire_light.shadow_enabled = true
	add_child(fire_light)

	var lantern_light := PointLight2D.new()
	lantern_light.texture = LIGHT_TEX
	lantern_light.texture_scale = 2.0
	lantern_light.position = Vector2(228, 154)
	lantern_light.color = Color(1.0, 0.62, 0.24)
	lantern_light.energy = 0.25
	lantern_light.shadow_enabled = false
	add_child(lantern_light)

	fill_light = PointLight2D.new()
	fill_light.texture = LIGHT_TEX
	fill_light.texture_scale = 12.0
	fill_light.position = Vector2(430, 250)
	fill_light.color = Color(0.45, 0.62, 0.95)
	fill_light.energy = 0.35
	fill_light.shadow_enabled = false
	add_child(fill_light)


func _build_atmosphere() -> void:
	fog = _particles(FOG_TEX, 12, 18.0, Vector2(240, 130), Vector2(300, 150),
			Vector2(2.0, 6.0), 0.9, 1.8, Color(0.80, 0.86, 1.0, 0.10), false)
	fog.z_index = 30

	fireflies = _particles(GLOW_TEX, 52, 7.0, Vector2(240, 140), Vector2(270, 150),
			Vector2(1.0, 5.0), 0.07, 0.14, Color(1.0, 0.82, 0.38, 0.95), true)
	fireflies.z_index = 25

	smoke = _particles(GLOW_TEX, 9, 3.4, Vector2(150, 152), Vector2(3, 2),
			Vector2(3.0, 8.0), 0.15, 0.34, Color(0.36, 0.36, 0.42, 0.06), false)
	smoke.z_index = 6

	_add_light_shaft(Vector2(90, 170), Vector2(12.0, 1.4), -38.0, 0.085)
	_add_light_shaft(Vector2(60, 120), Vector2(8.0, 1.1), -34.0, 0.060)


func _add_light_shaft(pos: Vector2, sc: Vector2, rot_deg: float, alpha: float) -> void:
	var beam := Sprite2D.new()
	beam.texture = GLOW_TEX
	beam.position = pos
	beam.scale = sc
	beam.rotation = deg_to_rad(rot_deg)
	beam.modulate = Color(1.0, 0.80, 0.52, alpha)
	beam.z_index = 18
	beam.material = _additive_material()
	world.add_child(beam)


func _particles(tex: Texture2D, amount: int, life: float, pos: Vector2, box: Vector2,
		vel: Vector2, s_min: float, s_max: float, col: Color, additive: bool) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.texture = tex
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-600, -400, 1200, 800)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(box.x, box.y, 1.0)
	mat.direction = Vector3(1, 0, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = vel.x
	mat.initial_velocity_max = vel.y
	mat.gravity = Vector3(0, 0, 0)
	mat.scale_min = s_min
	mat.scale_max = s_max
	mat.color = col
	p.process_material = mat
	if additive:
		p.material = _additive_material()
	world.add_child(p)
	return p


func _build_post() -> void:
	post_layer = CanvasLayer.new()
	post_layer.layer = 100
	add_child(post_layer)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade_mat = ShaderMaterial.new()
	grade_mat.shader = GRADE_SHADER
	rect.material = grade_mat
	post_layer.add_child(rect)


func _apply_preset(name: String) -> void:
	match name:
		"dusk":
			canvas_mod.color = Color(0.76, 0.66, 0.64)
			sun.color = Color(1.0, 0.82, 0.60)
			sun.energy = 0.65
			fire_light.color = Color(1.0, 0.28, 0.03)
			fire_light.energy = 1.90
			fill_light.color = Color(0.40, 0.56, 0.98)
			fill_light.energy = 0.48
			fog.modulate = Color(0.85, 0.88, 1.0, 0.65)
			fireflies.modulate = Color(1.0, 0.85, 0.45, 1.0)
			_grade(0.62, 1.22, Vector3(0.45, 0.58, 0.95), Vector3(1.00, 0.78, 0.52), 0.55, 0.52, 0.95)
			grade_mat.set_shader_parameter("sun_glow", 0.65)
			grade_mat.set_shader_parameter("directional_light", 0.22)
		"overcast":
			canvas_mod.color = Color(0.66, 0.72, 0.78)
			sun.color = Color(0.78, 0.86, 1.0)
			sun.energy = 0.38
			fire_light.color = Color(1.0, 0.62, 0.30)
			fire_light.energy = 0.9
			fill_light.color = Color(0.60, 0.72, 0.90)
			fill_light.energy = 0.45
			fog.modulate = Color(0.78, 0.84, 0.92, 0.9)
			fireflies.modulate = Color(0.9, 0.9, 0.9, 0.35)
			_grade(0.55, 1.12, Vector3(0.58, 0.70, 0.88), Vector3(0.90, 0.94, 1.0), 0.30, 0.42, 0.90)
			grade_mat.set_shader_parameter("sun_glow", 0.10)
			grade_mat.set_shader_parameter("directional_light", 0.10)
		"night":
			canvas_mod.color = Color(0.38, 0.46, 0.68)
			sun.color = Color(0.55, 0.70, 1.0)
			sun.energy = 0.22
			fire_light.color = Color(1.0, 0.48, 0.16)
			fire_light.texture_scale = 1.65
			fire_light.energy = 2.8
			fire_glow.scale = Vector2(2.7, 2.2)
			fire_glow.modulate = Color(1.0, 0.30, 0.06, 0.70)
			fill_light.color = Color(0.35, 0.50, 0.95)
			fill_light.energy = 0.22
			fog.modulate = Color(0.70, 0.78, 1.0, 1.0)
			fireflies.modulate = Color(1.0, 0.78, 0.30, 1.0)
			_grade(0.55, 1.18, Vector3(0.46, 0.56, 0.88), Vector3(1.00, 0.76, 0.50), 0.46, 0.55, 0.80)
			grade_mat.set_shader_parameter("sun_glow", 0.04)
			grade_mat.set_shader_parameter("directional_light", 0.22)


func _grade(sat: float, con: float, shadow: Vector3, highlight: Vector3, split: float, vig: float, expo: float) -> void:
	grade_mat.set_shader_parameter("saturation", sat)
	grade_mat.set_shader_parameter("contrast", con)
	grade_mat.set_shader_parameter("shadow_tint", shadow)
	grade_mat.set_shader_parameter("highlight_tint", highlight)
	grade_mat.set_shader_parameter("split_strength", split)
	grade_mat.set_shader_parameter("vignette_strength", vig)
	grade_mat.set_shader_parameter("exposure", expo)


func _hide_external_ui() -> void:
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if layer != post_layer:
			layer.visible = false


func _sprite(tex: Texture2D, pos: Vector2, z: int, mod: Color = Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	s.position = pos
	s.z_index = z
	s.modulate = mod
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(s)
	return s


func _atlas_sprite(sheet: Texture2D, region: Rect2, pos: Vector2, z: int, sc: float = 1.0) -> void:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = region
	var s := Sprite2D.new()
	s.texture = at
	s.centered = false
	s.offset = Vector2(-region.size.x / 2.0, -region.size.y)
	s.position = pos
	s.scale = Vector2(sc, sc)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(s)


func _contact_shadow(pos: Vector2, sx: float, alpha: float) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.position = pos + Vector2(0, -2)
	s.scale = Vector2(sx * 1.5, 0.35)
	s.modulate = Color(0.0, 0.0, 0.0, alpha)
	s.z_index = -1
	world.add_child(s)


func _occluder(pos: Vector2, size: Vector2) -> void:
	var occ := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	var hw := size.x * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, -size.y), Vector2(-hw, -size.y)
	])
	occ.occluder = poly
	occ.position = pos
	world.add_child(occ)


func _additive_material() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _near_path(p: Vector2) -> bool:
	var pts := [Vector2(0, 250), Vector2(55, 228), Vector2(120, 210), Vector2(178, 196),
		Vector2(235, 202), Vector2(295, 182), Vector2(350, 170), Vector2(420, 164), Vector2(480, 160)]
	for i in pts.size() - 1:
		if _dist_to_segment(p, pts[i], pts[i + 1]) < 26.0:
			return true
	return p.distance_to(Vector2(155, 170)) < 48.0


func _in_pond(p: Vector2) -> bool:
	var d := (p - Vector2(400, 60)) / Vector2(72, 46)
	return d.length() < 1.0


func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.dot(ab), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := OUT_DIR + file_name + ".png"
	var err := image.save_png(path)
	print("SHOT ", path, " ", image.get_width(), "x", image.get_height(), " err=", err)
