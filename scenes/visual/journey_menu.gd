extends Node2D

const VALLEY := preload("res://scenes/visual/assets/menu/valley.png")
const CLOAK := preload("res://scenes/visual/assets/menu/cloak.png")
const FIRE := preload("res://scenes/visual/assets/menu/campfire.png")
const MOTE := preload("res://scenes/visual/assets/menu/mote.png")
const MOTES := [
	Vector2(153, 116), Vector2(170, 186), Vector2(30, 169), Vector2(40, 88),
	Vector2(52, 141), Vector2(135, 89), Vector2(185, 96), Vector2(191, 149),
	Vector2(44, 211), Vector2(214, 191), Vector2(185, 214), Vector2(66, 243),
	Vector2(230, 209), Vector2(399, 167), Vector2(434, 150), Vector2(455, 133),
]

var _elapsed := 0.0
var _tick := 0


func _process(delta: float) -> void:
	_elapsed += delta
	var tick := int(_elapsed * 24.0)
	if tick != _tick:
		_tick = tick
		queue_redraw()


func _draw() -> void:
	draw_texture(VALLEY, Vector2.ZERO)
	# The two strips replace only the moving pixels on the 480 x 270 painting.
	var cloak_frame := int(_tick / 3.0) % 16
	var fire_frame := int(_tick / 2.0) % 24
	draw_texture_rect_region(CLOAK, Rect2(370, 156, 48, 48), Rect2(cloak_frame * 48, 0, 48, 48))
	draw_texture_rect_region(FIRE, Rect2(280, 172, 48, 56), Rect2(fire_frame * 48, 0, 48, 56))
	for i in MOTES.size():
		var phase := _elapsed * (1.1 + 0.09 * (i % 5)) + i * 2.4
		var alpha := 0.61 + 0.38 * sin(phase)
		draw_texture(MOTE, MOTES[i] - Vector2(10, 10), Color(1, 1, 1, alpha))
