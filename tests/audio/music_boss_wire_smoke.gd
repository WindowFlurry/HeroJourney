extends Node

const PROBE := preload("res://tests/audio/music_boss_wire_probe.gd")


func _ready() -> void:
	var probe := Node.new()
	probe.name = "MusicBossWireProbe"
	probe.set_script(PROBE)
	get_tree().root.add_child.call_deferred(probe)
