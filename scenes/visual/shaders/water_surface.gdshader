shader_type canvas_item;

// Gentle shimmer over the baked water sheet. Keeps the pixel-art waves readable.

uniform float shimmer : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float w = sin(UV.y * 90.0 + TIME * 1.2 + sin(UV.x * 16.0) * 1.4) * 0.5 + 0.5;
	c.rgb += vec3(0.06, 0.12, 0.12) * w * shimmer;
	COLOR = c;
}
