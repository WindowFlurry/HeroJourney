extends Node2D

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/enemy.tscn")

const REGION_CONFIG := {
	"route_110": {
		"bounds": Rect2(28, 28, 904, 484),
		"anchors": [Vector2(260, 165), Vector2(720, 160), Vector2(260, 380), Vector2(720, 385)],
	},
	"route_120": {
		"bounds": Rect2(28, 28, 904, 484),
		"anchors": [Vector2(250, 155), Vector2(710, 155), Vector2(250, 390), Vector2(710, 390)],
	},
	"route_130": {
		"bounds": Rect2(28, 28, 904, 484),
		"anchors": [Vector2(260, 160), Vector2(710, 160), Vector2(260, 380), Vector2(710, 380)],
	},
	"route_140": {
		"bounds": Rect2(28, 28, 904, 484),
		"anchors": [Vector2(260, 155), Vector2(720, 155), Vector2(260, 390), Vector2(720, 390)],
	},
}

@export var region_id := ""
@export var normal_cap := 4
@export var respawn_delay := 6.0

var player
var hud
var encounter_bounds := Rect2()
var anchors: Array[Vector2] = []
var owned_enemies: Array[Node] = []
var active_bounty: Dictionary = {}
var elite_enemy: Node
var elite_sequence_started := false
var elite_combat_started := false
var _spawn_generation := 0
var _elite_sequence_token := 0
var _elite_retry_at_ms := 0
var _anchor_cursor := 0
var _tracker_layer: CanvasLayer
var _tracker_panel: Panel
var _tracker_label: Label
const FieldSkin := preload("res://scenes/ui/field_skin.gd")
var _rank: Label
var _progress: Label
var _segments: Array[ColorRect] = []
var _tracker_clock := 0.0


func _ready() -> void:
	if region_id.is_empty():
		var scene := get_tree().current_scene
		if scene != null:
			region_id = str(scene.get("map_id"))
	player = get_tree().get_first_node_in_group("Player")
	hud = get_tree().get_first_node_in_group("HUD")
	if player != null and player.has_signal("died") and not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	_load_region_config()
	_build_tracker()
	call_deferred("_initialize_region")


func _exit_tree() -> void:
	if not region_id.is_empty():
		BountySystem.set_region_locked(region_id, false)
		BountySystem.set_elite_present(region_id, false)


func _load_region_config() -> void:
	var config: Dictionary = REGION_CONFIG.get(region_id, {})
	if not config.is_empty():
		encounter_bounds = config.get("bounds", Rect2())
		for anchor_pos in config.get("anchors", []):
			anchors.append(anchor_pos)
	if encounter_bounds.size == Vector2.ZERO:
		encounter_bounds = Rect2(32, 32, 896, 476)
	if anchors.is_empty():
		anchors = [
			encounter_bounds.position + Vector2(220, 130),
			encounter_bounds.position + Vector2(660, 130),
			encounter_bounds.position + Vector2(220, 340),
			encounter_bounds.position + Vector2(660, 340),
		]


func _initialize_region() -> void:
	active_bounty = BountySystem.active_for_region(region_id)
	if active_bounty.is_empty():
		_spawn_generic_patrol()
	else:
		var accepted := BountySystem.accepted_for_region(region_id)
		var slot_index := int(accepted.get("slot_index", -1))
		if slot_index >= 0:
			BountySystem.set_tracked_slot(slot_index)
		if str(active_bounty.get("kind", "normal")) == "elite" and int(active_bounty.get("elite_charge", 0)) >= int(active_bounty.get("elite_required", 7)):
			call_deferred("_begin_elite_sequence")
		else:
			_spawn_target_normals(normal_cap)
			if hud != null:
				hud.call("show_center_tip", "悬赏区域", "%s · %s" % [str(active_bounty.get("title", "悬赏")), _slot_progress_text(active_bounty)], 3.2)
	_update_tracker()


func _process(delta: float) -> void:
	_cleanup_owned()
	_tracker_clock -= delta
	if _tracker_clock <= 0.0:
		_tracker_clock = 0.2
		_update_tracker()
	if player == null or bool(player.get("dead")) or get_tree().paused:
		return
	var slot := BountySystem.active_for_region(region_id)
	if slot.is_empty():
		return
	if str(slot.get("kind", "normal")) == "elite" and int(slot.get("elite_charge", 0)) >= int(slot.get("elite_required", 7)) and not elite_sequence_started and Time.get_ticks_msec() >= _elite_retry_at_ms:
		_begin_elite_sequence()


func _spawn_target_normals(count: int) -> void:
	if active_bounty.is_empty():
		return
	var profile := BountyCatalog.target_profile(str(active_bounty.get("target_id", "")))
	if profile.is_empty():
		return
	profile["target_id"] = str(active_bounty.get("target_id", ""))
	profile["level_index"] = int(active_bounty.get("level_index", 0))
	for i in count:
		if _spawn_enemy(profile, false, i) == null:
			_schedule_nearby_retry(i, false)


func _spawn_generic_patrol() -> void:
	var templates := BountyCatalog.templates_for_region(region_id)
	if templates.is_empty():
		return
	var template := BountyCatalog.get_template(str(templates[0]))
	var profile := BountyCatalog.target_profile(str(template.get("target_id", "")))
	if profile.is_empty():
		return
	profile["target_id"] = "road_generic"
	profile["level_index"] = int(template.get("level_index", 0))
	for i in mini(3, normal_cap):
		if _spawn_enemy(profile, false, i) == null:
			_schedule_nearby_retry(i, true)


func _spawn_enemy(profile: Dictionary, elite: bool, anchor_index: int) -> Node:
	if not elite and _alive_count() >= normal_cap:
		return null
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	if enemy == null:
		return null
	enemy.call("configure_bounty", profile, region_id, elite)
	enemy.set("encounter_bounds", encounter_bounds)
	enemy.set("hit_aggro_time", 5.0)
	enemy.set("region_tier", clampi(int(profile.get("level_index", 0)) >> 1, 0, 2))
	enemy.connect("died_with_context", _on_enemy_died)
	var spawn_position := _valid_anchor(anchor_index)
	if spawn_position == Vector2.INF:
		enemy.free()
		return null
	enemy.position = spawn_position
	var container := _enemy_container()
	container.add_child(enemy)
	enemy.global_position = spawn_position
	enemy.set("spawn_position", spawn_position)
	owned_enemies.append(enemy)
	if elite:
		elite_enemy = enemy
	return enemy


func _enemy_container() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return self
	var world := scene.get_node_or_null("World")
	if world != null:
		return world
	var objects := scene.get_node_or_null("Objects")
	if objects != null:
		return objects
	return self


func _valid_anchor(preferred_index: int) -> Vector2:
	var start_index := posmod(preferred_index, anchors.size())
	for offset in anchors.size():
		var index := posmod(start_index + offset, anchors.size())
		var candidate: Vector2 = anchors[index]
		if not _is_legal_spawn_point(candidate, 120.0, 24.0):
			continue
		return candidate
	return Vector2.INF


func _is_legal_spawn_point(point: Vector2, player_clearance: float = 0.0, enemy_clearance: float = 0.0) -> bool:
	if not encounter_bounds.has_point(point):
		return false
	if _point_in_safe_zone(point):
		return false
	if player != null and point.distance_to(player.global_position) < player_clearance:
		return false
	if enemy_clearance > 0.0:
		for enemy in owned_enemies:
			if is_instance_valid(enemy) and not bool(enemy.get("dead")) and point.distance_to(enemy.global_position) < enemy_clearance:
				return false
	var params := PhysicsPointQueryParameters2D.new()
	params.position = point
	params.collision_mask = 1
	params.collide_with_areas = false
	params.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_point(params, 1).is_empty()


func _point_in_safe_zone(point: Vector2) -> bool:
	for zone in get_tree().get_nodes_in_group("SafeZones"):
		if zone.has_method("contains_point") and bool(zone.call("contains_point", point, 6.0)):
			return true
	return false


func _on_enemy_died(enemy_id: String, killed_region: String, is_elite: bool) -> void:
	if killed_region != region_id:
		return
	var result := BountySystem.report_kill(region_id, enemy_id, is_elite)
	if bool(result.get("counted", false)):
		if is_elite:
			BountySystem.set_elite_present(region_id, false)
		if bool(result.get("elite_triggered", false)):
			_begin_elite_sequence()
		elif bool(result.get("ready", false)):
			_on_bounty_ready()
		elif hud != null:
			var slot := BountySystem.active_for_region(region_id)
			hud.call("show_notice", _slot_progress_text(slot), 1.8)
	if elite_sequence_started:
		return
	if is_elite:
		BountySystem.set_elite_present(region_id, false)
		return
	var anchor_index := _index_for_enemy(enemy_id)
	_schedule_respawn(anchor_index, enemy_id)


func _schedule_respawn(anchor_index: int, enemy_id: String) -> void:
	var generation := _spawn_generation
	await get_tree().create_timer(respawn_delay, false).timeout
	if not is_inside_tree() or generation != _spawn_generation or elite_sequence_started:
		return
	var slot := BountySystem.active_for_region(region_id)
	if slot.is_empty():
		if enemy_id == "road_generic":
			if _spawn_generic_at(anchor_index) == null:
				_schedule_nearby_retry(anchor_index, true)
		return
	if _alive_count() >= normal_cap:
		return
	var profile := BountyCatalog.target_profile(str(slot.get("target_id", "")))
	profile["target_id"] = str(slot.get("target_id", ""))
	profile["level_index"] = int(slot.get("level_index", 0))
	if _spawn_enemy(profile, false, anchor_index) == null:
		_schedule_nearby_retry(anchor_index, false)


func _schedule_nearby_retry(anchor_index: int, generic_spawn: bool) -> void:
	var generation := _spawn_generation
	await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree() or generation != _spawn_generation or elite_sequence_started:
		return
	if _alive_count() >= normal_cap:
		return
	var slot := BountySystem.active_for_region(region_id)
	if slot.is_empty():
		if generic_spawn and _spawn_generic_at(anchor_index) == null:
			_schedule_nearby_retry(anchor_index, true)
		return
	var profile := BountyCatalog.target_profile(str(slot.get("target_id", "")))
	profile["target_id"] = str(slot.get("target_id", ""))
	profile["level_index"] = int(slot.get("level_index", 0))
	if _spawn_enemy(profile, false, anchor_index) == null:
		_schedule_nearby_retry(anchor_index, false)


func _spawn_generic_at(anchor_index: int) -> Node:
	var templates := BountyCatalog.templates_for_region(region_id)
	if templates.is_empty():
		return null
	var template := BountyCatalog.get_template(str(templates[0]))
	var profile := BountyCatalog.target_profile(str(template.get("target_id", "")))
	if profile.is_empty():
		return null
	profile["target_id"] = "road_generic"
	profile["level_index"] = int(template.get("level_index", 0))
	return _spawn_enemy(profile, false, anchor_index)


func _index_for_enemy(_enemy_id: String) -> int:
	var index := _anchor_cursor
	_anchor_cursor = posmod(_anchor_cursor + 1, maxi(anchors.size(), 1))
	return index


func _begin_elite_sequence() -> void:
	if elite_sequence_started:
		return
	var slot := BountySystem.active_for_region(region_id)
	if slot.is_empty() or str(slot.get("kind", "normal")) != "elite":
		return
	elite_sequence_started = true
	_elite_sequence_token += 1
	var sequence_token := _elite_sequence_token
	_spawn_generation += 1
	BountySystem.set_region_locked(region_id, true)
	for enemy in owned_enemies:
		if is_instance_valid(enemy) and enemy != elite_enemy:
			enemy.queue_free()
	owned_enemies.clear()
	_show_elite_warning()
	if hud != null:
		hud.call("show_banner", "猎场封锁", "七杀已成 · 精英正在显形", 2.0)
	await get_tree().create_timer(0.55, false).timeout
	if not _elite_sequence_is_current(sequence_token):
		return
	var profile := BountyCatalog.elite_profile(str(slot.get("target_id", "")))
	profile["target_id"] = str(slot.get("target_id", ""))
	profile["level_index"] = int(slot.get("level_index", 0))
	var spawn_position := Vector2.INF
	for attempt in 6:
		spawn_position = _elite_spawn_position()
		if spawn_position != Vector2.INF:
			break
		await get_tree().create_timer(0.5, false).timeout
		if not _elite_sequence_is_current(sequence_token):
			return
	if spawn_position == Vector2.INF:
		elite_sequence_started = false
		_elite_retry_at_ms = Time.get_ticks_msec() + 1000
		BountySystem.set_region_locked(region_id, false)
		if hud != null:
			hud.call("show_notice", "未找到合法精英刷新点，稍后重试", 2.0)
		return
	var elite := ENEMY_SCENE.instantiate() as Node2D
	elite.call("configure_bounty", profile, region_id, true)
	elite.set("encounter_bounds", encounter_bounds)
	elite.set("bounty_invulnerable", true)
	elite.position = spawn_position
	_enemy_container().add_child(elite)
	elite.global_position = spawn_position
	elite.set("spawn_position", spawn_position)
	elite.set_physics_process(false)
	elite.connect("died_with_context", _on_enemy_died)
	elite.modulate.a = 0.0
	owned_enemies.append(elite)
	elite_enemy = elite
	BountySystem.set_elite_present(region_id, true)
	var appear := elite.create_tween()
	appear.tween_property(elite, "modulate:a", 1.0, 0.65)
	await get_tree().create_timer(0.7, false).timeout
	if not _elite_sequence_is_current(sequence_token):
		if is_instance_valid(elite):
			elite.queue_free()
		BountySystem.set_elite_present(region_id, false)
		return
	if not is_instance_valid(elite):
		BountySystem.set_elite_present(region_id, false)
		return
	elite.set("bounty_invulnerable", false)
	elite.set_physics_process(true)
	elite_combat_started = true
	if hud != null:
		hud.call("show_notice", "精英现身：%s" % str(profile.get("name", "精英")), 2.5)
		BountySystem.set_tracked_slot(int(slot.get("slot_index", -1)))


func _show_elite_warning() -> void:
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 40:
		points.append(Vector2.from_angle(TAU * i / 40.0) * 116.0)
	ring.polygon = points
	ring.color = Color(0.75, 0.08, 0.04, 0.24)
	ring.z_index = 1
	var spawn_center: Vector2 = player.global_position if player != null else global_position
	_enemy_container().add_child(ring)
	ring.global_position = spawn_center
	var tween := ring.create_tween()
	tween.tween_property(ring, "modulate:a", 0.0, 1.3)
	tween.tween_callback(ring.queue_free)


func _elite_spawn_position() -> Vector2:
	var origin: Vector2 = player.global_position if player != null else global_position
	for step in 4:
		var radius := 92.0 + step * 14.0
		for i in 8:
			var angle := TAU * float(i) / 8.0 + float(step) * 0.17
			var candidate: Vector2 = origin + Vector2.from_angle(angle) * radius
			if not encounter_bounds.has_point(candidate):
				continue
			if candidate.distance_to(origin) < 84.0:
				continue
			if _is_legal_spawn_point(candidate, 84.0, 24.0):
				return candidate
	for anchor in anchors:
		if _is_legal_spawn_point(anchor, 84.0, 24.0):
			return anchor
	return Vector2.INF


func _on_bounty_ready() -> void:
	BountySystem.set_region_locked(region_id, false)
	BountySystem.set_elite_present(region_id, false)
	elite_combat_started = false
	if hud != null:
		hud.call("show_banner", "悬赏完成", "返回白鹿镇公会委托板提交", 2.8)


func _on_player_died() -> void:
	_elite_sequence_token += 1
	_elite_retry_at_ms = Time.get_ticks_msec() + 600
	BountySystem.set_region_locked(region_id, false)
	BountySystem.set_elite_present(region_id, false)
	if elite_enemy != null and is_instance_valid(elite_enemy):
		elite_enemy.queue_free()
	elite_enemy = null
	elite_combat_started = false
	elite_sequence_started = false


func _elite_sequence_is_current(sequence_token: int) -> bool:
	return is_inside_tree() and sequence_token == _elite_sequence_token and player != null and not bool(player.get("dead"))


func _alive_count() -> int:
	var count := 0
	for enemy in owned_enemies:
		if is_instance_valid(enemy) and not bool(enemy.get("dead")):
			count += 1
	return count


func _cleanup_owned() -> void:
	for i in range(owned_enemies.size() - 1, -1, -1):
		var enemy := owned_enemies[i]
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			owned_enemies.remove_at(i)


func _slot_progress_text(slot: Dictionary) -> String:
	if slot.is_empty():
		return ""
	if str(slot.get("kind", "normal")) == "elite":
		if int(slot.get("elite_charge", 0)) >= int(slot.get("elite_required", 7)):
			return "精英追猎中"
		return "普通目标 %d / %d" % [int(slot.get("elite_charge", 0)), int(slot.get("elite_required", 7))]
	return "目标 %d / %d" % [int(slot.get("progress_kills", 0)), int(slot.get("required_kills", 1))]


func _build_tracker() -> void:
	_tracker_layer = CanvasLayer.new()
	_tracker_layer.layer = 21
	_tracker_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tracker_layer)
	_tracker_panel = Panel.new()
	_tracker_panel.size = Vector2(89, 33)
	_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tracker_panel.add_theme_stylebox_override("panel", FieldSkin.style())
	_tracker_layer.add_child(_tracker_panel)
	_rank = FieldSkin.keycap(_tracker_panel, Vector2(5, 5))
	_tracker_label = FieldSkin.label(_tracker_panel, Rect2(21, 4, 63, 12), 6, FieldSkin.GOLD)
	_tracker_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_progress = FieldSkin.label(_tracker_panel, Rect2(4, 16, 48, 12), 5)
	_tracker_panel.visible = false


func _update_tracker() -> void:
	if _tracker_panel == null:
		return
	var slot := BountySystem.active_for_region(region_id)
	if slot.is_empty():
		_tracker_panel.visible = false
		return
	# Short windows need the lower right corner for the consumable wheel.
	var map := MinimapController.minimap_view
	var bottom: float = map.task_panel.get_global_rect().end.y if map.task_panel.visible else map.get_global_rect().end.y
	var pos := Vector2(map.position.x, bottom + 3)
	if pos.y + _tracker_panel.size.y > get_viewport().get_visible_rect().size.y - 60:
		pos = Vector2(7, 80)
	_tracker_panel.position = pos
	_tracker_panel.visible = not MinimapController.is_full_map_open()
	FieldSkin.set_key(_rank, BountyCatalog.level_name(int(slot.get("level_index", 0))), 16)
	_tracker_label.text = "悬赏 · " + str(slot.get("title", ""))
	_progress.text = _slot_progress_text(slot)
	var elite: bool = slot.get("kind", "normal") == "elite"
	var total := maxi(1, int(slot.get("elite_required", 7) if elite else slot.get("required_kills", 1)))
	var done := int(slot.get("elite_charge", 0) if elite else slot.get("progress_kills", 0))
	var count := mini(14, total)
	while _segments.size() < count:
		var segment := ColorRect.new()
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tracker_panel.add_child(segment)
		_segments.append(segment)
	for i in _segments.size():
		var segment := _segments[i]
		segment.visible = i < count
		var x := roundf(31.0 * i / count)
		segment.position = Vector2(53 + x, 20)
		segment.size = Vector2(roundf(31.0 * (i + 1) / count) - x - 1, 4)
		segment.color = FieldSkin.GOLD if (i + 1) * total <= done * count else Color("524638")
