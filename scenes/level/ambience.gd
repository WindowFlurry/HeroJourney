extends Node2D

# 区域环境音：2 层循环按玩家位置平滑交叉淡入；首次进入危险区保留一次低鸣 + 暗角脉冲。
# 默认 region = "birch" 保持白桦林地 / 烬冠岛原行为（鸟鸣→风，y>=1120 触发）。
# 失誓修道院与赤烬海岸在场景构建时挂同脚本并设置 region，共用同一套结构。
# 南侧持续低频层已按需求移除。

const STREAMS := {
	"birds": preload("res://audio/ambient/ambient_birds.wav"),
	"wind": preload("res://audio/ambient/ambient_wind.wav"),
	"dread": preload("res://audio/ambient/ambient_dread.wav"),
	"waves": preload("res://audio/ambient/ambient_waves.wav"),
	"abbey_wind": preload("res://audio/ambient/ambient_abbey_wind.wav"),
	"abbey_hall": preload("res://audio/ambient/ambient_abbey_hall.wav"),
	"coast_highland": preload("res://audio/ambient/ambient_coast_highland.wav"),
}
const REGIONS := {
	"birch": {
		"a": "birds", "b": "wind",
		"blend_min": 560.0, "blend_max": 760.0,
		"danger_mode": "y_above", "danger_y": 1120.0,
		"gain_a": 1.0, "gain_b": 1.0,
	},
	"abbey": {
		"a": "abbey_hall", "b": "abbey_wind",
		"blend_min": 820.0, "blend_max": 1040.0,
		"danger_mode": "y_below", "danger_y": 896.0,
		"gain_a": 0.95, "gain_b": 0.90,
	},
	"coast": {
		"a": "coast_highland", "b": "waves",
		"blend_min": 1180.0, "blend_max": 1400.0,
		"danger_mode": "rect", "danger_rect": Rect2(1760.0, 400.0, 540.0, 600.0),
		"gain_a": 0.95, "gain_b": 1.0,
	},
}
const VIGNETTE_TEXTURE: Texture2D = preload("res://graphics/fx/vignette.png")
const NORTH_BLEND := Vector2(560.0, 760.0)
const DANGER_Y := 1120.0
const SILENT_DB := -80.0

@export_enum("birch", "abbey", "coast") var region := "birch"

var _players := {}
var _player: Node2D
var _vignette: TextureRect
var _danger_seen := false
var _config := {}


func _ready() -> void:
	add_to_group("Ambience")
	_config = REGIONS.get(region, REGIONS["birch"])
	var pairs := [["a", str(_config["a"])], ["b", str(_config["b"])]]
	for pair in pairs:
		var key: String = pair[0]
		var source := STREAMS[pair[1]] as AudioStreamWAV
		var stream: AudioStreamWAV = source.duplicate() as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = maxi(1, int(stream.get_length() * float(stream.mix_rate)))
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = "SFX"
		p.volume_db = SILENT_DB
		add_child(p)
		p.play()
		p.finished.connect(p.play)
		_players[key] = p
	_build_vignette()
	_player = get_tree().get_first_node_in_group("Player") as Node2D


func _exit_tree() -> void:
	for key in _players:
		var p: AudioStreamPlayer = _players[key]
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	_players.clear()


func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	_vignette = TextureRect.new()
	_vignette.texture = VIGNETTE_TEXTURE
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.modulate.a = 0.0
	layer.add_child(_vignette)


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("Player") as Node2D
		if _player == null:
			return
	var pos := _player.global_position
	var blend_min := float(_config.get("blend_min", NORTH_BLEND.x))
	var blend_max := float(_config.get("blend_max", NORTH_BLEND.y))
	var t1 := _smoothstep(blend_min, blend_max, pos.y)
	var smoothing := 1.0 - exp(-5.0 * delta)
	_set_gain("a", (1.0 - t1) * float(_config.get("gain_a", 1.0)), smoothing)
	_set_gain("b", t1 * float(_config.get("gain_b", 1.0)), smoothing)

	if not _danger_seen and _in_danger(pos):
		_danger_seen = true
		_play_danger()


func _in_danger(pos: Vector2) -> bool:
	match str(_config.get("danger_mode", "y_above")):
		"y_above":
			return pos.y >= float(_config.get("danger_y", DANGER_Y))
		"y_below":
			return pos.y <= float(_config.get("danger_y", 0.0))
		"rect":
			var rect: Rect2 = _config.get("danger_rect", Rect2())
			return rect.has_point(pos)
	return false


func _set_gain(key: String, gain: float, smoothing: float) -> void:
	if not _players.has(key):
		return
	var p: AudioStreamPlayer = _players[key]
	if p == null or not is_instance_valid(p):
		return
	var target := linear_to_db(clampf(gain, 0.0001, 1.0))
	p.volume_db = lerpf(p.volume_db, target, smoothing)


func _play_danger() -> void:
	Sfx.play("danger", 1.0, -1.0)
	_vignette.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_vignette, "modulate:a", 1.0, 0.16)
	tween.tween_property(_vignette, "modulate:a", 0.0, 1.5).set_delay(0.2)


func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
