extends Node

const PROBE := preload("res://tests/audio/music_batch_probe.gd")


func _ready() -> void:
	var probe := Node.new()
	probe.name = "MusicBatchProbe"
	probe.set_script(PROBE)
	get_tree().root.add_child.call_deferred(probe)
