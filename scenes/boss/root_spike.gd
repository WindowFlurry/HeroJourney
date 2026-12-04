extends Node2D

const GLOW := preload("res://graphics/fx/glow_white.png")

var damage := 12
var player


func _ready() -> void:
	add_to_group("BossEffects")
	player = get_tree().get_first_node_in_group("Player")
	modulate.a = 0.0
	position.y += 12.0
	var up := create_tween()
	up.set_parallel(true)
	up.tween_property(self, "position:y", position.y - 12.0, 0.14)
	up.tween_property(self, "modulate:a", 1.0, 0.1)
	var seq := create_tween()
	seq.tween_interval(0.18)
	seq.tween_callback(_hit_player)
	seq.tween_interval(0.38)
	seq.tween_callback(_retract)
	_dust()


func _dust() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW
	p.amount = 12
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = true
	p.z_index = 3
	p.position = global_position
	p.local_coords = false
	p.visibility_rect = Rect2(-80, -80, 160, 160)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 8.0
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 160.0
	mat.initial_velocity_min = 25.0
	mat.initial_velocity_max = 65.0
	mat.gravity = Vector3(0, 80, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.20
	mat.damping_min = 15.0
	mat.damping_max = 30.0
	mat.color = Color(0.42, 0.30, 0.16, 0.8)
	p.process_material = mat
	get_parent().add_child(p)
	p.global_position = global_position
	p.finished.connect(p.queue_free)


func _hit_player() -> void:
	if player != null and is_instance_valid(player):
		if global_position.distance_to(player.global_position) <= 22.0:
			player.call("take_damage", damage, true)
			if player.has_method("_shake_screen"):
				player.call("_shake_screen", 2.8, 0.14)


func _retract() -> void:
	var down := create_tween()
	down.set_parallel(true)
	down.tween_property(self, "position:y", position.y + 14.0, 0.25)
	down.tween_property(self, "modulate:a", 0.0, 0.25)
	down.chain().tween_callback(queue_free)
