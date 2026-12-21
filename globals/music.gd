extends Node

# 背景音乐控制器。
# - 按当前场景自动播放/停止；进图淡入，离图淡出。
# - 循环点用双播放器交叉淡化，不改动任何音乐文件本身。
# - 普通区域 6s（修道院 8s，开头静音更长），Boss 曲 2.5s。
# - 三关 Boss 战由 Boss 脚本显式调用 play_boss()/end_boss() 切换。
# - 每首曲子有独立 gain_db，用于对齐 48kHz 母带的响度差；不改文件。

const SACRED := preload("res://audio/music/main/sacred_valley_main.mp3")
const ABBEY := preload("res://audio/music/main/abbey_main.mp3")
const HOMELAND := preload("res://audio/music/main/homeland_main.mp3")
const BIRCH := preload("res://audio/music/main/birch_main.mp3")
const COAST := preload("res://audio/music/main/coast_main.mp3")
const BOSS_LEVEL := preload("res://audio/music/boss/boss_level.mp3")
const BOSS_FINAL := preload("res://audio/music/boss/boss_final.mp3")

const BUS_NAME := "Music"
const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"
# 背景音乐整体压低 10dB，让音效始终站在前景。
const MUSIC_DB := -10.0
const FADE_IN := 1.2
const FADE_OUT := 1.0
const MIN_GAIN := 0.0001

# 场景 → 曲目。道路共用目的地音乐；室内共用母区域音乐。
const TRACKS := {
	# 家乡：菜单、灰杉村、白鹿镇、110 灰鹿古道、室内与区域地图。
	"res://scenes/ui/main_menu.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/level/game.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/maps/grayfir_village_overworld.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/maps/white_deer_town_overworld.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/town/guild_interior.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/maps/route_110_overworld.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/maps/road_110_graydeer_way.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/maps/grayfir_region.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/maps/white_deer_town_map.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/prologue/grayfir_village.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/prologue/white_deer_town.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/prologue/player_house.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/prologue/blacksmith.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/prologue/gareth_house.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	"res://scenes/prologue/plaza.tscn": {"stream": HOMELAND, "loop": 10.0, "gain_db": 7.0, "loop_start": 5.2},
	# 神谕
	"res://scenes/maps/route_101_overworld.tscn": {"stream": SACRED, "loop": 6.0, "gain_db": -6.8},
	"res://scenes/maps/sacred_valley_overworld.tscn": {"stream": SACRED, "loop": 6.0, "gain_db": -6.8},
	"res://scenes/maps/road_101_sacred_path.tscn": {"stream": SACRED, "loop": 6.0, "gain_db": -6.8},
	# 修道院
	"res://scenes/maps/route_130_overworld.tscn": {"stream": ABBEY, "loop": 6.0, "gain_db": -2.2, "loop_start": 5.2},
	"res://scenes/maps/oathbreak_abbey_overworld.tscn": {"stream": ABBEY, "loop": 6.0, "gain_db": -2.2, "loop_start": 5.2},
	"res://scenes/maps/road_130_oath_way.tscn": {"stream": ABBEY, "loop": 6.0, "gain_db": -2.2, "loop_start": 5.2},
	"res://scenes/monastery/monastery.tscn": {"stream": ABBEY, "loop": 6.0, "gain_db": -2.2, "loop_start": 5.2},
	# 白桦
	"res://scenes/maps/route_120_overworld.tscn": {"stream": BIRCH, "loop": 6.0, "gain_db": 4.4},
	"res://scenes/maps/road_120_birch_trail.tscn": {"stream": BIRCH, "loop": 6.0, "gain_db": 4.4},
	"res://scenes/maps/birch_woodland_overworld.tscn": {"stream": BIRCH, "loop": 6.0, "gain_db": 4.4},
	# 海岸
	"res://scenes/maps/route_140_overworld.tscn": {"stream": COAST, "loop": 6.0, "gain_db": -3.6},
	"res://scenes/maps/road_140_ash_way.tscn": {"stream": COAST, "loop": 6.0, "gain_db": -3.6},
	"res://scenes/maps/red_ash_coast_overworld.tscn": {"stream": COAST, "loop": 6.0, "gain_db": -3.6},
	"res://scenes/coast/coast.tscn": {"stream": COAST, "loop": 6.0, "gain_db": -3.6},
	"res://scenes/coast/wreck_interior.tscn": {"stream": COAST, "loop": 6.0, "gain_db": -3.6},
	"res://scenes/coast/lighthouse_interior.tscn": {"stream": COAST, "loop": 6.0, "gain_db": -3.6},
	"res://scenes/coast/sea_route.tscn": {"stream": COAST, "loop": 6.0, "gain_db": -3.6},
	# Boss
	"res://scenes/coast/final_island.tscn": {"stream": BOSS_FINAL, "loop": 2.5, "gain_db": -0.5},
	"res://scenes/prologue/east_gate.tscn": {"stream": BOSS_LEVEL, "loop": 2.5, "gain_db": 5.0},
}

const BOSS_TRACKS := {
	"boss_level": {"stream": BOSS_LEVEL, "loop": 2.5, "gain_db": 5.0},
	"boss_final": {"stream": BOSS_FINAL, "loop": 2.5, "gain_db": -0.5},
}

var _players: Array[AudioStreamPlayer] = []
var _gains: Array[float] = [0.0, 0.0]
var _targets: Array[float] = [0.0, 0.0]
var _rates: Array[float] = [0.0, 0.0]
var _player_db: Array[float] = [0.0, 0.0]
var _active := 0
var _stream: AudioStream = null
var _gain_db := 0.0
var _loop_fade := 6.0
var _loop_start := 0.0
var _scene_path := ""
var _crossing := false
var _stopping := false
var _switching := false
var _pending_stream: AudioStream = null
var _pending_loop := 6.0
var _pending_loop_start := 0.0
var _pending_db := 0.0
var _boss_override := false
var _menu_mode := false
var _ui_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "MusicPlayer%d" % i
		p.bus = BUS_NAME
		p.volume_db = linear_to_db(MIN_GAIN)
		add_child(p)
		_players.append(p)


func _process(delta: float) -> void:
	_tick_scene()
	# 主菜单不播放音乐；暂停界面冻结播放进度，恢复后从原位置继续。
	if _menu_mode or _ui_paused:
		return
	_tick_fades(delta)
	_tick_switch()
	_tick_loop()


func _ensure_bus() -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, BUS_NAME)
		AudioServer.set_bus_send(idx, "Master")
	# 背景音乐音量由设置中的“背景音乐”单独控制（100% 时叠加在 MUSIC_DB 基准上）。
	var settings := get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("apply_audio_volumes"):
		settings.call("apply_audio_volumes")
	else:
		AudioServer.set_bus_volume_db(idx, MUSIC_DB)


func play_boss(id: String = "boss_level") -> void:
	var data: Dictionary = BOSS_TRACKS.get(id, {})
	if data.is_empty():
		return
	_boss_override = true
	_switch_to(data["stream"], 1.0, float(data["loop"]), float(data["gain_db"]), float(data.get("loop_start", 0.0)))


func end_boss() -> void:
	if not _boss_override:
		return
	_boss_override = false
	# 强制下一次 _tick_scene 重新读取当前场景，恢复区域音乐。
	_scene_path = ""


func _tick_scene() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var path := scene.scene_file_path
	if path.is_empty() or path == _scene_path:
		return
	_scene_path = path
	_boss_override = false
	if path == MAIN_MENU_PATH:
		_enter_menu_mode()
		return
	_leave_menu_mode()
	var data: Dictionary = TRACKS.get(path, {})
	if data.is_empty():
		_stop_track()
	else:
		_switch_to(data["stream"], FADE_IN, float(data["loop"]), float(data["gain_db"]), float(data.get("loop_start", 0.0)))


func _enter_menu_mode() -> void:
	# 主菜单保持静音并清空曲目状态；离开主菜单进入游戏时重新从头播放。
	_menu_mode = true
	_ui_paused = false
	_stream = null
	_reset_players()


func _leave_menu_mode() -> void:
	if not _menu_mode:
		return
	_menu_mode = false
	_ui_paused = false


func set_ui_paused(paused: bool) -> void:
	# 暂停界面打开时冻结音乐，关闭时从冻结位置继续，不重新播放。
	if _menu_mode:
		_ui_paused = false
		return
	if _ui_paused == paused:
		return
	_ui_paused = paused
	for p in _players:
		p.stream_paused = paused


func _switch_to(stream: AudioStream, fade: float, loop_fade: float, gain_db: float, loop_start: float = 0.0) -> void:
	if stream == null:
		_stop_track()
		return
	if _stream == stream and not _stopping:
		_loop_fade = loop_fade
		_loop_start = loop_start
		_gain_db = gain_db
		_player_db[_active] = gain_db
		return
	if _switching or _stopping:
		_reset_players()
	var fade_time := maxf(fade, 0.05)
	if _stream != null and _players[_active].playing:
		var other := 1 - _active
		var q := _players[other]
		q.stop()
		q.stream = stream
		q.play(0.0)
		_player_db[other] = gain_db
		_gains[other] = 0.0
		_targets[other] = 1.0
		_rates[other] = 1.0 / fade_time
		_targets[_active] = 0.0
		_rates[_active] = 1.0 / fade_time
		_pending_stream = stream
		_pending_loop = loop_fade
		_pending_loop_start = loop_start
		_pending_db = gain_db
		_switching = true
		_crossing = false
		return
	_reset_players()
	_active = 0
	_stream = stream
	_gain_db = gain_db
	_loop_fade = loop_fade
	_loop_start = loop_start
	var p := _players[_active]
	_player_db[_active] = gain_db
	p.stream = stream
	p.play(0.0)
	_gains[_active] = 0.0
	_targets[_active] = 1.0
	_rates[_active] = 1.0 / fade_time


func _stop_track() -> void:
	_stream = null
	_stopping = true
	_switching = false
	_crossing = false
	for i in 2:
		_targets[i] = 0.0
		_rates[i] = 1.0 / FADE_OUT


func _reset_players() -> void:
	for i in 2:
		_players[i].stop()
		_players[i].stream = null
		_players[i].stream_paused = false
		_players[i].volume_db = linear_to_db(MIN_GAIN)
		_gains[i] = 0.0
		_targets[i] = 0.0
		_rates[i] = 0.0
		_player_db[i] = 0.0
	_active = 0
	_switching = false
	_stopping = false
	_crossing = false
	_pending_stream = null
	_loop_start = 0.0
	_pending_loop_start = 0.0


func _tick_fades(delta: float) -> void:
	for i in 2:
		if not is_equal_approx(_gains[i], _targets[i]):
			var step := _rates[i] * delta
			if _gains[i] < _targets[i]:
				_gains[i] = minf(_targets[i], _gains[i] + step)
			else:
				_gains[i] = maxf(_targets[i], _gains[i] - step)
			_players[i].volume_db = linear_to_db(maxf(_gains[i], MIN_GAIN)) + _player_db[i]
	if _stopping and _gains[0] <= MIN_GAIN and _gains[1] <= MIN_GAIN:
		_reset_players()


func _tick_switch() -> void:
	if not _switching:
		return
	if _gains[_active] > MIN_GAIN:
		return
	_players[_active].stop()
	_players[_active].stream = null
	_active = 1 - _active
	_stream = _pending_stream
	_gain_db = _pending_db
	_loop_fade = _pending_loop
	_loop_start = _pending_loop_start
	_gains[_active] = 1.0
	_targets[_active] = 1.0
	_rates[_active] = 0.0
	_players[_active].volume_db = _gain_db
	_switching = false
	_crossing = false


func _tick_loop() -> void:
	if _stream == null or _stopping or _switching:
		return
	if _crossing:
		if _gains[_active] <= MIN_GAIN:
			_players[_active].stop()
			_players[_active].stream = null
			_active = 1 - _active
			_gain_db = _player_db[_active]
			_gains[_active] = 1.0
			_players[_active].volume_db = _gain_db
			_crossing = false
		return
	var p := _players[_active]
	if not p.playing:
		return
	var length := _stream.get_length()
	if length <= _loop_fade + 0.5:
		return
	if p.get_playback_position() < length - _loop_fade:
		return
	var other := 1 - _active
	var q := _players[other]
	q.stop()
	q.stream = _stream
	var start := _loop_start
	if start > length - _loop_fade - 0.5:
		start = 0.0
	q.play(start)
	_player_db[other] = _player_db[_active]
	_gains[other] = 0.0
	_targets[other] = 1.0
	_rates[other] = 1.0 / _loop_fade
	_targets[_active] = 0.0
	_rates[_active] = 1.0 / _loop_fade
	_crossing = true


func has_track(path: String) -> bool:
	return TRACKS.has(path)


func debug_seek(pos: float) -> void:
	var p: AudioStreamPlayer = _players[_active] if not _players.is_empty() else null
	if p != null and p.playing:
		p.seek(pos)


func debug_state() -> Dictionary:
	var p: AudioStreamPlayer = _players[_active] if not _players.is_empty() else null
	return {
		"scene": _scene_path,
		"stream_path": _stream.resource_path if _stream != null else "",
		"has_stream": _stream != null,
		"length": _stream.get_length() if _stream != null else 0.0,
		"active": _active,
		"playing": p.playing if p != null else false,
		"position": p.get_playback_position() if p != null else 0.0,
		"volume_db": p.volume_db if p != null else 0.0,
		"gain_db": _gain_db,
		"loop_fade": _loop_fade,
		"loop_start": _loop_start,
		"crossing": _crossing,
		"switching": _switching,
		"boss_override": _boss_override,
		"menu_mode": _menu_mode,
		"ui_paused": _ui_paused,
		"stream_paused": p.stream_paused if p != null else false,
	}
