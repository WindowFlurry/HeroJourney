extends Node2D

const MAGE := preload("res://scenes/visual/assets/actors/mage_skills.png")
const RANGER := preload("res://scenes/visual/assets/actors/ranger_skills.png")
const ICE := Color("b6ebfa")
const LEAF := Color("c9e995")
const LIGHT := Color("fff7d6")
const ARCANE := Color("86baff")
const EMBER := Color("ffab54")
const INK := Color("433343")
const DURATIONS := {
	&"roll": 0.28, &"triple": 0.27, &"pierce": 0.32, &"gale": 0.25, &"trap": 0.25,
	&"blink": 0.1, &"land": 0.14, &"charge": 0.65, &"release": 0.21,
	&"frost": 0.32, &"meteor": 0.34,
}
const RANGER_ACTIONS := [&"roll", &"triple", &"pierce", &"gale", &"trap", &"snap"]

var actor
var action: StringName = &""
var age := 0.0
var right := true
var tier := 0
var sheet: Texture2D
var effects: Array[Dictionary] = []
var last_ember_frame := -1


func _ready() -> void:
	actor = get_parent()
	z_index = 1


func reset() -> void:
	action = &""
	effects.clear()
	tier = 0
	queue_redraw()


func play(kind: StringName, direction: Vector2, point: Vector2) -> void:
	if actor.dead or actor.sailing_mode or actor.profession not in ["ranger", "mage"]:
		return
	if (kind in RANGER_ACTIONS) != (actor.profession == "ranger"):
		return
	if DURATIONS.has(kind):
		# A delayed orb may resolve during the next skill. Do not replace a blink
		# or a newer attack with the older cast's follow-through.
		if kind != &"release" or action == &"charge" or (action == &"" and actor.class_attack_pose_timer <= 0):
			action = kind
			age = 0.0
			right = direction.x > 0 if absf(direction.x) > 0.01 else actor.class_facing_right
			sheet = MAGE if actor.profession == "mage" else RANGER
			apply_pose()
	match kind:
		&"roll": Sfx.play("roll_cloth", 1.0, -3.0)
		&"triple": Sfx.play("bow_release", 0.94, 0.0)
		&"pierce": Sfx.play("bow_release", 0.76, -1.0)
		&"gale":
			Sfx.play("bow_release", 1.14, -2.0)
			Sfx.play("dash", 1.3, -9.0)
		&"trap": Sfx.play("trap_set", 1.0, -4.0)
		&"snap":
			Sfx.play("trap_snap", 1.0, -1.0)
			_effect(kind, point, 0.15)
		&"blink":
			Sfx.play("dash", 1.34, -4.0)
			_effect(kind, point, 0.18)
		&"land":
			Sfx.play("staff_cast", 1.32, -5.0)
			_effect(kind, point, 0.20)
		&"charge": Sfx.play("charge", 0.78, -4.0)
		&"release": Sfx.play("staff_cast", 0.86, -1.0)
		&"frost":
			Sfx.play("frost_crack", 1.0, -2.0)
			_effect(kind, point, 0.30)
		&"meteor": Sfx.play("staff_cast", 0.74, -6.0)
		&"fall": Sfx.play("meteor_fall", 1.0, -4.0)
		&"impact":
			Sfx.play("meteor_impact", 1.0, -1.0)
			_effect(kind, point, 0.34)
		&"ember":
			if last_ember_frame != Engine.get_process_frames():
				last_ember_frame = Engine.get_process_frames()
				Sfx.play("hit_magic", 1.25, -10.0)
			_effect(kind, point, 0.21)
	queue_redraw()


func _effect(kind: StringName, point: Vector2, lifetime: float) -> void:
	if effects.size() < 12:
		effects.append({"kind": kind, "point": point, "age": 0.0, "life": lifetime})


func advance(delta: float, runtime) -> void:
	if actor.sailing_mode:
		reset()
		return
	var dirty := action != &"" or tier > 0 or not effects.is_empty()
	age += delta
	if action != &"" and age >= DURATIONS[action]:
		action = &""
	for i in range(effects.size() - 1, -1, -1):
		effects[i].age += delta
		if effects[i].age >= effects[i].life:
			effects.remove_at(i)
	var next := 0
	if actor.profession == "ranger" and runtime.has_focus:
		next = 2 if runtime.resource_value >= 100 else (1 if runtime.resource_value >= 60 else 0)
		if next > tier:
			Sfx.play("bow_release", 1.42 if next == 2 else 1.18, -12.0)
	elif actor.profession == "mage" and runtime.has_arcane and runtime.resource_surge_time > 0:
		next = 1
		if tier == 0:
			Sfx.play("charge", 1.38, -9.0)
	tier = next
	if dirty or tier > 0:
		queue_redraw()


func apply_pose() -> bool:
	var pose: int
	match action:
		&"roll": pose = mini(3, int(age / 0.07))
		&"trap": pose = 0
		&"triple": pose = 4 if age < 0.12 else 7
		&"pierce": pose = 5 if age < 0.15 else 7
		&"gale": pose = 6 if age < 0.12 else 7
		&"blink": pose = 0
		&"land": pose = 1
		&"charge": pose = 1 if age < 0.16 else 2
		&"release": pose = 3
		&"frost": pose = 4 if age < 0.17 else 5
		&"meteor": pose = 6 if age < 0.21 else 7
		_: return false
	if actor.class_sprite.texture != sheet:
		actor.class_sprite.texture = sheet
	actor.class_sprite.frame = pose * 2 + (0 if right else 1)
	return true


func _draw() -> void:
	if actor.dead or actor.sailing_mode:
		return
	var side := 1 if right else -1
	if action == &"charge":
		var tip := Vector2(15 * side, -16) if age < 0.16 else Vector2(16 * side, -20)
		var amount := minf(1, age / 0.65)
		draw_circle(tip, roundf(2 + 4 * amount), ARCANE)
		draw_circle(tip, roundf(1 + 2 * amount), LIGHT)
		for i in 4:
			var p := tip + Vector2.from_angle(i * PI/2 + age * 5) * (14 - 7 * amount)
			draw_rect(Rect2(p.round(), Vector2(2, 2)), ICE)
	elif action == &"roll":
		for i in 3:
			var p := Vector2(-side * (8 + i * 4), 6 - (i % 2) * 2)
			draw_rect(Rect2(p, Vector2(3, 2)), Color("b99062"))
	elif tier > 0 and action == &"" and actor.class_attack_pose_timer <= 0:
		var facing := 1 if actor.class_facing_right else -1
		var y := -2 if actor.class_sprite.frame in [5, 8] else (1 if actor.class_sprite.frame in [10, 11] else 0)
		if actor.profession == "mage":
			var tip := Vector2(17 * facing, -10 + y)
			draw_circle(tip, 4, ICE, false, 1)
			draw_line(tip - Vector2(0, 3), tip + Vector2(0, 2), LIGHT, 1)
		else:
			var nock := Vector2(13 * facing, -8 + y)
			draw_line(nock, nock + Vector2(facing, -3), LEAF, 1)
			if tier == 2:
				draw_line(nock - Vector2(2, 2), nock + Vector2(2, -2), LIGHT, 1)
	for effect in effects:
		_draw_effect(effect.kind, to_local(effect.point), effect.age / effect.life)


func _draw_effect(kind: StringName, center: Vector2, t: float) -> void:
	var alpha := 1.0 - t * t
	if kind == &"snap":
		draw_arc(center, 7, PI, TAU, 12, Color(INK, alpha), 3)
		draw_line(center - Vector2(7, 0), center + Vector2(7, 0), Color(ICE, alpha), 2)
	var frost := kind == &"frost"
	var fire := kind in [&"impact", &"ember"]
	var size := 88 if frost else (112 if kind == &"impact" else 26)
	var radius := roundf(size * (1.0 - (1.0-t) * (1.0-t)))
	var color := EMBER if fire else (ICE if frost else ARCANE)
	if kind == &"snap":
		color = LIGHT
	var count := 16 if size > 30 else 7
	for i in count:
		var angle := TAU * i / count
		var v := Vector2.from_angle(angle)
		var tip := (center + v * radius).round()
		if frost:
			draw_arc(center, radius, angle, angle + 0.28, 6, Color(ICE, alpha * 0.82), 1)
			var foot := tip - v * (6 + (i % 3) * 2)
			draw_colored_polygon([tip, foot + v.orthogonal() * 2, foot - v.orthogonal() * 2], Color(ARCANE, alpha))
			draw_line(foot, tip, Color(LIGHT, alpha), 1)
		else:
			tip -= v * (i % 3) * radius * 0.14
			draw_line(tip.round(), (tip - v * 4).round(), Color(color, alpha), 2)
	if kind == &"impact":
		draw_circle(center, 19 * (1 - t), Color(EMBER, alpha * 0.6))
		draw_circle(center, 8 * (1 - t), Color(LIGHT, alpha))
