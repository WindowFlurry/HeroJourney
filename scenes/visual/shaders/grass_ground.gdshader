shader_type canvas_item;

// 将原有亮黄绿色草皮压成概念图里的低饱和橄榄绿，并加轻微颗粒。
// 只改变表现，不碰 TileMap 的格子、碰撞或地形数据。

uniform vec3 olive_tint = vec3(0.47, 0.51, 0.30);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.55;
uniform float saturation : hint_range(0.0, 1.5) = 0.68;
uniform float grain_strength : hint_range(0.0, 0.08) = 0.016;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	// Lock all grass layers to the same olive base so terrain seams disappear.
	vec3 graded = olive_tint * (0.72 + 0.38 * clamp(l, 0.0, 1.0));
	graded += (c.rgb - vec3(l)) * (0.10 * saturation);
	float n = hash12(floor(UV * 256.0)) - 0.5;
	graded += n * grain_strength;
	COLOR = vec4(clamp(graded, 0.0, 1.0), c.a);
}
