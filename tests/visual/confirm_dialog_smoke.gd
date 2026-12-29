extends Node

# 「新的旅程」确认弹窗冒烟测试：headless 下验证场景装配、默认焦点、开合信号。
# 运行：Godot --headless res://tests/visual/confirm_dialog_smoke.tscn

const CONFIRM := preload("res://scenes/ui/new_game_confirm.tscn")
const MENU := preload("res://scenes/ui/main_menu.tscn")


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var confirm := CONFIRM.instantiate()
	add_child(confirm)
	await get_tree().process_frame

	if confirm.visible:
		push_error("CONFIRM_SMOKE_FAIL 初始应为隐藏")
		get_tree().quit(1)
		return

	var closed_count := [0]
	var confirmed_count := [0]
	confirm.closed.connect(func() -> void: closed_count[0] += 1)
	confirm.confirmed.connect(func() -> void: confirmed_count[0] += 1)

	confirm.call("open", "当前进度：白鹿镇  ·  见习  ·  20:41")
	await get_tree().process_frame

	var box: Panel = confirm.get_node("Box")
	var back: Button = confirm.get_node("Box/BtnBack")
	var overwrite: Button = confirm.get_node("Box/BtnOverwrite")
	var info: Label = confirm.get_node("Box/InfoLine")

	if not confirm.visible:
		push_error("CONFIRM_SMOKE_FAIL open 后不可见")
		get_tree().quit(1)
		return
	if not back.has_focus():
		push_error("CONFIRM_SMOKE_FAIL 默认焦点应在「返回」，实际 %s" % back.get_viewport().gui_get_focus_owner())
		get_tree().quit(1)
		return
	if info.text.is_empty() or not info.visible:
		push_error("CONFIRM_SMOKE_FAIL 存档摘要未显示")
		get_tree().quit(1)
		return
	if box.get_global_rect().get_center() != Vector2(240, 128):
		push_error("CONFIRM_SMOKE_FAIL 面板位置 %s" % box.get_global_rect())
		get_tree().quit(1)
		return

	overwrite.grab_focus()
	await get_tree().process_frame
	if not overwrite.has_focus():
		push_error("CONFIRM_SMOKE_FAIL 焦点切换失败")
		get_tree().quit(1)
		return

	confirm.call("close")
	await get_tree().create_timer(0.4).timeout
	if confirm.visible:
		push_error("CONFIRM_SMOKE_FAIL close 后仍可见")
		get_tree().quit(1)
		return
	if closed_count[0] != 1:
		push_error("CONFIRM_SMOKE_FAIL closed 信号次数 %d" % closed_count[0])
		get_tree().quit(1)
		return

	confirm.call("open", "")
	await get_tree().process_frame
	if info.visible:
		push_error("CONFIRM_SMOKE_FAIL 无摘要时 InfoLine 应隐藏")
		get_tree().quit(1)
		return
	overwrite.pressed.emit()
	await get_tree().process_frame
	if confirmed_count[0] != 1:
		push_error("CONFIRM_SMOKE_FAIL confirmed 信号次数 %d" % confirmed_count[0])
		get_tree().quit(1)
		return
	if confirm.visible:
		push_error("CONFIRM_SMOKE_FAIL 确认后应立即隐藏")
		get_tree().quit(1)
		return

	print("CONFIRM_SMOKE_OK")
	await _check_menu_wiring()
	print("CONFIRM_SMOKE_WIRING_OK")
	get_tree().quit()


func _check_menu_wiring() -> void:
	# 只在真的存在存档时验证「新的旅程 → 弹窗」这条链路；绝不触发删档。
	if not SaveGame.has_save():
		print("CONFIRM_SMOKE_SKIP 无存档，跳过主菜单接线检查")
		return
	var menu := MENU.instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame

	menu.call("_on_new_game")
	await get_tree().process_frame

	var slots_panel := menu.get("_save_slots_panel") as Control
	if slots_panel == null or not slots_panel.visible:
		push_error("CONFIRM_SMOKE_FAIL 主菜单没有打开存档选择面板")
		get_tree().quit(1)
		return
	var slot_one := slots_panel.get_node_or_null("Box/Paper/Slot1") as Button
	if slot_one == null or slot_one.disabled:
		push_error("CONFIRM_SMOKE_FAIL 已有存档槽位不可选")
		get_tree().quit(1)
		return
	slot_one.pressed.emit()
	await get_tree().process_frame

	var dialog := menu.get("_confirm") as Control
	if dialog == null or not dialog.visible:
		push_error("CONFIRM_SMOKE_FAIL 主菜单没有弹出确认框")
		get_tree().quit(1)
		return
	var back: Button = dialog.get_node("Box/BtnBack")
	if not back.has_focus():
		push_error("CONFIRM_SMOKE_FAIL 主菜单弹窗默认焦点不在「返回」")
		get_tree().quit(1)
		return

	dialog.call("close")
	await get_tree().create_timer(0.45).timeout
	if dialog.visible:
		push_error("CONFIRM_SMOKE_FAIL 关闭后弹窗仍可见")
		get_tree().quit(1)
		return
	var resumed := false
	for child in menu.get_node("Stage/Navigation").get_children():
		if child is Button and not child.disabled:
			resumed = true
			break
	if not resumed:
		push_error("CONFIRM_SMOKE_FAIL 关闭后菜单未恢复")
		get_tree().quit(1)
		return
	menu.queue_free()
