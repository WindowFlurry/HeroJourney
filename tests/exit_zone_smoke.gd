extends SceneTree

# 出入口对齐冒烟测试：
# 1. 不在门/路面显示范围内时，不自动切图、不出现出口提示；
# 2. 进入显示范围后，自动出口能切图，按 F 交互的出口必须真的按 F 才能切图；
# 3. 切图后的到达点不会立刻再次触发出口。

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://exit_zone_smoke_save_backup.json"

const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const GAME_SCENE := "res://scenes/level/game.tscn"
const ROUTE_101 := "res://scenes/maps/route_101_overworld.tscn"
const SACRED_VALLEY := "res://scenes/maps/sacred_valley_overworld.tscn"
const ROUTE_110 := "res://scenes/maps/route_110_overworld.tscn"
const ROUTE_120 := "res://scenes/maps/route_120_overworld.tscn"
const BIRCH := "res://scenes/maps/birch_woodland_overworld.tscn"
const ROUTE_130 := "res://scenes/maps/route_130_overworld.tscn"
const MONASTERY := "res://scenes/maps/oathbreak_abbey_overworld.tscn"
const ROUTE_140 := "res://scenes/maps/route_140_overworld.tscn"
const COAST := "res://scenes/maps/red_ash_coast_overworld.tscn"
const TOWN := "res://scenes/maps/white_deer_town_overworld.tscn"
const GUILD := "res://scenes/town/guild_interior.tscn"
const SEA_ROUTE := "res://scenes/coast/sea_route.tscn"
const FINAL_ISLAND := "res://scenes/coast/final_island.tscn"
const WRECK_INTERIOR := "res://scenes/coast/wreck_interior.tscn"
const LIGHTHOUSE_INTERIOR := "res://scenes/coast/lighthouse_interior.tscn"
const EAST_GATE := "res://scenes/prologue/east_gate.tscn"

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(240.0).timeout.connect(func() -> void:
		_finish("timeout after 240s")
	)
	await _test_grayfir_route101_valley()
	await _test_route_110()
	await _test_route_120()
	await _test_route_130()
	await _test_route_140_coast()
	await _test_town_exits()
	await _test_guild_door_and_dock()
	await _test_coast_doors()
	await _test_monastery_return()
	await _test_birch_return()
	await _test_east_gate()
	_finish()


# ---------------------------------------------------------------- cases
func _test_grayfir_route101_valley() -> void:
	_prepare({"gareth_talked": true})
	await _load_scene(GRAYFIR)
	await _place(Vector2(480, 26))
	_check(_scene_path() == GRAYFIR, "grayfir north edge off gate must not travel")
	await _place(Vector2(300, 60))
	_check(await _wait_scene(ROUTE_101), "grayfir north gate inside opening must travel to route_101")
	_check_near_player(Vector2(480, 380), "route_101 south spawn is inside the map")
	await _step(8)
	_check(_scene_path() == ROUTE_101, "route_101 south spawn must not bounce back")

	await _place(Vector2(200, 515))
	_check(_scene_path() == ROUTE_101, "route_101 south edge off gate must not travel")
	await _place(Vector2(620, 26))
	_check(_scene_path() == ROUTE_101, "route_101 north edge off threshold must not travel")
	await _place(Vector2(480, 430))
	_check(await _wait_scene(GRAYFIR), "route_101 south gate must travel to grayfir")
	_check_near_player(Vector2(280, 82), "grayfir route101 spawn is inside the map")
	await _step(8)
	_check(_scene_path() == GRAYFIR, "grayfir route101 spawn must not bounce back")

	await _load_scene(ROUTE_101)
	await _place(Vector2(480, 100))
	_check(await _wait_scene(SACRED_VALLEY), "route_101 north threshold must travel to valley")
	_check_near_player(Vector2(470, 500), "valley south spawn is inside the map")
	await _step(8)
	_check(_scene_path() == SACRED_VALLEY, "valley spawn must not bounce back")

	await _place(Vector2(200, 515))
	_check(_scene_path() == SACRED_VALLEY, "valley south edge off path must not travel")
	await _place(Vector2(470, 512))
	_check(await _wait_scene(ROUTE_101), "valley south path must travel to route_101")
	_check_near_player(Vector2(480, 132), "route_101 north spawn is inside the map")
	await _step(8)
	_check(_scene_path() == ROUTE_101, "route_101 north spawn must not bounce back")


func _test_route_110() -> void:
	_prepare()
	await _load_scene(ROUTE_110)
	await _place(Vector2(20, 100))
	_check(_scene_path() == ROUTE_110, "route_110 west edge off road must not travel")
	await _place(Vector2(940, 100))
	_check(_scene_path() == ROUTE_110, "route_110 east edge off road must not travel")
	await _place(Vector2(20, 300))
	_check(_scene_path() == ROUTE_110, "route_110 west exit must wait for F")
	_check(_interaction_text().contains("前往灰杉村"), "route_110 west exit must show F prompt")
	await _place(Vector2(100, 300))
	_check(_interaction_text().is_empty(), "route_110 west exit prompt clears after leaving zone")
	await _place(Vector2(20, 300))
	await _press_interact()
	_check(await _wait_scene(GRAYFIR), "route_110 west road must travel to grayfir after F")
	_check_near_player(Vector2(860, 320), "grayfir route_west spawn is before the east gate")
	await _step(8)
	_check(_scene_path() == GRAYFIR, "grayfir route_west spawn must not bounce back")

	await _load_scene(ROUTE_110)
	await _place(Vector2(900, 300))
	_check(_scene_path() == ROUTE_110, "route_110 east exit must wait for F")
	_check(_interaction_text().contains("前往白鹿镇"), "route_110 east exit must show F prompt")
	var player110 := _player() as Node2D
	if player110 != null:
		var ray110 := PhysicsRayQueryParameters2D.create(Vector2(470, 300), Vector2(960, 300), 1)
		var hit110 := player110.get_world_2d().direct_space_state.intersect_ray(ray110)
		_check(not hit110.is_empty() and float(hit110.get("position").x) <= 935.0, "route_110 right wall moved left so max x stays in exit zone")
		if not hit110.is_empty():
			var wall_x := float(hit110.get("position").x)
			await _place(Vector2(wall_x - 5.0, 300))
			_check(_interaction_text().contains("前往白鹿镇"), "route_110 east exit prompt still shows at right wall")
	await _press_interact()
	_check(await _wait_scene(TOWN), "route_110 white deer gate opening must travel to town after F")
	_check_near_player(Vector2(86, 300), "town route_110 spawn is before the west exit")
	await _step(8)
	_check(_scene_path() == TOWN, "town route_110 spawn must not bounce back")


func _test_route_120() -> void:
	_prepare()
	await _load_scene(ROUTE_120)
	var player120 := _player() as Node2D
	if player120 != null:
		var ray120 := PhysicsRayQueryParameters2D.create(Vector2(470, 100), Vector2(470, 10), 1)
		var hit120 := player120.get_world_2d().direct_space_state.intersect_ray(ray120)
		_check(not hit120.is_empty() and float(hit120.get("position").y) >= 48.0, "route_120 top wall moved down to door frame")
	await _place(Vector2(100, 55))
	_check(_scene_path() == ROUTE_120, "route_120 north edge off road must not travel")
	await _place(Vector2(100, 515))
	_check(_scene_path() == ROUTE_120, "route_120 south edge off road must not travel")
	await _place(Vector2(470, 55))
	_check(_scene_path() == ROUTE_120, "route_120 north exit must wait for F")
	_check(_interaction_text().contains("前往白鹿镇"), "route_120 north exit must show F prompt at top wall")
	await _place(Vector2(470, 120))
	_check(_interaction_text().is_empty(), "route_120 north exit prompt clears after leaving zone")
	await _place(Vector2(470, 55))
	await _press_interact()
	_check(await _wait_scene(TOWN), "route_120 north road must travel to town after F")
	_check_near_player(Vector2(470, 450), "town route_120 spawn is inside the map")
	await _step(8)
	_check(_scene_path() == TOWN, "town route_120 spawn must not bounce back")

	await _load_scene(ROUTE_120)
	await _place(Vector2(470, 515))
	_check(_scene_path() == ROUTE_120, "route_120 south exit must wait for F")
	_check(_interaction_text().contains("前往白桦林地"), "route_120 south exit must show F prompt")
	await _press_interact()
	_check(await _wait_scene(BIRCH), "route_120 south road must travel to birch woodland after F")
	_check_near_player(Vector2(88, -80), "birch spawn is inside the map")
	await _step(8)
	_check(_scene_path() == BIRCH, "birch spawn must not bounce back")


func _test_route_130() -> void:
	_prepare()
	await _load_scene(ROUTE_130)
	var player130 := _player() as Node2D
	if player130 != null:
		var ray130 := PhysicsRayQueryParameters2D.create(Vector2(470, 100), Vector2(470, 10), 1)
		var hit130 := player130.get_world_2d().direct_space_state.intersect_ray(ray130)
		_check(not hit130.is_empty() and float(hit130.get("position").y) >= 48.0, "route_130 top wall moved down to doorway")
	await _place(Vector2(100, 55))
	_check(_scene_path() == ROUTE_130, "route_130 north edge off doorway must not travel")
	await _place(Vector2(100, 515))
	_check(_scene_path() == ROUTE_130, "route_130 south edge off road must not travel")
	await _place(Vector2(470, 515))
	_check(_scene_path() == ROUTE_130, "route_130 south exit must wait for F")
	_check(_interaction_text().contains("前往白鹿镇"), "route_130 south exit must show F prompt")
	await _place(Vector2(470, 400))
	_check(_interaction_text().is_empty(), "route_130 south exit prompt clears after leaving zone")
	await _place(Vector2(470, 515))
	await _press_interact()
	_check(await _wait_scene(TOWN), "route_130 south road must travel to town after F")
	_check_near_player(Vector2(550, 60), "town route_130 spawn is inside the map")
	await _step(8)
	_check(_scene_path() == TOWN, "town route_130 spawn must not bounce back")

	await _load_scene(ROUTE_130)
	await _place(Vector2(470, 55))
	_check(_scene_path() == ROUTE_130, "route_130 abbey doorway must wait for F")
	_check(_interaction_text().contains("前往失誓修道院"), "route_130 north exit must show F prompt at top wall")
	await _press_interact()
	_check(await _wait_scene(MONASTERY), "route_130 abbey doorway must travel to monastery after F")
	_check_near_player(Vector2(888, 1270), "monastery spawn is inside the map")
	await _step(8)
	_check(_scene_path() == MONASTERY, "monastery spawn must not bounce back")


func _test_route_140_coast() -> void:
	_prepare()
	await _load_scene(ROUTE_140)
	await _place(Vector2(20, 100))
	_check(_scene_path() == ROUTE_140, "route_140 west edge off road must not travel")
	await _place(Vector2(940, 100))
	_check(_scene_path() == ROUTE_140, "route_140 east edge off road must not travel")
	await _place(Vector2(20, 300))
	_check(_scene_path() == ROUTE_140, "route_140 west exit must wait for F")
	_check(_interaction_text().contains("前往白鹿镇"), "route_140 west exit must show F prompt")
	await _place(Vector2(100, 300))
	_check(_interaction_text().is_empty(), "route_140 west exit prompt clears after leaving zone")
	await _place(Vector2(20, 300))
	await _press_interact()
	_check(await _wait_scene(TOWN), "route_140 west road must travel to town after F")
	_check_near_player(Vector2(870, 300), "town route_140 spawn is inside the map")
	await _step(8)
	_check(_scene_path() == TOWN, "town route_140 spawn must not bounce back")

	await _load_scene(ROUTE_140)
	await _place(Vector2(940, 300))
	_check(_scene_path() == ROUTE_140, "route_140 east exit must wait for F")
	_check(_interaction_text().contains("前往赤烬海岸"), "route_140 east exit must show F prompt")
	await _press_interact()
	_check(await _wait_scene(COAST), "route_140 east road must travel to coast after F")
	_check_near_player(Vector2(240, 1500), "coast spawn is inside the map")
	await _step(8)
	_check(_scene_path() == COAST, "coast spawn must not bounce back")


func _test_town_exits() -> void:
	_prepare({"guild_registered": true})
	await _load_scene(TOWN)
	await _place(Vector2(470, 45))
	_check(str(current_scene.get("exit_zone_name")) == "", "town north off-road must not arm exit")
	_check(not _interaction_text().contains("失誓修道院"), "town north off-road must not show exit prompt")
	await _place(Vector2(470, 30))
	await _step(4)
	_check(str(current_scene.get("exit_zone_name")) == "monastery", "town north road must arm exit")
	_check(_interaction_text().contains("前往失誓修道院"), "town north exit must show F prompt")
	var hud := get_first_node_in_group("HUD")
	if hud != null:
		hud.call("clear_interaction")
	await _step(4)
	_check(_interaction_text().contains("前往失誓修道院"), "town north exit prompt restores after HUD clear")
	await _press_interact()
	_check(await _wait_scene(ROUTE_130), "town north exit must require F and then switch map")
	_check_near_player(Vector2(470, 490), "route_130 town-north spawn is inside the map")

	_prepare({"guild_registered": true})
	await _load_scene(TOWN)
	await _place(Vector2(470, 495))
	_check(str(current_scene.get("exit_zone_name")) == "", "town south off-road must not arm exit")
	_check(not _interaction_text().contains("白桦林地"), "town south off-road must not show exit prompt")
	await _place(Vector2(470, 510))
	await _step(4)
	_check(str(current_scene.get("exit_zone_name")) == "birch", "town south road must arm exit")
	_check(_interaction_text().contains("前往白桦林地"), "town south exit must show F prompt")
	await _press_interact()
	_check(await _wait_scene(ROUTE_120), "town south exit must require F and then switch map")
	_check_near_player(Vector2(470, 130), "route_120 town-south spawn is inside the map")

	_prepare({"guild_registered": true})
	await _load_scene(TOWN)
	await _place(Vector2(920, 300))
	_check(str(current_scene.get("exit_zone_name")) == "", "town east off-road must not arm exit")
	_check(not _interaction_text().contains("赤烬海岸"), "town east off-road must not show exit prompt")
	await _place(Vector2(938, 300))
	await _step(4)
	_check(str(current_scene.get("exit_zone_name")) == "coast", "town east road must arm exit")
	_check(_interaction_text().contains("前往赤烬海岸"), "town east exit must show F prompt")
	await _press_interact()
	_check(await _wait_scene(ROUTE_140), "town east exit must require F and then switch map")
	_check_near_player(Vector2(76, 290), "route_140 town-east spawn is inside the map")

	_prepare()
	await _load_scene(TOWN)
	await _place(Vector2(20, 100))
	_check(_scene_path() == TOWN, "town west edge off road must not travel")
	await _place(Vector2(20, 300))
	_check(_scene_path() == TOWN, "town west exit must wait for F")
	_check(_interaction_text().contains("前往灰杉村"), "town west exit must show F prompt")
	await _place(Vector2(120, 300))
	_check(_interaction_text().is_empty(), "town west exit prompt clears after leaving zone")
	await _place(Vector2(20, 300))
	_check(_interaction_text().contains("前往灰杉村"), "town west exit prompt returns after re-entering zone")
	await _press_interact()
	_check(await _wait_scene(ROUTE_110), "town west road must travel to route_110 after F")
	_check_near_player(Vector2(840, 300), "route_110 white_deer spawn is before the town gate")
	await _step(8)
	_check(_scene_path() == ROUTE_110, "route_110 white_deer spawn must not bounce back")


func _test_guild_door_and_dock() -> void:
	_prepare({"guild_registered": true})
	await _load_scene(TOWN)
	await _place(Vector2(660, 163))
	_check(not bool(current_scene.get("_guild_player_inside")), "guild door off-area must not arm entry")
	_check(not _interaction_text().contains("进入冒险者公会"), "guild door off-area must not show F prompt")
	await _place(Vector2(720, 163))
	await _step(4)
	_check(bool(current_scene.get("_guild_player_inside")), "guild door area must detect player")
	_check(_interaction_text().contains("进入冒险者公会"), "guild door must show F prompt")
	await _press_interact()
	_check(await _wait_scene(GUILD), "guild door must require F to enter guild")

	_check_near_player(Vector2(240, 198), "guild interior spawn is above the exit door")
	_check(not bool(current_scene.get("_player_at_exit")), "guild interior spawn must not arm exit")
	await _place(Vector2(190, 230))
	_check(not bool(current_scene.get("_player_at_exit")), "guild interior door far from frame must not trigger")
	await _place(Vector2(217, 230))
	_check(bool(current_scene.get("_player_at_exit")), "guild interior door near side must trigger")
	await _place(Vector2(240, 230))
	for i in 6:
		await physics_frame
	await process_frame
	_check(bool(current_scene.get("_player_at_exit")), "guild interior exit door rect must detect player")
	_check(_interaction_text().contains("离开公会"), "guild interior exit must show F prompt")
	await _press_interact()
	_check(await _wait_scene(TOWN), "guild interior exit must require F to return town")
	_check_near_player(Vector2(690, 214), "town guild_door spawn is outside the door area")

	_global().final_route_unlocked = false
	root.get_node("QuestSystem").visited_areas.erase("white_deer_dock")
	await _place(Vector2(860, 440))
	await _step(4)
	_check(_interaction_text().contains("码头未开放"), "locked dock must show closed prompt")
	_check(not root.get_node("QuestSystem").visited_areas.has("white_deer_dock"), "locked dock must not record arrival")

	_global().final_route_unlocked = true
	await _place(Vector2(800, 440))
	await _step(4)
	_check(not _interaction_text().contains("上船"), "dock off-pier must not show boarding prompt")
	await _place(Vector2(860, 440))
	await _step(4)
	_check(_interaction_text().contains("上船"), "dock on pier must show F boarding prompt")
	await _press_interact()
	_check(await _wait_scene(SEA_ROUTE), "dock boarding must require F to leave town")

	var sea_scene := current_scene
	var end_point := Vector2(6600, 2450)
	_check(not bool(sea_scene.call("_on_final_island", end_point + Vector2(0, 280))), "sea arrival must not trigger 280px above island")
	_check(not bool(sea_scene.call("_on_final_island", end_point + Vector2(0, 190))), "sea arrival must not trigger outside island top edge")
	_check(bool(sea_scene.call("_on_final_island", end_point + Vector2(0, 130))), "sea arrival must trigger inside island top edge")
	_check(not bool(sea_scene.call("_on_final_island", end_point + Vector2(-260, 0))), "sea arrival must not trigger left of island")
	_check(bool(sea_scene.call("_on_final_island", end_point + Vector2(-240, 0))), "sea arrival must trigger inside island left edge")
	await _place(end_point + Vector2(0, 100))
	await create_timer(3.0).timeout
	_check(await _wait_scene(FINAL_ISLAND, 60), "sea arrival inside island must switch to final island")


func _test_coast_doors() -> void:
	_prepare({"coast_lens_found": true})
	await _load_scene(COAST)
	await _step(10)
	_check(_find_birch_return_gate() == null, "coast must not contain a return gate")
	await _place(Vector2(300, 1520))
	await _step(4)
	_check(not _interaction_text().contains("返回 · 赤烬驿道"), "coast return must not prompt outside lamp/bridge area")
	await _place(Vector2(150, 1545))
	await _step(4)
	_check(_interaction_text().contains("返回 · 赤烬驿道"), "coast return must show F prompt near lamp/bridge")
	await _press_interact()
	_check(await _wait_scene(ROUTE_140), "coast return must require F to return route_140")
	_check_near_player(Vector2(884, 290), "route_140 east spawn is inside the map")
	await _step(8)
	_check(_scene_path() == ROUTE_140, "route_140 east spawn must not bounce back")

	_prepare({"coast_lens_found": true})
	await _load_scene(COAST)
	await _step(10)
	await _place(Vector2(915, 1455))
	await _step(4)
	_check(not _interaction_text().contains("进入沉船"), "coast wreck door must not prompt far from door")
	await _place(Vector2(950, 1440))
	await _step(4)
	_check(_interaction_text().contains("进入沉船"), "coast wreck door must show F prompt at door")
	await _press_interact()
	_check(await _wait_scene(WRECK_INTERIOR), "coast wreck door must require F to enter wreck")
	_check_near_player(Vector2(320, 322), "wreck interior spawn is above the exit door")
	await _place(Vector2(260, 386))
	_check(not _interaction_text().contains("离开沉船"), "wreck interior exit must not prompt far from door")
	await _place(Vector2(290, 386))
	_check(_interaction_text().contains("离开沉船"), "wreck interior exit near door side must show F prompt")
	await _place(Vector2(320, 350))
	await _step(4)
	_check(_interaction_text().contains("离开沉船"), "wreck interior exit must show F prompt at door")
	await _press_interact()
	_check(await _wait_scene(COAST), "wreck interior exit must require F to return coast")
	_check_near_player(Vector2(950, 1455), "coast wreck_exit spawn is outside the door zone")

	_prepare({"coast_lens_found": true})
	await _load_scene(COAST)
	await _step(10)
	await _place(Vector2(640, 806))
	await _step(4)
	_check(not _interaction_text().contains("进入灯塔"), "coast lighthouse door must not prompt far from door")
	await _place(Vector2(675, 806))
	await _step(4)
	_check(_interaction_text().contains("进入灯塔"), "coast lighthouse door near side must show F prompt")
	await _place(Vector2(700, 807))
	await _step(4)
	_check(_interaction_text().contains("进入灯塔"), "coast lighthouse door must show F prompt at door")
	await _press_interact()
	_check(await _wait_scene(LIGHTHOUSE_INTERIOR), "coast lighthouse door must require F to enter lighthouse")
	_check_near_player(Vector2(320, 322), "lighthouse interior spawn is above the exit door")
	await _place(Vector2(260, 386))
	_check(not _interaction_text().contains("离开灯塔"), "lighthouse interior exit must not prompt far from door")
	await _place(Vector2(290, 386))
	_check(_interaction_text().contains("离开灯塔"), "lighthouse interior exit near door side must show F prompt")
	await _place(Vector2(320, 370))
	await _step(4)
	_check(_interaction_text().contains("离开灯塔"), "lighthouse interior exit must show F prompt at door")
	await _press_interact()
	_check(await _wait_scene(COAST), "lighthouse interior exit must require F to return coast")
	_check_near_player(Vector2(700, 830), "coast lighthouse_exit spawn is outside the door zone")


func _test_monastery_return() -> void:
	_prepare({"guild_registered": true})
	await _load_scene(MONASTERY)
	await _step(10)
	_check(_find_birch_return_gate() == null, "monastery must not contain a return gate")
	await _place(Vector2(888, 1260))
	await _step(4)
	_check(not _interaction_text().contains("返回 · 失誓朝圣路"), "monastery return must not prompt north of bottom road")
	await _place(Vector2(888, 1300))
	await _step(4)
	_check(_interaction_text().contains("返回 · 失誓朝圣路"), "monastery return must show F prompt on bottom road")
	await _press_interact()
	_check(await _wait_scene(ROUTE_130), "monastery return must require F to return route_130")
	_check_near_player(Vector2(470, 132), "route_130 north spawn is below the abbey doorway")
	await _step(8)
	_check(_scene_path() == ROUTE_130, "route_130 north spawn must not bounce back")


func _test_birch_return() -> void:
	_prepare()
	await _load_scene(BIRCH)
	await _step(10)
	_check(_find_birch_return_gate() == null, "birch must not contain a return gate")
	var player := _player()
	if player == null:
		_check(false, "birch player missing")
		return
	var space := (player as Node2D).get_world_2d().direct_space_state
	var boundary := PhysicsRayQueryParameters2D.create(Vector2(88, -100), Vector2(88, -160), 1)
	_check(not space.intersect_ray(boundary).is_empty(), "birch north camp boundary must block at y=-128")
	await _place(Vector2(88, -80))
	await _step(4)
	_check(not _interaction_text().contains("返回 · 白桦径"), "birch return must not prompt at camp spawn")
	await _place(Vector2(88, -123))
	await _step(4)
	_check(_interaction_text().contains("返回 · 白桦径"), "birch north boundary must show birch road return prompt")
	var hud := get_first_node_in_group("HUD")
	if hud != null and hud.has_method("_area_display_name"):
		_check(str(hud.call("_area_display_name")) == "银誓旧营地", "birch north boundary must stay inside old camp area")
	await _press_interact()
	_check(await _wait_scene(ROUTE_120), "birch north boundary must require F to return route_120")
	_check_near_player(Vector2(470, 490), "route_120 south spawn is inside the map")
	await _step(8)
	_check(_scene_path() == ROUTE_120, "route_120 south spawn must not bounce back")


func _test_east_gate() -> void:
	var flags := {
		"east_gate_cleared": true,
		"village_attack_started": true,
		"gareth_talked": true,
		"profession_skill_unlocked": true,
		"prologue_chest_opened": true,
		"tutorial_weapon_skill_done": true,
	}
	_prepare(flags)
	await _load_scene(EAST_GATE)
	await _place(Vector2(55, 220))
	_check(not _interaction_text().contains("返回灰杉村"), "east gate return must not prompt below gate")
	await _place(Vector2(55, 170))
	await _step(4)
	_check(_interaction_text().contains("返回灰杉村"), "east gate return must show F prompt inside gate area")
	await _press_interact()
	_check(await _wait_scene(GAME_SCENE), "east gate return must require F to return village")
	_check_near_player(Vector2(860, 320), "grayfir east_gate spawn is before the east gate")
	await _step(8)
	_check(_scene_path() == GAME_SCENE, "grayfir east_gate spawn must not bounce back")

	_prepare(flags)
	await _load_scene(EAST_GATE)
	await _place(Vector2(760, 30))
	_check(_scene_path() == EAST_GATE, "east gate exit off passage must not travel")
	await _place(Vector2(760, 185))
	_check(await _wait_scene(ROUTE_110), "east gate passage must travel to route_110")
	_check_near_player(Vector2(76, 300), "route_110 east_gate spawn is inside the map")
	await _step(8)
	_check(_scene_path() == ROUTE_110, "route_110 east_gate spawn must not bounce back")


# ---------------------------------------------------------------- helpers
func _prepare(flags: Dictionary = {}) -> void:
	var g := _global()
	g.reset_state()
	g.prologue_intro_seen = true
	g.white_deer_intro_seen = true
	g.coast_intro_seen = true
	g.birch_intro_seen = true
	g.sea_route_intro_seen = true
	g.sacred_valley_intro_seen = true
	g.profession = "warrior"
	g.prologue_completed = true
	g.prologue_travel = false
	g.prologue_scene_spawn = ""
	g.town_return_pending = false
	root.get_node("SaveGame").pending_player_data = {}
	for key in flags.keys():
		g.set(key, flags[key])


func _global() -> Node:
	return root.get_node_or_null("Global")


func _load_scene(path: String) -> void:
	var err := change_scene_to_file(path)
	_check(err == OK, "cannot load scene %s: %s" % [path, error_string(err)])
	await _wait_scene(path, 180)


func _wait_scene(path: String, max_frames: int = 120) -> bool:
	for i in max_frames:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			for j in 6:
				await physics_frame
			await process_frame
			await _dismiss_dialogs()
			return true
	return false


func _dismiss_dialogs() -> void:
	for i in 12:
		var hud := get_first_node_in_group("HUD")
		if hud == null:
			return
		if not bool(hud.get("dialog_active")):
			return
		if hud.has_method("close_dialog"):
			hud.call("close_dialog")
		await process_frame
		await process_frame


func _player() -> Node:
	return get_first_node_in_group("Player")


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _place(pos: Vector2) -> void:
	var p := _player()
	if p != null:
		p.global_position = pos
		if p is CharacterBody2D:
			(p as CharacterBody2D).velocity = Vector2.ZERO
	await _step(10)


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame
	await process_frame


func _press_interact() -> void:
	Input.action_press("interact")
	await process_frame
	await process_frame
	Input.action_release("interact")


func _interaction_text() -> String:
	var hud := get_first_node_in_group("HUD")
	if hud == null:
		return ""
	var label = hud.get("interaction_label")
	if label is Label and (label as Label).visible:
		return (label as Label).text
	var prompt = hud.get("_hint_text")
	if prompt is Label and (prompt as Label).visible:
		return (prompt as Label).text
	return ""


func _find_birch_return_gate() -> Node:
	if current_scene == null:
		return null
	var objects := current_scene.get_node_or_null("Objects")
	if objects == null:
		return null
	for child in objects.get_children():
		if child == null:
			continue
		var script = child.get_script()
		if script != null and str(script.resource_path).ends_with("town_return_gate.gd"):
			return child
	return null


func _check_near_player(expected: Vector2, label: String) -> void:
	var p := _player()
	_check(p != null and p.global_position.distance_to(expected) <= 3.0, "%s (got %s, expected %s)" % [
		label,
		str(p.global_position) if p != null else "no player",
		str(expected),
	])


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		print("EXIT_ZONE_CHECK_FAIL: " + message)


func _finish(extra: String = "") -> void:
	if finished:
		return
	finished = true
	if not extra.is_empty():
		failures.append(extra)
	if failures.is_empty():
		print("EXIT_ZONE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("EXIT_ZONE_SMOKE_FAIL: " + failure)
		print("EXIT_ZONE_SMOKE_FAILED count=%d" % failures.size())
	_restore_save()
	quit(0 if failures.is_empty() else 1)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
