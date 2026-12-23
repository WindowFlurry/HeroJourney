extends Node

# 全局偶发环境音：游戏中每隔随机 10–30 秒播放一次怪物低吼，音色/音高/音量随机变化。

const STREAMS := [
	preload("res://audio/ambient/monster_growl_01.wav"),
	preload("res://audio/ambient/monster_growl_02.wav"),
	preload("res://audio/ambient/monster_growl_03.wav"),
	preload("res://audio/ambient/monster_growl_04.wav"),
	preload("res://audio/ambient/monster_growl_05.wav"),
	preload("res://audio/ambient/monster_growl_06.wav"),
]
const ALLOWED_SCENES := [
	# 白桦林地
	"res://scenes/maps/birch_woodland_overworld.tscn",
	# 修道院（户外 + 关卡内）
	"res://scenes/maps/oathbreak_abbey_overworld.tscn",
	"res://scenes/monastery/monastery.tscn",
	# 赤烬海岸（海岸 + 沉船/灯塔室内 + 海路）
	"res://scenes/maps/red_ash_coast_overworld.tscn",
	"res://scenes/coast/coast.tscn",
	"res://scenes/coast/wreck_interior.tscn",
	"res://scenes/coast/lighthouse_interior.tscn",
	"res://scenes/coast/sea_route.tscn",
	# 烬冠岛（岛上 + 龙巢）
	"res://scenes/maps/ember_crown_island_overworld.tscn",
	"res://scenes/coast/final_island.tscn",
]
const MIN_INTERVAL := 10.0
const MAX_INTERVAL := 30.0
const VOLUME_MIN_DB := -15.0
const VOLUME_MAX_DB := -10.0

var _player: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _last_index := -1


func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	_player.name = "GrowlVoice"
	_player.bus = "SFX"
	add_child(_player)
	_timer = _rng.randf_range(MIN_INTERVAL, MAX_INTERVAL)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = _rng.randf_range(MIN_INTERVAL, MAX_INTERVAL)
	if not _can_play():
		return
	_play_growl()


func _can_play() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var scene := get_tree().current_scene
	if scene == null:
		return false
	if not (scene.scene_file_path in ALLOWED_SCENES):
		return false
	# 只在有玩家的实际游戏场景里播放，菜单/过场不触发。
	return get_tree().get_first_node_in_group("Player") != null


func _play_growl() -> void:
	var index := _rng.randi_range(0, STREAMS.size() - 1)
	if STREAMS.size() > 1 and index == _last_index:
		index = (index + 1) % STREAMS.size()
	_last_index = index
	_player.stream = STREAMS[index]
	_player.pitch_scale = _rng.randf_range(0.94, 1.06)
	_player.volume_db = _rng.randf_range(VOLUME_MIN_DB, VOLUME_MAX_DB)
	_player.play()
