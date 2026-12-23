extends Node2D

# Boss island atmosphere: obsidian framing, embers, local red/green light,
# and a boss mood blend when the player steps onto the island.
# Visual only; no collision, damage or quest changes.

const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")
const FOG: Texture2D = preload("res://graphics/fx/fog_particle_light.png")
const PILLAR: Texture2D = preload("res://graphics/boss/obsidian_pillar.png")
const SHARD: Texture2D = preload("res://graphics/boss/obsidian_shard.png")
const LIGHT: Texture2D = preload("res://graphics/camp/light_radial.png")

var player: Node2D
var mood: Node
var boss_fog: Node
var boss_light: PointLight2D
var rune_glow: Sprite2D
var boss_mode := false
var elapsed := 0.0
var embers: GPUParticles2D


func _ready() -> void:
	player = get_tree().get_first_node_in_group("Player")
	mood = get_parent().get_node_or_null("Mood")
	boss_fog = get_parent().get_node_or_null("BossFog")
	_add_pillars()
	_add_lights()
	_add_particles()


func _process(delta: float) -> void:
	elapsed += delta
	if boss_light != null:
		boss_light.energy = 1.55 * (0.90 + sin(elapsed * 7.0) * 0.06 + sin(elapsed * 13.0) * 0.04)
	if rune_glow != null:
		rune_glow.modulate.a = 0.30 + sin(elapsed * 2.0) * 0.08
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
		return
	var on_island := player.global_position.y > 1265.0 and player.global_position.y < 1545.0 \
		and player.global_position.x > 255.0 and player.global_position.x < 690.0
	if on_island and not boss_mode:
		boss_mode = true
		if mood != null and mood.has_method("blend_to"):
			mood.call("blend_to", "boss", 2.0)
		if boss_fog != null and boss_fog.has_method("force_clear"):
			boss_fog.call("force_clear")
	elif not on_island and boss_mode and not Global.boss_defeated:
		boss_mode = false
		if mood != null and mood.has_method("blend_to"):
			mood.call("blend_to", "birch", 2.0)


func _add_pillars() -> void:
	var spots := [
		Vector2(312, 1348), Vector2(626, 1348),
		Vector2(300, 1502), Vector2(634, 1502),
	]
	for i in spots.size():
		var p: Vector2 = spots[i]
		_contact_shadow(p)
		var pillar := _sprite(PILLAR, p, 1.0, 1)
		pillar.modulate = Color(0.72, 0.78, 0.80)
	for p in [Vector2(350, 1440), Vector2(590, 1430), Vector2(470, 1510)]:
		_contact_shadow(p)
		var shard := _sprite(SHARD, p, 0.9, 1)
		shard.modulate = Color(0.70, 0.76, 0.80)
		shard.rotation = deg_to_rad(randf_range(-18.0, 18.0))


func _add_lights() -> void:
	boss_light = PointLight2D.new()
	boss_light.texture = LIGHT
	boss_light.texture_scale = 5.2
	boss_light.position = Vector2(520, 1400)
	boss_light.color = Color(1.0, 0.36, 0.10)
	boss_light.energy = 1.55
	boss_light.shadow_enabled = false
	add_child(boss_light)

	var fill := PointLight2D.new()
	fill.texture = LIGHT
	fill.texture_scale = 5.8
	fill.position = Vector2(390, 1360)
	fill.color = Color(0.38, 0.58, 0.95)
	fill.energy = 0.55
	fill.shadow_enabled = false
	add_child(fill)

	rune_glow = Sprite2D.new()
	rune_glow.texture = GLOW
	rune_glow.position = Vector2(420, 1360)
	rune_glow.scale = Vector2(2.2, 1.8)
	rune_glow.modulate = Color(0.55, 0.95, 0.72, 0.32)
	rune_glow.z_index = 3
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rune_glow.material = mat
	add_child(rune_glow)


func _add_particles() -> void:
	embers = _particles(GLOW, 34, 6.0, Vector2(470, 1400), Vector2(150, 80),
		Vector2(4.0, 14.0), 0.05, 0.12, Color(1.0, 0.42, 0.12, 0.85), true, 4)
	_particles(FOG, 12, 9.0, Vector2(460, 1390), Vector2(180, 100),
		Vector2(1.0, 4.0), 0.8, 1.4, Color(0.30, 0.44, 0.34, 0.08), false, 3)


func _particles(texture: Texture2D, amount: int, life: float, pos: Vector2, box: Vector2,
		vel: Vector2, s_min: float, s_max: float, color: Color, additive: bool, z: int) -> GPUParticles2D:
	var particles := GPUParticles2D.new()
	particles.texture = texture
	particles.amount = amount
	particles.lifetime = life
	particles.preprocess = life
	particles.position = pos
	particles.local_coords = false
	particles.visibility_rect = Rect2(-300, -220, 700, 500)
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	particles.z_index = z
	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(box.x, box.y, 1.0)
	particle_material.direction = Vector3(0, -1, 0)
	particle_material.spread = 28.0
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
	return particles


func _contact_shadow(pos: Vector2) -> void:
	var shadow := Sprite2D.new()
	shadow.texture = GLOW
	shadow.position = pos + Vector2(0, -3)
	shadow.scale = Vector2(1.8, 0.4)
	shadow.modulate = Color(0.0, 0.0, 0.0, 0.34)
	shadow.z_index = 0
	add_child(shadow)


func _sprite(texture: Texture2D, pos: Vector2, sprite_scale: float, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = pos
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.z_index = z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	return sprite
