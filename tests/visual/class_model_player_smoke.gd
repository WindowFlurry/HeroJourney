extends SceneTree

# 玩家三职业模型接入冒烟检查（只读逻辑校验，不改存档）。
# 运行：Godot --headless --path . --script res://tests/visual/class_model_player_smoke.gd
# 帧表 16 帧：0 站立右 / 1 站立左 / 2-3 攻击第1帧(举剑)右左 /
#             4-6 走路右（左脚在前 / 过渡并脚上浮 / 右脚在前）/ 7-9 左朝向镜像 /
#             10-11 待机呼吸右左 / 12-13 战士攻击第2帧(挥砍+月牙)右左 /
#             14-15 战士攻击第3帧(收势平举)右左

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		print("OK   ", label)
	else:
		failures += 1
		print("FAIL ", label)


func _run() -> void:
	var global := root.get_node_or_null("Global")
	if global != null:
		global.profession = ""
	var scene: PackedScene = load("res://scenes/player/player.tscn")
	var p := scene.instantiate()
	root.add_child(p)
	await process_frame
	var old_sprite: Sprite2D = p.get_node("Sprite2D")
	var class_sprite: Sprite2D = p.get_node("ClassSprite")

	# 序章（未选职业）：保持旧精灵与旧动画。
	_check(old_sprite.visible, "prologue keeps old Sprite2D visible")
	_check(not class_sprite.visible, "prologue hides ClassSprite")

	# 战士
	_check(p.setup_profession("warrior"), "setup_profession warrior")
	_check(class_sprite.visible and not old_sprite.visible, "warrior swaps to ClassSprite")
	_check(class_sprite.texture != null and class_sprite.hframes == 16 and class_sprite.vframes == 1, "warrior sheet 16x1 frames")
	_check(class_sprite.frame == 0, "warrior starts stand-right frame 0")

	# 朝向（不推进时间，避免触发待机呼吸）
	p.aim_direction = Vector2(-1, 0)
	p._update_class_model(0.0)
	_check(class_sprite.frame == 1, "aim left -> stand-left frame 1")
	p.aim_direction = Vector2(1, 0)
	p._update_class_model(0.0)
	_check(class_sprite.frame == 0, "aim right -> stand-right frame 0")

	# 待机呼吸两帧：原主角同款，0.30s 一帧上下浮动
	p.set("class_idle_timer", 0.0)
	p._update_class_model(0.10)
	_check(class_sprite.frame == 0, "idle keeps stand frame in first bob window")
	p._update_class_model(0.25)
	_check(class_sprite.frame == 10, "idle enters bob frame 10 (right)")
	p._update_class_model(0.30)
	_check(class_sprite.frame == 0, "idle returns to stand-right frame 0")
	p.aim_direction = Vector2(-1, 0)
	p._update_class_model(0.30)
	_check(class_sprite.frame == 11, "idle bob left uses frame 11")
	p.aim_direction = Vector2(1, 0)
	p._update_class_model(0.30)
	_check(class_sprite.frame == 0, "idle returns to stand-right again")

	# 攻击
	p.aim_direction = Vector2(-1, 0)
	p.mouse_direction = Vector2(-1, 0)
	p._play_profession_attack_animation()
	_check(class_sprite.frame == 3, "warrior attack1 left -> raised-sword frame 3")
	p._update_class_model(0.08)
	_check(class_sprite.frame == 3, "raised-sword frame holds during windup")
	p._update_class_model(0.05)
	_check(class_sprite.frame == 13, "warrior attack2 left -> slash + crescent frame 13")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 13, "slash frame holds before recovery")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 15, "warrior attack3 left -> recover horizontal sword frame 15")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 1, "attack pose returns to stand facing aim")
	p.aim_direction = Vector2(1, 0)
	p.mouse_direction = Vector2(1, 0)
	p._play_profession_attack_animation()
	_check(class_sprite.frame == 2, "warrior attack1 right -> raised-sword frame 2")
	p._update_class_model(0.2)
	_check(class_sprite.frame == 12, "warrior attack2 right -> slash + crescent frame 12")
	p._update_class_model(0.15)
	_check(class_sprite.frame == 14, "warrior attack3 right -> recover horizontal sword frame 14")
	p._update_class_model(0.1)
	_check(class_sprite.frame == 0, "returns to stand-right after attack")

	# 走路：步频放慢（每步 0.20s），循环 4-5-6-5；左朝向镜像 7/8/9
	p.set("class_idle_timer", 0.0)
	p.set("class_walk_step", -1)
	p.set("class_walk_timer", 0.0)
	p.direction = Vector2(1, 0)
	p.aim_direction = Vector2(1, 0)
	p._update_class_model(0.05)
	_check(class_sprite.frame == 4, "walking right starts at left-front frame 4")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 4, "walk step is slower than 0.15s (still frame 4)")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 5, "walk step -> mid frame 5 after 0.20s")
	p._update_class_model(0.20)
	_check(class_sprite.frame == 6, "walk step -> right-front frame 6")
	p._update_class_model(0.20)
	_check(class_sprite.frame == 5, "walk cycle returns via mid frame 5")
	p.aim_direction = Vector2(-1, 0)
	p._update_class_model(0.0)
	_check(class_sprite.frame == 8, "walking left uses mirrored mid frame 8")
	p.mouse_direction = Vector2(1, 0)
	p.aim_direction = Vector2(1, 0)
	p._play_profession_attack_animation()
	p._update_class_model(0.08)
	_check(class_sprite.frame == 2, "attack pose overrides walk frame")
	p.direction = Vector2.ZERO
	p._update_class_model(0.4)
	_check(class_sprite.frame == 0, "stopping resets to stand-right")

	# 游侠：三帧 0.10 / 0.16 / 0.08（总 0.34s）
	_check(p.setup_profession("ranger"), "setup_profession ranger")
	_check(class_sprite.texture == load("res://graphics/characters/player_ranger.png"), "ranger sheet applied")
	_check(class_sprite.hframes == 16, "ranger sheet 16 frames")
	p.aim_direction = Vector2(-1, 0)
	p.mouse_direction = Vector2(-1, 0)
	p._play_profession_attack_animation()
	_check(class_sprite.frame == 3, "ranger attack1 left -> aim frame 3")
	p._update_class_model(0.05)
	_check(class_sprite.frame == 3, "ranger aim frame holds before release")
	p._update_class_model(0.06)
	_check(class_sprite.frame == 13, "ranger attack2 left -> release + wind frame 13")
	p._update_class_model(0.08)
	_check(class_sprite.frame == 13, "ranger release frame holds before recover")
	p._update_class_model(0.08)
	_check(class_sprite.frame == 15, "ranger attack3 left -> recover frame 15")
	p._update_class_model(0.08)
	_check(class_sprite.frame == 1, "ranger returns to stand-left after attack")
	p.aim_direction = Vector2(1, 0)
	p.mouse_direction = Vector2(1, 0)
	p._play_profession_attack_animation()
	_check(class_sprite.frame == 2, "ranger attack1 right -> aim frame 2")
	p._update_class_model(0.11)
	_check(class_sprite.frame == 12, "ranger attack2 right -> release + wind frame 12")
	p._update_class_model(0.16)
	_check(class_sprite.frame == 14, "ranger attack3 right -> recover frame 14")
	p._update_class_model(0.09)
	_check(class_sprite.frame == 0, "ranger returns to stand-right after attack")

	# 法师：三帧 0.16 / 0.22 / 0.10（总 0.48s）
	_check(p.setup_profession("mage"), "setup_profession mage")
	_check(class_sprite.texture == load("res://graphics/characters/player_mage.png"), "mage sheet applied")
	p.aim_direction = Vector2(1, 0)
	p.mouse_direction = Vector2(1, 0)
	p._play_profession_attack_animation()
	_check(class_sprite.frame == 2, "mage attack1 right -> charge frame 2")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 2, "mage charge frame holds before blast")
	p._update_class_model(0.07)
	_check(class_sprite.frame == 12, "mage attack2 right -> blast + arcane arc frame 12")
	p._update_class_model(0.20)
	_check(class_sprite.frame == 12, "mage blast frame holds before recover")
	p._update_class_model(0.02)
	_check(class_sprite.frame == 14, "mage attack3 right -> recover frame 14")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 0, "mage returns to stand-right after attack")
	p.aim_direction = Vector2(-1, 0)
	p.mouse_direction = Vector2(-1, 0)
	p._play_profession_attack_animation()
	_check(class_sprite.frame == 3, "mage attack1 left -> charge frame 3")
	p._update_class_model(0.17)
	_check(class_sprite.frame == 13, "mage attack2 left -> blast frame 13")
	p._update_class_model(0.22)
	_check(class_sprite.frame == 15, "mage attack3 left -> recover frame 15")
	p._update_class_model(0.10)
	_check(class_sprite.frame == 1, "mage returns to stand-left after attack")

	# 旧动画资源仍在（序章工具动作不受影响）
	var anim_player: AnimationPlayer = p.get_node("AnimationPlayer")
	_check(anim_player.has_animation("axe_left") and anim_player.has_animation("fish_down") and anim_player.has_animation("idle_left"), "legacy animations intact")

	p.queue_free()
	await process_frame
	print("CLASS_MODEL_SMOKE ", "PASS" if failures == 0 else "FAIL(%d)" % failures)
	quit(0 if failures == 0 else 1)
