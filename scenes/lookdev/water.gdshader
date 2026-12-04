shader_type canvas_item;

// Flat-colour pixel water with two moving caustic bands. The sprite texture
// already carries the pond shape in its alpha, so the highlights stay inside.

uniform float shimmer : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float w1 = sin(UV.x * 42.0 + UV.y * 18.0 + TIME * 1.6) * 0.5 + 0.5;
	float w2 = sin(UV.x * 23.0 - UV.y * 37.0 - TIME * 1.1) * 0.5 + 0.5;
	float crest = smoothstep(0.72, 1.0, w1) * smoothstep(0.62, 1.0, w2);
	c.rgb = mix(c.rgb, vec3(0.06, 0.16, 0.18), 0.68);
	c.rgb += vec3(0.30, 0.62, 0.58) * crest * 0.30 * shimmer * c.a;
	c.rgb *= 0.72;
	COLOR = c;
}
