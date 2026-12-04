shader_type canvas_item;

// TileMapLayer-safe water tint: screen-space caustics avoid scrolling the atlas UV.

uniform vec3 deep_color = vec3(0.05, 0.14, 0.16);
uniform vec3 shallow_color = vec3(0.10, 0.26, 0.28);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.55;
uniform float shimmer : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float w = sin(SCREEN_UV.x * 38.0 + TIME * 1.3) * sin(SCREEN_UV.y * 26.0 - TIME * 0.9);
	c.rgb = mix(c.rgb, deep_color, tint_strength);
	c.rgb += shallow_color * (w * 0.5 + 0.5) * 0.10 * shimmer;
	COLOR = c;
}
