shader_type canvas_item;
render_mode unshaded, blend_add;

// 钟楼月光光柱：Polygon2D 的 UV.x 沿光束方向（0 窗沿 → 1 落点），UV.y 沿横向（0 → 1）。
// 柔边 + 纵向渐隐 + 彩窗色带 + 窗棂暗影 + 落尘闪烁，全部在一个 additive pass 内完成，
// 不占用 Light2D / GPUParticles2D 预算。

uniform float intensity : hint_range(0.0, 5.0) = 0.42;
uniform vec4 beam_color : source_color = vec4(0.59, 0.73, 1.0, 1.0);
uniform vec4 tint_left : source_color = vec4(1.0, 0.75, 0.82, 1.0);
uniform vec4 tint_right : source_color = vec4(0.73, 0.96, 0.84, 1.0);
uniform float band_strength : hint_range(0.0, 1.0) = 0.42;
uniform float mullion_strength : hint_range(0.0, 1.0) = 0.50;
uniform float transom_strength : hint_range(0.0, 1.0) = 0.45;
uniform float transom_pos : hint_range(0.0, 1.0) = 0.10;
uniform float transom_second_pos : hint_range(0.0, 1.0) = 0.35;
uniform float core_strength : hint_range(0.0, 1.0) = 0.28;
uniform float shimmer_speed : hint_range(0.0, 4.0) = 0.6;
uniform float breath_speed : hint_range(0.0, 4.0) = 0.8;
uniform float breath_depth : hint_range(0.0, 0.5) = 0.06;
uniform float dust_amount : hint_range(0.0, 1.0) = 0.35;
uniform float phase = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float s = clamp(UV.x, 0.0, 1.0);
	float t = UV.y * 2.0 - 1.0;

	float edge = smoothstep(1.0, 0.68, abs(t));
	float start = smoothstep(0.0, 0.04, s);
	float fade = pow(1.0 - s, 1.3);
	float visible = edge * start * fade;

	vec3 col = beam_color.rgb;
	if (t < 0.0) {
		float m = smoothstep(-0.08, -0.70, t);
		col = mix(col, tint_left.rgb, m * band_strength);
	} else {
		float m = smoothstep(0.08, 0.70, t);
		col = mix(col, tint_right.rgb, m * band_strength);
	}

	// 窗棂投影：中梃纵向暗线 + 两道横档分段暗带。
	float shade = 1.0 - mullion_strength * exp(-pow(t / 0.065, 2.0)) * (1.0 - 0.15 * s);
	shade *= 1.0 - transom_strength * exp(-pow((s - transom_pos) / 0.018, 2.0));
	shade *= 1.0 - transom_strength * 0.62 * exp(-pow((s - transom_second_pos) / 0.026, 2.0));

	float shimmer = 0.92 + 0.08 * sin(s * 38.0 + t * 8.0 + TIME * shimmer_speed)
		* sin(s * 17.0 + 1.3 - TIME * shimmer_speed * 0.6);
	float core = 1.0 + core_strength * exp(-pow(t / 0.5, 2.0));
	float breath = 1.0 - breath_depth + breath_depth * sin(TIME * breath_speed + phase);

	float a = intensity * visible * shade * shimmer * core * breath;

	// 落尘：在光柱 UV 空间里做哈希格子，每格一颗闪烁微尘，零额外粒子节点。
	float dust = 0.0;
	if (dust_amount > 0.0) {
		vec2 grid = vec2(s * 26.0, (t * 0.5 + 0.5) * 7.0);
		vec2 cell = floor(grid);
		vec2 f = fract(grid);
		vec2 h = vec2(hash21(cell), hash21(cell + 17.3));
		vec2 center = vec2(0.18) + h * 0.64;
		float sparkle = smoothstep(0.085, 0.0, distance(f, center));
		float twinkle = 0.5 + 0.5 * sin(TIME * (1.5 + h.x * 2.5) + h.y * 40.0);
		dust = sparkle * smoothstep(0.35, 0.9, twinkle) * dust_amount * edge * start * (1.0 - s * 0.45);
	}

	vec3 light = col * a + vec3(0.80, 0.90, 1.0) * dust * 0.8;
	COLOR = vec4(light, 1.0);
}
