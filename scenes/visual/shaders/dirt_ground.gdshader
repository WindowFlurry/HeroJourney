shader_type canvas_item;

// Mute the bright peach path tiles into damp earth and add fine grain.
// No screen-space blotches: the grain is per pixel, so it does not read as a mosaic.

uniform vec3 earth_tint = vec3(0.40, 0.32, 0.23);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.58;
uniform float grain_strength : hint_range(0.0, 0.08) = 0.028;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(c.rgb, earth_tint * (0.78 + 0.42 * clamp(l, 0.0, 1.0)), tint_strength);
	float n = hash12(floor(FRAGCOORD.xy * 0.25)) - 0.5;
	col += n * grain_strength;
	COLOR = vec4(clamp(col, 0.0, 1.0), c.a);
}
