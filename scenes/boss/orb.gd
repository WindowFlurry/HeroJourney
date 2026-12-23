extends Node2D

const BURST := preload("res://graphics/boss/orb_burst.png")
const FOG_ZONE := preload("res://graphics/boss/fog_zone.png")
const SHOCKWAVE := preload("res://scenes/visual/assets/shockwave.png")
const GLOW := preload("res://graphics/fx/glow_white.png")

var direction := Vector2.RIGHT
var speed := 50.0
var damage := 1
var life := 5.0
var exploded := false

var player


func _ready() -> void:
	add_to_group("BossEffects")
	player = get_tree().get_first_node_in_group("Player")
	rotation = direction.angle()
	_add_glow_and_trail()


func _add_glow_and_trail() -> void:
	var glow := Sprite2D.new()
	glow.texture = GLOW
	glow.scale = Vector2(1.1, 1.1)
	glow.modulate = Color(0.55, 0.35, 1.0, 0.55)
	glow.z_index = -1
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = gm
	add_child(glow)

	var trail := GPUParticles2D.new()
	trail.texture = GLOW
	trail.amount = 20
	trail.lifetime = 0.45
	trail.preprocess = 0.2
	trail.local_coords = false
	trail.emitting = true
	trail.z_index = -1
	trail.visibility_rect = Rect2(-120, -120, 240, 240)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 5.0
	mat.direction = Vector3(0, 0, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 2.0
	mat.initial_velocity_max = 10.0
	mat.gravity = Vector3(0, 0, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.20
	mat.color = Color(0.55, 0.35, 1.0, 0.65)
	trail.process_material = mat
	var tm := CanvasItemMaterial.new()
	tm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	trail.material = tm
	add_child(trail)


func _process(delta: float) -> void:
	if exploded:
		return
	global_position += direction * speed * delta
	life -= delta
	if player != null:
		var center: Vector2 = player.global_position + Vector2(0, -12)
		if global_position.distance_to(center) <= 18.0:
			_explode()
			return
	if life <= 0.0:
		_explode()
		return
	rotation += delta * 2.0


func _explode() -> void:
	if exploded:
		return
	exploded = true
	if player != null:
		var center: Vector2 = player.global_position + Vector2(0, -12)
		if global_position.distance_to(center) <= 42.0:
			player.call("take_damage", damage, true)
	var parent := get_parent()
	if parent == null:
		queue_free()
		return

	var burst := Sprite2D.new()
	burst.texture = BURST
	parent.add_child(burst)
	burst.global_position = global_position
	burst.z_index = 3
	var tb := burst.create_tween()
	tb.set_parallel(true)
	tb.tween_property(burst, "scale", Vector2(1.7, 1.7), 0.3)
	tb.tween_property(burst, "modulate:a", 0.0, 0.3)
	tb.chain().tween_callback(burst.queue_free)

	var ring := Sprite2D.new()
	ring.texture = SHOCKWAVE
	parent.add_child(ring)
	ring.global_position = global_position
	ring.z_index = 3
	ring.modulate = Color(0.65, 0.45, 1.0, 0.85)
	var ring_tween := ring.create_tween()
	ring_tween.set_parallel(true)
	ring_tween.tween_property(ring, "scale", Vector2(2.0, 2.0), 0.4)
	ring_tween.tween_property(ring, "modulate:a", 0.0, 0.4)
	ring_tween.chain().tween_callback(ring.queue_free)

	_burst(global_position, Color(0.55, 0.35, 1.0, 0.9))
	if player != null and is_instance_valid(player) and player.has_method("_shake_screen"):
		var center: Vector2 = player.global_position + Vector2(0, -12)
		if global_position.distance_to(center) <= 90.0:
			player.call("_shake_screen", 3.0, 0.16)

	var fog := Sprite2D.new()
	fog.texture = FOG_ZONE
	parent.add_child(fog)
	fog.global_position = global_position
	fog.z_index = 1
	var tf := fog.create_tween()
	tf.tween_interval(2.2)
	tf.tween_property(fog, "modulate:a", 0.0, 1.0)
	tf.tween_callback(fog.queue_free)

	queue_free()


func _burst(pos: Vector2, color: Color) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW
	p.amount = 18
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = true
	p.z_index = 3
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-140, -140, 280, 280)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 8.0
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 35.0
	mat.initial_velocity_max = 95.0
	mat.gravity = Vector3(0, 50, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.24
	mat.damping_min = 20.0
	mat.damping_max = 40.0
	mat.color = color
	p.process_material = mat
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	get_parent().add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
