extends SceneTree

# 战斗音效契约检查：
# - 所有新增/保留 id 都在 Sfx.STREAMS 里且能加载；
# - 代码里所有字面量 Sfx.play("id") 都能解析，不会静默 miss；
# - 普通 SFX 时长 <= 0.61s（danger 作为长 stinger 允许 <= 1.25s；
#   死亡音效按怪物/Boss 音频素材允许 <= 1.30s，boss_warn final 允许 <= 0.65s）。

const REQUIRED := [
	"hit", "hurt", "pickup", "craft", "door", "warn", "dash", "sword", "punch",
	"charge", "heal", "enemy_strike", "enemy_death", "enemy_death_scream",
	"boss_death", "boss_warn", "crow", "danger",
	"swing_sword", "swing_axe", "swing_fist", "bow_release", "staff_cast",
	"hit_blade", "hit_blunt", "hit_fist", "hit_arrow", "hit_magic",
	"enemy_cast", "hurt_shield",
]

var failures: Array[String] = []
var used := {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sfx := root.get_node_or_null("Sfx")
	if sfx == null:
		_fail("Sfx autoload missing")
		_finish()
		return
	for id in REQUIRED:
		if not bool(sfx.call("has_stream", id)):
			_fail("missing stream: " + id)
			continue
		var stream: AudioStream = sfx.call("get_stream", id)
		if stream == null:
			_fail("null stream: " + id)
			continue
		var duration := stream.get_length()
		var cap := 1.25 if id == "danger" else (0.65 if id in ["warn", "boss_warn"] else 0.61)
		if id in ["enemy_death", "enemy_death_scream", "boss_death"]:
			cap = 1.30
		if duration > cap:
			_fail("%s too long: %.3fs > %.2fs" % [id, duration, cap])

	_scan_dir("res://scenes")
	_scan_dir("res://globals")
	for id in used.keys():
		if not bool(sfx.call("has_stream", id)):
			_fail("used id missing from STREAMS: %s (%s)" % [id, used[id]])
	_finish()


func _scan_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		var full := path + "/" + name
		if dir.current_is_dir():
			if name not in ["addons", ".godot", ".git"]:
				_scan_dir(full)
		elif name.ends_with(".gd"):
			_scan_file(full)
		name = dir.get_next()
	dir.list_dir_end()


func _scan_file(path: String) -> void:
	var re := RegEx.new()
	re.compile("Sfx\\.play\\(\\s*\"([^\"]+)\"")
	var text := FileAccess.get_file_as_string(path)
	for m in re.search_all(text):
		used[m.get_string(1)] = path


func _fail(message: String) -> void:
	failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("COMBAT_SFX_CONTRACT_OK required=%d used=%d" % [REQUIRED.size(), used.size()])
	else:
		for failure in failures:
			push_error("COMBAT_SFX_CONTRACT_FAIL: " + failure)
		print("COMBAT_SFX_CONTRACT_FAILED count=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)
