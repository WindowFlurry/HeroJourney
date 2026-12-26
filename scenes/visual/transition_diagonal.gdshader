shader_type canvas_item;

// 对角扫场黑场：黑块从左上角向右下角扩张（progress 0 -> 1），
// 再从右下角向左上消退（progress 1 -> 0）。
// 边界按 480x270 基准像素量化，形成 1-2px 台阶锯齿，硬边无羽化。

// 0.0 全透明，1.0 全黑；对角黑块覆盖 (x + y) / 2 <= progress 的区域。
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 black_color : source_color = vec4(0.02, 0.016, 0.014, 1.0);

// 基准像素尺寸（项目基准 480x270）；按 2x2 基准格量化，斜沿落成像素台阶锯齿。
const vec2 BASE_PIXELS = vec2(240.0, 135.0);

void fragment() {
	// 把 UV 量化到基准像素，斜沿落成像素台阶。
	vec2 px = floor(UV * BASE_PIXELS);
	vec2 px_uv = (px + 0.5) / BASE_PIXELS;

	// 对角坐标：左上角为 0，右下角为 1。
	float diag = (px_uv.x + px_uv.y) * 0.5;

	float covered = step(diag, progress);
	COLOR = vec4(black_color.rgb, black_color.a * covered);
}
