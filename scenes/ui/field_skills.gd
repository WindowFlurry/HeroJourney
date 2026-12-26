extends Control

const FieldSkin := preload("res://scenes/ui/field_skin.gd")
const FRAMES := {
	"active": preload("res://scenes/visual/assets/hud/active.png"),
	"empty": preload("res://scenes/visual/assets/hud/empty.png"),
	"passive": preload("res://scenes/visual/assets/hud/passive.png"),
	"special": preload("res://scenes/visual/assets/hud/special.png"),
}
const DIVIDER := preload("res://scenes/visual/assets/hud/divider.png")
const MINT := Color("a4e8d0")

class Slot:
	var panel: Panel
	var key: Label
	var icon: TextureRect
	var caption: Label
	var timer: Label
	var cover: ColorRect
	var progress: ColorRect
	var skill := "_"
	var passive := false
	var tier := -1

var _slots: Array[Slot] = []
var weapon: Slot
var _divider: TextureRect
var _config: Label
var _config_text: Label


func setup(count: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	position = Vector2(get_parent().size.x * 0.5, get_parent().size.y - 44)
	for i in count:
		_slots.append(_build_slot())
	weapon = _build_slot()
	weapon.panel.position.x = 49
	_divider = FieldSkin.image(self, DIVIDER, Rect2(36, 5, 8, 25))
	_config = FieldSkin.keycap(self, Vector2.ZERO, 5, Vector2(10, 9))
	_config_text = FieldSkin.label(self, Rect2(0, 22, 36, 10), 4, FieldSkin.TEXT)
	_config_text.add_theme_constant_override("outline_size", 3)
	_config_text.text = "配置"


func _build_slot() -> Slot:
	var slot := Slot.new()
	slot.panel = Panel.new()
	slot.panel.size = Vector2(34, 36)
	slot.panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slot.panel)
	slot.icon = FieldSkin.image(slot.panel, null, Rect2(6, 2, 22, 22))
	slot.cover = ColorRect.new()
	slot.cover.color = Color("061215b0")
	slot.cover.position = Vector2(2, 2)
	slot.cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.panel.add_child(slot.cover)
	slot.progress = ColorRect.new()
	slot.progress.position = Vector2(4, 23)
	slot.progress.color = Color("aadce8")
	slot.progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.panel.add_child(slot.progress)
	slot.caption = FieldSkin.label(slot.panel, Rect2(1, 24, 32, 10), 5)
	slot.timer = FieldSkin.label(slot.panel, Rect2(1, 6, 32, 14), 8)
	slot.timer.add_theme_constant_override("outline_size", 3)
	slot.key = FieldSkin.keycap(slot.panel, Vector2(-1, -2), 5, Vector2(10, 9))
	return slot


func refresh(runtime: Node, weapon_id: String, tier: int) -> void:
	var equipped := not weapon_id.is_empty()
	weapon.panel.visible = equipped
	_divider.visible = equipped
	var left := -80 if equipped else -56
	for i in _slots.size():
		var slot := _slots[i]
		slot.panel.position.x = left + 39 * i
		_sync_slot(slot, runtime.get_slot_skill(i), "skill_%d" % (i + 1), runtime.get_slot_cooldown(i), runtime.get_slot_cooldown_total(i))
	if equipped:
		_sync_slot(weapon, weapon_id, "weapon_skill", runtime.get_weapon_cooldown(), runtime.get_weapon_cooldown_total(), tier)
	FieldSkin.set_key(_config, Settings.binding_text("character_menu"), 39, 5, 10.0)
	var center := left - maxf(17, _config.size.x * 0.5 + 5)
	_config.position = Vector2(roundf(center - _config.size.x / 2), 11)
	_config_text.position.x = center - 18


func _sync_slot(slot: Slot, id: String, action: String, seconds: float, total: float, tier := 0) -> void:
	if slot.skill != id or slot.tier != tier:
		slot.skill = id
		slot.tier = tier
		slot.passive = SkillCatalog.get_skill(id).get("type", "") == "passive"
		var style := "empty" if id.is_empty() else ("special" if slot == weapon else ("passive" if slot.passive else "active"))
		slot.panel.add_theme_stylebox_override("panel", FieldSkin.style(FRAMES[style]))
		slot.icon.texture = null if id.is_empty() else load("res://graphics/ui/skill_icons/%s.png" % id)
		var caption := "空槽" if id.is_empty() else SkillCatalog.skill_name(id).trim_prefix("法杖·")
		if tier > 0:
			caption += " " + WeaponForge.roman_tier(tier)
		slot.caption.text = caption
		slot.caption.add_theme_font_size_override("font_size", 5 if caption.length() <= 5 else 4)
		slot.caption.add_theme_color_override("font_color", MINT if slot.passive else FieldSkin.TEXT)
		slot.panel.modulate = Color("c4c4c4ce") if id.is_empty() else Color.WHITE
		slot.key.self_modulate = Color("9af3cf") if slot.passive else Color.WHITE
	var key := "被动" if slot.passive else Settings.binding_text(action).trim_prefix("鼠标")
	FieldSkin.set_key(slot.key, key, 39, 5, 10.0)
	var cooling := seconds > 0 and not slot.passive and not id.is_empty()
	slot.timer.visible = cooling
	slot.cover.visible = cooling
	slot.progress.visible = cooling
	if cooling:
		var ratio := clampf(seconds / maxf(total, 0.01), 0.0, 1.0)
		slot.timer.text = "%.1f" % maxf(0.1, seconds)
		slot.cover.size = Vector2(30, ceilf(22 * ratio))
		slot.progress.size = Vector2(roundf(26 * (1.0 - ratio)), 1)
