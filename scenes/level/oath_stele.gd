extends Node2D

const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")
const RIM_SHADER: Shader = preload("res://scenes/level/oath_outline.gdshader")
const OATH_GOLD := Color(1.0, 0.78, 0.40)
const OATH_LIGHT := Color(1.0, 0.93, 0.68)
const GLOW_BASE := Vector2(1.4, 1.4)
const CONTRACT_DURATION := 1.7

signal contract_finished

@export var reveal_flag := "boss_defeated"
@export var lit_flag := "first_stele_lit"
@export var reveal_notice := "守护者倒下了，誓火石碑显现"
@export var lit_notice := "誓火石碑已点燃，白桦林地得到净化"
@export var victory_title := "白桦林地已净化"
@export var victory_location := "白桦林地"
@export var reveal_delay := 5.0
@export var oath_boss_id := ""

var player: Node2D
var camera_start: Vector2
var ignited := false
var hud
var label: Label
var glow: Sprite2D
var announced := false
var lit_visual := false
var allow_interact := false
var hint_active := false
var glow_tween: Tween
var contract_active := false
var contract_time := 0.0
var ring_progress := 0.0
var thread_gold: Line2D
var thread_light: Line2D
var chest_glow: Sprite2D
var embers: CPUParticles2D
var player_rim: Sprite2D
var player_sprite: Sprite2D
var player_cam: Camera2D
var contract_cam: Camera2D
var contract_sigil: Node2D
var contract_rune: Node2D


func _ready() -> void:
	add_to_group("OathSteles")
	player = get_tree().get_first_node_in_group("Player")
	hud = get_tree().get_first_node_in_group("HUD")
	_build_visual()
	visible = false
	allow_interact = bool(Global.get(reveal_flag))


func _build_visual() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	label = Label.new()
	label.text = "誓火石碑"
	label.position = Vector2(-45, -66)
	label.size = Vector2(90, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.4))
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 20
	add_child(label)

	glow = Sprite2D.new()
	glow.texture = GLOW
	glow.position = Vector2(0, -22)
	glow.scale = Vector2(1.4, 1.4)
	glow.modulate = Color(1.0, 0.55, 0.18, 0.0)
	glow.z_index = 1
	add_child(glow)


func _process(delta: float) -> void:
	if contract_active:
		_update_contract(delta)
		return
	if not bool(Global.get(reveal_flag)):
		visible = false
		return
	if not visible:
		visible = true
		if not announced:
			announced = true
			if hud != null:
				hud.call("show_notice", reveal_notice)
			if not allow_interact:
				var delay := create_tween()
				delay.tween_interval(reveal_delay)
				delay.tween_callback(_enable_interaction)
	if bool(Global.get(lit_flag)):
		_set_lit_visual()
		return
	if not allow_interact:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if hud == null or not is_instance_valid(hud):
		hud = get_tree().get_first_node_in_group("HUD")
	if player == null or hud == null:
		return
	if player.global_position.distance_to(global_position) <= 44.0:
		hint_active = true
		hud.call("show_hint", "[%s] 点燃誓火石碑" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			_light()
	elif hint_active:
		hint_active = false
		hud.call("hide_hint")


func _light() -> void:
	if bool(Global.get(lit_flag)):
		return
	var rank_before := WeaponForge.oath_forge_rank
	Global.set(lit_flag, true)
	# 路线解锁由 QuestSystem 根据三碑进度统一处理，Global 不再维护临时的路线字段。
	QuestSystem.sync_from_flags()
	var rank_after := WeaponForge.sync_rank_from_guardians()
	var rank_up := rank_after > rank_before
	if rank_up:
		WeaponForge.queue_rank_up_notice(rank_after)
	SaveGame.save_game(victory_location)
	_set_lit_visual()
	if hud != null:
		hint_active = false
		hud.call("hide_hint")
		if rank_up:
			hud.call("show_notice", WeaponForge.build_rank_up_message(rank_after), 3.2)
		else:
			hud.call("show_notice", lit_notice)
	# 先完成石碑与玩家的契约动画。战后三选一 UI 当前已隐藏：
	# 不再生成待选卡组或等待选择，契约动画结束后直接继续回城流程。
	await _play_contract_animation()
	if not is_inside_tree():
		return
	if rank_up and hud != null and is_instance_valid(hud):
		hud.call("show_notice", WeaponForge.build_rank_up_message(rank_after), 2.4)
	if OathChoice.ENABLED:
		await _offer_oath(0.0)
	else:
		_clear_pending_oath_offer()
	if not is_inside_tree():
		return
	# 给玩家一点时间看到契约完成，再回白鹿镇。
	await get_tree().create_timer(0.4).timeout
	if not is_inside_tree():
		return
	# 点亮石碑并完成契约后，沿原路回到白鹿镇对应方向的入口。
	Global.return_to_white_deer_town()


func _enable_interaction() -> void:
	if is_inside_tree():
		allow_interact = true


func _oath_boss_id() -> String:
	if not oath_boss_id.is_empty():
		return oath_boss_id
	match reveal_flag:
		"roland_defeated":
			return "roland"
		"ska_defeated":
			return "ska"
		_:
			return "moir"


func _clear_pending_oath_offer() -> void:
	Global.pending_oath_boss = ""
	Global.pending_oath_cards.clear()


func _offer_oath(delay: float = 0.0) -> void:
	if not OathChoice.ENABLED:
		_clear_pending_oath_offer()
		return
	var boss_id := _oath_boss_id()
	if boss_id.is_empty() or Global.oath_count_for_boss(boss_id) > 0:
		if delay > 0.0:
			await get_tree().create_timer(delay).timeout
		return
	if Global.pending_oath_boss.is_empty():
		# 先保存待选卡组，再延迟展示；这样点燃后立刻退出也不会丢奖励。
		OathChoice.queue_offer(boss_id, Global.profession, delay)
	elif delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if not Global.pending_oath_boss.is_empty():
		await OathChoice.choice_made


func _set_lit_visual() -> void:
	if lit_visual:
		return
	lit_visual = true
	label.text = "誓火石碑 · 已点燃"
	_start_glow_pulse()
	queue_redraw()


func _start_glow_pulse() -> void:
	if glow_tween != null and glow_tween.is_valid():
		glow_tween.kill()
	glow.scale = GLOW_BASE
	glow.modulate = Color(1.0, 0.55, 0.18, 0.8)
	glow_tween = create_tween().set_loops()
	glow_tween.tween_property(glow, "modulate:a", 0.85, 0.8)
	glow_tween.tween_property(glow, "modulate:a", 0.35, 0.8)


# ---------------------------------------------------------------- 契约动画
func _play_contract_animation() -> void:
	if contract_active:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player == null:
		return
	contract_active = true
	ignited = false
	label.text = "誓火石碑"
	contract_time = 0.0
	ring_progress = 0.0
	if glow_tween != null and glow_tween.is_valid():
		glow_tween.kill()
	glow.scale = GLOW_BASE
	glow.modulate = Color(1.0, 0.55, 0.18, 0.0)
	player.call("set_input_locked", true)
	_setup_contract_thread()
	_setup_contract_rim()
	_setup_contract_sigil()
	_setup_contract_rune()
	_setup_contract_camera()
	await contract_finished


func _update_contract(delta: float) -> void:
	contract_time += delta
	var t := contract_time
	var bow := smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.3, 0.6, t))
	var lift := smoothstep(0.94, 1.14, t) * (1.0 - smoothstep(1.16, 1.55, t))
	player.call("ritual_pose", global_position, bow, lift)
	ring_progress = smoothstep(0.49, 0.95, t)
	if not ignited and t >= 0.55:
		ignited = true
		label.text = "誓火石碑 · 已点燃"
		label.position.y = -79
		_setup_contract_embers()
		Sfx.play("craft", 0.9, 2.0)
	_update_contract_thread(smoothstep(0.12, 0.55, t))
	var boost := smoothstep(0.45, 0.65, t) * (1.0 - smoothstep(0.82, 1.6, t))
	glow.modulate.a = 0.55 * smoothstep(0.32, 0.55, t) + 0.4 * boost
	glow.scale = GLOW_BASE * (1.0 + 0.65 * boost)

	if contract_cam != null and is_instance_valid(contract_cam):
		var push := smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(1.12, 1.68, t))
		var focus := (global_position + player.global_position) * 0.5 + Vector2(0, -16)
		contract_cam.global_position = camera_start.lerp(focus, push)
		contract_cam.zoom = player_cam.zoom * (1.0 + 0.18 * push)

	if player_rim != null and is_instance_valid(player_rim) and player_sprite != null:
		player_rim.frame = player_sprite.frame
		player_rim.position = player_sprite.position
		player_rim.flip_h = player_sprite.flip_h
		player_rim.flip_v = player_sprite.flip_v
		player_rim.modulate.a = 1.0 if t < 1.15 else clampf(1.0 - (t - 1.15) / 0.4, 0.0, 1.0)

	if contract_sigil != null and is_instance_valid(contract_sigil):
		contract_sigil.global_position = player.global_position + Vector2(0, -34 - 10 * smoothstep(1.1, 1.55, t))
		var appear := smoothstep(1.15, 1.45, t)
		contract_sigil.modulate.a = appear * (1.0 - smoothstep(1.52, CONTRACT_DURATION, t))
		contract_sigil.visible = appear > 0.01
		contract_sigil.queue_redraw()

	if contract_rune != null and is_instance_valid(contract_rune):
		var rune_alpha := clampf(1.0 - maxf(0.0, t - 1.45) / 0.25, 0.0, 1.0)
		contract_rune.modulate.a = rune_alpha * smoothstep(0.43, 0.56, t)
		contract_rune.visible = rune_alpha > 0.01
		contract_rune.queue_redraw()

	queue_redraw()
	if t >= CONTRACT_DURATION:
		_finish_contract()


func _setup_contract_thread() -> void:
	thread_gold = Line2D.new()
	thread_gold.width = 1.0
	thread_gold.default_color = Color(OATH_GOLD, 0.95)
	thread_gold.antialiased = false
	thread_gold.z_index = 12
	add_child(thread_gold)
	thread_light = Line2D.new()
	thread_light.width = 0.25
	thread_light.default_color = OATH_LIGHT
	thread_light.antialiased = false
	thread_light.z_index = 13
	add_child(thread_light)
	chest_glow = Sprite2D.new()
	chest_glow.draw.connect(func() -> void:
		chest_glow.draw_rect(Rect2(-5, -1, 11, 2), OATH_GOLD)
		chest_glow.draw_rect(Rect2(-1, -6, 2, 13), OATH_GOLD)
		chest_glow.draw_rect(Rect2(-2, -2, 4, 4), Color.WHITE)
	)
	chest_glow.texture = GLOW
	chest_glow.scale = Vector2(0.7, 0.7)
	chest_glow.modulate = Color(1.0, 0.82, 0.45, 0.55)
	chest_glow.z_index = 13
	add_child(chest_glow)


func _update_contract_thread(p: float) -> void:
	if thread_gold == null or thread_light == null or chest_glow == null:
		return
	if player == null or not is_instance_valid(player):
		return
	var a: Vector2 = player.global_position - global_position + Vector2(0, -10) + player.get("ritual_offset")
	var b := Vector2(0, -28)
	var ctrl := (a + b) * 0.5 + Vector2(14 if absf(a.x) < 16 else 0, -34)
	var back := smoothstep(0.72, 1.15, contract_time)
	var count := maxi(2, int(round(28.0 * p)) + 1)
	var pts := PackedVector2Array()
	var denom := maxf(float(count - 1), 1.0)
	for i in count:
		var u := (float(i) / denom) * p * (1.0 - back)
		pts.append(a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u))
	var show_lines := p > 0.01 and back < 0.99
	thread_gold.visible = show_lines
	thread_light.visible = show_lines
	if show_lines:
		thread_gold.points = pts
		thread_light.points = pts
	chest_glow.position = pts[-1].round()
	chest_glow.modulate.a = smoothstep(0.0, 0.15, contract_time) * (1.0 - smoothstep(1.15, 1.46, contract_time))


func _setup_contract_embers() -> void:
	embers = CPUParticles2D.new()
	embers.position = Vector2(0, -28)
	embers.z_index = 11
	embers.amount = 48
	embers.lifetime = 1.1
	embers.explosiveness = 0.0
	embers.direction = Vector2(0, -1)
	embers.spread = 40.0
	embers.gravity = Vector2(0, -45)
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 45.0
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 2.0
	embers.color = Color(1.0, 0.72, 0.28)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.9, 0.55, 1.0),
		Color(1.0, 0.55, 0.15, 0.9),
		Color(1.0, 0.3, 0.05, 0.0),
	])
	embers.color_ramp = grad
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	embers.texture = ImageTexture.create_from_image(img)
	embers.emitting = true
	add_child(embers)


func _setup_contract_rim() -> void:
	var class_sprite := player.get_node_or_null("ClassSprite") as Sprite2D
	if class_sprite != null and class_sprite.visible:
		player_sprite = class_sprite
	else:
		player_sprite = player.get_node_or_null("Sprite2D") as Sprite2D
	if player_sprite == null:
		return
	var old_rim := player.get_node_or_null("OathContractRim")
	if old_rim != null:
		old_rim.queue_free()
	player_rim = player_sprite.duplicate() as Sprite2D
	player_rim.name = "OathContractRim"
	var mat := ShaderMaterial.new()
	mat.shader = RIM_SHADER
	mat.set_shader_parameter("outline_color", OATH_GOLD)
	mat.set_shader_parameter("thickness", 1.0)
	player_rim.material = mat
	player_rim.z_index = player_sprite.z_index - 1
	player.add_child(player_rim)


func _setup_contract_sigil() -> void:
	var sigil := Node2D.new()
	contract_sigil = sigil
	sigil.name = "OathContractSigil"
	sigil.z_index = 13
	sigil.visible = false
	sigil.draw.connect(func() -> void:
		sigil.draw_circle(Vector2.ZERO, 7.0, Color(OATH_GOLD, 0.95), false, 1.0)
		sigil.draw_circle(Vector2.ZERO, 3.0, Color(OATH_LIGHT, 0.95), false, 1.0)
		sigil.draw_line(Vector2(-5, 0), Vector2(5, 0), Color(OATH_LIGHT, 0.9), 1.0, false)
		sigil.draw_line(Vector2(0, -5), Vector2(0, 5), Color(OATH_LIGHT, 0.9), 1.0, false)
		sigil.draw_circle(Vector2.ZERO, 1.5, Color(1.0, 0.95, 0.7, 1.0))
	)
	add_child(sigil)


func _setup_contract_rune() -> void:
	var rune := Node2D.new()
	contract_rune = rune
	rune.name = "OathContractRune"
	rune.position = Vector2(0, -28)
	rune.z_index = 14
	rune.draw.connect(func() -> void:
		rune.draw_circle(Vector2.ZERO, 9.0, Color(0.14, 0.08, 0.03, 0.85), false, 2.0)
		rune.draw_circle(Vector2.ZERO, 7.0, Color(OATH_GOLD, 0.95), false, 1.0)
		rune.draw_line(Vector2(-7, 0), Vector2(7, 0), Color(OATH_LIGHT, 0.95), 1.0, false)
		rune.draw_line(Vector2(0, -7), Vector2(0, 7), Color(OATH_LIGHT, 0.95), 1.0, false)
		rune.draw_circle(Vector2.ZERO, 1.5, Color(1.0, 0.95, 0.7, 1.0))
	)
	add_child(rune)


func _setup_contract_camera() -> void:
	player_cam = player.get_node_or_null("Camera2D") as Camera2D
	if player_cam == null or not player_cam.enabled:
		return
	contract_cam = Camera2D.new()
	contract_cam.name = "OathContractCamera"
	contract_cam.position_smoothing_enabled = false
	get_parent().add_child(contract_cam)
	camera_start = player_cam.get_screen_center_position()
	contract_cam.global_position = camera_start
	contract_cam.zoom = player_cam.zoom
	contract_cam.make_current()


func _finish_contract() -> void:
	if not contract_active:
		return
	contract_active = false
	label.position.y = -66
	ring_progress = 0.0
	queue_redraw()
	if embers != null and is_instance_valid(embers):
		embers.emitting = false
		var fade := create_tween()
		fade.tween_interval(1.1)
		fade.tween_callback(embers.queue_free)
	embers = null
	if thread_gold != null and is_instance_valid(thread_gold):
		thread_gold.queue_free()
	thread_gold = null
	if thread_light != null and is_instance_valid(thread_light):
		thread_light.queue_free()
	thread_light = null
	if chest_glow != null and is_instance_valid(chest_glow):
		chest_glow.queue_free()
	chest_glow = null
	if contract_sigil != null and is_instance_valid(contract_sigil):
		contract_sigil.queue_free()
	contract_sigil = null
	if contract_rune != null and is_instance_valid(contract_rune):
		contract_rune.queue_free()
	contract_rune = null
	if player_rim != null and is_instance_valid(player_rim):
		var rim := player_rim
		var tween := create_tween()
		tween.tween_property(rim, "modulate:a", 0.0, 0.25)
		tween.tween_callback(rim.queue_free)
	player_rim = null
	if contract_cam != null and is_instance_valid(contract_cam):
		if player_cam != null and is_instance_valid(player_cam):
			player_cam.make_current()
		contract_cam.queue_free()
	contract_cam = null
	if player != null and is_instance_valid(player):
		player.call("end_ritual_pose")
		player.call("set_input_locked", false)
	if hud != null and is_instance_valid(hud):
		hud.call("show_notice", "契约成立", 1.6)
	Sfx.play("heal", 0.9, 0.0)
	_start_glow_pulse()
	contract_finished.emit()


func _draw_contract_ring() -> void:
	if player == null or not is_instance_valid(player):
		return
	var center: Vector2 = (player.global_position - global_position) * 0.5 + Vector2(0, 8)
	var fade := clampf(1.0 - (contract_time - 1.1) / 0.5, 0.0, 1.0)
	var alpha := 0.75 * fade
	if alpha <= 0.01:
		return
	var rx := 58.0 * ring_progress
	var ry := 19.0 * ring_progress
	_draw_ellipse(center, rx, ry, Color(OATH_GOLD, alpha), 1.0)
	_draw_ellipse(center, rx - 4.0, ry - 2.0, Color(OATH_LIGHT, alpha * 0.65), 1.0)
	for i in 12:
		var a := TAU * float(i) / 12.0
		var p := center + Vector2(cos(a) * rx, sin(a) * ry)
		var q := p + Vector2(cos(a) * 3.0, sin(a) * 1.2)
		draw_line(p, q, Color(OATH_LIGHT, alpha), 1.0, false)


func _draw_ellipse(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var a := TAU * float(i) / 48.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, color, width, false)


func _draw() -> void:
	if ring_progress > 0.01:
		_draw_contract_ring()
	draw_rect(Rect2(-18, -46, 36, 44), Color(0.42, 0.36, 0.3))
	draw_rect(Rect2(-22, -8, 44, 8), Color(0.27, 0.23, 0.2))
	draw_rect(Rect2(-10, -38, 20, 4), Color(0.26, 0.22, 0.18))
	var lit := bool(Global.get(lit_flag)) and (not contract_active or ignited)
	var rune := Color(1.0, 0.55, 0.2) if lit else Color(0.2, 0.17, 0.15)
	draw_circle(Vector2(0, -28), 7.0, rune)
	draw_line(Vector2(-9, -28), Vector2(9, -28), rune, 2.0)
	draw_line(Vector2(0, -37), Vector2(0, -19), rune, 2.0)
	if contract_active and ignited:
		var rise := smoothstep(0.55, 0.78, contract_time)
		for i in range(-4, 5):
			var h := roundf((13 - 2 * abs(i) + 2 * sin(contract_time * 21 + i)) * rise)
			draw_rect(Rect2(i, -46 - h, 1, h), Color("ff762d"))
			draw_rect(Rect2(i, -46 - floorf(h * 0.6), 1, floorf(h * 0.6)), OATH_LIGHT)
