extends Control

signal closed

const RECIPES := []

@onready var tab_items: Button = $TabItems
@onready var tab_gear: Button = $TabGear
@onready var page_title: Label = $PageTitle
@onready var stats_label: Label = $Stats
@onready var recipes_box: VBoxContainer = $Scroll/Recipes

var player
var page := 0


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = get_tree().get_first_node_in_group("Player")
	tab_items.pressed.connect(_set_page.bind(0))
	tab_gear.pressed.connect(_set_page.bind(1))
	_set_page(0)


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _set_page(value: int) -> void:
	page = 0 if value == 0 else 1
	if visible:
		_refresh()


func _refresh() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("Player")
	page_title.text = "合成功能已停用"
	if player != null:
		stats_label.text = "攻击 %d（%s）     防御 %d / %d" % [player.get_weapon_damage(), player.get_weapon_name(), player.defense, player.defense_cap]
	else:
		stats_label.text = ""
	for child in recipes_box.get_children():
		recipes_box.remove_child(child)
		child.queue_free()
