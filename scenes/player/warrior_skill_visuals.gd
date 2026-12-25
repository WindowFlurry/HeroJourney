extends Node2D

# Pairs of right/left poses, on the same grid and foot anchor as ClassSprite.
const SHEET := preload("res://scenes/visual/assets/actors/warrior_skills.png")
enum Pose { RUSH, CUT, FOLLOW, BASH, BRACE, GUARD, PARRY, RAISE }
const SILVER := Color("e2f3ff")
const STEEL := Color("9fbad2")
const GOLD := Color("ffcd73")
const EARTH := Color("c5a273")
const COUNTER_BEAT := 0.055

var action: StringName = &""
var age := 0.0
var duration := 0.0
var aim := Vector2.RIGHT
var origin := Vector2.ZERO
var contact := Vector2.INF
var shock_radius := 0.0
var empowered := false
var tier := 0
var focus := false
var guarding := false
var wave_age := 1.0
var wave_origin := Vector2.ZERO
var wave_aim := Vector2.RIGHT
var actor


func _ready() -> void:
	actor = get_parent()
	z_index = 1


func reset() -> void:
	action = &""
	guarding = false
	tier = 0
	focus = false
	wave_age = 1.0
	queue_redraw()


func play(kind: StringName, direction: Vector2, point: Vector2, radius: float, bonus: bool) -> void:
	if actor.profession != "warrior" or actor.dead or actor.sailing_mode:
		return
	if kind == &"wave":
		# The forged weapon can fire independently, including on the parry frame.
		wave_age = 0.0
		wave_origin = global_position
		wave_aim = direction
		if action != &"counter":
			Sfx.play("swing_sword", 1.23, -6.0)
		queue_redraw()
		return
	action = kind
	age = 0.0
	if kind != &"stop":
		aim = direction
	origin = global_position
	contact = point
	match action:
		&"charge":
			duration = 0.23 # _move_player already supplies the initial rush.
		&"stop":
			duration = 0.13
			if contact.is_finite():
				Sfx.play("hit_blunt", 0.86, -1.5)
			Sfx.play("hurt_shield", 1.14, -10.0)
		&"slash":
			duration = 0.30
			Sfx.play("swing_sword", 0.88, -5.0 if contact.is_finite() else -1.0)
			if contact.is_finite():
				Sfx.play("hit_blade", 0.93, -1.0)
		&"shock":
			duration = 0.34
			shock_radius = radius
			empowered = bonus
			origin += direction * 24.0
			Sfx.play("hit_blunt", 0.72 if radius > 62 else 0.88, -1.0)
			Sfx.play("hurt_shield", 0.9 if bonus else 0.78, -6.0)
		&"guard":
			duration = 0.13
			guarding = true
			Sfx.play("hurt_shield", 0.85, -6.0)
		&"counter":
			duration = 0.30
			guarding = false
			Sfx.play("hit_blade", 1.32, -1.0)
		&"focus":
			duration = 0.25
			Sfx.play("swing_sword", 1.28, -7.0)
	apply_pose()
	queue_redraw()


func advance(delta: float, runtime) -> void:
	if actor.sailing_mode:
		reset()
		return
	var old_age := age
	age += delta
	wave_age += delta
	if action == &"counter" and old_age < COUNTER_BEAT and age >= COUNTER_BEAT:
		Sfx.play("swing_sword", 1.18, -3.5)
	if action == &"focus" and old_age < 0.14 and age >= 0.14:
		Sfx.play("hit_blade", 1.48, -9.0)
	if age >= duration:
		action = &""
	var resource: float = runtime.resource_value if runtime.has_war_intent else 0.0
	var next := 2 if resource >= 85 else (1 if resource >= 50 else 0)
	if next > tier:
		Sfx.play("hurt_shield", 1.25 if next == 1 else 0.98, -11.0)
	var was_visible := guarding or focus or tier > 0
	tier = next
	focus = runtime.sword_focus_time > 0.0
	guarding = runtime.counter_stance_time > 0.0
	if was_visible or guarding or focus or tier > 0 or old_age < duration or wave_age - delta < 0.18:
		queue_redraw()


func apply_pose() -> bool:
	var pose := -1
	var right: bool = aim.x > 0 if absf(aim.x) > 0.01 else actor.class_facing_right
	match action:
		&"charge": pose = Pose.RUSH
		&"stop": pose = Pose.BRACE
		&"slash": pose = Pose.CUT if age < 0.095 else Pose.FOLLOW
		&"shock": pose = Pose.BASH if age < 0.15 else Pose.BRACE
		&"guard": pose = Pose.BRACE if age < 0.045 else Pose.GUARD
		&"counter":
			pose = Pose.PARRY if age < COUNTER_BEAT else (Pose.CUT if age < 0.16 else Pose.FOLLOW)
		&"focus": pose = Pose.RAISE
		_:
			if guarding and actor.class_attack_pose_timer <= 0 and actor.class_walk_step < 0:
				pose = Pose.GUARD
				right = actor.class_facing_right
	if pose < 0:
		return false
	if actor.class_sprite.texture != SHEET:
		actor.class_sprite.texture = SHEET
	actor.class_sprite.frame = pose * 2 + (0 if right else 1)
	return true


func _draw() -> void:
	if not is_instance_valid(actor) or actor.dead or actor.profession != "warrior" or actor.sailing_mode:
		return
	var model: Sprite2D = actor.class_sprite
	var side := 1.0 if model.frame % 2 == 0 else -1.0
	if model.texture != SHEET:
		side = 1.0 if actor.class_facing_right else -1.0
	var local_origin := to_local(origin)
	match action:
		&"charge":
			for i in 3:
				var toe := -aim * (8 + i * 8) + Vector2(0, 6 - i * 2)
				draw_rect(Rect2(toe.round(), Vector2(3, 2)), Color(EARTH, 0.8 - i * 0.2))
		&"stop":
			_sparks(Vector2(side * 13, 0), age, STEEL)
		&"slash":
			_edge(local_origin, aim, 46, 58, age, SILVER)
		&"shock":
			var t := minf(1.0, age / 0.23)
			var r := shock_radius * (1 - (1 - t) * (1 - t))
			for i in 12:
				var a := i * TAU / 12
				var fragment := local_origin + Vector2.from_angle(a) * r
				draw_arc(local_origin, r, a, a + 0.26, 5, Color(STEEL, 0.65 * (1 - t)), 1)
				draw_rect(Rect2(fragment.round(), Vector2(2, 2)), Color(EARTH, 1 - t))
			_sparks(Vector2(19 * side, 0), age, GOLD if empowered else SILVER)
		&"counter":
			_sparks(Vector2(14 * side, -7), age, GOLD)
			if age >= COUNTER_BEAT:
				_edge(local_origin, aim, 46, 76, age - COUNTER_BEAT, SILVER)
		&"focus":
			var point := Vector2(side * 10, -15 - minf(1, age / 0.14) * 9).round()
			draw_line(point - Vector2(2, 0), point + Vector2(2, 0), GOLD, 1)
			draw_line(point - Vector2(0, 2), point + Vector2(0, 2), SILVER, 1)
	if contact.is_finite() and action != &"":
		_sparks(to_local(contact), age, SILVER)
	if wave_age < 0.18:
		_edge(to_local(wave_origin), wave_aim, 120, 68, wave_age, GOLD)
	if guarding:
		var x := side * (5 if model.texture == SHEET else 9)
		draw_arc(Vector2(x, -4), 9, -1.0 if side > 0 else PI - 1.0, 1.0 if side > 0 else PI + 1.0, 9, Color(STEEL, 0.85), 1)
	if focus or tier > 0:
		_blade_tint(model, side)


func _blade_tint(model: Sprite2D, side: float) -> void:
	var tint := GOLD if focus else Color("f29b52")
	if model.texture == SHEET:
		if model.frame in [14, 15]:
			draw_line(Vector2(10 * side, -15), Vector2(10 * side, -24), tint, 1)
		return
	var idx := model.frame
	if idx in [2, 3]:
		draw_line(Vector2(10 * side, -15), Vector2(10 * side, -24), tint, 1)
	elif idx in [12, 13, 14, 15]:
		draw_line(Vector2(12 * side, -3), Vector2(22 * side, 2 if idx < 14 else -3), tint, 1)
	else:
		var bob := -2 if idx in [5, 8] else (1 if idx in [10, 11] else 0)
		draw_line(Vector2(2 * side, 2 + bob), Vector2(15 * side, 7 + bob), tint, 1)
		if tier == 2:
			draw_line(Vector2(-7 * side, -4 + bob), Vector2(-13 * side, 3 + bob), Color("dc6944"), 1)


func _sparks(center: Vector2, time: float, tint: Color) -> void:
	if time >= 0.14:
		return
	var t := time / 0.14
	for i in 5:
		var v := Vector2.from_angle(i * 2.5 - 1.2)
		var a := center + v * (1 + t * (6 + i))
		draw_line(a.round(), (a + v * 3).round(), Color(tint, 1.0 - t), 1)


func _edge(center: Vector2, facing: Vector2, reach: float, angle: float, time: float, tint: Color) -> void:
	if time >= 0.18:
		return
	var t := time / 0.18
	var half := deg_to_rad(angle)
	var radius := reach * (0.57 + 0.43 * t)
	var a := facing.angle()
	# Taper the two tips and let the trailing end disappear first.
	var sweep := 1.0 if facing.x >= 0 else -1.0
	var start := a - sweep * half * (1.0 - t)
	var end := a + sweep * half
	draw_arc(center, radius, start, end, 24, Color(tint, 1.0 - t), 1)
	draw_arc(center, radius - 1.5, lerpf(start, end, 0.23), lerpf(start, end, 0.86), 18, Color(tint, 0.9 * (1.0 - t)), 2)
	draw_arc(center, radius - 3, lerpf(start, end, 0.46), lerpf(start, end, 0.74), 9, Color(STEEL, 0.6 * (1.0 - t)), 1)
