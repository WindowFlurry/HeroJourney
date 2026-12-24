extends Node2D

const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")
const MIRROR := preload("res://scenes/visual/assets/coast/mirror_off.png")
const ALIGNED := preload("res://scenes/visual/assets/coast/mirror_on.png")

var facing := 0
var aligned := false
var beam: Line2D
var glow: Sprite2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	beam = Line2D.new()
	beam.width = 3.0
	beam.z_index = -1
	add_child(beam)
	glow = Sprite2D.new()
	glow.texture = GLOW
	glow.position = Vector2(0, -28)
	glow.scale = Vector2(1.5, 1.5)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.z_index = 2
	add_child(glow)
	_refresh()


func set_facing(value: int) -> void:
	facing = posmod(value, 4)
	_refresh()
	queue_redraw()


func set_aligned(value: bool) -> void:
	aligned = value
	_refresh()
	queue_redraw()


func _direction() -> Vector2:
	match facing:
		0:
			return Vector2.RIGHT
		1:
			return Vector2.DOWN
		2:
			return Vector2.LEFT
		_:
			return Vector2.UP


func _refresh() -> void:
	if beam != null:
		var origin := Vector2(0, -28)
		beam.points = PackedVector2Array([origin, origin + _direction() * 180.0])
		beam.width = 5.0 if aligned else 3.0
		beam.default_color = Color(1.0, 0.82, 0.38, 0.7) if aligned else Color(0.55, 0.8, 0.9, 0.28)
	if glow != null:
		glow.modulate = Color(1.0, 0.82, 0.38, 0.55) if aligned else Color(0.45, 0.75, 0.85, 0.2)


func _draw() -> void:
	draw_texture(ALIGNED if aligned else MIRROR, Vector2(-22, -50))
	var dir := _direction()
	var origin := Vector2(0, -28)
	var tip := origin + dir * 23.0
	var arrow := Color(1.5, 1.24, 0.56) if aligned else Color(0.78, 1.25, 1.6)
	draw_line(origin, tip, arrow, 2.0)
	for signum in [-1, 1]:
		draw_line(tip, tip - dir * 5.0 + dir.orthogonal() * 4.0 * signum, arrow, 2.0)
