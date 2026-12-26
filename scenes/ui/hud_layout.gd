extends RefCounted

# 统一 HUD 布局基准：后续调整以下两个规则时只改这里。
const SCREEN_SIZE := Vector2(480.0, 270.0)
const SCREEN_CENTER := Vector2(240.0, 135.0)
# 规则 1：地图标题、通知的视觉中心位于屏幕高度约 2/5 处（贴近黄金比例）。
const TITLE_NOTICE_Y_RATIO := 0.4
const TITLE_NOTICE_POSITION := Vector2(SCREEN_SIZE.x * 0.5, SCREEN_SIZE.y * TITLE_NOTICE_Y_RATIO)

# 技能栏外框（与 skill_runtime.gd 共用同一几何参数）。
const SKILL_BAR_SIZE := Vector2(148.0, 34.0)
const SKILL_BAR_BOTTOM_MARGIN := 16.0
const SKILL_BAR_RECT := Rect2(
	SCREEN_CENTER.x - SKILL_BAR_SIZE.x * 0.5,
	SCREEN_SIZE.y - SKILL_BAR_BOTTOM_MARGIN - SKILL_BAR_SIZE.y,
	SKILL_BAR_SIZE.x,
	SKILL_BAR_SIZE.y
)

# 规则 2：交互/出口/转场提示位于玩家与技能栏之间，并比中点偏上。
const PROMPT_UP_OFFSET := 8.0
const SCREEN_EDGE_MARGIN := 5.0


static func title_notice_rect_position(size: Vector2) -> Vector2:
	return TITLE_NOTICE_POSITION - size * 0.5


static func title_notice_rect(size: Vector2) -> Rect2:
	return Rect2(title_notice_rect_position(size), size)


static func interaction_prompt_position(actor_screen_position: Vector2, prompt_size: Vector2) -> Vector2:
	var midpoint_y := (actor_screen_position.y + SKILL_BAR_RECT.position.y) * 0.5
	var center_y := midpoint_y - PROMPT_UP_OFFSET
	var x := clampf(
		actor_screen_position.x - prompt_size.x * 0.5,
		SCREEN_EDGE_MARGIN,
		SCREEN_SIZE.x - SCREEN_EDGE_MARGIN - prompt_size.x
	)
	return Vector2(x, center_y - prompt_size.y * 0.5)
