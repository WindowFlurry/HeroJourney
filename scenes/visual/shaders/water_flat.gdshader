shader_type canvas_item;

// Flatten the repetitive water atlas into a deep-teal surface while keeping
// the tile alpha shape. The baked water_sheet adds the visible waves at the camp.

uniform vec3 deep_color = vec3(0.035, 0.115, 0.140);
uniform vec3 shallow_color = vec3(0.080, 0.230, 0.250);
uniform float flatten : hint_range(0.0, 1.0) = 0.86;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float w = sin(SCREEN_UV.x * 26.0 + TIME * 1.1) * sin(SCREEN_UV.y * 18.0 - TIME * 0.8);
	vec3 surface = mix(deep_color, shallow_color, 0.5 + 0.5 * w);
	COLOR = vec4(mix(c.rgb, surface, flatten), c.a);
}
