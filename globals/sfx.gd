extends Node

# 全局音效播放器：不依赖具体场景，任何脚本都可以调用 Sfx.play("hit")

const STREAMS := {
	# 旧 id 保留兼容；大部分换成战斗重做版。
	"hit": preload("res://audio/sfx/combat/hit.wav"),
	# 玩家受击改用 player_hurt_05_slight_final；旧 hurt.wav 保留未删除。
	"hurt": preload("res://audio/sfx/combat/player_hurt.wav"),
	"pickup": preload("res://audio/sfx/combat/pickup.wav"),
	"craft": preload("res://audio/sfx/combat/craft.wav"),
	"door": preload("res://audio/sfx/combat/door.wav"),
	"warn": preload("res://audio/sfx/warn.wav"),
	"dash": preload("res://audio/sfx/dash.wav"),
	"sword": preload("res://audio/sfx/combat/sword.wav"),
	"punch": preload("res://audio/sfx/combat/swing_fist.wav"),
	"charge": preload("res://audio/sfx/combat/charge.wav"),
	"heal": preload("res://audio/sfx/combat/heal.wav"),
	"enemy_strike": preload("res://audio/sfx/combat/enemy_strike.wav"),
	# 死亡音效：01 普通小怪 / 05 飞行与尖叫怪 / 04 所有 Boss（旧 enemy_death.wav 保留未删除）。
	"enemy_death": preload("res://audio/sfx/combat/enemy_death_common.wav"),
	"enemy_death_scream": preload("res://audio/sfx/combat/enemy_death_scream.wav"),
	"boss_death": preload("res://audio/sfx/combat/boss_death.wav"),
	# Boss 蓄力型技能预警使用 boss_telegraph final。
	"boss_warn": preload("res://audio/sfx/combat/boss_warn_prehit.wav"),
	"crow": preload("res://audio/sfx/combat/crow.wav"),
	"danger": preload("res://audio/sfx/combat/danger.wav"),
	# 战斗细分 id
	"swing_sword": preload("res://audio/sfx/combat/swing_sword.wav"),
	"swing_axe": preload("res://audio/sfx/combat/swing_axe.wav"),
	"swing_fist": preload("res://audio/sfx/combat/swing_fist.wav"),
	"bow_release": preload("res://audio/sfx/combat/bow_release.wav"),
	"staff_cast": preload("res://audio/sfx/combat/staff_cast.wav"),
	"hit_blade": preload("res://audio/sfx/combat/hit_blade.wav"),
	"hit_blunt": preload("res://audio/sfx/combat/hit_blunt.wav"),
	"hit_fist": preload("res://audio/sfx/combat/hit_fist.wav"),
	"hit_arrow": preload("res://audio/sfx/combat/hit_arrow.wav"),
	"hit_magic": preload("res://audio/sfx/combat/hit_magic.wav"),
	"enemy_cast": preload("res://audio/sfx/combat/enemy_cast.wav"),
	"hurt_shield": preload("res://audio/sfx/combat/hurt_shield.wav"),
	"roll_cloth": preload("res://audio/sfx/combat/roll_cloth.wav"),
	"trap_set": preload("res://audio/sfx/combat/trap_set.wav"),
	"trap_snap": preload("res://audio/sfx/combat/trap_snap.wav"),
	"frost_crack": preload("res://audio/sfx/combat/frost_crack.wav"),
	"meteor_fall": preload("res://audio/sfx/combat/meteor_fall.wav"),
	"meteor_impact": preload("res://audio/sfx/combat/meteor_impact.wav"),
}

const POOL_SIZE := 12
const VOLUME_DB := -7.0
# 普通小怪攻击/警觉预警暂时隐藏，代码保留，实测后可将此处改回 true。
const ENEMY_ALERT_SFX_ENABLED := false

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		p.bus = "SFX"
		add_child(p)
		_players.append(p)


func play(id: String, pitch: float = 1.0, volume_offset: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = STREAMS.get(id, null)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = VOLUME_DB + volume_offset
	p.play()


func play_enemy_alert(id: String, pitch: float = 1.0, volume_offset: float = 0.0) -> void:
	if not ENEMY_ALERT_SFX_ENABLED:
		return
	play(id, pitch, volume_offset)


func has_stream(id: String) -> bool:
	return STREAMS.has(id)


func get_stream(id: String) -> AudioStream:
	return STREAMS.get(id)
