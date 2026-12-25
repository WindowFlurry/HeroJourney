extends "res://tests/visual/test_boss_jumps.gd"

# Run with --headless --fixed-fps 60. Refill HP only; armor, invulnerability and
# boss decision loops are the actual test-jump loadout and live map scripts.
func _run() -> void:
	if not OS.get_user_data_dir().contains("HeroTrio_"):
		quit(2)
		return
	var jump := root.get_node("TestJump")
	jump.set("selected_profession", "warrior")
	var totals := {}
	for sample in 5:
		var moving := sample > 0
		for entry in CASES:
			jump.call("_jump_to_boss", entry.id)
			await _wait_scene(entry.path)
			await create_timer(1.6).timeout
			var hero := get_first_node_in_group("Player") as Node2D
			var boss: Node2D = current_scene.find_child("Boss", true, false) if entry.id == "boss_birch" else current_scene.get("boss")
			var home := boss.global_position + Vector2(-93, 10)
			var previous := ""
			var casts := {}
			var damage := 0
			var hits := 0
			var exposed := 0
			var charge_frames := 0
			seed(110 + sample)
			for frame in 3600:
				if frame == 1800:
					boss.call("take_damage", int(boss.get("max_health") * 0.51))
					if boss.get("phase") == 1:
						await create_timer(1.2).timeout
						boss.call("take_damage", int(boss.get("max_health") * 0.51))
				var angle := (frame + 67.0 * sample) / (35.0 + sample * 3.0)
				var sweep := 49.0 * sin(angle) + 12.0 * sin(2.0 * angle)
				hero.global_position = home + Vector2(0, sweep if moving else 0.0)
				var hp: int = hero.get("max_health")
				hero.set("health", hp)
				await physics_frame
				var loss: int = hp - hero.get("health")
				if loss > 0:
					damage += loss
					hits += 1
				var state: String = boss.get("state")
				charge_frames = charge_frames + 1 if state == "charge" else 0
				if charge_frames == 28:
					_fail(entry.id + " stuck charging")
				if state in ["idle", "recover"]:
					exposed += 1
				if state != previous and state in ["windup", "shield"]:
					var key: String = "shield" if state == "shield" else boss.get("skill")
					casts[key] = casts.get(key, 0) + 1
				previous = state
			_check(boss.get("phase") == 2 and casts.size() >= 2, entry.id + " attacks")
			if moving:
				totals[entry.id] = totals.get(entry.id, 0.0) + damage / 4.0
			print(entry.id, " moving=", moving, " damage=", damage, " hits=", hits, " idle+recover=", snappedf(exposed / 60.0, 0.1), " casts=", casts)
	print("MOVING_MEAN ", totals)
	print("PRESSURE_OK" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
