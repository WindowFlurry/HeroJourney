extends RefCounted

# 三关统一光影 / 装饰 / 音效预算与构建工具。
# 白桦林地为基准：Mood 2 灯 + 焦点投影光 + 辅光 = 4 盏常态 Light2D，
# 5 套粒子共 66 个，1 层 grade 后期 + 1 层 GlobalFog，遮挡体 ≤ 20。
# 修道院与赤烬海岸通过本工具生成同构节点，tests/visual/three_level_atmosphere_smoke.gd 会核对预算。

const SCENERY_MOOD: Script = preload("res://scenes/visual/scenery_mood.gd")
const CROW_SCENE: PackedScene = preload("res://scenes/level/crow.tscn")
const LIGHT_TEX: Texture2D = preload("res://graphics/camp/light_radial.png")
const GLOW_TEX: Texture2D = preload("res://graphics/fx/glow_white.png")
const FOG_TEX: Texture2D = preload("res://graphics/fx/fog_particle_light.png")

const BUDGET := {
	"total_lights": 4,
	"mood_lights": 2,
	"local_lights": 2,
	"shadow_lights": 1,
	"occluders_max": 20,
	"particle_systems": 5,
	"particle_total": 66,
	"post_layers": 1,
	"ambience_layers": 2,
	"crows": 4,
}

const FOCUS_FLICKER_BASE := 0.93
const FOCUS_FLICKER_FAST := 0.045
const FOCUS_FLICKER_SLOW := 0.025


static func make_mood(parent: Node, region_name: String, fill_pos: Vector2) -> Node2D:
	var mood := Node2D.new()
	mood.name = "Mood"
	mood.set_script(SCENERY_MOOD)
	mood.set("region", region_name)
	mood.set("fill_position", fill_pos)
	parent.add_child(mood)
	return mood


static func make_global_fog(parent: Node, alpha: float) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "GlobalFog"
	layer.layer = 1
	var rect := ColorRect.new()
	rect.name = "Overlay"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.anchor_left = 0.0
	rect.anchor_top = 0.0
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.offset_left = 0.0
	rect.offset_top = 0.0
	rect.offset_right = 0.0
	rect.offset_bottom = 0.0
	rect.color = Color(0.01, 0.01, 0.02, alpha)
	layer.add_child(rect)
	parent.add_child(layer)
	return layer


static func focus_energy(base_energy: float, elapsed: float) -> float:
	return base_energy * (
		FOCUS_FLICKER_BASE
		+ sin(elapsed * 11.0) * FOCUS_FLICKER_FAST
		+ sin(elapsed * 17.0) * FOCUS_FLICKER_SLOW
	)


static func make_point_light(parent: Node, light_name: String, pos: Vector2, color: Color,
		energy: float, light_scale: float, with_shadow: bool = false) -> PointLight2D:
	var light := PointLight2D.new()
	light.name = light_name
	light.texture = LIGHT_TEX
	light.position = pos
	light.color = color
	light.energy = energy
	light.texture_scale = light_scale
	light.shadow_enabled = with_shadow
	light.set_meta("base_energy", energy)
	parent.add_child(light)
	return light


static func make_focus_light(parent: Node, pos: Vector2, color: Color, energy: float, light_scale: float) -> PointLight2D:
	return make_point_light(parent, "FocusLight", pos, color, energy, light_scale, true)


static func make_accent_light(parent: Node, pos: Vector2, color: Color, energy: float, light_scale: float) -> PointLight2D:
	return make_point_light(parent, "AccentLight", pos, color, energy, light_scale, false)


static func make_glow(parent: Node, pos: Vector2, color: Color, glow_scale: Vector2, z: int = 5,
		additive: bool = true) -> Sprite2D:
	var glow := Sprite2D.new()
	glow.texture = GLOW_TEX
	glow.centered = true
	glow.position = pos
	glow.scale = glow_scale
	glow.modulate = color
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.z_index = z
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
	parent.add_child(glow)
	return glow


static func make_contact_shadow(parent: Node, pos: Vector2, size: Vector2, alpha: float = 0.36,
		z: int = 0) -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.texture = GLOW_TEX
	shadow.centered = true
	shadow.position = pos + Vector2(0, -2)
	shadow.scale = size
	shadow.modulate = Color(0.0, 0.0, 0.0, alpha)
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shadow.z_index = z
	parent.add_child(shadow)
	return shadow


static func make_particles(parent: Node, texture: Texture2D, amount: int, life: float, pos: Vector2,
		box: Vector2, vel: Vector2, s_min: float, s_max: float, color: Color, additive: bool,
		z: int, visibility_rect: Rect2) -> GPUParticles2D:
	var particles := GPUParticles2D.new()
	particles.texture = texture
	particles.amount = amount
	particles.lifetime = life
	particles.preprocess = life
	particles.position = pos
	particles.local_coords = false
	particles.visibility_rect = visibility_rect
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	particles.z_index = z
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(box.x, box.y, 1.0)
	material.direction = Vector3(0, -1, 0)
	material.spread = 35.0
	material.initial_velocity_min = vel.x
	material.initial_velocity_max = vel.y
	material.gravity = Vector3.ZERO
	material.scale_min = s_min
	material.scale_max = s_max
	material.color = color
	particles.process_material = material
	if additive:
		var canvas_material := CanvasItemMaterial.new()
		canvas_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		particles.material = canvas_material
	parent.add_child(particles)
	return particles


static func add_particle_suite(parent: Node, configs: Array, visibility_rect: Rect2) -> Array:
	var particles: Array = []
	for cfg in configs:
		var tex: Texture2D = FOG_TEX if str(cfg.get("tex", "glow")) == "fog" else GLOW_TEX
		particles.append(make_particles(
			parent,
			tex,
			int(cfg["amount"]),
			float(cfg["life"]),
			cfg["pos"],
			cfg["box"],
			cfg["vel"],
			float(cfg["s_min"]),
			float(cfg["s_max"]),
			cfg["color"],
			bool(cfg["additive"]),
			int(cfg["z"]),
			visibility_rect
		))
	return particles


static func make_occluder(parent: Node2D, pos: Vector2, size: Vector2, occluder_name: String = "Occluder") -> LightOccluder2D:
	var occ := LightOccluder2D.new()
	occ.name = occluder_name
	occ.position = pos
	var poly := OccluderPolygon2D.new()
	var half_w := size.x * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-half_w, 0.0), Vector2(half_w, 0.0),
		Vector2(half_w, -size.y), Vector2(-half_w, -size.y),
	])
	occ.occluder = poly
	parent.add_child(occ)
	return occ


static func add_crows(parent: Node, spots: Array, name_prefix: String = "Crow") -> Array:
	var crows: Array = []
	for i in spots.size():
		var crow := CROW_SCENE.instantiate() as Node2D
		if crow == null:
			continue
		crow.name = "%s%d" % [name_prefix, i + 1]
		crow.position = spots[i]
		crow.z_index = 3
		parent.add_child(crow)
		crows.append(crow)
	return crows
