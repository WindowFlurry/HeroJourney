extends Node2D

# Ground marks are world-anchored, even if the caster moves during release.
const ICE := Color("62dafa")
const GOLD := Color("ffb252")
const FIRE := Color("ff6636")
var tint: Color
var shape := PackedVector2Array()
var duration: float
var elapsed := 0.0
var band := 0.0
var radius := 0.0


static func make(caster: Node2D, at: Vector2, color: Color, seconds: float):
	var mark = new()
	mark.tint = color
	mark.duration = seconds
	mark.z_index = 3
	caster.add_child(mark)
	mark.top_level = true
	mark.global_position = at
	return mark


func sector(reach: float, direction := Vector2.RIGHT, half_angle := PI) -> void:
	if half_angle < PI:
		shape.append(Vector2.ZERO)
	for i in 65:
		shape.append(direction.rotated(half_angle * (i / 32.0 - 1.0)) * reach)
	shape.append(shape[0])
	queue_redraw()


func lane(end: Vector2, width: float) -> void:
	var axis := end - global_position
	var side := axis.normalized().orthogonal() * width
	for i in 13:
		shape.append(axis + side.rotated(i * PI / 12))
	for i in 13:
		shape.append(-side.rotated(i * PI / 12))
	shape.append(shape[0])
	queue_redraw()


func ring(r: float, thickness: float) -> void:
	radius = r
	band = thickness
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration + 0.22:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var progress := clampf(elapsed / duration, 0.0, 1.0)
	var flash := elapsed >= duration
	var opacity := 1.0 - smoothstep(duration, duration + 0.22, elapsed)
	var rim := Color(tint.lerp(Color.WHITE, 0.75 if flash else 0.2), opacity)
	var fill := Color(tint, opacity * (0.48 if flash else 0.1 + 0.13 * progress))
	if band > 0:
		draw_arc(Vector2.ZERO, radius, 0, TAU, 96, fill, band * 2)
		for r in [radius - band, radius + band]:
			draw_arc(Vector2.ZERO, r, 0, TAU, 96, rim, 1.0)
		draw_arc(Vector2.ZERO, radius, 0, TAU * progress, 96, rim, 2.0)
	elif shape.size() > 2:
		draw_colored_polygon(shape, fill)
		draw_polyline(shape, Color("291925", opacity * 0.7), 3.0)
		draw_polyline(shape, rim, 1.0)
		if progress > 0.01:
			draw_polyline(Transform2D(0, Vector2.ONE * progress, 0, Vector2.ZERO) * shape, rim, 1.0)


static func hit(actor: Sprite2D, color: Color) -> void:
	actor.self_modulate = Color.WHITE.lerp(color, 0.48) * Color(1.65, 1.65, 1.65, 1.0)
	actor.create_tween().tween_property(actor, "self_modulate", Color.WHITE, 0.13)


static func pulse(actor: Sprite2D, color: Color, collapse := false) -> void:
	var fx := Node2D.new()
	actor.add_child(fx)
	fx.z_index = 2
	fx.draw.connect(func():
		for i in 16:
			var ray := Vector2.RIGHT.rotated(TAU * i / 16)
			fx.draw_line(ray * 22, ray * (34 if i % 2 else 48), color, 2)
			fx.draw_rect(Rect2((ray * 53).round(), Vector2(2, 2)), Color.WHITE)
	)
	var anim := fx.create_tween().set_parallel()
	anim.tween_property(fx, "scale", Vector2.ONE * 1.65, 0.5).from(Vector2.ONE * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	anim.tween_property(fx, "modulate:a", 0.0, 0.4).set_delay(0.1)
	anim.chain().tween_callback(fx.queue_free)
	if collapse:
		actor.frame = actor.frame / 6 * 6 + 5
		actor.create_tween().tween_property(actor, "position:y", -48.0, 0.55).set_trans(Tween.TRANS_QUAD)
